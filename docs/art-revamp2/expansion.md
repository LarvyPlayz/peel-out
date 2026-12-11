# Lobby2 expansion — design intent (Oracle, 2026-12-10)

Owner: "the map is a little small — make it bigger, with more to explore and run: more routes, districts or vertical layers, designed gameplay-first, not just scaled up." This is the design intent the next layout pass turns into a measured, play-tested route graph. Numbers here are intent; the level designer fixes them from `Shared/Config.luau` and Play.

## What stays
The signed-off core: main disc r 70, Heartroot, spawn terrace, cascade, gate terrace, market row, training yard, their routes (layout.md E01–E37). Nothing in it moves unless a new connection needs a landing.

## Why it feels small today
Everything is on one disc you cross in under five seconds; the three islets are bare 14-stud pads at the end of a bridge with only a gate on them; there is one height band above the plaza (roofs and deck) and nothing above or below it; there is no long uninterrupted run.

## Four additions, each with a job

### 1. Three districts instead of three pads
Each islet grows to radius 30–34 and moves out so its bridge is ~60 long with a small mid-bridge rest platform. Each gets one idea, one or two toys, and its gate stays the destination.
- **Sprout Garden** (south-west, was Practice): a terraced garden bowl. This is where the **trampoline comes back**, in a place built to catch it: the pad sits in the bowl's floor and throws you up onto a broad ring terrace (≥ 30 deep in the flight direction, hedge-parapet on the rim side). Two low kick blocks for a single-kick step-up. Purpose: the gentle practice corner; teaches bounce and one kick safely. Accent: mint + blossom pink (matches world.md Sprout Steps).
- **Kite Pier** (north-east, was Tag): two long-eaved workshops with flat roofs and a pier that sticks out over the cloud. A line of **launch hoops** (`LaunchHoop`, Config: MinSpeed 50, AimDist 34) starts from the pier roof. Purpose: the big-air district and the start of the sky loop (below). Accent: teal + coral ribbons.
- **Lantern Wharf** (north-west, was Shop): the shop house, the notice board, and a **lower dock** 12 below the wharf top reached by a stair and by a short slide; from the dock a boardwalk runs under the rim to the promenade (below). Purpose: the quiet social corner and the way down to the lower layer. Accent: lantern cream + teal.

### 2. A lower layer: the Promenade
A ring road 14 wide hung 8 below the plaza around the **south and west** rim (from under the Sprout Garden bridge round to Lantern Wharf's dock), with the skywater falls dropping past it and two stairs up to the plaza. Purpose: one long uninterrupted sprint-and-slide lap (~300 studs) with three low hurdles and a slide-under beam; the place you see the keel and the waterfalls from. It is always fenced on the void side by a visible balustrade.

### 3. An upper layer: the Sky Loop
Two high islets (the "scenery" islets become real) at about Y 44 and Y 54 east of the market, joined by a rope bridge. Way up: the launch-hoop line from Kite Pier (arc computed from Config; landing pad ≥ 14 across with a back wall of leaves). Way down: a second water slide from the higher islet that lands on the tree's lookout deck (east tip side) or on the E2 roof — the designer picks the one that tests safe. Purpose: the showpiece route; a reason to master the hoops; the best view of the Peel.

### 4. More to do on the core, without crowding it
- Second monkey-bar line from the deck's north side to the gate terrace roof-line? **No** (the gate must stay a clean frame). Instead: a **grapple ring over the cascade** from the SE crest to the west pools' far side, only if its swing tests safe.
- A rooftop **bunting run**: E3 → a new low shed roof south of it → the spawn balustrade top (walkable coping, 3 wide) → spawn terrace. Purpose: closes the roof loop back to spawn without touching the ground.

## Rules for the pass
- Gameplay first (D16): every new element has a purpose, a landing and a destination; arcs from Config; every edge driven in Play; sight line from each node to the next; no invisible walls (every stop is something the art can show: hedge, balustrade, leaf wall, workshop wall).
- New collision ≤ 250 parts (total ≤ 650). Mobile: the expansion reuses the existing kit (houses, balustrades, bridges, rocks, palms); at most 10 new meshes, listed with a purpose before they are modelled.
- Each district must be recognisable from the spawn terrace or the deck (a landmark silhouette: garden bowl with a tall sprout, pier with windsocks and kites, wharf with a lantern mast).
- If an addition cannot be made safe or readable, it is cut and the reason recorded, as with the first trampoline.
