# Set 4 (Stormkeep) notes - STOPPED before any file was written (2026-12-11 ~18:10 CST)
1. Files created: none except this note. No finale shell / section tables exist yet; nothing to validate. Studio not touched, lock never claimed.
2. BLOCKER for the rep build: src/tools/maps/sets/S4.luau does not exist (tools/level/gen_sets.luau has `local SETS = { 1, 2, 3 }`); SetBuilder(4) cannot run until the Gameplay run generates Set 4.
3. Runtime gap: checkpoints are decor only (Kit.checkpoint); a fall below Start.Y - 70 resets to Start (Movement instantReset). Finales need catch floors + recovery pads per section (Lantern Rooftops pattern) or a checkpoint-respawn feature.
4. Score maths: 15-20 % min margin + chain 5 + 5 techs + 6 timed + 25 hops gives >= 72 by the sets.md formula; 67-70 needs min margin ~22 % (flat sprint gap ~17.6 at dh 0) or chain 4.
5. Reach numbers (live Config): sprint jump 22.0 flat, 19.5 at +2, 25.0 at -4, 27.8 at -8; walk 14.7 flat; jump at speed s covers 0.733 s flat; kick gap 11 = +6.18 per kick (max 6 kicks -> ~35 up).
6. Worked-out (unwritten) linear layout, origin (18600, 200, 14700), north = -z: A Gatehouse y30 (plate -> 16 moat gap -> gate -> 3 timed planks -> InnerYard CP1 z190..234);
   B Wall-walk (chimney to Tower1 y42 -> 36-stud crumble bridge chase -> 17.6 exam gap -> chimney to Tower3 y54 -> banner zip 60 long -> HallGate y44 CP2);
   C Great Hall (4 phase blocks -> ram deck with 2 knock pendulums -> 3 flip trapdoors -> HallDais CP3; fast fork = 2 grapple chandeliers on an east gallery 26 out of jump reach; hall floor y16 + pad);
   D Siege Yard (22 exam leap down to Yard y36 -> cannon to RoundTower y80 -> lift +20 -> Ward y100 CP4; fork = secret wall -> key -> key door -> two 6-kick chimneys to a west rampart y100);
   E Vault Stair (3 rising timed planks + 2 phase blocks (chain 5) -> landing with 2 rams -> 15.7 exam jump (+2) -> throne dais y110 = Finish, last banana). Recovery pads: street y0 -> Barbican / InnerYard / Yard, hall floor -> HallGate, vault floor y76 -> Ward.
7. Format change: sets are now explorable MAPS (docs/STEER.md top, docs/art-revamp2/sets456-maps-brief.md); use point 6 as raw material for the Set 4 map's top showpiece.
8. Next step: read STEER.md + sets456-maps-brief.md, write the showpiece tables from point 6, run `lune run tools/level/check.luau src/tools/maps/stormkeep` to ALL PASS, then the Studio slot. SetsHub job (Lobby2 Grand Gate) not started.
