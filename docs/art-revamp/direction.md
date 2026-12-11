# PEEL OUT — Art Revamp Direction

Six Edit-mode captures (2026-12-10); client lighting presets don't run in Edit, so lighting notes come from `WorldFX`.

## 1. What's wrong today

Screenshots (camera→target):
- **S1 Hub aerial** (−170,120,190→0,5,10): one connected village in an empty pink void. No skyline, ten white ellipsoids for a cloud sea, tan ball undersides.
- **S2 Hub spawn** (−14,6,−26→0,9,48): banana fountain and trampoline GLB look a class above the rest. Paving clips white, no joints; the arch is five loose blocks; the tree is three green balls.
- **S3 Clock House** (−20,26,30→48,24,−20): blank stucco boxes with stamp-sized windows, a podium of three white boxes, a flat mint lawn.
- **S4 Practice Park start** (−5988,9,22→−6000,−4,−90): a different game. Neon-mint discs on lavender plugs, cloud-puff tree, pink hoops, harsh grey cobble.
- **S5 Practice Park overview** (−5760,110,−180→−6000,−15,−330): tiny discs over clouds bigger than the islands, fog swallowing the route.
- **S6 Kick Alley** (−5964,8,12→−5964,22,−70): free-standing white slabs on a floating slab.

Why:
1. **Primitive read.** Boxes and ellipsoids in stock materials, no bevels or trim. The 9 GLBs show the gap.
2. **No depth.** Nothing between player and skybox; pink `Atmosphere.Decay` flattens the void.
3. **Flat light.** Noon sun (`SKY` 14.2), short shadows, clipped creams.
4. **Placeholder foliage.** Ball trees, textureless lawn.
5. **Two art styles.** Practice Park still wears the retired pastel-disc kit and fails Zero-Obby rules 1, 4 and 10.

## 2. Target look

**Pitch:** *Sun-baked sky villages grown around giant golden-banana trees: chunky hand-painted stone, timber and canvas, with kites and windsocks pointing the way you should run.*

**Palette** (Suncrest values in `Hub.luau` stay):
- Stucco, coping, honey stone: `#F6E3C2` `#F3E4C6` `#D2AE7E`
- Terracotta, timber, teal paint: `#E2725B` `#6B4A2E` `#2FB7B0`
- Rock lit, shade: `#C29E76` `#A8835C`
- Grass lit, shade, banana leaf: `#5CC46A` `#3E9E55` `#8CCB4A`
- Sky zenith, horizon, cloud shade: `#3F8FE0` `#CFEAFF` `#B9C6E8`
- Shadow ambient, Heartroot glow: `#7C86B8` `#FFF0C2`
- Accents (frozen): gold `#FFC83D`, cyan `#5BE7FF`, pink `#FF7AC8`, kick cream `#FFF1DC` with amber `#FFB870`, danger `#FF4D2E`. `Kit.C` differs on gold, cyan and pink; align it.

**Lighting:**
- Hub: 15:40 golden afternoon, exposure −0.3, horizon-blue fog, warm-white decay, haze 1.6.
- Practice Park: keep the 6:36 sunrise; decay peach, not mint.
- Windmill, Starlight: unchanged.
- Kiteworks: 16:30. Twilight Grove: `TWILIGHT` plus warm lantern pools.

**Materials.** Eight generated `MaterialVariant`s in big painted shapes, no noise: stucco, honey ashlar, flagstone, terracotta scallop, painted timber, strata rock, tufted grass, canvas. Applied through Kit's `Variant`.

**Silhouette language.** Chunky, capped, slightly leaning. Off-route masses taper 2–4° and overhang; roofs and finials borrow the banana crescent. Kick walls stay the only dead-flat cream rectangles: flat rectangle = kick me.

**Hero set pieces:**
1. **Heartroot**: glowing banana-tree roots wrapping each island's keel. Below deck only, pale cream so gold still means collect.
2. Banana fountain with a meshed basin.
3. Bell tower and tiled chute.
4. Layered sky: flat-bottomed cloud banks, five skyline islands, kites.

**Prop kit (new models):** round tree A/B, cypress, banana palm, hedge, boulders A–C, cloud bank A–C, Heartroot segments, shuttered window, door, arch ring, coping strips, crescent finial, canvas awning, market stall, windsock pole, kite, signboard, rope-bridge rail.

## 3. New zones

- **Stackgarden** (Practice Park re-skin): each disc becomes the garden cap of a tall rock stack rising out of cloud. Visual only.
- **Kiteworks Ridge** (new tag arena): workshop roofs stepping downhill for slide-to-long-jump chains, kite-line grapple rings, windsocks marking the lines.
- **Twilight Grove** (gate exists): vertical banana grove at dusk with kick chimneys between trunks, leaf-hammock bounce pads, root-arch slides.

## 4. Build plan

Each phase ships alone; Opus agents build the items listed.
0. **Light + sky**: `WorldFX` presets, `Kit.cloudSea` banks, skyline, 8 material variants.
1. **Foliage + trim kit**: Blender GLBs for trees, palm, clouds, window, door, arch, coping, behind `Kit.visual` fallbacks.
2. **Hub hero pass**: Heartroot, fountain, tower cap, stalls, windsocks. `Decor` only.
3. **Stackgarden**: Practice Park re-skin; Kick Alley walls get base and cap trim.
4. **Kiteworks Ridge**: layout on proven Kit metrics, then dressing.
5. **Twilight Grove**: same.

Gate for every phase: collision checksum unchanged, part budget held, the six cameras re-shot in Play. **Flagged collision changes: none in phases 0–3.** Phases 4–5 add maps only.
