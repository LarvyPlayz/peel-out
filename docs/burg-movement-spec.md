# Reference movement spec (owner-supplied prose, 2026-12-10)

The owner supplied this behavioural description of the reference game's movement. Units are reference units/s at 60 Hz; our scale is ×3.054 studs per unit. This is a description of rules and numbers only: implement it in our own Luau, never by porting source code.

## Jumping
- A fresh press starts a **6-tick** jump buffer, active on the press tick plus 5 more ticks.
- **Coyote timers:** starting a tick grounded refreshes the **6-tick** ground coyote timer and clears wall coyote. Airborne ticks decrement both coyote timers *before* eligibility is checked. A fresh jump is accepted on airborne tick 5 and rejected on tick 6.
- **Regular jump:** a buffered jump on the ground or during ground coyote sets `v.y = 8`, keeps X/Z, and consumes the buffer and ground coyote. It needs the press edge. Holding jump is used only for mantle.

## Step up
Applies when starting a tick grounded with `v.y <= 0`, a non-walkable contact, and horizontal displacement² > 1e-6. Three tests must all pass:
1. the body can move up 0.5
2. it can then advance by `v.xz*dt`
3. it then finds walkable floor within 0.55 below

If they pass, perform those three motions. Floor angle limit 45°, snap 0.3.

## Body
| Shape or probe | Geometry relative to feet |
|---|---|
| Standing capsule | radius 0.5, height 2, centre Y 1 |
| Sliding capsule | radius 0.5, height 1, centre Y 0.5 |
| Surface detector | ray from Y 0.1 to Y −0.1 |
| Mantle clearance | horizontal ray at Y 1.75, 2 forward |
| Mantle wall detector | box 0.05 × 1.5 × 0.02 at (0, 1, −0.01), swept 0.98 forward |
| Monkey-bar detector | head capsule centred Y 1.75, radius 0.5, height 1.5 |

## Sliding
- **Start:** slide held, positive forward axis, slide armed, and horizontal speed > 3 after ordinary accel/drag. Remember the entry input direction (or the velocity direction if there is no input).
- **Entry boost:** if the cooldown has expired and horizontal speed < 10, add `projectOnFloor(wish) * 4.5`, then start a 30-tick cooldown. A steady sprint enters at about 14.325. Ordinary ground drag applies on the entry tick.
- **Continue:**
  - no standing acceleration
  - resistance 1 (0.1 on slippy ground)
  - steering: remove the part of the wish parallel to the slide direction, add the rest × 20·dt, then clamp horizontal speed to its pre-steer value
- **Downhill:**
  - add `projectOnFloor(Down) * 80 * dt`
  - if `v.y <= 0` and `n.y > 0`: `v.y = min(v.y, -(v.x*n.x + v.z*n.z)/n.y)`
- **Landing into a slide:**
  - slide must be held and armed
  - the ordinary test qualifies, or a slope with `dot(n, Up) < 0.999` where the projected incoming velocity × 1.2 has horizontal speed > 1 (works with no input)
  - on qualifying, use the projected ×1.2 velocity, then the entry boost if eligible, then downhill
- **End:**
  - on release, loss of ground, or horizontal speed < 1
  - or on pure forward input whose direction · entry direction < 0.7
  - release rearms the slide; leaving the ground upward while holding slide disarms it

## Wall slide
- **Qualifying contact:** after the body moves, the player is on a wall only, the normal is steeper than walkable, incoming `v.y < 0`, and `dot(n, lastKickedNormal) < 0.9`.
- **Timer:** a qualifying contact starts a **10-count** timer once per continuous contact sequence. Losing contact resets the "consumed" flag.
- **While the timer is active:** each qualifying collision sets `v.y = 0` and decrements it. Acceleration steers into the wall (along −n) unless input points away with `dot(n, wish) > 0.4`.

## Wall kick
- **Wall coyote:** an airborne, non-mantling contact with a steep normal refreshes 6 ticks of wall coyote and stores its normal, provided `dot(n, lastKickedNormal) < 0.66` and full speed > 0.
- **Trigger:** a buffered jump plus active wall coyote kicks, even just after separating from the wall.
- **Kick:**
  1. Take the incoming velocity projected onto the wall plane, so the into/out-of-wall part is removed.
  2. Add **8 along the outward normal**.
  3. If `dot(n, basis.Z) > 0.5`, add **6 along basis.Z**. `basis.Z` is the control basis's *backward* axis, so this fires when the camera looks into the wall and pushes the player away from it.
  4. **Overwrite Y with 9.**
- **After the kick:** store the normal, consume the jump buffer and both coyote timers, and clear the wall slide.
- **Landing:** touching ground resets lastKickedNormal (to Down, so any wall is allowed).

## Mantle
- **Trigger:** airborne and holding jump, the head ray clear, and the lower box cast hits at least one non-bouncer.
- **Effect:** `v.y = 5`, horizontal velocity kept. It can repeat while the conditions hold.
- **Timing:** checked before and after the move.
- **Interaction:** mantling suppresses wall kicks that tick.

## Monkey bar
- **Trigger:** on first overlap with a bar, the incoming horizontal direction must satisfy `abs(dot(bar.Z, dir)) > 0.25`.
- **Effect:** X/Z × 0.9, `Y = 8`, then add 1.5 along the full camera forward, pitch included.
- **Re-attempt:** the bar is marked attempted even if the angle test fails; exiting the bar clears it.

## Pads and powerups
- **Bounce pad:** sets Y to the pad's impulse (20 normal, 40 big, 17.5 small).
- **Dash:** clear Y, then +15 along the full camera forward.
- **Double jump:** sets Y to 16.
- **Ground pound:** sets Y to −30.
