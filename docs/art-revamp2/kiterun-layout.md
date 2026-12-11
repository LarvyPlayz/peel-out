# Kite Run — route graph + play-test log (greybox, 2026-12-11)

Builder `src/tools/maps/KiteRun.luau` → `workspace.Maps.KiteRun` (111 parts, 4 bananas, collision checksum **783483328 over 46**).
Local origin K = world (6000, 200, 6200); x east, z south, y up; all heights below are deck tops. Box x −75…75, z 0…185, y ≥ −9.
Numbers: `Config.luau` (sprint 30, jump vy 24.43, g 61.07 up / 91.61 down, apex 4.89, root 2.47 above the feet, kick out 25.06 /
vy 27.48, pad vy = 0.558·Power) and the measured rides (parkour-features.md: zip end exit ≈ 57 flat / vy ≈ 0, rail ≥ 32, post 38 flat
= 30° per 0.1 s, post jump release vy 18).

## Nodes
| Node | What | Box (x / z) | Top |
|---|---|---|---|
| S | start deck, sign, parapets W + N | −66…−50 / 0…22 | 30 |
| A | mast deck of Kite Line 1 | −66…−50 / 36…58 | 30 |
| B | zip catcher (long), chimney at its S end | −66…−50 / 78…162 | 14 |
| C | ledge block (its N face ends B) | −66…−36 / 162…178 | 24 |
| D | rail 1 catcher | 2…18 / 162…178 | 20 |
| E | rail 3 catcher | 52…64 / 150…166 | 15 |
| F | post 1 fan | 20…75 / 98…148 | 13 |
| H | launch-pad floor (pad at (−1, 122), Power 140) | −7…6 / 113…131 | 9 |
| M | solid block, Kite Line 2 mast deck, W wall | −46…−7 / 108…150 | 48 |
| Perch | early zip-2 jump-off (banana) | −36…−24 / 66…94 | 30 |
| G | solid block, zip-2 catcher, post 2 | −38…−22 / 0…66 | 26 |
| N | bridge S ↔ G on the N edge | −50…−38 / 0…16 | 28 |
| Basin | skywater catch floor, whole box | — | −9 |

## Edges (the loop)
| # | From → to | Move | Distances / heights | Config numbers used |
|---|---|---|---|---|
| 1 | S → A | sprint jump | gap 14, level | sprint jump 21.8 flat (walk 14.5) |
| 2 | A → Kite Line 1 → B | jump into the handle, ride, auto / jump exit | rope (−58, 44, 54) → (−58, 26, 124): 72 long, −18; hang root 39.5 = standing root 32.5 + 7 | HangDrop 4.5, CatchRadius 4 |
| 3 | B → C | kick chimney: inner faces 11 apart (x −63.5 / −52.5), z 146…162, walls top 44 | +10; 2–3 kicks | kick ≈ +5.3 each |
| 4 | C → Peel Rail 1 → D | jump onto the rail from C, ride, run off | (−52, 25.2) → (−2, 23.2) at z 170: 50 long; end lands ≈ 8 on | rail CatchRadius 2.2, MaxRise 2 |
| 5 | D → Rail 2 → Rail 3 → E | rail jump with A tapped | rail 2 (10…34, z 170, 21.2→20.2); rail 3 (26…54, z 158, 17.6→17.0): 12 aside, 3 lower | SideHop 10 + jump 24.4 |
| 6 | E → Ribbon Post 1 → F | jump (or run off E) into the ring, ≈ 180° U-turn, release west | axis (64, 151), ring y 23 (hang root 19.5), r 7 | Pole numbers |
| 7 | F → ramp → pad → M | slide / run down the ramp, bounce, rise along M's face, W at the top | ramp 13 → 9; apex feet ≈ 55 vs M 48 | Pad 0.558·140 = 78 |
| 8 | M → Kite Line 2 → G | jump into the handle, ride north | rope (−30, 62, 142) → (−30, 36, 52): 94 long, −26; end lands ≈ z 41 | same as 2 |
| 9 | G → Ribbon Post 2 → Rail 4 → S | jump into the ring, 90° turn, release west onto rail 4 / S | axis (−37, 26), ring 37 (hang root 33.5); rail 4 (−40 → −56, z 19, 33.4 → 32.6) | Pole + Rail |
Skill lines (banana markers): chimney top, rail hop, post 1 fan line, zip-2 perch.
Recovery pads (Basin, Kit trampolines): RecoverB (−43, 100) P 108 → B; RecoverE (54, 173) P 110 → E; RecoverG (−16, 44) P 128,
against G's face → G. Fences: FenceE (x 74) + FenceS (z 184) at the SE corner; parapets on S / N.

## Deviations from the spec table (each forced by a Play measurement)
- Post 1's U-turn sends you **west** (the loop runs S along the west side, E along the south, back W, then N up the middle).
- Rail 3 is **12** aside, not 8: a rail jump with A tapped lands ≈ 13 aside, A held ≈ 19 (held A rotates the whole momentum).
- Item 7: the trampoline lifts you onto **deck M** (solid block) and you catch Kite Line 2 from M like Kite Line 1 (a direct
  bounce-to-trolley only works at one arrival speed; slides arrive at 45–60).
- Item 9: S is post 2's fan landing; rail 4 is the clean line over S (a release must be within ≈ 2 of a rail's line to catch it).
- Rail 3's end exit flies straight into post 1's ring (chain), so most runs go rail → rail → post without touching E.

## Play-test method
Probe `src/tools/KiteRunProbe.luau` (copy into a temporary ModuleScript, require on the Client). Studio's virtual keyboard did not
reach Play this night, so: jumps = `InputAction:Fire` on Movement's `Jump` + Rides' `RideJump` (+ `Humanoid.Jump` on the ground);
W / A = `MoveAction:Fire`; sprint take-offs are airborne launches (flat 30, vy 24.43 requested — Movement keeps ≈ 24 flat, so the
real sprint reaches further than the probe). First-person view was the default; no screen rendering was available (see notes).

## Pre-checks (before the two clean checks) — failures that changed the layout
| Obstacle | Failure | Fix |
|---|---|---|
| Kite Line ends | rider hit the end post on the line | goal-post frames straddling the line, props |
| Rail hop | 0/5 at 8 aside | rail 3 12 aside, longer |
| Post 1 | early releases overshot F; wrong-side swings flew off SE | F widened; post 4 W; FenceE / FenceS |
| Launch pad | 0/6: thin M → under M; then edge hits at speed | M solid, face 1 behind the pad |
| Post 2 → rail 4 | 0/5: void off the N edge | G to the N edge, deck N, parapets, ring +1.7 |
| Chimney | extra kicks crested 32-high walls → off map | walls top 44 |
| Zip 2 jump-off | 1.0 s jump fell between perch and G | perch 30, joined to G |
| RecoverG | flight met G's underside / overflew | G solid, pad against its face |

## Check 1 (build 783483328) — 41/41
| Obstacle | Runs | Pass | Notes |
|---|---|---|---|
| 1 gap | 5 | 5 | lands A z 37–38 at probe speed (≈ 24 flat) |
| 2 Kite Line 1 | 5 | 5 | auto ×3 → B z 140; jump-off 0.5 / 0.9 s → B z 101 / 119 |
| 3 chimney | 5 | 5 | 3 kicks → C |
| 4 Rail 1 | 5 | 5 | → D |
| 5 rail hop (A tap 0.35–0.55 s) | 5 | 5 | rail → rail → post 1 → F |
| 6 Post 1 (release 0.50–0.70 s) | 5 | 5 | F, x 44–65 |
| 7 pad → M | 6 | 6 | walk ×3, arrival 28 / 45 / 60 |
| 8 Kite Line 2 | 5 | 5 | auto → G z 41; jump-off 1.0 / 1.2 s → perch |
| 9 Post 2 (release 0.24–0.48 s) | 5 | 5 | early → N, on time → S, late → rail 4 → S |
| Misses (13) | 13 | 13 | see below; "walk off M" landed on the perch edge (probe raycast missed the edge; path verified) |

## Check 2 (same build, nothing changed) — 41/41
Loop: 1: 5/5, 2: 5/5, 3: 5/5, 4: 5/5, 5: 5/5, 6: 5/5, 7: 6/6, 8: 5/5, 9: 5/5.
| Deliberate miss | Ends on | Way on |
|---|---|---|
| zip 1 no catch (walk off A) | Basin z 76 | RecoverB → B ✓ |
| rail hop, A held | F (skips E / post 1) | on route |
| RecoverE | E ✓ | — |
| post 1 no jump (auto 540°) | F | on route |
| post 1 late release 0.95 s | Basin (45, 181) | RecoverE → E |
| post 1 entered from the wrong side | Basin (42, 182) | RecoverE → E |
| zip 2 no catch (walk off M north) | Perch | on route |
| RecoverG | G ✓ | — |
| post 2 no jump (auto 540°) | Basin (−62, 44) | walk east to RecoverG → G |
| post 2 late release 0.6 s | A's north edge | on route (A) |
| pad, no W | bounces on the pad / H | press W at the top |
Existing abilities on the course: sprint jump (edge 1), wall kick (chimney), slide (ramp off F: 20 → 49.6 flat, low profile on).

## Player-view check (Opus test agent, 2026-12-11, build 783483328 — nothing changed, not saved)
Screenshots in Play, first person at FOV 70 (pinned per frame by a temporary RenderStep bind: `Config.Camera.BaseFOV` set from the
command context did not reach Juice's copy of Config). Mid-ride shots were frozen by anchoring the root on the client ~0.6 s after
the probe-driven catch (post: 0.35 s), then un-anchored.
- `shots/kiterun/01_start.jpg` — on S looking north: gap, A with the Kite Line 1 mast frame, "JUMP TO GRAB" sign and the hanging
  handle are clear; the rope reads only as a thin line receding behind the mast; A's support pier and the RecoverB pad show below.
- `shots/kiterun/02_zip_ride.jpg` — hanging on Kite Line 1: B is readable straight ahead with the chimney walls and end frame at its
  far end; the trolley/handle fills the top-centre of the view as a large teal blob 3 studs above the eye; the first-person hands
  stay at the bottom of the screen (they do not reach up to the handle).
- `shots/kiterun/03_rail_ride.jpg` — on Peel Rail 1: rail runs straight down the screen centre into D, post 1's arm and E behind;
  feet on the rail (root 2.47 above it), body upright. Nothing broken.
- `shots/kiterun/04_post_swing.jpg` — mid-swing on Ribbon Post 1: the post fills the left quarter, F is a big flat readable landing
  ahead; FenceE is a plain block on the right. Body upright.
- `shots/kiterun/06_third_person_zip.jpg` — third person (Scriptable cam ~14 behind/above): character hangs plumb, arms up, trolley
  box sits on the rope; the teal handle bar is at head height ~0.8 above the hands (in front of the face, not in the grip). No
  lying flat / spinning / clipping seen.

Real-speed take-offs (virtual keyboard now reaches Play: W + LeftShift held, Space pressed; take-off flat speed measured 30.0 in every run):
| Edge | Runs | Result |
|---|---|---|
| 1 S → A (gap 14) | 5 | 5/5 land A, z 42.3–45.1 (A is 36…58; no overshoot) |
| 2 A → Kite Line 1 handle | 5 | 5/5 catch (take-off z 47–53), all auto-exit to B z 139–140 |
| 9 G → Ribbon Post 2 ring | 9 | 9/9 catch (take-off z 34–39). After a release ≈ 0.6 s after the jump: 7 land S (direct or via rail 4); **2 leave the map** — release 0.53 s after the catch from (−41, 34, 20) at v(−33, 15, +14) flies west over S, past the Basin's x −75 edge, and falls to the Lobby ground ~200 below |
Fix rule not triggered (no edge missed its landing / catch ≥ 2 of 5) → no build change.
**Open finding (not fixed, outside the one-number rule):** post 2 has a release window around 0.5 s after the catch that exits
west over S into the void (no Basin there). Needs a west fence / Basin extension decision.
Still unverified: a full hand-played loop, post 1 / rail hop / pad at real input, how the hang reads at speed on video.

## Oracle fix after the player-view check (2026-12-11)
`FenceW` added (basin west edge, local x −74.25, z 0…62, top y 53) for the Ribbon Post 2 release that flew off the map west. Build is now **112 parts, checksum 389397082 over 47**, saved as place version 140. Checked by geometry only (release apex ≈ 38 < 53); not re-driven in Play. A player stopped by it lands in the basin near (−70, 20…50) → walk east to RecoverG → G.

## Stage 1 (day run 2026-12-11) — Opus Studio agent, saved as place version 149
Build now **136 parts, 4 bananas, collision checksum 722916564 over 47, 249 descendants** (was 112 / 389397082 / 223). Collision
geometry is unchanged except the tagged rope's diameter (0.35 → 0.7, in the checksum); the +24 parts are visual only (trolley yoke,
hoop segments, ribbon bar). Old maps unchanged: Lobby2 706 (checksum 503891245 over 366), Hub 1700, Course_0…3 555 / 903 / 145 / 1316.
Movement / MoveMath / Juice / WorldFX / Kit SHA-256 prefixes unchanged. Play: "[SelfTest] MoveMath passed" (server), "[SelfTest]
RideMath passed" (client), no errors or warnings from our scripts.

**Poses (generated, `Config.Rides.Anims`, played at Action priority from catch to exit, fade 0.1 s):**
- Hang `rbxassetid://102969595300102` (Kite Line + Ribbon Post), attempt 1 of 2. Elbows bent, hands beside the head: NOT the
  straight-arms-up pose asked for. Attempt 2 (asset id lost to a tool timeout) tipped the whole body horizontal (head 2.5 behind the
  root) and was rejected. One more generation was not allowed (max 2).
- Grind `rbxassetid://127980863344144` (Peel Rail), attempt 2 of 2: wide low crouch, knees bent, elbows out. Attempt 1
  (`103373782140421`) stood nearly upright with the hands at the chest and was rejected.
- Generation only runs in Edit mode (in Play it fails with "should only be called from the server or edit mode").

**handReach** (hang pose, owner's avatar, hands' midpoint relative to the HumanoidRootPart centre, averaged over the loop):
**0.28 above, 0.19 behind, 0.02 sideways; hands 2.98 apart.** Measured at the rendered frame (PreAnimation), the grips sit
0.03 (Kite Line 1), 0.19 (both posts) from the hands' midpoint, live over whole rides. Kite Line 2 averages 0.23: the first 0.2 s
after the catch (the body is still being pulled onto the line) and a bump at M's north lip (see findings).

**What changed (visual only; HangDrop / RingY / catch geometry untouched):**
- Trolley: handle across the line at hang point + 0.28 up − 0.19 along the line; the single centre hanger ran through the head and
  the first-person camera, so it is now a yoke (stub + bar under the wheels + two side arms at ±1.75) and the handle is 3.75 long.
- Ribbon Post: ring at RingY − 3.5 + 0.28 (in the hands), hung from a short bronze bar at the arm tip by two ribbons ±1.3 to either
  side of the head; the ring is an open hoop of 8 segments (a solid disk at hand height hid the face) and its plane runs along the
  travel line (the body turns only slowly on the post, see findings, so the hands spread along it).
- Rides.client: props are also placed in PreRender (PreSimulation placed them one physics step behind the rendered body, ≈ 0.65 at
  ride speed); in first person the local rider's own prop parts closer than 2.2 to the camera fade (LocalTransparencyModifier),
  reset on exit.
- Rope 0.7, cream #FFF4E0, still non-colliding and tagged.

**Player-view shots (Play, `shots/kiterun/`):**
- `10_zip_1p_fov100.jpg` — first person on Kite Line 1 at the real FOV (100 + speed = 103): the whole of deck B down to the chimney
  and end frame is clear, the cream rope runs overhead from the top edge, the mitts sit at the bottom. The trolley takes 0 % of the
  screen (it is above / behind the eye). The "holding on" cue is the overhead rope + mitts; the mitts do not reach up (Juice untouched).
- `11_zip_3p_hands.jpg` — both hands on the teal bar at chest/chin height, yoke clears the head, trolley level on the rope.
- `12_post_3p_hands.jpg` — hands on the hoop's left / right rim, face visible through it, coral ribbons beside the head.
- `13_rail_3p_pose.jpg` — crouched, knees bent, elbows out, feet on the cap (arms only half out).
- `14_start_rope.jpg` — from S's north-west corner: Kite Line 1's rope reads as a thick diagonal inside the mast frame (its shaded
  side reads lavender, partly behind the "JUMP TO GRAB" sign); Kite Line 2's rope reads as a long line on the left. From the middle
  of S the rope runs straight away from the eye and hides behind its own mast frame.
- First person on Ribbon Post 1 (not saved): before the fade the ring filled the bottom 60 % of the screen; after it the fan deck F
  fills the view ahead with the banana and mitts.

**R3:** the trolley only translates (`placeProp`: rest pivot + path offset, pivot `CFrame.new(P1)` with no rotation); the wheel
block has flat yaw along the line, so it hangs plumb on the sloped rope (shot 11).

### Item 5 — Ribbon Post 2 late release vs FenceW (real keys: W + LeftShift held, Space; release = ride end − catch)
| # | Release (s) | Input | Ends on | Way on |
|---|---|---|---|---|
| 1 | 0.40 | W held | N (−46, 31, 4) | walk to S |
| 2 | 0.42 | W held | N (−47, 31, 4) | walk to S |
| 3 | 0.46 | W held | S (−51, 33, 8) | on route |
| 4 | 0.50 | W let go at release | Rail 4 → S (−62, 33, 19) | on route |
| 5 | 0.52 | W held | Rail 4 → S (−62, 33, 18) | on route |
| 6 | 0.52 | W held | Rail 4 → S (−62, 33, 18) | on route |
| 7 | 0.53 | W let go at release | Basin (−71.5, −7, 39), min x −72.2 (at FenceW) | RecoverG (walk round G's south end, ≈ 80 studs) |
| 8 | 0.55 | W held | Rail 4 → S | on route |
| 9 | 0.55 | W held | Rail 4 → S | on route |
| 10 | 0.55 | W let go at release | A (−60, 31.5, 36) | on route (A / walk to S) |
| 11 | 0.57 | W held | Rail 4 → S | on route |
| 12 | 0.58 | W held | Rail 4 → S | on route |
| 13 | 0.63 | W held | S (−54, 33, 22) | on route |
| 14 | 0.68 | W held | Basin (−51.5, −6, 18) | RecoverG (round G) |
| 15 | 0.70 | W held | Basin (−49.6, −6, 20) | RecoverG (round G) |
| 16 | 0.75 | W held | Basin (−46, −6, 24) | RecoverG (round G) |
| 17 | 0.75 | W held | Basin (−45.6, −6, 24) | RecoverG (round G) |
| 18 | 0.77 | W held | Basin (−43, −6, 25) | RecoverG (round G) |
(+1 run at 0.68 s whose log window closed while still airborne over the S–G slot at x −51; one keyboard sequence did not reach Play.)
**Pass: 18/18 logged endings stay on the map.** Run 7 is the old escape window (0.53 s, no steering): it now stops at FenceW and drops into the
basin. Releases ≥ 0.68 s drop into the slot between S and G; the way back is fair but long (no pad there). No collision change.

### Item 6 — one loop with real keys (edge time = keys down → standing on the target)
| Edge | Result | Time | Attempts / notes |
|---|---|---|---|
| 1 S → A (sprint jump) | ✓ | 1.22 s | 2/2 landed A |
| 2 A → Kite Line 1 → B | ✓ | 2.23 s | try 1 jumped 0.36 s after landing (take-off z ≈ 53): flew past the handle onto B z 85; try 2 jumped 0.17 s after landing |
| 3 B → chimney → C | ✓ | 2.3 s | try 1 no kick (pressed at C's face); try 2 rhythm off, crested the east wall (top 44) into the basin (−48, 155) → RecoverB; try 3 from the west wall: jump, kick, kick, W → C. Start placed against the west wall |
| 4 C → Rail 1 → D | ✓ | 2.17 s | 1/1; start placed on C's west end on the rail line |
| 5 D → Rail 2 → hop → Rail 3 | ✗ real keys 0/3 → probe ✓ | 3.3 s (probe, incl. Post 1 auto 540°) | try 1: Rail 2 caught late (x 24, from a jump), hop at the rail end, flew over Rail 3 onto E; try 2: hop pressed 0.13 s after the catch = inside ExitLock 0.15, ignored, rode off the end → RecoverE; try 3: hop 0.25 s after the catch with a 150 ms A tap → only ≈ 8 sideways, over Rail 3 onto E. Why: Rail 3 is 12 aside and needs A held ≈ 0.3 s; a run-off catch at x 22 leaves ≈ 0.37 s of Rail 2. Fallback: InputAction probe (A 0.45 s) → rail > rail > pole > F (62, 16, 139) |
| 6 E → Ribbon Post 1 → F | ✓ | 1.6 s | run off E along z 158 into the ring. Try 1 release 0.57 → F's south edge (58, 16, 148) (then my held W walked off it); try 2 release 0.63 → Basin (31, −7, 165), RecoverE close; try 3 release 0.43 → F (46, 16, 133) |
| 7 F → ramp → pad → M | ✓ | 3.4 s | 1/1: W + Shift only, the face stops you and W at the top steps onto M |
| 8 M → Kite Line 2 → G | ✓ | 3.0 s | try 1 not logged (tracker stopped, ended on G); try 2 from M's south edge (8 studs of run-up) missed the handle → Perch → G; try 3 sprint south from z 118 (where the pad puts you) and jump into the handle → G z 41 |
| 9 G → Ribbon Post 2 → Rail 4 → S | ✓ | 2.25 s | release 0.59 → Rail 4 → S |
**Loop total ≈ 21.5 s** (sum of edge times; edge 5 by probe; excludes walking between edges and tool latency; several edges began
from a probe placement at the edge's start, noted above).

### Findings (reported, not fixed)
1. **Ribbon Post facing:** the body turns only slowly to the travel direction (0° at the catch, 44° at 0.33 s, 65° at 0.55 s,
   83° by 1.3 s) because `drive()` sets `AssemblyAngularVelocity = 0` every step, which cancels the AlignOrientation. The rider
   swings side-on / facing out. One-line fix if wanted: set the root's yaw rate to the orbit rate on the post instead of zero (then
   turn the hoop back to the radial plane).
2. **Basin west edge is open from z 62 to 185:** running west off M's north-west corner (past MWall's end) with W held lands at the
   basin edge (−75, −6, 92) and walks off into the void (seen once in the loop).
3. **Kite Line 2 grazes M's north lip** around z 103–114: the body is pushed up to 1.3 for ≈ 0.3 s (visible hitch).
4. **Post 1 at real run-off speed** wants an earlier release (0.43–0.57 s) than the probe found (0.50–0.70); 0.63 s misses F to the
   south (basin by RecoverE).
5. **Post 2 releases ≥ 0.68 s** land in the basin slot between S and G; way back = walk round G to RecoverG (≈ 80 studs).
6. **Rail hop with real keys** is hard: a press inside ExitLock is silently ignored and Rail 3 needs A held ≈ 0.3 s.
7. The hang pose is not "arms straight up" (see poses). handReach is for the owner's avatar only.


## Batch 1 (2026-12-11): section B east loop + old-loop fixes + D41 contract parts
Opus Studio builder, one probe pass (no fix pass was needed). Place saved as **version 154** (Studio in Edit, no probe leftovers,
lock FREE). Builder: `src/tools/maps/KiteRun.luau`; probe: `src/tools/KiteRunB1Probe.luau` (not synced). Pinwheel 2 built with
`MaxSpeed` 40 (Oracle steer 2), not the spec's 50.

### Nodes / edges as built (K-local; heights = deck tops)
| Item | As built |
|---|---|
| Apron | solid block x 30..50, z 83..98, top 13 (F's north extension) |
| W | solid block x 30..50, z 58..83, top 25 |
| Pinwheel 1 | hub (40, 27.5, 96), forward north, R 9, MaxSpeed 44, post axis (46, 96) on the apron; sign "JUMP TO SPIN" at (33, 13, 110) facing south |
| KitePier | deck x 50..80, z 67..73, top 25 (+ pier pillar); kerbs x 60..68 at z 68.5 / 71.5 (0.8 thick, 1 high) |
| Glide Kite 1 | bar (84, 34.75, 70) = hang root (84, 34.47, 70), facing east |
| K1 | deck x 116..140, z 60..80, top 20 |
| Q | solid block x 160..198, z 50..90, top 16 |
| SailWall | x 198..200, z 44..96, y -9..46 |
| SlideRamp 2 | Kit.bridge (181, 16, 90) -> (181, 10.5, 104), 18 wide |
| Lane | solid block x 172..190, z 104..112, top 10.5; kerb funnel (172, 104)->(178.5, 112) and (190, 104)->(183.5, 112) |
| DuckBeam | x 172..178 at z 96, 1.4 high, 1 deep, underside 3.8 over the ramp (y 17.44); cantilevered from DuckPost (171.25, 96) |
| Pinwheel 2 | hub (181, 25.5, 120), forward south, R 12, **MaxSpeed 40**, post axis (187, 120) on WheelFooting (3 x 3, y -9..0) |
| T1 | solid block x 165..193, z 135..159, top 24 |
| Kite Line 3 | rope (164, 38, 140) -> (38, 24, 126); mast gantry on T1 (floor 24), end stop on F (floor 13) |
| CrowsNest | deck x 102..109, z 129..137, top 20 |
| Peel Rail 5 | (104, 21.2, 133) -> (72, 15, 133), posts to the basin |
| FenceE | x 74.25, z 138..185 (was z 98..185) |
| East Basin | x 75..200, z 20..165, top -9 |
| Pads | RecoverW (24, 91) P105; RecoverQ (154, 70) P115; **RecoverT (176, 118) P100**; RecoverF (81, 133) P110; RecoverS (-44, 40) P128 |
| Rim | 6 high (y -9..-3), 2 thick, round the old + east basin outline |
| E | x 22..64, z 150..166, top 15 (was x 52..64) |
| M | solid x -46..-7 z 124..150 and x -14..-7 z 108..124 at 48; **MLow** x -46..-14, z 108..124 at 40; MWall x -46..-44, y 40..60 |
| Bananas | B5 (40, 38.5, 87) 90 deg release top; B6 K1 (128, 22.5, 70); B7 duck beam (175, 14.76, 97.75); B8 Pinwheel 2 top (181, 37.5, 120); B9 Crow's Nest (107.5, 22, 131); B10 Kite Line 3 end exit (30, 20.5, 125.1) |
| D41 | `Start` (Kit.start disc 12 across, gate facing south) at (-58, 30, 8) directly under the map; `Checkpoints` CP1 (47, 13, 123) on F, CP2 (179, 24, 147) on T1; empty `Link`; `Laps` = true, `BananasOptional` = true |
| Section loader | `kiterun/Section{C,D,E}.luau` (each pcall'ed); all three files existed at the final build and built without error (they add CP3, CP4 and bananas B11..B19) |

### Probe table (Play, one session; direct drivers = InputAction:Fire + scripted launch at sprint-jump velocity)
| # | Edge / miss | Result | Ends |
|---|---|---|---|
| 1a | F -> Pinwheel 1, release 0.50 s | pass | W (40, 27, 77) |
| 1b | release 0.53 s | pass | W (40, 27, 82) |
| 1c | early release 0.33 s | pass | Apron (40, 16, 92) |
| 1d | no press (auto 540) | pass | F (39, 15, 121) |
| 2a | pier -> Glide Kite, ride out (auto 2.4 s) | pass | Q (177, 19, 70) |
| 2b | release 0.52 s | pass | K1 (124, 22, 70) (first try no catch: kite still flying home from 2a, ReturnTime 2 s; probe spacing) |
| 2c | release 1.12 s | pass | Basin (139, -6, 71) |
| 2c' | RecoverQ | pass | Q (160, 19, 70), 0.9 s |
| 2d | diagonal 20 deg approach | pass (no catch) | Basin (110, -6, 79) |
| 3a | Q -> slide -> lip -> Pinwheel 2, release 0.58 s (W held) | pass | T1 (181, 26, 141) |
| 3b | release 0.63 s | pass | T1 (181, 26, 142) |
| 3c | low release 0.40 s, W held | see note | hangs on T1's north face at root 23.35 (feet 20.9, T1 top 24), Freefall, vy ~0, for as long as W is held |
| 3c' | low release 0.42 s, W let go | pass | Basin (180, -7, 125), RecoverT 7 away |
| 3c'' | RecoverT | pass | lifted over the lane onto the slide ramp, walked up to Q (W held all the way) |
| 3d | no press, W held | catcher differs | Basin (181, -7, 126) under the wheel (W braked the backward flight) |
| 3d' | no press, W let go at the catch | pass | SlideRamp (181, 15, 97) |
| 4a | T1 -> Kite Line 3, ride out | pass | SlideRamp (20, 16, 124) (then the speed line) |
| 4b | jump off at x 131 (0.88 s) | pass | CrowsNest (107, 22, 134) |
| 4b' | RecoverF | pass | F (59, 15, 133) |
| 5a | rail hop, A tapped 0.08 s | pass | caught Rail 3 -> Post 1 -> F (61, 16, 140) |
| 5a' | rail hop, A held 1.5 s (over-steer) | pass | F (41, 15, 147) (flew over E) |
| 5b | Kite Line 2 over MLow | pass | G (-30, 29, 41); min root over the strip 47.8 = feet 45.3, 5.3 above MLow (feet would have been 2.7 inside the old 48 top) |
| 5c | RecoverS | pass | G (-32, 28, 40), 1.7 s |
| 5d | run west at 30 in the old basin | pass | stopped at x -71 by the rim |
| 6a | Ribbon Post 1 wrong side, release 0.30 s | pass | Basin (68, -6, 181), inside FenceS / rim, RecoverE close |
| 6a' | release 0.50 s | pass | Basin (45, -7, 182) |
| 6b | walk east in the east basin | pass | stopped at x 196 by the rim (first try started inside T1: probe error) |
| 6b' / 6b'' | walk south past T1 / south-east | pass | stopped at z 162 by the rim |
Self-tests: "[SelfTest] MoveMath / RideMath / AirRideMath passed"; no errors from our scripts (DataStore-in-Studio noise only).
Shots: `shots/kiterun/30_F_to_pinwheel1.jpg`, `31_pier_kite.jpg`, `32_Q_big_spin.jpg`, `33_T1_line_home.jpg` (first person, the
avatar's FirstPerson setting). Clip: `docs/progress-clips/2026-12-11_1236_glide-kite-first-flight.mp4`.

### Deviations from the spec (with the number that forced each)
- **RecoverT at (176, 118), not (186, 118):** Pinwheel 2's post axis is (187, 120), 2.2 from the spec's pad centre (inside the
  10-wide pad). Mirrored to 5 west of the wheel plane; same lane face, same power. Probe 3c'': works.
- **Pinwheel 2 MaxSpeed 40** (Oracle steer 2), not 50.
- **Sign at x 33**, not 40: x 40 is the take-off lane under the wheel.
- **MWall now y 40..60** (was 48..60): over the lowered strip it would have floated 8 above the floor (a walk-under gap off M's west edge).
- **Duck beam cantilevered** from a post at x 171.25 off the ramp's west edge: a post at x 178 would stand in the east (walking) half.
- **B7 at z 97.75**, 1.75 south of the beam line: a walker stopped by the beam's north face cannot touch it.
- **Ring line from K1 and its banana: not built** (optional; would need its own probe). 6 new bananas, not 7.

### Findings / PARKED (nothing strands or ejects a player; no fix pass needed)
1. **Hanging on T1's north face (3c):** after a low Pinwheel 2 release, holding W into T1's north face keeps the body in Freefall
   at root 23.35 (3.1 below the top) with vy ~0 for as long as W is held; letting go drops to the basin by RecoverT. This is
   Movement's wall contact, not the course (Movement is not ours to edit). A wall kick or letting go frees you. Parked for the
   owner / Movement: decide whether a wall hold should slide down.
2. **No-press Pinwheel 2 with W held (3d):** lands in the basin under the wheel (181, 126), not back on the ramp; with W let go
   it lands on the ramp. Both are catchers (RecoverT 8 away). No change.
3. **The rail hop "miss" does not land on E in either probe case:** a 0.08 s A tap still caught Rail 3; A held flew over E onto
   F's south edge. E's west growth is a catcher for the in-between hop; not driven.
4. **Wheels read edge-on from their approach** (shots 30, 32): both wheel planes run along the approach line, so from F and Q
   the wheels show as a vertical row of teal bars, not a disc. A note for the dressing pass (the cloth swirl beyond the plane).
5. **Banana B2 (30, 21, 164)** now sits over the grown E: walkers on E at z 164 touch it (old-loop banana kept exactly as it was).
6. **D41 finish:** SpeedrunService treats a map with `Start` + `Bananas` as a course whose last banana is the finish; KiteRun's
   bananas are optional (`BananasOptional`). Until the Producer wires `Finish` / checkpoints, a run there would end at the last
   banana (now B19 from the section files). For the Ship Producer.

### Counts
- Section B + old loop only (sections skipped): **252 parts, 10 bananas, checksum 687492136 over 97, 484 descendants.**
- As saved (with the section C / D / E files present at build time): **451 parts, 19 bananas, checksum 524070750 over 166,
  836 descendants**, CP1..CP4.
- Other maps unchanged: Lobby2 706, Hub 1700, Course_0..3 = 555 / 903 / 145 / 1316.

## Batch 2 (2026-12-11): sections C / D / E probe + fix pass + course contract
Opus Studio builder. Play sessions used: 2 of 3 (1 = probe pass; 2 = fix re-checks + timed lap + screenshots). Saved as **place
version 160** (Studio in Edit, probe ModuleScript deleted, lock FREE). Builders: `src/tools/maps/KiteRun.luau`,
`kiterun/Section{C,D,E}.luau`. Probe + lap driver: `src/tools/KiteRunB2Probe.luau` (not synced; `P.run(1..6)`, `P.lap()`).
Method as Batch 1 (InputAction:Fire for jumps, MoveAction:Fire for W, camera steered by a RenderStep bind) with one change:
main-line edges were driven as **legs** (walk to waypoints, jump, ride, land) instead of single launches; misses as Batch 1
launches. Sprint cannot be driven (a real LeftShift held with user_keyboard_input makes the engine overwrite MoveAction:Fire,
the body stops), so legs walk at 20 and sprint take-offs are scripted launches at sprint-jump velocity (Batch 1 method).
Banana spots were checked as "min distance of the root path" per leg (client pickup radius is 4 around the root).

### Probe table (session 1; C client-patched for the baffle headroom, see fix 1)
| # | Edge / miss | Result | Ends |
|---|---|---|---|
| C1 | T1 -> G0South -> under the zip -> G0 stripe (walk) | pass after fix 1 (before: stopped at the south net and the baffle) | G0 (146, 134.5) |
| C2 | G0 stripe -> tower wheel, release 0.63 | pass | G1N (146, 39.7, 94.8) |
| C2m | release 0.42 / 0.87 / no press / sprint entry 0.62 | pass (catchers) | G0 (146, 99) / G1N (146, 97.8) / G0 (146, 108.7) / G1N (146, 94.8) |
| C2m | walk under the wheel, no jump | pass (no catch) | G0, root 3.7 from the first wheel-banana spot -> banana moved to 35 deg |
| C3 | G1N z 96 walk-jump -> spiral rail, auto | pass, ride 3.50 s | G2 (150.5, 70.9, 104.8) |
| C3m | rail bail 0.6 / 2.2 (launch from z 92.8, 3 before the stripe) | pass | G1S (170, 146) / recatch -> G1E (170, 103) |
| C3m | same launch, bail 1.4 (twice) | no catch: take-off 3 studs early, lands G1E / G1S (catchers) | - |
| C4 | G2 -> P1 -> G3N; W let go on the bed | pass / pass | G3N (171, 98) / G3N (169, 98) |
| C5 | G3S -> P2 -> TT; standing on P2 | pass / bounces in place (walk off) | TT (149.7, 116.8) |
| C7 | tilted pad Ps, one try | FAIL: rebounds onto G1N, not G2 | PARKED |
| D1 | TT run-in -> Long Drop -> R1 -> Loft 1 -> Eaves Rail -> Loft 2 -> H1/H2/H3 -> LO (W held) | pass, 5.0 s | LO (-1.5, 68.7, 59.8), stopped by the sail |
| D1m | Z release 0.40 / 0.60 | pass | Thread Shelf (99.5, 93.5) / (92.2, 91.1) |
| D1m | TT walk-off without the trolley | pass | east basin (130, 104); lift pad reachable |
| D1m | R1 hop at 0.29 (high line R2 -> R3 -> hoops) | pass | LO (1.4, 68.6, 60.9) |
| D2 | lift pad from the east basin, W held | pass | Lift Tower roof (56, 73.6, 89.4) |
| E1 | LO -> gate -> run off the north edge -> Homecoming Rail | pass after a probe waypoint fix (the gate is the north-cheek opening at s 161.8..164.7, w -6; a waypoint through the sail stuck) | Bell Loft (-7, 48.2, 19) |
| E2 | loft -> walk jump west -> Bell Line -> S | pass, ride 0.82 s | S (-63, 32.9, 4.6); root crosses x -49 at y 35.5, z 12.0 |
| E1m | rail bail 0.2 | pass | Bell Loft (-7, 16.4) |
| E2m | walk off the loft west / Bell Line release 0.30 / walk-speed jump ride-out | pass | G (-31.7, 12) / N (-47.9, 12) / S (Start disc) |
| E3 | LO west-edge walk-off at z 49.5 | lands G (-27.7, 49.5): a real SKIP of E (rail, loft, Bell Line) | the E rail banana now makes it unfinishable |
| B3c | Pinwheel 2 low release 0.40, W held (known hang) | hang confirmed: root (180.8, 24.4, 134.1), Freefall | see fix 2 |
| A/B legs | driven once only to place bananas + validate the lap driver (not a re-test) | see findings 1 + 2 | - |
Clip: `docs/progress-clips/2026-12-11_1608_long-drop-first-ride.mp4` (D1 leg).

### Fixes (each with the number that forced it)
1. **C baffle + south net headroom:** bottoms 29.8 -> **31.6** (`C_BaffleW / Mid / E`, `C_SouthNet`). The avatar's head is
   **5.94** above its feet; 29.8 left 4.8 over G0 (25), so every walker stopped at the net (T1 -> G0) and at the baffle
   (G0 -> wheel stripe). Now 0.66 headroom. Re-checked in session 2 (lap walked both).
2. **T1 north-face hang -> `T1Step`** (28 x 1 x 1, top 22, z 134..135, 2 below T1's top). The brief's `NoWallJump` tag on T1
   was built and tested in session 2 and made it WORSE: the snagged body (Freefall, root 24.4, vy ~0) could no longer kick, jump
   or drop for 5+ s with W held, released or jump pressed = stranded. Tag removed (the wall kick stays as an escape); with the
   step, releases 0.40 / 0.44 land on it and walk up onto T1, 0.36 falls to the basin by RecoverT (client-side test in session 2;
   the saved build adds the same part).
3. **Own `Leaderboard`** (non-colliding, on S's north parapet facing the Start). Without one SpeedrunService makes a COLLIDABLE
   14 x 18 board 16 south of Start = across the S -> A jump lane (the probe body stopped at S's edge against it).
4. **Parapet on C's south edge** (section A, x -66..-36, z 176.5..178, 4 high): a chimney landing carries ~25 south; with no
   input the body slid off C and over the 6-high rim (left the map at z 208, twice).
5. **Ps tilted pad PARKED** (`SectionC` OPTIONAL = false): its one try rebounded onto G1N instead of G2.
6. **Course contract:** 19 bananas -> **10 main-line bananas** (all optional ones removed), `BananasOptional` = false,
   `FinishArch` under `KiteRun.Decor` (cream posts, coral beam, cream banner with "FINISH" on both faces + billboard above the
   bell; all props, banner bottom 42 vs the Bell Line rider's head ~38.5). The old bell arch parts are replaced by it.

### PARKED / findings (not fixed)
1. Ps tilted pad (skill line) - removed from the build (fix 5).
2. **Finish banana can be pre-collected:** SpeedrunService does not enforce banana order, and the finish banana (B10) sits on the
   start deck. A walker leaving Start does not touch it (root 4.1+ below), but a JUMP under the arch does; then the run ends at
   B9 (Homecoming Rail), about 2.5 s early. No geometry fix exists inside the Finish box (a jump from S reaches root 37.4, the
   rider passes at 35.5). Needs SpeedrunService (Ship-owned) to require the last banana last - for the Ship Producer.
3. **E skip:** walking off LO's west edge near the gate lands on G (then N -> S). With B9 on the Homecoming Rail the skip cannot
   finish (and cannot get back up): such a player must reset. Same for a player who jumps from LO straight to the loft.
4. **P2 standing bounce:** standing still on the dispatch bed bounces forever (as designed: walk off). No strand.
5. Rail take-off at C3 is position-sensitive: from z 92.8 (3 before the stripe) 2 of 4 catches; from the z 96 stripe 2 / 2.
   Misses land G1E / G1S (catchers, retry close by).
6. RunGuard: no cancel on the timed run (no "sync" / "speed"); top hoop flight ~80-90 flat stays under its 134.8 / s window.

### Bananas (K-local centres; run finishes when all 10 are collected)
| Name | Section | Position | Why every main-line player passes it | Min distance of the root path (probe / lap) |
|---|---|---|---|---|
| B1 | A | (-58, 38, 61) | Kite Line 1 rider's root just past the exit lock | 0.5 / 0.4 |
| B2 | A | (-6, 25.8, 170) | Peel Rail 1 near its end (C -> D is a 38 gap) | 0.0 / 0.0 |
| B3 | B | (40, 19.71, 91.5) | Pinwheel 1, 30 deg past the bottom (before any release) | 0.0 / 0.0 |
| B4 | B | (181, 14, 111.5) | lip of the 5-wide kerb funnel before Pinwheel 2 | 1.0 / 1.0 |
| B5 | C | (146, 32.64, 111.32) | tower wheel, 35 deg past the bottom (a walker under it stays 5.2 away) | 0.0 / 0.0 |
| B6 | C | (170, 47.10, 118) | spiral rail east leg (only way G1 -> G2 with Ps parked) | 0.0 / 0.0 |
| B7 | D | (132.63, 105.97, 104.54) | Long Drop, 7 down the line from its top (rider's root) | 0.2 / 0.2 |
| B8 | D | (6.75, 72.64, 62.58) | Hoop 3 centre (low and high lines merge at H1) | 1.4 low, 0.1 high / 1.6 |
| B9 | E | (-7, 61.5, 36) | Homecoming Rail, rider's root at z 36 | 0.0 / 0.0 |
| B10 | E | (-49.5, 36.6, 12) | inside `Finish` (x -51..-47, y 30..46): Bell Line rider's root 35.4 at x -49, z 12 | 1.0 / 1.1 |
Start disc unchanged; B1 is 53 away from it. No later-section banana is within reach of an earlier section's route
(B10 by a jump on S only: finding 2).

### Timed lap (session 2; arm on Start, real run, server timer)
- Server `finished` event: **count 10 / 10, timeMs 153460 (153.46 s)**. That official time includes about 105 s of DRIVER
  recovery inside the same run: lap attempt 1 missed rail 1 (driver launched ESE: heading bug; the new C parapet caught it) and
  was reset; attempt 2 ran A + B clean (splits B1 1.7 s, B2 7.8, B3 12.8, B4 20.4), then the driver missed the tower-wheel and
  the rail take-offs (same heading bug: at a waypoint the steer heading points at the leftover offset) and walked back to retry
  like a player; after the fix (re-face + settle before take-offs) C / D / E ran clean (B5 82.4, B6 137.4, B7 146.0, B8 149.4,
  B9 151.1, B10 153.5).
- **Clean leg sum (walk pace + scripted sprint take-offs): ~46 s** - A 12.2 (S->B 3.8, chimney 2.4, rail 1 2.4, D->F walk 3.6),
  B 10.4 (wheel 1 2.1, kite 4.5, wheel 2 3.8), C 14.0 (T1->stripe 3.1, wheel 1.9, rail incl. settle 5.2, P1 1.7, P2 2.1),
  D 5.1, E 4.2 (rail 1.8, Bell Line 2.4). A sprinting player will be faster; no medal times set.
- Self-tests: "[SelfTest] MoveMath passed" (server), "RideMath passed", "AirRideMath passed" (client); no errors from our scripts
  (DataStore-in-Studio noise only).
- Shots (Play, player camera): `shots/kiterun/40_tower_lookdown.jpg`, `41_long_drop.jpg`, `42_finish_arch.jpg`.

### Counts (version 160)
- KiteRun: **445 parts, 10 bananas, checksum 748210709 over 158 colliders, 755 descendants**; `Start`, `Finish`, CP1..CP4,
  `Leaderboard`, `Decor.FinishArch`, `BananasOptional` = false.
- Other maps unchanged: Hub 1700, Course_0..3 = 555 / 903 / 145 / 1316, Lobby2 706. Movement / MoveMath / Juice, Config,
  HUD, Main.server, SpeedrunService / MenuService / RunGuard and the ride modules: not edited.

## Batch 4 (2026-12-11): Feature Library placements (section F) + two look fixes
Opus builder. Design, maths, sweeps and per-slot verdicts: `sections/F_features.md`. Builder `kiterun/SectionF.luau` (wired into
`KiteRun.luau` with `ctx.FK`); probe `src/tools/KiteRunB4Probe.luau` (not synced). Play sessions used: **2 of 2**. Saved as **place
version 178** (Studio in Edit, probe ModuleScript deleted, lock FREE). Method as Batch 2 (teleport starts, MoveAction / InputAction
drivers) plus real Space presses where the scripted jump stopped firing in session 2.

### Probe table
| # | Drive | Result | Ends |
|---|---|---|---|
| 1a | B -> P1 (walk-jump south) | pass (both sessions) | F_1_Gangplank1 (-65.4, 19.5, 144.2) |
| 1b | P1 -> P2 | pass s1; s2 (after fix) pass x2 | F_1_Gangplank2 (-72.0, 23.0, 148.8) |
| 1c | P2 -> P3 | s1 FAIL: driver held W, missed P3's west edge, left the map over the south rim; s2 pass | F_1_Gangplank3 (-71.0, 23.5, 165.2) |
| 1d | P3 -> C | pass (s1 scripted, s2 real Space) | C (-49, 26.5, 167) |
| 1m | stand on P1 until it pulls in | pass | B (-65.4, 16.5, 143.1) |
| 1m | s1 hop P1 -> P2 flown wide | FAIL: off the map west over the rim (x -75) -> fix 1 | lobby |
| 1m | s2 walk off P2 west / off P3 south | pass: the west sail stops the walker on P2; the fall off P3 drops inside the south sail | P2 (-71.6, 149.2) / basin |
| 2a | walk K1 -> Q, no stop | pass, 1.1 s on the planks | Q (161.6, 18.5, 86.8) |
| 2m | stop on plank 2 | pass | basin (145.4, 80.3), RecoverQ 13 away |
| 3a | slipway, slide held from the start | pass: lands z 75, under the beam, B4 1.51, Pinwheel 2 caught | ramp after the auto release |
| 3b | slipway, slide pressed in the air | pass: lands z 67, lip flat 31, B4 1.74, caught | - |
| 3m | slipway, no slide | pass (by design): stopped at the DuckBeam's north face | ramp (174.9, 94.0) |
| 4a | cannon, W held (s1) | FAIL: B10 4.44 (W bent the path 3.5 south) -> fix 2 | S (-52.9, 15.8) |
| 4m | cannon, D held (s1) | landed on top of S's north parapet at the map edge -> fix 3 | parapet (-53.3, 1.1) |
| 4a' | s2: W held, camera behind | pass: B10 1.97, x -49 at y 33.8 z 11.1, 73 flat | Start disc (-57.7, 9.1) |
| 4b' | s2: W held due west | pass: B10 3.52 | S (-59.7, 14.5) |
| 4m' | s2: D held | pass: stopped by F_4_NorthSail | parapet top (-42.3, 1.6), walk down to N / G |
| R1 | Ribbon Post 1 catch from E | arm DressMesh swept 14.1 with the Arm, drift 0.000 | F |
| R2 | Glide Kite 1 catch (3rd try; 2 driver misses) | kite Model moved 37.7, DressMesh drift 0.000 | Q (178, 18.4, 70) |
Self-tests (session 1 output): "[SelfTest] MoveMath passed", "FeatureMath passed", "RideMath passed", "AirRideMath passed".

### Fixes (one pass)
1. **Slot 1 rim sails:** `F_1_WestSail` (x -75..-73.5, z 138..185, y -9..32) + `F_1_SouthSail` (x -75..-40, z 183.5..185, y -9..25);
   P2 5.5 -> 4 long, P3 5.5 -> 7 long. Forced by two falls over the 6-high rim (x -75 and z 185) in session 1.
2. **Slot 4 re-aim:** mouth z 22.5 -> 23.5, target z 12.41 -> 10.59: W held due west passes B10 at 3.5 (was 4.44), no input at 1.6.
3. **Slot 4 north sail:** `F_4_NorthSail` along the whole north parapet (x -64.5..-22, z -0.75..0, y 36..50).

### Look fixes (dresser, Art Director review of Batch 3)
- (a) `TIMBER` A8683F -> **B0754B** (15 % toward KR1's honey E0BC8C): deck planks and timber posts. Before: `shots/kiterun/dressed/D1_start.jpg`;
  after (same spot, scripted camera, near the old view): `shots/kiterun/dressed/D1_start_after_b4.jpg`.
- (b) The near north cloud bank `L2_Cloud_C` at (150, -20, -95) (south edge 63 from the kite pier, shot D3) is **dropped**: pushed
  twice as far north it would sit inside Lobby2.
- Feature restyle by tag gained per-part looks: cannon cradle pink stone, barrel bark, breech arrows teal; slipway chevrons coral;
  the timed planks' wall slots pink stone. Feature sails (`F_n_*Sail`) get the cream canvas.

### Counts (version 178)
- KiteRun: **503 parts (Kit.count), 10 bananas, checksum 306098709 over 179 colliders**; 2887 BaseParts / 4330 descendants after the
  dresser. Main line without section F = 383818545 over 159 (unchanged from Batch 3). Dresser run: 306098709 / 179 before and after.
- Other maps unchanged: Hub 1700, Course_0..3 = 555 / 903 / 145 / 1316, Lobby2 706, FeatureGym 680, FeatureGymWest 739, LanternRooftops 2652.
- Shots (Play): `shots/kiterun/features/F1_gangplanks.jpg`, `F2_pier_walkway.jpg`, `F3_slipway.jpg`, `F4_parcel_cannon.jpg`.
  Clip: `docs/progress-clips/2026-12-11_1745_parcel-cannon-first-shot.mp4`.

### Findings / not fixed
1. Rope clearance on the cannon arc is 3.6 (brief: 6); trolley 9.3 (the only thing that catches). See F_features.md slot 4.
2. The slipway's real launch is 39-48 flat / 0.33 s (FeatureKit / Boost module, not edited), so its speed gain to Pinwheel 2 is small.
3. The new rim sails and the north sail are plain cream slabs (no frame / `L2_SailWall_26` mesh): the dresser's sail-wall pass only
   knows FenceE / S / W / SailWall. A dress follow-up.
4. Dresser now places 1 door / 12 pods (was 2 / 13): the jetty and cannon took a claimed wall spot. Not checked which.
5. The probe's scripted jump stopped firing mid-session 2 until a real Space press; driver issue, not the course.
