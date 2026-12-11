import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector, Matrix
import common as C

NAME = "CrystalCluster"


def crystal(bm, base, tilt_deg, heading_deg, length, radius, sides=6):
    """Hex prism with a pointed tip; base sits at `base`, leans `tilt_deg` toward heading."""
    rot = Matrix.Rotation(math.radians(heading_deg), 3, "Z") @ Matrix.Rotation(math.radians(tilt_deg), 3, "Y")
    base = Vector(base)

    def P(x, y, z):
        return base + rot @ Vector((x, y, z))

    ring = lambda z, r: [bm.verts.new(P(r * math.cos(2 * math.pi * k / sides), r * math.sin(2 * math.pi * k / sides), z))
                         for k in range(sides)]
    bot, shoulder = ring(-radius * 0.6, radius * 0.85), ring(length * 0.72, radius)
    tip = bm.verts.new(P(0, 0, length))
    bm.faces.new(bot[::-1])
    for k in range(sides):
        j = (k + 1) % sides
        bm.faces.new((bot[k], bot[j], shoulder[j], shoulder[k]))
        bm.faces.new((shoulder[k], shoulder[j], tip))


def build():
    rock = C.material("Mat_CrystalRock", "#A897CC", rough=0.8)
    pastel = {
        "Lavender": C.material("Mat_CrystalLavender", "#C9B8E8", rough=0.15, spec=0.6),
        "Pink": C.material("Mat_CrystalPink", "#FFB8E2", rough=0.15, spec=0.6),   # pastel of portal pink
        "Cyan": C.material("Mat_CrystalCyan", "#B5F3FF", rough=0.15, spec=0.6),   # pastel of grapple cyan
    }
    bm = bmesh.new()
    C.add(bm, "icosphere", C.trs((0, 0, C.s(0.35)), scale=(1.15, 1.0, 0.42)), subdivisions=2, radius=C.s(2.2))
    ob = C.obj_from_bm(NAME + "_BaseRock", bm, [rock], smooth=True)

    # (colour, x, y, tilt, heading, length, radius) - the tallest one leans toward +X
    spec = [("Lavender", 0.0, 0.0, 12, 0, 5.4, 0.75),
            ("Pink", -0.9, 0.6, 28, 150, 3.6, 0.6),
            ("Cyan", 0.4, -1.0, 30, 290, 3.2, 0.55),
            ("Pink", 1.1, 0.7, 34, 40, 2.6, 0.5),
            ("Cyan", -1.0, -0.6, 40, 215, 2.3, 0.45),
            ("Lavender", 1.3, -0.4, 50, 340, 1.7, 0.4)]
    for i, (col, x, y, tilt, head, L, r) in enumerate(spec, 1):
        bm = bmesh.new()
        crystal(bm, (C.s(x), C.s(y), C.s(0.55)), tilt, head, C.s(L), C.s(r))
        cr = C.obj_from_bm(f"{NAME}_Crystal{i}{col}", bm, [pastel[col]], smooth=True)
        C.bevel(cr, C.s(0.07), segments=1, angle=20)


C.run(NAME, build, budget=1000,
      feature="Tallest lavender crystal (Crystal1) leans toward +X.",
      pivot="origin at bottom centre of the base rock")
