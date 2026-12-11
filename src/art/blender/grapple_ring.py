import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector
import common as C

NAME = "GrappleRing"


def star(bm, center, up, size, thick):
    """Puffy 5-point star in the XZ plane (faces +/-Y), one point aimed along `up`."""
    up = Vector(up).normalized()
    side = Vector((0, 1, 0)).cross(up)  # in-plane perpendicular
    outline = []
    for k in range(10):
        a = math.pi * k / 5
        r = size if k % 2 == 0 else size * 0.48
        outline.append(center + (up * math.cos(a) + side * math.sin(a)) * r)
    W = Vector((0, 1, 0))
    front = [bm.verts.new(p + W * thick * 0.5) for p in outline]
    back = [bm.verts.new(p - W * thick * 0.5) for p in outline]
    cf, cb = bm.verts.new(center + W * thick * 1.1), bm.verts.new(center - W * thick * 1.1)
    for k in range(10):
        j = (k + 1) % 10
        bm.faces.new((front[k], front[j], cf))
        bm.faces.new((back[j], back[k], cb))
        bm.faces.new((front[j], front[k], back[k], back[j]))


def build():
    cyan = C.material("Mat_GrappleCyan", "#5BE7FF", rough=0.3, spec=0.5)
    cream = C.material("Mat_GrappleCream", "#FFF4E0", rough=0.5)
    R, r = C.s(2.1), C.s(0.4)  # ring centre-line radius, tube radius -> ~5 studs outer diameter

    bm = bmesh.new()
    C.torus(bm, R, r, seg=32, sides=10)
    C.obj_from_bm(NAME + "_Ring", bm, [cyan])

    bm = bmesh.new()
    C.torus(bm, R - r * 0.92, r * 0.42, seg=32, sides=8, sx=1.0, sy=1.7)  # flat ribbon on the inner face
    C.obj_from_bm(NAME + "_InnerBand", bm, [cream])

    bm = bmesh.new()
    for ang, size in ((90, 0.40), (0, 0.28), (180, 0.28), (270, 0.28)):  # top star is bigger
        d = Vector((math.cos(math.radians(ang)), 0, math.sin(math.radians(ang))))
        star(bm, d * (R + r + C.s(size) * 0.55), d, C.s(size), C.s(0.16))
    C.obj_from_bm(NAME + "_StarNubs", bm, [cream], smooth=False)


C.run(NAME, build, budget=1500,
      feature="Ring stands upright in the XY plane (hole along Z). The TOP (+Y) star nub is ~40% bigger than the side/bottom ones.",
      pivot="origin at ring centre")
