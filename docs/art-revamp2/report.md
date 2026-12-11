# Art Revamp 2 — report (2026-12-11, session wrapped up early on the owner's instruction)

**Honest status: not finished.** The new lobby exists as a playable GREYBOX in Studio and as approved references plus textured Blender models. No art is integrated in Studio, the layout is not locked, and the Heartroot is back on its earlier liked version (pass 6) with three small touch-ups left. The place for continuing is `HANDOFF.md`.

## What exists
- **Lobby2 "Peelhaven" greybox**: `workspace.Maps.Lobby2`, origin (6000, 200, 6000); builder `src/tools/maps/Lobby2.luau`; 529 pieces, collision checksum 503891245 over 366 rows; core island + three districts (Sprout Garden, Kite Pier, Lantern Wharf), Promenade lap, Sky Loop; hoops, trampoline, slides, grapple swings, monkey bars, kick routes. Hub and courses untouched (descendant counts checked). **Saved: place version 127** (Team Create, 2026-12-11).
- **Style**: `style.md` (locked), one material system (MaterialVariants × baked vertex colour, 17+ shared materials, calibrated in Roblox), LANTERN lighting preset + own sky in `WorldFX.client.luau`.
- **References in use**: `refs/CURRENT.md` (25 images) — key art K1–K8, kit sheets S01–S20, material/trim/meld sheets. For the Heartroot, `HT7_heartroot_cameras_paintover` and `K1_hero_spawn_r2` are pink colour references only.
- **Blender models**: 139 exported `L2_*` GLB parts in `assets/export/` (split by material), all textured; families accepted in Blender: buildings, stone, nature (incl. island keel), sky, props, meld kit, blossoms. New-district sets A and B and the Heartroot rework: status in `HANDOFF.md` §5.

## Screenshots and renders
- Greybox in Studio (fixed cameras C1–C13, top view, node views): `shots/layout2/`; core-only earlier set `shots/layout/`.
- Lighting tune: `shots/lighting/`. Material checks in Roblox: `shots/matspike/`, `shots/matcheck/`.
- Blender rounds: `shots/blender/pass1…pass12` (pass 6 = the liked Heartroot `pass6/heartroot_assembled.png`; pass 10 and pass 12 = cancelled Heartroot rework, numbers only; pass 11a/11b = new-district assets); blockout rounds `shots/blender/blockout*/`.
- Family lineups: `assets/preview/lobby2/lineup_*.png`.
- There are **no Play screenshots of a dressed lobby**: integration has not started.

## Asset list
`assets.md` (tables A–E + §F coverage audit: 33 slots OK, 14 PENDING Heartroot, 39 NEW), purposes in `purpose.md`, new-district reports `new-assets-A.md` / `new-assets-B.md`.

## Budgets (`style.md` §6; measured rules, not yet measured on a dressed scene)
Hero tree ≤ 60k triangles in parts ≤ 18k (engine cap 20k per MeshPart, silent truncation); building / gate ≤ 6k; prop ≤ 2k (≤ 1.2k if placed > 10×); scene ≤ 600k visible triangles, ≤ 250 draws, ≤ 120 unique meshes, ≤ 18 material sets (~38 MB est.), ≤ 24 PointLights, ≤ 30 emitters. **Phone frame time and texture memory are unmeasured.**

## What is left (in order — detail in `HANDOFF.md` §2)
1. Heartroot: baseline and target = the pass-6 Blender model (`shots/blender/pass6/heartroot_assembled.png`, left half); three small touch-ups only — bring in the pink of HT7 / K1_r2 (colour reference only, not shape targets), straighten any tilt, a few petals at the back if bald. The redesign (blockout, HT7 lower tree, tiered crown) was stopped by the owner and is not to be continued unasked.
2. Layout gate: finish the play-test, flow pass, build the 16 accepted fixes (`gate/round1_oracle.md`), re-run rounds until two are clean, lock.
3. Coverage: model the held-back pieces, audit to zero NEW/PENDING.
4. `locked.md`, then Studio integration, living-world tags and four new effects, Play screenshots vs targets, phone measurements.
5. Known art leftovers: blossoms' shaded side mauve; Grass texture fur-like on big tops; ChuteHead roof, ChuteEnd scrolls, CraneArm reads as a lamp post; belfry posts thin; House_B re-upload; Petal / Cloud / Skywater_Flow not uploaded.

## Lessons
★ = happened twice or more (in this run, or again after it was already on the lead's list). For folding into `docs/Memory/lessons-mistakes.md` and `design-notes.md`.

## Mistakes worth not repeating
- ★ **Dropped a living feature again.** Hanging lanterns were modelled baked into posts, walls and stalls, so they could not `Sway`; ten assets had to be re-exported. (Already on the list as "dropping existing living features in a rebuild".) Before modelling anything that moves in the old world, model it as its own instance.
- ★ **Stale numbers from comments, not from Config.** The first layout brief quoted jump apex 8.57 from an old header comment in `Hub.luau`; the live value is 4.89. (Same family as "outdated APIs from memory".) Read `Shared/Config.luau` at the start of any layout work.
- **Mass-produced models before the material and tech questions were answered.** About 95 models were built flat, then every one was reworked once the material spike and pilot existed. Order that works: pipeline spike → material spike → pilot of five → families.
- **Let collision dictate a hero shape.** The first Heartroot followed straight collision ramps and came out a flat "X". For hero pieces the art leads and collision is derived from the mesh (strand centre-lines → boxes), then play-tested.
- **Judged colour in a preview that did not match the engine.** The Blender beauty light was warm; the Roblox preset was lavender-flat, so everything looked washed out in Studio. See one textured asset in Roblox under the real preset before trusting any preview, and fix the preset, not the models.
- **Built preview tooling on an assumed engine behaviour.** The preview anchored textures at the asset origin; Roblox anchors at each part's bounding-box corner. Measure the engine first (a ten-minute spike), then write the tool.
- **Briefed agents to read files that did not exist yet.** Two modellers reported `lobby2-collision.json` missing because the Studio pass had not written it. Sequence the dependency or say "exists from pass X".
- **A shared script overwrote an earlier round's images.** `l2_mat_compare.py` wrote `pilot_*` into `pass4/` when other families ran it. Review outputs must be written to the caller's pass folder.
- **Image generator returned the wrong content under the right filename** (the first `S03_houses_kit_r1` showed tree parts), and six round-0 sheets repeated the whole scene. Open every image before it becomes an input; brief sheets with "ONLY this family".
- **Toys placed with no catcher.** The first trampoline and the awning slide launched players off 18-deep roofs into the void. Design the landing (size, back wall) before the launcher; rim-side launchers need a catcher by construction.
- **Importer truncation is silent.** Meshes above 20,000 triangles are cut to exactly 20,000 with no warning. Assert the cap in the export tool.
- **Reviewed families from lineups only.** Per-asset compare sheets were mostly not opened; leftovers were caught later in lineups. Acceptable for speed, but say so, and spot-check the weakest asset the agent names.

## Durable design insights
- **Paint-over loop converges.** Render the real model → image model paints it in final materials (given the renders as ground truth) → named gaps → rework. Refs and models met in two rounds; refs made without the renders drifted.
- **One material set × vertex-colour gradient is what makes it look like one hand.** Near-white detail textures at one studs-per-repeat on every part, hue and warm-top/lavender-foot from baked vertex colour. Two-hue materials (striped canvas, chipped paint) must ship their colour map.
- **Modelled blocks need a joint-free stone.** Block textures on modelled blocks double the joints; a plain "stone face" material fixed gates, balustrades and slabs.
- **A meld kit removes the "boxes on a floor" look** more cheaply than more detail on the boxes: foot skirts, kerbs, a root crawling over stone, a vine over a wall top.
- **Name the gap.** Reviews that list coded, specific gaps against a named target ("G3: crown is two horns on a block wall; target is one flowing piece") got fixed in one round; "make it better" never would.
- **The signature came from letting round 0 surprise us** (the giant peel crown was the image model's misreading of "banana tree canopy"), then locking it hard. Explore wide once, then stop exploring.
- **Spiral roots solve art and gameplay together:** a root that wraps the tree is long enough to walk at ≤ 27° and reads as a round arch from every side.
- **Grow a map by districts and layers with jobs, not by scale.** Each addition needs a purpose, a landmark silhouette and a landing.
- **Effects: fewer, each a real thing with a reason.** Nine ideas became four when asked "why is this here in the world?".
- **Lighting is half the art.** The same models read beige or golden depending only on the preset; tune it by sampling surfaces against the target, at high and low graphics quality.
- **Composed the sun for a painting, not for an engine.** The sun was pinned behind the tree to copy the key art's rim light; with one real sun every surface facing the player was then in shadow. Paintings light fronts and backs at once. Pick the sun for what the player looks at; fake the "sun in the crown" with a glowing object.
- ★ **Approved a hero shape from a view the player never has.** The Peel was signed off on an orthographic front elevation; from the spawn camera, looking up, it read as thin bull horns. (Same root as the list's "reporting done without checking from the player's view".) Judge hero silhouettes from the fixed player cameras, in perspective, from the first round.
- ★ **Iterated a hero model for three rounds without enough reference.** The Heartroot was modelled from one front view and a three-view sheet with no top, no left/right pair and no crown-alone views; each round fixed a symptom (thin, tall, horns) while whole tiers were missing (boulder ring, fat arch tier carrying the deck, two-tier crown). The owner spotted it from the image. Before modelling any hero asset: a turnaround set (front, back, left, right, top, 3/4, plus the parts that matter alone) made from the approved image as "same object, rotated", and a written asset card of every tier, part, material and stud size. When a model misses twice, stop and check the reference, not the modeller.
- ★ **Accepted a turnaround whose views contradicted each other, and briefed the revision off the contradictory view.** I called round 0 "one consistent tree" after a look; the owner saw the top did not match the sides. An explicit count table found 8 contradictions (8 legs in elevation vs 4 in plan; a five-petal crown shown as a mirror-symmetric V from both front and back). Second time the owner caught what the review should have. Do the cross-view count table (`turnaround-check.md`) before calling any multi-view sheet consistent.
- **My own brief planted a contradiction.** I told the image model "four openings facing N/S/E/W", which the playable tree does not have (four roots spiralling from feet at 24/80/215/270). Extract fixed facts from the data (collision JSON), not from memory of the design.
- **Insight: image models cannot hold 3D consistency across views; a blockout can.** For hero assets, build a clay massing blockout first, render it orthographically from every side, and have the image model paint over each render. Views agree by construction and the modeller already has the geometry.
- ★ **Specified a shape in numbers I never checked through the camera.** After diagnosing "the brief was vague", I wrote a per-petal height table; the modeller hit it within 0.2 studs and it was still wrong from the spawn, because petals pointing toward a low camera rise on screen as they approach it. Third crown failure with the same root: judging or specifying away from the player's view. For anything judged from a camera, write the acceptance in screen terms (outline pattern, visibility, in-frame) and let the modeller solve the geometry with a measuring loop.
- **Insight: put the hero silhouette perpendicular to the main view.** Shapes that run across the player's view keep their profile; shapes that point at the player are destroyed by perspective.
- ★ (repeat of "scope creep in a rework") Heartroot: the crown was the only problem, but the blockout round re-opened roots, trunk and buttresses; the owner judged the rework worse than the earlier tree. Rule now: baseline = the liked render, change only the named part, old-vs-new side by side, revert if not clearly better (D31).
- ★ (repeat of "approved from one view") Crown v2 was specified and measured through the spawn camera only; the owner saw it tilt and go bald from behind. A 3D object is specified as an object first (axis, symmetry, all-round coverage, five-view check) and only then tuned for the hero camera (D33).
- **Late image rounds cost more than they gave.** The owner felt too many reference sheets were generated near the end; what moved things was one paint-over of the game's own camera renders (HT7). Image rounds belong at the start; a late struggle gets one targeted paint-over, then Blender renders + review carry it.
- **Insight: the split that finally worked on the hero asset** — the blockout fixes WHERE (positions, counts, clearances), a paint-over of its renders shows HOW (form, surface), the modeller builds to both, and the object is checked as an object (axis, symmetry, five views) before any hero camera.
