# Lobby2 asset list (v1)

Sizes in studs W×H×D. Pivot bottom-centre unless noted. One mesh object per asset, coloured by vertex colours (`common.paint`); optional extra objects only for glow (`<Name>_Glow`, becomes Neon) and water (`<Name>_Water`). Every asset obeys docs/art-revamp2/style.md §9.

## A — Heartroot (hero) · sheet S1
| Asset | Size | Tris ≤ | Notes |
|---|---|---|---|
| `HR_RootHall` | 70×30×70 | 12000 | The braid: 4–5 massive roots standing as arches, merging at Y 24; open hall beneath (14-wide N–S path, clear 12); walkable-looking tops; knots, vines; root feet curl into the paving. Must wrap the collision boxes in lobby2-build-notes.md |
| `HR_Trunk` | 26×30×26 | 4000 | Braided upper trunk Y 24…54 above the deck, leaning 3° |
| `HR_Peel` | 120×40×120 | 5000 | The Great Peel: 5 thick cream petals splayed open, curled tips, soft inner glow at the centre (`_Glow` core). Sits at Y 50 |
| `HR_Stair` | 34×27×10 | 1500 | Stone stair riding the SW root, curled newel, matches the collision ramp |
| `HR_Deck` | 40×7×40 | 3000 | 270° timber ring deck r 8…19, plank top, chunky rail with curled posts, brackets |
| `HR_Hut` | 12×14×10 | 1800 | Treehouse hut on the deck, curled coral roof, `_Glow` windows |
| `HR_RootCurl` | 8×6×4 | 500 | Curled root tip poking from paving / rock |
| `HR_PodCluster` | 4×12×4 | 700 | Vine + 3 lantern-pods (`_Glow`) with timber caps. Pivot top |
| `HR_BananaBunch` | 5×8×5 | 700 | Big green bunch on a stalk. Pivot top |
| `HR_Cascade` | 56×4×36 | 2500 | Skywater terraces dress: the stepping slabs' chamfered stone tops and sides + `_Water` sheet and short falls (`_Glow`) |

## B — Architecture · sheets S2, S3
| Asset | Size | Tris ≤ | Notes |
|---|---|---|---|
| `House_A` | 20×26×22 | 3000 | Body to flat roof Y 18 + coping; curled coral porch roof, roof hut with curled roof; door, 3 shuttered windows, flower boxes; `_Glow` panes |
| `House_B` | 20×32×24 | 3000 | Flat roof Y 24; balcony, corner ashlar, chimney with curl cap |
| `House_C` | 20×20×20 | 2600 | Flat roof Y 14; big arched shopfront |
| `YardTower` | 20×30×20 | 3000 | Flat roof Y 22; curled-roof kiosk on one corner; no dress on the kick faces |
| `Awning_A/B` | 9×3×5 | 300 | Canvas, scalloped edge; coral/cream and teal/cream stripes. Pivot wall edge |
| `MarketStall` | 10×9×6 | 1200 | Timber frame, canvas roof with curled tips, crates of green/pink produce |
| `GrandGate` | 32×32×8 | 3000 | Opening 16×18; honey ashlar, two crescent horns curling up and in; keystone pod `_Glow` |
| `SmallGate` | 17×17×5 | 1800 | Opening 10×12; same family, simpler |
| `PlazaSector` | 70×0.6×70 | 2000 | 60° sector of the r 70 disc: big irregular flagstones with chamfered joints, slab-to-slab tint variation, channel groove. Pivot disc centre, top at Y 0 |
| `TerraceSector` | — | 1500 | Same for the two lobes (r 30 half-disc) |
| `StairArc` | 40×3×6 | 600 | 3-step curved stair block with curled end bollards |
| `RimKerb` | 37×2×3 | 500 | 30° arc of the r 70 rim: low kerb stones + one curled bollard |
| `SpawnPad` | 7×0.7×7 | 400 | Stone disc, peel-curl glyph, `_Glow` ring |
| `LanternPost` | 4×13×4 | 900 | Timber post, curled arm, hanging pod `_Glow` |
| `BridgePost` | 1.6×5×1.6 | 300 | Curled-top rope post |
| `ChuteEnd` | 9×4×4 | 300 | Curled lip cap for the slide |
| `CraneArm` | 12×16×3 | 700 | Timber crane dress for `Kit.grapple` |
| `SignPost` | 5×9×1.5 | 500 | Curled bracket + hanging board (text by SurfaceGui) |
| `NoticeBoard` | 10×9×2 | 600 | Leaderboard frame with small curled roof |

## C — Nature · sheets S4, S5
| Asset | Size | Tris ≤ | Notes |
|---|---|---|---|
| `Palm_A/B` | 14×20×14 | 1200 | Banana palm, ringed trunk leaning, 6–7 broad leaves with curled tips, green bunch |
| `Tree_A/B` | 13×17×13 | 1000 | 4–5 broad faceted lobes, visible branch fork |
| `Bush_A/B` | 6×4×5 | 400 | 3 lobes, a few pink blossoms |
| `FlowerBed` | 8×2.5×4 | 500 | Stone trough, pink blossoms, leaves |
| `LeafPlant` | 6×5×6 | 400 | Rosette of giant curled leaves |
| `GrassTuft` | 2×1.5×2 | 80 | 5 blades |
| `Vine` | 2×10×1 | 200 | Hanging, 6 leaves, curl end. Pivot top |
| `Boulder_A/B/C` | 6…10 | 400 | Strata bands, mossy top |
| `FloatRock` | 12×14×12 | 900 | Flat grass top r 5, tapering strata, hanging root curls |
| `IslandSkirt` | 37×24×10 | 1200 | 30° rim module for r 70: grass lip, 3 strata bands, taper. Pivot top back |
| `IslandKeel` | 140×90×140 | 6000 | Tapering underside; giant roots wrapping it (`_Glow` veins, cream) |
| `IsletBody` | 32×38×32 | 2000 | Whole small islet r 14–16: lip + keel + roots. Pivot top centre |
| `FallSheet` | 3×44×1.5 | 200 | Waterfall ribbon, flared foot (`_Glow` whole) |

## D — Sky and props · sheets S6, S7
| Asset | Size | Tris ≤ | Notes |
|---|---|---|---|
| `Cloud_A/B/C` | 120×34×80 / 80×40×60 / 160×30×90 | 900 | Flat bottom, 3–5 broad lobes, one curled wisp; blush on sun side baked in |
| `CloudWisp` | 40×8×12 | 200 | Lone curl |
| `FarIsle_A/B` | 90×110×90 | 800 | Silhouette isle: keel, tree lump, one fall |
| `Kite` | 5×14×1 | 300 | Diamond + long curled ribbon tail, coral or teal |
| `Windsock` | 3×12×7 | 400 | Pole, striped sock, curl |
| `Bunting` | 10×1.6×0.2 | 120 | 7 flags coral/teal/canvas on a sagging cord |
| `Crate`, `Barrel`, `Pot_A/B`, `Sack` | 3…4 | 300 | Chunky, bevelled |
| `Bench` | 7×3.5×2.5 | 400 | Curled armrests |
| `Cart` | 9×7×5 | 900 | Hand cart with produce (green, pink, coral) |

## Gameplay readables · sheet S8 (existing kit, shown for consistency)
Kick wall (flat cream + amber band), trampoline (blue), grapple ring (brass ring, cyan glow), monkey bars, slide (aqua tile), checkpoint medallion, golden banana (the only gold).

## VFX · sheet S9
Skywater channel glow, fall + mist, portal sheet swirl, seed-motes, leaf flutter, pod glow pool, banana sparkle.

## E — Meld kit (pieces whose only job is to make surfaces connect) · sheet S15
| Asset | Size | Tris ≤ | Notes |
|---|---|---|---|
| `L2_FootSkirt_A/B` | 12×2×2 | 250 | Ground-to-wall meld: a run of half-buried stones, grass tufts and a mauve stain wedge that sits where any wall meets paving. Straight and corner |
| `L2_MossPatch_A/B/C` | 4…8 flat | 60 | Thick moss/grass pad that laps over stone edges and joints (mesh, not decal, so it works on phones) |
| `L2_WearDecal_*` | — | — | Texture decals: mauve foot-stain, edge chips, skywater damp line, soot under lanterns |
| `L2_RootOver_A/B` | 10×3×4 | 400 | Root that crawls over a kerb or wall base, ending in a curl: ties the tree to the architecture |
| `L2_ChannelKerb` | 8×1×1.2 | 150 | Stone kerb strip edging every skywater channel; straight, curve, end |
| `L2_PavingEdge` | 10×0.6×3 | 200 | Broken flagstone edge where paving gives way to grass |
| `L2_GrassSkirt` | 10×1.5×2 | 200 | Grass tongues that drape over any top edge of rock |
| `L2_RubbleCluster` | 4×2×3 | 200 | Three small chamfered stones + tuft, for corners and stair feet |
| `L2_VineDrape_A/B` | 6×8×1 | 300 | Vine that hangs over a wall top or balustrade |
| `L2_TrimCourse` | 12×1×0.6 | 120 | Honey-ashlar band course to cap any wall base or split a tall wall |

## F — Coverage audit

Generated by `python src/art/coverage_audit.py` from `lobby2-collision.json` (checksum 503891245, 529 pieces in 86 slots). Owner rule: nothing in the final map is bare greybox or untextured. **NEW** = no approved art covers it: it needs a reference (kit sheet / turnaround from the approved refs), a Blender model and textures through the normal loop. **PENDING** = art exists but is not accepted yet.

Totals: NEW 39, PENDING 14, OK 33

| Status | Greybox slot | Pieces | Covered by |
|---|---|---|---|
| **NEW** | `Balustrade` | 27 | straight balustrade module + walkable 3-wide coping (L2_Balustrade is the r 70 curve) |
| **NEW** | `Boardwalk` | 1 | plank deck kit (straight deck module, platform, edge beam) |
| **NEW** | `GardenBowl` | 1 | Sprout Garden set: bowl + terrace ground, hedge segment, planter, giant sprout |
| **NEW** | `GardenTerrace` | 22 | Sprout Garden set: bowl + terrace ground, hedge segment, planter, giant sprout |
| **NEW** | `GrappleRing` | 10 | ring: dark bronze with a cyan band, chunky chain (old GrappleRing mesh is brass) |
| **NEW** | `Hedge` | 15 | Sprout Garden set: bowl + terrace ground, hedge segment, planter, giant sprout |
| **NEW** | `Hoop_Launch` | 26 | launch hoop with kite-tail marker |
| **NEW** | `Hurdle` | 3 | lap obstacles and wall ledge |
| **NEW** | `KickBlock` | 4 | kick block: Stucco MaterialVariant on the part + amber stripe; NO mesh over the kick faces. Base/cap trim piece missing |
| **NEW** | `KickBlock_E` | 2 | kick block: Stucco MaterialVariant on the part + amber stripe; NO mesh over the kick faces. Base/cap trim piece missing |
| **NEW** | `KickBlock_Low` | 2 | kick block: Stucco MaterialVariant on the part + amber stripe; NO mesh over the kick faces. Base/cap trim piece missing |
| **NEW** | `KickBlock_W` | 2 | kick block: Stucco MaterialVariant on the part + amber stripe; NO mesh over the kick faces. Base/cap trim piece missing |
| **NEW** | `Landmark_KiteMast` | 4 | landmark masts: kite mast, lantern mast, sky mast |
| **NEW** | `Landmark_LanternMast` | 2 | landmark masts: kite mast, lantern mast, sky mast |
| **NEW** | `Landmark_SkyMast` | 2 | landmark masts: kite mast, lantern mast, sky mast |
| **NEW** | `Landmark_Sprout` | 2 | Sprout Garden set: bowl + terrace ground, hedge segment, planter, giant sprout |
| **NEW** | `Ledge` | 3 | lap obstacles and wall ledge |
| **NEW** | `LookoutPlanter` | 1 | Sprout Garden set: bowl + terrace ground, hedge segment, planter, giant sprout |
| **NEW** | `MarketStall` | 1 | flat-roofed stall you can run over (L2_MarketStall has an open canopy) |
| **NEW** | `MonkeyBar` | 28 | L2_MonkeyBarFrame / Rail exist; the rungs need a turned timber + bronze bar |
| **NEW** | `PierDeck` | 1 | plank deck kit (straight deck module, platform, edge beam) |
| **NEW** | `PortalSheet_Courses` | 1 | portal sheet: Neon + Skywater_Flow texture; swirl look not designed |
| **NEW** | `PortalSheet_Practice` | 1 | portal sheet: Neon + Skywater_Flow texture; swirl look not designed |
| **NEW** | `PortalSheet_Shop` | 1 | portal sheet: Neon + Skywater_Flow texture; swirl look not designed |
| **NEW** | `PortalSheet_Tag` | 1 | portal sheet: Neon + Skywater_Flow texture; swirl look not designed |
| **NEW** | `Promenade_Deck` | 10 | promenade lane segment + retaining skirt |
| **NEW** | `Promenade_Skirt` | 10 | promenade lane segment + retaining skirt |
| **NEW** | `RestPlatform` | 3 | plank deck kit (straight deck module, platform, edge beam) |
| **NEW** | `Ring_Cascade` | 11 | ring: dark bronze with a cyan band, chunky chain (old GrappleRing mesh is brass) |
| **NEW** | `RopeBridge` | 3 | playable rope bridge 6 × 46 (L2_RopeBridgeFar is far scenery only) |
| **NEW** | `ShopHouse` | 2 | district buildings: long-eaved workshop (2 sizes), small shop house |
| **NEW** | `SlideBeam` | 1 | lap obstacles and wall ledge |
| **NEW** | `SpawnBalustrade` | 1 | straight balustrade module + walkable 3-wide coping (L2_Balustrade is the r 70 curve) |
| **NEW** | `SpawnTerrace` | 1 | spawn apron is now a 60×12 rectangle: L2_TerraceSector (half-disc) does not fit it |
| **NEW** | `Stair_Straight` | 4 | straight stair module (L2_StairArc fits the spawn ramp only) |
| **NEW** | `Trampoline` | 6 | trampoline in the lobby's language (the old Trampoline mesh is the previous kit) |
| **NEW** | `WharfDock` | 1 | plank deck kit (straight deck module, platform, edge beam) |
| **NEW** | `Workshop` | 2 | district buildings: long-eaved workshop (2 sizes), small shop house |
| **NEW** | `WorkshopRoof` | 2 | district buildings: long-eaved workshop (2 sizes), small shop house |
| **PENDING** | `Cascade` | 28 | L2_HR_Cascade (+ water) |
| **PENDING** | `RootNE` | 26 | L2_HR_RootHall_A/B, L2_HR_Trunk, L2_HR_Stair (Heartroot) |
| **PENDING** | `RootNW` | 29 | L2_HR_RootHall_A/B, L2_HR_Trunk, L2_HR_Stair (Heartroot) |
| **PENDING** | `RootSE` | 28 | L2_HR_RootHall_A/B, L2_HR_Trunk, L2_HR_Stair (Heartroot) |
| **PENDING** | `RootSW` | 9 | L2_HR_RootHall_A/B, L2_HR_Trunk, L2_HR_Stair (Heartroot) |
| **PENDING** | `RootStair` | 16 | L2_HR_RootHall_A/B, L2_HR_Trunk, L2_HR_Stair (Heartroot) |
| **PENDING** | `Secondary_1_Leg` | 1 | L2_HR_RootHall_A/B, L2_HR_Trunk, L2_HR_Stair (Heartroot) |
| **PENDING** | `Secondary_2_Leg` | 1 | L2_HR_RootHall_A/B, L2_HR_Trunk, L2_HR_Stair (Heartroot) |
| **PENDING** | `Secondary_3_Leg` | 1 | L2_HR_RootHall_A/B, L2_HR_Trunk, L2_HR_Stair (Heartroot) |
| **PENDING** | `Secondary_4_Leg` | 1 | L2_HR_RootHall_A/B, L2_HR_Trunk, L2_HR_Stair (Heartroot) |
| **PENDING** | `Secondary_5_Leg` | 1 | L2_HR_RootHall_A/B, L2_HR_Trunk, L2_HR_Stair (Heartroot) |
| **PENDING** | `Secondary_6_Leg` | 1 | L2_HR_RootHall_A/B, L2_HR_Trunk, L2_HR_Stair (Heartroot) |
| **PENDING** | `Trunk` | 2 | L2_HR_RootHall_A/B, L2_HR_Trunk, L2_HR_Stair (Heartroot) |
| **PENDING** | `VaultBoss` | 1 | L2_HR_RootHall_A/B, L2_HR_Trunk, L2_HR_Stair (Heartroot) |
| **OK** | `Awning_A` | 2 | L2_Awning_A/B |
| **OK** | `Awning_B` | 1 | L2_Awning_A/B |
| **OK** | `Banana` | 36 | GoldenBanana (existing, kept) |
| **OK** | `Bridge_Practice` | 2 | L2_BridgeSpan (16-long spans), L2_BridgePost |
| **OK** | `Bridge_Rail` | 16 | L2_BridgeSpan (16-long spans), L2_BridgePost |
| **OK** | `Bridge_Shop` | 2 | L2_BridgeSpan (16-long spans), L2_BridgePost |
| **OK** | `Bridge_Tag` | 2 | L2_BridgeSpan (16-long spans), L2_BridgePost |
| **OK** | `Camera` | 13 | not visible (camera / spawn marker) |
| **OK** | `Cart` | 1 | L2_Cart (resize so its top is 4.5) |
| **OK** | `CrateStack_E3` | 3 | L2_Crate at 1.5× (collision crates are 4.5–5 studs, the mesh is 3) |
| **OK** | `Deck` | 8 | L2_HR_Deck |
| **OK** | `DistrictGround` | 2 | L2_TerraceSector ×2 at 1.23× + L2_IsletBody at 2.1× |
| **OK** | `FloatRock` | 3 | L2_FloatRock |
| **OK** | `GateStep` | 1 | L2_GrandGate, L2_GateSteps, L2_GateLantern |
| **OK** | `GateTerrace` | 2 | L2_TerraceSector ×2 |
| **OK** | `GrandGate` | 4 | L2_GrandGate, L2_GateSteps, L2_GateLantern |
| **OK** | `GrappleCrane` | 3 | L2_CraneArm |
| **OK** | `HighIslet` | 2 | L2_IsletBody at 0.7–0.8× (plain grass top) |
| **OK** | `House_E1` | 4 | L2_House_A |
| **OK** | `House_E2` | 5 | L2_House_B |
| **OK** | `House_E3` | 5 | L2_House_C |
| **OK** | `KickCrate` | 1 | L2_Crate at 1.5× (collision crates are 4.5–5 studs, the mesh is 3) |
| **OK** | `Plaza` | 1 | L2_PlazaSector_A/B ×6, L2_IslandSkirt ring, L2_IslandKeel |
| **OK** | `SignPost` | 12 | L2_SignPost / L2_NoticeBoard |
| **OK** | `Sign_NoticeBoard` | 1 | L2_SignPost / L2_NoticeBoard |
| **OK** | `SlideChute` | 8 | L2_ChuteTrough, L2_ChuteTrestle, L2_ChuteEnd, L2_ChuteHead |
| **OK** | `SmallGate_Practice` | 2 | L2_SmallGate |
| **OK** | `SmallGate_Shop` | 2 | L2_SmallGate |
| **OK** | `SmallGate_Tag` | 2 | L2_SmallGate |
| **OK** | `SpawnPad` | 8 | L2_SpawnPad |
| **OK** | `SpawnStair` | 3 | L2_StairArc |
| **OK** | `TreehouseHut` | 1 | L2_HR_Hut |
| **OK** | `YardTower` | 6 | L2_YardTower |
