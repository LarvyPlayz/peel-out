# Kite Run dress notes (Batch 3, 2026-12-11)

Tool: `src/tools/maps/KiteRunDress.luau` (re-runnable, Edit mode). Look target: `refs/key/KR1_kiterun_start_paintover_r1.png`.
Final place version **171** (Studio in Edit, saved, lock FREE, no `_Import` folder left).

## How to re-run
1. Rebuild: `tools/maps/KiteRun.luau` (it destroys and recreates the whole map, including `Dress`).
2. Dress: `return loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/tools/maps/KiteRunDress.luau?t=" .. os.clock()))()`
   It destroys `KiteRun.Dress` and any `DressMesh` left inside ride Models, rebuilds everything, and asserts that the collision
   checksum (the builder's own formula) is the same before and after.
3. Feature Gym (not run in this batch): pass the map root to the chunk, `loadstring(src)(workspace.Maps.FeatureGym)`; it then only
   runs `dressFeatures` (restyle by CollectionService tag, feature-art.md table). On Kite Run it found 0 feature parts, as expected.

## Collision lock
- Start state: sync of `FinishLast.client` only (Lobby2Spawn deliberately NOT pushed), rebuild with `E_LOWestSail` + `FinishLast`.
- **New baseline: 447 parts, 10 bananas, checksum 383818545 over 159.** Every dress run printed 383818545 / 159 (unchanged).
- What the dresser changes on greybox Parts: Material / MaterialVariant / Color / Transparency only (hidden: `Pier`, section
  shafts it replaced, fences behind sail walls, the greybox ride visuals inside Trolley / Arm / Wheel / Kite, `WheelPost`,
  `SwingPole`, `DuckBeam` / `DuckPost`, zip frame posts it replaced, rail posts). Net screens 0.6 -> 0.7 transparency.

## Stage 0 - assets
- MaterialVariants: `L2_Petal`, `L2_Cloud` added (the other 17 were present).
- 45 models inserted by id and normalized with the pipeline.md s4 recipe into ReplicatedStorage.Assets (44 + `L2_KiteMast` later).
  Every size within 2 % of the manifest (most exact); pinwheel wheels 6.51 x 18.88 x 18.88 / 6.91 x 24.88 x 24.88 = pass-22 full swirl.
- Measured local axes confirmed kit B: wall pieces out = +Z, along = +X, up = +Y.
- `L2_FarIsle_A/B` imported but no longer placed (Stage 5 cut).

## Stage 1 - structure (what and why)
| Family (count) | In-world reason | Route reason |
|---|---|---|
| Stucco workshops: C, M x2, MLow, G, Apron, W, Q, Lane, T1, C_G3N, C_TT, D_LiftTower (`L2_Stucco`) | the kite-makers' workshops | the solid blocks you land on / climb read as buildings, not boxes |
| `L2_Flagstone` roof slab (25) | flat roofs people walk on | marks the walkable top, 0.05 above the Part |
| `L2_KR_Coping_12` (211) + corners (73) | stone roof edge | shows exactly where a roof ends (flat, no fake rail) |
| `L2_KR_Quoin_12` (99) | stone corners of a stucco house | corner silhouettes read from far away |
| `L2_FootSkirt_A` (118) | stone foot where wall meets water / deck | hides the Part / water seam |
| `L2_KR_Window` (54, x1.3 on walls over 20 tall) | workshop windows | scale + life on big walls; only on workshop walls, never on sails / parapets / rims |
| `L2_TrimCourse` (26) | string course between storeys | scale on tall walls |
| `L2_KR_Door` (2) | a door where a deck meets a wall | only where someone could walk out (Apron by F, one more); no door into water |
| `L2_VineDrape_A/B` (16), `L2_Blossom` (11) | town greenery | softens the two largest faces per block; blossoms only on window sills |
| Lantern pods + brackets (13 incl. rides) | lamps where people walk | door lamps + one at every ride start (gantries, pinwheel / ribbon posts, kite perch): light = "start here" |
| Plank decks: S A B D E F H N Perch KitePier K1 CrowsNest + section decks C/D/E (`L2_Planks`) | timber pier decks | standing surfaces read as timber |
| `L2_KR_DeckEdge_12` (145), `L2_KR_DeckScroll` (80) | deck edge beams + volutes | mark every deck edge you jump from |
| Pier stacks: `L2_KR_PierFoot_5` (45), `L2_KR_PierPost_12` (63), `L2_KR_PierCapital_5` (28) | what holds a deck up | grounds every deck in the water; scale 0.6-1.4 with the deck (KR1's fat post), shrunk until clear of ramps / rides |
| Basin: aqua `#56CFC8` + `Skywater_Caustic` Texture (16 studs, WaterFlow Speed 0.4) | calm skywater | the catch floor reads as water, not a Neon slab |
| Rim: `L2_StoneFace` pink + coping | stone kerb of the pool | marks the basin edge |
| `L2_SailWall_26` (7) in front of FenceE / FenceS / FenceW / SailWall (Parts invisible) | windbreak sails of a kite town | shows where the invisible edge barrier is |
| Sails / cheeks `L2_Peel` cream, seams + pennants coral, nets `L2_Planks` 0.7 in a bark frame | cloth screens / timber lattice | containment still visible; framed so it reads as a screen |
| Kick walls `L2_Peel` (cream + amber band kept), frame posts timber | Kit's kick wall | the one wall you kick stays the lightest vertical |
| Kerbs / wheel footing `L2_StoneFace`, slide ramps `L2_Planks` | stone and timber | one material system |

## Stage 2 - rides
- Kite Lines (5): `L2_ZipGantry_16` at every mast, `L2_ZipGantryStop_13` at KL1 / KL2 / KL3 stops (KL1 stretched Y 1.08 + 0.12 lift),
  `L2_ZipRope_8` x51 along the spans (greybox rope hidden), `L2_ZipTrolley` inside every `Trolley`. Long Drop stop (97 tall from the
  water) and Bell Line stop (needs eye 13 vs 11) keep their greybox frames, restyled Bark / Planks / coral pad.
- Peel Rails: `L2_Rail_12` x35 (spiral: one per chord), `L2_RailEnd` x22, `L2_RailPost_6` x16 where greybox posts stood, each on a
  Bark column + small stone foot down to the water / deck.
- Ribbon Posts (2): `L2_RibbonPost` (+ stone plinth / bark column where the arm height leaves a gap), `L2_RibbonArm` inside `Arm`.
- Pinwheels (3): `L2_PinwheelPost` (+ support), `L2_PinwheelWheel_9` / `_12` inside `Wheel`, swirl on the far side from the post.
- Glide Kite: `L2_GlideKite` inside `Kite`; `L2_KitePerch` on W's roof beside the pier start (the 6-wide pier is the run-up lane).
- Duck beam: `L2_DuckBeam_6` centred at x 173.5 so its east post stays on the ramp's west half; west post on a bark column.
- Finish: `FinishArch` posts -> pier-post pillars on stone feet, beam timber, banner coral with cream FINISH text, `E_Bell` bronze +
  `Sway`; Kite Run leaderboard in a timber frame; Start gate timber, brass insets -> bronze, gold-ish bunting -> coral.
- **Moving parts checked in Play:** trolley mesh rode with the rider (4.5 above the root mid-line, = HangDrop); pinwheel mesh turned
  with `Wheel` (11.7 deg in 0.5 s, identical). Ribbon arm and kite: not seen in a ride (a standing jump does not catch the Ribbon
  Post; I stopped testing per the test budget). They sit inside `Arm` / `Kite` exactly like the trolley / wheel, which move by pivot.

## Stage 3 - light, sky, backdrop, life
- LANTERN preset via WorldFX (unchanged). **Sky v2: swapped** (the four side ids in WorldFX `LANTERN.Sky` -> `119180934820202`).
  Before / after from the start deck: `shots/kiterun/dressed/sky_before_v1.jpg`, `sky_after_v2.jpg` (soft painted streaks, gradient
  unharmed). Revert = Ft `115700377716065`, Bk `137143950997605`, Lf `123282878657953`, Rt `131069462555316`. (Logged here, not in
  decisions.md: the addendum forbids editing it.)
- Backdrop: `L2_CloudFloor` (x1.8) under the basin; cloud banks: two `L2_Cloud_C` north (screen the greybox lobby), `L2_Cloud_A`
  east + west, `L2_Cloud_B` south; 3 `L2_KiteMast` + `L2_KiteMast_Sway` on basin corners (kite town, shows the wind); 3 far kites.
- Life: `FlutterZone` on F and Q, `FireflyZone` over every basin trampoline (9: the way back up).

## Stage 4 - look rounds (Play, player height, LANTERN; shots in `shots/kiterun/dressed/`, `round1/`, `round2/`)
- Round 1, three biggest differences from KR1 -> fixed: (1) the Kite Tower nets read as tinted glass slabs -> bark frames,
  transparency 0.7, darker timber; (2) backdrop: far isle too close / saturated, greybox lobby visible north -> isles pushed out,
  north cloud banks; (3) the section-C legs became pier stacks that grew into the Q slide ramp and big-deck posts were skinny next to
  KR1's fat post -> fit-check (shrink until clear, else keep the greybox shaft restyled) and scale 0.6-1.4 with the deck.
  Also fixed in round 1: window columns clashed with quoin claims (33 -> 54 windows); kick-wall frames near-black -> timber.
- Round 2 -> fixed: (1) walls / roofs paler than KR1's pink -> stucco `#E3A79C`, roof `#E7BBAE`; (2) pods + window panes read
  saturated yellow (bananas only) -> glow `#EE8C6C` amber-peach (judged in Play); (3) north cloud bank hung at eye level as a lone blob
  -> lowered / reshaped into banks.
- Round 3: final shots, the two addendum checks, cost.
- Addendum checks (round 3, once each): **(a) PASS** - from Start, standing under the arch and jumping (root apex 37.07, B10 at 36.6):
  HUD stays "0/10"; FinishLast parks B10 client-side. **(b) PASS** - pushing west at 30 studs/s off LO at z 49 / 62 / 75: root stops at
  x -7.8 (sail face x -9), stays on LO (y 68.47).
- Progress clip: `docs/progress-clips/2026-12-11_1659_kite-line-dressed-ride.mp4` (README line added).

## Stage 5 - cost (Play, SceneAnalysisService, Studio capped at 60 fps)
| Measure | Start deck | TT | Budget (style.md s6) |
|---|---|---|---|
| Visible tris, quality 3 / auto | 155k / 157k | 176k / 176k | <= 600k |
| Visible tris, level 10 (shadows on) | 489k (332k shadow) | 477k (299k shadow) | <= 600k |
| Draw calls, quality 3 / auto | 119 / 119 | 141 / 139 | <= 250 |
| Draw calls, level 10 | 384 (213 shadow) | 399 (188 shadow) | <= 250 (non-shadow 171 / 211) |
| Frame time (all levels) | 16.7 ms | 16.7 ms | Studio cap; real phone not measured |
| Overview from the SW, quality 3 | 582k tris, 209 draws | | |
- Unique meshes in KiteRun: 133 -> **119** after cutting `L2_FarIsle_A/B` (budget <= 120). MeshParts 2263, BaseParts 2827.
- PointLights in KiteRun: 23 (pods 13 + existing); WorldFX keeps only the 4 nearest GlowBreathe lights on (12 enabled when sampled).
- Material sets: 19 L2 variants exist (Petal + Cloud added) vs the "<= 18" line; texture memory not measured directly.
- At level 10 shadows double the draw calls past 250; the budget line was written for non-shadow passes (shadows render only at 6+).

## Not dressed / still off
- Lobby2 (Peelhaven) still shows over the north cloud banks from the high points (LO, TT); hidden from the low decks.
- Long Drop and Bell Line stop frames stay greybox geometry (restyled): the kit gantry cannot reach (97 tall / eye 13).
- `C_Leg` at (171, 95), `D_Loft2Post`, `D_RidgePost`, `D_LoomMast` stay thin greybox shafts restyled Bark (no room / not under a deck).
- D_LiftTower (9 x 8 footprint) has quoins but no windows (too narrow for a 1.3 window between quoins).
- Pinwheels read thin edge-on from their take-off lanes; pods still bloom warm-bright at quality 10.
- The FenceW sail wall fills the right third of the start view (KR1 shows open sky there); it is the edge barrier, so it stays.
- Third-person shots (D9, D11) do not show the avatar (fixed scripted camera); the moving meshes are what they check.
- Arm / kite follow not observed in a ride (see Stage 2).
