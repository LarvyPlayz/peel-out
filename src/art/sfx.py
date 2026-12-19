"""PEEL OUT's own sound effects, synthesised here and packed into ONE file (one upload, one asset), played by region: Shared/SfxMap.
Run: python src/art/sfx.py   -> export/PeelSfx.ogg + src/ReplicatedStorage/Shared/SfxMap.luau (keeps the asset id already in it)."""
import math, os, re, subprocess, wave
import numpy as np

SR = 44100
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(os.path.expanduser("~"), "Desktop", "Robloxian Games", "Peel Out", "export")
rng = np.random.default_rng(7)


def t(d): return np.arange(int(SR * d)) / SR
def dec(x, tau): return np.exp(-x / tau)
def sweep(f): return np.sin(2 * np.pi * np.cumsum(f) / SR)
def noise(d): return rng.standard_normal(int(SR * d))


def band(x, lo, hi):
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(X * ((f > lo) & (f < hi)), len(x))


def room(x, d=.5, wet=.25, lo=200, hi=5000):
    ir = band(noise(d), lo, hi) * dec(t(d), d / 5)
    n = len(x) + len(ir)
    y = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(ir, n), n)
    return np.pad(x, (0, len(ir))) + wet * y / max(1e-9, np.abs(y).max()) * np.abs(x).max()


def mix(*parts):
    n = max(int(SR * o) + len(x) for o, x in parts)
    y = np.zeros(n)
    for o, x in parts:
        i = int(SR * o)
        y[i:i + len(x)] += x
    return y


def bar(f, d=.9, soft=1.0):
    """Struck wooden bar: fundamental, the twelfth xylophones are tuned to, a knock."""
    x = t(d)
    y = np.sin(2 * np.pi * f * x) * dec(x, .22) + .32 * np.sin(2 * np.pi * 3 * f * x) * dec(x, .075) + .13 * np.sin(2 * np.pi * 6.05 * f * x) * dec(x, .03)
    k = band(noise(.02), 1200, 7000) * dec(t(.02), .003)
    y[:len(k)] += .22 * soft * k / np.abs(k).max()
    return y


def clap(d=.03):
    return band(noise(d), 700, 5200) * dec(t(d), .007)


C5 = 523.25
x = t(.5)
CUES = {
    "xylo": bar(C5, 1.1),                                                                     # middle of the toy xylophone; pitched per bar
    "grab": mix((0, .8 * bar(C5 * 1.5, .5)), (.065, .9 * bar(C5 * 2, .6)), (.13, .35 * bar(C5 * 4, .4))),
    "mini": mix((0, .7 * bar(C5 * 2, .35)), (.05, .6 * bar(C5 * 3, .4))),
    "click": mix((0, .7 * bar(880, .08)), (0, .5 * clap(.02))),
    "hover": .35 * bar(1320, .07),
    "open": mix((0, .5 * band(noise(.22), 500, 4200) * np.sin(np.pi * t(.22) / .22) ** 2), (.1, .8 * sweep(260 + 900 * t(.12) / .12) * dec(t(.12), .04))),
    "close": mix((0, .7 * sweep(900 - 640 * t(.13) / .13) * dec(t(.13), .05)), (.02, .3 * band(noise(.16), 400, 2600) * dec(t(.16), .05))),
    "boing": sweep(150 + 260 * np.minimum(1, x / .12) + 60 * np.sin(2 * np.pi * 17 * x) * dec(x, .16)) * dec(x, .15) + .25 * sweep(300 + 520 * np.minimum(1, x / .12)) * dec(x, .08),
    "slip": mix((0, .75 * sweep(700 + 1500 * (t(.55) / .55) ** 1.6 + 22 * np.sin(2 * np.pi * 9 * t(.55))) * np.minimum(1, t(.55) / .03) * np.minimum(1, (.55 - t(.55)) / .04))),
    "fall": .75 * sweep(1900 - 1500 * (t(.9) / .9) ** .8 + 25 * np.sin(2 * np.pi * 8 * t(.9))) * np.minimum(1, t(.9) / .03) * np.minimum(1, (.9 - t(.9)) / .06),
    "boom": room(np.tanh(2.6 * (sweep(44 + 70 * dec(t(1.1), .05)) * dec(t(1.1), .38) + .25 * band(noise(1.1), 60, 900) * dec(t(1.1), .035))), 1.5, .5, 40, 1500),
    "whoosh": band(noise(.5), 250, 5200) * np.sin(np.pi * t(.5) / .5) ** 3,
    "zip": mix((0, .6 * sweep(240 + 1500 * (t(.22) / .22) ** 2) * np.sin(np.pi * t(.22) / .22)), (.0, .25 * band(noise(.22), 1500, 7000) * (t(.22) / .22))),
    "splash": mix((0, room(band(noise(.4), 300, 6500) * dec(t(.4), .09), .5, .4)), *[(.18 + .07 * i, .28 * sweep(380 + 700 * t(.07) / .07 + 60 * i) * dec(t(.07), .03)) for i in range(7)]),
    "rattle": mix(*[(.085 * i + rng.uniform(0, .02), rng.uniform(.5, 1) * mix((0, bar(rng.uniform(170, 260), .12)), (0, .6 * clap()))) for i in range(9)]),
    "burst": mix((0, .9 * np.tanh(2 * sweep(120 + 300 * dec(t(.4), .04)) * dec(t(.4), .1))), (0, .5 * band(noise(.5), 800, 9000) * dec(t(.5), .12)), *[(.08 + .05 * i, .5 * bar(C5 * 2 ** (n / 12), .6)) for i, n in enumerate((0, 4, 7, 12, 16, 19, 24))]),
    "shower": mix(*[(rng.uniform(0, .75) ** 1.2, rng.uniform(.25, .6) * bar(C5 * 2 ** (rng.choice([12, 14, 16, 19, 21, 24, 28]) / 12), .3)) for _ in range(26)]),
    "win": room(mix(*[(o, .5 * mix((0, bar(C5 * 2 ** (n / 12), .9)), (0, .3 * np.tanh(2 * np.sin(2 * np.pi * C5 / 2 * 2 ** (n / 12) * t(l))) * np.minimum(1, t(l) / .01) * dec(t(l), l / 2.2))))
                      for o, n, l in ((0, 0, .16), (.13, 4, .16), (.26, 7, .16), (.39, 12, .9), (.39, 16, .9), (.39, 19, .9))]), .7, .22),
    "nope": mix((0, .7 * np.tanh(3 * np.sin(2 * np.pi * 196 * t(.14))) * dec(t(.14), .1)), (.15, .7 * np.tanh(3 * np.sin(2 * np.pi * 147 * t(.3))) * dec(t(.3), .14))),
    "claps": mix(*[(abs(rng.normal(.35, .3)), rng.uniform(.3, .9) * clap()) for _ in range(150)]),
    "tick": .5 * bar(1760, .05),
    # things that break: a crack, then the bits landing
    "smash": room(mix((0, np.tanh(3 * band(noise(.16), 180, 4200) * dec(t(.16), .03))), (0, .8 * sweep(70 + 130 * dec(t(.3), .03)) * dec(t(.3), .08)),
                      *[(.07 + .06 * i + rng.uniform(0, .03), rng.uniform(.25, .6) * bar(rng.uniform(190, 420), .12)) for i in range(8)]), .35, .18),
    "cups": mix(*[(.035 * i + rng.uniform(0, .02), rng.uniform(.35, .9) * mix((0, bar(rng.uniform(620, 1150), .07)), (0, .7 * band(noise(.035), 900, 5200) * dec(t(.035), .008)))) for i in range(14)]),
    "bricks": room(mix((0, .8 * np.tanh(2 * band(noise(.1), 300, 5000) * dec(t(.1), .02))), *[(.03 + .045 * i + rng.uniform(0, .02), rng.uniform(.3, .8) * bar(rng.uniform(820, 1700), .06)) for i in range(13)]), .25, .12),
    "unlock": room(mix(*[(.075 * i, .6 * bar(C5 * 2 ** (n / 12), .7)) for i, n in enumerate((7, 12, 16, 19, 24))]), .5, .2),
    "chomp": mix((0, .9 * np.tanh(3 * band(noise(.05), 400, 3800) * dec(t(.05), .012))), (.02, .6 * bar(310, .07)), (.085, .9 * np.tanh(3 * band(noise(.05), 300, 3000) * dec(t(.05), .014))), (.1, .6 * bar(230, .08))),
    "bubble": mix(*[(.055 * i, (.9 - .12 * i) * sweep((340 + 130 * i) * (1 + 1.1 * t(.09) / .09)) * np.sin(np.pi * t(.09) / .09) ** .7) for i in range(5)]),
    "dive": mix((0, band(noise(.6), 120, 1300) * np.sin(np.pi * t(.6) / .6) ** 2), *[(.12 + .08 * i, .3 * sweep((260 + 90 * i) * (1 + t(.08) / .08)) * np.sin(np.pi * t(.08) / .08)) for i in range(4)]),
    "key": mix((0, .8 * clap(.02)), (0, .7 * bar(520, .09)), (.06, .35 * clap(.02))),
}

if __name__ == "__main__":
    out, regions, at = [], {}, .15
    out.append(np.zeros(int(SR * .15)))
    for name, y in CUES.items():
        y = y / np.abs(y).max() * .85
        y[-200:] *= np.linspace(1, 0, 200)
        d = len(y) / SR
        regions[name] = (round(at, 4), round(at + d, 4))
        gap = np.zeros(int(SR * .15))
        out += [y, gap]
        at += d + len(gap) / SR
    pcm = (np.concatenate(out) * 32000).astype("<i2")
    wav = os.path.join(OUT, "PeelSfx.wav")
    with wave.open(wav, "wb") as w:
        w.setnchannels(1), w.setsampwidth(2), w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    ogg = os.path.join(OUT, "PeelSfx.ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "5", ogg], check=True)
    os.remove(wav)
    p = os.path.join(ROOT, "src", "ReplicatedStorage", "Shared", "SfxMap.luau")
    old = re.search(r'Id = "([^"]*)"', open(p, encoding="utf-8").read()) if os.path.exists(p) else None
    with open(p, "w", encoding="utf-8", newline="\n") as f:
        f.write("--!strict\n-- Written by src/art/sfx.py: where each cue sits inside the one sound file.\nreturn {\n\tId = \"%s\",\n\tRegions = {\n" % (old.group(1) if old else ""))
        for k, (a, b) in regions.items():
            f.write("\t\t%s = NumberRange.new(%g, %g),\n" % (k, a, b))
        f.write("\t} :: { [string]: NumberRange },\n}\n")
    print(len(CUES), "cues,", round(at, 1), "s,", os.path.getsize(ogg) // 1024, "KB")
