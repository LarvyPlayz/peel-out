# New parkour features: "Rides" + the Kite Run course (Oracle spec, 2026-12-11)

Owner: "build MORE PARKOUR FEATURES (new mechanics and props like the swing rings), new models for them, and a NEW small course that uses them."
Benchmark = the swing rings: you catch something in the air, it carries your momentum, and WHEN you let go decides where you fly. No stopping.

## Rules these features obey
- **Additive.** Own files: `Shared/RideMath.luau` (pure maths + self-test), `StarterPlayerScripts/Rides.client.luau` (the mechanic), own `Config.Rides` table. `Movement.client.luau`, `MoveMath.luau`, `Juice.luau`, `WorldFX.client.luau` and every existing Config value stay byte-identical. Allowed edits to existing files: append the `Rides` table to `Config.luau`; add two lines to the file list of `tools/Sync.luau`.
- **Hand-over, not a hack.** Movement already steps aside while the Humanoid is in `Physics` state (that is how the swing rings work) and already re-syncs its air state when `Juice.BounceFired` fires (that is how bounce pads work). A ride = Physics state while riding → on exit `Juice.BounceFired:Fire(exitVelocity)`. Exit flight is normal v6 air.
- **Every launcher has a catcher.** Each ride's end and its likely early / late releases land on something; a total miss lands on the catch floor with a way back.
- **Moving parts are separate instances** (trolley, ribbon arm), moved by the client; nothing that moves is baked into a static mesh.
- Grounded, real objects (design-notes): a rope line with a wooden trolley, a timber rail with a bronze cap, a post with a ribbon. Colour marks the interactable part only (teal / coral, no gold).

## Measured on the bench (Play, 2026-12-11, Opus build agent) — FINAL numbers = the starting values below, unchanged
Tuning found nothing to change: every value below is live in `Config.Rides`. Drive = project the body onto the path each frame
(only sideways / height is corrected at `Follow`), so along-path speed never rubber-bands. 10 runs per ride (5 auto, 5 jump exits):
| Ride | Catch | Speed error after 0.15 s (body velocity vs intended) | Exit (measured) | Landing |
|---|---|---|---|---|
| Kite Line, 70 long / drop 18 | 10/10 | ≤ 2.2 % | auto at end stop: flat 54–57, vy ≈ 0 (14 up − slope) | 21 flat beyond the stop for a 9.5 drop (0.40 s) |
| | | | jump 0.4–0.8 s in: flat 37–44, vy ≈ +7…+10 | 30 flat for a 20–24 drop (0.8–0.87 s) |
| Peel Rail, 60 long / drop 4 | 10/10 | ≤ 0.2 % | end: flat 35 (32 + downhill), no lift | 7.8 flat for a 3.7 drop |
| | | | jump: flat 32, vy 24.4 → a straight hop re-catches the same rail after `Recatch` (grind hop) | side hop (A/D held): 8–20 sideways in 0.8 s |
| Ribbon Post r 7 | 10/10 | ≤ 1.7 % | orbit 38 flat = 311°/s (≈ 30° per 0.1 s of hold) | jump: flat 36–40, vy 18 → 24 flat for a 6 drop (0.70 s); auto (540°, 1.75 s): flat 37, no lift → 11.6 flat for a 6 drop |
Probe note: Studio's virtual keyboard did not reach Play this session, so the probe fired the Jump InputActions directly
(test-only `InputAction:Fire`) and launched into each catch at a run-up velocity.

## The three rides (numbers are the live values in `Config.Rides`)

### 1. Kite Line (zipline) — tag `ZipLine`
Fantasy: the kite makers' rope line from a mast down to a pier. Job in a course: a long fast descent that hands you a big speed to spend.
- Catch: airborne, root within `CatchRadius` 4.0 of the trolley's handle (the trolley waits at the top end). No button.
- Ride: you hang `HangDrop` 4.5 below the line. Speed along the line starts at max(your speed along it, `MinSpeed` 34) and gains `SlopeAccel` 60 × sin(slope), capped at `MaxSpeed` 62.
- Exit: a fresh jump press any time → line velocity + `JumpUp` 20 upward. Reaching the end stop → line velocity + `EndUp` 14 upward (auto).
- Catcher: a long deck beyond the end stop; an optional side platform for an early jump-off (skill line).
- Moving part: the trolley (wheel block + T-handle); glides back to the top `ReturnTime` 1.5 s after release.

### 2. Peel Rail (grind rail) — tag `GrindRail`
Fantasy: a timber handrail with a polished bronze cap, built to be ridden. Job: carries momentum across a gap without losing it; rail-to-rail hops are the skill.
- Catch: airborne and not rising faster than 2 studs/s, feet within `CatchRadius` 2.2 of the rail's top line, speed along the rail ≥ `MinEntry` 6. Rideable both ways. No re-catch of the same rail for `Recatch` 0.4 s.
- Ride: feet on the rail, speed = max(entry speed along the rail, `MinSpeed` 32), then gains `SlopeAccel` 50 × (downhill sine), clamped `FloorSpeed` 24 … `MaxSpeed` 60. No drag (that is the point).
- Exit: fresh jump → rail velocity + normal jump speed (derived from `Config.Jump`: √(2·Gravity·Height) ≈ 24.4) + `SideHop` 10 toward held A/D. End of rail → rail velocity, no hop.
- Catcher: every rail ends over a deck or another rail within a jump's reach.
- Moving part: none (static prop). The rail bar does not collide (the ride holds you); its posts stand on a kerb.

### 3. Ribbon Post (corner swing) — tag `SwingPole`
Fantasy: a festival post with a ribbon ring on a swivel arm. Job: turn 90°–180° at full speed; like the rings, the release moment sets your direction.
- Catch: airborne, flat speed ≥ `MinEntry` 12, within `CatchRadius` 3.0 of the circle of `Radius` 7 round the post at the ring's height. Spin direction follows the side you pass on.
- Ride: orbit at `Radius`, flat speed = max(entry, `MinSpeed` 34) + `Boost` 4 once; height eases to the ring height − `HangDrop` 3.5.
- Exit: fresh jump → tangent velocity + `ReleaseUp` 18. Auto-release (tangent, no lift) after `MaxAngle` 540° so nobody is ever stuck.
- Catcher: a fan-shaped landing that covers releases ±35° around the intended direction; overshoot and undershoot land on side decks or the catch floor.
- Moving part: the swivel arm + ribbon ring orbits with the rider, then swings back to its rest angle.

Shared: `Follow` 12 (1/s pull toward the path), `ExitLock` 0.15 s (a jump held through the catch never releases; it needs a fresh press).
Known limits (shortcuts, logged): the trolley / arm motion is local to each client (others see the rider move but the prop at rest); pressing Grapple during a ride is not handled, so no swing ring within 60 studs of a ride.

## Kite Run — the course (`workspace.Maps.KiteRun`, builder `src/tools/maps/KiteRun.luau`)
A loop of 9 obstacles next to Peelhaven, south of the spawn terrace. Local origin **K = O + (0, 0, 200) = world (6000, 200, 6200)**, x east, z south; the course stays inside x −75…75, z 0…185 (≤ 392 studs from O, so it gets the LANTERN light and sky; Lobby2's nearest piece is 125 studs away). No `Start` part, no enabled SpawnLocation, no `Portal_*`, not listed in any service → nothing existing can see it. Not physically linked to the lobby (a link would change the lobby's open layout gate).

Order (heights local to K; exact gaps come from `Config.luau` and measured exit speeds, then play-tested):
| # | Obstacle | Teaches | Catcher |
|---|---|---|---|
| 0 | Start deck S (y 30), spawn-pad prop, sign | — | — |
| 1 | Run-jump gap 14 → deck A | warm-up | catch floor |
| 2 | **Kite Line 1** from a 14-high mast on A: ~70 long, drops ~18 → deck B | catch, ride, auto fling | long deck B with a back wall |
| 3 | Kick-wall pair up to ledge C (existing wall kick) | mix old + new | deck B below |
| 4 | **Peel Rail 1**: ~60 long, gentle descent → run off onto deck D | catch, ride | deck D |
| 5 | **Rail hop**: rail 2 ends in the open; rail 3 starts ~8 to the side and ahead → deck E | jump + side hop rail to rail | catch floor + recovery pad |
| 6 | **Ribbon Post 1**: the far-end U-turn (180°) → fan deck F, heading back north | timed release | fan deck F, side decks |
| 7 | Slide ramp off F → trampoline (existing pad) up into **Kite Line 2**'s trolley | launcher → ride chain | deck under the trolley for a missed catch |
| 8 | **Kite Line 2**: ~90 long, drops ~26, with a side platform for an early jump-off (banana marker) → deck G | skill line | deck G |
| 9 | **Ribbon Post 2** (90°) → **Peel Rail 4** → back onto Start deck S | chain everything | S |
Catch floor: one wide shallow "skywater" basin about 18 below the lowest deck, with three trampoline recovery pads (existing `BouncePad`) that throw you back up to decks B, E and G. A fall costs time, never the run.

## Art (after the greybox passes two clean checks)
Models in the kit language (timber `#` warm brown with bronze straps, pink-cream stone feet with lavender plinth, peel-curl finials, teal / coral only on the part you use): `L2_ZipMast`, `L2_ZipTrolley` (separate), `L2_ZipEndStop`, `L2_RailStraight` (12-stud module) + `L2_RailPost`, `L2_RibbonPost` + `L2_RibbonArm` (separate). Reference sheet: `refs/kit/S21_rides_kit.png` if the image quota allows; otherwise built from `S18_kite_pier_kit_r1`, `S20_parkour_pieces_kit_r1` and the Blender masts of set B.
