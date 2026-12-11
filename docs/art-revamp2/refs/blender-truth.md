# Blender ground truth for image jobs (maintained by the Oracle)

Every GPT image job gets these as INPUT IMAGES alongside the older refs. Old refs = mood and composition. **Blender renders = the real shapes, proportions and layout that exist in the game.** Images must paint the real models at final material quality (material sheet S13/S14), not reinvent them. Regenerate the lineups with `python src/art/lineup.py` whenever models change.

Lineups (latest renders, one tile per model, grey block figure = 5-stud avatar): `assets/preview/lobby2/lineup_heartroot.png`, `lineup_buildings.png`, `lineup_stone.png`, `lineup_foliage.png`, `lineup_rock.png`, `lineup_sky.png`, `lineup_props.png`.
Playable blockout from the eight fixed cameras (true layout, positions and proportions of the lobby): `docs/art-revamp2/shots/greybox/C1.jpg` … `C8.jpg` (C1 = hero view of K1, C2 = aerial of K2, C3 = gate, C4 = market, C5 = yard, C6 = from the deck, C7 = islet edge, C8 = underside).
Material system: `docs/art-revamp2/refs/kit/S13_material_sheet.png`, `S14_trim_edge_sheet.png`.

## Status per model (2026-12-10, pass 1)

**Approved shapes — match these exactly** (silhouette, proportions, parts), and add only surface material, trim and edge wear from S13/S14:
HR_Peel (v2: broad petals with crescent horns), HR_PodCluster (v2), HR_Deck, HR_Hut, HangingPod, HR_BananaBunch, HR_RootCurl, House_A, House_B, House_C, YardTower, Awning_A/B, NoticeBoard, SignPost, GrandGate, SmallGate, GateLantern, Balustrade, Bollard, LanternPost, SpawnPad, PlazaSector_A/B, TerraceSector, StairArc, BridgeSpan, BridgePost, ChuteTrestle, Tree_A/B, Palm_A/B, PottedPlant, FlowerBed, Cloud_A/B/C, CloudWisp, CloudFloor, Kite_A/B, Crate, CrateStack, Barrel, Pot_A/B, Basket.

**Not approved yet — do NOT copy these; follow the older refs (K1_r1, S01, S02) for them** until a new render replaces them:
HR_RootHall, HR_Trunk, HR_Stair, HR_Cascade (hero tree lower half: too squat, not yet the braided root cathedral), CraneArm (too thin), MarketStall, ChuteTrough, LeafPlant_A/B, Bush_A/B, Vine, Blossom, FarIsle_A/B, Sack.
