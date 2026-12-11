"""FungiCluster_A/B/C (4A canon): five stout glowing dome mushrooms on a mossy rock mound.
Origin at the bottom centre of the mound (y=0). Caps are one flat colour so GlowBreathe/Neon can drive them alone."""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector, Matrix
import common as C

S = C.s


def build_variant(name, seed, mound, shrooms):
    rng = random.Random(seed)
    rock_m = C.material(f"Mat_{name}_Rock", "#7E7A70", rough=0.9)
    moss_m = C.material(f"Mat_{name}_Moss", "#4C6B47", rough=0.95, spec=0.2)
    stem_m = C.material(f"Mat_{name}_Stem", "#F3EBD8", rough=0.7)
    cap_m = C.material(f"Mat_{name}_Cap", "#6EE7E0", rough=0.4)

    # Mound: lumpy rock with one chunky moss cap on top
    sx, sy = mound
    ph = [rng.uniform(0, 6.28) for _ in range(3)]

    def lump(p, k, i):
        a = math.atan2(p.y, p.x)
        f = 1 + 0.09 * math.sin(3 * a + ph[0]) + 0.05 * math.sin(5 * a + ph[1])
        return Vector((p.x * sx * f, p.y * sy * f, p.z * (1 + 0.12 * math.sin(2 * a + ph[2])) if p.z > 0 else 0))
    bm = bmesh.new()
    prof = [(0, 0), (1.55, 0), (1.72, 0.2), (1.66, 0.46), (1.32, 0.66), (0.75, 0.8), (0, 0.85)]
    C.lathe(bm, [(S(r), S(z)) for r, z in prof], 14, mat=[0, 0, 0, 1, 1, 1], warp=lump)
    for a, d, r in ((rng.uniform(0, 6.28), 1.55, 0.42), (rng.uniform(0, 6.28), 1.45, 0.34)):  # loose boulders at the rim
        C.add(bm, "icosphere", C.trs((S(d * sx * math.cos(a)), S(d * sy * math.sin(a)), S(r)), (0, 0, a), (1.2, 1, 1.0)),
              subdivisions=1, radius=S(r))
    C.obj_from_bm(name + "_Mound", bm, [rock_m, moss_m])

    stems, caps = bmesh.new(), bmesh.new()
    for x, y, h, R, dx, dy, flat in shrooms:
        ch = R * (0.42 if flat else 0.78)
        r = R * 0.36  # stem at least a third of the cap width
        base = Vector((x, y, 0.5))
        top = Vector((x + dx, y + dy, h - ch * 0.85))
        mid = base.lerp(top, 0.5) + Vector((dx, dy, 0)) * -0.25  # gentle bow
        pts = [base, base.lerp(mid, 0.5), mid, mid.lerp(top, 0.5), top]
        C.sweep(stems, [p * C.STUD for p in pts], [S(r * f) for f in (1.3, 1.08, 1.0, 0.96, 0.94)], sides=8)
        tan = (top - mid.lerp(top, 0.5)).normalized()
        M = Matrix.Translation(top * C.STUD) @ Vector((0, 0, 1)).rotation_difference(tan).to_matrix().to_4x4()
        cprof = [(0, ch), (0.45 * R, 0.93 * ch), (0.78 * R, 0.7 * ch), (0.97 * R, 0.35 * ch), (R, 0.08 * ch),
                 (0.88 * R, 0), (0.45 * R, 0.08 * ch), (0, 0.16 * ch)]
        C.lathe(caps, [(S(a), S(b)) for a, b in cprof], 12, warp=lambda p, k, i: M @ p)
    C.obj_from_bm(name + "_Stems", stems, [stem_m])
    C.obj_from_bm(name + "_Caps", caps, [cap_m])


# (x, y, cap-top height, cap radius, lean dx, lean dy, flat cap?) in studs; Blender -y = Roblox +Z (front)
VARIANTS = [
    ("FungiCluster_A", dict(seed=4, mound=(1.0, 0.92), shrooms=[
        (0.1, 0.25, 2.75, 0.8, 0.05, 0.1, False),
        (-0.75, 0.0, 2.05, 0.72, -0.25, 0.0, False),
        (0.75, 0.05, 1.85, 0.65, 0.3, 0.05, False),
        (-0.05, -0.6, 1.5, 0.55, 0.0, -0.15, False),
        (-1.1, -0.45, 1.35, 0.42, -0.3, -0.1, False)]),
     "Tallest cap at the back centre; smallest pokes out front-left (-X, +Z)."),
    ("FungiCluster_B", dict(seed=17, mound=(1.05, 0.95), shrooms=[
        (0.4, 0.2, 2.6, 1.0, 0.25, 0.1, True),
        (-0.85, 0.35, 2.3, 0.62, -0.15, 0.1, False),
        (-0.9, -0.45, 1.6, 0.55, -0.25, -0.15, False),
        (0.3, -0.65, 1.3, 0.45, 0.1, -0.2, False),
        (1.3, -0.4, 1.4, 0.4, 0.3, -0.1, False)]),
     "One wide flat cap leans toward +X over the small ones."),
    ("FungiCluster_C", dict(seed=29, mound=(1.12, 0.88), shrooms=[
        (-0.9, 0.1, 2.9, 0.75, -0.15, 0.05, False),
        (0.15, 0.3, 2.0, 0.85, 0.05, 0.1, True),
        (1.0, -0.1, 1.7, 0.6, 0.3, -0.05, False),
        (-0.3, -0.55, 1.45, 0.5, 0.0, -0.2, False),
        (1.5, 0.4, 1.45, 0.42, 0.3, 0.15, False)]),
     "Long mound along X; tallest cap at the -X end, heights step down toward +X."),
]

for name, kw, feature in VARIANTS:
    C.run(name, lambda: build_variant(name, **kw), budget=1800, feature=feature,
          pivot="origin at the bottom centre of the mound (y=0)")
