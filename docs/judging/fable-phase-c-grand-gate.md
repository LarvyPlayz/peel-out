# Fable — Grand Phase C Art Gate (Suncrest, Windmill Terraces, Starlight)

Judge: Fable (art director). Date: 2026-12-10. Place version 39, Play Solo captures.
Judged: the 12 frames `assets/preview/C2_Suncrest_*`, `C3_Windmill_*`, `C1_Starlight_*` against the 14 Zero-Obby rules, plus my earlier rulings in `fable-c2-suncrest-gate.md` and `fable-c1-starlight-regate.md`.

## 1. Verdicts

| Map | Verdict | Hard rule hits | What still stands between it and a clean pass |
|---|---|---|---|
| Suncrest Plaza (`Hub`) | **PASS AFTER GLBS** | none | One exposure fix (P1) before Phase D sign-off. Rest is polish. |
| Starlight Courtyard (`Course_3`) | **PASS AFTER GLBS** | none | T3 was not in any frame; one Spawn Dusk still confirms it. Two small polish items. |
| Windmill Terraces (`Course_1`) | **FAIL as captured → PASS AFTER GLBS + W1–W5** | Rule 4 (leaderboard) | Plus three art-director blockers: gallows crane, hero frame is a wall, the mill faces the void. |

**`RoundService.ARENAS` ruling: not yet.** Add `"Course_1"` in the same change as W1–W5, after one Play re-check. It does not wait on the nine GLBs: `Hub` and `Course_3` are already in rotation on fallbacks. Reason in §6.

## 2. How this was checked, and three corrections to the brief

| Claim | Evidence |
|---|---|
| Visual reads | The 12 frames, plus 3–6× crops of six small regions. |
| Coordinates, yaw, part choices | `src/tools/maps/WindmillTerraces.luau`, `Hub.luau`, `FlowLab.luau`, `Kit.luau`, `WorldFX.client.luau`, `SpeedrunService.luau`. |
| White clipping | Pixel count of near-white (all channels ≥ 248) per frame. |

Corrections:

1. **"0 other maps" is not literally true.** `C2_Suncrest_SW_Skirt` has a ~25 px hazed island with a spire and its cloud sea on the right horizon. By direction and shape it is `Course_1`. `C3_Windmill_Tower_Gallery` has two ~12 px green-topped lenses top right, most likely Hub's `SkylineRock`s. This is what I warned about in the Starlight re-gate. Ruling in §3.
2. **The windmill faces away from the map.** `WindmillTerraces.luau:212–213` yaws the tower front to the north-east, out over the cliff corner. The door and the turning sails point at the void. The Start, Terrace, Barn, Lookout and pond are all south-west of it. Only `C3_Windmill_Tower_Gallery`, shot from outside the island, shows the face.
3. **T3 (bridge underside) is not in any of the four Starlight frames.** I cannot confirm it.

Not checked: motion, the Windmill underside (no low frame), every number in the fix lists (starting values, not rendered), the part budget after the W fixes, and whether `Kit.glow` is Neon.

## 3. Rule 11 ruling (all three maps)

My own gate test said "zero foreign pixels". The 6,000-stud cross does not meet that in daylight, and no spacing will.

**Amended rule 11:** a foreign map fails only if it is wider than about 30 px at 1222-wide capture or shows readable gameplay shapes. A hazed speck on the horizon counts as skyline, which §2.2 rule 6 asks for anyway.

On that reading all three maps pass. Do not add fog. If the owner wants literal zero, hide non-current maps on the client with `LocalTransparencyModifier`; I do not think it is worth the code.

## 4. Suncrest Plaza re-gate — PASS AFTER GLBS

### What you asked me to check

| Item | Result | What I see |
|---|---|---|
| Hero spawn over the 2.2 rim | **PASS** | Rim is knee-high. Water, monument, arch with lanterns, the Launch Deck sign through the arch, trampoline in the right foreground and the kick wall are all in frame. |
| Hook Rock | **PASS** | Reads as a moored rocklet with the ring under it and two bunting lines. The gallows is gone. A little small; not worth a change. |
| Launch Deck gates | **PASS** | All four have bases and copings. Starlight is stone with aqua inlay. The Windmill finial now reads as a windmill. Practice Park arch is a smooth hoop. Signs grounded. |
| Angled timber leaderboard | **PASS** | Posts, terracotta cap, cream text, readable from the deck centre. |
| SW skirts and buttresses | **PASS AFTER GLBS**, two polish items | One skirt height, one hem, junction closed. Faces are still flat fallback wedges. See P3 and P4. |
| Other maps | **PASS** under §3 | One ~25 px speck in `SW_Skirt`. |

### Scorecard

| # | Rule | Now |
|---|---|---|
| 1 | Flat underside | PASS AFTER GLBS |
| 2 | Truss | PASS |
| 3 | Glowing floor disc or square | AMBER — the Start medallion clips to white and sits in a white strip square (P2) |
| 4 | Slab with no base or cap | PASS — Waterfall Cliff is backed by rock and capped; board is grounded |
| 5 | Empty flat top | PASS — meadow patches and roof inlays; roofs still sparse |
| 6 | Sheer face | PASS |
| 7 | Neon line | PASS — the chute kerb is a bright cyan line against the sky from the spawn; tolerable |
| 8 | Zig-zag texture | AMBER — herringbone kept on the fountain ring only, as S12 option (b) intended |
| 9 | Floating text | PASS |
| 10 | Ball tree | AMBER, as agreed, until the wave-2 tree mesh |
| 11 | Other map | PASS under §3 |
| 12–14 | Banana, glow, pads | PASS (14 after GLBs) |

### Polish, in order

**P1 — Exposure under `SKY`. Do this before Phase D sign-off.** 10.4 % of `Slice_Spawn` is clipped white (4.7 % in the aerial, 4.8 % on the deck). The courtyard paving and the stucco are one flat white, so the paving loses its joints and "cream = kick" rests on the kick wall's dark frame alone. This is the "cream must not clip" check from my C2 §4, and it fails.

- `WorldFX.client.luau:20`: `SKY.Lighting.Brightness` 2.6 → 2.2. `Course_1` no longer uses `SKY`, so this only moves the Hub and the two legacy courses.
- If paving still clips: `PAVE` in `Hub.luau` one step darker (about `E3CFA8`).
- Done when the courtyard shows texture and the kick walls are still the lightest verticals.

**P2 — Start medallion (shared, `Kit.luau:711–716`).** White disc, brass centre, white square outline: on every day map it reads as a fried egg in a glowing frame. Colour `C.medallion` about 20 % darker and warmer, and build the four frame strips with `prop` in the same stone instead of `Kit.glow`. Colour and material only; `Name / Shape / Size / CFrame` are the checksum rows, so `646949750` should hold. Confirm it.

**P3 — Corner and buttress lobes.** The lobe corners and junction buttresses are smooth pale eggs on a flat wall. Same note as Starlight T1: re-judge them beside the stratified `CliffSkirt` GLBs. If they clash, the `CliffSkirt_Corner` mesh becomes a wave-2 requirement.

**P4 — Lookout Rock and keel (`SW_Skirt`).** Yes, the Lookout column hangs below the skirt hem with a rounded end, like a pier stuck on the side. Add one inward-leaning root so it grows out of the keel: `blob("RockRoot", v3(-62, -30, -58), v3(22, 30, 20), ROCK_DK, LIME_M)`. The keel itself is a chocolate double scoop under a tan skirt; pull its colour toward `ROCK_DK` so it is the same rock in shadow.

**P5 — Roof planters.** Still one or two dots per 56-stud roof. Three per roof, as S7 asked.

## 5. Windmill Terraces first gate — FAIL as captured

The layout is good and the live `WindmillTower` mesh is the best single asset in the game. One rule fails and three things I am ruling on as art director block the pass. All are cheap.

### Scorecard

| # | Rule | Now | After GLBs | After W | Where it shows |
|---|---|---|---|---|---|
| 1 | Flat underside | amber | amber | pass | Flat wedge skirts with open seams; a lawn-green sliver shows through one seam (`Meadow` cylinder side is `LAWN`). Underside not shot. |
| 2 | Truss | pass | pass | pass | Builder asserts none. |
| 3 | Glowing floor disc or square | amber | amber | pass | Start and checkpoint medallions read as fried eggs on the lawn (P2). Tailrace is a bare teal strip. |
| 4 | Slab with no base or cap | **FAIL** | FAIL | pass | The speedrun leaderboard is `SpeedrunService`'s default: a bare 14 × 18 dark slab on the lawn, behind the Start. Kick walls have no `trim`. |
| 5 | Empty flat top | pass | pass | pass | Terrace deck is large but carries the chute, pads, bales and paving fields. |
| 6 | Sheer face | amber | amber | pass | 18-stud Terrace and Lookout faces have a base course and coping only. `retain()`'s comment promises a mid band that the code never builds. |
| 7 | Neon line | pass | pass | pass | |
| 8 | Speckle or zig-zag | pass | pass | pass | Brick and plaster read as materials. |
| 9 | Floating text | pass | pass | pass | Sign is grounded and legible. |
| 10 | Ball tree | amber | amber | amber | As agreed, until the wave-2 tree mesh. Cypresses are fine. |
| 11 | Other map | pass | pass | pass | Under §3. |
| 12 | Beige banana | pass | pass | pass | |
| 13 | Glow that is not an object | pass | pass | pass | Lanterns are objects. |
| 14 | Pad reads as launchpad | pass | pass | pass | Fallback trampolines read correctly. |

### The items you asked about

**Live `WindmillTower`, Timber Gallery, rotor mounting.**

- Tower: approved. Painted stucco, stone base, shingle cap, shutters. It is richer than the kit boxes around it, and that is fine for the hero.
- Rotor mount: height and axis are right, the axle bracket covers the eave shadow. The fallback rotor (flat red boards, a 6.5-stud disc hub) is solved by the `WindmillRotor` GLB.
- Gallery: the horseshoe is open across the front by design. From the front it reads as two thick timber ears, from the air as a collar. It needs supports to read as a mill stage (W6).
- **Facing: wrong.** See correction 2. Ruling: turn the mill to face south-south-east (W3).

**Start sightline: tweak the Start.** The Start is 16 studs from the Terrace's rounded corner, so an 18-stud wall fills half the hero frame and only the cap shows. This is the Suncrest fountain-wall problem again. Moving the Start 14 studs south to `L(-30, 0, 44)` puts the sightline over the south face at 31 studs and clears the tower down to the Hilltop coping (computed from source, not seen).

**Grapple crane: swap it.** A single post, a single arm and a hanging loop is the gallows I banned in Suncrest, and it shares the skyline with the mill. A mill pulley line does not work with the ring where it is: a straight line from the tower eave through the tested ring point needs a 16-stud mast on the barn ridge, on top of the Barn-ridge spawn and banana B3. Hook Rock needs no mast, keeps the `GrapplePoint` where it was tested, and makes "ring under a moored rock" the grapple signal on both day maps (W2).

**Wheel Wall, barn gable, chute sides, leaderboard.**

- Wheel Wall: reads as a billboard on a roof. Pass `trim` (W7).
- Barn: reads as a barn. The roof courses alternate red and tan and read as a circus tent; make them brown (W8). The gable is fine.
- Millrace Chute: a solid aqua wedge with aqua sides is a water slide. Clad the sides in timber so it is a mill flume (W5).
- Leaderboard: not grounded. Rule 4 (W1).

**Morning lighting and palette separation.**

- Readability is good: bananas, pads, kick walls and the sign all read at once.
- It is not morning. `MORNING` runs `Brightness 2.8`, brighter than `SKY`, at 10.4 h with short shadows.
- Separation from Suncrest is carried by the buildings alone (brick, orange tower, red barn against white stucco and terracotta). The ground is the same mint: sampled lawn is (181, 255, 168) here and (136, 254, 193) in Suncrest, both with green clipped. Trees, trampolines, chute colour and void are shared too. W9 fixes the ground and the light.

### Fixes, in priority order

Gate-blocking: W1–W5. Ride-along polish: W6–W10. W2, W3 and W4 change collision or spawns, so they need one Play re-check; do them before any PBs exist on `MapVersion.Course_1 = 3`.

**W1 — Leaderboard (rule 4).** Hand-place it, as `Hub.luau:610–619` does, so `SpeedrunService` stops making the bare slab. Copy those six props with:

```lua
local boardCF = CFrame.lookAt(L(-6, 10, 32), L(-30, 10, 44)) -- right of the Start's view axis, against the Terrace south face
-- cap: SHINGLE / WOOD instead of TERRA
```

It also furnishes the blank wall in the hero frame.

**W2 — Hook Rock replaces the crane. `WindmillTerraces.luau:439–443`.**

```lua
local grapple = Kit.grapple(L(-12, 50, -28), geo) -- no craneBase: hook plate top = 54
blob("HookRock", L(-12, 58.9, -28), v3(13, 10, 11), ROCK, LIME_M)
blob("HookRock", L(-10.5, 57.5, -27), v3(7, 6, 6.5), ROCK_DK, LIME_M)
blob("HookRockTop", L(-12, 61.6, -28), v3(12.4, 4, 10.6), LAWN)
Kit.stringLights(L(-7, 58, -28), L(23.5, 69, -32.6), deco, 8)  -- moored to the tower eave
Kit.stringLights(L(-17, 58, -28), L(-46, 24, -28), deco, 8)    -- moored to the barn ridge
```

Delete the `CranePost` resize block. The solid post goes with it, so re-run one swing.

**W3 — Turn the mill to face the map. `:212–213, 296, 462`.**

South-west, where most players are, is not possible: the Hilltop-to-Gallery trampoline sits on that diagonal and the gallery must stay open under the sails. South-south-east is the nearest yaw that keeps the pad under the gallery.

```lua
local TOWER_AT, FACE = L(34, 36, -34), v3(0.574, 0, 0.819) -- bearing 145°: door opens onto the Hilltop deck, sails face the Lookout and the chute landing
local towerCF = CFrame.lookAt(TOWER_AT, TOWER_AT + FACE)
local PAD_DEG = -80 -- world bearing 225°: the pad and B10 stay at the positions already tested
-- HILL_PAD (:296) and B10 (:462): galleryAt(180, …) → galleryAt(PAD_DEG, …)
```

- Sail disc then spans (26.5, −15.0) to (54.4, −34.6) at Y 55–89: 19 studs over the Hilltop deck, and 4.8 studs clear of the pad's column.
- The pad lands 25° (about 6 studs of arc) from the horseshoe's open end. If that is too tight in play, 135° gives 35°. Anything from 135° to 150° is in tolerance.
- The gallery spawn (`galleryAt(-90)`) moves to the west-south-west and still clears every spawn by 24.
- Re-run the rotor overlap check and the Hilltop-to-Gallery bounce.
- If Opus finds a route conflict, keep the current yaw and say so. I will then accept it, but the thumbnail must be shot from the north-east.

**W4 — Start. `:446–448`.** `Kit.start(L(-30, 0, 44), course)`, `FACING = v3(0.63, 0, -0.77)`. `Spawn_2` at (−36, 0, 58) is then 15 studs away and trips the 24-stud assert; Opus re-seats it and checks checkpoint 5. Done when the Start frame shows the mill from the Hilltop coping up.

**W5 — Chute sides. After `:274`.** Collision unchanged.

```lua
for _, s in { -1, 1 } do
	prop({ Class = "WedgePart", Name = "FlumeSide", Size = v3(0.3, 18, 26), CFrame = CFrame.new(L(20 + s * 6.15, 27, 1)) * CFrame.Angles(0, math.pi, 0),
		Color = TIMBER, Material = PLANKS }, deco)
end
```

`ChuteKerb` colour `F2FDFF` → `HUB_BROWN`, so the flume has timber rails.

**W6 — Gallery struts.** One diagonal `HUB_BROWN` strut under every second segment, from the outer underside (r 13.5, Y 51) back to the wall (r 9.8, Y 46). Five props, all below the deck.

**W7 — Kick-wall trim. `:194, 204, 205, 309–311, 340`.** Pass `{ base = STONE, cap = SHINGLE }` to each `Kit.wjWall`.

**W8 — Small colour edits.**

- `:167` `Meadow`: `Color = ROCK`, plus a 0.05-thick `LAWN` disc on top (the S3 fix). Kills the green sliver.
- `:386` `PondRim` / `PondWeir`: `COPING` → `STONE`. Cold white slabs again (Suncrest S4).
- `:320` `ShingleCourse`: `SHINGLE:Lerp(HUB_BROWN, 0.35)`.
- `:114–117` `retain()`: build the promised mid band, 0.9 tall at 55 % height, 0.1 proud, `STONE:Lerp(SANDSTONE, 0.5)`.
- `:370` `Tailrace`: a 0.3-high `STONE` kerb either side.

**W9 — Ground and light.**

- `:42` `LAWN`: `6CC35E` → about `7DB84A` (warm meadow green). The wheat field then sits in a farm, not on a mint disc.
- `WorldFX.client.luau:60` `MORNING`: `Brightness` 2.8 → 2.2, `ClockTime` 10.4 → 9.2, `ColorShift_Top` → (255, 226, 176).

**W10 — Re-judge after import.** Rotor, lanterns, trampolines, fungi and skirt faces all change with the GLBs. One low south-west frame must show the underside.

Budget: W1–W8 add roughly 45 parts. The builder asserts 650; I did not read the current count.

## 6. Why `Course_1` waits

- The code's own contract is "add once Windmill Terraces passes its gate" (`RoundService.luau:15`), and it does not pass yet.
- W2, W3 and W4 change a solid post, the gallery's position and a spawn. Turning rotation on first means a second physics pass and a layout that shifts under players.
- The wait is one rebuild and one Play check. Physics and the 14 spawns and 6 power-up spots already meet the tag contract, so nothing else is missing.

## 7. Starlight Courtyard final check — PASS AFTER GLBS

| Item | Result | What I see |
|---|---|---|
| S1, other maps | **PASS** | `Aerial_Day` and `SE_Underside` are clean. The white dots in SE are particles. |
| T1, corners and keel | **PASS**, one polish item | Three tiers, each narrower, matte. Corners are slim and tucked in. The top tier is a thin saucer brim with a knife edge and a visible gap under the hem. |
| T2, power-up lantern | **PASS** | The globe holds a sphere with a gradient. Iron equator band, cap, pole and brass foot all read. The deck is no longer painted pink. |
| T3, bridge underside | **not shown** | No frame includes it. |
| Summit start gate | **PASS** | Timber gate with bunting, seen at player eye. |
| `STARLIGHT COURTYARD` board | **PASS** | Cream text on timber, sill visible. The timber goes black at dusk, so posts and cap do not read. |
| Skirt faces | PASS AFTER GLBS | Flat panels with slits between them. |

Polish:

1. **Keel shoulder. `FlowLab.luau:539`.** `Vector3.new(178, 18, 178)` at Y −43 is a 10:1 lens. Try `Vector3.new(160, 34, 160)` at Y −51 (top stays at −34). My number again, not Opus's build.
2. **Unidentified object.** A red bar over a navy block in the top-right corner of `Summit_Eye`. If it is the capture avatar's accessory, ignore it. If it is map geometry, it floats; Opus to identify.
3. **Board at dusk (optional).** One bracket lantern on the cap so the timber reads as timber.
4. The pale shape on the lawn in `LivePowerup` is a flush herringbone arrow inlay. Matte, not a glow. No action.

## 8. (A) solved by the nine GLBs, (B) still needs an edit

| Asset | Suncrest | Windmill | Starlight |
|---|---|---|---|
| `CliffSkirt_A/B/C` | Skirt faces (A). Corner eggs: re-judge (P3). | Skirt faces (A). Green sliver is W8 (B). | Skirt faces and slits (A). |
| `Trampoline` | A | A | A |
| `HangingLantern` | A (incl. Twilight gate) | A | A |
| `FungiCluster_A/B/C` | A | A | A |
| `WindmillRotor` | Gate finial (A) | Hero rotor (A). Facing is W3 (B). | — |

Everything in P1–P5, W1–W9 and Starlight polish 1–3 is (B).

## 9. One priority list

| # | Map | Fix | Blocks |
|---|---|---|---|
| 1 | Windmill | W1 leaderboard | Gate, `ARENAS` |
| 2 | Windmill | W2 Hook Rock | Gate, `ARENAS` |
| 3 | Windmill | W3 turn the mill | Gate, `ARENAS` |
| 4 | Windmill | W4 Start position | Gate, `ARENAS` |
| 5 | Windmill | W5 flume sides | Gate, `ARENAS` |
| 6 | Suncrest | P1 `SKY` brightness | Phase D sign-off |
| 7 | All | P2 Start medallion (`Kit.start`) | — |
| 8 | Windmill | W8 colour edits, W7 trim, W9 ground and light | — |
| 9 | Starlight | One Spawn Dusk frame for T3; identify the red object | Starlight sign-off |
| 10 | Windmill | W6 gallery struts | — |
| 11 | Suncrest | P4 Lookout root and keel colour, P5 planters | — |
| 12 | Starlight | Keel shoulder | — |
| 13 | Suncrest, Starlight | P3 re-judge corner lobes after import | Wave 2 decision |

## 10. Re-shoot

After W1–W5 and the import, in Play:

- Windmill: the same four frames, with Spawn taken from the new Start. Add a low south-west underside frame and one frame from the Lookout looking up the chute at the mill.
- Suncrest: `Slice_Spawn` only, after P1.
- Starlight: Spawn Dusk, for T3.
