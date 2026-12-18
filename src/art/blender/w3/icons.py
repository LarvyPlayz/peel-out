"""UI icons and cut-outs, rendered from the game's own models so the interface is made of the same stuff as the world.
blender -b --factory-startup -P src/art/blender/w3/icons.py   -> export/icons/*.png (sticker style: fat ink outline, transparent)."""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import peel, nana, props
from props import sheetpoly, RED, MUST, TEAL, WHITE, NAVY, CREAM, PINK, MINT, CORAL

OUTDIR = os.path.join(OUT, "icons")


def shopbag(a):
    a.add(box((6, 6.4, 3), .5, 2), "Plain", "#FF4F8B", T((0, 3.2, 0)))
    a.add(box((6.3, 1.5, 3.3), .4, 2), "Plain", "#FF86B2", T((0, 6, 0)))
    for z in (-1, 1):
        a.tube(spline([(-1.6, 6.2, z), (-1.5, 8.2, z), (0, 9.2, z), (1.5, 8.2, z), (1.6, 6.2, z)], 18), .34, "Plain", "#FFE27A", sides=9)
    a.tube([(1.5 * math.cos(math.radians(q)), 3.6 + 1.3 * math.sin(math.radians(q)), -1.75) for q in range(200, 345, 10)], [.1, .5, .62, .5, .1], "Plain", "#FFD01F", sides=10)


def globe(a):
    a.ball((0, 4, 0), 3.4, "Plain", "#2FA8FF", sub=4)
    for c, r in (((-1.4, 5.6, -2.4), (1.5, 1.1, 1)), ((1.5, 3.6, -2.7), (1.3, 1.6, .9)), ((-1.9, 2.6, -2.2), (1, .8, .8)), ((.6, 6.9, -1.4), (1.4, .7, 1))):
        a.ball(c, r, "Plain", "#5FDB6B", sub=3)
    m = T((0, 4, 0), (14, 0, -18))
    a.add(tube([(5.6 * math.cos(2 * math.pi * k / 60), 0, 5.6 * math.sin(2 * math.pi * k / 60)) for k in range(60)], .55, 8, closed=True, flat=.4), "Plain", "#FFC63D", m)


def quest(a):
    a.add(box((6.4, 8.4, .9), .5, 3), "Plain", "#B9713C", T((0, 4.4, .4)))
    a.add(box((5.4, 7.2, .5), .25, 3), "Plain", "#FFFBF2", T((0, 4.2, -.3)))
    a.add(box((3, 1.4, 1), .35), "Plain", "#FFC63D", T((0, 8.2, -.4)))
    for i, c in enumerate(("#2FC46B", "#2FC46B", "#D5CFE4")):
        y = 6.2 - i * 2
        a.add(box((1.2, 1.2, .4), .2), "Plain", c, T((-1.7, y, -.7)), grad=0)
        a.add(box((2.6, .6, .3), .15), "Plain", "#A79BC8", T((.9, y, -.6)), grad=0)
        if i < 2:
            a.tube([(-2.05, y, -1), (-1.8, y - .3, -1), (-1.3, y + .35, -1)], .13, "Plain", "#FFFFFF", sides=6, grad=0)


def gear(a):
    from star import gearmesh
    m = T((0, 4, 0), (90, 0, 0))
    a.add(gearmesh(3.6, 9, 1.8), "Plain", "#B9C4DA", m, sharp=30)
    a.add(lathe([(0, -1.2), (1.9, -1.2), (1.9, 1.2), (0, 1.2)], 30), "Plain", "#7E8CAB", m, sharp=40)
    a.add(lathe([(0, -1.35), (1.1, -1.35), (1.1, 1.35), (0, 1.35)], 30), "Plain", "#2B2444", m, sharp=40)


def finder(a):
    m = T((0, 5.4, 0), (90, 0, 0))
    a.add(tube([(3 * math.cos(2 * math.pi * k / 40), 0, 3 * math.sin(2 * math.pi * k / 40)) for k in range(40)], .62, 10, closed=True), "Plain", "#8A4DFF", m)
    a.add(lathe([(0, -.1), (2.6, -.1), (2.6, .1), (0, .1)], 40), "Plain", "#C9F6FF", m, grad=0, glow=True)
    a.tube([(2.2, 3.2, 0), (4.6, .6, 0)], [.6, .85], "Plain", "#FFC63D", sides=12)
    a.tube([(1.6 * math.cos(math.radians(q)), 5.9 + 1.35 * math.sin(math.radians(q)), -.7) for q in range(200, 345, 10)], [.1, .55, .68, .55, .1], "Plain", "#FFD01F", sides=10)


def trophy(a):
    a.lathe([(0, 0), (2, 0), (2, .9), (1, 1.4), (.6, 2.4), (.7, 3), (2, 4), (2.6, 5.6), (2.7, 7.4), (2.4, 7.5), (2, 5.8), (0, 4.6)], "Plain", "#FFC928", seg=36, sharp=40)
    for s in (-1, 1):
        a.tube(spline([(s * 2.5, 6.8, 0), (s * 4, 6.6, 0), (s * 3.9, 5, 0), (s * 2, 4.2, 0)], 14), .32, "Plain", "#FFB300", sides=8)
    a.add(box((3.4, 1.2, 3.4), .2), "Plain", "#5B3A8E", T((0, -.4, 0)))


def lock(a):
    a.add(box((5, 4.2, 2.2), .8, 2), "Plain", "#FFC63D", T((0, 2.2, 0)))
    a.tube(spline([(-1.6, 4, 0), (-1.6, 6, 0), (0, 7.3, 0), (1.6, 6, 0), (1.6, 4, 0)], 20), .52, "Plain", "#B9C4DA", sides=10)
    a.ball((0, 2.6, -1.1), (.7, .7, .3), "Plain", "#3B2160", sub=3)
    a.add(box((.5, 1.4, .4), .1), "Plain", "#3B2160", T((0, 1.6, -1.15)))


def cratebox(a):
    props.crate(a)
    b = len(a.parts)
    props.cratelid(a)
    for mat, bm, col, o in a.parts[b:]:
        bmesh.ops.transform(bm, matrix=T((0, 6.4, 3.5)), verts=bm.verts[:])


def whole(table, prefix, skip=()):
    def f(a):
        for k, fn in table.items():
            if k.startswith(prefix) and "Lids" not in k and "Fist" not in k and not any(s in k for s in skip):
                fn(a)
    return f


def drip(a):
    whole(nana.B, "N_", ("Head", "Flap"))(a)
    for k in ("X_HeadWhole", "X_Shades", "X_Chain", "X_Grill", "X_Puffer", "X_SleeveLeft", "X_SleeveRight", "X_Cap"):
        nana.B[k](a)


NT = dict(nana.TINT)
NDRIP = dict(NT, Shoe="#15151B", Trim="#FFC93C", Sock="#15151B", Jacket="#1B1B24", Hat="#15151B", Ice="#E8FBFF")
FACE = (.38, 1, .1)          # camera side, Blender axes: +y is the model's front
ICONS = {   # name: (builder, tint, camera, pixels)
    "Banana": (props.nana, {}, (.25, 1, .12), 256), "Crate": (cratebox, {}, (.45, 1, .35), 256), "Gift": (props.gift, {}, (.45, 1, .35), 256), "Shop": (shopbag, {}, (.35, 1, .12), 256),
    "Worlds": (globe, {}, (.0, 1, .12), 256), "Quests": (quest, {}, (.28, 1, .08), 256), "Settings": (gear, {}, (.25, 1, .12), 256), "Finder": (finder, {}, (.12, 1, .06), 256), "Trophy": (trophy, {}, (.2, 1, .14), 256),
    "Lock": (lock, {}, (.25, 1, .1), 256), "Skins": (peel.B["P_Head"], peel.TINT, FACE, 256),
    "Kevin": (whole(peel.B, "P_"), peel.TINT, (.3, 1, .05), 768), "Peel": (whole(nana.B, "N_"), NT, (.3, 1, .05), 768), "Drip": (drip, NDRIP, (.3, 1, .05), 768),
}


def main():
    os.makedirs(OUTDIR, exist_ok=True)
    for coll in (bpy.data.objects, bpy.data.meshes, bpy.data.materials):
        for it in list(coll):
            coll.remove(it)
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.eevee.taa_render_samples = 32
    sc.view_settings.view_transform = "Standard"
    sc.render.film_transparent = True
    sc.render.image_settings.file_format, sc.render.image_settings.color_mode = "PNG", "RGBA"
    w = bpy.data.worlds.new("w")
    w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value, bg.inputs["Strength"].default_value = (.8, .82, 1, 1), .95
    sc.world = w
    for d, e, c in (((.6, -.9, -.8), 3.4, (1, .95, .86)), ((-.8, .7, -.1), 2.2, (.7, .6, 1))):       # key from the front left, violet rim behind
        l = bpy.data.lights.new("s", "SUN")
        l.energy, l.color, l.angle = e, c, .08
        o = bpy.data.objects.new("s", l)
        o.rotation_euler = Vector(d).to_track_quat("-Z", "Y").to_euler()
        sc.collection.objects.link(o)
    cd = bpy.data.cameras.new("c")
    cd.lens, cd.clip_end = 85, 5000
    cam = bpy.data.objects.new("c", cd)
    sc.collection.objects.link(cam)
    sc.camera = cam
    for name, (fn, tint, d, px) in ICONS.items():
        if ONLY and name not in ONLY:
            continue
        a = Asset("I")
        fn(a)
        a.ground = False
        obs = a.finish()
        for o in obs:
            mat = o.name.split("__")[1]
            m = bpy.data.materials.new(mat)
            m.use_nodes = True
            nt = m.node_tree
            bs = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
            vc = nt.nodes.new("ShaderNodeVertexColor")
            vc.layer_name = "Col"
            gm = nt.nodes.new("ShaderNodeGamma")
            gm.inputs["Gamma"].default_value = 2.2
            mx = nt.nodes.new("ShaderNodeVectorMath")
            mx.operation = "MULTIPLY"
            mx.inputs[1].default_value = rgb(tint.get(mat, "#FFFFFF")) ** 2.2
            nt.links.new(vc.outputs["Color"], gm.inputs["Color"])
            nt.links.new(gm.outputs["Color"], mx.inputs[0])
            nt.links.new(mx.outputs[0], bs.inputs["Base Color"])
            bs.inputs["Roughness"].default_value = .42
            if mat == "Glow":
                nt.links.new(mx.outputs[0], bs.inputs["Emission Color"])
                bs.inputs["Emission Strength"].default_value = .8
            o.data.materials.clear()
            o.data.materials.append(m)
        P = np.array([o.matrix_world @ Vector(c) for o in obs for c in o.bound_box])
        c = Vector((P.min(0) + P.max(0)) / 2)
        d = Vector(d).normalized()
        q = (-d).to_track_quat("-Z", "Y")
        L = np.array([q.inverted() @ (Vector(p) - c) for p in P])
        span = max(np.abs(L[:, 0]).max(), np.abs(L[:, 1]).max()) * 1.16
        cam.location = c + d * (span * 2 * 85 / 36)
        cam.rotation_euler = q.to_euler()
        sc.render.resolution_x = sc.render.resolution_y = px
        sc.render.filepath = os.path.join(OUTDIR, name + ".png")
        bpy.ops.render.render(write_still=True)
        for o in obs:
            bpy.data.objects.remove(o)
        print("[asset]", name)


if __name__ == "__main__":
    main()
