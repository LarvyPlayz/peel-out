# Lobby2 lighting: preset `LANTERN` tuned by measurement (2026-12-10)

## Current: D21, sun moved to the south-west (supersedes the "Final LANTERN" values further down)

The art director's decision D21 moved the sun because the old composition left every player-facing surface in shadow.

**Sun:** ClockTime **16.03**, GeographicLatitude **69.75** → GetSunDirection() (−0.602, 0.341, 0.722), 0.0° from the brief, 19.9° up. It sits behind-left of the spawn view.

What is now lit from C1:
- the south faces of the tree,
- the Grand Gate's front,
- the west fronts of the market houses.

Shadows rake north-east across the plaza. Verified in Play: LANTERN applies inside Lobby2, and the Hub's GOLDEN preset and default sky are unchanged outside it.

| Object | D21 values (changed from the earlier tune in **bold**) |
|---|---|
| Lighting | **ClockTime 16.03, GeographicLatitude 69.75, Brightness 1.35, OutdoorAmbient (136,120,172), ColorShift_Top (255,170,100)**; unchanged: Exposure 0, Ambient (62,62,110), ColorShift_Bottom (120,110,200), EnvironmentDiffuse 0, EnvironmentSpecular 0, ShadowSoftness 0.2 |
| Bloom | Intensity 0.5, **Size 40**, Threshold 1.3 |
| Atmosphere, ColorCorrection, SunRays, Clouds, Sky | unchanged (see below) |

Why the changes:
- **Brightness 2.2 → 1.35.** Faces toward the camera now take the sun at dot 0.72 instead of 0.24. At 2.2 they clipped at V 0.95 to 0.99 and bleached.
- **ColorShift_Top gained green and blue.** The old orange-only sun starved coral, honey and timber.
- **Warmer OutdoorAmbient.** The ambient now carries more red, so the shadow sides of the red-dominant materials don't fall below about 35% value.

### Measurements (masks rebuilt for the new sun; pod lights off; % = per channel against the key-art means)

Starting point = the earlier tuned values with the new sun. The cubes are only in C1's view, so cube rows come from C1; asset rows are given for C1 / C3 / C4.

| Surface | Starting point | D21 final | Met? |
|---|---|---|---|
| Stucco wall, House_B (the asset), sunlit | +12/+21/+9% (C1) | **+4/+5/0, +2/+1/−5, +4/+5/−1%**, R>G>B | yes |
| Stucco cube (pure #F9E4CC SmoothPlastic), sunlit | +16/+41/+31% | +9/+19/+13% | no |
| Honey cube, sunlit | +10/+20/+13% | **+1/+1/−1%**, R>G>B | yes |
| Honey gate (asset), sunlit, C1 / C3 / C4 | | −9/+10/+38, −6/+13/+40, −5/+5/+21% | no: blue is high (cyan portal bloom spills onto the frame; +7 to +14% at Bloom Size 24) |
| Coral roof (asset), sunlit, C1 / C3 / C4 | | −14/−24/−33, −16/−18/−31, −14/−25/−29% | no |
| Coral cube, sunlit | +2/+24/−8% | −4/−11/−30, C3 −3/−6/−28% | no |
| Timber cube, sunlit (target (201,119,86) from painted posts and crates) | +10/−19/−60% | −3/−35/−63% | no (the target is lighter and bluer than the timber hex itself) |
| Shadow sides, × lit value | stucco cube 0.57, honey 0.36, coral 0.43, timber 0.27, house wall 0.47 | stucco 0.57, honey 0.51, coral 0.57 to 0.58, timber 0.43, house wall 0.47 to 0.48, gate 0.55 | partly (target 0.55 to 0.70) |
| Shadow value ≥ about 35% | honey 0.35, timber 0.23 | stucco 0.53, honey 0.46, coral 0.53 to 0.55, house wall 0.41 to 0.42, gate 0.47; timber 0.33 | yes, except timber |
| Shadow colour | | lavender-mauve, B ≥ R on stucco and the walls (e.g. (136,100,133), (107,68,107)) | yes |
| Plaza lit/shadow luminance ratio (target 1.82, band 1.55 to 2.09) | 2.04 / 2.13 / 1.86 | 1.58 / 1.63 / **1.46** | C1 and C3 yes; C4 just under |
| Sky ahead (north) at 14° / 30° | | −7/+3/−2% / +7/+6/−8% in every camera; not blown out (the sun is behind the camera) | yes |

**The shadow ratio and the plaza ratio fight each other.**
- With one sun plus one ambient term, there are two constraints:
  - Walls (sun dot 0.72) need sun ≤ 1.14 × ambient to keep their shadows at ≥ 0.55 × lit.
  - The floor (dot 0.34) needs sun ≥ 1.41 × ambient to reach a 1.55 lit/shadow ratio.
- Both hold only above about 27° of sun elevation. Raising the sun 2.8° (the allowed limit) moved the C4 plaza ratio only from 1.43 to 1.46, so the sun stays as the brief gives it.
- The final values split the difference.

Files:
- Raw numbers: `shots/lighting/measure_sunmove.json` (final) and `measure_sunmove_start.json`.
- Panels: `shots/lighting/C{1,3,4}_sunmove_before_after_target.png` (previous tune | new sun | key-art crop).
- Quality shots: `C*_sunmove_quality{21,5,3}.png`.

### Crown glow core (stand-in for the Great Peel's "sun in the crown")

**Setup.** A Neon ball of 10 studs at lobby (1.7, 62, 0), CastShadow off, carrying one PointLight: #FFC79A, Range 60, Brightness 1, Shadows off.

**Final.** Neon **#F0A062** with Bloom Size 40 and Threshold 1.3 (the LANTERN values). From C1 it reads as a warm gold sun with a soft halo:
- core renders (255,255,195),
- ring 35 to 50 px around it is +15% R over the sky,
- frame mean is unchanged (167.0 vs 166.9 without the warm core), so it does not wash the frame.

**What was rejected.**
- #FFE2B8 clips to a white disc (core (255,255,253)) with almost no halo at Size 24.
- #FFB878 is still white at the centre.

**Low quality.** At QL 5 and 3 there is no bloom, so it reads as a flat pale-gold disc.

### Light pools under the new sun

The new pod setting is **Brightness 0.75, Range 17**, Shadows off, #FFC79A, replacing 0.6 / 16. The raking shadows now give the pools somewhere to read.

| Brightness / Range | Shadowed paving | Sunlit paving | Post base | Share of the close-up frame lifted over 1.3× |
|---|---|---|---|---|
| 0.6 / 16 | × 1.22 | | | 11% (too faint) |
| 0.75 / 17 | × 1.31 | × 1.08 | × 1.58 | 18% |
| 0.9 / 18 | × 1.43 | | | 27% (starts filling the raking shadows) |

Budget unchanged: no more than 24 lights, Range no more than 28.

### Quality 5 and 3

Same render set as below: no cast shadows, bloom or sun rays; sky, atmosphere, colour correction and PointLights still render. With the sun in front of the faces, both levels read warm with clear form. The sunlit fronts are peach and the sides lavender, even without cast shadows. No compensation was needed.

### What Roblox (or the art) still can't match

1. **Painted material balance.** The key art lights stucco with orange light (G at 0.69× its hex) but paints coral at its own hex and timber lighter and bluer than its hex. One sun can't do all three.
   - The house wall and the honey cube land within ±8%.
   - The coral roof and timber stay 15 to 60% low in G and B.
   - Fix in the art (vertex-colour lit tones), not in the light.
2. **Wall shadows ≥ 0.55× together with a 1.8 plaza contrast at 20°.** See the arithmetic above.
3. **Portal glow without spill.** Bloom spills the cyan portal onto the gate stones (blue +20 to +40%). Roblox has no per-object bloom mask.
4. **Crown and pod glow at QL < 6.** No bloom: flat discs.

## Earlier tune (sun behind the Heartroot), kept for history

The only permanent change is in `src/StarterPlayer/StarterPlayerScripts/WorldFX.client.luau`: new `LANTERN` values plus a `Sky` entry. Every other preset gets the place's original sky back (`SKY_DEFAULT`, re-applied by `applyPreset` whenever a preset has no `Sky` entry).

Checked in Play after the sync:
- Spawn at the Hub: GOLDEN, default sky, 3000 stars.
- Teleport to Lobby2: LANTERN, gradient sky, 0 stars.
- Back to the Hub: GOLDEN values and the default sky return exactly.

There were no script errors. Test dressing lived in `workspace._LightCheck`, which was deleted. Nothing was saved.

## Final LANTERN

| Object | Values |
|---|---|
| Lighting | ClockTime 15.15, GeographicLatitude −45.85 (sun unchanged: (−0.259, 0.239, −0.936)), Brightness 2.2, ExposureCompensation 0, Ambient (62,62,110), OutdoorAmbient (110,110,182), ColorShift_Top (255,155,40), ColorShift_Bottom (120,110,200), EnvironmentDiffuseScale 0, EnvironmentSpecularScale 0, ShadowSoftness 0.2 |
| Atmosphere | Density 0.16, Offset 0.1, Color (255,205,175), Decay (190,175,220), Glare 0.3, Haze 0 |
| Bloom | Intensity 0.5, Size 24, Threshold 1.3 (only Neon blooms) |
| ColorCorrection | Brightness 0.02, Contrast 0.06, Saturation 0, Tint (255,248,242) |
| SunRays | Intensity 0.12, Spread 0.6 |
| Clouds | Cover 0 (Density 0.3, Color (246,195,176) kept for the tween) |
| Sky | L2Sky gradient (ids below), StarCount 0 |

What each change fixed:
- **Washed-out look.** The old preset lit everything mostly with ambient and environment light: OutdoorAmbient (124,127,200), EnvironmentDiffuseScale 1, Haze 1.6. Sunlit and shadow faces came out nearly equal (V 0.88 / 0.80). Now ambient is lower and the sky's environment light is off, so the warm sun and the lavender ambient separate.
- **Exposure.** ExposureCompensation 0, not negative, because exposure darkens the skybox too. Exposure −0.6 put the sky about 20% under its hexes.
- **Haze.** Haze 0 stops the atmosphere tinting the sky. The texture already carries the peach horizon.
- **Saturation and contrast.** CC Saturation and Contrast are near zero because they starved green in the shadows and turned them magenta.
- **Clouds.** Roblox Clouds draw white and peach daytime puffs over the gradient (visible in the old C1 shot), which fights the painted sky. They stay off until the mesh clouds are placed.

## Sky assets

The six faces come from `assets/export/sky/L2Sky_{Ft,Bk,Lf,Rt,Up,Dn}.png` (`src/art/sky_gradient.py`). They were uploaded as Image assets and approved by moderation; the ids are in `assets/export/sky/asset_ids.json`:

| Face | Asset id |
|---|---|
| Ft | 115700377716065 |
| Bk | 137143950997605 |
| Lf | 123282878657953 |
| Rt | 131069462555316 |
| Up | 113392713391803 |
| Dn | 126484121340170 |

## How it was measured

- **Setup.** Play mode, quality 21, camera pinned at FOV 70.
  - Juice's runtime `Config.Camera.BaseFOV` was set to 70 on the client for the session only. Its FOV lerp otherwise changes the framing from frame to frame. The source file is unchanged.
  - The character was hidden and bananas near the eye were hidden.
  - The tables below were measured with the pod lights off. The panels were captured with them on.
- **Per-pixel masks.** For each camera, two extra passes made the masks:
  1. An ID pass: Highlight fills on the reference cubes, the gate stone, the house stucco and stone, and the plaza stone.
  2. A sun-only pass: no ambient and no post effects, so lit pixels come from the real shadow map.
- **House coral roof.** It is part of `House_B__StoneFace`, so it was selected inside that mask by its coral hue.
- **Reference cubes.** The four 6-stud SmoothPlastic cubes stand on the sunlit west half of the spawn apron. They are measured from a reference camera `Cref` at (−4, 17, 94) looking at (−15, 5, 66), local to O.
  - Sunlit face = the cube top. Shadow face = the south face.
  - The cubes are not visible in C1, C3 or C4: they are hidden there, and the only sunlit ground near those cameras is the apron.
- **Sky.** Measured from two cameras 70 studs above the plaza: one 90° off the sun's azimuth, and one at the zenith (`Csky_probe.png`, `Czen_probe.png`). In C1, C3 and C4 the sky samples sit near the sun and are washed by its glow.
- **Targets.** Mean of K1_r2, K3_r1 and K4_r1 over hand-placed boxes on the same surfaces. The plaza in the key art is split by luminance: top 30% = sunlit, bottom 30% = shadow.
  - Sunlit stucco (218,157,147).
  - Sunlit honey (225,154,108).
  - Sunlit coral (248,126,111).
  - Plaza sunlit (232,180,159), plaza shadow (133,97,104), luminance ratio 1.82.

## Before / after (sRGB means; % = per-channel error against the target)

| Surface | Old LANTERN | Tuned LANTERN | Pass? |
|---|---|---|---|
| Stucco, sunlit | (224,197,207), +3/+26/+41% | (226,169,159), +4/+8/+8%, R>G>B | yes, at the edge |
| Stucco, shadow | (202,182,194), V 0.79, 0.90 × lit | (143,107,144), V 0.57, 0.64 × lit | yes |
| Honey, sunlit | (218,180,166), −3/+17/+54% | (222,153,107), −1/−1/−1%, R>G>B | yes |
| Honey, shadow | (192,158,142), V 0.75, 0.88 × lit | (132,88,90), V 0.52, 0.60 × lit | yes |
| Coral, sunlit (cube top) | (254,235,216) | (254,234,172), +3/+86/+55% | **no** (see "Cannot") |
| Coral, shadow | (210,125,107), 0.83 × lit | (152,73,63), V 0.60 | yes |
| Timber, sunlit / shadow | (203,129,78) / (167,91,40), 0.82 | (201,105,33) / (114,53,22), V 0.45, 0.57 | yes |
| Plaza sunlit/shadow luminance ratio, target 1.82 ± 15% | Cref 1.27, C1 1.31, C3 1.34, C4 1.43 | Cref 1.67, C1 1.77, C3 1.83, C4 2.06 | yes, all four |
| Plaza colours, C1 | lit (233,196,188), shadow (169,148,189) grey-lavender | lit (238,182,136), shadow (137,96,133) lavender-mauve | |
| House stucco wall (shadow side), C1 / C3 / C4 | V 0.72 / 0.70 / 0.72, (178,160,183) | V 0.51 / 0.49 / 0.50, (115,85,130) | yes |
| Gate honey stone (shadow side), C3 / C4 | (207,166,144) / (167,143,144) | (162,106,92) V 0.64 / (111,75,91) V 0.43 | yes |
| House coral roof (shadow side), C1 / C3 / C4 | V 0.61 / 0.51 / 0.51 | V 0.38 / 0.28 / 0.28 | **no** in C3 and C4 (the baked shade tone #9A4468 × ambient) |
| House stone trim (shadow side) | V 0.58 to 0.66 | V 0.36 to 0.41 | yes, just |

Sky against style.md §4:

| Band | Old default skybox (hero cams) | Tuned | Target | Pass? |
|---|---|---|---|---|
| Horizon, 0 to 3° | n/a (blocked) | (233,194,176), −9/−4/+5% | #FFC9A8 | yes |
| 14° | C1 (204,198,200), −17/+17/+2% | (229,175,192), −7/+3/−2% | #F6A9C4 | yes |
| 30° | C4 (43,115,205), −77/−20/−8% | (196,150,207), +6/+5/−7% | #B98FE0 | yes |
| 55° | n/a | (116,103,199), +7/−1/−4% | #6C68D0 | yes |
| Zenith | n/a | (61,72,190), −3/−9/−1% | #3F4FC0 | yes |

Raw per-surface numbers: `shots/lighting/measure_before.json` and `measure_tuned.json` ([R, G, B, pixel count]).

## Light pools (for the build)

Settings: one PointLight per pod, Color #FFC79A, **Brightness 0.6, Range 16**, Shadows off, at pod height (about 10 studs).

Measured on the causeway (lights on ÷ lights off):

| Brightness / Range | Paving under a pod | 14+ studs away | Share of the close-up frame brightened over 1.3× |
|---|---|---|---|
| 0.6 / 16 | × 1.2 to 2.1 | × 1.0 | 32% |
| 0.8 / 18 | up to × 2.35 | | 48% |
| 1 / 24 | | | 72% (floods the area cream and flattens it) |

At 0.6 / 16 each pool is a distinct warm disc at lantern hour, and the lavender shadow between pods survives. Pods hung higher (on the tree) can go to Range 24 at Brightness 0.8. Budget: no more than 24 lights, Range no more than 28.

## What renders at which quality level

Shots: `shots/lighting/C*_tuned_quality{21,5,3}.png`.

| Feature | QL 21 (≥ 6) | QL 5 and QL 3 |
|---|---|---|
| Cast shadows | yes | no (plaza and floors fully sunlit) |
| Bloom glow on Neon | yes | no (pods read as flat bright Neon) |
| SunRays | yes | no |
| Sky, Atmosphere, ColorCorrection, Clouds | yes | yes |
| PointLights | yes | yes |
| Sun direction and colour, OutdoorAmbient | yes | yes |

Observed (QL6 and up: materials-tech.md §5): there were no shadows, glow halos or rays at QL5 and QL3. QL5 and QL3 look identical. The lobby still reads warm at both levels:
- Sunlit tops are peach.
- Faces turned from the sun are lavender.
- Vertex gradients and Neon carry the form.

No compensation was needed. Lighting is global, so any low-quality compensation would also change QL ≥ 6.

## What the targets do that Roblox cannot (stop asking for these)

1. **Warm, front-lit faces in a backlit view.** The sun sits behind the Heartroot as seen from C1, C3 and C4, and it is pinned within 5°. So every face turned toward those cameras is the shadow side. Sunlit surfaces are seen at grazing angles and receive at most about 35% of the sun's light.
   - The sun-only passes show that the Heartroot boxes and the 33-stud gate also cast shadows over most of the plaza at 14°.
   - The key art paints camera-facing walls warm anyway. In Roblox they can only be lavender-indigo.
2. **Different light per material.** The art implies orange light on stucco (−26% G) but neutral light on coral roofs (about 0% G). One sun cannot do both.
   - The coral cube's sunlit top also shows a white specular highlight: SmoothPlastic seen toward the sun. Coral-lit therefore fails, and stucco-lit passes only at the ±8% edge.
3. **A fake fill light from the side away from the sun.** `ColorShift_Bottom` had no measurable effect: identical pixels with it set to pure red.
4. **Painterly glow and rays on phones.** Bloom, SunRays and shadows exist only at QL ≥ 6.
5. **Painted sky near the sun.** Within about 30° of the sun, glare and bloom wash the gradient: the 14° and 30° bands read +17 to +27% in R and G there. The sky matches the hexes only away from the sun.
6. **Sculpted clouds.** Roblox Clouds are a volumetric layer, not lobed shapes, so they stay off. Use the mesh clouds.
7. **Deep coral-roof shadows that stay above 35% value.** The baked shade tone (#9A4468) under lavender ambient lands at V 0.28 to 0.38. Raising it would wash out every other shadow. Lighten the roof's shade vertex colour instead if needed.
