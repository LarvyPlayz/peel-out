"""Peelhaven kinetic kit. Blender -b --factory-startup --python-exit-code 1 -P this_file."""
import os
import sys
from math import cos, sin, pi, tau, radians

import bmesh
import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C

# A material can have several separately painted families. No texture or slot per colour.
PAINT = {
    'oak': 'Planks E6AA71 B87749 754354', 'heart': 'Planks C98854 914F39 593246',
    'brass': 'Bronze DE9E68 995E43 60394C', 'stud': 'Bronze FAD4A0 D7915C 8C5063',
    'stone': 'StoneFace FFE5C9 EAB5A8 AD7D9D', 'joint': 'StoneFace C58D83 975F68 64425B',
    'cream': 'Peel FFF6D9 F8CCA2 C087A7', 'rose': 'Petal FF91A7 FFE6C1 D87091',
    'leaf': 'Leaf C7ED7C 70BD63 277B66', 'wing': 'Leaf B1FADE 60CDBA 46839B',
    'ink': 'Bark 483044 2D1C30 190F28', 'plum': 'Bark BC8189 85546F 46334F',
    'bark': 'Bark E0A371 B57156 704064', 'red': 'CanvasCoral FFAB78 F27155 A43961',
    'jade': 'TealWood 7FF9DC 2DBBAD 246383', 'deep': 'TealWood 328F94 21667C 243F63',
    'ice': 'Glow 7CF9EF 50EFE6 32B9CA', 'sun': 'Glow FFF2C5 FFB67D EF6456',
    'fire': 'Glow FFC493 FF674B D73554', 'shine': 'Peel FFFFFF FFF8EF FFE4DE',
}
FAMILY = list(PAINT)
S = C.STUD
SIDES = (-1, 1)
meshes = {}


def mesh(key):
    variant = PAINT[key].split()[0]
    if variant not in meshes:
        meshes[variant] = bmesh.new()
    return meshes[variant]


def box(k, pos, size, bevel=.12, cuts=0, segments=1):
    return C.chunky_box(mesh(k), size, bevel, pos, wonk=0, cuts=cuts,
                        segments=segments, mat=FAMILY.index(k))


def ball(k, pos, radii, n=10, m=6, tilt=0):
    C.add(mesh(k), 'uvsphere', C.trs(Vector(pos)*S, (0, tilt, 0), Vector(radii)*S),
          mat=FAMILY.index(k), u_segments=n, v_segments=m, radius=1)


def rope(k, pts, r, n=8, loop=False):
    radii = r if isinstance(r, list) else [r]*len(pts)
    C.sweep(mesh(k), [Vector(p)*S for p in pts], [v*S for v in radii],
            sides=n, closed=loop, mat=FAMILY.index(k))


def ring(k, pos, radius, width, n=24):
    rope(k, [Vector(pos)+Vector((cos(i*tau/n), sin(i*tau/n), 0))*radius
             for i in range(n)], width, 8, True)


def spin(k, profile, y=0, n=24, scallop=0):
    def warp(p, i, j):
        p.y += y
        if j in (2, 3):
            p.z += scallop*cos(i*tau*8/n)
        return p*S
    C.lathe(mesh(k), profile, n, mat=FAMILY.index(k), warp=warp)


def horn(x, z, side, radius=1):
    C.curl(mesh('cream'), (x-side*.34*radius, 0, z), (side, 0, -.24), radius,
           .65, .54*radius, .105*radius, 10, mat=FAMILY.index('cream'), tighten=.4)


def strap(x, z, width, depth, height=.82):
    box('brass', (x, 0, z), (width, depth, height), .13)
    ball('stud', (x, -depth/2, z), (.19, .105, .19), 8, 4)


def foot(x, width=2):
    fs = box('stone', (x, 0, .65), (width, 2.35, 1.3), .24, 1)
    for v in {v for f in fs for v in f.verts}:
        v.co.x -= (v.co.x-x*S)*v.co.z*.55
        v.co.y *= 1-v.co.z*.52


def board():
    # Continuous shallow bow, with inset tiles and a lip above and below the run.
    for i in range(-7, 8):
        box('oak' if i % 3 else 'heart', (i*1.12, 0, 4.6), (1.125, 1.02, 5.2), .07, 3)
    for z in (2.1, 7.1):
        box('heart', (0, 0, z), (17.65, 1.44, .82), .14)
    box('deep', (0, -.525, 4.6), (16.6, .24, 2.4))
    for z in (3.45, 5.75):
        box('ice', (0, -.68, z), (16.45, .105, .103), .035)
    for j in range(9):
        x = -7.97 + j*1.73
        outline = [(x+u, 4.6+v) for u, v in [(0,-1), (1.44,-1), (2.25,0), (1.44,1), (0,1), (.81,0)]]
        C.prism(mesh('jade'), outline, -.64, -.73, FAMILY.index('jade'), .025)
        rope('ice', [(x+1.29,-.75,3.77), (x+1.95,-.75,4.6), (x+1.29,-.75,5.43)], .052, 6)
    for bm in meshes.values():
        # Give continuous rails enough sections to follow the staves.
        if not any(bm is meshes[k] for k in ('Planks', 'TealWood', 'Glow')):
            continue
        for i in range(-7,8):
            bmesh.ops.bisect_plane(bm, geom=bm.verts[:]+bm.edges[:]+bm.faces[:],
                                   plane_co=(S*(i+.17),0,0), plane_no=(1,0,0))
        for v in bm.verts:
            v.co.y += S*(.07*(v.co.x/S)**2/8)
            v.co.z += S*(.48-.007*(v.co.x/S)**2)
    for d in SIDES:
        x = d*7.9
        foot(x, 2.25)
        box('oak', (x, .3, 4.15), (1.32, 1.3, 6.35), .14, 3)
        for z in (2.12, 7.14):
            strap(x, z, 1.74, 2.01)
        horn(x, 7.78, d, .84)


def sling():
    rope('heart', [(-3,0,4.75),(-1.8,0,4.06),(0,0,3.86),(1.8,0,4.06),(3,0,4.75)], .84, 12)
    for d in SIDES:
        foot(2.6*d, 2.7)
        rope('oak', [(d*x,0,z) for x,z in [(2.6,1),(2.6,2.6),(2.72,4),(3,5),(4,6.36),
                                              (4.62,7.48),(4.8,8.45),(4.8,9.2)]], .87, 12)
        strap(d*2.6, 1.83, 1.96, 1.96)
        strap(d*4.8, 8.55, 2, 2, 1.1)
        horn(d*4.8, 9.55, d, .96)
        for strand in SIDES:
            pts = []
            for i in range(39):
                u = i/38
                a = 10*pi*u
                pts.append((d*(4.8-3.29*u)+strand*.095*sin(a), -3.7*u+strand*.095*sin(a),
                            8.6-2.07*u+strand*.125*cos(a)))
            rope('red', pts, .185, 6)
        ball('heart', (d*1.55,-3.7,6.53), (.49,.51,.5))
    ring('jade', (0,-3.7,6.5), 1.53, .4, 32)
    ring('ice', (0,-3.7,6.8), 1.55, .1)


def ladder():
    for d in SIDES:
        x = d*2.8
        foot(x)
        box('oak', (x,0,12.6), (1.32,1.55,23.55), .2, 12)
        for z in (2,23.9):
            strap(x, z, 1.62, 1.88, 1.15)
        horn(x, 24.62, d, .87)
        for j in range(4):
            z = 3.3+6.5*j
            box('heart', (x-d*.4,0,z), (.86,1.69,1.62), .21)
            rope('brass', [(x-d*.68,-.16,z),(x-d*1.04,-.16,z)], .54, 10)
    for j in range(4):
        z = 3.3+6.5*j
        rope('jade', [(-2,-.16,z),(2,-.16,z)], .365, 12)
        rope('ice', [(-1.86,-.486,z+.08),(1.86,-.486,z+.08)], .087)


def cushion(y, z, r):
    ball('jade', (0,y,z), (r,r,.51*r), 24, 10)
    ring('ice', (0,y,z+.06*r), .96*r, .07*r)
    ball('shine', (-.42*r,y-.3*r,z+.433*r), (.17*r,.085*r,.025*r), 10, 4, -.26)


def bloom():
    # Rolled, bilobed lip: thickness and the central crease vary along the petal.
    for i in range(12):
        leaf = i >= 8
        a = (i+.5)*pi/4 if not leaf else i*pi/2
        axis, side = Vector((cos(a),sin(a),0)), Vector((-sin(a),cos(a),0))
        key = 'leaf' if leaf else 'rose'
        bm = mesh(key)
        rows = []
        for u,w in [(0,.13),(.24,.71),(.5,1.03),(.74,1.1),(.92,.94),(1,.65),(1.045,.4),(1.06,.08)]:
            row = []
            for j in range(16):
                t, h = cos(j*pi/8), sin(j*pi/8)
                lip = u**4*(.12*sin(abs(t)*pi)-.09*t*t)
                r = .15+3.15*u if leaf else .3+2.62*u+lip
                z = .25+.45*sin(u*pi) if leaf else .43+1.74*u**2+lip+.16*(i%2)
                p = axis*r+side*t*w*(1-.78*u**3 if leaf else 1)
                if u > 1 and not leaf:
                    p -= axis*lip*(u-1)/.06
                    z -= lip*(u-1)/.06
                p.z = z+h*(.18-.136*u)+.18*t*t
                row.append(bm.verts.new(p*S))
            if rows:
                for j in range(16):
                    bm.faces.new((rows[-1][j-1],rows[-1][j],row[j],row[j-1])).material_index = FAMILY.index(key)
            rows.append(row)
        for row in (rows[0],rows[-1]):
            bm.faces.new(row).material_index = FAMILY.index(key)
    ball('cream',(0,0,1.31),(1.7,1.7,.49),16,6)
    cushion(0,1.75,1.55)


def face(y, z, x, size, puff=False):
    for d in SIDES:
        ball('ink', (d*x,y,z), (size,.74*size,1.23*size), 12, 8)
        ball('shine', (d*x-.22*size,y-.645*size,z+.43*size), (.31*size,)*3, 8, 4)
        if puff:
            ball('rose',(d*.83,y+.12,z-.28),(.195,.09,.095),8,4)
        pts = [(d*.44,y+.63,z+.49),(d*.56,y+.53,z+.96),(d*.82,y+.4,z+1.22)]
        rope('bark', pts, [.075,.099,.118])
        ball('oak',pts[-1],(.155,)*3,8,5)
    rope('ink', [(.39*j,y-.19,z-.16-(.09 if abs(j)==.5 else 0)) for j in (-.65,-.5,0,.5,.65)], .035, 6)


def hopper():
    ball('plum',(0,.42,1.74),(2.29,2.49,1.58),18,10)
    for d in SIDES:
        for i in range(3):
            y = -1.27+i*1.55
            x = (1.82 if i!=1 else 2.12)*d
            rope('bark', [(x*.76,y,1.4),(x,y,1.04),(x*1.12,y-.14,.66),(x*1.19,y-.27,.16)],
                 [.34,.4,.31,.15])
            ball('oak',(x,y,1.04),(.39,.4,.42),8,5)
        for j in range(2):
            ball('plum',(d*1.53,-.46+1.56*j,1.91),(.85,1.06,.91),10,6)
    ball('bark',(0,-1.98,1.63),(1.4,1.24,1.13),18,10)
    face(-3,1.66,.78,.351)
    spin('red',[(0,2.66),(1.84,2.6),(2.56,2.73),(2.62,3),(2.17,3.52),(1.62,3.79),(0,3.91)],.48,32,.135)
    ring('jade',(0,.48,3.78),1.3,.24)
    ring('ice',(0,.48,3.93),1.13,.063)
    ball('red',(0,.48,3.89),(1.1,1.1,.27),18,6)
    for i in range(8):
        a = i*pi/4
        ball('jade',(1.96*sin(a),.48+1.96*cos(a),3.59),(.19,.19,.146),8,4)


def drone():
    ball('plum',(0,.18,1.66),(1.52,1.72,1.48),16,9)
    ball('red',(0,.58,1.53),(1.5,1.07,1.41),16,8)
    ball('sun',(0,-.39,1.21),(1.32,1.27,1.15),18,8)
    ball('cream',(0,-.77,2.38),(1.46,1.35,1.19),20,10)
    face(-1.99,2.4,.6,.196,True)
    for d in SIDES:
        for y,z in [(-1.11,1.25),(.24,.56)]:
            ball('bark',(1.1*d,y,z),(.23,.27,.45),10,5,d*.39)
        for j in range(2):
            tilt = d*(-.63+.82*j)
            ball('wing',(d*1.94,.61,2.98-.73*j),(1.27-.36*j,.255,.52-.22*j),14,6,tilt)
            rope('cream',[(d*1.27,.46,2.5-.17*j),(d*1.94,.337,2.98-.73*j),
                          (d*(2.83-.19*j),.43,3.62-1.5*j)], [.042,.033,.012],6)
    cushion(-.4,3.54,1.08)


def idol():
    box('joint',(0,0,4.01),(5.93,5.95,6.8),.48,4)
    for i in range(3):
        for j in range(3):
            for z in (.6,7.42):
                box('stone',(2.28*(i-1),2.28*(j-1),z),(2.3,2.3,1.21),.21)
    for d in SIDES:
        box('stone',(d*1.48,.2,4),(2.98,5.86,5.93),.28,3)
        for side in SIDES:
            box('brass',(d*2.74,side*2.74,1.75),(1.15,1.15,1.42),.18)
            ball('stud',(d*2.74,side*3.31,1.74),(.21,.14,.21),8,4)
            C.curl(mesh('joint'), (3*d,side*.65,3.06), (0,side,0), .96, .87,
                   .25,.15,7,FAMILY.index('joint'))
        ball('ink',(1.39*d,-2.98,4.79),(.99,.18,.88),14,6)
        ball('fire',(1.39*d,-3.1,4.79),(.65,.21,.69),14,7)
        poly = [(d*x,z) for x,z in [(.04,5.18),(.48,4.9),(2.86,5.58),(2.78,6.62),(1.61,6.34)]]
        C.prism(mesh('stone'),poly,-2.77,-3.71,FAMILY.index('stone'),.18)
        C.curl(mesh('stone'),(d*1.11,-3,2.46),(d,0,-.56),1.02,.93,.31,.135,8,FAMILY.index('stone'))
        box('brass',(d*2.29,0,7.49),(.54,6.99,1.29),.11)
    C.prism(mesh('stone'),[(-.33,5.22),(.33,5.22),(.66,3.91),(0,3.56),(-.66,3.91)],-2.86,-3.8,FAMILY.index('stone'),.16)
    rope('ink',[(-1.58,-3,2.29),(-.84,-3.08,3.14),(0,-3.12,3.22),(.84,-3.08,3.14),(1.58,-3,2.29)],.133)
    box('jade',(0,0,8.42),(5.62,5.62,.99),.36,1,3)
    box('ice',(0,0,8.89),(4.98,4.98,.18),.08,0,2)


def bell():
    for d in SIDES:
        x = 1.83*d
        box('stone',(x,0,.34),(.94,1.22,.68),.17)
        rope('oak',[(x,0,.4),(x,0,3.86),(x*.94,0,4.44),(x*.72,0,4.96),(x*.4,0,5.18),(0,0,5.18)],.33,10)
        strap(x,.85,.84,.9,.44)
        strap(x,3.98,.81,.87,.48)
    C.torus(mesh('brass'),.39*S,.135*S,18,8,(0,0,4.58*S),mat=FAMILY.index('brass'))
    spin('brass',[(0,1.13),(.96,1.13),(1.42,1.03),(1.51,1.14),(1.51,1.33),
                  (1.29,1.54),(1.03,3.31),(.94,3.64),(.72,3.95),(.3,4.09),(0,4.1)],n=32)
    ring('stud',(0,0,1.38),1.4,.104)
    ring('red',(0,0,3.61),.94,.163)
    ring('stud',(0,0,3.83),.832,.069)
    ball('brass',(0,0,.91),(.37,)*3,14,7)
    C.torus(mesh('stud'),.535*S,.095*S,24,8,(0,-1.21*S,2.47*S),mat=FAMILY.index('stud'))
    ball('sun',(0,-1.225,2.47),(.45,.158,.45),16,8)
    for j in range(10):
        a = j*tau/10
        tri = [(r*sin(a+b),2.47+r*cos(a+b)) for r,b in [(.66,-.21),(.98,0),(.66,.21)]]
        C.prism(mesh('sun'),tri,-.8,-1.35,FAMILY.index('sun'),.029)


def export(name, fn, size):
    meshes.clear()
    C.BUILT.clear()
    fn()
    for variant,bm in meshes.items():
        assert all(e.is_manifold for e in bm.edges), (name,variant)
        C.obj_from_bm(name+'__'+variant,bm,[],sharp=42)
    C.fit(*size)
    for ob in C.BUILT:
        for mi in {p.material_index for p in ob.data.polygons}:
            C.paint(ob,*PAINT[FAMILY[mi]].split()[1:],faces=lambda p: p.material_index==mi,
                    ao=.27,ao_dist=1.7)
    C.vc_materials()
    count = sum(C.tris(ob) for ob in C.BUILT)
    print(name, count, flush=True)
    assert count <= 6000
    C.export_glb(name)
    return C.BUILT.copy()


def lineup(groups):
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 14
    scene.cycles.use_denoising = True
    scene.render.resolution_x, scene.render.resolution_y = 2160, 1215
    scene.render.resolution_percentage = 100
    scene.view_settings.view_transform = 'Standard'
    scene.view_settings.look = 'None'
    scene.world = bpy.data.worlds.new('Twilight')
    if scene.world.node_tree is None:
        scene.world.use_nodes = True
    bg = next(n for n in scene.world.node_tree.nodes if n.type == 'BACKGROUND')
    bg.inputs['Color'].default_value = (*C.hex_to_linear('C5C2F1'), 1)
    bg.inputs['Strength'].default_value = .97
    for ob in [o for group in groups for o in group if o.name.endswith('__Glow')]:
        mat = ob.data.materials[0].copy()
        ob.data.materials[0] = mat
        nt = mat.node_tree
        bsdf = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
        nt.links.new(bsdf.inputs['Base Color'].links[0].from_socket, bsdf.inputs['Emission Color'])
        bsdf.inputs['Emission Strength'].default_value = .31
    bpy.ops.object.light_add(type='SUN', rotation=(radians(43),radians(-32),0))
    sun = bpy.context.object.data
    sun.color, sun.energy, sun.angle = C.hex_to_linear('FFE2C2'), 2.35, radians(24)
    bpy.ops.object.camera_add(location=(0,-52,30),rotation=(radians(60),0,0))
    scene.camera = bpy.context.object
    scene.camera.data.type = 'ORTHO'
    scene.camera.data.ortho_scale = 20
    bpy.ops.mesh.primitive_plane_add(size=85)
    bpy.context.object.data.materials.append(C.material('Blush','EFE5EA'))
    for i,group in enumerate(groups):
        for ob in group:
            ob.rotation_euler.z = radians([13,-32,-25,12,31,26,26,-23][i])
        bpy.context.view_layer.update()
        points = [ob.matrix_world @ v.co for ob in group for v in ob.data.vertices]
        xx, zz = [p.x for p in points], [p.y*.5+p.z*.866 for p in points]
        sc = min(4.37/(max(xx)-min(xx)),4.59/(max(zz)-min(zz)))
        x = (i%4-1.5)*4.92 - sc*(max(xx)+min(xx))/2
        y = (2.75 if i<4 else -2.75)*2 - sc*(max(zz)+min(zz))
        for ob in group:
            ob.scale *= sc
            ob.location = (x,y,0)
    scene.render.filepath = os.path.join(C.ROOT,'docs/art-revamp2/shots/blender/aaa_lineup.png')
    bpy.ops.render.render(write_still=True)


C.reset()
lineup([export('L2_'+name,fn,size) for name,fn,size in [
    ('WallRunBoard',board,(18,9,2)), ('SlingRing',sling,(12,11,6)),
    ('CatchPeg',ladder,(7,26,2.5)), ('BloomPod',bloom,(6.5,2.6,6.5)),
    ('BrambleHopper',hopper,(5.5,4.2,6.5)), ('PuffDrone',drone,(4.6,4.4,4.8)),
    ('SlamTotem',idol,(7,9,7)), ('FlareSwitch',bell,(4,5.5,4)),
]])
