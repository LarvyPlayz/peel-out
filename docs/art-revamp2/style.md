# PEEL OUT — Art Revamp 2: Style Rules ("Lanternroot")

Status: **LOCKED v2** (2026-12-10, after key-art review; canon images: `refs/key/K1`, `K2`, `K4`, `K5`). Owner of this file: the Oracle. Every image, mesh and scene is gated against it.

## 1. Pitch

**Peelhaven at lantern hour.** A sky village woven into the roots and canopy of one colossal, ancient banana tree, at the moment golden hour turns to lantern hour: a low peach sun behind the tree, luminous aqua *skywater* running through carved stone channels and spilling off the island edge into a sea of cloud, soft cream lantern-pods lighting up along every route.

Locked from the key art:
- **The Great Peel.** The Heartroot's crown is not leaves: it is one colossal cream banana peel, four to six petals splayed open with curled tips, the sun caught in its centre. Cream, never yellow (`#FFEFCF` / `#F6CFA4` / `#C9A2C0`). Green bunches and lantern-pods hang under it.
- **Root cathedral.** The trunk is a braid of four or five massive roots that stand on the plaza as arches and merge overhead; you run through the tree, and the Grand Gate is seen through it.
- **Skywater terraces.** In front of the tree the plaza breaks into big stepping slabs with skywater flowing between them in short cascades.
- **Pink-lavender lantern hour.** Sky runs indigo zenith to pink-lavender to peach at the sun; rock and shadowed stone go mauve.

Original IP. No look, character, logo or layout borrowed from any existing game.

## 2. What makes it ours (the five signatures)

1. **The Peel Curl.** Every silhouette ends in an upturned crescent curl: roof tips, arch horns, rail ends, bracket ends, leaf tips, cloud wisps, root tips. If a shape ends, it curls.
2. **Skywater.** The one cool light. Glowing aqua water in inlaid channels that trace the run lines, pools at the tree, and falls off the edge. Portals are a standing sheet of it.
3. **Lantern-pods.** Glowing cream-peach seed pods (never yellow) hanging from the tree, posts and eaves. They make the warm light pools.
4. **Warm top, lavender foot.** Every object is painted in three tones of its family: sun-kissed top, mid, and a shade that drifts toward lavender-indigo at its base. This is baked as a vertical vertex-colour gradient (plus soft AO), so nothing is a single flat colour and nothing needs a texture.
5. **Chunky and soft.** Thick proportions, every hard edge bevelled, a 2–4° lean or taper on anything off-route. Nothing thin, nothing razor-sharp, nothing perfectly square — **except kick walls**.

## 3. Shape language

- Posts ≥ 1 stud, rails ≥ 0.6, roof edge ≥ 1.2 thick, door 6×9, window 5×6. Character is 5 studs tall; props read at 30 studs.
- Bevel ≥ 0.25 stud on stone/timber edges; big forms get 0.5–1.
- Roofs: thick coral scallop shells, ridge bowed like a hammock, both eave tips curl up into a crescent.
- Stone: big irregular ashlar blocks with chamfered joints, never brick-sized noise. 5–9 blocks read across a wall, not 50.
- Foliage: broad faceted lobes and giant peel-shaped leaves; clumps of 3–5 big shapes, never spheres, never noise.
- Rock: tapered strata stacks with 3–4 bands, overhanging grass lip, hanging root curls.
- Clouds: flat-bottomed, 3–5 broad sculpted lobes, one curled wisp.
- **Gameplay readables stay dead simple:** kick wall = the only dead-flat cream rectangle with one amber band. Walkable tops are flat. Collision is boxes/cylinders/wedges; all of the above is non-colliding dress.

## 4. Palette (sRGB hex; lit / mid / shade)

| Family | Lit | Mid | Shade (foot) |
|---|---|---|---|
| Stucco / plaza stone | `#F9E4CC` | `#EBC4B0` | `#B893B4` |
| Honey ashlar | `#E0BC8C` | `#C99A72` | `#9A7474` |
| Roof coral | `#F58A6E` | `#E0605A` | `#9A4468` |
| Timber | `#A8683F` | `#864F36` | `#5B3640` |
| Heartroot bark | `#D08E6A` | `#A9685E` | `#74486A` |
| Foliage (leaf) | `#C2DE5C` | `#6DB85C` | `#2F7F66` |
| Foliage deep (canopy underside) | `#4E9C5E` | `#2F7A62` | `#27566A` |
| Rock | `#C99AA0` | `#A47AA6` | `#74588E` |
| Great Peel | `#FFEFCF` | `#F6CFA4` | `#C9A2C0` |
| Grass lip / moss | `#B9D65A` | `#7DB85A` | `#3F8A66` |
| Canvas / sail | `#FFF4E0` | `#F1DCC0` | `#BDA9BE` |
| Teal paint (shutters, doors) | `#3FA59C` | `#2E8F8A` | `#25636E` |
| Cloud | `#FFF1EA` | `#F7BFC8` (blush) | `#B49CE0` |

Glow (Neon or emissive, used sparingly):
- Skywater `#7FF0E0`, deep water `#2FB7C4`, foam `#F2FFFA`
- Lantern-pod `#FFE2B8`, its light `#FFC79A`
- Blossom accent `#FF8FB8` (flowers only, small)

Sky: zenith `#3F4FC0` → mid `#B98FE0` → low `#F6A9C4` → horizon `#FFC9A8` → sun `#FFF0CE`. Cloud sea below is pink-lavender. Shadow ambient `#7668B8`.

Frozen gameplay accents (unchanged from Revamp 1): **gold `#FFC83D` = collectible, and nothing else in the world is gold or saturated yellow**; cyan `#5BE7FF` = grapple / interact; kick cream `#FFF1DC` + amber band `#FFB870`; danger `#FF4D2E`; bounce = trampoline blue `#2B6BE6`.

Bunting, flags and awnings use only coral, teal and canvas.

## 5. Materials (v3, after the material spike — docs/art-revamp2/materials-tech.md)

- **One shared material set**, canon = `refs/kit/S13_material_sheet.png`, joins = `S14`, pixel source = `S16` / `refs/tex/`. Built as Roblox **MaterialVariants** from `assets/export/tex/<Name>_Detail/Normal/Rough` (near-white detail maps): Stucco, Ashlar, Flagstone, RoofTile, Planks, Bark, Peel, Leaf, Rock, Grass, CanvasCoral, CanvasTeal, TealWood, Bronze, Moss.
- Measured facts: a MaterialVariant on a MeshPart projects in object space by studs (no UVs needed, same texel density on Parts and MeshParts: **8 studs per repeat everywhere**), and baked vertex colours and `Color` multiply on top. SurfaceAppearance drops vertex colours, so it is **not used**.
- **Colour still comes from vertex colours** (three-tone warm top → lavender foot + AO). Texture adds the hand-painted surface; vertex colour adds the hue and gradient.
- One MaterialVariant per MeshPart, so every asset is exported **split by material**: objects named `<Asset>__<Material>` (plus `__Glow`, `__Water`). Instancing is unaffected.
- Where two materials meet there is a modelled trim piece (S14) or a meld-kit piece (S15): never a bare butt joint, never a texture seam in the open.
- Neon only: skywater, lantern-pod glass, portal sheet, spawn rings. ≤ 5% of the frame. Glass over a Neon bed for pools.
- No stock Roblox materials in Lobby2. Gameplay parts (kick blocks, floors, roofs) use the same MaterialVariants so collision parts never look like a different game.

## 6. Budgets (measured in the spike; phone-safe, not a guess)

- Hard cap: **20,000 tris per MeshPart** (the importer silently truncates above it). Hero tree ≤ 60k total in parts of ≤ 18k; building / gate ≤ 6k; prop ≤ 2k (≤ 1.2k if placed more than 10 times); foliage ≤ 2k; cloud ≤ 1.2k; far isle ≤ 1k.
- Scene: ≤ 600k visible tris, ≤ 250 draw calls, ≤ 120 unique meshes, ≤ 18 shared material sets (17 in use; 1024², with Bronze, Moss and the canvases at 512²; ≈ 38 MB estimated in the Roblox check, not yet measured directly), ≤ 24 PointLights (no shadows), ≤ 30 ParticleEmitters, ≤ 40 Beams.
- Every visual MeshPart: CollisionFidelity Box, CanCollide/CanQuery/CanTouch off, RenderFidelity Automatic, DoubleSided off, CastShadow off for small or far pieces.
- Shadows and bloom only render at graphics level 6+; atmosphere and point lights render at every level. The lobby must still read at level 3: silhouettes, vertex gradients and Neon carry it.
- Not yet measured on a real phone (Studio caps at 60 fps); re-measure in the first full Studio build.

## 7. Lighting — preset `LANTERN`

- Low sun (elevation 12–16°) placed **behind the Heartroot as seen from the spawn terrace**, so the tree is rim-lit and shadows rake toward the player.
- Warm key `#FFC78F`, lavender-indigo ambient `#6C6FB5`; shadows are never grey or black.
- Atmosphere: peach horizon haze, blue-lavender decay, visible glare around the sun; far islands fade to pale blue-lavender silhouettes.
- Bloom on Neon so skywater and pods glow softly; sun rays through the canopy.
- Light pools: one warm PointLight per pod cluster, one aqua per pool/fall. They must be visible on the ground at this hour.

## 8. VFX vocabulary

- Skywater falls: stacked translucent sheets + mist at lip and foot.
- Drifting seed-motes (warm, slow, everywhere near the tree); leaf flutter from the canopy.
- Portal sheet: slow swirl, rim sparkles, aqua light.
- Pod glow breathe (existing `GlowBreathe`), lantern sway (existing `Sway`), bunting / windsock motion.
- Collectible sparkle stays gold and stays the only gold sparkle.

## 8b. The "belongs" test (owner, 2026-12-10) — asked before the acceptance test

This is a fast, playful parkour and tag game in a magical cosy world. Every visual must make sense for THIS game. A thing belongs if it is one of:
1. **Something a parkour world really has**: rooftops, ledges, kick walls, rails, ropes, trampolines, rings, bars, slides, bridges, routes that invite running.
2. **Something that tells the runner where to go or what is happening**: lights along routes, wind markers, banners along a rooftop line, landmarks.
3. **Something that supports the story**: a sky village living on one banana tree, bananas as its currency, skywater, lantern hour.
If none of the three can be said in one line, it is cut — however nice it looks.

**No fake affordances.** Anything that LOOKS like a route (balcony, awning, ledge, low wall, rope, crate stack) must work as one (collision, safe landing) or be visibly out of reach. Players will try to run on everything.

## 9. Acceptance test for any asset

1. Does it end in a curl, lean, or taper somewhere? 2. Three tones, warm top to lavender foot? 3. Chunky and bevelled, readable at 30 studs? 4. Only palette colours; no gold unless collectible? 5. Within budget? 6. Would it look made by the same hand as the Heartroot? Any "no" → rework.
