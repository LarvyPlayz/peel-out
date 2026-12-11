# D · The Long Drop / Skyline

TT → Kite Line → Ridge Rail → high hop or low rooftops → wind hoops → LO. The opening line drops 25 studs above the east loop. The high route links four sustained rides and three launch hoops before touching LO. The low route uses both rooftops to carry speed through the same gap. Clean estimates are **3.61 s main / 3.50 s chain**, to a controlled stand on LO.

## 1. Nodes and supports

All positions are K-local, in studs. Define `P(s,y,w)=(150, y, 110⅓) + s·U + w·V`, where `U=(-3,0,-1)/√10` and `V=(-1,0,3)/√10`. Omit `w` on the centreline. Station `s` increases 18.435° north of west. Use this transform for the rotated parts. Their x/z boxes below are bounding boxes, rounded to 0.01. Floors are 1.5 thick unless marked solid. **E** means essential for the main line and its recovery. **O** means optional after that line ships.

| Node | E/O | Exact footprint and top y | K-local x / z bounds | Construction, support and story |
|---|---|---|---|---|
| TT · Crown | E | Shared 18×18 centred at (150,100,112) | 141…159 / 103…121 | C's tower deck. The longline was rigged here so crews can see the entire village before descending. |
| Thread Shelf | O | s 53…67.5, w ±6, y75 | 84.07…101.62 / 83.30…99.27 | Slab hung by timber struts from both zip-stop masts. Crews use the shelf to change a spool. |
| Loft 1 | E | s 96…109, w ±7, y70.75 | 44.38…61.14 / 69.22…86.62 | Slab and short roof truss anchored to the lift tower. This is the sailmakers' inspection roof. The centre 8 studs stay clear for reading the next lip at rest. |
| Lift Tower | E | x51.5…60.5, z85.5…93.5, y70.75 | same | Solid stone/timber tower from y−9, centre footing (56,−9,89.5). The village uses its wind lift to deliver cloth back to Loft 1. |
| Lift Bridge | E | s 97…102, w 5…12, y70.75 | 49.44…56.40 / 82.82…91.04 | Slab joint overlapping tower and Loft 1. Walk from the tower to the roof centreline, then face west at the painted lip mark. |
| Tower overlook | O | x51.5…55.5, z90.5…93.5, y70.75 | same | The sheltered south corner of the tower roof. A bench faces the basin and leaves the lift path clear. |
| Loft 2 | E | s 119.5…131, w ±7, y68.75→68.60, linear | 23.51…38.85 / 62.27…79.19 | Slab on a cantilever from (26,−9,59), continuing to the rail and hoop supports. Its shallow pitch sheds rain off a drying roof. |
| Lookout · LO | E | x−9…19, z47…77, y66, centre (5,66,62) | same | Flat slab, with piers at (5,−9,62) and (12,−9,70). Cream wind sail with a coral seam and capped lookout lantern marks the handoff. |
| LO catcher | E | Sail at s 164.7…165.25, w −4.55…7, y66…82. North lintel at same stations, w −7.5…−4.55, y72.25…82. South cheek s 138…164.7, w 5.5…6.1, y66…82. North cheek s 138…161.8, w −6.1…−5.5, y66…82; continue to s164.7 above y72.25. | x−8.99…21.02 / z50.96…72.49 | Frame into LO's piers. Inboard face at s164.7 is square to U. The canopy blocks sudden crosswinds. The north end is a walk-through gate for the finale. |
| Loom screen | E | x55…68, z63.4…64, y50…80 | same | Thin two-sided canvas collider on a mast at (62,−9,62). Hanging cloth above the north lane prevents a hard northward bail from crossing the basin's recessed edge. |

Use 1.5-stud shafts unless the node is a solid block. From the basin to y50, all shafts except the lift tower are non-colliding. Keep their clearances anyway. Decks, catcher panels and the lift tower collide. Rail bars, brackets, grip assemblies and hoop discs are non-colliding. Fasten rail trusses beneath the foot path and keep decorative caps and pennants outside it. Fit a short pair of 0.75-high low kerbs along Loft 1's and Loft 2's rims outside `|w|=5.75`; break them at the lift-bridge opening and at both full-width lips. The clear centreline carries both the slide and the walking fallback.

## 2. Rides and launchers

| ID | E/O | Builder data | Support and job |
|---|---|---|---|
| Z · Long Drop | E | `ZipLine` P1 P(12,113.5) → P2 P(64,88.5), i.e. (138.616,113.5,106.539) → (89.284,88.5,90.095). Zip Min/Max 34/62, slope accel 60, drop 4.5, catch R4, jump/end up 20/14, return 1.5 s. | Start gantry on TT at P(7,100,±4), overbeam y115.2…116. End shafts P(64,−9,±8), with overhead brace at y90…91. This line descends into open sky. |
| R1 · Ridge Rail | E | `GrindRail` P(70,80) → P(92,73.9), attachment at each endpoint. | East footing (75,−9,95), west cantilever back to lift tower. Carries the opening speed into the fork. Teal release stripe s84.3…90.6. |
| R2 · Ridge Span | O | `GrindRail` P(106,74.5) → P(119,73.1). | Brackets to lift tower and Loft 2 truss. Receives the high hop above the low roof. |
| R3 · Crown Batten | O | `GrindRail` P(120,71.9) → P(130,70.9). | Loft 2 truss. Carries the high line to the hoop merge. |
| RL · Eaves Rail | E | `GrindRail` P(110,69.5) → P(119,69.0). | Loft 1 and Loft 2 end brackets. Runs below the upper span and spends the first slide's speed. |
| H1/H2/H3 · Wind hoops | E | `LaunchHoop` centres P(134,71.75), P(143,72.18), P(151,72.64). LookVector = `sqrt(1−p²)·U + p·Y`, where p = .130/.120/.095. R5, boost 8, min 50, bullseye R1.5 with +6, aim 34, cooldown .4 s per hoop. | Open timber hoops, cantilevered from Loft 2 and LO. H1 merges the branches. Preserve clearance for the whole R5 crossing disc. |
| Lift · Recovery | E | Flat 10×10 `Kit.trampoline` centred at (66.5,−8.3,89.5), bed top −7.6, Power **184**. East face of tower x60.5 is one stud beyond the west pad edge. | Basin floor. Approach from east along z89.5 and hold west. Lay out an unobstructed lane from (73,−9,89.5) to the pad and mark it with the tower pennant. |

All four rails use catch R2.2 on **feet**, closest point >0.5 inside each end, vy≤2, and along-entry ≥6. Ride speeds use min entry 32, floor 24, cap 60, slope accel 50, same-rail recatch 0.4. If needed for a bailout, rail jump adds the Config jump and 10 to the held side. Shared exit lock .15 and follow 12. Zip and rails only attach while airborne. Each teal zip grip is a 3.2-stud crossbar, at root +0.28 and 0.19 behind when occupied. Teal stripes on the rail caps describe the grind path. Each hoop stays on the existing disc-crossing code with its Config boost.

Z has 52 plan run, 25 drop, length 57.697 and 25.677° pitch. At projected entry 34, minimum cap drop is `(62²−34²)/(2×60)=22.40`. Acceleration along Z is 25.998. Uncapped stop speed would be 64.47. The trolley reaches 62 at s58.59, after 1.077 s, and spends 0.097 s at cap before the stop. Flat speed there is 55.88.

## 3. Edges, timing and margins

Numbers use feet heights below unless marked root. Jump vy=24.43, rise g=61.07, fall g=91.61, terminal −80. In open air `v=v₀exp(−.30t)` above 30.54, with the floor applied on crossing and lower speeds carried as entered. Slopes use the relevant Config acceleration along the tangent. Normal rail catches project velocity onto the actual rail direction. Hoops add 8 to full entry speed, add 6 within the bullseye, and redirect toward their point 34 studs ahead. They use LegacyArc after triggering. For the hoop numbers, use workspace gravity 196.2, multipliers .77 rising and .70 falling, with g reduced by .30×196.2 in the ±10 apex band. Confirm gravity on the bench.

Catch margins are radius minus miss distance at the stated intercept. The projection itself must be >0.5 from a rail endpoint. The table uses first legal intersection, so an interior rail catch may have greater clearance on later samples. Times start on the preceding handoff and include any stated ride hold. Textured marks cue release where useful. Every auto edge runs with a held forward heading and no fresh jump.

| Edge | Exit / apex → first contact (s,y), plus flat speed | Margin and release window | Time |
|---|---|---|---:|
| TT → Z | Run ≈4.8 to P(4,100), sprint jump along U. Apex feet 104.89. First catch 0.183 s later at P(9.49,105.92) **root**, speed 30 into zip floor 34 along (30.64 flat). | Closest root distance 2.12, margin 1.88. Centred takeoff stripe s2…6, inside 18×18 deck. Jump once and let the trolley take over. | 0.43 |
| Z → R1, both lines | Auto at P(64,81.53), (flat 55.88, vy −12.86); apex at release. At +0.116, feet P(70.37,79.42), vy −23.49, flat 53.97. Project to P(70.49,79.86). Entry 58.28 along R1, flat ≈56.16. | Error .46, margin 1.74. Centred manual releases also work from ≈0.889 s to end. Advertise 0.94…1.12 s (0.18) if practising manual, with ≤1.25 sideways at intercept. Auto is the default. | 1.29 |
| **LOW** R1 → Loft 1 | Ride ≈.374, then auto from P(92,73.90), flat 57.82, vy −16.03. Falls 0.141 to P(99.98,70.75), flat 55.42, vy −28.95. | 3.98 from entry, 9.02 to lip, ±7 sides. Auto. Landing slide spends the carried speed. | 0.52 |
| Loft 1 → RL | Flat slide 0.178 to lip P(109,70.75) at 46.39; run off. Apex at lip. At +.034 feet P(110.57,70.70), flat 45.92, vy −3.12. Project to P(110.50,69.47), along 46.02. | Error 1.23, margin .97. Aim w within ±1.5. Walk/sprint runoff also catches. | 0.21 |
| RL → Loft 2 | Auto from P(119,69.0), speed 46.46, vy −2.58; apex at release. At +.055 feet touch P(121.53,68.72), flat 45.70, vy −7.62. | 2.03 beyond near lip, 9.47 to far lip, ±7 sides. Auto. | 0.24 |
| Loft 2 → H1 (merge) | Slide 0.188 to P(131,68.60), flat 46.08, vy −.60. At +.068 feet P(134.12,68.34), flat 45.14, vy −6.87. | Root crossing error .94, radius margin 4.06, bullseye margin .56. At walk 20, error 1.95; at sprint 30, error 1.24. Straight runoff, no jump. | 0.26 |
| **HIGH** R1 → R2 | At +.29 on R1 fresh neutral hop from P(87.15,75.24), flat 57.82, vy +8.40. Apex P(94.95,75.82) after .138. Catch +.352 at feet P(106.47,73.71), flat 52.02, vy −19.65; projection P(106.55,74.44), along 53.83. | Error .73, margin 1.47. Intended window .24… .35 s (0.11), corresponding to s84.26…90.62. At ±1.25 off-axis the centred-time error rises to 1.45. Release the side input before hopping. | 0.64 |
| R2 → R3 | Auto from P(119,73.10), flat 54.74, vy −5.90. Apex at release. At +.030 feet P(120.64,72.88), flat 54.25, vy −8.64. Project to P(120.53,71.85), along 54.85. | Error 1.04, margin 1.16. Auto. At nominal height even the projected legal entry is only 0.53 from P1. | 0.26 |
| R3 → H1 | Auto from P(130,70.90), flat 55.42, vy −5.54. Apex at release. At +.071 feet P(133.87,70.28), flat 54.26, vy −12.01. | Disc error 1.01, radius margin 3.99, bullseye margin .49. Auto. | 0.24 |
| H1 → H2 | Main: launch flat 58.91, vy +9.39, apex feet 68.82, then P(143.12,68.71) at 56.21. High: 69.22, +6.99, apex 70.55, then P(142.92,70.42) at 66.51. | Disc errors 1.01/.71; radius margins 3.99/4.29. Auto. | .16/.13 |
| H2 → H3 | Main: launch flat 69.59, vy +10.52, apex 69.28, then P(151.08,69.28) at 67.20. High: 80.27, +8.00, apex 70.76, then P(150.94,70.75) at 77.86. | Disc errors .89/.59; radius margins 4.11/4.41. Auto. | .12/.10 |
| H3 → sail → LO | Main: launch flat 80.60, vy +9.83, apex feet 69.81. Sail at s164.7: feet 69.63, flat 76.52, vy −5.24. High: 91.59, +7.15, apex 71.03. Sail: feet 70.80, flat 87.46, vy −5.98. Both settle at y66 near (−6,66,58.3). | Wall removes the U component. Face and cheeks catch the launch above LO; The inner face sits 2.75 studs inside LO's west edge at the centreline. Near-zero flat after the head-on stop. Auto. | .39/.40 |
| Optional Z → Shelf | Fresh jump at .60 from P(34.60,95.66), flat 44.70, vy −1.49. Apex at release. Lands +.656 at P(61.22,75) with 36.71. | Centreline landing window ≈.41… .75 s. Use .49… .70 s (0.21) for floor edge room. No steering required. | 1.26 |
| Shelf → R1 → Loft 1 | Read the stripe from the deck and sprint-jump at s61. Feet apex 79.89. Catch P(72.04,79.85) after .368 at flat 30, along 32; R1 auto ends at 38.31 flat and lands on Loft 1 at P(98.39,70.75). | Catch error .41, margin 1.79. Jump stripe s59…64. At the lower re-entry speed, stay on the rail to Loft 1. | 1.12 + turn/run-up |
| Lift → Lift Tower → Loft 1 | Bed feet −7.6, vy +102.67. Apex feet 78.71 at 1.681. Clears tower roof on ascent at 1.171; descends through roof height at 2.098. The approach wall spends any run-in speed; from rest air steering ≤9.16, so head west for up to 8.49 across the 9-wide roof while above it. | Apex clearance 7.96. Hold west centred on z89.5, turn across the bridge when grounded. Walk into Loft 1 facing the eaves rail. | 2.10 from pad, plus bridge |

First footfall on LO is the end of the estimate. If a run needs to start from the centre marker facing northwest, allow roughly another 0.6 s of walking. Loft 1 can be used for a full stop and a read. The unhurried line still catches each hoop, with the last walk-speed launch modelled at ≈59 flat.

## 4. Catcher sweep and re-entry

Central releases unless noted. Coordinates in this table are K-local **(x,z)**. Lower contacts assume the expanded basin, W, pier, apron, F and K1 from A/B. The lower surface named beside a successful transfer is the result if that catch is disabled in the calculation. The goal is to have a landing even when one handoff fails.

| Zip release time after grab (s) | First contact | If rail is missed |
|---:|---|---|
| 0… .149 | Exit lock; rides to auto | Use auto row |
| .15 earliest | Water (78.0,86.3) | Lift pad |
| .20 | Water (76.5,85.8) | Lift pad |
| .40 | Water (68.9,83.3) | Lift pad |
| .42 | Shelf (99.0,93.3) | Without shelf: basin, then lift pad |
| .60 | Shelf (91.9,91.0) | Without shelf: basin, then lift pad |
| .74 | Shelf (86.5,89.2) | Without shelf: W/lower basin, then lift pad |
| .80 | W's east face at x50 → water (50.0,76.1) | Walk around the southeast corner toward lift pennant |
| .88 | W face → water (50.0,74.3) | Walk around W toward lift |
| .90 | R1 (83.6,88.2) | W face → water (50.0,73.8) |
| 1.00 | R1 (83.1,88.0) | W at (48.9,76.6) |
| 1.10 | R1 (83.0,88.0) | W at (43.7,74.9) |
| 1.174 auto | R1 (83.2,88.1) | W at (42.9,74.6) |
| TT missed trolley | Walk/run-off feet touch basin near x90…107, z90…96 | Face the lift marker after landing |

Rail press samples step .05 s across the short holds. Each cell gives the first qualifying ride or floor; `→` continues with the next catch. “Tap” retains the ±10 release impulse and holds neutral in the air. “Hold” adds A/D for .30 s after release. The loom screen also catches a prolonged north bail, as described below.

| Ride exit | Neutral jump | Side tap or hold | If the onward catch is missed |
|---|---|---|---|
| R1 .15 | Loft 1 (47.8,76.3) | Tap: Loft 1. Hold: basin north/south near (34,21)/(4,112). | Loft 1 or basin → lift |
| R1 .20 | R2, near tolerance edge | Tap: basin (5,48)/(−3,73). Hold: basin (32,20)/(1,111). | Neutral free flight → basin near (1,61) |
| R1 .25 / .29 / .30 | R2 | Tap/hold miss → basin between x−9…30, z19…111 | Centre misses land near x−4…−2, z59…60 |
| R1 .35 to end | R2 if pressed, Loft 1 if auto | At .35 tap/hold → basin x−11…25, z18…109. | Auto Loft 1 (55.1,78.7) |
| R2 .15 / .20 | H2 → H3 → LO | Tap: LO directly. Hold: basin near x0…3, z7…9 or x−32…−29, z102…104. | With hoops unavailable, centre jump still lands LO near x3…5, z61…62 |
| R2 .230 auto | R3 | No steer at auto departure | H1 may catch. With downstream rides disabled the centreline clips G's east face → basin x−22, z53. |
| R3 .15 and just before end | H1 → H2 → H3 → LO | Both tap/hold reach LO in the tested cases. | Direct centre jump or runoff lands LO, the latter near (12.9,64.6). |
| R3 .172 auto | H1 → H2 → H3 → LO | Automatic runoff | LO by direct descent if H1 is unavailable; wide side misses fall to basin or LO in the tested sweep. |
| RL .15 and just before end | H1 → H2 → H3 → LO | Tap: LO. Hold: basin near (11,13)/(−20,105). | Centre direct landing on LO (9.1,63.4) |
| RL .184 auto | Loft 2 (34.7,71.9) | Automatic runoff | Loft 2, then walk/slide to H1; a wide side fall goes to W, F or basin. |

H1/H2/H3 have one automatic exit apiece, with no release timer. To check what happens after each, step each facing through 24 headings at 15° intervals, and sample both a .30 s hold and a held direction to landing. On aligned approaches and with no subsequent hoop, H1 drops directly to LO (x−0.6 to 4.2 near z60…62); H2 projects to west water (x−74…−63 near z36…39) with the sail removed, and H3 to deck A (x−64…−56 near z39…42). Keep the sail and cheeks installed: centred runs stop on LO in all H1/H2/H3 cases. Wide low entries in the sweep sometimes fall to west water near (−25,94). From there recover at G/Perch or follow the basin back to the lift. The north cheek return and lintel matter: raising the opening to y76.25 allowed hard north turns to clear the basin in the calculation.

The point-centre stress sweep used 1 ms steps, zip releases at .025 s plus auto, rail releases at .01 s plus auto, side-hop velocity 0/±10 where available, zip offsets 0/±1.5, and hoop offsets 0/±2. Each uses the 24 headings and two hold durations above. **13,152 trajectories reached an authored surface, a catch or basin inside the map** in that model, with no free fall past the basin. A prolonged northward R1 bailout would otherwise cross z20 at x76.2 with feet y−3.6. The loom screen intercepts near (60.9,72.4,64), removing its north velocity. Observed fall envelopes by family (union with successful contacts) were Z x34…160/z29…156, R1 x−13…97/z12…132, R2 x−38…69/z1.5…133, R3 x−9…−4/z52…64, RL x−29…71/z9…127 and hoops x−26…13/z48…95. The stress model records the first ride catch and checks subsequent exits separately.

Recovery signs face the landing, with the tower's tall cream/teal pennant visible from W, the apron, F and the early zip water fan. The basin arrow east of W leads around its southeast corner to the west-facing lift stripe. West water uses the existing RecoverG/RecoverS or RecoverW first when the nearest deck blocks sight of the lift. F/apron falls can walk along the lower roof edge toward the lift marker. The lift brings these bails back to Loft 1 without repeating C.

## 5. Routes, speed and bananas

- **Main / low:** TT → Z auto → R1 auto → Loft 1 → RL → Loft 2 → H1/H2/H3 → LO. One opening jump, centred forward afterward. Hold slide on the two landings for the fast main; run or walk off the marked lips to learn it. The low roofs and the high rail cap both remain visible on approach to the fork. **3.61 s** on the slide line.
- **Best / high:** TT → Z auto → R1 fresh neutral jump → R2 auto → R3 auto → H1/H2/H3 → LO. The fork is the R1 stripe at s84.3…90.6, and H1 at s134 is the merge. High skips both landings and keeps more speed into all three hoops. **3.50 s**; all four sustained rides link in the air.
- **Early-release banana:** P(60.5,78.8) = (92.61,78.8,91.20), on the visible Thread Shelf approach. At release .60, the root crosses s60.5 around y78.7 and lands on the shelf. Auto passes more than 6 studs above the banana.
- **Quiet-overlook banana:** (53,73.8,92.5), in the sheltered south corner of the Lift Tower. Step out from Loft 1 over the bridge or turn south after the recovery. It is well outside the race centreline.
- **Skill banana:** P(94.95,80.4) = (59.92,80.4,80.31), 2.11 above the nominal high-hop root apex. The low runoff is >5 studs from it in 3D at that station. Check the live 4-stud client sweep for all three. Keep collectible gold off props and arrows.

| Station / event | Main flat | Best flat |
|---|---:|---:|
| TT run-in / Z catch | 30 / 30.6 | 30 / 30.6 |
| 58.6, Z reaches cap | 55.9 | 55.9 |
| 70.4, R1 approach → carried flat | 54.0 → 56.2 | 54.0 → 56.2 |
| 87.2 high hop / 92.0 low runoff | 57.8 | 57.8 |
| 100.0 Loft 1 / 106.5 R2 | 55.4 | 52.0 → 53.5 |
| 110.6 RL / 120.6 R3 | 45.9 → 45.9 | 54.3 → 54.6 |
| 121.5 Loft 2 / 130 R3 end | 45.7 | 55.4 |
| 134, H1 crossing → launch | 45.1 → 58.9 | 54.3 → 69.2 |
| 143, H2 crossing → launch | 56.2 → 69.6 | 66.5 → 80.3 |
| 151, H3 crossing → launch | 67.2 → 80.6 | 77.9 → **91.6** |
| 164.7, sail approach → stop | 76.5 → ~0 | 87.5 → ~0 |

## 6. Sight lines and plan

| From | Seen before committing |
|---|---|
| TT | Start crossbar framed by sky between the two posts. The rope points toward the twin stop masts. The spool shelf and its banana sit beneath the approach; the lookout sail is visible past them. |
| Z and Shelf | Z points directly at R1's teal cap beyond the shelf. From the shelf, the cap sits just above the departure stripe against clear sky. |
| R1 | Both fork targets are in the forward view: pale Loft 1 down and near, teal R2 slightly higher just beyond it. A small coral streamer beyond the fork marks the destination roof, clear of the collision line. |
| Loft 1 / Lift | From Loft 1, the RL cap starts just below the lip, with Loft 2 behind it. Recovery arrives facing the bridge and the painted lip mark. From the overlook the tower flag identifies the return. |
| R2 / R3 | R3 cap starts immediately below the R2 end. From its last half the first hoop's open centre aligns with the cream loom frame. |
| RL / Loft 2 | Loft 2 underside stays clear of the rail's end. A straight painted stripe on the roof leads through H1, with H2 and the silhouette of the lookout behind it. |
| H1 / H2 / H3 | Each opening frames the next with sky inside. The last frames the coral seam on the stopping sail. |
| LO | The capped lantern marks the handoff. From the centre line, walk NW through the open north gate. From (5,66,62) along (−1,0,−1), the line crosses the north cheek's opening near s163.8 and the sail at w≈−5.9. The lintel gives 6.25 studs above LO for walking. Coordinate the finale's first jump with the marked gate exit near (−7,66,50). |

```text
                       N (−z)
                         ↑
         E starts ↖   [ LO ] | sail
                        ↖ H3 ← H2 ← H1 (merge)
                                     ↖ R3 ← R2 ← · high hop ·
                                      [Loft 2] ← RL ← [Loft 1]
                                                       ↑     ↖ R1 ← Z stop
                                  recovery pad → tower ┘        [Shelf] ←╲
                  W / apron / F / lower basin below                        ╲ Z ← TT
                         west ←                                   → east
```

## 7. Clearances, world limit and bench

- The only TT overlap with C is the last shared launch bay. TT is the specified shared x141…159 deck. Both start posts are inside it at (144.62,104.32) and (142.09,111.91) in plan. Reserve x138…147, z101…114, y100…116 for the shared takeoff and gantry. Z starts at x138.62 and passes x138 within its first 0.65 plan stud; the projected player is clear of the tower fascia by then. Fix the rope to the shared tower side. The LO deck and its NW opening are the D/E handoff. Everything west of that opening belongs to E.
- Upper playable and blocking geometry sits at y≥50, inside x−10…150 and z20…165 except shared TT. Shaft and recovery contact below y50 are the structural and catch-floor connections. No D shaft enters the Pinwheel 1 column x34…46, z78…110 below y54. The lift tower starts at x51.5 (5.5 clear), and the Loft 2 footing is north-west at (26,59). Loft 2 crosses the column's plan at heights ≥67.1 including underside. The first wheel's route is centred at x40. The tower's west face is 11.5 studs to the east. The tower is south of W and its pier's flight corridor above z67…73: its north face is 12.5 beyond z73 and begins 1.5 east of W's x50 face. The recovery bed starts at x61.5, z84.5, at least 11.5 from W or its pier band respectively. Confirm deliberate wide lower-wheel releases as well as centred ones.
- The zip-stop north footing (91.81,82.51) is 4.51 studs south of the z78 edge at the Glide perch. The loom screen ends at x68, eight studs before the perch's x76 boundary. All elevated spans over that keep-out have undersides ≥67, nine above its y58 top. The glide's x84…198 projection is around z70, within MaxYaw ±10°; at x92 its facing cone gives z≈68.6…71.4. The north zip footing is at z82.5 there. The south zip footing, at (86.75,97.68), is farther away. The loom shaft at (62,62) is five studs north of the pier band and well short of x84.
- The deepest new shaft south of TT is at z97.7. The lower Zip 3 corridor begins around z126 before its 4-stud sideways allowance. The F→ramp→pad lane is z115…129, the launch column is centred at (−1,122), and the nearest LO member ends by z77. The lower rail-hop at z158…170, G-to-S return at x≤−37, Zip 2 at x−30 and the chimney at x≈−58 have no D supports near their envelopes. The upper TT frame is on the C deck, clear of T1, Big Spin, Q and the westbound lower return. Check A/B in its expanded version, including the shortened FenceE at z138+, before locking supports.
- Within the D box the conservative radius at max y116 is `sqrt(150²+365²+116²)=411.32`; the TT interface corner allowance at x160,z122,y111 is 376.31. Checked fall endpoints occupy x−38…160 and z1.5…156. For the uninterrupted flight bound, add total horizontal path length to the release point's horizontal radius about O and combine with the highest y reached. The free-flight zip sweep gives 407.8 worst at .15 s, with 59.1 horizontal travel to basin height; reserve 1.5 studs sideways and 2.2% release speed error, yielding <411.0. Rail-side releases are <384 by this bound with the side impulse included. At 95 flat, even a free H3 flight from the +2-stud offset at its recorded launch pitch is <389 by the same check. The model assumes stopping on basin/deck at first contact and a closed, continuous inherited basin rim. The loom screen and the complete LO catcher are required for the landing sweeps.
- **Bench priorities:** (1) Record real TT catch and auto Z→R1 at 30/60 Hz and with ±1.25 drift. Confirm projected speed, correction lag, the 62 cap hold and the manual release band. (2) Sweep the R1 high hop in .01 s increments with keyboard, gamepad and touch; keep ≥.10 s of fresh-release window. Check R2→R3 samples and same-rail recatch separately. (3) Confirm workspace gravity, root/feet and body offsets, the per-hoop launch speed, and side offsets 0/±2 through the sail, cheeks and NW gate. Check the 95 horizontal cap and that the front lip never clips the walk approach. (4) Bench Power 184 from rest and walk/sprint into the tower-facing pad, the bridge step-off, and player view of return pennants from actual water landings. (5) Repeat the side-bail sweep with real body casts and live east-basin collision and test the new shafts against every lower route. (6) On touch, complete the main ten times with only the opening jump, forward direction and optional slide. Verify the two wide roofs are readable on a phone and room remains to stop on Loft 1. (7) Check all banana pickup sweeps and the LO→E departure with the actual finale build.
