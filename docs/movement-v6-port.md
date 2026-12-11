# Movement v6 port (2026-12-10)

Source: owner-supplied `effective_config` for reference build 26778557, reviewed by Fable (Oracle thread "Burg movement reference").
Numbers only; all code is original Luau. Scale k = 30 / 9.8248 = 3.0535 studs per unit (keeps the sprint readout at 30).

## Data vs inference

| Item | Status |
|---|---|
| All constants in `Config.Ground/Air/Jump/Slide/Ice/WallJump` with a reference name in the comment | data (x k, ticks / 60) |
| Ground tick = projection `add = cap - v.wish`, then `v *= e^(-12 dt)`; readout is post-drag | inferred; matches 6.55 / 9.82 / rest ramp / turn peaks |
| Sprint multiplies acceleration as well as the cap | inferred (needed for the 7.45 -> 9.82 ramp) |
| Air = same projection with cap 9.16 | inferred (mantle crawl 3.00, W-hold 9.83) |
| Slide impulse only when speed <= 30.54, 0.5 s cooldown | inferred from 9.83 -> 14.32 |
| Downhill slide accel 244.3 x sin(slope); uphill loses 61.07 x sin(slope) | inferred / guessed |
| Downhill x1.2 once when a slide starts on landing onto a downhill | guessed |
| Slide steer: sideways input bends the slide at 61.07 studs/s^2, speed kept | guessed |
| Buffered jump on the landing tick skips that tick's ground drag | guessed |
| Wall kick `v.flat += N*24.43`, horizontal impulses add (footage fits sqrt(v^2+8^2) u/s) | data + footage |
| Wall kick sets vy = 27.48 (not adds) | inferred |
| Camera bonus 18.32 along the 3D camera look when camLook . N > 0.5 | data; operands inferred (fits footage chimney gains 7-10 studs/kick at 30-45 deg pitch) |
| Same face: kick only if N . lastKickN < 0.66; landing is the only re-arm | data; re-arm inferred |
| Wall coyote 6 ticks, contact = rays 1.6 studs from the root (capsule radius 0.5 u) or a real clamp hit | data; reach adapted to the Roblox body |
| Wall slide: falling on a wall holds vy >= 0 for 10 ticks; ends when wish . N > 0.4 or contact is lost; not on a face with N . lastKickN >= 0.9 | data; vertical-only, falling-only, once per face per airtime, wish operand: inferred |
| Mantle: thin cast feet+0.76..5.34, 2.99 forward hits and head ray (5.34 up, 6.11 forward) is clear -> vy = max(vy, 15.27) each tick | data; cast along input (body facing in 1P), max() not set, ground cast starts at StepHeight 1.53: inferred |
| Monkey bar: entering the trigger in air -> flat x 0.9, vy = 24.43, + camera x 4.58; refused if |flat dir . bar axis| > 0.25 | data; set-vs-add and deviation operands inferred |
| Bounce pad: velocity along the pad normal set, rest kept, v6 air | data; speed = Power x 0.558 keeps each authored pad height (reference pads are 20/17.5/40 u) |
| MaxSlopeAngle 45, slide camera drop 1 u (3.05 studs) | data |

Not ported: SlideBreakThreshold (semantics unknown), StepHeight/snap (Humanoid defaults), and values with no entry point
in this project (checked in src/ and the live place's tags/attributes, 2026-12-10): SpaceGravity (no space/low-gravity
zone, tag or attribute exists), frozen_* literals (no freeze state: tag is decided by distance in RoundService and nothing
freezes a player), powerup scene values (PowerupService.KINDS is Speed / SuperJump / GeckoGrip; dash, double jump and
ground pound don't exist, and SuperJump is a x1.6 first-jump height, not an air jump, so double_jump's jumpForce 16 does not
map onto it).

## Kept on purpose
- Fixed 1/60 s tick inside `PreSimulation` (raw dt would read 24.6 at 30 fps, 33.7 at 144 fps).
- Swing rings (grapple): grab, swing, release boost and the `Config.LegacyArc` release arc are unchanged (owner). No wall
  hang on a release arc. Hoops, vault posts and the vault long jump are reference-free extras and also stay on LegacyArc.
- Ground turning (`HeadingTau`): unchanged (owner-approved).

## Measured (pure math, Studio)
Sprint 30.00, walk 20.00, from rest 12.5 / 22.7 / 30.0. Sustained turn: 180 deg/s 30.8, 360 33.0, 540 36.1, 720 39.5 (12.92 u).
Jump apex 4.7-4.9, flat air 0.73 s. Landing overspeed 47 -> 38.5 -> 31.5 -> 30.0 in 3 ticks.

## Fairness fixes (after Fable's review; all checked by `MoveMath.selfTest`, which runs on every Studio play)
- Ground wiggle: the raw model paid for alternating input (square +-45 deg 10 Hz +28 %, per-tick macro [110, 5] deg +39 %,
  ice +-45 deg +21 %). `groundTick` now keeps a low-passed heading (`Ground.HeadingTau` 0.15 s); input may not raise speed
  along it past the cap. Worst of 168 sine/square patterns (+-20..60 deg, 2..30 Hz, wish held 1-3 ticks) +0.30 %, macros
  +0.23 %, hill-climbed sequences +0.31 %, ice -1.0 %. Sustained turns unchanged (30.82 / 33.03 / 36.10 / 39.46);
  720 deg/s builds about 1 tick later (36.2 at tick 10). 90 deg corner path identical. Landing carry and rest ramp unchanged.
- Air strafe: air is the reference projection per camera axis (`MoveMath.airAccel` projects the forward and right parts
  of the wish separately, so a held W can't block A/D). Strafe gain is allowed and bounded by AirResistance (`airDrag`).
  Standing jump drift 9.16, W hold and back-brake unchanged; W+A at speed steers exactly like A alone.
- Fixed tick: a landing between ticks (high fps, Space held) is caught from `StateChanged -> Landed` and lands once (no ground
  drag, same as a buffered hop). The air "stuck" sensor and the mantle stall counter only read physics on the first tick of
  a frame (later ticks read back our own write).
- Studio play-tests keep profile PBs and rewards but no longer write the live `PB_*` boards.

## Courses
Normal jump apex 7.5 -> 4.9 studs, flat running jump ~18 -> ~22 studs; kick apex ~7 -> ~6.2.
Comments in `tools/maps/Course0.luau` and `FlowLab.luau` describing jump/kick math are stale. MapVersion bumped +1 for all maps;
Medals and MinRunMs untouched until real runs exist.

## Reference parity pass (2026-12-10, after "wall jumps don't match the data")
Removed custom kick rules: cooldown 0.32 s, mash penalty, corner-steer refusal, same-face travel re-arm, along-wall
redirect/gain/blend, kick-out cut while steering along, control lock 0.08 s, slam-kick impact memory, 3.5-stud rays with
steer preference, the mantle kick lock, and the 0.16 s slide cooldown. Scripted mantle vault and the bar swing/fling are
replaced by the reference rules above. Tick windows: ticks in one frame now get times one tick apart, and wall coyote /
wall slide count ticks.

Checked offline (Lune, real `MoveMath` + `Config`; `MoveMath.selfTest` also runs in Studio): kick 30 along -> 38.69 / vy
27.48; footage entries 37.38 -> 44.65, 41.10 -> 47.81; thresholds probed at 0.659/0.66, 0.899/0.901, 0.499/0.501,
0.399/0.401, 0.249/0.251 (Vector3 is float32, so exact 0.9 / 0.4 round across the line); slide holds exactly 10 ticks.
Course sims: 12- and 11-wide chimneys climb at any pitch but straight up (feet 16-21 at 90 deg), inside corners climb when
you steer back in, FlowLab bars chain into the roof, the 35 deg catapult (Power 145) lands on the East Ridge for entry
50-80. Kick Alley re-spaced 7 -> 5 up per panel, deck 44 -> 36 (old layout topped out at feet 31.8).

## Slide collision profile + HeadArea (2026-12-10)
Reference: slide capsule 1 u (3.05 studs) vs standing 2 u; HeadArea must be clear to stand. The Humanoid can't lower its
HipHeight (Freefall for a frame kills the slide), so `Movement.client` keeps the root where it is and, while sliding, switches
off `CanCollide` on every collidable part that reaches above the HumanoidRootPart top (captured at spawn; on the Zippit
StarterCharacter: Head + UpperTorso). What still collides is root + LowerTorso: feet to root top = 3.47 studs (HipHeight
1.471 + root 2), vs the reference 3.05. Gaps under a slide bar need >= 3.6 studs of clearance; standing needs 5.94.
- Stand-up (`tryStand`) sweeps the standing footprint (the captured Head/UpperTorso box, 3.14 x 2.50, shrunk 0.1 a side)
  up from just above the root top by 2.38 studs; any hit except another player keeps you low (collision, camera drop,
  slide pose) and it retries every tick. Blockcast sweeps real geometry, so ramps and wedge bounding boxes don't block.
- While low, the zero-clip box (`clampVelocity`) shrinks to root -1.2 ... +0.9 and mantling is off (its casts are
  standing-body probes). Collision is re-asserted every tick while low.
- Client-only by design: the owning client simulates its own character; the server decides tags by distance and
  bananas by swept position, so nothing server-side reads body collision. Respawn needs no undo (fresh parts and State;
  `Juice.bind` clears the crouch).
- Interruptions all go through `endSlide` -> `tryStand`: release, slowed, blocked, jump, grapple, bounce, reset/teleport.
- Course_0 station 2 gets its low bar back (`SlideBar`, underside 3.8 above the deck); MapVersion.Course_0 3 -> 4.
- Checked on a client-local clone of StarterCharacter (isolated, far from the courses, removed after): Humanoid did not
  re-enable the parts over 2 s; under a feet+3.7 ceiling the low clamp box is clear and the standing box hits; released
  under the ceiling, standing was refused for 36 ticks and happened at x = 20.37 (ceiling end 19 + head half-depth ~1.35);
  root height constant, state Running only; on a 4-stud wedge the headroom test is clear.

## Wall jumps only + reference pass 2 (2026-12-10)
Owner rule: no mantles, vault posts, vault long jump or GeckoGrip. A fresh jump press kicking off a wall is the only
upward wall action; ladders (TrussPart) and step-ups (4.5-stud blocks clear with a plain jump) stay.
- Kick (`MoveMath.wallKick`): full 3D velocity projected onto the wall plane, + N × KickOut, + camera back axis
  (CFrame.ZVector) × CameraImpulse when back · N > 0.5 (looking at the wall), then vy = KickUp. Facing 42.75 out,
  otherwise 24.43; along-wall speed kept; pitch never adds height.
- Body parts are frictionless (weight 100): pressed into a wall, friction cut jumps to 1.7–3.2 studs (measured).
- Buffered jump leaves after one full grounded tick (ground or landing-slide drag), so a 47 landing hops at 38.5.
- Landing slide on any slope: full incoming velocity (fall included) projected onto the floor × 1.2. Uphill slides use
  the downhill law (244 × sin). Steering bends around the entry direction (max 90°); W-only input pointing < 0.7 along
  the entry direction ends the slide (SlideBreakThreshold).
- Monkey bar: hop when |flat travel · crossing axis (LookVector)| > 0.25; zero flat speed refused; first overlap only.
- A bounce pad consumes a buffered jump/kick press.
- Courses: Practice Park Flow Lab posts removed (running jump feeds hoop 1); Flow Lab spire trampolines 110 → 118.
  No MapVersion bump (boards kept).
