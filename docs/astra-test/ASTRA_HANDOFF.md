# PEEL OUT: hand-off for GPT-6.3 Astra (written 2026-12-11, evening)

> **To the owner:** paste the "PROMPT" block below into GPT-6.3 Astra.
> - **Codex web needs GitHub.** It works on a GitHub repo, so this project would have to be pushed to a private repo first. It is already a local git repo; ask Claude and it will set that up.
> - **Codex web can't drive Studio, Blender or Obsidian.** It can do code and design work on the files.
> - **ChatGPT chat can't open your files.** Paste or attach the files it asks for.

---

## PROMPT (paste this)

You are joining PEEL OUT as a senior game developer. PEEL OUT is an original Roblox parkour game built by a team of AI agents for a human owner. It will be shown to investors and studios and on a TV segment about AI-made games, so the bar is "a real studio made this".

Read this whole hand-off first. Then read the files in "Read first" before changing anything. Work fast and finish things. List any guesses under an "Assumptions" heading at the end instead of stopping to ask.

**Your trial task:** see "Trial tasks" at the bottom. Pick task 1 unless the owner names another.

---

## 1. What the game is
- **Genre:** a fast, momentum parkour game on Roblox. Parkour first, tag modes second.
- **Player:** you play a "Zippit" collecting Golden Bananas in a cosy, magical sky-village world (Peelhaven) and beyond.
- **Core moves:**
  - sprint (walk 20 / sprint 30 studs/s)
  - slide
  - wall kick: the ONLY upward wall move. No climbing, no mantling.
  - swing rings
  - trampolines
- **Rides:** you catch them in the air without a button, keep your momentum, and the moment you let go decides where you fly. The swing rings are the "feel" benchmark.
  - Kite Line (zipline)
  - Peel Rail (grind rail)
  - Ribbon Post (corner swing)
  - Pinwheel
  - Glide Kite
- **Feature Library:** a growing set of 40+ parkour features (crumble planks, tilt rafts, cannons, wind, boost strips, timed planks and more) in families. Every feature is a real village object with a reason to be where it is.
- **Power-ups ("Peel Pops"):** Mario-style, temporary fruit pickups at fixed spots. Your look changes while one is active. They open fast and secret routes and are never sold.
- **Level structure (latest owner direction, 2026-12-11):**
  - **Sets:** 6 SETS, each one big themed MAP like the lobby, built to explore. They are NOT linear strips floating in the sky. Think Minecraft "Housing parkour".
  - **Layers and rooms:** each map has about 4–5 LAYERS; each layer has a hub plus 4–5 ROOMS. Each room is a "rep": a short challenge with its OWN unique creation, ending in a golden banana. That makes about 20 rooms per map.
  - **Progression:** rooms can be played in any order. N bananas open the next, harder layer. There are secrets and shortcuts, and a finale at the top.
  - **Difficulty:** the big jumps come BETWEEN sets, never between rooms. Set 1 is easy and free forever. Set 6 is genuinely hard, for older players and speedrunners: margins of about 5–10% and timing windows of about 0.15 s.
  - **Themes:** each set is its own biome (sky-village, jungle "Vinewild", desert "Dunewake", castle, ice, an original glitch realm…) in one consistent art style.
- **Systems already built:**
  - Play / Quests / Shop / Settings menus, using a shared UIStyle
  - daily rewards and quests, XP, badges, analytics
  - a pets shop with odds shown and PolicyService handling for paid random items
  - passes and products: their IDs are still 0, so nothing is for sale yet
  - an idempotent ProcessReceipt
  - session-locked saves (DataService), which an external review checked and which are now fixed
  - first-time hints, music, and a leaderboard ranked on XP

## 2. Hard rules (never break them)
- **Original IP only.** No decompiled or copied code, art, names or maps from any game. Learn principles only.
- **Fair:** nothing purchasable affects movement. Gold is for collectibles only.
- **Never remove an ability to fix feel.** Change how the move works instead.
- **No new upward wall moves.** No climbing or mantling. Wall-run is NOT approved.
- **Protected code:** `Movement.client.luau`, `MoveMath.luau` and `Juice.luau` must stay byte-identical unless the change is truly unavoidable, and then log why.
- **Old content:** never delete or alter the old Hub or Course_0…3.
- **Everything placed has a "why here?"** for both the route and the story.
- **Files:** UTF-8 with LF line endings. Shared files (`Config.luau`, `HUD.client.luau`, `Main.server.luau`) are append-only edits.
- **Measure, don't guess:** take gaps from the live `Shared/Config.luau` numbers and check them with the reachability validator.
- **Speed over ceremony:** build in big batches, test once, fix once. Take extra care only on graphics and on money/data code.

## 3. Where everything is
Project root (owner's PC): `C:\Users\Owner\.t3\scratch\2026-12-09-yo-so-i-m-gonna-934a0995`. It is a git repo; large binaries are git-ignored.

**Code: `src/`, synced into Studio.**

| Area | Files |
|---|---|
| `src/ReplicatedStorage/Shared/` | `Config.luau` (all tuning numbers), `MoveMath`, `RideMath`, `AirRideMath`, `FeatureMath`, `Reach.luau` (reachability validator), `Sets.luau` (set/layer/room data), `PetLook` |
| `src/ServerScriptService/` | `DataService`, `EconomyService`, `ShopService`, `SpeedrunService`, `SetService`, `ProgressService`, `GoldenService`, `PeelPopService`, `PowerupService`, `RoundService`, `RunGuard`, `MenuService`, `Main.server` |
| `src/StarterPlayer/StarterPlayerScripts/` | `Movement`, `Rides`, `Pinwheel`, `GlideKite`, `FeatureLib/`, `Features`, `PeelPops`, `Golden`, `HUD`, `Menu`, `SetsMenu`, `UIStyle`, `Onboarding`, `Pets`, `Music`, `Juice`, `Sfx`, `WorldFX`, `Ghost` |
| `src/tools/maps/` | map builders: `Lobby2.luau`, `KiteRun.luau` + `kiterun/Section*.luau`, `Kit.luau`, `sets/S*.luau`, plus the data-driven SetBuilder |
| `tools/level/` | `check.luau` (validate set data with Lune), `gen_sets.luau`, `register_set.luau` |

**Docs: `docs/` (also an Obsidian vault named "docs").**
- `docs/Home.md`: the owner's dashboard.
- `docs/art-revamp2/HANDOFF.md`: the master hand-off. §0b is the owner rules; §8 is Fable's run (Kite Run, Sets 4–6); §9 the systems/UI/money; §10 the Gameplay run (Feature Library, Sets 1–3).
- `docs/STEER.md`: live direction from the lead, newest at the top.
- `docs/STUDIO_LOCK.md`: only one agent writes to Studio at a time.
- `docs/art-revamp2/`:
  - `sets.md`, `sets-curve.md`: the set contract and difficulty curve
  - `sets456-maps-brief.md`: the CURRENT brief for Sets 4–6 as explorable maps (layers, hubs, 20 rooms, targets per set). `sets456-brief.md` is the older linear-finale version: superseded, keep only for its finale beat ideas.
  - `feature-art.md`: look and colour rules per feature family (gold = bananas only, teal = use, coral = tell)
  - `biome-kit-notes.md`: where the biome art stopped and tomorrow's first step
  - `feature-library.md`: every feature with its family, tag, status and in-world identity
  - `biomes.md`: the theme of each set
  - `parkour-features.md`: the ride specs
  - `kiterun-layout.md`
  - `decisions.md`: the decision log
  - `style.md`, `lighting.md`, `material-pass-guide.md`, `pipeline.md`: art, for later
- `docs/research/`:
  - `parkour-games.md`: comparable games and player opinions
  - `parkour-mechanics.md`: ride tuning and set pieces
  - `graphics-leap.md`: how to stop looking like Roblox
  - `vibe-coding-roblox.md`: how fast AI Roblox builders work
- `docs/ship/`: `launch-checklist.md`, `prices.md` (awaiting owner approval), `money-review.md`
- `docs/Memory/`: the team's long-term memory. **Read these:**
  - `MEMORY.md` (index)
  - `owner-working-style.md`
  - `design-notes.md` (owner taste)
  - `gameplay-feature-plan.md` (approved plan)
  - `lessons-mistakes.md` (★ = repeated mistakes)
  - `layout-gameplay-first.md`
  - `subagent-model-roles.md`
  - `roblox-toolchain.md`
- `docs/progress-clips/`: short clips of how the game improved.

**Studio:**
- Place 131986701742814, universe 10783170267, driven through the Roblox Studio MCP: `execute_luau`, play tests, screenshots.
- Latest saves are around version 184 or higher (see HANDOFF §10).
- Sync: run `python -m http.server 34873 --bind 127.0.0.1` in `src/`, then push with `ScriptEditorService:UpdateSourceAsync` (see `src/tools/Sync.luau`).
- Important: code run through MCP `execute_luau` lives in a separate Luau VM, so its `require()` gives different module copies. Test game code in Play.

**Tools:**
- **Type check:** `cd tools-cache && rojo sourcemap peelout.project.json -o sourcemap.json && luau-lsp analyze --definitions=@roblox=globalTypes.d.luau --sourcemap=sourcemap.json <files>`
- **Level check:** `lune run tools/level/check.luau`
- **Other installed tools:** Blender 5.3, driven headless (`src/art/blender/*.py`); The Better Baker; FFmpeg; jsfxr; Poly Haven CC0 textures in `assets/library/polyhaven/`.
- **Self-tests:** Play must print "[SelfTest] MoveMath passed" and "[SelfTest] RideMath passed", plus the other self-tests.

## 4. Current state (2026-12-11 evening)
- **Tonight is GREYBOX GAMEPLAY ONLY.** Graphics, biome art and dressing are scheduled for 2026-12-12.
- **Sets 1–3:** about 60 rep maps are built in Studio (Peelhaven, Vinewild, Dunewake). They are now being RE-HOUSED from linear strips into explorable layered maps, per the newest owner direction.
- **Sets 4–6 (Fable's run, stopped 2026-12-11 ~20:05): NOTHING is built in Studio and no room tables exist yet.**
  - Two Opus builders (Set 4 Stormkeep, Set 5 Frostpeel) were stopped while still reading the tools; they left no files in `src/`. Set 6 (Flickerweave) was never started. If `docs/art-revamp2/sets/S4-notes.md` or `S5-notes.md` exist, read them.
  - There is NO generated rep data for Sets 4–6: `src/tools/maps/sets/` only holds S1–S3 (the generator was cut back to sets 1–3 during the evening). Rooms for Sets 4–6 are written by hand as LevelBuilder tables.
  - Found by the Set 5 builder (details and a draft design in `docs/art-revamp2/sets/S5-notes.md`): **checkpoints are markers only** - a fall more than 70 studs below Start restarts the run from Start, so a map needs catch floors with a way back up (or a real checkpoint system from the Gameplay run). **The Set 5 targets in the brief conflict:** a 10–15 % margin with chain 6 / 5 techniques / 6+ timed scores 80–85, not 75–78; pick the margin (hardness) and let the score land where it lands. Measured: top speed on ice 43, a jump at that speed reaches 28.2 studs flat.
  - **Do first:** read `docs/STEER.md` (top section), the map → layer → room contract in `sets.md` (the Gameplay run was still writing it at the stop: check it is there), then `sets456-maps-brief.md`. Proposed map ids and origins: `Stormkeep`, `Frostpeel`, `Flickerweave` at world (18600, 200, 12000 + 900 × (set − 1)). The banana-count layer gate did not exist in FeatureKit at the stop.
  - **Difficulty curve is NOT signed off.** In `sets-curve.md` the rise inside a set (9–17 points) is larger than the step between sets (1–6 points): the opposite of the owner's rule. Suggested one-line generator change: `L = (set − 1) + 0.3 × (rep − 1) / 19`, `T = 7 + 16 × L` (about 5 points inside a set, about 11 between sets; the score tops out near 92).
- **Lobby2 (Peelhaven) is the real spawn since place v183**, still greybox: `ServerScriptService/Lobby2Spawn.server.luau` moves fresh characters there and wraps `SpeedrunService.HubSpawn` (a logged shortcut: fold it into SpeedrunService later). A greybox gate `Portal_KiteRun` on the spawn terrace leads to Kite Run (`src/tools/maps/kiterun/SectionLink.luau`). The planned `Maps.SetsHub` gate at the Grand Gate was NOT built.
- **Kite Run 2.0:** COMPLETE and probed (place v178): five sections, four feature branches (timed gangplanks, collapsing walkway, boost strip, Parcel Cannon finale), 10 main-line bananas, 503 parts, collision checksum 306098709 over 179, dressed by `src/tools/maps/KiteRunDress.luau` (re-run it after every rebuild). Notes: `kiterun-layout.md` (Batch 1–4), `sections/F_features.md`, `kiterun-dress-notes.md`.
  - A run ends when EVERY banana in `Bananas` is collected (SpeedrunService); `Finish` parts are not wired. `StarterPlayerScripts/FinishLast.client.luau` makes the highest-numbered banana count last on maps with attribute `FinishLast` (client-side only).
  - No real sprint lap was measured: `Config.Medals` / `MinRunMs` for KiteRun are unset on purpose (never derive MinRunMs from the 46 s walk-pace estimate).
- **Biome art (paused until 2026-12-12):** `biomes.md` + `src/tools/maps/Biomes.luau` define six biomes; five skies, variants `L2_Sand / L2_Ice / L2_Weave` and lighting presets `JUNGLE / DESERT / STORM / AURORA / WEAVE` are in the place (v182) but the presets are UNTUNED (never judged in Play). `BiomeDress.luau` is written, not run on any real map.
- **Feature Library:** wave 1 and power-ups are built; more waves are in progress.
- **Open with the owner:**
  - approving prices and creating the real passes/products
  - wall-run (not approved)
  - a better UI eventually

## 5. How the team works
- **Roles:** a lead agent orchestrates. The "Oracle" (Claude Fable) directs art and design and signs off. Opus builders build.
- **Process:** data-driven content (room tables, then a generic builder, then the validator), one Studio writer at a time, a checkpoint after every batch (a HANDOFF line, save_place, a git commit).
- **The owner wants:**
  - big ambition and fast results
  - real difficulty and depth: "not made for a five-year-old"
  - unique creations in every room
  - plain-English reports with screenshots

## 6. Trial tasks (pick one; the owner will compare the result with Claude's)
1. **Design one full set map as data.** Pick Set 4 (castle) unless `sets.md` says another set is free.
   - The map: a themed MAP with 4–5 layers, hubs, and 20 rooms with 20 DIFFERENT unique creations, using the Feature Library, rides and power-ups.
   - Placement: every placement includes a "why here".
   - Difficulty: it follows the curve in `sets-curve.md` and passes `lune run tools/level/check.luau`.
   - Output: the data-table file in the format of the existing `src/tools/maps/sets/S*.luau`, plus a one-page design doc.
2. **Five new Feature Library features** (including at least one new power-up) as modules, following the existing FeatureLib pattern, with Config tables, self-tests and in-world identities.
3. **A code review of the movement + rides feel pipeline.** Find causes of stutter, speed loss at catch/release, and camera jerk. Report only, with concrete fixes. Do not edit `Movement`.
4. **If you can watch video:** review the clips in `docs/progress-clips/` and `promo/footage/rough/`. Give timestamped feel and readability problems with fixes.
