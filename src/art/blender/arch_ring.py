"""ArchRing: one-piece voussoir ring (intrados r5, extrados r8) with a flat-topped cream keystone and spandrels filling
the opening's top corners to a 10x5 rectangle (ref 06, top-right). Faces Blender +Y; back plane at y=0.
Pivot springing-line centre."""
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
import common as C

S = C.s
NAME = "ArchRing"
RI, RO, N = 5.0, 8.0, 9  # intrados, extrados, stone count (odd: the middle one is the keystone)


def pt(r, a):
    return (r * math.cos(a), r * math.sin(a))


def build():
    stone_m = C.material(NAME + "_Stones", "#D2AE7E", rough=0.85)
    key_m = C.material(NAME + "_Keystone", "#F3E4C6", rough=0.85)
    span_m = C.material(NAME + "_Spandrel", "#F6E3C2", rough=0.9)

    stones, key = bmesh.new(), bmesh.new()
    for k in range(N):
        a0, a1 = math.pi * k / N, math.pi * (k + 1) / N
        if k == N // 2:  # keystone: radial sides run up to a flat top at z = RO
            top = lambda a: (RO / math.tan(a), RO)
            C.prism(key, [pt(RI - 0.2, a0), top(a0), top(a1), pt(RI - 0.2, a1)], 0.0, 0.6, inset=0.08)
        else:
            C.prism(stones, [pt(RI, a0), pt(RO, a0), pt(RO, a1), pt(RI, a1)], 0.0, 0.5, inset=0.12)
    C.obj_from_bm(NAME + "_Stones", stones, [stone_m], smooth=False)
    C.obj_from_bm(NAME + "_Keystone", key, [key_m], smooth=False)

    # spandrels: inside the 10x5 rectangle, outside the intrados polygon (left + right corner pieces)
    bm = bmesh.new()
    half = [pt(RI, math.pi * k / N) for k in range(N // 2 + 1)] + [(0.0, RI)]
    right = half + [(RI, RI)]
    C.prism(bm, right, 0.0, 0.42)
    C.prism(bm, [(-x, z) for x, z in reversed(right)], 0.0, 0.42)
    C.obj_from_bm(NAME + "_Spandrel", bm, [span_m], smooth=False)
    C.fit(16, 8, 0.6, anchor=("c", "min", "min"))


C.run(NAME, build, budget=400, feature="Cream keystone at the crown; ring opens downward (springing line at y=0).",
      pivot="origin at springing-line centre on the back plane (Blender y=0); arch faces Blender +Y (Roblox -Z)", az=200, el=10)
