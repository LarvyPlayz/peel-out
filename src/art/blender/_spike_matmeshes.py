"""Material-system spike meshes (docs/art-revamp2/materials-tech.md). Does NOT write the manifest.
_SpikeWall      12x2x12 chunky ashlar wall, painted (gradient + AO), box-projected UVs at 1 UV = TILE studs.
_SpikeUVProbe   same wall, but faces right of x=0 get UVs rotated 30 deg and scaled 2x: if Roblox uses mesh UVs
                the texture visibly changes across x=0; with world/box projection it would not.
_SpikeTri20k/30k/60k  lumpy rocks for the triangle-limit + RenderFidelity tests (gradient only, no AO).
Run: blender -b --factory-startup --python-exit-code 1 -P src/art/blender/_spike_matmeshes.py"""
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Vector, noise
import common as C

TILE = 12.0  # studs per UV unit = MaterialVariant StudsPerTile for a consistent texel density


def box_uv(ob, tile=TILE, probe=False):
    """Triplanar box projection in world studs: each face picks its dominant normal axis."""
    me = ob.data
    uv = me.uv_layers.new(name="UVMap")
    for p in me.polygons:
        n = p.normal
        ax = max(range(3), key=lambda i: abs(n[i]))
        u_i, v_i = {0: (1, 2), 1: (0, 2), 2: (0, 1)}[ax]
        right = probe and p.center.x > 0
        for li in p.loop_indices:
            co = me.vertices[me.loops[li].vertex_index].co / C.STUD
            u, v = co[u_i] / tile, co[v_i] / tile
            if right:
                a = math.radians(30)
                u, v = 2 * (u * math.cos(a) - v * math.sin(a)), 2 * (u * math.sin(a) + v * math.cos(a))
            uv.data[li].uv = (u, v)


def wall(name, probe):
    C.reset()
    bm = bmesh.new()
    C.chunky_box(bm, (12, 2, 12), 0.5, center=(0, 0, 6), wonk=0.03, seed=4, cuts=7)
    if probe:
        geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
        bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0, 0, 0), plane_no=(1, 0, 0))
    ob = C.obj_from_bm(name, bm, [], sharp=40)
    C.paint(ob, "#E0BC8C", "#C99A72", "#9A7474")
    box_uv(ob, probe=probe)
    C.vc_materials()
    print("[ok]", name, C.tris(ob), "tris ->", C.export_glb(name))


def rock(name, seg, rings):
    C.reset()
    bm = bmesh.new()
    C.add(bm, "uvsphere", u_segments=seg, v_segments=rings, radius=C.s(5))
    for v in bm.verts:
        d = v.co.normalized()
        v.co *= 1 + 0.18 * noise.noise(d * 2.2) + 0.06 * noise.noise(d * 7.0)  # broad lumps + a bit of facet
        v.co.z = max(v.co.z, -C.s(3.5))
    ob = C.obj_from_bm(name, bm, [], smooth=True)
    me = ob.data
    attr = me.color_attributes.new(C.VC_ATTR, "FLOAT_COLOR", "CORNER")
    lo, hi = C._srgb("#74588E"), C._srgb("#C99AA0")
    for li, loop in enumerate(me.loops):
        t = (me.vertices[loop.vertex_index].co.z / C.STUD + 3.5) / 9.0
        attr.data[li].color = (*lo.lerp(hi, min(max(t, 0), 1)), 1.0)
    me.color_attributes.active_color = attr
    box_uv(ob)
    C.vc_materials()
    print("[ok]", name, C.tris(ob), "tris ->", C.export_glb(name))


wall("_SpikeWall", False)
wall("_SpikeUVProbe", True)
rock("_SpikeTri20k", 100, 100)
rock("_SpikeTri30k", 122, 123)
rock("_SpikeTri60k", 174, 173)
