# Movement v2 — spec (Zippit)

Goal: movement that feels like a 3D Mario game crossed with a momentum tag game. Easy to do the basic thing, a lot of
depth in chaining. Owner feedback that drives this: "sliding down the hill should be easy, and you should boost off it";
"movement is pretty terrible"; "it should be hard".

## Principles
1. **Momentum is the reward.** Speed you earn (slopes, slides, flings) is kept until you waste it. Ground running never
   *steals* speed above run speed instantly; it bleeds off.
2. **Every move has one input and one job.** Kids learn it by trying; experts chain it.
3. **Readable arcs.** Fast rise, slightly heavier fall (Mario-style), variable jump height.
4. **Forgiving inputs.** Coyote time + jump buffer + slide buffer. Never eat an input.
5. **Phone parity.** Only 3 extra buttons: SLIDE, GRAB, RESET.

## Inputs
| Input | Keyboard | Pad | Touch |
|---|---|---|---|
| Move | WASD | L-stick | thumbstick |
| Jump | Space | A | Jump |
| Slide / Dive | C or LeftCtrl | B | SLIDE |
| Grapple (hold) | E | X | GRAB |
| Restart | R | DPadUp | RESET |

## Moves (all numbers in studs, seconds; workspace gravity 196.2)
| Move | How | Behavior | Numbers |
|---|---|---|---|
| Run | move | snappy accel, auto-sprint ramp | 20 → 30 over 0.6 s |
| Jump | Jump | variable height: release while rising cuts vy ×0.45 | apex 8.5 (vy0 ≈ 58) |
| Heavier fall | — | extra gravity while falling after a normal jump | +45% gravity when vy < 0 |
| **Slide** | Slide on ground (any speed ≥ 4) | burst forward, low friction, follows slopes | start = max(speed+10, 38), cap 58; flat friction 16/s; ends < 16 |
| **Slope slide** | slide on a downhill | gravity along slope × 1.6 accelerates; no timer while downhill | max 90 |
| **Long jump** | Jump while sliding | long, low, fast — keeps slide speed | h = max(slideSpeed, 30)·1.05 + 6; vy = 50; no heavy-fall |
| **Dive** | Slide in the air (once per airtime) | forward lunge; landing from a dive becomes a slide at dive speed | h = max(h, 32) + 9 toward input/facing; vy = max(vy, 16) |
| Wall jump | Jump near a wall in air | kick out + up; max 3 chain; not same wall twice | out 30, up 52 |
| Wall slide | hold toward a wall while falling | slows the fall so kicks are readable | vy ≥ −14 |
| Grapple | hold Grab on a cyan ring | swing; release flings | unchanged (range 60) |
| Bounce pad | land on cloud pad | launch up, horizontal kept | pad Power attribute |
| Landing | — | landing keeps air speed as "carry", bleeding 20/s toward run speed | |
| Buffers | — | coyote 0.12, jump buffer 0.12, slide buffer 0.15 | |

Chain the expert route: run → slide down slope (speed builds) → long jump off the lip → dive at apex → land into slide
→ long jump again. Each link must preserve speed.

## Measurable targets (verified by the probe, flat ground unless noted)
- Running jump at full run speed clears **15–17** studs.
- Slide-from-run peaks at **38–42** and lasts ~**1.3 s** on flat.
- Long jump from a fresh flat slide clears **24–28** studs.
- Slide down a 15° ramp for 60 studs reaches **≥ 55** speed; long jump off its end clears **≥ 38** studs.
- Dive adds **≥ 8** studs to a running jump.
- 3 wall jumps in a 12-wide chimney gain **≥ 22** studs of height.

## Measured (probe, real key input, 2026-12-09)
| Check | Result | Target |
|---|---|---|
| Run ramp | 20 → 30 in 0.6 s | ✔ |
| Running jump | 16.0 studs | 15–17 ✔ |
| Tap / hold jump apex | 4.6 / 7.7 | variable ✔ |
| Slide from run | starts 40, lasts 1.52 s | 38–42, ~1.3 ✔ |
| Long jump from slide at 33 | 22.9 studs | 24–28 at 40 ✔ (scales with speed) |
| Running jump + dive | 21.6 studs (+5.6) | +8 ✘ slightly short — revisit after course playtest |
| 15° ramp, 120 studs | 90 at the end (cap) after SlopeAccel 1.6→0.55 | ≥55 at 60 studs ✔ |
Bug found by the probe: lowering HipHeight to "crouch" put the Humanoid into Freefall for a frame and killed every slide.
Fixed (HipDrop = 0); the crouch look must come from a slide animation.

## v3 changes (from docs/flow-study.md — owner's 22.6 s Rooftops run)
Speed ratios to hit (our run = 30): slide burst ≈ 1.45× (44), downhill slide ≈ 2–2.5× (60–75), angled pad ≈ 2.5× (75).
- **Mantle**: moving into a wall whose top is 1–5.5 studs above your feet (air or ground) → snap onto the top, keep horizontal speed (≥ run speed), zero recovery. Never mantle onto parts tagged NoMantle.
- **Angled bounce pads**: launch along pad.CFrame.UpVector × Power, keeping velocity tangent to the pad. Flat pads = straight up (unchanged).
- **Slide-hop chain**: Slide pressed in the air buffers a slide for landing (no dive). Landing slide entry = max(speed + 14, 42), capped 60, so each hop re-peaks before decay ends.
- **Dive removed** (owner: "mid"; it blocked the slide-landing chain on the same button).
- **Wall glance**: touching a wall in the air at speed with input along it never kills speed (air velocity only loses the into-wall component — already true); wall jumps keep 90% tangent speed.
- **Feedback**: live speedometer under screen centre; base FOV 80.
- Decay targets (already met): ground carry bleeds 20/s; air drag 0.1/s.

## Implementation notes
- Keep the Humanoid (animations, TrussPart climbing, ecosystem). Movement writes velocity in PreSimulation and keeps
  WalkSpeed/Move in sync so the Humanoid controller agrees instead of fighting.
- Slide velocity is applied **along the ground plane** (includes the vertical part) so slopes don't fight gravity.
- "Hit a wall" ends a slide by comparing **3D** speed along the slide direction, not flat speed.
- One state field per move; no move reads another move's private fields.

## The course for tuning: "Practice Park" (Course_0)
Small linear course, one station per move, in learning order, each with 1–2 bananas so it is also a speedrun:
1. Run + jump gaps (12, 14, 16 studs).
2. Slide under a low bar → slide-jump gap (24 studs).
3. Long 15° downhill ramp → lip → 38-stud gap (the "boost off the hill" moment).
4. Dive gap: running jump + dive (22 studs).
5. Wall-jump chimney 24 high (3 kicks), wall-jump stripe colour.
6. Grapple swing over a 40-stud gap.
7. Bounce pad up to a ledge, then a ladder down.
8. Finale: ramp → long jump → dive → land → banana.
Start pad + 10 bananas + Practice checkpoints (CP parts) between stations.
