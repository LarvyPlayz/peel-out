# Kite Run kit B: trims (pass 19)

These are the small pieces that dress the Kite Run greybox Parts (see `kiterun-art-plan.md`). Each piece is placed many times.

- **Scripts:** `src/art/blender/l2_kr_trims.py` (assets) and `l2_kr_util.py` (helpers). `l2_kr_mockup.py` builds the assembled mock-ups. `src/art/tex/make_caustic.py` makes the texture. To build one asset, set `L2_ONLY=KR_<Name>`.
- **Same hand as the existing kits:**
  - Wall stick-ons use the house kit (`l2_house_util`: pillowed honey stones, Workshop_A's arched window, teal door).
  - Pier pieces use the stone/timber kit (`l2_stone_util` + `l2_new_b_timber`: bevelled lofts, bronze plates, dome rivets).
- **Finish:** all pieces go through `l2_mat.run`. Parts are named `<Asset>__<Material>`, there is one GLB per asset, and pivot and anchor notes sit in the manifest's `notes` field.
- **Renders:** `docs/art-revamp2/shots/blender/pass19/`. Each asset has a `<Asset>.png` / `_2.png` sheet and `_beauty.png`. The mock-ups are `mockup_block.png`, `mockup_block_ground.png`, `mockup_deck.png`, `mockup_deck_ground.png`, `mockup_vs_KR1.png` and `caustic_tile_2x2.png`.

## Axes (every piece)
Blender: wall plane at y = 0, OUT = −Y, along = +X, up = +Z.

After the importer's 180° yaw this becomes **Roblox local: OUT of the wall = +Z, along the wall / edge = +X, up = +Y**.

To dress a wall, build a CFrame per wall face:
- LookVector = −(outward normal), so local +Z points out of the wall.
- RightVector = the direction you walk along that wall.

Walk each roof or deck outline so the outside is always on local +Z. Seen from above, that means walking with the building on your left.

## Assets
| Asset | Size (studs, x × up × out) | Tris | Parts | Pivot | Anchors / notes | Tiling |
|---|---|---|---|---|---|---|
| `L2_KR_Quoin_12` | 3.25 × 11.86 × 3.25 | 96 | StoneFace | Outside corner line, strip bottom | The building fills local x ≤ 0, z ≤ 0. Face A (+Z face) runs toward −X; face B (+X face) runs toward −Z. 4 courses of 3 tall: long 2.9 / short 1.8, alternating faces. The long block wraps the corner. 0.35 proud. | Stack every 12; joints land on the 12 grid and the alternation continues. Vertex ramp is nearly flat, so stacked copies match. |
| `L2_KR_Coping_12` | 11.88 × 1.43 × 1.6 | 480 | StoneFace (pink) | Roof edge line (wall plane), top y 0, start end | Spans x 0..12. Roof side runs z −1.2..0, overhang z 0..0.4. Rounded nose with a drip lip; face is 1.4 deep. 4 blocks of 3. Top is flat at y 0, nothing above it. | Butts end to end. StoneFace has no texture joints, so scaling X only stretches the modelled block length (keep 0.85–1.2). |
| `L2_KR_Coping_Corner` | 1.64 × 1.44 × 1.64 | 240 | StoneFace | The corner point at y 0 | Use the frame of the run that **ends** at this corner. It covers x −1.2..0.4 and z −0.4..1.2, mitred. | Each wall run fills its length minus 2.4 (1.2 at each corner). |
| `L2_KR_Window` | 8.8 × 6.0 × 0.85 (0.6 proud) | 140 | StoneFace, Planks, TealWood, Glow | Centre of the opening on the wall plane | Workshop_A window: honey arch surround and sill, cream muntin cross, teal shutters folded open, `__Glow` pane (Neon `#FFC48E`). The surround is 5.0 wide. Goes 0.25 back into the wall. | — |
| `L2_KR_Door` | 7.6 × 10.2 × 1.13 (step 0.8 proud) | 344 | StoneFace, TealWood, Planks, Bronze | Ground under the threshold centre, on the wall plane | Teal double door 4.6 × 7.8 in a 7-voussoir honey arch with keystone. Bronze ring pulls and strap hinges. One stone step 7.6 × 0.45 × 0.8. Doorway starts at y 0.45. | — |
| `L2_KR_LampBracket` | 0.84 × 3.05 × 2.41 | 540 | Bronze | Wall plane at the arm root | Wall plate with 2 rivets, arm with an up-curl tip, C-brace ending in a peel curl, root crest curl. **Hook anchor (Roblox local) = (0, −0.62, 1.95)**: hang `L2_HangingPod` there by its top pivot. Tested at scale 0.55; tags `Sway`, `GlowBreathe`. | — |
| `L2_KR_DeckEdge_12` | 11.96 × 2.32 × 1.42 | 300 | Planks, Bronze | Deck edge line at the deck top, start end | Beam along +X 0..12, 2.2 tall, thickness z 0..1.0 (out). Rounded top edge. Bronze strap plates with one big rivet at x 3 and x 9. | Butts end to end, so straps fall every 6 across pieces. Scale X to fit a side. Planks texture ignores mesh scale. |
| `L2_KR_DeckScroll` | 2.98 × 3.1 × 1.62 | 656 | Planks, Bronze | Where it butts the beam: deck edge line, y 0 | Timber volute that widens out of the beam end: carved spiral rib, bronze boss. Spans x −0.1..3.0, y −3.1..0, z 0..1.0. Symmetric through its thickness. | **Right end:** beam frame, pivot at the beam's end. **Left end:** same mesh yawed 180° about its pivot, then moved 1.0 along the beam's OUT. The side beam's end butts its back face. |
| `L2_KR_PierFoot` | 5.1 × 2.4 × 5.1 | 892 | StoneFace | Ground / waterline centre | Lavender pinwheel course 5.2 across × 1.05, then pink pinwheel course 4.4 × 1.4. Chunky bevels, chipped corners, mauve waterline stain. | The round Bark post (Ø 3.4) starts at y 2.4. |
| `L2_KR_PierCapital` | 5.86 × 3.47 × 5.86 | 548 | Planks, Bark, Bronze | Top centre at the deck underside (y 0; mesh top −0.05) | Four timber knees flaring from the post to r 3.0 (6 across) along ±X / ±Z. Cap block 4.4 × 1.0. Bronze collar with 4 rivets covers the post end. | The post ends at y −3.4. Align the knees with the deck edges. |
| `Skywater_Caustic.png` | 512², RGBA | — | Texture | — | Soft white-aqua (`#E6FFF8`) caustic lines: a warped periodic Voronoi edge network, ~6 % line with a feather, transparent elsewhere. Seam check: left == right and top == bottom, 0/255. | A Roblox `Texture` on the **Top** face of an aqua (`#56CFC8`, SmoothPlastic, not Neon) pool Part. StudsPerTileU/V = 16. Tag `WaterFlow` (slow scroll). |

Every piece is under the 1,200-tri budget. All meshes are closed.

## Placement rules for the Studio dressing script
1. **Roof height.** Put coping y 0 at the roof plane. That is the top of the `L2_Flagstone` slab, or the Part top + 0.05. Never exactly on the Part top, or the two tops z-fight.
   - The slab covers the roof inside the 1.2 coping band.
   - The coping hangs 1.44 below y 0.
2. **Coping per wall.** Corner piece at each wall's end, in that wall's frame. Then `n = max(1, round((L − 2.4) / 12))` runs, each scaled by `(L − 2.4) / (12n)` along local X. The first run's pivot is 1.2 from the wall start.
3. **Quoins.** At every outside corner, in the frame of the wall that ends there (the same frame as the coping corner). Stack upward so the top of the top strip is at the coping underside (y0 − 1.44). The bottom strip may sink below the ground.
4. **Foot course.** `L2_FootSkirt_A`, `round(L / 12)` per wall, scaled along X, pivot at the wall foot.
5. **Windows / door / brackets.** Wall frame, pivots as in the table. Brackets about 6.5 either side of a door, ~9.6 up. A pod hangs on every bracket hook.
6. **Deck edges.** On the deck's four sides:
   - `round(L / 12)` beams per side, scaled along X, top flush with the deck top.
   - Scrolls at both ends of the front and back beams. The side beams butt the scrolls' back faces.
   - The `PierCapital` pivot goes at the deck underside above the post. The `PierFoot` pivot goes at the waterline.

`l2_kr_mockup.py` (`block()` / `deck()`) runs exactly these rules, so read it as the reference implementation.

## Review rounds (mock-up vs KR1)
**Round 1**
- The coping read as a hairline. KR1 has a chunky pink block band.
- The pink stone (coping, pier foot) rendered near-white because the vertex ramp was pinned at lit.
- The caustic net was coarse and heavy, like giraffe tiles.

**Round 2 fixes**
- Coping face is now 1.4 deep, in 4 blocks of 3 with deeper joints.
- New pink stone ramp (`#F4CDBF / #E3AEA4 / #A88AAE`) on the coping and the foot's upper course.
- Caustic: 40 cells, thin bright core, strands fade in and out.
- Pier capital knees made bolder: they flare from low down, are 1.2 thick, and the cap is 4.4.

## Still off (honest)
- **Proportion of the mock-up box, not the trims.** KR1's workshops are about 12–15 tall with windows that fill the wall. On a 35 × 66 box the 5 × 6 window, the door and the brackets look sparse. The dressing script needs more stick-ons per wall, or a window scale up to 1.4 on walls over 20 tall.
- **Pier reads spindly.** KR1's post is a fat square timber with carved swirls, and the edge beam sits straight on it. Our Ø 3.4 round post, 24 tall, under a 16 × 22 deck reads thin. The capital (6 across, per spec) is small under the deck from 30 studs. The kit has no carved swirl grooves on timber (only the Planks/Bark texture grain); the only carving is the volute rib.
- **Colour and light are the Blender lantern rig, not KR1's paintover.** The renders sit cooler and more lavender. The water reads blue-grey rather than KR1's saturated turquoise, and the caustic lines pick up the lavender fill. Judge water colour in Studio.
- The quoins are Workshop honey (orange-honey). KR1's are paler pink-honey. I kept the family colour.
- The window pane sits proud (the house-kit window), not recessed as in KR1. The sill is clamped to 0.6 proud.
- The Planks grain restarts at every 12-stud DeckEdge joint because 12 is not a multiple of 8. The joint bevel hides most of it.
- The DeckScroll left end needs the yaw-180 + 1.0-out rule, because Roblox cannot mirror a MeshPart.

## Pass 22: the pier post KR1 actually shows
Script: `src/art/blender/l2_kr_pierpost.py`. It reuses `l2_kr_util` (the timber finish and `run`) and the `l2_kr_mockup` scene helpers.
- To build one asset, set `L2_ONLY=KR_PierPost_12` (or the foot / capital name).
- `KR22_PART=assets|mockup` limits the run to the assets or the mock-up.

Renders are in `shots/blender/pass22/`: each asset's `<Asset>.png`, `_2.png` and `_beauty.png`, plus **`pier_mockup.png`**. The mock-up is a crop of KR1 next to a 16 × 2 × 22 deck dressed with DeckEdge_12 and DeckScroll. It stands on the foot, two stacked posts and the capital, with the 5-stud dummy on the deck and in the pool.

These three pieces replace `L2_KR_PierFoot` and `L2_KR_PierCapital` and the round Ø 3.4 post for KR1-style piers. The old pieces are still exported.

| Asset | Size (studs, x × up × out) | Tris | Parts | Pivot | Notes |
|---|---|---|---|---|---|
| `L2_KR_PierPost_12` | 5.0 × 12 × 5.0 (strap 5.24) | 868 | Bark, Bronze | Bottom centre | Square Bark post with 0.4 chamfered corners. Each face has a 0.35-deep peel-curl groove: it rises from the bottom edge at x +1.45 and curls into a big swirl (Ø 3.6, 1.4 turns). A tail groove comes in from the top edge at the same x and sweeps back over the swirl, making an S. Bronze strap at y 10.9..11.6 with a rivet on each face. Faces along local ±X / ±Z. Assert: the groove's edge vertices are identical at the bottom and the top, so stacked grooves meet. |
| `L2_KR_PierFoot_5` | 7.3 × 2.6 × 7.3 | 896 | StoneFace | Ground / waterline centre | Lavender pinwheel course 7.4 across (0.05 joints, so 7.3 measured), y 0..1.15. Pink pinwheel course 6.0 across, y 1.1..2.6. Chamfered (0.35), chipped blocks. The post starts at y 2.6. |
| `L2_KR_PierCapital_5` | 8.0 × 3.1 × 8.0 | 536 | Planks, Bark, Bronze | Top centre at the deck underside (y 0; mesh top −0.05) | Four stubby curved timber brackets come out of the post's face centres to r 4.0 (8 across), on a 6.2 cap block. The post stub is 5 × 5. A bronze collar with 4 rivets covers −3.15..−2.35. The post ends at y −3.0. |

**Placement rule (pier):**
1. Put the `L2_KR_PierFoot_5` pivot at the waterline.
2. Stack `L2_KR_PierPost_12` from y 2.6 every 12. Use the same yaw on every module, so the grooves line up.
3. Put the `L2_KR_PierCapital_5` pivot at the deck underside.
4. The post must end inside the capital: deck underside − 3.0 must lie within the top module.
   - Deck underside = 2.6 + 12n + 3.0 for an exact fit, for example 29.6 with n = 2.
   - Otherwise the top module may run up into the capital by up to 2.2 (the collar and cap block hide it).
   - Or scale the top module along y by at most 0.85..1.15.
5. Align the brackets and the post faces with the deck edges, using the same yaw as the deck.

**Still off (pass 22):**
- **Mock-up proportions.** Two modules (24) put the deck 29.6 up, so the post reads tall next to KR1's squat pier. A single module (deck 17.6) matches KR1's proportion better. This is a layout choice.
- **Capital.** The brackets read as blocky corbels rather than KR1's rounded scrolls. Under the deck, the capital is mostly hidden by the DeckEdge beams.
- **Groove shading.** The groove floor gets only the timber AO darkening, so from 30+ studs the carving is subtle. KR1's paint has a darker groove.
