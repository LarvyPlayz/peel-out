# Fable — Final Phase C/D Re-Gate Sign-Off

Judge: Fable (art director). Date: 2026-12-10. Place version 41, Play Solo captures.
Judged: the 8 frames named in the brief, against `fable-phase-c-grand-gate.md` (W1–W10, P1–P5, T3) and the 14 Zero-Obby rules.

## 1. Verdicts

| World | Verdict | Hard rule hits | Still owed |
|---|---|---|---|
| Windmill Terraces (`Course_1`) | **PASS AFTER GLBS** | none | Confirm the west flume side in Studio (§3). Polish only otherwise. |
| Suncrest Plaza (`Hub`) | **PASS AFTER GLBS + P1b** | none | P1 is only half met: the courtyard still clips. One exposure edit rides the morning rebuild (§4). |
| Starlight Courtyard (`Course_3`) | **PASS AFTER GLBS** | none | T3 confirmed. Nothing blocking. |

**`RoundService.ARENAS` ruling: `"Course_1"` is APPROVED to stay live.** `RoundService.luau:16` reads `{ "Hub", "Course_3", "Course_1" }`. W1–W5 were the gate; all five show in frame (W5 on one side). Nothing left on Windmill touches collision or spawns, so three-arena rotation does not wait on the GLBs.

## 2. How this was checked

| Claim | Evidence |
|---|---|
| Visual reads | The 8 frames plus 2–8× crops of six regions. |
| Fix values | Read in `WindmillTerraces.luau`, `Hub.luau`, `FlowLab.luau`, `Kit.luau`, `WorldFX.client.luau`, `RoundService.luau`. |
| Clipping | Pixel counts per frame, two metrics (§4). |
| Dusk hot spots | Luminance per region in `C1_Starlight_Spawn_Dusk`. |

Taken from the brief, not checked by me: 0 Luau errors, checksum `646949750` over 67 parts, the Hilltop-to-Gallery bounce (`Y 64.03`), 0 rotor collisions, the part budget. I did not open Studio. No motion was judged in any gate so far.

## 3. Windmill Terraces — PASS AFTER GLBS

| Fix | Result | What I see |
|---|---|---|
| W1 leaderboard | **PASS** | Timber board on two posts with sill and shingle cap, against the Terrace south face. Readable from the Start. Rule 4 cleared. |
| W2 Hook Rock | **PASS** | Moored rocklet with grass lens, ring under it, festoons to the tower eave and the barn ridge. The gallows is gone. |
| W3 mill faces SSE | **PASS** | Door, stone surround and the full sail disc face the Terrace and chute landing in `Tower_Gallery`. |
| W4 Start | **PASS** | The mill shows from the gallery up over the Terrace corner; the board and mid band furnish the wall. The sails are about 74° off-axis from here, so they read as a red sliver. That follows from my own W3 yaw. |
| W5 flume | **PASS east, unconfirmed west** | East side is a timber wedge with brown kerbs and an aqua bed: a mill flume. In `Aerial` (shot from the south-west) the west face reads pale stone and the bed reads white. Source builds both sides (`:294–297`), and the bed is probably sun glare. I cannot explain the pale west face from stills. |
| W6 gallery struts | **PASS** | Knee struts show under both gallery ears. |
| W7 kick-wall trim | **PASS** | Wheel Wall and barn-side walls carry base and cap. |
| W8 colour edits | **PASS** | Meadow sides are rock, no green sliver. Pond rim is grey stone. Barn roof is brown. Terrace and Hilltop carry the mid band. Tailrace kerb not visible in any frame. |
| W9 ground and light | **PASS** | Lawn samples (173, 232, 123) and (165, 228, 102), against Suncrest's mint (147, 255, 192). Green no longer clips. White clipping is 1.0 % or less in all four frames. |
| Underside (W10) | **PASS AFTER GLBS** | Not flat: two keel lobes. Skirt panels are flat wedges with open, misaligned seams, which the `CliffSkirt` GLBs replace. |

Scorecard changes from the last gate: rule 4 FAIL → PASS; rules 1, 3, 6 amber → pass (1 after GLBs). Rule 10 (ball trees) stays amber until the wave-2 tree mesh. Rule 11 passes under the amended reading: `Tower_Gallery` has one hazed island with cloud puffs on the left horizon, at about the 30 px limit (not measured).

Polish, none blocking:

1. **West flume side.** Look at `FlumeSide` on the west in Studio. If it is hidden or pale, fix it; this is the side most players see.
2. **Belly keel colour.** The keel samples (95, 67, 53) under a (181, 159, 136) skirt: the chocolate scoop from P4. Same edit as §4 item 2.
3. **Waterfall.** A flat translucent ribbon that runs out of frame. Taper it or end it in mist.
4. **Two signs.** A small "Windmill Terraces" sign stands 10 studs from the board that says the same thing. Remove the small one.
5. **Lawn logs.** Three pale drums read as stone, not timber.
6. **Thumbnail.** Shoot from the Terrace or Lookout (south-south-east), never from the Start.

## 4. Suncrest Plaza — PASS AFTER GLBS + P1b

| Fix | Result | What I see |
|---|---|---|
| P1 exposure | **PARTIAL** | Better, not done. See below. |
| P2 Start medallion | **PASS** | Matte grey stone disc (221, 213, 208), brass boss, thin stone frame strips. No glow. Reads as a medallion on both day maps. |
| P4 Lookout root and keel | **PARTIAL** | `RockRoot` is in source (`Hub.luau:637`) and the column foot is lobed. From `SW_Skirt` a gap of sky still shows between the foot and the belly keel, so it still reads as a pier beside the island. The `KEEL` colour went to the small `RockKeel` only; the big belly keel still samples (92, 75, 67) under a (212, 191, 164) skirt. |
| P5 roof planters | **not shown** | Source has three per roof (`Hub.luau:361–363, 403–405, 510–512`). No frame shows a roof. |

**P1 in numbers.** `SKY.Brightness` is 2.2 in source. My old metric (all channels ≥ 248) fell from 10.4 % to 1.8 % in `Slice_Spawn`. That overstates the fix: the paving now renders (255, 255, 243), so red and green are still clipped and blue sits just under the threshold.

| Region in `Slice_Spawn` | Red and green clipped | Texture (std dev) |
|---|---|---|
| Whole frame | 18.3 % | — |
| Sunlit paving, foreground | 56 % | about 5 of 255 |
| Left stucco facade | 59 % | — |
| Herringbone ring | 0 % | about 46 |

The herringbone ring reads well. The courtyard field shows a faint mottle but no joints, and the left facade is still one flat cream. `LaunchDeck` sand is the same (255, 255, 242). I have no before-value on the new metric, because the old frame was overwritten.

**P1b.** `PAVE` is `E9D3A6`, a mid tan, and it renders near white. So the cause is exposure, not albedo. Lower `SKY` exposure about a third of a stop (`ExposureCompensation` about −0.3, or `Brightness` 2.2 → 1.9). Starting value, not rendered. Done when the sunlit paving sits under 250 in red and green and the kick walls are still the lightest verticals. It moves the Hub and the two legacy courses only.

Polish:

1. P1b, above. Ride it on the GLB rebuild and re-shoot `Slice_Spawn`.
2. Belly keel: apply the `KEEL` mix to the main keel lobes, on both day maps.
3. Lookout root: widen or lower `RockRoot` until no sky shows between it and the keel in `SW_Skirt`.
4. P3 stands: re-judge the corner lobes beside the `CliffSkirt` GLBs.

## 5. Starlight Courtyard — PASS AFTER GLBS

**T3 confirmed.** `FlowLab.luau:388` sets `76604F`. In `Spawn_Dusk` the lanterns are the hottest things in frame.

| Region | 95th-percentile luminance (0–255) |
|---|---|
| Arch lantern | 247 |
| Post lantern, right | 249 |
| Timber soffit, top right | 70 |

The soffit still goes orange-red under lantern light (145, 50, 8), but dark. Accepted.

Carried polish, none blocking: keel shoulder (`FlowLab.luau:539` is unchanged at `178, 18, 178`), a bracket lantern on the board at dusk, and the red object. A flat red disc sits on the left wall top in this frame; if it is the same object as in `Summit_Eye`, it is seated, not floating. Opus to name it.

## 6. Morning: GLB import

1. Owner approves `assets\export` in Studio MCP Permissions.
2. Import the nine GLBs: `CliffSkirt_A/B/C`, `Trampoline`, `HangingLantern`, `FungiCluster_A/B/C`, `WindmillRotor`.
3. Same rebuild: P1b, the west `FlumeSide` check, belly keel colour.
4. Re-run the checksum, the Luau error count, the rotor overlap check and the part budget (650).
5. Re-shoot in Play:
   - Windmill: the four frames, plus one from the Lookout looking up the chute.
   - Suncrest: `Slice_Spawn`, `SW_Skirt`.
   - Starlight: `Spawn_Dusk`, `SE_Underside`.
6. I re-judge skirt faces, corner lobes (P3), rotor, lanterns, trampolines and fungi from those frames. That is the last art gate for Phase D.

## 7. Sprint 2

| # | Item | Maps |
|---|---|---|
| 1 | Wave-2 tree mesh (clears rule 10) | all |
| 2 | `CliffSkirt_Corner` mesh, if P3 shows a clash | Suncrest, Starlight |
| 3 | Lookout root gap | Suncrest |
| 4 | Keel shoulder | Starlight |
| 5 | Waterfall ribbon, duplicate sign, lawn logs | Windmill |
| 6 | Board lantern at dusk; name the red object | Starlight |
| 7 | Motion review: sails, fireflies, water, fungi, sway | all |
| 8 | Thumbnails, Windmill from the south-south-east | all |
