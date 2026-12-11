# New assets B (pass 11b): Kite Pier, Lantern Wharf, deck kit

Built by agent B in headless Blender on 2026-12-11. Nothing shared was edited: no common/l2_mat/l2_blossom/l2_* file was touched, and lineup.py and the compare scripts were not run.

- **Scripts:** `src/art/blender/l2_new_b_{util,timber,workshops,shophouse,masts,deck,lineup}.py`
- **GLBs:** `assets/export/<Asset>.glb`, split as `<Asset>__<Material>` (+ `__Glow`) through `l2_mat.run`. Manifest entries are written by `l2_mat.run`.
- **Previews:** `assets/preview/lobby2/new_b/`, copied to `docs/art-revamp2/shots/blender/pass11b/`. Each asset has a sheet view, a second view and a beauty render.
- **Montage:** `docs/art-revamp2/shots/blender/pass11b/lineup_new_b.png`. All assets are at one scale, with L2_House_A on the far left.
- **Lantern hooks:** `docs/art-revamp2/lantern-hooks-new.json`. It holds L2_Workshop_A/B (door, runway), L2_ShopHouse (door) and L2_LanternMast (6 entries marked `baked: true`). `lantern-hooks.json` was not written.
- **Final run:** every asset passed without `L2DEV` (budget asserts on). The route keep-clear checks are listed under "Collision checks" below.

## Assets

Coordinates: Blender X = Roblox x, Blender Y = −Roblox z, Blender Z = up. Triangle counts are main + Sway where both exist.

| Asset | Greybox slots covered (JSON name, count) | Exported parts | Tris / budget | Materials | Tiling / origin | Purpose in game |
|---|---|---|---|---|---|---|
| **L2_Workshop_A** | Workshop `W2_Body` + WorkshopRoof `W2_Roof` (1) | __Stucco, __StoneFace, __Planks, __Bark, __Bronze, __TealWood, __CanvasCoral, __CanvasTeal, __Peel, __Leaf, __Petal, __Glow | 5,626 / 6,000 | Stucco, StoneFace, Planks, Bark, Bronze, TealWood, CanvasCoral, CanvasTeal, Peel, Leaf, Petal | Origin at the body-footprint centre at the pier-ground top (Roblox y 2). The collision body runs 6 studs lower (buried). Roof top Z 20 = y 22, flagstones ≤ +0.1. Yaw 0. | 44 × 12 kite workshop. Its south front carries the Ledge_1–3 climb (kept clear), with the parapet open over Ledge_3 as the roof entry. Long eave beam with scroll curl and bronze straps, teal double door, kites, cloth-roll rack, vines. |
| **L2_Workshop_B** | Workshop `W1_Body` + WorkshopRoof `W1_Roof`, including its 19-stud runway over PierDeck (1) | as A | 5,498 / 6,000 | as A | Origin at the W1 body-footprint centre at y 2. The runway runs Blender Y −9.75 → −28.75 (Roblox z −51 → −32), roof top Z 18 = y 20. | 12 × 19.5 workshop whose roof continues as a covered timber-trestle runway over the pier. Trestle posts stand on the deck edge line, outside the 12-wide walk (x ±6.1–7.6). Runway end is open (launch hoop kept clear). Back parapet is open where the monkey bars drop in. |
| **L2_ShopHouse** | ShopHouse `ShopHouse` + `ShopRoof` (1) | __Stucco, __StoneFace, __Planks, __Bark, __Bronze, __TealWood, __CanvasCoral, __Peel, __Leaf, __Petal, __Glow | 5,460 / 6,000 | as above, no CanvasTeal | Origin at the body-footprint centre at the wharf top (y 6). The front faces **Blender +Y = Roblox local −Z** (toward the wharf centre and the bridge). It was turned in the build, so it needs no extra yaw. | Wharf shop: coral scallop roof with the big cream curl ridge and eave curls, striped coral awning over a lit arched shop window, flower box, teal door with lantern hook, blank sign board on a curled bracket with bronze chains, gable vent windows. |
| **L2_KiteMast** + **L2_KiteMast_Sway** | Landmark_KiteMast, 34-stud one at (146, −66) (1 of 2) | main: __Planks, __Bark, __Peel, __Bronze, __StoneFace. Sway: __CanvasCoral, __CanvasTeal, __Peel, __Planks, __Bronze | 1,242 + 656 = 1,898 / 2,500 | Bark, Planks, Bronze, StoneFace, Peel, CanvasCoral, CanvasTeal | Origin on the mast axis at the ground (y 2). The Sway asset has the same pivot, so place both at one CFrame. Windsock hinge (2.5, 32.4, 0) Roblox local, swivelling about the mast axis. Kites swing about the cleats (2.9 / 3.4, 26.9, 0). | Kite Pier landmark: tapering mast, bronze bands, curled yard arm, cream peel finial, big striped windsock, two kites on rope lines. |
| **L2_KiteMast_28** + **_28_Sway** | Landmark_KiteMast, 28-stud one at (154, −78) (1 of 2) | as above | 1,242 + 656 / 2,500 | as above | Same rules as the 34-stud mast. Windsock hinge (2.5, 26.4, 0). | Same piece at 28 studs. |
| **L2_LanternMast** | Landmark_LanternMast (1) | __Planks, __Bark, __Peel, __Bronze, __StoneFace, __Glow | 2,242 / 2,500 | Bark, Planks, Bronze, StoneFace, Peel | Origin on the mast axis at the wharf top (y 6). The mast runs 30 studs with the finial to about 32.5. | Lantern Wharf landmark: three tiers of curled arms, turned X / Y / X, carrying six baked bronze-capped lantern pods (glass is __Glow). Hook positions are in lantern-hooks-new.json for PointLights, or for a swap to swinging pods. |
| **L2_SkyMast** + **L2_SkyMast_Sway** | Landmark_SkyMast (1) | main: __Bark, __Peel, __Bronze, __StoneFace. Sway: __CanvasCoral, __CanvasTeal, __Bronze | 1,402 + 384 = 1,786 / 2,500 | as above | Origin on the mast axis at the islet top (y 46). Pennant sway point is (0, 16.1, 0) Roblox local. | Sky-islet landmark: 16-stud mast crowned by an open four-petal cream peel scroll, with three long coral/teal pennants as the Sway part. |
| **L2_DeckStraight** | PierDeck `PierDeck` 12 × 54 (1) | __Planks, __Bark, __Bronze, __StoneFace | 424 / 2,000 | Planks, Bark, Bronze, StoneFace | 12 × 9 bay. **PierDeck = 6 bays** along Y, centres at z −47.5, −38.5 … −2.5. Origin at the bay centre at the collision bottom. Deck top Z 2 is flush. A trestle bent at mid-bay hangs 6 below with stone feet. | Pier deck over the cloud. |
| **L2_DeckStraight_W10** | Boardwalk `Boardwalk` 10 × 32.97 (1) | as above | 424 / 2,000 | as above | 10 × 8.2425 bay. **Boardwalk = 4 bays**, each placed with the Boardwalk CFrame along its slope. Its legs lean 8.6° with the slope. | Lower boardwalk from the dock to the Promenade. |
| **L2_DeckStraight_W16** | WharfDock `Dock` 16 × 26 (1) | as above | 596 / 2,000 | as above | 16 × 8.667 bay with three legs. **WharfDock = 3 bays**. | Lower dock (slide and stair landing). |
| **L2_DeckEdgeBeam** | open deck edges of the three slots above | __Planks, __Bronze | 140 / 1,200 | Planks, Bronze | 9-long fascia along Y. X 0 = the deck edge, with the beam outside toward +X (mirror with yaw 180 for the other side). Z 0 = collision bottom, top flush at 2. Tiles 1:1 on PierDeck (2 × 6). On the 8.24 / 8.67 bays, scale Size Y by 0.916 / 0.963. | Chunky edge trim so no deck edge is a bare slab. |
| **L2_DeckRail** | `BoardwalkRail` ×2 (33.33, 17.73) and future pier/dock rails | __Planks, __Bark, __Bronze | 160 / 1,200 | Planks, Bark, Bronze | 9-long module with posts at Y −3.9 / +0.6, 4.5 apart, so runs continue. Origin at the rail-line centre (1.5-wide footprint just outside the deck edge). Z 0 = deck top, rail top 3.5. BoardwalkRail 33.33 ≈ 4 × 8.33 (scale Y 0.926), 17.73 ≈ 2 × 8.87 (0.985). | Solid timber rail with a narrow, chamfered-round top rail (does not read as walkable) and a mid rail. |
| **L2_DeckRailEnd** | end of every rail run | __Planks, __Bark, __Peel, __Bronze | 200 / 600 | as above | Post axis, Z 0 = deck top. Put one at the open end of each run. | Last post of a run, with a cream crescent finial. |
| **L2_RestPlatform** | RestPlatform `BridgeRest_Tag`, `BridgeRest_Shop`, `BridgeRest_Practice` (3) | __Planks, __Bark, __Peel, __Bronze, __StoneFace, __Glow | 1,990 / 2,000 | Planks, Bark, Bronze, StoneFace, Peel | Origin at the footprint centre at the collision bottom; deck top Z 2. The bridges land on ±Y (= Roblox local ±Z, checked for all three). Rails sit on ±X, outside the 12 × 12 walk. The lantern post is on the +X/+Y corner. | Mid-bridge rest pause: plank platform on two bents, fascia all round, rails with crescent end posts, a seated lantern (glass __Glow). |

Material check: only names from `materials.json` were used, and no material was invented. Gold/yellow was not used anywhere: pods are POD_GLASS cream/peach and bronze is the S13 brown bronze.

## Collision checks (built into the scripts)

- **Workshop_A:** `check_terrace` is 0. Nothing intrudes into the standing room over Ledge_1–3 or the HandCart (`A_CLEAR`). To keep that room clear:
  - the front eave beam ends in a bronze cap, not a scroll, before Ledge_3;
  - the front window over the cart has no flower box;
  - the vine was moved off the cart.
- **Workshop_B:** `check_terrace` is 0. The runway top, the pier deck under the runway (x ±6, 0–7.5 above the deck) and the launch-hoop ring at z −29.5 are all clear.
- **Rest platform:** the 12 × 12 walk is clear from 2.15 to 9.5 above.
- **Deck bays:** each bay's walk is clear from 2.15 to 9.5 above.

## Not built / does not fit

- **NOT BUILT: L2_PromenadeLane and L2_PromenadeSkirt.** They were stopped at the Oracle's wrap-up call and not started. The numbers worked out for the next session:
  - **Lane:** `Promenade_Deck` Lane ×9, 6° segments about the plaza centre (0, 0), r 69.5–84, top y −10. The segments run θ 141 … −171 (from +x toward +z), so the lane is 54°; a full circle would take 60. Each Lane part's local +Z points at the centre, so in Blender the centre of curvature is (0, −76.75) from the segment origin and the outer edge is at +Y.
  - **Outer balustrade:** collision Balustrade 8.31 × 4.5 × 1.5 at r 84–85.5, 3.5 above the lane, 6 pieces over θ 137.8–169.2 (5 lane segments) plus short pieces at 175.1 and −168.6. There is a 15-long end wall at −167.4, r 78.
  - **Skirt:** `Promenade_Skirt` ×9 at r 66–70.5, y −10.5 to −5.9, plus one 15.15 × 5.6 piece at θ 132 by StairA. That is 11 placements, so the Skirt budget is ≤ 1,200.
  - The `StairB_Foot` landing (9 × 12.25, rectangular) also needs covering.
- **Workshop A/B naming:** I mapped them by the runway rule in the brief. **A = W2** (44 × 12, no extension) and **B = W1** (the one whose roof has the runway), not by the W1/W2 numbering.
- **Workshop parapets:** neither workshop roof has parapet collision in the JSON. They carry the house kit's visual coping (cornice plus 1.5-high blocks outside the walkable footprint), as the houses do. It is open over the Ledge_3 entry (A), at the monkey-bar drop (B) and at the runway end.
- **ShopRoof:** the slab collision (18 × 14, y 18–20) is "not a surface". Its outer rim, about 1.2 high at the eaves, is not fully wrapped by the pitched roof at the four eave corners, which is invisible and unreachable.
- **BoardwalkRail height:** the collision rises about 4.1 above the walk; the visual rail is 3.5 as briefed, leaving about 0.6 of invisible top. The collision top is also 1.5 wide and flat, while the visual top is narrow and round.
- **Boardwalk legs:** the bays sit on the sloped Boardwalk CFrame, so their legs lean 8.6°.
- **Workshop_B runway posts:** they stand on the PierDeck edge line (x ±6.1–7.6), the same line a pier rail would use. Rails should butt into the posts.
- **Lantern mast pods:** they are baked, as the brief asked for __Glow glass. They do not sway. If they should, hang L2_HangingPod at the hooks and drop the glass.

## My three weakest pieces (honest)

1. **L2_KiteMast / _28 (+ Sway).** The kites are small against a 34-stud mast and the lines are thin, so from 200 studs it reads as "mast + windsock" more than "kite mast". The CanvasCoral stripes on the diamond kites are busy. Next: kites about 1.5× larger flying higher, fewer stripes (CanvasTeal halves), thicker line catenaries.
2. **Deck bays (L2_DeckStraight / W10 / W16).** At 424–596 tris they are clean but plain: a flat plank slab, one bent, no modelled board ends or nail strips. They rely on the Planks texture, whose boards run across the deck (fine for a pier). Next: proud cross-board ends at the slab edge, a second brace, and moss/foot stain on the feet.
3. **L2_SkyMast crown.** The four peel petals read as ram horns more than an open peel scroll, and the petal facing the camera droops over the mast. Next: flatter, wider petals (PeelInner on the inner face) opening upward before they roll, and pennants tied higher so they stream clear of the crown.
