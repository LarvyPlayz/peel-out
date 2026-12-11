# C · Kite Tower

**Build order:** essential (E) decks, wind screens and three ride types first. Optional (O) angled pad, overlook furnishings and three gold bananas follow. K-local (x, y, z), north = −z, west = −x. Trajectory positions below use **feet** except the explicitly marked wheel hub and catch root. Times are design estimates from the Config model.

## 1 · Nodes

| Node | x range / z range | Top / construction | Story |
|---|---|---|---|
| **T1 (handoff)** | 165–193 / 135–159 | 24, existing solid block | Big Spin's sail-unloading deck. The tower entrance is on the west side, beyond the zip-line mast approach. |
| **Sill (E)** | 161–165 / 148.4–158.6 | Wedge on base y24. Top rises from 24 at x165 to 25 at x161 | A timber threshold carries heavy cloth carts into the tower. |
| **G0 (E)** | 138.6–173.4 / 92.6–148.4, plus 138.6–161 / 148.4–158.6 | 25, 1-thick slabs joined flush | The sorting floor and wheel retry lane. Walking under the cloth baffle leads to the wheel. |
| **G1N (E)** | 138.6–173.4 / 92.6–102 | 37, slab from 35.5 | The first loft catches finished cloth and wheel riders. Use a structural leading edge at z102. |
| **G1E (E)** | 149–173.4 / 102–130 | 37, slab from 35.5 | The open inspection gallery and rail runway. The inside portion at x149–160 below W is grating. |
| **G1S (E)** | 149–173.4 / 130–148.4 | 41.25, grated slab from 40.25 | Raised sail rack over Kite Line 3. Descend the north lip to G1E at x170 to retry. |
| **W (E)** | 149–160 / 110.8–148.4 | 54.5, grated slab from 53.3 | The service gallery catches the rail's outside turn. South-end re-entry marker at (154,54.5,145). |
| **G2 (E)** | 149–173.4 / 92.6–110 | 68, slab from 66.5 | A measuring loft with a short run-out for the rail and a stripe for the first vertical pad. |
| **G3N (E)** | 165.2–173.4 / 92.6–110 | 85, solid from 68, east-facing wind screen and exposed **west** face at x165.2 | The stitching loft. The east screen turns the P1 landing into a short breath before the final pad. |
| **G3S (E)** | 159.8–173.4 / 110–124 | 85, slab from 83, joined to G3N | A spring-bed porch backed by the tower-top deck. Its underside also roofs the upper shortcut. |
| **TT (handoff, E)** | 141–159 / 103–121 | 100, solid from 85.5 | The 18 × 18 kite dispatch deck. Two coral pennants stand at (157.5,100,105.1) and (157.5,100,119), tops 109. Keep the west lip open. |

Support the G1, W and G2 slabs from the perimeter screens or their solid neighbours. Place any extra support as noncolliding timber or within an already specified wall. Each catcher has at least 8.2 studs of depth. Build the floor and net grating with continuous colliders and open-looking tops, so following the rail above W still feels exposed.

**Essential containment.** Values are full boxes, including thickness. Use fabric sails, netting or stout timber as indicated by the actual aperture. Keep collidable screen parts visible. Put `NoWallJump` on screens, guards, the wheel post and all exposed block faces in C. The wheel and rail visuals follow their existing collision rules.

| Boundary | x / z / y extents |
|---|---|
| North sail N | 138–174 / 92–92.6 / 24–94 |
| East net E | 173.4–174 / 92–149 / 24–95. Extend to 108 for z110–124. |
| South wind net S | 138–174 / 148.4–149 / 29.8–88. Lower passage under it from Sill to G0. |
| G0 west rail | 138–138.6 / 92–132.5 / 24–58. Continue at y24–27.7 over z132.5–145 to leave Kite Line 3 clear, then y24–31 over z145–159. |
| G0 south rail | 138–165 / 158.6–159 / 24–31 |
| Inner well net | 148.5–149 / 92.6–148.4 / 49–88 |
| Cloth baffle B | z131.9–132.5, bottom 29.8. Top 56 for x138.6–149 and x160–166, top 53.3 for x149–160 (seams into W). Keep the passage underneath open. |
| P1 south cheek | 154.2–165.2 / 102.8–103.2 / 68–94. N is the other cheek. G3N's east-side walking lane is clear. |
| P2 cheeks | x159–170.2 / z110.6–111 and 121.2–121.6 / y85–108. Enter the spring bed from x>170.2. |
| Upper porch south net | 159.8–174 / 124–124.5 / 85–108 |
| TT parapets | x141–159 / z103–103.45 and 120.55–121 / y100–107.8. West take-off corridor z108–117. |

## 2 · Ride data

| Ride | Exact builder data | Config and use |
|---|---|---|
| **Wheel (E)** | `SwingWheel` hub **(146,42.47,118.2)**, facing north (0,0,−1), `Radius=12`, `MaxSpeed=34`. Side +1, post axis (152,118.2), floor y25. Visual pivot y42.75 and four 3.2-wide teal cross-bars. | One-way ≥12 north, CatchRadius 3, MinSpeed 34, Boost 4 before authored cap, ReleaseUp 0, MaxAngle 540°, ExitLock .15, Recatch .4 **and** ground touch. Entry flat 20–30 becomes 34 along the wheel, preserving the approach direction. |
| **Rail (E)** | `GrindRail`, use the ordered top line below as P1…P15. Use noncolliding rail geometry and struts. | CatchRadius 2.2, feet vy≤2, interior distance >.5 from either end, tangent speed ≥6. MinSpeed 32, uphill −50×tangent.Y, FloorSpeed 24, MaxSpeed 60, Recatch .4. Neutral hop adds 24.43 up, A/D adds 10 side. Auto exit carries tangent velocity. |
| **P1 Loom Bed (E)** | `Kit.trampoline` centre **(159.2,68.7,97.7)**, Power **93**, tilt 0, height 1.4. Bed top 69.4, x154.2–164.2, z92.7–102.7. | Up speed 51.894. Walk east at 20 with the camera already east. Backing face x165.2. |
| **P2 Dispatch Bed (E)** | `Kit.trampoline` centre **(165,85.7,116.1)**, Power **88**, tilt 0, height 1.4. Bed top 86.4, x160–170, z111.1–121.1. | Up speed 49.104. Walk west at 20, camera west. TT backing face x159. |
| **Ps Crosswind Bed (O)** | `Kit.trampoline` centre **(162.5,38.4,120)**, Power **117**, height 1.4, `Kit.tiltToward(north,23)`. Up normal (0, .920505, −.390731). Bed plane y = 38.4 + 0.7/cos(23°) + tan(23°)·(z−120). | Sprint-jump south onto the bed and hold north after touch. Rebound turns southbound entry north and climbs straight to G2. Pad x157.5–167.5, 2.5 studs clear of the rail centreline at x170. |

Rail top line, use full trig precision. The east leg climbs to the south-facing outside turn, the west leg returns north:

```text
P1  (170, 38.75, 106)
P2  (170, 51,    131)
P(2+k) = (161 + 9 cos(15k°), 51 + 0.75k, 131 + 9 sin(15k°)), k=1…12
P15 (152, 72.5,  106)

East leg = 27.84, turn = 29.60 (12 chords ~2.47), west leg = 27.95.
Total 85.39 studs. Straight inclinations ~26.1° and 26.6°, turn ~17.7°.
```

## 3 · Edges and margins

Foot equations use jump vy 24.429, Rise g 61.07, fall g 91.61 capped at −80. At release with vy>0, apex gain is vy²/122.14. Flat speed is constant to 30.54, with a continuous exp(−0.30t) segment above it. Short rooted steering uses Air.Accel 122.1 and a 9.16 speed floor for new wish speed. Keep main camera centred with neutral aerial input after release. Numbers in parentheses in the velocity column are horizontal speed, signed vertical speed. Margins are to the collider face unless identified as capsule reserve.

| Edge | Approach and trajectory | Margin / input window |
|---|---|---|
| **T1 → G0** | From representative landing (181,24,147), walk via (181,24,154), (155,25,154), (155,25,133.5), (146,25,133.5). Continue north to the jump stripe at (146,25,130). No jump over Sill or under B. | 66 studs nominal. The zip underpass is crossed at x155 while grounded. |
| **G0 → Wheel** | Walk north at 20 from centred z129–130.5, then jump. From z130 root enters at (146,30.39,127.08) after .146 s, angle −36.31°, vy +15.51. Standing take-off apex feet 29.89. With sprint the catch is at .102–.128 s, angle −34.4°…−31.1°. | Initial entry plane speed 25.31 walk, 34.57 sprint at stripe, catch grants 34. At walk z130, geometric miss distance is 2.20 after .18 s, giving ~.80 radius reserve before further penetration. Keep x145–147, z129–130.5. |
| **Wheel → G1N** | Press fresh jump beside the painted exit sector at θ=68°. Exit (146,35.50,107.07) with (12.74,+31.52) north, y apex 43.64, then (146,37,95.65) after .897 s at (12.74,−34.88). Coast north onto the landing, then bank east on the loft. | **52°–80.75° = .177 s**, full Config phase window. For nominal walk catch elapsed .544–.721 s. At the early end feet y37.62 at z103.1 (0.62 above loft), late end z100.76 (1.24 in). At θ68, north face reserve 3.05 studs. Exit lock clears well before the first viable angle. |
| **G1N → Rail** | Turn east across the loft, then face south at x170. Walk-jump from z96. At .512 s feet (170,41.31,106.24) with (20,−10.24) and closest top-line (170,39.34,107.20), s=1.34. | At catch tangent 13.45, +7.45 over entry gate, 0.84 beyond endpoint exclusion. Catch at the rim of the 2.2 tube, depth grows to ~0.9 by .60 s. Walk stripe z95–98. |
| **Rail → G2** | Let it run. From nominal catch, 32→24 in ~.36 s, then 24 to end at 3.44 s. Auto leaves (152,72.48,106.04) with (21.47,+10.73) north, apex 73.42, lands (152,68,94.88) after .520 s at (21.47,−31.52). Run out and bank east along the loom stripe. | Auto needs no press. Neutral presses 2.60–3.43 s also land G2 with the N backstop (≥.83 s). Rail crosses the G2 edge z110 at feet 70.5, +2.5 above the deck. Auto has 2.28 studs to the north face and 3 to the west face. |
| **G2 → P1 → G3N** | Walk east on z97.7. Nominal bed entry (154.2,69.4,97.7) at (20,+51.89), apex 91.45. Feet pass x165.2 at y88.7, then E stops horizontal carry at x~172.5. Touch ~ (172.5,85,97.7) at 1.225 s, (0,−34.37). Turn south on this rest deck. | 3.7 studs vertical over receiving face at centre crossing; at x164.3, +2.8. z distances 5.1/12.3 to deck ends. No release input. If the edge triggers from floor y68, subtract 1.4 from the unconstrained apex. |
| **G3S → P2 → TT** | Follow the east edge south to z116.1, turn west and walk onto bed at x170. Launch (170,86.4,116.1), (20,+49.10) west. Feet at y104.0 at x159, apex 106.14, land **(146.60,100,116.1)** after 1.170 s with (20,−33.54) facing west. | Minimum plan margin 4.45 to inside south parapet, 5.60 to west edge. Feet still ≥102.6 at face if triggered at porch level. No release input. Bank toward z112 while grounded if desired. |
| **G1N → Ps (O)** | Take the striped sprint jump from **(162.5,37,100)** south at 30. Apex 41.89. Contact at (162.5,38.98,119.56) after .652 s, incoming (30,−23.09). | z take-off **98.5–102.0 = .117 s** at 30; x161.8–163.2 recommended. Bed z at contact 118.58–120.83. Move north only after the bounce so entry retains 30. |
| **Ps → G2 merge (O)** | Rebound sets normal speed 65.286. Nominal outgoing (vx,vy,vz)=(0,+67.36,−8.40), apex 76.12. Hold north to reach 9.16. At z110 feet ~76.0 just past the apex. Land (162.5,68,105.60) at 1.524 s at (9.16,−38.58). Bank west before crossing the P1 bed, then re-enter it eastbound. | Modelled landing z104.83–106.62 over the sprint stripe, ≥3.38 inside receiving lip and ≥2.13 from P1 bed edge. x2.7 from G3N face nominal, minimum 2.0 in take-off strip. Roof underside 83 has 1.5+ head clearance over the stripe with a 4.4-stud body. Auto release. |
| **W → Rail retry** | Turn toward the north arrow at (154,54.5,145), walk-jump north at 20. At .367 s feet (154,59.35,137.65), (20,+2.00), closest s~50.67, separation 1.63, signed tangent 15.72. | 0.57 catch-radius reserve. Re-catch timer expires during ordinary repositioning. ~1.45 s rail and .52 s landing after catch. |

## 4 · Catcher sweeps and retries

Model with 0.002 s steps for collisions, a 0.9 planar hull and 4.4 standing height. Landing positions round out the model. Each fixed boundary removes its normal velocity on impact. Ride time starts on catch. Neutral rows preserve the outgoing tangent. ±10 tests add the rail's side hop and then coast. Full-input steering, pad contact height, re-catches and floor registration belong in the bench matrix.

**Wheel.** θ is absolute from the wheel bottom and starts roughly −38°…−31°. One revolution of 15° samples, plus the exact auto interval. The second revolution repeats each corresponding sample. `B` removes southward travel, `face` the G1N front. All rows x146 at release and landing.

| θ samples | Landing, z in the same order |
|---|---|
| −20, −5, 10, 25 | G0 116.5, 111.7, 104.3, 95.0 |
| 40, 55, 70, 85 | G0 via face 102.9, **G1N 94.9, G1N 96.2**, G0 via face 102.9 |
| 100, 115, 130, 145 | G0 114.1, 125.8, B→131.0, B→131.0 |
| 160, 175, 190, 205 | G0 B→131.0 throughout |
| 220, 235, 250, 265 | G0 B→131.0 throughout |
| 280, 295, 310, 325, 340, 355 | G0 128.4, 125.6, 122.9, 119.9, 116.5, 111.7 |
| No press (502.5°–508.9°) | B→G0 at z~131, already beside the north-facing entry stripe |
| Barely missed catch / jump held through catch | Jump ends on G0 if outside the wheel tube. A held jump through the catch rides to auto. Either way, follow the north-facing floor arrows to the stripe. |

**Rail uphill.** NE = G1N, EA = G1E, SA = G1S. Cell coordinates are x/z. `Sides` lists the two possible exits across the rail. Early manual press before .15 s is ignored.

| t (s) | Neutral catcher | Sides (−10, +10) |
|---|---|---|
| .2 | SA 170/140.0 | SA / SA |
| .4 | SA 170/141.0 | SA / SA |
| .6 | SA 170/146.2 | SA / SA |
| .8 | SA 170/147.5 | SA / SA |
| 1.0 | SA 170/147.5 | SA / W |
| 1.2 | SA 160.9/147.5 | SA / W |
| 1.4 | W 149.9/147.5 | W / W |
| 1.6 | W 149.9/142.7 | W / W |
| 1.8 | W 149.9/130.7 | W / W |
| 2.0 | W 149.9/118.2 | W / W |
| 2.2 | NE 149.9/102.4 | W / NE |
| 2.4 | G2 lip ~152/110.0 | G2 lip / G2 lip |
| 2.6 | G2 152/104.1 | G2 / G2 |
| 2.8 | G2 152/98.5 | G2 / G2 (P1 cheek) |
| 3.0 | N → G2 152/93.5 | G2 / G2 |
| 3.2 | N → G2 152/93.5 | G2 / G2 |
| 3.4 | N → G2 152/93.5 | G2 / G2 |
| 3.44, no press | G2 152/94.9 | Auto tangent |

At 2.4 s allow W or G1E on an unfavourable capsule/side contact. For incidental downhill catches, full run from s~84.7 accelerates 32→60. At t=.2/.4/.6, neutral exits W at z134.7/139.9/145.3, both sides W. At .8, all three reach SA near z147.5. At 1.0, neutral reaches SA z135.6 and side hops reach SA z142.2 or EA z127.8. At 1.2, neutral reaches EA z103.1 and the sides reach EA z105.5 or NE z100.7. At 1.4/1.6 all three reach NE at z100.8/96.7. No press at ~1.73 carries (54,−26) north from the low end and lands ~ (170,37,102.7) on the G1 seam. Bench the same phase sweep for hot catches starting above 32.

**Pads.** Automatic on touch. Holding input, going neutral and mistiming the approach cover the available exit states. A labelled retry on a bed is the next bounce.

| Ride | Swept input or take-off | Outcome |
|---|---|---|
| P1 | Walk 20 east, neutral or east held | G3N x172.5/z97.7, bounded by E. |
| P1 | Sprint 30 early from bed edge | Reaches face before crest, drops on P1 if neutral, or crests onto G3N with east held. |
| P1 | Walk-in then hard north/south, or stationary with neutral | N / P1 cheek → P1 or G2. At centre, zero entry plus east held can land G3N x~170. |
| P2 | Walk 20 west, neutral or west held | TT x146.6/z116.1. |
| P2 | Sprint 30 early, stationary, or hard side input | Straight sprint can hit TT face early and return to bed with neutral. Holding west after impact recovers onto TT. Stationary neutral returns P2. Cheeks and TT parapets handle side exits. A side exit below TT can drop to G3S or W and see re-entry. |
| Ps | Leave G1 at z95 / 97 / 98.5 / 100 / 102 | With north held, theoretical G2 z101.43 / 103.51 / 104.83 / 105.60 / 106.62. z95 can miss the pad's front edge or meet P1; mark 98.5 as the first scored take-off. |
| Ps | Leave G1 at z103 / 104 / 105, neutral after touch | G2 lip or wall, projection z110.21 / 111.41 / 112.63; retry on G1E or Ps. Holding north gives z107.11 / 107.59 / 108.05. |
| Ps | Walk onto the bed, jump too late, brake or drift sideways | Slab faces and the G3S roof interrupt the arc. Land on G1E, Ps or W; if it crests G2 it can rejoin there. Base floor is secondary protection. |

**Find the retry facing forward.** G0 gets a north arrow at x146,z130. At any wheel miss, walk along its base lane then turn north at z133.5; maximum ~38 studs to restart plus a ~1.7 s clean wheel edge. A G1E or G1S rail miss follows a northbound dashed line along x170 to z96, steps down the z130 lip if needed, then faces south to jump. A W miss follows the net to (154,54.5,145), then faces north into the rail. The longest main recovery budget is ~7.7 s from rail bail back to G2 (1.2 air, ~2.2 to the stripe including the turn, .51 catch, 3.44 rail, .52 coast). Deep W misses retry much closer to the rail end. Straight walk and forward hold retry a pad. Tester records camera yaw at each recovery and time to the same or next checkpoint. The far low west aperture remains a deliberate escape into the existing east basin; label RecoverF on that side, and keep every authored launch/retry on the tower catchers.

## 5 · Routes, splits and gold

**Fork** is (157,37,99.5) on G1N. **Lower main** turns east onto the inspection gallery and its broad rail entry. **Upper skill** jumps south to the visible tilted bed and shoots straight up. Both first landings are in view here (G1E strip and Ps bed). The painted south lip of G2 marks their shared **merge**, with the two touchdowns at different ends of the same deck. First wheel landing and first pad landing give a deck to read the next move. The upper branch can ship after the main route.

| Edge | Main s | Skill s |
|---|---:|---:|
| T1 to G0 jump stripe | 4.30 | 3.40 |
| G0 jump, Wheel, G1N | 1.70 | 1.70 |
| G1N to Rail catch (walk, align, jump) | 2.70 | — |
| Rail to G2 (ride and auto flight) | 3.96 | — |
| G1N to Ps launch stripe (align and sprint) | — | 1.55 |
| Ps take-off through G2 merge (jump + rebound) | — | 2.18 |
| G2 position and approach P1 eastbound | 1.00 | 1.35 |
| P1 flight to stitching loft | 1.22 | 1.22 |
| G3 turn and travel to P2 (main includes look up and reset) | 2.40 | 1.65 |
| P2 to TT | 1.17 | 1.17 |
| TT settle facing west | .35 | .35 |
| **Total** | **18.80** | **14.57** |

Difference with identical pacing on shared edges ~2.6 s. The main estimate includes walking turns and short reads, especially at the stitching loft. Skilled timing assumes quicker shared approaches.

| Banana | Exact centre | How it teaches |
|---|---|---|
| **B1 (O)** | **(146,50.4,104.4)** | Late-wheel banana seen high over the south lip from the approach. θ~83° apex foot y47.86, root y50.33 at z104.0. A forward hold after the peel brings the landing to z~96.8. The mandatory line uses the middle sector. |
| **B2 (O)** | **(154,56.97,144.6)** | Quiet service overlook off the timed line. From G2 step north-to-south off z110 along x154 at walk speed, land W ~z120.9, follow the net south. The W retry stripe is adjacent. |
| **B3 (O)** | **(162.5,78.59,109.46)** | Pure upper-line reward at the nominal tilted-pad apex (root). Aim along the stripe instead of steering up the wall. |

Late-wheel banana setup is optional. θ~77°–94° with forward after the press spans .105 s to put the player back on G1N. Bench the narrower collection zone separately. Teal marks the moving bar or the rail band only. Leave gold to the three collectibles.

## 6 · What the player sees

| From / edge | View before committing |
|---|---|
| T1 → Sill | An open cloth arch at x161,z154 and a low west lantern. Keep it separate from the zip-line direction north of the arch. |
| G0 → Wheel | Teal cross-bar against the pale north loft fascia. The clear jumper stripe starts under the open sky just north of the lintel. Above it, the wheel exit sector is picked out on a fixed beam beside the orbit. |
| Wheel → G1N | The pale north loft edge and a wide landing surface beyond it. Gold above the lip points to the optional later exit. One fresh press, with the player's look and travel already aligned. |
| G1N fork → rail or Ps | The low east landing strip is framed by the rail's teal cap against the wall. The raised angled bed is visible through the open south slot at x162.5, with the G2 lip above it. The rail catch has a short runway and requires only a straight jump. |
| Rail → W / G2 | The **look-down moment** is at (161,55.5,140), 30.5 above the sorting floor, while banking around the outside net. See the two levels through the grating and W's lit retry arrows below. Looking back up, the upper loom lip is clear and the rail runs out automatically. |
| W → Rail | From the overlook, vertical teal cap and one chalk arrow north just inside the net. Jump facing north from the stripe. |
| G2 → P1 → G3N | The east bed fills the foreground against the solid loft face. The exposed loft edge is visible above and the tall east net catches the run-out. |
| G3N / G3S → P2 | Both coral pennants frame the crown before stepping west onto the final bed. The sea-blue bed and parapets frame the last lift. |
| TT → D | West-facing lane between the parapets opens to the next section. Keep the western lip empty and use the eastern pennants to mark TT from below. |

## 7 · Limits and bench

- **Macro allocation.** Tower addition x138–174, z92–159, y24–109 for colliders and trim. G0's sill is a wedge with base y24. All new solids and swept tower rides stay west of x175. The Q ramp/lane tops at y22 in its reserved volume, leaving at least 2 studs vertically. No tower parts on T1 in the Big Spin release box. TT is the only C deck at y100. The shared C/D volume under x150 contains the west net, W edge and TT backing. Reserve the actual listed boxes in D's collision pass. C leaves the hand-off lane west of x141 and z108–117 clear at and above y100.
- **Kite Line 3.** For x38–164 the rope projection is z=126+(x−38)/9, y=24+(x−38)/9. The horizontal 4-stud strip expands z by 4.03 at fixed x. At x138, its north bound is 133.08 and its floor is y28.11. The wheel baffle ends z132.5 (≥0.58 north of the strip) and the low west rail is ≤27.7 there. G0 is ≤25. G1E stops at z130, at least 3.08 north of the band. G1S spans the crossing at y41.25 with its bottom at y40.25, 0.25 above the highest bound (40 at the rope's east endpoint). Use side supports outside the band or grating attached to the screens. W starts at y53.3, the inner net starts at 49, the south screen is beyond the farthest z144.03 and the east screen starts at x173.4 beyond the padded end x168. Ground arrival uses x155, where rope floor is 30.0, and feet25/head29.4 clear it by .6. No jump under the rope.
- **Lighting.** Enclosed tower flights fit the conservative rectangle x≤174, z≤149, y≤112, so max distance from O is √(174²+349²+112²)=405.74. Entry south of the net is bounded by x≤193, z≤159, y≤34 and gives ≤409.01. TT hand-off is westbound and inward. Highest assumed body point on P2 is 106.14+4.4=110.54. TT flat jump gives 109.29 for the same body. Wheel apex ≤53.27 at any phase. Rail manual apex ≤82.28; tallest early bounce P1 is 91.45. The optional bed is roofed below 83 and its ordinary airborne return peaks below that roof. Test player bounds at 412 as well as the 112 allocation, using the body and path, including side knocks.
- **Bench pass.** Verify the 2.47 root offset, width/standing height and floor slope lip, entry pace and z marks, wheel body phase under the baffle (1.7 stud raw south rim clearance), 34 cap from walk and sprint, three playable parts of the release sector, low framerate release lock, and auto exit with held jump on touch. Film the teal bar tracking and notice the next deck in both views. If measured wheel window is <.15 s, lower G1N by .25 and resweep or grow its lip by .25 while preserving swept body clearance. Check the optional late banana with forward capped at 9.16.
- **Rail and pads bench.** Check nearest-segment switching on every 15° joint at 24 and tilted character feet offsets, re-catch vs shelf on every side bail, reverse catch rates and their direction, all normal exits plus steering extremes and short-input releases. Instrument the rail at the G2 approach and confirm the auto run-out. Pads need a touch-speed/height sweep (centre ±1, walk, sprint, from rest, held and neutral, stray touch with arms); check the west-facing TT arrival. Recheck the G1S catches and step-down retry, and both G0 underpasses with Zip 3 running. Ps needs tilted-normal verification at contact, aimed and mis-aimed, east rail clearance, headroom under G3S and a measured .10 s sprint-jump stripe. Flip all arrows toward real retries, validate about 8 s max for intended main misses, and time five clean laps per line on keys and touch. Verify D starts with z in the open west lane, screens never intrude on B or D launches, and supports/trim remain in the proven envelope. No movement changes.

```text
SIDE (look east, north at left, not to scale)
   y        z94     106        118        131       145      154
 100          <west [TT :: pennants]
  85    [G3N P1 ^]------[P2 ^ G3S]
  68    [G2 merge]-- rail out <-----\
  54                           W     \_____ outside turn / W retry
  41                                       [G1S raised catcher]
  37    [G1N *]----------------[Ps]--- rail in -- G1E
  25    [G0 ------ wheel O ---- under B ----------------] <- sill <- T1
                                                            y24 handoff

PLAN (north up, west left)
 z92.6    +----- G1N / G2 ----- rail-run-in x170 ---+
 z103     | TT x141..159 |         P1 / G3N         |
 z118     | wheel x146   | W       Ps      P2       |
 z132     |======= cloth baffle to x166 ====|rail   |
 z140     |        return x152 \__________/ x170   |
 z148.4   +------ low opening through south net ---+
 z154           x146 <-- x155 <-- sill <-- T1 x181
                                              [B handoff]
```
