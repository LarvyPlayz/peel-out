# Oracle review of Blender models, pass 1 → named gaps for the material pass

Reviewed: the seven lineups in `shots/blender/pass1/` and `pass2/`, Heartroot v2 (`pass2/heartroot_a_*`), and the material pilot (`pass4/pilot_*`). Targets are the reviewed paint-overs named per family. Every model keeps its approved silhouette, size, pivot, footprint and name unless a line below says otherwise. Every model gets the material system (`material-pass-guide.md`, `l2_mat.py`) — that is the common gap: **plain single-gradient surfaces where the targets show hand-painted stone, timber, tile, bark and leaf with worn edges and trims**. Lines below are the gaps *beyond* that.

Reference for "done": the pilot assets in `shots/blender/pass4/pilot_lineup.png` (GrandGate, Balustrade, Bollard, LanternPost, PlazaSector_A, House_B). New work must sit beside them as one kit.

## F1 Heartroot — targets `S01_heartroot_kit_r1`, `S02_heartroot_turnaround_r1b`, `K3_grand_gate_r1`, `K1_hero_spawn_r2`, `K8_underside_r1`
- **HR_RootHall_A/B**: roots ~30% too thin and too smooth (target: fat muscular arches, each strand a clear rounded rib with deep grooves between); worn crest walking band barely lighter than the sides; feet lack the mauve drift; too few knots and vines. Collision crests are fixed (`heartroot-collision.json`): thicken downward and sideways only, never above a crest. Material: Bark; vines Leaf; blossoms Peel-family pink.
- **HR_Trunk**: strands read as a smooth cone at the top third; limbs end bluntly under the Peel. Target: braid stays legible to the top; limbs cradle the crown.
- **HR_Stair**: plain ramp of treads. Target (S01_r1 row 3 left, K3_r1): stone treads set between low stone kerbs, a root-curl newel, a landing slab; StoneFace.
- **HR_Cascade (+Water)**: kerbs and slabs are thin plates. Target (K3_r1 foreground): thick chamfered kerb blocks (StoneFace), slab tops with rounded corners, moss in a third of the joints, water as a Neon sheet with a lighter rim line at every stone.
- **HR_Peel**: top view reads as a five-petal flower, not the swirl of S01_r1 row 1; petals too thin at the rim; underside flat lavender. Target: petals overlap in a pinwheel, rim is a thick rolled lip, underside PeelInner with one clear rib per petal; top Peel. Front elevation (approved) must not change.
- **HR_Deck**: fine in shape. Needs Planks boards radiating like S01_r1 row 3, bronze strap + bolt at every post, rail openings at the four arrival bearings in `heartroot-collision.json` (190, 315, 10, 88).
- **HR_Hut**: reads as a tiny stucco box. Target (S01_r1 row 4): timber-framed hut on a small plank platform, wide curled roof with modelled scallops, lantern pods at the corners. Must fit the deck slot in `lobby2-collision.json` (≈ 7 × 8 × 6.5) without scaling in Studio.
- **HR_PodCluster / HangingPod**: caps are plain cones. Target (S09_r1 bottom row): bronze cap with a ring and finial, glass in 6 soft panels; PodCluster leaves still hook-shaped side-on.
- **HR_BananaBunch**: fingers end in dark faceted stubs; soften, keep green.
- **HR_RootCurl**: fine; Bark.

## F2 Buildings — target `S03_houses_kit_r1b` (+ `K4_market_row_r1`, `K5_training_yard_r1`); House_B (pilot) is the built reference
- **House_A**: front mostly hidden by the awning slide; sides and back blank. Make the two visible sides the "front" (door on the side clear of the slide), quoins + base course, two shuttered windows per free wall, flower boxes, vine.
- **House_C**: arched shopfront is a flat inset; target shows a deep modelled arch of voussoirs with a produce counter. Blank back.
- **YardTower**: reads as a house. Target (S03_r1b row 3 left, K5_r1): taller stone tower, honey quoins, one amber band course, open belfry kiosk with a bronze bell-shaped lantern, arched door. The kick face stays dead flat and undressed.
- **Awning_A/B**: poles are plain cylinders; valance flat. Target: timber posts on stone feet, scalloped valance with stitched hem; CanvasCoral / CanvasTeal.
- **MarketStall**: dark, boxy, produce is unreadable lumps. Target (S03_r1b row 3): warm timber frame with curled beam ends, two pods, crates of green bananas and pink fruit.
- **NoticeBoard**: fine in shape; curled roof needs modelled scallops; board face plain cream for the SurfaceGui.
- **SignPost**: fine; bronze chains, curled bracket end thicker.
- All roofs under 14 studs: modelled big scallops (guide). All huts: at least the size House_B's is now.

## F3 Stone kit, rest — targets `S04_stone_kit_r1`, `S05_bridge_slide_kit_r1`; GrandGate etc. (pilot) are the built reference
- **SmallGate**: same crown problem the GrandGate had (horns laid on a block wall): one flowing crown piece, pillowed blocks.
- **GateLantern**: cap is a flat pyramid; target has a curved mauve-bronze cap with finial and four glass panes between timber posts.
- **PlazaSector_B, TerraceSector**: bring to PlazaSector_A's pilot standard (rounded slab corners, 0.3 joints, a third moss).
- **StairArc**: cheek walls are plain blocks; add coping and a curled end bollard each side.
- **SpawnPad**: fine; wedge blocks need pillowing; glow ring recessed.
- **BridgeSpan / BridgePost**: rope is a thin straight rod (target: thick sagging rope with knots at posts); planks identical (vary width/tilt slightly); posts need the cream crescent cap of S05_r1 row 2.
- **ChuteTrough**: plain box. Target (S05_r1 row 1): rounded stone side walls of separate blocks, aqua tile bed with a lighter centre line (Neon `__Water`), timber cradle under it. **ChuteTrestle**: add bronze straps and stone feet. **ChuteEnd**: reads as two separate scrolls; make one curled lip with a sill joining them.
- **CraneArm**: a thin pole. Target (S05_r1 row 3): stout square post (≥ 2 studs) with bands on a stone foot, thick jib with curled ends, diagonal brace, bronze chain eye. Keep the chain eye position.
- **NEW MonkeyBarFrame** (purpose: makes the bar row read as a built thing with a start and an end; without it the bars float): one end frame = two stout posts on stone feet with a curled cream cap and a cross beam, sized to the bar row in `lobby2-collision.json`; plus a side rail segment. Target S05_r1 row 4.

## F4 Nature — targets `S06_foliage_kit_r1`, `S07_rock_island_kit_r1`, `K8_underside_r1`
- **All leaves**: thin, flat and spiky. Target: thick leaves with a carved centre vein, a lighter rim and rounded tips; Leaf material.
- **LeafPlant_A/B**: the hero foreground plant; currently a spiky rosette. Target (S06_r1 row 2 left): 5–7 broad blades that arch out and end in a full curl. B must be modelled at its own proportions, not a squashed A.
- **Bush_A/B**: read as a few flat leaves on a dark lump. Target (row 4): a dome of many small overlapping leaves with 3–5 blossoms (cream centres).
- **Vine**: a bare brown stick. Target (row 3 right): a curled woody stem with strings of small leaves hanging from it.
- **Blossom**: boxy petals; five rounded petals, cream centre.
- **Palm_A/B, Tree_A/B, PottedPlant, FlowerBed, GrassTuft**: shapes fine; apply the leaf fix; trunks Bark; pots a clay tint of StoneFace; trough StoneFace.
- **Boulder_A/B/C, FloatRock, IslandSkirt_A/B, IsletBody**: rock is a saturated flat purple with hard facets. Target (S07_r1): mauve-pink strata with lighter top edges and darker undercuts (Rock material), grass tongues thick with rounded ends (Grass), hanging root curls in Bark.
- **IslandKeel**: REBUILD. It is a flat disc with a few thin roots. Target (K8_r1, S07_r1 row 3): a deep tapering mauve keel wrapped by 5–6 giant cream-peach root ribbons (Peel outside, PeelInner on their inner faces) that spiral down and end in big curls, lantern pods on chains, vine curtains at the rim. Up to 18k tris.
- **HighIslet, RopeBridgeFar, FallSheet**: shapes fine; FallSheet gets three lighter vertical ribs and a flared foot.

## F5 Sky, props, meld kit — targets `S08_sky_kit_r1`, `S09_props_kit_r1`, `S15_meld_kit`
- **Cloud_A/B/C, CloudFloor**: visibly faceted low-poly balls; Cloud_B egg-shaped. Target (S08_r1 row 1): smooth soft lobes, flat base, one big curled wisp; smooth shading; blush on the sun side, lavender underside. No texture (vertex colour only, plain SmoothPlastic).
- **FarIsle_A/B**: toy-like cone with a blue strip. Target (S08_r1 row 2): strata keel, lumpy garden top, a waterfall with a misty foot; will be tinted pale lavender in Studio.
- **Kite_A/B**: fine; ribbon thicker at the root.
- **Crate / CrateStack**: fine; Planks + bronze corner studs. **Barrel**: staves and two bands modelled, not painted. **Pot_A/B**: lip thicker, clay tint, a chipped rim. **Sack**: reads as an origami lump; target is a soft sack with a tied neck and stitched seam (CanvasCoral neutral tint or plain cloth). **Basket**: weave rows modelled as rings; bananas green and rounded. **Bench**: armrest scrolls are flat chamfered blocks; swept tapering scrolls in StoneFace with Planks seat. **Cart**: wheels thin; produce as rounded crates. **Windsock**: fine; CanvasCoral; crescent finial. **Bunting**: fine.
- **NEW meld kit** (purpose and list in `purpose.md` / `assets.md` §E, target `S15_meld_kit`): FootSkirt_A (straight) and _B (corner), MossPatch_A/B/C, RootOver_A/B, ChannelKerb straight/curve/end, PavingEdge, GrassSkirt, RubbleCluster, VineDrape_A/B, TrimCourse. Each must sit flush against a wall/floor (flat back and/or flat bottom), ≤ the budgets in assets.md, and be shown in use on a pilot wall + paving corner in the review render.
