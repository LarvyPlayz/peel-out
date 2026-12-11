"""Heartroot pass 12 review renders (exports nothing but the arch pod hooks):
  - the exported L2_HR2_* lower tree (preview materials from assets/preview/lobby2/blend), the accepted Stair / Cascade /
    Deck / Hut placed as the blockout places them, the blockout's CLAY crown (+ bunches) for context only;
  - lantern pods (L2_HangingPod instances) hung on hooks found on the arch soffit and in the gate-side passage
    -> docs/art-revamp2/heartroot-arch-hooks.json (lantern-hooks.json format, lobby-local studs, tree-centre pivot);
  - the four HT7 cameras (renders/r_<cam>.png, 1536 x 1024, 70 deg vertical) and a four-side ortho turnaround.
Lantern-hour lighting as the pass-6 assembled render. Sheets: python src/art/blender/l2_hrc_sheets.py.

  blender -b --factory-startup --python-exit-code 1 -P l2_hrc_render.py [-- spawn gate aerial deck turn]"""
import os, sys, math, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
import common as C

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(C.ROOT, "docs", "art-revamp2", "shots", "blender", "pass12", "renders")
BLEND = os.path.join(C.PREVIEW_DIR, "lobby2", "blend")
HOOKS = os.path.join(C.ROOT, "docs", "art-revamp2", "heartroot-arch-hooks.json")
PARTS = ["L2_HR2_Roots_W", "L2_HR2_Roots_E", "L2_HR2_Roots_N", "L2_HR2_Trunk", "L2_HR2_FootRing"]
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
CAMS = {"spawn": ((0, 9, 106), (0, 30, 0)), "gate": ((-10, 7, -60), (0, 30, 0)),
        "aerial": ((150, 120, 170), (0, 5, 0)), "deck": ((-8, 31, 12), (10, 60, 40))}
POD_LEN = 6.36           # L2_HangingPod top -> bottom at scale 1
MAX_PODS = 14


def load_ns():
    path = os.path.join(HERE, "l2_heartroot_blockout.py")
    src = open(path, encoding="utf-8").read()
    ns = {"__name__": "l2_hrc_blockout", "__file__": path}
    exec(compile(src[:src.rstrip().rfind("\nmain()")], path, "exec"), ns)
    return ns


NS = load_ns()
U, S = NS["U"], NS["S"]


def append(blend, prefix, at=(0, 0, 0), yaw=0.0, scale=1.0, link=True):
    path = os.path.join(BLEND, blend + ".blend")
    assert os.path.exists(path), path
    with bpy.data.libraries.load(path) as (src, dst):
        dst.objects = [n for n in src.objects if n.startswith(prefix)]
    out = []
    for o in dst.objects:
        if o is None or o.type != "MESH":
            continue
        bpy.context.scene.collection.objects.link(o)
        o.matrix_world = Matrix.Translation(U.bl(at)) @ Matrix.Rotation(math.radians(yaw), 4, "Z") @ \
            Matrix.Scale(scale, 4) @ o.matrix_world
        out.append(o)
    return out


def instance(protos, at, scale, piv):
    out = []
    for o in protos:
        c = o.copy()
        bpy.context.scene.collection.objects.link(c)
        c.scale = (scale,) * 3
        c.location = U.bl(at) - piv * scale
        out.append(c)
    return out


def lobby_bvh(obs):
    vs, ps, own = [], [], []
    dg = bpy.context.evaluated_depsgraph_get()
    for ob in obs:
        e = ob.evaluated_get(dg)
        me = e.to_mesh()
        base = len(vs)
        vs += [U.lv(ob.matrix_world @ v.co) for v in me.vertices]
        for p in me.polygons:
            ps.append([base + i for i in p.vertices])
            own.append(ob.name)
        e.to_mesh_clear()
    return BVHTree.FromPolygons(vs, ps), own


def coll_bvh():
    vs, ps = [], []
    for b in NS["COLL"]["boxes"]:
        if b["shape"] != "block":
            continue
        cf = b["cframe"]
        c = Vector(cf[:3])
        R = Matrix(((cf[3], cf[4], cf[5]), (cf[6], cf[7], cf[8]), (cf[9], cf[10], cf[11])))
        h = Vector(b["size"]) / 2
        base = len(vs)
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    vs.append(c + R @ Vector((sx * h.x, sy * h.y, sz * h.z)))
        for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
            ps.append([base + i for i in f])
    return BVHTree.FromPolygons(vs, ps)


def walk_below(cb, x, y, z):
    """Highest walkable surface under (x, y, z): collision box tops, the causeway / plaza floor, the deck."""
    best = S.floor_y(x, z)
    hit = cb.ray_cast(Vector((x, y, z)), Vector((0, -1, 0)), 80.0)
    if hit[0] is not None:
        best = max(best, hit[0].y)
    r = math.hypot(x, z)
    if 8.0 <= r <= 19.0 and y > S.DECK_Y:
        best = max(best, S.DECK_Y)
    return best


def hang_pods(bark, bvh_scene, own_bark):
    """Hooks on the bark soffit: ray up from under the arch; pod bottom >= 7.5 over the walkable surface below it;
    visible from its camera; spread across the arch. Front arch (spawn) and the gate-side passage (north mouth)."""
    cb = coll_bvh()
    hooks = []

    def try_at(x, z, cam):
        y0 = S.floor_y(x, z) + 0.5
        hit = bark.ray_cast(Vector((x, y0, z)), Vector((0, 1, 0)), 40.0)
        if hit[0] is None or hit[1].y > -0.2:
            return None
        top = hit[0] - Vector((0, 0.15, 0))
        clear = top.y - walk_below(cb, x, top.y - 0.5, z)
        s = min(1.0, (clear - 7.5) / POD_LEN)
        if s < 0.62:
            return None
        bot = Vector((x, top.y - POD_LEN * s, z))
        eye = Vector(CAMS[cam][0])
        mid = (top + bot) * 0.5
        d = mid - eye
        h = bvh_scene.ray_cast(eye, d.normalized(), d.length)
        if h[0] is not None and h[3] < d.length - 1.2:
            return None
        return dict(top=top, scale=round(s, 2), part=own_bark[hit[2]].split("__")[0], bottom=bot.y,
                    clear=round(bot.y - walk_below(cb, x, bot.y, z), 2), cam=cam)

    # front arch: x bins across the opening, front-most soffit point per bin
    for x in (-15.0, -11.0, -7.0, -3.0, 3.0, 7.0, 11.0, 15.0):
        for z in [z * 0.5 for z in range(68, 10, -1)]:
            h = try_at(x, z, "spawn")
            if h:
                hooks.append(h)
                break
    for x in (-11.0, -6.0, 6.0, 11.0):            # gate-side passage, front-most from the north
        for z in [-z * 0.5 for z in range(70, 16, -1)]:
            h = try_at(x, z, "gate")
            if h:
                hooks.append(h)
                break
    hooks = hooks[:MAX_PODS]
    js = {}
    for i, h in enumerate(hooks):
        js.setdefault(h["part"], []).append(dict(name=f"arch_{h['cam']}_{i:02d}", pos=[round(v, 3) for v in h["top"]],
                                                 scale=h["scale"]))
    with open(HOOKS, "w") as f:
        json.dump(js, f, indent=1)
    print("[pods]", len(hooks), "min clearance over walkable", min(h["clear"] for h in hooks) if hooks else None)
    for h in hooks:
        print("   ", h["cam"], [round(v, 1) for v in h["top"]], "scale", h["scale"], "clear", h["clear"], h["part"])
    return hooks


def stage():
    scene = bpy.context.scene
    bpy.ops.mesh.primitive_cylinder_add(vertices=96, radius=C.s(80), depth=C.s(6), location=(0, 0, -C.s(3.02)))
    plaza = bpy.context.active_object
    m = bpy.data.materials.new("Plaza")
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*C.hex_to_linear("#E9C7B4"), 1)
    plaza.data.materials.append(m)
    world = bpy.data.worlds.new("W")
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (*C.hex_to_linear("#B98FE0"), 1)
    bg.inputs["Strength"].default_value = 0.9
    scene.world = world
    for nm, v, e, col in (("Key", (-0.5, -0.55, 0.67), 3.2, "#FFE2C2"), ("Rim", (0.3, 0.9, 0.3), 1.6, "#FFC78F")):
        ld = bpy.data.lights.new(nm, "SUN")
        ld.energy, ld.angle, ld.color = e, math.radians(4), C.hex_to_linear(col)
        lo = bpy.data.objects.new(nm, ld)
        scene.collection.objects.link(lo)
        lo.rotation_euler = (-Vector(v).normalized()).to_track_quat("-Z", "Y").to_euler()
    scene.render.engine = "BLENDER_EEVEE"
    scene.eevee.taa_render_samples = 48
    scene.view_settings.view_transform = "Standard"
    scene.render.image_settings.file_format = "PNG"
    cd = bpy.data.cameras.new("Cam")
    cam = bpy.data.objects.new("Cam", cd)
    scene.collection.objects.link(cam)
    scene.camera = cam
    return cam, plaza


def shoot(cam, eye, target, path, vfov=70.0, res=(1536, 1024), ortho=None):
    scene = bpy.context.scene
    cd = cam.data
    if ortho:
        cd.type, cd.ortho_scale = "ORTHO", C.s(ortho)
    else:
        cd.type, cd.sensor_fit, cd.sensor_height = "PERSP", "VERTICAL", 24.0
        cd.lens = 12.0 / math.tan(math.radians(vfov / 2))
    cd.clip_start, cd.clip_end = 0.1, 3000
    eye, target = Vector(eye), Vector(target)
    f = (target - eye).normalized()
    up = Vector((0, 1, 0))
    r = f.cross(up).normalized()
    u = r.cross(f).normalized()
    Mx = Matrix((U.bl(r) / C.STUD, U.bl(u) / C.STUD, -U.bl(f) / C.STUD)).transposed().to_4x4()
    Mx.translation = U.bl(eye)
    cam.matrix_world = Mx
    scene.render.resolution_x, scene.render.resolution_y = res
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    print("[render]", path)


def main():
    for coll in (bpy.data.objects, bpy.data.meshes, bpy.data.materials):
        for it in list(coll):
            coll.remove(it)
    os.makedirs(OUT, exist_ok=True)
    mine = []
    for p in PARTS:
        mine += append(p, p + "__")
    acc = append("L2_HR_Stair", "L2_HR_Stair__") + append("L2_HR_Cascade", "L2_HR_Cascade__") + \
        append("L2_HR_Deck", "L2_HR_Deck__", at=(0, S.DECK_Y, 0)) + \
        append("L2_HR_Hut", "L2_HR_Hut__", at=NS["HUT_AT"], yaw=NS["HUT_YAW"])
    # clay crown (blockout, context only) + its limb and ring, bunches from the dress file
    cobs, _ = NS["crown"]()
    cobs += NS["ring_limb"]()
    bun = append("L2_HR_BananaBunch", "L2_HR_BananaBunch__")
    pts = [o.matrix_world @ Vector(c) for o in bun for c in o.bound_box]
    bpiv = Vector(((min(p.x for p in pts) + max(p.x for p in pts)) / 2, (min(p.y for p in pts) + max(p.y for p in pts)) / 2,
                   max(p.z for p in pts)))
    for h in NS["DRESS"]["hangers"]:
        if h["asset"] == "L2_HR_BananaBunch":
            cobs += instance(bun, h["top"], 1.0, bpiv)
    for o in bun:
        bpy.data.objects.remove(o)
    fig = NS["figure"]((0, 0, 0))
    cam, plaza = stage()
    bpy.context.view_layer.update()
    bark = [o for o in mine if o.name.split(".")[0].endswith("__Bark")]
    bvh_bark, own_bark = lobby_bvh(bark)
    bvh_scene, _ = lobby_bvh(mine + acc)
    pod = append("L2_HangingPod", "L2_HangingPod__")
    pts = [o.matrix_world @ Vector(c) for o in pod for c in o.bound_box]
    ppiv = Vector(((min(p.x for p in pts) + max(p.x for p in pts)) / 2, (min(p.y for p in pts) + max(p.y for p in pts)) / 2,
                   max(p.z for p in pts)))
    print("[pod] length at scale 1:", round((max(p.z for p in pts) - min(p.z for p in pts)) / C.STUD, 2))
    hooks = hang_pods(bvh_bark, bvh_scene, own_bark)
    pods = []
    for h in hooks:
        pods += instance(pod, h["top"], h["scale"], ppiv)
    for o in pod:
        bpy.data.objects.remove(o)
    which = ARGS or ["spawn", "gate", "aerial", "deck", "turn"]
    for nm in ("spawn", "gate", "aerial", "deck"):
        if nm not in which:
            continue
        fig.matrix_world = Matrix.Translation(U.bl(Vector((-16.0, 0.0, -48.0)) if nm == "gate" else Vector((-12.0, 0.0, 70.0))))
        shoot(cam, *CAMS[nm], os.path.join(OUT, f"r_{nm}.png"))
    if "aerial" in which:
        for o in cobs:
            o.hide_render = True
        shoot(cam, *CAMS["aerial"], os.path.join(OUT, "r_aerial_nocrown.png"))
        for o in cobs:
            o.hide_render = False
    if "turn" in which:
        for o in cobs:
            o.hide_render = True
        fig.matrix_world = Matrix.Translation(U.bl(Vector((-50.0, 0.0, 50.0))))
        for tag, b in (("S", 180), ("E", 90), ("N", 0), ("W", 270)):
            eye = S.polar(b, 200, 22)
            shoot(cam, eye, (0, 22, 0), os.path.join(OUT, f"turn_{tag}.png"), res=(1200, 720), ortho=140)


main()
