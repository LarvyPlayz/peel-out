"""C1 colour calibration of the material system. For every material: one flat panel exactly one texture repeat wide,
vertex colour = its family's style.md mid hex (neutral ramp mid for materials that ship _Color), the l2_mat preview
shader + l2_mat.calibrate (vc_gain), rendered head-on under a uniform white world (no sun, Standard view) so a plain
panel shows its albedo. A control panel (same hex, no texture) measures the renderer's own bias.
    CAL_TAG=after <blender> -b --factory-startup --python-exit-code 1 -P src/art/blender/l2_mat_calibrate.py
Writes assets/preview/lobby2/calib/<tag>.json (+ one panel PNG per material); l2_mat_calibrate_sheet.py composes them."""
import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
import numpy as np
import common as C
import l2_mat as M

FAMILY_MID = {"Stucco": "#EBC4B0", "Ashlar": "#C99A72", "Flagstone": "#EBC4B0", "StoneFace": "#C99A72",
              "RoofTile": "#E0605A", "Planks": "#864F36", "Bark": "#A9685E", "Peel": "#F6CFA4", "PeelInner": "#E98BA0",
              "Leaf": "#6DB85C", "Rock": "#A47AA6", "Grass": "#7DB85A", "CanvasCoral": M.NEUTRAL[1],
              "CanvasTeal": M.NEUTRAL[1], "TealWood": M.NEUTRAL[1], "Bronze": "#8A5E3C", "Moss": "#7DB85A",
              "Petal": "#FF8FB8", "Cloud": "#F7BFC8"}
TAG = os.environ.get("CAL_TAG", "after")
OUT = os.path.join(M.PREV2, "calib")


def panel(name, spr, hexc, mat):
    bm = bmesh.new()
    h = C.s(spr) / 2
    bm.faces.new([bm.verts.new(p) for p in ((-h, 0, -h), (h, 0, -h), (h, 0, h), (-h, 0, h))])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    a = me.color_attributes.new(C.VC_ATTR, "FLOAT_COLOR", "CORNER")
    c = C._srgb(hexc)
    for d in a.data:
        d.color = (*c, 1.0)
    ob["l2_material"] = mat
    return ob


def render(ob, spr, path):
    sc = bpy.context.scene
    for o in sc.objects:
        o.hide_render = o is not ob and o.type == "MESH"
    sc.camera.data.ortho_scale = C.s(spr)
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(path)
    a = np.empty(im.size[0] * im.size[1] * 4, np.float32)
    im.pixels.foreach_get(a)
    bpy.data.images.remove(im)
    return [round(float(v) * 255, 1) for v in a.reshape(-1, 4)[:, :3].mean(0)]


def main():
    C.reset()
    sc = bpy.context.scene
    w = bpy.data.worlds.new("_cal")
    if w.node_tree is None:
        w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (1, 1, 1, 1)
    bg.inputs["Strength"].default_value = 1.0
    sc.world = w
    sc.render.engine = "BLENDER_EEVEE"
    sc.eevee.taa_render_samples = 16
    sc.render.resolution_x = sc.render.resolution_y = 192
    sc.view_settings.view_transform, sc.view_settings.look = "Standard", "None"
    cam = bpy.data.objects.new("_cam", bpy.data.cameras.new("_cam"))
    cam.data.type = "ORTHO"
    cam.location = (0, -5, 0)
    cam.rotation_euler = (1.5707963, 0, 0)
    sc.collection.objects.link(cam)
    sc.camera = cam
    os.makedirs(OUT, exist_ok=True)
    res = {}
    for nm, sp in M.SPEC.items():
        spr, hexc = sp["studs_per_repeat"], FAMILY_MID[nm]
        ctl = panel("ctl_" + nm, spr, hexc, "Glow")
        ctl.data.materials.append(bpy.data.materials.get("_ctl") or C.material("_ctl", "#FFFFFF", rough=0.8, spec=0.35))
        nt = ctl.data.materials[0].node_tree
        if not any(n.type == "VERTEX_COLOR" for n in nt.nodes):
            nt.links.new(M._vc_node(nt), next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"])
        ob = panel("pan_" + nm, spr, hexc, nm)
        M.calibrate([ob])
        M.preview([ob])
        c = render(ctl, spr, os.path.join(OUT, f"{TAG}_{nm}_ctl.png"))
        r = render(ob, spr, os.path.join(OUT, f"{TAG}_{nm}.png"))
        res[nm] = {"hex": hexc, "ships": sp["ships"], "control": c, "rendered": r,
                   "ratio": [round(r[i] / max(c[i], 1e-6), 3) for i in range(3)], "vc_gain": sp.get("vc_gain")}
        print(nm, res[nm])
    with open(os.path.join(OUT, TAG + ".json"), "w") as f:
        json.dump(res, f, indent=1)


main()
