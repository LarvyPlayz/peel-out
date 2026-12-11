# BIOME KIT brief - skies, materials, lighting presets and the biome dresser (Oracle, 2026-12-11 night)

You are the second art builder for PEEL OUT (an original Roblox parkour game shipping TONIGHT). Do the work yourself; start no
sub-agents; Claude only (no GPT, NO AI image generation: skies and textures come from our own procedural Python scripts);
never max effort. Original art only.

Project root: C:\Users\Owner\.t3\scratch\2026-12-09-yo-so-i-m-gonna-934a0995 . Studio: studio_id
a7e9dd87-dd91-4495-86b4-253047d3aa0f. **You work on DISK for most of this job; Studio only in ONE short slot at the end.**

## Goal
The game is now six SETS, each its own biome in one shared style (docs/art-revamp2/biomes.md: read ALL of it; its
machine-readable twin is src/tools/maps/Biomes.luau). Produce the kit that lets any set's stages ("reps") take their biome's
look in one tool run: sky + lighting preset + re-tinted materials + props built from the existing uploaded kit.

## Rules
- docs/STUDIO_LOCK.md is mandatory for the Studio slot. Other builders are in Studio most of the time: claim only if FREE
  (or older than 45 min), keep your slot under about 20 minutes, save, release.
- You may edit: `src/StarterPlayer/StarterPlayerScripts/WorldFX.client.luau` (APPEND presets + register them; change nothing
  else in it; re-read it right before writing: another agent edited its sky ids today), `src/art/**`,
  `docs/art-revamp2/studio/materials.luau` (append rows), `src/tools/maps/Biomes.luau` (only to swap a stand-in variant for
  a new one), `assets/export/**` id files (append). New files: `src/tools/maps/BiomeDress.luau`, notes.
- You may NOT edit: Movement, MoveMath, Juice, Kit, FeatureKit, FeatureLib, rides, Config, HUD, Main, SpeedrunService,
  SetService, Sets.luau, LevelBuilder, KiteRun*.luau, Lobby2*.luau, any other agent's map builder. No collision of any map
  changes, ever: the dresser changes Material / MaterialVariant / Color / Transparency of Parts and adds non-colliding
  visuals into ONE folder `Dress` inside the map it dresses (destroyed and rebuilt each run).
- Gameplay colour code is frozen (teal use, coral tell, gold bananas only): never restyle a part that carries it (kick
  blocks, pads, hoops, bananas, feature Body parts with teal / coral, ride grab bars). When unsure, leave the part alone.
- Files UTF-8, LF, ASCII-only code comments; luau-lsp on changed Luau (docs/Memory/roblox-toolchain.md). Python:
  `encoding="utf-8", newline="\n"`.
- Captures only through Studio screen_capture with the Studio window in front; never the desktop; do not close apps.

## Read first
- docs/art-revamp2/biomes.md (all), src/tools/maps/Biomes.luau, docs/art-revamp2/style.md sections 2, 4, 5, 8b.
- Sky: src/art/sky_gradient.py, src/art/sky_clouds.py, assets/export/sky/asset_ids.json (note the v2 trick: ONE
  mirror-symmetric side image for the four side faces so seams cannot show; Up / Dn separate), decisions.md row "Sky v2".
- Textures: src/art/tex/make_textures.py + assets/export/tex/materials.json + docs/art-revamp2/materials-tech.md (near-white
  detail maps, the bevel-and-wear language), docs/art-revamp2/studio/materials.luau.
- Upload: docs/art-revamp2/pipeline.md (Open Cloud route, key handling, moderation wait) and upload-log.md (how it was run).
- Lighting: the `Preset` type and `PRESETS` table in WorldFX.client.luau; docs/art-revamp2/lighting.md (how LANTERN was
  tuned by measurement).
- Dresser: src/tools/maps/KiteRunDress.luau (helpers `style`, `slab`, `put`, `walls`, `dressBlock`, `dressDeck`, `lamp`,
  `dressFeatures`) + docs/art-revamp2/kiterun-dress-notes.md; src/tools/maps/RooftopsDress.luau (another agent's dresser
  built on it: see how it reused the helpers).
- Sets: src/ReplicatedStorage/Shared/Sets.luau (rep maps are `workspace.Maps.S<set>R<nn>` with attributes Set / Rep),
  src/tools/maps/LevelBuilder.luau (which part kinds / names a generated rep has), docs/art-revamp2/sets.md if present.

## Work order
**1. Skies (disk).** Five ramps from biomes.md: `JungleSky`, `DesertSky`, `StormSky`, `AuroraSky`, `WeaveSky`. Extend the
 two sky scripts with a ramp table (do not fork them): one mirror-symmetric SIDE image + UP + DOWN per biome. Storm: heavy
 streaks, a thin ember horizon. Aurora: mint and rose ribbons in the upper half, masked off the mirror axes; stars come
 from StarCount, not the image. Weave: flat `#0E0C2A` with a faint cream thread grid, every 8th thread brighter (lines
 must meet at the cube edges: make the grid pitch divide the face size). OPEN every PNG and look at it before upload;
 put a 2-face preview per biome in assets/export/sky/. Upload (15 images), ids into assets/export/sky/asset_ids.json.
**2. Variants (disk).** `L2_Sand` (soft wind ripples, 12 studs), `L2_Ice` (smooth top, a few deep cracks, low roughness,
 16 studs), `L2_Weave` (warp / weft threads, near-white on mid-grey so Part colour tints it, 4 studs) from
 make_textures.py in the same language as the existing maps (compare beside Stucco / Peel in a contact sheet; look at
 it). Upload, ids into assets/export/tex/asset_ids.json, rows appended to studio/materials.luau, then swap the three
 stand-ins in Biomes.luau (Dunewake Ground, Frostpeel Pier / Rim, Flickerweave roles) to the new variants.
**3. Presets (disk).** Append `JUNGLE`, `DESERT`, `STORM`, `AURORA`, `WEAVE` to WorldFX with the numbers of biomes.md and
 the new sky ids, registered in `PRESETS`. Keep the exact field set LANTERN uses so nothing is inherited from the
 previous preset by accident. Type-check.
**4. Dresser (disk): `src/tools/maps/BiomeDress.luau`.** Re-runnable tool script: given a map (or every map whose name
 matches `^S%dR%d%d$`), find its biome (`Biome` attribute, else `Biomes.Order[Set]`), set its `Biome` + `LightingPreset`
 attributes, and:
 - style every collidable Part by ROLE (attribute `Role`, else inferred from the LevelBuilder kind / part name; write the
   inference table in the notes; unknown -> `Block`) with `Biomes[...].roles`; water parts get the Kite Run skywater
   recipe tinted with the biome's `water`;
 - add the cheap trims that make greybox read as a place: deck edge beams + scroll ends on `Deck`, coping on `Block`
   tops, pier posts under decks (reuse dressDeck / dressBlock, tinted for the biome through MeshPart.Color);
 - biome scatter, each with its reason (one line per rule in the notes), from the EXISTING uploaded meshes named in
   biomes.md: Vinewild = moss slab on top faces, vine curtains on walls taller than 8, fern / bush at ground edges, a palm
   where a deck meets ground; Dunewake = a shade sail over each rest deck, pennant line between neighbouring piers, clay
   jars at deck corners; Stormkeep = quoins + notched coping, torch-pods (as lamps: light budget 24), banners on tall
   walls; Frostpeel = snow slab (L2_Cloud) on every top face, ice tint on piers, one warm pod per rest deck; Flickerweave
   = cream stitched border strips round every platform top, no other scatter. Peelhaven = KiteRunDress's own recipe;
 - `Hero_<Prop>` marker parts (invisible, non-colliding, placed by the course designers): build the named hero prop there
   from kit meshes; implement the five starred props of Vinewild and of Dunewake first, then Stormkeep's if time;
 - call `dressFeatures(map)` so feature models follow feature-art.md;
 - never touch parts carrying the gameplay colour code; print a summary (parts styled per role, props placed).
 Reuse KiteRunDress's helpers the smallest way that works (as RooftopsDress did); do not edit KiteRunDress.
**5. ONE Studio slot (lock).** Sync WorldFX, run studio/materials.luau, then:
 - Biome board: a tool script builds, for each of the six biomes, the same small test scene (two blocks, a deck on piers,
   a ground slab, a rock, water, a cloth sail, a kick block, a trampoline, a banana, the biome's hero props) as temporary
   maps with `Biome` + `LightingPreset`, far from every other map, dressed by BiomeDress. One Play session: visit each,
   third-person screenshot from the same relative camera into docs/art-revamp2/shots/biomes/ (`B1_peelhaven.jpg` ...
   `B6_flickerweave.jpg`) and one contact sheet `biomes_board.jpg`. Judge each against biomes.md ("does it read as PEEL
   OUT first, the biome second? are teal / coral / gold still the loudest things? any yellow, any grey or black shadow?");
   fix preset / tint numbers ONCE (edit WorldFX + Biomes.luau, re-sync, one more Play at most). Delete the board maps
   afterwards (keep the tool script: `src/tools/maps/BiomeBoard.luau`).
 - If rep maps of Sets 1-3 exist in the place (`workspace.Maps.S1R01` ...): run BiomeDress over them, check their collision
   is untouched (compare part positions / sizes / CanCollide before and after: a simple hash), take one shot per set.
   If they do not exist yet, say so: the Gameplay run can run the dresser itself.
 - save_place, lock FREE, no board maps left.

## Finish
Notes `docs/art-revamp2/biome-kit-notes.md`: ids, preset numbers as shipped (and what you changed from biomes.md, with the
reason), the role inference table, scatter rules with reasons, how to run BiomeDress and BiomeBoard, what is not done.
Do NOT edit HANDOFF.md or decisions.md.
Final reply (plain, short): what exists per biome (sky / preset / variants / props / dressed reps), the six board shot
paths (absolute) + the contact sheet, the place version, moderation state of the uploads, what is unverified or missing.
