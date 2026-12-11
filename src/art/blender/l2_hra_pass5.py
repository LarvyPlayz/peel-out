"""Pass-5 review renders for the whole Heartroot (material system v3; not an asset, exports nothing). Run after the
asset scripts (reads the .blend copies l2_mat.run saves, so every part carries its textured preview material):
  assets/preview/lobby2/heartroot_assembled_raw.png   K1 camera: lobby (0, 9, 106) -> (0, 30, 0), 70 deg vertical FOV
  assets/preview/lobby2/heartroot_turn_{S,E,N,W}.png  four ortho sides
Lantern-hour light as l2_mat.render_beauty (low warm key 60 deg left of the camera, lavender fill, bloom on Glow/Water).
Dress: a dozen L2_HR_PodCluster and four L2_HR_BananaBunch hung (pivot = top) under the Peel, the deck rim and the
root arches; their top points are found by ray casts against the placed meshes and written to
docs/art-revamp2/heartroot-dress.json for the Studio builder. Montage: python src/art/blender/l2_hra_pass5_sheet.py
    blender -b --factory-startup --python-exit-code 1 -P src/art/blender/l2_hra_pass5.py [-- k1 turn]"""
import os, sys, math, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
import common as C
import l2_mat as M
import l2_hra_util as U
import l2_hra_strands as S
import l2_hra_braid as Bd

OUT = M.PREV2
DRESS = os.path.join(C.ROOT, "docs", "art-revamp2", "heartroot-dress.json")
LCOLL = os.path.join(C.ROOT, "docs", "art-revamp2", "lobby2-collision.json")


def hut_slot():
    """TreehouseHut slot from lobby2-collision.json: (bottom-centre lobby point, yaw deg)."""
    d = json.load(open(LCOLL))
    p = next(q for q in d["parts"] if q["name"] == "TreehouseHut")
    x, y, z = p["cframe"][:3]
    return (x, y - p["size"][1] / 2, z), p["eulerXYZdeg"][1]


HUT_AT, HUT_YAW = hut_slot()
TREE = [("L2_HR_RootHall_A", (0, 0, 0), 0), ("L2_HR_RootHall_B", (0, 0, 0), 0), ("L2_HR_Trunk", (0, 0, 0), 0),
        ("L2_HR_Stair", (0, 0, 0), 0), ("L2_HR_Cascade", (0, 0, 0), 0), ("L2_HR_Deck", (0, S.DECK_Y, 0), 0),
        ("L2_HR_Hut", HUT_AT, HUT_YAW), ("L2_HR_Peel", tuple(S.trunk_top_centre()), 0)]
# Dress (S02_r1b / K1_r2 / K3_r1): (asset, how, plan bearing, plan radius, yaw). how = "peel": hang from the Peel
# underside; "deck": from the deck rim underside; "root": from the underside of a root arch (ray up from the plaza).
# pass6 (H4 / H6, S02_r1b + K1_r2): 6 big green bunches under the crown's inner rim, 6 pod clusters under the crown,
# 8 single pods along the deck rim, 6 single pods under the great roots' arches at different heights.
BUNCH, CLUSTER, POD = "L2_HR_BananaBunch", "L2_HR_PodCluster", "L2_HangingPod"
HANG = ([(BUNCH, "peel", b, 15.0, b * 2) for b in (145, 215, 90, 270, 0, 35)]
        + [(CLUSTER, "peel", b, 21.0, b) for b in (120, 170, 200, 240, 300, 60)]
        + [(POD, "deck", b, 18.8, 0) for b in (200, 228, 262, 300, 335, 20, 50, 80)]
        + [(POD, "root", b, r, 0) for b, r in ((140, 26.0), (110, 30.0), (235, 28.0), (290, 30.0), (320, 30.0), (40, 30.0))])
HEIGHT = {n: json.load(open(C.MANIFEST))[n]["size_studs"]["y"] for n in (BUNCH, CLUSTER, POD)}


def load(name, at, yaw):
    """Objects <name>__* from the asset's lineup .blend, placed at lobby point `at`, yaw deg (Roblox Y = Blender Z)."""
    path = os.path.join(M.BLEND, name + ".blend")
    assert os.path.exists(path), f"run the {name} script first ({path})"
    with bpy.data.libraries.load(path) as (src, dst):
        dst.objects = [n for n in src.objects if n.startswith(name + "__")]
    obs = []
    for o in dst.objects:
        o = o.copy()   # one library datablock may be placed many times (pods)
        bpy.context.scene.collection.objects.link(o)
        o.matrix_world = Matrix.Translation(U.bl(at)) @ Matrix.Rotation(math.radians(yaw), 4, "Z")
        obs.append(o)
    return obs


def bvh(objs):
    vs, tri = [], []
    for o in objs:
        base = len(vs)
        vs += [o.matrix_world @ v.co for v in o.data.vertices]
        tri += [[base + i for i in p.vertices] for p in o.data.polygons]
    return BVHTree.FromPolygons(vs, tri)


def hang_points(groups):
    """Top point (lobby) for every HANG entry by a ray up from below the surface it hangs from."""
    trees = {k: bvh(v) for k, v in groups.items()}
    out = []
    for asset, how, b, r, yaw in HANG:
        p = S.polar(b, r)
        if how == "peel":
            o, tree = U.bl((p.x, 30.0, p.z)), trees["peel"]
        elif how == "deck":
            o, tree = U.bl((p.x, 14.0, p.z)), trees["deck"]
        else:   # the highest root underside along the bearing within r +- 8: the crown of an arch
            best = None
            for k, db in ((k, db) for k in range(-16, 17) for db in range(-15, 16, 5)):
                q = S.polar(b + db, r + 0.5 * k)
                if abs(q.x) < S.NS_X + 1.5 and -52 < q.z < 54:
                    continue
                p2 = Vector((q.x, 0, q.z))
                if min((p2 - (a + (c - a) * max(0.0, min(1.0, (p2 - a).dot(c - a) / (c - a).length_squared)))).length
                       for a, c in zip(Bd.EW_ROUTE, Bd.EW_ROUTE[1:])) < 4.6:
                    continue
                h = trees["root"].ray_cast(U.bl((q.x, 0.5, q.z)), Vector((0, 0, 1)), C.s(80))
                if h[0] is not None and (best is None or h[0].z > best[0].z):
                    best = h
            hit = best
        if how != "root":   # nearest surface to the requested spot (the pinwheel opens gaps between petals)
            hit = (None,)
            for dr, db in ((0, 0), (1.5, 0), (-1.5, 0), (0, 6), (0, -6), (3, 6), (3, -6), (-3, 6), (-3, -6), (0, 12), (0, -12)):
                q = S.polar(b + db, r + dr)
                hit = tree.ray_cast(U.bl((q.x, U.lv(o).y, q.z)), Vector((0, 0, 1)), C.s(80))
                if hit[0] is not None:
                    break
        assert hit[0] is not None, f"nothing to hang {asset} from at bearing {b} r {r}"
        q = U.lv(hit[0])
        top = Vector((q.x, q.y + 0.3, q.z))   # tuck the pivot into the surface
        bottom = top.y - HEIGHT[asset]
        fl = S.floor_y(q.x, q.z)
        assert bottom > fl + 6.0, f"{asset} at {b}/{r} hangs into head height ({bottom:.1f})"
        in_path = abs(q.x) < S.NS_X + 1 and -52 < q.z < 54 and bottom < fl + S.NS_CLEAR
        assert not in_path, f"{asset} at {b}/{r} hangs into the hall path"
        p2 = Vector((q.x, 0, q.z))
        ew = min((p2 - (a + (c - a) * max(0.0, min(1.0, (p2 - a).dot(c - a) / (c - a).length_squared)))).length
                 for a, c in zip(Bd.EW_ROUTE, Bd.EW_ROUTE[1:]))
        assert ew > 4.5 or bottom >= fl + S.EW_CLEAR + 0.3, f"{asset} at {b}/{r} hangs into the east-west way"
        out.append(dict(asset=asset, hang_from=how, top=[round(top.x, 2), round(top.y, 2), round(top.z, 2)],
                        yaw=yaw, bottom_y=round(bottom, 2)))
    return out


def pod_light(p, power=180.0):
    d = bpy.data.lights.new("_Pod", "POINT")
    d.color, d.energy, d.shadow_soft_size, d.use_shadow = C.hex_to_linear("#FFB878"), power, C.s(1.2), False
    o = bpy.data.objects.new("_Pod", d)
    bpy.context.scene.collection.objects.link(o)
    o.location = U.bl(p)


def lights(view_az, sc):
    """Lantern-hour rig of l2_mat.render_beauty, relative to a camera at azimuth view_az (deg, 0 = from -Y)."""
    temp = []

    def sun(nm, az, el, hexc, energy, shadow, angle):
        d = bpy.data.lights.new(nm, "SUN")
        d.color, d.energy, d.angle, d.use_shadow = C.hex_to_linear(hexc), energy, math.radians(angle), shadow
        o = bpy.data.objects.new(nm, d)
        sc.collection.objects.link(o)
        a, e = math.radians(az), math.radians(el)
        v = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
        o.rotation_euler = (-v).to_track_quat("-Z", "Y").to_euler()
        temp.append(o)
    sun("_Key", view_az - 60, 14, "#FFC78F", 4.2, True, 6)
    sun("_Fill", view_az + 150, 35, "#A99BE6", 1.1, False, 20)
    return temp


def stage():
    sc = bpy.context.scene
    world = bpy.data.worlds.new("_BeautyWorld")
    if world.node_tree is None:
        world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (*C.hex_to_linear("#8C84D0"), 1)
    bg.inputs["Strength"].default_value = 0.75
    sc.world = world
    sc.render.engine = "BLENDER_EEVEE"
    sc.eevee.taa_render_samples = 64
    sc.view_settings.view_transform, sc.view_settings.look = "Standard", "None"
    sc.render.image_settings.file_format = "PNG"
    g = C._box_obj("_Plaza", (C.s(-140), C.s(-140), C.s(-0.4)), (C.s(140), C.s(140), 0), "#E8D2CC")
    cd = bpy.data.cameras.new("_Cam")
    cam = bpy.data.objects.new("_Cam", cd)
    sc.collection.objects.link(cam)
    sc.camera = cam
    return cam, bg, g


def shoot(cam, bg, objs, eye, target, path, vfov=70.0, res=(1536, 1024), ortho=None):
    sc = bpy.context.scene
    cd = cam.data
    if ortho:
        cd.type, cd.ortho_scale = "ORTHO", C.s(ortho)
    else:
        cd.type, cd.sensor_fit, cd.sensor_height = "PERSP", "VERTICAL", 24.0
        cd.lens = 12.0 / math.tan(math.radians(vfov / 2))
    cd.clip_end = 3000
    cam.location = U.bl(eye)
    cam.rotation_euler = (U.bl(target) - U.bl(eye)).to_track_quat("-Z", "Y").to_euler()
    d = U.bl(eye) - U.bl(target)
    temp = lights(math.degrees(math.atan2(d.x, -d.y)), sc)
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.resolution_percentage = 100
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    glow = [o for o in objs if o.get("l2_material") in ("Glow", "Water")]
    if glow:   # bloom exactly as l2_mat.render_beauty
        hold = [o for o in sc.objects if o.type == "MESH" and o not in glow]
        for o in hold:
            o.is_holdout = True
        st = bg.inputs["Strength"].default_value
        bg.inputs["Strength"].default_value = 0.0
        sc.render.film_transparent = True
        gpath = path[:-4] + "_glowpass.png"
        sc.render.filepath = gpath
        bpy.ops.render.render(write_still=True)
        for o in hold:
            o.is_holdout = False
        sc.render.film_transparent = False
        bg.inputs["Strength"].default_value = st
        base, g = M._pixels(path), M._pixels(gpath)
        os.remove(gpath)
        s = res[0] / 1024
        bloom = 0.55 * M._gblur(g[..., :3], 6 * s) + 0.45 * M._gblur(g[..., :3], 22 * s)
        out = base[..., :3] + 0.7 * bloom * M.np.array([1.0, 0.9, 0.75])
        M._save(M.np.dstack([out, M.np.ones(out.shape[:2])]), path)
    for o in temp:
        bpy.data.objects.remove(o)


def main():
    for coll in (bpy.data.objects, bpy.data.meshes, bpy.data.materials):
        for it in list(coll):
            coll.remove(it)
    C.BUILT.clear()
    placed = {}
    for name, at, yaw in TREE:
        placed[name] = load(name, at, yaw)
    bpy.context.view_layer.update()
    groups = {"peel": [o for o in placed["L2_HR_Peel"] if o.get("l2_material") not in ("Glow",)],
              "deck": placed["L2_HR_Deck"],
              "root": placed["L2_HR_RootHall_A"] + placed["L2_HR_RootHall_B"]}
    pts = hang_points(groups)
    objs = [o for v in placed.values() for o in v]
    for h in pts:
        objs += load(h["asset"], h["top"], h["yaw"])
        if h["asset"] != BUNCH:   # pass6: the pods are the scene's warm lights (Studio: a PointLight per pod glass)
            fr = (0.27, 0.55, 0.83) if h["asset"] == CLUSTER else (0.62,)
            for f in fr:
                pod_light(Vector(h["top"]) - Vector((0, HEIGHT[h["asset"]] * f, 0)))
    tris = {n: sum(C.tris(o) for o in v) for n, v in placed.items()}
    dress_tris = sum(C.tris(o) for o in objs) - sum(tris.values())
    data = dict(about=("Heartroot dress (pass 5): pod clusters and banana bunches hung under the Peel, the deck rim "
                       "and the root arches. Lobby-local studs (origin = tree centre on the plaza, x east, y up, "
                       "z south). top = the asset's pivot (top centre); yaw = degrees about +Y (CFrame.Angles(0, "
                       "math.rad(yaw), 0)). Non-colliding dress. Written by src/art/blender/l2_hra_pass5.py."),
                tree_parts={n: [o.name for o in v] for n, v in placed.items()},
                tree_tris=tris, tree_tris_total=sum(tris.values()), dress_tris_placed=dress_tris,
                hangers=pts)
    with open(DRESS, "w") as f:
        json.dump(data, f, indent=1)
    print("[pass5] tree tris", tris, "total", sum(tris.values()), "dress (placed)", dress_tris)
    cam, bg, ground = stage()
    only = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if not only or "k1" in only:
        shoot(cam, bg, objs, (0, 9, 106), (0, 30, 0), os.path.join(OUT, "heartroot_assembled_raw.png"))
    if not only or "turn" in only:
        for tag, b in (("S", 180), ("E", 90), ("N", 0), ("W", 270)):
            eye = S.polar(b, 220, 50)
            shoot(cam, bg, objs, eye, (0, 44, 0), os.path.join(OUT, f"heartroot_turn_{tag}.png"), res=(1200, 768),
                  ortho=128)
    if "k3" in only:      # K3_grand_gate_r1: from the spawn side over the cascade, through the hall
        shoot(cam, bg, objs, (-6, 8, 66), (0, 20, 0), os.path.join(OUT, "heartroot_k3.png"), vfov=62)
    if "crown" in only:   # limbs under the Peel
        shoot(cam, bg, objs, (70, 44, 70), (0, 56, 0), os.path.join(OUT, "heartroot_crown.png"), vfov=50)
    if "under" in only:
        shoot(cam, bg, objs, (0, 4, 40), (0, 22, 0), os.path.join(OUT, "heartroot_under.png"), vfov=80)


main()
