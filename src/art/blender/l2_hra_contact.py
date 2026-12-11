"""Contact sheet for family heartroot_a (system python + Pillow, after the asset scripts and l2_hra_assembled.py):
assets/preview/lobby2/heartroot_a_contact.png = first view of every asset (labelled) + the assembled K1-view render."""
import json, os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
PREV = os.path.join(ROOT, "assets", "preview")
ASSETS = ["L2_HR_RootHall_A", "L2_HR_RootHall_B", "L2_HR_Trunk", "L2_HR_Stair", "L2_HR_Cascade", "L2_HR_RootCurl"]
T = 480
man = json.load(open(os.path.join(ROOT, "assets", "export", "manifest.json")))
try:
    font = ImageFont.truetype("arial.ttf", 20)
except OSError:
    font = ImageFont.load_default()
sheet = Image.new("RGB", (T * 3, T * 2), (236, 226, 232))
d = ImageDraw.Draw(sheet)
for i, a in enumerate(ASSETS):
    im = Image.open(os.path.join(PREV, a + ".png")).convert("RGB").resize((T, T))
    x, y = (i % 3) * T, (i // 3) * T
    sheet.paste(im, (x, y))
    m = man[a]
    sz = m["size_studs"]
    d.rectangle((x, y, x + T, y + 30), fill=(44, 36, 64))
    d.text((x + 8, y + 5), f"{a}  {m['triangles_total']}/{m['triangle_budget']}  {sz['x']:.0f}x{sz['y']:.0f}x{sz['z']:.0f}",
           fill=(255, 240, 220), font=font)
asm = Image.open(os.path.join(PREV, "lobby2", "heartroot_a_assembled.png")).convert("RGB")
asm = asm.resize((T * 3, int(asm.height * T * 3 / asm.width)))
full = Image.new("RGB", (T * 3, T * 2 + asm.height), (236, 226, 232))
full.paste(sheet.crop((0, 0, T * 3, T * 2)), (0, 0))
full.paste(asm, (0, T * 2))
d = ImageDraw.Draw(full)
d.rectangle((0, T * 2, T * 3, T * 2 + 30), fill=(44, 36, 64))
d.text((8, T * 2 + 5), "assembled RootHall A/B + Trunk + Stair + Cascade (+ Deck, Hut, Peel), K1 / C1 camera (lobby (0, 9, 106) -> (0, 30, 0))",
       fill=(255, 240, 220), font=font)
d.text((T * 2 + 12, T + 60), "heartroot_a\nshared origin: tree centre on the plaza\nfront (spawn, lobby +Z) = Blender -Y",
       fill=(60, 50, 80), font=font)
full.save(os.path.join(PREV, "lobby2", "heartroot_a_contact.png"))
print("contact:", full.size)

# four-side turnaround (S, E, N, W) rendered by l2_hra_assembled.py
turns = [Image.open(os.path.join(PREV, "lobby2", f"heartroot_a_turn_{t}.png")).convert("RGB") for t in "SENW"]
ta = Image.new("RGB", (sum(i.width for i in turns), turns[0].height), (236, 226, 232))
x = 0
for t, im in zip("SENW", turns):
    ta.paste(im, (x, 0))
    ImageDraw.Draw(ta).text((x + 10, 10), {"S": "from S (spawn)", "E": "from E", "N": "from N (gate)", "W": "from W"}[t],
                            fill=(44, 36, 64), font=font)
    x += im.width
ta.save(os.path.join(PREV, "lobby2", "heartroot_a_turnaround.png"))
print("turnaround:", ta.size)
