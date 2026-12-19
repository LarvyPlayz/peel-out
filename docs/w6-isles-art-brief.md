# Art brief: pack W6_Isles (world "Tidepeel Isles")

Write `src/art/blender/w3/isles6.py`, pack name `W6_Isles`, same rules as `docs/w6-core-art-brief.md` (studs, Y up, -Z = front, real thickness, exact names and
origins; materials by name, plus "Sand" for sand). If the GLB passes 20 MB split it into `W6_Isles` and `W6_Isles2`.

The place: a warm shallow sea, and on it the things a giant left on the beach. The landmark is a **sandcastle the size of a hill**. Moulded, hand-patted, joyful:
bucket flutes, crumbly rounded edges, shell windows, waffle-cone roofs, paper flags. Think Super Mario Sunshine / Odyssey Seaside Kingdom colour: warm cream sand
(#F3D9A0 lit, #D9B06E in the folds, wet darker band at the waterline), coral, aqua, sun-yellow used only as small accents (gold belongs to bananas).

| Asset | What | Size / origin |
|---|---|---|
| I6_Keep | HERO. Three-tier round sandcastle keep. Tier 1 radius 46, top deck at y 28; tier 2 radius 32, deck at y 54; tier 3 radius 19, deck at y 78. Decks flat and walkable, rounded merlons round every deck edge, with clear gaps 14 wide in the merlons at the front (-Z), back (+Z) and both sides of each deck. Tier 1 is hollow: a round hall, inner radius 35, floor y 0.6, ceiling y 24, entered by one arched doorway 14 wide, 17 tall through the front. Bucket flutes, shell-framed blind windows, patted-sand texture in the silhouette, wet dark band in the bottom 4 studs. Hall ceiling has a big scallop rosette. | origin ground centre; up to 18k tris per mesh, several meshes fine |
| I6_Tower | Upturned-bucket tower: radius 12.5 at the foot, 10.5 at the top, deck at y 34, merlons to 37, bucket rim ring and flutes | origin ground centre |
| I6_TowerCone | Slim tower radius 8, 46 tall, crowned with an upside-down ice-cream waffle cone (wide base radius 10, tip at y 74), coral flag | ground centre |
| I6_Wall | Curtain wall 40 long (X), 8 thick (Z), walkway at y 18, low merlons both sides to y 20.5 | ground centre |
| I6_Gatehouse | Two stub towers and an arch, opening 16 wide x 20 tall, walkway over it at y 26, total 40 wide, 10 deep | ground centre |
| I6_MiniTower / I6_MiniBlock | Child-size bucket castle pieces to kick over: tower 3.4 wide, 5 tall with merlons; block 4.4 x 3 x 3.4 | ground centre |
| I6_Palm_A / I6_Palm_B | Cartoon coconut palms, fat ringed curved trunk, 7-9 thick folded fronds with real thickness, coconuts. A 30 tall, B 40 tall with a nearly flat crown you could stand on | trunk foot |
| I6_ParasolTop / I6_ParasolPole | Beach parasol: striped scalloped canopy radius 8, 3.6 tall, taut like a drum; pole 1.1 thick, 16 long with a pointed foot | Top: centre of its lower rim; Pole: foot |
| I6_BeachBall | Six-colour panel ball, radius 6, valve | centre |
| I6_Bucket | Toy bucket with a star-shaped mould in its bottom, handle down, 12 tall, radius 6.5 at the rim, hollow | ground centre |
| I6_Spade | Giant plastic spade used as a ramp: flat blade 16 wide, 18 long, then a broad flat-topped shaft 6 wide, total 66 long, D handle at the end | lies along -Z from the origin (blade tip at origin), flat side up, y 0 = top surface of the shaft |
| I6_DuckRing | Inflatable duck swim ring, outer radius 8, tube radius 2.6, duck head and tail, seam lines | waterline centre |
| I6_Lounger, I6_Towel | Wooden sun lounger 8 x 4 x 16; striped towel 8 x 0.3 x 16 slightly wavy | ground centre |
| I6_Conch, I6_Scallop, I6_Starfish | Spiral conch 10 long; fan scallop 9 wide; plump starfish 8 wide, 1.6 thick | ground centre |
| I6_Bottle | HERO. A colossal glass bottle lying on its side, cut away on the front (-Z) like a ship-in-a-bottle diorama: you see a back half shell (soft green-teal, thick rim with a bright highlight edge), round base at +X, shoulder and neck with a cork at -X, resting in two chunky wooden cradles. Inside wall painted as a storm at sea: rolling cut-paper waves, moon, clouds. Free inner space for a 2D stage: 88 wide (X), 50 tall (Y), 12 deep, centred on the origin | origin = centre of the inner space; whole about 128 x 62 x 30 |
| I6_BtShip | Flat toy galleon for that stage: hull with a level deck 26 wide, top of deck at y 0, two sails, stern castle 8 wide whose roof is at y 8 | origin centre of the deck top; 3 deep |
| I6_BtCrow | Crow's nest platform 9 wide, flat top at y 0, on a short mast piece | centre of top |
| I6_BtBarrel | Barrel bobbing on its side, flat-ish top 6.5 wide at y 0 | centre of top |
| I6_BtCloud | Paper cloud platform 11 wide, top at y 0 | centre of top |
| I6_BtTentacle | Purple kraken tentacle curling up, 5 wide, 15 tall, suckers, menacing but silly | foot centre |
| I6_BtWaves | Strip of cut-paper waves 92 wide, 7 tall | centre of its top edge line |
| I6_BtDrum | Ship's cannon pointing up with a springy red cushion in the muzzle (a bouncer), 7 wide, 6 tall, top at y 0 | centre of top |
| I6_Galleon | Sunken wreck lying tilted 8 deg on the sea floor: 84 long (along Z, bow at -Z), 30 wide, deck about 24 up, hull hollow with a torn hole 18 wide in its -X side at the bottom leading into the hold (clear inside at least 18 wide, 14 tall, 40 long), gun ports, barnacles, weed, a mermonkey figurehead | origin sea-floor centre |
| I6_Mast | Its surviving mast: 64 tall, yard arm, torn sail, crow's nest with a floor radius 5 at y 56, tattered flag | foot |
| I6_Whale / I6_WhaleTail | Huge friendly whale floating half out of the water, smiling, sleepy eye, pale grooved belly, broad back you can run on, blowhole; Tail = flukes on the tail stock, separate so it can wave | Whale 74 long (nose at -Z), 34 wide, back about 11 above y 0 (waterline) and belly 10 below; origin waterline centre; Tail origin at its joint, state where it goes |
| I6_SkyIsle_A / I6_SkyIsle_B | Floating islet: flat sandy top with a grass fringe and shells, layered rock and roots hanging below, water dripping | radius 18 / 12, top at y 0, 22 / 15 deep; origin centre of top |
| I6_RockArch / I6_SeaStack | Sea-worn coral-limestone arch 44 wide, 32 tall, 14 deep (opening 24 x 22); stack 16 wide, 42 tall, with two natural ledges | ground centre |
| I6_FinBush / I6_FinFruit | Broad-leaved bush 8 wide, 4 tall with an empty nest of leaves on top at y 4.5; the fruit: half banana, half tropical fish, aqua and pink, leafy tail, 3.6 long, irresistible | bush ground centre; fruit centre, nose at -Z |
| I6_BubbleRing | Hoop of shiny bubbles, radius 5.5 | centre, axis Z |
| I6_Jetty | Wonky plank jetty 10 wide, 34 long (runs toward -Z from the origin), deck top at y 0, posts 10 down, rope rail one side | start of deck |
| I6_Shack | Surf shack: thatched roof, counter, three surfboards leaning on it | 20 x 14 x 14, ground centre |
| I6_GateIsles | Lobby gate: a sandcastle arch with two bucket towers, cone roofs and a flag, opening 22 wide x 30 tall, filled behind by nothing | 54 wide, 58 tall, 12 deep; ground centre |

Process as before: build all, look at the sheet, one revision pass (two for I6_Keep, I6_Bottle, I6_Whale), then the full export. Same constraints: nothing outside
`isles6.py` and its outputs. While you are there, two small fixes in `core6.py`: the arrow and bar on K_Lid should be cream (#FFF4DC), not grey; re-export W6_Core.
