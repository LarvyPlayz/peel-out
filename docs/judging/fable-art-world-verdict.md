# PEEL OUT — Judge 1 Verdict: Art & World Revamp

**Judge:** Fable 5.2 (Oracle, Lead Art/World Director) · **Date:** 2026-12-09
**Inputs judged:** `FlowLabDusk.jpg`, `FlowLabOverview.jpg`, `GoldenBananaCloseup.jpg`, `skylands-art-ref.jpg`, `windmill-terraces-ref.jpg`, `mushroom-mesh-ref.jpg`, `golden-banana-ref.jpg`, `Kit.luau`, `Hub.luau`, `FlowLab.luau`, `WorldFX.client.luau`, `workflow-rules.md`, `art-bible.md`.
**Not done:** I did not open Studio (panel rule). The Hub critique is from `Hub.luau` alone; there is no Hub screenshot in `assets/preview/`. Everything marked **(verify)** needs one look in Studio.

---

## 0. Verdict in one paragraph

The owner is right, and the cause is structural, not cosmetic. Flow Lab is ten rectangular boxes with a sparkle wallpaper on the sides, hairline neon on the edges and lava-patterned slabs standing on top. The Hub is eight perfect cylinders at eight heights joined by planks, with six `TrussPart` ladders and no buildings. No amount of palette tuning fixes that, because the *silhouette* is an obby silhouette. The route design, the pad physics, the banana system and the firefly/squash juice are good and must be kept. The fix is a strict split: **keep the collision skeleton, replace the entire visual shell** with terrain, architecture and sculpted meshes, and cut neon from "everywhere" to "lights that real objects would have".

**Score today (10 = shippable indie look):** Flow Lab dusk 3.5 · Flow Lab daylight 2 · Banana close-up 4 · Hub (from code) 2.

---

## 1. Brutally honest critique

### 1.1 `FlowLabOverview.jpg` (daylight, whole map)

This looks like an edit-mode or SKY-preset capture, not NEON_DUSK. It is still the honest read of the geometry, and it is what a player sees when the dusk grade is not hiding things.

| # | What I see | Why it reads "Roblox obby" |
|---|---|---|
| 1 | Five or six tall purple boxes with dead-flat pale tops | Pure axis-aligned cuboids. No bevel, no cap, no base course, no taper, no overhang. The 36–40 stud sheer faces have nothing on them but wallpaper. |
| 2 | Boxes end in a flat bottom face hanging in the void | `deck()` builds a body and a skin and nothing else. There is no underside, no cliff, no reason the thing floats. It is a diorama on cotton balls. |
| 3 | Orange-grey zig-zag slabs standing on the decks like fences | This is the "magma". `PeelKickChevron` was meant to be cream with amber chevrons. It generated as a dark, high-contrast orange zig-zag, and it is on free-standing 2-stud slabs up to 54 studs tall (`wj(80, 82, 0, 54, …)`). They read as lava billboards. |
| 4 | Pale mint/ice tops, one flat colour per deck | `TOP = #B8F5D8` SmoothPlastic with no texture. A 32×32 stud square of unshaded mint is the default-part look. No paving, no path, no wear, no props. |
| 5 | Central green-striped pillar with a crystal on top | The spire is a 12×34×12 box. The stripes are the sticky wall's chartreuse neon bands. It reads as a traffic bollard. |
| 6 | Giant smooth pink ellipsoids below | 22 blobs of 70–160 studs. They read as bubblegum, not cloud. The map's shadow lands on them, which gives away the scale-model feel. |
| 7 | Hard band where sky meets pink fog | `Atmosphere.Decay` is pink (`255,170,225`) at density 0.2, so the lower half of the frame is flat pink-grey. There is no horizon, no distant land, no depth layers. |
| 8 | Four or five cream "ice-cream scoop" trees | Trunk plus stacked puffs, one per deck corner. Five trees on a 164×164 map is not foliage, it is a marker. |
| 9 | Composition | Everything is on one 90° grid at four heights (0/18/36/52). Nothing is rotated, curved or offset. That grid is the obby signature. |

### 1.2 `FlowLabDusk.jpg` (the "good" one)

The dusk grade is the best thing in the project so far: mood, glow and a clear identity. It still fails, for these exact reasons.

| # | What I see | Problem |
|---|---|---|
| 1 | Whole frame is one blue-violet hue | Floors, walls, sky and fog are the same hue and close in value. The mint tops have gone periwinkle-grey. There is no warm/cool contrast except the things that are wrong (lava walls). |
| 2 | Kick walls: orange-black zig-zag with glowing amber bars | Dark texture + `Neon` amber stripes + Bloom (`Intensity 0.85, Threshold 0.9`) = cracked lava. Five clusters of it dominate the frame. This is the owner's "magma walls". |
| 3 | Trampolines: glowing lime discs with a white centre | `Mat` is `Neon` `#52FF68`, with four `Neon` gold "springs". Under bloom they are green light blobs. This is exactly the sci-fi launchpad the workflow rules ban. |
| 4 | Hairline neon on every edge (cyan, pink, gold, white) | Outlining boxes in light draws attention to the fact that they are boxes. It is a wireframe look. |
| 5 | Cyan beam from the summit | The ice chute is a `Neon`-railed slab. It reads as a laser bridge, not a slide. |
| 6 | Mushrooms: flat red discs with lilac dots, stems hanging into the void | Cap is 10.5 wide × 3.2 tall, built from a squashed sphere, so it is a pancake. Three of them float over nothing with stems dangling. They read as spotted frisbees. |
| 7 | Trees: salmon and periwinkle puff-balls | Not a tree colour in any light. Not grounded. |
| 8 | Glowing floor chevrons and cream cubes with white glow caps | "Glowing arrows on the floor" and "stair cubes" are obby furniture. |
| 9 | Two other maps visible top-right as dark floating junk | Other courses sit in the same workspace within view. This alone breaks the "place" illusion. |
| 10 | Starfield speckle on the central block and spire | See 1.3 item 1. |
| 11 | Cloud blobs lit magenta | Still blobs. The nearest one is bigger than the map. |

### 1.3 `GoldenBananaCloseup.jpg`

| # | What I see | Problem |
|---|---|---|
| 1 | Walls are a dense field of four-point stars and blobs, magenta above, cobalt below | `PeelToyGloss` asked for "faint fine sparkle flake". It came out as galaxy-leggings fabric. It tiles visibly, it is the noisiest thing on screen, and it is on the largest surfaces. Loud surfaces behind ledges is the opposite of the art bible's own readability rule. |
| 2 | The banana is pale beige/tan | The Blender preview is `#FFC83D` gold. In game it is raw-dough beige with visible faceting near the top. The owner likes the 3D shape; the colour is broken. Root cause **not verified**. Check in Studio: `MeshPart.Color`, whether a `TextureID`/`SurfaceAppearance` came in with the import, and whether the export passed colours through `srgb_to_linear` in the wrong direction (a gamma-lifted `#FFC83D` is roughly `#FFE385`, which under blue ambient reads exactly this beige). |
| 3 | Banana stem is a brown box | The ref has a small chamfered stalk and a dark tip. In game it is a block. |
| 4 | Floor is flat pale mint with a hairline pink neon edge | Untextured default plastic. The neon line is 0.22 studs thick and looks like a rendering artefact. |
| 5 | Mushroom is a red disc with a yellow neon rim on a white cylinder | Close up it reads as a big red button. |
| 6 | Monkey bars: fat blue rails and yellow bars hanging from nothing | Good colours for a playground, but there are no posts and no frame. It floats. |
| 7 | Bridge rails are white square sticks with no posts | The plank texture itself is the best-looking surface in the shot. Keep the planks, fix the rails. |
| 8 | Sign text floats in mid-air and overlaps the banana | `BillboardGui` text with no board. |
| 9 | Sky is the default Roblox sky | Fine as a base, but nothing sits between the player and the skybox. |

### 1.4 `Hub.luau` (judged from code)

| # | Code | What the player gets |
|---|---|---|
| 1 | `island()` ×8, radii 9–60, tops at −6, 0, 10, 16, 18, 30, 45 | Scattered floating cylinders. Exactly what the owner said not to build. |
| 2 | `Plaza` r 60 + `PlazaStone` r 28 disc | A 120-stud flat pancake with a cobble circle on it. Nothing is on it but four neon squares and a box. |
| 3 | `ladder()` ×6 as `TrussPart` | The single most recognisable Roblox obby object. |
| 4 | `Spire`: 10×30×10 cream box + truss | A box with a ladder. |
| 5 | `WindmillBody`: a 14-wide cylinder with a disc on top | A windmill in name only. No sails, no roof, no door. |
| 6 | Portals: 12×12 `Neon` pink squares at `z −48`, text on billboards | Glowing floor squares in a row. No Launch Deck, no per-map identity. |
| 7 | `wjWall` tower: two free-standing 2×24×10 slabs | Two slabs in a field. |
| 8 | `bounce()`: 9×1×9 white slab | A white tile. |
| 9 | `grapple()`: `Neon` cyan balls in the sky | Hanging from nothing. |
| 10 | Palette: grass `#DDF5E2`, rock `#C9B8E8` | Near-white grass and lavender rock. Not grounded, and not vibrant either. |
| 11 | No shop, no pet-egg pavilion, no podium, no fountain, no monument, no water | There is no village in "Sky Village". |
| 12 | `dress()` has no fallback | If `PuffyCloudTree` / `CloudBush` / `LanternPost` / `SkyWaterfall` are missing from `ReplicatedStorage.Assets`, the Hub has zero trees and it fails silently. None of the four is in `assets/export/manifest.json`. **(verify)** |
| 13 | Hub carries its own copies of `part/visual/island/bridge/…` | Any Kit fix has to be made twice. Rebuild the Hub on Kit. |

### 1.5 What is good. Keep it.

- Flow Lab's route design and its commented physics. It is a tested, timed loop. **Do not move a single collision face.**
- The hitbox ≠ visual pattern in Kit (`padHitbox`, banana hitbox, `prop`). The whole revamp is built on it.
- Real 3D bananas with spin, bob, outline budget and sparkles. Only the colour is wrong.
- Fireflies, pad squash-and-stretch, breathing orbs, per-map lighting presets.
- `Sky_PeachWood` planks.
- The colour grammar (gold collect, cyan grab, pink portal, amber kick, red hazard). It survives; it just stops being neon.

### 1.6 Rules that caused this and must be amended

- `workflow-rules.md` rule 5 asks for "softly breathing neon edge lines". Replace with "lanterns, string lights, window glow, water shimmer".
- `movement-v5-spec.md` §3.3 "Neon-Toy Skylands" and its two generated materials (`PeelToyGloss`, `PeelKickChevron`) are the direct source of the speckle and the magma. Retire the look. Keep §2.8.
- `art-bible.md` §3–4 (lavender rock, mint grass, Cosmic Candy) is superseded by §2 below once the refs are approved.

---

## 2. The "Zero-Obby" revamp architecture

### 2.1 The one law: two layers

| Layer | Made of | Rule |
|---|---|---|
| **Collision skeleton** | Plain primitives (blocks, wedges, cylinders), the existing invisible hitboxes | Authoritative. Physics-timed. Flow Lab's stays byte-for-byte. May be invisible (`Transparency = 1`) where a mesh or terrain covers it. |
| **Visual shell** | Terrain, architecture trim, generated meshes | `CanCollide`, `CanQuery`, `CanTouch` all off for meshes. Obeys §2.8: nothing more than **0.25 studs** proud of a surface the player can touch. |

The 0.25 rule looks like it forbids organic shapes. It does not. It only applies where a player can touch. That leaves four places where big, soft, curved form is free:

1. **Outside the play footprint.** The outer faces of every map face the void. Nobody touches them. This is where the rounded cliffs go.
2. **Below the lowest walkable surface.** Undersides, roots, hanging vines.
3. **In dead zones**, with matching real collision. A deck corner that no route uses can hold a real building, a real tree with a trunk collider, a real rock.
4. **Inset, not outset.** Windows, niches and arch reveals are recessed or painted, never proud.

### 2.2 Six silhouette breakers, in order of leverage

1. **Wrap the footprint in land.** Every map becomes one island. Ring the square/disc footprint with an irregular cliff skirt (terrain + cliff meshes) that bulges 8–30 studs outward, with grass spilling over the lip and a tapering underside. From outside, the square is gone. From inside, the player looks out over grass, trees and rock instead of a box edge.
2. **Everything is a building or a hill.** A platform with a sheer face is a house, a retaining wall, a tower or a rock terrace. Give each one a base course (darker stone, 2 studs), a body, and a cap (light stone coping). Three bands of value make a wall read as built.
3. **Curve the plan.** Collision can be curved: cylinders, arcs of 8–12 segments, wedges for ramps. In new layouts (Hub, Windmill Terraces) rotate masses 5–20° off axis and avoid equal heights. Flow Lab keeps its grid; the shell hides it.
4. **Cap, don't outline.** Replace every neon edge line with a rounded stone coping in a light value (`#F4E9D4`). The art bible's "top is 12–20% lighter than the wall" rule then does the readability job that the neon line was doing.
5. **Five clean materials per map.** Big shapes, low contrast. The squint test: at 60 studs a surface must read as one colour. If a generated material fails it, delete it.
6. **Depth in three planes.** Foreground frame (trees, arch, lantern), midground play space, background skyline (3–5 distant island silhouettes at 800–1,500 studs, a windmill or tower on one). Other maps must never be in view: space maps at least 4,000 studs apart or unparent inactive maps client-side (implementer's call).

### 2.3 Terrain: where it goes and where it must not

**Use it for:** island tops outside gameplay tops, lawns and hills in the Hub, perimeter slopes, cliff skirts, pond and stream beds, dirt/sand paths.

**Never use it for:** kick walls, mantle ledges, pad seats, any timed route surface. Two hard reasons:
- Terrain voxels are 4 studs. A timed ledge cannot be 4-stud accurate.
- Wall-kick "same wall" logic compares parts. All terrain is one instance, so every cliff would be "the same wall".

**Recipe (re-runnable builder):**
- Clear the map's bounding box to `Air` first. Destroying the map model does not remove terrain, so `Kit.newMap` needs this or re-runs will stack.
- Rolling ground: many overlapping `Terrain:FillBall` calls with radius 20–60, centres sunk below the surface, so only the caps show. This gives domes, not steps.
- Terraces: `FillBlock` for the flat, then `FillBall`/`FillWedge` along the lip to round it.
- Cliff skirt: `FillBall` chain in `Rock`/`Sandstone`/`Limestone` around the footprint, then hang `IslandUnderside_A/B/C` (already exported, just recolour to warm rock) and the new cliff meshes over the join.
- `Terrain.Decoration = true` for moving grass blades. That is free "living/breathing".
- Default terrain textures are noisy. Generate clean stylized variants (`generate_material`, base `Grass`, `Rock`, `Sandstone`, `Ground`) and set them as base-material overrides in `MaterialService`. **(verify terrain honours the override.)**

**Known traps:**
- `Terrain:SetMaterialColor` is per place, not per map. All maps live in one place. So give each map *different terrain materials* (Hub: `Grass` + `Limestone` + `Sand`. Windmill: `LeafyGrass` + `Sandstone` + `Ground`. Flow Lab: `Slate` + `Pavement`, little grass) and let lighting do the rest.
- Terrain water puts the Humanoid into Swimming, which will fight the custom movement. Use terrain water only where the player cannot reach (below cliffs, moats outside the footprint). For fountains, canals and ponds inside the play space use a thin glass-blue part with a scrolling `Texture`, over a solid floor. Waterfalls are a mesh or `Beam` with a scrolling texture plus a mist emitter.
- Test running, sliding and a kick attempt against terrain before building on it.

### 2.4 Materials: the clean list

Built-in materials first. They are free, consistent and clean enough. Generate a variant only when the built-in fails the squint test.

| Surface | Material | Notes |
|---|---|---|
| Walls (stucco) | `Plaster` | Cream, lilac-grey at dusk. The kick-wall material. |
| Base course, copings, steps | `Limestone` / `Sandstone` | Light, warm. |
| Plaza paving | `Pavement` or a clean `Cobblestone` variant | Large stones, soft joints. |
| Roofs | `ClayRoofTiles`, `RoofShingles` | Terracotta in the Hub and Windmill, deep teal in Flow Lab. |
| Timber | `WoodPlanks` (`Sky_PeachWood` works), `Wood` | Frames, pergolas, bridges, ladders. |
| Brick (Windmill only) | `Brick` | Warm orange-red, low contrast. |
| Glazed tile (Flow Lab only) | `CeramicTiles` | Aqua/cobalt. The slide and the fountain. |
| Trampoline pad | `Rubber` / `Fabric` | Matte. Never `Neon`. |

**Banned:** `PeelToyGloss`, `PeelKickChevron`, any starfield/sparkle/speckle, any zig-zag or high-contrast pattern on a surface larger than a sign, `Neon` on structure.

### 2.5 Neon and bloom discipline

`Neon` is allowed on exactly these: lantern glass, string-light bulbs, window panes, the grapple ring, the portal swirl, the checkpoint gem, the banana's inner core. Target under 3% of the frame.

- NEON_DUSK bloom is `Intensity 0.85, Threshold 0.9`: everything light-coloured blooms. Go to about `Intensity 0.5, Threshold 1.15`.
- SKY `ColorCorrection.Saturation 0.3` is a crutch for a pastel palette. With natural mid-saturation colours, drop to about `0.12`.
- SKY `Atmosphere.Decay` pink makes the fog band. Use a horizon colour that matches the sky (`#CFEAFF`), warm-white decay, density near 0.15.
- Dusk needs warm against cool: orange lantern pools (`PointLight` `#FFB45A`, range 18–24) on blue-violet stone. That contrast is the dopamine, not the edge lines.

### 2.6 Kit replacements (visual spec; collision unchanged)

| Kit piece | Today | Replace with |
|---|---|---|
| `wjWall` | Lava pattern + 2 neon bars | Cream `Plaster` panel (`#FFF1DC`) in a dark timber frame (frame ≤ 0.2 proud). One **matte** amber band (`#FFB870`) of three painted chevrons at chest-to-head height. Amber is at most 12% of the wall. Reads as a half-timbered climbing wall. Free-standing slabs get a stone base and a tiled cap so they are garden walls, not billboards. |
| `stickyWall` | Mint slab + chartreuse neon | An ivy wall: green leaf-covered trellis on stone. Green still means sticky, and it is a real thing. |
| `trampoline` | Neon lime disc | Mesh from Brief 2. Segment so the mat is its own part **named `Mat`** (WorldFX squashes the child named `Mat`). Pad top stays 1.4 above the deck, so the trampoline must be low-profile. |
| `mushroom` | Pancake + neon rim | Mesh from Brief 3. Cap must be its own part **named `Cap`**. Halo becomes a soft ground ring of tiny glowing spores, not a neon disc. |
| `tree` | Puff-balls | Meshes from Brief 4: round tree, cypress, blossom tree, bush. Plant in clusters of three, three sizes, with a trunk collider only in dead zones. |
| `island` | Disc + rim | Terrain top + cliff skirt + recoloured `IslandUnderside`. |
| `ladder` | `TrussPart` | Keep the truss for climbing, set `Transparency = 1`, put a wooden ladder prop on it. |
| `monkeyBar` | Floating bars | Same triggers. Bars hang from a timber pergola or playground frame with posts into the ground or into both buildings. Yellow rungs, timber frame. |
| `grapple` | Neon ball in the sky | Brass ring on a wooden crane arm where a building is near; on a tethered balloon in open sky. The balloon bobs (reuse `PulseOrb`). |
| `iceRamp` | Neon-railed slab | Glazed aqua-tile water slide with a low tile kerb and a water sheen. `IceSurface` tag unchanged. |
| `sign` | Post + floating text | Wooden signboard with the text on a `SurfaceGui`. |
| `start`, `checkpoint` | Neon disc, neon plate | Timber start gate with bunting over a painted line. Checkpoints are a stone inlay with a small cyan gem. |
| `chevrons` | Neon floor arrows | Inlaid mosaic arrows, matte, 15% lighter than the floor. |
| `glow` edge lines | Everywhere | Remove. Stone coping instead. |
| `cloudSea` | 70–160 stud blobs | Clusters of 5–9 overlapping flattened puffs of 20–60 studs, lower (−200), white with a tinted underside. Haze softens them. |
| `banana` | Beige | Fix the colour to `#FFC83D` with a `#FFE484` highlight. If the tint cannot be fixed, regenerate from `golden-banana-ref.jpg` and compare side by side. |

### 2.7 `generate_mesh` rules

- One object per `hintImage`. Sheets are for judging style; crop each approved object to its own square before `store_image`.
- White background, no shadow, no glow, no particles. Whatever is in the picture becomes geometry.
- No thin wires, ropes, nets or leaves on cards. Solid chunky forms only.
- Set `size` in studs and `maxTriangles` explicitly. Use `segmentation: "explicit"` with `partNames` wherever a part must animate (`Mat`, `Cap`, windmill sails).
- All generated meshes: `CanCollide/CanQuery/CanTouch = false`. Collision is a primitive under them.
- Judge every mesh in a Studio viewport screenshot next to a character before it enters a map.

| Asset | `size` (studs) | `maxTriangles` | `partNames` |
|---|---|---|---|
| Trampoline | 10.6 × 1.7 × 10.6 | 3,000 | `frame and legs, safety pad, mat` |
| Bounce mushroom | 10.6 × 7 × 10.6 | 2,500 | `cap, stem` |
| Round tree | 14 × 18 × 14 | 4,000 | none |
| Cypress | 6 × 22 × 6 | 2,000 | none |
| Bush | 7 × 4 × 7 | 1,200 | none |
| Cliff chunk | 24 × 20 × 8 | 3,500 | none |
| Stone arch | 18 × 14 × 4 | 2,500 | none |
| Windmill | 24 × 54 × 24 | 10,000 | `tower, roof cap, sails` |

### 2.8 The three hero spaces

Three maps, three places. They must not share a wall colour, a roof colour or a time of day.

| | Suncrest Plaza (Hub) | Starlight Courtyard (Flow Lab) | Windmill Terraces (Tag Arena) |
|---|---|---|---|
| Time | Golden afternoon, 15:45 | Blue hour, 18:35 | Bright late morning, 10:30 |
| Walls | Cream stucco `#FFF1DC` | Lilac-grey plaster `#8E86B5` on dark stone `#4B4A72` | Warm brick `#D9764F` and sandstone `#E8CFA0` |
| Roofs | Terracotta `#E2725B` | Deep teal tile `#1F6F78` | Timber shingle `#9A6B45` |
| Accent | Teal shutters `#2FB7B0`, sun gold | Warm lantern `#FFB45A`, aqua tile `#35C6D9` | Red-and-cream sail canvas, wheat yellow |
| Green | Lawn `#5CC46A`, cypress | Dark garden green `#2F7D5B` | Orchard `#4FB357`, hay |
| Water | Stream, canal, fountain, cliff waterfall | Glowing reflecting pool | Millpond and mill race |
| Landmark | Banana fountain + bell tower | Lantern clock tower | The turning windmill |
| Life | Petals, bunting, butterflies | Fireflies, string lights, lit windows | Sails, wheat sway, weathervane |

#### A. Suncrest Plaza (Hub) — full rebuild on Kit

One kidney-shaped island, about 260 × 220 studs, rising about 45 studs over four curved terraces. Every area is walkable from every other. Compass: players spawn at the south rim facing north.

- **T0, Y 0 — the Plaza.** Round paved court, radius 38. Fountain basin radius 12 in the centre with the **banana monument** on a plinth (scale the fixed `GoldenBanana` ×10; do not generate a new one). Spawns in an arc on the south rim so the first frame is: fountain and monument in front, Market Row left, Launch Deck right, hill and tower behind.
- **West — Market Row, Y 0 to 4.** Three pavilions on an arc: Shop (timber frame, striped awning, counter), Pet-Egg Hatchery (round gazebo, nest, big spotted egg on the roof; reuse `SkyEgg`/`CrystalEgg` scaled up), Skins stall. A small playground yard beside it holds the trampolines and monkey bars.
- **East — Launch Deck, Y 6.** A stone pier out over the sky, reached by a broad stair. Portal gates on its curved outer rim, one per map, each built differently: wooden garden gate (Practice Park), stucco arch with a tiny windmill finial (Windmill Terraces), mossy stone with lanterns (Twilight Grove), aqua-tile arch with string lights (Starlight Courtyard). The `Portal_Course_N` trigger parts stay; they become invisible under a round stone medallion.
- **North — Champion's Terrace, Y 12.** A real 3D podium (three stone steps, banners) with leaderboard boards on the wall behind. Amphitheatre steps run down to the plaza and double as a tag route. An arcade tunnel runs under the terrace (the "under" route).
- **Summit — Suncrest Tower, Y 24 to 45.** Slim cream bell tower with a golden sun weathervane. The old Lookout banana lives on its balcony. The windmill is **not** here: it belongs to the arena. One distant island may carry a tiny windmill silhouette as a tease.
- **Water line.** Spring at the tower → small cascades down the terraces → stone canal along the plaza edge under two footbridges → fountain → waterfall off the south-east cliff. One continuous line of water is what makes the island read as connected.
- **Two satellites at most**, each within 30 studs of the main cliff, same rock, reached by rope bridge or grapple: a crystal grotto islet (reuse `CrystalCluster`) and a lantern garden islet.
- **Tag loops:** around (plaza ring and cliff path), over (rooftops, bridges, tower balcony), under (terrace arcade, canal underpass). No dead ends.
- **Foliage:** 14–18 trees in clusters of three, cypresses flanking stairs, flower boxes on every window, hedges on terrace lips.
- **Contracts to keep:** `Start`, `Portal_Course_N`, `Spawns` (6+), `PowerupSpawns` (8), `Bananas` B1–B20.

#### B. Starlight Courtyard (Flow Lab) — re-skin only, zero collision changes

A hilltop festival courtyard at blue hour. Same routes, same numbers.

| Existing element | New look |
|---|---|
| Outer faces (x ±82, z ±82) and all undersides | Cliff skirt and rock underside. The square disappears. |
| `Summit`, `EastRidge`, `SouthWestTower` (L2) | Three different buildings: a tall townhouse, a long gallery, a squat tower. Plaster over a stone base, lit windows (inset, emissive), flat paved roofs with stone coping. |
| `WestTerraceN/S`, `SouthEastDeck` (L1) | Garden terraces with retaining walls, potted trees in the dead corners. |
| `Courtyard`, `CanyonFloor`, `ChimneyYard` (L0) | Stone-paved piazza with a mosaic compass and a shallow **glowing reflecting pool** (fake water under glass, cyan light from below). |
| Central block + arches | A gatehouse with two real stone archways (the lintel and keystone already exist), a flat roof terrace, lanterns in each arch. |
| Spire | A slim lantern clock tower with a tiled cap. The sticky wall on its north face becomes ivy. |
| Kick walls (10) | Cream plaster in timber frames. They become the lightest vertical surfaces in the dusk scene, so "cream = kick" reads better than today. |
| Canyon walls and ridge backstop | Tall garden walls with a stone base, tile cap and a hanging lantern row. |
| Ice chute | Glazed aqua-tile water slide off the townhouse roof. |
| Trampolines (5), mushrooms (6) | Meshes. The three void mushrooms grow from a mossy rock shelf about 20 studs below the route (off-route, visual), so they no longer float. |
| Monkey bars | Rungs under a timber pergola spanning the two buildings. |
| Neon edge lines, floor chevrons, orbs | Removed. String lights between buildings, paper lanterns, mosaic arrows. The two corner orbs become tethered paper-lantern balloons. |
| Trees (5 puffs) | 10–12 dark-green trees and cypresses in planters and on the cliff skirt, each with a firefly zone. |
| Cloud sea, sky | Smaller clustered clouds, magenta-peach horizon, first stars, two distant island silhouettes with lit windows. |

#### C. Windmill Terraces (Tag Arena, replaces Course_1)

A sunlit terraced hill-farm village wrapped around a turning windmill. Compact, 3–4 layers, continuous loop.

- **Footprint:** one irregular island, about 170 × 170 studs. Reuse Flow Lab's proven metrics so no new physics maths is needed: 18-stud layers, 14 × 11 archways, 11-wide chimneys, 4.5-stud mantle steps, pad tops at deck + 1.4.
- **L0 (Y 0):** ring path around the hill: millpond, orchard, wheat patch, hay bales. Four archways pass under the terraces (the "under").
- **L1 (Y 18):** a terrace ring of brick-and-sandstone retaining walls with farm cottages in the dead corners (the "around").
- **L2 (Y 36):** rooftops and the windmill's timber gallery, a full circle around the tower (the "over" and the loop core). Four spokes out: stone arch bridge, plank bridge, monkey-bar pergola, trampoline hop.
- **L3 (Y 52):** the mill cap lookout. One hard banana or power-up.
- **Windmill:** tower about 22 wide, 54 tall, mesh from Brief 5. The **gallery is kit-built**, not part of the mesh, so what you see is what you stand on. Sails are a separate part, visual only, turning slowly (6–8°/s) on the client. The sail disc must sit over a no-route zone with its lowest tip at least 10 studs above the highest surface beneath it.
- **Dressing:** round orchard trees with fireflies, fences, crates, a cart, washing lines, bunting, a weathervane, mushrooms in the shady north corner, trampolines in the farmyard.
- **Differences from `windmill-terraces-ref.jpg`:** the ref is a symmetric 4-tower grid with neon strips. Break the symmetry, vary the heights and plan angles, delete all neon, add trampolines.
- **Flag for the implementer (not art):** `Course_1` has PBs, medals and `MapVersion` in `Config`/`DataService`. Replacing the map under the same id needs a version bump or a new id.

### 2.9 Ship gate: the Zero-Obby test

A map does not pass until a viewport screenshot from spawn and one from above show **none** of these:

1. A box or disc with a visible flat underside.
2. A visible `TrussPart`.
3. A glowing square or disc on the floor.
4. A free-standing slab with no base and no cap.
5. A flat single-colour top wider than 30 studs with nothing on it.
6. A sheer face taller than 12 studs with no base/body/cap banding.
7. A neon line on structure.
8. A speckle, sparkle or zig-zag texture.
9. Text floating in the air.
10. A tree made of balls, or a cloud that is one ellipsoid.
11. Another map in view.
12. A beige banana.

### 2.10 Build order

1. **Kit colour and material pass, no new assets:** drop both generated materials, de-neon walls/trampolines/edges, fix the banana tint, retune bloom. This removes the "magma" complaint in an hour.
2. **Generate and judge the refs** (§3). Nothing below starts before the Art Gate.
3. **Meshes:** trampoline, mushroom, trees, cliff/arch, windmill. Each judged in a viewport screenshot.
4. **Hub rebuild** (owner's top complaint).
5. **Flow Lab re-skin** (cheap; proves the shell on a tested layout).
6. **Windmill Terraces** and `RoundService` rotation.

---

## 3. Reference image production sheet

For the `flash` image generator. **18 images in the first pass.** Fable judges every candidate before any `store_image`.

### 3.0 Shared blocks (paste verbatim)

**STYLE LOCK** — append to every prompt:

> Art style: stylized 3D game art for a cozy indie 3D platformer. Chunky hand-crafted shapes with softly bevelled, slightly rounded edges. Clean hand-painted textures made of large simple shapes, with no fine noise, no speckle, no sparkle and no grunge. Soft ambient occlusion. Vivid but natural colours. Clear readable silhouettes. Every object is a charming stylized version of a real-world thing. No science fiction: no holograms, no energy rings, no glowing launch pads, no metal tech panels, no neon outlines on buildings or ledges. No lava, no molten or zig-zag patterns. No text, no letters, no numbers, no logos, no UI, no characters, no watermark.

**MESH LOCK** — append to every white-background prompt, before the style lock:

> A single object, centred, seen from a three-quarter view about 30 degrees above. Isolated on a pure flat white (#FFFFFF) background: no floor, no ground shadow, no gradient, no glow, no particles, no sparkles. Soft even studio lighting, matte surfaces, no strong highlights. Solid chunky closed forms only: no thin wires, no loose strings, no netting, no transparent parts. The whole object is in frame with a white margin on every side. Square image.

**Universal rejects (any one fails the candidate):** anything sci-fi; neon outlining a building or ledge; platforms or stepping tiles floating apart in the void; lava or high-contrast pattern walls; photorealism or gritty micro-detail; text or watermark; a character; more than about six materials; pastel so pale that grass is not green.

**Universal accept test:** can I name the Roblox material for every surface, and is every area joined by walkable ground?

### 3.1 Existing refs: status

| File | Verdict |
|---|---|
| `skylands-art-ref.jpg` | **Mood only. Not a layout ref.** Good grass, strata cliffs, low-poly trees, monkey bars. But it is scattered islands joined by floating stepping tiles (an obby layout), with neon strata lines and a sci-fi ring pad bottom-left. Do not build from it. |
| `windmill-terraces-ref.jpg` | **Approved for materials and mood. Rejected for layout.** Connected, layered, grounded, great windmill. But it is a symmetric 4-box grid, with neon cyan strips on the sails and ledges and glowing rings under mushrooms. Superseded by Brief 5 plus §2.8 C. |
| `mushroom-mesh-ref.jpg` | **Style approved, not production-ready.** See Brief 3. |
| `golden-banana-ref.jpg` | **Approved** as the colour and shape target for the banana. |

### Brief 1 — Suncrest Plaza hero concept (4 images, 16:9)

**1A. Overview ×2**

> High three-quarter aerial view of a small cozy sky village called Suncrest Plaza, built on ONE single connected floating island, kidney-shaped, about the size of a football pitch, under a bright warm late-afternoon sky. The island rises in four broad curved terraces like a terraced hillside, joined by wide stone stairs, grassy ramps and paths. Every area is reachable on foot and nothing floats separately. Lowest and largest terrace: a round sandstone-paved plaza with a circular stone water fountain in the middle, and a large polished golden banana statue on a plinth in the centre of the fountain. Around the west side of the plaza, an arc of three small pavilions with cream stucco walls, chunky timber beams, terracotta roof tiles and striped fabric awnings: a shop stall, a round gazebo with a big pastel spotted egg on its roof, and a tailor stall. On the north terrace above the plaza: a stone winners' podium with three steps and coloured banners, with amphitheatre steps leading down to the plaza. On the east side, a stone pier juts out over the open sky, with four different archway gates along its curved outer edge: a wooden garden gate with flowers, a cream stucco arch with a tiny windmill on top, a mossy stone arch with hanging lanterns, and a blue glazed-tile arch with string lights. Each arch has a soft swirl of coloured light inside it. On the highest terrace: a slim cream bell tower with a terracotta cap and a golden sun weathervane. A clear turquoise stream starts near the tower, steps down the terraces in small waterfalls, runs through a stone canal under two small arched footbridges at the edge of the plaza, and pours off the island as a waterfall into the clouds. Lush rounded trees in clusters of three, tall slim cypress trees, flower boxes, hedges, lantern posts, bunting flags strung between buildings. The island's sides are rounded layered warm tan rock cliffs with grass hanging over the top edge and a tapering rocky underside with a few vines. Two tiny matching islets sit very close by, linked to the main island by a rope bridge. Deep blue sky, big soft white clouds, a few small distant islands, a sea of clouds far below. A few warm fireflies and drifting petals.

**1B. Ground-level spawn vista ×2**

> Eye-level view from the south edge of the plaza of Suncrest Plaza, a cozy sky village on a single floating island, looking north. Camera at the eye height of a small character, wide lens, warm late-afternoon sun from the left. Foreground: sandstone paving with grass tufts at the edges. Centre: a circular stone fountain with sparkling turquoise water and a large polished golden banana statue on a plinth. Left: an arc of three small pavilions with cream stucco walls, timber beams, terracotta roofs and striped awnings, one with a big spotted egg on its roof. Right: wide stone steps up to a stone pier where a row of four different archway gates glows softly. Behind the fountain: amphitheatre steps up to a terrace with a three-step stone podium and banners, then a grassy hill with rounded trees and cypresses, a stream with small waterfalls, and a slim cream bell tower with a golden sun weathervane against a deep blue sky with big white clouds. Bunting flags overhead, lantern posts, flower boxes, a few fireflies and drifting petals.

**Judge for:** one landmass (hard fail if islands are scattered); curved terraces, not boxes; fountain + banana is the clear focal point; Launch Deck gates are visibly different from each other; a continuous water line; the vista has clear foreground, midground and background; the sky has depth.

### Brief 2 — Stylized backyard trampoline, mesh ref (2 images, 1:1, white)

**2A. Blue pad**

> A stylized low-profile round backyard trampoline, chunky and toy-like. A round matte charcoal-black bounce mat in the centre, about 70 percent of the total diameter, with a simple pale grey stitched ring at its centre. Around the mat, a thick padded safety ring in bright royal blue vinyl with eight stitched panel seams and thin yellow piping. Underneath, a round tubular galvanized steel frame standing on four short, wide U-shaped tube legs. The trampoline is squat: its total height is about one sixth of its diameter. The springs are hidden under the pad. No safety net, no poles, no ladder.

**2B. Two-tone pad** — same prompt, replacing the pad sentence with:

> Around the mat, a thick padded safety ring in alternating royal blue and sunny yellow vinyl panels, eight panels in total, with stitched seams.

**Judge for:** instantly a real trampoline to a ten-year-old; black mat clearly visible from the 30° view; four tube legs visible; squat proportion (it must fit a 1.4-stud pad height); no glow; no net; nothing thinner than a finger. **Reject:** a disc on a pedestal, a drum, a UFO, glowing rings, visible coil springs as thin wire.

### Brief 3 — Bouncy spotted toadstool, mesh ref (2 images, 1:1, white)

**Verdict on `mushroom-mesh-ref.jpg`: approve the style, redo for production.** Three faults for mesh generation: the glowing ring around the stem will bake into geometry; the front-on view hides the landing surface; the cap is a tall dome and a pale coral, where the hitbox needs a wide flat landing top and the game needs a richer red.

**3A. Bounce mushroom**

> A stylized bouncy toadstool mushroom, chunky and toy-like. A very wide, low, cushion-like cap in rich warm tomato red, about three times as wide as the stem and only about one third as tall as it is wide, with a gently flattened top. Eight large raised cream-white round spots, including one on the very top. Soft cream gills visible under the cap rim. A short, stout cream stem that bulges slightly at the base. Matte, soft and slightly squishy looking.

**3B. Decor cluster**

> A cluster of three stylized toadstool mushrooms of different sizes growing from one small mossy mound, chunky and toy-like. Rich warm tomato red caps with large raised cream-white round spots, cream gills, short stout cream stems. The largest is twice the height of the smallest. Matte and soft looking.

**Judge for:** cap top visible and wide enough to land on; no halo, ring or sparkle; red is saturated, not coral; spots are raised blobs, not painted dots. **Reject:** tall narrow fairy-tale caps, glossy plastic shine, faces.

### Brief 4 — Trees and cliff/arch modular props (4 images, 1:1, white)

Sheets are for judging the family. Crop each approved cell to its own image before `store_image`.

**4A. Foliage sheet ×2**

> A prop sheet of four separate stylized low-poly game trees and plants, arranged in a two by two grid with wide white space between them, none overlapping. Top left: a lush round-canopy tree with a short thick warm brown trunk and a canopy of three or four big merged rounded leaf clumps in bright natural green, with a lighter green on the sunlit side. Top right: a tall slim cypress tree, a single smooth tapering dark green column on a short trunk. Bottom left: a small blossom tree with a curved trunk and rounded clumps of soft pink blossom. Bottom right: a low rounded hedge bush with a few small white and yellow flowers. Canopies are solid chunky faceted shapes with no individual leaves.

**4B. Rock and stone sheet ×2**

> A prop sheet of four separate stylized game environment pieces, arranged in a two by two grid with wide white space between them, none overlapping. Top left: a rounded cliff wall chunk with a flat top and flat back, made of three soft horizontal layers of warm tan and pale cream rock, with thick green grass hanging over its top edge. Top right: a cluster of three smooth rounded boulders of different sizes in warm grey-tan stone with a tuft of grass. Bottom left: a cozy stone archway to walk through, built of large rounded sandstone blocks with a keystone at the top and a little moss. Bottom right: a short arched stone footbridge with low stone side walls. Chunky, softly bevelled blocks, no small cracks.

**Judge for:** all eight pieces look like one family; canopies are closed solid forms; cliff has a flat top and back so it can sit against a deck; rock is warm tan, not grey and not lavender; arch opening is wide and tall enough to run through. **Reject:** leaf cards, spindly branches, realistic bark noise, floating pebbles.

### Brief 5 — Village windmill landmark, mesh ref (3 images, 1:1, white)

**5A. Stucco mill**

> A stylized cozy village tower windmill, chunky and toy-like. A round, slightly tapering tower of cream stucco on a base of large rounded fieldstones. A small arched wooden door at the bottom and two small windows with teal wooden shutters. A conical cap roof of terracotta-red wooden shingles. Four large sails on a thick wooden hub and axle near the top: each sail is a sturdy wooden lattice frame covered with cream canvas cloth. The tower has no balcony. The sails face the viewer at a three-quarter angle.

**5B. Brick mill** — same prompt with these swaps:

> …tower of warm orange-red brick with sandstone corner blocks… a conical cap roof of dark timber shingles… each sail covered with red and cream striped canvas cloth.

**5C. Rotor only (fallback for a separate sail mesh)**

> The rotor of a stylized village windmill on its own, seen straight from the front. Four large sails in a cross on a thick round wooden hub: each sail is a sturdy wooden lattice frame covered with cream canvas cloth. Chunky and toy-like. No tower, no building.

**Judge for:** reads as a windmill at thumbnail size; sails are thick enough to survive meshing; no balcony (the gallery is kit-built for collision); no neon; clear hub so the pivot is obvious. Use `segmentation: "explicit"`, `partNames: "tower, roof cap, sails"`. If the sails do not separate cleanly, mesh 5C on its own.

### Brief 6 — Starlight Courtyard (Flow Lab) hero concept (3 images, 16:9)

Highest risk, so three candidates: two overviews and one player-eye.

**6A. Overview ×2**

> High three-quarter aerial view of Starlight Courtyard, a compact hilltop festival courtyard at blue hour, built on ONE single floating island with rounded rock cliffs. The plan is roughly square. Four corner buildings of different heights stand around a sunken stone-paved central courtyard and are joined to each other by garden terraces, so everything is connected. The buildings have smooth lilac-grey plaster walls over a darker stone base, small softly glowing warm windows, and flat walkable rooftops paved in pale sandstone with a low rounded stone coping. In the middle of the courtyard stands a long low stone gatehouse with two big open archways through it and a flat roof terrace, and from its roof rises a slim lantern clock tower with a deep teal tiled cap. Several tall clean warm-cream plaster wall panels framed in dark timber, each with one small painted amber chevron band, stand out as the lightest walls in the scene. A glazed aqua ceramic-tile water slide runs down from the tallest corner rooftop. Low round backyard trampolines with black mats and royal blue safety pads sit at the foot of walls. Big red toadstool mushrooms with cream spots grow in the gardens. A timber pergola with yellow monkey-bar rungs spans between two rooftops. One wall of the tower is covered in green ivy. A shallow reflecting pool in the courtyard glows soft turquoise. Warm paper lanterns hang in the archways, strings of warm bulb lights run between the buildings, and dark green trees and cypresses stand in planters and along the cliff edge with fireflies around them. A few golden bananas float above the rooftops. The sky is deep indigo above and magenta-peach at the horizon with the first stars, soft pink clouds below, and two small distant islands with lit windows. Lighting: warm orange pools from lanterns and windows against cool blue-violet shade. Glow comes only from lanterns, bulbs, windows, the pool and the bananas.

**6B. Player-eye ×1**

> Eye-level view standing in the sunken stone courtyard of Starlight Courtyard at blue hour, looking at a low stone gatehouse with two big open archways and a slim lantern clock tower rising from its roof. Camera at the eye height of a small character, wide lens. On the left, a tall warm-cream plaster wall panel in a dark timber frame with one small painted amber chevron band, lit by a hanging lantern. At its foot, a low round backyard trampoline with a black mat and a royal blue safety pad. On the right, a garden terrace with a big red cream-spotted toadstool, a dark green tree with fireflies and a stone stair. Smooth lilac-grey plaster buildings with softly glowing warm windows and flat rooftops with stone coping rise around the courtyard. Warm paper lanterns in the archways, strings of warm bulb lights overhead, a shallow turquoise glowing reflecting pool in the paving. Deep indigo sky with a magenta-peach horizon and the first stars. Warm lantern light against cool blue-violet shade.

**Judge for:** still unmistakably the dusk-glow map (if it looks like the Hub at night, reject); warm-against-cool lighting; cream kick walls are the brightest verticals; zero edge lines and zero floor glow; a square plan that does not read as boxes; trampolines read as trampolines at dusk; nothing that could be called magma.

### 3.2 Candidate count

| Brief | Images |
|---|---|
| 1 Hub (2 overview + 2 vista) | 4 |
| 2 Trampoline | 2 |
| 3 Mushroom | 2 |
| 4 Foliage + rock sheets | 4 |
| 5 Windmill (2 + rotor) | 3 |
| 6 Starlight Courtyard (2 + 1) | 3 |
| **Total** | **18** |

One redo round per brief is expected. If a brief fails twice, change the prompt, not the dice.

---

## 4. Open risks

- **Hub was judged from code.** A Studio screenshot may show extra faults or assets I could not see.
- **Banana colour cause is unverified.** Three candidate causes are listed in §1.3.
- **Terrain assumptions to verify in Studio:** base-material overrides on terrain, Swimming state near fake water, kick logic against terrain.
- **Route safety:** any dead-zone building or tree collider added in Flow Lab must be checked against the routes by whoever owns the physics.
- **Not designed here:** exact Windmill Terraces route timings, `RoundService` wiring, the `Course_1` data migration, a custom painted skybox, rideable sails.
