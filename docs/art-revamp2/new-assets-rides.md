# New assets: Rides (pass 14, 2026-12-11; pass 15 fixes same day)

Scripts: `src/art/blender/l2_rides_util.py`, `l2_rides_zip.py`, `l2_rides_rail.py`, `l2_rides_ribbon.py`, `l2_rides_lineup.py`.
Exports: `assets/export/<Asset>.glb` + `manifest.json` entries (split `<Asset>__<Material>`, anchors in each entry's `notes`).
Renders: `docs/art-revamp2/shots/blender/pass14/` (per-asset sheet + `_2` + `_beauty`, `lineup_rides.png`, `rides_4sides_top.png`).
Material system: set B's timber family (`l2_new_b_timber` indices + finish recipe) + one index, TEAL → `TealWood` (set A door paint).
Positions below are in Roblox local studs (x, up, z).

| Asset | Size (x × y × z) | Pivot | Anchors | Tris | Materials | Purpose |
|---|---|---|---|---|---|---|
| L2_ZipMast | 3.6 × 18.3 × 6.2 | ground centre of the plinth | rope anchor (0, 14, 3) | 1270 | Bark, Planks, Bronze, StoneFace, Peel | Kite Line top mast: arm + brace along +Z, rope knot on the arm end |
| L2_ZipTrolley (moving) | 3.4 × 4.5 × 2.4 | rope axis at the wheel-block centre, rope along local Z | handle centre (0, −3, 0) | 1444 | Planks, Bronze, Peel, CanvasTeal | the thing you grab: wheel block ON the rope, teal-taped T-handle below |
| L2_ZipEndStop | 6.5 × 7.0 × 7.1 | ground centre between the feet | rope anchor (0, 6, −1.5); bumper z −2.3 … −5.3 | 1400 | Bark, Planks, Bronze, StoneFace, Peel, CanvasCoral | end of the line: A-frame + coral/cream bumper the trolley hits |
| L2_ZipRope_8 | 0.7 × 0.7 × 8 | one end, section centre; runs to (0, 0, 8) | — | 1556 | Peel, CanvasCoral | tileable cream + coral candy-twist rope (Ø 0.7) for the span |
| L2_Rail_12 | 1.26 × 0.96 × 12 | start end, top centre line; bronze cap top = y 0 | riding line y 0, z 0 … 12; beam underside y −0.9 | 184 | Planks, Bronze, TealWood | Peel Rail module (ridden), butts end to end; teal band 0.28 tall both sides |
| L2_RailPost | 1.6 × 3.3 × 1.6 | top centre = rail underside | ground y −3 | 324 | Bark, Bronze, StoneFace | short rail post with bronze saddle |
| L2_RailPost_6 | 1.6 × 6.3 × 1.6 | top centre = rail underside | ground y −6 | 370 | Bark, Bronze, StoneFace | tall rail post |
| L2_RailEnd | 1.26 × 1.85 × 1.59 | joint, top centre line (as the rail) | highest vertex y 0.000 (asserted) | 364 | Planks, Bronze, TealWood | end scroll curling down/out along +Z; rotate 180° for a run start |
| L2_RibbonPost | 3.8 × 14.3 × 3.8 | ground centre | arm pivot (0, 10.5, 0); swivel zone y 9.95 … 11.05 | 808 | Bark, Bronze, StoneFace, Peel | Ribbon Post: festival post the arm turns on |
| L2_RibbonArm (moving) | 7.7 × 4.3 × 9.1 | post axis at arm height (0, 0, 0), rotate about Y | ring centre (0, −2.6, 7); sleeve inner Ø 1.7 | 1516 | Planks, Bronze, Peel, TealWood, CanvasCoral | the grab: arm + teal ring (plane facing along the arm), coral/cream swallowtail ribbons toward −X |

## Decisions (owner asleep)
- Crescent finials are the kit crescent with horns straight up (a moon on its back): left/right symmetric, unlike the tilted moon on older pieces.
- The trolley is built the right way up (Oracle ruling): wheels on top of the rope, handle below. The rail ends curl down below the riding line (Oracle ruling; checked by an assert).
- RibbonArm: the ring centre (0, −2.6, 7) wins over the "2.0 rope". The rope loops over the arm and drops about 1.9 to the ring binding. `ARM_LEN` = 7 = `Config.Rides` Radius.
- Cream ribbon / bumper stripes use Peel (the kit's cream). The grip tape is CanvasTeal; the rail bands and ring are TealWood. No new materials.
- Rope tiling: the strand twist repeats every 8 studs. For a span that is not a multiple of 8, scale only the last segment along Z.
- Lineup: the low post under the 10° slope is a RailPost_6 planted 1.9 deeper (in game it stands on a kerb).

## Pass 15 (2026-12-11): three named fixes, nothing else changed
Renders: `docs/art-revamp2/shots/blender/pass15/` (`rail_before_after.png`, `ribbon_before_after.png`, `rope_before_after.png`,
`rail_runup_view.png` = 30 studs back, 5 up, 20° off the rail axis, `lineup_rides.png` same camera as pass 14).
The before/after shots come from `src/art/blender/l2_rides_compare.py` (fixed camera; `RIDES_BEFORE` = a folder of pass-14 .blend copies placed next to `assets/preview/lobby2/blend` so texture paths resolve).
- **Rail band (Rail_12, RailEnd):** the TealWood band on each side is now 0.28 tall (y −0.72 … −0.44, about a third of the 0.78 side) and 0.09 proud. It was 0.16 tall. The bronze cap and riding line y 0 are unchanged, and the ends still butt. No wear pass on the teal. A hidden 0.06 TealWood sliver inside the bronze cap (top y −0.01) lifts the TealWood part's bbox top. Roblox anchors each part's texture there, so the band now samples clean plank instead of the texture's chipped seam row (that row made the band blotchy tan in round 2). The post saddle cheeks overlap the band's lower 0.14 at each post.
- **Ribbons (RibbonArm):** two full side-to-side waves along the length, a ±30° twist, width tapering 0.74 → 0.5, and a swallowtail end (V-cut over the last 10 %, straight outer edges). Coral and cream are kept. The ring centre (0, −2.6, 7) and the pivot are unchanged.
- **Span rope (ZipRope_8):** Ø 0.46 → 0.7 (12-sided, three low lobes). One strand of three is CanvasCoral, so it reads as a cream + coral candy twist. It twists 3 turns per 8 studs (64 rings × 16.875°), so it still tiles. Same pivot. Built by `R.rope(..., sides, mat2)`; the old defaults are unchanged for the other ropes.

## Still off
- ZipTrolley was not touched: its cheeks and keel were sized for the 0.4 rope, so the 0.7 span rope now passes slightly into the block (wheels sit about 0.05 into the rope top). The trolley's manifest note still says "rope dia 0.4".
- Candy-rope stripe edges are a little stepped up close, because the coral is assigned per face.
- The cream ribbon's thin swallowtail tips can read as "fingers" from some angles.
- In the front view the ring overlaps the post because of the projection.
- The trolley's wheel cheeks show a large plank grain at this scale.

## Pass 18 (2026-12-11): grab = the kite's teal bar (only the grab parts changed)
Card: "Grip rule after Stage 1" (`assets/KiteRunRides2.md`). Helper `l2_rides2_util.grab_bar` (the L2_GlideKite bar: 3.2,
Ø 0.6 solid teal Peel + teal ramp, bronze caps Ø 0.8). Both scripts now import `l2_rides2_util` (renders go to pass18).
Renders `docs/art-revamp2/shots/blender/pass18/`: `G2_trolley_before_after.png`, `G2_trolley_rider.png`,
`G3_ribbon_before_after.png`, `G3_ribbon_rider.png` (dummy root 0.28 below the bar, chest on the bar, head 3 wide).
- **L2_ZipTrolley:** `HANDLE_DROP` = 4.22 (HangDrop 4.5 − 0.28). Bronze straps under the cheeks carry a timber spreader at
  y −1.2. Two cream ropes (Ø 0.22) hang vertical from it at x ±1.6 (3.2 apart) to the bar's caps. The bar runs along local X. Pivot
  unchanged. Asserts: bar centre −4.2200, rope inner edge |x| ≥ 1.486 below −1.2 (a 3-wide head clears it), rope fit +0.004.
  Anchor: bar centre (0, −4.22, 0). Tris 1444 → 1800 (Planks 176, Peel 392, Bronze 1232). CanvasTeal tape gone.
- **L2_RibbonArm:** trapeze. A bronze yoke (3.6 long) hangs under the arm tip on a clamp and a hanger. Two cream ropes hang vertical from
  its ends (Roblox z 5.4 / 8.6) to a teal bar along the arm, centred (0, −5.22, 7) (asserted). Ribbons, arm, sleeve and pivot
  are unchanged. Anchor: bar centre (0, −5.22, 7). Tris 1516 → 1604 (TealWood ring gone; bar is Peel).

Still off: the ropes end in the caps' outer rim (x ±1.6, half the rope past the cap face), with no tie. A cream tie ring round
the cap read as an oversized washer and was removed. The trolley's mirror check reports 22 unmatched vertices, all from the rope twist.
The far yoke end overhangs the arm's end ball by about 1.0.
