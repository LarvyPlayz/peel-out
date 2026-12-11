"""Pass 19: assembled mock-ups of the KR kit B trims (kiterun-art-plan.md), rendered at lantern hour next to KR1.
  mockup_block.png   plain stucco box 16 x 35 x 66 (Roblox x, up, z) + flagstone top, dressed per the art plan:
                     quoins up all four corners (3 stacked), coping all round with corners, L2_FootSkirt_A foot course,
                     3 windows, 1 door, 2 lamp brackets with L2_HangingPod, L2_VineDrape_A; dummy on the roof.
  mockup_deck.png    plank box 16 x 2 x 22 on one dia 3.4 Bark cylinder 24 tall with PierFoot + PierCapital, DeckEdge
                     beams on all four sides, DeckScroll at the four corners, in a skywater pool with the caustic Texture.
  *_ground.png       the same scenes from a player standing on the ground (eye 6).
  caustic_tile_2x2.png, mockup_vs_KR1.png.
Placement here is the reference for the Studio dressing script (see docs/art-revamp2/new-assets-kr-kitB.md).
Run after l2_kr_trims.py: <blender> -b --factory-startup --python-exit-code 1 -P src/art/blender/l2_kr_mockup.py"""
import os, sys, math, json, subprocess, tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Vector, Matrix
import common as C
import l2_mat as M
import l2_kr_util as K

S = C.STUD
OUT = K.PASS
TEX = M.TEX
AQUA = "#56CFC8"
HOOK = Vector((0.0, -1.95, -0.62))      # L2_KR_LampBracket hook (Blender studs, see l2_kr_trims.HOOK)
POD_SCALE = 0.55


# ---------------------------------------------------------------- camera override (render_beauty frames ortho by default)
_cam = {}


class _Render:
    def render(self, **kw):
        if _cam:
            cam = bpy.context.scene.camera
            cam.data.type, cam.data.lens, cam.data.clip_end = "PERSP", _cam["lens"], 5000
            cam.location = Vector(_cam["eye"]) * S
            cam.rotation_euler = (Vector(_cam["at"]) - Vector(_cam["eye"])).to_track_quat("-Z", "Y").to_euler()
        return bpy.ops.render.render(**kw)


class _Ops:
    def __getattr__(self, k):
        return _Render() if k == "render" else getattr(bpy.ops, k)


class _Bpy:
    def __getattr__(self, k):
        return _Ops() if k == "ops" else getattr(bpy, k)


M.bpy = _Bpy()          # only l2_mat sees the proxy; with _cam empty it renders as before


def shot(path, objs, eye, at, lens=22, size=(1400, 900), view=(35, 16)):
    _cam.update(eye=eye, at=at, lens=lens)
    try:
        M.render_beauty(path, objs, view=view, char=False, size=size)
    finally:
        _cam.clear()
    print("[render]", path)


# ---------------------------------------------------------------- scene helpers
_protos = {}


def load(name):
    if name not in _protos:
        path = os.path.join(M.BLEND, name + ".blend")
        assert os.path.exists(path), path
        with bpy.data.libraries.load(path) as (src, dst):
            dst.objects = [n for n in src.objects if n.startswith(name + "__")]
        _protos[name] = list(dst.objects)
        assert _protos[name], name
    return _protos[name]


def frame(loc, yaw=0.0, sx=1.0, s=1.0):
    """Placement matrix (metres): studs location, yaw (deg), scale sx along local X (and uniform s)."""
    return (Matrix.Translation(Vector(loc) * S) @ Matrix.Rotation(math.radians(yaw), 4, "Z")
            @ Matrix.Diagonal((sx * s, s, s, 1.0)))


def put(name, mw):
    out = []
    for o in load(name):
        c = o.copy()
        bpy.context.scene.collection.objects.link(c)
        c.matrix_world = mw @ o.matrix_world
        out.append(c)
    return out


def pod_at(hook_world):
    """L2_HangingPod hung by its top centre at hook_world (studs)."""
    protos = load("L2_HangingPod")
    pts = [o.matrix_world @ Vector(c) for o in protos for c in o.bound_box]
    piv = Vector(((min(p.x for p in pts) + max(p.x for p in pts)) / 2, (min(p.y for p in pts) + max(p.y for p in pts)) / 2,
                  max(p.z for p in pts)))
    mw = Matrix.Translation(Vector(hook_world) * S - piv * POD_SCALE) @ Matrix.Diagonal((POD_SCALE,) * 3 + (1,))
    return put("L2_HangingPod", mw)


def _flat(ob, hexc, gain=True):
    me = ob.data
    for m in list(me.materials):
        bpy.data.materials.remove(m)
    me.materials.clear()
    a = me.color_attributes.new(C.VC_ATTR, "FLOAT_COLOR", "CORNER")
    c = [int(hexc[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    nm = ob.get("l2_material")
    g = M.SPEC.get(nm, {}).get("vc_gain", [1, 1, 1]) if gain else [1, 1, 1]
    for d in a.data:
        d.color = (min(c[0] * g[0], 1), min(c[1] * g[1], 1), min(c[2] * g[2], 1), 1)


def part(name, lo, hi, mat, hexc):
    """A plain textured Roblox Part: box with flat colour (Part.Color) under MaterialVariant `mat`."""
    ob = C._box_obj(name, tuple(C.s(v) for v in lo), tuple(C.s(v) for v in hi), "#FFFFFF")
    ob["l2_material"] = mat
    _flat(ob, hexc)
    M.preview([ob])
    return ob


def cylinder(name, c, r, z0, z1, mat, hexc, seg=20):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=C.s(r), radius2=C.s(r), depth=C.s(z1 - z0))
    for v in bm.verts:
        v.co += Vector((C.s(c[0]), C.s(c[1]), C.s((z0 + z1) / 2)))
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob["l2_material"] = mat
    _flat(ob, hexc)
    M.preview([ob])
    return ob


def water(name, lo, hi):
    """Aqua (not Neon) pool Part with the Skywater_Caustic Texture on top at 16 studs per tile."""
    ob = C._box_obj(name, tuple(C.s(v) for v in lo), tuple(C.s(v) for v in hi), AQUA)
    M.box_uv(ob, 16)
    m = ob.data.materials[0]
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    uvn = nt.nodes.new("ShaderNodeUVMap")
    uvn.uv_map = "BoxUV"
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = bpy.data.images.load(os.path.join(TEX, "Skywater_Caustic.png"), check_existing=True)
    nt.links.new(uvn.outputs["UV"], t.inputs["Vector"])
    mx = nt.nodes.new("ShaderNodeMix")
    mx.data_type = "RGBA"
    mx.inputs[6].default_value = (*C.hex_to_linear(AQUA), 1)
    nt.links.new(t.outputs["Alpha"], mx.inputs["Factor"])
    nt.links.new(t.outputs["Color"], mx.inputs[7])
    nt.links.new(mx.outputs[2], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.25
    return ob


def dummy(at):
    x, y, z = at
    parts = [((-1, -0.5, 0), (-0.05, 0.5, 2)), ((0.05, -0.5, 0), (1, 0.5, 2)), ((-1, -0.5, 2), (1, 0.5, 4)),
             ((-0.5, -0.5, 4), (0.5, 0.5, 5)), ((-2, -0.5, 2), (-1, 0.5, 4)), ((1, -0.5, 2), (2, 0.5, 4))]
    return [C._box_obj(f"_Dummy{i}", (C.s(x + a[0]), C.s(y + a[1]), C.s(z + a[2])), (C.s(x + b[0]), C.s(y + b[1]), C.s(z + b[2])),
                       "#9A9AA2") for i, (a, b) in enumerate(parts)]


def walls(x0, x1, y0, y1):
    """The four edges walked with the outside on local -Y: (start, end, yaw). Front (-Y) first."""
    return [((x0, y0), (x1, y0), 0.0), ((x1, y0), (x1, y1), 90.0), ((x1, y1), (x0, y1), 180.0), ((x0, y1), (x0, y0), 270.0)]


def along(p0, p1, t):
    return (p0[0] + (p1[0] - p0[0]) * t, p0[1] + (p1[1] - p0[1]) * t)


# ---------------------------------------------------------------- block
BW, BD, BH = 16.0, 66.0, 35.0
Y0 = BH + 0.05            # roof plane = flagstone top; coping top flush (0.05 over the Part top: no coplanar faces)
COPE_BOT = Y0 - 1.44


def block():
    C.reset()
    _protos.clear()
    x0, x1, y0, y1 = -BW / 2, BW / 2, -BD / 2, BD / 2
    objs = [part("Body", (x0, y0, 0), (x1, y1, BH), "Stucco", "#EBC4B0"),
            part("Roof", (x0 + 1.15, y0 + 1.15, BH), (x1 - 1.15, y1 - 1.15, Y0), "Flagstone", "#EFD3C1")]
    for p0, p1, yaw in walls(x0, x1, y0, y1):
        L = math.dist(p0, p1)
        n = max(1, round((L - 2.4) / 12))
        sc = (L - 2.4) / (n * 12)
        for i in range(n):                                     # coping runs between the corners
            q = along(p0, p1, (1.2 + i * 12 * sc) / L)
            objs += put("L2_KR_Coping_12", frame((q[0], q[1], Y0), yaw, sc))
        objs += put("L2_KR_Coping_Corner", frame((p1[0], p1[1], Y0), yaw))
        for k in range(3):                                     # quoin stack under the coping
            put("L2_KR_Quoin_12", frame((p1[0], p1[1], COPE_BOT - 36 + 12 * k), yaw))   # buried 1.8: not in objs (ground)
        n = max(1, round(L / 12))
        for i in range(n):                                     # lavender foot course
            q = along(p0, p1, (i + 0.5) / n)
            objs += put("L2_FootSkirt_A", frame((q[0], q[1], 0.0), yaw, L / n / 12))
    # stick-ons: front wall (yaw 0, wall y = y0) and the long east wall (yaw 90, wall x = x1)
    objs += put("L2_KR_Window", frame((0.0, y0, 22.5), 0))
    for y in (-19.0, 13.0):
        objs += put("L2_KR_Window", frame((x1, y, 22.5), 90))
    objs += put("L2_KR_Door", frame((x1, -3.0, 0.0), 90))
    for y in (-9.6, 3.6):
        mw = frame((x1, y, 9.6), 90)
        objs += put("L2_KR_LampBracket", mw)
        objs += pod_at((mw @ (HOOK * S)) / S)
    objs += put("L2_VineDrape_A", frame((x1, 24.0, COPE_BOT - 7.85 + 0.45), 90))
    objs += put("L2_VineDrape_A", frame((-4.2, y0, COPE_BOT - 7.85 + 0.45), 0))
    dum = dummy((0.0, -24.0, Y0))
    corner = (x1, y0)
    eye = (corner[0] + 30 * math.sin(math.radians(50)), corner[1] - 30 * math.cos(math.radians(50)))
    shot(os.path.join(OUT, "mockup_block.png"), objs + dum, (eye[0], eye[1], 24.0), (2.0, -18.0, 19.0), lens=20)
    shot(os.path.join(OUT, "mockup_block_ground.png"), objs + dum, (eye[0], eye[1], 6.0), (3.0, -20.0, 17.0), lens=16)


# ---------------------------------------------------------------- deck
DW, DD, DT = 16.0, 22.0, 2.0
POST_H, FOOT_H, CAP_H = 24.0, 2.4, 3.4
UNDER = FOOT_H + POST_H + CAP_H        # deck underside
TOP = UNDER + DT


def deck():
    C.reset()
    _protos.clear()
    x0, x1, y0, y1 = -DW / 2, DW / 2, -DD / 2, DD / 2
    objs = [part("Deck", (x0, y0, UNDER), (x1, y1, TOP), "Planks", "#A0623D"),
            cylinder("Post", (0, 0), 1.7, FOOT_H, FOOT_H + POST_H, "Bark", "#8A5236"),
            water("Pool", (-22, -22, -0.5), (22, 22, 0.35)),
            part("KerbE", (22, -23.5, -0.5), (23.5, 22, 1.3), "StoneFace", "#E6BFB0"),
            part("KerbN", (-22, 22, -0.5), (23.5, 23.5, 1.3), "StoneFace", "#E6BFB0")]
    objs += put("L2_KR_PierFoot", frame((0, 0, 0)))
    objs += put("L2_KR_PierCapital", frame((0, 0, UNDER)))
    for p0, p1, yaw in walls(x0, x1, y0, y1):
        L = math.dist(p0, p1)
        n = max(1, round(L / 12))
        for i in range(n):
            q = along(p0, p1, i / n)
            objs += put("L2_KR_DeckEdge_12", frame((q[0], q[1], TOP), yaw, L / n / 12))
        if yaw in (0.0, 180.0):                                 # scrolls end the front and back beams
            out = (math.sin(math.radians(yaw)), -math.cos(math.radians(yaw)))
            objs += put("L2_KR_DeckScroll", frame((p1[0], p1[1], TOP), yaw))
            objs += put("L2_KR_DeckScroll", frame((p0[0] + out[0], p0[1] + out[1], TOP), yaw + 180))
    dum = dummy((-2.0, -5.0, TOP))
    corner = (x1, y0)
    eye = (corner[0] + 30 * math.sin(math.radians(50)), corner[1] - 30 * math.cos(math.radians(50)))
    shot(os.path.join(OUT, "mockup_deck.png"), objs + dum, (eye[0], eye[1], TOP + 5.0), (0.0, -2.0, TOP - 8.0), lens=20)
    shot(os.path.join(OUT, "mockup_deck_ground.png"), objs + dum, (eye[0], eye[1], 6.0), (0.0, 0.0, 15.0), lens=16)


def caustic():
    C.reset()
    w = water("Tile2x2", (-16, -16, -0.5), (16, 16, 0.0))
    dum = dummy((0, 0, 0))
    M.render_beauty(os.path.join(OUT, "caustic_tile_2x2.png"), [w] + dum, view=(20, 55), char=False, size=(1024, 1024),
                    margin=1.0)
    print("[render] caustic_tile_2x2.png")


def compose():
    code = r"""
import sys
from PIL import Image, ImageDraw, ImageFont
out, kr1, a, b = sys.argv[1:5]
H = 620
ims = [Image.open(p).convert('RGB') for p in (kr1, a, b)]
ims = [im.resize((round(im.width * H / im.height), H)) for im in ims]
W = sum(im.width for im in ims)
sheet = Image.new('RGB', (W, H + 40), (40, 36, 52))
d = ImageDraw.Draw(sheet)
try:
    f = ImageFont.truetype('arial.ttf', 22)
except Exception:
    f = ImageFont.load_default()
x = 0
for im, label in zip(ims, ('KR1 paintover (target)', 'mockup_block (Blender)', 'mockup_deck (Blender)')):
    sheet.paste(im, (x, 40))
    d.text((x + 10, 8), label, fill=(240, 232, 220), font=f)
    x += im.width
sheet.save(out)
print('wrote', out)
"""
    kr1 = os.path.join(C.ROOT, "docs", "art-revamp2", "refs", "key", "KR1_kiterun_start_paintover_r1.png")
    subprocess.run(["python", "-c", code, os.path.join(OUT, "mockup_vs_KR1.png"), kr1,
                    os.path.join(OUT, "mockup_block.png"), os.path.join(OUT, "mockup_deck.png")], check=True)


ONLY = os.environ.get("KR_MOCK", "block,deck,caustic,compose").split(",")
os.makedirs(OUT, exist_ok=True)
for key, fn in (("block", block), ("deck", deck), ("caustic", caustic), ("compose", compose)):
    if key in ONLY:
        fn()
