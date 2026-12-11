# BATCH 5 brief - Peelhaven (Lobby2) becomes the real, dressed spawn, linked to Kite Run (Oracle, 2026-12-11 night)

You are the Studio art-integration agent for PEEL OUT (an original Roblox parkour game that ships TONIGHT). Do the work
yourself; start no sub-agents; Claude only (no GPT, no image generation); never max effort. Original art only.

Project root: C:\Users\Owner\.t3\scratch\2026-12-09-yo-so-i-m-gonna-934a0995 . Studio: studio_id
a7e9dd87-dd91-4495-86b4-253047d3aa0f.

## Goal
A player who joins tonight must spawn in Peelhaven (`workspace.Maps.Lobby2`, origin O = world (6000, 200, 6000), local x east,
y up, z south), see a finished-looking place with the Heartroot tree in front of them, and be able to walk through a gate
into the course Kite Run. Today Lobby2 is a GREYBOX (collision only, 529 pieces, each with a `Dress` attribute = its art
slot). All its art exists and is uploaded but nothing is placed. Kite Run, 200 studs south, was dressed by
`src/tools/maps/KiteRunDress.luau` (read it and its notes `docs/art-revamp2/kiterun-dress-notes.md`: reuse its helpers and
recipes, do not reinvent them).

This is a graphics job: care is wanted here. But it is one night: work by what the player SEES first.

## MANDATORY: docs/STUDIO_LOCK.md
Other agents share this Studio. Prepare on disk; claim the lock only if FREE (or older than 45 min); short slots; save
before releasing; release whenever you go back to disk work for more than a few minutes.

## Hard rules
- Lobby2's collision never changes: no greybox Part is moved, resized, deleted or has CanCollide changed. Its collision
  checksum is 503891245 over 366 (the builder `src/tools/maps/Lobby2.luau` prints it; see lobby2-build-notes.md). The dresser
  may change a greybox Part's Material / MaterialVariant / Color / Transparency and may hide (Transparency 1) greybox visual
  props it replaces. Every mesh it adds: Anchored, CanCollide / CanQuery / CanTouch false.
- Everything the dresser creates goes into ONE folder `workspace.Maps.Lobby2.Dress`, destroyed and rebuilt on every run
  (re-runnable tool script `src/tools/maps/Lobby2Dress.luau`).
- Never touch workspace.Maps.Hub, Course_0..3, or other agents' maps and files (Playground, RooftopDash, LanternRooftops,
  FeatureGym*: their collision and scripts are not yours; see "Training yards" for the one invited exception). Movement,
  MoveMath, Juice, Kit, ride and feature modules: not edited. Shared files (Config, HUD, Main): append-only; you should not
  need them.
- **The Heartroot is NOT redesigned** (the owner stopped two reworks; this is a starred lesson). Place the uploaded models
  exactly as built: `L2_HR_Trunk`, `RootHall_A/B`, `Stair`, `Cascade`, `Deck`, `Hut`, `RootCurl`, `PodCluster`,
  `BananaBunch`, and the crown `L2_HR_Peel` (pass 13: mirror-symmetric, upright). Placement truth =
  `src/art/blender/l2_hra_assembled.py` (1 stud = 0.28 m; the importer yaws 180 deg; pipeline.md section 4).
  `docs/art-revamp2/heartroot-dress.json` may be STALE (written during a cancelled blockout): trust it only where it agrees
  with the assembled script and with the collision (stair treads, cascade slabs, deck: check at least 6 points, each within
  1 stud of the greybox). If the tree cannot be made to sit on its collision within 1.5 studs, STOP on the tree, keep the
  greybox roots restyled as bark, and report it; do not bend the model.
- Anything that moves is its own instance: lantern pods hang as separate `L2_HangingPod` instances at the hooks of
  `lantern-hooks.json` / `lantern-hooks-new.json` with tags `Sway` + `GlowBreathe` (a starred lesson too).
- Gold / saturated yellow only on bananas. Glow only on pods, lit windows, water. No fake affordances: a gate that leads
  nowhere tonight is shown CLOSED (`L2_GateDoors*`), not as a glowing portal.
- **"Why is it here?" (owner, firm):** every piece you place has an in-world reason AND a reason for the player (frames the
  tree, marks a route, hides a seam, gives a landmark). One line per asset family in your notes. No reason, no piece.
- Files UTF-8, LF, ASCII-only comments; luau-lsp on changed Luau (docs/Memory/roblox-toolchain.md).
- Captures only through Studio screen_capture / video_capture with the Studio window brought to the front first; never the
  desktop; do not close the owner's apps. Owner-facing shots are THIRD person with the avatar in view (in first person two
  pale hands fill the lower third of the frame).

## Read first
1. Look targets (open and study): `docs/art-revamp2/refs/key/K1_hero_spawn_r2.png` (the spawn scene; for the TREE it is a
   colour reference only, never a shape target), `K2_aerial_r1.png`, `K4_market_row_r1.png`;
   `docs/art-revamp2/shots/blender/pass13/heartroot_5views.png` (the tree as it must look);
   `docs/art-revamp2/shots/kiterun/dressed/D1_vs_KR1.jpg` (the quality bar reached next door).
2. `docs/art-revamp2/style.md` (sections 2, 4, 5, 6, 8b), `pipeline.md` section 4 (insert + normalize), `lighting.md`,
   `living-world.md`, `assets.md` section F (the coverage table: which slot is covered by which asset; NEW = no exact model).
3. Asset facts: `assets/export/manifest.json`, `assets/export/asset_ids.json`, `docs/art-revamp2/new-assets-A.md`,
   `new-assets-B.md`, `assets/Heartroot.md` (first section only: the current ruling).
4. The map: `src/tools/maps/Lobby2.luau` (names, groups, `Dress` slots), `docs/art-revamp2/lobby2-collision.json`,
   `layout.md` (node list only), `lobby2-build-notes.md`.
5. `docs/art-revamp2/HANDOFF.md` sections 0b, 4 and the top bullets of 8; `docs/Memory/lessons-mistakes.md`.
6. `docs/art-revamp2/feature-art.md` (rules "One hand"); Roblox: list_roblox_skills, load rbx-perf-profiling and
   rbx-scene-analysis for the cost check; get_best_practices before using engine APIs from memory.

## Work order (save_place after each stage; each stage must be useful on its own if the run is cut off)
**Stage 0 - spawn and link (small, do it first so the game is correct even if art runs out of time).**
 - Push `src/ServerScriptService/Lobby2Spawn.server.luau` (already in `src/tools/Sync.luau`, type-clean, never run): it moves
   a fresh character onto a `Lobby2.Spawns` pad facing the tree, points "back to Hub" (the HUD button, void falls) at Lobby2
   by wrapping `SpeedrunService.HubSpawn`, and catches falls off the island at y < O.Y - 70. The Hub and its SpawnLocations
   stay untouched.
 - Link: a Part named `Portal_KiteRun` under `workspace.Maps.KiteRun.Link` (SpeedrunService wires every `Portal_*` under
   Maps at server start: touching it teleports to `KiteRun.Start` and sets InCourse). Non-colliding, CanTouch true, about
   8 wide x 9 high x 1.5, standing ON Lobby2's spawn terrace (`SpawnApron`: O-local x -30..30, z 60..72, top y 3) at its
   south edge, centre, so the gate faces north to the tree and the course lies beyond it to the south. Build it in
   `src/tools/maps/KiteRun.luau` (so a rebuild keeps it; adjust that builder's asserts for Link parts only; the Kite Run
   collision checksum must not change: 447 parts / 383818545 over 159 at v171, or whatever Batch 4 left: read the newest
   "Batch 4" section of kiterun-layout.md and re-run `KiteRunDress.luau` after the rebuild). Check the terrace's south
   balustrade: if it is continuous, stand the gate just inside it.
   Dress the portal as a pier gate: `L2_SmallGate` (or gate posts) + `L2_PortalSwirl` in the opening + `L2_GateLantern`s
   + a `L2_SignPost` / board reading "KITE RUN". Why here: it is the town's south pier gate, and the course is the
   thing you see through it.
 - One Play: you spawn on the terrace facing the tree; LANTERN lighting is on; walking into the gate lands you on Kite Run's
   Start with the timer armed; the HUD "HUB" button brings you back to the terrace; self-tests print. Fix, save.
**Stage 1 - the spawn view (the first three seconds of the game; most of your care goes here).**
 From the spawn pads looking north: the Heartroot (trunk, root halls, stair, cascade with `WaterFlow`, deck, hut, crown,
 pod clusters as separate swaying instances, banana bunch), the spawn terrace + stair + balustrades, the plaza floor
 (`L2_PlazaSector_A/B`, `L2_TerraceSector`, `L2_PavingEdge`), the nearest houses (`L2_House_A/B/C`, awnings, pots, vines),
 `L2_LanternPost`s with pods, the cloud sea (`L2_CloudFloor`) and 2-3 cloud banks, the island keel / skirts
 (`L2_IslandKeel`, `L2_IslandSkirt_A/B`, `L2_GrassSkirt`). Judge the crown's pink under LANTERN in Play.
**Stage 2 - blanket pass: nothing bare.** Every remaining greybox Part gets its `L2_*` variant and colour by its `Dress`
 slot (stone -> StoneFace / Flagstone, timber -> Planks, walls -> Stucco, roofs -> RoofTile, hedges / grass -> Leaf / Grass,
 water -> the skywater recipe of Kite Run), then the exact assets where the coverage table says OK (masts with `_Sway`
 variants, workshops, shop house, garden set, deck kit, rest platforms, market stall, grapple rings, monkey-bar frames,
 trampolines, launch hoops, gates). Slots marked NEW (no exact model): the restyled Part plus kit trims (coping, deck edge
 beams, quoins) is the answer tonight; list them in your notes. The four inactive `PortalSheet_*` gates get closed doors.
 Kick blocks: stucco variant + amber stripe, NO mesh over the kick faces.
**Stage 3 - life and light.** Pods at the hooks (nearest the routes first; at most 24 lights in range, no shadows from
 them), `FlutterZone` at the garden, `FireflyZone` under the tree; restrained. Check the view FROM Kite Run's lookout and
 tower top back to the lobby (it showed as greybox there: gap G3) and the view from the spawn terrace south to the course.
**Stage 4 - look check (up to 3 rounds, Play, player camera, third person, window in front).** Shots into
 `docs/art-revamp2/shots/lobby2/dressed/`: `L1_spawn.jpg` (from behind the avatar on the spawn pad, tree in frame) and
 `L1_vs_K1.jpg` (side by side with K1_hero_spawn_r2); `L2_heartroot_close.jpg`; `L3_gate_kiterun.jpg`; `L4_plaza.jpg`;
 `L5_market.jpg`; `L6_from_kiterun_lookout.jpg`; `L7_aerial.jpg` (Edit, vs K2); two 9:16 crops of the best views. After each
 round write the three biggest differences from the targets and fix exactly those. One 5-20 s progress clip in a Play you
 are already in (spawn -> walk through the gate -> Kite Run start), saved to docs/progress-clips/ with its README line.
**Stage 5 - cost (measure):** triangles, draw calls, unique meshes, lights at quality 3 and auto from the spawn pad and
 from the plaza, against style.md section 6. Over budget: cut far scenery and stick-ons first. The whole place now holds
 two dressed maps: also report the unique-mesh total across Lobby2 + Kite Run.
**Training yards (only if everything above is saved and the lock is free): ** the Gameplay Producer invited an art pass on
 its feature gyms (`Maps.FeatureGym`, `Maps.FeatureGymWest`), visible north and west of Peelhaven. Run ONLY
 `dressFeatures(mapRoot)` from KiteRunDress.luau over each (materials and colours by tag, per feature-art.md); change no
 collision, add no meshes, and say in your notes that you did.

## Finish
Studio in Edit, saved, lock FREE, no staging folders. Notes `docs/art-revamp2/lobby2-dress-notes.md`: what each stage did,
counts per asset, the Heartroot fit table (6+ points: collision vs mesh), slots left as restyled greybox, the look-round
notes, the cost table, how to re-run. Do NOT edit HANDOFF.md or decisions.md.
Final reply (plain, short): what a joining player sees now; the best 6 screenshot paths (absolute); spawn / gate / HUB
results; the Heartroot fit; cost numbers; place version; what is still greybox or unverified.

## ADDENDUM (owner restructure, same night): Lobby2 is the hub of six SETS
The game is now six sets, each its own biome (docs/art-revamp2/biomes.md, section 1 table). The set browser (a menu owned by
the Gameplay run: `SetsMenu`, `SetService`) starts from Lobby2. For this batch that means only:
- The **Grand Gate** at the end of the causeway under the tree is the way out to the sets: dress it OPEN-looking and
  important (`L2_GrandGate`, `L2_GateLantern`s, `L2_PortalSwirl_Grand` only if the Gameplay run has wired a `Portal_*` /
  prompt there: check decisions.md and the place; if nothing is wired, closed `L2_GateDoors_Grand`), and hang SIX pennants on
  it, one per set, in each biome's identifying colour from `src/tools/maps/Biomes.luau`: Peelhaven roof coral is a TELL
  colour, so use its cream; Vinewild leaf `#4FA45E`; Dunewake indigo `#4B56A8`; Stormkeep wine `#8E3E6A`; Frostpeel ice
  `#A9C2F2`; Flickerweave thread lavender `#B9A8F0`. Why: the gate tells a new player there are six places to go.
- `Portal_KiteRun` stays on the spawn terrace as written (Kite Run is the Set 1-2 finale, the kite harbour).
- Do not build set portals or menus yourself; do not touch SetService / SetsMenu.

## ADDENDUM 2 (after Batch 4): start state and two small Kite Run items
- Start state: place version 178 or later. Kite Run = 503 parts, 10 bananas, checksum 306098709 over 179 (read the "Batch 4"
  section of kiterun-layout.md and docs/art-revamp2/sections/F_features.md). That checksum must be unchanged after your
  `Portal_KiteRun` rebuild (the portal does not collide) and after the dresser.
- While you re-run `KiteRunDress.luau` for the portal: Batch 4 added four plain cream sail slabs (two on the basin rim by
  the gangplanks, one behind S's north parapet, one more named in F_features.md). Give them the same framed-screen
  treatment the other sails have (the dresser's screen recipe: add their names to its list). Nothing else in Kite Run.
- A second art builder (the "Biome Kit") works on disk and will take ONE short Studio slot: honour the lock both ways.
  It appends presets to WorldFX.client.luau: do not edit that file; if you must sync it, re-read the lock notes first.

