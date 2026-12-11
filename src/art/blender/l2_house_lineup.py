"""F2 buildings lineup: House_A / House_B (pilot) / House_C as the market street, at their real relative positions and
facings from lobby2-collision.json (E1 / E2 / E3 body centres), the YardTower beside them (its real slot is across the
lobby), and the family props + the pilot LanternPost on the street in front, with the block figure, lantern-hour light.
Scene axes: X = world z (south), Y = world x (east), so the house fronts (-Y local = world west) face the camera.
Reads the .blend copies l2_mat.run() saves, so run the asset scripts first.
    blender -b --factory-startup --python-exit-code 1 -P src/art/blender/l2_house_lineup.py
Writes assets/preview/lobby2/buildings_lineup.png and copies it to docs/art-revamp2/shots/blender/pass5/."""
import os, sys, json, math, shutil
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import common as C
import l2_mat as M

COL = json.load(open(os.path.join(C.ROOT, "docs", "art-revamp2", "lobby2-collision.json")))
BODY = {p["name"]: p["cframe"][:3] for p in COL["parts"]}
STREET_X = 46.0                      # the houses' west walls are world x 44..50; the street runs in front of them


def slot(part, ox=0.0):
    x, _, z = BODY[part]
    return (z, x - STREET_X + ox)


LAYOUT = {   # asset -> (scene X, scene Y, yaw deg)
    "L2_House_A": (*slot("E1_Body"), 0), "L2_House_B": (*slot("E2_Body"), 0), "L2_House_C": (*slot("E3_Body"), 0),
    "L2_YardTower": (-60, 9, 0),                      # beside the row (real slot: x -66..-48, z -34..-16, front east)
    "L2_MarketStall": (-15, -14, 0), "L2_Awning_A": (-3, -11, 0), "L2_Awning_B": (14, -11, 0),
    "L2_NoticeBoard": (36, -14, 0), "L2_SignPost": (-40, -12, 0), "L2_LanternPost": (5, -17, 0),
}
PASS5 = os.path.join(C.ROOT, "docs", "art-revamp2", "shots", "blender", "pass9")


def main():
    C.reset()
    objs = []
    for name, (x, y, yaw) in LAYOUT.items():
        with bpy.data.libraries.load(os.path.join(M.BLEND, name + ".blend")) as (src, dst):
            dst.objects = [n for n in src.objects if n.startswith(name + "__")]
        assert dst.objects, name
        for o in dst.objects:
            bpy.context.scene.collection.objects.link(o)
            o.location = (C.s(x), C.s(y), 0)
            o.rotation_euler = (0, 0, math.radians(yaw))
            objs.append(o)
        objs += M.hook_pods(name, (x, y, 0), yaw)   # the game hangs a pod on every lantern hook (pass 6)
    bpy.context.view_layer.update()
    out = os.path.join(M.PREV2, "buildings_lineup.png")
    M.render_beauty(out, objs, view=(18, 20), char=True, size=(2560, 1280), margin=1.03)
    os.makedirs(PASS5, exist_ok=True)
    shutil.copy(out, os.path.join(PASS5, "buildings_lineup.png"))
    print("wrote", out, {k: v for k, v in LAYOUT.items()})


main()
