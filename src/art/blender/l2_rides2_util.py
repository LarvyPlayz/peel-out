"""Pass 16 (Kite Run 2.0 rides, asset card docs/art-revamp2/assets/KiteRunRides2.md): helpers on top of l2_rides_util
(same timber family, finish, run). Adds: closed cloth slabs from a point grid, mirror / rotate copies (symmetry built in,
not eyeballed), pass-16 render helpers (six-view sheets, hand-placed camera). Edits nothing shared: renders are pointed at
pass16 by setting R.PASS here (l2_rides_util.run reads it at call time).
Axes: Blender studs (x, y, z) = Roblox (x, -z, y)."""
import os, sys, math, json, subprocess, tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Vector, Matrix
import common as C
import l2_mat as M
import l2_stone_util as SU
import l2_rides_util as R

PASS = os.path.join(C.ROOT, "docs", "art-revamp2", "shots", "blender", "pass18")
R.PASS = PASS


def slab(bm, P, th, mat, tag=True):
    """Closed cloth slab through the point grid P[i][j] (studs, i along, j across): both faces offset +-th/2 along the
    surface normal, border walls closed (the Roblox importer ignores double-sided, so cloth must have two real sides)."""
    ni, nj = len(P), len(P[0])
    P = [[Vector(p) for p in row] for row in P]

    def nrm(i, j):
        du = P[min(i + 1, ni - 1)][j] - P[max(i - 1, 0)][j]
        dv = P[i][min(j + 1, nj - 1)] - P[i][max(j - 1, 0)]
        n = du.cross(dv)
        return n.normalized() if n.length > 1e-9 else Vector((0, 0, 1))
    sub = bmesh.new()
    top = [[sub.verts.new((P[i][j] + nrm(i, j) * th / 2) * C.STUD) for j in range(nj)] for i in range(ni)]
    bot = [[sub.verts.new((P[i][j] - nrm(i, j) * th / 2) * C.STUD) for j in range(nj)] for i in range(ni)]
    for i in range(ni - 1):
        for j in range(nj - 1):
            sub.faces.new((top[i][j], top[i + 1][j], top[i + 1][j + 1], top[i][j + 1]))
            sub.faces.new((bot[i][j + 1], bot[i + 1][j + 1], bot[i + 1][j], bot[i][j]))
    rim = [(i, 0) for i in range(ni)] + [(ni - 1, j) for j in range(1, nj)] + \
          [(i, nj - 1) for i in range(ni - 2, -1, -1)] + [(0, j) for j in range(nj - 2, 0, -1)]
    for k in range(len(rim)):
        (a, b), (c, d) = rim[k], rim[(k + 1) % len(rim)]
        sub.faces.new((top[a][b], bot[a][b], bot[c][d], top[c][d]))
    bmesh.ops.recalc_face_normals(sub, faces=sub.faces[:])
    SU.merge(bm, sub, mat, tag)


def copy_into(bm, sub, mats):
    """Append sub (a built bmesh, materials + tags already stamped) once per 4x4 matrix in `mats` (studs); a matrix
    with negative determinant (a mirror) gets its faces reversed. Frees sub."""
    SU._tag_layer(bm)
    me = bpy.data.meshes.new("_copy")
    sub.to_mesh(me)
    sub.free()
    for m in mats:
        t = bmesh.new()
        t.from_mesh(me)
        S = Matrix.Diagonal((C.STUD,) * 3 + (1,))
        bmesh.ops.transform(t, matrix=S @ m @ S.inverted(), verts=t.verts[:])
        if m.determinant() < 0:
            bmesh.ops.reverse_faces(t, faces=t.faces[:])
        out = bpy.data.meshes.new("_copy_out")       # never write back into `me`: every copy starts from the original
        t.to_mesh(out)
        bm.from_mesh(out)
        t.free()
        bpy.data.meshes.remove(out)
    bpy.data.meshes.remove(me)


def mirror_x(bm, side):
    """Build one side, get both: side + its mirror across x = 0."""
    copy_into(bm, side, [Matrix.Identity(4), Matrix.Diagonal((-1, 1, 1, 1))])


def rot_x(bm, quarter, n=4):
    """n-fold copies of `quarter` about the X axis (the wheel axle)."""
    copy_into(bm, quarter, [Matrix.Rotation(2 * math.pi * k / n, 4, "X") for k in range(n)])


GRAB_L, GRAB_R = 3.2, 0.3          # pass 18: every ride's grab = the kite's bar (3.2 long, dia 0.6, solid teal, bronze caps 0.8)


def grab_bar(bm, centre, axis="x", ties=1.3, ridges=True):
    """The one grab: L2_GlideKite's bar (solid teal Peel + teal ramp between two bronze end caps dia 0.8, grip + caps =
    3.2) centred at `centre` (studs) along `axis` ('x' | 'y'). ties: x of the two cream rope ties round the grip (None =
    no ties). ridges=False: plain grip, no tape ridges (saves ~130 tris, for the 4-bar wheel). Built along X, copied in
    by copy_into (materials kept)."""
    sub = bmesh.new()
    tape = []
    n = 10 if ridges else 1
    for i in range(n + 1):
        x = -(GRAB_L / 2 - 0.16) + (GRAB_L - 0.32) * i / n
        r = GRAB_R + (0.025 if i % 2 else 0.0)
        tape.append([(x, r * math.sin(a), r * math.cos(a)) for a in [math.pi / 4 * k + math.pi / 8 for k in range(8)]])
    SU.loft(sub, tape, bevel=0.0, mat=R.TEALC)
    for sx in (-1, 1):
        R.lathe_at(sub, [(0, 0), (0.4, 0), (0.4, 0.1 * sx), (0.28, 0.15 * sx), (0, 0.16 * sx)], 8, R.BRZ,
                   centre=(sx * (GRAB_L / 2 - 0.16), 0, 0), axis="x")
        if ties is not None:
            R.ring(sub, (sx * ties, 0, 0), 0.38, 0.09, R.ROPE, axis="x", seg=8, sides=4)
    rot = Matrix.Identity(4) if axis == "x" else Matrix.Rotation(math.pi / 2, 4, "Z")
    copy_into(bm, sub, [Matrix.Translation(Vector(centre)) @ rot])


def foot(bm, rng, w_plinth, w_foot, h_plinth, h_foot, x=0.0, y=0.0, seg=12, round_=True):
    """Kit foot: lavender-shaded stone plinth (STONE, wide, low) under a pink stone foot (STONE) -- the RibbonPost two
    tiers, round (lathe) or square (box)."""
    if round_:
        off = lambda p, k, i: p + Vector((C.s(x), C.s(y), 0))
        SU.lathe(bm, [(0, 0), (w_plinth / 2, 0), (w_plinth / 2 + 0.05, h_plinth * 0.6), (w_plinth / 2 - 0.2, h_plinth),
                      (0, h_plinth)], seg, mat=R.STONE, phase=math.pi / seg, warp=off)
        SU.lathe(bm, [(0, h_plinth - 0.04), (w_foot / 2, h_plinth - 0.04), (w_foot / 2 + 0.03, h_foot - 0.25),
                      (w_foot / 2 - 0.2, h_foot), (0, h_foot)], seg, mat=R.HSTONE, phase=math.pi / seg, warp=off)
    else:
        SU.box(bm, x - w_plinth / 2, x + w_plinth / 2, y - w_plinth / 2, y + w_plinth / 2, 0, h_plinth, bevel=0.3, seg=2,
               mat=R.STONE, chips=1, rng=rng)
        SU.box(bm, x - w_foot / 2, x + w_foot / 2, y - w_foot / 2, y + w_foot / 2, h_plinth - 0.05, h_foot, bevel=0.25,
               mat=R.HSTONE, chips=1, rng=rng)


# ---------------------------------------------------------------- renders
def dummy(at=(0, 0, 0), hanging=False):
    """Grey 5-stud block character (the render_beauty dummy). at = feet centre (studs). hanging: arms straight up, so
    the hands are 6.0 above the feet (put the feet 6.0 under a bar to hang from it)."""
    x, y, z = at
    parts = [((-1, -0.5, 0), (-0.05, 0.5, 2)), ((0.05, -0.5, 0), (1, 0.5, 2)), ((-1, -0.5, 2), (1, 0.5, 4)),
             ((-0.5, -0.5, 4), (0.5, 0.5, 5))]
    parts += [((-2, -0.5, 4), (-1, 0.5, 6)), ((1, -0.5, 4), (2, 0.5, 6))] if hanging else \
             [((-2, -0.5, 2), (-1, 0.5, 4)), ((1, -0.5, 2), (2, 0.5, 4))]
    return [C._box_obj(f"_Dummy{i}", (C.s(x + a[0]), C.s(y + a[1]), C.s(z + a[2])), (C.s(x + b[0]), C.s(y + b[1]), C.s(z + b[2])),
                       "#9A9AA2") for i, (a, b) in enumerate(parts)]


def drop(objs):
    for o in objs:
        me = o.data
        bpy.data.objects.remove(o)
        for m in list(me.materials):
            bpy.data.materials.remove(m)
        bpy.data.meshes.remove(me)


_cam = {}


class _Render:
    def render(self, **kw):
        if _cam:
            cam = bpy.context.scene.camera
            cam.data.type, cam.data.lens, cam.data.clip_end = "PERSP", _cam["lens"], 3000
            cam.location = Vector(_cam["eye"]) * C.STUD
            cam.rotation_euler = (Vector(_cam["at"]) - Vector(_cam["eye"])).to_track_quat("-Z", "Y").to_euler()
        return bpy.ops.render.render(**kw)


class _Ops:
    def __getattr__(self, k):
        return _Render() if k == "render" else getattr(bpy.ops, k)


class _Bpy:
    def __getattr__(self, k):
        return _Ops() if k == "ops" else getattr(bpy, k)


M.bpy = _Bpy()        # only l2_mat sees the proxy; with _cam empty it renders exactly as before


def shot(path, objs, eye, at, lens=50, size=(1400, 900), view=(20, 16)):
    """Lantern-hour beauty (same lights as render_beauty `view`) with a hand-placed perspective camera (studs)."""
    _cam.update(eye=eye, at=at, lens=lens)
    try:
        M.render_beauty(path, objs, view=view, char=False, size=size)
    finally:
        _cam.clear()


def compose(rows, out, W=600, cols=None):
    """rows = [[title, [[png, label], ...]], ...] -> one labelled sheet (system python + PIL, as l2_rides_lineup)."""
    tmp = os.path.join(tempfile.gettempdir(), "rides16_spec.json")
    json.dump({"rows": rows, "out": out, "W": W, "cols": cols or max(len(r[1]) for r in rows)}, open(tmp, "w"))
    code = ("import json,sys\nfrom PIL import Image, ImageDraw, ImageFont\ns=json.load(open(sys.argv[1]))\n"
            "W,L,N=s['W'],40,s['cols']\nim=Image.new('RGB',(W*N,(W+L)*len(s['rows'])),(40,36,52))\nd=ImageDraw.Draw(im)\n"
            "try:\n f=ImageFont.truetype('arial.ttf',22)\nexcept Exception:\n f=ImageFont.load_default()\n"
            "for r,(g,row) in enumerate(s['rows']):\n for c,(p,v) in enumerate(row):\n"
            "  im.paste(Image.open(p).convert('RGB').resize((W,W)),(c*W,r*(W+L)+L))\n"
            "  d.text((c*W+10,r*(W+L)+8),(g+' - ' if g else '')+v,fill=(240,232,220),font=f)\n"
            "im.save(s['out'])\nprint('wrote',s['out'])\n")
    subprocess.run(["python", "-c", code, tmp], check=True)


def six_views(name, objs, views, extra=(), hang=None, stand=None):
    """Six-view sheet: views = [(label, (az, el))]; the grey dummy hangs at `hang` (feet point) or stands at `stand`."""
    tiles = os.path.join(tempfile.gettempdir(), "rides16_" + name)
    os.makedirs(tiles, exist_ok=True)
    dum = dummy(hang, hanging=True) if hang else dummy(stand) if stand else []
    row = []
    for label, v in views:
        p = os.path.join(tiles, f"{label.split()[0]}.png")
        M.render_beauty(p, list(objs) + dum, view=v, char=False, size=(720, 720), margin=1.1)
        row.append([p, label])
    drop(dum)
    out = os.path.join(PASS, name + "_6views.png")
    compose([["", row[:3]], ["", row[3:]]], out)
    return out
