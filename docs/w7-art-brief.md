# Art brief, wave 7 (2026-12-18): packs W7_Hands, W7_Core, W7_Map (builder A) and W7_Deep (builder B), W7_Two (builder C)

Same pipeline and rules as `docs/w6-core-art-brief.md` and `docs/w6-isles-art-brief.md` (read both, then `src/art/blender/w3/kit.py`, `core6.py`, `isles6.py`; import their
helpers). Studs, Y up, **-Z = front**. Run `tools-cache/bl.sh <file> [AssetName ...]`; sheet lands in `docs/art-revamp2/shots/w3/<pack>.png`. The full run (no names) exports
`<pack>.glb` + `packs/<pack>.json`. Materials by name: Plain (vinyl), Wood, Bronze, Rock, Leaf, Sand, Weave, Glow (neon, small areas only), Skin / Pad (hands only).
Look: Nintendo first-party toy. Fat rounded forms, crisp bevels, one idea per object, silhouette readable at 60 studs, real thickness, right from every side, colour gradients in the
vertex colour. **Gold-yellow belongs to bananas** (and the Peelway): do not use it elsewhere. 1-6k tris each unless noted, hard cap 19k per mesh.
Exact names, sizes and origins matter: code places and hinges them. Process: build, LOOK at the sheet, fix what reads badly (one pass, two for heroes), full export. Touch no
other files, no Studio, no git.

## Builder A, file `hands7.py` -> pack `W7_Hands` (do this one first)
Owner on the current first-person hands (`hands6.py`): "freaky, creepy, they don't match". They are hairy arms with realistic fingers. Replace them with **cartoon gloves**, the Mickey /
Mario / Rayman answer: nobody finds those creepy. Keep the asset names, origins, axes, hand scale and the three poses of `hands6.py` exactly (H_OpenR/L, H_FistR/L, H_FlatR/L, H_ArmR/L;
wrist at the origin, fingers along -Z, back of the hand up, thumb toward the middle; fist grips a bar at the same spot).
- Glove: **three** fat sausage fingers + a fat thumb, no knuckle creases, no nails, no pads, rounded tips nearly as wide as the finger is long, puffy palm like a small pillow. About 15% bigger overall than now.
  Three short raised stitch darts on the back. Open = relaxed, slightly curled, fingers together not splayed (splayed reads as a claw). Flat = karate-chop flat, fingers together. Material "Skin" (white; code tints).
- A fat rolled cuff like a doughnut round the wrist, material "Pad" (white; code tints).
- H_Arm = a short smooth tapering SLEEVE (football-shirt cloth, two soft folds, one stripe band near the cuff as separate geometry in material "Pad"), elbow at the origin, wrist at z -2.6, no fur, no bare arm, slimmer than the
  glove cuff. Material "Plain" (white; code tints).

## Builder A, file `core7.py` -> pack `W7_Core`
| Asset | What | Size / origin |
|---|---|---|
| K7_PeelBase | **The Peelway: our warp pipe.** A giant banana bud growing out of the ground; its four peels fold open when you come near and you hop in. It is in every world and on the world map, so it must be as simple and unmistakable as Mario's pipe. Base = the chunky brown crown/stem of the banana turned into a low ring: outer radius 6.2, 2.4 tall, faceted soft, with an open throat of radius 4.4 going 3 down to a closed dark floor, and one thin aqua Glow ring just inside the rim | ground centre |
| K7_Petal | One of its four peels. Origin = HINGE. Closed pose: rises 13 from the hinge, bellies OUT 1.2 (toward -Z) at a third of its height and leans in so that its tip reaches z = +4.6 (the axis). Four of them turned 90 deg apart, hinges on a circle of radius 4.6, close into one fat smooth banana bud with no gaps (each a quarter shell, edges meeting at 45 deg planes). Outside banana yellow (#FFD21F, deep gold toward the edges, two soft facet ridges), inside cream #FFF1C9 with faint fibres, 0.7 thick, tip quarter dark brown | see text |
| K7_GeyserRim | Vent of a geyser: three stepped, knobbly mineral terraces, cream to aqua, wet | outer radius 7, opening radius 3.6, 2.4 tall; ground centre; Rock |
| K7_GeyserColumn | Open tube of twisting water: 7 fat spiral flutes, alternately white foam and aqua stripes, no caps; code stretches it in Y | radius 3.4, 10 tall, origin bottom centre; Plain |
| K7_GeyserCrown | The mushroom of foam on top that you stand on: fat scalloped lobes of foam rolling over the edge like whipped cream, gently dished top | radius 7.5, 5.5 tall, origin = centre of its TOP surface; white, aqua in the folds; Plain |
| K7_GeyserSplash | Milk-drop crown splash, 9 points with a droplet on each | radius 6, 4 tall, ground centre; Plain |
| T7_Marble | Big glass-look marble with a swirl ribbon inside its surface (teal / red / cream) | diameter 2.8, centre |
| T7_Shrimp | Plump pink shrimp curled up, big innocent eyes | 2.4, centre |
| T7_Coconut | Coconut with three dots that read as a surprised face | 2.8, centre |
| T7_StarBit | Chunky rounded star sweet, pale blue to pink, tiny smile | 2.8, centre, faces -Z |
| E7_Puff / E7_PuffBig | Pufferfish minding its own business, half-lidded / the same fish blown up into a spiked ball in total panic, cheeks full | 4.4 / 9 wide, centre, nose -Z |
| E7_Alarm | Toy alarm clock on two stubby feet, two bells, hammer, worried face for a dial (hands are the eyebrows) | 5 wide, 6 tall, ground centre |
| E7_Chestnut | Spiky green chestnut burr on two feet, one furious brown eye looking out of the split, a smoking leaf for a fuse | 5 wide, 5.5 tall, ground centre |
| E7_Comet | Grumpy baby meteor: dark rock, glowing cracks (Glow), little flame quiff, tiny feet | 4.6 wide, 5.5 tall, ground centre |
| K7_ChunkA / B / C | Three cracked boulders that stack into a wall: warm grey, deep dark cracks, flat-ish front | about 8 x 7 x 5, centre; Rock |
| K7_StencilBoom | Same family as K_Stencil (reuse its ring): pictogram of a burst star. Says "blow this up" | diameter 4.2, 0.12 thick, centre, faces -Z |
| K7_Cut | Frame that turns you flat: a thick sheet 10 wide x 12 tall x 0.8 with a hole in the exact cartoon silhouette of Kevin the monkey (round ears, big head, small body, arms slightly out; about 6 x 9, feet 0.6 above the ground), bevelled edge round the hole | ground centre; three variants: K7_CutPaper (torn craft paper, pencil outline round the hole, two strips of tape), K7_CutBark (slab of bark, moss on top, carved edge), K7_CutBrass (riveted brass plate with a round porthole rim corner detail) |

## Builder A, file `map7.py` -> pack `W7_Map` (the world map: a toy diorama Kevin walks about on)
| Asset | What | Size / origin |
|---|---|---|
| P7_Stone | Flat rounded paving stone for paths, cream | 5 x 0.7 x 4, top at y 0, origin centre of top; Rock |
| P7_Node | Level pad: fat round button with a raised rim and a big embossed banana-peel star; white so code tints it | radius 5.5, 1.4 tall, ground centre; rim separate material Bronze |
| P7_Flag | Short pole with a plump triangular flag, banana emblem both sides; white cloth so code tints it | 9 tall, ground centre |
| P7_Gate | Bunch gate: a deadpan stone Kevin face you walk through, mouth wide open as the doorway, a blank square plaque on the forehead (6 x 4, flat, faces -Z, centre y 18.5) | 24 wide, 23 tall, 8 deep, mouth 9 wide x 11 tall; ground centre; Rock |
| P7_GateTeeth | Two rows of big square stone teeth that fill that mouth, one piece | 9 x 11 x 2, ground centre; Rock |
| P7_Shop | Kevin's market stall: striped awning, counter, crates, a wonky shirt on a hanger | 18 x 15 x 12, ground centre |
| P7_Raft | Little log raft with a towel sail | 11 x 11 x 13, waterline centre |
| P7_House | The house the Giant Room is in: fat little suburban house, red door, round attic window with a glowing light, crooked chimney, garden fence bits | 36 wide, 36 tall, 30 deep, ground centre, up to 12k |
| P7_BigPeel | HERO. The last place on the map: a colossal half-peeled banana standing like a castle tower, peels hanging down as roofs, windows cut in the fruit, a stone crown on top, a dark doorway at the foot, a bridge stub. Ridiculous and a little menacing | 70 wide, 96 tall, ground centre, up to 18k per mesh |
| P7_Star | Difficulty pip that stands on the map: rounded star, white so code tints | 2.4, centre, faces -Z |

## Builder B, file `deep7.py` -> pack `W7_Deep` (under water in Tidepeel Isles; sets the standard for every later sea). Split into W7_Deep and W7_Deep2 if the GLB passes 19 MB
The sea goes down in three bands: sunny reef (0 to -40, coral pinks, limes, oranges), the blue drop-off with the giant's lost things (-40 to -110, kelp green, violet), the dark trench and its caves
(-110 to -190, navy with glowing cyan and magenta life). Things must look good lit only by themselves down there.
| Asset | What | Size / origin |
|---|---|---|
| R7_Table | Table coral: thick stalk, wide layered plates, scalloped rim | 24 wide, 10 tall, ground centre |
| R7_Pillar | Pillar coral: cluster of fat knobbly fingers | 11 wide, 26 tall |
| R7_Fan | Giant sea fan, thick branching veins in one plane with webbing | 24 x 22 x 2.5 |
| R7_Tubes | Cluster of organ-pipe sponges, open tops with dark insides | 15 wide, 20 tall |
| R7_Brain | Big brain coral with deep maze grooves | 16 wide, 9 tall |
| R7_Garden | One mixed clump of small corals, weed and shells, to fill floors | 14 wide, 6 tall |
| R7_Kelp | Giant kelp: one thick stalk with big ruffled leaves and gas bulbs all the way up | 9 wide, 64 tall |
| R7_GlowPod | Trench plant: dark curled stalks holding round lantern bulbs (Glow, cyan) | 7 wide, 10 tall |
| R7_GlowFern | Dark feathery fern, magenta Glow only on its tips | 10 wide, 8 tall |
| R7_Spire | Limestone spire with ledges, worn holes, sponge crusts | 22 wide, 62 tall, up to 8k |
| R7_Stalactite | Hanging rock tooth, layered | 10 wide, 22 long, origin = centre of its TOP, hangs down |
| R7_Arch | Natural arch that frames a cave mouth, barnacled, inviting | 38 wide, 34 tall, 12 deep, opening 22 x 22, ground centre |
| R7_Bell | Brass diving bell hanging open at the bottom, round window, lamp inside (Glow), bench ring, rope ring on top | radius 8.5, 15 tall, origin = centre of its open bottom |
| R7_Mask | HERO landmark: the giant's diving mask, sunk in the sand on its side: rubber frame teal, two lenses (leave the lens openings EMPTY, 20 x 16 each, you swim through them), strap curling over the sand | 64 wide, 34 tall, 24 deep, ground centre, up to 14k |
| R7_Flipper | The giant's swim fin, standing half buried, coral | 26 wide, 54 tall, 12 deep |
| R7_Duck | The giant's rubber duck that sank, lying on its side with a crack, looking fine about it; colour mint green, not yellow | 40 long, 34 tall |
| R7_Anchor | Old anchor with chain links, leaning | 24 wide, 34 tall |
| R7_Statue | "Ancient" stone idol of Kevin: long deadpan Easter-island monkey face with a fish tail, coral growing on its head | 13 wide, 28 tall, ground centre |
| R7_Door | Round stone seal, like a giant sea-worn coin, three round empty pearl sockets in a triangle, carved waves | 22 diameter, 3 thick, origin = centre, faces -Z |
| R7_Pearl | Big pearl, pearly pink-white gradient | diameter 5, centre |
| R7_ClamBase / R7_ClamLid | Giant clam that can close on you: wavy lips, violet mantle inside, hinge at the back | 20 wide, 16 deep; Base 6 tall, ground centre; Lid origin = hinge at (0, 5, +7) |
| R7_Crystals | Cluster of sea crystals, cyan to violet, only the tips Glow | 10 wide, 10 tall |
| F7_Turtle / F7_TurtleFlip | Old sea turtle, huge kind eyes, mossy shell with a tiny palm on it / one front flipper | body 14 long, centre, nose -Z / origin shoulder, reaches +X 7 |
| F7_Manta / F7_MantaWing | Manta ray body / one wing | body 6 wide, 14 long, centre, nose -Z / origin root edge, reaches +X 9 |
| F7_EelHead / F7_EelSeg | Grumpy moray head with an underbite, violet spots / one round body piece that chains with itself | head 5 long, centre, nose -Z / 4.4 diameter, 3.6 long |
| I7_Bottle | Rework of `bottle` in `isles6.py` (copy the function, keep size, origin, shell, base, shoulder, cradles). The bottle now holds **sea water, not a paper storm**: the inside back wall runs from sunlit turquoise at the top to deep navy at the bottom with soft layered reef and ruin silhouettes and painted light rays, a bright water line with a meniscus at y +21, a sand bed along the bottom (top at about y -21), no cut-paper waves, no moon, no strings. The neck at -X is OPEN (no cork) so you see a way in | as before |
| I7_Cork | The cork, lying beside it | 11 diameter, 12 long, ground centre |
| I7_BtWreck | For the stage in the bottle (all I7_Bt pieces: 3-4 deep in Z, readable from dead ahead): a broken little galleon resting on the sand: hull half with a level deck 20 wide at y 0, broken mast leaning, a hole | about 26 x 16, origin centre of deck top |
| I7_BtCoralUp / I7_BtCoralDown | Coral pillar you swim round: grows up from the bed / hangs from above | 7 wide, 18 tall, origin bottom centre / top centre |
| I7_BtUrchin | Round black-violet urchin, red eyes, sharp | 5 diameter, centre |
| I7_BtJelly | Electric jellyfish, pink dome (Glow only as thin stripes), zigzag tentacles | 5.5 wide, 8 tall, centre |
| I7_BtAngler | Angler fish with an enormous underbite, sleepy and horrible, lure lamp (Glow) on its rod | 15 long, 11 tall, centre, nose +X |
| I7_BtShell | Scallop that blows a stream of bubbles up (a lift) | 7 wide, 4 tall, origin bottom centre |
| I7_BtPlug | Bath plug with a ring and ball chain in a brass drain: the way out | 7 wide, 9 tall, origin centre |
