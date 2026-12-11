# New assets: Kite Run 2.0 rides (pass 16, 2026-12-11)

Asset card: `docs/art-revamp2/assets/KiteRunRides2.md` (binding). Look refs: `refs/kit/S22a_pinwheel_turnaround_r1.png`,
`refs/kit/S22b_kite_kit_r1.png`, `refs/key/KR1_kiterun_start_paintover_r1.png`.
Scripts: `src/art/blender/l2_rides2_util.py` (cloth slabs, mirror / rotate copies, render helpers), `l2_rides2_pinwheel.py`,
`l2_rides2_kite.py`, `l2_rides2_frames.py` (gantries, sail wall, duck beam), `l2_rides2_fixes.py` (R2b / R4 re-runs),
`l2_rides2_views.py` (six-views, lineup, run-up, before / after). `l2_rides_util.py`, `common.py` and `l2_mat.py` were not edited.
Exports: `assets/export/<Asset>.glb` + `manifest.json` (split `<Asset>__<Material>`, anchors in `notes`).
Renders: `docs/art-revamp2/shots/blender/pass16/`. Positions are Roblox local studs (x, up, z); size = x × y × z.

| Asset | Size | Pivot | Anchors | Tris | Materials | Purpose |
|---|---|---|---|---|---|---|
| L2_PinwheelPost | 8.66 × 22.85 × 5.31 | ground centre of the post | hub (6.0, 17.3, 0); nothing crosses x = 6 (asserted: axle end = 6.000) | 1092 | Bark, Planks, Bronze, StoneFace, Peel | post Ø 2.2, 20.5 tall to the cap top, crescent finial, 6.0 axle with a bronze collar |
| L2_PinwheelWheel_9 (moving) | 1.84 × 20.4 × 20.4 | hub centre; turns about local X | ring centres (0, ±9, 0), (0, 0, ±9) | 2860 | Planks, Bronze, Peel, CanvasCoral, TealWood | the swing wheel: 4 curled vanes (coral, cream, coral, cream), 4 rigid teal rings |
| L2_PinwheelWheel_12 (moving) | 1.84 × 26.4 × 26.4 | hub centre | ring centres at radius 12 | 2860 | as above | the big wheel (same script, R = 12) |
| L2_GlideKite (moving) | 9.8 × 16.64 × 7.04 | bar centre | kite lower tip (0, 6.5, 0); faces −Z; bar along X, 3.2 | 2388 | Planks, Bronze, Peel, CanvasCoral, CanvasTeal | the glide kite: diamond 9 × 10 tilted 20° back, teal-taped bar, two tail ribbons toward +Z |
| L2_KitePerch | 5.74 × 7.71 × 4.64 | ground centre | ring centre (0, 4.45, 1.85) | 1090 | Bark, Bronze, StoneFace, Peel | perch mast Ø 1.6, 6 tall, on the pier end; rope coil beside the foot |
| L2_ZipGantry_16 | 11.5 × 18.03 × 2.9 | ground centre between the posts; rope along Z | rope eye (0, 14, 0); post centres x ±4.3; crossbar top 16.000 (asserted) | 1440 | Bark, Planks, Bronze, StoneFace, Peel | Kite Line gantry: the rider passes between the posts (clear width 7.0) |
| L2_ZipGantryStop_13 | 11.5 × 15.03 × 5.85 | as above | rope eye (0, 11, 0); bumper z −0.85 … −3.85 | 1952 | + CanvasCoral | end gantry with the coral / cream bumper on the −Z (rope) side |
| L2_SailWall_26 | 30.09 × 57.95 × 4.3 | ground centre; sail in the XY plane | sail x ±11.4, y 23 … 55, belly ≤ 1.1 toward +Z | 1948 | Bark, Planks, Bronze, StoneFace, Peel, CanvasCoral | windbreak: cream sail laced to two 56-tall masts, coral top band (collision = Part behind) |
| L2_DuckBeam_6 | 9.8 × 6.2 × 2.4 | ground centre | clear x −3.0 … 3.0; beam underside 3.800, lowest cloth 3.936 (asserted ≥ 3.8) | 1696 | Bark, Planks, Bronze, StoneFace, Peel, CanvasCoral, CanvasTeal | kite-drying rack you duck under: three cloths over the beam top |

Built-in checks (each script asserts them on every build): pinwheel ring centres measured from the mesh at radius
9.0000 / 12.0000, x = 0.0000, angular gaps 90.000° × 4; vane belly ≤ 1.2 (max 1.14 + hem); gantries, sail wall
mirror-x 0 unmatched vertices (each built as one side + its mirror); trolley ≥ 0 clearance to the 0.7 rope (measured +0.004).

## Count tables (six-view sheets)
`pinwheel_6views.png` (post + Wheel_9 at the hub anchor). Card: vanes 4 · rings 4 · post 1 · axle 1 · hub cap 1 · finial 1.

| View | vanes | rings | post | axle | hub cap | finial | Note |
|---|---|---|---|---|---|---|---|
| front (+X) | 4 | 4 | 1 | 0 (behind the hub) | 1 | 1 | finial partly behind the top-right vane |
| back (−X) | 4 | 3 | 1 | 0 | 0 | 1 | the post hides the hub (card correction) and the bottom ring (projection only, it is there) |
| left (−Y) | 4 (edge-on) | 2 + 2 behind | 1 | 1 | 1 | 1 (edge-on) | |
| right (+Y) | 4 (edge-on) | 2 + 2 behind | 1 | 1 | 1 | 1 (edge-on) | |
| top | 4 (edge-on) | 2 visible | 1 | 1 | 1 | 1 | |
| three-quarter | 4 | 4 | 1 | 0 | 1 | 1 | |

`glidekite_6views.png` (dummy hanging, hands at the bar). Card: panels 4 · stripe 1 · spars 2 (back only) · ropes 2 · bar 1 · ribbons 2.

| View | panels | stripe | spars | ropes | bar | ribbons | Note |
|---|---|---|---|---|---|---|---|
| front (+Y = Roblox −Z) | 4 | 1 | 0 | 2 | 1 | 2 (end-on below the tip) | |
| back | 4 | 0 (front only) | 2 + cream lashing | 2 | 1 | 2 | |
| left / right | edge | edge | edge | 2 (overlap) | 1 (end-on) | 2 | ribbons show their faces here |
| top | 4 | 1 | 2 | 2 | 1 | 2 | |
| three-quarter | 4 | 1 | 0 | 2 | 1 | 2 | |

`gantry_6views.png`: posts 2 · crossbar 1 · crescents 2 · eye 1 · feet 2 in every view (side views stack the pairs).

## Iterations (three biggest differences from the reference, then fixed)
- Pinwheel round 1 → 2: the vanes read as propeller paddles with big gaps. Fix: a rolled hem along each free edge, the vane widened to 100° so each curled corner overlaps the next spar, and the broadest part moved out toward the rim. It now reads as a toy pinwheel swirl (front, three-quarter and lineup).
- Kite round 1 → 2: the tails were thin, flat in the horizontal plane and crumpled at the tip. Fix: the ribbon faces are now vertical (they read in the side views), 1.0 → 0.34 taper, sideways waves, the two ribbons stacked, and the end curl rolls sideways.
- Gantry round 1 → 2: the corner plates were much bigger than KR1's. Fix: they are now 1.9 square, with two rivets each.

## Leftovers (pass 15 baseline, only the named part changed)
- **R2b `L2_RibbonArm`:** `swallowtail(..., w1=0.56, notch=0.95, tip=0.16)` gives a 0.3-deep V with 0.16-wide blunt tips (it was a 0.6-deep V with pointed tips). The defaults are unchanged (`tip=0.0` is the old shape). Ring centre (0, −2.6, 7) and the pivot are unchanged. Renders: `R2b_ribbon_before_after.png`, `R2b_ribbon_tips_before_after.png`.
- **R4 `L2_ZipTrolley`:** fitted to the Ø 0.7 rope. The wheels are grooved, with a groove following the rope's circle (+0.01), sitting on the rope top, and flanges outside the rope. The cheeks are at ±0.45 … 0.80, the keel is below −0.41, and the axles run through the cheeks. An assert checks that nothing is inside the rope (closest vertex +0.004). The pivot is unchanged. `HANDLE_DROP = 3.0` is at the top of `l2_rides_zip.py`. The manifest note now says rope Ø 0.7. Renders: `R4_trolley_before_after.png` and `R4_trolley_end_before_after.png` (looking down the rope: before, the rope cut into the left cheek; after, it sits in the groove).

## Other renders
`lineup_rides2.png` (same rig as pass 15's lineup): Gantry_16 with a rope and the trolley, Rail_12 on posts, RibbonPost + arm, the pinwheel assembled, Wheel_12, GlideKite, KitePerch, GantryStop_13, SailWall_26, DuckBeam_6 and the dummy.
`pinwheel_runup_view.png`: 60 studs from the hub, eye height 5, 25° off the axle, at Roblox's 70° vertical FOV. `pinwheel_runup_view_zoom.png` is the same eye with a 50 mm lens.

## Still off
- **CanvasCoral / CanvasTeal are the striped awning textures** (2-stud coral / cream stripes, box-UV). The coral vanes, kite panels, stripe and bar tape therefore read candy-striped, not the sheets' solid colours, and the stripe direction changes per face. Fixing this needs a solid canvas variant or UV control, which is a material-system decision; `l2_mat.py` was not touched.
- At the honest player FOV the pinwheel fills about a quarter of the frame height from 60 studs. It reads by colour (coral / cream swirl, teal rings), but the rings are small.
- The crescent finials read as a "molar" from three-quarter views. This is the shared kit crescent (thick and extruded), unchanged on purpose. The pinwheel post's crescent faces the wheel (along X), so it is edge-on in the side views, where the sheet draws it face-on in every view, which is impossible for one crescent.
- Back view of the pinwheel: the post hides the bottom ring as well as the hub (projection only).
- Kite: the tail curl loops look busy from the top view. The bar's teal tape (CanvasTeal stripes) is weak when backlit.
- The duck beam's teal cloth breaks "teal only on what you grab". The card asks for it, and the card wins.
- `L2_ZipGantryStop_13` carries a plain (untwisted) rope stub through the eye and bumper, so the bumper doesn't float. The twisted rope broke the mirror check. In game the real span rope runs through the same place.
- The ZipTrolley mirror check reports 12 unmatched vertices, all from the twisted hanger ropes (rope twist, unchanged code).

## Pass 17 (five named fixes on the pass-16 baseline; everything else unchanged)
Renders: `shots/blender/pass17/` — `C2_pinwheel_front_before_after.png`, `C2_pinwheel_runup_before_after.png`,
`C4_kite_front_before_after.png`, `C4_kite_threequarter_before_after.png`, `C3_kite_bar_40_before_after.png` (backlit, 40 studs),
`C5_duckbeam_before_after.png`, `pinwheel_6views.png`, `glidekite_6views.png`, `lineup_rides2.png`, `pinwheel_runup_view.png`
(BEFORE = pass-16 blends kept in `assets/preview/lobby2/blend_pass16`).
- **C1 solid cloth:** two new indices in `l2_rides_util` (`CORAL`, `TEALC` = Peel, the cream cloth material, with the coral
  `#F58A6E/#E0605A/#9A4468` and teal `#3FA59C/#2E8F8A/#25636E` vertex ramps). Vanes, kite panels and ribbons use them. No new
  texture; `l2_mat.py` / `common.py` untouched; CanvasCoral stripes remain only on the sail wall band and the gantry-stop bumper.
  The wheel's coral ramp runs over z −3R … R, so a turning vane stays between lit and mid and never goes plum.
- **C2 rings:** outer Ø 3.2, tube 0.6; bracket 0.84 × 0.9, reaching the tube centre; spar tip at R − 1.9; the vane stops at R − 1.65
  so the ring hole stays clear. The ring assert still passes: radius 9.0000 / 12.0000, gaps 90.000° × 4.
- **C3 bar:** the whole grip between the bronze caps is solid teal (Peel + teal ramp, shallow tape ridges), Ø 0.6. The caps
  are now Ø 0.8 and the rope ties Ø 0.76. The bar sits near the lit teal stop.
- **C4 kite:** solid coral / cream quarters, one solid teal stripe 1.5 wide. The tails are 7.000 long (asserted arc length),
  and they stream down, back and sideways with their face between front and side, so both views read them. The two run
  parallel: the top view shows two strands with no figure-eight.
- **C5 duck beam:** cloths coral, cream, coral. Lowest hem 3.936, above the 3.800 underside (asserted).

| Asset | tris (pass 16 → 17) |
|---|---|
| L2_PinwheelWheel_9 / _12 | 2860 → 2860 (Peel 1684, TealWood 576) |
| L2_GlideKite | 2388 → 2392 |
| L2_DuckBeam_6 | 1696 → 1696 |

Still off: in backlit close-ups (the camera on the shadow side) the coral reads rose / raspberry. In the lit lineup it reads
coral. The kite's teal reads a little blue under the lavender sky. From 40 studs the 0.6 bar is small but reads teal (it
was cream-striped before). The asset card's table still says bar "Ø 0.5" and the tape is "CanvasTeal"; the Oracle should update the card.

## Pass 18 (one grab language: every ride is grabbed by the kite's bar; only the grab parts changed)
Card: "Grip rule after Stage 1" in `assets/KiteRunRides2.md`. Shared helper `R2.grab_bar(bm, centre, axis, ties, ridges)` in
`l2_rides2_util.py`: the L2_GlideKite bar (3.2 = grip + bronze caps Ø 0.8, grip Ø 0.6, solid teal = Peel + teal vertex ramp
`TEALC`). Renders: `shots/blender/pass18/` (BEFORE = pass-17 blends kept in `assets/preview/lobby2/blend_pass17`; script
`src/art/blender/l2_rides18_views.py`): `G1_pinwheel_front_before_after.png`, `G1_pinwheel_bar_before_after.png`,
`G1_pinwheel_rider.png`, `pinwheel_6views.png`, `lineup_rides2.png` (same rig as pass 17). Rider views: grey dummy, root centre
0.28 below the bar centre, upright, chest against the bar (body 0.8 behind it), hands 3 apart, head drawn 3 wide (worst case).
- **L2_PinwheelWheel_9 / _12:** four teal cross-bars replace the rings. Each bar is centred on the circle at its spar's tip,
  along local X (the axle), clamped at its middle by a bronze block on the spar. The spar runs to the bar again (tip R − 0.75), and the
  vane runs out to R − 0.7 (the 1.65 ring-hole gap is gone). The bars have no tape ridges (wheel budget). Assert: bar centres at radius
  9.0000 / 12.0000, x 0.0000, gaps 90.000° × 4, teal extent 2.88 along X. TealWood part gone (bars are Peel).
  Anchors: bar centres (0, ±R, 0), (0, 0, ±R); Studio: wheel pivot 0.28 above the hub part.

| Asset | tris (pass 17 → 18) | size |
|---|---|---|
| L2_PinwheelWheel_9 | 2860 → 2780 (Planks 176, Peel 1796, Bronze 808) | 3.2 × 18.88 × 18.88 |
| L2_PinwheelWheel_12 | 2860 → 2780 | 3.2 × 24.88 × 24.88 |

Still off: from the front (along the axle) the bars are end-on, so the wheel reads by its bronze caps only. The side and
three-quarter views read teal. On the bottom bar the rider's head (3 wide, root 0.8 behind the bar) overlaps the spar by
about 0.08, because the spar runs down where the head is. If the game puts the root straight under the bar, the head sits fully on the spar.

## Pass 20 (pinwheel wheel rider envelope: card section "Pinwheel wheel — rider envelope"; only `L2_PinwheelWheel_9 / _12`)
Script `src/art/blender/l2_rides2_pinwheel.py` (renders of the builder now go to pass20); views `src/art/blender/l2_rides20_views.py`.
Renders `shots/blender/pass20/` (BEFORE = pass-18 blends kept in `assets/preview/lobby2/blend_pass18`):
`W_pinwheel_front_before_after.png`, `W_pinwheel_threequarter_before_after.png`, `pinwheel_rider.png` (grey dummy, head 3 wide,
root centre 0.28 straight under the bottom bar; front of the rider | side), `pinwheel_edge_on_40.png` (+ `_zoom`, 60 mm lens:
camera in the wheel plane, 40 studs, eye height 5, Roblox 70° FOV), `pinwheel_6views.png`, `lineup_rides2.png`.
Hub, vane colours, bar size, bar positions and pivot are unchanged. Still four-fold (one quarter, turned).
- **W1 fork:** the spar stops 3.6 short of the circle in a bronze cross-yoke 3.2 wide (along X). Two timber prongs (0.26 along X)
  run from the yoke's ends out to bronze sockets on the bar's end caps (prong centre x ±1.6 at the yoke, ±1.75 at the bar).
  Assert (sampled along every edge between the yoke and the bar): clear width **2.959** (≥ 2.9).
- **W2:** each vane column is cut back to the largest radius whose cloth stays 4.8 from every bar centre (in 3D). Assert: nearest
  cloth to a bar centre **4.749** (R 9) / **4.797** (R 12) (≥ 4.5). The vanes are now four petals between the bars.
- **W3:** the vane's trailing side rolls out of the plane toward +X (away from the post; the axle comes from −X): body flat at the
  spar, the free corner 2.85 + hem 0.15. Assert: cloth x **−0.07 … +3.00** (max 2.85–3.15, min ≥ −0.3). Edge-on the wheel is
  ~4.9 deep (bars −1.9 … curl +3.0), with coral and cream both visible.

| Asset | tris (pass 18 → 20) | size |
|---|---|---|
| L2_PinwheelWheel_9 | 2780 → 2988 (Planks 528, Peel 1460, Bronze 1000) | 4.89 × 18.88 × 18.88 |
| L2_PinwheelWheel_12 | 2780 → 2988 | 4.9 × 24.88 × 24.88 |

Still off: at the true player FOV from 40 studs the wheel is small on screen. The curl reads as depth, but cream shows mainly on
the lower vane. Clipping the vanes for the 4.5 clearance takes away the overlapping swirl, so from the front it reads as a
four-petal pinwheel, not the pass-18 swirl. From the front (along the axle) the yokes read as plain bronze planks.

## Pass 21 (pinwheel wheel final form: card section "Pinwheel wheel — final form"; only `L2_PinwheelWheel_9 / _12`)
Script `src/art/blender/l2_rides2_pinwheel.py` (builder renders now go to pass21); views `src/art/blender/l2_rides21_views.py`.
Renders `shots/blender/pass21/`: `pinwheel_three_way.png` (front, wheel_9 on the post: pass 18 | pass 20 | pass 21; blends from
`assets/preview/lobby2/blend_pass18`, `blend_pass20` (new: the pass-20 wheels kept), `blend`), `pinwheel_6views.png`,
`pinwheel_rider.png`, `pinwheel_edge_on_40.png` (+ `_zoom`), `pinwheel12_front.png` (R 12 wheel on the post, rider on the
bottom bar), `lineup_rides2.png` (pass-18 rig). Hub, hub cap, pivot, bars, forks, colours and materials unchanged; still
four-fold (one quarter, turned).
- **Swirl inside the grab circle:** vane disc radius R − 4.5 (4.5 / 7.5). Each vane is the pass-18 hooked lobe rebuilt: 40° wide
  at the hub, 108° at the rim (the rim and its rolled hem overlap the next spar); the trailing side starts off the hub, which
  leaves the open eye round the hub cap. The rim rounds off toward the trailing corner. Solid coral / cream / coral / cream.
  Curl out of the plane toward +X (away from the post): flat at the spar, full at the trailing corner.
- **Arms + forks:** the four timber spars run on past the swirl to the pass-20 yokes; fork, prongs and bars as built in pass 20.
- Asserts: bar centres radius **9.0000 / 12.0000**, x 0, gaps **90.000° × 4**, teal 2.88 along X; fork clear width **2.959**
  (≥ 2.9); nearest cloth to a bar centre **4.501** (≥ 4.0) on both; cloth disc radius **4.500 / 7.500**; cloth x
  **−0.07 … +2.000** (R 9, curl 2.0) and **−0.07 … +3.003** (R 12, curl 3.0) (curl ± 0.15, ≤ 0.3 toward the post).

| Asset | tris (pass 20 → 21) | size |
|---|---|---|
| L2_PinwheelWheel_9 | 2988 → 2988 (Planks 528, Peel 1460, Bronze 1000) | 3.9 × 18.88 × 18.88 |
| L2_PinwheelWheel_12 | 2988 → 2988 | 4.9 × 24.88 × 24.88 |

Still off: the swirl is now small against the cross of arms (more "pinwheel on a ship's wheel" than "giant pinwheel"). The
vanes are narrower crescents than pass 18's broad lobes. Edge-on at 40 studs the swirl is a thin coral/cream sliver; the bars
and forks carry the read. Pass-18 renders `G1_*`, `G2_*`, `G3_*`, `pinwheel_6views.png`, `lineup_rides2.png` and pass-15
`lineup_rides.png`, `rides_4sides_top.png` were overwritten by mistake in pass 21 and re-rendered from the current blends
(pinwheel wheels from `blend_pass18`). They are not byte-identical to the originals, and assets changed after pass 15 show
their current form in the pass-15 sheets.

## Pass 22 (pinwheel wheel FINAL: card section "Pinwheel wheel — FINAL"; only `L2_PinwheelWheel_9 / _12`)
Script `src/art/blender/l2_rides2_pinwheel.py` (builder renders now go to pass22); views `src/art/blender/l2_rides22_views.py`.
The pass-21 wheels are kept in `assets/preview/lobby2/blend_pass21`.
Renders `shots/blender/pass22/`:
- `pinwheel_four_way.png`: front view from the swirl's face side, wheel_9 on the post, pass 18 | 20 | 21 | 22.
- `pinwheel_6views.png`.
- `pinwheel_rider.png`: the dummy (3-wide head) at the bottom bar and at the top bar, front and side.
- `pinwheel_edge_on_40.png` (+ `_zoom`) and `pinwheel12_front.png`.

**What changed**
- **Riding plane (local x = 0):** only the hub drum, the four slim timber arms, the pass-20 forks and the four teal bars. These are unchanged from pass 21.
- **Swirl:** full size again, the pass-18 broad lobes with the rim at R − 1 (8 / 11). It sits on its own plane at x = **+2.6**, carried by a bronze hub spacer (dia 1.7). The domed hub cap with its crescent now sits on the swirl's face. The cloth curls a further **2.0 (R 9) / 2.4 (R 12)** toward +X.
  - I rebuilt the shape with the existing vane code (`VANE_IN = 1.0`) rather than appending the pass-18 meshes. In the pass-18 blends the cloth and the teal bars are one Peel mesh, so the cloth can't be pulled out cleanly.
  - The hem tube now uses every other edge point to stay under budget.
- **Swirl side:** all cloth is on local **+X**, the side the post's axle points to (the post's axle runs +X to the hub). That is AWAY from the post. The card's "x = −1.9 … −5" has the sign flipped: in this asset's frame the post side is −X. The manifest notes say this.

**Asserts** (both wheels)
- Bar centres sit at radius **9.0000 / 12.0000** with x 0, and the gaps between them are **90.000° × 4**.
- Fork clear width is **2.959** (≥ 2.9).
- Cloth x runs **+2.530 … +4.607** (R 9) and **+2.530 … +5.008** (R 12). Every cloth vertex is ≥ 1.9 on the far side, with none on the post side. The rim radius is **8.000 / 11.000**.
- Four-fold symmetry: **0** vertices without a 90° partner, checked everywhere outside the 14-segment hub lathe.
- In `pinwheel_rider.png` no cloth touches the dummy at either bar. The dummy's |x| is at most 1.5 and the cloth starts at 2.53.

| Asset | tris (pass 21 → 22) | size |
|---|---|---|
| L2_PinwheelWheel_9 | 2988 → 2972 (Planks 528, Peel 1332, Bronze 1112) | 6.51 × 18.88 × 18.88 |
| L2_PinwheelWheel_12 | 2988 → 2972 | 6.91 × 24.88 × 24.88 |

**Still off**
- **Feet hit the yoke at the top bar.** The upright body hangs toward the hub, and its feet (3.28 below the bar) reach the bronze yoke (top 3.3 below the bar). That leaves about 0.02 clearance: timber, not cloth. This dates from pass 20. If it matters, shorten the body envelope or move the yoke to `FORK_L` 4.0.
- **Swirl hides the arms and bars from the far side.** Seen from the far side, the big swirl covers most of them; only the bar ends show past the rim. From the post side the arms and bars read in front of the cloth.
