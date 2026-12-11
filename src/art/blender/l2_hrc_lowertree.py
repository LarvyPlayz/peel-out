"""Heartroot pass 12: the finished, textured LOWER TREE (roots, hoops, buttresses, trunk, foot ring) on the massing
blockout of l2_heartroot_blockout.py, finished as HT7_heartroot_cameras_paintover shows it. Crown, bunches and crown
pods are not built here (l2_hrb_peel.py).

  blender -b --factory-startup --python-exit-code 1 -P l2_hrc_lowertree.py      (HRC_ONLY=<asset> builds one part)

Geometry: the blockout's own builders (great_roots, hoops_and_secondaries, buttresses, trunk, deck_brackets, foot_ring
positions) are executed unchanged, with the tube section swapped for a twisted rope (5-7 strands, deep V grooves; the
vertices ride the strands so every groove is sampled) and dressed with pass-6 vines / rosettes (l2_hra_roothall),
spiral swirl bosses at the junctions, strata boulders and l2_blossom blossoms. Exports L2_HR2_Roots_W / _E / _N,
L2_HR2_Trunk, L2_HR2_FootRing through l2_mat (one part per material). Self-checks -> shots/blender/pass12/checks.json.
Lobby studs: x east, y up, z south; bearings 0 = north, clockwise."""
import os, sys, math, random, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
import common as C

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(C.ROOT, "docs", "art-revamp2", "shots", "blender", "pass12")
ONLY = os.environ.get("HRC_ONLY", "")


def load_blockout():
    """The blockout script runs main() at import: execute everything but that last call."""
    path = os.path.join(HERE, "l2_heartroot_blockout.py")
    src = open(path, encoding="utf-8").read()
    cut = src.rstrip().rfind("\nmain()")
    ns = {"__name__": "l2_hrc_blockout", "__file__": path}
    exec(compile(src[:cut], path, "exec"), ns)
    return ns


NS = load_blockout()
U, S, Bd, RH = NS["U"], NS["S"], NS["Bd"], NS["RH"]
import l2_mat as M
import l2_blossom as B

# material indices of the combined mesh
M_BARK, M_LEAF, M_PETAL, M_ROCK, M_MOSS, M_TIMBER, M_CREAM = U.M_BARK, U.M_LEAF, U.M_BLOSSOM, U.M_ROCK, 5, 6, 7
MAT_NAME = {M_BARK: "Bark", M_LEAF: "Leaf", M_PETAL: "Petal", M_ROCK: "Rock", M_MOSS: "Moss", M_TIMBER: "Planks",
            M_CREAM: "Peel", U.M_STONE: "Rock"}
KEY_MI = {"bark": M_BARK, "worn": M_BARK, "timber": M_TIMBER, "rock": M_ROCK, "leaf": M_LEAF, "pink": M_PETAL}
GROUPS = ["L2_HR2_Roots_W", "L2_HR2_Roots_E", "L2_HR2_Roots_N", "L2_HR2_Trunk", "L2_HR2_FootRing"]
PART_MAX = 18000
TOTAL_MAX = 45000

# bark colours (HT7 sampled: lit tops #D7776E, flanks #A85A54, deep shade #6D312B; feet drift mauve)
BARK = ("#DE8676", "#A9585A", "#6A3048")
MAUVE = "#86557A"
WORN = "#EDBB98"              # worn walking paths: lighter warm tan
GROOVE = "#4E2638"
ROCK = ("#D4A3B4", "#A97898", "#6B4A78")
MOSS = ("#A6D35E", "#6DB85C", "#3D8A5E")
TIMBER = ("#C08A5E", "#9A5E3A", "#6A3E3A")


# ---------------------------------------------------------------- rope section (replaces the blockout's smooth tube)
SIDES_PER_RIB = 4
ROPE = [True]
_RING = Bd.ring_data


def rope_ring_data(samples, sides=22, seed=0, gd=0.13, twist=0.07, bulge=0.05, ribs=0):
    """Same contract as l2_hra_braid.ring_data. Tubes >= 1.6 thick become ropes: n strands (7 / 6 / 5 by girth),
    V grooves 0.45-0.8 deep, twisting ~0.085 rad per stud; the ring vertices turn with the strands (phi - twist),
    so every groove bottom is a vertex (no aliasing). Thin tubes (toes, brackets, vines) keep the plain section."""
    am = sum(d["a"] for d in samples) / len(samples)
    if am < 1.6 or not ROPE[0]:
        return _RING(samples, sides, seed, min(gd, 0.12), twist, bulge, 0)
    n = 7 if am >= 4.0 else (6 if am >= 2.6 else 5)
    depth = 0.8 if am >= 4.0 else (0.65 if am >= 2.6 else 0.45)
    sides = n * SIDES_PER_RIB
    gd = min(0.24, depth / am)
    seed = seed or int(abs(samples[0]["c"].x * 7 + samples[0]["c"].z * 13)) % 997
    tw = 0.085 if seed % 2 else 0.07
    T, Bv = Bd.frames(samples)
    rng = random.Random(seed)
    ph = rng.uniform(0, 6.28)
    arc = [0.0]
    for i in range(1, len(samples)):
        arc.append(arc[-1] + (samples[i]["c"] - samples[i - 1]["c"]).length)
    P, Us, Bw, G = [], [], [], []
    for i, d in enumerate(samples):
        Lat = Bv[i].cross(T[i]).normalized()
        sw = 1 + 0.05 * math.sin(arc[i] * 0.31 + ph) + 0.03 * math.sin(arc[i] * 0.83 + 2 * ph)
        a, hb = d["a"] * sw, d["hb"] * sw
        ht = d["ht"] if d["w"] > 0.5 else d["ht"] * sw
        gph = tw * arc[i] + ph
        pts, bw, gv = [], [], []
        for k in range(sides):
            phi = 2 * math.pi * k / sides - gph
            x, y = Bd.section(a, ht, hb, d["w"], gd, gph, phi, n)
            pts.append(d["c"] + Lat * x + Bv[i] * y)
            si = math.sin(phi)
            bw.append(d["w"] * S.smooth((si - 0.55) / 0.3) if si > 0 else 0.0)
            sup = d["w"] * S.smooth((si - 0.4) / 0.3) if si > 0 else 0.0
            gv.append((1.0 - abs(math.sin(n * (phi + gph) / 2))) ** 1.25 * (1 - sup))
        per = [0.0]
        for k in range(1, sides + 1):
            per.append(per[-1] + (pts[k % sides] - pts[k - 1]).length)
        P.append(pts)
        Us.append(per)
        Bw.append(bw)
        G.append(gv)
    return dict(P=P, U=Us, V=arc, B=Bw, G=G, T=T, samples=samples, sides=sides)


Bd.ring_data = rope_ring_data
_TUBE = Bd.tube


def tube_layers(bm, samples, sides=22, seed=0, gd=0.13, twist=0.07, bulge=0.05, mat=U.M_BARK, cap_end=True, cap_start=True,
                uv=None, band=None):
    if band is None:                                  # blockout tubes carry no layers: give them the groove depth too
        uv, band, ok = U.layers(bm)
    return _TUBE(bm, samples, sides, seed, gd, twist, bulge, mat, cap_end, cap_start, uv, band)


Bd.tube = tube_layers
S.step = lambda p: 1.55 if p.y < S.SEAM_Y + 1.0 else 2.6          # ring spacing of the great roots (budget)

# ---------------------------------------------------------------- capture the blockout's meshes instead of objects
CAP = []          # (name, bm, keys)
BLOBS = []        # foot_ring blob calls: (c, scale, yaw, subdiv, mi)


def _capture(name, bm, keys, kind, smooth=True):
    CAP.append((name, bm, keys))
    return name


def _blob(bm, c, scale, yaw=0.0, subdiv=2, mi=0):
    BLOBS.append((Vector(c), tuple(scale), yaw, subdiv, mi))


NS["make_obj"] = _capture


# ---------------------------------------------------------------- dressing
def bvh_bm(bms):
    vs, ps = [], []
    for bm in bms:
        base = len(vs)
        vs += [U.lv(v.co) for v in bm.verts]
        bm.verts.index_update()
        ps += [[base + v.index for v in f.verts] for f in bm.faces]
    return BVHTree.FromPolygons(vs, ps)


def swirl(bm, p, n, size, seed, cw=1):
    """Spiral boss: a low dome with a raised rope spiral (1.6 turns, tightening inward) on the bark at p, facing n."""
    rng = random.Random(seed)
    n = Vector(n).normalized()
    e1 = n.orthogonal().normalized()
    e1 = Matrix.Rotation(rng.uniform(0, 6.28), 3, n) @ e1
    e2 = n.cross(e1) * cw
    base = p - n * 0.35 * size
    res = bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1.0)
    for v in res["verts"]:
        q = Vector(v.co)
        v.co = U.bl(base + (e1 * q.x + e2 * q.y) * size * 1.1 + n * (q.z * size * 0.55))
    for f in {f for v in res["verts"] for f in v.link_faces}:
        f.material_index = M_BARK
    ctrl = []
    N = 22
    for k in range(N + 1):
        t = k / N
        ang = t * 1.6 * 2 * math.pi
        rad = size * (1.0 - 0.82 * t)
        q = base + (e1 * math.cos(ang) + e2 * math.sin(ang)) * rad + n * (size * (0.42 + 0.18 * t))
        ctrl.append((*q, size * (0.36 - 0.2 * t)))
    ROPE[0] = False
    Bd.tube(bm, Bd.resample(Bd.round_samples(ctrl, 3), 0.55), sides=8, seed=seed, gd=0.0, twist=0.0, bulge=0.0)
    ROPE[0] = True


def strata_boulder(bm, c, r, yaw, seed, strata):
    """Mauve strata boulder: 2-3 stacked layers, each a little narrower, chamfered ledges between them, a domed top.
    Faces facing up on the top layer (and the ledges) are moss. `strata` vertex layer alternates 0 / 1 per layer."""
    rng = random.Random(seed)
    m = 11
    nl = 2 if r < 2.8 else 3
    H = r * rng.uniform(0.95, 1.25)
    ys = [-0.4] + [H * (k + 1) / nl for k in range(nl)]
    jit = [[rng.uniform(0.82, 1.12) for _ in range(m)] for _ in range(nl)]
    ell = rng.uniform(0.75, 0.95)
    R = Matrix.Rotation(math.radians(yaw), 3, "Y")

    def ring(y, rad, j, lay):
        out = []
        for k in range(m):
            a = 2 * math.pi * k / m
            q = Vector((math.cos(a) * rad * j[k], y, math.sin(a) * rad * j[k] * ell))
            v = bm.verts.new(U.bl(c + R @ q))
            v[strata] = lay % 2
            out.append(v)
        return out
    rings = []
    for k in range(nl):
        rk = r * (1.0 - 0.17 * k)
        y0, y1 = ys[k], ys[k + 1]
        lift = 0.0 if k == 0 else 0.15
        rings.append(ring(y0 + lift, rk * 0.97, jit[k], k))
        rings.append(ring(y0 + (y1 - y0) * 0.5, rk * 1.03, jit[k], k))
        rings.append(ring(y1 - 0.35, rk * 0.98, jit[k], k))
        rings.append(ring(y1, rk * 0.86, jit[k], k))          # chamfer onto the ledge
    top = rings[-1]
    cap = ring(ys[-1] + 0.45, r * (1.0 - 0.17 * (nl - 1)) * 0.55, jit[-1], nl - 1)
    rings.append(cap)
    fs = []
    for A, Bq in zip(rings, rings[1:]):
        for k in range(m):
            fs.append(bm.faces.new((A[k], A[(k + 1) % m], Bq[(k + 1) % m], Bq[k])))
    tip = bm.verts.new(U.bl(c + Vector((0, ys[-1] + 0.65, 0))))
    tip[strata] = (nl - 1) % 2
    for k in range(m):
        fs.append(bm.faces.new((cap[k], cap[(k + 1) % m], tip)))
    fs.append(bm.faces.new(rings[0][::-1]))
    for f in fs:
        f.material_index = M_ROCK
    bmesh.ops.recalc_face_normals(bm, faces=fs)
    for f in fs:
        if f.normal.z > 0.62 and U.lv(f.calc_center_median()).y > ys[1] - 0.2:
            f.material_index = M_MOSS
    return fs


def rosette_clump(bm, c, size, seed):
    """Curled leaf rosette on the paving with two l2_blossom blossoms."""
    rng = random.Random(seed)
    up = Vector((0, 1, 0))
    for i in range(6):
        ang = 2 * math.pi * i / 6 + rng.uniform(-0.3, 0.3)
        d = Vector((math.cos(ang), 0.55, math.sin(ang)))
        U.leaf2(bm, c + Vector((0, 0.3, 0)), d, up, length=rng.uniform(3.4, 4.4) * size, width=2.3 * size,
                thick=0.55, mat=M_LEAF, curl=0.55)
    for j in range(2):
        o = c + Vector((rng.uniform(-0.8, 0.8), 1.4 + 0.3 * j, rng.uniform(-0.8, 0.8)))
        B.blossom(bm, Vector((o.x, -o.z, o.y)), B.LARGE * (1.0 + 0.2 * j), normal=(rng.uniform(-.3, .3), rng.uniform(-.3, .3), 1),
                  spin=rng.uniform(0, 6), petal=M_PETAL, centre=M_CREAM)


def dress_ok(q, kd, pts):
    """A dress / knot point is out of every route, below every crest band, off the deck and the hall."""
    if q.y < 0.05:
        return True
    if RH.keep_out(q, 0.0):
        return False
    t = RH.band_top(kd, pts, q, half=4.2)
    if t is not None and q.y > t - 0.15 and math.hypot(q.x, q.z) > 19.3:
        return False
    rr = math.hypot(q.x, q.z)
    if 7.8 < rr < 19.5 and 25.0 < q.y < 31.5 and not 92 < S.brg(q) < 178:
        return False
    return True


def drop_bad_islands(bm, kd, pts, only_dress=True):
    """Delete every connected dress island (leaf / petal / cream; or any island if not only_dress) with a vertex that
    fails dress_ok. Returns the number of islands removed."""
    bm.faces.ensure_lookup_table()
    seen, removed = set(), 0
    for f0 in bm.faces:
        if f0 in seen or (only_dress and f0.material_index == M_BARK):
            continue
        isl, stack = set(), [f0]
        while stack:
            f = stack.pop()
            if f in isl:
                continue
            isl.add(f)
            stack += [g for e in f.edges for g in e.link_faces if g not in isl and not (only_dress and g.material_index == M_BARK)]
        seen |= isl
        if any(not dress_ok(U.lv(v.co), kd, pts) for f in isl for v in f.verts):
            bmesh.ops.delete(bm, geom=list(isl), context="FACES")
            removed += 1
    return removed


def bearing_group(c):
    b = S.brg(c)
    return "L2_HR2_Roots_E" if 40 <= b < 165 else ("L2_HR2_Roots_W" if 165 <= b < 300 else "L2_HR2_Roots_N")


# ---------------------------------------------------------------- build everything
ROOT_GROUP = {"SE": "L2_HR2_Roots_E", "SW": "L2_HR2_Roots_W", "NW": "L2_HR2_Roots_N", "NE": "L2_HR2_Roots_N"}
KNOT_EXTRA = []     # (x, y, z) junctions added by hand after the camera reviews
STATS = {}


def components():
    """-> list of (group, name, bm). Every bm in lobby->Blender coords with uv / band / groove / uvok layers."""
    ns = NS
    ns["PARTS_BM"].clear()
    CAP.clear()
    RH.HOOP_FOOT.clear()
    kd, pts = RH.walk_tree()
    smps = ns["great_roots"]()
    out = []
    for nm, (bm, band) in ns["PARTS_BM"].items():
        ns["clamp_all"](bm, band, kd, pts)
        out.append((ROOT_GROUP[nm], "GreatRoot_" + nm, bm))
    # NE tail floor (flat crest over the open SE sector), as in the blockout main()
    bm = bmesh.new()
    U.layers(bm)
    for b in ns["COLL"]["boxes"]:
        if b["name"].startswith("RootNE_GapFloor"):
            cf = b["cframe"]
            Rm = Matrix(((cf[3], cf[4], cf[5]), (cf[6], cf[7], cf[8]), (cf[9], cf[10], cf[11])))
            res = bmesh.ops.create_cube(bm, size=1.0)
            for v in res["verts"]:
                q = Vector((v.co.x * 6.8, v.co.z * 2.5, v.co.y * (b["size"][2] + 0.6)))
                v.co = U.bl(Vector(cf[:3]) + Rm @ q - Vector((0, 0.01, 0)))
    out.append(("L2_HR2_Roots_N", "GreatRoot_NE_TailFloor", bm))
    ns["hoops_and_secondaries"](smps, kd, pts)
    ns["buttresses"](smps)
    ns["trunk"]()
    ns["deck_brackets"](smps)
    ns["blob"] = _blob
    BLOBS.clear()
    ns["foot_ring"]([], [], kd, pts)
    for name, bm, keys in CAP:
        U.layers(bm)
        for f in bm.faces:
            f.material_index = KEY_MI[keys[f.material_index]] if f.material_index < len(keys) else M_BARK
        if name in ("Trunk", "DeckBrackets") or name.startswith(("Shoulder_", "Buttress_SE_Open")):
            g = "L2_HR2_Trunk"
        elif name.startswith("FootRing"):
            continue                                   # replaced below (strata boulders, rosettes)
        else:
            vs = [U.lv(v.co) for v in bm.verts]
            low = [q for q in vs if q.y < 3.0] or vs
            g = bearing_group(sum(low, Vector()) / len(low))
        out.append((g, name, bm))
    # ---- foot ring: strata boulders where the blockout placed its boulders, rosettes where it placed its clumps
    bm = bmesh.new()
    U.layers(bm)
    strata = bm.verts.layers.float.new("strata")
    boulders = [(c, sc, yaw) for c, sc, yaw, sub, mi in BLOBS if sub == 2]
    clumps = [c for c, sc, yaw, sub, mi in BLOBS if sub == 1 and mi == 1]
    boulders.sort(key=lambda b: -b[1][0])
    nb = 0
    for i, (c, sc, yaw) in enumerate(boulders[:14]):
        strata_boulder(bm, Vector((c.x, 0.0, c.z)), sc[0] * 0.95, yaw, 900 + i, strata)
        nb += 1
    for i, c in enumerate(clumps[:16]):
        rosette_clump(bm, Vector((c.x, 0.0, c.z)), 0.85, 950 + i)
    STATS["foot_ring"] = dict(boulders=nb, rosettes=min(16, len(clumps)))
    out.append(("L2_HR2_FootRing", "FootRing", bm))
    # ---- vines and rosettes on the great roots (pass-6 lists, host root -> its part)
    for host in ("SE", "SW", "NW", "NE"):
        bm = bmesh.new()
        U.layers(bm)
        keep = list(RH.VINES)
        RH.VINES[:] = [v for v in keep if v[0] == host]
        RH.vines(bm, {host: smps[host]}, kd, pts)
        RH.VINES[:] = keep
        smp = smps[host]
        crest_n = sum(1 for d in smp if d["crest"])
        for n, (h, frac, side, size) in enumerate(RH.ROSETTES):
            if h != host:
                continue
            p, lat, t = Bd.side_point(smp, int(frac * crest_n), side, drop=0.45)
            U.rosette(bm, p + lat * 0.6, (lat + Vector((0, 0.25, 0))).normalized(), size=size * 1.1, seed=600 + n)
        out.append((ROOT_GROUP[host], "Vines_" + host, bm))
    # ---- swirl bosses where hoops, drapes, secondaries and buttresses meet a great root, + hand-placed ones
    bark_bms = [bm for g, nm, bm in out if nm.startswith("GreatRoot_")]
    bvh = bvh_bm(bark_bms + [bm for g, nm, bm in out if nm.startswith(("Buttress", "Hoop", "Drape", "Secondary", "Trunk"))])
    anchors = []
    for rec in RH.HOOP_FOOT:
        cl = rec["centre_line"]
        for p in (cl[0], cl[-1]):
            if p[1] > 2.0:
                anchors.append(Vector(p))
    for nm, cl in NS["BUTTRESS_CTRL"].items():
        anchors.append(Vector(cl[-1][:3]))
    anchors += [Vector(p) for p in KNOT_EXTRA]
    placed = []
    for i, a in enumerate(anchors):
        out_d = Vector((a.x, 0, a.z)).normalized() if math.hypot(a.x, a.z) > 1 else Vector((0, 0, 1))
        best = None
        for d in (out_d + Vector((0, 0.35, 0)), out_d, out_d + Vector((0, -0.4, 0)), Vector((0, 0, 1)), Vector((0, 1, 0))):
            d = d.normalized()
            hit = bvh.ray_cast(a + d * 14.0, -d, 14.0)
            if hit[0] is not None and (hit[0] - a).length < 7.0:
                best = hit
                break
        if best is None or any((best[0] - q).length < 7.0 for q in placed):
            continue
        p, n = best[0], best[1]
        tmp = bmesh.new()
        U.layers(tmp)
        swirl(tmp, p, n, 2.4 + 0.25 * (i % 3), 1300 + i, cw=1 if i % 2 else -1)
        if p.y > 1.5 and all(dress_ok(U.lv(v.co), kd, pts) for v in tmp.verts):
            out.append((bearing_group(p), f"Knot_{i:02d}", tmp))
            placed.append(p)
        else:
            tmp.free()
    STATS["swirl_knots"] = len(placed)
    # ---- clear dress from every route
    for g, nm, bm in out:
        if nm.startswith(("Vines", "FootRing")):
            r = drop_bad_islands(bm, kd, pts)
            STATS.setdefault("dress_islands_removed", {})[nm] = r
    return out, kd, pts


def build_full():
    """All components -> one painted, tagged object; returns its bmesh (cached by build_part)."""
    comps, kd, pts = components()
    obs = []
    for gi, (g, nm, bm) in enumerate(comps):
        grp = bm.faces.layers.int.get("grp") or bm.faces.layers.int.new("grp")
        for f in bm.faces:
            f[grp] = GROUPS.index(g)
        U.layers(bm)
        if not bm.verts.layers.float.get("strata"):
            bm.verts.layers.float.new("strata")
        if len(bm.faces):
            obs.append(C.obj_from_bm(f"L2_HR2_All_{gi:02d}", bm, [], sharp=40))
    bpy.context.view_layer.update()
    M._select_only(obs)
    bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = "L2_HR2_All"
    C.BUILT[:] = [ob]
    print('[hrc] joined', len(ob.data.polygons), 'faces; painting', flush=True)
    paint(ob)
    print('[hrc] checks', flush=True)
    checks(ob, kd, pts)
    keep = bmesh.new()
    keep.from_mesh(ob.data)
    return keep


def paint(ob):
    me = ob.data
    mi = lambda k: (lambda p: p.material_index == k)
    present = {p.material_index for p in me.polygons}
    for k, ramp, kw in ((M_BARK, BARK, dict(z0=-2.0, z1=36.0, ao=0.5, ao_dist=7.0)), (M_TIMBER, TIMBER, dict(ao=0.3)),
                        (M_LEAF, U.LEAF, dict(ao=0.25)), (M_ROCK, ROCK, dict(ao=0.35)), (M_MOSS, MOSS, dict(ao=0.2)),
                        (M_CREAM, ("#FFE9C8", "#F6CFA4", "#E0B090"), dict(ao=0.0)), (M_PETAL, B.PETAL_RAMP, dict(ao=0.0))):
        if k in present:
            C.paint(ob, *ramp, faces=mi(k), **kw)
    bandv = me.attributes["band"].data
    strat = me.attributes["strata"].data
    worn, mauve = U.hexv(WORN), U.hexv(MAUVE)
    vmat = {}
    for p in me.polygons:
        for v in p.vertices:
            vmat[v] = p.material_index

    def fn(q, vi, c):
        k = vmat.get(vi)
        if k == M_ROCK:
            return c * (1.07 if strat[vi].value > 0.5 else 0.93)
        if k != M_BARK:
            return None
        w = bandv[vi].value
        if q.y < 14.0:
            c = c.lerp(mauve, 0.55 * (1 - q.y / 14.0) ** 1.2)
        if w > 0.02:
            c = c.lerp(worn, 0.82 * w)
        return c
    U.tint_corners(ob, fn)
    U.GROOVE = GROOVE
    U.groove_paint(ob, amount=0.75, lift=0.14)
    bark = mi(M_BARK)
    M.cavity(ob, amount=0.3, faces=bark, dist=1.1)
    M.foot_stain(ob, height=3.5, amount=0.3, faces=bark)
    M.foot_stain(ob, height=2.0, amount=0.25, faces=mi(M_ROCK))
    B.paint(ob, M_PETAL, M_CREAM)
    M.assign_map(ob, {k: v for k, v in MAT_NAME.items() if any(p.material_index == k for p in me.polygons)})


# ---------------------------------------------------------------- self-checks (collision is fixed)
def checks(ob, kd, pts):
    me = ob.data
    mw = ob.matrix_world
    vs = [U.lv(mw @ v.co) for v in me.vertices]
    bark_p = [p for p in me.polygons if p.material_index == M_BARK]
    bvh = BVHTree.FromPolygons(vs, [list(p.vertices) for p in bark_p])
    bvh_all = BVHTree.FromPolygons(vs, [list(p.vertices) for p in me.polygons])
    coll = NS["COLL"]["boxes"]
    btp = NS["box_top_points"]
    res = dict(tris={})
    # 1. walkable crests: every walk box top vs the bark surface under it (ray from 5.5 above, as the blockout)
    rows = []
    for b in coll:
        if b["group"] != "walk":
            continue
        for fu, tag in (((0.0,), "centre"), ((-0.7, -0.35, 0.35, 0.7), "across")):
            for p in btp(b, fu=fu, fv=(-0.5, -0.25, 0.0, 0.25, 0.5)):
                if math.hypot(p.x - S.axis(p.y).x, p.z) < 8.3 or RH.in_toe_box(p, margin=1.4):
                    continue
                hit = bvh.ray_cast(p + Vector((0, 5.5, 0)), Vector((0, -1, 0)), 8.5)
                d = hit[0].y - p.y if hit[0] is not None else -3.0
                rows.append((tag, d, b["name"], [round(v, 2) for v in p]))
    cen = [r for r in rows if r[0] == "centre"]
    worst_c = max(cen, key=lambda r: abs(r[1]))
    worst_up = max(rows, key=lambda r: r[1])
    worst_dn = min(rows, key=lambda r: r[1])
    res["crest_centre_worst_abs_dev"] = [round(worst_c[1], 3), worst_c[2], worst_c[3]]
    res["crest_max_bark_above_top"] = [round(worst_up[1], 3), worst_up[2], worst_up[3]]
    res["crest_max_below_top_7wide"] = [round(worst_dn[1], 3), worst_dn[2], worst_dn[3]]
    res["crest_points_centre_over_0.5"] = sum(1 for r in cen if abs(r[1]) > 0.5)
    res["crest_points_any_above_0.5"] = sum(1 for r in rows if r[1] > 0.5)
    res["crest_points"] = len(rows)
    per = {}
    for tag, d, nm, p in cen:
        k = nm.split("_")[0]
        per[k] = max(per.get(k, 0.0), abs(d))
    res["crest_centre_worst_per_root"] = {k: round(v, 3) for k, v in per.items()}
    # 2. hall passage: nothing (any material) below floor + 13 over |x| <= 7, z -52..54
    hall = [q for q in vs if abs(q.x) < S.NS_X and -52 < q.z < 54 and q.y < S.floor_y(q.x, q.z) + S.NS_CLEAR]
    res["hall_vertices_inside"] = len(hall)
    mn = 1e9
    for xi in range(-14, 15):
        for zi in range(-52, 55):
            x = xi * 0.5
            hit = bvh_all.ray_cast(Vector((x, S.floor_y(x, zi) + 0.05, zi)), Vector((0, 1, 0)), 60.0)
            if hit[0] is not None:
                mn = min(mn, hit[3])
    res["hall_min_headroom"] = round(mn, 2)
    # 3. east-west way headroom (2.5 either side of the route, toe steps exempt)
    mn2 = 1e9
    for a, b in zip(Bd.EW_ROUTE, Bd.EW_ROUTE[1:]):
        L = (b - a).length
        t = (b - a).normalized()
        lat = Vector((-t.z, 0, t.x))
        for k in range(int(L) + 1):
            for u in (-2.5, 0.0, 2.5):
                p = a + t * k + lat * u
                if RH.in_toe_box(Vector((p.x, 1.0, p.z)), margin=0.6):
                    continue
                hit = bvh_all.ray_cast(Vector((p.x, 0.05, p.z)), Vector((0, 1, 0)), 60.0)
                if hit[0] is not None:
                    mn2 = min(mn2, hit[3])
    res["ew_min_headroom"] = round(mn2, 2)
    # 4. nothing rises > 0.5 above stair treads / pool slabs; nothing inside a stair / cascade box (0.5 shrunk)
    above = {"stair": 0.0, "cascade": 0.0}
    inside = {"stair": 0, "cascade": 0}
    for b in coll:
        g = b["group"]
        if g not in above:
            continue
        for p in btp(b, fu=(-0.8, -0.4, 0.0, 0.4, 0.8), fv=(-0.8, -0.4, 0.0, 0.4, 0.8)):
            hit = bvh_all.ray_cast(p + Vector((0, 5.5, 0)), Vector((0, -1, 0)), 5.5)
            if hit[0] is not None:
                above[g] = max(above[g], hit[0].y - p.y)
        cf = b["cframe"]
        c = Vector(cf[:3])
        Rm = Matrix(((cf[3], cf[4], cf[5]), (cf[6], cf[7], cf[8]), (cf[9], cf[10], cf[11])))
        Ri = Rm.transposed()
        hs = Vector(b["size"]) / 2 - Vector((0.5, 0.5, 0.5))
        for q in vs:
            if (q - c).length > max(b["size"]) + 1:
                continue
            l = Ri @ (q - c)
            if abs(l.x) < hs.x and abs(l.y) < hs.y and abs(l.z) < hs.z:
                inside[g] += 1
    res["max_above_stair_tread"] = round(above["stair"], 3)
    res["max_above_pool_or_slab"] = round(above["cascade"], 3)
    res["vertices_inside_stair_boxes"] = inside["stair"]
    res["vertices_inside_cascade_boxes"] = inside["cascade"]
    # 5. deck: no root between the planks and 31.5 over the deck ring (open SE sector and trunk excepted)
    deck = [q for q in vs if 8.6 < math.hypot(q.x - S.axis(q.y).x, q.z) < 18.9 and 26.1 < q.y < 31.0
            and not 92 < S.brg(q) < 178]
    res["vertices_in_deck_volume"] = len(deck)
    if deck:
        res["deck_examples"] = [[round(v, 1) for v in q] for q in deck[:: max(1, len(deck) // 5)]]
    use = {}
    for p in me.polygons:
        for k in p.edge_keys:
            use[k] = use.get(k, 0) + 1
    res["closed_mesh_boundary_edges"] = sum(1 for k, n in use.items() if n == 1)
    grp = me.attributes["grp"].data
    for gi, g in enumerate(GROUPS):
        res["tris"][g] = sum(len(p.vertices) - 2 for p in me.polygons if grp[p.index].value == gi)
    res["tris_total"] = sum(res["tris"].values())
    res.update(STATS)
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, "checks.json"), "w") as f:
        json.dump(res, f, indent=1)
    print("[hrc checks]", json.dumps(res, indent=1))
    CHECKS.update(res)


CHECKS = {}
_CACHE = {}


def build_part(name):
    if "bm" not in _CACHE:
        _CACHE["bm"] = build_full()
        for o in list(C.BUILT):
            me = o.data
            bpy.data.objects.remove(o)
            bpy.data.meshes.remove(me)
        C.BUILT.clear()
    bm = _CACHE["bm"].copy()
    gl = bm.faces.layers.int.get("grp")
    gi = GROUPS.index(name)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f[gl] != gi], context="FACES")
    ob = C.obj_from_bm(name, bm, [], sharp=40)
    ca = ob.data.color_attributes
    ca.active_color = ca.get(C.VC_ATTR)
    ca.render_color_index = ca.find(C.VC_ATTR)
    for nm in ("band", "uvok", "grp", "strata", "hoop", "top"):
        if nm in ob.data.attributes:
            ob.data.attributes.remove(ob.data.attributes[nm])
    return ob


FEAT = ("Heartroot lower tree pass 12 (HT7 paint-over on the massing blockout): rope-grooved great roots, hoops, "
        "buttresses, trunk braid, swirl knots, vines, strata boulders. Lobby-local, tree-centre pivot.")
PIV = "tree centre on the plaza surface (lobby local 0,0,0), shared with L2_HR_Stair/Cascade/Deck"
SHEET = {"L2_HR2_Roots_W": ((-30, 12), (150, 12)), "L2_HR2_Roots_E": ((30, 12), (210, 12)),
         "L2_HR2_Roots_N": ((330, 12), (150, 12)), "L2_HR2_Trunk": ((20, 15), (200, 15)),
         "L2_HR2_FootRing": ((20, 30), (200, 30))}

if os.environ.get("HRC_DEV"):
    C.reset()
    _CACHE["bm"] = build_full()
else:
    done = []
    for g in GROUPS:
        if ONLY and g != ONLY:
            continue
        parts = M.run(g, lambda g=g: build_part(g), budget=PART_MAX, feature=FEAT, pivot=PIV, sheet=SHEET[g])
        done.append((g, {o.name: C.tris(o) for o in parts}))
    tot = sum(sum(d.values()) for _, d in done)
    print("[hrc parts]", json.dumps(done), "total", tot)
    with open(os.path.join(OUT, "parts.json"), "w") as f:
        json.dump(dict(parts=dict(done), total=tot, checks=CHECKS), f, indent=1)
    assert ONLY or tot <= TOTAL_MAX, f"lower tree {tot} tris > {TOTAL_MAX}"
