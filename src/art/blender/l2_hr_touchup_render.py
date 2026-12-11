"""Pass-13 Heartroot crown touch-up renders (not an asset; exports nothing). Reuses l2_hra_pass5.py's loader, dress and
lantern-hour shoot() unchanged; only the Peel source differs:
    blender -b --factory-startup --python-exit-code 1 -P src/art/blender/l2_hr_touchup_render.py -- before|after
      before = the pass-6 Peel (assets/export/_baseline_pass6/L2_HR_Peel.blend): K1 camera only
      after  = the current Peel: K1 camera + S / N / W / E ortho + top
    python src/art/blender/l2_hr_touchup_render.py      (system Python + Pillow: the two montages into shots/blender/pass13)"""
import os, sys, shutil
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
RAW = os.path.join(ROOT, "assets", "preview", "lobby2", "touchup")
SHOTS = os.path.join(ROOT, "docs", "art-revamp2", "shots", "blender", "pass13")
VIEWS = [("S", "front (S)"), ("N", "back (N)"), ("W", "left (W)"), ("E", "right (E)"), ("top", "top")]


def render(which):
    src = open(os.path.join(HERE, "l2_hra_pass5.py"), encoding="utf-8").read()
    assert src.rstrip().endswith("main()")
    g = {"__file__": os.path.join(HERE, "l2_hra_pass5.py"), "__name__": "touchup"}
    exec(src.rstrip()[:-len("main()")], g)       # pass5's functions without its main() (which rewrites the dress json)
    M, C, S, bpy = g["M"], g["C"], g["S"], g["bpy"]
    for coll in (bpy.data.objects, bpy.data.meshes, bpy.data.materials):
        for it in list(coll):
            coll.remove(it)
    os.makedirs(RAW, exist_ok=True)
    placed = {}
    for name, at, yaw in g["TREE"]:
        keep = M.BLEND
        if name == "L2_HR_Peel" and which == "before":
            shutil.copy(os.path.join(ROOT, "assets", "export", "_baseline_pass6", name + ".blend"), RAW)
            M.BLEND = RAW   # same folder depth as M.BLEND, so the blend's relative texture paths still resolve
        placed[name] = g["load"](name, at, yaw)
        M.BLEND = keep
    bpy.context.view_layer.update()
    groups = {"peel": [o for o in placed["L2_HR_Peel"] if o.get("l2_material") != "Glow"],
              "deck": placed["L2_HR_Deck"], "root": placed["L2_HR_RootHall_A"] + placed["L2_HR_RootHall_B"]}
    objs = [o for v in placed.values() for o in v]
    for h in g["hang_points"](groups):
        objs += g["load"](h["asset"], h["top"], h["yaw"])
        if h["asset"] != g["BUNCH"]:
            for f in ((0.27, 0.55, 0.83) if h["asset"] == g["CLUSTER"] else (0.62,)):
                g["pod_light"](g["Vector"](h["top"]) - g["Vector"]((0, g["HEIGHT"][h["asset"]] * f, 0)))
    cam, bg, _ = g["stage"]()
    shoot = g["shoot"]
    shoot(cam, bg, objs, (0, 9, 106), (0, 30, 0), os.path.join(RAW, f"k1_{which}.png"))
    if which == "after":
        for tag, b in (("S", 180), ("N", 0), ("W", 270), ("E", 90)):
            shoot(cam, bg, objs, S.polar(b, 220, 50), (0, 44, 0), os.path.join(RAW, f"view_{tag}.png"),
                  res=(1200, 768), ortho=128)
        shoot(cam, bg, objs, (0, 300, 0.01), (0, 0, 0), os.path.join(RAW, "view_top.png"), res=(1024, 1024), ortho=130)


def montage():
    from PIL import Image, ImageDraw, ImageFont
    os.makedirs(SHOTS, exist_ok=True)
    try:
        font = ImageFont.truetype("arial.ttf", 30)
    except OSError:
        font = ImageFont.load_default()

    def label(im, text, h):
        im = im.convert("RGB").resize((round(im.width * h / im.height), h))
        d = ImageDraw.Draw(im)
        d.rectangle((0, 0, d.textlength(text, font=font) + 16, 42), fill=(30, 24, 40))
        d.text((8, 4), text, fill=(255, 255, 255), font=font)
        return im

    def strip(ims, path):
        out = Image.new("RGB", (sum(i.width for i in ims) + 8 * (len(ims) - 1), ims[0].height), (236, 226, 230))
        x = 0
        for i in ims:
            out.paste(i, (x, 0))
            x += i.width + 8
        out.save(path)
        print("wrote", path, out.size)

    strip([label(Image.open(os.path.join(RAW, f"k1_{w}.png")), t, 1024)
           for w, t in (("before", "pass 6 (before)"), ("after", "touch-up (after)"))],
          os.path.join(SHOTS, "heartroot_before_after.png"))
    strip([label(Image.open(os.path.join(RAW, f"view_{v}.png")), t, 768) for v, t in VIEWS],
          os.path.join(SHOTS, "heartroot_5views.png"))


if __name__ == "__main__":
    if "--" in sys.argv:
        render(sys.argv[sys.argv.index("--") + 1])
    else:
        montage()
