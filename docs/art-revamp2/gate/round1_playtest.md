# Layout gate, round 1, check 1: play-test pass (PARTIAL)

Tester: an independent Opus agent (did not build the layout). Date: 2026-12-10/11. Build: `Lobby2.luau` rebuilt in Edit and checked → `checksum 503891245 over 366`.
Method: Play mode with real input through the movement system: `CharacterContext.MoveAction` / `JumpAction` + `PeelMovement` actions, with the camera pinned toward each waypoint. Walk = no Shift. Sprint = a real held LeftShift (`user_keyboard_input`), checked with `UserInputService:IsKeyDown` and a top speed of 30.
Drivers: `src/tools/Lobby2Probe.luau` (unchanged), plus two new files: `src/tools/Lobby2GateProbe.luau` (a copy of `P.drive` whose jump marks fire only when grounded, variant runs for miss cases, batch runner, escape test) and `src/tools/Lobby2GateSpecs.luau` (a drive spec for every edge tested).

**Status: INCOMPLETE.** The Oracle stopped the session part-way through for wrap-up. Every core edge E01–E37 was driven at **walk**. Of the expansion edges, only X01, X02, X03 and X05 were driven at walk. **Almost nothing was driven at sprint** (E01–E03 only, once). Sections B–F were covered only by what came up along the way. The list of untested items is at the end. Round 1 cannot pass on this record. The next play-test has to cover the sprint column and the X-edges.

About 300 driven runs in total, plus about 25 short diagnostic runs (jump apex, headroom, crate timing).

## FINDINGS

Severity follows `layout-gate.md`. IMPORTANT means a player can get stuck, fall unfairly or be misled, or a route fails at one of the two speeds. Everything else is MINOR.

| Id | Sev | Where | What happens | Reproduce | Suggested fix (one line) |
|---|---|---|---|---|---|
| **R1-01** | **IMPORTANT** | E10, E1 roof east take-off; local x 52…66, z −22…−16 | The **Sky Loop chute (`SkyChute`, x 59.8…66.8) passes 7.3–10.9 above E1's roof** over its east strip (raycasts: 9.7 at (60…64, −20)). Any running jump there bumps the head: the apex is cut to **+2.9** (measured 5×: +2.9 / 3.0 / 3.3 / 2.9 / 2.9), against +4.6 elsewhere on E1 (z −24 / −27 / −30: +4.63 / 4.67 / 5.16). E10 (E1 → rock 1) at **walk: 0/5 + 0/3 diagnostic runs**. Each one falls short of rock 1 (feet at Y 8.2–8.9 by x 77.6–78.1, rim 79) into the void. **Unfair:** the player jumps at the edge as intended, and the ceiling is overhead, out of view. | Walk east on E1 along z −20.5 from x 52 and jump at x 63.7 (`S.E10`). | Re-route or raise the sky chute so it clears E1's take-off strip by at least 10.5, or move the E1 → rock 1 line out from under it. |
| **R1-02** | **IMPORTANT** | E27, ice chute run-out → Kite/Tag bridge; void at local x 88–99, z −43.5…−44.4 | A player who slides down the chute and **keeps holding slide + W without steering** (camera east, the chute's own line) slides along z −45 past the bridge's north edge (the bridge heads ESE from (50, −46)) and **falls into the void: 4/4**, at 86–95 studs/s. A player who walks down the chute without sliding and keeps going east also walks off the bridge's north edge at x 58–69 (2/3). The route itself carries you off, so the fall is **unfair**. This is the builder's pre-existing note, now confirmed. | `S.E27u`: slide at (−57, 21.5, −45), look and hold toward (150, 0, −45). | End the run-out head-on into a wall or onto a lane aligned with z −45, or put a rail on the bridge's north edge where the chute line crosses it. |
| R1-03 | MINOR | E14, NE crest → E1 (a sprint edge in the graph), at walk | Run along the crest top and jump at its east edge: walk 6/7 land on E1. Up the crest's natural line, turning at the top: 1/3. Jumping 1.5 early: 0/4. Misses land on the plaza, or on `Awning_E1`'s north end at (41.6…44.6, 4.3…7.5, −17…−18.6), where with **no input the character hangs on the awning corner for 5+ s**. Any input frees it (escape test 8/8 directions); not a soft-lock. | `S.E14`, walk. | Cap or round the awning's north end, or extend it to the root. |
| R1-04 | MINOR | E17, E3 → SE crest (graph: walk edge), at walk | 9/11. The 2 misses drop to the plaza at (37.8…39.8, 15…16): a fair, visible fall with recovery by walking. The walk margin is thin even at the intended speed. | `S.E17` | Widen the crest landing by about 1, or shorten the gap. |
| R1-05 | MINOR | E07, deck E tip → bars → E2, at walk | 9/11 land on E2 (first contact x 57.5–60.6). 2/11: the jump mark on the downslope of `RootNE_Crest_12` (Y 25.7 vs gap floor 26) did not lift the player. They ran off the tip, down `Crest_11`, and landed on `Awning_E2` (Y 7.4) → street. Fair (visible); possibly probe timing. | `S.E07` | Make the take-off strip flat to the tip (crest 12 flush with the gap floor). |
| R1-06 | MINOR | E18, crate stack, at walk | It works only with a narrow jump window: **3.5–4.5 studs before each crate face**. Lead 4: 2/2 reach E3. Lead 5: 0/3 (hits the crate face, drops to the plaza). Lead 3: 0/1 (stuck against crate 2's face until you back up). The run-up between the pool kerb (x 29.4) and crate 1 (x 36) is only 6.6. A standing jump 1.5 from crate 2's face **kicks you backwards off crate 1** to the plaza (1/2): the wall kick fires off a crate face. | Hand loop in this session (lead values above). | Make the crate tops 6–7 deep, or add a 1-step lower crate; leave a longer run-up beside the pool. |
| R1-07 | MINOR | E31, causeway → Slab_1 / Slab_2, at walk | A running hop over the kerb overshoots the 7-wide slab: 0/6 stay on the slab. They land on the pool floor or the outer kerb (solid, wade out); harmless. | `S.E31E` / `S.E31W` | Accept, or make the slabs about 10 wide. |
| R1-08 | MINOR | F, market street under `Awning_E3` (x 39…44, z 18.5…26.5) and likely the other two awnings | The awning wedge hangs **4.4–6.2 above the street** (below the headroom contract of 7.5). A jump under it gets no lift (2/2 apex 0 at (40, 0, 24)). Walking passes. | Stand at (40, 0, 24) facing north and jump. | Raise the awnings' outer edge to ≥ 7.5, or keep them clear of the street line. |
| R1-09 | MINOR | X03, garden trampoline, walk, bounce toward the porch | 8/10 directions land on the terrace. The porch-side ones (108°, 144° from south) land in the **sunken ramp cut** (floor −5 / bowl ramp, e.g. (−119.7, −5, 83.4)), not the terrace. You recover by walking back to the pad or up the ramp, but the claim "any direction lands r 11…25" does not hold. | `S.X03(144)` | Fill the cut beside the ramp to terrace height, or accept it as a bowl return. |
| R1-10 | MINOR | E21 / E22, NE / NW toe hops, walk | The toe → knuckle hops sometimes don't take: NE 7/9, NW 4/5. On a miss the player stays on the plaza (harmless). SE 9/10; 1 walked off the crest's curve at Crest_10 to the plaza (fair). | `S.E21`, `S.E22` | Deepen the NE toe (4 × 4.3) like SE / NW (7 × 6.3). |
| R1-11 | MINOR | E12, rock 2 → rock 3, walk | 12/13. One unexplained fall at (112.2, −58.2), not reproduced in 8 reruns. | `S.E12` | Re-test next round. |
| R1-12 | MINOR (note) | Market street line x ≈ 39–41 | `Secondary_5_Leg` (root leg, (39.6, −31.8), 4 × 3.3) stands in the street on the straight line toward the Tag bridge (my E37 line stalled on it). It is a visible root, so this is only a note for the art. | `S.E37` | None (make sure the art reads as a root). |

Captures: **none saved.** The capture tool returns the image only to the agent, with no path to save it under, and the Oracle's wrap-up came before a workaround. `docs/art-revamp2/shots/gate/round1/` was not created. R1-01 and R1-02 need captures in the next pass: R1-01 from E1's east edge looking up at the chute underside; R1-02 from the chute lip along z −45, showing the bridge veering off.

## A. Every edge at both speeds

Walk results (pass / attempts). The sprint column is **not run** except E01–E03. "Pass" means the run ends on the intended surface.

| Edge | Walk | Sprint | Notes / where misses ended |
|---|---|---|---|
| E01 apron → ramp | 5/5 | – | + step off the apron edge 2/2 (plaza) |
| E02–E03 spawn → gate | 5/5 (+1 calibration) | 1/1 (5.8 s) | no stalls |
| reverse gate → spawn | 5/5 | – | |
| E04 | 5/5 | – | |
| E05 root stair → deck | 5/5 | – | |
| E06 deck ring | 5/5 | – | |
| E07 bars → E2 | 9/11 | – | R1-05 |
| E08 E2 → E1 | 5/5 | – | first contact z −16.4…−20.1 |
| E09 E2 → E3 | 5/5 | – | |
| **E10 E1 → rock 1** | **0/5 (+0/3)** | – | **R1-01**: void |
| E11 rock 1 → 2 | 5/5 | – | |
| E12 rock 2 → 3 | 12/13 | – | R1-11 |
| E13 rock 3 → Kite Pier | 5/5 | – | lands x 113–121 |
| E14 NE crest → E1 (sprint edge) | 6/7 crest-top run; 1/3 natural line | – | R1-03 |
| E15 E1 → NE crest | 5/5 | – | |
| E16 SE crest → E3 | 5/5 | – | |
| E17 E3 → SE crest | 9/11 | – | R1-04 |
| E18 crates up | timing-dependent (see R1-06) | – | |
| E19 crates down | 5/5 (+1 that stayed on crate 3) | – | overshoots end on the pool kerb / pool (solid) |
| E20 SE toe → crest → deck | 9/10 | – | |
| E21 NE | 7/9 | – | R1-10 |
| E22 NW | 4/5 | – | R1-10 |
| E23 crests down ×3 | 9/9 | – | |
| E24 kick chimney (launcher, 10) | 10/10 | – | kicks at feet 3.3–4.6 / 8.9–10.1 / 14.9–15.7 / 20.5–21.5; lands on the tower roof (2 on the flush chute-head roof) |
| E25 grapple → deck (launcher, 10) | 10/10 | – | release x −27.5…−27.9 → Deck_5 |
| E26 tower → chute head | 5/5 | – | |
| E27 ice chute → Tag bridge (launcher) | steered 12/12; **unsteered 0/4** | – | R1-02; hands off at the lip 3/3 stop on the plaza (0…1.6, −49.6) |
| E28 / E29 / E30 bridges | 2/2 each | – | |
| E31 slab hops | 0/6 stay on the slab | – | R1-07 (harmless) |
| E32 slab → plaza | 6/6 | – | |
| E33 / E34 cascade lines | 2/2 / 2/2 | – | |
| E35 yard lane | 2/2 | – | |
| E36 east–west way | not conclusive | – | my straight lines ran into the SE toe / stair-flight bodies (intended obstacles); the graph's lines were not reconstructed |
| E37 market street | 2/2 | – | R1-12 |
| X01 SG bridge | 2/2 | – | |
| X02 bowl ramp | 2/2 | – | |
| X03 trampoline (launcher) | 8/10 directions to the terrace | – | R1-09 |
| X05 kick step-up (launcher) | block A 5/5, block B 5/5 | – | kicks at feet 3.4–4.3 |

Diagnostics that shaped the record: a standing jump on E1 reaches +4.6, and a running jump at z ≥ −22 only +2.9…3.3 (R1-01). On the plaza and on E1 south / W1, the jump apex is +4.6 as Config predicts.

## B. Failure cases (incidental only)

| Edge | Miss | Result | Fair? |
|---|---|---|---|
| E10 | jump 1.5 early, walk | void | – (already fails on time, R1-01) |
| E14 | jump 1.5 early, walk | 4/4 plaza (36…40, −16…−19) | fair, walk-back recovery |
| E14 | short, holding forward into E1's wall | Awning_E1 / its north-end hang (R1-03) | fair, frees with input |
| E07 | no jump at the tip | down Crest_11 → Awning_E2 → street | fair |
| E17 | short (walk) | plaza | fair |
| E18 | jump too early / too late | plaza / stuck at the crate face until backing up | fair |
| E27 | no steering (slide held) | void | **unfair (R1-02)** |
| E27 | walk down, no slide, keep east | walks off the bridge's north edge x 58–69 (2/3) | borderline (visible edge, but the chute points you there) |
| E31 | overshoot | pool floor / kerb | fair |
| X03 | bounce toward the porch | ramp cut | fair |

Not run: off-line ±3 and overshoot cases for every jump, launcher and drop.

## C. Soft-locks / pockets

Only one pocket was found: the Awning_E1 north-end hang (R1-03), which an 8-direction escape test frees every time. No systematic pocket sweep was run.

## D. Exploits / skips

None tested.

## E. World edges

Only the Tag bridge north edge was seen, in line with the chute (R1-02). No rim walks were run.

## F. Movement sanity

- The sky chute ceiling over E1 (R1-01).
- The awning ceilings over the market street (R1-08).
- A standing jump at a crate face kicks you backwards (R1-06).
- Walking down the ice chute without sliding crawls: ice accel ×0.1, 84–118 stall frames, expected for ice.
- No unintended lips met on the lines driven.

## NOT tested (explicit)

- **Sprint for every edge** except E01–E03 (×1). This includes all launchers at sprint (bars ×2, hoops, grapple ×2, chimney, kicks, trampoline, ice slides ×3).
- X-edges, both speeds: X04, X06, X07, X10 (driven only inside E28), X11 ledge course, X12 KP bars, **X13 hoops**, X14, X20 rope bridge, **X21 sky chute**, **X31 dock slide**, X32 slide beam, X40–X43 promenade / stairs / hurdles, **X50 cascade swing**, X51 bunting run, X52 balcony, X53 awning slide-offs.
- Section B (short / long / off-line ±3) for every jump, launcher and drop, beyond the incidental rows above.
- Section C pocket sweep (roofs, hut tops, balustrade tops, kick-block tops, garden bowl, under stairs, between roots, pools).
- Section D skip search (district gates, deck, sky islets, tower roof).
- Section E rim walks (plaza, districts, promenade, pier, dock, both sky islets).
- Section F snag scan along the remaining routes.
- Captures for R1-01 and R1-02.

Spec files for the next pass: `src/tools/Lobby2GateSpecs.luau` already has specs written, but never driven, for X11, X12, X13, X14, X20, X21, X31, X32, X40–X42 and X50–X53. They are unvalidated (the hoop and slide specs especially). X04, X06 and X07 have specs but were not run. Load the three modules into ReplicatedStorage as the build notes describe (`Lobby2Probe`, then `Lobby2GateProbe`, then `Lobby2GateSpecs`), and delete them afterwards.
