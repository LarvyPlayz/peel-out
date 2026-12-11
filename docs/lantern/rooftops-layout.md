# Lantern Rooftops

Peelhaven's upper town. Chimney Row faces north, Ridge Rails turns east, Lantern Tower gains height, and Festival Finale brings the player south toward the lobby. All coordinates are R-local `(x,y,z)` with `R=(6000,200,5860)`. Heights in the node table are deck tops. Trajectories use a 2.47-stud root offset, with positions marked as root or foot where it matters.

## Nodes

| Section / node | x range | z range | Top y | Construction and purpose |
|---|---:|---:|---:|---|
| Street | −210…210 | −295…−5 | 0 | Shell floor beneath the course. Start centre is y32.3, putting the reset line at y−37.7. |
| A · Start terrace | −182…−145 | −50…−15 | 32 | Stucco roof, north-facing disc at (−164,32,−25), sprint lane and offset strip. |
| Gap apron | −180…−145 | −66…−48 | 24 | Catch floor with a spring back to the wash roof. |
| Wash roof | −181…−145 | −95…−64 | 32 | 14-stud gap to reach it. Washing beam at z−81 has 3.85 clearance and a flat lane beyond. |
| Feature balconies | −194…−181 / −145…−135 | −95…−78 / −93…−78 | 28 | Catch the crumble and timed shutter on the west, the seesaw on the east. Jump back up 4. |
| Kick chimney | −178…−148 | −110…−94 | 32 | Two 24-high kick blocks along z−110…−95, inner faces x−169 and −158. |
| Zip perch and run-up | −177…−148 | −128…−110 | 47 | First trolley above the north lip. |
| Zip apron | −177…−148 | −141…−127 | 30 | Lower catcher and spring back to the perch. |
| Awning roof | −178…−127 | −190…−140 | 33 | Broad first zip exit. Awning pad near east edge. |
| Ridge handoff | −127…−96 | −185…−152 | 44 | Awning landing, CP1 and sight line down both rails. |
| B · Gutter walk | −96…−26 | −185…−153 | 42 | Walkway beneath both rails, conveyor on the south strip. Post take-off from the east edge. |
| Lamplighter Court | −30…24 | −172…−127 | 35 | Ribbon Post fan catcher and grapple staging roof. |
| Courtyard aprons | 24…40 | −201…−127 | 27 | Adjacent slabs. Lily at the north end of B's slab. The spring leads east out of the slot. |
| South walk-around | 23…41 | −138…−128 | 35→37 | Ten-wide walk-around at just over 6° to Tower Court. |
| Tower Court | 40…70 | −195…−127 | 37 | Shared ring destinations, CP2 and first wheel approach. |
| C · Wheel court | 70…102 | −211…−127 | 37 | Floor beneath both wheel galleries and their miss paths. |
| First gallery | 72.5…101 | −195…−177 | 47 | East wheel catcher and runway looking into the second wheel. |
| Updraft balcony | 72…83 | −177…−157 | 47 | Lower lift exit with a clear walk north to first gallery. |
| Second gallery and kick threshold | 74…105 / 105…111 | −151.5…−129 / −149…−136 | 57 | South wheel and geyser land here. Walls at z−148 and −137 lead east through an 11-wide chute. |
| Kick catcher | 102…111 | −136…−127 | 52 | Lower side of the kick chute. Drop into the wheel court to retry. |
| Spring loft | 111…120 | −152…−132 | 72 | Solid ledge past the chimney. Collect on the north side, then use the spring eastbound. |
| Dispatch roof | 120…146 | −153…−124 | 85 | Tower crown and CP3, facing Peelhaven. |
| D · Kite balcony | 111…148 | −124…−47 | 73 | Continuous glide catcher, sail on south edge and west cheek. Zip to the east or cannon from the south end. |
| Festival roof | 148…202 | −101…−56 | 43 | Zip and cannon merge. East screen catches overrun. Jump south at x187 for hoops. |
| Finish plaza | 164…208 | −56…−8 | 31 | Hoop catcher, slide lane and side screens. South backstop faces the hoop run. |
| Finish trigger | 165…207 | −18…−10 | box y31…41 | Transparent `Finish`, CanTouch, contains the last required banana. |

## Ride geometry and release sweep

The nominal sprint is 30. Jump take-off is 24.43 with 61.07 up and 91.61 down, giving 0.727 s of flat airtime. The sweep used 1 ms release increments throughout the eligible ride duration and 1/600 s integration, with vertical fall capped at 80 and overspeed decay 0.30 above 30.54. Release times are from catch, before follow error, collision response and input latency. The hoop and grapple calculations use their legacy arc. Entry catches and the effect of real inputs still need the Studio pass.

| Ride | Entry and exact placement | Exit and catcher |
|---|---|---|
| A roof jump | North at 30 from z−50. Flat range 21.8. | Feet z≈−71.8, 7.8 onto the roof. A short jump drops to y24 apron. Use a fresh slide before z−81. |
| A and C kick chimneys | Faces 11 apart. Jump toward a face, look into it, press fresh jump, and repeat with camera on the opposite face. | Nominal outgoing planar 43.38 normal if head-on plus retained wall-parallel component, vy27.48, rise 6.18. Three clean kicks after the initial jump can gain ≈15 if pressed near contact. Steer along the wall pair toward the indicated loft once feet clear it. A miss lands on the A chimney floor or C gallery and kick catcher. |
| A washing line | Rope (−163.5,60.97,−124) → (−163.5,46,−155). Hang starts at 56.47, seven above standing root. Jump along the rope at sprint. Projected entry below 34, so ride starts 34. | 34.43 long, 54.34 at 0.78 s. All eligible manual releases 0.15–0.78 s land z≈−150.9…−170.2 on the awning roof. Auto exit `(0,−9.6,−48.9)` lands z≈−167.8. Miss the grab and use zip apron or street. Trolley returns in 1.5 s. |
| A awning spring | Pad (−133,33.7,−165), power 90. Walk east into it and hold east. | Mat top 34.4, vy50.22, apex feet≈55.1. Clear the x−127 face above y44 and brake on the handoff. Too early into the face falls back to the awning roof. |
| B Peel Rails | First (−101,45.2,−165) → (−37,45.2,−165). Parallel (−84,43.2,−177) → (−37,43.2,−177). Jump east along first ridge. Descending feet must be within 2.2, along speed ≥6 and vy≤2. | Flat 32 for nominal catches. Main rides out, then collects at x−29. Skill hops from x≈−83…−66, typically ≥0.25 s after catch. Jump sets vy24.43 and an A input adds 10 north before steering. Try 0.05–0.08 s A then neutral, aiming for x≈−62…−44 near z−177. Short or long hops can drop onto the gutter. A neutral hop can re-grind the source after its 0.4 s lock. |
| B Ribbon Post | Axis (−21,35,−158), ringY47.97, radius 7, north rest. East at 20–30, run off x−26 along z−165, hang root44.47. Entry ≥12, ride 38. | Exit vel `(−38 sin θ,18,38 cos θ)`. At 0.27 s expect x≈−2…4, z≈−147…−139 on Lamplighter Court. Shared first-window core 0.18–0.43 s for nominal catch angle −135°…−115°. Later revolutions can also land there at roughly 1.26–1.63 and 2.42–2.48 s. Other directions land on gutter, court, or street; no press at 540° releases west back toward the gutter. Ring returns in 1.5 s. |
| B courtyard swing rings | Anchors (35,61,−153) and (35,61,−133). Sprint east, jump at x≈19–20 on matching z, aim at ring and hold grapple. Nominal catch separation ≈26, view angle ≈55° above horizontal, so look up. | First 0.32–0.40 s with east pump is the skill target. Approximate constrained arc predicts x≈57–68 on the east roof with vx≈60–73, vy≈16–32 after the 1.1× / +12 release. Second ring is the same arc 20 south. Early releases hit the apron or west face. Late releases can land farther east on the lower wheel court or swing back toward the west. Walk-around visible south from either take-off. |
| C wheel 1 | Hub (59,54.47,−184), east, R12, cap34, post south. Jump east at x47 from y37. Nominal circle entry around θ−39°…−30°. | Release at θ≈41°…85° on first pass, centre cue ~65°. The ideal shared window is 0.493–0.710 s with 1.5 stud horizontal margin from the leading edge. Target 0.54–0.70 s in Play. At 65° velocity `(14.37,30.81,0)`. Lands x≈82 on first gallery with neutral input. Too low or late returns to lower court, west apron or street. |
| C wheel 2 | Hub (88,64.47,−165), south, R12, cap34, post west. Jump south at z−177 from y47. Same relative flight geometry as wheel 1. | Same first-pass cue. At 65° velocity `(0,30.81,14.37)`, landing around z−142 at x88 on the second gallery. Backward/no press lands on first gallery, north apron or lower court. |
| C dispatch spring | Pad (115,72.7,−143), power99. Start on the loft and move east from the mat as you rise. | vy55.24, mat top73.4, apex feet98.4. Clear x120 above y85, settle on Dispatch, and collect CP3 at (132,85,−136). |
| D Glide Kite | Bar (132,87.75,−120), heading south. Run straight off tower, root target87.47, R4, yaw ≤10°, flat entry ≥10. Walk/sprint are clamped to 36 flat. | Hold through or press fresh jump. `vy −5` on ride, `+14` manual. Sweep at 36 gives unscreened manual touchdowns z≈−90…−19, so z−48 sail intercepts the late portion and auto path. Nominal 0.18–1.40 s lands directly on Kite Balcony before the sail, e.g. 0.50 → z−78. Early miss drops to the same deck near the tower. West cheek deflects off-axis entries. Perch return 2 s. |
| D festival line | Rope (145,86.97,−83) → (184,56,−83). Jump east from y73, hang root82.47, seven above standing height. Length49.80 and drop30.97. Entry34, cap62; ride time0.97 s. | Manual 0.15–0.97 s lands x≈174.0…194.1. Auto `(48.55,−24.56,0)` lands x≈192.7, z−83. Missed grab can drop straight to Festival Roof. East overrun has the x201 face. |
| D wind hoops | x187 all three. `(y,z,pitch,speed)` = `(48.50,−54,.130,62)`, `(48.58,−45,.120,72)`, `(48.65,−37,.095,82)`. Sprint-jump south from z≈−60. R5; each aims 34 studs ahead. | At centre the velocities round to `(0,8.0,61.5)`, `(0,8.6,71.5)`, `(0,7.8,81.6)`. 0.15 and 0.11 s between hoops. H3 carries over the beam to the z−9.5 backstop, then drops onto the plaza. Miss any hoop and the same plaza, beam run-out or street below catches the drop. |

The wheel sweep scans 540°, including the second useful interval about 2.22 s after the first. Use the first pass. Early front-side wheel releases can hit the gallery face with feet below the lip. Let go of forward to drop cleanly into the court. Pinwheel requires both ground touch and its 0.4 s lock to re-arm. Side input on the parallel hop keeps the flight clear of the source rail at descending catch. Glide and zip props leave the pick-up point on release. All intended routes continue after release without re-grabbing the same ride.

## Feature stations and bails

Eleven distinct Feature Library behaviours have individual approaches. The fixed spring is also used repeatedly for progression and recovery.

| Section | Feature and cue | Catch and return |
|---|---|---|
| A | Boost at (−155,32,−48), north. Run onto chevrons. 62 flat and 16 up, plus the measured trigger lift, covers about 27–29 studs. | Arrive on wash roof before the slide beam. Early steering lands on the gap apron or street. |
| A | Crumble at (−185,31.5,−84). Step onto the trial plank and cross or watch the 0.6 s tell. | West balcony y28. Jump east back to the wash roof. |
| A | Seesaw hinge (−142,31,−87). Walk down the long axis and keep moving as it tips up to 22°. | East balcony y28. Jump west. |
| A | Timed shutter at (−184,35.5,−91). Out 2.2 s of a 4 s cycle. Approach off the wash roof only while teal. | West balcony y28. The uphill re-entry is onto the roof, then step back to the shutter. |
| B | Conveyor (−68,42.08,−157), east at 14. Teaches a fast gutter on level ground. | Continuous flat Gutter Walk. |
| B | Lily (31,29.4,−161), R4. Sink time ≈1.18 s. | Courtyard apron just 2.4 below, walk to B spring or west and south around the gap. |
| B | Gust (−50,46,−181), east, 36 Config shove. Enter on gutter and coast. | Gutter or Lamplighter Court. No required crossing uses the gust. |
| C | Updraft (66,37,−166), radius4, column height10. Stay centred until above the adjoining balcony, then drift east. | Balcony y47 or the court. Updraft launch speed 24 if grounded, capped at 40 while in column. |
| C | Geyser (96,37,−158). Wait through the tell, then move south after lifting clear of y57. Cycle 3.6, active phase 2.6–3.6, vy62. | Second gallery; slow or mistimed drift falls back to y37. Optional gold near the forward lip. |
| D | Cannon base (122,73,−61), mouth about (124.5,79,−61), target root (187,45.47,−62). Walk east into the breech. | 0.45 load, nominal `(47,41.4,−0.7)` exit and ~1.70 s air with no input. Target is 6 studs inside the Festival Roof's south lip. |
| D | Slick at x172…180 / z−38…−20, collision top31.08. Try a short slide before the beam. | Square run-out into the south screen, with room to walk east to the last banana. |

Street lanes connect all four marked recovery pads. A uses (−188,0,−35), power132, steer east toward Start. B uses (−90,0,−162), power150, steer west to CP1. C uses (34,0,−182), power141, steer east to CP2. D uses (152,0,−137), power200, steer west to CP3. Pad centres listed at supporting top height; each 10-wide mat is one stud from its house. Rise before pushing hard into a face. Local springs also take gap apron → wash roof, zip apron → perch, courtyard apron → Tower Court, and wheel court → first gallery. For a far miss identify the next rooftop landmark and follow its street-side sign. The raised west and east screens stop the outward release corridors. The street perimeter joins the south curb to the north chamfers at z−195 and the north fence at z−242.

## Routes and pickup order

| Section | Main | Fast | Main / fast estimate |
|---|---|---|---:|
| A | Sprint hop, slide under wash line, kick chimney, ride washing line out, spring to ridge. | Boost strip instead of the first jump, flow through slide and chimney, early line release and carry the awning approach. | 16 s / 10 s |
| B | First rail, continue off the end onto gutter, run off into Ribbon Post, land in court, cross via south bridge. The gutter also lets the player walk the rails. | Hop to the parallel rail, cut back to the post, collect court banana then swing across the courtyard and turn north. | 15 s / 8 s |
| C | Both weather vanes, second gallery, kick chute, spring to Dispatch. | From CP2 go south directly to the geyser, fly onto the second gallery and rejoin at the chute. Updraft is an intermediate retry to wheel 2. | 19 s / 10 s |
| D | Glide into balcony, turn east for festival line, wind hoops south, slide if landed before beam, finish. | Use the cannon at the south fork after the glide merge to skip the zip approach and cross-roof run. Same hoops and final pickup. | 13 s / 9 s |
| **Total** | First clear including reading grips, excluding full restarts | Practised inputs, excluding optional gold detours | **63 s / 37 s** |

A frames the first landing down the clear wash lane. The chimney frames the teal trolley above the gap, and the awning points at CP1. B leaves both ridges visible from CP1 and the ring and south bridge visible from the court. C keeps the second vane ahead and to the right of the first landing and exposes the spring loft through the wall gap. D keeps the southern skyline open through the sail, with the zip stop and cannon apron visible from the balcony. Hoop centres and banners point toward the Finish backstop and Peelhaven beyond.

| Required | Root pickup centre | Shared path |
|---|---|---|
| 1 | (−164,34.47,−36) | Start run, before selecting a gap lane |
| 2 | (−163.5,34.47,−89) | Beyond wash beam, in line with chimney |
| 3 | (−163.5,49.47,−116) | Perch approach |
| 4 | (−104,46.47,−165) | CP1 and rail approach |
| 5 | (−29,44.47,−165) | Rails and gutter merge, post entry |
| 6 | (12,37.47,−143) | Lamplighter Court, before ring or bridge |
| 7 | (48,39.47,−184) | CP2, before first vane or geyser |
| 8 | (97,59.47,−143) | Second gallery, kick chute entry |
| 9 | (114,74.47,−150) | Spring loft, approach from north edge of pad |
| 10 | (132,87.47,−136) | CP3 and glide runway |
| 11 | (132,75.47,−74) | Kite Balcony, before zip or cannon routes |
| 12 | (187,45.47,−58) | Festival Roof, common hoop take-off |
| 13 | (187,33.47,−12) | Inside Finish at the backstop |

Eight optional golds mark the A boost landing and shutter, B parallel ridge and north ring landing, C updraft balcony and geyser exit, and D cannon and slick lane. Early/late balcony landings may need a short walk back to pickup 11. Speedrun registration also needs `LanternRooftops` enabled in `Config.CourseMaps`, which the Producer owns outside this layout change.

## Data conversion and offline checks

- The south edge of Lamplighter Court moved from z−110 to −127, its apron from −125 to −127, Tower Court from −111 to −127, and the lower wheel court from −122 to −127. The fixed bridge moved from z−118 to −133 and its sign from −122 to −135. The south ring stayed at z−133 and its crane base moved from z−126 to −129.
- The south street guard at z−6 now spans x−209…−67 and x113…209, opening the Feature Gym entrance. The cannon sign moved from x116 to x118 to clear the gym with its west post.
- The parallel-rail sample releases at x−83 and steers north for five ticks. After 22.28 studs of flat travel, feet are at y45.21 and z≈−176.88, within the descending catch radius. The grapple samples release at about 0.34 s at x35.92 with feet y40.98 and velocity 67.32 east / 19.95 up, landing on Tower Court. The ring locations and rail lines stayed in place.
- The boost check uses 62 flat, 12.7 up and 1.8 lift from the feature-library probe calibration. The geyser check uses 62 up and 15 south, half the approach sprint speed. The hoop chain uses the legacy arc and crosses successive capture planes after 5.93, 9.02 and 8.00 studs. The final hoop relies on the plaza backstop to catch the overrun.
- The fixed bridge and other continuous walk segments are checked by adjoining footprints. Reach checks airborne capture windows, authored launches and landings, spring pads, wall kicks, cannon targets and slide clearance. Grapple targeting, live collisions, release windows and imported mesh clearance still need a Studio play pass.
