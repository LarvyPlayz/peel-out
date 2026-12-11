---
name: gameplay-feature-plan
description: "Owner-approved gameplay plan for PEEL OUT: AAA-style 40+ parkour feature library, every feature fits the world, Mario-style power-ups, data-driven courses and an automatic jump checker"
metadata:
  type: project
---

Approved by the owner on 2026-12-11 ("that's good stuff", "add it to memory, it's important").

**Think like a AAA studio, not a Roblox developer.** The owner asked what Rockstar or Take-Two would do with a parkour game. The answer: a library of parkour features, each designed once with a fixed visual language, then mixed across every map. A course that is only "jump, jump, zipline" feels the same everywhere.

**Feature Library: 40+ features in seven families.** The owner rejected 14 as "still not enough".
- A. **Surfaces:** honey, ice-peel, rubber bounce walls, mud, water skim, half-pipes, slide chutes.
- B. **Dynamic platforms:** crumble, tilt, seesaw, sinking pads, drifting leaves, fading clouds, bubble pops, flip panels, rhythm blocks, colour-switch blocks, lifts, Ferris-wheel gondolas, drum/hamster wheel, rope bridge.
- C. **Launchers / air:** springs, mushrooms, banana cannons, slingshots, catapults, geysers, wind, boost rings, pinball bumpers, balloons, low-gravity bubbles.
- D. **Rides / grabs:** the existing rides plus monkey bars (a ride, not climbing), swing ropes, crane hooks, lanterns, mine carts, leaf boats, currents, pole vault, portal pipes.
- E. **Hazards** (always telegraphed): swinging logs, a boulder chase, waterfalls, banana-peel slips, collapsing paths, moving train/airship decks.
- F. **Interaction / secrets:** pressure plates, timed doors, keys, hidden routes, time-attack rings, skill collectibles.
- G. **Power-ups (Mario-style, the owner's idea).** Details below.

Each course uses at least 15 features plus the rides, and has its own signature gimmick. Build them in waves of about 10, and ship whatever is done and tested.

**The four rules every feature follows:**
- Readable at speed: the same family always looks the same.
- Fair: a tell before anything moves or drops, and no hidden timing.
- Combinable: teach the feature alone, then mix it with others.
- Juicy: a sound, a VFX puff and a camera reaction.

Technical rules:
- Moving parts carry the player: drive them by deterministic server time and set their assembly velocity.
- Effects that only matter to one player run on that player's client.

**Everything must fit the world (owner rule).** "It all has to make sense together. Why are you placing things there?"
- Each feature is a real village thing. Rotten pier boards crumble. Harvest launchers are the cannons. Windmill vents make the wind columns. Goods elevators are the lifts. The harvest track carries the mine carts.
- Each course's features follow from its place: a harvest district gets carts and cannons; a harbour gets rafts and currents.
- Every placement carries a one-line "why here". If there's no reason, don't place it.
- The library is art-directed by Fable in the kit language, as one hand. → [[design-notes]], [[visual-workflow]]

**Power-ups: temporary, Mario-style.**
- They are village fruit ("Peel Pops") picked up from stands. The character visibly changes while one lasts: aura, tint, hat or size, plus a HUD timer ring.
- In timed courses they sit at fixed spots, never random. They are never purchasable and never required for the easy route. They open fast and secret routes, 3–5 per course.
- Why the owner likes them: lots of new gameplay without new map objects, which saves time in the long run.
- Ideas:
  - Zest Rush (speed) and Spring Seed (super jump). Both already exist through PowerupService and Movement's `Powerup` / `PowerupEndsAt` attributes.
  - Feather Peel: floaty fall.
  - Glide Leaf.
  - Bubble Shield: one free fall.
  - Banana Magnet.
  - Mini and Big Zippit: tunnels, or smashing walls.
  - Phase Fruit: ghost blocks.
  - Rocket Pop.
  - Slow-Mo Berry.
- New kinds live in separate modules, so Movement stays byte-identical.

**Level structure: SETS and REPS (owner, 2026-12-11).**
- **Sets 1–6** are the big difficulty jumps.
- **Each set holds about 20 reps:** short stages that ramp only gently.
- **The biggest jumps in difficulty come between sets, never between reps.** The difficulty curve must rise steadily so people play for a long time.
- **Each set is a themed district** that introduces 2–4 new features or power-ups and ends in a finale course. Kite Run 2.0 is the Set 1–2 finale.

**Courses are explorable MAPS, not linear sky obbies (owner, 2026-12-11).** Each set is one big themed map, like the lobby, that you explore to collect bananas. It is built like Minecraft "Housing parkour": about 4–5 LAYERS, each with a hub and about 4–5 ROOMS. Each room is one rep with its own unique creation, ending in a golden banana. Rooms on a layer can be done in any order, and N bananas open the next, harder layer. Add secrets and shortcuts. Never a straight line in the sky.

**Each set is its own biome or theme in the same art style (owner):** fantasy sky-village, jungle, castle, ice kingdom, desert, an original digital/glitch realm, and more. Each biome has its own palette, lighting, sky, props, story link and fitting features, and the look escalates with difficulty. It is one hand throughout: same shapes, bevels, UI and character. Fable keeps the biome bible in `docs/art-revamp2/biomes.md`.

**Why:** "It seems made for a five-year-old." Older players love parkour games because they're hard and take time, and there are many Roblox obbies, so this game has to stand apart.

**How to apply:**
- Set 1 stays easy and free for casual players. Speedrun mode serves the hardcore.
- Later sets are genuinely hard: margins of about 5–10%, timing windows of about 0.15 s, long chains, advanced technique.
- Measure difficulty with the reachability validator and a difficulty score per rep (`docs/art-revamp2/sets.md`).
- Progression unlocks reps, then sets. Every rep has its own best time, medals and leaderboard.

**Studio-style tools that make building fast:**
1. **Data-driven sections.** A course section is a Luau data table (feature, position, size, params, why). One generic builder places it. GPT writes the tables from Config numbers.
2. **Automatic reachability validator.** It checks every hop against the live movement numbers before building: walk and sprint, the margin, and a catcher for short and long jumps. It replaces most play-testing. → [[layout-gameplay-first]]
3. **Live tuning via ConfigService** (P1). The owner's "+8%" tweaks apply without a restart.

**Still open with the owner:** wall-run is NOT approved. The wall kick stays the only upward wall move, and there is no climbing or mantling.

**Where it lives:**
- `docs/art-revamp2/feature-library.md`: per-feature table with family, tag, status and its in-world identity.
- The gameplay run's status: HANDOFF §10.

See [[owner-working-style]], [[roblox-toolchain]].
