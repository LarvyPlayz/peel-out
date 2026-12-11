# Art Revamp 2: Material system and phone budget spike

Spike run 2026-12-10 in Studio Edit and Play (client), in a temporary `workspace._MatSpike` at (6000, 600, 6000). Lobby2 was not touched. Lighting was restored afterwards and nothing was saved. Captures are in `shots/matspike/`. Code: `src/art/tex/paint_ashlar.py` (procedural texture set) and `src/art/blender/_spike_matmeshes.py` (test meshes; it does not touch the manifest).

**Measured** means read back from Studio: EditableMesh counts, SceneAnalysisService, Stats, MicroProfiler (LibMP) or a screenshot. **Estimated** is labelled as such. Test machine: RTX 5060 and Ryzen 5 7500X3D. The phone proxy was the Studio Device Simulator "Samsung Galaxy A06" (viewport 705×338) plus `QualityLevel` 1 to 10.

Uploaded test assets (all `Approved` on upload, none left in the place):
- Images: `_SpikeAshlarColor` 85288874101676, `_SpikeAshlarNormal` 80796770609223, `_SpikeAshlarRough` 119590025499039.
- Models: `_SpikeWall` 102874543707747, `_SpikeUVProbe` 82564946997489, `_SpikeTri20k` 104727458141738, `_SpikeTri30k` 73631045601351, `_SpikeTri60k` 136008860481106.

## 1. Shared tiling materials (MaterialVariant) on MeshParts: measured

| Question | Answer | Evidence |
|---|---|---|
| Does a MaterialVariant use mesh UVs or a projection? | **A projection. Mesh UVs are ignored.** The UV probe has its right half's UVs rotated 30° and scaled 2×; under the MaterialVariant the pattern runs straight across the seam. PipelineTest has no UVs and still shows the texture. | `q1_uvprobe_MV_vs_SA.jpg` (left), `q1_pipelinetest_noUV_MV_Gen_SA.jpg` |
| World or object space? | **Object space, box-projected per face, in studs.** A wall rolled 30° carries its pattern with it, the same as a rolled Part. | `q1_roll30_objectspace.jpg` |
| StudsPerTile | **Behaves the same on MeshParts and Parts.** At StudsPerTile 12 a 12-stud wall shows 4 courses (the texture has 4 per tile); at StudsPerTile 6 it shows 8, on both the mesh and the Part. A mesh resized to 0.5× or 2× keeps the same course size (2 courses on 6 studs, 8 on 24), so texel density is constant in studs. | `q1_spt6_vs_part_and_tint.jpg`, `q1_scale_constant_studs.jpg` |
| Do baked vertex colours still multiply? | **Yes.** The vertical gradient and the AO survive under the texture: honey top, mauve-lavender foot. | all Q1/Q3 shots |
| Does `MeshPart.Color` tint too? | **Yes, it multiplies:** `#7FB0FF` gives blue stone and the vertex gradient is still visible. | `q1q2_tint_MVcolor_vs_SAcolor.jpg` (middle) |
| Least-effort way to get consistent texel density between Parts and MeshParts | **Nothing extra is needed.** MaterialVariant projects in studs on both, so no UVs have to be authored. Box-projected UVs from Blender matter only if SurfaceAppearance is used. | |
| `generate_material` (AI) | It made 4 variants (512² colour, normal, roughness and metalness maps). The metalness asset fetch returned `Failure`, and **no generated variant rendered in the viewport for 30+ minutes** (flat dark brown), even after a copy with no metalness map and a colour-only copy. The colour map can be read with EditableImage (mean 139/255), so it would also darken the palette. **Not usable today.** | `q1_generated_variant_not_rendering.jpg`, `q1_generated_variant_still_blank_30min.jpg` |
| Hand-made texture set | **Works.** `paint_ashlar.py` (numpy + Pillow, about 1 s) paints a tileable 1024² colour, normal and roughness set. The three PNGs went up through Open Cloud (`assetType: Image`), were approved at once and loaded on first use. | `tex_ashlar_color.png` |

Lessons from the hand-made map:
- A detail map with a mean of about 0.82 darkens the palette by about 18%.
- Joints painted at 0.52 read almost black on the lantern shade side (`q3_shade_15`).
- The normal map is barely visible under lantern light, so the stylisation must be painted into the colour map: light worn edges and dark joints.
- Box projection follows the object axes. On curled or organic shapes the pattern stretches where a face's dominant axis flips, so bark, leaf and peel textures need direction-free strokes.

## 2. SurfaceAppearance: measured

- **It uses the mesh UVs.** The probe's right half shows the rotated, 2× pattern.
- **Baked vertex colours are dropped completely.** The wall renders white or flat, with no gradient and no AO.
- **`MeshPart.Color` does not tint under a SurfaceAppearance** (a honey-coloured MeshPart stays white). **`SurfaceAppearance.Color` does tint** (blue test).
- A mesh with no UVs shows a single texel colour.
- Texture memory (Stats `GraphicsTexture`, client): **a 3-map 512² set costs 0.67 MB, and the same for a MaterialVariant.** Extrapolated ×4, **a 1024² set is about 2.7 MB (estimated).** Reusing a loaded set on 20 more meshes cost **0.00 MB**.
- Conclusion: to keep our look, SurfaceAppearance would need the gradient and AO baked into a unique texture per asset. That is about 2.7 MB × 60 unique assets, roughly 160 MB (estimated), which is not phone-safe. SurfaceAppearance fits only a few hero close-ups at most.

## 3. Which looks best under LANTERN (WorldFX values applied in Edit, then restored)

`q3_compare_15studs.jpg` shows flat vertex colour, vertex colour × MaterialVariant and vertex colour × SurfaceAppearance, each as a Part (left) and the mesh (right), at 15 studs on the shade side (top row) and the sun side (bottom row). At 60 studs: `q3_shade_60studs.jpg` and `q3_sun_60studs.jpg`.

**Vertex colour × MaterialVariant wins.** It keeps the warm-top, lavender-foot gradient and the AO, and it adds the hand-painted block read. The block read holds at 60 studs. Flat vertex colour reads as blank plastic up close. SurfaceAppearance loses the palette entirely (white stone). There is no SurfaceAppearance on a plain Part: it is MeshPart-only.

## 4. Mesh limits, LOD and collision: measured

- **Triangle cap: 20,000 per MeshPart.** The docs (`art/modeling/specifications`) say "Individual meshes can not exceed 20,000 triangles". Measured: the 29,768- and 59,856-triangle GLBs uploaded and were approved, but **were silently decimated to exactly 20,000 faces** on import (EditableMesh face count). The 19,800-triangle mesh is unchanged. Anything bigger must be split into several MeshParts.
- **RenderFidelity: no measurable LOD in Studio.** A single 20k rock's SceneAnalysis triangle delta at 50, 150 and 400 studs was 19.77k–19.82k for Automatic, Performance **and** Precise, at QL1 and at QL10. The decimated 60k mesh gave about 20.0k everywhere. A wireframe at 400 studs (FOV 9°) looks equally dense for Precise and Performance. The docs promise lower detail at 250–500 and 500+ studs; we could not observe it, so **do not budget on LOD savings.** (`q4_wireframe_*.jpg`)
- **CollisionFidelity build cost** (`AssetService:CreateMeshPartAsync`, 20k-tri mesh, ×20):
  - Box: 0.31 s (**15 ms each**)
  - Hull: 2.4 s (120 ms each)
  - Default: 4.6 s (230 ms each)
  - **PreciseConvexDecomposition: 256 s (12.8 s each)**
  - The `PhysicsCollision` memory tag did not move, so runtime memory was not measurable.

## 5. Phone budget: what was measured and what is estimated

Stress scene, built client-side at y≈1000 with LANTERN on:
- 60 unique meshes from `ReplicatedStorage.Assets`
- 600 instanced PipelineTest props
- 24 PointLights (Range 28, Shadows off)
- 30 ParticleEmitters (Rate 8)
- bloom, sun rays and atmosphere
- 20k rocks added on top for the higher tiers

Visible tris and draws exclude the shadow pass (SceneAnalysis):

| Tier | Content | Visible tris | Draw calls |
|---|---|---|---|
| A | 200 props + 60 unique | 252k–257k | 102–106 |
| B | 600 props + 60 unique | 613k–618k | 102–106 |
| C | B + 30 rocks (3 meshes) | 1.21M | 105–110 |
| D | B + 60 rocks | 1.81M | 105–112 |

Measured facts:
- **Instancing works.** 600 copies of one mesh cost about one draw. Props-only was 43 draws; adding the 60 unique meshes made it 103 (**each unique mesh = 1 draw**, plus about 61k tris).
- **Per-instance `Color` and `MaterialVariant` (even two different ones) did not add draws** (constant 103).
- The 24 lights, 30 emitters and 24 neon pod spheres together cost 31 draws and 11k tris.
- GPU passes by quality level (MicroProfiler GPU scopes, phone viewport). **None of the shadow, glow and blur passes exists below QL6:**
  - **Shadows, Glow (bloom), blurRender, DownSample, depthPass and depthCachePass: QL6 to QL10 only.**
  - **Generate Reflection: QL8 and up.**
  - Atmosphere and sky, Clouds, ColorCorrection and FroxelGrid (point lights) run at **every** level.
- Shadow pass at QL10 with a static scene: 16.9k tris and 34 draws at the test bed. It is often absent in later frames (the shadow map is cached; it costs when things move).
- Memory: the client `GraphicsTexture` baseline in this place is already **94 MB**. A shared texture set costs about 0.67 MB per 3×512² set (measured).

Not measurable on this machine:
- **Phone frame time.** Studio is vsync-capped at 16.66 ms. LibMP GPU-scope time read 0.1–0.4 ms and did **not** scale from 250k to 1.8M tris, so desktop GPU time is no proxy for a phone GPU.
- The `GraphicsMeshParts` tag stayed at 5.4 MB whatever the load, so it is unreliable.

Recommended Lobby2 budget (estimated from the measurements above, Roblox's reference of about 800k tris and about 600 draws for most devices at 60 fps, and the ×2 draw cost of shadows at QL≥6):

| Item | Budget | Why |
|---|---|---|
| Visible tris, worst view, excluding shadows | **≤ 600k** (hard cap 800k) | Measured 1.2M rendered in only 110 draws, so tris are not the first limit, but low-end Mali-class GPUs have little headroom. |
| Draw calls, visible | **≤ 250** | Each unique mesh is 1 draw, doubled by the shadow pass at QL≥6. |
| Unique meshes, whole lobby | **≤ 120** (≤ 80 in any one view) | Instanced repeats are nearly free. |
| Shared world materials | **9 MaterialVariants at 1024²**, about 25 MB (estimated from 0.67 MB per 512² set) | Reuse costs 0. |
| PointLights | ≤ 24, Range ≤ 28, Shadows off | They render at every QL (FroxelGrid). |
| ParticleEmitters | ≤ 30, summed Rate ≤ 250 | |
| Future lighting, shadows, bloom, sun-ray blur | **Only at QL ≥ 6** (reflections QL ≥ 8) | Phones on automatic quality often run below QL6 (estimated), so the art must read without shadows and bloom: the baked gradient and AO carry the form. |

## 6. Recommendations

**(a) Material system.** Use one connected set of **9 shared MaterialVariants**: honey ashlar and flagstone, cream stucco, coral roof tile, timber, Heartroot bark, leaf, mauve rock, canvas and dark bronze. Each is a 1024² hand-painted, **near-white detail map** with only a slight warm tint: plateau 0.95–1.0, worn edges 1.0, crevices and joints ≥ 0.70, mean ≥ 0.9. Each has a roughness map; add a normal map only where it shows (painted light and shadow does the work); use a metalness map only on bronze. Authoring and upload:
- Paint the sets procedurally, like `paint_ashlar.py`, or by hand, and upload them as Images through Open Cloud. Do not use `generate_material` yet.
- Parent the variants under `MaterialService`. Pick a BaseMaterial with the right footstep sound (Slate, Plaster, WoodPlanks, Rock, Fabric, Metal).
- StudsPerTile: ashlar 12, stucco 16, roof 8, timber 8, bark 10, leaf 6, rock 14, canvas 8, bronze 4.

**The vertex-colour gradient and AO stay.** They supply the palette hue, the warm top and the lavender foot, and they multiply under the map. Blender assets need **no UVs** for MaterialVariants:
- Model at true stud scale and align each material's grain (courses, planks, ridges) to the object's X, Y and Z axes, because the projection is object-space in studs.
- **One MaterialVariant per MeshPart.** Export each material family as its own mesh object (a house is stone body + roof + timber trim, 3 MeshParts). Paint each with its own three-tone family.
- For bark, leaf and peel, use direction-free stroke textures to hide the box-projection stretch on curves.

**(b) Per-mesh triangle guidance (ambitious but phone-safe).** The engine caps every MeshPart at 20,000 tris and no LOD saving was observed, so these are full-resolution numbers:

| Asset | Tris |
|---|---|
| Hero tree | ≤ 60k total, split into 3–5 MeshParts of ≤ 18k each (roots, trunk, peel crown) |
| Building | ≤ 6k across its 2–4 material parts |
| Gate | ≤ 6k |
| Unique prop | ≤ 2k |
| Prop repeated more than 20 times | ≤ 1.2k (it multiplies) |
| Foliage clump | ≤ 2k |
| Cloud | ≤ 1.5k |
| Far isle | ≤ 1.5k |

A full lobby view of about 60 unique meshes plus instanced dressing then stays under about 600k visible tris.

**(c) MeshPart recipe.**
- `Anchored = true`, `CanCollide = false`, `CanQuery = false`, `CanTouch = false` on all dressing. Gameplay collision stays in plain Parts.
- `CollisionFidelity = Box`: 15 ms versus 230 ms (Default) and 12.8 s (PreciseConvexDecomposition) per 20k mesh.
- `RenderFidelity = Automatic`: no measurable difference from Precise or Performance, so there is nothing to gain by changing it.
- `DoubleSided = false`, with closed meshes.
- `Material` = the variant's BaseMaterial, `MaterialVariant` = its name, `Color = #FFFFFF` (or a tint for a cheap recolour variant).
- `CastShadow = true` only for big near forms (tree, buildings, gate, rocks). Set it `false` for props under about 2 studs, foliage clumps, hanging pods, clouds and far isles; this cuts the QL≥6 shadow draws.
- Instancing: reuse MeshIds aggressively. Per-instance Color and MaterialVariant do not break instancing (measured). Variety should come from Color tints, rotation and scale, not from new meshes. Keep static dressing grouped in Models so SLIM can be enabled later.

## Not measured

- Real phone frame time and GPU time. The desktop GPU and Studio's vsync cap hide them, and LibMP GPU-scope time did not scale with load.
- An actual LOD reduction from RenderFidelity: none was observed.
- Runtime physics memory for each CollisionFidelity: the tag did not move.
- 1024² texture memory directly: extrapolated from the 512² measurement.
- What the generated variant looks like: it never rendered.
- Shadow cost in a moving scene: the shadow map is cached when the scene is static.
- `settings().Rendering.QualityLevel` was set to Automatic again at cleanup, but it now reads back as Level05. Check Studio's graphics setting if it looks wrong. `EditQualityLevel` is back to Automatic.
