"""Pictures for the Giant Room and the water: a wallpaper that repeats, two crayon drawings a child left on the panelling, and a soft shaft of
light. Run: python src/art/doodles.py -> export/tex/*.png (upload as Images; ids live in tools/w3/GiantRoom.luau and FeatureKit)."""
import math, os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops

OUT = os.path.join(os.path.expanduser("~"), "Desktop", "Robloxian Games", "Peel Out", "export", "tex")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(4)
random.seed(4)
hx = lambda h: tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


def noise(n, cells, seed):
    """Tiling value noise 0..1."""
    r = np.random.default_rng(seed).random((cells, cells))
    r = np.pad(r, ((0, 1), (0, 1)), mode="wrap")
    x = np.linspace(0, cells, n, endpoint=False)
    i, f = x.astype(int), x % 1
    f = f * f * (3 - 2 * f)
    a = r[i][:, i] * (1 - f)[None] + r[i][:, i + 1] * f[None]
    b = r[i + 1][:, i] * (1 - f)[None] + r[i + 1][:, i + 1] * f[None]
    return a * (1 - f)[:, None] + b * f[:, None]


# ---------------------------------------------------------------- wallpaper: tone on tone, printed by hand
def wallpaper(n=1024):
    S = 2
    base, dark, lite, cream = hx("#8FC3CF"), hx("#7DB4C2"), hx("#A5D3DB"), hx("#F3E7C6")
    im = Image.new("RGB", (n * S, n * S), base)
    d = ImageDraw.Draw(im)
    for k in range(8):                                   # wide soft stripes
        if k % 2:
            d.rectangle((k * n * S // 8, 0, (k + 1) * n * S // 8, n * S), fill=tuple((a + b) // 2 for a, b in zip(base, dark)))
    def wrap(draw, x, y):
        for ox in (-n * S, 0, n * S):
            for oy in (-n * S, 0, n * S):
                draw(x + ox, y + oy)
    def cloud(x, y, s, c):
        for dx, dy, r in ((-46, 8, 26), (-18, -10, 36), (20, -4, 32), (48, 10, 22), (0, 14, 30)):
            d.ellipse((x + (dx - r) * s, y + (dy - r) * s, x + (dx + r) * s, y + (dy + r) * s), fill=c)
    def banana(x, y, s, a, c):
        pts = [(64 * math.cos(math.radians(198 + 144 * k / 20)), 64 * math.sin(math.radians(198 + 144 * k / 20)) + 40) for k in range(21)]
        pts += [(58 * math.cos(math.radians(326 - 112 * k / 20)), 46 * math.sin(math.radians(326 - 112 * k / 20)) + 50) for k in range(21)]
        q = [(x + s * (px * math.cos(a) - py * math.sin(a)), y + s * (px * math.sin(a) + py * math.cos(a))) for px, py in pts]
        d.polygon(q, fill=c)
        e = q[0]
        d.ellipse((e[0] - 7 * s, e[1] - 7 * s, e[0] + 7 * s, e[1] + 7 * s), fill=c)
    def rocket(x, y, s, a, c, c2):
        R = lambda px, py: (x + s * (px * math.cos(a) - py * math.sin(a)), y + s * (px * math.sin(a) + py * math.cos(a)))
        d.polygon([R(*p) for p in ((-16, 30), (-18, -10), (0, -52), (18, -10), (16, 30))], fill=c)
        d.polygon([R(*p) for p in ((-16, 8), (-32, 40), (-14, 32))], fill=c)
        d.polygon([R(*p) for p in ((16, 8), (32, 40), (14, 32))], fill=c)
        o = R(0, -8)
        d.ellipse((o[0] - 8 * s, o[1] - 8 * s, o[0] + 8 * s, o[1] + 8 * s), fill=c2)
    def dot(x, y, s, c):
        d.ellipse((x - s, y - s, x + s, y + s), fill=c)
    items = [("c", .14, .12, 1.25), ("b", .42, .17, .95), ("r", .72, .12, 1.15), ("b", .9, .36, .8), ("c", .6, .4, 1.4), ("r", .2, .42, 1.0), ("b", .08, .68, .95), ("c", .36, .7, 1.15), ("r", .56, .78, 1.2), ("b", .8, .68, 1.0), ("c", .92, .92, 1.2), ("b", .28, .94, .8)]
    for i, (k, x, y, s) in enumerate(items):
        x, y, s = x * n * S, y * n * S, s * S
        if k == "c": wrap(lambda a, b: cloud(a, b, s, lite), x, y)
        elif k == "b": wrap(lambda a, b: banana(a, b, s, i * 1.1, cream if i % 3 == 0 else lite), x, y)
        else: wrap(lambda a, b: rocket(a, b, s, .5 - (i % 3) * .5, dark, lite), x, y)
    for i in range(34):
        x, y = random.random() * n * S, random.random() * n * S
        wrap(lambda a, b: dot(a, b, (3 + i % 3 * 2) * S, cream if i % 4 == 0 else lite), x, y)
    im = im.resize((n, n), Image.LANCZOS)
    a = np.asarray(im).astype(float)
    fibre = .965 + .05 * noise(n, 256, 1) + .035 * noise(n, 64, 2) - .02 * noise(n, 8, 3)       # paper, and where the ink ran thin
    return Image.fromarray(np.clip(a * fibre[..., None], 0, 255).astype("uint8"))


# ---------------------------------------------------------------- crayon
def crayon(size, strokes):
    """strokes: (colour, width, [points]) drawn as wax: wobbly, grainy, see-through where the paper's tooth shows."""
    W, H = size
    out = Image.new("RGBA", size, (0, 0, 0, 0))
    tooth = noise(1024, 340, 9) * .6 + noise(1024, 130, 10) * .4
    tooth = np.tile(tooth, (H // 1024 + 1, W // 1024 + 1))[:H, :W]
    for c, w, pts in strokes:
        m = Image.new("L", size, 0)
        d = ImageDraw.Draw(m)
        P = []
        for a, b in zip(pts, pts[1:]):
            k = max(2, int(math.dist(a, b) / 9))
            P += [(a[0] + (b[0] - a[0]) * i / k + random.gauss(0, 1.5), a[1] + (b[1] - a[1]) * i / k + random.gauss(0, 1.5)) for i in range(k)]
        P.append(pts[-1])
        for a, b in zip(P, P[1:]):
            ww = w * random.uniform(.8, 1.15)
            d.line((a, b), fill=255, width=int(ww))
            d.ellipse((b[0] - ww / 2, b[1] - ww / 2, b[0] + ww / 2, b[1] + ww / 2), fill=255)
        m = np.asarray(m.filter(ImageFilter.GaussianBlur(1.2))).astype(float) / 255
        al = m * np.clip((tooth - .3) * 3.2, .12, .96)
        out.alpha_composite(Image.fromarray(np.dstack([np.full((H, W), v, "uint8") for v in hx(c)] + [(al * 255).astype("uint8")])))
    return out


def circ(x, y, rx, ry=None, a0=0, a1=370, n=26):
    ry = ry or rx
    return [(x + rx * math.cos(math.radians(a0 + (a1 - a0) * k / n)), y + ry * math.sin(math.radians(a0 + (a1 - a0) * k / n))) for k in range(n + 1)]


def scribble(x0, y0, x1, y1, step=13):
    P, y, s = [], y0, 0
    while y < y1:
        P.append((x0 if s else x1, y)); y += step; s ^= 1
    return P


LET = {  # one-stroke capitals on a 4 x 6 grid
    "A": [[(0, 6), (2, 0), (4, 6)], [(1, 4), (3, 4)]], "B": [[(0, 0), (0, 6), (3, 6), (4, 4.5), (3, 3), (0, 3), (3, 3), (3.6, 1.5), (2.8, 0), (0, 0)]], "D": [[(0, 0), (0, 6), (2.5, 6), (4, 4), (4, 2), (2.5, 0), (0, 0)]],
    "E": [[(4, 0), (0, 0), (0, 6), (4, 6)], [(0, 3), (3, 3)]], "F": [[(4, 0), (0, 0), (0, 6)], [(0, 3), (3, 3)]], "I": [[(2, 0), (2, 6)]], "K": [[(0, 0), (0, 6)], [(4, 0), (0, 3), (4, 6)]], "L": [[(0, 0), (0, 6), (4, 6)]],
    "M": [[(0, 6), (0, 0), (2, 3), (4, 0), (4, 6)]], "N": [[(0, 6), (0, 0), (4, 6), (4, 0)]], "O": [circ(2, 3, 2, 3)], "P": [[(0, 6), (0, 0), (3, 0), (4, 1.5), (3, 3), (0, 3)]], "R": [[(0, 6), (0, 0), (3, 0), (4, 1.5), (3, 3), (0, 3), (4, 6)]],
    "S": [[(4, .6), (2, 0), (0, 1.4), (2, 3), (4, 4.6), (2, 6), (0, 5.4)]], "T": [[(0, 0), (4, 0)], [(2, 0), (2, 6)]], "U": [[(0, 0), (0, 4.5), (2, 6), (4, 4.5), (4, 0)]], "V": [[(0, 0), (2, 6), (4, 0)]], "W": [[(0, 0), (1, 6), (2, 2), (3, 6), (4, 0)]],
    "Y": [[(0, 0), (2, 3), (4, 0)], [(2, 3), (2, 6)]], "G": [[(4, 1), (2, 0), (0, 2), (0, 4), (2, 6), (4, 5), (4, 3.4), (2.4, 3.4)]], "H": [[(0, 0), (0, 6)], [(4, 0), (4, 6)], [(0, 3), (4, 3)]], "C": [[(4, 1), (2, 0), (0, 2), (0, 4), (2, 6), (4, 5)]], " ": [], "0": [circ(2, 3, 2, 3)]}


def words(s, x, y, u, c, w):
    out = []
    for ch in s:
        tilt, dy = random.uniform(-.09, .09), random.uniform(-u * .5, u * .5)
        for st in LET[ch]:
            out.append((c, w, [(x + (px + tilt * (6 - py)) * u, y + dy + py * u) for px, py in st]))
        x += u * (5.6 if ch != "I" else 4)
    return out


def family():
    """Kevin, a banana, a house, the sun. 'MY BEST FREND KEVIN'."""
    S = []
    S += [("#FFC21C", 15, circ(150, 130, 62))] + [("#FFC21C", 12, [(150 + 84 * math.cos(a), 130 + 84 * math.sin(a)), (150 + 124 * math.cos(a), 130 + 124 * math.sin(a))]) for a in [k * .7 for k in range(9)]]
    S += [("#3F9B46", 15, [(40, 820), (300, 806), (700, 826), (1100, 808), (1480, 822)])] + [("#3F9B46", 9, [(x, 815), (x + 8, 776), (x + 18, 815)]) for x in range(70, 1460, 74)]
    S += [("#D9483B", 14, [(1060, 800), (1060, 520), (1400, 520), (1400, 800), (1060, 800)]), ("#7A4A2A", 14, [(1030, 526), (1230, 350), (1430, 526)]), ("#3C6FC4", 12, [(1110, 590), (1200, 590), (1200, 670), (1110, 670), (1110, 590)]), ("#7A4A2A", 12, [(1270, 800), (1270, 640), (1350, 640), (1350, 800)])]
    # Kevin
    S += [("#8A5230", 11, scribble(470, 310, 650, 410)), ("#8A5230", 15, circ(560, 400, 112, 104)), ("#8A5230", 13, circ(432, 400, 34)), ("#8A5230", 13, circ(688, 400, 34)), ("#1F1A18", 16, circ(522, 380, 7)), ("#1F1A18", 16, circ(602, 380, 7)), ("#1F1A18", 10, [(500, 448), (622, 448)])]
    S += [("#E23B30", 13, scribble(490, 520, 636, 672, 15)), ("#E23B30", 14, [(486, 508), (640, 508), (650, 680), (476, 680), (486, 508)]), ("#8A5230", 14, [(486, 530), (392, 600)]), ("#8A5230", 14, [(640, 530), (742, 560)]), ("#8A5230", 14, [(520, 684), (510, 806)]), ("#8A5230", 14, [(606, 684), (620, 806)]),
          ("#8A5230", 12, [(650, 650), (740, 690), (790, 630), (750, 590)])]
    # the banana whose hand he is holding
    S += [("#FFC21C", 16, [(800, 420), (868, 500), (880, 620), (830, 730), (764, 780)]), ("#FFC21C", 16, [(800, 420), (810, 520), (800, 620), (764, 780)]), ("#FFC21C", 12, [(836, 500), (820, 600), (850, 610), (810, 690)]), ("#1F1A18", 12, circ(824, 560, 4)), ("#1F1A18", 12, circ(856, 560, 4)), ("#1F1A18", 8, [(826, 596), (856, 592)]), ("#FFC21C", 12, [(806, 590), (742, 560)])]
    S += words("MY BEST FREND", 300, 60, 17, "#3C6FC4", 12) + words("KEVIN", 56, 470, 12, "#E23B30", 10)
    return crayon((1536, 900), S)


def marks():
    """The child measured the toys. The sheet hangs 47 studs tall with its foot 3.5 off the floor (21.7 px a stud), so KEVIN's line is where your
    head is when you stand at it. The banana is for scale. (It used to say ME three times: nobody knew who ME was.)"""
    S = [("#7A4A2A", 12, [(120, 30), (126, 1008)])]
    for y, t, c in ((200, "TEDDY", "#D9483B"), (560, "ROBOT", "#3C6FC4"), (955, "KEVIN", "#8A5230")):
        S += [(c, 12, [(60, y), (236, y + 6)])] + words(t, 262, y - 44, 13, c, 10)
    S += [("#7A4A2A", 6, [(112 + (k % 2) * 4, 30 + k * 49), (140, 30 + k * 49)]) for k in range(1, 20)]          # centimetres, roughly
    S += [("#FFC21C", 13, [(650, 1000), (694, 984), (716, 950), (712, 908)]), ("#FFC21C", 13, [(650, 1000), (672, 964), (684, 930), (690, 900)]), ("#7A4A2A", 12, [(700, 904), (706, 884)])]
    return crayon((760, 1020), S)


def shaft():
    """Soft-edged light for a Beam: bright down the middle, gone at both sides."""
    x = np.linspace(-1, 1, 256)
    a = np.exp(-(x / .42) ** 2) * (.75 + .25 * np.cos(x * 17)) * np.clip((1 - np.abs(x)) * 4, 0, 1)
    al = np.tile((a * 255).astype("uint8")[:, None], (1, 64))
    return Image.fromarray(np.dstack([np.full_like(al, 255)] * 3 + [al]))


if __name__ == "__main__":
    for name, im in {"Wallpaper": wallpaper(), "CrayonFamily": family(), "CrayonMarks": marks(), "Shaft": shaft()}.items():
        im.save(os.path.join(OUT, name + ".png"))
        print(name, im.size)
    f, m, w = (Image.open(os.path.join(OUT, n + ".png")) for n in ("CrayonFamily", "CrayonMarks", "Wallpaper"))
    sheet = Image.new("RGB", (1024 + 900, 1024), "#F3ECE0")
    sheet.paste(w, (0, 0))
    a = f.resize((860, 504)); sheet.paste(a, (1040, 10), a)
    a = m.resize((360, 483)); sheet.paste(a, (1200, 530), a)
    sheet.save(os.path.join(OUT, "sheet.png"))
