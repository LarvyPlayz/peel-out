# PEEL OUT biome bible: six sets, one hand (Art Director, 2026-12-11)

Owner direction: the game is SETS 1-6; each set is its own biome in the same overall style; the look escalates with the
difficulty. This file is the source for every set's look. Machine-readable twin: `src/tools/maps/Biomes.luau` (palettes,
material table, preset names) - course builders and dressers read THAT, so a colour is typed once.
Lighting presets live in `WorldFX.client.luau` (`PRESETS`); a map picks one with its `LightingPreset` attribute and WorldFX
switches when the player enters the map (`InCourse` / `InArena`) - the client-side lighting zone already exists.

## 0. One hand: what never changes
Whatever the biome, a screenshot must read as PEEL OUT before it reads as "jungle" or "ice".
- **Shapes:** chunky, bevelled, readable at 30 studs; things end in a curl, a lean or a taper (the peel-curl ending);
  fat square carved posts; plank decks with edge beams and scroll ends; pink-stone feet in water.
- **Painting:** three tones per surface, lighter and warmer on top, cooler toward the foot (the baked vertex gradient).
  Shadows are never grey or black: each biome names its shadow colour.
- **Materials:** the shared `L2_*` MaterialVariants (near-white detail maps). A biome RE-TINTS them through Part / MeshPart
  colour; it never brings a foreign texture style. New variants are made by the same generator
  (`src/art/tex/make_textures.py`) with the same bevel-and-wear language.
- **Gameplay colour code (frozen in every biome):** teal `#2FB8A6` = the part you use; coral `#F2785C` = a tell (moves,
  drops, pushes); cream kick blocks with an amber stripe; royal-blue spring pads; lilac soft bounce; cyan grapple;
  **gold `#FFC83D` = bananas only**. So no biome may use saturated yellow, teal or coral as a WORLD colour: the desert is
  rose-sand, the ice is lavender-blue, the jungle is deep green, the grid is indigo.
- **Soft world, loud gameplay:** about 70 % of the frame is the biome's low-saturation family; saturation and glow only on
  what you interact with.
- **The plant:** every set hangs off the same Heartroot. Each biome has its own Heartroot sapling with a peel crown in the
  biome's tones (the set's landmark and its finish), lantern-pods are the lamps everywhere, skywater runs in every set (as
  water, sap, oasis, moat, ice or light).
- **Character, UI, rides, feature silhouettes:** identical everywhere (`feature-art.md`). A biome restyles a feature's
  materials, never its outline or its colour code.

## 1. The journey (story link)
Golden bananas keep the Skylands afloat, and the Heartroot of Peelhaven is tired: its fruit is thinning. The Zippit follows
the Heartroot's wind-blown seeds outward. Each seed grew a sapling in a stranger place, and each sapling still bears golden
bananas. Farther from home the world is wilder, harsher and finally unfinished - and so are the runs.

| Set | Biome | In one line | Hour | The look escalates... |
|---|---|---|---|---|
| 1 | **Peelhaven** (sky-village) | home: stucco workshops, kites, lantern-pods | lantern hour | warm pastel, wide and safe |
| 2 | **Vinewild** (jungle) | the wild canopy on the islands BELOW Peelhaven, where the Heartroot's roots hang | humid green afternoon | lush, saturated shade, things hang and sway |
| 3 | **Dunewake** (desert) | the dry shelf where the skywater ran out; kite caravans cross it | bleached late morning | bright, bare, long gaps, wind |
| 4 | **Stormkeep** (castle) | the old vault-fortress where the first Zippits hoarded golden bananas | storm dusk | dark stone, hard edges, machines |
| 5 | **Frostpeel** (ice kingdom) | the highest islands, where a Heartroot froze mid-bloom | aurora night | cold, glassy, slippery, glowing |
| 6 | **The Flickerweave** (the "simulation") | the edge of the world, where the islands are still being woven and stitches drop | no hour: the loom dark | abstract: the world shows its threads |
Kite Run (Set 1-2 finale) is Peelhaven's kite harbour: the carrier kites are how a Zippit leaves home, so the course that
ends Sets 1-2 is the pier you depart from. Reserve biomes (not built): Emberforge (volcano forge), Sunken Reef, Clockwork Mill.

## 2. Per biome

Palette rows are light / mid / shade (top / body / foot of the gradient). "Re-tint" = colour put on a Part that carries the
named `L2_*` variant. Lighting rows use the fields of a WorldFX `Preset`.

### Set 1 - Peelhaven (built: Lobby2, Kite Run, Lantern Rooftops)
- **Story:** home. **Gimmick:** the rides (kite lines, peel rails, pinwheels, the glide kite).
- **Palette:** `style.md` section 4 (stucco `#F9E4CC` / `#EBC4B0` / `#B893B4`, timber honey `#C98A52` / `#A8683F` /
  `#5B3640`, roof coral, leaf `#C2DE5C` / `#6DB85C` / `#2F7F66`, skywater `#7FF0E0`). Shadow lavender `#7668B8`.
- **Lighting / sky:** preset `LANTERN` (exists; sky v2).
- **Signature props (all built):** Great Peel, pink stucco workshop, carved pier post, lantern-pod, kite mast, sail wall,
  bell arch, pinwheel, market stall, vine with blossoms.
- **Feature families:** D rides; B plank platforms (crumble, timed plank, swing pallet); C cannon, hoops, gust; A boost.

### Set 2 - Vinewild (jungle)
- **Story:** below Peelhaven the Heartroot's roots hang into a wild canopy; the first seed fell straight down and grew here.
  The Zippit climbs DOWN the roots to pick the wild bananas. Old rope-and-plank trails of earlier pickers remain.
- **Gimmick: everything hangs.** Routes are strung between trunks: swing ropes, vine lines, hanging platforms; the floor
  is a river far below (a current that carries you back to the start).
- **Palette:** canopy leaf `#B7DB6A` / `#4FA45E` / `#1F6A5C`; deep leaf `#3E8F5A` / `#27705C` / `#1E4F5E`; bark
  `#C08A62` / `#8E5C4A` / `#553650`; mossy stone `#CFC9A8` / `#9DA88A` / `#5F7A7A`; plank (weathered) `#B98A5E` / `#8F6247`
  / `#553848`; river `#63D9C2`, deep `#1F9C9C`; accent = hibiscus rose `#FF7FA8` (flowers, small) and cream orchids.
  Shadow blue-green `#3F6E7A`.
- **Re-tints:** `L2_Bark` trunks `#8E5C4A`; `L2_Leaf` canopy pads `#4FA45E`; `L2_Moss` on every top face `#7DB85A`;
  `L2_StoneFace` ruins `#9DA88A`; `L2_Planks` trails `#8F6247`; `L2_Rock` boulders `#7E8A86`; water = Kite Run's skywater
  recipe tinted `#63D9C2`. New variant: none.
- **Lighting:** preset `JUNGLE`: ClockTime 14.2, Brightness 1.6, GeographicLatitude 20, Ambient (48, 78, 80),
  OutdoorAmbient (120, 150, 128), ColorShift_Top (255, 232, 170), Atmosphere Density 0.30 / Offset 0.2 / Color
  (190, 226, 190) / Decay (96, 150, 140) / Glare 0.2 / Haze 1.2, Bloom 0.45 / 32 / 1.2, ColorCorrection Saturation 0.08 /
  Contrast 0.05 / Tint (246, 255, 244), SunRays 0.22 / 0.8 (shafts through leaves). Sky `JungleSky`: zenith `#4FA8C8` ->
  mid `#9ED8C0` -> horizon `#E9F3C8`, sun `#FFF6D8`; mist below is mint `#CFEBD8`.
- **Signature props (* = hero tonight):** *giant buttress trunk with a hollow (`L2_HR_Trunk` / `L2_Tree_A` scaled, bark
  tint), *hanging leaf platform (`L2_Leaf` pad on two vines), *vine curtain (`L2_VineDrape_A/B`, `L2_Vine`), *mossy ruin
  arch (`L2_SmallGate` + moss), *jungle Heartroot sapling with a green-cream peel; palm cluster (`L2_Palm_A/B`), root
  bridge (`L2_RootOver_A/B`), waterfall (`L2_FallSheet`), rope bridge (`L2_BridgePost` / `L2_BridgeSpan`), fern beds
  (`L2_LeafPlant_A/B`, `L2_Bush_A/B`), firefly pods.
- **Feature families:** D swing ring / crane hook, monkey bars, water current, leaf boat; B rope bridge, drifting leaf,
  lily pad, tilt raft; C puffcap, geyser, updraft; A mud, sticky ivy wall, conveyor vine, water skim; E waterfall, coconut.

### Set 3 - Dunewake (desert)
- **Story:** a seed blew onto the dry shelf where the skywater ran out. Kite caravans cross it between wells; the sapling
  grows at the one oasis. The Zippit rides the caravan wind.
- **Gimmick: the ground gives way and the wind decides.** Sinking sand (stand still and you go under), dune slides, strong
  side gusts on a rhythm shown by every pennant at once; shade sails are the safe islands.
- **Palette (no yellow: rose-sand):** sand `#F6DCC2` / `#E2B79A` / `#B48A9C`; sandstone block `#EFC9A6` / `#D29C7C` /
  `#96687C`; sun-bleached timber `#D2AE8C` / `#A8805F` / `#6B4B56`; tent cloth cream `#FFF4E0` with indigo stripes
  `#4B56A8` (indigo is this biome's accent; coral stays a tell); dry brush `#B9C08A` / `#8E9E78` / `#5E7474`; oasis water
  `#6FE0D0`. Shadow violet `#8A6FB0`.
- **Re-tints:** `L2_Stucco` -> sandstone `#D29C7C`; `L2_Peel` (smooth, 16 studs) -> dune sand `#E2B79A`; `L2_Rock` -> mesa
  rock `#C08C84`; `L2_Planks` -> bleached `#A8805F`; `L2_CanvasCoral` stays for tells, tents use `L2_Peel` cream + indigo
  slabs. New variant: `L2_Sand` (wind ripples; until it exists `L2_Peel` stands in).
- **Lighting:** preset `DESERT`: ClockTime 10.6, Brightness 2.0, GeographicLatitude 30, Ambient (120, 96, 120),
  OutdoorAmbient (176, 150, 168), ColorShift_Top (255, 226, 190), Atmosphere Density 0.24 / Offset 0.35 / Color
  (255, 222, 196) / Decay (214, 170, 190) / Glare 0.5 / Haze 1.6, Bloom 0.4 / 36 / 1.4, ColorCorrection Saturation -0.04 /
  Contrast 0.08 / Tint (255, 246, 236), SunRays 0.08 / 0.5. Sky `DesertSky`: zenith `#5E8FD8` -> mid `#A9C4EC` -> low
  `#F2D6C6` -> horizon `#FFE7CF`, a big pale sun.
- **Signature props:** *shade sail on leaning poles (`L2_SailWall_26` laid flat, indigo stripe), *sandstone well tower
  with quoins and coping (`L2_YardTower` / stucco block recipe), *caravan kite-sled (`L2_Cart` + `L2_Kite_A`), *wind-carved
  rock arch (`L2_FloatRock`, `L2_Boulder_A/B/C` stacked), *oasis Heartroot sapling with a rose-cream peel; pennant lines
  (`L2_Bunting`, `L2_Windsock`), clay jars (`L2_Pot_A`), date palms (`L2_Palm_A/B`), market awnings (`L2_Awning_A/B`),
  half-buried gate (`L2_GrandGate` sunk to its lintel).
- **Feature families:** B sinking pad (as sinking sand), crumble (sandstone ledges), timed plank, airship deck (the
  caravan); C side gust, updraft (heat), cannon / catapult, pole vault; A slick peel (dune slides), boost, quarter pipe;
  E boulder (tumbleweed-coconut), peel slip; F plate + gate (well locks).

### Set 4 - Stormkeep (castle)
- **Story:** the first Zippit lords hoarded golden bananas in a vault-fortress and let its own Heartroot starve; the keep
  is empty now, its machines still turning. The seed the Zippit follows took root in the vault.
- **Gimmick: the castle is a machine.** Drawbridges, portcullises and chandeliers run on one clock (the bell): you read
  the whole room's rhythm, then cross it; walls crumble behind you.
- **Palette:** keep stone `#C9BFD2` / `#8E86A8` / `#4E4A72`; slate roof `#7C86B0` / `#565E8C` / `#343A60`; dark oak
  `#9A6A4C` / `#6E4638` / `#402A3C`; iron-bronze `#8C7A6A` / `#5E5258`; banner wine `#8E3E6A` with cream trim (the accent);
  moat `#4FC8C0`; torch-pod light `#FFC79A`. Shadow deep indigo `#3A3A78`.
- **Re-tints:** `L2_Ashlar` walls `#8E86A8`; `L2_StoneFace` towers `#9A92B4`; `L2_RoofTile` `#565E8C`; `L2_Planks` oak
  `#6E4638`; `L2_Bronze` -> dark iron `#6A5E62`; `L2_CanvasCoral` only on tells; banners = `L2_Peel` wine. New variant: none.
- **Lighting:** preset `STORM`: ClockTime 18.4, Brightness 1.0, GeographicLatitude 58, Ambient (58, 54, 96),
  OutdoorAmbient (104, 100, 150), ColorShift_Top (255, 190, 140), Atmosphere Density 0.34 / Offset 0.05 / Color
  (150, 140, 190) / Decay (70, 66, 120) / Glare 0.1 / Haze 2.0, Bloom 0.6 / 40 / 1.1 (pods and windows carry the frame),
  ColorCorrection Saturation -0.06 / Contrast 0.12 / Tint (236, 232, 255), SunRays 0.05. Sky `StormSky`: zenith `#2B2F66`
  -> mid `#5A5494` -> low `#B07AA0` -> a thin ember horizon `#F2A98C`; heavy cloud streaks; far lightning is a slow
  cloud-brightening, never a flash on the player.
- **Signature props:** *round tower with a cone roof and quoins (`L2_YardTower`), *drawbridge on chains (`L2_BridgeSpan`
  + bronze chain), *portcullis gate (`L2_GrandGate` + lattice), *chandelier ring of lantern-pods (swings: a ride grab),
  *vault Heartroot sapling growing through the floor, peel pale lilac; banner (`L2_Bunting` long form), battlement coping
  (`L2_KR_Coping_12` notched), wall torch-pod (`L2_KR_LampBracket` + `L2_HangingPod`), siege catapult, gargoyle spout.
- **Feature families:** F plate + gate, timed door, key + secret door, secret wall; B timed plank (drawbridge), flip
  panel (trapdoor), lift, phase blocks on the bell, crumble walls; C cannon / catapult; D chandelier swing (ring grab),
  kite line (banner lines); E pendulum log (ram), rolling boulder, waterfall (gargoyle spouts).

### Set 5 - Frostpeel (ice kingdom)
- **Story:** the highest seed landed where the air freezes. Its sapling bloomed once and froze mid-bloom: a glass peel that
  holds the aurora. The Zippit must reach it without ever fully stopping.
- **Gimmick: you never get your grip back.** Almost every floor is slick; speed is kept, not made. Fading cloud tufts and
  breath-timed ice bridges that melt behind you; warm lantern-pods are the only places with grip.
- **Palette (lavender-blue, not teal):** snow `#FFFFFF` / `#E6ECFF` / `#AEB6E8`; ice `#DDEBFF` / `#A9C2F2` / `#6C7CCB`;
  frost stone `#C9D0E8` / `#9098C4` / `#55598E`; frosted timber `#B7A0A8` / `#86707E` / `#4C4260`; aurora accents (sky
  only) mint `#9CF0D0` and rose `#F0A0D8`; pod light warm `#FFD2A0` (the one warm thing). Shadow `#5A62B8`.
- **Re-tints:** `L2_Cloud` (40 studs) -> snow `#E6ECFF`; `L2_PeelInner` (glossy) -> ice `#A9C2F2`, with Reflectance
  0.15; `L2_StoneFace` -> frost stone `#9098C4`; `L2_Planks` -> frosted `#86707E`; `L2_Rock` -> blue rock `#7C84B8`.
  New variant: `L2_Ice` (cracks under a smooth top; until it exists `L2_PeelInner` stands in).
- **Lighting:** preset `AURORA`: ClockTime 0.6, Brightness 1.4 (moonlit, readable), GeographicLatitude 75, Ambient
  (70, 80, 140), OutdoorAmbient (130, 140, 200), ColorShift_Top (190, 230, 255), Atmosphere Density 0.22 / Offset 0.3 /
  Color (170, 190, 240) / Decay (90, 100, 180) / Glare 0 / Haze 0.8, Bloom 0.7 / 44 / 1.0, ColorCorrection Saturation
  0.05 / Contrast 0.06 / Tint (236, 244, 255). Sky `AuroraSky`: zenith `#0E1440` -> mid `#243070` -> low `#5A60B0`, aurora
  ribbons mint and rose across the upper half, stars ON (StarCount 1500) - the only biome with stars.
- **Signature props:** *frozen Heartroot with a glass peel (`L2_HR_Peel` in `Glass`-like ice tint, inner glow),
  *ice-spire cluster (`L2_HighIslet` / `L2_FloatRock` stretched, ice tint), *snow-capped workshop (stucco block recipe +
  `L2_Cloud` snow slab on the roof), *icicle-hung arch (`L2_SmallGate`), *warm lantern-pod brazier (grip island); frozen
  waterfall (`L2_FallSheet` still, ice tint), snow drift (`L2_Cloud_A` flattened), sled (`L2_Cart`), frost banners.
- **Feature families:** A slick ice peel (everywhere), slide tunnel, quarter pipe, boost; B fading cloud, bubble (frost
  bubbles), drifting leaf (ice floes), sinking pad (thin ice), timed plank (ice bridges); C side gust (blizzard bursts),
  updraft, low-gravity zone (aurora wells), wind hoops; E waterfall, peel slip; D peel rails (ice ridges), cart (sled).

### Set 6 - The Flickerweave (our "simulation": the world's loom)
- **Story:** past the ice the Skylands are not finished. Peelhaven's kite-makers say the world is woven; here you can see
  the threads. Islands flicker between a few stitches of each place the Zippit has been. The last seed is here, still a
  pattern, and running the course is what weaves it into a tree.
- **Our own take, not anyone else's:** no falling green code, no black coats, no wireframe city. It is a LOOM: a dark
  indigo space crossed by cream and lavender threads in a warp-and-weft grid. Platforms are woven patches (embroidered
  squares of Sets 1-5: a patch of stucco, of moss, of sand, of slate, of ice) that knit in thread by thread and unravel
  again; a "glitch" is a dropped stitch (a square offset by one cell, threads hanging).
- **Gimmick: the floor obeys the beat.** Phase and rhythm blocks ARE the ground; colour-switch patches swap with each
  jump; portal pipes are threads you slide along; sections re-weave into a new order on every bell count.
- **Palette:** void `#141238` / `#0E0C2A`; thread cream `#FFF4E0`, thread lavender `#B9A8F0`; patch base indigo `#3A3888`
  / `#2A2866` / `#1B1A48`; patches of earlier sets use their mid tones at 70 % saturation; accent = thread rose `#F0A0D8`
  (unravelling) - teal, coral and gold keep their gameplay meaning and are the brightest things in view. Shadow: none
  (unlit feel), depth by fog.
- **Re-tints:** every platform is a bevelled slab in `L2_Peel` (cloth weave) tinted patch indigo with a cream stitched
  border (0.3 wide inset strips); earlier-set patches reuse their own variants. New variant: `L2_Weave` (warp / weft
  threads, cream on transparent-dark; until it exists `L2_Peel` + border strips stand in).
- **Lighting:** preset `WEAVE`: ClockTime 0, Brightness 0.6, Ambient (120, 112, 190), OutdoorAmbient (150, 140, 220)
  (flat, shadowless read: GlobalShadows stay on but the key is weak), Atmosphere Density 0.42 / Offset 0 / Color
  (40, 36, 100) / Decay (20, 18, 60) / Haze 0, Bloom 0.9 / 48 / 0.9 (threads and gameplay colours glow), ColorCorrection
  Saturation 0.1 / Contrast 0.1 / Tint (240, 236, 255). Sky `WeaveSky`: flat `#0E0C2A` with a faint thread grid drawn on
  the cube faces, brighter lines every 8th thread; no sun, no stars, no clouds.
- **Signature props:** *woven patch platform (5 skins, one per earlier set), *thread bundle (a tube of light you slide
  in: the portal pipe), *the loom frame (two giant combs: the set's landmark, built from pier posts and rails),
  *dropped-stitch block (offset cell with hanging threads), *the pattern-tree (Heartroot drawn in thread only, fills in as
  you near the finish); spool tower (kite-string spools), needle bridge, thread waterfall.
- **Feature families:** B rhythm phase block, colour-switch block, bubble, flip panel, fading cloud (unravelling patch);
  D portal pipe, kite line (threads); C low-gravity zone, wind hoops, balloon; F ring run, secret wall (a patch that is
  only thread); plus one feature from each earlier set, re-skinned as a patch, for the final exam.

## 3. How a biome reaches the place (pipeline, in order)
1. `src/tools/maps/Biomes.luau`: the palette + role table (below) - exists from tonight; builders read it.
2. Sky: `src/art/sky_gradient.py` / `sky_clouds.py` with the biome's ramp -> side / up / down images -> Open Cloud upload ->
   ids into `assets/export/sky/asset_ids.json` -> the preset in WorldFX.
3. New variants (`L2_Sand`, `L2_Ice`, `L2_Weave`): `src/art/tex/make_textures.py` -> upload -> `studio/materials.luau`.
4. Dressing: a rep map carries attributes `Biome` (key of Biomes.luau) and `LightingPreset`; a re-runnable dresser
   (`src/tools/maps/BiomeDress.luau`, built on KiteRunDress's helpers) styles each collidable part by its ROLE and scatters
   the biome's props where they have a reason. Roles (attribute `Role`, else inferred from name / LevelBuilder kind):
   `Deck`, `Block`, `Wall`, `Roof`, `Pier`, `Ground`, `Water`, `Rock`, `Cloth`, `Kick`, `Rim`.
5. Hero props: built from the existing kit first (the names in brackets above); a Blender model only where the kit cannot
   make the silhouette (expected first: shade sail, chandelier, ice spire, woven patch, jungle hanging platform).
**Tonight:** steps 1-4 for all six where time allows (palette, lighting, sky, re-tints), kit-built hero props and dressing
for the reps of Sets 1-3. Sets 4-6 get their preset, sky and re-tint table first; props follow.

## 4. Difficulty reads through the look (for the Gameplay run)
| Set | Platform read | Safe ground | What the art takes away |
|---|---|---|---|
| 1 | wide plank decks, parapets | everywhere | nothing |
| 2 | hanging pads, ropes | the river carries you back | a solid floor |
| 3 | small shade islands | only in shade | standing still |
| 4 | moving castle parts | between beats | free timing |
| 5 | slick ice | lantern-pod islands | grip |
| 6 | blocks that exist on the beat | none for long | certainty |
