"""Hanging Heartroot props (all pivot TOP centre, everything hangs below Z 0, front -Y):
  L2_HR_PodCluster  4 x 12 x 4  vine with peel leaves + three onion lantern-pods (glass = _Glow #FFE2B8), <= 700 tris
  L2_HangingPod     2 x 4 x 2   one larger lantern-pod on a two-link chain, glass = _Glow, <= 350 tris
  L2_HR_BananaBunch 5 x 8 x 5   big GREEN bunch on a curled stalk, faceted curved fingers, <= 700 tris
Run all: blender -b --factory-startup --python-exit-code 1 -P l2_hrb_hangers.py   (or pass -- PodCluster etc.)"""
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector, Matrix
import common as C
import l2_hrb_util as U
import l2_mat as M

TIMBER = ("#A8683F", "#864F36", "#5B3640")
LEAF = ("#C2DE5C", "#6DB85C", "#2F7F66")
DEEP = ("#4E9C5E", "#2F7A62", "#27566A")
GLOW = ("#FFF0CE", "#FFE2B8", "#FFC79A")
TIP = ("#A9C05A", "#8FA84E", "#6E8A4A")   # pass5: banana tips a soft olive green, not a dark stub


GLASS = 3.0     # pass6 H4: every lantern-pod glass is ~3 studs across (lantern() glass ~1.8 natural across its lobes)


def scale_top(k):
    """Uniform scale k about the natural extents, centred in plan, top at Z 0 (pivot top)."""
    lo, hi = U.extents()
    fit_top((hi.x - lo.x) * k, (hi.z - lo.z) * k, (hi.y - lo.y) * k)


def fit_top(w, h, d):
    """Exact size, centred in plan, top at Z 0 (pivot top)."""
    C.fit(w, h, d, anchor=("c", "c", "min"))
    U.place(C.BUILT, dz=-h)


# ---------------------------------------------------------------- pod cluster
def curled_leaf(bm, base, d, length, width, mat=1, rise=0.1):
    """Big thick leaf (diamond section folded along the midrib, >= 0.6 thick) whose tip rolls up and back over itself."""
    d = Vector(d).normalized()
    side = Vector((-d.y, d.x, 0)).normalized()
    b = Vector(base)
    up = Vector((0, 0, 1))
    pts = U.bezier(b, b + d * length * 0.45 + up * length * rise, b + d * length * 0.85 - up * length * 0.2,
                   b + d * length - up * length * 0.12, 2)
    t_end = (pts[-1] - pts[-2]).normalized()
    pts += U.spiral(pts[-1], t_end, up, length * 0.22, turns=0.62, n=3, tighten=0.35)
    n = len(pts)
    wid = [width * k for k in (0.5, 1.0, 0.8, 0.55, 0.35, 0.15)][:n]
    th = [0.8, 0.85, 0.75, 0.65, 0.6, 0.6][:n]
    cup = [0.0, 0.3, 0.25, 0.15, 0.08, 0.0][:n]
    return U.loft(bm, pts, wid, th, side, cup=cup, sides=4, mat_top=mat, mat_bot=mat, p=1.0)


def pod_cluster():
    """S-swinging vine ending in a curl, five big curled leaves, three plump onion lantern-pods (2 studs across) on
    short twigs, timber caps, glass in _Glow."""
    name = "L2_HR_PodCluster"
    bm, gb = bmesh.new(), bmesh.new()
    vine = [Vector(p) for p in ((0, 0, 0), (0.4, 0.1, -1.4), (0.6, 0.0, -2.9), (0.05, -0.15, -4.4), (-0.6, 0.0, -5.9),
                                (-0.45, 0.15, -7.4), (0.15, 0.0, -8.7))]
    vine += U.spiral(vine[-1], (0.8, 0.5, -0.4), (0, 0, 1), 0.75, turns=0.95, n=3, tighten=0.55)
    n = len(vine)
    C.sweep(bm, [p * C.STUD for p in vine], [C.s(0.42 - 0.12 * i / (n - 1)) for i in range(n)], sides=5, mat=2)
    # pods hang in front of / behind the vine bends on short arched twigs
    for root, top, r in (((0.6, 0.0, -2.6), (1.05, -0.7, -2.9), 1.0), ((-0.6, 0.0, -5.6), (-1.1, 0.5, -5.9), 1.0),
                         ((0.15, 0.0, -8.5), (-0.45, -0.85, -8.9), 1.0)):
        R, T = Vector(root), Vector(top)
        C.sweep(bm, [R * C.STUD, (R.lerp(T, 0.5) + Vector((0, 0, 0.35))) * C.STUD, T * C.STUD], [C.s(0.32)] * 3,
                sides=3, mat=0, caps=False)
        U.lantern(bm, gb, top, r=0.95, h=1.9, ring=False, mat=0)
    # pass5: broad drooping peel leaves (no hook-curl side-on), tips just lifting
    for base, d, ln, w in (((0.0, 0.0, -0.4), (-1, -0.8, 0.15), 2.3, 1.9), ((0.1, 0.0, -0.6), (1, 0.9, 0.2), 2.2, 1.8),
                           ((0.5, 0.05, -3.6), (-0.2, 1, 0.1), 2.0, 1.7), ((-0.45, -0.05, -6.7), (0.4, -1, 0.1), 2.0, 1.7),
                           ((0.1, 0.05, -7.9), (0.6, 1, 0.1), 1.9, 1.6)):
        U.leaf(bm, base, d, ln, w, mat=1, droop=0.28, curl_up=True, n=4)
    ob = C.obj_from_bm(name, bm, [], sharp=50)
    glow = C.obj_from_bm(name + "_Glow", gb, [], smooth=True)
    print("podcluster natural extents", *U.extents())
    scale_top(GLASS / 1.8)
    C.paint(ob, *M.BRONZE, faces=lambda p: p.material_index == 0, z0=-12, z1=0)
    C.paint(ob, *LEAF, faces=lambda p: p.material_index == 1, z0=-12, z1=0)
    C.paint(ob, *DEEP, faces=lambda p: p.material_index == 2, z0=-12, z1=0)
    C.paint(glow, *GLOW, ao=0.0, ground=None, warm=0, cool=0, z0=-12, z1=0)
    U.panel_paint(glow, [(1.05, -0.7), (-1.1, 0.5), (-0.45, -0.85)])
    M.wear(ob, M.BRONZE[0], faces=lambda p: p.material_index == 0)
    M.soften(ob, lambda p: p.material_index in (1, 2))
    M.assign_map(ob, {0: "Bronze", 1: "Leaf", 2: "Leaf"})
    return name


# ---------------------------------------------------------------- single pod
def hanging_pod():
    name = "L2_HangingPod"
    bm, gb = bmesh.new(), bmesh.new()
    # pass5 (S09_r1 bottom row): bronze ring, flared bronze cap + knob, 6-panel glass, bronze drop finial
    U.lantern(bm, gb, (0, 0, 0), r=0.95, h=2.0, ring=True, mat=0)
    ob = C.obj_from_bm(name, bm, [], smooth=False)
    glow = C.obj_from_bm(name + "_Glow", gb, [], smooth=True)
    scale_top(GLASS / 1.8)
    gx = [v.co.x / C.STUD for v in glow.data.vertices]
    print(f"[pod] glass {max(gx) - min(gx):.2f} studs across")
    assert abs(max(gx) - min(gx) - GLASS) < 0.25
    C.paint(ob, *M.BRONZE, z0=-4, z1=0)
    C.paint(glow, *GLOW, ao=0.0, ground=None, warm=0, cool=0, z0=-4, z1=0)
    U.panel_paint(glow, [(0.0, 0.0)])
    M.wear(ob, M.BRONZE[0])
    M.assign(ob, None, "Bronze")
    return name


# ---------------------------------------------------------------- banana bunch
def finger(bm, base, phi, drop, ln=1.7, r=0.72, mat=0, tip_mat=2):
    """One fat banana: leaves the stalk outward, then hangs and curves down; pentagonal (faceted) section, dark tip."""
    d = Vector((math.cos(phi), math.sin(phi), 0))
    b = Vector(base)
    dn = Vector((0, 0, -1))
    pts = U.bezier(b, b + d * ln * 0.8 + dn * drop * 0.1, b + d * ln * 1.25 + dn * drop * 0.55, b + d * ln * 1.3 + dn * drop, 3)
    end = pts[-1] + (pts[-1] - pts[-2]).normalized() * r * 0.45    # pass5: rounded, tapering tip (no dark stub)
    pts = pts + [end]
    rad = [C.s(r * k) for k in (0.6, 1.0, 0.95, 0.66, 0.3)]
    before = set(bm.faces)
    C.sweep(bm, [p * C.STUD for p in pts], rad, sides=5, mat=mat, twist=phi)
    tip = end * C.STUD
    for f in bm.faces:
        if f not in before and (f.calc_center_median() - tip).length < C.s(r * 0.4):
            f.material_index = tip_mat


def banana_bunch():
    name = "L2_HR_BananaBunch"
    bm = bmesh.new()
    stalk = [Vector(p) for p in ((0.4, 0, 0.4), (0.1, 0.05, -0.8), (0.0, 0.0, -2.4), (0.0, 0.0, -4.4))]
    C.sweep(bm, [p * C.STUD for p in stalk], [C.s(x) for x in (0.45, 0.6, 0.65, 0.5)], sides=6, mat=1)
    for z, n, ph, drop, ln, r in ((-1.2, 5, 0.0, 3.0, 1.75, 0.74), (-2.5, 5, 36.0, 2.9, 1.45, 0.72),
                                  (-3.7, 4, 18.0, 2.7, 1.0, 0.68)):
        for i in range(n):
            phi = math.radians(ph + 360 * i / n + (9 if i % 2 else -6))
            finger(bm, (0.25 * math.cos(phi), 0.25 * math.sin(phi), z), phi, drop * (1 + 0.05 * ((i * 7) % 3 - 1)), ln=ln, r=r)
    ob = C.obj_from_bm(name, bm, [], sharp=40)
    fit_top(7, 10, 7)   # pass6 H6: big bunch, 7 wide x 10 tall in place
    C.paint(ob, *LEAF, faces=lambda p: p.material_index == 0, z0=-8, z1=0)
    C.paint(ob, *DEEP, faces=lambda p: p.material_index == 1, z0=-8, z1=0)
    C.paint(ob, *TIP, faces=lambda p: p.material_index == 2, z0=-8, z1=0, ao=0.1)
    M.soften(ob, lambda p: True)
    M.assign_map(ob, {0: "Peel", 1: "Leaf", 2: "Peel"})   # green fingers on the smooth Peel map (house kit: BAN -> Peel)
    return name


JOBS = {
    "PodCluster": (pod_cluster, "L2_HR_PodCluster", 1200, "Top leaf points to -X/-Y; the vine ends in a curl at the bottom; pods 1 and 3 hang in front (-Y)."),
    "HangingPod": (hanging_pod, "L2_HangingPod", 1200, "Symmetric pod; top link ring lies in the XZ plane."),
    "BananaBunch": (banana_bunch, "L2_HR_BananaBunch", 1200, "Bottom tier has two fingers pointing +Y and -Y."),
}

if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else list(JOBS)
    for key in argv:
        fn, nm, budget, feat = JOBS[key]
        M.run(nm, fn, budget=budget, feature=feat, pivot="top centre (hangs below Z 0)", sheet=((35, 12), (215, 12)))
