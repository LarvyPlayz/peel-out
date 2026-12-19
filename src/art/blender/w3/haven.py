"""W3_Haven: Peelhaven's new ground, bridges, world gates, trees and clouds. The Heartroot, houses and lamps stay the L2 models."""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from star import island, rockcol, star5, ring, orring

CREAM, CREAMD, ROSE = "#FBEFD8", "#E4CDAE", "#E9B9A6"
OAK, OAKL, OAKD = "#B9794A", "#D9A46E", "#7C4C30"
BRASS, BRASSL, COPPER = "#C9933F", "#EBC06A", "#B8693F"
G1, G2 = "#86C065", "#B4DA78"


def isle(R, depth, seed):
    def f(a):
        t, b = island(R, depth, seed, None, None, .05)
        g1, g2 = rgb(G1), rgb(G2)
        a.ground = False
        a.add(t, "Grass", lambda co, n: g1 + (g2 - g1) * (.5 + .5 * noise.noise(co * .05)), sharp=60, grad=0)
        a.add(b, "Rock", rockcol("#C6A7C0", "#E6CFCF", "#7D6C9E"), sharp=38, grad=0)
    return f


def court(a):
    """Ring court round the Heartroot: r 52 -> 82, top at y = .6, radial sett paving in three tones with a brass edge."""
    a.ground = False
    for r0, r1, n in ((52, 60, 44), (60.4, 68, 50), (68.4, 75, 56), (75.4, 82, 62)):
        for k in range(n):
            t0, t1 = 2 * math.pi * k / n + .004, 2 * math.pi * (k + 1) / n - .004
            def f(u, v):
                t, r = t0 + (t1 - t0) * u, r1 - .15 - (r1 - r0 - .3) * v   # v runs inward so the thickness goes down
                return (r * math.cos(t), .6, r * math.sin(t))
            a.add(grid(f, 3, 1, 1.4), "Flagstone", [CREAM, CREAMD, "#F3DDC2"][(k * 7 + n) % 3], sharp=40, jitter=.07)
    for r in (51.4, 82.6):
        a.add(tube(ring(r, .5, 96), .7, 8, closed=True, flat=.8), "StoneFace", ROSE)


def avenue(a):
    """30 long, 26 wide piece of the main avenue along z, top at y = .6."""
    a.ground = False
    rng = random.Random(3)
    for i in range(5):
        x = -12.6
        while x < 12.4:
            w = min(rng.uniform(4, 7), 12.6 - x)
            if 12.6 - x - w < 2:
                w = 12.6 - x
            a.add(box((w - .25, 1.4, 5.75), .28), "Flagstone", rng.choice([CREAM, CREAMD, "#F3DDC2"]), T((x + w / 2, -.1, -12 + i * 6)), jitter=.08)
            x += w
    for s in (-1, 1):
        a.box((s * 13.4, .2, 0), (1.4, 2.2, 29.8), "StoneFace", ROSE, bev=.4, cuts=6)


def bridge(L, W, rise):
    """Arched stone bridge along z: deck from (0, 0, -L/2) to (0, 0, L/2), hump `rise` high, walls 4 high."""
    def f(a):
        a.ground = False
        y = lambda z: rise * (1 - (2 * z / L) ** 2)
        n = max(8, int(L / 4))
        for i in range(n):
            z0, z1 = -L / 2 + L * i / n, -L / 2 + L * (i + 1) / n
            zm = (z0 + z1) / 2
            sl = -math.degrees(math.atan2(y(z1) - y(z0), z1 - z0))
            a.add(box((W, 2.2, (z1 - z0) / math.cos(math.radians(sl)) + .06), .25, 6), "Flagstone", [CREAM, CREAMD][i % 2], T((0, (y(z0) + y(z1)) / 2 - 1.1, zm), (sl, 0, 0)), jitter=.06)
            for s in (-1, 1):
                a.add(box((1.8, 4.4, (z1 - z0) + .1), .4, 3), "StoneFace", CREAM, T((s * (W / 2 + .3), (y(z0) + y(z1)) / 2 + 1.2, zm), (sl, 0, 0)), jitter=.05)
        for s in (-1, 1):
            a.tube([(s * (W / 2 + .3), y(z) + 3.7, z) for z in [-L / 2 + L * i / 20 for i in range(21)]], 1.15, "StoneFace", ROSE, sides=8, flat=.6)
            for z in (-L / 2 + .4, L / 2 - .4):
                a.lathe([(0, -3), (2, -3), (2, 4.6), (2.5, 5), (2.5, 5.8), (1.4, 6.6), (0, 8.4)], "StoneFace", CREAM, p=(s * (W / 2 + .3), 0, z), seg=8, sharp=30)
        arch = [(-L * .42, -2.2), (-L * .3, -2.2 + rise * .3), (0, rise - 2.6), (L * .3, -2.2 + rise * .3), (L * .42, -2.2)]
        for s in (-1, 1):
            a.tube(spline([(s * (W / 2 - 1), y_, z) for z, y_ in arch], 20), 1.4, "StoneFace", CREAMD, sides=8)
    return f


def canal(a):
    """Shallow moat ring r 90 -> 104: two kerbs you can step over (top 1.2) and a sand bed lying on the grass."""
    a.ground = False
    for r, w in ((89, 2.2), (105, 2.2)):
        n = 96
        for k in range(n // 2):
            t0, t1 = 2 * math.pi * k / (n / 2), 2 * math.pi * (k + 1) / (n / 2)
            def f(u, v):
                t = t0 + .004 + (t1 - t0 - .008) * u
                rr = r + w / 2 - w * v
                return (rr * math.cos(t), 1.2, rr * math.sin(t))
            a.add(grid(f, 3, 1, 5), "StoneFace", [CREAM, "#F3DDC2"][k % 2], sharp=40, jitter=.06)
    def bed(u, v):
        t = 2 * math.pi * u
        r = 104 - 14 * v
        return (r * math.cos(t), .14, r * math.sin(t))
    a.add(grid(bed, 96, 1, .5, closed_u=True), "Sand", "#CDE0CF", sharp=60)


def roomgate(a):
    """Gate to the Giant Room: a bedroom door four storeys tall standing ajar, building blocks for a step, light spilling out. 34 wide, 50 high, front +z."""
    for x in (-15.6, 15.6):
        a.span((x - 2.4, 0, -3), (x + 2.4, 44, 3), "Wood", "#F2E6CF", bev=.7, cuts=8)
    a.span((-20, 43, -3.6), (20, 49.6, 3.6), "Wood", "#F2E6CF", bev=1.2, cuts=8)
    a.span((-21, 49, -4.2), (21, 51, 4.2), "Wood", OAKL, bev=.7)
    m = T((-13, 0, 1.4), (0, -62, 0))
    a.add(box((25, 42, 1.8), .5, 7), "Wood", "#5FA9B8", m @ T((12.6, 21.6, 0)))
    for x0, x1 in ((3, 11), (14.4, 22.4)):
        for y0, y1 in ((4, 18), (23, 39)):
            for z in (1, -1):
                a.add(tube([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], .6, 6, closed=True), "Wood", "#CFE6E6", m)
    a.add(lathe([(0, 0), (1.6, 0), (.7, .8), (.7, 2), (1.8, 3), (1.6, 4.6), (0, 5)], 20), "Bronze", BRASSL, m @ T((23, 20, .9), (90, 0, 0)))
    a.box((0, 21.6, -2.4), (26, 43, .5), "Glow", "#FFDFA0", bev=0, glow=True)
    rng = random.Random(2)
    for k, (x, y, z, s, c, L) in enumerate(((-24, 4, 6, 8, "#E8745A", "P"), (-24.5, 11.6, 5.6, 7.2, "#3FA79B", "E"), (24, 4, 5, 8, "#E9B44C", "L"), (17.4, 3, 11.4, 6, "#4C86C8", "A"))):
        mm = T((x, y, z), (0, [12, -16, 20, -24][k], 0))
        a.add(box((s, s, s), .6, 3), "Wood", "#F0D2A0", mm)
        for yaw in (0, 90, 180, 270):
            q = mm @ T((0, 0, 0), (0, yaw, 0)) @ T((0, 0, s / 2))
            for dx, dy, w, h in ((0, s * .44, s, s * .12), (0, -s * .44, s, s * .12), (s * .44, 0, s * .12, s), (-s * .44, 0, s * .12, s)):
                a.add(box((w, h, .7), .15), "Wood", c, q @ T((dx, dy, 0)))
            a.add(text(L, s * .74, .5), "Wood", c, q @ T((0, -.2, .1)))
    for i in range(5):
        a.add(star5(1.6, 0, .6), "Bronze", BRASSL, T((-13 + i * 6.5, 46.4, 3.9)), sharp=20)


def forestgate(a):
    """Gate to the Emerald Canopy: a hollow stump you walk through, crowned with leaves. 40 wide, 44 high, front +z."""
    def bark(co, n):
        k = noise.noise(V((co.x * .22, co.y * .05, co.z * .22)))
        c = rgb("#8A6248") + (rgb("#AE8160") - rgb("#8A6248")) * max(0, k) * 1.4
        return c + (rgb("#86B84E") - c) * max(0, min(1, (n.y - .4) * 2.4))
    for s in (-1, 1):
        a.tube(spline([(s * 24, -1, 5), (s * 18, 5, 2), (s * 14.6, 16, 0), (s * 14, 27, 0), (s * 9, 35, 0), (0, 38, 0)], 26), [6.4, 5.4, 4.6, 4.2, 4, 3.8], "Bark", bark, sides=14, sharp=70, grad=0, wob=lambda u, q: 1 + .12 * math.sin(q * 5 + u * 8))
        a.tube(spline([(s * 15, 3, 0), (s * 20, 3.4, -8), (s * 27, -1, -12)], 12), [4.4, 1.6], "Bark", bark, sides=10, sharp=70, grad=0)
        a.tube(spline([(s * 13, 28, 0), (s * 19, 34, 1), (s * 24, 42, 3)], 10), [3, 1.2], "Bark", bark, sides=9, sharp=70, grad=0)
    a.box((0, 17, -2.6), (25, 34, .5), "Glow", "#9FF0C0", bev=0, glow=True)
    a.ao = 0
    foliage(a, [((0, 45, 0), (13, 8, 10)), ((-16, 42, 1), (10, 7, 9)), ((16, 43, 1), (10, 7, 9)), ((-25, 46, 4), (7, 5, 7)), ((26, 47, 4), (7, 5, 7))], "#A9D45F", "#5EA64C", "#2C6B4A", leaf=2.2, seed=3, dens=1.2)
    for x, y, z, s in ((-17, 9, 5.6, 1.3), (-18.6, 14, 4.8, 1), (18, 11, 5, 1.2)):
        a.add(lathe([(0, 0), (3 * s, -.4), (3.2 * s, -.9), (0, -1.6)], 20), "Plain", "#E58A4B", T((x, y, z)), sharp=60)
    for x, z, h, c in ((-22, 11, 6, "#B98BE0"), (-26, 8, 4, "#B98BE0"), (23, 11, 5, "#B98BE0")):
        a.lathe([(0, 0), (1.2, 0), (.8, h), (0, h)], "Plain", "#FFF1D8", p=(x, 0, z), seg=14)
        a.lathe([(0, h + 2.4), (2, h + 1.9), (3.2, h + .2), (3, -.4 + h), (0, h)], "Plain", c, p=(x, 0, z), seg=22, sharp=70)


def stargate(a):
    """Gate to Starlight Pipeway: a huge bronze pipe ring with a starfield in it, plumbing either side. 44 wide, 46 high, front +z."""
    a.add(tube([(17 * math.cos(t), 20 + 17 * math.sin(t), 0) for t in [2 * math.pi * k / 56 for k in range(56)]], 4, 16, closed=True), "Bronze", lambda co, n: rgb(BRASS) * (1 + .1 * noise.noise(co * .3)), sharp=70)
    for k in range(12):
        t = 2 * math.pi * k / 12
        a.add(lathe([(3.8, -1), (5, -1), (5, 1), (3.8, 1), (3.8, -1)], 20), "Bronze", COPPER if k % 3 else BRASSL, T((17 * math.cos(t), 20 + 17 * math.sin(t), 0), (0, 0, math.degrees(t))), sharp=30)
    a.add(lathe([(0, 0), (14, 0), (0, .5)], 48), "Glow", "#5A78E0", T((0, 20, -1), (90, 0, 0)), glow=True)
    rng = random.Random(6)
    for k in range(15):
        t, r = k * 2.4, 1.5 + k * .74
        a.add(star5(rng.uniform(.5, 1.3), 0, .4), "Glow", "#FFF0B0", T((r * math.cos(t), 20 + r * math.sin(t), .4), (0, 0, k * 20)), glow=True, sharp=20)
    for s in (-1, 1):
        a.tube(spline([(s * 25, -2, -2), (s * 25, 14, -2), (s * 25, 26, -1), (s * 21, 34, 0), (s * 15, 33, 0)], 24), 2.6, "Bronze", BRASSL, sides=12, sharp=70)
        a.box((s * 13, 1.4, 0), (14, 3, 12), "StoneFace", CREAM, bev=.8, cuts=4)
    a.add(star5(4.6, 0, 1.8), "Glow", "#FFE59A", T((0, 42, 0)), glow=True, sharp=20)


def signpost(a):
    """Finger post with room for four boards (text added in Studio)."""
    a.lathe([(0, 0), (2.4, 0), (2.2, 1), (1, 1.8), (.8, 17), (1.3, 17.4), (0, 19)], "Wood", OAKD, seg=12, sharp=40)
    for i, (y, s, c) in enumerate(((15, 1, "#5FA9B8"), (12, -1, "#6FAE5F"), (9, 1, "#7B74D6"), (6, -1, "#E0995A"))):
        P = [(1, 0), (10, 0), (12, 1.25), (10, 2.5), (1, 2.5)]
        bm = bmesh.new()
        lo = [bm.verts.new((s * x, y + yy - 1.25, -.35)) for x, yy in P]
        hi = [bm.verts.new((s * x, y + yy - 1.25, .35)) for x, yy in P]
        bm.faces.new(lo)
        bm.faces.new(hi[::-1])
        for k in range(5):
            j = (k + 1) % 5
            bm.faces.new((lo[k], hi[k], hi[j], lo[j]))
        a.add(bm, "Wood", c, sharp=20)


def cloud(seed, w, h):
    """Cumulus bank: metaball lumps piled on a flat base, lit cream on top, lavender underneath."""
    def f(a):
        rng = random.Random(seed)
        mb = bpy.data.metaballs.new("m")
        mb.resolution = .55
        mb.threshold = .35
        n = 18
        for i in range(n):
            u = rng.uniform(-1, 1)
            e = mb.elements.new()
            r = h * rng.uniform(.34, .56) * (1 - .45 * abs(u))
            e.co = (u * w * .42 / 10, rng.uniform(-.5, .5) * w * .26 / 10 * (1 - abs(u) * .5), (r * .5 + rng.uniform(0, 1) ** 1.6 * h * .62 * (1 - abs(u) ** 1.5)) / 10)
            e.radius = r / 10 * 1.7
        ob = bpy.data.objects.new("m", mb)
        bpy.context.scene.collection.objects.link(ob)
        bpy.context.view_layer.update()
        me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        bm = bmesh.new()
        bm.from_mesh(me)
        bpy.data.objects.remove(ob)
        for v in bm.verts:
            x, y, z = v.co
            p = V((x * 10, max(z * 10, 0) + 0, -y * 10))
            q = p * .09 + V((seed, 0, 0))
            d = v.normal
            k = 1.8 * abs(noise.noise(q)) + .9 * abs(noise.noise(q * 2.3))
            p += V((d.x, d.z * .6, -d.y)) * k * h * .055
            if p.y < h * .05:
                p.y *= .3
            v.co = p
        top, mid, low = rgb("#FFFDF6"), rgb("#FBE6E2"), rgb("#B7A8DC")
        def col(co, n):
            t = max(0, min(1, co.y / h * .75 + n.y * .34 + .08))
            return low + (mid - low) * t * 2 if t < .5 else mid + (top - mid) * (t - .5) * 2
        a.ground, a.ao, a.ao_amt = False, h * .35, .25
        a.add(bm, "Plain", col, sharp=180, grad=0)
    return f


def roundtree(seed, pal, trunk="#8A6248"):
    """Village tree 26 high: one good trunk, five fluffy clumps."""
    def f(a):
        rng = random.Random(seed)
        P = spline([(0, -1, 0), (rng.uniform(-1, 1), 5, .5), (rng.uniform(-2, 2), 10, -.5), (0, 15, 0)], 14)
        a.tube(P, [2.8, 1.8, 1.5, 1.2], "Bark", lambda co, n: rgb(trunk) * (1 + .14 * noise.noise(V((co.x, co.y * .2, co.z)))), sides=10, sharp=70, wob=lambda s, q: 1 + .4 * math.exp(-s * 12) * max(0, math.cos(q * 3)))
        cl = []
        for i in range(5):
            t = i * 1.257 + seed
            e = V((math.cos(t) * 7, 16 + (i % 2) * 2.4, math.sin(t) * 7))
            a.tube(spline([P[9], (P[9] + e) / 2 + V((0, -.6, 0)), e], 8), [1, .4], "Bark", trunk, sides=7)
            cl.append((e + V((0, 1, 0)), (6.6, 5, 6.6)))
        cl.append((V((0, 22, 0)), (8, 6, 8)))
        a.ao = 0
        foliage(a, cl, *pal, leaf=1.5, seed=seed, dens=1.25)
    return f


def balloon(a):
    """Hot-air balloon with a wicker basket, 46 high, basket floor at y = 0."""
    cols = [rgb(c) for c in ("#E8745A", "#FBF3E0", "#E9B44C", "#FBF3E0", "#3FA79B", "#FBF3E0")]
    P = [(p.x, p.y) for p in spline([(3, 14, 0), (9, 20, 0), (14.4, 30, 0), (12.6, 40, 0), (6, 45.6, 0), (.4, 47, 0)], 24)]
    a.add(lathe(P, 48, lambda co: V((co.x * (1 + .03 * math.cos(math.atan2(co.z, co.x) * 12)), co.y, co.z * (1 + .03 * math.cos(math.atan2(co.z, co.x) * 12))))), "Weave",
          lambda co, n: cols[int((math.atan2(co.z, co.x) + math.pi) / (2 * math.pi) * 12 + 1e-6) % 6], sharp=80)
    a.lathe([(0, 0), (3, 0), (3.8, 5), (4.2, 5.4), (3.6, 5.8), (3, 5), (2.6, .6), (0, .6)], "Weave", "#B98C50", seg=24, sharp=50)
    for k in range(6):
        t = k * math.pi / 3
        a.tube([(3.7 * math.cos(t), 5.2, 3.7 * math.sin(t)), (3.6 * math.cos(t), 14.6, 3.6 * math.sin(t))], .14, "Weave", "#7C4C30", sides=5)


def fountain(a):
    """Round fountain r 11 with a banana-leaf crown, water at 2.4."""
    a.lathe([(0, 0), (11, 0), (11.4, .8), (11, 3), (11.6, 3.4), (11.4, 4), (10, 4), (9.8, 1), (0, 1)], "StoneFace", CREAM, seg=48, sharp=35)
    a.lathe([(0, 1), (2.4, 1), (1.6, 3), (1.4, 8), (4.6, 10), (5, 10.8), (4.4, 10.8), (1.4, 9.4), (0, 9.4)], "StoneFace", "#F3DDC2", seg=32, sharp=40)
    for k in range(7):
        m = T((0, 10, 0), (0, 360 * k / 7, 0))
        a.add(grid(lambda u, v: ((v * 2 - 1) * 1.5 * math.sin(math.pi * min(1, u * .9 + .1)), 4.4 * math.sin(u * 2.3) - .4 * (v * 2 - 1) ** 2, 4.6 * u), 8, 4, .3), "Bronze", "#E5B64A", m, sharp=70)


PINK = ("#FFD9DE", "#F49AB0", "#B55C86")
SUN = ("#F7D36B", "#EDA24A", "#B8633C")
GRN = ("#B4DA62", "#69AE52", "#2F7350")
B = {
    "H_Isle": isle(156, 120, 5), "H_Islet_A": isle(44, 54, 9), "H_Islet_B": isle(40, 46, 13), "H_Court": court, "H_Avenue": avenue, "H_Canal": canal,
    "H_Bridge_S": bridge(26, 22, 2.6), "H_Bridge_L": bridge(46, 18, 5),
    "H_GateRoom": roomgate, "H_GateForest": forestgate, "H_GateStar": stargate, "H_Signpost": signpost, "H_Balloon": balloon, "H_Fountain": fountain,
    "H_Cloud_A": cloud(1, 200, 62), "H_Cloud_B": cloud(5, 150, 54), "H_Cloud_C": cloud(9, 260, 70), "H_Cloud_D": cloud(14, 110, 40),
    "H_Tree_A": roundtree(1, GRN), "H_Tree_B": roundtree(5, PINK, "#A07A72"), "H_Tree_C": roundtree(9, SUN),
}
if __name__ == "__main__":
    pack("W3_Haven", B, cols=7)
