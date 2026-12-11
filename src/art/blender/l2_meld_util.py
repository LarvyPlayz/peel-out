"""Meld-kit helpers (S15): pieces whose only job is to make surfaces connect. Every piece sits flush: its flat bottom is
0.02 studs above the pivot plane Z 0 (floor) and/or its flat back 0.02 studs in front of the pivot plane Y 0 (wall,
wall on +Y, front = -Y), so it can be pushed against any wall or floor with no gap and no z-fighting.
Studs throughout (Blender X right, -Y front, Z up)."""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Vector, Matrix
import common as C
import l2_stone_util as SU
import l2_skyprops_util as U

Z0 = 0.02     # flat bottom height
Y0 = -0.02    # flat back plane
S = C.s

STUCCO = SU.STUCCO
HONEY = SU.HONEY
MOSS = SU.MOSS
LEAF = ("#C2DE5C", "#6DB85C", "#2F7F66")
BARK = ("#D08E6A", "#A9685E", "#74486A")     # heartroot bark
STAIN = ("#C9A2C0", "#A07EAE", "#7E6488")    # mauve foot stain (S15 Decal_FootStain hue)


def stone(bm, x0, x1, y_front, h, c=0.3, mat=0, y_back=Y0, lean=0.0):
    """Wall-foot stone against the back plane: chamfered front verticals and front top edge, square back (flush),
    flat bottom at Z0. 32 tris."""
    ring = lambda z, i: [(x0 + i, y_back, z), (x1 - i, y_back, z), (x1 - i, y_front + c + i * 0.3, z),
                         (x1 - c - i, y_front + i, z), (x0 + c + i, y_front + i, z), (x0 + i, y_front + c + i * 0.3, z)]
    top = [(x + lean, y, z) for x, y, z in ring(h, c * 0.8)]
    SU.loft(bm, [ring(Z0, 0), ring(h - c, 0), top], bevel=0, mat=mat)


def block8(bm, cx, cy, w, d, h, c=0.28, mat=0, yaw=0.0, z0=Z0, top_k=0.78):
    """Free-standing chamfered stone (octagonal rings: bottom, shoulder, inset top), rotated by yaw deg. 44 tris."""
    cs, sn = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))

    def ring(z, k):
        hw, hd, cc = w / 2 * k, d / 2 * k, c * k
        pts = [(hw, -hd + cc), (hw, hd - cc), (hw - cc, hd), (-hw + cc, hd), (-hw, hd - cc), (-hw, -hd + cc),
               (-hw + cc, -hd), (hw - cc, -hd)]
        return [(cx + x * cs - y * sn, cy + x * sn + y * cs, z) for x, y in pts]
    SU.loft(bm, [ring(z0, 1.0), ring(z0 + h - c, 1.0), ring(z0 + h, top_k)], bevel=0, mat=mat)


def tuft(bm, x, y, mat, n=3, h=0.9, seed=0, z0=Z0):
    """Grass tuft: n fat tapering blades fanning out from a point on the floor. 8 tris a blade."""
    rng = random.Random(seed)
    before = set(bm.verts)
    for k in range(n):
        a = 2 * math.pi * k / n + rng.uniform(-0.4, 0.4)
        d = Vector((math.cos(a) * 0.45, math.sin(a) * 0.45, 1.0)).normalized()
        L = h * rng.uniform(0.75, 1.1)
        U.tube(bm, [(x, y, z0), Vector((x, y, z0)) + d * L + Vector((d.x, d.y, 0)) * 0.25], [0.24, 0.05], sides=3,
               mat=mat)
    for v in bm.verts:   # blade roots squashed onto the floor: flat, flush bottom
        if v not in before:
            v.co.z = max(v.co.z, S(z0))


def leaf(bm, at, d, size=0.9, mat=0, up=(0, 0, 1)):
    """Peel-shaped leaf: flattened double pyramid (6 verts, 8 tris) from `at` along d."""
    d = Vector(d).normalized()
    u = Vector(up)
    side = d.cross(u).normalized() if d.cross(u).length > 1e-3 else Vector((1, 0, 0))
    nrm = side.cross(d).normalized()
    a = Vector(at)
    pts = [a, a + d * size * 0.5 + side * size * 0.32, a + d * size, a + d * size * 0.5 - side * size * 0.32,
           a + d * size * 0.5 + nrm * 0.12, a + d * size * 0.5 - nrm * 0.12]
    v = [bm.verts.new(p * C.STUD) for p in pts]
    for tri in ((0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (1, 0, 5), (2, 1, 5), (3, 2, 5), (0, 3, 5)):
        bm.faces.new([v[i] for i in tri]).material_index = mat


def clip_back(bm, y=Y0):
    """Cut everything behind the wall plane (Y > y) and cap it flat: rotate Y->Z, U.clip_below, rotate back."""
    rot = Matrix.Rotation(math.pi / 2, 3, "X")      # (x, y, z) -> (x, -z, y): Y becomes Z
    bmesh.ops.rotate(bm, verts=bm.verts[:], cent=(0, 0, 0), matrix=rot)
    # after the rotation the old +Y side is +Z: keep the part below z = y (old Y <= y) by flipping it
    bmesh.ops.scale(bm, verts=bm.verts[:], vec=(1, 1, -1))
    U.clip_below(bm, -S(y))
    bmesh.ops.scale(bm, verts=bm.verts[:], vec=(1, 1, -1))
    bmesh.ops.rotate(bm, verts=bm.verts[:], cent=(0, 0, 0), matrix=rot.inverted())
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return bm


def check_flush(ob, bottom=True, back=False):
    """Assert the piece sits flush: lowest point exactly Z0 (and/or rearmost point exactly Y0), with a real flat face
    there (>= 1 face lying in the plane)."""
    me = ob.data
    if bottom:
        lo = min(v.co.z for v in me.vertices)
        assert abs(lo - S(Z0)) < 1e-5, f"{ob.name}: bottom at {lo / C.STUD:.4f}, want {Z0}"
        assert any(all(abs(me.vertices[i].co.z - S(Z0)) < 1e-5 for i in p.vertices) for p in me.polygons), \
            f"{ob.name}: no flat bottom face"
    if back:
        hi = max(v.co.y for v in me.vertices)
        assert abs(hi - S(Y0)) < 1e-5, f"{ob.name}: back at {hi / C.STUD:.4f}, want {Y0}"
        assert any(all(abs(me.vertices[i].co.y - S(Y0)) < 1e-5 for i in p.vertices) for p in me.polygons), \
            f"{ob.name}: no flat back face"
