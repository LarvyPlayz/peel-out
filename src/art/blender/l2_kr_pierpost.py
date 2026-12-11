"""Pass 22: the pier post KR1 actually shows (look: refs/key/KR1_kiterun_start_paintover_r1.png; review
shots/blender/pass19/mockup_vs_KR1.png: the round dia-3.4 post read spindly). One fat square carved post on a chunky pink
stone foot, stubby brackets under the deck. Stone / timber kit through l2_kr_util (finish, run, manifest notes).
  L2_KR_PierPost_12     square Bark post 5.0 x 5.0, 12 tall, 0.4 chamfered corners; every face carries a deep (0.35)
                        peel-curl groove: it enters at the bottom edge, rises and curls into a swirl eye; a short tail
                        groove enters from the top edge at the same x, so stacked modules' grooves meet at the joints.
                        Bronze strap near the top. Pivot: bottom centre. Tiles every 12.
  L2_KR_PierFoot_5      chunky stone foot: lavender pinwheel course 7.4 across + pink pinwheel course 6.0, 2.6 tall,
                        chamfered blocks. Pivot: ground centre; the post starts at its top (y 2.6).
  L2_KR_PierCapital_5   four stubby curved timber brackets from the 5 x 5 post to the deck underside, 8 across, 3.0 tall,
                        cap block, bronze collar over the post joint. Pivot: top centre (deck underside, y 0); post ends
                        at y -3.0.
  pier_mockup.png       16 x 2 x 22 deck (DeckEdge_12 + DeckScroll) on foot + 2 x PierPost_12 + capital, 5-stud dummy,
                        beside a crop of KR1. Renders go to shots/blender/pass22.
Run: <blender> -b --factory-startup --python-exit-code 1 -P src/art/blender/l2_kr_pierpost.py
     (L2_ONLY=KR_PierPost_12 etc. builds one; KR22_PART=assets|mockup, default both)"""
import os, sys, math, random, subprocess
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
os.environ.setdefault("KR_MOCK", "none")             # import the pass-19 mock-up helpers without rendering
import bpy, bmesh
from mathutils import Vector, Matrix
from mathutils.geometry import tessellate_polygon
import common as C
import l2_stone_util as SU
import l2_stone_timber as T
import l2_kr_util as K
import l2_kr_mockup as KM
from l2_kr_util import WOOD, BRZ, POST, LAV, PINK

K.PASS = os.path.join(C.ROOT, "docs", "art-revamp2", "shots", "blender", "pass22")
PART = os.environ.get("KR22_PART", "")

HALF, CH, DEPTH, MOD = 2.5, 0.4, 0.35, 12.0      # post half width, corner chamfer, groove depth, module height
FLAT = HALF - CH                                  # flat face half width (2.1)
GX = 1.45                                         # groove x on each face where it meets the top / bottom edge
CAP_H, FOOT_H = 3.0, 2.6


# ---------------------------------------------------------------- post
def groove_main(n=18):
    """Centre line (u, v) + half width: up from the bottom edge at GX, then a big CCW swirl round (-0.1, 6.0) filling the
    face, closing in from r 1.55 to 0.3 over 1.4 turns (lands between turns >= 0.4)."""
    pts = [((GX, 0.0), 0.26), ((GX, 2.2), 0.25), ((GX, 4.2), 0.25)]
    cx, cy, r0, r1, turns = GX - 1.55, 6.0, 1.55, 0.3, 1.4
    for k in range(n + 1):
        s = k / n
        a = 2 * math.pi * turns * s
        r = r0 + (r1 - r0) * s
        pts.append(((cx + r * math.cos(a), cy + r * math.sin(a)), 0.24 - 0.1 * s))
    return pts


def groove_tail():
    """Peel-curl tail from the top edge at GX, sweeping back over the swirl (an S with it; it meets the next module's
    main groove at the joint)."""
    return [((GX, MOD), 0.26), ((GX, 11.0), 0.25), ((GX - 0.2, 10.1), 0.23), ((GX - 0.8, 9.45), 0.2), ((GX - 1.6, 9.15), 0.16),
            ((GX - 2.3, 9.25), 0.11), ((GX - 2.75, 9.6), 0.05)]


def sides(line):
    """Offset a centre line both ways: (side A going out, side B coming back), tip closed to a point."""
    A, B = [], []
    for i, ((u, v), w) in enumerate(line):
        p0 = Vector(line[max(i - 1, 0)][0])
        p1 = Vector(line[min(i + 1, len(line) - 1)][0])
        t = (p1 - p0).normalized()
        nrm = Vector((-t.y, t.x))
        A.append(Vector((u, v)) + nrm * w)
        B.append(Vector((u, v)) - nrm * w)
    tip = Vector(line[-1][0])
    return A[:-1] + [tip] + B[-2::-1]


def face_outline():
    """Flat face (|u| <= FLAT, 0 <= v <= 12) minus the two grooves, as one simple polygon (CCW not required)."""
    out = [Vector((-FLAT, 0.0))]
    out += sides(groove_main())                       # bottom slot: in at (GX - w), back out at (GX + w)
    out += [Vector((FLAT, 0.0)), Vector((FLAT, MOD))]
    out += sides(groove_tail())                       # top slot: in at (GX + w), back out at (GX - w)
    out += [Vector((-FLAT, MOD))]
    return out


def panel(bm):
    """The carved face of the front side (out = -Y): a slab DEPTH thick from the core (y = -(HALF - DEPTH)) to the face
    (y = -HALF) with the grooves cut through it, so the core shows at the groove floor."""
    poly = face_outline()
    area = sum(poly[i].x * poly[(i + 1) % len(poly)].y - poly[(i + 1) % len(poly)].x * poly[i].y for i in range(len(poly)))
    if area < 0:
        poly.reverse()                                 # CCW in (x, z): the wall winding below then faces out
    sub = bmesh.new()
    S = C.STUD
    fr = [sub.verts.new(Vector((p.x, -HALF, p.y)) * S) for p in poly]
    bk = [sub.verts.new(Vector((p.x, -(HALF - DEPTH), p.y)) * S) for p in poly]
    for tri in tessellate_polygon([[Vector((p.x, p.y, 0)) for p in poly]]):
        f = sub.faces.new([fr[k] for k in tri])
        f.normal_update()
        if f.normal.y > 0:                             # the face looks out along -Y
            f.normal_flip()
    n = len(poly)
    for i in range(n):                                 # open back (it sits on the core); walls wound to face out
        j = (i + 1) % n
        sub.faces.new((fr[i], bk[i], bk[j], fr[j]))
    SU.merge(bm, sub, POST)
    # 0.4 corner chamfer to the next face (+X side): a closed triangular prism over the panels' end walls
    c = bmesh.new()
    tri = [(FLAT, -HALF), (HALF, -FLAT), (HALF - DEPTH, -(HALF - DEPTH))]
    bot = [c.verts.new(Vector((x, y, 0.0)) * S) for x, y in tri]
    top = [c.verts.new(Vector((x, y, MOD)) * S) for x, y in tri]
    c.faces.new(bot[::-1])
    c.faces.new(top)
    for i in range(3):
        j = (i + 1) % 3
        c.faces.new((bot[i], bot[j], top[j], top[i]))
    bmesh.ops.recalc_face_normals(c, faces=c.faces[:])
    SU.merge(bm, c, POST)


def pier_post():
    bm = bmesh.new()
    core = HALF - DEPTH
    sq = lambda z: [(-core, -core, z), (core, -core, z), (core, core, z), (-core, core, z)]
    SU.loft(bm, [sq(0.0), sq(MOD)], bevel=0.0, mat=POST)          # groove floor
    side = bmesh.new()
    panel(side)
    me = bpy.data.meshes.new("_side")
    side.to_mesh(me)
    side.free()
    for k in range(4):                                             # the same carved side turned 4 x 90 deg
        t = bmesh.new()
        t.from_mesh(me)
        bmesh.ops.rotate(t, verts=t.verts[:], cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi / 2 * k, 3, "Z"))
        out = bpy.data.meshes.new("_side_k")
        t.to_mesh(out)
        bm.from_mesh(out)
        t.free()
        bpy.data.meshes.remove(out)
    bpy.data.meshes.remove(me)
    # bronze strap round the top of the module (square band, over the tail groove) + a rivet per face
    r = (HALF + 0.12) * math.sqrt(2)
    SU.lathe(bm, [(r - 0.25, 10.9), (r, 10.9), (r, 11.6), (r - 0.25, 11.6)], 4, mat=BRZ, phase=math.pi / 4, closed=True)
    for n, (x, y) in (("+x", (1, 0)), ("-x", (-1, 0)), ("+y", (0, 1)), ("-y", (0, -1))):
        T.rivet(bm, (x * (HALF + 0.12), y * (HALF + 0.12), 11.25), n, r=0.17)
    ob = K.timber_obj("L2_KR_PierPost_12", bm, {POST: (-4.0, 16.0), BRZ: (-4.0, 16.0)}, seed=22, foot=0)
    check_post(ob)


def check_post(ob):
    """Footprint 5 x 5 (strap 5.24), 12 tall, groove ends identical at the bottom and top edge (tiles every 12)."""
    vs = [v.co / C.STUD for v in ob.data.vertices]
    zs = [v.z for v in vs]
    timber = {i for p in ob.data.polygons if p.material_index == POST for i in p.vertices}
    xs = [ob.data.vertices[i].co.x / C.STUD for i in timber]
    bot = sorted(round(v.x, 3) for i, v in ((i, ob.data.vertices[i].co / C.STUD) for i in timber)
                 if abs(v.z) < 1e-4 and abs(v.y + HALF) < 1e-4)
    top = sorted(round(v.x, 3) for i, v in ((i, ob.data.vertices[i].co / C.STUD) for i in timber)
                 if abs(v.z - MOD) < 1e-4 and abs(v.y + HALF) < 1e-4)
    print(f"[post] timber x {min(xs):+.3f}..{max(xs):+.3f}, z {min(zs):.3f}..{max(zs):.3f}; front-face edge verts "
          f"bottom {bot} top {top}")
    assert abs(max(xs) - HALF) < 1e-3 and abs(min(xs) + HALF) < 1e-3
    assert abs(min(zs)) < 1e-3 and abs(max(zs) - MOD) < 1e-3
    assert bot == top, (bot, top)                     # the grooves meet at the joint


# ---------------------------------------------------------------- foot
def pinwheel(bm, half, hole, z0, z1, mat, rng, bevel=0.25):
    """l2_kr_trims.pinwheel (that module builds all its trims on import): four blocks laid as a pinwheel round a
    central hole, a square course 2 * half across."""
    g = 0.05
    for (x0, x1, y0, y1) in ((-half, hole, -half, -hole), (hole, half, -half, hole), (-hole, half, hole, half),
                             (-half, -hole, -hole, half)):
        SU.box(bm, x0 + g, x1 - g, y0 + g, y1 - g, z0, z1, bevel=bevel, seg=2, mat=mat, chips=1, rng=rng)


def pier_foot():
    rng = random.Random(22)
    bm = bmesh.new()
    pinwheel(bm, 3.7, 0.7, 0.0, 1.15, LAV, rng, bevel=0.35)       # lavender lower course 7.4 across
    pinwheel(bm, 3.0, 0.6, 1.1, FOOT_H, PINK, rng, bevel=0.35)    # pink course 6.0 under the 5.0 post
    ob = K.timber_obj("L2_KR_PierFoot_5", bm, {PINK: (-2.0, 4.0), LAV: (-1.6, 2.6)}, seed=8, foot=1.2)
    zs = [v.co.z / C.STUD for v in ob.data.vertices]
    xs = [v.co.x / C.STUD for v in ob.data.vertices]
    print(f"[foot] x {min(xs):+.3f}..{max(xs):+.3f}, z {min(zs):.3f}..{max(zs):.3f}")
    assert abs(max(zs) - FOOT_H) < 1e-3 and abs(max(xs) - 3.7) < 0.06


# ---------------------------------------------------------------- capital
def pier_capital():
    bm = bmesh.new()
    top = -0.05                                                    # just under the deck underside (no coplanar faces)
    h = HALF - 0.02
    SU.box(bm, -h, h, -h, h, -CAP_H, top - 0.8, bevel=0.0, mat=POST)          # post stub
    SU.box(bm, -3.1, 3.1, -3.1, 3.1, top - 0.8, top, bevel=0.22, mat=WOOD)     # cap block
    zb = -CAP_H + 0.7
    cove = [(HALF - 0.1 + 1.55 * t ** 1.5, zb + (top - 0.8 - zb) * t) for t in (0, 0.25, 0.5, 0.75, 1.0)]
    prof = [(HALF - 0.1, zb)] + cove + [(4.0, top - 0.8), (4.0, top), (HALF - 0.1, top)]
    for k in range(4):                                             # four stubby knees out of the face centres
        c, s_ = math.cos(math.pi / 2 * k), math.sin(math.pi / 2 * k)
        ring = lambda w: [(r * c - w * s_, r * s_ + w * c, z) for r, z in prof]
        SU.loft(bm, [ring(-0.75), ring(0.75)], bevel=0.14, mat=WOOD)
    # bronze collar over the post joint (post ends at -3.0) + a rivet per face
    r = (HALF + 0.12) * math.sqrt(2)
    SU.lathe(bm, [(r - 0.3, -CAP_H - 0.15), (r, -CAP_H - 0.15), (r, zb - 0.05), (r - 0.3, zb - 0.05)], 4, mat=BRZ,
             phase=math.pi / 4, closed=True)
    for n, (x, y) in (("+x", (1, 0)), ("-x", (-1, 0)), ("+y", (0, 1)), ("-y", (0, -1))):
        T.rivet(bm, (x * (HALF + 0.12), y * (HALF + 0.12), (-CAP_H - 0.15 + zb) / 2), n, r=0.16)
    ob = K.timber_obj("L2_KR_PierCapital_5", bm, {WOOD: (-6, 1.5), POST: (-6, 1.5), BRZ: (-6, 2.0)}, seed=9, foot=0)
    xs = [v.co.x / C.STUD for v in ob.data.vertices]
    zs = [v.co.z / C.STUD for v in ob.data.vertices]
    print(f"[capital] x {min(xs):+.3f}..{max(xs):+.3f}, z {min(zs):.3f}..{max(zs):.3f}")
    assert abs(max(xs) - 4.0) < 0.05 and max(zs) <= 0 and min(zs) > -CAP_H - 0.3


JOBS = [
    ("L2_KR_PierPost_12", pier_post, 900, "Fat square Bark pier post 5 x 5 x 12, 0.4 chamfers, a deep peel-curl swirl "
     "groove on every face, bronze strap at the top; tiles every 12.", "bottom centre",
     "Pivot = bottom centre (y 0). 5.0 x 5.0 timber (strap 5.24), 12 tall: stack modules every 12 (the grooves meet at "
     "the joints; same yaw on every module). Faces along local +-X / +-Z. Stands on L2_KR_PierFoot_5 (bottom at y 2.6 "
     "above the waterline); the top module ends inside L2_KR_PierCapital_5 (deck underside - 3.0)."),
    ("L2_KR_PierFoot_5", pier_foot, 900, "Chunky stone foot for the 5 x 5 post: lavender pinwheel course 7.4 + pink course "
     "6.0, chamfered blocks, 2.6 tall.", "ground centre",
     "Pivot = ground / waterline centre. Top at y 2.6: L2_KR_PierPost_12 starts there (pivot = its bottom centre)."),
    ("L2_KR_PierCapital_5", pier_capital, 700, "Four stubby curved timber brackets from the 5 x 5 post to the deck "
     "underside, 8 across, cap block 6.2, bronze collar, 3.0 tall.", "top centre (deck underside, y 0)",
     "Pivot = top centre at the deck underside (mesh top y -0.05). The 5 x 5 post ends at y -3.0 (collar covers "
     "-3.15..-2.35). Brackets point along local +-X / +-Z: align with the deck edges and the post's faces."),
]


# ---------------------------------------------------------------- mock-up
def mockup():
    C.reset()
    KM._protos.clear()
    DW, DD, DT = 16.0, 22.0, 2.0
    under = FOOT_H + 2 * MOD + CAP_H
    top = under + DT
    x0, x1, y0, y1 = -DW / 2, DW / 2, -DD / 2, DD / 2
    objs = [KM.part("Deck", (x0, y0, under), (x1, y1, top), "Planks", "#A0623D"),
            KM.water("Pool", (-22, -22, -0.5), (22, 22, 0.35)),
            KM.part("KerbE", (22, -23.5, -0.5), (23.5, 22, 1.3), "StoneFace", "#E6BFB0"),
            KM.part("KerbN", (-22, 22, -0.5), (23.5, 23.5, 1.3), "StoneFace", "#E6BFB0")]
    objs += KM.put("L2_KR_PierFoot_5", KM.frame((0, 0, 0)))
    for i in range(2):
        objs += KM.put("L2_KR_PierPost_12", KM.frame((0, 0, FOOT_H + MOD * i)))
    objs += KM.put("L2_KR_PierCapital_5", KM.frame((0, 0, under)))
    for p0, p1, yaw in KM.walls(x0, x1, y0, y1):                    # deck dressing exactly as l2_kr_mockup.deck()
        L = math.dist(p0, p1)
        n = max(1, round(L / 12))
        for i in range(n):
            q = KM.along(p0, p1, i / n)
            objs += KM.put("L2_KR_DeckEdge_12", KM.frame((q[0], q[1], top), yaw, L / n / 12))
        if yaw in (0.0, 180.0):
            out = (math.sin(math.radians(yaw)), -math.cos(math.radians(yaw)))
            objs += KM.put("L2_KR_DeckScroll", KM.frame((p1[0], p1[1], top), yaw))
            objs += KM.put("L2_KR_DeckScroll", KM.frame((p0[0] + out[0], p0[1] + out[1], top), yaw + 180))
    dum = KM.dummy((-2.0, -5.0, top)) + KM.dummy((9.0, -15.0, 0.35))
    a = math.radians(20)                                           # KR1-like: near deck height, slightly off the front
    eye = (36 * math.sin(a), -36 * math.cos(a) - 11, 27.0)
    raw = os.path.join(K.PASS, "_pier_mockup_raw.png")
    KM.shot(raw, objs + dum, eye, (0.0, 0.0, 17.0), lens=22, size=(1100, 1100))
    kr1 = os.path.join(C.ROOT, "docs", "art-revamp2", "refs", "key", "KR1_kiterun_start_paintover_r1.png")
    code = r"""
import sys
from PIL import Image, ImageDraw, ImageFont
out, kr1, raw = sys.argv[1:4]
H = 900
k = Image.open(kr1).convert('RGB')
k = k.crop((int(k.width * 0.28), int(k.height * 0.30), int(k.width * 0.74), k.height))
ims = [im.resize((round(im.width * H / im.height), H)) for im in (k, Image.open(raw).convert('RGB'))]
sheet = Image.new('RGB', (ims[0].width + ims[1].width + 12, H + 44), (40, 36, 52))
d = ImageDraw.Draw(sheet)
try:
    f = ImageFont.truetype('arial.ttf', 24)
except Exception:
    f = ImageFont.load_default()
x = 0
for im, label in zip(ims, ('KR1 paintover (crop, target)', 'pass 22: PierFoot_5 + 2 x PierPost_12 + PierCapital_5')):
    sheet.paste(im, (x, 44))
    d.text((x + 10, 10), label, fill=(240, 232, 220), font=f)
    x += im.width + 12
sheet.save(out)
print('wrote', out)
"""
    subprocess.run(["python", "-c", code, os.path.join(K.PASS, "pier_mockup.png"), kr1, raw], check=True)
    os.remove(raw)


os.makedirs(K.PASS, exist_ok=True)
if PART in ("", "assets"):
    for name, fn, bud, feature, pivot, notes in JOBS:
        if K.want(name):
            K.run(name, fn, K.budget(bud), feature, pivot, notes)
if PART in ("", "mockup"):
    mockup()
