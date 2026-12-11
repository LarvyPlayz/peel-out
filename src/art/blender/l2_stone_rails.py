"""L2_Balustrade, L2_Bollard, L2_LanternPost (stone family, S04 bottom row, S14 rows 2-3). Material system v3 (l2_mat):
parts __StoneFace (modelled stone blocks), __Planks (timber), __Bronze (lantern caps, bands, chains, hook ring),
__Glow (pier lantern glass).
Balustrade: 30 deg arc of the r 70 rim (centre of curvature 70 studs toward -Y, so the concave face looks at the plaza):
curved plinth blocks, eight chunky chamfered balusters, a coping rail with a drip overhang, end piers with a smooth
cream crescent finial on a bronze cup and a bronze-capped lantern hanging from a timber/bronze bracket on the pier front.
LanternPost: chamfered timber post with bronze bands on a two-tier stone plinth, arm with peg ends and a curl at each
end, diagonal brace, bronze strap hinge with rivets.
Pass 6 (living-world.md, Sway): LanternPost's lantern is no longer baked in: its arm ends in a small bronze ring for a
separate swinging L2_HangingPod (docs/art-revamp2/lantern-hooks.json), so it has no __Glow part. The pier lanterns
(Balustrade, Bollard) stay baked and fixed by AD ruling (fixed_glow)."""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector
import common as C
import l2_stone_util as U
import l2_mat as M

STONE, MOON, WOOD, BRONZE, POST = 0, 1, 2, 3, 4
POST_MAT = os.environ.get("L2_POSTMAT", "Bark")   # vertical timber: Planks boards always run horizontal (object space)
MATS = {STONE: "StoneFace", MOON: "StoneFace", WOOD: "Planks", BRONZE: "Bronze", POST: POST_MAT}
R = 70.0          # plaza rim radius (lobby2-build-notes: disc r 70)
ARC = 30.0        # one section = 30 deg


def finish(ob, fams, seed, glow=None):
    """Paint families, per-block tint, worn edges, then material tags; glow (if any) is pod-cream."""
    U.paint_families(ob, fams)
    U.tint(ob, 0.05, seed=seed)
    M.wear(ob, U.STUCCO[0], faces=lambda p: p.material_index == STONE)
    M.wear(ob, M.CREAM_STONE[0], faces=lambda p: p.material_index == MOON)
    M.wear(ob, U.TIMBER[0], faces=lambda p: p.material_index in (WOOD, POST))
    M.wear(ob, M.BRONZE[0], faces=lambda p: p.material_index == BRONZE)
    M.cavity(ob, faces=lambda p: p.material_index in (STONE, WOOD, POST))
    M.soften(ob, lambda p: p.material_index == MOON and len(p.vertices) == 4)   # round rim, flat faces
    M.assign_map(ob, {k: v for k, v in MATS.items() if any(p.material_index == k for p in ob.data.polygons)})
    if glow:
        C.paint(glow, *M.POD_GLASS, ao=0.0, warm=0, cool=0)
        U.drop_tags(glow)


def arc_pt(phi, r=R):
    """Point on a circle of radius r about (0, -R): phi = 90 is the pivot (0, 0)."""
    a = math.radians(phi)
    return (r * math.cos(a), -R + r * math.sin(a))


def crescent_outline(Ro=1.6, Ri=0.98, off=(0.62, 0.5), n_out=14, n_in=6):
    """Crescent moon outline [(x, z)] = outer circle minus an offset inner circle (tips toward `off`)."""
    cx, cz = off
    d = math.hypot(cx, cz)
    a = (Ro * Ro - Ri * Ri + d * d) / (2 * d)
    h = math.sqrt(max(Ro * Ro - a * a, 0))
    ux, uz = cx / d, cz / d
    px, pz = ux * a, uz * a
    t1, t2 = (px - uz * h, pz + ux * h), (px + uz * h, pz - ux * h)
    a1, a2 = math.atan2(t1[1], t1[0]), math.atan2(t2[1], t2[0])
    if a2 < a1:
        a2 += 2 * math.pi
    out = [(Ro * math.cos(a1 + (a2 - a1) * i / n_out), Ro * math.sin(a1 + (a2 - a1) * i / n_out)) for i in range(n_out + 1)]
    b1, b2 = math.atan2(t2[1] - cz, t2[0] - cx), math.atan2(t1[1] - cz, t1[0] - cx)
    if b1 < b2:
        b1 += 2 * math.pi
    inn = [(cx + Ri * math.cos(b1 + (b2 - b1) * i / n_in), cz + Ri * math.sin(b1 + (b2 - b1) * i / n_in)) for i in range(1, n_in)]
    return out + inn


def moon(bm, base, scale=1.0, mat=MOON, depth=0.9, yaw=0.0):
    """Upturned crescent moon (tips up-right) standing with its belly on `base` (studs)."""
    poly = crescent_outline()
    bx, by, bz = base
    lo = min(z for _, z in poly)
    c, s_ = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    rings = []
    for y in (-depth / 2, depth / 2):
        ring = []
        for x, z in poly:
            X, Z = x * scale, (z - lo) * scale
            ring.append((bx + X * c - y * s_, by + X * s_ + y * c, bz + Z))
        rings.append(ring)
    U.loft(bm, rings, bevel=0.32 * scale, mat=mat, sharp=40, seg=1)   # smoothed by l2_mat.soften


def pier(bm, cx, cy, yaw, top_h=4.5, pod=True, glow=None, rng=None):
    """End pier at (cx, cy) rotated `yaw` deg: foot, shaft, cap slab, bronze cup + smooth cream crescent; on the front
    (-Y local) a timber bracket with a bronze strap holding a bronze-capped lantern. AD pass 6: this lantern stays
    baked and fixed (no room to swing 2.7 above the ground): fixed_glow in lantern-hooks.json."""
    c, s_ = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    T = lambda x, y, z: (cx + x * c - y * s_, cy + x * s_ + y * c, z)

    def rbox(x0, x1, y0, y1, z0, z1, **kw):
        bot = [T(x0, y0, z0), T(x1, y0, z0), T(x1, y1, z0), T(x0, y1, z0)]
        top = [T(x0, y0, z1), T(x1, y0, z1), T(x1, y1, z1), T(x0, y1, z1)]
        U.block(bm, bot, top, **kw)
    rng = rng or random.Random(1)
    rbox(-1.75, 1.75, -1.75, 1.75, 0, 0.9, bevel=0.35, mat=STONE, chips=1, rng=rng)
    rbox(-1.45, 1.45, -1.45, 1.45, 0.9, top_h - 0.6, bevel=0.32, mat=STONE, chips=1, rng=rng)
    rbox(-1.78, 1.78, -1.78, 1.78, top_h - 0.6, top_h, bevel=0.25, mat=STONE)
    U.lathe(bm, [(0, top_h - 0.05), (0.95, top_h - 0.05), (1.08, top_h + 0.12), (0.98, top_h + 0.4), (0.7, top_h + 0.48),
                 (0, top_h + 0.48)], 8, mat=BRONZE, phase=math.pi / 8, warp=lambda p, k, i: p + Vector((C.s(cx), C.s(cy), 0)))
    moon(bm, (cx, cy, top_h + 0.3), scale=1.32, depth=1.35, yaw=yaw)
    if pod:
        zb = top_h - 0.85                                  # bracket under the cap slab
        rbox(-0.4, 0.4, -2.8, -1.4, zb - 0.3, zb + 0.45, bevel=0.15, mat=WOOD)
        sx, sy, _ = T(0, -1.0, 0)
        ex, ey, _ = T(0, -2.2, 0)
        U.block(bm, [(sx - 0.2 * c, sy - 0.2 * s_, zb - 1.5), (sx + 0.2 * c, sy + 0.2 * s_, zb - 1.5),
                     (sx + 0.2 * c, sy + 0.2 * s_, zb - 1.15), (sx - 0.2 * c, sy - 0.2 * s_, zb - 1.15)],
                [(ex - 0.2 * c, ey - 0.2 * s_, zb - 0.4), (ex + 0.2 * c, ey + 0.2 * s_, zb - 0.4),
                 (ex + 0.2 * c, ey + 0.2 * s_, zb - 0.1), (ex - 0.2 * c, ey - 0.2 * s_, zb - 0.1)], bevel=0.06, mat=BRONZE)
        rbox(-0.46, 0.46, -1.62, -1.45, zb - 1.65, zb + 0.5, bevel=0.05, mat=BRONZE)          # wall plate
        hx, hy, _ = T(0, -2.35, 0)
        U.bronze_lantern(bm, glow, (hx, hy, zb - 0.15), r=1.0, h=1.95, seg=6, mat=BRONZE, links=0, ribs=3)


def balustrade():
    NAME = "L2_Balustrade"

    def build():
        rng = random.Random(6)
        bm, gb = bmesh.new(), bmesh.new()
        half = ARC / 2
        a_pier = 2.2 / R * 180 / math.pi             # pier half-width in degrees
        p0, p1 = 90 - half + a_pier, 90 + half - a_pier
        # plinth: 4 curved blocks, chamfered section (depth 2.4, height 0.75)
        prof = [(R - 1.2, 0), (R + 1.2, 0), (R + 1.2, 0.7), (R + 0.92, 1.0), (R - 0.92, 1.0), (R - 1.2, 0.7)]
        cuts = [p0 + (p1 - p0) * k / 4 for k in range(5)]
        for k in range(4):
            U.revolve_block(bm, prof, cuts[k] + 0.1, cuts[k + 1] - 0.1, n=1, cy=-R, mat=STONE)
        # coping rail: 3 curved blocks, drip overhang past the balusters, chamfered crown
        rprof = [(R - 0.95, 2.95), (R + 0.95, 2.95), (R + 0.95, 3.1), (R + 1.22, 3.22), (R + 1.22, 3.55), (R + 0.92, 3.9),
                 (R - 0.92, 3.9), (R - 1.22, 3.55), (R - 1.22, 3.22), (R - 0.95, 3.1)]
        rc = [p0 - 0.5, p0 + (p1 - p0) * 0.36, p0 + (p1 - p0) * 0.68, p1 + 0.5]
        for k in range(3):
            U.revolve_block(bm, rprof, rc[k] + 0.1, rc[k + 1] - 0.1, n=3, cy=-R, mat=STONE)
        # balusters: chunky chamfered square posts (1.9 wide, 1.5 deep), radial, a neck under the rail
        nb = 9
        for k in range(nb):
            phi = p0 + (p1 - p0) * (k + 0.5) / nb
            x, y = arc_pt(phi)
            yaw = phi - 90
            c, s_ = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
            sec = lambda w, d, ch: [(w, d - ch), (w - ch, d), (ch - w, d), (-w, d - ch), (-w, ch - d), (ch - w, -d),
                                    (w - ch, -d), (w, ch - d)]
            P = lambda sc_, z: [(x + u * c - v * s_, y + u * s_ + v * c, z) for u, v in sec(0.72 * sc_, 0.66 * sc_, 0.22 * sc_)]
            U.loft(bm, [P(1.0, 0.95), P(1.0, 2.6), P(0.88, 2.98)], bevel=0.0, mat=STONE,
                   chips=1 if rng.random() < 0.3 else 0, rng=rng)
        # end piers; as in S04 the lantern hangs on one pier only (front = concave side), the other carries the moon
        for k, phi in enumerate((90 - half + a_pier * 0.95, 90 + half - a_pier * 0.95)):
            x, y = arc_pt(phi)
            pier(bm, x, y, phi - 90, pod=(k == 0), glow=gb, rng=rng)
        ob = C.obj_from_bm(NAME, bm, [], sharp=35)
        glow = C.obj_from_bm(NAME + "_Glow", gb, [], sharp=50)
        U.record_fixed(NAME)
        finish(ob, {STONE: (*U.STUCCO, dict(z0=-1, z1=7.5)), MOON: (*M.CREAM_STONE, dict(z0=3.0, z1=10.0, ao=0.2)),
                          WOOD: U.TIMBER, BRONZE: M.BRONZE}, 4, glow)
    M.run(NAME, build, budget=2000,
          feature="Concave (plaza) side faces -Y; lanterns on the -Y face of both piers; moon tips open toward +X.",
          pivot="origin on the r 70 arc midpoint at the base; centre of curvature at (0, -70) Blender = 70 studs toward "
                "Roblox +Z (the plaza centre)", sheet=((30, 20), (210, 20)), close=((25, 14), (6, 19, -4, 2, 0, 9)))


def bollard():
    NAME = "L2_Bollard"

    def build():
        bm, gb = bmesh.new(), bmesh.new()
        pier(bm, 0, 0, 0, glow=gb, rng=random.Random(8))
        ob = C.obj_from_bm(NAME, bm, [], sharp=35)
        glow = C.obj_from_bm(NAME + "_Glow", gb, [], sharp=50)
        U.record_fixed(NAME)
        finish(ob, {STONE: (*U.STUCCO, dict(z0=-1, z1=7.5)), MOON: (*M.CREAM_STONE, dict(z0=3.0, z1=10.0, ao=0.2)),
                          WOOD: U.TIMBER, BRONZE: M.BRONZE}, 8, glow)
    M.run(NAME, build, budget=1200, feature="Lantern on the -Y face; moon tips open toward +X.",
          pivot="origin at bottom centre of the pier foot", sheet=((30, 20), (210, 20)))


def lantern_post():
    NAME = "L2_LanternPost"

    def build():
        rng = random.Random(3)
        bm = bmesh.new()
        U.HOOKS.clear()
        px = -1.7                                          # post centre X
        # two-tier stone plinth
        U.box(bm, px - 1.35, px + 1.35, -1.25, 1.25, 0, 0.75, bevel=0.32, seg=2, mat=STONE, chips=1, rng=rng)
        U.block(bm, [(px - 1.05, -0.98, 0.75), (px + 1.05, -0.98, 0.75), (px + 1.05, 0.98, 0.75), (px - 1.05, 0.98, 0.75)],
                [(px - 0.95, -0.88, 2.05), (px + 0.95, -0.88, 2.05), (px + 0.95, 0.88, 2.05), (px - 0.95, 0.88, 2.05)],
                bevel=0.28, seg=2, mat=STONE, chips=1, rng=rng)
        # chamfered timber post, slight taper, bronze bands
        sec = lambda w, ch: [(w, w - ch), (w - ch, w), (ch - w, w), (-w, w - ch), (-w, ch - w), (ch - w, -w), (w - ch, -w), (w, ch - w)]
        P = lambda w, z: [(px + u, v, z) for u, v in sec(w, 0.26)]
        U.loft(bm, [P(0.8, 1.9), P(0.72, 11.05)], bevel=0.1, sharp=50, mat=POST)
        for z0, z1 in ((2.35, 2.85), (9.45, 9.95)):
            w = 0.8 - 0.08 * (z0 - 1.9) / 9.15 + 0.12
            U.loft(bm, [P(w, z0), P(w, z1)], bevel=0.06, sharp=50, mat=BRONZE)
        # arm over the post: same depth as the post so the strap hinge lies flat across both; peg ends at the joint
        U.box(bm, px - 1.0, 2.25, -0.72, 0.72, 11.0, 12.25, bevel=0.24, seg=2, mat=WOOD)
        for yy in (-0.72, 0.72):
            U.lathe(bm, [(0, 0), (0.24, 0), (0.24, 0.28), (0.18, 0.36), (0, 0.36)], 6, mat=WOOD, phase=0.3,
                    warp=lambda p, k, i, yy=yy: Vector((p.x + C.s(px + 0.35), C.s(yy) + (p.z if yy > 0 else -p.z), p.y + C.s(11.62))))
        for sgn, x0 in ((1, 2.1), (-1, px - 0.85)):        # chunky upturned scroll at each end
            U.horn(bm, (x0, 0, 11.55), (sgn, 0, 0.1), (0, 0, 1), 0.92, turns=0.85, r0=0.64, r1=0.26, sx=1.0, sy=1.1,
                   sides=10, n=12, mat=WOOD, swell=0.08)
        # diagonal brace
        U.block(bm, [(px + 0.7, -0.45, 7.3), (px + 0.7, 0.45, 7.3), (px + 0.7, 0.45, 8.25), (px + 0.7, -0.45, 8.25)],
                [(0.55, -0.45, 10.35), (0.55, 0.45, 10.35), (0.55, 0.45, 11.05), (0.55, -0.45, 11.05)], bevel=0.15, mat=WOOD)
        # bronze strap hinge across post and arm (front face), rivets
        U.box(bm, px - 0.55, px + 0.55, -0.92, -0.74, 9.9, 12.0, bevel=0.05, mat=BRONZE)
        U.box(bm, px + 0.5, px + 2.4, -0.92, -0.74, 11.2, 11.95, bevel=0.05, mat=BRONZE)
        for rx, rz in ((px - 0.25, 10.3), (px + 0.25, 10.3), (px + 1.3, 11.58), (px + 2.1, 11.58)):
            U.lathe(bm, [(0, 0), (0.16, 0), (0.12, 0.12), (0, 0.16)], 5, mat=BRONZE,
                    warp=lambda p, k, i, rx=rx, rz=rz: Vector((p.x + C.s(rx), C.s(-0.9) - p.z, p.y + C.s(rz))))
        # hook ring under the arm (the chain + lantern are the separate swinging pod now)
        U.lantern_hook(bm, (1.55, 0, 11.05), "arm", 0.85, mat=BRONZE, tags=8)   # was bronze_lantern links 2 ribs 4
        ob = C.obj_from_bm(NAME, bm, [], sharp=35)
        dx, dy = U.recenter()   # the arm curls, not the lantern, set the X/Y bounds: pivot unchanged (checked vs pass 5)
        U.record_hooks(NAME, U.HOOKS, (dx, dy))
        finish(ob, {STONE: (*U.STUCCO, dict(z0=-0.5, z1=2.4)), WOOD: (*U.TIMBER, dict(z0=4, z1=12.5)),
                          POST: (*U.TIMBER, dict(z0=-7, z1=12.5)),
                          BRONZE: (*M.BRONZE, dict(z0=-3, z1=12.5, ao=0.25))}, 12)
    M.run(NAME, build, budget=2000, feature="Arm and lantern reach toward +X; post on the -X side.",
          pivot="origin at bottom centre of the bounding box", sheet=((30, 15), (210, 15)))


if __name__ == "__main__":
    only = os.environ.get("L2_ONLY", "")
    for nm, fn in (("Balustrade", balustrade), ("Bollard", bollard), ("LanternPost", lantern_post)):
        if not only or only in nm:
            fn()
