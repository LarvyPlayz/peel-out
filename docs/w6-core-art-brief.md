# Art brief: pack W6_Core

Write `src/art/blender/w3/core6.py`, pack name `W6_Core`, with `kit.py` (read it first; also skim `life.py`, `props.py`, `nana.py` and `peel.py` for
style and helpers you can import). Run with `tools-cache/bl.sh core6` (add asset names to render only those; the contact sheet lands in
`docs/art-revamp2/shots/w3/W6_Core.png`). Studs, Y up, **-Z is forward** (the side the player sees first). The full run exports
`W6_Core.glb` and `packs/W6_Core.json`.

Look: hand-made vinyl-toy / Nintendo first-party. Chunky rounded forms, crisp bevels, big readable silhouettes, saturated but not neon, real
thickness everywhere (no single-sided sheets, nothing you can see through from inside), colour gradients in vertex colour. Materials by name:
"Plain" (smooth vinyl), "Wood", "Bronze", "Rock", "Leaf", "Glow" (neon: use rarely and small), "Weave". Every asset must look right from all
sides. Budget 1-6k tris each unless noted.

| Asset | What | Size / origin |
|---|---|---|
| K_Bunch | THE collectible. A hand of 5 fat bananas fanned like a crown from one chunky brown stem, curved outwards, slight size variation, soft facets, tips dark, yellow to deep gold gradient, one small green leaf and a tiny round red sticker. Must read at 100 studs and never be mistaken for a single banana. | 5.4 wide, 5 tall, origin in its centre |
| K_Banana | Loose banana, plain, no face, chubby | 2.6 tall, origin centre |
| K_Lid | Round porthole lid for pipes that only blow out: thick domed disc, rim bolts, a handle, and embossed in cream an arrow pointing up/out with a bar across it (no entry) | disc radius 5.2, 1 thick; origin = HINGE at its back edge (disc spans z -10.4..0, lies flat at y 0..1) |
| K_LidHinge | The hinge block that carries it | about 4 x 1.6 x 1.6, origin same hinge point |
| K_ClockBase / K_ClockTop | Stompable stopwatch button that starts a Banana Trial: a squat brass stopwatch lying face up; Top = the big red dome button that sinks when stomped, with a cream banana embossed on it | base radius 5, 2 tall, origin bottom centre; Top radius 3.6, 1.8 tall, origin at its bottom centre (it sits at y 1.6 on the base) |
| K_SignSlide | Wooden post sign, hand-painted board: a simple raised monkey silhouette sliding feet-first into a crate, speed lines behind, crate pieces flying. Pictogram in relief (cream on teal), readable at 60 studs. No words. | board 10 x 7, total height 10, origin ground centre, picture faces -Z |
| K_Stencil | The same sliding-monkey pictogram as a flat 0.12 thick emblem in a ring, to bolt on to crates | 4.2 diameter, origin centre, faces -Z |
| K_Laptop | Open laptop seen by a 5-stud monkey: slim aluminium body 46 x 2 x 31 with a recessed black keyboard well (well 41 x 14.5, centre z -3.2, floor 0.5 below the deck), trackpad in front of it at +z... see note, speaker slots, stickers on the palm rest (banana, skull, star); lid hinged at the back, leaning back 13 deg, with a screen recess 42.8 x 27.6 | origin ground centre. NOTE: the user sits at +Z here: the lid stands along z = -14.6 and the trackpad is at z +9. Keep the same layout as `L5_Laptop` in `props.py`/`life.py` (find it) minus its keys |
| K_Key | One keycap, dished top, rounded, near-white so code can tint it | 3.3 x 1.3 x 3.3, origin bottom centre |
| K_KeyWide | Space bar | 17.4 x 1.3 x 3.3 |
| K_Spitter | Redesign of `P5_Spitter` (find it): a fat pitcher plant that swallows you and spits you out. Owner likes the character but "you can see through it from inside and the texture is not good". Make a real double-walled pot: thick rolled lips, a throat that goes down inside with a darker ribbed lining and a closed floor, spots, two sleepy half-lidded eyes, a little leaf tongue, stubby root feet, four broad step leaves round the base. Same origin, mouth height (8.5) and footprint as the old one. | up to 9k tris |
| K_TotemDrum | A stone drum with FOUR different carved relief faces, one per side: banana (-Z), star (+X), leaf (+Z), skull (-X). Reliefs tinted: gold, pale blue, green, bone | radius 4.4, 7 tall, origin bottom centre |
| K_TotemCap | Flat stone cap with a stomp ring on top | radius 4.8, 1.6 tall, origin bottom centre |
| K_TotemDoor | Round stone slab door, mossy, with three empty round sockets | 15 wide, 15 tall, 2.4 thick, origin ground centre |
| K_ClamBase / K_ClamLid | A big singing clam: fluted shell halves, pearly inside (real thickness), white so code can tint it. Lid hinged at the back | 9 wide, 8 deep; Base 2.6 tall, origin ground centre; Lid origin = hinge at (0, 2.4, +3.6) |
| K_Pearl | Glossy pearl with a soft face-like highlight | diameter 3, origin centre |
| E_TeethLow / E_TeethTop / E_TeethKey | Wind-up chattering teeth toy: pink gums, big square white teeth, two stubby yellow feet on Low; Top hinged at the back with two googly angry eyes on top; a turning key for the side | 5 wide, 4.5 tall closed; Low origin ground centre; Top origin = hinge; Key origin = shaft |
| E_AcornBody / E_AcornFoot | Angry acorn: round brown nut, scaly cap worn low like a helmet over furious eyebrows, buck teeth | body 4.4 wide, 5 tall, origin bottom centre (feet go under it, y 0.8); foot 1.6 x 0.9 x 2.2 origin ankle |
| E_CrabBody / E_CrabClaw / E_CrabLeg | Cheeky crab: wide coral-red shell, stalk eyes, smug mouth; one oversized claw (mirrored in code), one bent leg | body 6.5 wide, 3 tall, origin ground centre with body bottom at y 1.2; claw origin shoulder, 3.4 long toward -Z; leg origin at hip, reaches down to y -1.6 and out along +X 2.6 |
| E_Blob | One-eyed moon blob: teal gumdrop, huge single eye, little antenna with a star, drooping grin | 4.4 wide, 4.8 tall, origin ground centre |
| E_FishKevin / E_FishKevinTail | Kevin as a fish. A chubby brown fish with Kevin's deadpan monkey face (tan face patch, heavy-lidded eyes, ears as side fins), red football-shirt band round the middle with a cream 0, tan belly. Look at `peel.py` for his colours and face. Swims toward -Z; the tail fin is its own asset cut at the joint | body 5.2 long, origin at the tail joint (like the fish in `life.py`); tail origin at the same joint |
| I_Cart / I_CartWheel | A little wooden hand-cart with a front pull-bar, sides, one wonky board | bed 8 x 10, total height 5, bar toward -Z; origin ground centre; wheel radius 1.9 origin centre, axis X |
| I_BunchPile | A heap of banana bunches that fills the cart and towers over it (reuse the K_Bunch builder at low detail) | 8 x 10 base, 8 tall, origin bottom centre, up to 18k tris |
| K_FlipArrow | Chunky chevron arrow tile for a gravity-flip floor: thick rounded chevron in pale violet with a cream rim, points toward -Z | 4 x 0.5 x 4, origin bottom centre |
| K_RaceArch | Chequered start arch for time attack: two striped posts, a swagged banner, a stopwatch at the top | 18 wide, 15 tall, 2 deep, origin ground centre |

Process: build all, look at the contact sheet yourself, fix what reads badly (one revision pass, two at most for K_Bunch, K_Spitter, E_FishKevin and
K_Laptop), then do the full export. Do not touch Studio, git, or any other file.
