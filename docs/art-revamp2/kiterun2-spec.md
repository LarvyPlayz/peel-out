# Kite Run 2.0 — new rides + longer course (Oracle spec, 2026-12-11, D37)

Owner after playing Kite Run: "I like it actually… it needs more… go extra crazy again." The 9-obstacle loop he liked stays as it is.
This spec adds two new rides and grows the course east. Numbers are STARTING values worked out from the live `Shared/Config.luau`
(sprint 30, jump vy 24.43, g 61.07 up / 91.61 down, apex 4.89, root 2.47 above the feet, air drift cap 9.16); the build agent
measures every edge in Play and may move a deck — each deviation gets a line and a measurement, as in `kiterun-layout.md`.

Design rule (from the swing rings, the feel benchmark): **catch in the air without a button, keep all momentum, the release
moment decides where you fly; every launcher has a catcher.** Hard limits: no climbing, no mantles, no ability removed, nothing
purchasable touches movement. Movement / MoveMath / Juice / WorldFX / Kit stay byte-identical.

## 1. New ride A — Pinwheel (vertical swing wheel), tag `SwingWheel`
Fantasy: the kite makers' giant toy pinwheel on a side post: four canvas vanes, a teal grab ring at each vane tip. It turns lazily in
the wind. Job in a course: **height** — the Ribbon Post turned on its side. Where you let go on the way round decides whether you
fly low and far, high and short, straight up, or back over the top.
- Map data: tagged part = hub. Position = centre of the circle the ROOT travels; `LookVector` (flattened) = "forward" of the wheel
  plane (plane = forward × world up). Attributes `Radius` (default Config), optional `MaxSpeed`. Child Model `Wheel` = the visual
  (vanes + 4 rings), spun by the client; its hub sits `HandReach` above the part so a ring is in the hands.
- Catch: airborne (Freefall / Jumping), in-plane speed ≥ `MinEntry`, root within `CatchRadius` of the circle (distance to the
  circle in the plane, combined with the sideways offset from the plane). Spin direction = the way your velocity turns round the
  hub (pass under the hub moving forward → you go forward and up).
- Ride: Humanoid `Physics` (Movement steps aside), root placed on the circle each frame (project, don't integrate), speed constant
  = min(max(in-plane entry speed, `MinSpeed`) + `Boost`, wheel `MaxSpeed`). Body stays upright, facing the wheel's forward.
- Exit: fresh jump press (after `ExitLock`) → tangent velocity + `ReleaseUp` (start 0: the tangent already carries the lift).
  Auto release (tangent) after `MaxAngle`. Exit = `Juice.BounceFired:Fire(v)` like the other rides.
- Visual: idle spin `IdleDeg`/s; on a catch the wheel turns so the nearest ring meets the hands and then follows the rider; after
  the release it eases back to idle. The post stands 6 beside the riding plane (never in it), collidable.
- One way: a wheel only catches a body moving FORWARD in its plane (in-plane velocity · forward ≥ `MinEntry`), so someone
  stepping off the landing deck above it is not grabbed backwards.
- No self-recatch: after a release the SAME wheel cannot catch you again until `Recatch` has passed AND you have touched ground
  (a released root starts on the catch circle; a straight-up release falls back through it). Other rides stay catchable.
- `Config.Pinwheel = { Radius = 9, CatchRadius = 3.0, MinEntry = 12, MinSpeed = 34, Boost = 4, MaxSpeed = 62, ReleaseUp = 0,
  MaxAngle = 540, Recatch = 0.4, IdleDeg = 25 }` (ExitLock / Follow reuse `Config.Rides`).
- Release table (θ = degrees past the bottom, speed v, radius R, from the bottom root height): position (R sin θ forward,
  R(1 − cos θ) up), velocity v(cos θ, sin θ). At v 38, R 9 (checked by the second opinion): apex gain 8.55 / 13.37 / 17.70 /
  20.82 at 45° / 60° / 75° / 90°, level landing 29.8 / 28.3 / 20.7 / 9.0 forward of the bottom (no drift; holding forward adds
  up to ≈ 10); 180° → flying BACK at 38 from +18, crossing bottom height 21.7 behind. One wheel = four routes.
- The post's axis stands 6 beside the riding plane (4.5 left only 1.5 for an off-plane catch).

## 2. New ride B — Glide Kite, tag `GlideKite`
Fantasy: a tethered kite hovering at the end of a kite pier with a teal bar hanging under it. Jump, grab the bar, and it carries you
out over the water. Job: a long floating crossing, the calm beat with one decision — where to let go.
- Map data: tagged part (invisible) at the BAR. Child Model `Kite` (kite, two strings, teal bar) moved by the client.
- Catch: airborne, flat speed ≥ `MinEntry`, root within `CatchRadius` of (bar − `HangDrop`), kite at home, AND the flat travel
  direction within `MaxYaw` of the kite's facing (the tagged part's LookVector) — a diagonal grab would fly out of the map. The
  flight starts from the hang point (the body is pulled onto the line bar − HangDrop, as on the zip).
- Ride: Physics state; heading = your flat travel direction at the catch (takeoff aims the flight: "momentum comes from the
  takeoff"); speed = clamp(flat entry speed, `MinSpeed`, `MaxSpeed`), constant; height falls at `Sink`. `Steer` deg/s toward held
  A/D (start 0 = no air steering; the owner keeps air control minor — a tunable, not a promise).
- Exit: fresh jump → heading × speed + `ReleaseUp` up. `MaxTime` → heading × speed − Sink (no lift). Feet within 0.6 of a floor →
  release with the glide velocity (a normal landing; hold slide to keep the speed). Blocked (moved < 30 % of the intended step for
  0.1 s) → end quietly, no fling.
- The kite follows above the rider (yaw = heading), then flies back to its perch over `ReturnTime`; no catch until it is home.
- `Config.Glide = { CatchRadius = 4.0, HangDrop = 0.28, MinEntry = 10, MinSpeed = 36, MaxSpeed = 46, Sink = 5,
  Steer = 0, MaxYaw = 10, MaxTime = 2.4, ReleaseUp = 14, ReturnTime = 2.0 }` → 86–110 studs, 12 down.

## 3. Shared rules for both
- Each ride is its OWN client module (`StarterPlayerScripts/Pinwheel.client.luau`, `GlideKite.client.luau`) with its own Config
  table; pure maths in a new `Shared/AirRideMath.luau` with `selfTest(Config)` asserted relative to Config (printed at start:
  "[SelfTest] AirRideMath passed"). Add the files to `tools/Sync.luau`.
- Only one ride at a time: every ride module (old and new) skips its catch while `player:GetAttribute("Ride")` is set, and sets /
  clears it. (`Rides.client.luau` gets that one guard line.)
- **Grapple pressed mid-ride must be harmless** (Movement is not edited): while any ride is active, a higher-priority
  `InputContext` with `Sink = true` binds E / ButtonX (and the touch GRAB button if a binding can cover it). If touch cannot be
  covered, say so. With that in, swing rings may stand near rides again (the `GrapplePoint` assert in `KiteRun.luau` goes).
- The hang pose from Stage 1 (`Config.Rides.Anims.Hang`) plays on both new rides.
- Moving parts are separate instances; nothing that moves is baked into a mesh. Colour only on the part you use (teal grip, coral
  / cream cloth); no gold.

## 4. The course (K-local coordinates, heights = deck tops)
Kept as built: S, A, Kite Line 1, B, chimney, C, Peel Rail 1, D, rail hop, E, Ribbon Post 1, F, ramp, H + launch pad, M, Kite
Line 2, Perch, G, Ribbon Post 2, Peel Rail 4, N. Change to it: **`FenceE` is shortened to z 138…185** (Kite Line 3 crosses x 74
near z 130; the south part still stops a wrong-side Ribbon Post 1 release that heads south-east — the second opinion showed
that one reaching the void past `FenceS` without it). East of F the basin continues, with a pad back. `FenceS` stays.
New box: x −75…200, z 0…185 west of x 75 and z 20…165 east of it (far corner 416 from O in 3D; WorldFX's LANTERN test is < 420).

| # | Obstacle | Geometry (start values) | What it asks | Catcher |
|---|---|---|---|---|
| 10 | **Pinwheel 1 "First Spin"** — F → W | wheel plane N–S at x 40, forward = north; hub (40, 27.5, 96), R 9, wheel `MaxSpeed` 44 (bottom root 18.5 = F + 5.5: a jump from F catches — take-off zone z 98…122, sign at (40, 110) — a runner passes under); post axis at x 46. F grows an apron x 30…50, z 83…98, top 13. **W** = solid block x 30…50, z 58…83, top 25 | release 52°–84° past the bottom (0.136 s at 38; 90° + holding forward also lands) → W | early → W's face → apron (walk back, go again); late / no press → back onto F |
| 11 | **Glide Kite 1** — W → Q | **Pier** x 50…80, z 67…73 (6 wide, kerbs at z 68.5 / 71.5 from x 60 on; x 68…76 clear for the jump), top 25; kite faces east; root hangs at (84, 34.5, 70) = standing root + 7 (sprint-jump window x 65…80). Glide east along z 70. **K1** island x 116…140, z 60…80, top 20 (at 36: release 0.27–0.76 s). **Q** x 160…198, z 50…90, top 16 (at 36: jump releases from 1.48 s on, auto at 2.4 s lands x ≈ 179). **Sail wall**: inner face flush with Q's east edge x 198, z 44…96, from the basin (−9) to y 46 | take off straight; let go over the island or ride it out | water between K1 and Q → `RecoverQ`; overshoot → sail wall → drops on Q |
| 12 | **Slide → Pinwheel 2 "Big Spin"** — Q → T1 | slide ramp off Q's south edge, x 172…190, z 90…104, 16 → 10.5; flat lane z 104…112 funnelled by kerbs to x 178.5…183.5 at the lip (z 112). **Duck beam** over the ramp's WEST half only (x 172…178, z 96, clear 3.8: the slide line with a banana; the east half stays open for walkers and for riders coming back off the wheel). Wheel plane N–S at x 181, forward = south; hub (181, 25.5, 120), R 12, wheel `MaxSpeed` 50; post axis at x 187. Dropping off the lip anywhere between the kerbs at walk / sprint / slide speed must catch (bottom root ≈ lane standing root + 0.5). **T1** = solid block x 165…193, z 135…159, top 24 | no jump needed to catch; release ≈ 62°–86° (0.13 s at 38, 0.115 s at 50; 90° + holding forward also lands) → T1. **Bench rule: if the measured window is under 0.12 s, grow R or lower T1 until it is not** | low release → T1's north face → basin → `RecoverT` → lane; over the top / no press → back onto the ramp / Q |
| 13 | **Kite Line 3 "the long one"** — T1 → F | gantry on T1's west end; rope (164, 38, 140) → (38, 24, 126): 128 long, −14 (end ≈ 53 flat). The end exit crosses F's edge and touches the ramp near (14, 11.3, 123) → hold slide → launch pad (the bounce beside M's face is where the speed line ends) → W at the top → M → Kite Line 2 | reward ride; chains into the old pad | F, ramp, H; early jump-offs → east basin → `RecoverF` |

Flow: F (rest, choice) → wheel (tension) → pier run (breath) → glide (float + decision) → Q (rest) → slide + big wheel (peak)
→ T1 → long line home (reward) → pad → M → Kite Line 2 → G → post → rail → S.
Visible next goal: from F the pinwheel turns at its north edge; from W the kite hovers at the pier end; from the bar Q's sail
wall is straight ahead; from Q the big wheel fills the south view; from T1 the rope runs down to F.

### Alternate / skill lines and golden bananas (gold = collectibles only)
- **Short way** (kept): F → ramp → launch pad → M, skipping the east loop.
- **Ring line (skill):** from K1 one swing ring (existing `Kit.grapple`, crane on K1's south-east corner) carries you south-east
  straight onto T1, skipping Q, the slide and Pinwheel 2. Banana at the swing's low point. Ring position is the builder's to find
  with the probe (Config.Grapple: range 60, view 50°, release × 1.1 + 12 up); drop the line if the grapple guard (§3) cannot be
  made safe.
- **Bananas (7 new, numbered after the existing 4):** above W's south edge at the top of a 90° release from Pinwheel 1 · on K1 ·
  the ring line's low point · under the duck beam, reachable only in a slide · above Pinwheel 2's hub (an over-the-top greed:
  it costs you the height) · on a small **Crow's Nest** perch under Kite Line 3 (start: x 102…109, z 129…137, top 20; jump off
  when the trolley passes x ≈ 130; from it a short Peel Rail 5 runs down west onto F, its top ≥ 2.2 below a rider's feet) · at
  the apex of the Kite Line 3 end exit over the ramp.
- The banana above Pinwheel 1 sits over z 87 (the 90° release rises there, 4 south of W's edge).
- **Speed line:** Kite Line 3's end → slide the ramp → pad (M's face turns the speed into the bounce) → M.

### Catch floor and edges
East basin: skywater x 75…200, z 20…165, top −9 (one part; the old basin is untouched). Recovery pads (start values from the
second opinion; each stands one stud from a solid face, like RecoverG): `RecoverW` (24, 91) Power 105 → apron / F; `RecoverQ`
(154, 70) Power 115 → Q; `RecoverT` (186, 118) Power 100 → lane (5 off Pinwheel 2's plane; the one-way catch keeps the rise
clear); `RecoverF` (81, 133) Power 110 against F's east face → F. The old `RecoverE` keeps its job. Every deliberate
miss must end on a deck or in a basin with a pad in sight; nobody leaves the map.

### Lobby link — not built now (decision D37)
Lobby2's own layout gate has 16 accepted fixes waiting around the spawn terrace; a link edge would be tested against geometry that
is about to move. Planned link, to propose in that gate: a Kite Line from the terrace's south edge down to a dock on S's north
side, and one back from M. Until then: teleport line in `HANDOFF.md` §8.

## 5. Checks before the layout is locked
Bench first (each ride alone: 10 catches, speed error, exit table), then the course edge by edge, then per round: full loop +
every new edge 5× at real key input where possible, deliberate misses (each row of "Catcher" above), the short way, the ring
line, the speed line; a flow / fun pass; GPT (gpt-6.2-sol) second opinion on the numbers; Oracle ruling. Two consecutive clean
rounds → write "KITE RUN LAYOUT LOCKED" + checksum into `kiterun-layout.md`. Art starts only after that.

## 6. Second opinion (GPT sol, `gate/kr2_spec_second_opinion.md`) — Oracle rulings, all folded into the numbers above
10 important / 6 minor; none judged wrong. Accepted as written: 1 (no self-recatch + grounded re-arm), 2 (T1 top 24, z 135…159,
Kite Line 3 start y 38 — plus a bench rule of ≥ 0.12 s), 3 (Pinwheel 1 `MaxSpeed` 44), 4 (release table corrected), 6 (one-way
catch, post 6 aside, take-off sign), 8 (Q to the wall, wall from the basin up), 9 (K1 longer, explicit hang point), 12 (mast on
T1, Crow's Nest numbers), 13 (recovery pad starts), 14 (grapple guard must cover E, ButtonX and the touch GRAB button or the
ring line is dropped), 15 (builder: new box asserts; `SwingWheel` / `GlideKite` and their attributes in the checksum), 16 (box
clipped to x 200 / z 165). Accepted with a different fix: 5 (beam over the west half of the ramp only, kerb funnel at the lip —
no separate bypass strip), 7 (`MaxYaw` 10 against the kite's facing instead of a miss deck; with it the worst heading stays
inside the sail wall), 10 (`FenceE` shortened to z 138…185 instead of removed + a new south wall), 11 (the pad's bounce is the
end of the speed line by design: M's face is the catcher; wording fixed).

## 7. Stage 1 results folded in (2026-12-11, place version 149) — these REPLACE anything above that disagrees
- **The grip is a teal BAR at chest height.** The generated hang pose holds the hands 0.28 above the root centre, 0.19 behind it,
  2.98 apart (elbows bent, like holding a T-bar), not arms-straight-up. It reads well in third person and leaves the
  first-person view clear, so it is kept and becomes the rule for EVERY ride: **you grab a teal bar, 3.2 long, held level across
  the chest; ropes / frames rise beside the head.** `HandReach` = 0.28. Consequences:
  - Pinwheel: the four grab points are teal **cross-bars** at the vane tips (3.2 long, parallel to the axle, centred on the
    circle), not rings — a bar across the riding plane sits in both hands at any wheel angle; a ring would be edge-on. The wheel
    model's pivot goes 0.28 above the hub part.
  - Glide Kite: `Config.Glide.HangDrop = 0.28` (root hangs 0.28 below the bar).
  - Ribbon Post: its grab becomes a small trapeze bar on two ropes (model change; greybox has an open hoop today).
- **Riders must face where they travel** (Stage 1 finding: on the posts the body lags 65–83° because `Rides.client` zeroes the
  spin every step). Fix in `Rides.client.luau` and build it into both new rides: body yaw within 15° of the travel direction
  0.2 s after a catch (the Pinwheel keeps facing the wheel's forward). Turn the Ribbon Post's hoop back to match.
- **Old-loop fixes to build with the east loop** (each from a Stage 1 measurement; the loop's routes do not change):
  1. *Rail hop catcher:* deck E grows west to x 22 (x 22…64, z 150…166, top 15) under Peel Rail 3, so a missed hop lands on a
     deck and runs on (real-key hops carried 8–19 sideways; rail 3 only catches 9.8–14.2). The hop stays the fast line.
  2. *Kite Line 2 scrapes M:* the rider's feet drop below M's top (48) north of z ≈ 118. M's north-west strip x −46…−14,
     z 108…124 drops to top 40 (the east strip by the launch pad stays). From the low strip a sprint jump north reaches the Perch.
  3. *Long walk after a late Ribbon Post 2 release:* new `RecoverS` pad in the basin between S and G near (−44, 40), against G's
     west face, up to G.
  4. *Basin rim:* a kerb 6 high, 2 thick round the whole basin (old and east; a jump is 4.89) — a player who lands in the water
     moving, or walks the wrong way, can no longer run off the map edge. In art it is KR1's stone kerb.
