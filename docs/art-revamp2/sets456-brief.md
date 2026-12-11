# SETS 4-6 brief - one set complete in GREYBOX: 20 reps built + a hand-made finale (Oracle, 2026-12-11 night)

Your message names YOUR SET (4, 5 or 6). You build that set and nothing else.
You are a gameplay builder for PEEL OUT (an original Roblox parkour game shipping TONIGHT). Do the work yourself; start no
sub-agents; Claude only (no GPT); never max effort. Original design only: copy no other game's levels, names or look.

Project root: C:\Users\Owner\.t3\scratch\2026-12-09-yo-so-i-m-gonna-934a0995 . Studio: studio_id
a7e9dd87-dd91-4495-86b4-253047d3aa0f.

## Owner direction (tonight)
"Focus mainly on the GREYBOX. Tons of really good gameplay has to be done TONIGHT. Graphics can wait until tomorrow." And:
the game felt "made for a five-year-old": **Sets 4-6 are the hard ones, for older players who lock in.** Hard means tight,
fast and readable, never unfair: every jump is beatable (the validator proves it), every moving thing has a tell, a miss
costs time, not the whole evening.
- **Speed over ceremony:** validate on DATA first (offline), then ONE probe Play session for the whole set (sample reps +
  the finale), ONE fix pass, at most one more Play for what you fixed. What still fails is PARKED (removed from the main
  line or the rep list), logged, and you move on. No test loops, no tuning by repeated play.
- GREYBOX only: no dressing, no meshes, no art passes. The biome palette that SetBuilder already applies is enough.

## The system you build with (the Gameplay run's; use it exactly, do not fork it)
Read first, in this order:
1. docs/art-revamp2/sets.md (what SETS and REPS are, the contract, the difficulty formula) and the top of
   docs/art-revamp2/sets-curve.md + the curve block at its end.
2. src/tools/maps/LevelBuilder.luau (the header lists every entry `kind` and its fields), src/tools/maps/CourseKit.luau,
   src/tools/maps/SetBuilder.luau, src/ReplicatedStorage/Shared/Reach.luau (what `validate` checks; how hops are declared),
   tools/level/check.luau (`lune run tools/level/check.luau <dir or file>`), src/ReplicatedStorage/Shared/Sets.luau.
3. A finished hand-made course in this format, as your pattern: src/tools/maps/LanternRooftops.luau (the shell) +
   src/tools/maps/lanternrooftops/SectionA..D.luau (the data tables, each entry with its `why`).
4. docs/art-revamp2/feature-library.md (the feature table: what each does, its tell, its Config block; BUILT vs GYM-TESTED)
   and the FeatureLib module of every feature you use; src/ReplicatedStorage/Shared/Config.luau for every number (never a
   number from a comment).
5. docs/art-revamp2/biomes.md: ONLY your set's section (story, gimmick, feature families) and section 4.
6. Your set's rep data: src/tools/maps/sets/S<N>.luau (generated; look at reps 1, 10 and 20 to see what players have
   learned before the finale) and its plans in sets-curve.md.
7. docs/STUDIO_LOCK.md; docs/art-revamp2/HANDOFF.md section 4 (gotchas: sync server on :34873, Play wedge workaround, probes
   in a temporary ModuleScript, Studio window in front for captures); docs/Memory/lessons-mistakes.md (launchers need
   catchers; sweep, do not spot-check; keep W held through take-off; the test-loop lesson); how earlier probes were driven:
   docs/art-revamp2/kiterun-layout.md section "Batch 2".

## Part 1 - the finale (DISK first: this is most of the job)
A big hand-made course that is the exam of your set: everything the 20 reps taught, chained, with the biome's gimmick as
its spine. Write it as data tables for LevelBuilder: a shell `src/tools/maps/<MapId>.luau` + section tables in
`src/tools/maps/<mapid>/SectionA.luau ...` (3-5 sections), exactly like Lantern Rooftops.
- **Map contract:** `workspace.Maps.<MapId>` with `Start`, `Bananas` (main-line bananas ONLY, 8-14, each where every route
  necessarily passes, numbered in route order, the last one in the `Finish` box; set map attribute `FinishLast = true`),
  `Checkpoints` CP1.. at each section end, `Finish`, attributes `DisplayName`, `Set = <N>`, `Biome`, `LightingPreset`
  (from src/tools/maps/Biomes.luau: do not edit that file), `Finale = true`. Apply the biome's role colours the way
  SetBuilder does. Origin: world (18600, 200, 12000 + 900 * (N - 1)); stay inside x +-260, z +-380 of it, y 120..520.
  Append `Config.CourseMaps.<MapId> = true` (Config is shared and append-only: re-read it right before writing; one line).
- **Length and shape:** 70-120 s for a first clear, 35-60 s for a good run. 3-5 sections, each ending on a rest deck with
  a checkpoint. At least TWO forks where a visibly harder line saves time (speedrun route) and both lines pass every
  banana. Vertical: at least 60 studs of height change overall. A set-piece ending you can see from the last checkpoint.
- **Fair-hard rules:** the next landing or grab is visible before the player commits; every timed / moving thing has its
  tell; nothing below the route but a fall to the last checkpoint (a finale has checkpoints; reps do not); every launcher
  has its catcher designed first; no blind jumps, no pixel landings (no landing shallower than 4 studs on the main line).
- **Difficulty, measured:** every hop passes `Reach.validate`; report for the finale the same numbers the curve uses (min
  margin share, longest chain without a rest deck, techniques, timed features, hops) and its score by the formula of
  sets.md. Targets are in "Your set" below. Use the main line for the score; the speedrun lines may be tighter.
- **Every feature and ride entry carries `why`** (route reason + story reason from your biome): the validator fails
  entries without one.
- Only features that EXIST in LevelBuilder + FeatureLib. Prefer GYM-TESTED ones on the main line; a BUILT-only feature
  (never probed) may be on the main line only if your probe session rides it; otherwise put it on a branch.
- Validate offline until ALL PASS: `lune run tools/level/check.luau src/tools/maps/<mapid>`. luau-lsp on the shell.

## Part 2 - the reps (Studio)
The 20 reps of your set already exist as validated data. Build them: sync server up (HANDOFF section 4), then in Edit
`loadstring(HttpService:GetAsync("http://127.0.0.1:34873/tools/maps/SetBuilder.luau?t=" .. os.clock()))(N)`; it prints
one line per rep and warns on validator fails or builder problems. Fix nothing in the generator: a rep that fails to
build or validate is listed in your notes for the Gameplay run (it owns tools/level/gen_sets.luau and the S<N>.luau data).

## Part 3 - ONE probe pass (Play session 1), ONE fix pass
- Reps: drive reps 1, 7, 14 and 20 start to finish with real input (as Batch 2 did): finishes yes / no, where it failed,
  the time. That is the sample; do not drive the other 16.
- Finale: the main line section by section, each fork's hard line once, and 2 deliberate misses per section (does the
  player return to the last checkpoint, is anyone stranded or out of the world?). One timed full run if the driver can.
- Wiring: the rep and the finale each arm on Start, count bananas, finish, and show in the SETS menu / PLAY menu if they
  are listed there (report what you see; do not edit SetService / Sets.luau / menus).
- Confirm the self-tests print (MoveMath, RideMath, AirRideMath, FeatureMath, Reach if it has one) and no new errors come
  from our scripts.
- Player-camera screenshots, THIRD person with the avatar in view, into docs/art-revamp2/shots/sets/S<N>/: the finale's
  start, each section, the ending; two reps. One 5-20 s progress clip in the Play you are already in (docs/progress-clips/
  README rules + a log line): the set piece, or a rough moment.

## Rules
- docs/STUDIO_LOCK.md is mandatory. Several builders share this Studio tonight (the Gameplay run builds Sets 1-3; another
  builder like you builds a neighbouring set). Do Part 1 completely on disk before you claim the lock; claim only when
  FREE or older than 45 minutes; one slot = build reps + build finale + probe + fix + save; release at once.
- You may create: your finale's shell + section tables, notes, shots. You may append ONE line to Config (CourseMaps).
- You may NOT edit: Movement, MoveMath, Juice, Kit, FeatureKit, FeatureLib, rides, LevelBuilder, CourseKit, SetBuilder,
  Reach, gen_sets, Sets.luau, SetService, menus, HUD, Main, WorldFX, Biomes.luau, any other map's builder. If one of the
  shared tools has a bug that blocks you, do NOT work around it silently and do not rewrite it: write the smallest
  possible fix, mark it with a comment `-- S<N> builder fix: <what>`, re-run that tool's own self-test / check, and
  report it first in your final reply.
- Never touch any existing map (Hub, Course_0..3, Lobby2, KiteRun, LanternRooftops, S1R* ..., gyms). Your maps are
  `S<N>R01..20` (through SetBuilder) and your finale.
- Files UTF-8, LF, ASCII-only code comments.
- Captures only through the Studio capture tools with the Studio window brought to the front; never the desktop; do not
  close the owner's apps.

## Finish
Studio in Edit, no probe leftovers, save_place, lock FREE. Notes `docs/art-revamp2/sets/S<N>-notes.md`: the finale's
route (sections, forks, checkpoints, banana list), the difficulty numbers, the probe table, fixes, PARKED list, rep build
results, anything the Gameplay run must do (e.g. set `finale = "<MapId>"` for your set in its generator / Sets.luau,
medal times). Do NOT edit HANDOFF.md, decisions.md or sets.md.
Final reply (plain, short): reps built (n / 20) and the 4 sampled results; the finale: map id, length, difficulty
numbers, what passed, what is parked; place version; screenshot and clip paths (absolute); requests for the Gameplay
run; what is unverified.

## Your set
### Set 4 - STORMKEEP (castle) - finale map id `Stormkeep`, display "The Empty Throne"
Story: the old vault-fortress where the first Zippits hoarded golden bananas; empty now, its machines still turning.
**Gimmick: the castle is ONE clocked machine.** Drawbridge planks, portcullises and rams all move on the bell's count
(server time): the player reads a room's rhythm, then crosses it. Beats to hit, in order: (A) the gatehouse: a pressure
plate opens the portcullis for a few seconds, a sprint through with the drawbridge planks sliding (timed planks);
(B) the wall-walk: crumbling battlements as a run-for-it chase with kick chimneys between towers; (C) the great hall:
phase / bell-beat platforms over the pit with battering rams (knock pendulums) crossing the line, a chandelier line
(swing rings / grapples) as the fast route; (D) the siege yard: a cannon up to the round tower, a lift, a key behind a
secret wall for the shortcut door; (E) the vault stair: everything on one rhythm up to the throne, the last banana
on the throne dais (Finish). Features from the set's pool: drawbridge (timed), trapdoor (flip), plate + gate, key door,
ram (pendulum Knock), cannon, lift, crumble, phase, kick, zip.
**Difficulty target:** min margin share 15-20 % on the main line, longest chain 5-6, 5 techniques, 6+ timed features:
score about 67-70 (Set 4's reps top out at 66; Set 5 starts at 68).
Extra small job for Set 4 only (5 minutes, in your Studio slot): see "Sets hub" below.

### Set 5 - FROSTPEEL (ice kingdom) - finale map id `Frostpeel`, display "Frozen Bloom"
Story: the highest seed's sapling bloomed once and froze mid-bloom; the glass peel holds the aurora.
**Gimmick: you never get your grip back.** Almost every floor is slick ice (speed is kept, not made); the only grip is
on small brazier decks. Beats: (A) the snow line: slick descents into jumps where you must arrive at speed (boost into
ice, ice rails); (B) the cloud field: fading cloud tufts and frost bubbles as a chain you cannot stand on; (C) the
blizzard gap: side gusts on a rhythm that carry or ruin long jumps, thin ice that sinks; (D) the spire climb: updrafts,
wind hoops and aurora wells (low gravity) upward, ice bridges (timed planks) that melt behind you; (E) the glass peel:
one long uninterrupted slide-rail-hoop chain around the frozen tree to the bloom (Finish). Features: slick ice, ice
rail, fading cloud, bubble, thin ice (sink), ice bridge (timed), aurora well (low gravity), hoops, gust, boost, kick,
drift.
**Difficulty target:** min margin share 10-15 %, longest chain 6-7, 5 techniques, 6+ timed: score about 75-78 (Set 5's
reps top out at 74; Set 6 starts at 80).

### Set 6 - THE FLICKERWEAVE (the world's loom) - finale map id `Flickerweave`, display "The Last Seed"
Story: the unfinished edge of the world, where islands are still being woven; running the course weaves the last seed
into a tree.
**Gimmick: the floor obeys the beat.** Beat (phase) blocks ARE the ground; colour-switch patches swap with each jump;
thread pipes carry you; and one feature from each earlier set returns as a "woven patch". Beats: (A) first stitch: beat
blocks alone, then with gaps at full sprint; (B) warp and weft: switch patches where every jump re-colours the route
ahead (plan two jumps ahead); (C) the five patches: a short burst of each earlier set (a Kite Line, a rope bridge or
puffcap, a gust or sinking patch, a timed drawbridge + ram, slick ice into a hoop) joined by thread pipes; (D) the
unravelling: fading / flipping ground with a ring run on a time limit as the speedrun line; (E) the pattern-tree: a
vertical beat-block climb with low gravity wells to the seed (Finish). Features: beat (phase), switch, pipe, ring run,
flip, cloud, bubble, low gravity, zip, puffcap, vault, lift + one from each set.
**Difficulty target:** min margin share 7-10 %, longest chain 7-8, 5 techniques, 6+ timed: score about 92-95 (Set 6's
reps top out at 91). This is the hardest thing in the game; it must still validate ALL PASS.

## Sets hub (Set 4's builder only; tiny)
Lobby2 is the hub that links to every set; the SETS browser is a menu owned by the Gameplay run. Build ONE new greybox
model `workspace.Maps.SetsHub` (Lobby2 itself is not touched; its collision checksum 503891245 must not change) at
Lobby2's Grand Gate threshold (coordinates from src/tools/maps/Lobby2.luau; O = world (6000, 200, 6000)): a non-colliding
CanTouch Part named `SetsGate` filling the gate opening, and six small non-colliding sign Parts `SetSign_1..6` with a
SurfaceGui each ("SET 1  PEELHAVEN" ... "SET 6  THE FLICKERWEAVE", names from biomes.md) in a row beside it. No scripts:
the Gameplay run wires `SetsGate` to open its SETS menu. Say in your reply that it is placed and where.
