"""W4_Peel: Kevin, the one you start as: a monkey with a broccoli haircut, earbuds, his PE kit and nothing going on behind the eyes. Rigid R15 pieces,
modelled in place (feet at y = 0, facing -z); src/tools/w3/Peel.luau holds the skeleton they hang on. Pieces are modelled in white and
tinted in Studio by material name (Shared/Skins), so one model gives many looks. Helpers here are shared with nana.py (the banana)."""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *

W, EYE, DARK = "#FFFFFF", "#FFFFFF", "#15100E"


def add(a, bm, mat, col=W, **kw):
    kw.setdefault("sharp", 70)
    kw.setdefault("grad", .12)
    a.add(bm, mat, col, **kw)


def base(a):
    a.ao, a.ao_amt, a.ground = .5, .45, False


def ell(c, r, rot=(0, 0, 0), sub=3):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
    bmesh.ops.transform(bm, matrix=T(c, rot, r if hasattr(r, "__len__") else (r, r, r)), verts=bm.verts[:])
    return bm


def cap(a, b, ra, rb, n=8, sides=14):
    """Capsule from a to b with round ends that reach past the joints, so a bent limb never opens a gap."""
    a, b = V(a), V(b)
    d = (b - a).normalized()
    pts, rad = [], []
    for k in range(5):
        t = math.pi / 2 * k / 5
        pts.append(a - d * ra * math.cos(t))
        rad.append(max(ra * math.sin(t), .012))
    for k in range(n + 1):
        pts.append(a.lerp(b, k / n))
        rad.append(ra + (rb - ra) * k / n)
    for k in range(4, -1, -1):
        t = math.pi / 2 * k / 5
        pts.append(b + d * rb * math.cos(t))
        rad.append(max(rb * math.sin(t), .012))
    return tube(pts, rad, sides)


def blend(bms, vox=.06, smooth=5):
    """Melts overlapping shapes into one soft surface."""
    me = bpy.data.meshes.new("b")
    bm = bmesh.new()
    for b in bms:
        t = bpy.data.meshes.new("t")
        b.to_mesh(t)
        bm.from_mesh(t)
        bpy.data.meshes.remove(t)
        b.free()
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(me)
    ob = bpy.data.objects.new("b", me)
    bpy.context.scene.collection.objects.link(ob)
    m = ob.modifiers.new("r", "REMESH")
    m.mode, m.voxel_size, m.use_smooth_shade = "VOXEL", vox, True
    s = ob.modifiers.new("s", "SMOOTH")
    s.factor, s.iterations = .5, smooth
    out = bmesh.new()
    out.from_mesh(bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get())))
    bpy.data.objects.remove(ob)
    return out


def sneaker(a, HX):
    """Chunky high-top, centred on x = HX."""
    base(a)
    # chunky high-top: layered panels, fat stacked sole
    add(a, blend([ell((HX, .37, -.5), (.31, .24, .4)), ell((HX, .42, -.02), (.28, .28, .36)), ell((HX, .56, .1), (.25, .25, .26))], .045, 3), "Shoe")
    for y0, y1, g in ((0, .16, 1.0), (.14, .27, .93)):
        bm = lathe([(0, y0), (.95, y0), (1, y0 + .03), (1, y1 - .03), (.96, y1), (0, y1)], 36)
        for v in bm.verts:
            v.co.x *= .365 * g * (1 + .1 * (v.co.z < -.3))
            v.co.z = v.co.z * .72 * g - .2
        add(a, bm, "Sole", m=T((HX, 0, 0)), sharp=45, grad=.1)
    add(a, tube([(HX + .345 * math.cos(t), .14, -.2 + .685 * math.sin(t)) for t in [2 * math.pi * k / 34 for k in range(34)]], .022, 6, closed=True), "Trim", grad=0)
    add(a, blend([ell((HX, .34, -.76), (.265, .16, .17)), ell((HX, .3, -.6), (.31, .12, .2))], .04, 2), "Trim", grad=.05)          # toe cap
    add(a, blend([ell((HX, .44, .27), (.22, .22, .11)), ell((HX, .34, .2), (.28, .1, .16))], .04, 2), "Trim", grad=.05)            # heel
    add(a, lathe([(.17, .74), (.265, .75), (.275, .68), (.26, .6), (.17, .6)], 22), "Trim", m=T((HX, 0, .08), (6, 0, 0), (1, 1, 1.05)))
    add(a, blend([ell((HX, .6, -.24), (.13, .2, .1), (-38, 0, 0))], .04, 1), "Sole", grad=0)                                   # tongue
    for k in range(4):
        z, y = -.2 - k * .1, .685 - k * .055
        add(a, tube([(HX - .15, y - .05, z), (HX, y + .012, z - .03), (HX + .15, y - .05, z)], .026, 6), "Sole", grad=0)
    # swoosh of our own: a little banana on each side
    for q in (-1, 1):
        add(a, tube([(HX + q * .3, .5, .08), (HX + q * .325, .4, -.06), (HX + q * .315, .39, -.24), (HX + q * .27, .45, -.4)], [.012, .045, .045, .012], 7), "Trim", grad=0)


def stare(a, zf, x0, y, size, skin, bag, look=.045):
    """Two heavy-lidded eyes sliding sideways. zf(x, y) = the face surface; skin = lid material."""
    w, h = size
    for s in (-1, 1):
        x = x0 * s
        z = zf(x, y)
        r = (0, s * -14, 0)
        a.add(ell((x, y, z + .05), (w, h, .12), r), "Plain", EYE, grad=0, glow=True, sharp=80)
        a.add(ell((x + look, y - .015, z - .057), (w * .47, h * .52, .035), r), "Plain", DARK, grad=0, glow=True, sharp=80)
        a.add(ell((x + look + .028, y + .022, z - .09), (w * .12, h * .13, .008), sub=2), "Plain", EYE, grad=0, glow=True)
        lid = ell((0, 0, 0), (w * 1.09, h * 1.09, .138))      # cut straight across: the whole expression lives here
        bmesh.ops.bisect_plane(lid, geom=lid.verts[:] + lid.edges[:] + lid.faces[:], plane_co=(0, h * .16, 0), plane_no=(s * .05, 1, 0), clear_inner=True)
        bmesh.ops.holes_fill(lid, edges=[e for e in lid.edges if e.is_boundary])
        add(a, lid, skin, lambda co, n: np.array([.88, .84, .8]), m=T((x, y, z + .05), r), grad=0)
        a.tube([(x - w * .85, y - h * 1.12, zf(x - w * .85, y - h) - .006), (x, y - h * 1.32, zf(x, y - h) - .014), (x + w * .85, y - h * 1.12, zf(x + w * .85, y - h) - .006)], [.005, .016, .005], "Plain", bag, sides=5, grad=0)


def starelids(a, zf, x0, y, size, skin):
    for s in (-1, 1):
        add(a, ell((x0 * s, y, zf(x0 * s, y) + .04), (size[0] * 1.12, size[1] * 1.12, .146), (0, s * -14, 0)), skin, lambda co, n: np.array([.88, .84, .8]), grad=0)


def zface(x, y):
    """Front of Kevin's face round the eyes."""
    return -.83 - .07 * math.cos(min(1.5, abs(x) * 2.2)) + .12 * max(0, y - 4.35) + .2 * x * x


EYES = (.27, 4.52, (.26, .25))


def muzzle(x, y):
    return -.55 - .6 * math.sqrt(max(.02, 1 - (x / .8) ** 2 - ((y - 3.93) / .46) ** 2))


def head(a):
    base(a)
    add(a, blend([ell((0, 4.4, .06), (.98, .9, .88)), ell((.42, 3.9, -.05), (.46, .4, .5)), ell((-.42, 3.9, -.05), (.46, .4, .5)), ell((0, 3.55, .05), (.42, .3, .38))], .085, 5), "Fur")
    # heart of bare skin, and a muzzle like a dinner plate
    add(a, blend([ell((.3, 4.54, -.5), (.44, .46, .4)), ell((-.3, 4.54, -.5), (.44, .46, .4)), ell((0, 3.93, -.55), (.8, .46, .56))], .058, 4), "Skin")
    for s in (-1, 1):
        a.ball((s * .11, 4.19, muzzle(.11, 4.19) - .01), (.05, .028, .03), "Plain", "#6B3F2A", sub=2, grad=0)
    stare(a, zface, EYES[0], EYES[1], EYES[2], "Skin", "#C28B5E", .07)
    # one long flat mouth: the line goes all the way round
    P = [(-.56 + 1.12 * k / 18, 3.86 + (.05 if k > 15 else 0) * (k - 15) / 3) for k in range(19)]
    a.tube([(x, y, muzzle(x, y) - .008) for x, y in P], [.01, .024, .028, .028, .024, .01], "Plain", "#5E3322", sides=7, grad=0)
    for s in (-1, 1):
        add(a, ell((s * 1.0, 4.28, .1), (.36, .42, .14), (0, s * -26, 0)), "Fur")
        add(a, ell((s * 1.025, 4.28, -.01), (.24, .29, .1), (0, s * -26, 0)), "Skin", lambda co, n: np.array([.94, .86, .82]))
        a.ball((s * .96, 4.2, -.12), (.085, .085, .08), "Plain", WHITE, sub=2, grad=0)                     # earbuds
        a.tube([(s * .97, 4.17, -.17), (s * .985, 3.9, -.2)], .038, "Plain", WHITE, sides=8, grad=0)
    broccoli(a)


WHITE = "#FFFFFF"


def broccoli(a):
    """The haircut: short at the sides, a whole vegetable on top, falling over the forehead."""
    rng = random.Random(11)
    P = []
    for i in range(96):
        u = (i + .5) / 96
        t = i * 2.39996
        r = .8 * math.sqrt(u)
        x, z = r * math.cos(t) * 1.02, r * math.sin(t) - .14
        y = 5.16 + .46 * (1 - (r / .8) ** 2) + rng.uniform(-.07, .1) - .16 * max(0, -z - .35)
        P.append(ell((x, y, z), rng.uniform(.135, .185), sub=2))
    for x in (-.56, -.4, -.24, -.08, .08, .24, .4, .56):          # fringe
        P.append(ell((x + rng.uniform(-.03, .03), 4.99 + rng.uniform(-.05, .06), -.78 + .2 * abs(x)), rng.uniform(.12, .16), sub=2))
    add(a, blend(P, .058, 1), "Hair", lambda co, n: np.array([1, 1, 1]) * (.72 + .5 * max(0, min(1, (co.y - 4.9) / .65))), grad=0, sharp=60)
    add(a, ell((0, 4.72, .08), (.965, .52, .875)), "Fur", lambda co, n: np.array([1, 1, 1]) * (.55 + .45 * max(0, min(1, (4.9 - co.y) / .45))), grad=0)         # the fade


def lids(a):
    base(a)
    starelids(a, zface, EYES[0], EYES[1], EYES[2], "Skin")


def uppertorso(a):
    base(a)
    a.ao_amt = .3
    add(a, blend([ell((0, 2.95, .02), (.6, .5, .44)), ell((0, 2.62, -.04), (.62, .42, .5)), ell((.4, 3.12, 0), (.26, .2, .28)), ell((-.4, 3.12, 0), (.26, .2, .28))], .055, 4), "Top")
    def hem(u, v):                                   # boxy shirt, hangs off the belly
        t = 2 * math.pi * u
        r = 1 + .1 * v + .035 * math.sin(t * 6) * v
        return (.645 * r * math.cos(t), 2.66 - .62 * v, -.02 + .51 * r * math.sin(t))
    add(a, grid(hem, 44, 8, .05, closed_u=True), "Top", sharp=70)
    add(a, tube([(.71 * math.cos(t) * (1 + .035 * math.sin(t * 6)), 2.05, -.02 + .562 * math.sin(t) * (1 + .035 * math.sin(t * 6))) for t in [2 * math.pi * k / 44 for k in range(44)]], .035, 7, closed=True), "Trim", grad=0)
    add(a, tube([(.3 * math.cos(t), 3.36 - .07 * math.sin(-t), .02 + .3 * math.sin(t)) for t in [2 * math.pi * k / 26 for k in range(26)]], .05, 8, closed=True), "Trim", grad=0)
    for s in (-1, 1):
        add(a, tube([(s * .6, 3.2, -.1), (s * .645, 2.8, -.02), (s * .7, 2.1, -.02)], [.02, .05, .05], 7, flat=1.6), "Trim", grad=0)
    # his name and his score, where the camera can read them
    for txt, size, y, z, yaw in (("KEVIN", .3, 3.02, .475, 0), ("0", .72, 2.6, .52, 0), ("0", .42, 2.76, -.515, 180)):
        add(a, text(txt, size, .05), "Trim", m=T((0, y, z), (4 if yaw == 0 else -4, yaw, 0)), sharp=30, grad=0)


def lowertorso(a):
    base(a)
    add(a, blend([ell((0, 2.14, .02), (.54, .32, .43)), ell((.27, 1.95, 0), (.33, .27, .37)), ell((-.27, 1.95, 0), (.33, .27, .37))], .055, 4), "Pants")


def limb(s):
    """s = -1 left, 1 right."""
    X, HX = .78 * s, .33 * s
    def upperarm(a):
        base(a)
        add(a, cap((X - .04 * s, 3.04, 0), (X, 2.42, 0), .15, .125), "Fur")
        def sleeve(u, v):
            t = 2 * math.pi * u
            r = .24 + .07 * v
            return (X - .04 * s + .05 * s * v + r * math.cos(t), 3.16 - .5 * v, r * math.sin(t) * .95)
        add(a, grid(sleeve, 24, 5, .04, closed_u=True), "Top", sharp=70)
        add(a, ell((X - .05 * s, 3.1, 0), (.25, .18, .24)), "Top")
        add(a, tube([(X + .01 * s + .31 * math.cos(t), 2.67, .3 * math.sin(t)) for t in [2 * math.pi * k / 24 for k in range(24)]], .032, 7, closed=True), "Trim", grad=0)
    def lowerarm(a):
        base(a)
        add(a, cap((X, 2.42, 0), (X, 1.74, 0), .128, .112), "Fur")
        a.tube([(X + .135 * math.cos(t), 1.84, .135 * math.sin(t)) for t in [2 * math.pi * k / 18 for k in range(19)]], .035, "Plain", "#FFD01F", sides=6, grad=0)      # rubber band, for luck
    def hand(a, fist=False):
        base(a)
        parts = [ell((X, 1.48, 0), (.17, .25, .24)), ell((X, 1.68, 0), (.13, .14, .13))]
        if fist:
            parts += [ell((X - s * .05, 1.3, z), (.22, .16, .1)) for z in (-.17, -.02, .13)]
            parts.append(cap((X - s * .1, 1.46, -.21), (X - s * .21, 1.32, -.1), .09, .08, 3, 10))
        else:
            for z, l in ((-.16, .38), (0, .47), (.16, .39)):
                parts.append(cap((X, 1.38, z), (X - s * .02, 1.38 - l * .55, z * 1.2), .092, .084, 3, 10))
                parts.append(cap((X - s * .02, 1.38 - l * .55, z * 1.2), (X - s * .12, 1.38 - l, z * 1.2), .084, .076, 3, 10))
            parts.append(cap((X - s * .02, 1.54, -.17), (X - s * .1, 1.28, -.35), .094, .08, 4, 10))
        add(a, blend(parts, .036, 3), "Skin", grad=.1)
    def upperleg(a):
        base(a)
        add(a, cap((HX, 1.9, 0), (HX, 1.13, 0), .16, .14), "Fur")
        def leg(u, v):
            t = 2 * math.pi * u
            r = .335 + .075 * v + .02 * math.sin(t * 5) * v
            return (HX + .02 * s * v + r * math.cos(t), 1.95 - .72 * v, r * 1.06 * math.sin(t))
        add(a, grid(leg, 28, 7, .05, closed_u=True), "Pants", sharp=70)
        add(a, tube([(HX + .3 * s, 1.95, .02), (HX + .36 * s, 1.6, .02), (HX + .415 * s, 1.25, .02)], .05, 6, flat=1.6), "Trim", grad=0)
    def lowerleg(a):
        base(a)
        add(a, cap((HX, 1.13, 0), (HX, .6, 0), .145, .12), "Fur")
        add(a, lathe([(.12, 1.0), (.185, 1.01), (.2, .97), (.19, .9), (.17, .86), (.178, .7), (.185, .58), (.17, .46), (.16, .36), (.12, .34)], 24), "Sock", m=T((HX, 0, 0)), sharp=60)
        for y in (.84, .765):
            add(a, tube([(HX + .182 * math.cos(t), y, .182 * math.sin(t)) for t in [2 * math.pi * k / 22 for k in range(22)]], .02, 6, closed=True, flat=1.5), "Trim", grad=0)
    def foot(a):
        """Socks and slides. There is no defence."""
        base(a)
        add(a, blend([ell((HX, .31, -.42), (.235, .15, .34)), ell((HX, .33, 0), (.2, .19, .26)), ell((HX, .42, .06), (.17, .2, .19))], .045, 3), "Sock")
        for k in range(3):
            add(a, ell((HX - .14 + .14 * k, .3, -.71 + abs(k - 1) * .04), (.075, .085, .09), sub=2), "Sock")
        bm = lathe([(0, 0), (.95, 0), (1, .03), (1, .15), (.95, .19), (0, .18)], 34)
        for v in bm.verts:
            v.co.x *= .335 * (1 + .12 * (v.co.z < -.3))
            v.co.z = v.co.z * .66 - .2
        add(a, bm, "Shoe", m=T((HX, 0, 0)), sharp=45)
        def strap(u, v):
            t = math.pi * u
            return (HX + .345 * math.cos(t), .12 + .4 * math.sin(t) ** .8, -.56 + .4 * v)
        add(a, grid(strap, 22, 5, -.07), "Shoe", sharp=60)
        add(a, text("0", .26, .04), "Trim", m=T((HX, .545, -.37), (-90, 180, 0)), sharp=30, grad=0)
    return upperarm, lowerarm, hand, lambda a: hand(a, True), upperleg, lowerleg, foot


TAIL = [(0, 2.08, .36), (0, 1.86, .74), (0, 1.86, 1.16), (0, 2.16, 1.46), (0, 2.58, 1.5), (0, 2.88, 1.28), (0, 2.82, 1.0)]


def tail(i):
    def f(a):
        base(a)
        n = 8
        P = spline(TAIL, 6 * n + 1)[i * n:(i + 1) * n + 1]
        d0, d1 = (P[1] - P[0]).normalized(), (P[-1] - P[-2]).normalized()
        rad = .125 - i * .006
        P = [P[0] - d0 * rad * .9, P[0] - d0 * rad * .5] + P + [P[-1] + d1 * rad * .5, P[-1] + d1 * rad * .9]
        add(a, tube(P, [.03, rad * .87] + [rad] * (n + 1) + [rad * .87, .03], 12), "Fur", grad=.05)
    return f


B = {"P_Head": head, "P_Lids": lids, "P_UpperTorso": uppertorso, "P_LowerTorso": lowertorso}
for s, n in ((-1, "Left"), (1, "Right")):
    for k, f in zip(("UpperArm", "LowerArm", "Hand", "Fist", "UpperLeg", "LowerLeg", "Foot"), limb(s)):
        B["P_" + n + k] = f
for i in range(6):
    B["P_Tail%d" % (i + 1)] = tail(i)
TINT = {"Fur": "#8A5230", "Skin": "#FFCF9E", "Hair": "#4A2A1A", "Top": "#FF3B30", "Pants": "#1E2233", "Shoe": "#1E2233", "Sole": "#FFFFFF", "Trim": "#FFFFFF", "Sock": "#FFFFFF"}
CAMS = [(.45, 1, .1), (0, 1, .02), (1, .12, .08), (-.5, -1, .3)]


def tints(pal):
    """Same trick Studio uses: one tint per material name."""
    for o in bpy.context.scene.objects:
        if o.type == "MESH" and "__" in o.name:
            mat = o.name.split("__")[1]
            m = bpy.data.materials["W3"].copy()
            bs = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
            src = bs.inputs["Base Color"].links[0].from_socket
            mx = m.node_tree.nodes.new("ShaderNodeVectorMath")
            mx.operation = "MULTIPLY"
            c = rgb(pal.get(mat, "#FFFFFF")) ** 2.2
            mx.inputs[1].default_value = c
            m.node_tree.links.new(src, mx.inputs[0])
            m.node_tree.links.new(mx.outputs[0], bs.inputs["Base Color"])
            o.data.materials.clear()
            o.data.materials.append(m)


def portrait(path, cams):
    """All pieces together, from the given camera directions."""
    sc = bpy.context.scene
    for o in sc.objects:
        if o.type == "MESH":
            o.hide_render = "__" not in o.name or "Lids" in o.name or "Fist" in o.name
    cam = sc.camera
    cam.data.lens = 70
    sun = next(o for o in sc.objects if o.type == "LIGHT")
    sun.rotation_euler = Vector((.5, -.75, -.8)).to_track_quat("-Z", "Y").to_euler()   # light the face
    sc.render.resolution_x, sc.render.resolution_y = 620, 760
    tiles = []
    for d in cams:
        d = Vector(d).normalized()
        cam.location = Vector((0, 0, 2.75 * STUD)) + d * 4.6
        cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = os.path.join(bpy.app.tempdir, "p.png")
        bpy.ops.render.render(write_still=True)
        im = bpy.data.images.load(sc.render.filepath, check_existing=False)
        tiles.append(np.array(im.pixels[:], dtype=np.float32).reshape(760, 620, 4))
    c = np.concatenate(tiles, 1)
    im = bpy.data.images.new("p", c.shape[1], c.shape[0])
    im.pixels = c.ravel()
    im.filepath_raw, im.file_format = path, "PNG"
    im.save()
    print("[sheet]", path)


if __name__ == "__main__":
    pack("W4_Peel", B, cols=8)
    tints(TINT)
    portrait(os.path.join(SHOTS, "W4_Peel_portrait.png"), CAMS)
