"""L2 clouds (S08_r1 row 1): Cloud_A/B/C, CloudWisp, CloudFloor. Material pass 8: one part `<Asset>__Cloud` each
(the soft painterly Cloud MaterialVariant, 40 studs per repeat) over the blush / lavender vertex colours, via l2_mat.run.
Sculpted metaball lobes (low threshold so the lobes keep a crease between them, flat bottom, smooth shading with the
floor rim kept sharp) + one big rolled peel-curl wisp. Paint (paint_cloud): cream top, blush on the sun-side flank
(-X/-Y), lavender underside and lee. Pivot: centre of the flat bottom; front = -Y.
Run one: blender ... -P l2_sky_clouds.py -- L2_Cloud_A"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
import common as C
import l2_skyprops_util as U
import l2_mat as M

LIT, BLUSH, UNDER = "#FFF1EA", "#F7BFC8", "#B49CE0"
SHEET = ((35, 18), (215, 18))


def cloud(name, size, elems, wisp, budget, seed, thresh=0.03):
    """elems: metaball lobes (studs). wisp: (lead, start, dir, R, turns, r0, r1, sy, n)."""
    def build():
        lead, start, d, R, turns, r0, r1, sy, n = wisp
        pts = U.spiral(start, d, (0, 0, 1), R, turns, tighten=0.68, n=n, lead=lead)
        tb = bmesh.new()
        U.tube(tb, pts, U.taper(len(pts), r0, r1, ease=0.7), sides=10, sy=sy)
        tail = U.ntris(tb)
        body = U.meta_bm(elems, res=2.0, thresh=thresh)
        C.clip_below(body, 0.0)
        body = U.decimate(body, budget - tail - 120)
        try:
            bm = U.union(body.copy(), tb.copy())
        except AssertionError:   # a tightly rolled curl self-intersects: keep it as its own closed shell
            bm = body.copy()
            U.append(bm, tb)
        C.clip_below(bm, 0.0)
        U.planar_floor(bm, 0.0)
        bm = U.decimate(bm, budget - 10)
        ob = C.obj_from_bm(name, bm, [], sharp=70)   # smooth lobes, sharp only at the flat floor rim
        v = [x.co for x in ob.data.vertices]
        print('design studs', [round((max(c[i] for c in v) - min(c[i] for c in v)) / C.STUD, 1) for i in range(3)])
        C.fit(*size)
        U.paint_cloud(ob, LIT, BLUSH, UNDER)
        M.assign(ob, None, "Cloud")
    M.run(name, build, budget, feature="One big curled wisp; blush flank faces -X/-Y: turn that side to the sun.",
                pivot="centre of the flat bottom", sheet=SHEET, char=True)


# lobes: a squashed skirt ellipsoid makes the flat base, round crown lobes sit on it (designed near final proportions so
# fit() stays close to uniform: a stretched lobe reads as an egg)
def build_A():
    cloud("L2_Cloud_A", (120, 34, 80), [
        ((-20, 0, 4), 22, (1.5, 1.05, 0.35)), ((6, 0, 4), 16, (1.3, 1.2, 0.4)),
        ((-10, 0, 15), 16, (1, 1, 1)), ((-34, 2, 11), 13, (1, 1, 1)), ((12, -2, 11), 12, (1, 1, 1)),
        ((-52, -1, 7), 9, (1, 1, 1)), ((-18, 15, 10), 12, (1, 1, 1)), ((-22, -15, 9), 11, (1, 1, 1)),
        ((2, -15, 8), 10, (1, 1, 1)),
    ], (((16, -3, 8), (24, -3, 9), (30, -3, 10.5)), (34, -3, 12.5), (1, 0, 0.4), 13, 1.0, 11, 1.3, 1.25, 22), 1200, 1)


def build_B():
    # broad crowns of similar height on a wide skirt (was one tall egg lobe); curl rolls up at -X like S08_r1 #2
    cloud("L2_Cloud_B", (80, 40, 60), [
        ((-2, 0, 7), 22, (1.5, 1.2, 0.42)),
        ((-2, 0, 20), 15, (1, 1, 1)), ((-19, 3, 15), 11, (1, 1, 1)), ((15, -2, 15), 11, (1, 1, 1)),
        ((-4, 14, 14), 11, (1, 1, 1)), ((-10, -12, 12), 10, (1, 1, 1)), ((9, -12, 11), 9, (1, 1, 1)),
        ((26, 1, 8), 7, (1, 1, 1)),
    ], (((-18, -1, 8), (-25, -1, 8.5)), (-30, -1, 10), (-1, 0, 0.3), 9, 1.25, 6.5, 0.9, 1.15, 26), 1200, 2)


def build_C():
    cloud("L2_Cloud_C", (160, 30, 90), [
        ((-25, 0, 3), 25, (1.8, 1.3, 0.3)), ((8, 0, 3), 18, (1.4, 1.3, 0.3)),
        ((-20, 0, 12), 15, (1, 1, 1)), ((-46, 2, 10), 13, (1, 1, 1)), ((6, -2, 10), 13, (1, 1, 1)),
        ((-68, -2, 7), 9, (1, 1, 1)), ((24, 1, 7), 9, (1, 1, 1)), ((-30, 18, 8), 12, (1, 1, 1)),
        ((0, 18, 7), 11, (1, 1, 1)), ((-30, -18, 7), 11, (1, 1, 1)), ((-6, -18, 7), 10, (1, 1, 1)),
    ], (((28, -2, 6), (36, -3, 6.5), (42, -2, 8)), (46, -2, 10), (1, 0, 0.4), 12, 1.0, 10, 1.2, 1.25, 22), 1200, 3)


def build_wisp():
    name = "L2_CloudWisp"

    def build():
        # built at true proportions (40 x 8 x 12): long streak swaying in depth, rolling up into a curl at +X
        pts = U.spiral((2, 0, 2.3), (1, -0.25, 0.12), (0, 0, 1), 3.3, 0.95, tighten=0.6, n=8,
                       lead=((-31, -3.5, 1.3), (-26, -1.5, 1.5), (-21, 1.0, 1.6), (-16, 3.0, 1.8), (-11, 3.6, 1.9), (-6, 2.8, 2.1), (-2, 1.4, 2.2)))
        bm = bmesh.new()
        U.tube(bm, pts, U.taper(7, 0.7, 2.3, 0.7) + U.taper(len(pts) - 7, 2.4, 0.7, 0.85), sides=8, sy=1.5)
        ob = C.obj_from_bm(name, bm, [], sharp=80)   # smooth like the cloud banks
        v = [x.co for x in ob.data.vertices]
        print('design studs', [round((max(c[i] for c in v) - min(c[i] for c in v)) / C.STUD, 1) for i in range(3)])
        C.fit(40, 8, 12)
        U.paint_cloud(ob, LIT, BLUSH, UNDER, k_h=0.3, k_up=0.7)
        M.assign(ob, None, "Cloud")
    M.run(name, build, 300, feature="Curl rolls up at +X; thin lead-in at -X.",
                pivot="bottom centre", sheet=SHEET, char=True)


def build_floor():
    """Cloud-sea tile: domed lobes on a rounded-square footprint, low soft edges so ring instances overlap seamlessly."""
    import random
    name = "L2_CloudFloor"
    rng = random.Random(11)
    elems = []
    for i in range(4):
        for j in range(4):
            x, y = -75 + 50 * i + rng.uniform(-8, 8), -75 + 50 * j + rng.uniform(-8, 8)
            edge = max(abs(x), abs(y)) > 60
            r = rng.uniform(26, 32) * (0.9 if edge else 1.1)
            elems.append(((x, y, -4 if edge else 0), r, (1.3, 1.3, 0.55)))
    for k in range(5):
        elems.append(((rng.uniform(-50, 50), rng.uniform(-50, 50), 2), rng.uniform(20, 26), (1.2, 1.2, 0.6)))

    def build():
        bm = U.meta_bm(elems, res=3.5, thresh=0.12)
        C.clip_below(bm, 0.0)
        U.planar_floor(bm, 0.0)
        bm = U.decimate(bm, 1190)
        ob = C.obj_from_bm(name, bm, [], sharp=70)
        C.fit(200, 16, 200)
        U.paint_cloud(ob, LIT, BLUSH, UNDER, k_up=0.6, k_h=0.5, k_blush=0.4)
        M.assign(ob, None, "Cloud")
    M.run(name, build, 1200, feature="Tile: highest dome is near the centre; edges fall low for overlap.",
          pivot="centre of the flat bottom", sheet=((35, 28), (215, 28)), char=True)


ALL = {"L2_Cloud_A": build_A, "L2_Cloud_B": build_B, "L2_Cloud_C": build_C, "L2_CloudWisp": build_wisp,
       "L2_CloudFloor": build_floor}
want = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else list(ALL)
for w in want:
    ALL[w]()
