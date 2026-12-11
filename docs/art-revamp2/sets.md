# SETS and REPS (Gameplay Producer, 2026-12-11)

Owner: "It seems a little simple, like it was made for a five-year-old... make it challenging, make people lock in, and make it
something people play for a long time. Easy mode and the first stage are always there for casual players; speedrun mode is there
for the insane players." PEEL OUT is now **SETS 1-6** (the big difficulty steps, each a district of the sky village) x **20 REPS**
(short parkour stages, about 15-60 s, gold times in `sets-curve.md`), each set ending in a **FINALE** (a big hand-made course).

Each SET is its own biome in one art style (owner; Fable's bible `biomes.md` + `src/tools/maps/Biomes.luau`), and each set's new
features come from its biome:

| Set | Biome | Introduces (from the biome's feature families) | Finale |
|---|---|---|---|
| 1 | **Peelhaven** (sky village, `LANTERN`) | sprint gaps, step-ups, garden trampolines, goods vine belts, the picking line (Kite Line), chimney kicks, slides, rotten boards | **Kite Run 2.0** (the harbour you depart from) |
| 2 | **Vinewild** (jungle) | rope bridges, drifting leaves, lily pads, puffcaps, mud, water currents | **Kite Run 2.0 at Silver** |
| 3 | **Dunewake** (desert) | sinking sand, sandstone ledges, side gusts, dune slides, caravan decks, pole vault | **Lantern Rooftops** (greybox) |
| 4 | **Stormkeep** (castle) | drawbridges, trapdoors, plates + gates, keys + secret doors, battering rams, cannons | to build |
| 5 | **Frostpeel** (ice) | slick ice everywhere, fading cloud tufts, frost bubbles, thin ice, ice bridges, aurora wells | to build |
| 6 | **The Flickerweave** | beat blocks as ground, colour-switch patches, thread pipes, ring runs, every set's feature re-woven | to build |
Until a biome's art lands, its reps use the base kit with the biome's palette (SetBuilder applies the `Biomes.luau` role styles to
decks / blocks / piers and sets the map's `Biome` + `LightingPreset`).

## How it works
- **Each rep is its own course map** `S<set>R<rr>` (Start + Bananas): SpeedrunService times it, so every rep has its best time,
  medals and leaderboard; a fall below Start - 70 resets the rep (no catch floors: a miss costs the run, like a real hard stage;
  reps are short so that is fair). Set totals = sum of rep PBs (SETS browser).
- **Progression** (`Shared/Sets.luau` contract, `SetService`, `SetsMenu.client`): rep r unlocks when rep r-1 has a PB; set s
  unlocks with set s-1's finale (medal as listed) or 15 of its reps. Set 1 is always open. SETS tab in the top-bar menu; NEXT REP
  button after a finish; quests "Finish 5 reps", "Earn Gold on a rep", weekly "Finish a whole set".
- **Generated, validated, measured** (`tools/level/gen_sets.luau`, `lune run tools/level/gen_sets.luau`): each rep is built from
  district segments (gap, step-up, slide beam, kick chimney, trampoline, vine belt, Kite Line, rotten boards, rail, boost, lily
  pads, barge, Zest gap, lanterns, shutters, drawbridge planks, Spring Seed ledge...). Jump gaps come from the real reach at sprint
  (Shared/Reach: Movement's own v6 air) minus a margin that shrinks from 40 % (d 0) to 7 % (d 1); landings, deck widths, segment
  count and mechanic mix follow d. Every rep passes `Reach.validate` (every hop beatable, no overshoot, every feature with a `why`).
- **Difficulty is a number**: score 0-100 = 42 x tightness + 3 x longest chain without a rest deck + 3 x techniques + 1.5 x timed
  features + 0.4 x hops. Global level L = (set - 1) + 0.6 x (rep - 1) / 19 (the steps between sets are 0.4, inside a set 0.03 per
  rep); each rep is the best of 32 layouts for its target, chosen so the curve never falls; each set is then ordered by score
  (teach reps first). Curve, per-rep numbers and plans: **`sets-curve.md`**. Current curve (Sets 1-3): Set 1 7 -> 24, Set 2
  26 -> 35, Set 3 45 -> 57; the only dips are 1-2 points at the teach / mixed seam.
- **Build**: `src/tools/maps/SetBuilder.luau` (one set per call) builds each rep map with `LevelBuilder` on a `CourseKit` context
  at world (12000 + 300 (rep - 1), 200, 12000 + 900 (set - 1)), plus a cloud sea under each row.
- **Probe**: ONE Play pass per set (sample reps + the wiring), not per rep.

## Not done / next
- Finales for Sets 4-6 (proposed above) are not built; until then Sets 4-6 unlock by 15 reps of the previous set.
- Rep art is the district kit at greybox level (planked decks on piers, trees / banners / lanterns on rest decks); a district
  dressing pass per set (Fable) would lift it.
- Medal times are estimates from path length (path / 21 + 0.35 s per hop); retune from real runs.

## SET BUILDER CONTRACT (owner, 2026-12-11: greybox gameplay only tonight; the Producer builds Sets 1-3, Fable Sets 4-6)
Shared code is the Producer's (builder, Feature Library, validator, generator): to need a new feature or entry kind, ask in
`decisions.md`. A set builder adds DATA only.

**1. The file.** `src/tools/maps/sets/S<n>.luau` returns
`{ set = n, reps = { <20 rep tables> } }`; each rep table:
`{ map = "S<n>R<rr>", name = "...", set = n, rep = r, biome = "<Biomes.luau key>", floor = "none", origin = { 12000 + 300 (r - 1), 200, 12000 + 900 (n - 1) }, entries = { ... }, hops = { ... } }`.
Coordinates in `entries` / `hops` are rep-local (x east, y up = deck tops, z SOUTH: runs head north, toward -z). Start deck top
30 is the convention; a fall below Start.Y - 70 resets the rep (no catch floors needed: a miss costs the run).
**2. Entries** = the kinds listed at the top of `src/tools/maps/LevelBuilder.luau` (houses / decks / parts / walls / start / banana
/ golden / sign / pad / zip / rail / post / pinwheel / kite / hoop / every Feature Library kind / powerupSpot / decor). Required per
rep: exactly one `start`; >= 3 `banana` (ALL required - a run finishes when every one is collected - the last one on the final
deck); every feature / ride entry carries `why = "<route reason + story reason>"` (the validator fails it otherwise); every
surface a hop uses is NAMED with `box` + `top` (or a `center` + `size`), or add a `node` entry for it.
**3. Hops** (`src/ReplicatedStorage/Shared/Reach.luau` header): `jump` (speed? pop?), `drop`, `launch` (flat, vy, h0? legacy?
cross?), `pad` (power), `kick` (gap, wallTop), `slide` (clear), `catch` (ride, hangY), `cannon` (target). One hop per move on the
line. Short stepping-stone hops need `speed` (the run-up that lands mid-platform) or the sprint overshoot check fails them.
**4. Difficulty targets** (score from `Reach.score`, the generator's formula): level L = (n - 1) + 0.6 (r - 1) / 19, target score
T = 5 + 15 L, tightest-jump margin about 40 % -> 7 % across the game: Set 4 L 3.0-3.6 (T 50-59, margins ~22-19 %), Set 5 L 4.0-4.6
(T 65-74, ~16-12 %), Set 6 L 5.0-5.6 (T 80-89, ~11-7 %, timing windows ~0.15 s, chains of 6+). Order reps by score; teach a set's
new feature alone in its first reps, then mix with everything earlier.
**5. Check -> register -> build.**
- Validate + score offline: `lune run tools/level/check.luau src/tools/maps/sets/S<n>.luau` (must print ALL PASS).
- Register into the game: `lune run tools/level/register_set.luau <n>` (writes the set's rep list, medals, MinRunMs into
  `Shared/Sets.luau` between `-- BEGIN SET <n> REPS` markers; refuses on any FAIL). Push `Shared/Sets.luau` + `Shared/Config.luau`.
- Build in Studio (STUDIO_LOCK): `return loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/tools/maps/SetBuilder.luau?t=" .. os.clock()))(<n>)`
  (each rep its own map, palette tint + `Biome` / `LightingPreset` from `Biomes.luau`), then ONE Play probe per set (GoToRep a rep,
  a run to finish), save_place.
- Generated sets (1-3) come from `lune run tools/level/gen_sets.luau` (Producer); it never touches Sets 4-6 files or blocks.

## Split (2026-12-11 night; agreed in decisions.md)
- **Gameplay run: Sets 1-3** (reps built + probed, finales Kite Run 2.0 and Lantern Rooftops; Set 3's finale to build).
- **Oracle's run (Fable): Sets 4-6**: reps built with `SetBuilder(N)` from the generated data, plus three hand-made finales as
  LevelBuilder tables: `Stormkeep` "The Empty Throne" (Set 4), `Frostpeel` "Frozen Bloom" (Set 5), `Flickerweave` "The Last
  Seed" (Set 6), at world (18600, 200, 12000 + 900 (set - 1)). Brief: `sets456-brief.md`; notes per set: `sets/S<N>-notes.md`.
- One probe pass per set; greybox only tonight (graphics tomorrow: `biomes.md`, `biome-kit-notes.md`).
- Hub: `Maps.SetsHub.SetsGate` at Lobby2's Grand Gate (the Gameplay run wires it to the SETS menu).

