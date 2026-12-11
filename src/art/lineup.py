"""Oracle lineups: montage the latest Blender review renders per family so every asset is judged side by side.
python src/art/lineup.py [pass-name] -> assets/preview/lobby2/lineup_<family>.png (first view of each asset, labelled).
With a pass name, everything in assets/preview/lobby2/ is also copied to docs/art-revamp2/shots/blender/<pass-name>/
(the docs vault keeps every review round)."""
import glob, os, re, shutil, sys
from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
PREV = os.path.join(ROOT, "assets", "preview")
FAMILIES = {
    "heartroot": r"L2_(HR_|HangingPod)",
    "buildings": r"L2_(House|YardTower|Awning|MarketStall|NoticeBoard|SignPost)",
    "stone": r"L2_(GrandGate|SmallGate|GateLantern|PlazaSector|TerraceSector|StairArc|Balustrade|Bollard|SpawnPad|LanternPost|Bridge|Chute|CraneArm)",
    "foliage": r"L2_(Palm|Tree|LeafPlant|Bush|FlowerBed|PottedPlant|GrassTuft|Vine|Blossom)",
    "rock": r"L2_(Boulder|FloatRock|IslandSkirt|IslandKeel|IsletBody|HighIslet|RopeBridgeFar|FallSheet)",
    "sky": r"L2_(Cloud|FarIsle|Kite)",
    "props": r"L2_(Crate|Barrel|Pot_|Sack|Basket|Bench|Cart|Windsock|Bunting)",
    "meld": r"L2_(FootSkirt|MossPatch|RootOver|ChannelKerb|PavingEdge|GrassSkirt|RubbleCluster|VineDrape|TrimCourse)",
}
T, COLS = 400, 5
firsts = sorted(p for p in glob.glob(os.path.join(PREV, "L2_*.png")) if not re.search(r"_\d+\.png$", p))
seen = set()
for fam, pat in FAMILIES.items():
    files = [p for p in firsts if re.match(pat, os.path.basename(p))]
    seen.update(files)
    if not files:
        continue
    rows = -(-len(files) // COLS)
    sheet = Image.new("RGB", (COLS * T, rows * (T + 24)), "#EFEAF0")
    d = ImageDraw.Draw(sheet)
    for i, p in enumerate(files):
        x, y = (i % COLS) * T, (i // COLS) * (T + 24)
        sheet.paste(Image.open(p).convert("RGB").resize((T, T), Image.LANCZOS), (x, y + 24))
        d.text((x + 6, y + 6), os.path.basename(p)[:-4], fill="#2B2233")
    sheet.save(os.path.join(PREV, "lobby2", f"lineup_{fam}.png"))
    print(fam, len(files))
assert not (set(firsts) - seen), [os.path.basename(p) for p in set(firsts) - seen]  # every asset belongs to a family
if len(sys.argv) > 1:
    dst = os.path.join(ROOT, "docs", "art-revamp2", "shots", "blender", sys.argv[1])
    shutil.copytree(os.path.join(PREV, "lobby2"), dst, dirs_exist_ok=True)
    print("copied to", dst)
