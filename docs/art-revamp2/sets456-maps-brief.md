# SETS 4-6 as MAPS - brief (Oracle, 2026-12-11 ~20:00). REPLACES sets456-brief.md.

Your message names YOUR SET. Do the work yourself; no sub-agents; Claude only; never max effort; original design only.
Root: C:\Users\Owner\.t3\scratch\2026-12-09-yo-so-i-m-gonna-934a0995 . Studio id a7e9dd87-dd91-4495-86b4-253047d3aa0f.

**Re-read `docs/STEER.md` at the start of EVERY stage (now, before each Studio slot, before the probe, before the fix
pass) and obey its newest lines. Also re-read the map contract in `docs/art-revamp2/sets.md` each time: the Gameplay run
owns it and is rewriting it (map -> layer -> room). Where the contract says something different from this brief, the
contract wins.**

## What you build
ONE big themed, explorable MAP in greybox (owner: "like the lobby... Housing parkour: one big structure with layers,
each room its own unique creation; NEVER a straight line in the sky"). Hard: these three maps are for older players.
- **4 layers + a top.** Each layer = a hub (a hall, courtyard or deck you can stand around in) + **5 ROOMS** opening off
  it. 20 rooms. The **finale** is the top of the map: a longer showpiece run (60-100 s) to the map's landmark.
- **A room is a rep:** a short parkour challenge (15-45 s) with ONE memorable gimmick nobody else in the map has, ending
  in a golden banana. Rooms are loops or wings of the structure: you leave the hub through the room's door and the
  banana sits where the route comes back to (or above) the hub, so finishing a room puts you back in the hub without a
  teleport. Rooms on a layer can be played in any order.
- **Layers get harder**; the way up opens with **3 of the layer's 5 bananas** (a player may skip two rooms they hate).
- **Exploring pays:** at least 3 hidden golden bananas (behind a secret wall, a key door, off a roof nobody needs to
  visit) and at least 2 skill shortcuts between layers (a cannon, updraft, zip or kick chimney that skips a hub).
- **It is a PLACE:** one connected structure with an outside and an inside (walls, floors, towers, bridges), built so a
  player can read where they are. Every room and feature has its `why` (story + route) from your theme.
- **20 different ideas.** No two rooms share a gimmick. Use the whole Feature Library and the rides
  (`docs/art-revamp2/feature-library.md`); a room may combine two features, but its ONE idea must be nameable in five
  words ("ride the chandeliers across", "outrun the melting bridge").

## How (the Gameplay run's tools, unchanged)
- Data tables only (STEER 6): the map shell and every room are LevelBuilder entries (`src/tools/maps/LevelBuilder.luau`
  header = every `kind`), validated OFFLINE with `lune run tools/level/check.luau <dir>` (Reach on the live Config). Files:
  shell `src/tools/maps/<MapId>.luau` + `src/tools/maps/<mapid>/Shell.luau` (hubs, walls, stairs, gates, secrets,
  shortcuts), `L<k>R<n>.luau` (one room each, with fields `layer`, `room`, `name`, `idea`, `why`), `Finale.luau`.
  Pattern to copy: `src/tools/maps/LanternRooftops.luau` + `src/tools/maps/lanternrooftops/`.
- You MAY re-house pieces of the generated linear reps (`src/tools/maps/sets/S<N>.luau`) as raw material for rooms.
  Do NOT build the linear reps with SetBuilder.
- Numbers only from the live `src/ReplicatedStorage/Shared/Config.luau`, `Shared/Reach.luau`, `Shared/FeatureMath.luau`.
- Map contract until sets.md says otherwise (list these under "Assumptions"): map id below; origin world
  (18600, 200, 12000 + 900 * (N - 1)); footprint within 320 x 320, height within 340; `Start` in the layer-1 hub;
  `Bananas` = the 20 room bananas + the finale's last banana (`B<layer><room>`, finale `BF`); hidden ones in
  `GoldenBananas`; `Checkpoints` = one per hub; attributes `Set`, `Biome`, `LightingPreset` (from
  `src/tools/maps/Biomes.luau`, read-only), `DisplayName`, `MapKind = "SetMap"`; biome role colours applied as
  `SetBuilder.luau` does. Layer gate: use whatever the contract / FeatureKit provides for "opens at N bananas"; if
  nothing exists yet when you build, leave the way up OPEN, mark it with a Part named `LayerGate_<k>` carrying
  attributes `Need = 3`, `Layer = k`, and report it (the Gameplay run wires it). Append `Config.CourseMaps.<MapId> = true`
  (one line; re-read Config right before writing).
- You may not edit shared tools, services, menus, Movement, Juice, Kit, FeatureKit, FeatureLib, other maps. A blocking
  tool bug: smallest fix, marked `-- S<N> builder fix: ...`, reported first.

## Hard-but-fair, measured
Every hop passes `Reach.validate`. Per room report the curve's numbers (min margin share, chain, techniques, timed,
hops) and the score by the formula in `docs/art-revamp2/sets-curve.md`. Targets: Set 4 layers 1 -> 4 score 56 -> 66,
finale 67-70 (margins 20 -> 15 %); Set 5 layers 68 -> 75, finale 76-79 (15 -> 10 %); Set 6 layers 80 -> 91, finale
92+ (10 -> 7 %). The next landing is visible before the player commits; every moving thing has a tell; every launcher
has its catcher; a fall inside a room lands back in the hub or on the layer below (a fall costs time, not the map);
no landing shallower than 4 studs on a room's main line.

## Stages and budget (STEER 3-4)
1. DISK: the map plan first (one page in your notes: layers, hubs, the 20 room ideas in five words each + feature +
   why, secrets, shortcuts, the finale), then the tables, until `check.luau` prints ALL PASS for the whole directory.
2. STUDIO, one slot (`docs/STUDIO_LOCK.md` is mandatory: claim only when FREE or older than 45 min): build the whole map
   in ONE Edit-mode call. ONE scripted probe Play: three rooms (one each from layers 1, 2 or 3, and 4) + the finale +
   the way up between two layers + one secret; 2 deliberate misses. ONE fix pass. What still fails is parked (removed,
   logged). Screenshots (third person, Studio capture tool, window in front, never the desktop): the map from outside,
   two hubs, three rooms, the finale: into `docs/art-revamp2/shots/sets/S<N>/`. One 5-20 s progress clip in that same
   Play (`docs/progress-clips/` README rules + log line).
3. save_place, lock FREE, then git: `git add` ONLY your own new files, then
   `git -c user.name="PEEL OUT agents" -c user.email="agents@localhost" commit -am "Set <N> map"`.
Do not stop to ask: decide and list guesses under "Assumptions". Files UTF-8, LF, ASCII-only code comments. Greybox
only: no dressing, no meshes.

## Done means
Notes `docs/art-revamp2/sets/S<N>-notes.md` (the plan page, room table with difficulty numbers, probe table, fixes,
parked, Assumptions, requests for the Gameplay run). Final reply (short): rooms built n / 20 + finale; validator
result; probe results; gate / secret / shortcut status; place version; commit hash; shot + clip paths; Assumptions;
what is unverified.

## Your set
- **Set 4 = `Stormkeep`, "Stormkeep Castle".** A fortress on a crag: layer 1 the outer bailey and gatehouse, 2 the
  wall-walks and towers, 3 the great hall and galleries, 4 the keep's machine rooms, top = the vault stair to the empty
  throne. Theme rule: **the castle is one clocked machine** (bell-timed drawbridges, portcullises, rams). Room seeds
  (invent the rest): plate-and-portcullis sprint; chandelier swing line; battering-ram corridor; crumbling wall-walk
  chase; trapdoor floor (flip panels); siege cannon to a tower; kitchen lift shaft; key behind a secret wall; moat
  current under the drawbridge; bell-beat platforms over the pit. Also (Set 4 only, tiny): the "Sets hub" marker - a
  new model `workspace.Maps.SetsHub` at Lobby2's Grand Gate threshold (coordinates from `src/tools/maps/Lobby2.luau`,
  Lobby2 itself untouched): a non-colliding CanTouch Part `SetsGate` in the opening + six sign Parts `SetSign_1..6`
  ("SET 1 PEELHAVEN", "SET 2 VINEWILD", "SET 3 DUNEWAKE", "SET 4 STORMKEEP", "SET 5 FROSTPEEL", "SET 6 THE FLICKERWEAVE").
- **Set 5 = `Frostpeel`, "Frostpeel Palace".** An ice palace grown round a frozen tree: layer 1 the snow courts, 2 the
  ice halls, 3 the cloud terraces, 4 the spire, top = the slide-and-rail spiral to the frozen bloom. Theme rule: **you
  never get your grip back** (slick ice is Movement's own rule: read `Config.Ice` and compute arrival speeds). Room
  seeds: brazier-to-brazier ice hops; fading cloud stair; frost-bubble chain; thin-ice pond; melting bridge (timed
  planks) run; blizzard gust gap; aurora well (low gravity) climb; ice-rail luge; boost into a quarter pipe; sled cart.
- **Set 6 = `Flickerweave`, "The Flickerweave".** The world's loom at the edge of everything: layer 1 loose threads
  (beat blocks), 2 warp and weft (colour-switch patches), 3 the five patches (one room re-weaving each earlier set:
  harbour, jungle, desert, castle, ice), 4 the unravelling (flip / fade ground, ring runs), top = the pattern-tree
  climb to the last seed. Theme rule: **the floor obeys the beat.** Room seeds: beat-block sprint; switch-patch
  staircase; thread-pipe maze; ring run on a timer; low-gravity loom; a room that is one long flip floor; lift relay.
