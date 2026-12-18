---
name: design-notes
description: "Durable PEEL OUT design taste — what the owner loved, hated, and the principles that make the game feel right"
metadata:
  node_type: memory
  type: project
  originSessionId: 291304d9-44ea-407f-89ed-5e7687c7fadb
  modified: 2026-12-11T17:02:37.993Z
---

**Feel (movement)**
- Owner wants MORE parkour features (new mechanics and props like the swing rings) plus small courses built around them.
- Parkour first; tag is secondary. The swing rings are the feel benchmark ("peak, super clean"): build more mechanics like them.
- Momentum comes from the takeoff; air A/D control stays minor. FOV barely changes (only a slight sprint bump).
- Hard but fair: nothing purchasable affects movement. The only upward wall move is a fresh wall kick; no mantles or climbing.
- The owner loves the slide and wall kicks. Corners have to be reliable ("no glitches in the reference").
- New mechanics added 2026-12-11 (not yet owner-tested): "Rides" — Kite Line (zipline), Peel Rail (grind rail), Ribbon Post (corner swing). Design rule they follow, taken from the rings: catch in the air without a button, keep all momentum, and the release moment decides where you fly. Spec `docs/art-revamp2/parkour-features.md`; test course Kite Run. **Owner verdict (2026-12-11, after playing Kite Run): "I like it actually, it's pretty good — it needs more."** So the ride design rule works: build more course and more features on it, and give it real graphics.
- Ride grab language (Oracle ruling 2026-12-11, D39, not yet owner-confirmed): every ride is grabbed by a solid-teal bar held level across the chest (hands 0.28 above the root centre in the hang pose); teal band on a rail = land and ride. One rule for players, and it keeps the first-person view clear.

- **Think like a AAA studio, not a Roblox dev (owner, 2026-12-11):** the game needs TONS of feature types, little unique ones included: crumbling planks, tilting rafts, sinking pads, cannons, wind, boost strips, timed planks, pendulums, geysers and more. Otherwise every map feels the same. They live in one tag-driven Feature Library (`docs/art-revamp2/feature-library.md`): readable, fair, combinable, juicy. Every course mixes many of them. The owner says 14 is "still not enough": the target is **40+ features** in six families (surfaces, dynamic platforms, launchers/air, rides/grabs, hazards, interaction/secrets), at least 15 per course, plus a signature gimmick for each course. Wall-run is NOT approved yet (an open question for the owner). **Every feature must make sense where it sits (owner):** it belongs to the place's story and function: why it is there, who built it, what it is in the village. Nothing gets dropped in at random. **Temporary power-ups, Mario-style (owner idea):** village fruit ("Peel Pops") picked up at fixed spots on courses, never bought. The character's look changes while one is active. They open fast and secret routes without needing new map objects; the owner sees them as a big long-run time saver.

**Look**
- **Fit the genre, not just "looks nice".** Every visual choice must make sense for what this game is: a fast, playful parkour and tag game in a magical, cosy world. Add things a parkour world would really have (rooftops, ledges, kick walls, rails, ropes, trampolines, rings, banners, routes that invite running) and things that support its story (bananas, critters, cosy town life). Don't add something only because it is pretty; if you can't say why it belongs in this game, cut it. The same goes for non-game visuals: an Obsidian dashboard doesn't need game art.
- Everything should look made by one person: one material system, one bevel and wear language, connected textures. → [[art-revision-process]]
- "Soft world, loud gameplay": calm, low-saturation surroundings; colour and glow mark interactables only. Gold = collectible.
- Magic comes from light and motion more than colour: golden-hour light, atmosphere, bloom, gentle sway and bob.
- Objects are grounded, stylised versions of real things (a real trampoline, not a sci-fi launch pad). No random floating orbs; every glow is a real object.
- Effects must be intentional and restrained: a creature or object with a reason to be there. → [[visual-workflow]]
- Roblox can look better than Steam games: aim high on fidelity, but measure phone cost. **Owner, 2026-12-11: it still looks "basic"; the target is a game that "doesn't look anything like Roblox anymore"** (PBR, lighting, post-FX, VFX, camera; external tools and assets allowed). Courses should feel like a top parkour game: long, branching, layered, with set pieces, not test strips.

**Things the owner loved:** some aspects of HT7 "heartroot cameras paintover", mainly its pink colouring (NOT as a full target; the owner preferred our own earlier Heartroot model). When the owner praises an aspect of a ref, copy that aspect only, never the whole design; kit sheets with assets next to a Roblox character; swinging lanterns; spawn butterflies; the Revamp 2 Blender models ("seeing the vision"); the Fable-led review loop.
**Things the owner disliked:** neon everywhere; maps that are too small; disconnected art; layouts that lead nowhere; effects for their own sake. The yelling faces (2026-12-18: "absolutely terrible", removed the same day): Kevin stays deadpan; never redo a model the owner already likes.
**Puzzles (owner, 2026-12-18):** thought out with the map like the jumps are: each one is something that belongs where it stands (a password on the desk's laptop, rotten boards in the log, the old fairy-ring rule), never dropped in. Starlight Pipeway is the owner's favourite map: keep its standard.

**Maps**
- Every route reads clearly, with a visible next goal and a readable landing. → [[layout-gameplay-first]]
- Keep old areas (never delete the Hub); new versions go in new areas.

**References**
- [Parkour games](../research/parkour-games.md) covers game references, player feedback, and takeaways for PEEL OUT.

See [[peel-out-project]], [[lessons-mistakes]].
