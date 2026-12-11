# PEEL OUT — Art Revamp: Locked

## 1. Image review

- **01 plaza: keep, Hub target.** Take the low warm sun, long lavender shadows, arched shuttered windows, one-piece arch, far islands. Flags: honey stone reads as gold (keep `#D2AE7E`); walkable roofs stay flat; orange wall chevrons rejected; mascot ignored.
- **02 heartroot: keep, backdrop.** Take flat-bottomed clouds at three depths with lavender undersides, pale-blue skyline silhouettes. Flag: root glow is gold; make it cream `#FFF0C2`, Phase 2.
- **03 stackgarden: adjust, Phase 3.** Take tapered strata stacks, windsocks. Trees off-route only; rope rails non-colliding.
- **04 kiteworks: adjust, Phase 4.** Take stepped flat roofs, awnings, kite lines. No yellow or purple kites or wall diamonds; no bracing on kick faces.
- **05 foliage: keep, Phase 1 mesh sheet.** Banana bunches stay green; gradients become two flat-colour objects.
- **06 village kit: keep.** Gold finial, yellow flowers and stall bananas read as collect: finial cream, blooms pink.
- **07 materials: keep, palette source.** Lilac rejected; MaterialVariants deferred.
- **08 HUD: park.** Arrow-key prompts, glide membrane, blue shutters rejected.

Nothing is infeasible: all flat-colour low-poly.

## 2. Locked palette

Changes to `direction.md`, sampled from 07, 05, 02:
- Terracotta `#DB7542`, inlay `#C4623A` (was `#E2725B`)
- Timber `#7E4A29`, trunk `#AB663B` (was `#6B4A2E`)
- Teal `#3C918D` (was `#2FB7B0`)
- Rock lit, shade `#DAA171` `#A67461`
- Grass lit, shade, leaf `#99BD52` `#6E9C44` `#A8C843`; crown deep `#3F7436`
- Horizon `#B8D0FD`; cloud lit, shade `#FEF2EC` `#B5B3DA`

Unchanged: stucco, coping, honey, ambient, all accents. `Kit.C` alignment deferred.

## 3. Phase 1 build spec (Hub only)

**Meshes.** All Blender via `common.run`; no `generate_mesh` (baked textures ignore tint). One material per object, names prefixed with the asset name, flat shading. Pivot bottom-centre unless noted. Add scripts to `build_all.py`.

| Asset | Studs W×H×D | Tris ≤ | Objects |
|---|---|---|---|
| `CloudBank_A/B/C` | 120×34×80, 80×40×60, 160×30×90 | 900 | Top `#FEF2EC`, Under (lowest 30%) `#B5B3DA`; flat bottom, 5–7 lobes |
| `SkylineIsle` | 90×110×90 | 1500 | Rock `#A67461`, Grass `#6E9C44`, Houses `#F6E3C2`, Roofs `#DB7542` |
| `RoundTree_A/B` | 12×16×12, 9×15×9 | 700 | Trunk `#AB663B`, Crown `#6E9C44`, CrownTop `#A8C843`; 5 / 3 lobes |
| `Cypress` | 5×24×5 | 300 | Trunk `#AB663B`, Spire `#3F7436` |
| `BananaPalm` | 14×18×14 | 900 | Trunk `#AB663B`, Fronds `#A8C843`, Bunch `#6E9C44` |
| `WindowShuttered` | 7.5×7×0.6 | 500 | Stone `#F3E4C6`, Shutters `#3C918D`, Pane `#3B4656`, Box `#DB7542`, Leaves `#6E9C44`, Blooms `#FF9EC4`. Pivot back-plane centre; faces Blender +Y |
| `ArchRing` | 16×8×0.6 | 400 | Stones `#D2AE7E`, Keystone `#F3E4C6`, Spandrel `#F6E3C2` filling the corners to a 10×5 rectangle. Intrados r 5, extrados r 8. Pivot springing-line centre, back plane; faces +Y |

**Import.** Ask the owner once for the MCP upload-folder permission. Load `rbx-import-asset`; upload each `assets/export/*.glb` via Open Cloud, `insert_asset`, rename to the manifest name, parent to `ReplicatedStorage.Assets`. Per MeshPart: `Color` from the manifest hex, SmoothPlastic, `TextureID = ""`, CanCollide/CanQuery/CanTouch false; `CastShadow` false on clouds and isles. Extents within 2% of `size_studs`; pivot as specified.

**`WorldFX.client.luau`.** Add preset `GOLDEN` to `PRESETS`; `SKY` untouched.
- Lighting: ClockTime 15.7, Brightness 2.2, ExposureCompensation −0.3, Ambient `#6A7098`, OutdoorAmbient `#7C86B8`, ColorShift_Top `#FFDEAA`, ShadowSoftness 0.25, EnvironmentSpecularScale 0.7. GeographicLatitude 41.733 or −41.733, whichever gives `Lighting:GetSunDirection().Z < 0`.
- Atmosphere: Density 0.28, Offset 0.2, Color `#B8D0FD`, Decay `#FFF1DC`, Glare 0.3, Haze 1.6.
- Bloom 0.45 / 28 / 1.15. ColorCorrection: Brightness 0, Contrast 0.12, Saturation 0.16, Tint `#FFF6EA`. SunRays 0.1 / 0.6. Clouds 0.42 / 0.25 / `#FEF2EC`.
- Add `ExposureCompensation = 0, GeographicLatitude = 41.733` to the other five presets.

**`Kit.luau`.** `Kit.tree` with no `asset` alternates `RoundTree_A/B`; fallback kept.

**`Hub.luau`.** Every swap uses `Kit.visual`, today's parts as fallback.
1. Port FlowLab's `collisionChecksum`; record the value before editing.
2. `LightingPreset = "GOLDEN"`. `TERRA`, `TIMBER`, `TEAL`, `ROCK`, `ROCK_DK` per §2; `LAWN #99BD52`, `GREEN #6E9C44`, `GREEN_DK #3F7436`, `TRUNK #AB663B`, roof inlay `#C4623A`, meadow `#6E9C44`.
3. `window()`: `WindowShuttered` at `cf`.
4. `voussoirs()`: `ArchRing` at `(ax, spring, faceZ)` facing out; scale 1 Market, 1.2 Gate.
5. `cypress()`: `Cypress`, scale `h/24`.
6. Trees at (74,4), (−76,34), (30,70) become `BananaPalm`.
7. Cloud sea: bank `i` of `n` at angle `2πi/n`, variants cycling. Rings: 6 at r 150, Y −60, scale 1; 8 at r 290, Y −120, scale 1.5; 8 at r 700, Y 0, scale 2.5.
8. Skyline: `SkylineIsle` at the three existing entries plus `{1.15, 920, 80}`, `{5.4, 960, 50}`.

**Acceptance (Play mode).** Checksum unchanged, `Kit.count ≤ 1100`, zero Luau errors, nothing new is yellow, and:
- **S1** (−170,120,190 → 0,5,10) vs 02: clouds at three depths with lavender undersides; three or more skyline islands; blue horizon, no pink; no ellipsoids.
- **S2** (−14,6,−26 → 0,9,48) vs 01: arch is one ring, no sky in its corners; Gate House face sunlit; paving under 250 in R and G; kick wall is the lightest vertical.
- **S3** (−20,26,30 → 48,24,−20) vs 01, 06: shutters, surround and flower box readable; roofs orange; lawn yellow-green.
- **S7** (−52,8,−60 → −40,8,−72) vs 05: faceted lobed crown in two greens, no spheres.

## 4. Work packages

- **A Meshes:** `src/art/blender/*`, `assets/export/*`, `ReplicatedStorage.Assets`. Ten GLBs built and imported.
- **B Light:** `WorldFX.client.luau`. `GOLDEN`, synced with `Sync.luau`.
- **C Hub:** `Hub.luau`, `Kit.luau`. Testable on fallbacks before A lands.

Integrate: rebuild the Hub after A and B, then shoot S1, S2, S3, S7.
