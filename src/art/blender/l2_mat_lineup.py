"""Pilot lineup: the material-pass assets together, at one scale, beside the 5-stud block figure, under the lantern-hour
beauty light. Reads the .blend copies l2_mat.run() saves (assets/preview/lobby2/blend/), so run the asset scripts first.
    blender -b --factory-startup --python-exit-code 1 -P src/art/blender/l2_mat_lineup.py
Writes assets/preview/lobby2/pilot_lineup.png and copies it to docs/art-revamp2/shots/blender/pass4/."""
import os, sys, math, shutil
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import common as C
import l2_mat as M

# asset -> (x, y, yaw deg) in studs: the plaza sector is the floor (wide arc at the back), the rest stand on it
LAYOUT = {"L2_PlazaSector_A": (0, 2, 180), "L2_GrandGate": (-15, 52, 0), "L2_House_B": (22, 50, 0),
          "L2_LanternPost": (4, 24, 0), "L2_Balustrade": (-25, 15, 0)}
PASS3 = os.path.join(C.ROOT, "docs", "art-revamp2", "shots", "blender", "pass4")


def main():
    C.reset()
    objs = []
    for name, (x, y, yaw) in LAYOUT.items():
        path = os.path.join(M.BLEND, name + ".blend")
        with bpy.data.libraries.load(path) as (src, dst):
            dst.objects = [n for n in src.objects if n.startswith(name + "__")]
        for o in dst.objects:
            bpy.context.scene.collection.objects.link(o)
            o.location = (C.s(x), C.s(y), 0)
            o.rotation_euler = (0, 0, math.radians(yaw))
            objs.append(o)
    bpy.context.view_layer.update()
    out = os.path.join(M.PREV2, "pilot_lineup.png")
    M.render_beauty(out, objs, view=(22, 24), char=True, size=(2048, 1152), margin=1.04)
    os.makedirs(PASS3, exist_ok=True)
    shutil.copy(out, os.path.join(PASS3, "pilot_lineup.png"))
    print("wrote", out)


main()
