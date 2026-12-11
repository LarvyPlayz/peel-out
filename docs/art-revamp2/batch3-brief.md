# BATCH 3 brief — dress and light Kite Run (Oracle, 2026-12-11). Dispatch after Batch 2 is reviewed.

You are the Studio art-integration agent for PEEL OUT (original Roblox parkour game). The game ships TONIGHT. This is the
one job where care is wanted: the owner's rule is "only take your time on graphical things" and the goal is a course that
does not look like Roblox. Do the work yourself; start no sub-agents. Original art only. Files UTF-8, LF, ASCII-only code comments.

Project root: C:\Users\Owner\.t3\scratch\2026-12-09-yo-so-i-m-gonna-934a0995 . Studio: studio_id
a7e9dd87-dd91-4495-86b4-253047d3aa0f (place 131986701742814).

## MANDATORY: docs/STUDIO_LOCK.md
Another run shares this Studio: claim the lock only if FREE (or older than 45 min), keep slots short, save, set it back to FREE
whenever you go back to writing code on disk for more than a few minutes. Shared files (Config.luau, HUD.client.luau,
Main.server.luau): append-only, re-read before writing; you should not need them.

## Read first
1. docs/art-revamp2/kiterun-art-plan.md (the plan you execute) and THE LOOK TARGET, open and study:
   docs/art-revamp2/refs/key/KR1_kiterun_start_paintover_r1.png. Also refs/kit/S22a_pinwheel_turnaround_r1.png,
   S22b_kite_kit_r1.png, S21_rides_kit.png, S18_kite_pier_kit_r1.png.
2. docs/art-revamp2/style.md (§2 signatures, §4 palette, §5 materials, §6 budgets, §8b the "belongs" test),
   docs/art-revamp2/pipeline.md §4 (insert + normalize recipe — follow it exactly), §5, §6; docs/art-revamp2/studio/materials.luau.
3. Asset facts (sizes, pivots, anchors, which local axis points where): docs/art-revamp2/new-assets-kr-kitB.md,
   new-assets-rides2.md, new-assets-rides.md, new-assets-B.md (deck kit, masts, workshops), assets/export/manifest.json;
   ids: assets/export/asset_ids.json (models), assets/export/tex/asset_ids.json (texture maps),
   assets/export/sky/asset_ids.json (sky; `L2Sky_Side_v2`).
4. The map: src/tools/maps/KiteRun.luau + src/tools/maps/kiterun/Section{C,D,E}.luau (what each greybox part is called and
   how the ride constructors name their moving Models: zip `Trolley`, post `Arm`, pinwheel `Wheel`, kite `Kite`),
   docs/art-revamp2/kiterun-layout.md ("Batch 1", "Batch 2"), docs/art-revamp2/kiterun2-macro.md.
5. docs/art-revamp2/living-world.md + the WorldFX tags (Sway, GlowBreathe, WaterFlow, FlutterZone, FireflyZone, Spin) in
   src/StarterPlayer/StarterPlayerScripts/WorldFX.client.luau; docs/art-revamp2/lighting.md; docs/art-revamp2/graphics-leap.md §C.
6. docs/art-revamp2/HANDOFF.md §0b, §4, §8 top bullets; docs/Memory/lessons-mistakes.md (★ items: moving parts are separate
   instances; judge colour in Studio under the real preset; captures need the window in front).
7. Roblox: list_roblox_skills; load rbx-perf-profiling and rbx-scene-analysis (for the cost check); get_best_practices before
   using anything from memory in the areas it lists.

## How the dressing must work (non-negotiable)
- A NEW tool script `src/tools/maps/KiteRunDress.luau`, run in Edit AFTER the course builder. It is re-runnable: everything it
  creates goes into ONE folder `workspace.Maps.KiteRun.Dress` (destroyed and rebuilt each run); the course builder must
  destroy / survive it too (rebuilding the map recreates the map model: simply run the dresser again after every build).
- **Collision never changes.** The greybox Parts stay exactly where they are (the layout is the checksum). The dresser may
  change a collision Part's Material / MaterialVariant / Color / Transparency, and may hide greybox VISUAL props it replaces
  (Transparency 1, never delete or move anything a client script moves). Every mesh it adds: Anchored, CanCollide / CanQuery /
  CanTouch false, visual only.
- **Moving parts stay moving.** The ride scripts move child Models by pivot: zip rope part → `Trolley`; Ribbon Post →
  `Arm`; pinwheel hub → `Wheel`; kite part → `Kite`. Put the mesh model INSIDE that existing Model (parts parented under it,
  positioned so the mesh's grab bar is exactly where the greybox bar is), then hide the greybox visuals of that Model. Never
  re-parent or rename those Models; never weld. Check each in Play: the dressed trolley, arm, wheel and kite follow the rider.
- One material system: every dressed surface uses an `L2_*` MaterialVariant (run / extend studio/materials.luau: add Petal and
  Cloud with their new ids); exceptions only glow, water, far scenery, VFX. No stock plastic left visible on the course.
- Soft world, loud gameplay: teal only on grab bars and rail bands, coral / cream cloth, gold only on bananas. Glow only on
  lantern pods and water. Nothing that looks runnable unless it is (no fake affordances).

## Work order (save_place after each stage; each stage is useful on its own if the run is cut off)
**Stage 0 — assets in.** Insert the needed models by id (pipeline.md §4 batch: staging folder → normalize → 
ReplicatedStorage.Assets); compare each reported size with the manifest (within 2 %; the two pinwheel wheels must show the
full-size swirl of pass 22). MaterialVariants present. Record what was inserted.
**Stage 1 — structure (the biggest visual change; do it first, everywhere):**
 - Solid blocks (S's blocks, M, G, C, W, T1, C_G3N, C_TT, D_LiftTower, parapets / MWall) → pink stucco workshops: Part gets
   `L2_Stucco` + the stucco mid colour; a thin non-colliding `L2_Flagstone` roof slab 0.05 above the top; `L2_KR_Quoin_12`
   up every outside corner (stacked every 12), `L2_KR_Coping_12` + corners round every roof edge (top 0.05 above the roof —
   coplanar faces flicker), `L2_FootSkirt_A` at the foot where it meets a deck or the water, and on every face taller than 8:
   rows of `L2_KR_Window` every 12 studs of height and about every 14 along, an `L2_KR_Door` on one ground-level face per
   block, `L2_TrimCourse` string courses every 12 up, `L2_VineDrape_A/B` + `L2_Blossom` on 1–2 faces per block,
   `L2_KR_LampBracket` + `L2_HangingPod` (pod = its own instance, tags `Sway` + `GlowBreathe`, one warm PointLight per pod,
   no shadows; stay within the 24-light budget — nearest the player routes first).
 - Decks on piers (every STONE slab deck in all five sections) → plank piers: Part gets `L2_Planks` + timber colour;
   `L2_KR_DeckEdge_12` along all four sides, `L2_KR_DeckScroll` at the corners; each greybox "Pier" / shaft prop is hidden and
   replaced by `L2_KR_PierFoot_5` + stacked `L2_KR_PierPost_12` + `L2_KR_PierCapital_5` (one module for low decks; stack for
   tall ones; clip the lowest module into the water rather than stretching).
 - Basin + rim → calm skywater: basin Part aqua (start `#56CFC8`, NOT Neon), a `Texture` on its top face with
   `Skywater_Caustic` (16 studs per tile, light, slightly transparent) and tag `WaterFlow` with a slow Speed; rim Part
   `L2_StoneFace` + coping along its top.
 - Tall barriers (FenceS / FenceW / FenceE, Q's sail wall, C's sails and D / E sails) → cloth: collidable sail Parts get the
   cream cloth look (`L2_Peel` variant, canvas cream) and, where a barrier stands alone at the map edge, `L2_SailWall_26`
   instances in a row in front of it (scaled along its length) with the Part itself made invisible. C's nets stay see-through
   timber lattice (`L2_Planks`, keep their transparency).
 - Kick walls keep Kit's flat cream + amber band, with `L2_Peel` as the variant.
**Stage 2 — rides (the things players look at most):** Kite Lines → `L2_ZipGantry_16` at each mast frame and
 `L2_ZipGantryStop_13` at each end frame (stretch Y ≤ 8 % or sink the feet), `L2_ZipRope_8` tiled along each span (last
 segment scaled along Z), `L2_ZipTrolley` inside each `Trolley` Model; Peel Rails → `L2_Rail_12` modules along each
 polyline (C's spiral: one module per chord), `L2_RailEnd` at both ends, `L2_RailPost` / `_6` where a deck or the water is
 within reach; Ribbon Posts → `L2_RibbonPost` + `L2_RibbonArm` inside `Arm`; Pinwheels → `L2_PinwheelPost` +
 `L2_PinwheelWheel_9` / `_12` inside `Wheel` (swirl on the side away from the post; bars on the hub circle);
 Glide Kite → `L2_GlideKite` inside `Kite` + `L2_KitePerch` on the pier end; duck beam → `L2_DuckBeam_6`; hoops, trampolines,
 signs, bananas keep Kit's own visuals.
**Stage 3 — light, sky, backdrop, life (composition for a tall 9:16 phone frame as well as 16:9):**
 - LANTERN preset as WorldFX applies it. Sky v2: swap the four SIDE face ids in WorldFX's `LANTERN.Sky` to
   `L2Sky_Side_v2` (assets/export/sky/asset_ids.json) ONLY if a before | after from the start deck is clearly better
   (keep both screenshots); this one-line WorldFX edit is logged in decisions.md; revert = the old ids.
 - Backdrop: `L2_CloudFloor` cloud sea under the basin, 3–4 `L2_Cloud_A/B/C` banks at different distances, `L2_FarIsle_A/B`
   pale on the horizon, 3 `L2_KiteMast_Sway` with kites at corners of the basin, a few `L2_Kite_A/B` high and far. Every
   player view should have a foreground, a mid-distance landmark (the Kite Tower with TT's pennants; the pinwheels) and a
   pale far silhouette. If the greybox lobby to the north shows from the course, put a cloud bank in between.
 - Life, restrained (each has a reason): pods sway and breathe; `FlutterZone` on the two rest decks F and Q; `FireflyZone`
   low over the water at each recovery trampoline; the pinwheels already turn.
**Stage 4 — look check (this is where you take your time; up to 3 rounds):** Play, real player camera, window in front. Shots
 into docs/art-revamp2/shots/kiterun/dressed/: `D1_start.jpg` = the SAME camera as shots/kiterun/01_start.jpg (the view KR1
 was painted over) — put it side by side with KR1 in `D1_vs_KR1.jpg`; `D2_F_pinwheel.jpg`; `D3_pier_kite.jpg`;
 `D4_Q_big_spin.jpg`; `D5_tower_from_T1.jpg`; `D6_TT_long_drop.jpg`; `D7_LO_finale.jpg`; `D8_finish_bell.jpg`; third person
 on a Kite Line, a Peel Rail, a pinwheel and the kite (`D9`–`D12`); and two tall crops (9:16) of the best views. After each
 round write the three biggest differences from KR1 / the kit sheets and fix exactly those. Colour is judged here, in
 Studio, not in Blender: if coral reads rose or the water reads grey-blue, fix the Part colours / light, not the meshes.
 One progress clip during a Play you are already in (docs/progress-clips/README.md rules): a ride through dressed scenery.
**Stage 5 — cost (measure, don't guess; style.md §6 budgets):** with the skills: visible triangles, draw calls, unique
 meshes, lights, texture memory, and frame time at Studio quality levels 3 and auto from the start deck and from TT.
 If over budget: cut far scenery and stick-ons first, never gameplay pieces.

## Rules
- Nothing of workspace.Maps.Hub, Course_0…3 or Lobby2 is touched (descendants Hub 1700, Course_0…3 = 555 / 903 / 145 / 1316,
  Lobby2 706). KiteRun's collision checksum must be unchanged by the dresser (rebuild + print it before and after).
- Movement, MoveMath, Juice, Kit, the ride modules: not edited. WorldFX: only the sky-id line above.
- Play still prints the three "[SelfTest] … passed" lines; no new errors from our scripts.
- Captures only through the Studio screen_capture / video_capture tools; never the desktop.

## Finish
Studio in Edit, saved, lock FREE, no staging folders left. Write docs/art-revamp2/kiterun-dress-notes.md: what each stage did,
counts (meshes placed per asset), the look-round notes, the cost table against the budgets, what is not dressed and why, how to
re-run (build → dress). Final reply (plain, short): what the course looks like now, the best 8 screenshot paths, the cost
numbers, the place version, what is still off.

## RESUME ADDENDUM (Oracle, 2026-12-11 evening) - overrides the text above where they differ
- **Start state:** place version 160 or later (the Gameplay Producer may have saved since: Feature Library scripts + a Feature
  Gym map; do not touch its files or its map). KiteRun as saved: 445 parts, 10 bananas, checksum 748210709 over 158.
- **First Studio step = sync + rebuild**, because three things wait on disk: `E_LOWestSail` (SectionE.luau), map attribute
  `FinishLast` (KiteRun.luau) and the new client script `FinishLast.client.luau` (in tools/Sync.luau). Run the sync, rebuild
  KiteRun, print the NEW part count + checksum and write them into your notes; that checksum is the one the dresser must
  not change. Do NOT sync-enable `Lobby2Spawn` yet if you can avoid it (it is in Sync.luau; if the sync pushes it, that is
  fine: it only moves fresh characters onto a Lobby2 pad; say so in your notes).
- `studio/materials.luau` already lists Petal and Cloud: just run it.
- **The finish:** `KiteRun.Decor.FinishArch` (greybox: two posts, beam, banner with "FINISH", a bell) becomes the bell arch
  of the look target: stucco / timber posts with quoins or pier posts, coral cloth banner (keep the FINISH text readable
  from LO and from the Bell Line), bronze bell as its own instance tagged `Sway`. Kite Run's own leaderboard part gets a
  timber frame.
- **"Why is it here?" (owner rule, firm):** everything you place needs an in-world reason AND a reason for the route
  (frames a ride, marks a landing, hides a seam, gives the view a landmark). A window row belongs on a workshop wall, not on a
  sail; a lamp belongs where someone would walk. List the reason per asset family in your notes (one line each). Cut
  anything you cannot give a reason for.
- **Features dressed by tag:** read docs/art-revamp2/feature-art.md. Give the dresser ONE function that restyles every
  Feature Library model it finds by CollectionService tag (Boost, Cannon, Conveyor, Crumble, Geyser, Gust, Pendulum, Plate,
  Gate, Roller, Sink, SlickPeel, SoftBounce, Tilt, Timed, Updraft) with the materials / colours of that table (greybox
  parts restyled; kit meshes only where one clearly fits). Kite Run may have none yet: the function must simply find zero.
  Make it callable on another map root (the Feature Gym) but do NOT run it there in this batch.
- **Test budget:** Stage 4's three look rounds are the only Play sessions (plus one for cost if it cannot share). In the
  last one also check, once each: (a) standing on Start and jumping under the arch does NOT collect B10 (the HUD count
  stays 0/10); (b) the lookout's west edge is closed. Report both.
- **Final screenshots:** the brief's D1-D12 list stands; the Oracle needs the best 6 as absolute paths in your reply.
- GPT is available again but you do not need it. Never max effort. Do not edit HANDOFF.md or decisions.md.
