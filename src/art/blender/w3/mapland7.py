"""W7_Land: the ground of the world map, cut from map_land.json (circles melted together), and Shared/MapLand.luau from the same file, so the ground you
see is the ground you can walk on. Each land is one asset Land_<n>, origin = the map's own origin. Grass with a rolled lip, mown stripes, trodden
paths, layered earth below; sand with a wet rim; every contour snapped to the true outline so no cliff is jagged."""
import sys, os, math, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from core6 import *
import kit

HERE = os.path.dirname(os.path.abspath(__file__))
D = json.load(open(os.path.join(HERE, "map_land.json"), encoding="utf-8"))
SEA = -9
PAL = {  # lit, mid, path, lip, earth bands
    "yard": ("#9BDB5A", "#74C247", "#F2DDAE", "#4FA63C", ("#C98E5B", "#B0744A", "#8E5A3E")),
    "woods": ("#5CBF6A", "#3D9E5A", "#D9C493", "#2B7F49", ("#8A6A58", "#735448", "#58403C")),
    "beach": ("#FFE9BC", "#F6D79A", "#FFF5DA", "#EBC27E", ("#E0B274", "#CB9660", "#A97750")),
}


def melt_sd(circles, x, z, k=9.0):
    """Smooth union of circles; < 0 inside."""
    s = sum(math.exp(-(math.hypot(x - c[0], z - c[1]) - c[2]) / k) for c in circles)
    return -k * math.log(max(s, 1e-30))


def seg(p, a, b):
    ab = (b[0] - a[0], b[1] - a[1])
    t = max(0, min(1, ((p[0] - a[0]) * ab[0] + (p[1] - a[1]) * ab[1]) / (ab[0] ** 2 + ab[1] ** 2)))
    return math.hypot(p[0] - a[0] - ab[0] * t, p[1] - a[1] - ab[1] * t), a[2] + (b[2] - a[2]) * t


def land(i):
    L = D["land"][i]
    lit, mid, path, lip, earth = [PAL[L["look"]][k] for k in range(5)]
    C, Y = L["circles"], L["y"]
    sand = L["look"] == "beach"
    H = 1.3
    # y below the top, by distance outside the outline: a rolled lip, then down in two steps
    drop = [(-3.5, 0), (-1.6, .15), (-.5, .7), (0, 1.5), (.35, 2.7), (.2, 3.5), (1.0, 5.5), (1.2, 8), (2.4, 10), (3.0, Y - SEA + 5)] if not sand else \
           [(-9, 0), (-5, .5), (-1, 1.8), (3, 3.6), (6, 5.2), (8, 6.4), (9, 7.4), (9.5, 8.6), (9.8, 9.6), (10, 11)]
    paths = [(q["pts"], 3.6) for q in D["paths"] if not q.get("raft") and not (q.get("stairs") and Y > 10)]

    def f(a):
        a.ao, a.ao_amt, a.ground = 7, .3, False
        x0, x1 = min(c[0] - c[2] for c in C) - 28, max(c[0] + c[2] for c in C) + 28
        z0, z1 = min(c[1] - c[2] for c in C) - 28, max(c[1] + c[2] for c in C) + 28
        nx, nz = int((x1 - x0) / H) + 1, int((z1 - z0) / H) + 1
        sd = {}
        pos = {}
        for m in range(nx + 1):
            for n in range(nz + 1):
                x, z = x0 + m * H, z0 + n * H
                s = melt_sd(C, x, z)
                if s > -H * .5 - 4 and s < H * .5:                       # pull the rows near the edge onto it
                    e = .5
                    gx, gz = melt_sd(C, x + e, z) - melt_sd(C, x - e, z), melt_sd(C, x, z + e) - melt_sd(C, x, z - e)
                    g = math.hypot(gx, gz) or 1
                    want = 0 if s > -H * .5 else (-H if s > -H * 1.5 else s)
                    x, z, s = x + gx / g * (want - s), z + gz / g * (want - s), want
                sd[m, n], pos[m, n] = s, (x, z)
        keep = lambda m, n: sd[m, n] <= 1e-6
        bm = bmesh.new()
        V_ = {}

        def vert(k):
            if k not in V_:
                x, z = pos[k]
                s = sd[k]
                d = float(np.interp(s, [q[0] for q in drop[:4]], [q[1] for q in drop[:4]]))
                h = .35 * noise.noise(V((x * .05, z * .05, 3))) if s < -5 else 0
                V_[k] = bm.verts.new((x, Y - d + h, z))
            return V_[k]
        edge = {}
        for m in range(nx):
            for n in range(nz):
                q = [(m, n), (m, n + 1), (m + 1, n + 1), (m + 1, n)]
                ins = [k for k in q if keep(*k)]
                if len(ins) < 3:
                    continue
                fs = [ins] if len(ins) == 3 else ([q] if True else [])
                for t in fs:
                    try:
                        bm.faces.new([vert(k) for k in t])
                    except ValueError:
                        pass
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
        bm.normal_update()
        for fc in bm.faces:
            if fc.normal.y < 0:
                fc.normal_flip()
        # the skirt: the border, pushed out along the outline and down
        rows = [drop[k] for k in range(4, len(drop))]
        border = [e for e in bm.edges if e.is_boundary]
        cur = {v: v for e in border for v in e.verts}
        grad = {}
        for v in cur:
            x, z = v.co.x, v.co.z
            gx, gz = melt_sd(C, x + .5, z) - melt_sd(C, x - .5, z), melt_sd(C, x, z + .5) - melt_sd(C, x, z - .5)
            g = math.hypot(gx, gz) or 1
            grad[v] = (gx / g, gz / g, melt_sd(C, x, z))
        base = list(cur)
        prev = cur
        for s, d in rows:
            nxt = {}
            for v in base:
                gx, gz, s0 = grad[v]
                wob = (.5 * noise.noise(V((v.co.x * .16, d * .3, v.co.z * .16))) if d > 3 else 0) * (0 if sand else 1)
                o = s + wob - min(0, s0) * 0
                nxt[v] = bm.verts.new((v.co.x + gx * (o - s0), Y - d, v.co.z + gz * (o - s0)))
            for e in border:
                p, q = e.verts
                fc = e.link_faces[0]
                vs = list(fc.verts) if prev is cur else None
                try:
                    bm.faces.new((prev[p], prev[q], nxt[q], nxt[p]))
                except ValueError:
                    pass
            prev = nxt
        bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=.02)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        top = max(bm.faces, key=lambda q: q.calc_center_median().y)
        if top.normal.y < 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces[:])

        def col(co, nn):
            d = Y - co.y
            if d > 3.2 and not sand:                                    # earth, in layers that follow the ground
                t = (d + .8 * noise.noise(V((co.x * .08, 0, co.z * .08)))) / 2.6
                return rgb(earth[int(t) % 3]) * (.92 + .16 * noise.noise(co * .4))
            if sand and d > 3.4:
                return mixc("#D9AF72", "#A77B52", min(1, (d - 3.4) / 5))
            if d > 1.6 and not sand:
                return rgb(lip)
            s = melt_sd(C, co.x, co.z)
            stripe = .5 + .5 * math.tanh(2.2 * math.sin((co.x + co.z * .55) * .33))
            c = rgb(mid) * (1 - stripe) + rgb(lit) * stripe if not sand else mixc(mid, lit, .5 + .5 * noise.noise(V((co.x * .12, co.z * .3, 1))))
            c = c * (.97 + .08 * noise.noise(V((co.x * .11, co.z * .11, 5))))
            c = c * (1 - .12 * max(0, 1 + (s + 1) / 6) if s > -7 else 1)
            near = min((seg((co.x, co.z), p, q)[0] - w for pts, w in paths for p, q in zip(pts, pts[1:])), default=99)
            near += .9 * noise.noise(V((co.x * .3, co.z * .3, 9)))
            k = max(0, min(1, .5 - near / 2.4))                       # soft edge: the paving stones on top draw the line
            return c * (1 - k) + rgb(path) * (.95 + .06 * noise.noise(co * .5)) * k
        # cut in strips so that no mesh is too big and every strip culls on its own
        n = max(1, math.ceil(sum(len(q.verts) - 2 for q in bm.faces) / 15000))
        for k in range(n):
            part = bm.copy()
            lo, hi = x0 + (x1 - x0) * k / n, x0 + (x1 - x0) * (k + 1) / n
            bmesh.ops.delete(part, geom=[q for q in part.faces if not lo <= q.calc_center_median().x < hi], context="FACES")
            me = {}

            def nf(co):
                return V((0, 1, 0))
            a.add(part, "Plain" if not sand else "Sand", col, sharp=50, grad=0)
    return f


def lua(v):
    if isinstance(v, dict):
        return "{ " + ", ".join(("%s = %s" % (k, lua(w)) if k.isidentifier() else '["%s"] = %s' % (k, lua(w))) for k, w in v.items()) + " }"
    if isinstance(v, list):
        return "{ " + ", ".join(lua(w) for w in v) + " }"
    if isinstance(v, bool):
        return "true" if v else "false"
    return '"%s"' % v if isinstance(v, str) else repr(v)


def write_luau():
    p = os.path.join(kit.ROOT, "src", "ReplicatedStorage", "Shared", "MapLand.luau")
    out = ["--!strict", "-- Written by src/art/blender/w3/mapland7.py from map_land.json: where you can walk on the world map. Do not edit; edit the json.",
           "-- fields = free roaming (circles { x, z, r } at height y), paths = one way along a line { x, z, y }, nodes = places to stop { x, z, y }.", "return {"]
    for k in ("fields", "nodes"):
        out.append("\t%s = {" % k)
        out += ["\t\t%s = %s," % (n, lua(v)) for n, v in D[k].items()]
        out.append("\t} :: { [string]: any },")
    out.append("\tpaths = {")
    out += ["\t\t%s," % lua(q) for q in D["paths"]]
    out.append("\t} :: { any },")
    out += ["\tsea = %d," % SEA, "}", ""]
    open(p, "w", encoding="utf-8", newline="\n").write("\n".join(out))


B = {"Land_%d" % (i + 1): land(i) for i in range(len(D["land"]))}
if __name__ == "__main__":
    write_luau()
    pack("W7_Land", B, cols=3)
