"""World rework (2026-12-18) asset kit. Author in ROBLOX space: studs, Y up, -Z = forward. One pack GLB per world; every
mesh is named <Asset>__<Material>__<n>, pivot = the asset's own origin, so Studio rebuilds the assets from the names.
Run a pack:  blender -b --factory-startup --python-exit-code 1 -P src/art/blender/w3/<pack>.py [-- AssetName ...]
"""
import bpy, bmesh, math, os, sys, random, json
import numpy as np
from mathutils import Vector, Matrix, Euler, noise
from mathutils.bvhtree import BVHTree

STUD = 0.28
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..", ".."))
OUT = os.path.join(os.path.expanduser("~"), "Desktop", "Robloxian Games", "Peel Out", "export")  # Studio refuses to share folders under .t3
SHOTS = os.path.join(ROOT, "docs", "art-revamp2", "shots", "w3")
CAP = 19000
V = Vector
ONLY = set(sys.argv[sys.argv.index("--") + 1:]) if "--" in sys.argv else set()


def rgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])


def T(p=(0, 0, 0), r=(0, 0, 0), s=(1, 1, 1)):
    """Placement in Roblox space, r = degrees (x, y, z), applied Y then X then Z like CFrame.Angles(0,y,0)*Angles(x,0,z)."""
    if not hasattr(s, "__len__"):
        s = (s, s, s)
    R = Matrix.Rotation(math.radians(r[1]), 4, "Y") @ Matrix.Rotation(math.radians(r[0]), 4, "X") @ Matrix.Rotation(math.radians(r[2]), 4, "Z")
    return Matrix.Translation(p) @ R @ Matrix.Diagonal((*s, 1))


class Asset:
    """Collects bmeshes by material. col: hex or fn(co, normal) -> rgb. shade: gradient lit at the top of the piece."""
    def __init__(self, name, ao=6.0, ao_amt=0.55, ground=True):
        self.name, self.ao, self.ao_amt, self.ground = name, ao, ao_amt, ground
        self.parts = []   # (mat, bm, col, opts)

    def add(self, bm, mat, col, m=None, sharp=35, grad=0.10, jitter=0.0, normals=None, seed=0, glow=False):
        if m is not None:
            bmesh.ops.transform(bm, matrix=m, verts=bm.verts[:])
            if m.determinant() < 0:
                bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
        self.parts.append((mat, bm, col, dict(sharp=sharp, grad=grad, jitter=jitter, normals=normals, seed=seed, glow=glow)))
        return self

    # ---- shorthands
    def box(self, c, size, mat, col, r=(0, 0, 0), bev=0.25, cuts=0, **kw):
        return self.add(box(size, bev, cuts), mat, col, T(c, r), **kw)

    def span(self, lo, hi, mat, col, bev=0.25, cuts=0, **kw):
        c = [(a + b) / 2 for a, b in zip(lo, hi)]
        return self.box(c, [abs(b - a) for a, b in zip(lo, hi)], mat, col, bev=bev, cuts=cuts, **kw)

    def cyl(self, a, b, r, mat, col, r2=None, seg=20, bev=0.15, **kw):
        a, b = V(a), V(b)
        L = (b - a).length
        r2 = r if r2 is None else r2
        e = min(bev, r * 0.5, r2 * 0.5 if r2 > 0 else 1, L * 0.3)
        prof = [(0, 0), (r - e, 0), (r, e), (r2, L - e), (max(r2 - e, 0), L), (0, L)]
        q = V((0, 1, 0)).rotation_difference((b - a).normalized()).to_matrix().to_4x4()
        return self.add(lathe(prof, seg), mat, col, Matrix.Translation(a) @ q, **kw)

    def lathe(self, prof, mat, col, p=(0, 0, 0), r=(0, 0, 0), s=1, seg=28, **kw):
        return self.add(lathe(prof, seg), mat, col, T(p, r, s), **kw)

    def ball(self, c, r, mat, col, sub=3, rot=(0, 0, 0), **kw):
        rr = r if hasattr(r, "__len__") else (r, r, r)
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
        kw.setdefault("sharp", 80)
        return self.add(bm, mat, col, T(c, rot, rr), **kw)

    def tube(self, pts, rad, mat, col, sides=10, **kw):
        return self.add(tube(pts, rad, sides, **{k: kw.pop(k) for k in ("closed", "flat", "wob") if k in kw}), mat, col, **kw)

    def text(self, s, size, depth, mat, col, m, **kw):
        return self.add(text(s, size, depth), mat, col, m, **kw)

    def finish(self):
        obs = []
        # one BVH over everything for AO
        vs, fs = [], []
        for _, bm, _, o in self.parts:
            b = len(vs)
            bm.verts.ensure_lookup_table()
            bm.verts.index_update()
            vs += [v.co.copy() for v in bm.verts]
            fs += [[b + v.index for v in f.verts] for f in bm.faces]
        ymin = min(v.y for v in vs)
        if self.ground:
            ext = 3 * max(max(abs(v.x), abs(v.z)) for v in vs) + 10
            b = len(vs)
            vs += [V((-ext, ymin - .02, -ext)), V((ext, ymin - .02, -ext)), V((ext, ymin - .02, ext)), V((-ext, ymin - .02, ext))]
            fs.append([b, b + 1, b + 2, b + 3])
        tree = BVHTree.FromPolygons(vs, fs)
        dirs = [V((math.sin(t) * math.cos(p), math.cos(t), math.sin(t) * math.sin(p)))
                for t, n in ((0.0, 1), (0.6, 4), (1.15, 7)) for p in [2 * math.pi * k / n + t for k in range(n)]]
        groups = {}
        for i, (mat, bm, col, o) in enumerate(self.parts):
            rng = random.Random(i * 31 + o["seed"])
            if o["normals"] is None:
                bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
                # recalc guesses "outside" from one far face and gets flat-cornered pillows inside out: volume decides
                if all(len(e.link_faces) == 2 for e in bm.edges) and bm.calc_volume(signed=True) < 0:
                    bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
            bm.normal_update()
            ys = [v.co.y for v in bm.verts]
            lo, hi = min(ys), max(ys)
            piece = 1 + rng.uniform(-1, 1) * o["jitter"]
            ccol = None if callable(col) else rgb(col)
            lay = bm.verts.layers.float_vector.new("vc")
            for v in bm.verts:
                n = v.normal if v.normal.length > 0 else V((0, 1, 0))
                c = np.array(col(v.co, n)) if ccol is None else ccol
                if not o["glow"]:
                    occ = 0
                    if self.ao > 0:
                        q = V((0, 1, 0)).rotation_difference(n)
                        org = v.co + n * 0.06
                        for d in dirs:
                            h = tree.ray_cast(org, q @ d, self.ao)
                            if h[0] is not None:
                                occ += 1 - h[3] / self.ao
                        occ /= len(dirs)
                    k = 1 - self.ao_amt * min(1, occ * 1.25)
                    g = 1 - o["grad"] + o["grad"] * ((v.co.y - lo) / max(hi - lo, 1e-6)) + 0.05 * max(n.y, 0)
                    cool = np.array([1 - .10 * (1 - k), 1 - .06 * (1 - k), 1 + .06 * (1 - k)])
                    c = c * k * g * piece * cool
                v[lay] = V(np.clip(c, 0, 1))
            groups.setdefault(mat, []).append((bm, o))
        total = 0
        for mat, lst in groups.items():
            chunk, cnt, n = [], 0, 0
            def flush():
                nonlocal chunk, cnt, n
                if chunk:
                    obs.append(_object(f"{self.name}__{mat}__{n}", chunk))
                    n += 1
                chunk, cnt = [], 0
            for bm, o in lst:
                t = sum(len(f.verts) - 2 for f in bm.faces)
                assert t <= CAP, f"{self.name} {mat}: one piece has {t} tris"
                if cnt + t > CAP:
                    flush()
                chunk.append((bm, o))
                cnt += t
                total += t
            flush()
        print(f"[asset] {self.name}: {total} tris, {len(obs)} meshes")
        return obs


def _object(name, chunk):
    verts, faces, cols, sharpf, cn, anyn = [], [], [], [], [], False
    for bm, o in chunk:
        b = len(verts)
        bm.verts.index_update()
        lay = bm.verts.layers.float_vector["vc"]
        verts += [(v.co.x * STUD, -v.co.z * STUD, v.co.y * STUD) for v in bm.verts]
        cols += [tuple(v[lay]) for v in bm.verts]
        for f in bm.faces:
            faces.append([b + v.index for v in f.verts])
            sharpf.append(o["sharp"])
        if o["normals"] is not None:
            anyn = True
            for v in bm.verts:
                n = o["normals"](v.co).normalized()
                cn.append((n.x, -n.z, n.y))
        else:
            cn += [(0, 0, 0)] * len(bm.verts)
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.polygons.foreach_set("use_smooth", [True] * len(faces))
    # sharp edges by each piece's own angle
    ef = {}
    for p in me.polygons:
        for k in p.edge_keys:
            ef.setdefault(k, []).append(p.index)
    pn = [p.normal.copy() for p in me.polygons]
    sh = me.attributes.new("sharp_edge", "BOOLEAN", "EDGE")
    for e in me.edges:
        fl = ef.get(e.key, [])
        if len(fl) == 2 and pn[fl[0]].length > 0 and pn[fl[1]].length > 0 and math.degrees(pn[fl[0]].angle(pn[fl[1]])) > sharpf[fl[0]]:
            sh.data[e.index].value = True
    a = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
    flat = np.ones((len(me.loops), 4), dtype=np.float32)
    li = np.zeros(len(me.loops), dtype=np.int32)
    me.loops.foreach_get("vertex_index", li)
    flat[:, :3] = np.array(cols, dtype=np.float32)[li]
    a.data.foreach_set("color", flat.ravel())
    me.color_attributes.active_color = a
    if anyn:
        me.normals_split_custom_set_from_vertices(cn)
    me.validate()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


# ------------------------------------------------------------------ shapes (Roblox space)
def box(size, bev=0.25, cuts=0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts[:])
    if bev > 0:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(bev, min(size) * 0.45), segments=2, profile=0.7, affect="EDGES", clamp_overlap=True)
    if cuts:
        for ax in range(3):
            n = min(int(size[ax] / cuts), 14)
            for k in range(1, n):
                co, no = [0, 0, 0], [0, 0, 0]
                co[ax], no[ax] = -size[ax] / 2 + size[ax] * k / n, 1
                bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=co, plane_no=no)
    return bm


def lathe(prof, seg=28, warp=None):
    bm = bmesh.new()
    rings = []
    for r, y in prof:
        if r < 1e-5:
            rings.append([bm.verts.new((0, y, 0))])
        else:
            rings.append([bm.verts.new((r * math.cos(2 * math.pi * k / seg), y, r * math.sin(2 * math.pi * k / seg))) for k in range(seg)])
    for A, B in zip(rings, rings[1:]):
        for k in range(seg):
            q = [A[k % len(A)], A[(k + 1) % len(A)], B[(k + 1) % len(B)], B[k % len(B)]]
            q = list(dict.fromkeys(q))
            if len(q) > 2:
                try:
                    bm.faces.new(q)
                except ValueError:
                    pass
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-4)  # a profile that ends where it starts is a closed shell
    if warp:
        for v in bm.verts:
            v.co = warp(v.co)
    return bm


def spline(pts, n):
    """Catmull-Rom through pts, n samples."""
    P = [V(p) for p in pts]
    P = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]
    out, m = [], len(P) - 3
    for i in range(n):
        t = i / (n - 1) * m
        k = min(int(t), m - 1)
        u = t - k
        a, b, c, d = P[k:k + 4]
        out.append(0.5 * ((2 * b) + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u * u + (3 * b - a - 3 * c + d) * u ** 3))
    return out


def lerpr(r, n):
    """Radii list resampled to n."""
    r = r if hasattr(r, "__len__") else [r, r]
    return [float(np.interp(i / (n - 1), np.linspace(0, 1, len(r)), r)) for i in range(n)]


def tube(pts, rad, sides=10, closed=False, flat=1.0, wob=None):
    pts = [V(p) for p in pts]
    n = len(pts)
    rad = lerpr(rad, n)
    bm = bmesh.new()
    tn = [((pts[(i + 1) % n] - pts[i - 1]) if closed else (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)])).normalized() for i in range(n)]
    ref = V((0, 1, 0)) if abs(tn[0].y) < 0.9 else V((1, 0, 0))
    N = [(ref - tn[0] * ref.dot(tn[0])).normalized()]
    for i in range(1, n):
        N.append((tn[i - 1].rotation_difference(tn[i]) @ N[-1]).normalized())
    rings = []
    for i in range(n):
        B = tn[i].cross(N[i])
        ring = []
        for k in range(sides):
            a = 2 * math.pi * k / sides
            rr = rad[i] * (wob(i / (n - 1), a) if wob else 1)
            ring.append(bm.verts.new(pts[i] + (N[i] * math.cos(a) * flat + B * math.sin(a)) * rr))
        rings.append(ring)
    for i in range(n if closed else n - 1):
        A, B = rings[i], rings[(i + 1) % n]
        for k in range(sides):
            bm.faces.new((A[k], A[(k + 1) % sides], B[(k + 1) % sides], B[k]))
    if not closed:
        for ring, p, s in ((rings[0], pts[0] - tn[0] * rad[0] * .35, 1), (rings[-1], pts[-1] + tn[-1] * rad[-1] * .35, -1)):
            c = bm.verts.new(p)
            for k in range(sides):
                bm.faces.new((ring[k], ring[(k + 1) % sides], c))
    return bm


def grid(fn, nu, nv, thick=0.0, closed_u=False):
    """Surface fn(u, v) -> (x, y, z), u, v in 0..1. thick > 0 gives it a back side that far along -normal."""
    bm = bmesh.new()
    P = [[V(fn(i / nu, j / nv)) for j in range(nv + 1)] for i in range(nu + 1)]
    g = [[bm.verts.new(p) for p in row] for row in P]
    if closed_u:
        g[nu] = g[0]
    for i in range(nu):
        for j in range(nv):
            bm.faces.new((g[i][j], g[i][j + 1], g[i + 1][j + 1], g[i + 1][j]))
    if thick:
        bm.normal_update()
        nrm = {v: v.normal.copy() for v in bm.verts}
        back = {v: bm.verts.new(v.co - nrm[v] * thick) for v in list(nrm)}
        fs = bm.faces[:]
        border = [e for e in bm.edges if e.is_boundary]
        for f in fs:
            bm.faces.new([back[v] for v in reversed(f.verts)])
        for e in border:
            a, b = e.verts
            f = e.link_faces[0]
            vs = list(f.verts)
            if vs[(vs.index(a) + 1) % len(vs)] is b:
                a, b = b, a
            bm.faces.new((a, b, back[b], back[a]))
    return bm


def text(s, size, depth, res=2):
    cu = bpy.data.curves.new("t", "FONT")
    cu.body, cu.size, cu.extrude, cu.align_x, cu.align_y = s, size, depth / 2, "CENTER", "CENTER"
    cu.bevel_depth, cu.resolution_u = min(size * .02, depth * .3), res
    ob = bpy.data.objects.new("t", cu)
    bpy.context.scene.collection.objects.link(ob)
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=size * 0.002)
    bpy.data.objects.remove(ob)
    return bm


def rock(size, seed=0, sub=3, rough=0.28, flat=0.0):
    """Chiselled boulder: noise-displaced ball with planar facets. flat = how much the top is levelled (0..1)."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
    rng = random.Random(seed)
    cuts = [(V((rng.gauss(0, 1), rng.gauss(0, .7), rng.gauss(0, 1))).normalized(), rng.uniform(.62, .9)) for _ in range(11)]
    if flat:
        cuts.append((V((0, 1, 0)), 1 - .45 * flat))
    for v in bm.verts:
        p = v.co * (1 + rough * noise.noise(v.co * 1.3 + V((seed * 3.1, 0, 0))))
        for n, d in cuts:
            e = p.dot(n) - d
            if e > 0:
                p -= n * e * .92
        v.co = V((p.x * size[0] / 2, p.y * size[1] / 2, p.z * size[2] / 2))
    return bm


def leafball(c, r, n, leaf=1.6, seed=0, squash=1.0, down=0.25):
    """Fluffy foliage clump: a dark inner ball + n curved leaves laid over it like shingles. Returns (core bm, leaves bm, normal fn)."""
    rng = random.Random(seed)
    c = V(c)
    rr = V((r, r * squash, r)) if not hasattr(r, "__len__") else V(r)
    core = bmesh.new()
    bmesh.ops.create_icosphere(core, subdivisions=2, radius=1)
    for v in core.verts:
        v.co = c + V((v.co.x * rr.x, v.co.y * rr.y, v.co.z * rr.z)) * .9
    bm = bmesh.new()
    for i in range(n):
        y = 1 - (i + .5) * (2 - down * 1.4) / n
        a = i * 2.39996 + rng.uniform(-.2, .2)
        h = math.sqrt(max(0, 1 - y * y))
        d = V((h * math.cos(a), y, h * math.sin(a)))
        p = c + V((d.x * rr.x, d.y * rr.y, d.z * rr.z)) * rng.uniform(.9, 1.04)
        dn = V((0, -1, 0)) - d * d.dot(V((0, -1, 0)))
        dn = dn.normalized() if dn.length > .1 else V((math.cos(a), 0, math.sin(a)))
        dn = (Matrix.Rotation(rng.uniform(-.7, .7), 3, d) @ dn + d * rng.uniform(.25, .6)).normalized()
        sd = dn.cross(d).normalized()
        L, W = leaf * rng.uniform(.8, 1.25), leaf * .46 * rng.uniform(.85, 1.15)
        v0 = bm.verts.new(p - dn * L * .35)
        v1 = bm.verts.new(p + sd * W + d * .08 * L)
        v2 = bm.verts.new(p + dn * L * .75 - d * .12 * L)
        v3 = bm.verts.new(p - sd * W + d * .08 * L)
        vm = bm.verts.new(p + d * .2 * L)
        for q in ((v0, v1, vm), (v1, v2, vm), (v2, v3, vm), (v3, v0, vm)):
            bm.faces.new(q)
    def nf(co):
        e = co - c
        return V((e.x / rr.x, e.y / rr.y, e.z / rr.z)) + V((0, .25, 0))
    return core, bm, nf


def foliage(A, clumps, lit, mid, dark, leaf=1.8, dens=1.0, seed=0, mat="Leaf"):
    """clumps: [(center, radius or (rx, ry, rz)[, squash])]. Colour runs dark under each clump to lit on top, warmer on the sun side."""
    L, M_, D = rgb(lit), rgb(mid), rgb(dark)
    ys = [c[0][1] for c in clumps]
    y0, y1 = min(ys), max(ys) + .01
    for i, cl in enumerate(clumps):
        c, r = cl[0], cl[1]
        rm = r if not hasattr(r, "__len__") else (r[0] * r[1] * r[2]) ** (1 / 3)
        n = int(dens * 17 * (rm / leaf) ** 2)
        n = min(n, (CAP - 400) // 4)
        core, lv, nf = leafball(c, r, n, leaf, seed * 100 + i)
        h = .82 + .18 * (c[1] - y0) / (y1 - y0)
        def colf(co, nn, nf=nf, h=h):
            u = nf(co).normalized()
            t = .5 + .5 * (u.y * .8 + u.x * .25 - u.z * .3)
            t = max(0, min(1, t + .12 * noise.noise(co * .5)))
            c_ = D + (M_ - D) * min(1, t * 2) if t < .5 else M_ + (L - M_) * (t - .5) * 2
            return c_ * h
        A.add(core, mat, lambda co, nn, nf=nf, h=h: (D + (M_ - D) * (.45 + .35 * nf(co).normalized().y)) * h, normals=nf, sharp=180, grad=0)
        A.add(lv, mat, colf, normals=nf, sharp=180, grad=0)


# ------------------------------------------------------------------ pack
def pack(name, builders, shots=True, cols=5):
    for coll in (bpy.data.objects, bpy.data.meshes, bpy.data.materials, bpy.data.cameras, bpy.data.lights):
        for it in list(coll):
            coll.remove(it)
    os.makedirs(SHOTS, exist_ok=True)
    mat = bpy.data.materials.new("W3")
    mat.use_nodes = True
    nt = mat.node_tree
    bs = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    vc = nt.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = "Col"
    gm = nt.nodes.new("ShaderNodeGamma")
    gm.inputs["Gamma"].default_value = 2.2
    nt.links.new(vc.outputs["Color"], gm.inputs["Color"])
    nt.links.new(gm.outputs["Color"], bs.inputs["Base Color"])
    bs.inputs["Roughness"].default_value = .7
    man, everything = {}, []
    for an, fn in builders.items():
        if ONLY and an not in ONLY:
            continue
        a = Asset(an)
        fn(a)
        obs = a.finish()
        for o in obs:
            o.data.materials.append(mat)
        pts = [o.matrix_world @ Vector(c) for o in obs for c in o.bound_box]
        lo = [min(p[i] for p in pts) / STUD for i in range(3)]
        hi = [max(p[i] for p in pts) / STUD for i in range(3)]
        # Roblox-space bounds relative to the asset origin: Studio uses them to place and scale each mesh exactly
        ent = {}
        for o in obs:
            q = [Vector(c) / STUD for c in o.bound_box]
            l = [min(p[i] for p in q) for i in range(3)]
            h = [max(p[i] for p in q) for i in range(3)]
            ent[o.name] = {"c": [round((l[0] + h[0]) / 2, 4), round((l[2] + h[2]) / 2, 4), round(-(l[1] + h[1]) / 2, 4)],
                           "s": [round(h[0] - l[0], 4), round(h[2] - l[2], 4), round(h[1] - l[1], 4)]}
        man[an] = ent
        everything.append((an, obs, lo, hi))
    if not ONLY:
        for o in bpy.context.scene.objects:
            o.select_set(True)
        path = os.path.join(OUT, name + ".glb")
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True, export_apply=True,
                                  export_animations=False, export_extras=False, export_vertex_color="ACTIVE", export_texcoords=False)
        mb = os.path.getsize(path) / 1e6
        with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "packs", name + ".json"), "w") as f:
            json.dump(man, f)
        print(f"[pack] {name}: {mb:.1f} MB, {len(man)} assets")
        assert mb < 20, "over the 20 MB upload limit: split the pack"
    if shots and not os.environ.get("NOSHOTS"):
        sheet(name + ("_partial" if ONLY else ""), everything, cols)


def sheet(name, items, cols):
    """Contact sheet: every asset framed alone in its own tile, 3/4 view, with a 5-stud dummy."""
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.eevee.taa_render_samples = 16
    sc.view_settings.view_transform = "Standard"
    sc.render.image_settings.file_format = "PNG"
    w = bpy.data.worlds.new("w")
    w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (.55, .62, .78, 1)
    bg.inputs["Strength"].default_value = .75
    sc.world = w
    sd = bpy.data.lights.new("s", "SUN")
    sd.energy, sd.color, sd.angle = 3.2, (1, .93, .8), .03
    so = bpy.data.objects.new("s", sd)
    so.rotation_euler = Vector((.55, .6, -1)).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(so)
    cd = bpy.data.cameras.new("c")
    cd.lens = 60
    cd.clip_end = 5000
    cam = bpy.data.objects.new("c", cd)
    sc.collection.objects.link(cam)
    sc.camera = cam
    dm = bpy.data.meshes.new("d")
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    bm.to_mesh(dm)
    dummy = bpy.data.objects.new("d", dm)
    sc.collection.objects.link(dummy)
    for _, obs, _, _ in items:
        for o in obs:
            o.hide_render = True
    px = 360
    sc.render.resolution_x = sc.render.resolution_y = px
    tiles = []
    for an, obs, lo, hi in items:
        for o in obs:
            o.hide_render = False
        l, h = Vector(lo) * STUD, Vector(hi) * STUD
        c = (l + h) / 2
        R = (h - l).length / 2
        d = Vector((.55, -.95, .42)).normalized()
        cam.location = c + d * R * 2.55
        cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
        dummy.scale = (2 * STUD, 1 * STUD, 5 * STUD)
        dummy.location = (h.x + 2 * STUD, l.y, l.z + 2.5 * STUD)
        p = os.path.join(bpy.app.tempdir, an + ".png")
        sc.render.filepath = p
        bpy.ops.render.render(write_still=True)
        im = bpy.data.images.load(p)
        arr = np.array(im.pixels[:], dtype=np.float32).reshape(px, px, 4)
        tiles.append(arr)
        for o in obs:
            o.hide_render = True
    if not tiles:
        return
    rows = math.ceil(len(tiles) / cols)
    canvas = np.ones((rows * px, cols * px, 4), dtype=np.float32)
    for i, t in enumerate(tiles):
        r, c = rows - 1 - i // cols, i % cols
        canvas[r * px:(r + 1) * px, c * px:(c + 1) * px] = t
    im = bpy.data.images.new("sheet", cols * px, rows * px)
    im.pixels = canvas.ravel()
    im.filepath_raw = os.path.join(SHOTS, name + ".png")
    im.file_format = "PNG"
    im.save()
    print("[sheet]", im.filepath_raw, [i[0] for i in items])
