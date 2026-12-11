# Shared material texture set (Lobby2)

One family of seamless, hand-painted PBR textures for every mesh and Part. The pixels come from the approved
source tiles `docs/art-revamp2/refs/tex/T_<Name>.png` (1254²). The canon to compare against is
`docs/art-revamp2/refs/kit/S13_material_sheet.png`.

## Regenerate

```
python src/art/tex/make_textures.py              # everything, about 70 s (numpy + Pillow only)
python src/art/tex/make_textures.py Bark Peel    # only some materials (no decals or 3x3 preview; Bronze and
                                                 # StoneFace use their own RNG, so they match a full run)
"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b --factory-startup --python-exit-code 1 -P src/art/tex/render_blocks.py
```

`make_textures.py` writes `assets/export/tex/` and `assets/preview/lobby2/tex_tiling_3x3.png`. For each map it
prints a seam check and stops if a wrap edge spikes. `render_blocks.py` writes `tex_material_blocks.png`
(Color + Normal + Rough) and `tex_detail_tinted.png` (Detail × the style.md lit/mid/shade gradient), laid out in
S13 order. `paint_ashlar.py` is the earlier spike script and is separate.

## Files (`assets/export/tex/`, 83 PNGs + `materials.json`)

For each material there are four maps: `<Name>_Color.png`, `<Name>_Detail.png`, `<Name>_Normal.png` and
`<Name>_Rough.png`; Bronze also has `Bronze_Metal.png` (metalness). `materials.json` is the machine-readable list the
Studio import and `src/art/blender/l2_mat.py` read: name, which map ships, studs per repeat, resolution, BaseMaterial.

| Material | Size | Method | Content per repeat | Roughness |
|---|---|---|---|---|
| Stucco | 1024 | min-cut quilt | ~3 plaster waves, a few honey chips | 0.90, chips 0.94 |
| Ashlar | 1024 | bricks re-laid (9-slice) on a wrapping running bond | 4 courses (2 studs each), 2 bricks per course | 0.88, joints 0.95 |
| Flagstone | 1024 | min-cut quilt | ~20 stones, green moss joints | 0.90, moss 0.97 |
| RoofTile | 1024 | scallops re-laid on a wrapping lattice | 4 across × 6 rows | 0.60 |
| Planks | 1024 | boards re-laid, one staggered butt joint per board | 4 boards (2 studs each) | 0.74, gaps 0.82 |
| Bark | 1024 | rotated so ridges run vertically, ridge-aligned wrap | ~5 ridges | 0.80 |
| Peel | 1024 | chipped patches healed, softened to satin, quilt | faint strokes only | 0.60 |
| PeelInner | 1024 | min-cut quilt | vertical fibres | 0.62 |
| Leaf | 1024 | min-cut quilt, then (pass 9) cells blurred out, colour swing held to ±5% (`LEAF_SWING`), faint parallel diagonal side-vein streaks (own RNG 61) | smooth satin, 7 faint side veins; detail contrast 5.0% (p5-p95, was 10.7%), normal tilt 0.073 (was 0.250) | 0.60 |
| Rock | 1024 | flattened, min-cut quilt | ~4 strata ledges | 0.90 |
| Grass | 1024 | min-cut quilt | tufts | 0.82 |
| CanvasCoral | 512 | min-cut quilt | 2 coral and 2 cream stripes | 0.90 |
| CanvasTeal | 512 | CanvasCoral with the coral stripes moved to teal #2E8F8A | same | 0.90 |
| TealWood | 1024 | quilt, missing top gap painted, boards slid to stagger the joints | 3 boards with chipped ends | 0.72, bare wood 0.78 |
| Bronze | 512 | painted (no source tile) | smooth mid-brown #8A5E3C, worn #C08A55 high spots, soft broad dents, brushed grain | 0.46, worn 0.40; metal 0.6, dents 0.5 |
| Moss | 512 | min-cut quilt | cushions | 0.95 |
| StoneFace | 1024 | Stucco fine strokes (high-pass) on a flat base | joint-free stone: mottling, sparse hairline cracks, 5 tiny chips | 0.90 |
| Petal | 512 | painted (own RNG 71) | satin pink tissue, 12 fine veins along V that fan slightly, a faint lighter sheen, long tissue fibres | 0.55, veins 0.60 |
| Cloud | 512 | painted (own RNG 83) | near-white broad brush sweeps (horizontal + 45 degrees), about ±5% luminance (±3% was invisible on a cloud); height = gentle lumps only | 0.92 |

Overlay (pass 8; **not** a MaterialVariant), listed with the decals under `decals_and_overlays` in `materials.json`:

- `Skywater_Flow` (512² RGBA, own RNG 97/98): aqua-white `#BFFAF0` on alpha (mean alpha 0.11): painted light ripples
  across the flow and five long brighter streaks running in V. For Roblox `Texture` instances on `__Water` parts
  (Face Top; falls Front/Back; StudsPerTileU/V 12); the WaterFlow tag scrolls `OffsetStudsV`, so the streaks run with
  the flow. `Skywater_Still.png` is the same over `#7FF0E0`, opaque, for previews. Import: `pipeline.md` §4.

Decals (512² RGBA, following the bottom row of `S15_meld_kit.png`):

- `Decal_FootStain`: a mauve wash rising from the bottom. It tiles horizontally.
- `Decal_Chips`: three plaster chips that show the set's own Ashlar map, with a cream lip.
- `Decal_Damp`: a greenish band with a ragged top edge and faint drips. It tiles horizontally.
- `Decal_Soot`: a soft dark halo.

Bronze, Moss and the two canvases are 512², as `materials-tech.md` allows.

## Which map ships

`materials-tech.md` §6a: the MaterialVariant's ColorMap is **`_Detail`**, multiplied by the baked vertex colours.
**Exception, ships `_Color`:** CanvasCoral, CanvasTeal and TealWood. They are two-hue materials: in the near-white Detail
map the coral / teal stripes and TealWood's pale chipped wood collapse to one tone. Paint their parts with the neutral
vertex ramp (`l2_mat.NEUTRAL`, white top to lavender foot) so the texture carries the hue. `materials.json` `ships`
says which map each variant uses.
**Round 2 (art director C1):** Detail maps now have mean luminance 0.95 and their mean colour cast is removed per
channel; `materials.json` `vc_gain` (1/mean per channel, about 1.055; Petal 1.026 and Cloud 1.042 because their maps sit at mean 0.975 and 0.96,
`DETAIL_TARGET`: their hexes have R = FF, which a gain cannot lift past 1.0) is applied to the vertex colours by
`l2_mat.calibrate`, so a painted hex renders at that hex on average (`pilot_calibration.png`). Stucco keeps about a
third of its chips; they read as warm honey with a light rim in the Detail map (C3). The older numbers below were
the first version:

- mean luminance is 0.86–0.90;
- there is a soft floor at 0.70 (joints and crevices);
- there is a soft cap at 1.0 (worn edges);
- relative local contrast is kept;
- saturation is cut to 35% of the original.

The dark timbers (Planks, Bark) sit lowest, at 0.86, because their grain fills the floor. `_Color` is the
full-colour version: use it for review, or wherever no vertex colour is present. In the Detail maps, the green of
the flagstone moss and the teal and coral of the canvases fall to about a third, as intended. Their hue then comes
from the vertex colour.

## Tiling

**Studs per repeat is per material** (`materials.json`, set by the art director): Flagstone 16, Stucco 16, Ashlar 12,
StoneFace 12, Rock 14, Bark 10, RoofTile 8, Planks 8, TealWood 8, canvases 8, Leaf 6, Grass 8, Peel 16, PeelInner 12,
Moss 6, Bronze 4, Petal 3 (a 1-3 stud petal shows 4-10 veins), Cloud 40. The density is still identical on Parts and MeshParts. The content per repeat is in the table above. Align the grain with the object's axes, because the
projection is object-space:

- courses, boards and scallop rows run along X/Y;
- bark ridges run along Z.

## Normal maps

**OpenGL convention (+Y up: green is brighter on slopes that face the top of the image)**, which is what Roblox
and Blender expect. To convert to DirectX, invert the green channel (`G = 255 - G`).

Heights come from three sources:

- the known layout, for joints, gaps, scallop lips and board ends: low joint, soft chamfer, high face;
- luminance bandpassed at 3–30 px (the finest brush strokes are left out on purpose; the painted light carries
  them);
- dents, for stucco chips and bare wood.

The strength is tuned in the Blender preview with a low key.

## Seam check

`seam()` in `make_textures.py` compares the wrap pair (last column against the first, last row against the first)
with the interior neighbour pairs. It reports two ratios:

- **global**: against the mean of all interior pairs;
- **local**: against the busier of the 4-pair runs on either side of the edge.

A seam spikes above both sides, so the build fails at local ≥ 1.4. The final run gives local ≤ 1.13 for every
map except three:

| Map | Local ratio | Note |
|---|---|---|
| PeelInner colour x | 1.32 | its vertical fibres make column differences spiky; no visible seam |
| TealWood normal y | 1.26 | the painted board gap sits on the edge |
| Bronze colour x | 1.18 | |

Global ratios run from 0.1 to 1.6 because joints and stripe edges happen to fall near the edge.

The block patterns (Ashlar, Planks) are shifted half a course so the tile edge runs through faces rather than
along a joint. Each texture is periodic, so this does not change the result; it only means the joint that would
have sat on the edge is now tested as an interior joint. Check by eye in `tex_tiling_3x3.png`.

## Known weak spots

- **Bronze** (repainted, art-director fix): smooth mid-brown with broad dents; bright edges come from the trim geometry
  plus `l2_mat.wear`. Under full metalness it went near-black against the lavender sky, so `Bronze_Metal` is 0.6.
- **StoneFace** (new): for assets whose blocks are modelled. It has no joints, so a modelled joint never doubles a
  texture joint. It is very smooth, so its seam check uses a one-level floor (see `seam()`).
- **Flagstone**: at 16 studs per repeat its stones are about 3.5 studs, still under the target's 6–8. The pilot
  plaza keeps modelled slabs (see `docs/art-revamp2/material-pass-guide.md`).
  In the Detail map the moss turns pinkish, so use the Moss material or a vertex tint for green joints.
- **Stucco**: the honey chips in the Detail map read as small grey-mauve spots on shaded walls (House_B pilot).
- **Bark**: the source is rotated and cropped (918 px), so it is upsampled ×1.4 and softer than the rest. The
  ridges that were realigned at the wrap show a little blending.
- **Peel**: by the Oracle's request it reads as near-blank satin. S13's veined peel block will need the vertex
  gradient, or PeelInner, for interest.
- **PeelInner** (pass 8 check): tinted `#F3B9B0` / `#E98BA0` it reads warm pink and fibrous (`tex_detail_tinted.png`);
  calibrated at `#E98BA0` it renders R 1.00 G 1.01 B 1.00 of the hex. No change.
- **Cloud**: at 40 studs per repeat it is invisible on the 4-stud review block; judge it on a cloud (`clouds_closeup.png`).
- **Petal / Skywater**: painted, so the existing maps (and the decals, which draw from the shared RNG after every
  material) stay byte-identical in a full run (checked against md5 sums of the 73 earlier PNGs).
