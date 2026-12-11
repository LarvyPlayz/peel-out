# New assets A (pass 11a, agent A): Blender only

Session ended early at the Oracle's request (owner's usage limit). 21 assets are built, exported, previewed and in the montage. Items 11–14 on the brief were **NOT BUILT** (see the end of this file).

- Scripts: `src/art/blender/l2_new_a_util.py` (shared helpers), `l2_new_a_garden.py` (ring), `l2_new_a_green.py` (hedges, planter, sprout, trampoline), `l2_new_a_play.py` (hoop, ring, rung, kick trims, portal, doors), `l2_new_a_lineup.py` (montage). Build one asset with `L2_ONLY=<name without L2_>`.
- GLBs: `assets/export/<Asset>.glb`, split by material as `<Asset>__<Material>` through `l2_mat.run`. Manifest entries are written to the shared `assets/export/manifest.json`, the same way as for every L2 asset.
- Previews: `assets/preview/lobby2/new_a/` and `docs/art-revamp2/shots/blender/pass11a/` (sheet views 1 and 2 with the 5-stud dummy, the lantern-hour beauty, and a close-up for the ring pieces).
- Montage at one common scale: `docs/art-revamp2/shots/blender/pass11a/lineup_new_a.png`. The row order is in `lineup_order.txt`.
- Frames: every single-part asset is modelled in its collision part's local frame (Blender X = part X, Blender Z = part Y up, Blender −Y = part Z). The part's CFrame places it, using the same import convention as the existing L2 assets. The final run of every asset passes its budget. The walkable-top checks (`check_top`, nothing more than 0.15 above the collision top) and the clearance asserts are written into the scripts.

| Asset | Greybox slots covered (JSON name, count) | Exported parts (tris) | Total tris / budget | Materials | Tiling, origin | Purpose |
|---|---|---|---|---|---|---|
| L2_GardenTerrace | GardenTerrace `Terrace` 10.95×7×9 ×10 + 18.2×7×14 ×10 (one sector = one inner + one outer block) | StoneFace 2668, Moss 64 | 2732 / 6000 | StoneFace (stucco, cream coping, lavender foot), Moss joints | **×10**: one 30° sector of the 12-gon annulus (apothem 11 → 34) with its pit wall, flagstones, outer rim down to the floor bottom and a kerb under the hedge line. Origin: GardenFloor centre at its collision bottom (lobby y −11), top at +13. Yaw each copy so its −Y axis points at bearing 7.6 + 30k, skipping −52.4 and −22.4 | Ring terrace you run around the sunk garden |
| L2_GardenBowl | GardenBowl `GardenFloor` cyl 68×6 ×1; Stair_Straight `BowlRamp` wedge 6×7×14.5 ×1; the keyhole edges of the two Terrace pairs and the `PorchLanding` top | StoneFace 7392, Moss 240 | 7632 / 9000 | StoneFace, Moss | One-off. It holds the sunk paved floor, the pit walls of the keyhole, which follow the real block edges (stepped, not radial), the paved landing top and the slabbed ramp with ashlar cheeks. Same origin as the sector; yaw so −Y points at bearing −37.4 | Sunk garden floor and the ramp out of it |
| L2_GardenPorch | GardenTerrace `Porch` 12×7×6.5 ×1; outer skirt of `PorchLanding` 36×7×10 | StoneFace 4852, Moss 8 | 4860 / 6000 | StoneFace, Moss | One-off, same origin and yaw as the bowl. Porch block with cream coping and a corbel, plus the landing's outer rim in the gap | Porch where Bridge_Practice lands |
| L2_Hedge | Hedge 18.46×7×1.5 ×10 | Leaf 1548, Petal 250, Peel 50 | 1848 / 2000 | Leaf, Petal, Peel (blossom centres) | Exact fit. Origin: footprint centre, Z 0 = collision bottom | Colliding leaf wall on the ring's outer rim |
| L2_Hedge_Short | Hedge 10.92×7×1.5 ×2 (porch) | Leaf 1116, Petal 150, Peel 30 | 1296 / 2000 | same | Same as above | Porch-side hedges |
| L2_Hedge_Leaf | Hedge `LeafWall` 8.81×6×1.5 ×3 (Sky Loop) | Leaf 828, Petal 100, Peel 20 | 948 / 2000 | same | Same as above | Sky-islet leaf walls |
| L2_Planter | LookoutPlanter 10×13.5×10 ×1 | StoneFace 1512, Grass 236 | 1748 / 2000 | StoneFace (lavender foot, stucco course, cream coping), Grass | Exact fit. Origin: footprint centre at the collision bottom (−5). The mesh starts at Z 6.5 because the terrace hides the rest. The grass top is flush with the 13.5 top | Lookout you land on; base of the sprout |
| L2_Sprout | Landmark_Sprout stem cyl 30×3 + SproutLeaf 16×3×9 ×1 | Leaf 2328, Peel 340 | 2668 / 4000 | Leaf (stem, leaves, sepals), Peel (cream bud) | Origin at the stem foot (lobby 8.5 = planter top). The leaves span Blender X; yaw that axis onto the SproutLeaf long axis | Garden landmark you can see from afar |
| L2_Trampoline | Trampoline `BouncePad` 10×1.4×10 ×1 | Planks 336, Peel 576, StoneFace 480, Bronze 352, CanvasTeal 144 | 1888 / 2000 | CanvasTeal drum, Planks ring, Peel rope lacing, StoneFace lavender kerb, Bronze cleats | Origin: pad bottom centre (−6.2). Drum top flush at +1.4 | Bounce pad out of the bowl |
| L2_LaunchHoop | Hoop_Launch 10×10×1 trigger ×2 (+ 24 greybox ring cylinders) | CanvasCoral 800, Peel 720, Bronze 180, Planks 88, Bark 88, StoneFace 48 | 1924 / 2000 | CanvasCoral ring, cream Peel wraps (the stripes), Bark/Planks yoke, Bronze clamps, cream crescent | Origin: trigger centre. Opening radius exactly **5.0** (asserted: no vertex inside). Ring lies in XZ, flight along Y | Launch ring of the Sky Loop |
| L2_LaunchHoop_Ribbon | (part of Hoop_Launch) | CanvasCoral 76, CanvasTeal 76, Bronze 200 | 352 / 600 | CanvasCoral, CanvasTeal, Bronze | Separate asset with the same origin as the hoop. It sways about its tie rings at (±1.4, 0, −5.6) | Kite-tail marker that shows wind and direction |
| L2_GrappleRing | GrappleRing (TrainingYard) ×1 + Ring_Cascade (MarketRow) ×1 | Bronze 956, **Glow 400** | 1356 / 2000 | Bronze, Glow | Origin: ring centre = GrapplePoint ball. Ring in the YZ plane as in the greybox; bracket top at +4.0 (top of the chain and hook). **Import `__Glow` as Neon cyan `#5BE7FF`**, not the pod `#FFC48E` | Grapple target |
| L2_BarRung | MonkeyBar `.Bar` cyl 7×0.8 ×6 | Planks 144, Bronze 128 | 272 / 300 | Planks, Bronze collars | Origin: bar centre, axis X, 7 long (rail centre to rail centre); the collars sit just inside the ±3.1 rail faces | Monkey-bar rung in L2_MonkeyBarFrame |
| L2_KickBlockTrim_10x2 | KickBlock_SGA / SGB 10×17×2 ×2 | StoneFace 558 | 558 / 1200 | StoneFace (lavender foot, cream cap) | Origin: footprint centre at the collision bottom (−5). Foot on the terrace (Z 6.6–8.5); cap top flush at 17 | Kick-block dress, faces left bare |
| L2_KickBlockTrim_3x12 | KickBlock_E 3×25×12 ×1 | StoneFace 652 | 652 / 1200 | same | Foot Z 0.6–2.5 (yard ground assumed lobby 0 = Z 1); cap top 25 | same |
| L2_KickBlockTrim_5x6 | KickBlock_Low 5×10×6 ×1 | StoneFace 526 | 526 / 1200 | same | Foot Z 0.6–2.5; cap top 10 | same |
| L2_KickBlockTrim_5x12 | KickBlock_W 5×31×12 ×1 | StoneFace 730 | 730 / 1200 | same | Foot Z 0.6–2.5; cap top 31 | same |
| L2_PortalSwirl | PortalSheet_Practice / _Shop / _Tag 10×12×0.4 ×3 (SmallGate) | **Water 2464** | 2464 / 3000 | Water (Neon) | Arch sheet 10 wide, spring 7, r 5. Origin: bottom centre of the opening (post bottom). Swirl baked in vertex colour. **Carries `Skywater_Flow` (the `Texture` from `pipeline.md` §4, Neon `#7FF0E0`)** | Open portal |
| L2_PortalSwirl_Grand | PortalSheet_Courses 16×17.6×0.4 ×1 (GrandGate) | Water 2464 | 2464 / 3000 | Water | Arch 16 wide, spring 8.8, r 8 above the threshold top (lobby 5.2) = the gate's own arch | Open courses portal |
| L2_GateDoors | same slots as L2_PortalSwirl, closed state | TealWood 496, Bronze 1456 | 1952 / 2000 | TealWood boards, Bronze strap hinges, rivets, ring handles | Same origin and arch as L2_PortalSwirl; both faces dressed | Locked gate |
| L2_GateDoors_Grand | same slot as L2_PortalSwirl_Grand, closed state | TealWood 656, Bronze 1456 | 2112 / 2500 | same | Same origin and arch as L2_PortalSwirl_Grand | Locked Grand Gate |

Rope is `Peel` with the tan rope ramp, as L2_BridgeSpan does. No new material was invented.

## Does not fit / deviations

- **Trampoline:** the pad top is only 0.2 above the bowl floor (pad −4.8, floor −5), so the drawn legs on lavender blocks have no room. I built it as an at-grade drum. The ring lip is +0.1 above the bounce surface and the lavender kerb blocks are bedded in the floor (0.15 lip). Legs need a lower floor or a higher pad.
- **Sprout:** non-colliding over the colliding planter top, so players walk through the stem (dress slot, as the greybox).
- **Hedges:** the leaf wall is within 0.33 of the collision faces. Blossoms poke out up to 0.65 (accents, not wall), and the end leaves run 0.6 past each end so neighbouring chords meet without gaps at the corners of the ring.
- **GardenBowl:** its StoneFace part is 7392 tris, over the 6,000-per-ground-part guideline but under the 18k hard cap. The fix is to split the landing top into its own part, or use larger pit-floor slabs.
- **GardenBowl known artefact:** a few large pink triangles show across the pit floor and the landing slabs in the preview. A face-normal fix-up (`fix_up`) did not remove them. Suspect overlapping or flipped fill faces from `U.flagstones` on the merged convex pieces. Not fixed.
- **Launch hoop:** both hoops float 20+ studs above the deck or roof, so an A-frame down to the ground was not possible. The "A-frame" is a timber yoke above the ring, in its plane and outside the opening, with a cream crescent on the apex. The opening uses radius 5.0 from Config ("crossing ≤ 5 from the centre"). The greybox ring tubes sat at 4.81–5.81.
- **Kick trims, Training Yard:** I assumed the yard ground is at lobby 0, because the blocks are sunk 1. Check against the yard floor before placing.
- **BowlRamp** (slot Stair_Straight) is built into L2_GardenBowl, not into a stair module.
- **GateDoors** sit on the same arch as the portals. Which gates start closed is a game decision.

## NOT BUILT (the next session continues from here)

11. **L2_StairStraight**: slots Stair_Straight `DockStair` 5.5×12×22.6, `StairA` 14×10×24.09, `StairB` 9.5×10.9×38.2. The three slopes differ (28° / 22.5° / 16°), so this needs one parametric generator with three exports. Plan: rise ≈ 1 per step, nosings on the wedge slope, cheeks just outside the width.
12. **L2_BalustradeStraight + L2_BalustradeEnd + L2_BalustradeCoping**: slots Balustrade (≈27 runs, 1.5 × 4.5 or 5 tall, lengths 2.3–49) and SpawnBalustrade `SpawnCoping` 3×7×23.43. Plan: a 4-stud segment scaled ≤ ±12% to fit each run, plus an end pier. `l2_new_a_util.pier()` (the curved balustrade's pier and crescent) is ready. Stair rails (StairA/B_Rail) need a raked variant.
13. **L2_SpawnApron**: slot SpawnTerrace `SpawnApron` 60×8×12 (top lobby 3). Flagstones plus kerb, with eight 16-gon sockets r 3.75 sunk 0.3 for the existing L2_SpawnPad (pads at y 3.2, yaw ±3…21°).
14. **L2_RopeBridgeDeck + L2_RopeBridgePost**: slot RopeBridge deck 6×1×76.89 and rails 1.5×5×76.89 at ±3.75, pitched 8°. Plan: an 11 × 6.99 module with net sides that read as a barrier, and curl-topped end posts.

## Weakest three (honest)

1. **L2_GardenBowl:** the unexplained pink-triangle artefact on its slabs, over the 6k per-part guideline, and the keyhole wall courses only read well from inside the pit. It needs the artefact fixed and one more look against S17 right.
2. **L2_Trampoline:** forced flat by the collision. It reads as a striped mat in a ring, not the kit's standing trampoline. The rope lacing is thin and barely visible.
3. **L2_Sprout:** the silhouette works (twin curled leaves and a cream bud), but the leaves are narrower and flatter than S17 and the stem is a near-uniform column. It needs broader, cupped leaves rising in a V and a stronger twist and taper.

Not checked: no assembled-in-place view against the collision boxes (each piece is checked by asserts only), and nothing in Studio. All agents write the shared manifest the same way, so if two agents export at the same moment one entry can be lost. Re-run a script to restore its entry.
