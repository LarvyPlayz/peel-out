# Layout gate · Round 1 · Oracle ruling

Status (wrap-up, 2026-12-11): second opinion and the PARTIAL play-test are judged below. Flow pass not run. **No fix is built.** Round 1 is not complete and cannot pass.

## Second opinion (`round1_second_opinion.md`, GPT-sol, read in full)
Quality of the pass: strong. It worked from the collision export and the movement code, gave trajectories, and corrected two of our own table errors (E08/E09 ranges used jump velocity for a run-off; X20 length). Nothing judged wrong.

| # | Finding | Ruling | Fix decided |
|---|---|---|---|
| I01 | Training chute run-out crosses the Tag bridge's unguarded south edge (same as known K1) | **Important** | Colliding trough sides the whole length; banked catcher that turns the slider onto the bridge before x 54 |
| I02 | A steered miss after hoop A overshoots the whole recovery pier | **Important** | Launch corridor flanked by colliding kite sails (a real object: canvas sails on masts) so a missed B drops onto the pier; pier widened to 16 under the transfer. Verify with driven full-left / full-right misses |
| I03 | Diagonal entry clears the wharf slide's low dock rail | **Important** | Slide side wall from the wharf lip down to where it meets the dock rail; flared mouth |
| I04 | District bridges: ropes do not collide, rest platforms have open shoulders | **Important** | Bridge rails and rest-platform rails collide (3.5 high, thin rounded top so they are not a walkway — also closes known K2); stair B junction left open with a catcher opposite |
| I05 | E2 north-east corner lets a runner pass beside E1 and off the rim | **Important** | Close E2's NE corner beyond x 64; frame the two drop mouths; correct E08/E09 numbers in layout.md |
| I06 | Floating rocks: 0.26–0.28 margin off the centre line | **Important** | Rock tops elongated along travel to give ≥ 3 studs margin at both speeds 4 studs off-line; centre/lip marks; one low catch rock under the middle of the chain |
| I07 | Kite Pier ledges: sprint overshoots by 4.8, walk is 0.8 short of the far edge | **Important** | Ledges 5 deep and longer; marked sprint lip; last ledge widened into a turning platform |
| I08 | Crest transfers marginal at walk (0.05), overshoot at sprint | **Important** | Extend the crest catches along the overshoot lines; move the E14 lip 1.5 closer |
| I09 | Chimney / planter kicks need braking the layout does not signal | **Important (readability)** | Chimney faces 12 → 18 along Z with a marked entry slab; planter catch 10 → 14 deep with a landing mark. Skill route stays a skill route |
| I10 | Promenade "walking lap" is blocked by wall-to-wall hurdles and the slide beam | **Important** | 3-stud walk bypass beside each hurdle and beside the beam; bank the boardwalk exit into the lane |
| I11 | Walker pier is an unmarked out-and-back | **Important** | Broad return beside W1; pier tip becomes a lookout (railed bay with a landmark) so the turn-around is deliberate |
| I12 | Bunting run: stall is short of the sprint run-off; coping points at the unguarded spawn rear | **Important** | Stall widened and shifted under the run-off (8 deep, to z 50); rear of the spawn apron gets a balustrade |
| I13 | Wharf descent hidden at the decision point; Sky Loop exit points over an unguarded rim | **Important** | Wharf lip: paving change + two lantern posts framing stair and slide; SI2 gets a catcher on the bridge line and a marked turn to the chute; SI1 landing guided to the rope entrance |
| I14 | Inactive Shop / Tag portals invite a run into the void | **Important (also a "no fake affordances" breach)** | Inactive gates show closed doors that collide, no swirl; rear rim balustrade on both islets. Swirl only on gates that really teleport |
| m3 | Sky chute walls stop 1 stud before the roof | Minor, fix | Extend walls through the landing overlap |
| m5 | Stale numbers in layout.md (X20 length, E13, headroom exception, slide rules) | Minor, fix | Reconcile the table after the fixes |
| m2 | Grapple release zones unmarked; plaza grapple entry undocumented | Minor, fix | Mark the two release zones; list the ground approach as intended |
| m1, m4, m6, m7 | Bowl exit mark, reverse roof shortcut, balcony spur, landmark hierarchy | Minor | m4 kept as a found shortcut (documented); m7 answered by the lantern mast silhouette in `S19`; m1/m6 marks added with the art |

## Play-test (`round1_playtest.md`, Opus, real input in Play — PARTIAL: stopped at wrap-up)
Covered: every core edge E01–E37 at walk (E36 inconclusive), X01–X03, X05, launchers at walk. **Not covered:** sprint on almost everything, X04, X06, X07, X11–X14, X20, X21, X31, X32, X40–X43, X50–X53, deliberate misses, pocket / skip / rim sweeps. No captures saved.

| # | Finding | Ruling | Fix decided |
|---|---|---|---|
| R1-01 | E10: the sky chute passes 7.3–10.9 above E1's roof east edge; a running jump there hits it and the jump to rock 1 fails 0/5 at walk, into the void | **Important** (unfair: the ceiling is out of view) — the second opinion missed it | Raise or re-route the sky chute to ≥ 12 above the E1 take-off zone, or move the take-off out from under it; re-test E10 at both speeds |
| R1-02 | E27 chute run-out: holding slide carries off the Tag bridge 4/4; walking on east also 2/3 | **Important** — same as I01 (the tester saw the north edge, the model the south: the catcher must cover both) | As I01: colliding trough sides + banked catcher, both bridge edges guarded on the run-out |
| 11 minors | awning low ceilings, narrow crate window, thin walk margins E14/E17, slab overshoot, porch-side trampoline bounces, toe-hop misses, one unexplained rock fall, root leg in the street | Minor; E14/E17 and the rock chain are already I06/I08 | With the fix build; the unexplained rock fall is re-tested after I06 |
