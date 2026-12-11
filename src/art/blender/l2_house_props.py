"""L2_MarketStall (10 x 9 x 6), L2_NoticeBoard (10 x 9 x 2), L2_SignPost (5 x 9 x 1.5): Peelhaven market props. Pivot bottom
centre, front -Y. Material system v3: __Planks beams/boards, __Bark posts and slats, __StoneFace feet + plain cream board
faces + modelled scallop roof, __Peel curls/fruit, __Leaf bananas, __Bronze pod caps + chains, __Glow pod glass.
L2_ONLY=<name> builds one."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import l2_house_util as U
import l2_mat as M

PROPS = [
    ("L2_MarketStall", U.market_stall, 2000, "Bananas in the -X crate, pink fruit in the +X crate; counter faces -Y."),
    ("L2_NoticeBoard", U.notice_board, 1200, "Blank cream board face toward -Y (and +Y); curled roof horns point +-X."),
    ("L2_SignPost", U.sign_post, 1200, "Post on the -X side, curled arm reaching +X, board faces -Y/+Y."),
]
for name, fn, budget, feature in PROPS:
    if os.environ.get("L2_ONLY", name) != name:
        continue
    M.run(name, lambda: U.build_prop(name, fn), budget=budget, feature=feature, pivot="bottom centre",
          sheet=((35, 18), (215, 18)))
