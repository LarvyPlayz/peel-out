"""W7_Hands: Kevin's first-person hands as cartoon gloves: three sausage fingers, a thumb, a doughnut cuff, a football-shirt sleeve.
Modelled as the right hand (thumb toward -x, palm down, fingers along -z), mirrored for the left. Same names, origins and poses as hands6.py.
Materials: Skin = the glove, Pad = the cuff and the sleeve stripe, Plain = the sleeve. All white: code tints them."""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from core6 import *
import kit

FINGER = ((-.315, .172, .0, .66), (.015, .182, .05, .73), (.335, .168, -.03, .62))         # x, radius, how far ahead the knuckle sits, length
BAR = V((0, -.17, -.6))                                                                     # what a fist holds: a bar along x, radius .13


def sausage(P, r, n=24):
    """Fat finger along P with a ball for a tip, a touch plumper toward the end."""
    P = spline(P, n)
    L = [0]
    for a, b in zip(P, P[1:]):
        L.append(L[-1] + (b - a).length)
    end = L[-1]
    R = [r * (.93 + .1 * l / end) * math.sqrt(max(.004, 1 - max(0, (l - end + r) / r) ** 2)) for l in L]
    return tube(P, R, 18)


def glove(kind, left):
    """Origin = the wrist."""
    def f(a):
        air(a, .3, .42)
        body = [ell((0, -.01, -.02), (.3, .24, .22)), ell((.0, .02, -.3), (.46, .25, .34)), ell((.01, .03, -.48), (.5, .235, .26)), ell((-.24, -.03, -.26), (.24, .2, .27), (0, 24, 0))]
        for x, r, z, ln in FINGER:
            z0 = -.52 - z
            if kind == "flat":
                P = [(x * .9, .03, z0 + .16), (x, .04, z0 - .1), (x * 1.0, .035, z0 - ln * .55), (x * .97, .04, z0 - ln)]
            elif kind == "open":
                P = [(x * .9, .03, z0 + .16), (x, .06, z0 - .1), (x * 1.0, .0, z0 - ln * .55), (x * .93, -.17, z0 - ln * .95)]
            else:                                                                           # rolled round the bar
                P = [(x * .9, .04, z0 + .24)] + [(x * .95, BAR.y + .29 * cos(rad(q)), BAR.z - .29 * sin(rad(q))) for q in (8, 50, 95, 145, 200)]
            body.append(sausage(P, r))
        th = {"open": [(-.2, -.03, -.12), (-.46, -.05, -.26), (-.62, -.08, -.46), (-.6, -.12, -.66)], "flat": [(-.2, -.02, -.12), (-.46, -.02, -.24), (-.64, -.01, -.42), (-.68, .0, -.62)],
              "fist": [(-.22, -.06, -.1), (-.45, -.19, -.2), (-.47, -.43, -.4), (-.32, -.55, -.66), (-.12, -.53, -.86)]}[kind]
        body.append(sausage(th, .172))
        skin = melt(body, .019, 5, 3600)
        tree = BVHTree.FromBMesh(skin)
        a.add(skin, "Skin", WHITE, sharp=85, grad=.06)
        for x, z0, z1 in ((-.235, -.28, -.5), (.01, -.25, -.53), (.25, -.28, -.49)):        # the three darts on the back
            P = []
            for k in range(9):
                z = z0 + (z1 - z0) * k / 8
                h = tree.ray_cast(V((x * (1 + .35 * k / 8 - .1), 2, z)), V((0, -1, 0)))
                P.append(h[0] + V((0, .006 + .012 * sin(pi * k / 8), 0)))
            a.add(tube(P, [.012, .03, .034, .034, .03, .012], 8), "Skin", "#8C8C92", sharp=85, grad=0, glow=True)
        N = 40                                                                             # the doughnut
        ring = [V((.262 * cos(t), .0 + .235 * sin(t), .045)) for t in [2 * pi * k / N for k in range(N)]]
        a.add(tube(ring, .138, 16, closed=True), "Pad", WHITE, sharp=85, grad=.06)
        if left:
            xform(a, scl(-1, 1, 1))
    return f


def sleeve(left):
    """Elbow at the origin, wrist at z -2.6. Two folds of cloth, one stripe."""
    def f(a):
        air(a, .5, .3)
        R = curve((-.16, .36), (.0, .4), (.5, .395), (1.1, .36), (1.7, .31), (2.2, .262), (2.6, .235))
        def rf(z, q):                                                                      # two soft folds, deepest underneath and at the sides
            k = sum(d * math.exp(-((z - c - .07 * sin(q + p)) / w) ** 2) for c, d, w, p in ((.55, .04, .16, .4), (.82, -.03, .12, .4), (1.25, .036, .15, 2.0), (1.5, -.026, .11, 2.0)))
            return R(z) + k * (.8 + .35 * cos(q - 1.2))
        N = 30
        Q = [2 * pi * k / N for k in range(N)]
        ring = lambda z, o=0.0, k=1.0: [V(((rf(z, q) + o) * k * cos(q), (rf(z, q) + o) * k * .94 * sin(q), -z)) for q in Q]
        rows = [ring(-.16, 0, .45), ring(-.15, 0, .8), ring(-.1, 0, .95)] + [ring(.0 + 2.52 * k / 36) for k in range(37)] + [ring(2.58, -.02), ring(2.6, -.07)]
        a.add(loft(rows), "Plain", WHITE, sharp=85, grad=.06)
        z0, z1 = 1.86, 2.12
        a.add(loft([ring(z0, -.03), ring(z0, .012), ring(z0 + .03, .024), ring((z0 + z1) / 2, .026), ring(z1 - .03, .024), ring(z1, .012), ring(z1, -.03)], closed=True), "Pad", WHITE, sharp=70, grad=.04)
        if left:
            xform(a, scl(-1, 1, 1))
    return f


B = {}
for s, l in (("R", False), ("L", True)):
    B["H_Arm" + s] = sleeve(l)
    for k in ("Open", "Fist", "Flat"):
        B["H_" + k + s] = glove(k.lower(), l)


# ------------------------------------------------------------------ test pictures (also used by core7.py)
AXES = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))                     # Roblox space -> Blender space


def stage(path, shots, tint=None, size=(900, 700), ground=False):
    """After pack(): shots = [(placements, eye, target, vertical fov)], placements = [(asset, Roblox matrix)]. Tiles go side by side."""
    sc = bpy.context.scene
    K = scl(STUD, STUD, STUD)
    src = {}
    for o in list(sc.objects):
        if o.type == "MESH":
            o.hide_render = True
            if "__" in o.name and "." not in o.name:
                src.setdefault(o.name.split("__")[0], []).append(o)
    if ground:
        bpy.ops.mesh.primitive_plane_add(size=200)
        g = bpy.context.object
        g.name = "lawn"
        m = bpy.data.materials.new("lawn")
        m.use_nodes = True
        next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (.13, .36, .09, 1)
        g.data.materials.append(m)
    mats = {}
    def mat(n):
        if n not in (tint or {}):
            return bpy.data.materials["W3"]
        if n not in mats:
            m = mats[n] = bpy.data.materials["W3"].copy()
            bs = next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED")
            mx = m.node_tree.nodes.new("ShaderNodeVectorMath")
            mx.operation = "MULTIPLY"
            mx.inputs[1].default_value = rgb(tint[n]) ** 2.2
            m.node_tree.links.new(bs.inputs["Base Color"].links[0].from_socket, mx.inputs[0])
            m.node_tree.links.new(mx.outputs[0], bs.inputs["Base Color"])
        return mats[n]
    cam = sc.camera
    cam.data.sensor_fit, cam.data.clip_start = "VERTICAL", .01
    sun = next(o for o in sc.objects if o.type == "LIGHT")
    sc.render.resolution_x, sc.render.resolution_y = size
    sc.eevee.taa_render_samples = 32
    tiles = []
    for i, (put, eye, to, fov) in enumerate(shots):
        tmp = []
        for an, M in put:
            for o in src[an]:
                c = o.copy()
                c.data = o.data.copy()
                c.data.materials.clear()
                c.data.materials.append(mat(o.name.split("__")[1]))
                c.hide_render = False
                c.matrix_world = AXES @ K @ M @ K.inverted() @ AXES.inverted()
                sc.collection.objects.link(c)
                tmp.append(c)
        e, t = AXES @ (V(eye) * STUD), AXES @ (V(to) * STUD)
        cam.data.angle = rad(fov)
        cam.location = e
        cam.rotation_euler = (t - e).to_track_quat("-Z", "Y").to_euler()
        sun.rotation_euler = ((t - e).normalized() * .6 + cam.rotation_euler.to_matrix() @ V((.5, -.9, 0))).to_track_quat("-Z", "Y").to_euler()
        p = os.path.join(bpy.app.tempdir, f"stage{i}.png")
        sc.render.filepath = p
        bpy.ops.render.render(write_still=True)
        im = bpy.data.images.load(p, check_existing=False)
        tiles.append(np.array(im.pixels[:], dtype=np.float32).reshape(size[1], size[0], 4))
        for c in tmp:
            bpy.data.objects.remove(c)
    c = np.concatenate(tiles, 1)
    im = bpy.data.images.new("stage", c.shape[1], c.shape[0])
    im.pixels = c.ravel()
    im.filepath_raw, im.file_format = path, "PNG"
    im.save()
    print("[sheet]", path)


def firstperson(pos, rot, kind):
    """Both arms as Juice.luau draws them. pos, rot for the right side."""
    out = []
    for s, n in ((-1, "L"), (1, "R")):
        x, y, z = rot[0], s * rot[1], s * rot[2]
        R = Matrix.Rotation(rad(x), 4, "X") @ Matrix.Rotation(rad(y), 4, "Y") @ Matrix.Rotation(rad(z), 4, "Z")
        k = .62 * .84
        M = Matrix.Translation((s * pos[0], pos[1], pos[2])) @ R @ Matrix.Translation((0, 0, .16)) @ scl(k, k, k)
        out += [(f"H_{kind}{n}", M), (f"H_Arm{n}", M @ Matrix.Translation((0, 0, 2.5)))]
    return out


if __name__ == "__main__":
    kit.sheet, kit.Asset = sheet, Toy
    pack("W7_Hands", B, cols=8)
    if not ONLY:
        eye, ahead = (0, 0, 0), (0, 0, -1)
        stage(os.path.join(SHOTS, "W7_Hands_firstperson.png"), [
            (firstperson((.66, -1.06, -1.14), (14, 14, -8), "Open"), eye, ahead, 80),
            (firstperson((.74, -.5, -1.28), (38, -8, -24), "Open"), eye, ahead, 80),
            (firstperson((.95, -.5, -1.2), (45, -8, -50), "Flat"), eye, ahead, 80),
            (firstperson((.4, -.1, -1.2), (70, 0, -20), "Fist"), eye, ahead, 80)], {"Skin": "#FFFFFF", "Pad": "#FFFFFF", "Plain": "#FF3B30"}, (900, 620))
