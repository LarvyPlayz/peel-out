# Builder brief: SETS & REPS progression system (Opus child of the Gameplay Producer, 2026-12-11)

PEEL OUT is an original Roblox parkour game launching TONIGHT. The owner reshaped it: the game is SETS 1-6 (big difficulty steps,
each a district of the sky village) of ~20 REPS each (short stages, 20-60 s, each its own course map with best time, medals and a
leaderboard), each set ending in a FINALE (a big hand-made course). Set 1 stays free and easy forever; later sets are for players
who lock in; speedrunners race set totals. The Producer is generating the rep MAPS in parallel; you build the PROGRESSION SYSTEM.

Project root: C:\Users\Owner\.t3\scratch\2026-12-09-yo-so-i-m-gonna-934a0995 . Do the work yourself (no sub-agents). Effort high,
never max. Original IP only. Files UTF-8, LF, ASCII-only comments.

## Read first
- `src/ReplicatedStorage/Shared/Sets.luau` - THE CONTRACT (set metadata, rep ids "S<set>R<rr>", unlock rules, `Sets.index()`).
  Its `reps` arrays are filled by a generator; until Set 1 lands, develop against fake reps you add IN YOUR OWN test code only.
- `src/ReplicatedStorage/Shared/Config.luau` (end of file: reps are merged into `Config.CourseMaps` / `Medals` / `MinRunMs`).
- `src/ServerScriptService/MenuService.luau` (GoToCourse, course list, state remote), `SpeedrunService.luau` (`Finished`
  signal, `StartPart`, `Teleport`, `IsCourse`, InCourse), `DataService.luau` (`GetPB(player, mapId)`, profile.medals),
  `EconomyService.luau` (`Track`, quest templates), `Main.server.luau` (how services are required, self-tested and Init'ed).
- `src/StarterPlayer/StarterPlayerScripts/Menu.client.luau` (the polished top-bar pill + panels), `UIStyle.luau` (the style module:
  cream panels, lavender outline, Fredoka One, chunky buttons, one teal primary, gold = bananas only).
- `docs/ship/builder-A.md` (how the menus were built), `docs/STUDIO_LOCK.md` (MANDATORY for any Studio write / Play).

## Build
1. **`src/ServerScriptService/SetService.luau`** (new): remotes `SetsState` (S->C: per set {unlocked, beaten count, total ms if all
   beaten, finale done} and per rep {unlocked, pbMs, medal}) and `GoToRep` (C->S: validate the unlock rules from Sets.luau with the
   player's PBs via DataService, then do exactly what GoToCourse does for a course: cancel any run, set `InCourse` to the rep id,
   `SpeedrunService.Teleport` to its Start). Push state on join (after the profile loads), and after every
   `SpeedrunService.Finished` (a finish can unlock the next rep / set). Rate-limit the remote. `_selfTest()` for the pure unlock
   rule (a function taking a PB lookup), appended to Main's Studio self-test block like the others; `Init(remotes)` appended at the
   end of `Main.server.luau` (Main is append-only: re-read it right before writing).
2. **`src/StarterPlayer/StarterPlayerScripts/SetsMenu.client.luau`** (new): a SETS browser in the UIStyle look. Entry point: add a
   "SETS" tab to the existing top-bar pill IF that is a small, clean change in `Menu.client.luau` (keep everything else as it is;
   it is a Ship file - change only what the tab needs), otherwise its own pill button beside it. Panel: six set cards (district
   name, colour band, "12 / 20 reps", set total time, finale name + done mark, locked look with the unlock hint "Beat 15 reps of
   Set 1 or its finale"), and inside a set a grid of rep tiles (number, name, difficulty bar, medal, PB, locked tiles greyed with
   a lock). Tap a rep -> `GoToRep`. Mobile-safe (CoreUISafeInsets, UIScale like Menu does), keyboard / gamepad reachable if the
   existing menu supports it. After a rep finish, a small "NEXT REP 1-5 >" button (bottom centre, 6 s) that fires GoToRep.
3. **Keep the old course list clean:** in `MenuService.courses`, skip maps whose attribute `SetRep` is true (one small guarded
   condition; reps live in the SETS browser).
4. **Quests / economy (append-only):** in `EconomyService`, `Track(player, "rep_finished", 1)` comes from SetService on each rep
   finish; add two daily templates ("Finish 5 reps", "Earn Gold on a rep") and one weekly ("Finish a whole set"), following the
   file's existing quest() pattern and its solo / social rule.
5. Type-check every changed file: `cd tools-cache && rojo sourcemap peelout.project.json -o sourcemap.json && luau-lsp analyze
   --definitions=@roblox=globalTypes.d.luau --sourcemap=sourcemap.json <files>` (known noise: "Unknown require", pre-existing
   DataService / RoundService / Main remote-key errors). Add your two new scripts to `src/tools/Sync.luau`'s list (append).

## Rules
- Do NOT edit Movement, MoveMath, Juice, Config (except nothing - you should not need it), Sets.luau's contract fields, any map
  builder, or the Feature Library files. Shared files (HUD, Main) append-only.
- Studio: you may take the lock for ONE short slot at the end (push your scripts + one Play check on desktop and the Galaxy A06
  device profile: the SETS panel opens, a locked rep refuses, rep 1 teleports to its Start, a finish refreshes the state) - only if
  the lock is FREE; release it right after; never build maps. If the rep maps are not in the place yet, test with S1R01 only if
  present, else stop at the UI with fake data and say so.
- One test pass + one fix pass. Write `docs/ship/builder-sets.md` "Result" section at the end: files, what was verified, what not.

## Final reply
Files changed, the Studio check result (or why skipped), screenshots paths if any, open issues.

## Result (SETS builder, 2026-12-11)
Files: NEW `src/ServerScriptService/SetService.luau` (SetsState / GoToRep, pure `Compute` unlock rule + `_selfTest`, quest hooks),
NEW `src/StarterPlayer/StarterPlayerScripts/SetsMenu.client.luau` (SETS tab body + NEXT REP button); EDITED (small):
`Menu.client.luau` (SETS tab: ICONS/TITLES/tab list + RenderSets BindableFunction / SetsCommand BindableEvent hook, the
panel / scrim / scale / gamepad close stay Menu's), `MenuService.luau` (skip maps with attribute SetRep), `EconomyService.luau`
(dailies rep_5, rep_gold; weekly week_set = finish the LAST rep of any set, which only unlocks after every rep before it),
appended `Main.server.luau` (self-test + Init) and `src/tools/Sync.luau` (Sets, SetService, SetsMenu).
Type-check: luau-lsp clean apart from the known noise. Studio (place version 175, lock released):
- `[SelfTest] SetService passed: unlock rules`, no new errors in the console.
- No rep maps in the place yet, so the test used TEMPORARY fake Set 1 reps pointing at Course_0..3 (Studio-only Sets source,
  restored from disk afterwards): GoToRep on a locked rep did nothing; rep 1 teleported to Course_0's Start (2.8 studs), InCourse set.
- UI on desktop and the Galaxy A06 profile: the pill fits with 5 tabs; set cards, locked look + hint, rep grid (medal, PB, difficulty
  bar, locks), finale row; a server-pushed SetsState redraws the open panel live; a tile tap travels and closes the panel;
  the NEXT REP 1-2 button shows after a rep `finished` event (raised to clear the HUD's bottom chip).
- NOT verified live: a real finish firing SpeedrunService.Finished -> Refresh + Track (plugin-context requires get their own module
  copies, so no live profile to fake a PB); the MenuService SetRep filter (one guarded condition, reviewed only).
- Pre-existing Menu issue seen: tapping the empty area of a card falls through the panel to the scrim and closes it (panel
  frames are not Active). Ship file, left alone.
