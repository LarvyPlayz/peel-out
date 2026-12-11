"""Derive the Heartroot collision FROM THE ART (l2_hra_strands walk lines, l2_hra_braid samples, the cascade numbers)
and self-check it against the exported meshes. Writes docs/art-revamp2/heartroot-collision.json. Run in Blender after
the asset scripts (it imports their GLBs to measure clearances); exports nothing.

Box convention (lobby-local studs, Roblox axes x east / y up / z south): size = (width X, height Y, length Z).
yaw = bearing (deg, 0 = north -z, 90 = east +x) the box's length axis climbs toward; pitch = nose-up angle (deg).
cframe = the exact Roblox CFrame components (x, y, z, R00..R22): CFrame.new(table.unpack(cframe)).
Walk boxes: the top face lies on the crest; everything else is non-walkable body."""
import os, sys, math, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
import common as C
import l2_hra_util as U
import l2_hra_strands as S
import l2_hra_braid as Bd
import importlib.util

OUT = os.path.join(C.ROOT, "docs", "art-revamp2", "heartroot-collision.json")
WALK_W, WALK_T, SEG = 7.0, 2.5, 4.0
BOXES = []


def cas():
    """Cascade numbers without running its C.run()."""
    src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "l2_hra_cascade.py"), encoding="utf-8").read()
    src = src[:src.index("M.run(" if "M.run(" in src else "C.run(")]
    ns = {"__file__": os.path.join(os.path.dirname(os.path.abspath(__file__)), "l2_hra_cascade.py")}
    exec(compile(src, "l2_hra_cascade.py", "exec"), ns)
    return ns


def frame(a, b):
    """Box frame from a top-centre chord a -> b (lobby)."""
    f = (b - a).normalized()
    h = Vector((f.x, 0, f.z))
    if h.length < 1e-6:
        h = Vector((0, 0, -1))
    h.normalize()
    right = Vector((-h.z, 0, h.x))                 # horizontal, perpendicular to the climb
    up = right.cross(f).normalized()
    if up.y < 0:
        up, right = -up, -right
    return f, up, right


def add_box(group, name, top_a, top_b, width, height, extra=None, overlap=0.0):
    """Box whose top-face centre line runs top_a -> top_b."""
    f, up, right = frame(top_a, top_b)
    L = (top_b - top_a).length + overlap
    c = (top_a + top_b) / 2 - up * (height / 2)
    back = -f
    R = (right.x, up.x, back.x, right.y, up.y, back.y, right.z, up.z, back.z)
    yaw = math.degrees(math.atan2(f.x, -f.z)) % 360
    pitch = math.degrees(math.asin(max(-1, min(1, f.y))))
    b = dict(group=group, name=name, shape="block", centre=[round(c.x, 3), round(c.y, 3), round(c.z, 3)],
             size=[round(width, 3), round(height, 3), round(L, 3)], yaw=round(yaw, 3), pitch=round(pitch, 3),
             cframe=[round(v, 5) for v in (c.x, c.y, c.z, *R)])
    if extra:
        b.update(extra)
    BOXES.append(b)
    return b


def add_aabb(group, name, x0, x1, y0, y1, z0, z1, extra=None):
    a = Vector(((x0 + x1) / 2, y1, z1))
    b_ = Vector(((x0 + x1) / 2, y1, z0))
    return add_box(group, name, a, b_, x1 - x0, y1 - y0, extra)


def chain(group, name, pts, width, height, seg=SEG):
    """Walk-box chain along a dense crest polyline [(Vector, s), ...]: boxes of ~seg studs, tops on the crest."""
    out = []
    s_end = pts[-1][1]
    n = max(1, int(math.ceil((s_end - pts[0][1]) / seg)))
    s0 = pts[0][1]
    marks = [s0 + (s_end - s0) * k / n for k in range(n + 1)]

    def at(s):
        for (p, sp), (q, sq) in zip(pts, pts[1:]):
            if sp <= s <= sq:
                t = (s - sp) / max(1e-9, sq - sp)
                return p.lerp(q, t)
        return pts[-1][0]
    for k in range(n):
        a, b = at(marks[k]), at(marks[k + 1])
        out.append(add_box(group, f"{name}_{k + 1:02d}", a, b, width, height, overlap=0.4))
    return out


def joint_step(boxes, half_w):
    """Largest vertical mismatch between consecutive walk-box tops at their shared joint, across the width."""
    worst = 0.0
    for A, B in zip(boxes, boxes[1:]):
        for side in (-half_w, 0.0, half_w):
            ys = []
            for X in (A, B):
                R = X["cframe"][3:]
                c = Vector(X["centre"])
                right = Vector((R[0], R[3], R[6]))
                up = Vector((R[1], R[4], R[7]))
                back = Vector((R[2], R[5], R[8]))
                top_c = c + up * X["size"][1] / 2
                # joint point: B's low end / A's high end ~ shared crest point
                ys.append((top_c, up, right, back))
            # evaluate both planes at A's high end, offset sideways
            ca, ua, ra, ba = ys[0]
            p = ca - ba * (A["size"][2] / 2 - 0.2) + ra * side
            cb, ub, rb, bb = ys[1]
            # height of plane B above p (along y)
            yb = cb.y - ((p.x - cb.x) * ub.x + (p.z - cb.z) * ub.z) / max(1e-6, ub.y)
            worst = max(worst, abs(yb - p.y))
    return worst


def roots():
    crests = []
    slopes = {}
    for R in S.ROOTS:
        nm = R["name"]
        walk, h, L = S.walk_line(R, 600)
        pts = [(p, s) for p, s, u in walk]
        if R.get("stair"):
            u0, ln = R["landing"]
            sa, sb = u0 * L, u0 * L + ln
            f1 = [(p, s) for p, s in pts if s <= sa + 1e-6]
            f2 = [(p, s) for p, s in pts if s >= sb - 1e-6]
            b1 = chain("stair", "Stair_Flight1", f1, S.STAIR_W, WALK_T)
            la, lb = [p for p, s in pts if abs(s - sa) < 0.15][0], [p for p, s in pts if abs(s - sb) < 0.15][0]
            bl_ = add_box("stair", "Stair_Landing", la, lb, S.STAIR_W + 2 * S.KERB_W, 3.0, overlap=1.0)
            b2 = chain("stair", "Stair_Flight2", f2, S.STAIR_W, WALK_T)
            walkb = b1 + [bl_] + b2
            # the root body under the stone
            pts_body = [(p - Vector((0, S.CHANNEL + 1.3, 0)), s) for p, s in pts]
        else:
            walkb = chain("walk", f"Root{nm}_Crest", pts, WALK_W, WALK_T)
            pts_body = pts
        if R.get("flat_tail"):
            tl = [(S.polar(R["A"], 19.0, S.DECK_Y), 0.0)]
            for p, t in S.tail_line(R, 60):
                if t <= 0.75:
                    tl.append((p, tl[-1][1] + (p - tl[-1][0]).length))
            walkb += chain("walk", f"Root{nm}_GapFloor", tl, WALK_W, WALK_T, seg=4.0)
        worst = max(abs(b["pitch"]) for b in walkb)
        runs, cur = [], []
        for b in walkb:                       # joints only inside continuous runs (flight / crest / gap floor)
            key = b["name"].rsplit("_", 1)[0]
            if cur and cur[-1]["name"].rsplit("_", 1)[0] != key:
                runs.append(cur)
                cur = []
            cur.append(b)
        runs.append(cur)
        step = max(joint_step(r, WALK_W / 2 - 0.5) for r in runs if len(r) > 1)
        slopes[nm] = (worst, step)
        # body: from 2.5 under the crest down to the underside, ~9-stud boxes, 85% of the root width
        smp = Bd.resample(Bd.root_samples(R, with_trunk=False), 1.0)
        crest_smp = [d for d in smp if d["crest"]]
        k0 = 0
        body = []
        while k0 < len(crest_smp) - 2:
            k1 = min(len(crest_smp) - 1, k0 + 9)
            seg = crest_smp[k0:k1 + 1]
            tops = [d["c"] + Vector((0, d["ht"] - WALK_T - (S.CHANNEL if R.get("stair") else 0.0), 0)) for d in seg]
            unders = [d["c"].y - d["hb"] * 0.9 for d in seg]
            a, b = tops[0], tops[-1]
            if a.y < 1.0 and b.y < 1.0:
                k0 = k1
                continue
            hgt = max(1.5, min(t.y - u for t, u in zip(tops, unders)))
            wid = 2 * min(d["a"] for d in seg) * 0.85
            body.append(add_box("body", f"Root{nm}_Body_{len(body) + 1:02d}", a, b, wid, hgt))
            k0 = k1
        start = walk[0][0]
        crests.append(dict(root=nm, walkable_from=[round(v, 2) for v in start],
                           start_note=("from the plaza (stair foot)" if R.get("stair") else
                                       f"knuckle top {R['h0']:.1f} above the plaza (hop up from the paving / toe curl)"),
                           lands=[round(v, 2) for v in S.polar(R["A"], S.DECK_R1, S.DECK_Y)],
                           lands_bearing=R["A"], lands_on=("deck outer edge" if not R.get("flat_tail") else
                                                         "deck east end (bearing 88-90); crest continues as a floor at "
                                                         "Y 26 across the deck's open SE sector to the trunk"),
                           length_studs=round(L, 1), max_pitch_deg=round(worst, 2), max_joint_step=round(step, 3),
                           boxes=[b["name"] for b in walkb]))
    return crests, slopes


def secondaries():
    spec = importlib.util.spec_from_file_location("rh", os.path.join(os.path.dirname(os.path.abspath(__file__)),
                                                                     "l2_hra_roothall.py"))
    src = open(spec.origin, encoding="utf-8").read()
    cut = "only = os.environ"
    src = src[:src.index(cut)] if cut in src else src[:src.index("C.run(")]
    ns = {"__file__": spec.origin}
    exec(compile(src, "l2_hra_roothall.py", "exec"), ns)
    smps = {R["name"]: Bd.resample(Bd.root_samples(R), S.step_v1) for R in S.ROOTS}
    for n, (host, frac, side, end, lift, r0) in enumerate(ns["SECONDARY"]):
        smp = smps[host]
        crest_n = sum(1 for d in smp if d["crest"])
        p, lat, t = Bd.side_point(smp, int(frac * crest_n), side, drop=0.45)
        end = Vector(end)
        out = Vector((end.x - p.x, 0, end.z - p.z)).normalized()
        pts = ns["bezier"](p - lat * 1.5, p + lat * 6.0 + out * 2.0 + Vector((0, min(lift, 2.5), 0)),
                           end - out * 1.5 + Vector((0, max(lift + 4.0, p.y - end.y + lift * 0.6), 0)), end, 14)
        leg = [q for q in pts if q.y < 9.0]
        if len(leg) >= 2:
            top = max(leg, key=lambda q: q.y)
            a = Vector((end.x, 0, end.z))
            add_box("body", f"Secondary_{n + 1}_Leg", Vector((top.x, top.y + r0, top.z)),
                    Vector((a.x, top.y + r0 - 0.01, a.z)) if (top - a).length > 1 else a + Vector((0, top.y + r0, 0.5)),
                    2 * r0 * 1.1, top.y + r0 + 1.0)


def trunk():
    c = S.axis(40.0)
    BOXES.append(dict(group="trunk", name="Trunk", shape="cylinder", centre=[round(c.x, 3), 40.0, 0.0],
                      size=[16.0, 32.0, 16.0], note="vertical cylinder r 8, Y 24..56 (axis leans 3 deg east: "
                                                     "top centre x +1.68); Roblox Cylinder: axis = local X, so "
                                                     "rotate 90 deg about Z"))
    BOXES.append(dict(group="trunk", name="VaultBoss", shape="cylinder", centre=[0.0, 20.3, 0.0], size=[14.8, 7.8, 14.8],
                      note="the hall ceiling boss under the deck, Y 16.4..24.2 (path clearance 13 kept)"))


def cascade(ns):
    for i, (z0, z1, xe, xw, top) in enumerate(ns["POOLS"]):
        for side in (1, -1):
            xo = xe if side > 0 else xw
            a, b = sorted((side * ns["X_IN"], side * xo))
            add_aabb("cascade", f"PoolFloor_{'EW'[side < 0]}{i + 1}", a, b, ns["floor_y"](i) - 2.0, ns["floor_y"](i), z0, z1,
                     dict(note=f"solid pool floor, water surface {ns['water_y'](i):.1f} is non-colliding"))
            ky = ns["kerb_y"](i)
            kw = ns["KERB_W"]
            add_aabb("cascade", f"Kerb_{'EW'[side < 0]}{i + 1}_In", min(side * ns["X_IN"], side * (ns["X_IN"] + kw)),
                     max(side * ns["X_IN"], side * (ns["X_IN"] + kw)), -1.0, ky, z0, z1)
            add_aabb("cascade", f"Kerb_{'EW'[side < 0]}{i + 1}_Out", min(side * xo, side * (xo - kw)),
                     max(side * xo, side * (xo - kw)), -1.0, ky, z0, z1)
            if i == 0:
                add_aabb("cascade", f"Kerb_{'EW'[side < 0]}1_N", a, b, -1.0, ky, z0, z0 + kw)
                add_aabb("cascade", f"Lip_{'EW'[side < 0]}1", a, b, -1.0, ns["water_y"](0), z1 - kw / 2, z1 + kw / 2)
            else:
                add_aabb("cascade", f"Kerb_{'EW'[side < 0]}2_S", a, b, -1.0, ky, z1 - kw, z1)
    for n, (side, x0, x1, pi, z0, z1) in enumerate(ns["SLABS"]):
        a, b = sorted((side * x0, side * x1))
        add_aabb("cascade", f"Slab_{n + 1}", a, b, ns["POOLS"][pi][4] - 2.0, ns["POOLS"][pi][4], z0, z1)
    for n, (side, x0, x1, z0, z1, top) in enumerate(ns["SPRINGS"]):
        a, b = sorted((side * x0, side * x1))
        add_aabb("cascade", f"SpoutHead_{'EW'[side < 0]}", a, b, -1.0, top - 0.4, z0 + 0.6, z1 - 0.4)
    # causeway: ramp up from the spawn side, flat, ramp down into the hall
    P = S.CAUSE
    for k, ((za, ya), (zb, yb)) in enumerate(zip(P, P[1:])):
        add_box("cascade", f"Causeway_{k + 1}", Vector((0, ya, za)), Vector((0, yb, zb)), 14.0, 2.0)


def import_meshes():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)
    verts = []
    for a in ("L2_HR_RootHall_A", "L2_HR_RootHall_B", "L2_HR_Trunk", "L2_HR_Stair", "L2_HR_Cascade"):
        path = os.path.join(C.EXPORT_DIR, a + ".glb")
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=path)
        for o in bpy.data.objects:
            if o not in before and o.type == "MESH" and not o.name.endswith("_Water"):
                mw = o.matrix_world
                verts += [U.lv(mw @ v.co) for v in o.data.vertices]
    return verts


def clearances(verts):
    """Min headroom over the floor along the N-S hall path (|x| <= 7, z -52..54) and the E-W way (bearing 70 in,
    under the NE root -> hall -> out under the NW root at bearing 340), from mesh vertices (roots / trunk only)."""
    from mathutils.kdtree import KDTree
    rootish = [v for v in verts if v.y > 0.2]
    kd = KDTree(len(rootish))
    for i, v in enumerate(rootish):
        kd.insert((v.x, 0, v.z), i)
    kd.balance()

    def headroom(x, z, rad):
        fl = S.floor_y(x, z)
        hs = [rootish[i].y - fl for (_, i, _) in kd.find_range((x, 0, z), rad)]
        hs = [h for h in hs if h > 0.05]
        return min(hs) if hs else 999.0
    ns_min, ns_at = 999.0, None
    for z in [z * 0.5 for z in range(-104, 61)]:
        if 14.0 < z < 56.0:
            continue  # the causeway / cascade dress below head height is checked as collision, not headroom
        for x in (-6.5, -3.5, 0.0, 3.5, 6.5):
            h = headroom(x, z, 0.8)
            if h < ns_min:
                ns_min, ns_at = h, (x, z)
    route = [S.polar(67, 50), S.polar(67, 19), Vector((0, 0, 0)), S.polar(340, 19), S.polar(340, 50)]
    ew_min, ew_at = 999.0, None
    for a, b in zip(route, route[1:]):
        n = int((b - a).length / 0.5)
        for k in range(n + 1):
            p = a.lerp(b, k / max(1, n))
            h = headroom(p.x, p.z, 2.5)
            if h < ew_min:
                ew_min, ew_at = h, (round(p.x, 1), round(p.z, 1))
    # collision boxes vs the hall path
    coll_hits = []
    for b in BOXES:
        if b["group"] in ("cascade",) or b["shape"] != "block":
            continue
        R = b["cframe"][3:]
        c = Vector(b["centre"])
        ax = [Vector((R[0], R[3], R[6])), Vector((R[1], R[4], R[7])), Vector((R[2], R[5], R[8]))]
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    q = c + ax[0] * sx * b["size"][0] / 2 + ax[1] * sy * b["size"][1] / 2 + ax[2] * sz * b["size"][2] / 2
                    if abs(q.x) < 7.0 and -52 < q.z < 54 and q.y < S.floor_y(q.x, q.z) + S.NS_CLEAR:
                        coll_hits.append(b["name"])
    return dict(ns_min=round(ns_min, 2), ns_at=ns_at, ew_min=round(ew_min, 2), ew_at=ew_at,
                collision_boxes_in_hall_path=sorted(set(coll_hits)))


def main():
    crests, slopes = roots()
    secondaries()
    trunk()
    cascade(cas())
    verts = import_meshes()
    clr = clearances(verts)
    tc = S.trunk_top_centre()
    data = dict(
        about=("Heartroot collision derived from the art (L2_HR_RootHall_A/_B, Trunk, Stair, Cascade), lobby-local "
               "studs, origin = tree centre on the plaza surface, Roblox axes x east / y up / z south. size = (X width, "
               "Y height, Z length); yaw = bearing the length axis climbs toward (0 north, 90 east); pitch = nose-up "
               "deg; cframe = CFrame.new(table.unpack(cframe)) components. group: walk = root crest walk boxes (top "
               "face ON the crest), stair = stair ramps + landing (top = tread noses), body = non-walkable root "
               "bodies, trunk, cascade. Generated by src/art/blender/l2_hra_collision.py; do not hand-edit."),
        deck=dict(note="L2_HR_Deck (other agent) top Y 26, r 8..19, open over bearings 90..180",
                  arrival_bearings={c["root"]: c["lands_bearing"] for c in crests}),
        peel_pivot=[round(tc.x, 3), round(tc.y, 3), round(tc.z, 3)],
        crests=crests,
        self_check=dict(
            max_crest_pitch_deg={k: round(v[0], 2) for k, v in slopes.items()},
            max_joint_step={k: round(v[1], 3) for k, v in slopes.items()},
            hall_path=f"|x| <= 7, z -52..54: min mesh headroom {clr['ns_min']} at {clr['ns_at']} (required 13; "
                      f"causeway/cascade strip z 14..56 checked as collision)",
            hall_path_collision_boxes_below_13=clr["collision_boxes_in_hall_path"],
            east_west_way=f"in at bearing 67 under the NE root, through the hall, out at bearing 340 under the NW "
                          f"root: min headroom {clr['ew_min']} at {clr['ew_at']} (required 10)"),
        boxes=BOXES)
    with open(OUT, "w") as f:
        json.dump(data, f, indent=1)
    print("[collision]", len(BOXES), "boxes ->", OUT)
    print("[collision] pitch", data["self_check"]["max_crest_pitch_deg"], "steps", data["self_check"]["max_joint_step"])
    print("[collision]", data["self_check"]["hall_path"])
    print("[collision] boxes in path:", clr["collision_boxes_in_hall_path"])
    print("[collision]", data["self_check"]["east_west_way"])
    for c in crests:
        print("  crest", c["root"], c["walkable_from"], "->", c["lands"], c["lands_bearing"], c["length_studs"])
    assert all(v[0] <= 28.0 for v in slopes.values()), "crest too steep"
    assert all(v[1] <= 0.3 for v in slopes.values()), "crest joint step > 0.3"


main()
