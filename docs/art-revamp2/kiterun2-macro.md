# Kite Run 2.0 — the big course (macro plan, Oracle, 2026-12-11, D40)

Owner (afternoon): "you're not thinking big enough… this still seems so basic… making the parkour runs is taking so long, and
you're not calling GPT enough." So: Kite Run becomes a real course — longer, branching, on vertical layers, with set pieces and
speed that builds — and **GPT (gpt-6.2-sol) designs each section's placement maths in parallel**; the Oracle sets the sections
and their hand-over points, reviews, Opus builds, the probe checks.

All coordinates K-local (K = world (6000, 200, 6200); x east, z south, y up; heights = deck tops). Hard world limit: LANTERN
light only inside 420 of O = K − (0, 0, 200): every point a player can stand on or fly through must satisfy
sqrt(x² + (z + 200)² + y²) ≤ 412.

## The grand route (target: a clean lap 80–100 s; the old loop alone is ≈ 22 s)
| Section | What it is | Enters at | Leaves at | Feel |
|---|---|---|---|---|
| A — Classic (built, liked, kept) | S → A → Kite Line 1 → B → chimney → C → Peel Rail 1 → rail hop → Ribbon Post 1 → **F** | S (−58, 30, 11) | F fan deck (x 20…75, z 98…148, top 13) | warm-up, learn the three rides |
| B — East loop (`kiterun2-spec.md` §4) | F → Pinwheel 1 → W → pier → Glide Kite → Q → slide → Pinwheel 2 → **T1** | F | T1 (block x 165…193, z 135…159, top 24) | new rides, first decisions |
| C — Kite Tower | T1 → a vertical climb of +76 → **TT** | T1 | TT tower-top deck, centre (150, 100, 112), top 100 | the climb: tension, vertical layer, landmark |
| D — The Long Drop / Skyline | TT → the longest, fastest chain in the game, on an upper layer above the east loop → **LO** | TT, heading west | LO lookout deck, centre (5, 66, 62), top 66 | set piece: speed that builds, long chains of rides |
| E — Finale | LO → a last no-ground chain and a big finish landing on **S** | LO, heading north-west | S (x −66…−50, z 0…22, top 30) — the lap closes | the payoff |
Branches kept / added: **Short loop** (F → ramp → launch pad → M → Kite Line 2 → G → Ribbon Post 2 → S, the old second half);
**Low return** (T1 → Kite Line 3 → F, for players who skip the tower); the ring line from K1; plus one skill line per new section.

## Volumes (so sections can be designed in parallel without colliding)
- C: x 138…198, z 92…160, y 24…112. Keep out: the Big Spin's release space (x 175…187, z 100…160, y < 62, except T1 itself);
  Kite Line 3's rider corridor (rope (164, 38, 140) → (38, 24, 126), riders 7 below to 2 above it, 4 to each side); the slide
  ramp + lane from Q (x 172…190, z 90…112, y 10…22).
- D: x −10…150, z 20…165, **y ≥ 50 only** (it floats above the east loop; its catch floor is the east loop itself). Keep out:
  Pinwheel 1's release column (x 34…46, z 78…110, y < 54); the Glide Kite at its perch (x 76…92, z 62…78, y < 58).
- E: x −75…14, z 0…110, y 30…80. Keep out below y 48 over x −66…−22, z 0…66 except the final landing on S (the old loop lives
  there: N deck 28, G top 26, Ribbon Post 2 up to y 41, Peel Rail 4 at y 33 over S's south part z 19, Kite Line 2's end gantry
  up to y 40 at (−30, 52), Kite Line 1's gantry up to y 46 at (−58, 53)). S's west parapet (x −65.25, 5 high) and north
  parapet (z 0.75, 11 high) exist.
The upper layer (D, E) may never put a collider where an old-loop flight goes: launch-pad bounce at (−1, 122) rises to feet 55;
chimney kicks reach y 44; Kite Line 2's rope runs (−30, 62, 142) → (−30, 36, 52).

## What every section design must deliver (file `sections/<letter>_<name>.md`)
1. Node table: name, box (x0…x1 / z0…z1), top, solid block or slab on a pier, what it is in the world (story reason).
2. Ride table with exact data in the builder's terms — Kite Line: rope top → bottom; Peel Rail: top-line points; Ribbon Post:
   axis x / z, ring height, rest angle; Pinwheel: hub, forward, Radius, MaxSpeed; Glide Kite: bar position, facing; pads: position
   + Power; kick walls: face positions; hoops / monkey bars / swing rings with their Config numbers.
3. Edge table: from → to, the move, the trajectory worked out from `Shared/Config.luau` (take-off, apex, landing point, speed
   at landing), the margin, and the release window in seconds for every ride exit that has to hit something (rule: ≥ 0.15 s on
   the main line, ≥ 0.10 s on a skill line).
4. Catchers: for every ride, a sweep of early / on-time / late / no-press exits (every 10°–15° on wheels and posts, every 0.2 s
   on zips and kites) → where each lands. Nobody may leave the world limit; every miss ends on a lower tier, a deck or water
   with a recovery in sight.
5. One main line anyone can finish + one skill line that is faster or keeps more speed + 3 golden bananas placed as skill
   rewards (gold = collectibles only).
6. Line of sight: from each node, what the player sees as the next goal.
7. Keep-out and world-limit proof (numbers), and a list of every assumption the Studio bench must confirm.
Rules for all: catch in the air without a button, keep momentum, the release moment decides the flight, every launcher has a
catcher; no climbing, no mantles (an uphill Peel Rail is a ride, and it never drops below `Rail.FloorSpeed`); nothing that needs
a Movement change; teal bar = grab, teal band = rail; real objects a kite village would build.
