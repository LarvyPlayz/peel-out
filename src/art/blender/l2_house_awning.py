"""L2_Awning_A (CanvasCoral) and L2_Awning_B (CanvasTeal): 9 x 7 x 5 striped canvas awnings (the Canvas* map carries the
stripes) with a scalloped valance and stitched hem, on two Bark timber posts on StoneFace feet, Planks beams.
Stand free or back onto a wall. Pivot = ground-level centre of the back (wall) edge; front -Y."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import l2_house_util as U
import l2_mat as M

for NAME, ACC, MAT in (("L2_Awning_A", U.CORAL_C, "CanvasCoral"), ("L2_Awning_B", U.CANV_T, "CanvasTeal")):
    M.run(NAME, lambda: U.build_prop(NAME, lambda bm, gbm: U.awning(bm, gbm, ACC), fam={U.STITCH: MAT}), budget=1200,
          feature="Valance hangs on the -Y (front) edge; back edge at Y 0 is the wall side.",
          pivot="ground level, centre of the back (wall) edge; awning extends toward -Y", sheet=((35, 18), (215, 18)))
