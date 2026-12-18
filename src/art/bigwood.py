"""Wood for a room where you are 5 cm tall: one tile is one huge board's worth of soft painted grain, no plank lines, nearly white so the
models' own colours tint it. Writes export/wood/Big_<kind>_{c,n}.png (tileable colour + normal). python src/art/bigwood.py"""
import os
import numpy as np
from PIL import Image

N = 1024
OUT = os.path.join(os.path.expanduser("~"), "Desktop", "Robloxian Games", "Peel Out", "export", "wood")
X, Y = np.meshgrid(np.arange(N) / N, np.arange(N) / N)


def soft(seed, fx, fy):
    """Periodic smooth noise, features about 1/fx by 1/fy of the tile, range about -1..1."""
    r = np.random.default_rng(seed)
    f = np.fft.fft2(r.standard_normal((N, N)))
    kx, ky = np.fft.fftfreq(N, 1 / N), np.fft.fftfreq(N, 1 / N)
    KX, KY = np.meshgrid(kx, ky)
    g = np.fft.ifft2(f * np.exp(-((KX / fx) ** 2 + (KY / fy) ** 2))).real
    return g / np.abs(g).max()


def lines(v, sharp):
    """Grain from a ring field: broad light, a narrow darker line, soft edge on one side like real growth rings."""
    u = v % 1
    return np.where(u < .78, (u / .78) ** sharp, 1 - ((u - .78) / .22))


def save(kind, tone, light, dark, h):
    light, dark = np.array(light) / 255, np.array(dark) / 255
    c = light + (dark - light) * np.clip(tone, 0, 1)[..., None]
    Image.fromarray((np.clip(c, 0, 1) * 255).astype("uint8")).save(os.path.join(OUT, f"Big_{kind}_c.png"))
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * N / 2
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * N / 2
    n = np.dstack([-gx, gy, np.ones_like(h)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    Image.fromarray(((n * .5 + .5) * 255).astype("uint8")).save(os.path.join(OUT, f"Big_{kind}_n.png"))


os.makedirs(OUT, exist_ok=True)
fibre = soft(1, 3, 220)
def grain(warp, rings, knots=0):
    """Long boards: crisp growth rings that run along the tile, finer rings between them riding the same bends."""
    v = rings * Y + warp
    return .62 * lines(v, 5) + .2 * lines(4 * v, 3) + .18 * lines(3 * v + .4, 4) + knots


# oak: tall flat arches
w = .95 * soft(2, 1.1, 1.6) + .16 * soft(3, 2, 7)
g = grain(w, 8)
save("Oak", .78 * g + .1 * fibre + .04, (255, 246, 232), (186, 146, 104), -.0011 * g + .0005 * fibre)
# walnut: long straight streaks of very different widths
w = .7 * soft(5, 1, 3) + .2 * soft(6, 1, 12)
g = .7 * grain(w, 11) + .5 * np.clip(soft(7, .7, 16) * 1.6 + .2, 0, 1)
save("Walnut", .8 * g + .1 * fibre, (252, 238, 224), (160, 120, 92), -.0011 * g + .0005 * fibre)
# pine: pale, wide rings, two small knots they bend round
d, k = np.zeros_like(X), np.zeros_like(X)
for cx, cy, s in ((.24, .31, .03), (.72, .77, .036)):
    dx, dy = (X - cx + .5) % 1 - .5, (Y - cy + .5) % 1 - .5
    d += np.tanh(dy / s) * np.exp(-((dx / 3.4) ** 2 + dy ** 2) / (2 * (s * 1.5) ** 2)) * .8
    k = np.maximum(k, np.exp(-((dx / 1.7) ** 2 + dy ** 2) / (2 * (s * .4) ** 2)))
g = grain(d + .5 * soft(9, 1, 1.8) + .1 * soft(10, 2, 8), 6)
save("Pine", .5 * g + .6 * k + .08 * fibre, (255, 248, 232), (212, 172, 122), -.0009 * g - .0018 * k + .0005 * fibre)
# painted: broad brush marks, hardly there
b = .6 * soft(11, 1.2, 60) + .4 * soft(12, 2, 130)
save("Painted", .16 + .16 * b, (255, 255, 255), (214, 212, 216), .0011 * b)
sheet = Image.new("RGB", (4 * 420, 420))
for i, n in enumerate(("Oak", "Walnut", "Pine", "Painted")):
    sheet.paste(Image.open(os.path.join(OUT, f"Big_{n}_c.png")).resize((420, 420)), (i * 420, 0))
sheet.save(os.path.join(OUT, "..", "wood_sheet.png"))
print("ok")
