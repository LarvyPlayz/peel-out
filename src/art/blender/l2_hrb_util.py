"""Helpers for the heartroot_b family (Great Peel, deck, hut, pods, bunch). Studs in, metres out (C.s)."""
import math, os
import bpy, bmesh
from mathutils import Vector, Matrix
import common as C

BLENDER_FRONT = Vector((0, -1, 0))


# ---------------------------------------------------------------- curves
def bezier(p0, p1, p2, p3, n, include_start=True):
    p0, p1, p2, p3 = map(Vector, (p0, p1, p2, p3))
    out = []
    for i in range(0 if include_start else 1, n + 1):
        t = i / n
        a = 1 - t
        out.append(p0 * a ** 3 + p1 * 3 * a * a * t + p2 * 3 * a * t * t + p3 * t ** 3)
    return out


def spiral(start, d, up, R0, turns, n, tighten=0.6):
    """Points continuing from `start` heading along d, bending toward `up` and back over itself (a tightening spiral)."""
    d, up = Vector(d).normalized(), Vector(up).normalized()
    total = turns * 2 * math.pi
    p, out = Vector(start), []
    for i in range(n):
        th = (i + 0.5) / n * total
        R = R0 * (1 - tighten * (i + 0.5) / n)
        p = p + (d * math.cos(th) + up * math.sin(th)) * R * total / n
        out.append(p.copy())
    return out


# ---------------------------------------------------------------- loft
def loft(bm, spine, width, thick, side0, cup=None, bank=None, sides=12, mat_top=0, mat_bot=1, p=0.65, ribs=0.0,
         cap0=True, cap1=True):
    """Ribbon/tongue along `spine` (studs). Cross-section: a lens `width` x `thick` (lists per point), top cupped by
    cup[i] studs at the edges, banked bank[i] rad about the tangent. side0: the ribbon's sideways direction.
    The top half (mat_top) faces U = T x S. ribs > 0 ripples the bottom (peel ribs). Returns faces."""
    n = len(spine)
    pts = [Vector(q) for q in spine]
    side0 = Vector(side0).normalized()
    cup = cup or [0.0] * n
    bank = bank or [0.0] * n
    rings = []
    for i in range(n):
        T = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        S = (side0 - T * side0.dot(T)).normalized()
        S = Matrix.Rotation(bank[i], 3, T) @ S
        U = T.cross(S)
        ring = []
        for k in range(sides):
            u = 2 * math.pi * k / sides
            cu, su = math.cos(u), math.sin(u)
            x = math.copysign(abs(cu) ** p, cu) * width[i] / 2
            y = math.copysign(abs(su) ** 0.8, su) * thick[i] / 2
            if su < 0 and ribs:
                y -= ribs * thick[i] * (0.5 + 0.5 * math.cos(6 * u)) * abs(su)
            y += cup[i] * (x / max(width[i] / 2, 1e-6)) ** 2
            ring.append(bm.verts.new(C.s(1) * (pts[i] + S * x + U * y)))
        rings.append(ring)
    faces = []
    for i in range(n - 1):
        for k in range(sides):
            k1 = (k + 1) % sides
            f = bm.faces.new((rings[i][k], rings[i][k1], rings[i + 1][k1], rings[i + 1][k]))
            um = 2 * math.pi * (k + 0.5) / sides
            f.material_index = mat_top if math.sin(um) > 0 else mat_bot
            faces.append(f)
    for ring, use, first in ((rings[0], cap0, True), (rings[-1], cap1, False)):
        if not use:
            continue
        f = bm.faces.new(ring[::-1] if first else ring)
        f.material_index = mat_bot
        res = bmesh.ops.triangulate(bm, faces=[f])
        faces += res["faces"]
    return faces


# ---------------------------------------------------------------- shared props
def pod(bm, top, height, radius, seg=8, mat_cap=0, glass_bm=None, mat_glass=0, finial=True, stem=0.0, seed=0):
    """Lantern-pod hanging from `top` (studs): optional stem, timber cap (flared, with a little curled finial) over an
    onion/seed-shaped glass body that tapers to a drip point. Cap faces go into bm, glass into glass_bm (or bm)."""
    tx, ty, tz = top
    gb = glass_bm or bm
    z = tz
    if stem > 0:
        C.sweep(bm, [Vector((tx, ty, z)) * C.STUD, Vector((tx, ty, z - stem)) * C.STUD], [C.s(0.35), C.s(0.35)],
                sides=5, mat=mat_cap)
        z -= stem
    cap_h = height * 0.22
    rc = radius * 0.62
    # cap: little knob, flared bell, rolled lip
    prof = [(0, z + 0.3), (rc * 0.8, z + 0.02), (rc * 1.12, z - cap_h * 0.65),
            (rc * 1.12, z - cap_h), (rc * 0.7, z - cap_h * 1.05), (0, z - cap_h * 1.05)]
    C.lathe(bm, [(C.s(r), C.s(q)) for r, q in prof], seg, mat=mat_cap,
            warp=lambda v, k, i: v + Vector((C.s(tx), C.s(ty), 0)))
    gz = z - cap_h * 0.95
    gh = height - cap_h * 0.95 - (0.5 if finial else 0)
    # onion: narrow shoulder, fat belly low-middle, pointed drip
    body = [(0, 0.0), (rc * 0.8, 0.02), (radius, 0.36), (radius * 0.86, 0.66), (radius * 0.48, 0.86), (0, 1.0)]
    C.lathe(gb, [(C.s(r), C.s(gz - t * gh)) for r, t in body], seg, mat=mat_glass, phase=math.pi / seg,
            warp=lambda v, k, i: v + Vector((C.s(tx), C.s(ty), 0)))
    if finial:  # tiny timber drop under the point
        fz = gz - gh
        C.lathe(bm, [(0, C.s(fz + 0.15)), (C.s(0.32), C.s(fz - 0.15)), (C.s(0.22), C.s(fz - 0.45)), (0, C.s(fz - 0.6))],
                4, mat=mat_cap, warp=lambda v, k, i: v + Vector((C.s(tx), C.s(ty), 0)))
    # cap lid edge: close the glass top under the cap (glass ring at rc*0.8 sits inside the cap) -> cap the glass
    return gz - gh


def lantern(bm, glow_bm, top, r=0.9, h=2.0, ring=True, mat=0, mat_glass=0, panels=6):
    """Lantern-pod (pass5, S09_r1 bottom row): bronze ring on top, flared bronze cap with a knob, cream glass bulb in
    `panels` soft lobes (into glow_bm) and a bronze drop finial. `top` = hang point (studs). ~240 tris. Returns the
    bottom of the finial (z)."""
    tx, ty, tz = top
    off = lambda v, k, i: v + Vector((C.s(tx), C.s(ty), 0))
    z = tz
    if ring:   # hanging ring in the XZ plane, then the cap below it
        C.torus(bm, C.s(0.36 * r / 0.9), C.s(0.11), seg=6, sides=4, center=(C.s(tx), C.s(ty), C.s(z - 0.36)), mat=mat)
        z -= 0.7
    rc = r * 0.7
    C.lathe(bm, [(0, C.s(z + 0.16)), (C.s(0.22), C.s(z + 0.12)), (C.s(rc * 0.62), C.s(z - 0.05)), (C.s(rc * 0.98), C.s(z - 0.3)),
                 (C.s(rc * 1.18), C.s(z - 0.58)), (C.s(rc * 0.95), C.s(z - 0.66)), (0, C.s(z - 0.52))], 8, mat=mat, warp=off,
            phase=math.pi / 8)   # domed bell with a flared rim
    gz = z - 0.45
    seg = 2 * panels
    prof = [(0, 0.0), (0.55, 0.05), (0.9, 0.3), (0.95, 0.55), (0.62, 0.85), (0, 1.0)]
    lobe = lambda v, k, i: off(v if k % 2 == 0 or i in (0, len(prof) - 1) else Vector((v.x * 0.88, v.y * 0.88, v.z)), k, i)
    C.lathe(glow_bm, [(C.s(a * r), C.s(gz - b * h)) for a, b in prof], seg, mat=mat_glass, warp=lobe)
    bz = gz - h
    C.lathe(bm, [(0, C.s(bz + 0.25)), (C.s(r * 0.42), C.s(bz + 0.12)), (C.s(0.2), C.s(bz - 0.3)), (0, C.s(bz - 0.6))], 6,
            mat=mat, warp=off)
    return bz - 0.6


def panel_paint(glow_ob, centres, panels=6, hexc="#FFC48E", amount=0.55):
    """Glass panel lines: the lobe valleys of every lantern bulb (centres = plan (x, y) studs) glow a deeper peach."""
    me = glow_ob.data
    col = me.color_attributes[C.VC_ATTR]
    t = C._srgb(hexc)
    for li, lp in enumerate(me.loops):
        co = me.vertices[lp.vertex_index].co / C.STUD
        cx, cy = min(centres, key=lambda c: (co.x - c[0]) ** 2 + (co.y - c[1]) ** 2)
        a = math.atan2(co.y - cy, co.x - cx) % (2 * math.pi)
        k = a / (2 * math.pi) * 2 * panels
        if abs(k - round(k)) < 0.2 and round(k) % 2 == 1 and math.hypot(co.x - cx, co.y - cy) > 0.15:
            c = Vector(col.data[li].color[:3])
            col.data[li].color = (*c.lerp(t, amount), 1.0)
    me.update()


def leaf(bm, base, d, length, width, mat=0, droop=0.35, curl_up=True, n=6):
    """Peel-shaped faceted leaf (thick lens) from `base` along d, drooping, tip curling up."""
    d = Vector(d).normalized()
    side = Vector((-d.y, d.x, 0)).normalized() if abs(d.z) < 0.95 else Vector((1, 0, 0))
    down = Vector((0, 0, -1))
    b = Vector(base)
    pts = bezier(b, b + d * length * 0.35 + down * length * droop * 0.2, b + d * length * 0.75 + down * length * droop,
                 b + d * length + Vector((0, 0, length * (0.15 if curl_up else -0.3))), n)
    nn = len(pts)
    wid = [max(0.6, width * math.sin(math.pi * (0.12 + 0.82 * i / (nn - 1)))) for i in range(nn)]
    th = [max(0.6, 0.7 * (1 - 0.4 * i / (nn - 1))) for i in range(nn)]
    cup = [0.35 * width * math.sin(math.pi * i / (nn - 1)) for i in range(nn)]
    return loft(bm, pts, wid, th, side, cup=cup, sides=6, mat_top=mat, mat_bot=mat, p=0.8)


def hex_lerp(a, b, t):
    ca, cb = C._srgb(a), C._srgb(b)
    c = ca.lerp(cb, t)
    return "#" + "".join(f"{int(round(min(max(x, 0), 1) * 255)):02X}" for x in c)


def tint(hexstr, k):
    c = C._srgb(hexstr) * k
    return "#" + "".join(f"{int(round(min(max(x, 0), 1) * 255)):02X}" for x in c)


# ---------------------------------------------------------------- renders
def render_free(name, cam_loc, target, lens=35.0, size=1024, sun_dir=(-0.5, -0.6, 0.55), ortho=None, fill=0.0):
    """Extra perspective render with the sheet lighting but no ground plane (for views from below).
    cam_loc/target in studs. fill > 0 adds a warm bounce light from below (sunlit plaza). Writes assets/preview/<name>.png."""
    scene = bpy.context.scene
    temp = []
    sun_d = bpy.data.lights.new("FreeSun", "SUN")
    sun_d.color = C.hex_to_linear("#FFE2C2")
    sun_d.energy = 3.4
    sun_d.angle = math.radians(5)
    sun = bpy.data.objects.new("FreeSun", sun_d)
    scene.collection.objects.link(sun)
    sun.rotation_euler = (-Vector(sun_dir).normalized()).to_track_quat("-Z", "Y").to_euler()
    temp.append(sun)
    if fill:
        fd = bpy.data.lights.new("FreeFill", "SUN")
        fd.color = C.hex_to_linear("#FFD8C4")
        fd.energy = fill
        fo = bpy.data.objects.new("FreeFill", fd)
        scene.collection.objects.link(fo)
        fo.rotation_euler = Vector((0.2, 0.5, 1.0)).to_track_quat("-Z", "Y").to_euler()  # shines upward
        temp.append(fo)
    world = bpy.data.worlds.new("FreeWorld")
    if world.node_tree is None:
        world.use_nodes = True
    bgn = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bgn.inputs["Color"].default_value = (*C.hex_to_linear("#B9B6E0"), 1.0)
    bgn.inputs["Strength"].default_value = 1.0
    scene.world = world
    scene.render.engine = "BLENDER_EEVEE"
    scene.eevee.taa_render_samples = 64
    scene.render.resolution_x = scene.render.resolution_y = size
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    cam_d = bpy.data.cameras.new("FreeCam")
    if ortho:
        cam_d.type = "ORTHO"
        cam_d.ortho_scale = C.s(ortho)
    else:
        cam_d.lens = lens
    cam_d.clip_end = 2000
    cam = bpy.data.objects.new("FreeCam", cam_d)
    scene.collection.objects.link(cam)
    temp.append(cam)
    cam.location = Vector(cam_loc) * C.STUD
    cam.rotation_euler = (Vector(target) * C.STUD - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam
    scene.render.filepath = os.path.join(C.PREVIEW_DIR, name + ".png")
    bpy.ops.render.render(write_still=True)
    for ob in temp:
        bpy.data.objects.remove(ob)


def place(ob_list, dz=0.0, sx=1.0, sy=1.0, sz=1.0):
    """Scale about the origin then lift by dz studs (pivot stays at the origin)."""
    for ob in ob_list:
        for v in ob.data.vertices:
            v.co.x *= sx
            v.co.y *= sy
            v.co.z = v.co.z * sz + C.s(dz)
        ob.data.update()
    bpy.context.view_layer.update()


def extents():
    vs = [v.co for ob in C.BUILT for v in ob.data.vertices]
    lo = Vector([min(c[i] for c in vs) for i in range(3)]) / C.STUD
    hi = Vector([max(c[i] for c in vs) for i in range(3)]) / C.STUD
    return lo, hi


# ---------------------------------------------------------------- peel strip (Great Peel petals)
TOP_F = (0.93, 0.62, 0.28, 0.0, -0.28, -0.62, -0.93)
BOT_F = (-0.93, -0.55, -0.28, -0.12, 0.0, 0.12, 0.28, 0.55, 0.93)   # pass5: resolves one clear underside rib


def strip(bm, spine, side, width, thick, droop, crease, rib, svals, lay_s, lay_x, bank=None, lip=None):
    """Broad peel strip along `spine` (studs). Cross-section (16 verts): soft-creased top (mat 1), chamfered thickness
    band on each edge (mat 2), underside with a centre rib (mat 0); edges droop by droop[i]. Up-normal = side x T, so
    the top faces up where the spine runs outward; bank[i] (rad) rolls the section, + tilts the top toward `side`. Writes spine param / |lateral| into float layers lay_s, lay_x."""
    n = len(spine)
    side = Vector(side).normalized()
    rings = []
    for i in range(n):
        T = (spine[min(i + 1, n - 1)] - spine[max(i - 1, 0)]).normalized()
        S = (side - T * side.dot(T)).normalized()
        Up = S.cross(T)
        if bank:
            S, Up = S * math.cos(bank[i]) - Up * math.sin(bank[i]), Up * math.cos(bank[i]) + S * math.sin(bank[i])
        h, q, D = width[i] / 2, thick[i] / 2, droop[i]
        L = lip[i] if lip else 0.0
        bead = lambda f: L * min(1.0, max(0.0, (abs(f) - 0.62) / 0.31)) ** 1.5   # thick rolled rim lip (pass5)
        yt = lambda f: q * (1 - 0.3 * f * f) - D * f * f - crease[i] * math.exp(-(f / 0.22) ** 2) + bead(f)
        yb = lambda f: (-q * (1 - 0.3 * f * f) - D * f * f - 0.3 * bead(f)
                        - rib[i] * (math.exp(-(f / 0.15) ** 2) - 0.3 * math.exp(-((abs(f) - 0.28) / 0.1) ** 2)))
        prof = [(f, yt(f)) for f in TOP_F] + [(-1.0, (yt(-0.93) + yb(-0.93)) / 2)] + \
               [(f, yb(f)) for f in BOT_F] + [(1.0, (yt(0.93) + yb(0.93)) / 2)]
        ring = []
        for f, y in prof:
            v = bm.verts.new(C.s(1) * (spine[i] + S * f * h + Up * y))
            v[lay_s], v[lay_x] = svals[i], abs(f)
            ring.append(v)
        rings.append(ring)
    m = len(rings[0])
    mats = [1] * (len(TOP_F) - 1) + [2, 2] + [0] * (len(BOT_F) - 1) + [2, 2]
    for i in range(n - 1):
        for k in range(m):
            k1 = (k + 1) % m
            bm.faces.new((rings[i][k], rings[i][k1], rings[i + 1][k1], rings[i + 1][k])).material_index = mats[k]
    for ring, first in ((rings[0], True), (rings[-1], False)):
        f = bm.faces.new(ring[::-1] if first else ring)
        f.material_index = 0
        bmesh.ops.triangulate(bm, faces=[f])


def paint_by(ob, colour, faces=None, ao=0.35, ao_dist=4.0):
    """Vertex colour from colour(poly, loop_index, world_co_studs, normal) -> sRGB Vector, darkened by C.paint's
    ray-cast AO (no ground plane). Reuses C.paint for the occlusion: white paint with ao=1 gives v = 1 - 0.28*occ."""
    attr = C.paint(ob, "#FFFFFF", "#FFFFFF", "#FFFFFF", faces=faces, ao=1.0, ao_dist=ao_dist, ground=None, warm=0, cool=0)
    me = ob.data
    cn = me.corner_normals
    for p in me.polygons:
        if faces is not None and not faces(p):
            continue
        for li in p.loop_indices:
            occ = (1.0 - attr.data[li].color[0]) / 0.28
            co = me.vertices[me.loops[li].vertex_index].co / C.STUD
            c = colour(p, li, co, cn[li].vector.normalized())
            c = c.lerp(c * 0.72, ao * occ)
            attr.data[li].color = (*c, 1.0)
    me.update()


def ramp(t, cs, cm, cl):
    t = min(max(t, 0.0), 1.0)
    return cs.lerp(cm, t * 2) if t < 0.5 else cm.lerp(cl, (t - 0.5) * 2)
