# Builder brief: SETS 4-6 segment kits for the rep generator (Opus child of the Gameplay Producer, 2026-12-11)

PEEL OUT (original Roblox parkour game) launches tonight. The game is now SETS 1-6 x 20 REPS (short stages) with a measured
difficulty curve. Sets 1-3 are generated and validated; you add Sets 4-6 to the generator. No Studio work at all (the Producer
builds and probes). Project root: C:\Users\Owner\.t3\scratch\2026-12-09-yo-so-i-m-gonna-934a0995 . Do the work yourself, effort
high, never max. Files UTF-8, LF, ASCII-only comments.

## Read first
- `tools/level/gen_sets.luau` (THE generator: districts, WHY lines, INTRO lists, SEG functions, candidate search, scoring, DP
  pick, ordering, outputs). Run it: `lune run tools/level/gen_sets.luau`. Sets 1-3 must stay byte-identical in their output
  (do not change existing SEG functions, DISTRICTS[1..3], WHY[1..3], INTRO[1..3], the score, the selection) - only ADD.
- `docs/art-revamp2/sets-curve.md` (what it produces), `src/ReplicatedStorage/Shared/Sets.luau` (set metadata: Set 4 Windmill
  Heights, Set 5 Skywater Falls, Set 6 Heartroot Summit, their `introduces` lists), `src/ReplicatedStorage/Shared/Reach.luau` (the
  validator: moves jump / launch / pad / kick / slide / catch / cannon, options speed / pop / legacy / cross / h0),
  `src/tools/maps/LevelBuilder.luau` (every entry kind and its fields), `docs/art-revamp2/feature-library.md` (features, their
  in-world identity, the measured numbers in "Probe results" and family G Peel Pops), `src/ReplicatedStorage/Shared/Config.luau`
  (`Config.Features` + `FX.*`, `Config.PeelPops`, `Config.Rides`, `Config.Pinwheel`, `Config.Glide`).

## Add
1. `DISTRICTS[4..6]` (deck colours in the kit palette, 20 evocative rep names each, a decor kind that LevelBuilder has: tree /
   banner / lantern), `WHY[4..6]` (one line per mechanic: route reason + story reason in that district), `INTRO[4..6]`:
   - Set 4 Windmill Heights: updraft (windmill vent: up to a ledge), gust (chimney draught carrying a gap), glide (Glide Leaf
     pop + a long descending gap), feather (Feather Peel pop + a long flat gap), balloon (festival balloons up to a ledge),
     drift (a drifting leaf platform across a gap).
   - Set 5 Skywater Falls: geyser (skywater spring up to a ledge, on its rhythm), skim (rain-pond skim water across a pit at
     sprint), current (a gutter stream channel carrying you), waterfall (a falling sheet beside the line you must not jump
     through: hazard), bubble (soap-bubble chain up), shield (Bubble Shield pop before a narrow beam over a long drop).
   - Set 6 Heartroot Summit: switch (colour-switch lantern row), boulder (runaway-coconut lane with side bays), rocket (Rocket
     Pop + a gap only the mid-air burst clears), phasefruit (Phase Fruit + a ghost block wall), flip / phase / timed reused at
     tight timing, and every earlier mechanic in the mix.
2. One `SEG.<name>` per new mechanic, in the style of the existing ones: entries (the feature, unnamed) + validator `node`s for
   any surface a hop uses + `hop`s that the validator can check with its existing moves (use `launch` with the measured numbers
   for updraft / geyser / gust / balloon / rocket - e.g. geyser Up 62 (peak ~30 above its base), updraft rises past its column
   top by ~12, gust adds ~34 along its LookVector, balloon Rise 14 for Hold 2.6 s, Rocket Pop RocketForward 46 / RocketUp 24 -
   or `jump` with `pop = "FeatherPeel"`; a hazard-only feature such as the waterfall needs no hop). Set `st.techs.<x> = true`
   and `st.timed += 1` where it is a timing feature, like the existing ones. Keep landings big enough that `Reach.validate` passes.
3. `SETS = { 1, 2, 3, 4, 5, 6 }`. Run the generator: all 120 reps must validate (0 failing) and the printed curve must keep rising
   with the big steps between sets (the score / DP / ordering code already enforces it - do not change them; if a set's curve
   comes out flat or inverted, tune your SEG numbers, not the selection).
4. Type-check: `cd tools-cache && rojo sourcemap peelout.project.json -o sourcemap.json && luau-lsp analyze
   --definitions=@roblox=globalTypes.d.luau --sourcemap=sourcemap.json ../src/tools/maps/sets/*.luau ../src/ReplicatedStorage/Shared/Sets.luau`.

## Rules
- Edit ONLY `tools/level/gen_sets.luau` (additions) and let it write its outputs (`src/tools/maps/sets/S4..S6.luau`, the generated
  block in `Shared/Sets.luau`, `docs/art-revamp2/sets-curve.md`). Verify Sets 1-3 output is unchanged (diff S1..S3 before / after).
- No climbing, no wall-run; gold only for bananas; every feature entry carries `why` (the validator fails it otherwise).
- No Studio, no other files.

## Final reply
The Set 4-6 curve rows, the mechanics added per set, validation result, anything you could not express with the validator.
