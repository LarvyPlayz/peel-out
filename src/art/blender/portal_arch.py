import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector
import common as C

NAME = "PortalArch"
HALF_W = C.s(4.6)     # half-width of the opening
ARC_Z = C.s(9.2)      # height where the round top of the opening starts


def opening_outline(n_arc=24, z0=0.02):
    """Opening shape (XZ plane): straight sides from z0 up to ARC_Z, semicircle on top."""
    pts = [Vector((-HALF_W, 0, z0))]
    pts += [Vector((-HALF_W * math.cos(math.pi * i / n_arc), 0, ARC_Z + HALF_W * math.sin(math.pi * i / n_arc)))
            for i in range(n_arc + 1)]
    pts.append(Vector((HALF_W, 0, z0)))
    return pts


def build():
    rock = C.material("Mat_ArchRock", "#C9B8E8", rough=0.75)
    cloud = C.material("Mat_ArchCloud", "#F7F9FF", rough=0.8, spec=0.2)
    rim = C.material("Mat_ArchRimPink", "#FF7AC8", rough=0.35, spec=0.5)
    fill = C.material("Mat_PortalFill", "#FF7AC8", rough=0.2)
    rng = random.Random(7)

    # pillars: stacked rounded stones, slightly shrinking and jittered
    pillar_x = HALF_W + C.s(1.8)
    for side, label in ((-1, "Left"), (1, "Right")):
        bm = bmesh.new()
        z = 0.0
        for i in range(5):
            h = C.s(2.3 - i * 0.12)
            w = C.s(3.2 - i * 0.15)
            m = C.trs((side * pillar_x + rng.uniform(-0.05, 0.05), rng.uniform(-0.04, 0.04), z + h / 2),
                      (0, 0, math.radians(rng.uniform(-9, 9))), (w, C.s(3.0 - i * 0.12), h * 1.08))
            C.add(bm, "cube", m, size=1.0)
            z += h
        ob = C.obj_from_bm(f"{NAME}_Pillar{label}", bm, [rock])
        C.bevel(ob, C.s(0.55), segments=1)
        C.subsurf(ob, 1)

    # pink rim: tube following the opening, ends sunk into the ground
    outline = opening_outline(n_arc=24, z0=-0.05)
    path = [outline[0] + Vector((0, 0, -0.1))]
    for a, b in zip(outline[:-1], outline[1:]):
        steps = 4 if (a - b).length > 1.0 else 1  # subdivide the long straight sides
        path += [a.lerp(b, k / steps) for k in range(1, steps + 1)]
    bm = bmesh.new()
    C.sweep(bm, path, [C.s(0.45)] * len(path), sides=8, caps=True, sy=1.4)
    C.obj_from_bm(NAME + "_InnerRim", bm, [rim])

    # PortalFill: thin flat slab filling the opening (Roblox makes it glow / translucent)
    bm = bmesh.new()
    ol = opening_outline(n_arc=24, z0=0.02)
    t = C.s(0.08)
    front = [bm.verts.new(p + Vector((0, -t, 0))) for p in ol]
    back = [bm.verts.new(p + Vector((0, t, 0))) for p in ol]
    bm.faces.new(front[::-1])
    bm.faces.new(back)
    for k in range(len(ol)):
        j = (k + 1) % len(ol)
        bm.faces.new((front[k], front[j], back[j], back[k]))
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    C.obj_from_bm("PortalFill", bm, [fill], smooth=False)

    # cloud puffs over the arch; the extra drooping puff on +X is the orientation tell
    bm = bmesh.new()
    rho = pillar_x
    puffs = [(12, 1.6, 0.25), (38, 1.9, -0.25), (64, 2.1, 0.2), (90, 2.2, -0.1), (116, 2.1, 0.25),
             (142, 1.9, -0.2), (168, 1.6, 0.2)]
    for ang, rad, dy in puffs:
        a = math.radians(ang)
        c = Vector((rho * math.cos(a), C.s(dy), ARC_Z + rho * math.sin(a)))
        C.add(bm, "uvsphere", C.trs(c, scale=(1, 0.85, 0.9)), u_segments=14, v_segments=9, radius=C.s(rad))
    C.add(bm, "uvsphere", C.trs((pillar_x + C.s(1.3), -C.s(0.3), ARC_Z - C.s(0.6))), u_segments=12, v_segments=8,
          radius=C.s(1.0))
    C.obj_from_bm(NAME + "_Clouds", bm, [cloud])


C.run(NAME, build, budget=6000,
      feature="Extra small cloud puff droops off the +X (right, seen from the +Z front) shoulder; opening faces +/-Z.",
      pivot="origin at ground centre under the opening")
