# Kite Run 2.0 · independent maths review

World axes below are K-local. The model uses a 2.47-stud root offset and a jump of 24.43 studs/s, with 61.07 studs/s² rising and 91.61 falling. Apex is +4.886 and level airtime is 0.727 s. Walk and sprint are 20.00 and 30.00 from the Config caps times exp(−12/60). For horizontal speed u above 30.54, I integrate u exp(−0.30t) until it reaches 30.54, then hold the floor. Deck contacts use descending foot height, and face contacts use the first boundary crossing. Tables use the rider centre line and no air input. The proposed colliders and input bindings have no Play measurements in this review.

1. **IMPORTANT · Both pinwheels can grab their own release.** §1 puts the released root on the very same circle that §1 tests for catch. On the next 60 Hz step, the rim distance is 0.026 at 60° on Wheel 1 and 0.018 / 0.030 at 80° on Wheel 2 at 38 / 50. All are inside radius 3 with in-plane speed well above 12. The shared Ride attribute clears on release, and the 0.15 s ExitLock only protects input after a catch. This can cancel a good exit or repeat the 540° auto exit. **Fix** — start with a same-wheel Recatch of 0.40 s and re-arm that wheel only after a grounded state. Leave other rides available for airborne transfers.

2. **IMPORTANT · Pinwheel 2 has a sub-0.10 s T1 window at both speeds.** At x178 the usable windows are **74.52–82.99° = 0.047 s at 38** and **70.76–86.56° = 0.066 s at 50**, using Δθ × 12 / speed. The front face is four studs past the rim maximum z132. A 70° release hits the z136 face with feet y27.87 / 29.57. At 90° the rider rises above T1 and falls at z132, four studs short. From the central lip catch at −32.55°, the windows are about 0.590–0.637 s and 0.433–0.499 s after catch. The width needs margin for body contacts and input sampling.

   **Fix** — start T1 at z135…159, top y24. At x178 the recomputed windows are 62.59–85.78° (0.128 s) at 38 and 60.09–87.63° (0.115 s) at 50. Lower the Kite Line 3 start from (164,44,140) to (164,38,140) with T1 to keep its catch height. The revised line still lands on the ramp at (13.02,11.01,123.22).

3. **MINOR · Pinwheel 1 works at ordinary speed with a smaller W window.** At x40 and v38, **51.59–84.48° = 0.136 s**. The 50° release reaches W's face at feet y24.61, below its y25 top. Between 84.48° and 85.42° the rider reaches the same face late and below the top. At 90° with neutral input the rider lands on the apron. Early face hits stop at z83 and have the y13 apron immediately below. Catch at −53° to −9° puts the start of the valid window about 0.43 to 0.25 s after catch. A near-lip sprint can enter at ride speed ≈42.4, where W still gives ≈0.132 s. An extreme v62 entry would shrink it to ≈0.035 s. **Fix** — advertise 52–84° for the baseline and set Wheel 1's per-wheel MaxSpeed to 44 if W is the required landing for overspeed entries as well.

   First contact at each 10°. Wheel 1 contacts are x40 and Wheel 2 contacts x178. Entries show z. The Wheel 2 lip result assumes a slab, as its vertical extent is unspecified. The return beam is called out where the centre line reaches its footprint.

   | Angle | Wheel 1 / 38 | Wheel 2 / 38 | Wheel 2 / 50 |
   |---:|---|---|---|
   | 0° | apron 86.59 | T1 face 136 | T1 face 136 |
   | 10° | W face 83 | T1 face 136 | T1 face 136 |
   | 20° | W face 83 | T1 face 136 | T1 face 136 |
   | 30° | W face 83 | T1 face 136 | T1 face 136 |
   | 40° | W face 83 | T1 face 136 | T1 face 136 |
   | 50° | W face 83 | T1 face 136 | T1 face 136 |
   | 60° | W 72.08 | T1 face 136 | T1 face 136 |
   | 70° | W 74.72 | T1 face 136 | T1 face 136 |
   | 80° | W 80.02 | T1 137.38 | T1 143.03 |
   | 90° | apron 87.00 | water 132.00 | water 132.00 |
   | 100° | apron 96.06 | water 121.19 | water 115.39 |
   | 110° | F 104.85 | water 110.57, solid lip would stop at 112 | ramp 103.29 |
   | 120° | F 112.59 | lane 105.46 | ramp 92.46 |
   | 130° | F 118.70 | beam at 100, bare ramp 99.30 | Q 86.56 |
   | 140° | F 122.84 | ramp 95.19 | Q 86.40 |
   | 150° | F 122.83 | ramp 94.71 | Q 85.09 |
   | 160° | F 121.84 | ramp 95.07 | Q 85.19 |
   | 170° | F 120.79 | ramp 95.48 | Q 87.29 |
   | 180° | F 119.30 | ramp 96.28 | ramp 90.18 |
   | 190° | F 118.34 | ramp 96.68 | ramp 91.88 |
   | 200° | F 116.94 | ramp 97.51 | ramp 93.87 |

   Auto-release adds 540° to the **catch** angle. Typical Wheel 1 catches near −53…−9° auto-release at 127…171°, onto F. Wheel 2's centred lip catch auto-releases near 147.5°, onto the ramp at 38 and Q at 50. Across the full forward orbit neither centred wheel ejects at the stated speeds. Wheel 1's unobstructed water projections span z54.19…132.37. Wheel 2 spans z85.28…162.03 at 38 and z74.18…176.94 at 50, but the latter low south exits hit the T1 face before z172. Reversing the tangent sense mirrors the free sweep about the hub and fits the respective box. At 90° a held heading can add up to roughly 10 studs before W height or 12 before T1 height, so a player deliberately drifting north/south can turn the neutral 90° miss into a landing. The tables are release-only windows.

4. **MINOR · §1's reference table overstates some heights and understates range.** Relative to the bottom, height gain is 9(1−cos θ) + max(38 sin θ,0)²/(2×61.07). At 45°, 60°, 75° and 90° the apex gains are **8.55, 13.37, 17.70 and 20.82**. The level landings measured forward from the bottom are **29.79, 28.30, 20.72 and 9.00**, respectively, with no drift. At 180° release is +18 with flat velocity −38 and crosses bottom height 21.72 studs back. On Wheel 1 the 90° banana apex is (40,39.32,87) in root coordinates, four studs south of W's edge. **Fix** — replace the table with those values and start the banana over z87 at the rig's pickup height.

5. **IMPORTANT · Wheel 2 catches straight off the lip, but the advertised walk bypass misses it and some returns hit the beam.** At (178,12.97,112) the root is 0.53 below the wheel's bottom and 8 studs back, giving rim distance 2.86 as soon as the Humanoid is airborne. From a level run-off at 20 / 30 / 45 / 60, minimum in-plane rim distances are 2.31 / 1.90 / 1.45 / 1.15. That gives only **±1.92 / ±2.32 / ±2.62 / ±2.77** studs of lateral margin. A 3-wide bypass outside the 12-wide ramp leaves the rider ≥6 studs off centre unless it merges. A sprint slide starting at 43.74 reaches about 46 at the lip using 244.3 sin(18.97°) downhill acceleration and slide drag, so the faster case is plausible. A backward 130° release at 38 crosses z100 with feet y14.04, and the beam underside is y15.68 over a y11.88 ramp. The standing rider enters the beam's space before reaching the ramp.

   **Fix** — merge the bypass into x176.5…179.5 by z108, with the final 4 studs centred on x178. Start the duck beam over the offset slide lane at x172…176 near z94, leaving the x178 return line open. A centred sprint jump from Q's z88 edge can also bypass the beam if its top is below y20.89, catching as early as z105.45 with root y21.84. If the lane is required, qualify the wheel catch with a recent grounded contact on the lane's z104…112 flat.

6. **MINOR · Wheel 1's catch band also grabs ordinary jumps from the apron.** For northbound jumps at x40, take-off on F at z98…122.15 sprints into the 3-stud shell, or z98…115.96 walking. At x42 the rear ends are z120.81 and z114.79. A sprint jump from (40,13,110) catches at z104.42, root y18.96, after 0.19 s. A grounded runner crosses safely, and the old westbound ramp route at z115…129 stays beyond the forwardmost south catch point z108. A player walking south off W at z83 enters the shell by about z84 with root y27.36 even with no jump, initially spinning backwards. The centred wheel path has 4 studs of horizontal clearance to W's face and 4.5 sideways to the post axis. An off-plane catch at +3 leaves just 1.5 to the post axis before player and post widths. Wheel 2's post footprint is unspecified.

   **Fix** — signpost the northbound take-off at (40,13,110), make Wheel 1 require northward entry (flat forward dot ≥0.80), and move its collidable post axis to x46. Use the same 6-stud lateral post offset on Wheel 2, and keep the connecting arm outside the rider envelope.

7. **IMPORTANT · A valid Glide Kite catch can send the rider outside the map.** At 15°, displacement sideways is 0.259 × along-track range. At v46 the 2.4 s auto exit reaches x220.24, z33.49 or 106.51 at basin height. At x198 the heading puts it at z39.45 or 100.55, outside the sail wall. Releasing manually just before auto carries to x230.56, z30.73 or 109.27. Even at v36 a sprint jump from (79.6,25,73) at −55° reaches the catch shell in ≈0.20 s. With that heading the glide alone crosses z20 at x119 in ≈1.70 s while still attached. Conversely a +24° entry is catchable from (79,25,67). At v36 a 2.2 s release on that heading enters Wheel 2's shell near (175.04,18.04,110.53) with in-plane speed above 12, after the Glide Ride attribute has cleared. A shared active-ride guard does not resolve this transfer.

   **Fix** — start Glide.MaxEntryYaw at 8°, measured from due east at catch, preserving the actual heading of accepted entries. Use take-off kerbs at z68.5/71.5 and a low miss deck under the gate at x78…125, z55…85, top y8. From the specified hang point an 8° approach keeps z within 16.02 of centre at x198. Add continuous eastern perimeter backstops for free jumps and missed catches.

8. **IMPORTANT · The sail wall leaves a gap behind Q.** The Q deck ends at x196 and the wall starts at x198. At 46, a straight 2.0 s release hits x198 at feet y19.86, and auto hits it at y19.35. A vertical drop at the wall is outside Q's centre-line footprint by 2 studs. A late enough wall hit can go directly into the gap or down to water. The ±15° misses in finding 7 bypass the wall entirely. **Fix** — extend Q to x198 and run the wall from y−9 with its inner face flush at x198. Keep the centre-line x196…198 strip clear and add the heading gate before relying on the return.

9. **MINOR · The pier jump works, but the release cue for K1 is late.** Standing root y27.47 is 7.03 below the hang root. The jump apex root y32.36 leaves 2.14 vertical error and ≈3.38 planar allowance. A centred sprint jump from x70 catches at x80.66 after 0.36 s, root y32.30. The geometric sprint window is approximately x65…80, with x80 within only 0.12 stud of missing at closest approach. At (79,25,70) a +15° heading still catches. This assumes an explicit snap to the stated hang root (84,34.5,70). A carry-through catch from the actual root would move the origin several studs west and lower. Normal sprint entry 30 is clamped to 36. A faster entry must supply the speed for the 46 column.

   At elapsed glide time d, release root y = 34.5−5d, release x = 84+vd, and manual release adds 1.60 to the foot apex. At 2.4 s auto-release uses vy = −5. Total range is the listed x minus 84 for straight headings. The ±15° values show where the rider lands in water or would cross its height after leaving the box. The z offset is symmetric for this sample.

   | d (s) | Root y at release | Feet apex | 36 straight | 46 straight | 36 at ±15° (x, z offset) | 46 at ±15° (x, z offset) |
   |---:|---:|---:|---|---|---|---|
   | 0.4 | 32.5 | 31.63 | K1 122.25 | K1 132.68 | water 133.86, 13.36 | water 145.65, 16.52 |
   | 0.6 | 31.5 | 30.63 | K1 128.77 | water 156.65 | water 140.47, 15.13 | water 154.17, 18.80 |
   | 0.8 | 30.5 | 29.63 | water 149.30 | water 165.46 | water 147.08, 16.90 | water 162.69, 21.08 |
   | 1.0 | 29.5 | 28.63 | water 156.14 | Q 161.06 | water 153.68, 18.67 | water 171.20, 23.36 |
   | 1.2 | 28.5 | 27.63 | water 162.97 | Q 169.48 | water 160.28, 20.44 | water 179.70, 25.64 |
   | 1.4 | 27.5 | 26.63 | water 169.79 | Q 177.86 | water 166.87, 22.21 | water 188.19, 27.92 |
   | 1.6 | 26.5 | 25.63 | Q 164.06 | Q 186.19 | water 173.46, 23.97 | water 196.68, 30.19 |
   | 1.8 | 25.5 | 24.63 | Q 170.52 | Q 194.47 | water 180.04, 25.73 | water 205.17, 32.47 |
   | 2.0 | 24.5 | 23.63 | Q 176.93 | wall 198 | water 186.62, 27.50 | outside 213.64, 34.74 |
   | 2.2 | 23.5 | 22.63 | Q 183.28 | wall 198 | water 193.19, 29.26 | outside 222.11, 37.01 |
   | 2.4 auto | 22.5 | 20.03 | Q 178.97 | wall 198 | water 190.79, 28.61 | outside 220.24, 36.51 |

   At 36 the straight K1 window is 0.270…0.760 s and Q starts at 1.475 s. At 46 the K1 window is 0.052…0.431 s, Q is 0.975…1.837 s, and the wall handles later centre-line exits. The 2.4 s auto state is x170.4 / 194.4, root y22.5. **Fix** — keep at least x68…76 clear for jumping, specify the snap and author bar y = 34.5 + HangDrop once the hand pose offset is known. Start the shared K1 cue at 0.35 s (both speeds valid), and define the K1 jump lock at or before 0.27 s.

10. **IMPORTANT · Removing FenceE reopens a void exit on the existing loop.** Ribbon Post 1 at x64,z151, radius 7, can catch in the increasing-angle direction from F, for example an eastward sprint jump from (58,13,146). At t=0.12 s its rim error is about 2.11. Releasing in that direction at 330° in the +x/+z convention starts at root (70.06,19.5,147.50), tangent flat velocity (19.00,32.91), vy18. It crosses z172 at x84.21 and reaches basin height at (87.96,178.49). FenceS ends near x73.5 and RecoverE at (54,173) is beyond that fall. **Fix** — add a south backstop at z171.5, x74…112, top y36, tied back to the west basin boundary at x75. Extend the containment around the east basin as required by the Glide Kite misses. Preserve FenceS.

11. **IMPORTANT · Zip 3 reaches the old ramp, then the pad stops the speed chain at M.** The 126.78-stud plan run and 20-stud drop give 128.34 length, 8.97° slope and 9.35 studs/s² along the line. From the minimum 34, sqrt(34²+2×60×20) = 59.63 along the line (below the 62 cap). End exit is flat 58.90, vy +4.71, from feet (38,17.03,126). It crosses x20 at z124, feet y14.45, above F, and touches the ramp after 0.44 s at **(14.06,11.30,123.34)** with flat speed 51.68. The projected path goes through the pad's x−6…4, z117…127 footprint. M's east face at x−7 deliberately removes westward speed while the pad lifts the rider. Kite Line 2's catch is 35.23 planar studs from the pad centre and 4 studs of radius, even though y57.5 is close to the pad apex root. The existing Play record required landing on M first.

   **Fix** — keep the ramp target at (14,11.3,123.3); end the speed line at the bounce, then signpost an M run-up at (−30,48,134) for a normal jump into Line 2 at (−30,57.5,142). The old zip and pad positions can stay.

12. **MINOR · Zip 3 clears the listed obstacles, but the launch frame and perch need surveyed footprints.** The rider's feet are y22.90 at x75, y21.16 at x64 and y17.03 at x38, giving ≥4.03 over F. The rope's plan line z=126+(x−38)/9 passes Ribbon Post 1's axis at minimum lateral distance 21.98, clearing its 7-stud ring sweep by ≈15 even where the feet are below the post top y26. At the nearest Pinwheel 1 rim point the plan clearance is ≈21.1. The active rope terminates 39.20 planar studs from the pad centre and 69.86 from Line 2's catch. Its post-exit trajectory, after the ramp, is the first part to reach the bounce column. There's no airborne overlap with Line 2's catch. The T1 catch is root (164,39.5,140), +7.03 from standing, a reachable jump from x169…178 aimed along the rope. Its old-style mast frame centre would be near x165.49, outside T1's x168 west edge. At x105 feet are y27.66, but jumping there reaches y24 only at x81.85. The earliest permitted Line 3 exits can drop as far east as basin x120 near z135 without touching F.

   **Fix** — add a mast footing at x163…169, z135…145, top flush with T1. With the original rope, start Crow's Nest at x102…109, z129…137, y24 and cue the jump at rope x130 (lands x104.87). With the lower mast in finding 2 start the nest at y20 (lands x104.83). Keep Rail 5's top at least 2.2 below the overhead rider's feet, and run it west toward F within z122…136.

13. **IMPORTANT · Recovery is a routing requirement, and the pad geometry is missing.** Wheel 2 can drop in the basin as far south as z136 against T1 and as far north as z111…132 on water misses. Glide can land in water x149…170 at 36 before reaching Q's top. Early Zip 3 exits can land near (120,135) across the east basin from the return ramp, beyond the listed F/ramp/H catchers. A 10-wide Kit trampoline on the basin launches from feet y−7.6. From vy=0.558×Power, the bare minimum Powers to reach apron y13, Q y16, and lane y10.5 are 89.9, 96.2 and 84.3. A player's air speed from zero caps at 9.16, so moving a pad several studs away from a tall slab can consume the steering window at deck height.

   **Fix** — start RecoverW at (24,−9,91), Power 105, RecoverQ at (154,−9,70), Power 115, and RecoverT at (183,−9,118), Power 100. These are floor centres with the default bed above them. Solid landing faces with a one-stud pad-edge gap reproduce the measured M/G arrangement. RecoverT is 5 studs off Wheel 2's plane, and a catch gate requiring southbound approach keeps the northbound return clear. Add a visible west-route recovery near (81,−9,133), Power 110, against F's east face for the earliest zip misses and wrong-side Ribbon Post exits.

14. **IMPORTANT · The optional grapple line needs both input paths covered before it can coexist with rides.** At a plausible probe point (148,39,102), the ring is ≈32 studs from K1's southeast edge and ≈36 from Zip 3, inside the live 60-stud grapple range for both. Movement's existing Grapple handler checks typing and an active grapple before starting, but has no Ride/Physics guard. The keyboard/gamepad bindings and the GRAB UIButton are distinct. The shared Ride attribute only arbitrates ride catches. **Fix** — start by testing that ring point with a higher-priority ride context that sinks E/ButtonX and has its own binding for the actual GRAB button. Test all three with the ring in the 50° aim cone while riding, then test a normal grapple off-ride. Omit that optional ring if the touch path remains open, as §4 permits.

15. **IMPORTANT · The map contract still rejects the east extension.** The current builder asserts x≤75.5, so the K1 island's centre at x126 alone aborts the build. The grapple assertion is only one of the changes required. The current checksum tags also omit SwingWheel and GlideKite, so an otherwise noncolliding hub/bar can move without changing the checksum. **Fix** — use the new x206 boundary and the east z20…172 / west z0…185 bands in the map builder, check collider extents, and include both new ride tags plus their catch and release geometry in the checksum.

16. **MINOR · The east rectangle exceeds the stated lighting envelope.** O is K minus 200 in z, and live WorldFX uses 3D distance <420. The (206,172) corner is already **425.23** from O at y0. T1's back corner at (192,32.47,156) is **405.78** from O when standing. The course spec's claim of ≤405 cannot hold for the full rectangle. The layout can satisfy the additive limits with both allowances documented: there is no prescribed climb, mantle or purchase effect, and the only input suppression is scoped to riding. The stated momentum rule should describe projection/clamping explicitly, since a standard 30 entry becomes 36 on the kite and a 60 slide becomes 50 on Wheel 2.

   **Fix** — if retaining the 405-stud claim, clip the east basin and its top-height backstops to x²+(z+200)²+y²≤405². For example, at x206 an edge at basin height must end by z148.6, with its wall top inset further. Chamfer the far T1 corner if needed while preserving its x178 landing line. Apply geometry and steering fixes in the map and new rides, leaving Movement, MoveMath, Juice, WorldFX and Kit byte-identical.

## Five-line summary

10 IMPORTANT findings and 6 MINOR findings.  
Pinwheel releases need same-wheel re-arm protection, and T1 needs a wider landing window.  
A catchable Glide Kite heading can clear the wall and leave the box, and the wall has a gap behind Q.  
Zip 3 clears the existing props and reaches the ramp, then M breaks the continuous speed chain.  
Close the basin escape paths and place recoveries before treating the catcher column as verified.
