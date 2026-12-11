# Biome kit notes (second art builder, 2026-12-11 night)

**STOPPED 17:50 by owner order (graphics wait until tomorrow; tonight is greybox gameplay only).** Sections 6-7 say where it stopped.

Brief: `biome-kit-brief.md`. Bible: `biomes.md`. What exists now, how to run it, and what is not done.

## 1. Skies (5 biomes, 15 Image assets, all moderation **Approved** at upload)

Made by `src/art/sky_clouds.py` (extended with a `RAMPS` table; no fork; `python src/art/sky_clouds.py` with no args still
writes the shipped lantern v2 files byte-identical, checked by md5). `sky_gradient.py` (v1) is untouched: the cloud script
holds the gradient too, so one table serves both looks.

`python src/art/sky_clouds.py JungleSky DesertSky StormSky AuroraSky WeaveSky` -> `assets/export/sky/<Sky>_{Side,Up,Dn}.png`
+ preview `_preview_<Sky>.png` (two side faces with the Up face above the seam; all five opened and looked at before upload).
Side = Ft / Bk / Lf / Rt (one mirror-symmetric image, seam-proof, the v2 trick); Up / Dn = the elevation ramp.

| Sky | Side | Up | Dn | Look |
|---|---|---|---|---|
| JungleSky | 76555150161659 | 79909782902650 | 108337207291769 | `#4FA8C8` zenith -> `#9ED8C0` -> `#E9F3C8` horizon, mint mist below, soft mint-white puffs |
| DesertSky | 116263698315755 | 127500330312302 | 72481425531013 | `#5E8FD8` -> `#A9C4EC` -> `#F2D6C6` -> `#FFE7CF`, rose-sand below, a few thin wisps |
| StormSky | 116588810191864 | 91200397892752 | 81726366508900 | `#2B2F66` -> `#5A5494` -> `#B07AA0`, thin ember horizon `#F2A98C`, heavy streaks + flat stratus layers |
| AuroraSky | 105236063328601 | 94188906169445 | 118518904749486 | `#0E1440` -> `#243070` -> `#5A60B0`, mint ribbon low, rose ribbon high (stars from StarCount 1500) |
| WeaveSky | 138557533239398 | 119815473778779 | 117402319400376 | flat `#0E0C2A`, cream thread grid every 32 px (divides 1024: lines sit on the face edges and meet), every 8th brighter |

Seam rules kept: anything drawn on a side face fades out below 33 deg elevation (side top edge = 35.3..45 deg); storm stratus and
aurora ribbons are functions of `cos(pi u)` (symmetric and flat at the mirror axis AND at the face edges: no crease); the jungle /
desert / storm cloud banks are masked off the mirror axes like v2. Asserted in the script.
Not in the image: the desert's "big pale sun" (the engine draws the sun; `SunAngularSize` is not in LANTERN's Sky field set, so a
preset that set it would leak into the next one; left at the place default 14).

## 2. Variants `L2_Sand`, `L2_Ice`, `L2_Weave` (9 Image assets, all **Approved**)

`python src/art/tex/make_textures.py Sand Ice Weave` (own RNG seeds 101 / 113 / 127: older maps byte-stable). Contact sheet beside
Stucco / Peel / PeelInner, plain and tinted: `assets/preview/lobby2/tex_biome_variants.png` (`src/art/tex/biome_sheet.py`).

| Variant | Ships | Studs | Base material | Maps (Color/Detail, Normal, Rough) | Look |
|---|---|---|---|---|---|
| L2_Sand | Detail | 12 | Sand | 115688350275208, 111665116398474, 81719749993740 | 10 soft asymmetric wind ripples per repeat, shaded from the height |
| L2_Ice | Detail | 16 | **Plaster** | 89995556982733, 97144977413189, 126054588224168 | smooth cloudy top, a few deep cracks, roughness 0.12-0.16 (cracks 0.6) |
| L2_Weave | **Color** | 4 | Fabric | 92623227156572, 127366166535999, 121154548074173 | plain weave, 8 x 8 threads per repeat, near-white threads on mid-grey 0.48 |

Decisions: Ice base is Plaster, not Ice / Glacier (those change footing friction; slickness is Movement's job, not the material's).
Weave ships its Color map (near-white on mid-grey, so the Part colour tints it); 16 threads per 4 studs read as grey noise on the
sheet, so 8. Rows appended to `studio/materials.luau`; ids in `assets/export/tex/asset_ids.json`. `Biomes.luau` stand-ins swapped:
Dunewake Ground -> `L2_Sand` (Sand), Frostpeel Pier / Rim -> `L2_Ice`, Flickerweave platform roles -> `L2_Weave` (Fabric).

## 3. Lighting presets (WorldFX, appended + registered in PRESETS)

`JUNGLE`, `DESERT`, `STORM`, `AURORA`, `WEAVE`, each with LANTERN's exact field set (Lighting 11 fields, Atmosphere 6,
Bloom 3, ColorCorrection 4, SunRays 2, Clouds 3, Sky 7) so nothing is inherited from the previous preset. Numbers = biomes.md.
Fields biomes.md does not give, and what I used: ExposureCompensation 0, EnvironmentDiffuse / SpecularScale 0, ShadowSoftness 0.2
(all = LANTERN); ColorShift_Bottom = the biome's shadow colour (LANTERN measured it has no visible effect); ColorCorrection
Brightness 0.02 (= LANTERN); Clouds Cover 0 (the sky image carries it); STORM SunRays Spread 0.5; AURORA SunRays 0 / 0.5;
WEAVE GeographicLatitude 41.733 (the default), ColorShift_Top (220, 210, 255), Glare 0, SunRays 0 / 0.5.
Not tuned against a board (stopped before the judging pass): numbers are exactly biomes.md.

## 4. BiomeDress (`src/tools/maps/BiomeDress.luau`)

Run (Studio Edit, after the map is built; re-runnable):
`return loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/tools/maps/BiomeDress.luau?t=" .. os.clock()))()`
- no argument: every `workspace.Maps` child named `S<n>R<nn>`; or pass a map Instance / map name.
- biome = map attribute `Biome`, else `Biomes.Order[Set]`; it writes `Biome` + `LightingPreset` on the map.
- collision: hash of every collider's name / position / size before and after, asserted equal (the run errors if it differs).
- prints per map: parts styled per role, visuals per kind, hero props, lights used (budget 24), the dressFeatures line, collision
  hash, and MISSING kit meshes (skipped, never an error).

### Role inference (attribute `Role` wins)
| Rule (first match) | Role |
|---|---|
| attribute `Dress` = `Deck` (CourseKit decks) | Deck |
| attribute `Dress` = `House` (CourseKit houses) | Block |
| name `RoofSlab` or contains `Roof` | Roof |
| contains `Water`, `Basin`, or Material Water | Water |
| `Pier`, contains `Post` / `Beam` / `Column` (SlideBeam is also tagged NoWallJump, so it stays as built) | Pier |
| `Street`, contains `Ground` / `Floor` / `Slab` | Ground |
| contains `Rock` / `Cliff` / `Boulder` | Rock |
| contains `Sail` / `Cloth` / `Awning` / `Canvas` | Cloth |
| contains `Rim` / `Kerb` / `Edge` / `Coping` | Rim |
| contains `Wall` | Wall |
| `D<n>`, contains `Deck` / `Plank` / `Bridge` | Deck |
| anything else | Block |
Never restyled: kick walls (`WallJump` + its Band / FramePost / FrameRail / WallBase / WallCap), `StickyWall`, Start, Finish,
checkpoints, anything in Bananas / GoldenBananas / Checkpoints / Link / Decor, any tagged part or a part inside a tagged model
(pads, rides, features: dressFeatures restyles those by family), MeshParts, invisible parts, Neon parts, and any part whose colour
is within 0.25 of teal / coral / gold / banana yellow / spring blue / grapple cyan. Role `Kick` = left alone.
Water = Neon in the biome's `water` colour + a skin slab in Dress with the Skywater_Flow texture (tag WaterFlow scrolls it).
Kit meshes are baked in Peelhaven colours: they are tinted by MeshPart.Color = biome role colour / Peelhaven role colour.

### Trims (all biomes except Flickerweave)
Deck: `L2_KR_DeckEdge_12` along all four top edges (12-runs spaced to overlap) + `L2_KR_DeckScroll` at both ends of the two
local-X sides; pier: `L2_KR_PierCapital_5` where a Pier meets a deck underside (scaled with the deck, 0.6-1.4). Block / Wall:
`L2_KR_Coping_12` runs + `L2_KR_Coping_Corner` round the top; quoins (`L2_KR_Quoin_12`) on blocks 10+ tall in Peelhaven,
Dunewake and Stormkeep.

### Scatter rules (one line each, with the reason)
- Peelhaven: one lantern-pod bracket per workshop (light budget) and vine drapes on stucco taller than 10 - KiteRunDress's recipe.
- Vinewild: moss slab on every Block / Wall / Rock / Ground top - the canopy grows over the old ruins.
- Vinewild: vine curtains (`L2_VineDrape_A/B`, up to 4) on walls taller than 8 - everything hangs.
- Vinewild: fern / bush at Ground corners, a palm where a deck meets ground - the floor edge reads as jungle (needs
  `L2_LeafPlant_A`, `L2_Bush_A`, `L2_Palm_A` in ReplicatedStorage.Assets: uploaded, NOT inserted yet; skipped until then).
- Dunewake: a cream shade sail with an indigo stripe on two leaning poles over each rest deck - shade is the safe island.
- Dunewake: pennant line (cream / indigo) between neighbouring decks' piers under deck level - every pennant shows the wind rhythm.
- Dunewake: a clay jar at one corner of each deck (max 16) - the caravan's water stores.
- Stormkeep: notched coping (merlons every 3 studs on the coping) + quoins - battlements.
- Stormkeep: a torch-pod (bracket + pod, 1 light) per block - the keep is lit only where you climb (budget 24).
- Stormkeep: a wine banner with cream trim on walls taller than 12 - the old lords' heraldry.
- Frostpeel: snow slab (`L2_Cloud` `#E6ECFF`) on every top face; decks get it inset 2 so the plank edges still read - the high islands.
- Frostpeel: piers / rims are ice by role; one warm lantern post (`#FFD2A0` light) per rest deck - the only grip, the only warm thing.
- Flickerweave: cream stitched border strips (0.3 wide, inset 0.5) round every platform top, nothing else - the patch is sewn in.
Rest deck = a deck at least 10 x 10, every other one in order of distance from Start, at most 8 per map.

### Hero props (`Hero_<Prop>` marker: invisible part, bottom face = the prop's ground; optional attribute `Scale`)
Built from Parts + the inserted kit (most meshes biomes.md names are uploaded but not in ReplicatedStorage.Assets, so the
silhouettes are Part-built in the same materials). Done: `Sapling` (every biome; crown tones per biome), Vinewild `Trunk`,
`HangingLeaf`, `VineCurtain`, `RuinArch`; Dunewake `ShadeSail`, `WellTower`, `KiteSled` (with `L2_Kite_A`), `RockArch`;
Stormkeep `Tower`, `Drawbridge`, `Portcullis` (`L2_GrandGate` + lattice), `Chandelier` (ring of `L2_HangingPod`).
Finally `dressFeatures(map)` from KiteRunDress (loaded with the map as its argument = restyle-only mode).

## 5. BiomeBoard (`src/tools/maps/BiomeBoard.luau`)
Builds `workspace.Maps.Board_<Biome>` x 6 at x 30000, z 30000 + 400 i (two blocks, a deck on a pier + a second deck, ground,
a rock, water, a cloth sail, a kick wall, a trampoline, a banana, a start disc, the biome's hero markers), each dressed by
BiomeDress. `("clear")` removes them. Shots: player on D1, camera O + (0, 20, 44) looking at O + (0, 7, -6).

## 6. Studio slot (17:50-17:52, place version 182)
- WorldFX pushed (single-file UpdateSourceAsync; nothing else synced). `L2_Sand`, `L2_Ice`, `L2_Weave` MaterialVariants created in
  MaterialService (same rows as studio/materials.luau).
- BiomeBoard built and dressed all six boards without error; every board's collision hash unchanged (13 colliders each). One Play
  started; ONE shot taken (Peelhaven board, LANTERN) and judged fine; then the stop order came: Play stopped, all six
  `Board_*` maps deleted, saved as version 182, lock released. No rep was dressed (20 Set 1 reps exist; none has a Dress folder).
- Shot method that works (for tomorrow): server sets the player's `InCourse` = board name (WorldFX switches preset) and anchors the
  HRP on D1; client binds a render-step camera (priority Last + 50) and hides `Camera.PeelHands`, the runtime `Leaderboard` part
  that another system drops into every course map (it sat right in front of the camera), and the ScreenGuis.

## 7. Finished / unfinished, and the next step
Finished (on disk, type-checked, in the place where noted): 5 skies (15 ids, Approved), 3 variants (9 ids, Approved; in place
v182), 5 presets in WorldFX (in place v182; all sky ids exist), Biomes.luau stand-ins swapped to the real variants,
BiomeDress.luau and BiomeBoard.luau (run once without error on the boards).
Unfinished:
- No board shots B1-B6 / contact sheet, no judging pass on the presets (numbers = biomes.md, untested in play except LANTERN).
- Set 1-3 reps not dressed (Set 1 reps exist in v182).
- Vinewild fern / bush / palm: `L2_LeafPlant_A` (95971023525577), `L2_Bush_A` (107770081636117), `L2_Palm_A` (76985468585875)
  are uploaded but not inserted into ReplicatedStorage.Assets (pipeline.md section 4); the dresser skips them and says MISSING.
- Most meshes biomes.md names for hero props are uploaded but not in Assets, so hero props are Part-built; Frostpeel /
  Flickerweave starred props other than the sapling are not built. Ice Reflectance 0.15 not applied (not a dresser property).
- The desert "big pale sun" is not done (see section 1).
Next step tomorrow (one Studio slot): `BiomeBoard.luau` -> one Play with the shot method above -> `docs/art-revamp2/shots/biomes/
B1_peelhaven.jpg` ... `B6_flickerweave.jpg` + `biomes_board.jpg` -> judge against biomes.md, fix preset / tint numbers once ->
`BiomeBoard.luau("clear")` -> run `BiomeDress.luau` (no argument) over the reps, check its printed collision hashes -> save.
