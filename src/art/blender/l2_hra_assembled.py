"""Review renders for family heartroot_a (not an asset; exports nothing). Run after the asset scripts:
  assets/preview/lobby2/heartroot_a_assembled.png   K1 / C1 hero camera: lobby (0, 9, 106) -> (0, 30, 0), 70 deg vertical
                                                    FOV, with Deck, Hut and Peel GLBs placed for context
  assets/preview/lobby2/heartroot_a_turn_{S,E,N,W}.png  four-side turnaround (montaged by l2_hra_contact.py)
  assets/preview/lobby2/heartroot_a_collision.png   the boxes of docs/art-revamp2/heartroot-collision.json over the mesh
  assets/preview/lobby2/heartroot_a_top.png         plan view with the collision"""
import os, sys, math, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Vector, Euler, Matrix
import common as C
import l2_hra_util as U
import l2_hra_strands as S

OUT = os.path.join(C.PREVIEW_DIR, "lobby2")
OWN = ["L2_HR_RootHall_A", "L2_HR_RootHall_B", "L2_HR_Trunk", "L2_HR_Stair", "L2_HR_Cascade"]
HUT_AT = (10.1, 26.0, -12.1)
COLL = os.path.join(C.ROOT, "docs", "art-revamp2", "heartroot-collision.json")


def vc_material():
    m = bpy.data.materials.new("VC")
    nt = m.node_tree if m.node_tree else (setattr(m, "use_nodes", True) or m.node_tree)
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    at = nt.nodes.new("ShaderNodeVertexColor")
    at.layer_name = C.VC_ATTR
    gm = nt.nodes.new("ShaderNodeGamma")
    gm.inputs["Gamma"].default_value = 2.2
    nt.links.new(at.outputs["Color"], gm.inputs["Color"])
    nt.links.new(gm.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.8
    return m


def flat(name, hexstr, emit=0.0, alpha=1.0):
    m = bpy.data.materials.new(name)
    nt = m.node_tree if m.node_tree else (setattr(m, "use_nodes", True) or m.node_tree)
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*C.hex_to_linear(hexstr), 1)
    if emit:
        b.inputs["Emission Color"].default_value = (*C.hex_to_linear(hexstr), 1)
        b.inputs["Emission Strength"].default_value = emit
    if alpha < 1:
        b.inputs["Alpha"].default_value = alpha
        if hasattr(m, "surface_render_method"):
            m.surface_render_method = "BLENDED"
    return m


def import_glb(name, at=(0, 0, 0), yaw=0.0, mat=None):
    path = os.path.join(C.EXPORT_DIR, name + ".glb")
    if not os.path.exists(path):
        print("[assembled] missing", name)
        return []
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    obs = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
    for ob in obs:
        if ob.parent is not None:
            mw = ob.matrix_world.copy()
            ob.parent = None
            ob.matrix_world = mw
        ob.matrix_world = Matrix.Translation(U.bl(at)) @ Matrix.Rotation(math.radians(yaw), 4, "Z") @ ob.matrix_world
        if len(ob.data.color_attributes):
            m = mat.copy()
            for n in m.node_tree.nodes:
                if n.type == "VERTEX_COLOR":
                    n.layer_name = ob.data.color_attributes[0].name
            ob.data.materials.clear()
            ob.data.materials.append(m)
    return obs


def stage():
    scene = bpy.context.scene
    bpy.ops.mesh.primitive_cylinder_add(vertices=96, radius=C.s(75), depth=C.s(6), location=(0, 0, -C.s(3)))
    plaza = bpy.context.active_object
    plaza.data.materials.append(flat("Plaza", "#E9C7B4"))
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
    return cam


def shoot(cam, eye, target, path, vfov=70.0, res=(1536, 1024), ortho=None):
    scene = bpy.context.scene
    cd = cam.data
    if ortho:
        cd.type = "ORTHO"
        cd.ortho_scale = C.s(ortho)
    else:
        cd.type = "PERSP"
        cd.sensor_fit = "VERTICAL"
        cd.sensor_height = 24.0
        cd.lens = 12.0 / math.tan(math.radians(vfov / 2))
    cd.clip_end = 2000
    cam.location = U.bl(eye)
    cam.rotation_euler = (U.bl(target) - U.bl(eye)).to_track_quat("-Z", "Y").to_euler()
    scene.render.resolution_x, scene.render.resolution_y = res
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def box_wire(bm, c, size, yaw, pitch):
    """Lobby box: centre c, size (x width, y height, z length), yaw deg (bearing of +length), pitch deg (nose up)."""
    w, h, l = size
    Ry = Matrix.Rotation(math.radians(-yaw), 3, "Y")
    Rx = Matrix.Rotation(math.radians(pitch), 3, "X")
    M = Ry @ Rx
    vs = []
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                q = Vector((sx * w / 2, sy * h / 2, -sz * l / 2))   # +length toward -z (north) at yaw 0
                vs.append(bm.verts.new(U.bl(Vector(c) + M @ q)))
    for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
        bm.faces.new([vs[i] for i in f])


def collision_objects():
    if not os.path.exists(COLL):
        return []
    data = json.load(open(COLL))
    groups = {"walk": "#FF3030", "body": "#3050FF", "stair": "#FFB000", "cascade": "#20C0A0", "trunk": "#B030FF"}
    obs = []
    for g, col in groups.items():
        bm = bmesh.new()
        n = 0
        for b in data["boxes"]:
            if b["group"] != g:
                continue
            if b["shape"] == "cylinder":
                h, r = b["size"][1], b["size"][0] / 2
                ring = 20
                top = [bm.verts.new(U.bl(Vector(b["centre"]) + Vector((r * math.cos(2 * math.pi * k / ring), h / 2,
                                                                       r * math.sin(2 * math.pi * k / ring))))) for k in range(ring)]
                bot = [bm.verts.new(U.bl(Vector(b["centre"]) + Vector((r * math.cos(2 * math.pi * k / ring), -h / 2,
                                                                       r * math.sin(2 * math.pi * k / ring))))) for k in range(ring)]
                for k in range(ring):
                    bm.faces.new((top[k], top[(k + 1) % ring], bot[(k + 1) % ring], bot[k]))
            else:
                box_wire(bm, b["centre"], b["size"], b.get("yaw", 0.0), b.get("pitch", 0.0))
            n += 1
        if not n:
            continue
        me = bpy.data.meshes.new("Coll_" + g)
        bm.to_mesh(me)
        ob = bpy.data.objects.new("Coll_" + g, me)
        bpy.context.scene.collection.objects.link(ob)
        ob.modifiers.new("W", "WIREFRAME").thickness = C.s(0.22)
        ob.data.materials.append(flat("C_" + g, col, emit=2.5))
        obs.append(ob)
    return obs


def main():
    for coll in (bpy.data.objects, bpy.data.meshes, bpy.data.materials):
        for it in list(coll):
            coll.remove(it)
    os.makedirs(OUT, exist_ok=True)
    vc = vc_material()
    for a in OWN:
        import_glb(a, mat=vc)
    import_glb("L2_HR_Deck", at=(0, S.DECK_Y, 0), mat=vc)
    import_glb("L2_HR_Hut", at=HUT_AT, yaw=-40.0, mat=vc)
    import_glb("L2_HR_Peel", at=tuple(S.trunk_top_centre()), mat=vc)
    for o in bpy.data.objects:
        if o.type == "MESH" and o.name.endswith("_Glow"):
            o.data.materials.clear()
            o.data.materials.append(flat("Glow" + o.name, "#FFE2B8", emit=3.0))
    cam = stage()
    only = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if not only or "k1" in only:
        shoot(cam, (0, 9, 106), (0, 30, 0), os.path.join(OUT, "heartroot_a_assembled.png"))
    if not only or "turn" in only:
        for tag, b in (("S", 180), ("E", 90), ("N", 0), ("W", 270)):
            eye = S.polar(b, 150, 40)
            shoot(cam, eye, (0, 34, 0), os.path.join(OUT, f"heartroot_a_turn_{tag}.png"), res=(768, 1024), ortho=118)
    if not only or "coll" in only:
        wires = collision_objects()
        if wires:
            for m in bpy.data.materials:
                if m.name.startswith("VC"):
                    bsdf = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
                    bsdf.inputs["Alpha"].default_value = 0.45
                    if hasattr(m, "surface_render_method"):
                        m.surface_render_method = "BLENDED"
            for o in bpy.data.objects:
                if o.name.startswith(("L2_HR_Peel", "L2_HR_Hut")):
                    o.hide_render = True
            shoot(cam, (-75, 62, 85), (-4, 10, 6), os.path.join(OUT, "heartroot_a_collision.png"), vfov=50)
            shoot(cam, (75, 62, -85), (4, 10, -6), os.path.join(OUT, "heartroot_a_collision_2.png"), vfov=50)
            shoot(cam, (0, 160, 0.01), (0, 0, 0), os.path.join(OUT, "heartroot_a_top.png"), res=(1024, 1024), ortho=125)


main()
