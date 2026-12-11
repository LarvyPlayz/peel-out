"""L2_HR_Trunk: the braided trunk above Y 24 (lobby studs), <= 8,000 tris. The same five strands that leave
L2_HR_RootHall_A/_B (four great roots + one strand born in the vault) wind clockwise round a 3-deg leaning axis with
deep grooves between them over a heartwood core, pass through the deck hole (r <= 8 for Y 24-32), swell to ~18 across,
and at Y ~52-60 splay into five stout limbs with upturned crescent tips that cradle the Great Peel (pivot = trunk-top
centre, printed below). Origin = tree centre on the plaza surface (shared). Front (spawn side) = Blender -Y."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import math
import bmesh
from mathutils import Vector
import common as C
import l2_hra_util as U
import l2_hra_strands as S
import l2_hra_braid as Bd
import l2_mat as M

NAME = "L2_HR_Trunk"
VINES = [(0, 0.05, 0.55, 3, 2), (2, 0.1, 0.6, 3, 2)]


def core_samples():
    ys = [y for y, r in S.CORE if y >= S.SEAM_Y - 0.5]
    out = []
    for y, r in S.CORE:
        if y < S.SEAM_Y - 0.5 or r <= 0:
            continue
        out.append((*S.axis(y), r))
    top = S.axis(S.TOP_Y + 0.6)
    out.append((*top, 2.5))
    return Bd.resample(Bd.round_samples(out, 4), 1.6)


def build():
    bm = bmesh.new()
    uv, band, ok = U.layers(bm)
    smps = []
    for R in S.ROOTS:
        smp, D, k = Bd.strand_for(R)
        Bd.build_rings(bm, D, k, None, uv=uv, band=band)
        smps.append(smp)
    smps.append(Bd.resample(Bd.extra_strand_samples(), S.step))
    Bd.build_rings(bm, Bd.ring_data(smps[-1], 24, 91, gd=0.34, twist=0.07, ribs=Bd.RIBS), uv=uv, band=band)
    Bd.tube(bm, core_samples(), sides=16, seed=5, gd=0.0, twist=0.0, bulge=0.03, uv=uv, band=band)
    U.mark_uv(bm.faces, ok)
    U.tri_report(bm, "strands+core")
    for n, (i, a, b, nl, nf) in enumerate(VINES):
        smp = [(d["c"], d["a"]) for d in smps[i] if d["c"].y > S.SEAM_Y + 3 and not d["crest"]]
        U.vine_on(bm, smp, 0.3, turns=0.35, start=a, end=b, leaves=nl, flowers=nf, seed=90 + n, r=0.4,
                  ref=lambda p: Vector((p.x - S.axis(p.y).x, 0, p.z - S.axis(p.y).z)), step=1.6)
    n = 0
    for v in bm.verts:   # deck-hole guard (Y 24-32 stays within r 8.15; the swell above may tilt rings below 32)
        q = U.lv(v.co)
        if 24.5 <= q.y <= 32.3:
            a = S.axis(q.y)
            d = Vector((q.x - a.x, 0, q.z - a.z))
            if d.length > 8.15:
                q = Vector((a.x, q.y, a.z)) + d * (8.15 / d.length)
                v.co = U.bl(q)
                n += 1
    print(f"[trunk] deck-hole guard pulled in {n} vertices")
    U.box_uv_rest(bm)
    U.tri_report(bm, "all")
    ob = C.obj_from_bm(NAME, bm, [], sharp=40)
    U.paint_family(ob, U.BARK, lambda p: p.material_index == U.M_BARK, z0=-2.0, z1=34.0, ao=0.5, ao_dist=6.0)
    U.paint_family(ob, U.LEAF, lambda p: p.material_index == U.M_LEAF, ao=0.25)
    U.paint_family(ob, U.BLOSSOM, lambda p: p.material_index == U.M_BLOSSOM, ao=0.15)
    U.groove_paint(ob)
    for nm in ("band", "uvok"):
        if nm in ob.data.attributes:
            ob.data.attributes.remove(ob.data.attributes[nm])
    bark = lambda p: p.material_index == U.M_BARK
    M.cavity(ob, amount=0.3, faces=bark, dist=1.1)
    M.assign_map(ob, {U.M_BARK: "Bark", U.M_LEAF: "Leaf", U.M_BLOSSOM: "Peel"})
    check(ob)


def check(ob):
    mw = ob.matrix_world
    worst, lo, wy = 0.0, 1e9, 0.0
    for v in ob.data.vertices:
        p = U.lv(mw @ v.co)
        lo = min(lo, p.y)
        if 24.75 <= p.y <= 32.0:
            a = S.axis(p.y)
            rr = math.hypot(p.x - a.x, p.z - a.z)
            if rr > worst:
                worst, wy = rr, p.y
    c = S.trunk_top_centre()
    lo3, hi3 = C.bounds()
    r36 = max(math.hypot(p.x - S.axis(p.y).x, p.z - S.axis(p.y).z)
              for p in (U.lv(mw @ v.co) for v in ob.data.vertices) if 35.5 <= p.y <= 36.5)
    print(f"[trunk] max radius in the deck hole (Y 24-32): {worst:.2f} (at Y {wy:.2f}); at Y 36: {r36:.2f}; bottom {lo:.2f}; "
          f"top {hi3.z / C.STUD:.2f}; trunk-top centre (Peel pivot) lobby ({c.x:.2f}, {c.y:.2f}, {c.z:.2f})")
    assert worst <= 8.2, "trunk too fat for the deck hole"
    assert 11.0 <= r36 <= 13.5, "trunk must swell to radius 11-13 by Y 36 (pass6 H1)"


M.run(NAME, build, budget=10000,
      feature="Leans 3 deg toward +X (east); limbs splay at the top. Origin = tree centre on the plaza (Y 0), mesh "
              "starts at Y 24.",
      pivot="tree centre on the plaza surface (lobby local 0,0,0), shared with L2_HR_RootHall_A/B/Stair/Cascade",
      sheet=((20, 8), (200, 8)))
