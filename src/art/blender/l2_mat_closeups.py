"""Pass 9 close-ups (pass 8 also made clouds_closeup.png; that sheet is kept in pass8/) (reads the .blend copies l2_mat.run saves; run the asset scripts first):
  blossoms_closeup.png  L2_Blossom, the top of L2_Bush_A and a House_B window flower box, each about 6 studs across,
                        beside the S06_r1 blossom crop (the petals must carry the Petal texture)
  clouds_closeup.png    L2_Cloud_A whole and a 30-stud close crop of its crown, beside the S08_r1 cloud crop
    blender -b --factory-startup --python-exit-code 1 -P src/art/blender/l2_mat_closeups.py   # render tiles
    python src/art/blender/l2_mat_closeups.py                                                   # compose
-> docs/art-revamp2/shots/blender/pass8/ (+ assets/preview/lobby2/)"""
import os, sys, math, shutil

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
PASS9 = os.path.join(ROOT, "docs", "art-revamp2", "shots", "blender", "pass9")
KIT = os.path.join(ROOT, "docs", "art-revamp2", "refs", "kit")
PREV2 = os.path.join(ROOT, "assets", "preview", "lobby2")
TMP = os.path.join(PREV2, "_cu")
try:
    import bpy
except ImportError:
    bpy = None
if bpy:
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    from mathutils import Vector
    import common as C
    import l2_mat as M


def load(name):
    with bpy.data.libraries.load(os.path.join(M.BLEND, name + ".blend")) as (src, dst):
        dst.objects = [n for n in src.objects if n.startswith(name + "__")]
    for o in dst.objects:
        bpy.context.scene.collection.objects.link(o)
    return list(dst.objects)


def frame_box(c, half):
    """Hidden box object (studs centre, half extents) for render_beauty(frame=...)."""
    lo = [C.s(c[i] - half[i]) for i in range(3)]
    hi = [C.s(c[i] + half[i]) for i in range(3)]
    ob = C._box_obj("_Frame", lo, hi, "#000000")
    ob.hide_render = True
    return ob


def petal_islands(o):
    """Centres (studs) of the connected petal groups (one per blossom) of a __Petal part."""
    me = o.data
    parent = list(range(len(me.vertices)))

    def find(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i
    for e in me.edges:
        a, b = find(e.vertices[0]), find(e.vertices[1])
        parent[a] = b
    groups, nrm = {}, {}
    for v in me.vertices:
        groups.setdefault(find(v.index), []).append(v.co)
    for p in me.polygons:
        k = find(p.vertices[0])
        nrm[k] = nrm.get(k, Vector()) + p.normal * p.area
    return [sum(g, Vector()) / len(g) / C.STUD for g in groups.values()], [nrm[k].normalized() for k in groups]


def shot(path, objs, centre, half, view):
    """Beauty tile + a petal mask tile (<path>_m.png: Petal parts flat green, everything else as is) for measuring
    the rendered petal colour."""
    fr = frame_box(centre, half)
    M.render_beauty(path, objs, view=view, char=False, size=(800, 800), frame=fr)
    pet = [o for o in objs if o.get("l2_material") == "Petal"]
    if pet:
        g = bpy.data.materials.get("_mask") or C.material("_mask", "#000000")
        bsdf = next(n for n in g.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        bsdf.inputs["Emission Color"].default_value = (0, 1, 0, 1)
        bsdf.inputs["Emission Strength"].default_value = 5.0
        keep = [list(o.data.materials) for o in pet]
        for o in pet:
            o.data.materials.clear()
            o.data.materials.append(g)
        M.render_beauty(path[:-4] + "_m.png", objs, view=view, char=False, size=(800, 800), frame=fr)
        for o, ms in zip(pet, keep):
            o.data.materials.clear()
            for m in ms:
                o.data.materials.append(m)
    bpy.data.objects.remove(fr)


def clear():
    for o in list(bpy.context.scene.objects):
        bpy.data.objects.remove(o)


def front_patch(o, near=2.5, zmin=None):
    """Centroid (studs) of the vertices of part o within `near` studs of its front (-Y) face (above zmin)."""
    vs = [v.co / C.STUD for v in o.data.vertices if zmin is None or v.co.z / C.STUD > zmin]
    y0 = min(v.y for v in vs)
    sel = [v for v in vs if v.y < y0 + near]
    return sum(sel, Vector()) / len(sel)


def main():
    os.makedirs(TMP, exist_ok=True)
    # 1. L2_Blossom: the whole asset, 6 studs across
    clear()
    objs = load("L2_Blossom")
    pts = [o.matrix_world @ Vector(c) / C.STUD for o in objs for c in o.bound_box]
    ctr = sum(pts, Vector()) / len(pts)
    shot(os.path.join(TMP, "a.png"), objs, ctr, (3, 3, 2), (25, 40))
    # 2. Bush_A: frame on its most crowded blossom group
    clear()
    objs = load("L2_Bush_A")
    pet = next(o for o in objs if o["l2_material"] == "Petal")
    cs, _ = petal_islands(pet)
    best = max(cs, key=lambda c: (sum(1 for d in cs if (d - c).length < 3.5), c.z))
    shot(os.path.join(TMP, "b.png"), objs, best, (3, 3, 2), (25, 30))
    # 3. House_B window flower box, seen along its facing
    clear()
    objs = load("L2_House_B")
    pet = next(o for o in objs if o["l2_material"] == "Petal")
    cs, ns = petal_islands(pet)
    i = max(range(len(cs)), key=lambda i: sum(1 for d in cs if (d - cs[i]).length < 4.0 and abs(d.z - cs[i].z) < 1.0))
    mates = [j for j in range(len(cs)) if (cs[j] - cs[i]).length < 4.0 and abs(cs[j].z - cs[i].z) < 1.0]
    ctr = sum((cs[j] for j in mates), Vector()) / len(mates)
    n = sum((ns[j] for j in mates), Vector())
    az = math.degrees(math.atan2(n.x, -n.y))   # render_beauty camera dir (sin az, -cos az): look along the facing
    shot(os.path.join(TMP, "c.png"), objs, ctr + Vector((0, 0, -0.6)), (3, 3, 3), (az + 12, 12))
    # 4. Tree_B: its highest blossom, seen along its facing
    clear()
    objs = load("L2_Tree_B")
    pet = next(o for o in objs if o["l2_material"] == "Petal")
    cs, ns = petal_islands(pet)
    i = max(range(len(cs)), key=lambda i: cs[i].z - 3 * cs[i].y / 10)
    mates = [j for j in range(len(cs)) if (cs[j] - cs[i]).length < 2.0]
    ctr = sum((cs[j] for j in mates), Vector()) / len(mates)
    n = sum((ns[j] for j in mates), Vector())
    shot(os.path.join(TMP, "d.png"), objs, ctr, (3, 3, 3), (math.degrees(math.atan2(n.x, -n.y)), 20))
    # leaves: LeafPlant_A, Bush_A, Palm_A, each about 8 studs across on a front leaf
    for f, name, zfrac, hw in (("la", "L2_LeafPlant_A", 0.3, 4), ("lb", "L2_Bush_A", 0.3, 2.2), ("lc", "L2_Palm_A", 0.75, 4)):
        clear()
        objs = load(name)
        leaf = next(o for o in objs if o["l2_material"] == "Leaf")
        zs = [v.co.z / C.STUD for v in leaf.data.vertices]
        p = front_patch(leaf, zmin=min(zs) + zfrac * (max(zs) - min(zs)))
        shot(os.path.join(TMP, f + ".png"), objs, p, (hw, hw, hw), (20, 25))
    print("rendered", TMP)


def compose():
    from PIL import Image, ImageDraw, ImageFont
    W = 560
    font = ImageFont.load_default(size=22)

    import numpy as np
    stats = {}

    def petal_mean(f):
        mp = os.path.join(TMP, f + "_m.png")
        if not os.path.exists(mp):
            return None
        a = np.asarray(Image.open(os.path.join(TMP, f + ".png")).convert("RGB")).astype(float)
        m = np.asarray(Image.open(mp).convert("RGB")).astype(float)
        sel = (m[..., 1] > 200) & (m[..., 0] < 120) & (m[..., 2] < 120)
        if sel.sum() < 50:   # no petals in this tile (leaf shots)
            return None
        px = a[sel]
        lit = px[px.sum(1) >= np.median(px.sum(1))]   # the lit half: what the eye reads as "the colour"
        return ["#%02X%02X%02X" % tuple(int(round(v)) for v in q.mean(0)) for q in (px, lit)] + [int(sel.sum())]

    def sheet(tiles, ref, crop, label, out):
        ref = Image.open(os.path.join(KIT, ref)).convert("RGB").crop(crop)
        rw = W * 2
        ref = ref.resize((rw, round(ref.height * rw / ref.width)), Image.LANCZOS)
        im = Image.new("RGB", (W * len(tiles), W + 90 + ref.height), (238, 230, 234))
        dr = ImageDraw.Draw(im)
        for i, (f, lab) in enumerate(tiles):
            im.paste(Image.open(os.path.join(TMP, f + ".png")).convert("RGB").resize((W, W)), (i * W, 50))
            dr.text((i * W + 10, 12), lab, fill=(60, 40, 64), font=font)
            pm = petal_mean(f) if out.startswith("blossoms") else None
            if pm:
                stats[lab] = pm
                dr.rectangle((i * W + W - 150, 60, i * W + W - 90, 120), fill=pm[0])
                dr.rectangle((i * W + W - 80, 60, i * W + W - 20, 120), fill=pm[1])
                dr.text((i * W + W - 150, 124), "petals: all | lit half", fill=(60, 40, 64), font=ImageFont.load_default(size=13))
        dr.text((10, W + 58), label, fill=(60, 40, 64), font=font)
        im.paste(ref, (0, W + 90))
        im.save(os.path.join(PASS9, out))
        shutil.copy(os.path.join(PASS9, out), os.path.join(PREV2, out))
    os.makedirs(PASS9, exist_ok=True)
    sheet((("a", "L2_Blossom (6 studs)"), ("b", "L2_Bush_A blossoms (6)"), ("c", "House_B flower box (6)"),
           ("d", "L2_Tree_B blossom (6)")), "S06_foliage_kit_r1.png", (150, 55, 660, 205),
          "target: S06_r1 row 1 blossoms", "blossoms_closeup.png")
    sheet((("la", "L2_LeafPlant_A leaf (8 studs)"), ("lb", "L2_Bush_A leaves (4.4)"), ("lc", "L2_Palm_A leaf (8)")),
          "S06_foliage_kit_r1.png", (150, 750, 570, 950), "target: S06_r1 row 4 leaf close-up", "leaves_closeup.png")
    shutil.rmtree(TMP)
    import json
    json.dump(stats, open(os.path.join(PASS9, "blossom_petal_colour.json"), "w"), indent=1)
    print("rendered petal colour (all, lit half, px):", stats)
    print("wrote blossoms_closeup.png, leaves_closeup.png in", PASS9)


if bpy:
    main()
else:
    compose()
