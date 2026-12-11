"""SkyEgg and CrystalEgg (~4 studs tall), bottom at z=0."""
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector
import common as C

W, HH, TAPER = C.s(1.45), C.s(2.0), 0.13   # half-width, half-height, egg taper (wider bottom)


def egg_pt(th, ph):
    """Egg surface point; ph=0 bottom .. pi top, th=0 is +X, th=-90deg faces Blender -Y (Roblox +Z front)."""
    z0 = -math.cos(ph)
    f = (1 - TAPER * z0) * W * math.sin(ph)
    return Vector((f * math.cos(th), f * math.sin(th), (z0 + 1) * HH))


def egg_normal(th, ph):
    e = 1e-3
    return (egg_pt(th, ph - e) - egg_pt(th, ph + e)).cross(egg_pt(th + e, ph) - egg_pt(th - e, ph)).normalized()  # outward


def egg_mesh(bm, u, v):
    vs = C.add(bm, "uvsphere", u_segments=u, v_segments=v, radius=1.0)
    for vert in vs:
        x, y, z0 = vert.co
        f = (1 - TAPER * z0) * W
        vert.co = Vector((x * f, y * f, (z0 + 1) * HH))


def dome(bm, th_deg, ph_deg, size, mat, flat=0.38):
    th, ph = math.radians(th_deg), math.radians(ph_deg)
    n = egg_normal(th, ph)
    C.add(bm, "uvsphere", C.trs(egg_pt(th, ph) - n * size * 0.12, n.to_track_quat("Z", "Y"), (1, 1, flat)),
          mat=mat, u_segments=14, v_segments=5, radius=size)


def build_sky():
    shell = C.material("Mat_SkyEggShell", "#FFF4E0", rough=0.45)
    mint = C.material("Mat_SkyEggMint", "#BFE8C8", rough=0.5)
    peach = C.material("Mat_SkyEggPeach", "#FFD6B8", rough=0.5)
    bm = bmesh.new()
    egg_mesh(bm, 22, 14)
    C.obj_from_bm("SkyEgg_Shell", bm, [shell])
    bm = bmesh.new()
    dome(bm, -90, 105, C.s(0.62), 1)          # big peach spot on the front (orientation tell)
    for th, ph, sz, m in ((-30, 70, 0.4, 0), (-140, 60, 0.36, 0), (-60, 140, 0.3, 1), (30, 120, 0.34, 1),
                          (80, 75, 0.42, 0), (150, 110, 0.38, 1), (-170, 135, 0.28, 0), (120, 40, 0.3, 0),
                          (-100, 35, 0.26, 1)):
        dome(bm, th, ph, C.s(sz), m)
    C.obj_from_bm("SkyEgg_Spots", bm, [mint, peach])


def build_crystal():
    body = C.material("Mat_CrystalEggBody", "#C9B8E8", rough=0.08, spec=0.8)
    band = C.material("Mat_CrystalEggBand", "#FFB8E2", rough=0.12, spec=0.7)   # pastel portal pink
    gem = C.material("Mat_CrystalEggGem", "#B5F3FF", rough=0.05, spec=0.9)     # pastel grapple cyan
    bm = bmesh.new()
    egg_mesh(bm, 14, 9)
    C.obj_from_bm("CrystalEgg_Body", bm, [body], smooth=False)   # faceted gem body

    bm = bmesh.new()
    for ph_deg, thick in ((98, 0.3), (58, 0.2)):
        ph = math.radians(ph_deg)
        pts = [egg_pt(2 * math.pi * i / 24, ph) * 1.0 for i in range(24)]
        C.sweep(bm, pts, [C.s(thick)] * 24, sides=4, closed=True, sx=1.3, sy=0.9)  # diamond: sx vertical, sy radial
    C.obj_from_bm("CrystalEgg_Bands", bm, [band], smooth=False)

    bm = bmesh.new()
    ph = math.radians(98)
    for i in range(6):
        th = -math.pi / 2 + 2 * math.pi * i / 6
        n = egg_normal(th, ph)
        size = C.s(0.55 if i == 0 else 0.36)    # big gem on the front (orientation tell)
        C.add(bm, "uvsphere", C.trs(egg_pt(th, ph) + n * C.s(0.2), n.to_track_quat("Z", "Y"), (0.8, 1, 0.6)),
              u_segments=4, v_segments=2, radius=size)
    C.add(bm, "uvsphere", C.trs(egg_pt(0, math.pi) + Vector((0, 0, C.s(0.15))), scale=(1, 1, 1.3)),
          u_segments=4, v_segments=2, radius=C.s(0.3))   # tiny top gem
    C.obj_from_bm("CrystalEgg_Gems", bm, [gem], smooth=False)


C.run("SkyEgg", build_sky, budget=2000, feature="Largest peach spot faces +Z (front) just below the equator.",
      pivot="origin at bottom centre of the egg")
C.run("CrystalEgg", build_crystal, budget=2000,
      feature="Largest cyan gem on the main band faces +Z (front); tiny gem on the top.",
      pivot="origin at bottom centre of the egg")
