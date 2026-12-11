# Lobby2 — why each asset exists

One line per asset: **where it is used → what it connects to / what job it does.** An asset with no line here does not get built or placed. (Names without the `L2_` prefix.)

## Heartroot
| Asset | Where | Job / connects to |
|---|---|---|
| HR_RootHall | Centre of the plaza | The landmark and the hall you run through; frames the Grand Gate from spawn; its crests are the walk-ups to the deck. |
| HR_Trunk | Above the hall, Y 24–56 | Carries the crown; joins hall to Peel so the tree reads as one plant. |
| HR_Peel | Top, Y ≈ 50–90 | The game's signature silhouette; visible from every area as "home". |
| HR_Stair | On the SW root | The obvious, non-skill way up to the deck for new players. |
| HR_Deck | Ring at Y 26 | Hub of the upper routes: monkey bars to the market, jumps down to roots. |
| HR_Hut | On the deck | Reason to climb (future shop/NPC spot); repeats the house roof language up in the tree. |
| HR_Cascade (+Water) | South of the hall | Source of the skywater; first hop-play a new spawn meets; leads the eye to the hall. |
| HR_RootCurl | Root feet, paving edges, islet rims | Makes roots appear to push through stone: ties tree to architecture. |
| HR_PodCluster, HangingPod | Under the Peel, on roots, eaves, posts | The warm light sources; mark routes at lantern hour. |
| HR_BananaBunch | Under the Peel | Says "banana tree" without gold. |

## Buildings
| Asset | Where | Job / connects to |
|---|---|---|
| House_A / B / C | Market row, east | Stepped flat roofs = the rooftop run; three heights make the jumps. |
| YardTower | Training yard, west | Top of the kick alley; start of slide and grapple. Plain kick face = teaches "flat cream = kick". |
| Awning_A / B | House fronts; A on House_A as the slide wedge | Shade and colour at street level; one is a real slide down from the roofs. |
| MarketStall | Market street | Life at ground level; hides the house/paving joint. |
| NoticeBoard | By the spawn terrace | Leaderboard / news surface. |
| SignPost | At each gate and route start | Names destinations (text by SurfaceGui). |

## Stone kit
| Asset | Where | Job / connects to |
|---|---|---|
| GrandGate, SmallGate | North terrace; three islets | Exits to courses, practice, tag, shop; same family everywhere in the world. |
| GateLantern | Flanking every gate | Lights the gate; marks "this is an exit" from far away. |
| PlazaSector_A/B, TerraceSector | Whole walkable floor | The ground material itself; slab joints give scale and speed cues. |
| StairArc | Spawn terrace front | Joins terrace to plaza. |
| Balustrade, Bollard | Terrace and plaza rim | Edge of the world: stops the eye, carries rim lanterns, tells players where the drop is. |
| SpawnPad | Spawn terrace ×8 | Where players appear. |
| LanternPost | Along the main paths | Light pools that draw the routes at night. |
| BridgeSpan, BridgePost | Three islet bridges | Dresses the bridge collision; curled posts repeat the motif. |
| ChuteTrough, Trestle, End | Slide off the tower | Makes the ice ramp read as a skywater slide; connects water system to gameplay. |
| CraneArm | By the tower | Holds the grapple ring; explains why a ring hangs in the air. |

## Nature
| Asset | Where | Job / connects to |
|---|---|---|
| Palm_A/B, Tree_A/B | Plaza edges, islets, behind houses | Mid-height canopy that frames views and hides the rim. |
| LeafPlant_A/B | Foreground of every fixed camera, wall feet | The big curled leaves that frame the key art; soften hard corners. |
| Bush_A/B, FlowerBed, PottedPlant, Blossom, GrassTuft | Wall feet, stair ends, shopfronts | Colour accent (pink) and meld between stone and ground. |
| Vine | Balustrades, roots, house walls | Ties foliage onto architecture. |
| Boulder_A/B/C | Rim, cascade sides, islets | Break up flat edges; same rock as the island. |
| FloatRock | Steps from market roof to Tag islet ×3 | Gameplay platforms dressed as island fragments. |
| IslandSkirt_A/B, IslandKeel, IsletBody | Under everything | The island itself; without it the plaza is a disc in the void. |
| HighIslet, RopeBridgeFar | Sky, unreachable | Depth layer between plaza and far isles; promises more world. |
| FallSheet | Rim, where channels end | Shows skywater leaving the island; vertical motion at the edges. |

## Sky and props
| Asset | Where | Job / connects to |
|---|---|---|
| Cloud_A/B/C, CloudWisp, CloudFloor | Three depths + cloud sea | Depth and scale; flat bottoms and curls keep them in-style. |
| FarIsle_A/B | Horizon ×5 | The other places of the world, seen from home. |
| Kite_A/B | Above market and yard | Motion in the sky; coral/teal accent. |
| Crate, CrateStack | Market; steps up to House_C | Props that are also the way up. |
| Barrel, Pot_A/B, Sack, Basket | Stall and shopfronts | Life; hide wall/ground joints. |
| Bench | Spawn terrace, plaza rim | Resting spots that say "plaza". |
| Cart | Market street | One big prop to anchor the stall area. |
| Windsock | Tower roof, islets | Shows wind; marks route starts. |
| Bunting | Between roofs | Leads the eye along the rooftop route. |

## Meld kit
| Asset | Where | Job |
|---|---|---|
| FootSkirt, RubbleCluster | Every wall-to-paving joint | Kills the hard 90° line where boxes meet the floor. |
| MossPatch, GrassSkirt, PavingEdge | Slab joints, rock tops, where paving meets grass | Lets materials overlap instead of butt-joining. |
| RootOver | Kerbs, wall bases near the tree | Tree reaches into the town. |
| ChannelKerb | Both sides of every skywater channel | Edges the water so it reads as built, not painted on. |
| VineDrape | Wall tops, balustrades | Softens top edges. |
| TrimCourse | Wall bases and mid-height bands | Breaks tall plain walls; hides texture seams. |
| Wear decals | Feet of walls, under lanterns, beside water | Age and contact; ties surfaces to their surroundings. |

## Audit against the "belongs" test (style.md §8b), 2026-12-10
Everything above was re-read against the test. Changes:
- **Cut:** `Bench` (a seat in a running game; its only reason was "says plaza"), `Sack`, `Pot_B` (dressing with no reason beyond looking nice; `Pot_A`, `Basket` of green bananas and the stall carry the banana-market story on their own).
- **Kept only where it has a job:** `Cart` stays only if the layout uses it as a step-up on a route (otherwise cut); `Kite_A/B` only on the Kite Pier hoop line, where each kite marks a launch hoop (not as loose sky decoration); `Barrel` only as a step beside crates; foliage never on a route, landing or sight line.
- **Must become real (no fake affordances):** awnings over shopfronts, House_B's balcony, the stall roof and balustrade copings all look runnable. The layout pass gives each either collision with a safe outcome (awning = short slide-off, coping = 3-wide walkable rail, balcony = landing) or the art makes it visibly not a surface.
- **Wanted, because a parkour village would have them:** more ledges, rails and ropes between roofs — a rope/rail line and a ledge course are added to the expansion intent instead of more props.

## Cut (no purpose found)
- `HR_CanopyCore`, `HR_LeafFan`, `HR_PoolRim` — replaced by the Great Peel and the cascade.
- `RimKerb` — the Balustrade does its job.
- `CloudWisp` as a separate placed asset only if the cloud banks' own curls are not enough in the first Studio pass.
