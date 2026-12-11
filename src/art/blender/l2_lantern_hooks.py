"""Pass 6 lantern hooks (living-world.md, Sway): fit + check every hook in docs/art-revamp2/lantern-hooks.json and render
the check sheet. Run the asset scripts first (they write the hooks), then:
    blender -b --factory-startup --python-exit-code 1 -P src/art/blender/l2_lantern_hooks.py   # fit, json, tiles
    python src/art/blender/l2_lantern_hooks.py                                                  # compose the sheet
Fit: the pod is L2_HangingPod stretched to the brief's 3 x 5 x 3 studs at scale 1 (pivot = its top centre). Starting at
each hook's size-matched target scale and stepping down to 0.6, the first scale whose pod, at rest and tilted 6 deg
toward 8 directions about the hook, keeps >= 0.3 studs from the asset (its own hook ring and the pod's top ring
excepted) and from the ground is kept. clear_below = free drop under the hook (asset or ground at Z 0).
Tiles: before (pass 5 .blend copies in BEFORE) and after (current .blend + a stand-in pod at every hook)."""
import os, sys, math, json

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
JSON = os.path.join(ROOT, "docs", "art-revamp2", "lantern-hooks.json")
TILES = os.path.join(ROOT, "assets", "preview", "lobby2", "hooks")
OUT = os.path.join(ROOT, "docs", "art-revamp2", "shots", "blender", "pass6", "lantern_hooks.png")
BEFORE = os.environ.get("HOOKS_BEFORE", "")       # folder of the pass 5 .blend copies (before tiles); empty = skip
NOMINAL = (3.0, 5.0)                               # pod studs across / tall at scale 1 (living-world brief)
GAP, SWING, MIN_SCALE = 0.3, 6.0, 0.6
# asset -> beauty views (az, el); frame = studs box (x0, x1, y0, y1, z0, z1) for long assets
VIEWS = {
    "L2_LanternPost": [(30, 15)], "L2_Bollard": [(30, 20)], "L2_Balustrade": [((30, 20), (8, 22, -8, 3, 0, 9))],
    "L2_GrandGate": [(25, 12)], "L2_SmallGate": [(25, 12)], "L2_MarketStall": [(35, 18)],
    "L2_House_A": [(35, 18)], "L2_House_B": [(35, 18), (215, 18)], "L2_House_C": [(35, 18), (215, 18)],
    "L2_YardTower": [(35, 18)],
}


def blender_main():
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import bpy, bmesh
    from mathutils import Vector, Matrix
    from mathutils.bvhtree import BVHTree
    import common as C
    import l2_mat as M
    U = 1 / C.STUD                                                   # metres -> studs

    def load(name, folder, loc=(0, 0, 0), scale=(1, 1, 1)):
        with bpy.data.libraries.load(os.path.join(folder, name + ".blend")) as (src, dst):
            dst.objects = [n for n in src.objects if n.startswith(name + "__")]
        out = []
        for o in dst.objects:
            o = o.copy()
            bpy.context.scene.collection.objects.link(o)
            o.location, o.scale = loc, scale
            out.append(o)
        bpy.context.view_layer.update()
        return out

    def mesh_studs(objs, sub=0):
        """(verts, polys, owner material per poly) in studs, world space; sub > 0 subdivides (denser sampling)."""
        V, P, own = [], [], []
        for o in objs:
            bm = bmesh.new()
            bm.from_mesh(o.data)
            if sub:
                bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=sub, use_grid_fill=True)
            bmesh.ops.triangulate(bm, faces=bm.faces[:])
            k = len(V)
            V += [o.matrix_world @ v.co * U for v in bm.verts]
            for f in bm.faces:
                P.append([k + v.index for v in f.verts])
                own.append(o.get("l2_material", o.name))
            bm.free()
        return V, P, own

    C.reset()
    pod_objs = load("L2_HangingPod", M.BLEND)
    pv, pp, _ = mesh_studs(pod_objs, sub=2)
    lo = Vector([min(v[i] for v in pv) for i in range(3)])
    hi = Vector([max(v[i] for v in pv) for i in range(3)])
    fx = fz = 1.0                                     # the real (enlarged) L2_HangingPod
    if os.environ.get("HOOKS_STAND_IN"):             # stand-in: stretch an old pod to the brief's 3 x 5
        fx, fz = NOMINAL[0] / max(hi.x - lo.x, hi.y - lo.y), NOMINAL[1] / (hi.z - lo.z)
    piv = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, hi.z))     # pod pivot: top centre (studs)
    keep = {i for i, v in enumerate(pv) if (piv.z - v.z) * fz > 1.0}  # skip the pod's own top ring (top 1 stud x scale)
    kpolys = [p for p in pp if all(j in keep for j in p)]
    print(f"[pod] current {hi.x - lo.x:.2f} x {hi.z - lo.z:.2f} studs -> scale x{fx:.3f} / z{fz:.3f}")
    tilts = [Matrix.Identity(3)] + [Matrix.Rotation(math.radians(SWING), 3, Vector((math.cos(a), math.sin(a), 0)))
                                    for a in [k * math.pi / 4 for k in range(8)]]

    with open(JSON) as f:
        hooks = json.load(f)

    def gap_at(tree, av, own, h, s):
        """Smallest gap (studs) between the scaled pod swung about hook h and the asset / ground, + what is nearest."""
        best, what = 1e9, ""
        S3 = Matrix.Diagonal((fx * s, fx * s, fz * s))
        for R in tilts:
            pts = [h + R @ (S3 @ (v - piv)) for v in pv]
            for i in keep:
                q = pts[i]
                if q.z < best:
                    best, what = q.z, "ground"
                hit = tree.find_nearest(q)
                if hit[0] is not None and (hit[0] - h).length > 0.75 and hit[3] < best:   # not our hook ring
                    best, what = hit[3], own[hit[2]]
            # asset points inside / near the pod surface (vertex sampling misses edges poking through big faces)
            ptree = BVHTree.FromPolygons(pts, kpolys)
            for v in av:
                if (v - h).length > 0.75 and (v - h).length < (hi.z - lo.z) * fz * s + 2:
                    hit = ptree.find_nearest(v)
                    if hit[0] is not None and hit[3] < best:
                        best, what = hit[3], "asset vertex"
        return best, what

    for name in VIEWS:
        C.reset()
        objs = load(name, M.BLEND)
        av, ap, own = mesh_studs(objs)
        tree = BVHTree.FromPolygons(av, ap)
        for e in hooks.get(name, []):
            h = Vector((e["pos"][0], -e["pos"][2], e["pos"][1]))
            target = e.get("target_scale", e["scale"])
            s, ok = target, False
            while True:
                g, what = gap_at(tree, av, own, h, s)
                if g >= GAP:
                    ok = True
                    break
                if s - 0.05 < MIN_SCALE - 1e-6:
                    break
                s = round(s - 0.05, 2)
            fit = None
            if not ok:   # for the note: the largest pod (below the 0.6 floor) that would clear
                for t in [round(MIN_SCALE - 0.05 * k, 2) for k in range(1, 9)]:
                    if gap_at(tree, av, own, h, t)[0] >= GAP:
                        fit = t
                        break
            hit = tree.ray_cast(h + Vector((0, 0, -0.9)), Vector((0, 0, -1)))
            below = (hit[3] + 0.9) if hit[0] is not None else h.z
            e.update(scale=s, target_scale=target, clear_below=round(below, 2), swing_gap=round(g, 2), ok=ok)
            e["note"] = "" if ok else (f"swinging pod at scale {s} comes within {g:.2f} studs of {what} (< {GAP}); "
                                       + (f"a pod fits only at scale <= {fit}" if fit else "no pod >= 0.2 fits"))
            print(f"[hook] {name}.{e['name']}: scale {s} (target {target}), gap {g:.2f} ({what}), clear_below "
                  f"{below:.2f}, {'OK' if ok else 'FAIL'}")
    with open(JSON, "w") as f:
        json.dump(hooks, f, indent=2)

    os.makedirs(TILES, exist_ok=True)
    for name, views in VIEWS.items():
        for vi, v in enumerate(views):
            view, box = (v if isinstance(v[0], tuple) else (v, None))
            for tag, folder in (("before", BEFORE), ("after", M.BLEND)):
                if not folder:
                    continue
                C.reset()
                objs = load(name, folder)
                if tag == "after":
                    for e in hooks.get(name, []):
                        s = e["scale"]
                        h = Vector((e["pos"][0], -e["pos"][2], e["pos"][1])) * C.STUD
                        S3 = Vector((fx * s, fx * s, fz * s))   # stretched about the pod origin: put its pivot on h
                        objs += load("L2_HangingPod", M.BLEND, loc=h - Vector(
                            [piv[i] * S3[i] * C.STUD for i in range(3)]), scale=tuple(S3))
                frame = None
                if box:
                    frame = C._box_obj("_Frame", (C.s(box[0]), C.s(box[2]), C.s(box[4])),
                                       (C.s(box[1]), C.s(box[3]), C.s(box[5])), "#000000")
                    frame.hide_render = True
                M.render_beauty(os.path.join(TILES, f"{name}_{vi}_{tag}.png"), objs, view=view, char=box is None,
                                size=(640, 640), frame=frame)


def compose():
    from PIL import Image, ImageDraw, ImageFont
    with open(JSON) as f:
        hooks = json.load(f)
    T, PAD, HDR = 640, 8, 34
    f1, f2 = ImageFont.load_default(size=22), ImageFont.load_default(size=17)
    cells = []
    for name, views in VIEWS.items():
        for vi in range(len(views)):
            pair = [os.path.join(TILES, f"{name}_{vi}_{t}.png") for t in ("before", "after")]
            cells.append((name, vi, [p for p in pair if os.path.exists(p)]))
    per_row = 2
    cw = 2 * T + PAD
    rows = [cells[i:i + per_row] for i in range(0, len(cells), per_row)]
    W = per_row * cw + (per_row + 1) * PAD * 3
    H = 60 + len(rows) * (T + HDR * 2 + PAD * 3)
    sheet = Image.new("RGB", (W, H), (236, 226, 230))
    d = ImageDraw.Draw(sheet)
    d.text((PAD * 3, 14), "Pass 6 lantern hooks: left = pass 5 (baked lantern), right = hook ring + the real L2_HangingPod "
           "(3 x 6.4 studs x scale) at every hook in lantern-hooks.json; fixed_glow assets keep the baked lantern", fill=(60, 40, 64), font=f1)
    for r, row in enumerate(rows):
        y = 60 + r * (T + HDR * 2 + PAD * 3)
        for c, (name, vi, ims) in enumerate(row):
            x = PAD * 3 + c * (cw + PAD * 3)
            d.text((x, y), f"{name}" + (f"  (view {vi + 1})" if len(VIEWS[name]) > 1 else ""), fill=(60, 40, 64), font=f1)
            for k, p in enumerate(ims):
                sheet.paste(Image.open(p).convert("RGB").resize((T, T)), (x + k * (T + PAD), y + HDR))
            hs = hooks.get(name, [])
            if name in hooks.get("fixed_glow", []):
                d.text((x, y + HDR + T + 6), "fixed_glow: baked lantern kept (GlowBreathe, no Sway)", fill=(60, 40, 64), font=f2)
                continue
            txt = "   ".join(f"{e['name']} s{e['scale']} gap {e.get('swing_gap', '?')} drop {e.get('clear_below', '?')}"
                           + ("" if e.get("ok", True) else " FAIL") for e in hs)
            d.text((x, y + HDR + T + 6), txt, fill=(150, 30, 60) if any(not e.get("ok", True) for e in hs) else (60, 40, 64),
                   font=f2)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    sheet.save(OUT)
    sheet.save(os.path.join(ROOT, "assets", "preview", "lobby2", "lantern_hooks.png"))
    print("wrote", OUT)


try:
    import bpy  # noqa: F401
    blender_main()
except ImportError:
    compose()
