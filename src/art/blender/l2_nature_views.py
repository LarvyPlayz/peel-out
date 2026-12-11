"""F4 Nature assembly views (Blender; run the island scripts first, they save assets/preview/lobby2/blend/*.blend):
  island_ring.png      12 skirts (A/B alternating, 30 deg steps) round the r-70 rim: from above | from the side
  island_underside.png ring + IslandKeel at Y -6, seen from below-side
  keel_below.png       the keel alone from below-side (l2_nature_compare.py puts it beside K8_r1 as keel_compare.png)
  nature_lineup.png    every F4 asset at one scale with the block figure and pilot assets, lantern-hour light
Copies everything to docs/art-revamp2/shots/blender/pass5/.
    blender -b --factory-startup --python-exit-code 1 -P src/art/blender/l2_nature_views.py [-- ring|lineup]"""
import os, sys, math, shutil
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
import numpy as np
import common as C
import l2_mat as M
import l2_nature_util as U

PASS5 = os.path.join(C.ROOT, "docs", "art-revamp2", "shots", "blender", "pass9")   # pass 9 blossoms + leaves (pass 8 material rebuild; keel rounds 1-3: pass5-7)
UNDER = dict(fill="#FFD2B8", fill_e=1.3, sky="#C3A6DC", key="#FFC78F")   # lantern-hour key + pink cloud-sea bounce


def load(name, x=0.0, y=0.0, z=0.0, yaw=0.0):
    path = os.path.join(M.BLEND, name + ".blend")
    with bpy.data.libraries.load(path) as (src, dst):
        dst.objects = [n for n in src.objects if n.startswith(name + "__")]
    out = []
    for o in dst.objects:
        if any(p.name == o.name for p in bpy.context.scene.objects):   # second instance: copy
            o = o.copy()
        bpy.context.scene.collection.objects.link(o)
        o.location = (C.s(x), C.s(y), C.s(z))
        o.rotation_euler = (0, 0, math.radians(yaw))
        out.append(o)
    return out


def side_by_side(paths, out):
    ims = [M._pixels(p) for p in paths]
    h = max(a.shape[0] for a in ims)
    row = np.concatenate([np.pad(a, ((h - a.shape[0], 0), (0, 0), (0, 0)), constant_values=1) for a in ims], axis=1)
    M._save(row, out)
    for p in paths:
        os.remove(p)


def copy(p):
    os.makedirs(PASS5, exist_ok=True)
    shutil.copy(p, os.path.join(PASS5, os.path.basename(p)))
    print("wrote", p)


def ring():
    C.reset()
    objs = []
    for i in range(12):
        objs += load("L2_IslandSkirt_A" if i % 2 == 0 else "L2_IslandSkirt_B", yaw=30 * i)
    bpy.context.view_layer.update()
    a, b = os.path.join(M.PREV2, "_ring_a.png"), os.path.join(M.PREV2, "_ring_b.png")
    M.render_beauty(a, objs, view=(20, 55), char=False, size=(1024, 1024), margin=1.05)
    M.render_beauty(b, objs, view=(20, 6), char=False, size=(1024, 1024), margin=1.05)
    out = os.path.join(M.PREV2, "island_ring.png")
    side_by_side([a, b], out)
    copy(out)
    keel = load("L2_IslandKeel", z=-6)
    bpy.context.view_layer.update()
    C.BUILT[:] = objs + keel
    out = os.path.join(M.PREV2, "island_underside.png")
    U.render_free("island_underside", 30, -18, out, **UNDER)
    copy(out)
    # aerial hero direction: lobby camera (150, 120, 170) looking at (0, 5, 0) (Roblox x, y up, z south ->
    # Blender x, -z, y), with a flat stand-in for the plaza disc so the underside peeks out below it
    disc = C._box_obj("_PlazaStandIn", (0, 0, 0), (1, 1, 1), "#EBC4B0")
    bpy.ops.object.select_all(action="DESELECT")
    bm = bmesh.new()
    C.lathe(bm, [(0, 0), (C.s(61), 0), (C.s(61), C.s(-6)), (0, C.s(-6))], 48)
    bm.to_mesh(disc.data)
    bm.free()
    disc.data.materials.clear()
    disc.data.materials.append(M.preview_material("Flagstone"))
    M.box_uv(disc, M.SPEC["Flagstone"]["studs_per_repeat"])
    C.paint(disc, "#F9E4CC", "#EBC4B0", "#B893B4", ao=0.0, ground=None)
    C.BUILT[:] = objs + keel + [disc]
    out = os.path.join(M.PREV2, "keel_aerial.png")
    U.render_free("keel_aerial", 30, 20, out, persp=((150, -170, 120), (0, 0, 5), 50), **UNDER)
    copy(out)
    for o in objs + [disc]:
        o.hide_render = True
    C.BUILT[:] = keel
    out = os.path.join(M.PREV2, "keel_below.png")
    U.render_free("keel_below", 30, -22, out, **UNDER)
    copy(out)


# asset -> (x, y, yaw) in studs; pilots for scale (GrandGate, LanternPost, Balustrade) behind
LINEUP = {"L2_LeafPlant_A": (-40, -34, 0), "L2_LeafPlant_B": (-30, -34, 0), "L2_Bush_A": (-22, -34, 0),
          "L2_Bush_B": (-14, -34, 0), "L2_FlowerBed": (-4, -34, 0), "L2_PottedPlant": (5, -34, 0),
          "L2_GrassTuft": (10, -34, 0), "L2_Blossom": (14, -34, 0), "L2_Vine": (24, -34, 0),
          "L2_Palm_A": (-42, -8, 0), "L2_Palm_B": (-26, -8, 0), "L2_Tree_A": (-10, -8, 0), "L2_Tree_B": (6, -8, 0),
          "L2_LanternPost": (16, -8, 0), "L2_Boulder_A": (26, -8, 0), "L2_Boulder_B": (38, -8, 0),
          "L2_Boulder_C": (48, -8, 0),
          "L2_FloatRock": (-46, 30, 0), "L2_IsletBody": (-22, 34, 0), "L2_GrandGate": (8, 34, 0),
          "L2_HighIslet": (30, 30, 0), "L2_FallSheet": (42, 30, 0), "L2_Balustrade": (8, 14, 0),
          "L2_RopeBridgeFar": (60, 20, 90)}
LIFT = {"L2_Vine": 6, "L2_FloatRock": 15, "L2_IsletBody": 30, "L2_HighIslet": 12, "L2_FallSheet": 44,
        "L2_RopeBridgeFar": 5}


def lineup():
    C.reset()
    objs = []
    for name, (x, y, yaw) in LINEUP.items():
        if name.startswith("L2_IslandSkirt"):
            continue   # skirts are r-70 rim pieces; shown in island_ring.png
        objs += load(name, x, y, LIFT.get(name, 0), yaw)
        objs += M.hook_pods(name, (x, y, LIFT.get(name, 0)), yaw)   # pods on lantern hooks (pass 6)
    bpy.context.view_layer.update()
    out = os.path.join(M.PREV2, "nature_lineup.png")
    M.render_beauty(out, objs, view=(22, 20), char=True, size=(2048, 1152), margin=1.04)
    copy(out)


args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["ring", "lineup"]
if "ring" in args:
    ring()
if "lineup" in args:
    lineup()
