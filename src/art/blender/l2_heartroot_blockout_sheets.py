"""Contact sheets + count table for the Heartroot massing blockout (run with plain Python + Pillow AFTER
l2_heartroot_blockout.py):  python src/art/blender/l2_heartroot_blockout_sheets.py
Reads docs/art-revamp2/shots/blender/blockout/blockout_data.json (model data) and the bo_*.png renders; writes
bo_sheet_elevations.png, bo_sheet_plan.png, bo_compare_spawn.png, bo_compare_front.png and count_table.md."""
import os, json, shutil
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
OUT = os.path.join(ROOT, "docs", "art-revamp2", "shots", "blender", "blockout")
REFS = os.path.join(ROOT, "docs", "art-revamp2", "refs")
PREV = os.path.join(ROOT, "assets", "preview", "lobby2")
D = json.load(open(os.path.join(OUT, "blockout_data.json")))
ORTHO_W, ELEV_CY = 190.0, 36.0          # studs across every ortho view; elevation camera centre height (Y)
try:
    FONT = ImageFont.truetype("arial.ttf", 34)
except OSError:
    FONT = ImageFont.load_default()


def img(n):
    return Image.open(os.path.join(OUT, n)).convert("RGB")


def label(im, text, xy=(16, 12)):
    g = ImageDraw.Draw(im)
    w = g.textlength(text, font=FONT)
    g.rectangle([xy[0] - 8, xy[1] - 6, xy[0] + w + 8, xy[1] + 42], fill=(45, 38, 52))
    g.text(xy, text, fill="white", font=FONT)


def hstack(ims, gap=12, bg=(228, 222, 215)):
    h = max(i.size[1] for i in ims)
    out = Image.new("RGB", (sum(i.size[0] for i in ims) + gap * (len(ims) - 1), h), bg)
    x = 0
    for i in ims:
        out.paste(i, (x, 0))
        x += i.size[0] + gap
    return out


def save(im, name):
    im.save(os.path.join(OUT, name))
    shutil.copy(os.path.join(OUT, name), os.path.join(PREV, "heartroot_" + name))
    print("[sheet]", name, im.size)


# ---------------------------------------------------------------- sheets
def sheets():
    names = [("front", "FRONT (from south)"), ("right", "RIGHT (from east)"), ("back", "BACK (from north)"), ("left", "LEFT (from west)")]
    ims = [img(f"bo_{n}.png") for n, _ in names]
    W, H = ims[0].size
    px = W / ORTHO_W
    ground = H / 2 + ELEV_CY * px                     # row of plaza Y 0 (same in every elevation: same scale/centre)
    top, bot = int(H / 2 - (96 - ELEV_CY) * px), int(ground + 6 * px)
    crops = []
    for im, (_, t) in zip(ims, names):
        c = im.crop((0, top, W, bot))
        label(c, t)
        crops.append(c)
    sh = hstack(crops, gap=0)
    g = ImageDraw.Draw(sh)
    gy = int(ground - top)
    g.line([(0, gy), (sh.size[0], gy)], fill=(70, 60, 80), width=max(2, int(px * 0.25)))
    g.text((12, gy + 8), "plaza Y 0  |  every view orthographic, same scale (%.1f px/stud), 5-stud figure" % px,
           fill=(70, 60, 80), font=FONT)
    save(sh, "bo_sheet_elevations.png")
    a, b = img("bo_top.png"), img("bo_bottom.png")
    label(a, "TOP (north up)")
    label(b, "BOTTOM (from below, north up: east is on the LEFT)")
    save(hstack([a, b]), "bo_sheet_plan.png")
    sp = img("bo_cam_spawn.png")
    k1 = Image.open(os.path.join(REFS, "key", "K1_hero_spawn_r2.png")).convert("RGB")
    kw, kh = k1.size
    k1c = k1.crop((int(kw * 0.2), 0, int(kw * 0.73), int(kh * 0.68)))
    k1c = k1c.resize((int(k1c.size[0] * sp.size[1] / k1c.size[1]), sp.size[1]))
    label(sp, "blockout: spawn camera (0, 9, 106) -> (0, 30, 0), 70 deg")
    label(k1c, "K1_hero_spawn_r2 (tree crop)")
    save(hstack([sp, k1c]), "bo_compare_spawn.png")
    fr = img("bo_front.png").crop((0, top, W, bot))
    s2 = Image.open(os.path.join(REFS, "kit", "S02_heartroot_turnaround_r1b.png")).convert("RGB")
    sw, shh = s2.size
    s2c = s2.crop((int(sw * 0.215), int(shh * 0.02), int(sw * 0.78), int(shh * 0.35)))
    s2c = s2c.resize((int(s2c.size[0] * fr.size[1] / s2c.size[1]), fr.size[1]))
    label(fr, "blockout FRONT (ortho)")
    label(s2c, "S02_r1b front")
    save(hstack([fr, s2c]), "bo_compare_front.png")
    gt = img("bo_cam_gate.png")
    s2b = s2.crop((int(sw * 0.19), int(shh * 0.66), int(sw * 0.83), int(shh * 0.995)))
    s2b = s2b.resize((int(s2b.size[0] * gt.size[1] / s2b.size[1]), gt.size[1]))
    label(gt, "blockout: gate camera (-10, 7, -60) -> (0, 30, 0), 70 deg")
    label(s2b, "S02_r1b back")
    save(hstack([gt, s2b]), "bo_compare_gate.png")


# ---------------------------------------------------------------- count table
VIEWS = ["front", "back", "right", "left", "top", "bottom"]
SIDE = {"front": "from S", "back": "from N", "right": "from E", "left": "from W", "top": "N up", "bottom": "N up, E left"}


def where(lat):
    a = abs(lat)
    s = "L" if lat < 0 else "R"
    return "centre" if a < 8 else (f"{s} {a:.0f}" if a < 25 else f"far {s} {a:.0f}")


def pt(v, key, show_h=False):
    p = D["views"][v]["points"][key]
    pos = where(p["lat"]) + (f", h {p['h']:.0f}" if show_h else "")
    return pos if p["seen"] else f"hidden ({pos}; behind {short(p['first'])})"


def short(n):
    if not n:
        return "-"
    return (n.replace("L2_HR_", "").replace("Crown_Lower_", "petal ").replace("Crown_Upper_", "upper ")
            .replace("GreatRoot_", "root ").replace("__", " "))


def ob(v, name):
    o = D["views"][v]["objects"].get(name, {"vis": 0})
    if not o.get("vis"):
        return "hidden"
    return f"{o['vis'] * 100:.0f}% seen, spans {where(o['lat'][0])} .. {where(o['lat'][1])}"


def obs_prefix(v, prefix):
    return {k: o for k, o in D["views"][v]["objects"].items() if k.startswith(prefix)}


def crown_profile():
    """bo_crown_profile.png: the five lower petals' (and the upper tier's) centre-line top profiles (r, Y) over the
    spec points of the asset card's explicit table."""
    W, H, M = 1800, 1000, 90
    im = Image.new("RGB", (W, H), (244, 240, 234))
    g = ImageDraw.Draw(im)
    X = lambda r: M + (W - 2 * M) * r / 80.0
    Y = lambda y: H - M - (H - 2 * M) * (y - 40.0) / 40.0
    for r in range(0, 81, 10):
        g.line([(X(r), Y(40)), (X(r), Y(80))], fill=(220, 214, 206))
        g.text((X(r) - 8, Y(40) + 8), f"r {r}", fill=(90, 80, 90), font=FONT)
    for y in range(40, 81, 5):
        g.line([(X(0), Y(y)), (X(80), Y(y))], fill=(220, 214, 206))
        g.text((10, Y(y) - 16), f"Y {y}", fill=(90, 80, 90), font=FONT)
    cols = {"Lower_270": (214, 90, 110), "Lower_090": (240, 150, 60), "Lower_330": (70, 120, 200), "Lower_030": (60, 170, 160),
            "Lower_150": (120, 70, 160), "Lower_210": (170, 110, 200), "Upper_000": (150, 150, 150), "Upper_090": (150, 150, 150),
            "Upper_270": (150, 150, 150)}
    ly = 20
    for k, v in D["crown_profiles"].items():
        c = cols[k.replace("Crown_", "")]
        g.line([(X(a), Y(b)) for a, b in v["curve"]], fill=c, width=5)
        for r, y in v.get("spec", []):
            g.ellipse([X(r) - 10, Y(y) - 10, X(r) + 10, Y(y) + 10], outline=c, width=4)
        g.text((W - 520, ly), f"{k.replace('Crown_', '')}", fill=c, font=FONT)
        ly += 40
    g.text((M, 20), "Crown v2: centre-line TOP profiles (r from the trunk axis, Y) as built", fill=(45, 38, 52), font=FONT)
    save(im, "bo_crown_profile.png")


def count_table():
    L = []
    w = L.append
    c = D["checks"]
    w("# Heartroot massing blockout: count table (model data, per orthographic view)\n")
    w("Generated by `src/art/blender/l2_heartroot_blockout_sheets.py` from `blockout_data.json`, which "
      "`l2_heartroot_blockout.py` writes from the model itself (ray casts against the built meshes from each view "
      "direction), not by eye. A painted view must show exactly what its column says.\n")
    w("Conventions: orthographic views, all at the same scale (190 studs across). Positions are image-relative: "
      "L / R = left / right of the tree centre in that image, in studs (centre = within 8). `h` = height in the image "
      "(studs above the plaza for elevations). 'hidden (... behind X)' = the feature is there but X covers it in that "
      "view. Front = from the south (spawn side); right = from the east; back = from the north; left = from the west; "
      "top = north up; bottom = seen from below, north up, so east is on the image LEFT.\n")
    w("| Feature | Front (S) | Back (N) | Right (E) | Left (W) | Top | Bottom |")
    w("|---|---|---|---|---|---|---|")
    row = lambda name, fn: w(f"| {name} | " + " | ".join(fn(v) for v in VIEWS) + " |")
    roots = D["features"]["roots"]
    for R in ("SE", "SW", "NW", "NE"):
        r = roots[R]
        label_ = {"SE": "East root (SE crest)", "SW": "South-west root (stair)", "NW": "West root (NW crest)",
                  "NE": "North root (NE crest)"}[R]
        row(f"**{label_}**: foot brg {r['foot_bearing']:.0f} r {r['foot_r']:.0f}, {r['toes']} curled toes"
            + (" + 2.3 toe step" if R != "SW" else ""), lambda v, R=R: ob(v, "GreatRoot_" + R))
        row(f"&nbsp;&nbsp;foot (brg {r['foot_bearing']:.0f})", lambda v, R=R: pt(v, f"foot_{R}"))
        row(f"&nbsp;&nbsp;deck arrival (brg {r['arrival_bearing']:.0f})", lambda v, R=R: pt(v, f"arrival_{R}"))
    row("Worn crest paths (3: SE, NW, NE; the SW root carries the stair)",
        lambda v: ", ".join(f"{k[-2:]} {o['vis'] * 100:.0f}%" for k, o in obs_prefix(v, "WornPath_").items() if o.get("vis")) or "none")

    def hoops(v):
        hs = {k: o for k, o in D["views"][v]["objects"].items() if k.startswith(("Hoop", "Drape")) and o.get("vis", 0) >= 0.2}
        return f"{len(hs)}: " + ", ".join(f"{k} ({where((o['lat'][0] + o['lat'][1]) / 2)})" for k, o in sorted(hs.items()))
    row("Secondary hoops / drapes seen (>= 20 % visible)", hoops)
    row("Collision secondary legs (6, one object)", lambda v: ob(v, "SecondaryRoots"))

    def butt(v):
        hs = {k: o for k, o in D["views"][v]["objects"].items() if k.startswith(("Buttress", "Shoulder")) and o.get("vis", 0) >= 0.2}
        return f"{len(hs)}: " + ", ".join(f"{k.split('_', 1)[1]} ({where((o['lat'][0] + o['lat'][1]) / 2)})" for k, o in sorted(hs.items()))
    row("Buttress roots + shoulders seen (>= 20 % visible; 5 buttresses, 3 shoulders)", butt)

    def openings(v):
        o = D["views"][v]["openings_at_y4"]
        if v in ("top", "bottom"):
            return "n/a"
        return f"{len(o)}: " + ", ".join(f"{where(a)}..{where(b)}" for a, b in o) if o else "0"
    row("Near-side openings at Y 4 (light through the near half of the ring, >= 5 wide)", openings)
    stair_obs = lambda v: ", ".join(f"{o['vis'] * 100:.0f}% {where(o['lat'][0])}..{where(o['lat'][1])}"
                                    for k, o in obs_prefix(v, "L2_HR_Stair__StoneFace").items() if o.get("vis")) or "hidden"
    row("Stair (two flights, cream treads)", stair_obs)
    row("&nbsp;&nbsp;stair foot", lambda v: pt(v, "stair_foot"))
    row("&nbsp;&nbsp;landing (brg ~280)", lambda v: pt(v, "stair_landing"))
    row("Hut (brg 40, on the deck)", lambda v: pt(v, "hut"))
    row("Deck ring", lambda v: ", ".join(f"{o['vis'] * 100:.0f}%" for k, o in obs_prefix(v, "L2_HR_Deck__Planks").items()) or "hidden")
    row("Deck open sector (brg 90-180, SE)", lambda v: pt(v, "deck_open_SE"))
    row("Pools (4: E1, W1 upper; E2, W2 lower)",
        lambda v: f"{sum(D['views'][v]['points'][p]['seen'] for p in ('pool_E1', 'pool_W1', 'pool_E2', 'pool_W2'))} of 4 seen")
    for b in [f"{int(p['bearing']):03d}" for p in D["crown"]["lower"]]:
        role = {"090": "east page", "270": "west page", "030": "back NE", "330": "back NW", "150": "collar SE",
                "210": "collar SW"}.get(b, "")
        row(f"Crown lower petal {b} ({role}, curl)", lambda v, b=b: pt(v, f"lower_{b}_curl", show_h=v not in ("top", "bottom")))

    def gap(v):
        g = D["views"][v]["points"]["glow"]
        return {"front": "V between the pages 270 (L) and 90 (R), collars below, glow in it" if g["seen"] else "closed",
                "top": "gaps due south and due north", "bottom": "gaps due south and due north",
                "back": "V between the pages, low back petals below" + (", glow in it" if g["seen"] else ""),
                "right": "pages edge-on", "left": "pages edge-on"}[v]
    row("South / north gaps of the lower tier", gap)
    for b in ("000", "090", "270"):
        row(f"Upper tier petal {b} (curl)", lambda v, b=b: pt(v, f"upper_{b}_curl", show_h=v not in ("top", "bottom")))
    row(f"Glow (round, r {D['crown']['glow']['r']}, Y {D['crown']['glow']['centre'][1]:.0f})", lambda v: pt(v, "glow", show_h=v not in ("top", "bottom")))
    hang = [k for k in D["views"]["front"]["points"] if k.startswith("hang_")]
    row(f"Banana bunches ({sum(1 for k in hang if k.endswith('bunch'))})",
        lambda v: f"{sum(D['views'][v]['points'][k]['seen'] for k in hang if k.endswith('bunch'))} seen")
    row(f"Pods ({sum(1 for k in hang if not k.endswith('bunch'))} hanging pods)",
        lambda v: f"{sum(D['views'][v]['points'][k]['seen'] for k in hang if not k.endswith('bunch'))} seen")

    w("\n## Geometry test (turnaround-check.md step 2)\n")
    feet_seen = {v: [R for R in ("SE", "SW", "NW", "NE") if D["views"][v]["points"][f"foot_{R}"]["seen"]] for v in VIEWS}
    w(f"- Feet: 4 great-root feet in plan (bearings 24 / 80 / 215 / 270), never 8. Feet visible per elevation: "
      + "; ".join(f"{v} {', '.join(feet_seen[v]) or 'none'}" for v in VIEWS[:4]) + ". A foot hidden in one elevation "
      "is behind a hoop, boulder or the cascade in that view (see the table).")
    w("- Asymmetry: the four roots spiral clockwise from foot to deck, so no elevation is mirror-symmetric; the "
      "stair is on the left in the front view and on the right in the back view.")
    w("- Crown (v2): 6 lower petals 60 deg apart (pages 90 / 270 across the spawn view, back 30 / 330, collars 150 / 210), "
      "gaps due south and due north, so the front and the back both show a V; 3 upper petals (0, 90, 270).")
    w(f"- Hut at bearing 40: front {pt('front', 'hut')}; back {pt('back', 'hut')}; right {pt('right', 'hut')}; "
      f"left {pt('left', 'hut')}.")
    w("\n## Self-check numbers (asserted in the build script)\n")
    w(f"- Crests vs heartroot-collision.json, max top deviation (crest surface under each walk box's centre line, "
      f"middle half of each box): **{c['crest_max_top_deviation']}** ({c['crest_worst'][0]}); at the box ends "
      f"(+-80 % of the half-length, where adjacent collision boxes meet): {c['crest_dev_incl_box_ends']} "
      f"({c['crest_ends_worst'][0]}); bark alone over the full 7-wide box: {c['crest_dev_bark_only_7wide']} "
      f"(the round root flank drops below the box corner, {c['crest_bark_worst'][0]}).")
    w(f"- Hall |x| <= 7: min headroom **{c['hall_min_headroom'][0]}** (needs 13).")
    w(f"- East-west way: min headroom **{c['ew_min_headroom'][0]}** (needs 10).")
    w(f"- Nothing above the stair / slab / deck walking surfaces (within 5.5, rails and accepted meshes exempt): "
      f"max **{c['walk_surface_intrusion'][0]}** (limit 0.15).")
    w(f"- Trunk radius Y 24-32: **{c['trunk_max_r_Y24_32']}** (limit 8.2).")
    kh = c["keepout_hits"]
    w(f"- Hoops / boulders / clumps in a route keep-out: **{sum(v for k, v in kh.items() if not k.startswith('SecondaryRoots'))}**. "
      "The accepted collision secondary legs (Secondary_N_Leg, unchanged) touch keep-out buffers as before: "
      + ", ".join(f"{k} {v} vertices" for k, v in kh.items() if k.startswith("SecondaryRoots")) + ".")
    s = D["spawn"]
    w(f"- From the spawn: pages' cream top seen {s['Crown_Lower_270']['top_faces_seen_from_spawn'] * 100:.0f} % "
      f"(west 270) / {s['Crown_Lower_090']['top_faces_seen_from_spawn'] * 100:.0f} % (east 90); glow visible "
      f"{s['glow_visible_from_spawn'] * 100:.0f} %; bunches seen {s['bunches_seen_from_spawn']}, pods seen "
      f"{s['pods_seen_from_spawn']}; crown inside the frame (fill {s['crown_frame_fill_spawn']}); horizontal spread in the "
      f"spawn image: crown {s['spread_deg_crown']} deg vs roots {s['spread_deg_roots']} deg.")
    sp = D["crown_span"]
    w(f"- Crown span: east-west {sp['east_west']}, north-south {sp['north_south']} (max radius from the pivot "
      f"{sp['max_radius']}). Clearance from each petal underside to the things under / near the crown (needs >= 6):")
    for k, (g, by, d3) in D["crown_clearance"].items():
        w(f"  - {k}: " + (f"vertical **{g}** (petal {by.replace('Crown_Lower_', '').replace('Crown_Upper_', 'upper ')})"
                         if g is not None else "nothing of the crown above it") + f"; nearest crown surface {d3}")
    w("\n## Crown (v2) profiles, measured on the mesh's top-surface centre-line vertices (studs above the plaza)\n")
    w("| Petal | Y at r 6 | r 20 | r 40 | r 55 | hump (r, Y) | tip (r, Y) | curl apex Y |")
    w("|---|---|---|---|---|---|---|---|")
    for k, v in D["crown_heights"].items():
        at = v["at"]
        w(f"| {k.replace('Crown_', '')} | " + " | ".join(str(at[r] if at[r] is not None else "-") for r in ("6", "20", "40", "55"))
          + f" | {v['hump']} | {v['tip']} | {v['curl_apex']} |")
    w("\n## Crown outlines through the acceptance cameras (9 columns across the crown, left to right)\n")
    w("Image elevation (deg from the view axis, + up) of the first crown surface met scanning down from the frame top. "
      "'lower' = lower tier + glow (the moustache test); 'all' adds the upper tier. Frame fill: 1.0 = frame edge "
      "(<= 0.95 = 5 % margin). Blade: share of a petal's in-frame area seen edge-on (> 0.5 reads as a blade).\n")
    sp0 = D["crown_outline"]["spawn"]
    w(f"- **Spawn frame-width fill**: crown {sp0['frame']['width']} (target 0.78-0.85) vs roots {sp0['roots_width']}; "
      f"top margin {round(1 - sp0['frame']['top'], 3)}, side margin {round(1 - sp0['frame']['side'], 3)}.")
    w("- **Back plumes' curls from the spawn** (image elevation vs the pages' outline in the same column): "
      + "; ".join(f"{k}: curl {v['curl_el']} vs pages {v['pages_el_same_column']} -> {'above' if v['above'] else 'below'}, "
                  f"{'seen' if v['seen'] else 'hidden by ' + str(v['first_hit'])}" for k, v in sp0["plumes"].items()))
    w("- **Plan reach** (max r from the pivot): " + ", ".join(f"{k} {v}" for k, v in D["plan_reach"].items()))
    du = D["deck_up"]
    w(f"- **Deck-up camera** ((-8, 31, 12) -> (10, 60, 40)) share of the view: pink underside {du['pink']}, cream {du['cream']}, "
      f"other {du['other']} ({du['other_by_part']}), sky {du['sky']}; upper half: {du['upper_half']}; "
      f"edge-on shares (> 0.5 = blade): {du['edge_on']}")
    for cam, d in D["crown_outline"].items():
        w(f"- **{cam}**: lower " + " | ".join(f"{c[1]} ({c[2]})" for c in d["lower"]))
        w(f"  - all: " + " | ".join(f"{c[1]}" for c in d["all"]) + f"; frame {d['frame']}")
        if "moustache" in d:
            w(f"  - moustache pattern: **{'PASS' if d['moustache']['ok'] else 'FAIL'}** "
              + ", ".join(f"{k}: {'yes' if v else 'no'}" for k, v in d["moustache"].items() if k != "ok"))
        bl = {k: v for k, v in d["blade"].items() if v is not None and v > 0.4}
        w(f"  - edge-on shares > 0.4: {bl or 'none'}" + (f"; out of frame: {d['frame_by']}" if d.get("frame_by") else ""))
    f = D["features"]
    w(f"- Foot ring: {f['foot_ring']['boulders']} boulders, {f['foot_ring']['clumps']} leaf / blossom clumps; "
      f"{f['deck_brackets']} deck brackets onto the roots.")
    dropped = [h for h in f["hangers"] if h.get("dropped")]
    hs = f["hangers"]
    w(f"- Hangers ({len(hs)}, written to heartroot-dress.json): front set chosen so the spawn camera sees them, back set "
      f"for the other views. " + "; ".join(f"{h['asset'].replace('L2_HR_', '').replace('L2_', '')} {h['hang_from']} "
                                           f"top {h['top']}{' (seen from spawn)' if h.get('seen_from_spawn') else ''}" for h in hs) + ".")
    w("\n## Buttress roots (B1) - footprints for the builder\n")
    w("Non-walkable roots, steep, out of every route. 'Leg boxes' = where the underside is < 8 above the plaza: a player "
      "can walk into it, so box it (x, z, y ranges, lobby studs).\n")
    w("| Buttress | tube r (max) | leg boxes | touchable? |")
    w("|---|---|---|---|")
    for b in f["buttresses"]:
        boxes = "; ".join(f"x {x['x']} z {x['z']} y {x['y']}" for x in b["collision_boxes"]) or "none"
        w(f"| {b['name']} | {b['tube_radius']} | {boxes} | {b['touch']} |")
    w("\n## Hoop footprints (for the builder; underside < 8 = leg to box, otherwise clear span)\n")
    w("| Hoop | tube r | leg boxes (x, z, y ranges) | min underside over clear span |")
    w("|---|---|---|---|")
    for h in f["hoop_records"]:
        boxes = "; ".join(f"x {b['x']} z {b['z']} y {b['y']}" for b in h["collision_boxes"])
        w(f"| {h['name']} | {h['tube_radius']} | {boxes} | {h['min_underside_over_clear_span']} |")
    open(os.path.join(OUT, "count_table.md"), "w", encoding="utf-8").write("\n".join(L) + "\n")
    print("[count] count_table.md")


sheets()
crown_profile()
count_table()
