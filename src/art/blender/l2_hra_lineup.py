"""Heartroot family lineup (pass 5): every F1 asset at one scale beside the 5-stud block figure, under the lantern-hour
beauty light, with the pilots L2_GrandGate and L2_House_B in frame. Reads the lineup .blend copies l2_mat.run saves.
    blender -b --factory-startup --python-exit-code 1 -P src/art/blender/l2_hra_lineup.py
Writes assets/preview/lobby2/heartroot_lineup.png (+ copy in docs/art-revamp2/shots/blender/pass5/)."""
import os, sys, math, shutil
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
import common as C
import l2_mat as M

# rows back -> front; each asset is packed left -> right by its own bounding box (studs), rows centred on x 0
ROWS = [["L2_HR_RootHall_B", "L2_HR_RootHall_A", "L2_HR_Trunk", "L2_HR_Peel"],
        ["L2_HR_Stair", "L2_HR_Cascade", "L2_HR_Deck", "L2_GrandGate", "L2_House_B"],
        ["L2_HR_Hut", "L2_HR_PodCluster", "L2_HangingPod", "L2_HR_BananaBunch", "L2_HR_RootCurl"]]
GAP = 8.0
PASS5 = os.path.join(C.ROOT, "docs", "art-revamp2", "shots", "blender", "pass5")


def load(name):
    with bpy.data.libraries.load(os.path.join(M.BLEND, name + ".blend")) as (src, dst):
        dst.objects = [n for n in src.objects if n.startswith(name + "__")]
    for o in dst.objects:
        bpy.context.scene.collection.objects.link(o)
    return dst.objects


def bbox(objs):
    pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    return (Vector([min(p[i] for p in pts) for i in range(3)]) / C.STUD,
            Vector([max(p[i] for p in pts) for i in range(3)]) / C.STUD)


def main():
    C.reset()
    every, y_front = [], 0.0
    for row in ROWS:
        items = [(n, load(n)) for n in row]
        boxes = [bbox(o) for _, o in items]
        width = sum(hi.x - lo.x for lo, hi in boxes) + GAP * (len(items) - 1)
        depth = max(hi.y - lo.y for lo, hi in boxes)
        x = -width / 2
        for (n, objs), (lo, hi) in zip(items, boxes):
            dx, dy = x - lo.x, (y_front - depth / 2) - (lo.y + hi.y) / 2
            for o in objs:
                o.location = (o.location.x + C.s(dx), o.location.y + C.s(dy), o.location.z - C.s(lo.z))
            x += hi.x - lo.x + GAP
            every += objs
        y_front -= depth + GAP
    bpy.context.view_layer.update()
    out = os.path.join(M.PREV2, "heartroot_lineup.png")
    M.render_beauty(out, every, view=(18, 26), char=True, size=(2048, 1152), margin=1.03)
    os.makedirs(PASS5, exist_ok=True)
    shutil.copy(out, os.path.join(PASS5, "heartroot_lineup.png"))
    print("wrote", out)


main()
