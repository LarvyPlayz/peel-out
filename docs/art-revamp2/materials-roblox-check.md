# Art Revamp 2: Does Roblox show what the Blender material preview shows?

Run 2026-12-10 in Studio Edit (plus one Play session for SceneAnalysis), in a temporary `workspace._MatCheck` at (6000, 700, 6000). Lobby2, Kit and `src/` were not touched. The lighting was restored from a snapshot, the quality setting went back to Automatic, `_MatCheck` was deleted, and nothing was saved. Captures are in `shots/matcheck/`.

**Verdict: mostly.**
- Texture scale, upright orientation, object-space rotation, normal maps, the texture × vertex-colour maths and edge wear all match.
- Two things differ, and both have a concrete fix:
  1. **Projection anchor (texture phase).** Roblox starts the texture at each part's bounding-box corner. The preview starts it at the asset origin.
  2. **Overall colour.** Roblox at LANTERN is paler and more lavender. The cause is the lighting, not the materials.
- Neon glass blows out to white unless the part is tinted.

## Side by side (Blender preview | Roblox quality 21 | Roblox quality 5)

![lineup](shots/matcheck/roblox_vs_blender_lineup.png)
![gate](shots/matcheck/roblox_vs_blender_gate.png)
![house](shots/matcheck/roblox_vs_blender_house.png)

How the captures were set up:
- The Roblox lineup copies the `l2_mat_lineup.py` LAYOUT: Blender (x, y, yaw) → Roblox (x, 0, −y).
- The camera uses the Blender view direction: azimuth 22° and elevation 24° for the lineup, 30° and 12° for the close-ups. FOV is 12 to approximate the orthographic Blender camera.
- The whole scene was turned 233.5° about Y so that the LANTERN sun hits it from the same side as the Blender key light (az −38°, el 14°). All LANTERN values are exact.
- The ground is SmoothPlastic `#E8D2CC`, with the 5-stud block figure `#9A9AA2`.
- Quality 5 has no shadows and no bloom. It is the "≈ level 3" phone case.

Caveat: the narrow-FOV camera sits about 420 studs away, so LANTERN's atmosphere adds some haze. At 75 studs the gate is a little more saturated but still beige (`gate_near75_hi.jpg`), so haze is not the main cause.

## Answers

### (a) Texture scale and orientation: matches
- **Scale:** courses, planks, scallops and cracks are the same size as in the preview. Studs per repeat behaves the same on Parts and MeshParts (the spike already showed this).
- **Side faces:** the texture is upright and not mirrored. Board and course lines run horizontally, as in the preview.
- **Top faces:** they match the preview only because imported MeshParts carry the 180° importer yaw.
  - A plain Part at yaw 0 shows its top texture rotated 180° compared with a yaw-180 part.
  - Boards and courses still run along X in both cases.
- **Sloped faces:** a 30° RoofTile slab picks the top projection and stretches by 1/cos 30°. Blender's dominant-axis `box_uv` does the same.
- **Rotated clones:** House_B clones turned 30° about Y and 30° about X carry their textures with them. Nothing swims in world space (`rotation_yaw30.jpg`, `rotation_rollX30.jpg`).

### (b) Projection origin: differs. This is the one real mismatch in the tooling.

Roblox anchors each part's texture to that part's own bounding box. It does not use the asset origin. This was measured with Ashlar walls whose sizes differ by half a course or half a brick, compared edge by edge with a joint-position script:

| Face | Where Roblox puts texture pixel (0, 0) (image top-left) | Evidence |
|---|---|---|
| Side faces (±X, ±Z) | The face's **top-left corner, seen from outside**. U runs right, V runs down. | `anchor_test.jpg` (U), `anchor_vertical.jpg` (V: walls sharing the top edge match, walls sharing the bottom edge don't), `anchor_side_plusX.jpg` |
| Top face, part at yaw 0 | Local (max X, max Z). The image is upright when seen from above with +Z at the top of the screen. | `anchor_top_yaw0.jpg` |
| Top face, yaw 180 (every imported MeshPart) | World (min X, min Z), which is Blender (min x, max y). Same orientation as Blender's `box_uv`. | `anchor_top_yaw180.jpg` |
| MeshPart against Part | Identical. An EditableMesh box and a Part of the same size share the same phase. | `anchor_meshpart_vs_part.jpg` |

Blender's `box_uv` puts UV (0, 0) at the asset origin, with the image *bottom* at z = 0. Each split part keeps the asset origin. So each Roblox part's pattern is shifted by (bbox edge − origin) mod repeat compared with the preview.

What that shift means in practice:
- **Joint-free materials (StoneFace, Stucco, Peel):** invisible.
- **Materials with joints (Planks 8, Ashlar 12, RoofTile 8, Flagstone 16, TealWood 8):** where texture joints and butt joints fall relative to modelled edges differs between the preview and the game.
- **Within one asset:** nothing misaligns, because each material is a single part.
- **Across instances:** joints line up between two neighbouring instances (wall runs, plaza sectors, bridge spans) only if their bounding-box edges line up modulo the repeat.

### (c) Colour: the materials match; the lighting does not

**Material maths in Roblox: already calibrated.** This is the Roblox twin of `l2_mat_calibrate.py` (`calib_ambient.jpg`):
- Setup: per material, one panel one repeat wide, `Color` = family mid hex × `vc_gain` (what `calibrate()` bakes into the vertex colours). Lit by ambient only. The control is a flat MaterialVariant with the same BaseMaterial and the plain hex.
- Display values were converted back to hex space through a tone curve fitted on the controls: rendered = 0.685·hex^1.53.

| Material | Roblox albedo / control (R G B) | Blender C1 "after" |
|---|---|---|
| Stucco | 0.99 0.99 0.98 | 1.00 1.01 1.01 |
| Ashlar | 0.99 0.99 0.99 | 1.00 1.02 1.03 |
| Flagstone | 1.00 0.99 0.99 | 1.00 1.01 1.01 |
| StoneFace | 1.00 0.99 0.99 | 1.00 1.01 1.02 |
| RoofTile | 0.99 1.00 1.01 | 1.00 1.07 1.08 |
| Planks | 0.98 0.99 0.99 | 1.03 1.09 1.17 |
| Bark | 0.99 1.00 0.97 | 1.01 1.04 1.05 |
| Peel / PeelInner | 0.99 1.00 0.99 | 0.98 1.01 1.02 |
| Leaf | 0.98 0.99 0.98 | 1.06 1.01 1.08 |
| Rock | 0.99 0.99 0.99 | 1.01 1.02 1.01 |
| Grass | 1.00 0.99 0.98 | 1.03 1.01 1.05 |
| Moss | 1.00 0.99 0.99 | 1.02 1.01 1.03 |
| Bronze | 1.04 1.07 1.04 | 1.01 1.02 1.05 |
| CanvasCoral (_Color) | 0.99 0.64 0.53 | 0.98 0.63 0.52 |
| CanvasTeal (_Color) | 0.65 0.74 0.65 | 0.61 0.72 0.64 |
| TealWood (_Color) | 0.23 0.62 0.55 | 0.26 0.63 0.56 |

- Every Detail material lands within −1.9…+0.3% of its hex in Roblox.
- The `_Color` materials match Blender to about 0.03.
- **`vc_gain` is right for Roblox. Do not change it to chase the colour gap below.**
- The SmoothPlastic control rendered 1–2% brighter than the flat-variant control, so plain Parts read about 1.5% lighter than textured parts of the same hex. That is negligible.

**Scene colour under LANTERN against the Blender beauty preview** (mean RGB of the same flat regions, quality 21; `regions.json` logic in the report run):

| Region | Blender | Roblox | Roblox / Blender |
|---|---|---|---|
| Stucco wall, front, lit | 203 135 124 | 182 153 175 | 0.90 1.13 1.41 |
| Honey pier block, gate front | 194 126 107 | 199 158 149 | 1.02 1.25 1.39 |
| Honey pier top block, gate | 219 150 118 | 189 164 154 | 0.86 1.09 1.30 |
| Roof (coral) | 216 86 87 | 218 100 124 | 1.01 1.17 1.42 |
| Timber door (Planks) | 121 66 66 | 118 65 80 | 0.98 0.99 1.21 |
| Cream horn (Peel) | 219 184 173 | 225 214 210 | 1.03 1.17 1.21 |
| Ground `#E8D2CC` (plain) | 158 124 158 | 183 171 207 | 1.16 1.38 1.31 |
| Block figure `#9A9AA2` (plain) | 133 113 170 | 190 176 193 | 1.42 1.56 1.13 |

- Across the textured regions the mean ratio is about **R 0.96, G 1.13, B 1.32**.
- The same shift shows on the untextured reference Parts, so **it is lighting, not material**. Roblox LANTERN combines lavender OutdoorAmbient (124, 127, 200), EnvironmentDiffuseScale 1 and a brighter exposure. Honey drops to beige and coral turns pink. The preview's lantern-hour beauty is warmer and more saturated.
- Quality 5 shows the same shift.
- A `vc_gain` change cannot fix this without breaking the calibration above.
- Studs per repeat has no effect on colour.

### (d) Normal maps: they read, and green is the right way up
- Roblox documents OpenGL tangent space only, and the maps are OpenGL (+Y).
- The test used two Ashlar floor panels at 45° to the low LANTERN sun: one with the shipped normal map, one with a green-flipped copy (`_MatCheck_Ashlar_Normal_GFlip`, asset 113254562888695).
  - The shipped map gives consistent recessed joints and pillowed bricks.
  - The flipped copy flattens and contradicts itself.
- No conversion is needed (`normal_flip_test.jpg`).
- Under the raking LANTERN sun the relief is clearly visible: stronger than the spike suggested for front light.

### (e) Edge wear and cavity vertex colours: visible
- On the gate and house, the light chamfer rims and darker joints read at quality 21 and at quality 5 (`gate_hi.jpg`, `gate_lo.jpg`).
- They have a little less contrast than in the preview, because the lavender ambient lifts the darks.

### (f) Neon under bloom: too strong and white with `Color` white
- At quality 21, the windows and lantern glass blow out to white with a large halo. The preview shows warm cream-peach glass. At quality 5 there is no bloom and the glass reads cream.
- With `__Glow` `MeshPart.Color = #FFC48E` (POD_GLASS mid), the windows read warm amber, the mullions stay visible and the halo shrinks. This is close to the preview (`glow_white.jpg` against `glow_tint_FFC48E.jpg`).
- No `__Water` parts exist in the six pilots, so Water is untested.

### (g) Wrong only in Roblox
Nothing structural turned up:
- **Seams:** none visible where parts meet. Material changes sit on modelled trims.
- **Shading breaks:** the split normals came through.
- **Missing faces:** none on the house back or the vines with `DoubleSided = false`.
- **Z-fighting:** none in stills. The plaza Moss strip is 0.05 studs thick. Flicker can't be judged from still frames.

Two smaller points:
- Stucco's honey chips read as grey-brown blotches on the flat roof tops (`rotation_rollX30.jpg`). The preview shows the same chips but warmer. It is a known weak spot (tex README).
- The parapet and cornice cream reads near-white in Roblox. This is the same lighting shift as in (c).

## Measured numbers

**Import, all six pilots: no failures.**
- Open Cloud model upload → operation done: **7–21 s each.** Fired back to back at 21:10:20; revisions created 21:10:27–21:10:41.
- `insert_asset`: **about 2 s each** (12 s for all six).
- Normalize (yaw, scale, package link, MaterialVariant per `__<Material>`, Box collision, collision, query and touch off, Glow → Neon): **0.010 s for all six.**
- Sizes match `manifest.json` `size_studs` exactly.
- 53 Image uploads: all `Approved` on completion, 5–13 s each.

| Asset | Asset id | MeshParts | Size (studs) |
|---|---|---|---|
| L2_GrandGate | 98157199664576 | 3 | 30.00 × 33.19 × 8.93 |
| L2_Balustrade | 117128970243833 | 4 | 36.46 × 9.00 × 6.47 |
| L2_Bollard | 125940148949614 | 4 | 4.18 × 9.00 × 5.23 |
| L2_LanternPost | 135556464171777 | 5 | 7.31 × 13.51 × 2.50 |
| L2_PlazaSector_A | 95688724292167 | 2 | 75.46 × 0.63 × 69.96 |
| L2_House_B | 91070080122600 | 7 | 28.58 × 40.82 × 26.57 |

**Stale upload, not a failure:** another agent re-exported `L2_House_B.glb` at 21:24, after this upload. That export adds `L2_House_B__Bronze` and re-counts Peel and StoneFace, so the manifest now lists 8 objects. `ReplicatedStorage.Assets.L2_House_B` is the 21:04, 7-part version. `L2_GrandGate.glb` changed at 21:08, before the upload, so Roblox has the current gate.

**Triangles and draw calls** (SceneAnalysis, Play client, `SavedQualityLevel` 2, so there is no shadow pass; Opaque pass; deltas over an empty-view baseline of 2 draws and 1.7k tris):

| Scene | Opaque draws | Opaque tris |
|---|---|---|
| One of each of the 6 assets (25 MeshParts) | +14 | +16.4k |
| 21 of each (126 models, all in view) | +15 | +345.9k |

- **Instancing works:** 20 more copies of every asset add 1 draw.
- 25 MeshParts drew in 14 calls.

**Texture memory: not measurable in this session.**
- Client `GraphicsTexture` stayed at 155.8 MB before and after bringing all 17 variants on screen. Edit had already loaded every map into Studio's shared cache.
- Estimate from the spike's measured 0.67 MB per 3 × 512² set (about 2.7 MB per 1024² set, extrapolated):
  - all 17 variants (13 × 1024² + 4 × 512²): **about 38 MB**;
  - the 9 variants the pilots use: **about 20 MB**.
- Note: 17 variants exceed style.md §6's "≤ 15 shared sets".
- To measure it properly: open a fresh Studio, go straight to Play, and read `GraphicsTexture` before and after the variant row.

## CHANGE THESE (so the Blender preview matches Roblox)

1. **`src/art/blender/l2_mat.py` `box_uv`: anchor each object's projection at its own bounding box, the way Roblox does.** Only the phase changes; scale and orientation already match. Proposed replacement for the loop (not applied: Blender files are owned by the modelling agents):
   ```python
   xs = [v.co.x for v in me.vertices]; ys = [v.co.y for v in me.vertices]; zs = [v.co.z for v in me.vertices]
   x0, x1, y0, y1, z1 = min(xs), max(xs), min(ys), max(ys), max(zs)
   for p in me.polygons:
       n = p.normal
       a = max(range(3), key=lambda i: abs(n[i]))
       s = 1 if n[a] > 0 else -1
       for li in p.loop_indices:
           x, y, z = me.vertices[me.loops[li].vertex_index].co
           # Roblox: image top-left at the face's bbox top-left seen from outside (side faces);
           # top faces of imported (yaw-180) MeshParts: top-left at (min x, max y)
           u, v = {0: (s * y - (y0 if s > 0 else -y1), z - z1),
                   1: (-s * x - (-x1 if s > 0 else x0), z - z1),
                   2: (x - x0, s * y - (y1 if s > 0 else -y0))}[a]
           uv.data[li].uv = (u * k, v * k)
   ```
   - The bottom-face (s < 0, a = 2) anchor is untested; it is rarely seen.
   - Wall runs and plaza sectors only tile their joints across instances if their bounding-box edges sit on multiples of the repeat.
2. **`src/art/blender/l2_mat.py` `render_beauty` (and the lineup that calls it): the preview lighting is warmer and more saturated than LANTERN.**
   - On the same surfaces Roblox shows R ×0.96, G ×1.13, B ×1.32 compared with the preview.
   - Make the preview's ambient part stronger and more lavender: today it is world `#8C84D0` at strength 0.75 with fill `#A99BE6` at 1.1.
   - The exact numbers need one Blender fit against `shots/matcheck/lineup_hi.jpg`. They were not determined here.
   - The alternative is a design call for the art director: make LANTERN warmer instead, in WorldFX.client.luau, where OutdoorAmbient (124, 127, 200) and EnvironmentDiffuseScale 1 are the main contributors. Untested.
   - **Do not use `vc_gain` for this.**
3. **Import recipe (`pipeline.md` §4, next build): `__Glow` → `Color = #FFC48E`, not white.** Material stays Neon. With white, Neon at quality 6 and above blows out to white. *(This changes Roblox, not the preview.)*
4. `assets/export/tex/materials.json` `vc_gain`: **no change.** Optional: Bronze 1.053 → 1.02 (it renders about 3% brighter than in Blender because of the metal path).
5. Studs per repeat: **no change.** Normal maps: **no change** (OpenGL is correct). Texture orientation: **no change.**
6. Re-upload House_B before the build: `PATCH /assets/v1/assets/91070080122600` with the 21:24 GLB.

## What was created and what stays

- **Stays in the session (unsaved):**
  - 17 `MaterialVariant`s `L2_<Material>` under MaterialService, built by **`docs/art-revamp2/studio/materials.luau`** (re-runnable; skips existing variants unless `FORCE = true`).
  - `ReplicatedStorage.Assets.L2_*` (6 Models).
- **Ids recorded:**
  - 53 map ids in `assets/export/tex/asset_ids.json` (new file);
  - the 6 model ids added to `assets/export/asset_ids.json`.
- **Test-only:** `assets/export/matcheck/Ashlar_Normal_GFlip.png` and its Image asset.
- **Removed:** the temporary `_MC_*` variants.

## Not checked

- Texture memory in MB (shared cache; estimate only).
- Shadow-pass draws: Play ran at quality 2.
- A real phone.
- `__Water` (none in the pilots).
- Bottom-face anchor.
- Z-fighting flicker in motion.
- U direction on side faces checked against an asymmetric feature: inferred from the anchor tests and the upright courses only.
- The exact Blender lighting values for change 2.
