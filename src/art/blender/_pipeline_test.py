"""PipelineTest: proves the vertex-colour pipeline. One mesh object: chunky honey-ashlar block (material index 0) under a
coral roof cap (index 1) whose two eave tips end in peel curls; colours baked by C.paint(), no textures.
Pivot bottom centre. The +X curl is taller than the -X one (orientation check)."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
import common as C

NAME = "PipelineTest"


def build():
    bm = bmesh.new()
    C.chunky_box(bm, (6, 6, 6), 0.6, center=(0, 0, 3), wonk=0.05, seed=3, mat=0)
    C.chunky_box(bm, (8.4, 7.2, 1.4), 0.45, center=(0, 0, 6.6), wonk=0.04, seed=5, cuts=1, mat=1)
    C.curl(bm, (3.6, 0, 6.6), (1, 0, 0), 1.0, turns=0.62, r0=0.75, r1=0.3, mat=1)
    C.curl(bm, (-3.6, 0, 6.6), (-1, 0, 0), 0.8, turns=0.62, r0=0.7, r1=0.28, mat=1)
    ob = C.obj_from_bm(NAME, bm, [], sharp=40)
    C.paint(ob, "#E0BC8C", "#C99A72", "#9A7474", faces=lambda p: p.material_index == 0)  # honey ashlar
    C.paint(ob, "#EE7B50", "#CC563F", "#8E3F4F", faces=lambda p: p.material_index == 1)  # roof coral


C.run(NAME, build, budget=1500, feature="+X roof curl is larger/taller than the -X curl.",
      pivot="origin at bottom centre", sheet=((35, 18), (215, 18)))
