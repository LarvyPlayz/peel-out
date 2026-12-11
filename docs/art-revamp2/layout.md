# Lobby2 "Peelhaven" — layout spec (route graph)

> **Layout rule (owner, 2026-12-10): reference images are for LOOK, never for LAYOUT.** The layout is designed from gameplay and then dressed. Every pad, ring, stair, ledge, kick wall and slide has a purpose, a readable landing and a destination; nothing leads to nothing or launches into void or a wall. Gaps and arcs are computed from `src/ReplicatedStorage/Shared/Config.luau`, written below as a **route graph** (node → move → node, with distances), checked for line of sight (from each node you can see the next), and run in Play. The Oracle signs the layout off separately from the art.

Status: **true as built** on 2026-12-10 (Heartroot v2 layout pass). Builder `src/tools/maps/Lobby2.luau` (collision lock `561407380` over `229` rows), tree from `heartroot-collision.json` via `src/tools/maps/Lobby2Heartroot.luau`. Captures: `shots/layout/`. Footprints: `lobby2-collision.json`, `lobby2-build-notes.md`.

All coordinates are local to **O = (6000, 200, 6000)**: x east, z south, plaza top Y 0.

## Movement numbers used (live Config)

Walk 20, sprint 30 (Shift). Jump vy 24.43, g 61.07 rising / 91.61 falling → apex **4.89**, flat jump 0.727 s. Air time to land Δh above take-off: `t(Δh) = 0.400 + √(2(4.89 − Δh)/91.61)`; reach = speed × t. No air drag below 30.54. Jump-up limit by design 4.5 (0.39 under the apex). Wall kick: out 25.06, vy 27.48 (≈ +5.3 per kick across an 11-wide chimney), never the same face twice. Monkey bar: entering the trigger airborne re-jumps (vy 24.43, flat ×0.9). Grapple range 60. Floors ≤ 45°. **The character collides through a 2 × 2 root that rides 1.47 above the feet** — this decided three things below: step risers stall a walk (so stairs are ramps under the art treads), parapets must stand 3.5 above a roof, and a wall meant to catch a flight must top out ≥ 1.5 above the feet apex.

| Δh (land − take-off) | t (s) | walk reach | sprint reach |
|---|---|---|---|
| +4.5 (crate) | 0.49 | 9.8 | 14.8 |
| +2.3 (toe step) | 0.64 | 12.8 | 19.1 |
| +1.8 | 0.66 | 13.2 | 19.8 |
| +1.0 | 0.69 | 13.8 | 20.7 |
| 0 | 0.73 | 14.5 | 21.8 |
| −1.8 | 0.78 | 15.6 | 23.5 |
| −2 | 0.79 | 15.8 | 23.6 |
| −4 | 0.84 | 16.8 | 25.2 |
| −6 | 0.89 | 17.8 | 26.6 |
| −10.5 | 0.98 | 19.6 | 29.4 |

## (a) Nodes

| Id | Name | Local position | What it is |
|---|---|---|---|
| N1 | Spawn apron | (0, 3, 66) | 60 × 12 terrace, 8 pads in an arc facing the trunk |
| N2 | Spawn stair foot | (0, 0, 54) | 14-wide 20.6° ramp under the art's 1-stud treads (z 52…60), cheek walls x ±7…9.2 |
| N3 | Causeway crown | (0, 3.2, 30) | dry 14-wide causeway between the skywater pools (z 15…54, peak 3.2) |
| N4 | Root hall | (0, 0, 0) | open hall under the trunk, ≥ 13 headroom over x −7…7 |
| N5 | Gate ramp foot | (0, 0, −52) | 38-wide 24° ramp under the art's broad steps → gate apron (4) |
| N6 | Grand Gate | (0, 5.2, −71) | front-step ramp 4 → 5.2, threshold, Courses portal sheet |
| N7 | Root stair foot | (−24.6, 0.4, 35) | SW root stair (26.3°, art-derived), west of the west pools |
| N8 | Stair landing | (−32.5, 14.4, 5) | flat 7.6 × 8 landing, the stair turns north-east |
| N9 | Deck NW | (−13.4, 26, −13.4) | stair arrival on the lookout deck (ring r 8…19, Y 26, open SE) |
| N10 | Deck N | (3.3, 26, −18.7) | NW crest arrival |
| N11 | Deck E tip | (17, 26, 0.5) | NE crest arrival + its flat tail (gap floor) = the monkey-bar run-up |
| N12 | Deck S | (−3.3, 26, 18.7) | SE crest arrival |
| N13 | Monkey bars | x 25 / 32 / 39, Y 35.5→34.5, z −1 | 3 bronze bars, 7 apart |
| N14 | E2 roof | (59, 24, −1) | x 50…68, z −10…12; hut x 61.6…68 z 4.6…12; parapet on the east edge |
| N15 | E1 roof | (55, 18, −24) | x 46…64, z −36…−16; hut x 58…64 z −36…−29; parapet on the north edge |
| N16 | E3 roof | (53, 13.5, 26) | x 44…62, z 18…36; hut x 56…62 z 29…36; parapets S (x 51…56) and E |
| N17 | Crate stack foot | (33, 0, 38.5) | crates 4.5 / 9 / 13.5 up E3's south face (x 36…51) |
| N18 / N19 / N20 | Floating rocks 1 / 2 / 3 | (85, 14, −20) / (111, 10, −27) / (112, 6, −54) | r 6 cylinders |
| N21 | Tag islet gate | (92, 2, −62) | islet r 14, small gate + portal sheet |
| N22 | Tag bridge foot | (50, 0, −46) | 8-wide bridge to N21 |
| N23 | SE toe | (37.4, 2.3, −10) | root-toe step (top 2.3, 7 × 6.3) in front of the SE knuckle (4.6) |
| N24 | SE crest shoulder | (31.8, 15.3, 13.6) | SE crest beside E3 (crest top 15.3) |
| N25 | NE toe | (14.6, 2.3, −39.7) | toe step (4 × 4.3) beside the NE knuckle, south of the chute lane |
| N26 | NE crest shoulder | (28.6, 17, −18.2) | NE crest beside E1 (crest top 17) |
| N27 | NW toe | (−44.6, 2.3, 3.4) | toe step (7 × 6.3) in front of the NW knuckle |
| N28 | NW crest mid | (−35, 15, −19) | NW crest under the grapple swing |
| N29 | Kick chimney mouth | (−57, 0, 2) | blocks W (x −67.5…−62.5, top 30) / E (x −51.5…−48.5, top 24), inner gap 11, z −16…−4 |
| N30 | Tower roof | (−57, 22, −24) | x −66…−48, z −34…−16; kiosk NE corner; rim-side screen x −66…−65 to Y 30 |
| N31 | Grapple ring | (−36, 40, −22) | crane post (−42, 0, −30); ring visuals face the tower |
| N32 | Chute head | (−62, 22, −45) | roof annex x −66…−58, z −50…−34 (parapets W + N) |
| N33 | Chute lip | (−7, 0.5, −45) | 26° ice chute east, 5° lip; run-out along z −45 |
| N34 / N35 | Shop bridge foot / Shop islet gate | (−40, 0, −56) / (−92, 6, −64) | |
| N36 / N37 | Practice bridge foot / Practice islet gate | (−54, 0, 41.4) / (−94, −4, 72) | |
| N38 | Cascade east slabs | Slab_3 (14.9, 1.5, 41.8), Slab_4 (25.2, 1.5, 41.8) | lower east pool |
| N39 | Cascade west slab | Slab_5 (−14.6, 1.5, 41.8) | lower west pool |
| N40 | Upper slabs | Slab_1 (14.9, 3, 31.3), Slab_2 (−14.6, 3, 31.3) | upper pools |

## (b) Route graph

Margins: "short" = reach − near gap, "long" = far edge − reach (how far before overshooting). Play columns: see the play-test record below. Walk-only / sprint-only notes are where the closed form says so.

| # | From → to | Move | Horiz. | Δh | Margin (Config) | Landing |
|---|---|---|---|---|---|---|
| E01 | N1 → N2 | stair (ramp 20.6°) / step off the 3-high apron edge | 12 | −3 | walkable | 14-wide ramp |
| E02 | N2 → N3 → N4 | walk (causeway 9° up, 16° down) | 54 | +3.2 / −3.2 | walkable | 14-wide |
| E03 | N4 → N5 → N6 | walk + ramps (24°, 28°) | 71 | +5.2 | walkable | 38 / 30 wide |
| E04 | N1 → N7 | walk (skirt the west pool, x ≤ −22) | 33 | −2.6 | walkable | 6-wide stair foot |
| E05 | N7 → N8 → N9 | stair 26.3°, landing, stair | 48 | +25.6 | walkable | deck ring 11 deep |
| E06 | N9 → N10 → N11 | walk round the deck's clear inner lane (r 8…12.5) | 35 | 0 | walkable | |
| E07 | N11 → N13 → N14 | sprint/walk jump from x 19…22.5 into 3 bars → drop to E2 | 31 to E2 edge | −2 | lands x 52 (walk) … 66 (sprint) on an 18-deep roof; parapet stops the run-out | E2 18 × 22 |
| E08 | N14 → N15 | walk-off drop | 6 (gap z −16…−10) | −6 | walk 17.8 → short +11.8; sprint 26.6 runs into the E1 hut / parapet | E1 18 × 20 |
| E09 | N14 → N16 | walk-off drop | 6 | −10.5 | walk 19.6 → +13.6; sprint 29.4 lands z 22–27, parapet S catches the run-out | E3 18 × 18 |
| E10 | N15 → N18 | sprint/walk jump off E1's east edge | 15 near / 27 far | −4 | walk 16.8: short +1.8, long +10.2; sprint 25.2: short +10.2, long +1.8 | r 6 |
| E11 | N18 → N19 | jump | 14.9 / 26.9 | −4 | walk +1.9 / +10.1; sprint +10.3 / +1.7 | r 6 |
| E12 | N19 → N20 | jump | 15 / 27 | −4 | same as E11 | r 6 |
| E13 | N20 → N21 | jump | 1.5 | −4 | +15 (trivial) | islet r 14 |
| E14 | N26 → N15 | sprint jump east off the NE crest | 13.9 | +1 | sprint 20.7: short +6.8, long +11.2 (walk −0.1 from the crest edge: sprint edge) | E1 18 deep |
| E15 | N15 → N26 | walk jump west off E1 | 14.0 / 21.0 | −2 | walk 15.8: +1.8 / +5.2. Sprint 23.6 overshoots the 7-wide crest by 2.6 → lands on the root shoulder (Y 16), still on the root | crest 7 wide |
| E16 | N24 → N16 | jump SE off the SE crest | 11.4 | −1.8 | walk 15.6: +4.2; sprint 23.5: +12.1 (E3 33 deep on that line) | E3 |
| E17 | N16 → N24 | walk jump NW off E3 | 11.4 / 18.4 | +1.8 | walk 13.2: +1.8 / +5.2. Sprint 19.8 overshoots by 1.4 → root shoulder | crest 7 wide |
| E18 | N17 → N16 | 3 jump-ups 4.5 (crates) | 5 each | +4.5 ×3 | 0.39 under the apex | 5 × 5 crate tops |
| E19 | N16 → N17 | walk-off drops 4.5 ×3 | | −13.5 | trivial | |
| E20 | N23 → N24 → N12 | toe hop 2.3, knuckle hop 2.3, crest climb ≤ 26.6° | 62 | +26 | jump-ups 2.3 (2.6 under apex); toe 6.3 deep | deck S |
| E21 | N25 → N26 → N11 | same, NE crest (toe 4 × 4.3) | 46 | +26 | same | deck E tip |
| E22 | N27 → N28 → N10 | same, NW crest | 66 | +26 | same | deck N |
| E23 | N12 / N11 / N10 → toes → plaza | walk down each crest, drop 2.3 + 2.3 | | −26 | walkable | plaza |
| E24 | N29 → N30 | kick chimney: run north, jump, strafe-kick W/E/W/E (feet ≈ 4.3 / 9.4 / 14.8 / 20.6), steer north | 11 gap, 20 up | +22 | kick 4 needs the E face above feet 21: E top 24. Kick-4 flight peaks feet 27.6: W block + rim screen top 30 | tower 18 × 18 |
| E25 | N30 → N31 → N9 | run east, jump off the roof edge (x −48), grab, release past x −31…−25 | 40 | +4 | release window 6 studs wide | deck NW |
| E26 | N30 → N32 | walk north (flush roofs, Y 22) | 21 | 0 | walkable | |
| E27 | N32 → N33 → N22 | slide the 26° ice chute (≈ 95 studs/s at the lip), run out east along z −45 | 108 | −22 | lane z −50…−40 clear (NE toe kept south of z −43) | Tag bridge foot |
| E28 | N22 → N21 | walk the bridge | 45 | +2 | walkable | islet |
| E29 | N4 → N5 → (step west along the gate ramp) → N34 → N35 | walk | 95 | +6 | walkable; avoids the chute foot | islet |
| E30 | N1 → N36 → N37 | walk + bridge | 85 | −7 | walkable | islet |
| E31 | N3 → N40 | hop over the pool kerb onto Slab_1 / Slab_2 | 3 | −0.2 | trivial; pool floors are solid (a miss = wade) | 7 × 6.6 |
| E32 | N40 → plaza | hop the outer kerb (E: toward the market; W: lands at the root stair foot N7) | 3 | −3 | trivial | |
| E33 | N2 → N38 → N17 | causeway → kerb → Slab_3 → Slab_4 → kerb → plaza by the crates | 25 | ≈ 0 | gaps ≈ 3: trivial | |
| E34 | N2 → N39 → N7 | causeway → Slab_5 → kerb → plaza by the stair foot | 18 | ≈ 0 | trivial | |
| E35 | N1 → N29 | yard lane (−24, 50) → (−40, 40) → (−52, 22) → chimney mouth | 75 | −3 | walkable | |
| E36 | N4 → market / yard | east–west way under the NE (bearing 67) and NW (340) roots | 80 | 0 | headroom ≥ 10.07 | |
| E37 | N17 → N22 | market street in front of E3 / E2 / E1 → Tag bridge | 95 | 0 | walkable | |

**40 nodes, 37 edges** (several edges are chains; 52 individual moves).

## (c) From here you see

| Node | From here you see | Capture |
|---|---|---|
| N1 spawn | the causeway running through the root hall to the gate portal; the SW stair (left), the SE crest (right), the bars, crane and chute | `N1_to_N3.jpg`, `N1_to_N7.jpg` |
| N3 causeway | the Grand Gate portal framed by the hall; bars and roofs to the right | `N3_to_N6.jpg` |
| N7 stair foot | the stair rising to the landing, bananas on the line, the crane | `N7_to_N8.jpg` |
| N8 landing | flight 2 rising to the deck rim (deck overhead right) | `N8_to_N9.jpg` |
| N10 deck N | the bars and E2 beyond the hut placeholder | `N10_to_N11.jpg` |
| N11 deck E tip | the bronze bars leading straight to E2's roof; E1 and E3 either side | `N11_to_N14.jpg` |
| N14 E2 | E1's roof below (north), the Tag islet and rock 3; E3 below (south) | `N14_to_N15.jpg`, `N14_to_N16.jpg` |
| N15 E1 east edge | rock 1, rock 2 behind it, rock 3 and the Tag gate | `N15_to_N18.jpg` |
| N18 / N19 | the next rock; from rock 2 both rock 3 and the Tag islet | `N18_to_N19.jpg`, `N19_to_N20.jpg` |
| N26 NE crest | E1's roof edge at eye level with its banana | `N26_to_N15.jpg` |
| N24 SE crest | E3's roof below with its banana | `N24_to_N16.jpg` |
| N17 crate foot | the crate staircase up to E3 (banana on top) | `N17_to_N16.jpg` |
| N23 / N25 / N27 toes | toe → knuckle → crest climbing away, banana on the crest | `N23_to_N24.jpg`, `N25_to_N26.jpg`, `N27_to_N28.jpg` |
| N29 chimney | the cream blocks with amber stripes, the crest banana, the ring above | `N29_to_N30.jpg` |
| N30 tower roof | the ring face-on with the deck and NW crest behind; north, the chute head | `N30_to_N31.jpg`, `N30_to_N32.jpg` |
| N32 chute head | the chute running east straight at the Tag islet and its bridge | `N32_to_N33.jpg` |
| N33 lip | the Tag bridge and islet ahead | `N33_to_N22.jpg` |
| N34 / N36 bridge feet | the islet gate and sign at the end of the bridge | `N34_to_N35.jpg`, `N36_to_N37.jpg` |

Every major node sees its next node; fixes made for sight: the crane post moved off the tower-roof → ring line and the ring turned to face the tower; banana B2 moved off the landing's eye line; cameras C5 / C6 moved (the new tree filled their old frames).

## (d) Loops

- **Beginner loop (walk + ramps/stairs only, no jumps):** N1 → ramp → causeway → hall → gate ramp → N6 (Courses gate) → back down → west along the gate ramp → Shop bridge → N35 → back → hall → east–west way → market street (E1 / E2 / E3 fronts, crate foot) → Tag bridge → N21 → back → spawn → west of the pools → N7 root stair → N8 → deck N9 → round the deck N10 → N11 → down the NE crest (two 2.3 drops) → plaza → yard lane → chimney mouth N29 / tower foot → Practice bridge → N37 → spawn. Reaches every landmark (gate, three islets, tree deck, market, yard, cascade) at walk speed.
- **Skill loop A — "Treetop to Tag":** spawn → root stair → deck → E tip → bars → E2 → drop E1 → rocks 1 / 2 / 3 → Tag islet → bridge → market street → crates → E3 → jump to the SE crest → climb to deck S → round to the E tip → bars again.
- **Skill loop B — "Yard circuit":** chimney mouth → 4 kicks → tower roof → grapple → deck NW → NW crest down → NW toe → chimney mouth; alt: tower roof → chute head → chute → Tag bridge.
- **Fastest spawn → Grand Gate:** straight down the causeway and through the hall: 137 studs, ≈ 4.6 s at sprint (driven in Play), no jump needed.
- **Spawn → each islet gate:** Practice: N1 → (−24, 50) → N36 → N37 (walk). Shop: N1 → hall → gate ramp west → N34 → N35 (walk). Tag: N1 → hall → east–west way → market street → N22 → N21 (walk), or the sky line via E07 → E08 → E10…E13.

## (e) Interactive elements

| Element | Purpose | Landing | Destination |
|---|---|---|---|
| Spawn ramp + cheek walls | leave/return to the spawn apron | causeway end | hall / gate |
| Gate ramp + front steps | reach the Courses portal at walk speed | threshold 16 × 6 | Grand Gate |
| SW root stair | beginner way up the tree | deck NW | deck ring |
| SE / NE / NW crests + toe steps | jump-hop way up (and walk-down way off) the tree; crests link to E3 / E1 | deck S / E / N | deck, E1, E3 |
| Monkey bars (bronze, timber rails) | deck → rooftops | E2 (parapet stops the run-out) | market roofs |
| Roof parapets (E1 N, E2 E, E3 S + E) | stop rim-side run-outs (measured void falls) | — | keep you on the roof |
| Roof huts / tower kiosk | art bodies with colliders; the E1 hut catches E2 → E1 sprints | — | — |
| Floating rocks 1–3 | E1 → Tag islet sky line | r 6 tops | Tag islet |
| Crate stack | ground → E3 roof (and back down) | 5 × 5 tops | E3 |
| Kick chimney (W 30 / E 24, low block 9 + crate 4.5 west) | skill climb to the tower | tower roof | grapple, chute |
| Grapple ring + crane | tower → deck shortcut over the NW crest | deck NW (release x −31…−25) | deck |
| Ice chute + lip | tower → plaza at speed | plaza run-out z −45 | Tag bridge |
| Cascade slabs (5) | hop lines across the pools | slabs / solid pool floors | crates (E), stair foot (W), market (upper E) |
| Bridges ×3 | islet access | islets | portal gates |
| Bananas (18, visual) | route markers on each line | — | — |

## (f) Dead ends

None that trap. Intentional terminals: the four portal gates (Courses, Shop, Tag, Practice — destinations by design) and the lookout deck's open SE sector edge (a lookout; every deck point has the stair / crests / bars / grapple-in). The E3 parapets and the tower screen are boundaries, not dead ends.

## Removed / changed for purpose

- **Trampoline removed.** At the tower's east face the NW root now overhangs the pad (underside 6–8) and the belfry kiosk sits in its landing; every other wall it could serve stands on the island rim, where its 1.6 s, 30–47-stud flight overshoots an 18-deep roof into the void (measured on E1 in Play). The tower roof keeps the chimney; E1 gains the NE crest jump.
- **Awning_E1 slide removed** (the NE root fills its run-out). The NE crest itself is the walk-down from that side.
- **Spawn side ramps removed** (they landed in the pools).

## Play-test record (2026-12-10, Play, real input)

Driver: `src/tools/Lobby2Probe.luau` — fires the real `CharacterContext.MoveAction` / `JumpAction` and `PeelMovement.Jump` / `Grapple` / `Slide` InputActions, camera pinned toward each waypoint each frame, sprint = a real held LeftShift (`user_keyboard_input`). Pass = the final ground part is the target. **All 37 edges were input-driven**; none simulated. The cascade hop lines (E31–E34) were driven but the slabs are inside solid pools, so "landed in the pool and waded out" also counts as the route working.

| Edge | Speed | Result | Attempts | Observed |
|---|---|---|---|---|
| E01–E03 spawn → gate | walk / sprint | PASS / PASS | 2 / 1 (after ramps) | earlier build: 2-high then 1-high risers stalled a walk → ramps |
| reverse gate → spawn (ramp up) | walk / sprint | PASS / PASS | 1 / 1 | |
| E04–E05 spawn → stair → deck | walk / sprint | PASS / PASS | 1 / 1 | deck in 3.3 s at sprint |
| E06 deck ring | walk | PASS | 1 | |
| E07 bars → E2 | walk (take-off x 19.5 / 20.5 / 21.5) | 3/3 | 3 | lands x 52.2–63.4 |
| E07 bars → E2 | sprint (take-off x 18.5 … 22.5), W held 1.5 s after landing | 5/5 | 5 (+5 earlier: 4/5 with a 2-high parapet, 0/5 with none) | lands x 64.4–66.0, stopped by the 3.5 parapet |
| E08 E2 → E1 | walk / sprint, W held | PASS / PASS | 1 / 1 | sprint stops on the E1 hut |
| E09 E2 → E3 | walk / sprint, W held | PASS / PASS | 1 / 1 (sprint failed into the void before the parapet) | lands z 21.7–26.6 |
| E10–E13 rocks | walk / sprint | PASS / PASS | 3 / 3 | walk lands rock 1 at x 79.4 (rim 79): margin 0.4 from where it jumped (1.2 short of the edge) |
| E14 NE crest → E1 | walk / sprint | PASS / PASS | 2 / 2 | walk lands x 46.1–46.3 (edge 46): tight at walk |
| E15 E1 → NE crest | walk / sprint | PASS / PASS* | 2 / 2 | *sprint landed on the crest's far edge once, on the root shoulder once |
| E16 SE crest → E3 | walk / sprint | PASS / PASS | 2 / 2 | |
| E17 E3 → SE crest | walk / sprint | PASS / overshoot | 2 / 2 | sprint lands on the root shoulder (Y 15.5) next to the crest |
| E18 crates up | walk | 3/3 | 3 (+1 fail = probe timing) | |
| E19 crates down | walk | PASS | 2 | |
| E20–E22 toe → crest → deck | walk ×3 / sprint ×3 | 3/3 / 3/3 | NW sprint failed 1/1 on 4.3-deep toes (Jump against the knuckle = wall kick) → toes 6.3 deep → 3/3 | |
| E23 deck → crests → plaza | sprint / walk | 3/3 / 3/3 | | |
| E24 chimney | sprint, steer north 0.6 s | 6/6 (final build) | 6 | kicks at feet 4.3 / 9.4 / 14.8 / 20.6 |
| E24 chimney | sprint, NO input after kick 4 | 6/6 (final build) | 6 (0/6 with W top 26, 1/6 with 28) | lands on the roof or drops back in |
| E25 grapple → deck | sprint | 5/5 (release x −31…−25) | 5 (+1 fail at release x −34 → plaza) | |
| E26 tower → chute head | walk | PASS | 1 | |
| E27 chute → Tag bridge | sprint | PASS | 2 | 95 studs/s at the lip |
| E28–E30 bridges | walk | 3/3 | 3 | |
| E31–E34 cascade | walk | 4/4 + 1 (W upper slab ends on the stair foot) | 5 | |
| E35–E37 lanes | walk | 4/4 | 6 (2 probe lines clipped a root leg / E1's corner: re-routed) | |

**Snag scan** (Edit, raycast every 0.2 studs along 30 route lines incl. three hall lines, stair, crests, roofs, bridges, chute run-out, lanes): no unintended lip 0.2…4.5. Remaining steps are intended (stair ramps, toe steps + knuckles, cascade kerbs, crates) or root-foot bumps (≤ 1.4) right before the SE / NE toes. The shop lane avoids the chute foot by using the gate ramp. **Headroom:** no collidable part within 7.5 above any route line; the hall keeps ≥ 13 (builder contract), the east–west way ≥ 10.07.

## Fixed cameras

| Id | Camera | Look at |
|---|---|---|
| C1 hero | (0, 11, 84) | (0, 19, 0) |
| C2 aerial | (0, 62, 156) | (0, 14, −8) |
| C3 gate | (−6, 8, 64) | (0, 18, −40) |
| C4 market | (22, 8, 54) | (58, 12, −10) |
| C5 yard | (−50, 8, 34) | (−56, 13, −14) |
| C6 deck | (−13, 33, 12) | (−4, 0, 62) |
| C7 edge | (−64, 5, 50) | (−94, −2, 72) |
| C8 underside | (130, −60, 90) | (0, −30, 0) |

Sun for `LANTERN`: ClockTime 15.15, GeographicLatitude −45.85 (unchanged; verified in Play during the captures).

## Oracle layout sign-off (separate from art) — 2026-12-10

> **SUPERSEDED for locking purposes (2026-12-10, D28).** This sign-off covered the small core before the expansion. The whole expanded layout must pass `layout-gate.md` (two consecutive clean rounds of play-test, flow, second opinion and Oracle review) before it is locked and art integration starts.

**SIGNED OFF as the layout to dress**, on this evidence: the route graph above (read in full: 40 nodes, 37 edges, margins from live Config), the Play record (every edge driven with real input, none simulated; chimney 12/12, bars 8/8, grapple 5/5; snag and headroom scans clean), and the captures in `shots/layout/` (`top.jpg`, `C1`, `C2`, `N11_to_N14`, `N29_to_N30` looked at: the gate is framed through the hall from spawn; the bars point straight at E2 with bananas on the line; the chimney reads as two cream blocks with the ring above). Every element in table (e) has a purpose, a landing and a destination; there are no dead ends that trap.

Conditions the art must meet (these are layout facts, not style choices):
1. **No invisible walls.** The rim-side parapets (E1 north, E2 east, E3 south + east, chute head west + north; 3.5 above the roof) and the tower's west screen (to Y 30) must be covered by visible art of the same height: a real balustrade on those sides, a belfry arcade wall on the tower. Players must see what stops them.
2. **Ramps read as stairs.** The spawn stair, gate ramp and gate front steps are collision ramps; the art treads sit on them and must not add collision.
3. **Toe steps are roots.** The three 2.3-high toe steps in front of the SE / NE / NW knuckles get a flat-topped root-toe dress so the way onto a crest is visible.
4. **Trampoline: not in this lobby.** It was removed because no position gave it a safe landing (measured: its flight overshoots every roof into the void). Accepted. Reference images that still show one are look-only; it is dropped from the next image round. The bounce readable is taught in the courses instead.
5. Kick blocks keep the measured sizes (W top 30, E top 24, gap 11); they stay plain cream with one amber stripe.

Known soft spots, accepted for now and to re-test after dressing: roof → crest jumps are walk-speed jumps (at sprint you land on the root shoulder, still on the root); walk-speed jumps onto rock 1 land 0.3–0.4 past the edge; the grapple reaches the deck only if released between x −31 and −25.

---

# EXPANSION (2026-12-10) — layout pass 2

Owner: "the map is a little small". Intent: `expansion.md`. Built by `src/tools/maps/Lobby2.luau` (collision lock **`503891245` over `366` rows**, 338 colliding parts, 529 BaseParts all with a dress slot; Hub / Course_0…3 instance counts unchanged 1700 / 555 / 903 / 145 / 1316). Driven in Play with `src/tools/Lobby2Probe.luau` (new: `P.kick`, `P.swing`, `P.firstLand`). Captures: `shots/layout2/`. Footprints: `lobby2-collision.json`. **This expansion is not locked:** it must pass `layout-gate.md`.

The core above does not move. What changed in it: the three islets became districts on the same bridge feet and bearings; E2's hut box (x 58.5…68.05, z 2…12.05, top 30.8) and the trunk (r 8 for Y 24…32, r 12.5 for Y 32…40, nothing above) per the modellers; shopfront awnings, House_B balcony, market stall and the spawn coping got colliders (rulings below); the cascade swing ring.

## X-a. Extra movement numbers (live Config)

- **Pad** (`Config.Pad`, WorldFX): normal speed set to 0.558 × Power, rest of the velocity kept, flight on v6 air (rise 61.07, fall 91.61; no drag below 30.54). Garden trampoline Power **67** → vy 37.4, apex 11.4 above the pad.
- **Launch hoop** (`Config.LaunchHoop`, Movement `tryHoop`): fixed `Speed` attribute → launch exactly that speed along (axis × AimDist 34 − crossing offset); crossing must be ≤ 5 from the centre **in the tilted disc plane** (a vertical miss of d becomes d / cos pitch). Flight on `Config.LegacyArc` (g × 0.77 rising, × 0.7 falling, −0.3 g inside |vy| < 10; g = 196.2). Arcs simulated (`scratchpad/full.py`) for every approach (walk / sprint × run-off / jump 0…6 before the edge) and then driven.
- **Slide** down a ramp: + 244 × sin(slope) per second, so any held slide down a 12–22-stud drop leaves at 58–95 studs/s; it ends only against a wall (BlockFrac 0.6). Every slide run-out below therefore ends on a long lane or head-on into a wall, never at an edge.
- **Wall kick**: out 25.06, vy 27.48. **Monkey bars**: FlowLab.luau:396 spacing (3 bars 7 apart, first 2.5 out, take-off + 9.5, −0.5 each; landing roof 27.5 past the take-off edge, as E07).

## X-b. New nodes

Local to O, x east, z south. θ = promenade angle round the trunk (0 = due south, 90 = due west).

| Id | Name | Position | What it is |
|---|---|---|---|
| N36 / N37 | Sprout Garden bridge foot / Practice gate | (−54, 0, 41.4) / (−154.9, 2, 118.6) | foot unchanged; gate on the garden's far rim |
| N41 | SG rest platform | (−78.0, 1, 59.8) | 12 × 12 mid-bridge; stair B arrives at its west side |
| N42 | SG porch | (−104.8, 2, 80.3) | 12-wide porch + 36-wide landing through the hedge |
| N43 | Garden bowl / trampoline | centre (−133.4, −5, 102.2) | bowl floor r 11 at −5; pad (10 × 10) flush in the middle |
| N44 | Garden terrace | ring r 11…34, top 2 | hedge r 33…34.5 to Y 9 all round except the porch |
| N45 | Lookout planter | (−146.2, 8.5, 85.5) | 10 × 10, top 8.5; kick blocks A / B 6 off its ±u faces; tall sprout on it |
| N22 / N21 | Kite Pier bridge foot / Tag gate | (50, 0, −46) / (159.4, 2, −92.3) | foot unchanged; floating rock 3 still lands on the district's SW rim |
| N46 | KP rest platform | (78.5, 1, −56.9) | |
| N47 | KP yard | (106.4, 2, −67.6) | district r 32 at (136, 2, −78.8) |
| N48 | Hand cart / ledge course | cart (114.5, 6.5, −95.5) | cart 4.5, ledges x 119 / 131 / 143 (10 × 3, tops 10.2 / 13.9 / 17.6) on W2's south face |
| N49 | W2 roof | (126, 22, −104) | x 110…154, z −110…−98, parapets N / W / E |
| N50 | W1 roof (hoop run-up) | x 126, z −70.5…−32, top 20 | 12 wide, balustrades both sides, 38.5 long |
| N51 | Hoops A / B | (126, 22.5, −29.5) / (126, 28.3, −8.4) | A pitch 30° Speed 85; B pitch 60° Speed 80 |
| N52 | Pier deck | x 120…132, z −52…2, top 2 | the catch under the whole hoop line |
| N53 | Sky islet 1 | (126, 38, 16), r 12 | leaf wall on the south rim (to Y 44) |
| N54 | Sky islet 2 | (63.3, 46, −56), r 10 | the loop's top; sky mast (no collision) |
| N34 / N35 | Lantern Wharf bridge foot / Shop gate | (−40, 0, −56) / (−154.7, 6, −82.7) | |
| N55 | LW rest platform | (−70.1, 3, −60.6) | |
| N56 | Wharf | centre (−130.9, 6, −70), r 32 | shop house, notice board, lantern mast |
| N57 | Dock head | wharf rim toward the promenade | stair (27.9°) and ice slide (35°) side by side |
| N58 | Dock | 16 × 25 at −6 | balustrades both sides |
| N59 | Boardwalk + slide-under beam | 10 wide, −6 → −10 | beam bottom 3.8 above the deck, half way |
| N60 | Stair A head | plaza rim θ 30 (−35, 0, 60.6) | 14-wide ramp down to the lane (22.6°) |
| N61 | Lane under the SG bridge | θ 52, Y −10 | headroom 8.3 under the bridge |
| N62 | Stair B foot | θ 81.5, r 90, Y −10 | ramp (16.5°) up the outer band to the SG bridge |
| N63 | Lane north end / boardwalk junction | θ 94, r 77, Y −10 | |
| N64 | Cascade ring | (16, 42, 31) | grapple, no crane (art: chain from the SE crown petal) |
| N65 | Market stall roof | x 39…47, z 41…47, top 9 | beside Crate_2 |
| N66 | Spawn coping | (42, 44) → (27, 62), 3 wide, top 6 | the spawn balustrade's walkable top |
| N67 | House_B balcony | x 52…60, z 12…14.5, top 11 | on E2's **south** face, facing E3 |

## X-c. New edges

Margins: short = reach − gap, long = landing depth − reach. Play results: walk / sprint attempts, all with real input.

| # | From → to | Move | Horiz. | Δh | Margin (Config) | Landing | Play |
|---|---|---|---|---|---|---|---|
| X01 | N36 → N41 → N42 | walk the bridge, rest platform | 60.5 | +2 | walkable (1.9°) | porch 12 wide | 1/1 |
| X02 | N42 → N43 | bowl ramp 25.8° | 14 | −7 | walkable | floor r 11 | 1/1 (and in every pad run) |
| X03 | N43 → N44 | **trampoline**, any direction | lands r 11…25 | +7 | walk landing ≥ 0.6 above the lip; hedge 8+ beyond the longest landing | terrace 22 deep + hedge 7 | walk 10/10, sprint 11/11, slide 5/5 |
| X04 | N44 → N43 | ramp, or drop 7 into the bowl | | −7 | | | 1/1 |
| X05 | N44 → N45 | **single kick**: run at block A or B, jump, kick back onto the planter | 6 | +6.5 | jump-up limit 4.5 < 6.5 (kick needed); kick feet 1.9…4.4 all landed | planter 10 × 10 | 6/6 |
| X06 | N45 → N44 | drop | | −6.5 | | | 1/1 |
| X07 | N44 → N37 | walk to the gate | ≤ 30 | 0 | | | 1/1 |
| X10 | N22 → N46 → N47 | bridge + rest | 61 | +2 | walkable | yard | 1/1 |
| X11 | N47 → N48 → N49 | **ledge course**: cart +4.5, ledges +3.7 ×3 (gaps 2), roof +4.4 | 2 per gap | +20 | walk reach at +3.7 = 11.2 vs 12 to a ledge's far end (0.8 from the very edge); sprint overshoots (walk line) | ledges 10 × 3 | walk 4/5 (the miss drops to the yard, ≤ 14) |
| X12 | N49 → N50 | **monkey bars** (E07 construction) | 27.5 to the roof | −2 | lands 13…17 into a 38.5 roof | W1 roof | walk 3/3, sprint 5/5 |
| X13 | N50 → N51 → N53 | **hoops**: run the roof, leave its end (jump or not) through A → B → SI1 | 50 from the roof end | +18 | sim: worst in-plane offset A 4.2 / B 2.5 of 5; apex 3.8 above the landing | SI1 r 12 + leaf wall | walk 4/4, sprint 10/10 (incl. run-offs at x 123 / 129 and no input in flight); landing spread x 124.9…127.1, z 19.1…21.7 |
| X14 | N50 → N52 | drop off the W1 north end / walk the pier | | −18 / 0 | | | 1/1 |
| X20 | N53 → N54 | rope bridge (balustrades = rope rails) | 45.6 | +8 (10°) | walkable | | 2/2 (both ways) |
| X21 | N54 → N14 | **sky chute** 31.1°, along x 63.3, onto E2's roof | 36.5 | −22 | slide exit ≈ 75: stops head-on against the House_B hut face (x 58.5…68.05) | E2 roof | slide 10/10 (stop z −3…0.7), walk down 2/2, walk up 2/2 |
| X30 | N34 → N55 → N56 | bridge + rest | 61 | +6 | walkable | wharf | 1/1 |
| X31 | N56 → N57 → N58 | dock stair 27.9° / **ice slide** 35° | 23 / 17 | −12 | slide exit ≈ 76; run-out along dock → boardwalk → lane | dock 25 long | stair 1/1 each way; slide 15/15 safe |
| X32 | N58 → N59 → N63 | boardwalk, **slide under the beam** | 21.5 | −4 | slide profile 3.47 under 3.8 (standing is stopped by the beam) | lane | 3/3 (sliding); standing blocked as intended |
| X40 | N1 → N60 → N61 | stair A 22.6° | 24 | −10 | walkable | lane 14 wide | walk 3/3, sprint 1/1 |
| X41 | N61 → N62 → N63 | lane with hurdles H1 / H2 (θ 62 / 68, 2 high, one jump clears both at sprint; at walk you land on H1 / H2's top and step off) and H3 (θ 86) | 64 | 0 | sprint jump 21.8 over 8-apart hurdles; nothing within 7.5 overhead except the SG bridge (8.3) | | sprint lap 1/1, walk both ways 3/3 |
| X42 | N62 → N41 | stair B 16.5° up the outer band to the SG bridge / rest platform | 37.7 | +10.9 | walkable; top flush ±0.17 with the bridge | bridge 8 wide | 3/3 up, 1/1 down |
| X43 | N63 ↔ N59 | junction (boardwalk 46° off the lane) | | | a fast slider from LW is stopped by the lane's inner retaining wall or turns | | in X31 |
| X50 | N16 → N64 → west plaza | **cascade swing**: run west on E3 (z ≈ 27), jump off, grapple, release at x 10…−10 | ≈ 95 | −13.5 | ring 39 from the take-off (range 60); swing clears the SE crest bodies (z ≤ 28.5) | plaza x −39…−58; a late release lands on the Promenade lane | 10/10 (5 with the crane, 5 after its removal) |
| X51 | N16 → Crate_3 → N65 → N66 → N1 | **bunting run** | | −13.5 | drops 4.5 / 3 / 3 (walk-offs) | stall 8 × 6, coping 3 wide, apron | 3/3, reverse (jump-ups 3, 3, 4.5) 1/1 |
| X52 | N16 → N67 | jump north off E3; E2's wall catches you onto the balcony | 3.5 gap | −2.5 | any walk / sprint jump hits the wall above the balcony and drops onto it | balcony 8 × 2.5 | 4/4; back to E3 (+2.5) 1/1 |
| X53 | awnings → street | slide off | 5 | −8 | | plaza / SE root foot | 3/3 |

**Old graph re-run once** (after the build): E01–E03, E04–E06, E07 (walk + sprint, lands x 52.8 / 65.8, parapet stop), E08, E09, E10–E13 (rock 3 → Kite Pier ground), E14, E15, E16, E17, E18, E19, E20–E22 (three crests to the deck), E24 chimney, E25 grapple (release −27.9 → Deck_5), E26, E27, E28–E30 (bridges, now with rest platforms), E31–E32, E35, E36, E37: all pass. **Pre-existing finding (not introduced here):** the ice chute's run-out (E27) heads due east along z −45 at ≈ 95; the Kite / Tag bridge starts at (50, −46) heading ESE, so an unsteered slider can leave the bridge's north edge near x 58 into the void. Same foot and bearing as before; flagged for the layout gate.

**Snag scan** (raycast every 0.2 along 16 new route lines: lane at r 72 / 77 / 82, stairs A / B, boardwalk + dock, dock stair, SG bridge → floor, terrace ring r 27, KP bridge + yard, W1 / W2 roofs, pier deck, LW bridge + wharf, rope bridge, sky chute, coping): only intended lips (hurdles 2.0, pier end rail, a 0.5 tread nose at the dock-stair head). One real fault found and fixed: the boardwalk's balustrade ends did not meet the lane balustrade (a stub in the lane and a matching opening to the void); each now ends where its own line crosses r 84. **Headroom:** no collider within 7.5 above any new route line.

## X-d. From here you see

| Node | From here you see | Capture |
|---|---|---|
| N1 spawn (SW view) | the Sprout Garden hedge ring and tall sprout across the bridge; Lantern Wharf's lantern mast, shop and gate; the plaza edge where stair A drops | `N1_to_N60.jpg` |
| N60 stair A head | the ramp dropping under the rim, the SG bridge over the lane | `N60_to_N61.jpg` |
| N41 SG rest | the porch, the Practice gate framed in the hedge, the sprout | `N41_to_N42.jpg` |
| N42 porch | the bowl ramp, the trampoline, the gate, planter and kick blocks | `N42_to_N43.jpg` |
| N43 bowl floor | the pad underfoot, the terrace lip and the gate above it | `N43_to_N44.jpg` |
| N44 terrace | the planter between its two kick blocks; the tree beyond | `N44_to_N45.jpg` |
| N47 KP yard | the cart and the three ledges climbing W2; the bars overhead | `N47_to_N48.jpg` |
| N49 W2 roof | bars → W1 roof → hoops → Sky islet 1 in one line | `N49_to_N50.jpg` |
| N50 W1 roof | Sky islet 1 framed inside hoop A | `N50_to_N51.jpg` |
| N53 Sky islet 1 | the rope bridge rising to the sky mast on islet 2 | `N53_to_N54.jpg` |
| N54 Sky islet 2 | the chute mouth between its walls, E2's hut beyond | `N54_to_N14.jpg` |
| N56 wharf | the lantern mast at the dock head (the stair / slide drop out of sight: art needs an entrance) | `N57_to_N58.jpg` |
| N58 dock | the boardwalk, the slide beam, the lane and the garden beyond | `N58_to_N63.jpg` |
| N63 lane north end | H3, stair B rising, the SG bridge and sprout | `N63_to_N62.jpg` |
| N62 stair B foot | the ramp up to the SG bridge | `N62_to_N41.jpg` |
| N16 E3 roof | the cascade ring face-on (west); the stall and coping (south); E2's south wall with the balcony | `N16_to_N64.jpg`, `N16_to_N65.jpg`, `N16_to_N67.jpg` |
| N10 deck north | Kite Pier (W2 + ledges, masts, gate), Sky islet 2 + mast, the rope bridge, SI1 | `N10_to_KP.jpg` |
| N10 deck NW | the yard tower hides Lantern Wharf (only its mast top shows); LW reads from the spawn terrace instead | `N10_to_LW.jpg` |

Landmarks: Sprout Garden (hedge ring + tall sprout) from spawn and the deck; Kite Pier (workshops, kite masts, hoops) from the deck; Lantern Wharf (lantern mast + shop) from spawn; Sky islets (green discs, sky mast) from spawn (C1) and the deck.

## X-e. Loops

- **Promenade lap (≈ 360):** spawn → stair A → lane (H1+H2, H3) → boardwalk (slide under the beam) → dock → dock stair → wharf → LW bridge → plaza → spawn. **Short lap (≈ 120):** stair A → lane → stair B → SG bridge → plaza → stair A. Driven: sprint lap with slides 1/1; walk short lap 1/1; reverse 3/3.
- **Sky Loop:** deck → bars → E2 → E1 → rocks 1–3 → Kite Pier → (ledges → W2 → bars →) W1 roof → hoops → Sky islet 1 → rope bridge → Sky islet 2 → chute → E2 → … Every leg driven (X11–X21, E07–E13).
- **Sprout Garden loop:** porch → ramp → bowl → trampoline → terrace → kick → planter → drop → terrace → porch → bridge. Back to spawn: bridge → plaza, or stair B → lane → stair A.
- **Kite Pier loop:** yard → cart / ledges → W2 → bars → W1 → drop off W1's north end → yard (or → hoops into the Sky Loop). Back to spawn: bridge → market street, or the Sky Loop down to E2.
- **Lantern Wharf loop:** wharf → ice slide → dock → stair → wharf. Back to spawn: bridge → plaza, or the boardwalk → lane → stair A.
- **Roof loop to spawn:** E3 → crate 3 → stall → coping → spawn apron (and reverse: a new way up to the market roofs from spawn).
- **Easy line vs skill line:** every district has a walk-only line (bridges, ramps, stairs, pier deck); the skill lines are the pad, kick, ledges, bars, hoops, slides and the swing.

## X-f. New interactive elements

| Element | Purpose | Landing | Destination |
|---|---|---|---|
| Garden trampoline (Power 67) | teaches bounce out of the bowl | terrace r 11…25 (hedge at 33) | terrace, kick lookout, gate |
| SG kick blocks A / B (cream + amber, top 12) | teach one kick | planter top 8.5 | lookout / sprout |
| Hand cart (4.5) | first step of the ledge course (the art cart) | cart top | ledges |
| Ledges ×3 (10 × 3) | ledge course up W2 | next ledge | W2 roof → bars |
| KP monkey bars ×3 | W2 → W1 | W1 roof | hoop run-up |
| Hoops A / B | climb to the sky | Sky islet 1 + leaf wall | rope bridge |
| Rope bridge | SI1 → SI2 | SI2 | sky chute |
| Sky chute | way down | E2 roof, hut face stops you | market roofs / E08 / E09 |
| Dock stair + ice slide | wharf ↔ dock | dock | boardwalk / promenade |
| Slide-under beam | the lap's slide move | boardwalk | lane |
| Hurdles ×3 (2 high) | the lap's jump rhythm | lane | lane |
| Stairs A / B | plaza ↔ lane; lane ↔ SG bridge | lane / bridge | lap |
| Cascade ring | market roofs → west side | plaza west / lane | SG bridge, stair A |
| Market stall + spawn coping | roof loop back to spawn | stall / coping / apron | spawn |
| Awnings ×3 | slide-off from a roof drop | street | market street |
| House_B balcony | ledge between E3 and E2 | balcony | back to E3 / the alley |
| Rest platforms ×3 | mid-bridge pause, stair B arrival | | districts |

## X-g. "Looks runnable" rulings (style.md §8b)

| Element | Ruling | Note |
|---|---|---|
| Shopfront awnings (E1, E2, E3) | **surface** — slide-off wedge, 8 at the wall → 6.2 at 5 out | 3/3 safe; E3's moved to z 18.5…26.5 (it dropped you against Secondary_2_Leg) |
| House_B balcony | **surface** — on E2's **south** face (x 52…60) | west-face version (lengthwise jump along the wall) landed 2/5, so the art should move the balcony to the south face |
| Market stall roof | **surface** (flat, top 9) | part of the bunting run |
| Spawn balustrade coping | **surface**, 3 wide, top 6 | over the plaza all the way from the stall to the apron (no void side) |
| Promenade / pier / roof / dock / boardwalk balustrades | **surface** (1.5-wide top, 3.5 above the walk) | reachable by a jump; outer side is the void — a choice, not a launch |
| Rope-bridge rails and sky-chute walls | collision tops are 1.5 wide | **mismatch**: the art is a rope / trough lip; either the art adds a flat handrail cap or these become rope colliders in the next pass |
| Hedges (garden, leaf wall) | **not a surface** — 7 / 6 above the walk, out of jump reach | |
| Kick-block tops (SG, top 12) | surface by accident (reachable from the planter +3.5) | harmless, 2 deep |
| Landmark masts (sprout, kite, lantern, sky) | **not a surface** — no collision, thin pole | art keeps them visibly thin / out of reach |
| Notice board | **not a surface** (no collision, flat board) | |
| Shop house roof (Y 19) | **not a surface** — 13 above the wharf, nothing reaches it | art keeps it pitched |
| Hand cart | **used**: it is the ledge course's first step (box 5 × 5 × 4.5 → the cart mesh 6 × 4 × 5 must top out at 4.5) | benches stay cut |

Parkour fill instead of props: the ledge course (W2), a bar line between roofs (W2 → W1), launch hoops, hurdles, a slide beam, a swing ring. The "rope or rail line between two roofs" uses the monkey-bar mechanic (Config.MonkeyBar); no new mechanic was invented.

## X-h. Cut / changed, and why

- **Sky chute into the deck** (intent: "lands on the deck's east side"): built and driven first; sliders hit the trunk off-centre at ≈ 58, slid round it and 2/7 fell off the deck's open SE sector. Now the chute lands on **E2's roof** and ends head-on against the House_B hut face (10/10).
- **Sky islet heights 44 / 54 → 38 / 46:** with every approach (walk / sprint, run-off or jump up to 6 before the edge) inside the 5-stud hoop radius, two hoops climb ≈ 20 above a roof; W1's roof is 20, so SI1 = 38, SI2 = 46 (+8 by the rope bridge).
- **A second plaza stair (B)** cannot land on the plaza: the yard tower, chute head, kick chimney and the Shop bridge fill the whole NW rim. Stair B rises instead to the **Sprout Garden bridge** beside its rest platform (the bridge is the way back to the plaza).
- **Promenade "south" portion** under the spawn terrace: the apron's underside (−5) leaves 5 of headroom over a −10 lane; the lane starts at θ 48 with stair A at θ 30…48.
- **Walker stair to the W1 roof:** no ≥ 28-stud run fits beside W1 inside the district; beginners walk the pier deck (under the hoop line) instead.
- **Balcony on the west face:** moved (see rulings).
- **Cascade crane post and jib:** removed (it collided with the tree's crown in the art); the ring hangs on a chain from the SE crown petal.

## X-i. New meshes needed (≤ 10, beyond the existing kit; not modelled)

1. **GardenBowl** — terraced garden ring with a sunken bowl (r 34, bowl r 11, 7 deep) and the porch / ramp cut: the Sprout Garden ground.
2. **Hedge** — clipped leaf-wall segment (≈ 18 × 7 × 1.5), shared by the garden rim and Sky islet 1's back wall.
3. **Hoop_Launch** — coral launch ring (10 opening) with a kite tail marker: the two Sky Loop hoops.
4. **Workshop** — long-eaved flat-roof workshop (12 × 20 × 20 and 44 × 12 × 24) with a roof balustrade; W1 continues as a covered pier roof.
5. **HighIslet** — floating sky islet (r 10–12, 6 thick, grass top, hanging roots): Sky islets 1 and 2.
6. **RopeBridge** — 6-wide plank span with rope hand-lines on posts (≈ 46 long, 10° rise).
7. **Promenade_Deck + Promenade_Skirt** — curved lane segment (6°, r 70…84) with the plaza's retaining wall under the rim.
8. **Hurdle / SlideBeam** — one low timber hurdle (14 × 2 × 1.9) and a beam on two posts (13 wide, bottom 3.8): the lap's obstacles.
9. **Landmark_Sprout** — giant sprout (stem 3 × 30 + two leaves) on the lookout planter.
10. **Mast set** — kite mast with windsock / kites (Kite Pier, ×2), lantern mast (Lantern Wharf), sky mast (Sky islet 2).

Everything else maps to existing kit pieces (balustrade, bridge span, stairs, crates / cart, stall, awnings, houses, signs, bollards, chute trough). The coverage audit (`python src/art/coverage_audit.py`, assets.md §F) lists every slot without accepted art; its NEW list is reproduced with sizes and player use in `lobby2-build-notes.md` → "Coverage: NEW slots".

## X-j. Fixed cameras (added / re-aimed)

| Id | Camera | Look at |
|---|---|---|
| C2 aerial (re-aimed) | (0, 150, 215) | (0, −12, −8) |
| C9 Sprout Garden | above the porch, 52 back toward the core, Y 24 | the bowl / planter |
| C10 Kite Pier | (178, 44, −18) | (122, 16, −62) |
| C11 Lantern Wharf | 68 out along the dock line, Y 22 | the wharf |
| C12 Promenade | θ 88, r 118, Y 6 | θ 62, r 76, Y −10 |
| C13 Sky islet 2 → tree | (57, 57, −47) | (0, 24, 0) |

Captures (`shots/layout2/`, Play, LANTERN 16.03 / 69.75 read back, HUD ScreenGuis off, character hidden, camera pinned): `top.jpg` (straight down, FOV 30), `C1…C13.jpg`, 20 node views listed in X-d.
