# Material pass: converting an L2 asset script to material system v3

Tooling: `src/art/blender/l2_mat.py` (pilot: GrandGate, Balustrade, Bollard, LanternPost, PlazaSector_A, House_B). Rules: style.md §5–6, materials-tech.md. Do not edit `common.py`.

## Steps
1. Build and paint as before (`paint_families` / `paint_all`, `tint`). Keep sizes, pivots, footprints and names.
2. Give every surface its own material_index (family index). Two materials need two indices even with one ramp.
3. After painting, finish the vertex colours: `M.wear(ob, <family lit hex>, faces=…)` (convex chamfers +18% value toward lit), `M.cavity(ob, faces=…)` (concave joints darker and mauver; not on plain walls), `M.foot_stain(ob, height=3)` for the mauve foot, `M.soften(ob, faces=…)` for round horns/curls and pillowed blocks (smooth shading over a 0.5 chamfer, no extra tris).
   Pin gradients so big surfaces sit mid→lit (walls `(-14, top+6)`): a 0..top ramp leaves the lower half mauve.
4. Tag: `M.assign_map(ob, {STONE: "StoneFace", WOOD: "Planks", …})` (or `M.assign(ob, None, "Cloud")` for a one-material asset). Every index present must be mapped (it asserts). Keep the glow object named `<Asset>_Glow` (`_Water`); `run` makes it `__Glow` (`__Water`).
5. Replace `C.run(...)` with `M.run(...)`, same arguments (+ optional `close=(view, box)` for long assets). It splits into `<Asset>__<Material>` parts (asserts ≤ 20k tris each), applies colour calibration (`vc_gain` from materials.json), exports ONE GLB, writes `parts` in the manifest, renders the 1024 sheet with the textured preview, a lantern-hour beauty and a `.blend` for the lineup.

## No untagged parts (pass 8)
Every L2 asset goes through `M.run`; `common.run` and the old `plain_run` (untextured SmoothPlastic, unsplit) are gone from the L2 families. The build **fails** if any exported part is not `<Asset>__<Material>` with a material from `materials.json`, or `__Glow` / `__Water`. Those two are the only parts without a MaterialVariant (Neon; import recipe in `pipeline.md` §4: Glow `#FFC48E`, Water `#7FF0E0` + the Skywater_Flow `Texture`). Clouds are `__Cloud`, far isles Rock / Grass / Leaf / Petal / Cloud / Water.

## Where texture joints land (pass 8 anchor change)
`box_uv` now anchors each **part** at its own bounding box, as Roblox does (materials-roblox-check.md (b)): the image top-left sits at the face's top-left seen from outside (side faces, U right, V down) and at (min x, max y) on top faces. A self-check runs when `l2_mat` is imported. What it means:
- The preview now shows the joints where the game shows them. Course joints count down from the part's **top** edge, not up from the asset's z = 0; boards and scallops start at the part's left edge.
- Every split part starts its own pattern. Two parts of one asset, or two instances side by side, only continue each other's joints when their bounding-box edges sit on a multiple of the repeat (Ashlar 12, Planks 8, RoofTile 8, Flagstone 16). To make a wall run or plaza ring tile, size and place the pieces on that grid.
- Joint-free materials (StoneFace, Stucco, Peel, Petal, Cloud) only shift their mottling and cracks; nothing to fix.
- `anchor_check.png` (shots/blender/pass8) shows a two-part Ashlar wall and PlazaSector_A before and after.

## Colour calibration (C1, automatic)
Detail maps have mean 0.95 (Petal 0.975, Cloud 0.96: they are painted with R = FF, which `vc_gain` cannot lift past 1.0) and a neutral average hue. `materials.json` `vc_gain` (≈1.055) lifts the vertex colours so a surface painted with a style.md hex renders at that hex on average (proof: `pilot_calibration.png`, ±3% per channel). Re-run the proof after any texture change: `CAL_TAG=after <blender> … -P src/art/blender/l2_mat_calibrate.py` then `python src/art/blender/l2_mat_calibrate_sheet.py`. Never hand-brighten one asset to fix a material.
6. Compare and iterate: `python src/art/blender/l2_mat_compare.py <Asset>` (add a crop to `CROPS` first). Three rounds: write the three biggest differences, fix, re-render.

## Which material
| Surface | Material | Vertex ramp |
|---|---|---|
| Blocks you MODELLED (voussoirs, quoins, base course, coping, slabs, steps, plinths, horns, finials) | **StoneFace** (12) | honey / stucco / cream family |
| Flat wall you did NOT cut into blocks | **Ashlar** (12) texture joints | honey |
| Plaster walls | Stucco (16) | stucco |
| Flat paving with no modelled slabs | Flagstone (16): stones only ~3.5 studs, so prefer modelled slabs | stucco |
| Horizontal timber (arms, beams, brackets, balconies, doors) | Planks (8) | timber |
| **Vertical** posts | **Bark** (10): Planks boards always run horizontal in object space and stack on a post | timber |
| Shutters | TealWood (8, ships _Color) | `M.NEUTRAL` |
| Awnings, canvas | CanvasCoral / CanvasTeal (8, ship _Color) | `M.NEUTRAL` |
| Lantern caps, bands, chains, hinges, rivets | Bronze (4) | `M.BRONZE` |
| Roofs under ~14 studs wide: MODEL 2–3 rows of 3–4 big scallops (`shell(..., rows=n)`, lower lip = `LIP`) | StoneFace (joint-free; no extra variant) | roof coral, `LIP` lighter |
| Large plain roof areas only | RoofTile (8): its 2-stud scallops fight modelled tiles | roof coral |
| Cream curls, crest horns, blossom **centres** | Peel (16) | peel / cream |
| Blossom and flower **petals** (five rounded petals; houses: `U.blossom`, nature: `U.blossom` / `hero_blossom`) | **Petal** (3): satin, fine veins along V | pink `#FFB3CF / #FF8FB8 / #D86A9A` |
| Peel inner faces (keel ribbons, Great Peel) | PeelInner (12) | `#F3B9B0` / `#E98BA0` / `#B9608A` |
| Clouds (Cloud_A/B/C, CloudWisp, CloudFloor, far-isle puffs) | **Cloud** (40): near-white soft brush sweeps | cloud blush / lavender (`paint_cloud`) |
| Joints, moss strips | Moss (6) | moss |
| Pod glass, panes | `_Glow` object (Neon) | `M.POD_GLASS` |
| Skywater (pools, channels, falls) | `_Water` object (Neon + Skywater_Flow `Texture`; the preview overlays it at 12 studs) | `#BFFAF0 / #7FF0E0 / #2FB7C4` |

Never put a texture with joints (Ashlar, Flagstone, Planks on stacked blocks) on modelled blocks: joints double up.

## Budgets (style.md §6)
Gate / building ≤ 6k, floor sector ≤ 3k, prop ≤ 2k (≤ 1.2k if placed > 10 times), part ≤ 20k. `L2DEV=1` reports instead of failing while you iterate; the final run must pass without it.

## Commands
```
"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b --factory-startup --python-exit-code 1 -P src/art/blender/<script>.py
python src/art/blender/l2_mat_compare.py L2_<Asset>                  # compare sheet -> assets/preview/lobby2 + pass3
<blender> -b --factory-startup --python-exit-code 1 -P src/art/blender/l2_mat_lineup.py     # pilot_lineup.png
python src/art/tex/make_textures.py && <blender> … -P src/art/tex/render_blocks.py         # textures, blocks sheet
```
Many scripts take `L2_ONLY=<name>` to build one asset.

## Pass 9: one blossom for the whole game
- Every blossom outside the Heartroot comes from `src/art/blender/l2_blossom.py` (`B.blossom`): five thick spoon petals,
  cupped, overlapping at the base, plump cream bulb. `B.SMALL` 1.4 across (clusters, boxes, vines: 60 tris, 30 front-only
  with `back=False` for wall-mounted ones), `B.LARGE` 2.4 (loose blossom, tree accents: 116, + 24 with `leaves=`).
  Families wrap it (`l2_nature_util.blossom`, `l2_house_util.blossom`) with their own material indices.
- `B.paint(ob, petal, centre)` runs after the family paint (nature `tag()`, house `finish_v3`): warm-pink ramp
  `#FFB3C9 / #FF8FB8 / #E86A9E` by facing, blue x0.9 against the lavender shadow ambient, cream bulb
  `#FFE9C8 -> #F6CFA4`; no AO, no lavender. Rendered petal colour is measured by `l2_mat_closeups.py`
  (`shots/blender/pass9/blossom_petal_colour.json`).
- House_B pays for the 30-tri blossoms with 2 blossoms per window box, porch tip curls at 8 sides and the hut crest at 9.

## Pass 8 notes
- Climbing vines on the houses and tower use the nature vine language (`l2_house_util.vine`: Bark stem rolling into a curl, strings of two `leaflet`s, Petal blossoms) at the old triangle count. House blossoms are 18 tris (five petals + a cream Peel centre, front only).
- A cream centre painted as vertex colour on a petal fan washes the whole petal (the colour interpolates across every triangle): model the centre as its own face.
- The preview drives `__Water` at emission 0.6 (at 1.0 the bloom turned every skywater sheet white; Roblox Neon `#7FF0E0` stays aqua).
- Lineups hang `L2_HangingPod` on every lantern hook (`M.hook_pods`), so they show the game's lamps (pass 6 moved them to hooks).

## Mistakes I hit
- `U.box` ate `rng=`, so chipped corners crashed: pass `rng` through (fixed in `l2_stone_util`).
- A wider corner cap broke `check_terrace` (it overhung the walkable footprint): caps stay outside the collision box.
- Glow parts lit by the sun wash to white: `__Glow` previews as emission only; paint glass with `M.POD_GLASS`, not `#FFE2B8` flat.
- Detail-map materials under their own hue ramp double the hue; `_Color` materials need `M.NEUTRAL`.
- Changing RNG draw order in a shared util changes every other asset that uses it: add new draws after the old ones.
- Bevel `seg=2` everywhere blows the budget; spend segments on the big blocks, `soften` the organic parts.
- Long assets (balustrade, plaza) are tiny in the sheet: use `close=` for a readable crop.
- `M.cavity` on a plain wall turns the whole wall mauve (windows and quoins are within reach everywhere): joints only.
- After calibration the Detail maps no longer add a warm cast, so ramps that relied on it read cool: re-check against the target.
