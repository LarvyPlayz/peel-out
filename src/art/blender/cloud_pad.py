import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
import common as C

NAME = "CloudPad"


def build():
    base_m = C.material("Mat_PadBase", "#D9E4FA", rough=0.6)   # cloud white nudged toward sky blue
    puff_m = C.material("Mat_PadCloud", "#F7F9FF", rough=0.85, spec=0.2)

    bm = bmesh.new()
    C.add(bm, "cone", C.trs((0, 0, C.s(0.6))), cap_ends=True, cap_tris=False, segments=24,
          radius1=C.s(4.4), radius2=C.s(4.6), depth=C.s(1.2))
    base = C.obj_from_bm(NAME + "_Base", bm, [base_m])
    C.bevel(base, C.s(0.4), segments=2)

    bm = bmesh.new()
    # big flat-topped centre puff = the bounce surface
    C.add(bm, "uvsphere", C.trs((0, 0, C.s(1.5)), scale=(1, 1, 0.42)), u_segments=16, v_segments=10, radius=C.s(3.6))
    for i in range(8):
        a = 2 * math.pi * i / 8 + math.radians(11)
        r = C.s(1.55 if i % 2 else 1.4)
        C.add(bm, "uvsphere", C.trs((C.s(3.55) * math.cos(a), C.s(3.55) * math.sin(a), C.s(1.55)), scale=(1, 1, 0.78)),
              u_segments=12, v_segments=8, radius=r)
    # small baby puff hanging off the +X side: orientation tell
    C.add(bm, "uvsphere", C.trs((C.s(4.9), 0, C.s(0.7))), u_segments=12, v_segments=8, radius=C.s(0.75))
    C.obj_from_bm(NAME + "_Puffs", bm, [puff_m])


C.run(NAME, build, budget=3000,
      feature="Small baby cloud puff hangs low on the +X side of the pad.",
      pivot="origin at bottom centre (ground contact)")
