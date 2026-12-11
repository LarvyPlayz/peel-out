"""Heartroot MASSING BLOCKOUT (D25): one clay model, flat colours, built from the canonical geometry of
docs/art-revamp2/assets/Heartroot.md, rendered orthographically from every side as the single geometric source for the
painted turnaround. Not an asset: exports nothing.

  blender -b --factory-startup --python-exit-code 1 -P l2_heartroot_blockout.py [-- quick]

Lobby-local studs (x east, y up, z south; origin = tree centre on the plaza). Bearings 0 = north, clockwise.
Reuses: great-root strands, toe steps, secondary roots, hoops and the clamps (l2_hra_strands / _braid / _roothall), the
accepted Stair / Cascade / Deck / Hut meshes (assets/export GLBs, recoloured flat). New: trunk, crown, foot ring, deck
brackets, extra hoops, pods and bunches (simple shapes).
Renders -> docs/art-revamp2/shots/blender/blockout/ (+ assets/preview/lobby2/), data -> blockout/blockout_data.json
(read by l2_heartroot_blockout_sheets.py, which makes the contact sheets and count_table.md)."""
import os, sys, math, json, random, shutil
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
os.environ["L2_ONLY"] = "__blockout__"          # import l2_hra_roothall without building its halves
import bpy, bmesh
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
import common as C
import l2_hra_util as U
import l2_hra_strands as S
import l2_hra_braid as Bd
import l2_hra_roothall as RH

OUT = os.path.join(C.ROOT, "docs", "art-revamp2", "shots", "blender", "blockout")
PREV = os.path.join(C.PREVIEW_DIR, "lobby2")
COLL = json.load(open(os.path.join(C.ROOT, "docs", "art-revamp2", "heartroot-collision.json")))
DRESS = json.load(open(os.path.join(C.ROOT, "docs", "art-revamp2", "heartroot-dress.json")))
QUICK = "quick" in sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else False

COL = dict(bark="#B9765A", worn="#E0B08C", stone="#EBD9C4", rock="#A98AA8", timber="#9A5E3A", walls="#F3E2CC",
           roof="#F08468", peel="#FFE9C8", pink="#EE9FAE", glow="#FFD08A", bunch="#9CCB5A", pod="#FFE6B0",
           water="#7FE8E0", leaf="#7DBF62", plaza="#D6CCC2", figure="#6A7D92", bg="#E4DED7")
EMIT = dict(glow=2.5, pod=1.2, water=0.35)
PIVOT = Vector((1.0, 43.0, 0.0))                 # crown pivot (trunk axis at Y 43, 3 deg lean east)
UP = Vector((0, 1, 0))
HUT_AT, HUT_YAW = (10.1, 26.0, -12.1), -40.0    # bearing 40, in its 7 x 8 x 6.5 slot (l2_hra_assembled)
MATS = {}
PARTS = {}                                       # object name -> part kind (for the count table / visibility)
DATA = dict(features={}, checks={})


# ---------------------------------------------------------------- basics
def mat(key):
    if key in MATS:
        return MATS[key]
    m = bpy.data.materials.new("BO_" + key)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    rgb = (*C.hex_to_linear(COL[key]), 1)
    b.inputs["Base Color"].default_value = rgb
    b.inputs["Roughness"].default_value = 0.9
    b.inputs["Specular IOR Level"].default_value = 0.15
    if key in EMIT:
        b.inputs["Emission Color"].default_value = rgb
        b.inputs["Emission Strength"].default_value = EMIT[key]
    MATS[key] = m
    return m


def make_obj(name, bm, keys, kind, smooth=True):
    """bm (Blender coords) -> object with flat materials `keys` (face material_index -> keys[i])."""
    for f in bm.faces:
        f.smooth = smooth
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    for k in keys:
        me.materials.append(mat(k))
    PARTS[name] = kind
    return ob


def blob(bm, c, scale, yaw=0.0, subdiv=2, mi=0):
    """Ellipsoid at lobby c, scale (x, y, z) studs, yaw deg."""
    res = bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1.0)
    R = Matrix.Rotation(math.radians(yaw), 3, "Y")
    for v in res["verts"]:
        q = Vector((v.co.x * scale[0], v.co.z * scale[1], v.co.y * scale[2]))
        v.co = U.bl(Vector(c) + R @ q)
    for f in {f for v in res["verts"] for f in v.link_faces}:
        f.material_index = mi


def box(bm, c, size, yaw=0.0, mi=0):
    res = bmesh.ops.create_cube(bm, size=1.0)
    R = Matrix.Rotation(math.radians(yaw), 3, "Y")
    for v in res["verts"]:
        q = Vector((v.co.x * size[0], v.co.z * size[1], v.co.y * size[2]))
        v.co = U.bl(Vector(c) + R @ q)
    for f in {f for v in res["verts"] for f in v.link_faces}:
        f.material_index = mi


def tube(bm, ctrl, sides=12, n_per=4, step=1.2):
    """Smooth round tube through lobby control points [(x, y, z, r), ...]."""
    smp = Bd.resample(Bd.round_samples(ctrl, n_per), step)
    Bd.tube(bm, smp, sides=sides, gd=0.0, twist=0.0, bulge=0.0)
    return smp


def lobby_verts(ob):
    mw = ob.matrix_world
    return [U.lv(mw @ v.co) for v in ob.data.vertices]


def bezier(p0, p1, p2, p3, n):
    return [p0 * (1 - t) ** 3 + p1 * 3 * (1 - t) ** 2 * t + p2 * 3 * (1 - t) * t * t + p3 * t ** 3
            for t in (i / n for i in range(n + 1))]


# ---------------------------------------------------------------- a. great roots, toes, worn paths
def great_roots():
    smps = {}
    for R in S.ROOTS:
        smp, D, k = Bd.strand_for(R)               # the accepted strand (crest on the collision walk line)
        smps[R["name"]] = smp
        fat = []
        for i, d in enumerate(smp):                # blockout: smooth section, >= 10 across along the walk
            e = dict(d)
            if d["crest"] and not (math.hypot(d["c"].x, d["c"].z) < 20.0 and d["c"].y > 20.0):   # walk part + knuckle
                e["a"] = max(d["a"], 5.1)
            fat.append(e)
        D2 = Bd.ring_data(fat, 18, R["seed"], gd=0.0, twist=0.0, bulge=0.0, ribs=0)
        bm = bmesh.new()
        uv, band, ok = U.layers(bm)
        Bd.build_rings(bm, D2, 0, k, uv=uv, band=band)
        widths = [2 * fat[i]["a"] for i in range(k + 1) if not (math.hypot(fat[i]["c"].x, fat[i]["c"].z) < 20.0 and fat[i]["c"].y > 20.0)]
        # curled toes at the knuckle (2-3 per foot; a toe whose tip would reach a route is left out)
        foot = next(d for d in smp if d["crest"] and d["c"].y > -2.0)
        fp = Vector((foot["c"].x, 0.6, foot["c"].z))
        toes = list(R["toes"]) + {"SW": [-35.0, 115.0], "NW": [150.0], "NE": [-40.0], "SE": [-60.0, 160.0, -100.0, 20.0]}[R["name"]]
        kept = []
        for j, off in enumerate(toes):
            dd = S.polar(S.brg(fp) + off, 1)
            tip = fp + dd * (foot["a"] + 4.5)
            if RH.keep_out(Vector((tip.x, 1.0, tip.z)), 1.0) not in (None, "toe step"):
                continue
            Bd.toe(bm, fp + dd * foot["a"], dd, 1.25 - 0.12 * j, R["seed"] + j, uv, band)
            kept.append(off)
            if len(kept) == 3:
                break
        for t in RH.TOE_STEPS:                     # the three 2.3-high flat-topped toe steps
            if t["name"] == R["name"]:
                RH.toe_step(bm, t, uv, band)
        DATA["features"].setdefault("roots", {})[R["name"]] = dict(
            foot_bearing=R["F"], foot_r=R["r0"], arrival_bearing=R["A"], toes=len(kept),
            min_width=round(min(widths), 2), max_width=round(max(widths), 2),
            foot=[round(v, 1) for v in S.walk_line(R, 40)[0][0][0]],
            arrival=[round(v, 1) for v in S.walk_line(R, 40)[0][-1][0]])
        PARTS_BM[R["name"]] = (bm, band)
    return smps


def soffits(bm, hall=True):
    """Wider than l2_hra_roothall's clamps so faces spanning the clamp edge cannot sag into the clearances: hall
    |x| < 9.5 lifted to floor + 13.3; within 4.5 of the E-W way, undersides between 6.5 and 10.35 lifted to 10.35."""
    for v in bm.verts:
        q = U.lv(v.co)
        lim = max(S.floor_y(q.x, q.z + dz) for dz in (-4, -2, 0, 2, 4)) + S.NS_CLEAR + 0.3   # sloped causeway
        if hall and abs(q.x) < 9.5 and -52 < q.z < 54 and 0.6 < q.y < lim:
            q.y = lim
        p = Vector((q.x, 0, q.z))
        dmin = min((p - (a + (b - a) * max(0.0, min(1.0, (p - a).dot(b - a) / (b - a).length_squared)))).length
                   for a, b in zip(Bd.EW_ROUTE, Bd.EW_ROUTE[1:]))
        if dmin < 4.5 and 6.5 < q.y < S.EW_CLEAR + 0.35 and not RH.in_toe_box(q):
            q.y = S.EW_CLEAR + 0.35
        v.co = U.bl(q)


def clamp_all(bm, band, kd, pts):
    RH.clamp_toes(bm, band)
    RH.clamp_crests(bm, kd, pts)
    RH.clamp_hall(bm)
    soffits(bm)
    RH.clear_ew_way(bm)
    U.clip_keep(bm, 0.0, keep_above=True)


def worn_strip(R):
    """7-wide lighter strip lying on the crest (top 0.06 over the walk line), 0.3 thick."""
    w, h, L = S.walk_line(R, 260)
    line = [p for p, _, _ in w]
    if R.get("flat_tail"):
        line += [p for p, t in S.tail_line(R, 60) if t < 0.75]
    bm = bmesh.new()
    rows = []
    for i, p in enumerate(line):
        a, b = line[max(i - 1, 0)], line[min(i + 1, len(line) - 1)]
        t = Vector((b.x - a.x, 0, b.z - a.z)).normalized()
        lat = Vector((-t.z, 0, t.x))
        row = []
        for u, dy in ((-3.5, -0.06), (0.0, -0.03), (3.5, -0.06)):   # flush with the bark crest facet
            row.append(bm.verts.new(U.bl(p + lat * u + Vector((0, dy, 0)))))
        for u, dy in ((3.5, -0.3), (-3.5, -0.3)):
            row.append(bm.verts.new(U.bl(p + lat * u + Vector((0, dy, 0)))))
        rows.append(row)
    for A, B in zip(rows, rows[1:]):
        for k in range(5):
            bm.faces.new((A[k], A[(k + 1) % 5], B[(k + 1) % 5], B[k]))
    bm.faces.new(rows[0][::-1])
    bm.faces.new(rows[-1])
    return make_obj("WornPath_" + R["name"], bm, ["worn"], "worn")


# ---------------------------------------------------------------- b. secondary roots and hoops
# Secondary roots of the collision (Secondary_N_Leg boxes, l2_hra_roothall.SECONDARY) keep their accepted thickness
# (their legs are boxed in heartroot-collision.json); the hoops / drapes of heartroot-secondary-roots.json are fattened.
DRAPE_R0 = 2.5
# Hoops: the four of heartroot-secondary-roots.json fattened to 6 thick (feet 7.5), plus NEW ones in the gaps.
HOOP_R0 = 3.0
NEW_HOOPS = []                                   # filled in after the first plan review (see EXTRA_HOOPS)
EXTRA_HOOPS = [
    # north-west, outside the NW root: between the E-W way exit, the crane post and Secondary_4 (the only free slot;
    # tried and dropped: N of the hall (E-W exit), NE outer (chute lane), W mid (yard lane / N8), SE outer (market st))
    ("HoopNW_Outer", (-24.0, -41.0), ("NW", 0.58, 1), 12.0, 3.0),
]


def hoop_tube_smooth(bm, ctrl, seed, uv, band):
    smp = Bd.resample(Bd.round_samples(ctrl, 6), 1.6)
    D = Bd.ring_data(smp, 14, seed, gd=0.0, twist=0.0, bulge=0.0, ribs=0)
    _, fs = Bd.build_rings(bm, D, uv=uv, band=band)
    return smp, fs


def hoops_and_secondaries(smps, kd, pts):
    RH.hoop_tube = hoop_tube_smooth
    RH.HOOPS[:] = [(n, a, b, ap, HOOP_R0 if n != "HoopN_Inner" else 2.7) for n, a, b, ap, _ in RH.HOOPS] + EXTRA_HOOPS
    RH.DRAPES[:] = [(n, h, f, s, run, DRAPE_R0 if n != "DrapeNE" else r0) for n, h, f, s, run, r0 in RH.DRAPES]
    out = {}
    bm = bmesh.new()
    uv, band, ok = U.layers(bm)
    RH.secondary(bm, smps, uv, band, ok)
    out["SecondaryRoots"] = bm
    # one object per hoop / drape so each can be checked and counted
    all_h = list(RH.HOOPS)
    all_d = list(RH.DRAPES)
    for i, hp in enumerate(all_h):
        RH.HOOPS[:] = [hp]
        RH.DRAPES[:] = []
        bm = bmesh.new()
        uv, band, ok = U.layers(bm)
        RH.hoops(bm, smps, uv, band)
        out[hp[0]] = bm
    for dp in all_d:
        RH.HOOPS[:] = []
        RH.DRAPES[:] = [dp]
        bm = bmesh.new()
        uv, band, ok = U.layers(bm)
        RH.hoops(bm, smps, uv, band)
        out[dp[0]] = bm
    RH.HOOPS[:], RH.DRAPES[:] = all_h, all_d
    obs = []
    for name, bm in out.items():
        RH.clamp_hall(bm)
        soffits(bm, hall=False)          # hoop feet stand beside the hall: only the root clamp there
        RH.clear_ew_way(bm)
        U.clip_keep(bm, 0.0, keep_above=True)
        obs.append(make_obj(name, bm, ["bark"], "secondary" if name == "SecondaryRoots" else "hoop"))
    DATA["features"]["hoop_records"] = RH.HOOP_FOOT
    return obs


# ---------------------------------------------------------------- c. foot ring
def foot_ring(root_obs, hoop_obs, kd, pts):
    """Boulders (4-9 across) and leaf / blossom clumps hugging root and hoop feet, clear of every route."""
    rng = random.Random(5)
    anchors = []
    for R in S.ROOTS:
        w, _, _ = S.walk_line(R, 40)
        f = w[0][0]
        anchors.append((Vector((f.x, 0, f.z)), 6.5))
    for rec in RH.HOOP_FOOT:
        for p in (rec["centre_line"][0], rec["centre_line"][-1]):
            if p[1] < 1.0:
                anchors.append((Vector((p[0], 0, p[2])), 3.8))
    for p in ((-31.1, 0, 22.6), (36.3, 0, 27.7), (-33.8, 0, -37.7), (39.6, 0, -31.8), (-46.4, 0, 22.8)):
        anchors.append((Vector(p), 3.5))
    anchors = anchors + [(a, ar + 3.0) for a, ar in anchors]   # second pass a little further out
    placed = []                                     # (centre, radius, kind)

    def free(c, r, y, near=None):
        """Clear of routes, crest bands, stair and cascade; not overlapping anything placed (a clump may touch its
        own boulder `near`)."""
        q = Vector((c.x, y, c.z))
        if RH.keep_out(q, r) or RH.keep_out(Vector((c.x, 0.5, c.z)), r):
            return False
        if RH.band_top(kd, pts, q, half=3.5 + r) is not None:
            return False
        for b in COLL["boxes"]:
            if b["group"] in ("stair", "cascade") and math.hypot(c.x - b["centre"][0], c.z - b["centre"][2]) < r + 5.0:
                return False
        return all((c - p).length > (pr * 0.8 if p is near else r + pr + 0.3) for p, pr, _ in placed)

    bmb, bml = bmesh.new(), bmesh.new()
    for a, ar in anchors:
        base = math.degrees(math.atan2(a.x, -a.z))
        got = 0
        for k in range(40):
            if sum(1 for *_, kk in placed if kk == "b") >= 20 or got >= 2:
                break
            r = rng.uniform(2.0, 4.5)
            c = a + S.polar(base + rng.uniform(-110, 110), ar + r * 0.6)
            if free(c, r, r):
                blob(bmb, (c.x, r * 0.45, c.z), (r, r * 0.75, r * rng.uniform(0.8, 1.0)), rng.uniform(0, 180), 2)
                placed.append((c, r, "b"))
                got += 1
    for bc, br, _ in [p for p in placed if p[2] == "b"]:      # a leaf rosette + blossom tucked beside each boulder
        base = math.degrees(math.atan2(bc.x, -bc.z))
        for k in range(16):
            r = rng.uniform(1.5, 2.2)
            c = bc + S.polar(base + rng.uniform(-150, 150), br + r * 0.7)
            if free(c, r * 1.3, 1.5, near=bc):
                for j in range(4):
                    yaw = j * 90 + rng.uniform(-20, 20)
                    off = S.polar(yaw, r * 0.55)
                    blob(bml, (c.x + off.x, 0.6, c.z + off.z), (r * 0.65, 0.5, r * 0.35), 90 - yaw, 1, mi=0)
                blob(bml, (c.x, 1.3, c.z), (0.9, 0.7, 0.9), 0, 1, mi=1)
                placed.append((c, r * 1.3, "c"))
                break
    nb = sum(1 for *_, k in placed if k == "b")
    nl = sum(1 for *_, k in placed if k == "c")
    DATA["features"]["foot_ring"] = dict(boulders=nb, clumps=nl,
                                         boulder_at=[[round(c.x, 1), round(c.z, 1), round(2 * r, 1)] for c, r, k in placed if k == "b"])
    return [make_obj("FootRing_Boulders", bmb, ["rock"], "boulder"),
            make_obj("FootRing_Clumps", bml, ["leaf", "pink"], "clump")]

# ---------------------------------------------------------------- d. accepted meshes (stair, cascade, deck, hut)
def import_glb(name, at=(0, 0, 0), yaw=0.0):
    path = os.path.join(C.EXPORT_DIR, name + ".glb")
    assert os.path.exists(path), "missing " + path
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    obs = [o for o in new if o.type == "MESH"]
    for ob in obs:
        if ob.parent is not None:
            mw = ob.matrix_world.copy()
            ob.parent = None
            ob.matrix_world = mw
        ob.matrix_world = Matrix.Translation(U.bl(at)) @ Matrix.Rotation(math.radians(yaw), 4, "Z") @ ob.matrix_world
    for o in new:
        if o.type != "MESH":
            bpy.data.objects.remove(o)
    return obs


def recolour(ob, key_of_face):
    """Replace materials with the flat key; key_of_face(face centre lobby, old material name) -> colour key."""
    old = [m.name if m else "" for m in ob.data.materials]
    keys = []
    mw = ob.matrix_world
    idx = []
    for p in ob.data.polygons:
        k = key_of_face(U.lv(mw @ p.center), old[p.material_index] if old else "", ob.name)
        if k not in keys:
            keys.append(k)
        idx.append(keys.index(k))
    ob.data.materials.clear()
    for k in keys:
        ob.data.materials.append(mat(k))
    for p, i in zip(ob.data.polygons, idx):
        p.material_index = i
        p.use_smooth = False


def accepted():
    def key(q, m, on):
        s = (on + " " + m).lower()
        if "water" in s:
            return "water"
        if "glow" in s:
            return "glow"
        if "moss" in s or "leaf" in s:
            return "leaf"
        if "rock" in s:
            return "rock"
        if "stoneface" in s or "stone" in s:
            return "stone"
        if "_hut" in s:
            if "stucco" in s:
                return "walls"
            if "peel" in s:
                return "peel"
            if "bronze" in s:
                return "pod"
            return "roof" if q.y > 26.0 + 4.5 else "timber"
        if "_deck" in s:
            return "timber"
        if "bark" in s:
            return "bark"
        return "stone"
    groups = {"stair": import_glb("L2_HR_Stair"), "cascade": import_glb("L2_HR_Cascade"),
              "deck": import_glb("L2_HR_Deck", at=(0, S.DECK_Y, 0)), "hut": import_glb("L2_HR_Hut", at=HUT_AT, yaw=HUT_YAW)}
    for kind, obs in groups.items():
        for ob in obs:
            recolour(ob, key)
            PARTS[ob.name] = kind
    return groups


def deck_brackets(smps):
    """Timber brackets from the deck rim down onto the great roots below it: the deck visibly rests on the arcade."""
    bm = bmesh.new()
    n = 0
    for b in range(180, 450, 15):
        rim = S.polar(b, 17.0, 25.2)
        best = None
        for R in S.ROOTS:
            for d in smps[R["name"]]:
                c = d["c"]
                if not d["crest"] or not 10.0 < c.y < 20.0 or (abs(c.x) < 12.0 and c.y < 16.0):
                    continue
                to = Vector((rim.x - c.x, 0, rim.z - c.z))
                if to.length < 1e-3:
                    continue
                land = c + to.normalized() * d["a"] * 0.9 - Vector((0, 0.5, 0))   # on the flank, below the crest
                dist = math.hypot(land.x - rim.x, land.z - rim.z)
                if dist < 9.0 and (best is None or dist < best[0]):
                    best = (dist, land)
        if best is None:
            continue
        top = best[1]
        mid = (rim + top) * 0.5 + Vector((0, 1.5, 0)) + Vector((rim.x, 0, rim.z)).normalized() * 1.5
        tube(bm, [(*rim, 1.1), (*mid, 1.0), (*top, 1.3)], sides=8)
        n += 1
    DATA["features"]["deck_brackets"] = n
    return make_obj("DeckBrackets", bm, ["timber"], "bracket")


# ---------------------------------------------------------------- B1. buttress roots (non-walkable, steep, out of routes)
# South portal: on the cascade spout-head rock lips either side of the causeway (|x| >= 7.6 below the hall soffit),
# leaning in to merge under the east root (E) / the deck rim at the root's tail (W).
# North mouth: east side only (the west side is the E-W way's exit at bearing 340).
# Open SE sector: from inside the ring (bearings 115-140) up through the deck's open sector into the trunk at Y ~37.
BUTTRESS_CTRL = {
    "Buttress_S_PortalE": [(12.2, -1.0, 19.0, 4.6), (12.0, 6.0, 19.4, 4.2), (11.6, 12.0, 20.2, 3.9), (10.6, 16.5, 21.2, 3.6),
                           (9.0, 19.0, 22.4, 3.3)],
    "Buttress_S_PortalW": [(-12.2, -1.0, 19.0, 4.6), (-12.0, 6.0, 19.2, 4.2), (-11.6, 12.0, 19.2, 3.9), (-10.2, 16.5, 18.8, 3.6),
                           (-7.0, 19.5, 17.8, 3.3)],
    "Buttress_N_MouthE": [(12.6, -1.0, -20.0, 4.4), (12.3, 6.0, -20.2, 4.1), (11.7, 12.0, -20.4, 3.8), (10.2, 17.0, -20.0, 3.5),
                          (7.0, 20.5, -19.0, 3.2)],
    "Buttress_SE_Open1": [(20.0, -1.0, 14.0, 4.4), (18.6, 10.0, 13.6, 3.9), (16.0, 19.0, 12.8, 3.5), (12.8, 27.0, 11.4, 3.2),
                          (9.2, 33.0, 8.4, 3.0), (6.2, 37.0, 5.2, 2.8)],
    "Buttress_SE_Open2": [(13.6, -1.0, 15.0, 4.2), (12.4, 8.0, 15.0, 3.8), (11.2, 16.0, 14.6, 3.5), (8.6, 24.0, 13.2, 3.2),
                          (5.6, 31.0, 9.6, 3.0), (3.4, 36.0, 6.0, 2.8)],
}
# (bearings 330-355 tried: the NW crest runs just outside the deck rim there, no room for a shoulder)
SHOULDERS = [("Shoulder_WSW", "SW", 238.0), ("Shoulder_NNE", "NE", 28.0), ("Shoulder_NE", "NE", 47.0)]


def shoulder_ctrl(smp, b):
    """Root shoulder: from the great root's inner flank at bearing b, climbing past the deck's outer edge (r 21.5 -> 19.5,
    underside >= 31.5 over the deck) and leaning into the trunk at Y ~37 (drifting clockwise)."""
    cs = [d for d in smp if d["crest"] and math.hypot(d["c"].x, d["c"].z) > 20.0]
    d = min(cs, key=lambda d: abs((S.brg(d["c"]) - b + 180) % 360 - 180))
    c = d["c"]
    inward = -Vector((c.x, 0, c.z)).normalized()
    st = c + inward * (d["a"] + 2.5) - Vector((0, 4.5, 0))      # under the inner flank, clear of the crest band
    out = [(*st, 3.9)]
    for rho, y, db, r in ((23.5, 31.0, 3, 3.6), (21.0, 37.5, 6, 3.3), (15.0, 40.0, 10, 3.0), (9.5, 37.5, 14, 2.8)):
        q = S.axis(y) + S.polar(b + db, rho)
        out.append((q.x, y, q.z, r))
    return out


def buttresses(smps):
    obs, recs = [], []
    ctrl = dict(BUTTRESS_CTRL)
    for nm, root_name, b in SHOULDERS:
        ctrl[nm] = shoulder_ctrl(smps[root_name], b)
    for nm, cl in ctrl.items():
        bm = bmesh.new()
        smp = tube(bm, cl, sides=14, n_per=5, step=1.0)
        n0 = len(RH.HOOP_FOOT)
        RH.foot_record(nm, smp)                           # legs with underside < 8 -> collision boxes
        rec = RH.HOOP_FOOT.pop(n0)
        low = min((d["c"].y - d["a"]) for d in smp if math.hypot(d["c"].x, d["c"].z) < 19.0 and d["c"].y > 26.0) \
            if any(math.hypot(d["c"].x, d["c"].z) < 19.0 and d["c"].y > 26.0 for d in smp) else None
        rec["touch"] = ("yes: plaza leg, box it" if rec["collision_boxes"] else "no: out of reach") + \
                       (f"; over the deck its underside is >= {low:.1f} (deck 26)" if low is not None else "")
        recs.append(rec)
        U.clip_keep(bm, 0.0, keep_above=True)
        obs.append(make_obj(nm, bm, ["bark"], "buttress"))
    DATA["features"]["buttresses"] = recs
    return obs


# ---------------------------------------------------------------- e. trunk
LOWER_B = (30.0, 90.0, 150.0, 210.0, 270.0, 330.0)
UPPER_B = (0.0, 90.0, 270.0)


def trunk():
    """Core lathe + five fat braid strands (outer r 7.6 through the deck hole), swelling to ~13 at Y 36, five limbs."""
    bm = bmesh.new()
    prof = [(16.2, 0.0), (16.4, 4.5), (17.6, 6.8), (20.0, 7.4), (24.0, 7.0), (26.0, 6.0), (33.0, 6.0), (35.5, 8.5),
            (37.5, 10.0), (40.5, 9.5), (43.0, 7.0), (44.6, 3.0), (45.0, 0.0)]
    seg = 32
    rings = []
    for y, r in prof:
        c = S.axis(y)
        rings.append([bm.verts.new(U.bl(Vector((c.x, y, c.z)) + S.polar(360 * k / seg, r))) for k in range(seg)])
    for A, B in zip(rings, rings[1:]):
        for k in range(seg):
            bm.faces.new((A[k], A[(k + 1) % seg], B[(k + 1) % seg], B[k]))
    strands = []
    for i, pb in enumerate(LOWER_B):
        b0 = pb - 8.0 - S.TW * (36.0 - 18.0)        # arrives under its petal at Y 36 after the clockwise twist
        ctrl = []
        for y in (18.0, 21.0, 24.0, 27.0, 30.0, 32.0, 33.5, 35.0, 36.5, 38.0):
            hr = 4.4 if y <= 33.5 else 4.4 + (y - 33.5) / 4.5 * 5.0
            rr = 2.9 if y <= 33.5 else 2.9 + (y - 33.5) / 4.5 * 1.3
            c = S.axis(y) + S.polar(b0 + S.TW * (y - 18.0), hr)
            ctrl.append((c.x, y, c.z, rr))
        lb = pb - 8.0
        for rho, y, rr in ((13.5, 41.0, 3.6), (18.0, 43.0, 3.1), (23.0, 44.5, 2.6), (26.0, 45.5, 2.0)):
            c = S.axis(y) + S.polar(lb, rho)
            ctrl.append((c.x, y, c.z, rr))
        strands.append(tube(bm, ctrl, sides=14, n_per=4, step=1.0))
    ob = make_obj("Trunk", bm, ["bark"], "trunk")
    return ob


# ---------------------------------------------------------------- f. crown
def interp(table, s):
    for (s0, v0), (s1, v1) in zip(table, table[1:]):
        if s0 <= s <= s1:
            return v0 + (v1 - v0) * (s - s0) / (s1 - s0)
    return table[-1][1] if s > table[-1][0] else table[0][1]


def catmull2(ctrl, n=8):
    P = [Vector(c) for c in ctrl]
    out = []
    for i in range(len(P) - 1):
        p0 = P[i - 1] if i > 0 else P[0] - (P[1] - P[0])
        p3 = P[i + 2] if i + 2 < len(P) else P[-1] + (P[-1] - P[-2])
        p1, p2 = P[i], P[i + 1]
        for j in range(n):
            t = j / n
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t +
                              (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    out.append(P[-1])
    return out


def petal(bm, bearing, spec):
    """One peel petal (round 2): a thick DRAPED strip along a spine in the bearing's vertical plane (rho out, y up,
    from PIVOT): gently domed (convex-up) lens section, edges drooping, leaving the centre rising, arching out and down;
    only the last ~15 % turns UP into a small moustache-tip curl (3/4 turn, tip back in). Material by world normal:
    cream everywhere except faces pointing down (pink = underneath only). Face int layer 'top' = the strip's top side."""
    sp = catmull2(spec["spine"], 10)
    E, t2 = sp[-1], (sp[-1] - sp[-2]).normalized()
    n2 = Vector((-t2.y, t2.x))
    cc, Rc, K = E + n2 * spec["Rc"], spec["Rc"], 16
    for k in range(1, K + 1):
        th = 2 * math.pi * 0.75 * k / K
        R = Rc * (1 - 0.25 * k / K)
        sp.append(cc + (-n2 * math.cos(th) + t2 * math.sin(th)) * R)
    sw = spec.get("sweep", 0.0)                          # pinwheel: bearing grows clockwise outward
    D3 = [S.polar(bearing + sw * (min(1.0, max(0.0, p.x / 50.0)) - 0.5) * 2.0, 1.0) for p in sp]
    P3 = [PIVOT + d * p.x + UP * p.y for d, p in zip(D3, sp)]
    arc = [0.0]
    for a, b in zip(P3, P3[1:]):
        arc.append(arc[-1] + (b - a).length)
    d = S.polar(bearing, 1.0)
    gap = spec.get("bank_to")                            # bank the top face toward this horizontal direction
    sg = (1.0 if UP.cross(d).dot(gap) > 0 else -1.0) if gap is not None else 0.0
    M = 12
    rings = []
    for i, p in enumerate(P3):
        s = arc[i] / arc[-1]
        T = (P3[min(i + 1, len(P3) - 1)] - P3[max(i - 1, 0)]).normalized()
        L0 = UP.cross(D3[i]).normalized()                # horizontal lateral
        N0 = T.cross(L0).normalized()
        bank = spec.get("bank", 0.0)
        if spec.get("bank_dip"):                          # (rho, half-width, deg): roll eased over the cascade ring
            rc, hwd, dd = spec["bank_dip"]
            bank -= dd * max(0.0, 1 - abs(math.hypot(p.x - PIVOT.x, p.z - PIVOT.z) - rc) / hwd)
        phi = math.radians(bank) * S.smooth((s - 0.05) / 0.25) * sg
        L = L0 * math.cos(phi) - N0 * math.sin(phi)
        N = N0 * math.cos(phi) + L0 * math.sin(phi)
        w, th = interp(spec["width"], s), interp(spec["thick"], s)
        lo_w, hi_w = -w / 2, w / 2                       # lateral extent along L
        gap_plus = None
        if gap is not None and "gap_half" in spec:                              # south gap stays open: the gap-side half-width is limited by
            g_lim = max(2.0, abs(p.x - PIVOT.x) - spec["gap_half"])   # the distance to the due-south line
            gap_plus = Vector((L.x, 0, L.z)).dot(Vector((PIVOT.x - p.x, 0, 0))) > 0
            if gap_plus:
                hi_w = min(w / 2, g_lim)
                lo_w = hi_w - w
            else:
                lo_w = -min(w / 2, g_lim)
                hi_w = lo_w + w
        if spec.get("south_half") is not None:          # pages: narrow on the spawn side, the breadth goes north
            sh = spec["south_half"]
            if L.z > 0 and hi_w > sh:
                hi_w, lo_w = sh, sh - w
            elif L.z < 0 and -lo_w > sh:
                lo_w, hi_w = -sh, w - sh
        if spec.get("north_half") is not None:          # pages: the breadth on the spawn side, a narrow north half
            nh = spec["north_half"]
            if L.z < 0 and hi_w > nh:
                hi_w, lo_w = nh, nh - w
            elif L.z > 0 and -lo_w > nh:
                lo_w, hi_w = -nh, w - nh
        for ax, az, m in spec.get("avoid", ()):          # keep this side's edge >= m (plan) from a layout item
            v = Vector((ax - p.x, 0, az - p.z))
            th_h = Vector((T.x, 0, T.z)).normalized()
            if abs(v.dot(th_h)) < m + 3.0:
                lat = v.dot(Vector((L.x, 0, L.z)))
                cap = max(3.0, abs(lat) - m)
                if lat > 0 and hi_w > cap:                # narrow that side (the width is not moved across)
                    hi_w = max(cap, lo_w + 6.0)
                elif lat < 0 and -lo_w > cap:
                    lo_w = min(-cap, hi_w - 6.0)
        droop = spec["droop"] * min(1.0, w / 30.0) * (1 - S.smooth((s - 0.72) / 0.12))   # no dome in the curl
        lip = spec.get("lip", 0.0) * S.smooth((s - 0.1) / 0.15) * (1 - S.smooth((s - 0.8) / 0.1))
        top, bot = [], []
        for j in range(M + 1):                           # j = M/2 is the centre line: its TOP vertex lies on the spine
            x = lo_w * (1 - j / (M / 2)) if j <= M // 2 else hi_w * (j - M / 2) / (M / 2)
            hw = -lo_w if x < 0 else hi_w
            u = x / hw if hw > 1e-6 else 0.0
            q = p + L * x - N * (droop * u * u)          # domed up: edges lower than the centre line
            if lip and gap_plus is not None and (x > 0) == gap_plus and abs(x) > hw - lip:
                t = (abs(x) - (hw - lip)) / lip          # south rim rolls under: a pink lip `lip` studs wide
                q = q - N * (3.2 * t * t) - L * (math.copysign(1.2, x) * t * t)
            top.append(q)
            bot.append(q - N * max(0.8, th * max(0.0, 1 - u * u) ** 0.75))   # lens
        rings.append([bm.verts.new(U.bl(q)) for q in top + bot[::-1]])
    tag = bm.faces.layers.int.new("top")
    nv = 2 * (M + 1)
    for A, B in zip(rings, rings[1:]):
        for k in range(nv):
            f = bm.faces.new((A[k], A[(k + 1) % nv], B[(k + 1) % nv], B[k]))
            f[tag] = 1 if k < M else 0
    for ring, rev in ((rings[0], True), (rings[-1], False)):
        bm.faces.new(ring[::-1] if rev else ring)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    for f in bm.faces:
        f.material_index = 1 if f.normal.z < -0.25 else 0   # Blender Z = lobby up
    bm.verts.index_update()
    centre_idx = [ring[M // 2].index for ring in rings]    # top-surface centre-line vertices (for the measurement)
    return dict(bearing=bearing, pts=P3, tip=P3[-1], curl_top=max(P3[-K:], key=lambda q: q.y), n_sheet=len(P3) - K, centre_idx=centre_idx,
                span_r=max(math.hypot(q.x - PIVOT.x, q.z - PIVOT.z) for q in P3))


SPAWN = Vector((0, 9, 106))
# Crown geometry (v2, assets/Heartroot.md): six petals 60 deg apart; acceptance is in the cameras, heights are solved
# with the measuring loop (crown_measure). Spine = centre-line TOP surface (rho from the trunk axis, Y - 43).
_T = [(0, 5.0), (0.85, 5.0), (1.0, 3.5)]
# solved with the camera loop (round 4): pages short enough for the spawn frame margin, a narrow north half and a 28 deg
# roll south so their cream faces the spawn; back petals low (the gate camera sits 61 from the trunk, under the crown)
PAGE = dict(spine=[(1.0, 7.0), (6.0, 13.0), (14.0, 18.5), (28.0, 14.5), (44.0, 10.5), (62.0, 6.0), (72.0, 3.5), (80.0, 3.0)],
            Rc=2.8, width=[(0, 10), (0.1, 22), (0.3, 44), (0.5, 50), (0.7, 46), (0.84, 28), (0.92, 15), (1.0, 8)],
            thick=_T, droop=10.0, sweep=0.0, bank=38.0, bank_to=Vector((0, 0, 1)), north_half=16.0)   # 90 / 270
BACK = dict(spine=[(1.0, 7.0), (8.0, 13.0), (20.0, 18.0), (32.0, 23.5), (42.0, 29.5), (47.0, 32.5)], Rc=4.8,
            thick=[(0, 5.5), (1.0, 5.5)], droop=4.0, sweep=0.0,
            width=[(0, 10), (0.15, 22), (0.4, 34), (0.65, 30), (0.82, 20), (0.92, 16), (1.0, 14)])   # 30 / 330: plumes
COLLAR = dict(spine=[(2.0, 5.0), (8.0, 6.0), (14.0, 4.0), (18.5, 1.5), (20.5, 1.0)], Rc=2.5,
              width=[(0, 8), (0.3, 18), (0.6, 22), (0.85, 14), (1.0, 8)], thick=[(0, 4.5), (0.85, 4.5), (1.0, 3.0)],
              droop=2.0, sweep=0.0, bank_to=Vector((0, 0, 1)), gap_half=5.0)   # 150 / 210: short, low, pink below
UPPER = dict(spine=[(4.5, 10.0), (7.0, 11.5), (10.0, 12.0), (12.5, 12.0)], Rc=2.2,       # short, broad, hugging the glow
             width=[(0, 6), (0.3, 14), (0.6, 18), (0.85, 14), (1.0, 10)], thick=[(0, 4.5), (1.0, 4.0)], droop=2.0, sweep=0.0)
UPPER_N = dict(UPPER)
GLOW_Y, GLOW_R = 54.0, 4.0
if os.environ.get("BO_SPEC"):                                   # measuring-loop hook: JSON overrides per spec
    _o = json.loads(os.environ["BO_SPEC"])
    for _k, _d in (("PAGE", PAGE), ("BACK", BACK), ("COLLAR", COLLAR), ("UPPER", UPPER), ("UPPER_N", UPPER_N)):
        _d.update({k: (Vector(v) if k == "bank_to" else v) for k, v in _o.get(_k, {}).items()})
    GLOW_Y = _o.get("GLOW_Y", GLOW_Y)
GLOW_C = Vector((1.0, GLOW_Y, 0.0))
# the west page's and NW back petal's edges keep 6.5 (plan) off the tower grapple crane (post (-42, -30), jib to (-36, -22))
CRANE_NW = [(-42.0 + 6.0 * k / 6, -30.0 + 8.0 * k / 6, 8.0) for k in range(7)]
RING_KEEP = [(16.0, 31.0, 7.5), (18.5, 32.5, 7.5)]               # the cascade ring and its limb's curled tip
E2_KEEP = [(x, z, 7.0) for x in (61.6, 64.8, 68.0) for z in (4.6, 8.3, 12.0)]   # E2 hut on the market roof
PETAL_SPEC = {30.0: BACK, 90.0: dict(PAGE, avoid=RING_KEEP + E2_KEEP), 150.0: dict(COLLAR, avoid=[(16.0, 31.0, 7.5)]), 210.0: COLLAR,
              270.0: dict(PAGE, avoid=CRANE_NW), 330.0: dict(BACK, avoid=CRANE_NW)}
# the cascade grapple ring hangs from a bark limb out of the trunk through the deck's open SE sector (crane removed)
RING = Vector((16.0, 42.0, 31.0))
LIMB = [(*(S.axis(37.0) + S.polar(140, 6.0)).to_tuple(), 1.9),
        (*S.polar(143, 14.0, 37.5).to_tuple(), 1.8), (*S.polar(147, 22.0, 38.0).to_tuple(), 1.7),
        (*S.polar(151, 29.0, 41.5).to_tuple(), 1.6), (16.0, 46.5, 31.0, 1.5), (18.2, 47.5, 33.2, 1.3),
        (19.6, 49.6, 32.6, 1.1), (18.6, 51.2, 30.9, 0.9), (17.2, 50.6, 30.2, 0.7)]


def crown():
    obs, info = [], {"lower": [], "upper": []}
    for b in LOWER_B:
        bm = bmesh.new()
        info["lower"].append(petal(bm, b, PETAL_SPEC[b]))
        obs.append(make_obj(f"Crown_Lower_{int(b):03d}", bm, ["peel", "pink"], "crown_lower"))
    for b in UPPER_B:
        bm = bmesh.new()
        info["upper"].append(petal(bm, b, UPPER_N if b == 0.0 else UPPER))
        obs.append(make_obj(f"Crown_Upper_{int(b):03d}", bm, ["peel", "pink"], "crown_upper"))
    bm = bmesh.new()
    blob(bm, GLOW_C, (GLOW_R, GLOW_R, GLOW_R), subdiv=3)
    obs.append(make_obj("Crown_Glow", bm, ["glow"], "glow"))
    return obs, info


def ring_limb():
    bm = bmesh.new()
    tube(bm, LIMB, sides=10, n_per=5, step=0.8)
    limb = make_obj("RingLimb", bm, ["bark"], "limb")
    bm = bmesh.new()
    tube(bm, [(RING.x, 46.5, RING.z, 0.25), (RING.x, RING.y + 2.1, RING.z, 0.25)], sides=6)
    ring = [(RING.x + 2.1 * math.cos(2 * math.pi * k / 16), RING.y + 2.1 * math.sin(2 * math.pi * k / 16), RING.z, 0.35)
            for k in range(17)]
    tube(bm, ring, sides=6, n_per=3, step=0.5)
    return [limb, make_obj("CascadeRing", bm, ["timber"], "ring")]


# Acceptance cameras (assets/Heartroot.md crown v2): 70 deg vertical, 3:2
CAMS = {"spawn": ((0, 9, 106), (0, 30, 0)), "gate": ((-10, 7, -60), (0, 30, 0)),
        "market": ((30, 6, 46), (0, 45, 0)), "yard": ((-26, 7, 12), (0, 45, 0))}


def cam_frame(name):
    eye, tgt = (Vector(v) for v in CAMS[name])
    f = (tgt - eye).normalized()
    r = f.cross(UP).normalized()
    return eye, f, r, r.cross(f), math.tan(math.radians(35)), math.tan(math.radians(35)) * 1.5


def outline(cam, obs, n=9):
    """Top outline of `obs` seen from camera `cam`: n columns evenly across their image width; per column the image
    elevation (deg from the view axis, + up) of the first surface met scanning down from the frame top."""
    eye, f, r, u, tv, th = cam_frame(cam)
    bvh, own = bvh_of(obs)
    a_s = []
    for o in obs:
        for q in lobby_verts(o)[::3]:
            d = q - eye
            if d.dot(f) > 0.5:
                a_s.append(d.dot(r) / d.dot(f))
    a0, a1 = max(min(a_s), -th), min(max(a_s), th)
    cols = []
    for k in range(n):
        a = a0 + (a1 - a0) * (0.03 + 0.94 * k / (n - 1))
        el, by, at = None, None, None
        b = tv
        while b > -tv:
            hit = bvh.ray_cast(eye, (f + r * a + u * b).normalized(), 500.0)
            if hit[0] is not None:
                el, by, at = round(math.degrees(math.atan(b)), 2), own[hit[2]].replace("Crown_", ""), [round(v, 1) for v in hit[0]]
                break
            b -= 0.002
        cols.append((round(math.degrees(math.atan(a)), 1), el, by, at if el is not None else None))
    return cols


def frame_fill(cam, obs):
    eye, f, r, u, tv, th = cam_frame(cam)
    worst = dict(top=0.0, bottom=0.0, side=0.0, behind=0)
    for o in obs:
        for q in lobby_verts(o)[::2]:
            d = q - eye
            z = d.dot(f)
            if z <= 0.5:
                worst["behind"] += 1
                continue
            b, a = d.dot(u) / z / tv, abs(d.dot(r) / z) / th
            worst["top"], worst["bottom"], worst["side"] = max(worst["top"], b), max(worst["bottom"], -b), max(worst["side"], a)
            aa = d.dot(r) / z
            worst["a0"], worst["a1"] = min(worst.get("a0", 9), aa), max(worst.get("a1", -9), aa)
    worst["width"] = (worst.pop("a1") - worst.pop("a0")) / (2 * th)   # share of the frame width the objects span
    return {k: round(v, 3) for k, v in worst.items()}


def moustache(cols):
    """tip (mid) - outer end (LOWEST) - rising - hump (highest) - V (lower than humps) - hump - falling - outer end
    (LOWEST) - tip (mid), on the lower tier's outline elevations e0..e8."""
    e = [c[1] if c[1] is not None else -99 for c in cols]
    checks = {
        "outer ends lowest of their side": e[1] == min(e[0:4]) and e[7] == min(e[5:9]),
        "tips above outer ends (mid)": e[0] > e[1] and e[8] > e[7] and e[0] < e[3] and e[8] < e[5],
        "rising to the humps": e[1] < e[2] < e[3] and e[7] < e[6] < e[5],
        "humps highest of the pages": e[3] == max(e[0:4]) and e[5] == max(e[5:9]),
        "V lower than both humps": e[4] < e[3] and e[4] < e[5],
    }
    return dict(ok=all(checks.values()), **checks)


def blade_share(cam, obs):
    """Per petal, the share of its in-frame area seen edge-on (|cos| < 0.25) from the camera: > 0.5 reads as a blade."""
    eye, f, r, u, tv, th = cam_frame(cam)
    out = {}
    for o in obs:
        mw = o.matrix_world
        tot = edge = 0.0
        for p in o.data.polygons:
            c = U.lv(mw @ p.center)
            d = c - eye
            z = d.dot(f)
            if z <= 0.5 or abs(d.dot(u) / z) > tv or abs(d.dot(r) / z) > th:
                continue
            n = (U.lv(mw @ (p.center + p.normal)) - c).normalized()
            tot += p.area
            if abs(n.dot(d.normalized())) < 0.25:
                edge += p.area
        out[o.name.replace("Crown_", "")] = round(edge / tot, 2) if tot else None
    return out


OBJS_ALL = []


def plume_check(cinfo, by, lower):
    """Each back plume's curl apex, seen from the spawn: image elevation vs the pages' outline in the same column
    (> 0 = the curl shows above the side pages) and whether the ray reaches it first."""
    eye, f, r, u, tv, th = cam_frame("spawn")
    bvh_l, _ = bvh_of(lower)
    bvh_a, own = bvh_of(list(by.values()))
    out = {}
    for p in cinfo["lower"]:
        if p["bearing"] not in (30.0, 330.0):
            continue
        q = p["curl_top"]
        d = q - eye
        a, b = d.dot(r) / d.dot(f), d.dot(u) / d.dot(f)
        pb = None
        bb = tv
        while bb > -tv:
            if bvh_l.ray_cast(eye, (f + r * a + u * bb).normalized(), 500.0)[0] is not None:
                pb = bb
                break
            bb -= 0.002
        hit = bvh_a.ray_cast(eye, (q - eye).normalized(), (q - eye).length + 1.5)
        out[f"Lower_{int(p['bearing']):03d}"] = dict(curl_el=round(math.degrees(math.atan(b)), 2),
                                                     pages_el_same_column=round(math.degrees(math.atan(pb)), 2) if pb else None,
                                                     above=bool(pb is None or b > pb), first_hit=own[hit[2]] if hit[0] else None,
                                                     seen=own[hit[2]] == f"Crown_Lower_{int(p['bearing']):03d}" if hit[0] else False)
    return out


def deck_up(objs):
    """Deck-up camera: share of its view that is crown pink underside / cream / other / sky (ray grid)."""
    eye, tgt = Vector((-8, 31, 12)), Vector((10, 60, 40))
    f = (tgt - eye).normalized()
    r = f.cross(UP).normalized()
    u = r.cross(f)
    tv, th = math.tan(math.radians(35)), math.tan(math.radians(35)) * 1.5
    vis = [o for o in objs if PARTS.get(o.name) not in ("figure", "plaza")]
    verts, polys, kind = [], [], []
    for o in vis:
        me = o.data
        base = len(verts)
        mw = o.matrix_world
        verts += [U.lv(mw @ v.co) for v in me.vertices]
        crown = PARTS.get(o.name) in ("crown_lower", "crown_upper")
        for pg in me.polygons:
            polys.append([base + i for i in pg.vertices])
            kind.append(("pink" if pg.material_index == 1 else "cream") if crown else "other:" + str(PARTS.get(o.name)))
    bvh = BVHTree.FromPolygons(verts, polys, all_triangles=False)
    cnt = dict(pink=0, cream=0, other=0, sky=0)
    cnt_up = dict(cnt)
    sub = {}
    n = 0
    for i in range(60):
        for j in range(40):
            a, b = (-1 + 2 * (i + 0.5) / 60) * th, (-1 + 2 * (j + 0.5) / 40) * tv
            h = bvh.ray_cast(eye, (f + r * a + u * b).normalized(), 500.0)
            kk = "sky" if h[0] is None else kind[h[2]]
            sub[kk] = sub.get(kk, 0) + 1
            kk = kk.split(":")[0]
            cnt[kk] += 1
            if j >= 20:
                cnt_up[kk] += 1
            n += 1
    res = {k: round(v / n, 3) for k, v in cnt.items()}
    res["upper_half"] = {k: round(v / (n / 2), 3) for k, v in cnt_up.items()}
    res["other_by_part"] = {k.split(":")[1]: round(v / n, 3) for k, v in sorted(sub.items(), key=lambda t: -t[1]) if ":" in k}
    crown_obs = [o for o in objs if PARTS.get(o.name) in ("crown_lower", "crown_upper")]
    CAMS["deck_up"] = ((-8, 31, 12), (10, 60, 40))
    res["edge_on"] = blade_share("deck_up", crown_obs)
    print("[deck_up]", json.dumps(res))
    DATA["deck_up"] = res


def crown_measure(cobs, cinfo):
    """Measured profiles (r, Y of the top-surface centre line) and the camera acceptance (outlines, frames, blades)."""
    by = {o.name: o for o in cobs}
    prof, hts = {}, {}
    for kind, lst in (("Lower", cinfo["lower"]), ("Upper", cinfo["upper"])):
        for p in lst:
            nm = f"Crown_{kind}_{int(p['bearing']):03d}"
            ob = by[nm]
            vs = [U.lv(ob.matrix_world @ ob.data.vertices[i].co) for i in p["centre_idx"]]
            rh = [(math.hypot(q.x - S.axis(q.y).x, q.z), q.y) for q in vs]
            sheet = rh[:p["n_sheet"]]
            at = {}
            for r_s in (6, 20, 40, 55):
                ys = [y0 + (y1 - y0) * (r_s - r0) / (r1 - r0) for (r0, y0), (r1, y1) in zip(sheet, sheet[1:])
                      if min(r0, r1) <= r_s <= max(r0, r1) and r1 != r0]
                at[r_s] = round(ys[0], 1) if ys else None
            hts[nm] = dict(at=at, hump=max(sheet, key=lambda t: t[1]), tip=[round(sheet[-1][0], 1), round(sheet[-1][1], 1)],
                           curl_apex=round(max(y for _, y in rh[p["n_sheet"]:]), 1))
            hts[nm]["hump"] = [round(v, 1) for v in hts[nm]["hump"]]
            prof[nm] = dict(curve=[[round(a, 2), round(b, 2)] for a, b in rh])
    DATA["crown_heights"], DATA["crown_profiles"] = hts, prof
    DATA["plan_reach"] = {o.name.replace("Crown_", ""): round(max(math.hypot(q.x - PIVOT.x, q.z) for q in lobby_verts(o)), 1)
                          for o in cobs if PARTS.get(o.name) in ("crown_lower", "crown_upper")}
    print("[reach]", DATA["plan_reach"])
    lower = [o for o in cobs if o.name in ("Crown_Lower_090", "Crown_Lower_270", "Crown_Lower_150", "Crown_Lower_210", "Crown_Glow")]
    res = {}
    for cam in CAMS:
        res[cam] = dict(all=outline(cam, cobs), lower=outline(cam, lower), frame=frame_fill(cam, cobs),
                        frame_by={o.name.replace("Crown_", ""): frame_fill(cam, [o]) for o in cobs
                                  if max(frame_fill(cam, [o])[k] for k in ("top", "side")) > 0.95},
                        blade=blade_share(cam, [o for o in cobs if o.name != "Crown_Glow"]))
        if cam == "spawn":
            res[cam]["moustache"] = moustache(res[cam]["lower"])
            res[cam]["plumes"] = plume_check(cinfo, by, lower)
            res[cam]["roots_width"] = frame_fill(cam, [o for o in OBJS_ALL if PARTS.get(o.name) in
                                                       ("root", "hoop", "secondary", "buttress", "boulder")])["width"]
        print("[cam]", cam, json.dumps(res[cam]))
    DATA["crown_outline"] = res


# Things standing under / near the crown (lobby2-collision.json, Lobby2.luau Kit.grapple, layout.md): (name, points at
# their top). Every petal underside must clear each by >= 6.
def _seg(a, b, y, n=12):
    return [Vector((a[0] + (b[0] - a[0]) * k / n, y, a[1] + (b[1] - a[1]) * k / n)) for k in range(n + 1)]


def _box(x0, x1, z0, z1, y, st=2.0):
    return [Vector((x, y, z)) for x in [x0 + (x1 - x0) * k / max(1, int((x1 - x0) / st)) for k in range(int((x1 - x0) / st) + 1)]
            for z in [z0 + (z1 - z0) * k / max(1, int((z1 - z0) / st)) for k in range(int((z1 - z0) / st) + 1)]]


OBSTACLES = [
    ("grapple crane NW: post top 45.1 + jib 44.5 + ring 42.1", _seg((-42, -30), (-36, -22), 44.5) + [Vector((-42, 45.1, -30)), Vector((-36, 42.1, -22))]),
    ("cascade ring (16, 42, 31) on its bark limb (swing volume below)", [Vector((16, 42.0 + d, 31)) for d in (-2.1, 0, 2.1)]),
    ("monkey bars x 25-39 (35.5 + re-jump apex 4.9)", _seg((25, -1), (39, -1), 40.4, 7)),
    ("E1 hut / parapet", _box(58, 64, -36, -29, 23.2) + _box(46, 58, -36, -35, 21.45)),
    ("E2 hut / parapet", _box(61.6, 68, 4.6, 12, 29.4) + _box(67, 68, -10, 4.6, 27.45)),
    ("E3 hut", _box(56, 62, 29, 36, 19.05)),
    ("tower kiosk / parapet", _box(-53.6, -48, -34, -28.5, 27.6) + _box(-66, -65, -34, -16, 30.0)),
    ("kick chimney (flight to 28) / blocks", _box(-63, -51, -16, -4, 28.0) + _box(-67.5, -62.5, -16, -4, 30.0)),
    ("chute head parapets", _box(-66, -58, -50, -34, 25.45)),
    ("grand gate posts", _box(-13, 13, -74.5, -69.5, 28.0)),
]


def crown_clearance(crown_obs):
    """Min vertical gap from each obstacle point up to the crown (and no crown below the point's top)."""
    bvh, own = bvh_of(crown_obs)
    out = {}
    for name, pts in OBSTACLES:
        best = (1e9, None)
        for p in pts:
            hit = bvh.ray_cast(p, UP, 200.0)
            if hit[0] is not None and hit[3] < best[0]:
                best = (hit[3], own[hit[2]])
            dn = bvh.ray_cast(p + Vector((0, 0.01, 0)), Vector((0, -1, 0)), 200.0)
            if dn[0] is not None and dn[3] < 30.0:     # crown passing below the obstacle top (intersects it)
                best = (-dn[3], own[dn[2]])
        nb = min((bvh.find_nearest(p) + (p,) for p in pts), key=lambda t: t[3])
        near = nb[3]
        DATA.setdefault("crown_near", {})[name] = [own[nb[2]], [round(v, 1) for v in nb[0]], [round(v, 1) for v in nb[4]]]
        out[name] = (round(best[0], 2) if best[1] else None, best[1], round(near, 2))
    xs = [q.x for o in crown_obs for q in lobby_verts(o)]
    zs = [q.z for o in crown_obs for q in lobby_verts(o)]
    rr = max(math.hypot(q.x - PIVOT.x, q.z - PIVOT.z) for o in crown_obs for q in lobby_verts(o))
    DATA["crown_span"] = dict(east_west=round(max(xs) - min(xs), 1), north_south=round(max(zs) - min(zs), 1),
                              max_radius=round(rr, 1))
    DATA["crown_clearance"] = out
    print("[crown] span", DATA["crown_span"], "clearance", json.dumps(out, indent=1))
    assert os.environ.get("BO_LOOSE") or all((g is None or g >= 6.0) and d >= 6.0
                                             for n, (g, _, d) in out.items()), "petal too close to the layout"
    return out


# ---------------------------------------------------------------- hangers (bunches, pods): round 2 placement
# Front set chosen by search so the spawn camera sees them (bunches under the south petals' inner rims; pods in the
# south portal / under the east root's arch / on the deck's south rim / under the south petals); back set fixed.
POD_LEN, BUNCH_LEN = 6.36, 10.0                    # L2_HangingPod / L2_HR_BananaBunch top -> bottom
BACK_HANGERS = ([("L2_HR_BananaBunch", "peel", b, 22.0) for b in (72, 288)] +
                [("L2_HangingPod", "peel", b, r) for b, r in ((0, 32), (60, 34), (300, 34))] +
                [("L2_HangingPod", "deck", b, 18.6) for b in (330, 30, 64)])


def _frame():
    f = (Vector((0, 30, 0)) - SPAWN).normalized()
    r = f.cross(UP).normalized()
    return f, r, r.cross(f), math.tan(math.radians(35)), math.tan(math.radians(35)) * 1.5


def hangers(bvh_crown, bvh_roots, bvh_scene, kd, pts):
    f, r, u, tv, th = _frame()

    def hang(src, x, z):
        if src == "deck":
            return 22.9
        hit = (bvh_crown if src == "peel" else bvh_roots).ray_cast(Vector((x, 30.0 if src == "peel" else 9.0, z)), UP, 80.0)
        return hit[0].y if hit[0] is not None else None

    def ok_place(x, top, z, length):
        bot = top - length
        q = Vector((x, bot, z))
        if abs(x) < 9.5 and -52 < z < 54 and bot < S.floor_y(x, z) + 13.5:
            return False                                    # hall
        if RH.keep_out(Vector((x, min(bot, 9.9), z)), 1.6) and bot < 11.0:
            return False                                    # E-W way and plaza lanes
        tp = RH.band_top(kd, pts, q, half=5.0)
        if tp is not None and bot < tp + 5.6:
            return False                                    # over a crest band
        rr = math.hypot(x, z)
        if 7.5 < rr < 19.8 and not 90 < S.brg(q) < 180 and bot < 31.6 and top > 26.0:
            return False                                    # over the deck
        return bot > 3.5

    def seen(q, rad):
        d = q - SPAWN
        z = d.dot(f)
        if z <= 0 or abs(d.dot(u) / z) > tv * 0.95 or abs(d.dot(r) / z) > th * 0.95:
            return False
        hit = bvh_scene.ray_cast(SPAWN, d.normalized(), d.length + rad)
        return hit[0] is None or hit[3] > d.length - rad * 0.7

    def sdir(c):
        L = 5.0 if "Banana" in c[0] else 4.86
        return (Vector((c[2], c[3] - L, c[4])) - SPAWN).normalized()

    def pick(cands, n, spacing, taken):
        """Greedy: plan spacing, and apart on screen (one may not hide another from the spawn)."""
        out = []
        for c in cands:
            if len(out) >= n:
                break
            if all(math.hypot(c[2] - o[2], c[4] - o[4]) > spacing and
                   math.degrees(sdir(c).angle(sdir(o))) > 3.5 for o in out + taken):
                out.append(c)
        return out

    def cand(asset, src, xz_list):
        L = BUNCH_LEN if "Banana" in asset else POD_LEN
        res = []
        for x, z in xz_list:
            top = hang(src, x, z)
            if top is None or not ok_place(x, top, z, L):
                continue
            look = Vector((x, top - (5.0 if "Banana" in asset else 4.86), z))
            if (look - Vector((-8, 31, 12))).length < 16.0:      # not hanging in the deck-up camera's face
                continue
            if seen(look, 2.3 if "Banana" in asset else 1.5):
                res.append((asset, src, round(x, 2), round(top, 2), round(z, 2)))
        return res
    polar_grid = lambda bs, rs: [(S.polar(b, rr).x, S.polar(b, rr).z) for rr in rs for b in bs]
    chosen = []
    for side in ((96, 178), (182, 264)):                  # 2 bunches under each south petal (inner rim first)
        cs = cand("L2_HR_BananaBunch", "peel", polar_grid(range(side[0], side[1], 3), range(10, 56, 3)))
        cs.sort(key=lambda c: abs(S.brg(Vector((c[2], 0, c[4]))) - 180))
        chosen += pick(cs, 2, 8.0, chosen)
    groups = [("peel", 5, polar_grid(range(120, 241, 5), range(20, 60, 3))),
              ("root", 8, [(x, z) for x in range(-44, 45, 2) for z in range(-8, 44, 2)]),
              ("deck", 5, polar_grid(range(184, 290, 4), (18.6,)))]
    for src, n, grid in groups:
        chosen += pick(cand("L2_HangingPod", src, grid), n, 6.0, chosen)
    rec = []
    bmB, bmP = bmesh.new(), bmesh.new()
    allh = [(a, s_, x, t, z, True) for a, s_, x, t, z in chosen]
    for asset, src, b, rr in BACK_HANGERS:
        q = S.polar(b, rr)
        t = hang(src, q.x, q.z)
        if t is not None:
            allh.append((asset, src, round(q.x, 2), round(t, 2), round(q.z, 2), False))
    for asset, src, x, top, z, front in allh:
        if asset == "L2_HR_BananaBunch":
            for j, (dx, dz) in enumerate(((0, 0), (1.6, 0.8), (-1.5, 0.9))):
                blob(bmB, (x + dx, top - 5.2 - 0.6 * j, z + dz), (2.3, 4.8, 2.3), 0, 2)
            blob(bmP, (x, top - 0.6, z), (0.5, 1.0, 0.5), 0, 1, mi=1)
            look, length = top - 5.0, BUNCH_LEN
        else:
            tube(bmP, [(x, top, z, 0.18), (x, top - 3.3, z, 0.18)], sides=5)
            blob(bmP, (x, top - 3.3, z), (0.9, 0.35, 0.9), 0, 1, mi=1)
            blob(bmP, (x, top - 4.86, z), (1.5, 1.5, 1.5), 0, 2, mi=0)
            look, length = top - 4.86, POD_LEN
        rec.append(dict(asset=asset, hang_from=src, top=[x, top, z], yaw=0, bottom_y=round(top - length, 2),
                        look=[x, round(look, 2), z], set="front" if front else "back"))
    DATA["features"]["hangers"] = rec
    return [make_obj("Bunches", bmB, ["bunch", "timber"], "bunch"), make_obj("Pods", bmP, ["pod", "timber"], "pod")]


def write_dress():
    """heartroot-dress.json: hangers replaced by the round-2 blockout placement (other keys kept)."""
    path = os.path.join(C.ROOT, "docs", "art-revamp2", "heartroot-dress.json")
    d = json.load(open(path))
    d["hangers"] = [{k: h[k] for k in ("asset", "hang_from", "top", "yaw", "bottom_y")} for h in DATA["features"]["hangers"]
                    if "top" in h]
    d["hangers_note"] = ("2026-12-10 blockout round 2 (l2_heartroot_blockout.py): hangers re-placed under the new crown "
                         "(pivot (1, 43, 0)), the south portal, the east root's arch and the deck rim so the spawn camera "
                         "sees >= 4 bunches and >= 10 pods; tops re-hung on the blockout surfaces (re-measure on the final mesh).")
    json.dump(d, open(path, "w"), indent=1)
    print("[dress] hangers ->", path, len(d["hangers"]))


# ---------------------------------------------------------------- BVH helpers (lobby coords)
def bvh_of(obs):
    verts, polys, owner = [], [], []
    for ob in obs:
        me = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
        mw = ob.matrix_world
        base = len(verts)
        verts += [U.lv(mw @ v.co) for v in me.vertices]
        for p in me.polygons:
            polys.append([base + i for i in p.vertices])
            owner.append(ob.name)
        ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh_clear()
    return BVHTree.FromPolygons(verts, polys, all_triangles=False), owner


# ---------------------------------------------------------------- self-checks
def box_top_points(b, fu=(-0.7, 0.0, 0.7), fv=(-0.8, -0.4, 0.0, 0.4, 0.8)):
    cf = b["cframe"]
    c = Vector(cf[:3])
    R = Matrix(((cf[3], cf[4], cf[5]), (cf[6], cf[7], cf[8]), (cf[9], cf[10], cf[11])))
    w, h, l = b["size"]
    return [c + R @ Vector((u * w / 2, h / 2, v * l / 2)) for u in fu for v in fv]


def checks(objs):
    by = lambda *kinds: [o for o in objs if PARTS.get(o.name) in kinds]
    res = {}
    # 1. crests unchanged. Variant A (asserted): the walkable crest surface (root + its worn strip) under each walk
    #    box's centre line, middle half of its length (box ends: collision chords, reported). Variant B (reported): root bark alone over a 7-wide grid.
    def crest_dev(kinds_out, fu, fv):
        bvh, own = bvh_of([o for o in objs if PARTS.get(o.name) not in kinds_out])
        dev, worst = 0.0, None
        for b in COLL["boxes"]:
            if b["group"] != "walk":
                continue
            for p in box_top_points(b, fu=fu, fv=fv):
                if math.hypot(p.x - S.axis(p.y).x, p.z) < 8.3:   # inside the trunk collision cylinder (r 8)
                    continue
                if RH.in_toe_box(p, margin=1.4):   # the knuckle's 2.3 riser face at the toe step (as accepted)
                    continue
                hit = bvh.ray_cast(p + Vector((0, 5.5, 0)), Vector((0, -1, 0)), 8.5)   # nothing within an avatar above
                if hit[0] is None:
                    continue
                d = hit[0].y - p.y
                if abs(d) > abs(dev):
                    dev, worst = d, (b["name"], [round(v, 2) for v in p], own[hit[2]])
        return round(dev, 3), worst
    base_out = ("deck", "hut", "figure", "plaza")
    res["crest_max_top_deviation"], res["crest_worst"] = crest_dev(base_out, (0.0,), (-0.5, -0.25, 0.0, 0.25, 0.5))
    res["crest_dev_incl_box_ends"], res["crest_ends_worst"] = crest_dev(base_out, (0.0,), (-0.8, 0.8))
    res["crest_dev_bark_only_7wide"], res["crest_bark_worst"] = crest_dev(base_out + ("worn",), (-0.7, -0.35, 0.0, 0.35, 0.7),
                                                                       (-0.5, -0.25, 0.0, 0.25, 0.5))
    # 2. hall clearance (|x| <= 7, z -52..54, over the floor; cascade is the floor)
    ob_all = [o for o in objs if PARTS.get(o.name) not in ("cascade", "figure", "plaza")]
    bvh, owner = bvh_of(ob_all)
    mn, at = 1e9, None
    for xi in range(-14, 15):
        x = xi * 0.5
        for zi in range(-52, 55):
            y0 = S.floor_y(x, zi) + 0.05
            hit = bvh.ray_cast(Vector((x, y0, zi)), UP, 60.0)
            if hit[0] is not None and hit[3] < mn:
                mn, at = hit[3], (x, zi, owner[hit[2]])
    res["hall_min_headroom"] = (round(mn, 2), at)
    # 3. east-west way (within 2.5 of the route, from the plaza; toe-step dressing exempt as in l2_hra_roothall)
    bvh_ew, owner_ew = bvh_of([o for o in ob_all if PARTS.get(o.name) != "toe"])
    mn2, at2 = 1e9, None
    route = Bd.EW_ROUTE
    for a, b in zip(route, route[1:]):
        L = (b - a).length
        tdir = (b - a).normalized()
        lat = Vector((-tdir.z, 0, tdir.x))
        for k in range(int(L) + 1):
            for u in (-2.5, -1.25, 0.0, 1.25, 2.5):
                p = a + tdir * k + lat * u
                if RH.in_toe_box(Vector((p.x, 1.0, p.z)), margin=0.6):
                    continue
                hit = bvh_ew.ray_cast(Vector((p.x, 0.05, p.z)), UP, 60.0)
                if hit[0] is not None and hit[3] < mn2:
                    mn2, at2 = hit[3], (round(p.x, 1), round(p.z, 1), owner_ew[hit[2]])
    res["ew_min_headroom"] = (round(mn2, 2), at2)
    # 4. nothing above the stair / slab / deck walking surfaces (> 0.15), rails and the surface's own mesh excepted
    surf = []
    for b in COLL["boxes"]:
        if b["group"] == "stair":
            surf.append(("stair", p) for p in box_top_points(b, fu=(-0.8, 0.0, 0.8)))
        if b["group"] == "cascade" and b["name"].startswith("Slab"):
            surf.append(("cascade", p) for p in box_top_points(b, fu=(-0.8, 0.0, 0.8)))
    deck_pts = []
    hut = Vector((HUT_AT[0], 0, HUT_AT[2]))
    for br in range(180, 451, 4):
        for r in (9.0, 11.0, 13.0, 15.0, 17.0, 18.5):
            p = S.polar(br, r, S.DECK_Y)
            if math.hypot(p.x - hut.x, p.z - hut.z) > 6.5:
                deck_pts.append(p)
    surf.append(("deck", p) for p in deck_pts)
    # the surface's own mesh, the accepted deck (its rails) and the hut (its own slot) are exempt
    # (+ the accepted stair's kerb ends where it arrives on the accepted deck: an accepted-vs-accepted overlap)
    bvhs = {k: bvh_of([o for o in objs if PARTS.get(o.name) not in (k, "deck", "hut", "figure", "plaza") and
                       not (k == "deck" and PARTS.get(o.name) == "stair")]) for k in ("stair", "cascade", "deck")}
    worst_s = (0.0, None)
    for gen in surf:
        for kind, p in gen:
            bv, ow = bvhs[kind]
            hit = bv.ray_cast(p + Vector((0, 5.5, 0)), Vector((0, -1, 0)), 5.5)   # an avatar's height
            if hit[0] is not None and hit[0].y - p.y > worst_s[0]:
                worst_s = (hit[0].y - p.y, (kind, [round(v, 1) for v in p], ow[hit[2]]))
    res["walk_surface_intrusion"] = (round(worst_s[0], 3), worst_s[1])
    # 5. trunk radius in the deck hole
    tr = 0.0
    for o in by("trunk"):
        for q in lobby_verts(o):
            if 24.0 <= q.y <= 32.0:
                c = S.axis(q.y)
                tr = max(tr, math.hypot(q.x - c.x, q.z - c.z))
    res["trunk_max_r_Y24_32"] = round(tr, 2)
    # 6. hoops / secondaries / boulders / clumps out of every route keep-out (and off the crest bands)
    kd, pts = RH.walk_tree()
    hits = []
    for o in by("limb"):                     # the ring limb: >= 8 above any crest walking band it passes over
        for q in lobby_verts(o):
            tp = RH.band_top(kd, pts, q, half=4.5)
            if tp is not None and q.y < tp + 8.0:
                hits.append((o.name, "crest band (< 8 above)"))
    for o in by("hoop", "secondary", "boulder", "clump", "buttress"):
        for q in lobby_verts(o):
            if q.y < 0.05:
                continue
            k = RH.keep_out(q, 0.0)
            tp = RH.band_top(kd, pts, q, half=4.0)
            if k or (PARTS[o.name] != "secondary" and tp is not None and q.y > tp - 0.4 and math.hypot(q.x, q.z) > 19.3
                     and not (PARTS[o.name] == "buttress" and q.y > tp + 5.5 + 8.0)):   # >= 8 over the band's headroom
                hits.append((o.name, k or "crest band"))
    from collections import Counter
    res["keepout_hits"] = dict(Counter(f"{a}: {b}" for a, b in hits))
    print("[checks]", json.dumps(res, indent=1))
    DATA["checks"] = res
    if os.environ.get("BO_LOOSE"):
        return res
    assert abs(res["crest_max_top_deviation"]) <= 0.15, "crest moved"
    assert res["hall_min_headroom"][0] >= 13.0, "hall blocked"
    assert res["ew_min_headroom"][0] >= 10.0, "east-west way blocked"
    assert res["walk_surface_intrusion"][0] <= 0.15, "something stands on a walking surface"
    assert res["trunk_max_r_Y24_32"] <= 8.2, "trunk too fat in the deck hole"
    assert not any(not k.startswith("SecondaryRoots") for k in res["keepout_hits"]), "hoop / boulder in a route"
    # SecondaryRoots = the accepted collision legs (Secondary_N_Leg), reported only
    return res


# ---------------------------------------------------------------- render
VIEWS = {   # name: (forward, up) in lobby coords
    "front": (Vector((0, 0, -1)), UP), "back": (Vector((0, 0, 1)), UP),
    "right": (Vector((-1, 0, 0)), UP), "left": (Vector((1, 0, 0)), UP),
    "top": (Vector((0, -1, 0)), Vector((0, 0, -1))), "bottom": (Vector((0, 1, 0)), Vector((0, 0, -1))),
}
for nm, b in (("3q_SE", 135), ("3q_SW", 225), ("3q_NE", 45), ("3q_NW", 315)):
    h = -S.polar(b, 1.0)
    f = (h * math.cos(math.radians(35)) - UP * math.sin(math.radians(35))).normalized()
    VIEWS[nm] = (f, (UP - f * UP.dot(f)).normalized())
ORTHO_W = 190.0                                     # studs across every orthographic view (same scale everywhere)
SUN = []


def bl_dir(v):
    return Vector((v.x, -v.z, v.y)).normalized()


def stage():
    scene = bpy.context.scene
    world = bpy.data.worlds.new("W")
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (*C.hex_to_linear(COL["bg"]), 1)
    bg.inputs["Strength"].default_value = 0.85
    scene.world = world
    for nm, e, shadow in (("Key", 2.6, True), ("Fill", 0.9, False)):
        ld = bpy.data.lights.new(nm, "SUN")
        ld.energy, ld.angle = e, math.radians(25)
        ld.use_shadow = shadow
        lo = bpy.data.objects.new(nm, ld)
        scene.collection.objects.link(lo)
        SUN.append(lo)
    scene.render.engine = "BLENDER_EEVEE"
    scene.eevee.taa_render_samples = 24 if QUICK else 48
    scene.view_settings.view_transform = "Standard"
    scene.render.image_settings.file_format = "PNG"
    cd = bpy.data.cameras.new("Cam")
    cam = bpy.data.objects.new("Cam", cd)
    scene.collection.objects.link(cam)
    scene.camera = cam
    return cam


def aim(cam, eye, fwd, up):
    f, u = bl_dir(fwd), bl_dir(up)
    r = f.cross(u).normalized()
    u = r.cross(f).normalized()
    M = Matrix((r, u, -f)).transposed().to_4x4()
    M.translation = U.bl(eye)
    cam.matrix_world = M
    # key from the upper left of the view, fill from the right (both toward the camera side)
    rl = Vector((r.x, r.y, r.z))
    for lo, src in ((SUN[0], -rl * 0.75 + u * 0.9 - f * 0.6), (SUN[1], rl * 0.8 - u * 0.1 - f * 0.7)):
        lo.rotation_euler = src.normalized().to_track_quat("Z", "Y").to_euler()


def shoot(cam, path, eye, fwd, up, ortho=None, vfov=70.0, res=(2048, 1536)):
    scene = bpy.context.scene
    cd = cam.data
    if ortho:
        cd.type = "ORTHO"
        cd.ortho_scale = C.s(ortho)
    else:
        cd.type = "PERSP"
        cd.sensor_fit = "VERTICAL"
        cd.sensor_height = 24.0
        cd.lens = 12.0 / math.tan(math.radians(vfov / 2))
    cd.clip_start, cd.clip_end = 0.1, 3000
    aim(cam, eye, fwd, up)
    k = 0.4 if QUICK else 1.0
    scene.render.resolution_x, scene.render.resolution_y = int(res[0] * k), int(res[1] * k)
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    print("[render]", path)


def figure(at):
    bm = bmesh.new()
    for c, s in (((-0.5, 1.0, 0), (0.9, 2.0, 1.0)), ((0.5, 1.0, 0), (0.9, 2.0, 1.0)), ((0, 3.0, 0), (2.0, 2.0, 1.0)),
                 ((0, 4.5, 0), (1.0, 1.0, 1.0))):
        box(bm, (c[0], c[1], c[2]), s)
    ob = make_obj("Figure", bm, ["figure"], "figure", smooth=False)
    return ob


def place_figure(fig, fwd, up):
    """Stand the figure on the view's left, beside the tree, nearer the camera."""
    r = fwd.cross(up)
    if abs(fwd.y) > 0.9:          # plan views: west of the tree, south-west
        p = Vector((-62.0, 0, 30.0))
    else:
        h = Vector((fwd.x, 0, fwd.z)).normalized()
        rh = Vector((r.x, 0, r.z)).normalized()
        p = -rh * 62.0 - h * 30.0
    fig.matrix_world = Matrix.Translation(U.bl(Vector((p.x, 0, p.z))))


def render_all(objs, fig, plaza, cam):
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(PREV, exist_ok=True)
    centre = Vector((0, 36.0, 4.0))
    plaza.hide_render = True
    for nm, (f, u) in VIEWS.items():
        place_figure(fig, f, u)
        tgt = Vector((0, 0, 4.0)) if nm in ("top", "bottom") else (Vector((0, 30, 4)) if nm.startswith("3q") else centre)
        res = (2048, 2048) if nm in ("top", "bottom") else (2048, 1536)
        shoot(cam, os.path.join(OUT, f"bo_{nm}.png"), tgt - f * 300.0, f, u, ortho=ORTHO_W, res=res)
    plaza.hide_render = False
    fig.matrix_world = Matrix.Translation(U.bl(Vector((-12.0, 0.0, 70.0))))
    persp = {"cam_spawn": ((0, 9, 106), (0, 30, 0)), "cam_deck_up": ((-8, 31, 12), (10, 60, 40)),
             "cam_aerial": ((150, 120, 170), (0, 5, 0)), "cam_gate": ((-10, 7, -60), (0, 30, 0)),
             "cam_market": ((30, 6, 46), (0, 45, 0)), "cam_yard": ((-26, 7, 12), (0, 45, 0))}
    for nm, (eye, tgt) in persp.items():
        eye, tgt = Vector(eye), Vector(tgt)
        f = (tgt - eye).normalized()
        u = (UP - f * UP.dot(f)).normalized()
        if nm == "cam_gate":
            fig.matrix_world = Matrix.Translation(U.bl(Vector((-16.0, 0.0, -48.0))))
        shoot(cam, os.path.join(OUT, f"bo_{nm}.png"), eye, f, u, vfov=70.0, res=(2048, 1365))
    plaza.hide_render = True
    crown_kinds = ("crown_lower", "crown_upper", "glow")
    hidden = [o for o in bpy.data.objects if o.type == "MESH" and PARTS.get(o.name) not in crown_kinds]
    for o in hidden:
        o.hide_render = True
    for nm in ("front", "right", "back", "top", "bottom", "3q_SE"):
        f, u = VIEWS[nm]
        tgt = Vector((1.0, 58.0, 0.0)) if not nm.startswith("3q") and nm not in ("top", "bottom") else Vector((1.0, 55.0, 0.0))
        res = (2048, 2048) if nm in ("top", "bottom") else (2048, 1536)
        shoot(cam, os.path.join(OUT, f"bo_crown_{nm}.png"), tgt - f * 300.0, f, u, ortho=ORTHO_W, res=res)
    for o in hidden:
        o.hide_render = False
    for fn in os.listdir(OUT):
        if fn.startswith("bo_") and fn.endswith(".png"):
            shutil.copy(os.path.join(OUT, fn), os.path.join(PREV, "heartroot_" + fn))


# ---------------------------------------------------------------- view data for the count table (from the model)
def view_data(objs):
    """For each orthographic view: per object, the visible fraction of its sample points (ray from the camera side
    hits that object first) and its projected position (lateral studs, + = image right; height studs)."""
    vis_obs = [o for o in objs if PARTS.get(o.name) not in ("figure", "plaza")]
    bvh, owner = bvh_of(vis_obs)
    out = {}
    for nm in ("front", "back", "right", "left", "top", "bottom"):
        f, u = VIEWS[nm]
        r = f.cross(u)
        per = {}
        for o in vis_obs:
            vs = lobby_verts(o)
            step = max(1, len(vs) // 400)
            smp = vs[::step]
            hit_n = 0
            lat = []
            for q in smp:
                h = bvh.ray_cast(q - f * 400.0, f, 800.0)
                if h[0] is not None and owner[h[2]] == o.name and (h[0] - q).length < 1.0:
                    hit_n += 1
                    lat.append((q.dot(r), q.dot(u)))
            if lat:
                per[o.name] = dict(vis=round(hit_n / len(smp), 3), lat=[round(min(a for a, _ in lat), 1), round(max(a for a, _ in lat), 1)],
                                   h=[round(min(b for _, b in lat), 1), round(max(b for _, b in lat), 1)])
            else:
                per[o.name] = dict(vis=0.0)
        # near-side arcade openings: lateral runs at height 4 (elevations) where the first hit is beyond the centre
        # line or nothing (light through the near half of the ring)
        openings = []
        if abs(f.y) < 0.5:
            run = None
            for k in range(-60, 61):
                q = r * k + UP * 4.0
                h = bvh.ray_cast(q - f * 200.0, f, 400.0)
                open_ = h[0] is None or (h[0] - q).dot(f) > 0.0 or PARTS.get(owner[h[2]]) in ("cascade",)
                if open_ and run is None:
                    run = k
                if (not open_ or k == 60) and run is not None:
                    if k - run >= 5:
                        openings.append([run, k - 1])
                    run = None
        pv = {}
        for key, q in VIEW_POINTS.items():   # named points: projected position, nothing in front of them?
            h = bvh.ray_cast(q - f * 400.0, f, 800.0)
            first = None if h[0] is None else owner[h[2]]
            seen = h[0] is None or h[3] >= 400.0 - 3.0 or (first or "").startswith(point_owner(key))
            pv[key] = dict(lat=round(q.dot(r), 1), h=round(q.dot(u), 1), depth=round(-q.dot(f), 1), seen=bool(seen),
                           first=None if h[0] is None else owner[h[2]])
        out[nm] = dict(objects=per, openings_at_y4=openings, points=pv)
    DATA["views"] = out


VIEW_POINTS = {}


def point_owner(key):
    """Object-name prefix a named point belongs to (the point counts as seen when the ray hits that object first)."""
    k = key.split("_")
    if k[0] in ("foot", "arrival"):
        return "GreatRoot_" + k[1]
    if k[0] in ("lower", "upper"):
        return f"Crown_{k[0].capitalize()}_{k[1]}"
    return {"stair": "L2_HR_Stair", "hut": "L2_HR_Hut", "glow": "Crown_Glow", "pool": "L2_HR_Cascade__Water",
            "hang": "Bunches" if key.endswith("bunch") else "Pods", "deck": "~none~"}[k[0]]


def view_points(cinfo):
    for R in S.ROOTS:
        w = S.walk_line(R, 40)[0]
        VIEW_POINTS[f"foot_{R['name']}"] = Vector((w[0][0].x, 3.0, w[0][0].z))
        VIEW_POINTS[f"arrival_{R['name']}"] = w[-1][0] + Vector((0, 0.3, 0))
    VIEW_POINTS["stair_landing"] = Vector((-32.48, 14.5, 5.07))
    VIEW_POINTS["stair_foot"] = Vector((-25.6, 1.5, 32.6))
    VIEW_POINTS["hut"] = Vector((HUT_AT[0], 30.0, HUT_AT[2]))
    VIEW_POINTS["deck_open_SE"] = S.polar(135, 13.5, 26.2)
    for nm, (x, y, z) in (("pool_E1", (14.5, 2.7, 31.5)), ("pool_W1", (-13.25, 2.7, 31.5)), ("pool_E2", (18.5, 1.2, 45.0)),
                          ("pool_W2", (-14.0, 1.2, 45.0))):
        VIEW_POINTS[nm] = Vector((x, y, z))
    VIEW_POINTS["glow"] = GLOW_C
    for p in cinfo["lower"]:
        VIEW_POINTS[f"lower_{int(p['bearing']):03d}_curl"] = p["curl_top"]
    for p in cinfo["upper"]:
        VIEW_POINTS[f"upper_{int(p['bearing']):03d}_curl"] = p["curl_top"]
    for i, h in enumerate(DATA["features"]["hangers"]):
        if "top" in h:
            VIEW_POINTS[f"hang_{i:02d}_{'bunch' if 'Banana' in h['asset'] else 'pod'}"] = Vector(h["look"])


DIAG = {}


def spawn_data(objs, crown_info):
    """From the spawn camera: share of the front petals' TOP faces facing the camera, glow visibility."""
    vis_obs = [o for o in objs if PARTS.get(o.name) not in ("figure", "plaza")]
    bvh, owner = bvh_of(vis_obs)
    res = {}
    for o in objs:
        if PARTS.get(o.name) != "crown_lower":
            continue
        me, mw = o.data, o.matrix_world
        topside = me.attributes["top"].data
        top_a = face_a = seen_a = 0.0
        any_a = pink_a = 0.0
        for p in me.polygons:
            c = U.lv(mw @ p.center)
            n = (U.lv(mw @ (p.center + p.normal)) - c).normalized()
            toward = (SPAWN - c).normalized()
            if n.dot(toward) > 0.05:                         # any face seen from the spawn, and how much of it is pink
                h2 = bvh.ray_cast(SPAWN, (c - SPAWN).normalized(), (c - SPAWN).length + 0.5)
                if h2[0] is not None and owner[h2[2]] == o.name:
                    any_a += p.area
                    pink_a += p.area if p.material_index == 1 else 0.0
            if topside[p.index].value:
                top_a += p.area
                rb = min(6, int(math.hypot(c.x - PIVOT.x, c.z - PIVOT.z) / 10))
                diag = DIAG.setdefault(o.name, {}).setdefault(rb, [0.0, 0.0, 0.0])
                diag[0] += p.area
                if n.dot(toward) > 0.05:
                    face_a += p.area
                    h = bvh.ray_cast(SPAWN, (c - SPAWN).normalized(), (c - SPAWN).length + 0.5)
                    if h[0] is not None and owner[h[2]] == o.name:
                        seen_a += p.area
                        diag[2] += p.area
                    else:
                        diag[1] += p.area
        res[o.name] = dict(top_faces_facing_spawn=round(face_a / top_a, 3), top_faces_seen_from_spawn=round(seen_a / top_a, 3),
                           area_seen_from_spawn=round(any_a / sum(q.area for q in me.polygons), 3),
                           pink_share_of_seen=round(pink_a / any_a, 3) if any_a else None)
    n = seen = 0
    for k in range(200):   # points on the glow's hemisphere toward the spawn
        a, z = random.Random(k).uniform(0, 2 * math.pi), random.Random(k + 999).uniform(0.0, 1.0)
        rr = math.sqrt(1 - z * z)
        toward = (SPAWN - GLOW_C).normalized()
        side = toward.cross(UP).normalized()
        up2 = side.cross(toward).normalized()
        q = GLOW_C + (toward * z + side * rr * math.cos(a) + up2 * rr * math.sin(a)) * GLOW_R
        h = bvh.ray_cast(SPAWN, (q - SPAWN).normalized(), (q - SPAWN).length + 0.5)
        n += 1
        seen += h[0] is not None and owner[h[2]] == "Crown_Glow"
    res["glow_visible_from_spawn"] = round(seen / n, 3)
    # spawn camera framing: is the whole crown inside the 70 deg frame (3:2)?
    f = (Vector((0, 30, 0)) - SPAWN).normalized()
    r = f.cross(UP).normalized()
    u = r.cross(f)
    tv, th = math.tan(math.radians(35)), math.tan(math.radians(35)) * 1.5
    worst = 0.0
    for o in objs:
        if PARTS.get(o.name) not in ("crown_lower", "crown_upper"):
            continue
        for q in lobby_verts(o)[::7]:
            d = q - SPAWN
            z = d.dot(f)
            worst = max(worst, abs(d.dot(u) / z) / tv, abs(d.dot(r) / z) / th)
    res["crown_frame_fill_spawn"] = round(worst, 3)   # <= 1: inside the frame
    # horizontal spread in the spawn image: crown vs everything below it (roots, hoops, buttresses, stair, deck)
    def spread(kinds):
        a = [d.dot(r) / d.dot(f) for o in objs if PARTS.get(o.name) in kinds for q in lobby_verts(o)[::5] for d in [q - SPAWN]]
        return round(math.degrees(math.atan(min(a))), 1), round(math.degrees(math.atan(max(a))), 1)
    res["spread_deg_crown"] = spread(("crown_lower",))
    res["spread_deg_roots"] = spread(("root", "hoop", "secondary", "buttress", "boulder"))
    # hangers seen from the spawn (in frame, ray hits the hanger first near its glass / bunch)
    seen_b = seen_p = 0
    for h in DATA["features"]["hangers"]:
        if "look" not in h:
            continue
        q = Vector(h["look"])
        d = q - SPAWN
        z = d.dot(f)
        inframe = z > 0 and abs(d.dot(u) / z) < tv and abs(d.dot(r) / z) < th
        hit = bvh.ray_cast(SPAWN, d.normalized(), d.length + 2.0)
        ok = inframe and hit[0] is not None and owner[hit[2]] in ("Bunches", "Pods") and             (hit[0] - q).length < (4.8 if "Banana" in h["asset"] else 2.5)
        h["seen_from_spawn"] = bool(ok)
        h["spawn_first_hit"] = owner[hit[2]] if hit[0] is not None else None
        h["in_frame"] = bool(inframe)
        if ok and "Banana" in h["asset"]:
            seen_b += 1
        elif ok:
            seen_p += 1
    res["bunches_seen_from_spawn"], res["pods_seen_from_spawn"] = seen_b, seen_p
    print("[spawn]", json.dumps(res, indent=1))
    DATA["spawn"] = res
    DATA["crown"] = dict(lower=[dict(bearing=p["bearing"], span_r=round(p["span_r"], 1), curl_top_y=round(p["curl_top"].y, 1),
                                     tip=[round(v, 1) for v in p["tip"]]) for p in crown_info["lower"]],
                         upper=[dict(bearing=p["bearing"], span_r=round(p["span_r"], 1), curl_top_y=round(p["curl_top"].y, 1))
                                for p in crown_info["upper"]],
                         glow=dict(centre=list(GLOW_C), r=GLOW_R), pivot=list(PIVOT))


# ---------------------------------------------------------------- main
PARTS_BM = {}


def main():
    C.reset()
    for coll in (bpy.data.objects, bpy.data.meshes, bpy.data.materials):
        for it in list(coll):
            coll.remove(it)
    kd, pts = RH.walk_tree()
    smps = great_roots()
    objs = []
    for nm, (bm, band) in PARTS_BM.items():
        clamp_all(bm, band, kd, pts)
        objs.append(make_obj("GreatRoot_" + nm, bm, ["bark"], "root"))
    for R in S.ROOTS:
        if not R.get("stair"):
            objs.append(worn_strip(R))
    bm = bmesh.new()                       # NE tail floor: the flat crest carried to the trunk over the open SE sector
    for b in COLL["boxes"]:
        if b["name"].startswith("RootNE_GapFloor"):
            cf = b["cframe"]
            Rm = Matrix(((cf[3], cf[4], cf[5]), (cf[6], cf[7], cf[8]), (cf[9], cf[10], cf[11])))
            res = bmesh.ops.create_cube(bm, size=1.0)
            for v in res["verts"]:
                q = Vector((v.co.x * 6.8, v.co.z * 2.5, v.co.y * (b["size"][2] + 0.6)))
                v.co = U.bl(Vector(cf[:3]) + Rm @ q - Vector((0, 0.01, 0)))
    objs.append(make_obj("GreatRoot_NE_TailFloor", bm, ["bark"], "root", smooth=False))
    hoop_obs = hoops_and_secondaries(smps, kd, pts)
    objs += hoop_obs
    objs += foot_ring(objs, hoop_obs, kd, pts)
    groups = accepted()
    for g in groups.values():
        objs += g
    objs.append(deck_brackets(smps))
    objs += buttresses(smps)
    objs.append(trunk())
    cobs, cinfo = crown()
    objs += cobs
    objs += ring_limb()
    crown_clearance(cobs)
    OBJS_ALL[:] = objs
    crown_measure(cobs, cinfo)
    bvh_c, _ = bvh_of(cobs[:-1])
    bvh_r, _ = bvh_of([o for o in objs if PARTS.get(o.name) in ("root", "hoop", "secondary", "buttress")])
    bvh_s, _ = bvh_of([o for o in objs if PARTS.get(o.name) not in ("figure", "plaza")])
    objs += hangers(bvh_c, bvh_r, bvh_s, kd, pts)
    # toe-step objects are inside the root meshes; tag the toe region for the E-W exemption via in_toe_box
    DATA["plan_debug"] = dict(
        walk={R["name"]: [[round(p.x, 1), round(p.z, 1)] for p, _, _ in S.walk_line(R, 60)[0]] for R in S.ROOTS},
        hoops={r["name"]: [[p[0], p[2], p[1]] for p in r["centre_line"]] for r in RH.HOOP_FOOT},
        rects=[list(r) for r in RH.KEEP_RECT], lines=[[[[round(a, 1), round(b, 1)] for a, b in l], w, n] for l, w, n in RH.KEEP_LINE],
        nodes=[[x, z, n] for (x, z), n in RH.KEEP_NODE],
        toes=[[list(RH.toe_frame(t)[0]), list(RH.toe_frame(t)[1]), list(RH.toe_frame(t)[2]), t["w"], t["l"]] for t in RH.TOE_STEPS],
        sec=[[round(v, 1) for v in b["centre"]] + [b["name"]] for b in COLL["boxes"] if b["name"].startswith("Secondary")],
        stair=[[round(b["centre"][0], 1), round(b["centre"][2], 1)] for b in COLL["boxes"] if b["group"] == "stair"],
        boulders=[[round(v, 1) for v in o.location] for o in []])
    checks(objs)
    deck_up(objs)
    view_points(cinfo)
    spawn_data(objs, cinfo)
    if os.environ.get("BO_TUNE"):
        print("[hang]", [(h["asset"][-5:], h["hang_from"], h.get("look"), h.get("in_frame"), h.get("spawn_first_hit"))
                         for h in DATA["features"]["hangers"] if not h.get("seen_from_spawn")])
        print("[near]", json.dumps(DATA["crown_near"]))
        print("[spawncam]", json.dumps({k: DATA["crown_outline"]["spawn"][k] for k in ("frame", "plumes", "roots_width", "moustache")}))
        print("[tune]", json.dumps(dict(spawn=DATA["spawn"], clear=DATA["crown_clearance"], span=DATA["crown_span"])))
        return
    view_data(objs)
    bm = bmesh.new()
    bmesh.ops.create_circle(bm, cap_ends=True, segments=96, radius=C.s(80))
    for v in bm.verts:
        v.co.z = -0.02
    plaza = make_obj("Plaza", bm, ["plaza"], "plaza", smooth=False)
    fig = figure((0, 0, 0))
    cam = stage()
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, "blockout_data.json"), "w") as fh:
        json.dump(DATA, fh, indent=1, default=lambda v: [round(x, 2) for x in v] if hasattr(v, "__len__") else str(v))
    render_all(objs, fig, plaza, cam)
    write_dress()


main()
