"""Coverage audit: every greybox piece of Lobby2 -> the art that covers it. Nothing ships as bare greybox.
python src/art/coverage_audit.py  -> rewrites the '## F — Coverage audit' section of docs/art-revamp2/assets.md
from docs/art-revamp2/lobby2-collision.json (re-run whenever the layout changes)."""
import collections, json, os, re

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
SRC = os.path.join(ROOT, "docs", "art-revamp2", "lobby2-collision.json")
DOC = os.path.join(ROOT, "docs", "art-revamp2", "assets.md")
MARK = "## F — Coverage audit"

# (pattern on the piece's dress slot / name, covering art, status). First match wins.
# OK = an accepted textured asset covers it. PENDING = asset exists, not yet accepted. PART = stays a collision
# part but carries a shared MaterialVariant + trim. NEW = nothing covers it: needs ref -> model -> textures.
RULES = [
    # expansion slots (2026-12-10): existing art first, then the true gaps
    (r"^Awning", "L2_Awning_A/B", "OK"),
    (r"^Cart$", "L2_Cart (resize so its top is 4.5)", "OK"),
    (r"^GrappleCrane", "L2_CraneArm", "OK"),
    (r"^HighIslet", "L2_IsletBody at 0.7–0.8× (plain grass top)", "OK"),
    (r"^DistrictGround", "L2_TerraceSector ×2 at 1.23× + L2_IsletBody at 2.1×", "OK"),
    (r"^GrappleRing|^Ring_Cascade", "ring: dark bronze with a cyan band, chunky chain (old GrappleRing mesh is brass)", "NEW"),
    (r"^Garden(Bowl|Terrace)|^LookoutPlanter|^Hedge|^Landmark_Sprout", "Sprout Garden set: bowl + terrace ground, hedge segment, planter, giant sprout", "NEW"),
    (r"^Workshop|^ShopHouse", "district buildings: long-eaved workshop (2 sizes), small shop house", "NEW"),
    (r"^Landmark_", "landmark masts: kite mast, lantern mast, sky mast", "NEW"),
    (r"^Hoop_Launch", "launch hoop with kite-tail marker", "NEW"),
    (r"^Hurdle|^SlideBeam|^Ledge", "lap obstacles and wall ledge", "NEW"),
    (r"^Promenade_", "promenade lane segment + retaining skirt", "NEW"),
    (r"^Boardwalk|^PierDeck|^WharfDock|^RestPlatform", "plank deck kit (straight deck module, platform, edge beam)", "NEW"),
    (r"^RopeBridge", "playable rope bridge 6 × 46 (L2_RopeBridgeFar is far scenery only)", "NEW"),
    (r"^Stair_Straight", "straight stair module (L2_StairArc fits the spawn ramp only)", "NEW"),
    (r"^Balustrade|^SpawnBalustrade", "straight balustrade module + walkable 3-wide coping (L2_Balustrade is the r 70 curve)", "NEW"),
    (r"^MarketStall", "flat-roofed stall you can run over (L2_MarketStall has an open canopy)", "NEW"),
    (r"^Trampoline", "trampoline in the lobby's language (the old Trampoline mesh is the previous kit)", "NEW"),
    (r"^MonkeyBar", "L2_MonkeyBarFrame / Rail exist; the rungs need a turned timber + bronze bar", "NEW"),
    (r"^Root(NW|NE|SE|SW)|^RootStair|^Secondary_|^Trunk|^VaultBoss|Toe", "L2_HR_RootHall_A/B, L2_HR_Trunk, L2_HR_Stair (Heartroot)", "PENDING"),
    (r"^Cascade", "L2_HR_Cascade (+ water)", "PENDING"),
    (r"^Deck", "L2_HR_Deck", "OK"),
    (r"^TreehouseHut", "L2_HR_Hut", "OK"),
    (r"^House_E1", "L2_House_A", "OK"), (r"^House_E2", "L2_House_B", "OK"), (r"^House_E3", "L2_House_C", "OK"),
    (r"^YardTower", "L2_YardTower", "OK"),
    (r"^GrandGate|^GateStep", "L2_GrandGate, L2_GateSteps, L2_GateLantern", "OK"),
    (r"^SmallGate", "L2_SmallGate", "OK"),
    (r"^GateTerrace", "L2_TerraceSector ×2", "OK"),
    (r"^Plaza$", "L2_PlazaSector_A/B ×6, L2_IslandSkirt ring, L2_IslandKeel", "OK"),
    (r"^SpawnStair", "L2_StairArc", "OK"),
    (r"^SpawnPad", "L2_SpawnPad", "OK"),
    (r"^Bridge_", "L2_BridgeSpan (16-long spans), L2_BridgePost", "OK"),
    (r"^Islet_", "L2_IsletBody", "OK"),
    (r"^FloatRock", "L2_FloatRock", "OK"),
    (r"^SlideChute", "L2_ChuteTrough, L2_ChuteTrestle, L2_ChuteEnd, L2_ChuteHead", "OK"),
    (r"^CrateStack|^KickCrate", "L2_Crate at 1.5× (collision crates are 4.5–5 studs, the mesh is 3)", "OK"),
    (r"^KickBlock", "kick block: Stucco MaterialVariant on the part + amber stripe; NO mesh over the kick faces. Base/cap trim piece missing", "NEW"),
    (r"^PortalSheet", "portal sheet: Neon + Skywater_Flow texture; swirl look not designed", "NEW"),
    (r"^SpawnTerrace", "spawn apron is now a 60×12 rectangle: L2_TerraceSector (half-disc) does not fit it", "NEW"),
    (r"Parapet|Screen", "covered by the house / tower balustrades and belfry arcade", "OK"),
    (r"MonkeyBar|BarRail|^Bar", "L2_MonkeyBarFrame, L2_MonkeyBarRail; the bars themselves are Kit parts (bronze) — need a turned timber/bronze bar mesh", "NEW"),
    (r"Grapple|Ring|Crane|Chain", "L2_CraneArm; ring = old GrappleRing mesh re-tinted: needs the bronze + cyan-band version", "NEW"),
    (r"Banana|^B\d+$", "GoldenBanana (existing, kept)", "OK"),
    (r"Sign", "L2_SignPost / L2_NoticeBoard", "OK"),
    (r"^C\d+$|Camera|Spawn_\d", "not visible (camera / spawn marker)", "OK"),
]


def classify(name):
    for pat, art, status in RULES:
        if re.search(pat, name):
            return art, status
    return "— nothing mapped —", "NEW"


d = json.load(open(SRC, encoding="utf-8"))
groups = collections.OrderedDict()
for p in d["parts"]:
    slot = p.get("dress") or p["name"]
    key = re.sub(r"_\d+$", "", slot)  # SpawnPad_3 -> SpawnPad; House_E1 keeps its number
    groups.setdefault(key, []).append(p)

rows, new = [], []
for key, ps in groups.items():
    art, status = classify(key)
    rows.append((status, key, len(ps), art))
    if status == "NEW":
        new.append(key)
order = {"NEW": 0, "PENDING": 1, "PART": 2, "OK": 3}
rows.sort(key=lambda r: (order[r[0]], r[1]))
counts = collections.Counter(r[0] for r in rows)
assert sum(len(v) for v in groups.values()) == len(d["parts"])  # every greybox piece is in exactly one row

out = [MARK, "",
       f"Generated by `python src/art/coverage_audit.py` from `lobby2-collision.json` (checksum {d.get('checksum')}, {len(d['parts'])} pieces in {len(rows)} slots). "
       "Owner rule: nothing in the final map is bare greybox or untextured. **NEW** = no approved art covers it: it needs a reference (kit sheet / turnaround from the approved refs), a Blender model and textures through the normal loop. **PENDING** = art exists but is not accepted yet.",
       "", f"Totals: " + ", ".join(f"{k} {counts[k]}" for k in ("NEW", "PENDING", "OK") if counts[k]), "",
       "| Status | Greybox slot | Pieces | Covered by |", "|---|---|---|---|"]
out += [f"| **{s}** | `{k}` | {n} | {a} |" for s, k, n, a in rows]
text = open(DOC, encoding="utf-8").read()
text = text[:text.index(MARK)] if MARK in text else text.rstrip() + "\n\n"
open(DOC, "w", encoding="utf-8").write(text + "\n".join(out) + "\n")
print(dict(counts), "NEW:", new)
