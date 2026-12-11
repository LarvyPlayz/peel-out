# F - Feature Library placements in Kite Run (Batch 4, 2026-12-11)

Builder `src/tools/maps/kiterun/SectionF.luau` (loaded by `KiteRun.luau` with `ctx.FK` = FeatureKit; per-slot switch `BUILD[n]`).
Sweep scripts (Python replica of Movement's v6 air and `FeatureMath.cannon`): `sections/cannon.py`, `sections/boost.py`.
Probe driver: `src/tools/KiteRunB4Probe.luau` (not synced). Play sessions used: 2 of 2. Place version **178**.
All coordinates K-local (x east, z south, y up; heights = deck tops). Root = feet + 2.47, head = feet + 5.94.

| Slot | Verdict | Key number |
|---|---|---|
| 1 Gangplanks B -> C | **BUILD** (fixed once) | three +3 / +3.5 / +0.5 / +3 steps, every hop reached in Play; falls stay in the basin after the rim sails |
| 2 Pier walkway K1 -> Q | **BUILD** | walker crosses 21.5 in 1.1 s, last plank drops at 1.72 s (0.6 s margin); stop = basin 13 from RecoverQ |
| 3 Slipway on Q | **BUILD** | hop lands z 67..75 (20+ before the DuckBeam); B4 1.5 / 1.7; Pinwheel 2 caught |
| 4 Parcel Cannon loft -> S | **BUILD** (re-aimed once) | B10 1.6 (no input) / 2.0 (W, camera behind) / 3.5 (W due west); lands S at 73 flat, 11 of room |
| 5 Geyser / mushroom up the tower | **DROP** | geyser rise 31.5 vs +31 needed (0.5 margin) and every column spot on G1N is under G2 or behind C_WellNet (to y 88) |

## 1. Timed gangplanks round the chimney's west wall (EASY, section A)
- `Why`: "the workshop's loading gangplanks, slid in and out by the mill; EASY route B -> C for players who cannot wall-kick".
- Geometry decides the side: B (x -66..-50) is boxed in by M's west face (x -46, a 4-wide slot), the chimney (inner faces x -63.5 /
  -52.5) and C's north face. Planks inside the chimney would cross every kick line; the east wall's outer face opens on an enclosed
  pocket (M's south face, C's north face). The only free side is the 7-wide basin strip west of B / the west wall (x -73..-66).
- FeatureKit calls (`FK.timed(cf, size, geo, offset)`, cf at the OUT position, LookVector = out of its wall):
  | Plank | Out of | Box (x / z) | Top | Offset |
  |---|---|---|---|---|
  | F_1_Gangplank1 | west wall's north end face (z 146), look -z | -69..-64.5 / 141..146 (1.5 over B) | 17 | 0 |
  | F_1_Gangplank2 | west wall's outer face (x -69), look -x | -73..-69 / 148..157 | 20.5 | -0.7 |
  | F_1_Gangplank3 | C's west face (x -66), look -x | -73..-66 / 162.5..172.5 | 21 | -1.4 |
  Then C (24) by a +3 step east. Each plank retracts fully into its wall (P1 / P2 into the west wall, P3 into C).
- Maths: jump reach at height gain dh, t = 0.4 + sqrt(2 (4.886 - dh) / 91.61): dh 3 -> 12.1 walk / 18.1 sprint; dh 3.5 -> 11.5 / 17.2;
  dh 0.5 -> 14.2 / 21.3. Hops: B -> P1 3 edge-to-edge (+3); P1 west end -> P2 8.7 centre (+3.5, path crosses x -69 at z 143.6, 2.4
  north of the wall corner); P2 -> P3 5.5 (+0.5, x -71 clears the wall's x >= -69 by 1); P3 -> C adjacent (+3).
- Timing (Period 4, out 0..2.2, tell from 1.6): each plank lags the one below by 0.7 s, so boarding P1 at phase t <= 1.4 finds P2
  out at t + 0.7 (phase t) and P3 at t + 1.4 (phase t). Arriving on the tell means waiting for P1's next extend: at most 2.4 s.
- What a miss does: P1 pulling in drops you on B (Play). Off P2 / P3: the basin strip; way back = walk ~60 under B to RecoverB
  (-43, 100). The rim sails (below) stop any fall at the map edge.
- Fix (probe 1): two falls left the map (west over the 6-high rim at x -75 from a wide P2, and south over the rim at z 185 after
  P3). Added windbreak sails `F_1_WestSail` (x -75..-73.5, z 138..185, y -9..32) and `F_1_SouthSail` (x -75..-40, z 183.5..185,
  y -9..25); P2 shortened 5.5 -> 4 (0.5 from the sail), P3 lengthened 5.5 -> 7 so a straight south hop from P2 lands on it.
- Bananas: the route rejoins on C; B2 is on Peel Rail 1 after C. Both branches collect B1-B10.
- Not blocked: kick lane (P1 ends 1 west of the chimney's inner face line), Kite Line 1 landings (x -58), RecoverB.

## 2. Collapsing pier walkway K1 -> Q (EASY, section B)
- `Why`: "the old pier walkway nobody mended; EASY route K1 -> Q for players who dropped early off the Glide Kite (keep running)".
- `FK.bridge(L(140, 19.5, 77), L(160, 15.5, 85), 8, 5, geo, "F2_PierWalk")`: 8 crumble planks 2.69 long, 5 wide, tops 20 -> 16,
  slope 10.5 deg, models `F_2_PierWalk` (ChainId F2_PierWalk).
- South of the jump line on purpose: RecoverQ's pad covers x 149..159 / z 65..75; the walkway's nearest edge there is z 77.8 (2.8
  clear, the bounce column stays free). Glide Kite line (z 70, root >= 22.5 over x 140..160) and the K1 -> Q jump lane (z ~70) are
  5+ away. A north version would have run into the slipway (slot 3) at Q's north end.
- Walker maths: plank i drops at 0.6 + 0.16 (i - 1) s after the first step; at 20 studs/s the walker is off plank i at i x 0.134 s.
  Last plank drops at 1.72 s, the walker is across at 1.08 s (0.64 s margin); the drop front runs at 16.8 studs/s after 0.6 s, so
  any walker at 20 stays ahead. Play: across in 1.1 s, ends on Q (161.6, 86.8).
- Miss: stopped on plank 2 -> basin (145.4, 80.3), RecoverQ 13 away flat (Play). Bananas: unchanged (Q -> ramp -> B4).

## 3. Peel Boost slipway on Q (FAST, section B)
- `Why`: "a waxed slipway the dockhands slide kite crates down; FAST route: speed before the duck beam and Pinwheel 2".
- `FK.boost(CFrame.lookAt(L(175, 16, 54), L(175, 16, 55)), Vector3.new(6, 1, 4), geo)`: strip x 172..178, z 52..56, aimed south
  down SlideRamp 2's west (duck) half.
- Sweep on paper (boost.py: 62 / 16, 1-stud lift, v6 air, A/D input): lands on Q at z 83.6..87.5 (strip end 54..56, speed 62..66),
  2.5+ before the ramp lip and 8+ before the beam; held A/D drifts at most 13.7 (still on Q / the ramp's east half). The launch
  direction is the strip's own LookVector, so entry heading +-15 deg does not matter.
- Play (3 drives): the real launch left at 39-48 flat and the hop lasted 0.33 s, landing z 67..75 (shorter and safer than paper).
  Slide held: Q -> ramp -> under the beam -> kerb -> lip (flat 20..31) -> B4 at 1.51 / 1.74 -> Pinwheel 2 caught (root (180.0,
  11.9, 117.4)). No slide: lands z 67, runs to the beam's north face (174.9, 94.0) and stops there (walk east: existing design).
- Glide Kite arrivals land at z ~70 (x 175-198): 14 from the strip. Slot 2 walkers arrive at Q (160, 85): not on the strip's line.
- Finding: the speed gain is small in practice (lip 31 flat vs ~20-28 walking); the strip's launch loses speed at take-off and
  the landing slide decays on Q's flat before the ramp. Moving the strip nearer the ramp would put it in the kite landing zone,
  so it stays. Not re-tuned (test budget).

## 4. Parcel Cannon on the Bell Loft (FINALE, section E)
- `Why`: "the harbour's parcel mortar lobbing the day's last sack home; FINALE: a second way home beside the Bell Line".
- `FK.cannon(base, L(-52.5, 32.47, 10.59), geo, 0)` with base = mouth - aim x 2.5 so the mouth (root hold point) is (-1.5, 52,
  23.5). Apex 0 = a flat throw (FeatureMath.cannon: vy 0, flat 88.7, 0.65 s). New loading jetty `F_4_Jetty` (x 4..15, z 8..30,
  top 46) + `F_4_JettyWest` (x -3..4, z 22..30): the 10.5-long cannon cannot sit on the loft itself without its breech zone in
  the Homecoming Rail's runout (x -9..-5) or its body in the Bell Line take-off lane (x -15..-5, z 4..14).
- Constraints and the numbers (no input / W held due west):
  | Check | Value | Need |
  |---|---|---|
  | Bell Line trolley rest hang point (-15, 55.47, 12) | 9.3 / 9.7 | >= 6 (catch radius 4) |
  | Bell Line rope (segment) | **3.6** / 5.0 | brief: >= 6 - NOT MET, see below |
  | B10 (-49.5, 36.6, 12) | 1.6 / 3.7 (Play: 2.0 W camera-behind, 3.5 W due west) | <= 4 (HUD COLLECT_R) |
  | Finish box crossing (x -51..-47) | y 33.5..36.3, z 11.0..11.9 / 15.3..15.6 | inside y 30..46, z 1..21 |
  | Bell Line mast gantry (x -15..-12, z 6.25..17.75, y 46..64) | 1.9 / 2.4 outside the box | > 1 |
  | Bell Line stop posts (x -48.5, z 8.5 / 15.5) | 2.8 / 0.06 | > 1.7 (W path brushes the south post prop: visual only) |
  | Head under the arch banner / stop crossbar (42) | root <= 36.3 -> head <= 39.8 | < 42 |
  | Landing | S (-53.3, 10.4) at 72.6 flat, vy -61 | on S; room 11.2 to the west parapet + E_FinishSail |
- **Rope deviation:** the Bell Line's rope runs from the loft to 2 studs short of the Finish box at almost the same heights as any
  arc that must pass B10 (rope end 41 vs B10 36.6: every point within 4 of B10 is within 9 of the rope end). No straight-plan arc
  from the loft can be both within 4 of B10 and 6 from the rope (sweep over mouth z 22..24, apex 0..3, landing x -51..-62). The
  reason given for the 6 is "a flyer must never catch the zip": a Kite Line catch needs the root within 4 of the TROLLEY's hang
  point, and the trolley waits at the top, 9.3 from the arc. The rope itself has no catch. Built with the rope at 3.6.
- Play: plain (W, camera behind): loaded 0.23 s, B10 1.97, crosses x -49 at y 33.8 z 11.1, lands S (-52.4, 10.5) at 73 flat, rests
  on the Start disc (-57.7, 9.1). W due west: B10 3.52, lands S (-54.2, 15.0). Steer north (D held): stopped by `F_4_NorthSail`,
  lands on the north parapet top (-37.8, 1.3), walk south onto N / G.
- Fixes (probe 1): (a) W held bent the path 3.5 south and B10 was missed at 4.44: re-aimed (mouth z 22.5 -> 23.5, target z 12.41 ->
  10.59) so both cases pass. (b) A north steer landed on top of S's north parapet at the map edge: `F_4_NorthSail` now runs the
  whole parapet (x -64.5..-22) behind it (z -0.75..0, y 36..50; the Leaderboard stays in front).
- Misses (sweep): S held (brake) lands on G (-28, 16.7); south steer lands at S/A's gap (-51, 35.5) by RecoverS; a short throw lands
  on N (directly below S's east edge). B9 is on the Homecoming Rail before the loft, so both ways home carry B1-B9; B10 is in the
  Finish box on both lines.

## 5. Geyser / mushroom up the Kite Tower (optional) - DROP
- G1N (37) -> G2 (68) is +31. Geyser Up 62 rises 62^2 / (2 x 61.07) = 31.5: 0.5 of margin before steering onto a deck.
- G2 (x 149..173.4, z 92.6..110) lies directly over G1N's east part, so a column there launches into G2's underside; G1N's west part
  (x 138.6..149) is walled off from G2 by `C_WellNet` up to y 88.
- Mushroom: a rebound to +31 needs a landing vy >= 62.5 = a 21-stud fall onto it; nothing on the route drops 21 onto G1N.
- So B6 stays where it is (rail east leg).
