# E - Finale (Oracle, 2026-12-11; written by hand because GPT was out of quota). Builder: `src/tools/maps/kiterun/SectionE.luau`

K-local, heights = tops. Config: jump vy 24.43, g 61.07 up / 91.61 down, root 2.47 above the feet; Rail MinSpeed 32, SlopeAccel
50, cap 60; Zip MinSpeed 34, SlopeAccel 60, cap 62, EndUp 14, HangDrop 4.5, CatchRadius 4.

| Node | Box x / z | Top | What it is | E/O |
|---|---|---|---|---|
| LO (section D) | -9..19 / 47..77 | 66 | lookout; leave by the north-west gate, walk to the north edge at x -7 | - |
| Bell Loft | -18..4 / 2..22 | 46 | the bell-ringers' loft; north sail (z 2..2.7, y 46..60) is the head-on stop | E |
| S (old loop) | -66..-50 / 0..22 | 30 | the start deck: the lap closes | - |
| Finish sail | x -66..-64.5, z 0.75..22, y 35..50 | - | stands on S's west parapet: head-on catcher for the last line | E |
| Finish trigger | x -51..-47, z 1..21, y 30..46 | - | non-colliding `Finish`; Start disc is x -64..-52 (1 clear) | E |
| Bell arch | posts (-49, z 1.5 / 20.5), beam y 47..48.4 | - | landmark over the finish, props only | E |

| Ride | Data | Numbers |
|---|---|---|
| Homecoming Rail | (-7, 66.3, 46) -> (-7, 50.3, 24) | 27.2 long, 36 deg down; catch by running off LO's edge (rail 0.3 above the deck, 1 ahead; along-speed 24); 32 -> 51 at the end; exit flat 41 north, vy -30; feet reach the loft (46) after 0.12 s, 5 on -> z 19 (loft edge 22); 16 of run-out to the sail |
| Bell Line | rope (-15, 59.97, 12) -> (-47, 41, 12) | 37.2 long, 30.7 deg; hang root 55.47 = loft standing root + 7 (a jump catches; the trolley is 3 inside the west edge); 34 -> 58.6; end exit flat 50.4 west, vy -15.9 from feet 34.0 at x -47 -> touches S at x -55.6 after 0.17 s; parapet at x -64.5 is 9 further; rider root passes x -22 at 51.3 (G top 26) and drops under y 48 only from x -27.6 on (the final approach) |

Catchers: rail jump-offs and falls -> loft or water (RecoverG in sight) ; no press on the loft -> north sail ; Bell Line jump-off
at x -25 -> S near x -54; at x -18 -> G, walk west over N to S; just before the end -> west parapet / finish sail (feet 30..31
under the parapet's 35; the sail covers to 50). Sideways drift <= 3.6 -> z 8..16 of S's 0..22. Nobody can pass S: sail + parapet
west, existing north parapet, the old loop's decks east and south.
Routes: one main line (two inputs: the jump to the trolley, nothing else). No separate skill line tonight (a rail-jump straight
into the trolley was computed 9 too low: parked). Merge: the short loop reaches the same Finish from Ribbon Post 2.
Time: rail 0.65 s + landing, turn, run 1.6 s + Bell Line 0.8 s + landing 0.2 s = about 3.3 s. Peak 58.6 on the line.
Bananas: (-7, 63.5, 36) on the rail's line; (2, 49.5, 5) quiet loft corner; (-51, 37.5, 12) through the finish.
Sight lines: from LO's north edge the rail runs down to the loft and the bell arch stands on S beyond it; from the loft the
trolley hangs at its west edge with the arch and the finish sail behind it.
Probe pass must confirm: the run-off catch of the rail; landing z on the loft at exit speed; the trolley catch from a sprint
jump; the end exit lands on S and stops at the parapet; the Finish box is crossed by the line AND by a Ribbon Post 2 arrival.
Not built: `Portal_Lobby2` (a live teleport sheet on a 16 x 22 landing deck would catch finishers by accident - the way back to
the lobby is left to the Ship Producer's finish flow); the big-drop shortcut (parked).
