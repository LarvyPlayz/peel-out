# Vibe-coding Roblox: what fast shippers do, and what PEEL OUT is doing wrong

Research sub-agent report, 2026-12-11 evening. Research only: nothing in Studio or `src/` was touched.

Scope: Roblox DevForum, Reddit (via a Reddit data provider, because direct scraping of reddit.com was blocked), GitHub, YouTube (titles and comments only, no transcripts), X, and public Discord listings.

**What I could NOT access**
- **Private Discord servers.** Only public invite pages and listings were reachable: r/vibecoding's Discord, Disboard tags, Hive Index.
- **YouTube video content.** I did not watch any videos; claims from YouTube come only from titles, descriptions and comments.
- **Ratings and counts.** Any upvote or view counts below are what the pages showed on 2026-12-11.

Every claim carries a link. Lines marked **(inference)** are my own reasoning from the evidence, not a quote.

---

## A. What we're doing wrong (blunt, ranked by time lost)

### 1. Art jobs hold the only Studio lock on a greybox-only night

**The problem.**
- The owner set tonight as GREYBOX NIGHT: "Art, dressing and biomes wait until tomorrow" (HANDOFF §0b).
- Even so, `docs/STUDIO_LOCK.md` showed the lock held at 17:50 by the "BIOME KIT builder … dress S1 reps".
- At 17:56 it was claimed again for "Lobby2 spawn + Portal_KiteRun".

So every greybox set build waits behind art and lobby work.

**What fast shippers do instead.**
- They put logic and procedural generation first. Visual placement is a separate, later pass, because it is the slow loop ([Andy.G, Medium](https://medium.com/@andy.a.g/i-built-a-roblox-game-using-only-ai-agents-heres-what-happened-ed57b553facc)):
  - "AI agents are absurdly good at writing Roblox server scripts."
  - Procedural placement of 500 blocks took "seconds".
  - Each visual iteration took "30-60 seconds", and "I spent more time debugging visual issues than I spent writing all the game logic."
- They build in vertical slices: "Select an integral aspect of your game, go in-depth till you like it, then go next" ([r/robloxgamedev](https://www.reddit.com/r/robloxgamedev/comments/1y6whqw/first_roblox_game_had_an_ai_do_the_studio_work/)).

### 2. One Studio place for everything, even though Studio supports several instances

**The problem.** The lock serialises all writers, and every Play session freezes every other agent.

**What Roblox and power users do instead.**
- Studio MCP has supported multiple Studio instances since March 2026. Since August, every tool call takes a `studio_id` ([Roblox announcement, Aug 2026](https://devforum.roblox.com/t/studio-mcp-multi-agent-improvements-and-connected-ai-clients/4820583); [Mar 2026](https://devforum.roblox.com/t/assistant-updates-studio-built-in-mcp-server-and-playtest-automation/4474643)).
- Roblox staff on two agents in one Studio: "if Studio goes into Play/Testing mode, that takes over the whole Studio … Tools targeting Edit datamodel would fail while playtest is ongoing" ([same thread](https://devforum.roblox.com/t/studio-mcp-multi-agent-improvements-and-connected-ai-clients/4820583)). Two agents in one place will always collide.
- The cautionary tale: xQc opened "5 separate Claude tabs all editing the same Roblox Studio … the 5 tabs keep fighting over Roblox Studio and crashing it". Moving to one Studio per tab made the "PC start dying", and after 4 streams "the game is not even playable yet" ([X thread, 8.9k likes](https://x.com/dummerspast39/status/2131349958741602342)).
- The lesson: **2 Studios, not 5**. Partition the work by data, not by tabs.
- The community MCP has "worktree test isolation": each run gets its own build, plugin artifacts, Studio instance and test state ([Chrrxs/robloxstudio-mcp CONTEXT.md](https://raw.githubusercontent.com/Chrrxs/robloxstudio-mcp/main/CONTEXT.md)).

**Why this is cheap for us (inference).** Sets are already DATA (`src/tools/maps/sets/S*.luau` + `SetBuilder`). A second Studio can build and probe Sets 4–6 alone. The canonical place then just runs `SetBuilder(4..6)` once at the end.

### 3. Too much ceremony per job: review-before-dispatch, Oracle sign-off, many hand-offs

**The problem.** For generated greybox data, our validator (`lune run tools/level/check.luau`) is a better reviewer than a Fable read-through.

**What others found.**
- The roblox-brain skill author removed their "collaboration mode" skill because "It made agents stop and ask questions way too often" ([DevForum](https://devforum.roblox.com/t/roblox-brain-a-roblox-skill-library-for-ai-coding-agents/4894055)).
- They also found that "the long reference files mostly went unread". They cut the pack from 1.2 MB to 222 KB ([same](https://devforum.roblox.com/t/roblox-brain-a-roblox-skill-library-for-ai-coding-agents/4894055)).
- A user's slow Roblox build (it ran from 2 AM to 1 PM) with a strict reviewer model got this diagnosis: "It's probably overthinking and checking due to your own instructions" ([r/ClaudeGameDev](https://www.reddit.com/r/ClaudeGameDev/comments/1xryya7/does_roblox_developing_take_long_for_anyone_else/)).
- The owner said the same thing twice ("playtesting … way too much"), as recorded in `lessons-mistakes.md`.

### 4. Play-testing through Studio as the main check

**What fast shippers say.**
- A DevForum regular who has used the Studio MCP for months: "used only to understand better something (NEVER for testing or playtesting … because it takes a lot of time)". They keep "2-3 terminal windows that do in parallel 3 different tasks, and meanwhile they work I playtest the previous ones" ([DevForum](https://devforum.roblox.com/t/what%E2%80%99s-your-setup-to-use-claude-code/4684713)).
- A user on the Roblox announcement thread: "1-2 player tests work, but they take very long to load" ([DevForum](https://devforum.roblox.com/t/studio-mcp-multi-agent-improvements-and-connected-ai-clients/4820583)).

**The fix.** Gate on the offline validator plus a single scripted probe per set, not per rep. Section B has the details.

### 5. Testing live state with `execute_luau`, which runs in a different VM

**The problem.** We already logged that `execute_luau` gets its own copy of ModuleScripts.

**Known fixes.**
- The roblox-pi-template ships an `MCPBridge.server.luau`, because "plugins (including MCP) run in a separate Luau VM from game scripts. Without the bridge, `require()` returns different module instances" ([AGENTS.md](https://github.com/dnouri/roblox-pi-template/blob/main/AGENTS.md)).
- Chrrxs's MCP has `eval_server_runtime` / `eval_client_runtime`, which "use the same `require` cache as your game scripts" ([repo](https://github.com/Chrrxs/robloxstudio-mcp)).

### 6. A lead that waits on children, and steering that only arrives between turns

**How fast solo shippers work.**
- They run independent jobs in parallel and review earlier output while the next job runs ([DevForum, mattqdev](https://devforum.roblox.com/t/what%E2%80%99s-your-setup-to-use-claude-code/4684713)).
- "run a prompt, take 10 min to review, take another 10 to write, then chill … while it's running" ([r/RobloxAiDevelopers](https://www.reddit.com/r/RobloxAiDevelopers/comments/1y86r0z/just_got_claude_pro_subscription/)).

**Our fix (inference).**
- Background delegates only.
- The lead never blocks on a child.
- Steering goes into a file (`docs/art-revamp2/STEER.md`) that every builder re-reads at each stage boundary. That avoids the "message arrives only when the turn ends" problem we already hit ("No GPT didn't stop GPT jobs", `lessons-mistakes.md`).

### 7. Token burn from long contexts and big reads

**The evidence.**
- "most of your token usage comes from the Ai reading previous text … It's better to get it right the first time than have your LLM waste tokens rereading the whole convo" ([r/RobloxAiDevelopers](https://www.reddit.com/r/RobloxAiDevelopers/comments/1y86r0z/just_got_claude_pro_subscription/)).
- Start a new chat per topic or use `/compact` ([DevForum](https://devforum.roblox.com/t/what%E2%80%99s-your-setup-to-use-claude-code/4684713)).
- Asking for all scripts in a place "instantly kills the chat" ([DevForum robloxstudio-mcp thread](https://devforum.roblox.com/t/v260-roblox-studio-mcp-speed-up-your-workflow-by-letting-ai-read-paths-and-properties/3707071)).

**What it means for us.** Our builders read HANDOFF.md (251 lines) plus 7 memory files before every job. That is fine for the lead and wasteful for a builder whose job is "run SetBuilder(4)".

### 8. A homemade sync server that dies (the 2-hour limit) while an official two-way sync exists

**The evidence.**
- Studio Script Sync is fully released (June 2026). It is two-way, resumes on reopen, and has a conflict dialog ([announcement](https://devforum.roblox.com/t/full-release-studio-script-sync/4688454)).
- Roblox's own AI guide uses Script Sync + MCP + Git as the standard harness ([Creator Hub: Build with a coding harness](https://create.roblox.com/docs/ai/coding-harness)).
- One user: "pretty nice if you often use multiple parallel AI agents. It lower crash/disconnect rates, and improve speed" ([same announcement thread](https://devforum.roblox.com/t/full-release-studio-script-sync/4688454)).

**Caveat.** Switching mid-night is risky (already noted in `roblox-toolchain.md`). Do it between runs.

### 9. No Git

**The problem.** HANDOFF §1 says: "Originals of the 4 edited scripts were never committed (no git)."

**What everyone else does.** Every serious setup in this research uses Git so agent edits are reviewable diffs:
- [vi3w guide](https://vi3w.in/guides/roblox-mcp-vs-rojo)
- [Roblox harness guide](https://create.roblox.com/docs/ai/coding-harness)
- [r/robloxgamedev](https://www.reddit.com/r/robloxgamedev/comments/1xivmfa/anyone_here_building_roblox_games_with_an_mcp/): "rojo plus git makes it way easier to review what it actually changed."

Without Git we pay for "diff against place version 152" archaeology.

### What we're already doing right (keep it)

- **Data-driven sections + an offline reachability validator.** This is more advanced than anything public I found for obby or parkour content. Public obby generators are random stage-clone systems:
  - [Self Generating Obby](https://devforum.roblox.com/t/self-generating-obby/770424)
  - [Obby Generator "2 clicks"](https://devforum.roblox.com/t/obbyobstacle-course-generator-create-an-obby-in-just-2-clicks/2541222?page=2)
  - [random generator help thread](https://devforum.roblox.com/t/random-obby-generation-problem/4877543)
- **A spec before the build, and decisions logged.** It matches advice like "write the spec first" ([r/RobloxAiDevelopers](https://www.reddit.com/r/RobloxAiDevelopers/comments/1yeofzl/four_small_roblox_games_all_coded_with_claude/)) and the 970-line plan "Claude followed … like a recipe" ([Andy.G](https://medium.com/@andy.a.g/i-built-a-roblox-game-using-only-ai-agents-heres-what-happened-ed57b553facc)).
- **Type-checking with luau-lsp before pushing**, and Studio used for instances and tests while code lives on disk ([vi3w](https://vi3w.in/guides/roblox-mcp-vs-rojo)).

---

## B. Top 10 changes for TONIGHT (ranked by speed gain)

Goal: Sets 1–6 greybox reps + finales + progression. State on disk:
- Set 1 is in Studio.
- S1–S3 data is generated.
- `gen_sets.luau` is being extended for Sets 4–6.
- Finales: Kite Run 2.0 and Lantern Rooftops exist; Set 3's finale and the three Set 4–6 finales (Stormkeep, Frostpeel, Flickerweave) are not built.

### 1. Freeze art in Studio until all six sets are built

**What changes.**
- The lock is greybox-only tonight.
- Art builders keep working in Blender and on disk, with no Studio claims.
- Add one line to `STUDIO_LOCK.md`: "Tonight: only SetBuilder / LevelBuilder / progression jobs may claim."

Evidence: A1.

### 2. Run a second Studio instance for Sets 4–6

**What changes.**
1. Save a copy of the place to a local file (e.g. `PeelOut_Sets456.rbxl`).
2. Open it as a second Studio.
3. The Fable run targets it by `studio_id` from `list_roblox_studios` and has its own lock line.
4. At the end, the canonical place just runs `SetBuilder(4)`, `SetBuilder(5)`, `SetBuilder(6)` plus the finale LevelBuilder tables, all from the same files on disk. That is one short lock slot.

**Limits.**
- Cap it at 2 Studios: the xQc thread shows what 5 do to a PC.
- Don't Script-Sync the same folder from both Studios; Roblox warns about overwrites ([Script Sync FAQ](https://devforum.roblox.com/t/full-release-studio-script-sync/4688454)).

Evidence: A2.

### 3. Build each set in ONE Edit-mode call, and gate on `check.luau`

**What changes.**
- `lune run tools/level/check.luau` on the set's data is the gate. Exit 0 means it may be built.
- Then one `execute_luau` (Edit) runs `SetBuilder(N)`.
- No Play per rep, no screenshots per rep.

This is Andy.G's "procedural generation (block grids)" category: done by AI in seconds ([Medium](https://medium.com/@andy.a.g/i-built-a-roblox-game-using-only-ai-agents-heres-what-happened-ed57b553facc)).

### 4. ONE scripted probe Play per set, with a hard test budget

**What changes.**
- Each set gets 1 Play session that does all of this:
  1. Starts a run on reps 1, 10 and 20.
  2. Teleports through checkpoints.
  3. Asserts that start, count and finish fire.
  4. Asserts that the unlock moves to the next rep.
  5. Reads `get_console_output`.
- The probe uses `character_navigation` / `user_keyboard_input` per Roblox's playtest automation ([announcement](https://devforum.roblox.com/t/assistant-updates-studio-built-in-mcp-server-and-playtest-automation/4474643)).
- If it fails: one fix pass, then park the rep and move on. That is the owner's rule; enforce it with "Play budget: 1 (+1 fix)" written in each brief.
- Prior art for budgets: "Give each tester a distinct goal, skill profile, and failure budget" ([r/ClaudeWorkflows](https://www.reddit.com/r/ClaudeWorkflows/comments/1xaajqr/workflow_building_a_roblox_game_with_claude_code/)).

### 5. Fable reviews the CURVE once, not every job

**What changes.**
- For tonight's greybox, Fable signs off `sets-curve.md` and the generator parameters once.
- After that, the validator is the reviewer and builders run without per-job pre-dispatch review.
- Keep the full Oracle loop for art tomorrow. This matches the owner's "speed on gameplay, care on graphics" (`owner-working-style.md`).

Evidence: A3.

### 6. Finales as data, not hand-placed

**What changes.**
- Write the remaining finales (Set 3's, Stormkeep, Frostpeel, Flickerweave) as `LevelBuilder` tables from `FeatureKit` constructors, exactly like Lantern Rooftops (`Section{A..D}.luau`).
- Validate offline, then build in one call.

Why: "Never ask Claude to position things 'aesthetically' — it can't see what it's doing" ([Andy.G](https://medium.com/@andy.a.g/i-built-a-roblox-game-using-only-ai-agents-heres-what-happened-ed57b553facc)). Tables plus the validator sidestep that.

### 7. Lead never blocks; steer through a file

**What changes.**
- Every builder runs as a background delegate.
- The lead does small merges (Config, Sets.luau) inline while children work.
- Create `docs/art-revamp2/STEER.md`. Every brief says: "re-read STEER.md before each stage; obey it over this brief."

Evidence: A6 **(inference for the file mechanism)**.

### 8. Slim builder context

**What changes.**
- A builder's brief carries only what it needs:
  - the paths it touches,
  - the live Config numbers it needs,
  - the test budget,
  - the done criteria,
  - "read X only if blocked".
- Builders do NOT read the full HANDOFF and all memory files.
- Start a fresh session per set instead of one long run.
- Use Opus at high effort, never max.

Evidence: A7.

### 9. Reports with an "Assumptions" section instead of stop-and-ask

**What changes.**
- Builders decide, log the choice, and keep going.
- The lead or Fable read the assumptions list once at the end of the batch.
- The source tip: "have code generate a report on what it did and to include a section for anywhere that it guessed/assumed and any questions it has" ([r/RobloxAiDevelopers](https://www.reddit.com/r/RobloxAiDevelopers/comments/1y86r0z/just_got_claude_pro_subscription/)).
- Combine it with "stop and ask when the spec is ambiguous" only at SPEC time ([r/RobloxAiDevelopers](https://www.reddit.com/r/RobloxAiDevelopers/comments/1yeofzl/four_small_roblox_games_all_coded_with_claude/)), never mid-build (see roblox-brain in A3).

### 10. `git init` before the next big push

**What changes.**
1. Run `git init` with a `.gitignore` for `*.rbxl*`, `tools-cache/` and `assets/library/`.
2. Commit after each set builds.
3. Use the diff as the review.

Evidence: A9. It takes two minutes and saves an hour of "diff against place version N" the first time something regresses.

**Not tonight, but next.**
- Switch to Script Sync (A8).
- Add Chrrxs's MCP for `eval_server_runtime` and `multiplayer_playtest` (section D).
- Add headless validator runs through Open Cloud Luau Execution (section D).

---

## C. Useful prompts and rules files (quoted, linked)

### 1. Roblox's official end-to-end harness check

From [Creator Hub: Build with a coding harness](https://create.roblox.com/docs/ai/coding-harness):

> "Use the Roblox MCP connection to verify Script Sync is working properly. Make some changes to Test.server.luau, add new scripts in the other two folders, and verify the output of each. Run game:GetService("InstanceFileSyncService"):GetStatus(instance) in each script to verify the sync status. When you're done, delete all three scripts."

### 2. roblox-pi-template `AGENTS.md`

From [dnouri/roblox-pi-template](https://github.com/dnouri/roblox-pi-template/blob/main/AGENTS.md):

> "`studio_run_code` is for debugging and inspection only"

> "Rojo syncs files instantly, but a running game caches scripts on first `require()` … Do NOT use `studio_run_code` to test changes without a restart — you'll be testing stale code."

> "If `studio_run_code` returns "Request timed out", Studio is not connected. Do NOT retry"

> "Roblox plugins (including MCP) run in a separate Luau VM from game scripts. Without the bridge, `require()` returns different module instances"

> "`Model:PivotTo(cf)` positions the model's pivot point at `cf`, not the PrimaryPart. Imported meshes … often have pivot offsets"

### 3. vi3w: the one-line split rule

From [vi3w guide](https://vi3w.in/guides/roblox-mcp-vs-rojo):

> "Edit scripts only in src/. Use MCP for instances and playtests. Never edit synced scripts inside Studio."

### 4. MSayib `roblox-dev-skill` `SKILL.md` (MCP constraints)

From [SKILL.md](https://github.com/MSayib/roblox-dev-skill/blob/master/SKILL.md):

> "`execute_luau` accepts `Edit`/`Client`/`Server`, whereas `multi_edit` accepts **`Edit` only** (stop playtest first) and `script_read` first so `old_string` matches"

> "`save_place` … **never publishes**; don't call every edit"

> "`start_stop_play` → `character_navigation` / `user_keyboard_input` / `user_mouse_input` → `execute_luau` (`Server`/`Client` attribute assertions) → `screen_capture` / `video_capture` … → stop playtest → `save_place` only when asked."

### 5. AshExplained `roblox-skills`: playtest QA and level design

From [roblox-playtest-qa](https://raw.githubusercontent.com/AshExplained/roblox-skills/main/roblox-playtest-qa/SKILL.md):

> "Report Format — Return: What was tested. Evidence gathered, including screenshots or console results … Pass/fail by area. Bugs or risks ranked by player impact."

From [roblox-world-level-design](https://raw.githubusercontent.com/AshExplained/roblox-skills/main/roblox-world-level-design/SKILL.md):

> "Spawn facing the first objective or landmark. First action reachable within 10-30 seconds … Safe space before challenge space … Rewards immediately after effort … Hidden secrets off the main path, not on the onboarding path."

The pack's main idea is a "vertical-slice workflow (PRD → issues → triage) that stops the AI from trying to build a whole game in one broken pass" ([README](https://github.com/AshExplained/roblox-skills)).

### 6. roblox-brain: getting skills to actually load

> "agents often skip installed skills on quick edits. The README has a short note to add to your AGENTS.md or CLAUDE.md that fixes this"

> "Opus 5.5 seems to be quite stubborn about loading skills in general without being told to do so"

Both from [DevForum](https://devforum.roblox.com/t/roblox-brain-a-roblox-skill-library-for-ai-coding-agents/4894055).

### 7. Practitioner tips (Reddit and DevForum)

- **Spec first, then a test place.** "write the spec first, and tell it to stop and ask when the spec is ambiguous instead of writing a guess and rewriting it twice … keep one small test place where you can press Play and look, rather than trusting the diff." ([link](https://www.reddit.com/r/RobloxAiDevelopers/comments/1yeofzl/four_small_roblox_games_all_coded_with_claude/))
- **Assumptions section.** "include a section for anywhere that it guessed/assumed and any questions it has resulting from the pass" ([link](https://www.reddit.com/r/RobloxAiDevelopers/comments/1y86r0z/just_got_claude_pro_subscription/))
- **Research first, document before compacting.** "telling Claude 'research this before starting' gives me incredible results … I also have it document everything at every step, especially before compacting" ([link](https://www.reddit.com/r/ClaudeGameDev/comments/1xryya7/does_roblox_developing_take_long_for_anyone_else/))
- **Aligned `=` signs break `multi_edit`.** "the '=' signs are all aligned. This alignment is what causes the whitespace issue" ([DevForum](https://devforum.roblox.com/t/what%E2%80%99s-your-setup-to-use-claude-code/4684713)). Keep StyLua formatting and never column-align in generated Luau.
- **Old APIs and client-side logic.** "it'll confidently write code using old or made-up api calls … it also loves putting logic on the client" ([link](https://www.reddit.com/r/robloxgamedev/comments/1xivmfa/anyone_here_building_roblox_games_with_an_mcp/)).

### Adapted prompt block for PEEL OUT builders (paste at the top of every greybox brief)

```text
ROLE: PEEL OUT greybox builder (Opus, effort high). Tonight = GREYBOX ONLY. No art, no dressing, no lighting.

INPUTS (read only these unless blocked): <paths>, Shared/Config.luau (live numbers; never numbers from comments),
docs/art-revamp2/sets.md + sets-curve.md, docs/art-revamp2/STEER.md (re-read before EVERY stage; it overrides this brief).

SPLIT: code and data live on disk in src/. Studio MCP is for building instances, Play probes and reading logs only.
Never edit a synced script inside Studio. execute_luau runs in a separate VM: test live state via remotes/attributes,
not by requiring services. multi_edit = Edit mode only; stop Play first.

LOOP PER SET (no deviations):
 1. Generate/edit data on disk -> `lune run tools/level/check.luau <dir>` must exit 0 (this IS the review).
 2. luau-lsp type check on changed files; files UTF-8 + LF, ASCII comments, no column-aligned '='.
 3. Claim the lock (or use your own Studio by studio_id). ONE execute_luau (Edit): SetBuilder(N) / LevelBuilder(table).
 4. PLAY BUDGET: 1 probe session (+1 only if a fix is needed). Probe reps 1, 10, 20 + finale: start, count, finish,
    unlock-next, get_console_output = no new errors. If still failing after the fix: park that rep, log it, move on.
 5. save_place once per set, release the lock, update HANDOFF §10 in <= 5 lines.

DECISIONS: do not stop to ask mid-build. Decide, then log it under "Assumptions" in your report.
Ask only if the spec itself contradicts Config or the validator.

REPORT (<= 25 lines): what was built (set, reps, finale) / validator result / probe result per area (pass/fail)
/ bugs ranked by player impact / Assumptions / place version / lock released yes/no.
```

---

## D. Tools to add

| Tool | What it buys us | Install | When |
|---|---|---|---|
| **Second Studio instance** (built in) | Parallel set building and Play without lock waits; route calls by `studio_id` ([docs](https://create.roblox.com/docs/studio/mcp), [announcement](https://devforum.roblox.com/t/studio-mcp-multi-agent-improvements-and-connected-ai-clients/4820583)) | File → Save to File a copy, open it in a second Studio; `list_roblox_studios` gives the ids | **Tonight** |
| **Git** | Reviewable agent diffs, cheap rollback ([Roblox harness guide](https://create.roblox.com/docs/ai/coding-harness)) | `winget install --id Git.Git -e --source winget` (if missing), then `git init` | **Tonight** |
| **Studio Script Sync** (built in, full release Jun 2026) | Replaces our http.server + UpdateSourceAsync; two-way; conflict dialog ([announcement](https://devforum.roblox.com/t/full-release-studio-script-sync/4688454), [docs](https://create.roblox.com/docs/scripting/sync)) | Studio Explorer: right-click a service → Script Sync → "Sync to…" a folder. The owner must do it once. Not on two Studios for the same folder. | Next run |
| **Chrrxs/robloxstudio-mcp** (community, fork of boshyxd) | `eval_server_runtime` / `eval_client_runtime` share the game's `require` cache (fixes our separate-VM problem); `solo_playtest` / `multiplayer_playtest`; `get_runtime_logs`; non-pausing `breakpoints`; `capture_video` with a storyboard ([repo](https://github.com/Chrrxs/robloxstudio-mcp)). Roblox users on the official thread call it more capable ([thread](https://devforum.roblox.com/t/studio-mcp-multi-agent-improvements-and-connected-ai-clients/4820583)). | `claude mcp add robloxstudio -- npx -y @chrrxs/robloxstudio-mcp@latest --auto-install-plugin`, then fully restart Studio. Read-only variant: `@chrrxs/robloxstudio-mcp-inspector` | Next run (it adds a second plugin; trial it on the copy place first) |
| **Open Cloud Luau Execution** | Runs Luau headlessly on a place version in Roblox's cloud: tests, reach checks and procedural generation with no local Studio, so it parallelises freely ([docs](https://create.roblox.com/docs/cloud/reference/features/luau-execution); sample pipeline [Roblox/place-ci-cd-demo](https://github.com/Roblox/place-ci-cd-demo)) | An Open Cloud API key scoped to the experience with place-version write + Luau-execution permissions; follow place-ci-cd-demo (Rojo build → upload version → execute task) | This week |
| **Jest-Lua** | Real unit tests in-engine; runs via Open Cloud for CI ([jest-roblox](https://github.com/Roblox/jest-roblox), [jest-lua docs](https://jsdotlua.github.io/jest-lua/), [guide](https://simplified.media/guides/roblox-unit-testing)) | Add Jest Lua to `wally.toml` per the docs, then `wally install` (wally is already installed) | This week |
| **roblox-brain skills** | Short skills limited to "traps, exact limits and recent API changes"; tested on 85 real cases with Opus 5.5 ([DevForum](https://devforum.roblox.com/t/roblox-brain-a-roblox-skill-library-for-ai-coding-agents/4894055)) | `npx skills add TabooHarmony/roblox-brain` | Optional |
| **EL4CTEO/roblox-skills** (23 skills) | API-current Luau, networking, security, testing and studio-mcp skills ([repo](https://github.com/el4cteo/roblox-skills)) | `git clone https://github.com/EL4CTEO/roblox-skills.git && cd roblox-skills && ./scripts/install.sh --agent claude --global` | Optional; pick one pack, not three |
| **Procedural Models** (built in, full release) | Parameter-driven models from a generator module; fits FeatureKit pieces (platform length, rail curve) ([announcement](https://devforum.roblox.com/t/full-release-procedural-models-build-parametrized-3d-models-with-code-or-ai/4642542?page=2), [docs](https://github.com/Roblox/creator-docs/blob/main/content/en-us/parts/procedural-models.md)) | Built in; also `get_best_practices(query: "ProceduralModel")` | After greybox |

**Already installed, use more:** `lune` (offline validator), `luau-lsp`, `selene`, `stylua`, and Studio's built-in `video_capture` / `character_navigation` / `rbx-unit-test` skill.

**Seen and skipped:**
- WEPPY toolkit ([DevForum](https://devforum.roblox.com/t/weppy-roblox-ai-toolkit-roblox-studio-mcp-with-sync-playtest-and-ui-studio/4588907?page=2)), Bricklayer editor, Vibe Code City plugin ([DevForum](https://devforum.roblox.com/t/vibe-code-city-a-plugin-for-professional-vibe-coders/4571091)), StudioSync ([glama](https://glama.ai/mcp/servers/GuHamYaiXD/StudioSync)). Each duplicates something we have or adds another sync layer.
- Obby "kits" and Toolbox generators: they are random stage-clone systems with no reachability maths ([1](https://devforum.roblox.com/t/self-generating-obby/770424), [2](https://devforum.roblox.com/t/obbyobstacle-course-generator-create-an-obby-in-just-2-clicks/2541222?page=2)). Our generator plus validator is already better.

---

## E. Sources

### Official Roblox
- https://create.roblox.com/docs/studio/mcp
- https://create.roblox.com/docs/ai/coding-harness
- https://create.roblox.com/docs/cloud/reference/features/luau-execution
- https://devforum.roblox.com/t/studio-mcp-multi-agent-improvements-and-connected-ai-clients/4820583
- https://devforum.roblox.com/t/assistant-updates-studio-built-in-mcp-server-and-playtest-automation/4474643
- https://devforum.roblox.com/t/full-release-studio-script-sync/4688454
- https://devforum.roblox.com/t/full-release-procedural-models-build-parametrized-3d-models-with-code-or-ai/4642542?page=2
- https://github.com/Roblox/place-ci-cd-demo
- https://github.com/Roblox/jest-roblox
- https://github.com/Roblox/creator-docs/blob/main/content/en-us/parts/procedural-models.md

### DevForum community
- https://devforum.roblox.com/t/what%E2%80%99s-your-setup-to-use-claude-code/4684713
- https://devforum.roblox.com/t/v260-roblox-studio-mcp-speed-up-your-workflow-by-letting-ai-read-paths-and-properties/3707071
- https://devforum.roblox.com/t/roblox-brain-a-roblox-skill-library-for-ai-coding-agents/4894055
- https://devforum.roblox.com/t/we-built-a-full-game-with-2-people-using-ai-in-studio-heres-the-tool/4308613
- https://devforum.roblox.com/t/weppy-roblox-ai-toolkit-roblox-studio-mcp-with-sync-playtest-and-ui-studio/4588907?page=2
- https://devforum.roblox.com/t/beta-open-cloud-engine-api-for-executing-luau/3172185?page=4
- https://devforum.roblox.com/t/self-generating-obby/770424
- https://devforum.roblox.com/t/obbyobstacle-course-generator-create-an-obby-in-just-2-clicks/2541222?page=2
- https://devforum.roblox.com/t/random-obby-generation-problem/4877543
- https://devforum.roblox.com/t/vibe-code-city-a-plugin-for-professional-vibe-coders/4571091

### Reddit
- https://www.reddit.com/r/robloxgamedev/comments/1xs7l2k/how_to_actually_make_roblox_games_with_claude_not/
- https://www.reddit.com/r/robloxgamedev/comments/1y6whqw/first_roblox_game_had_an_ai_do_the_studio_work/
- https://www.reddit.com/r/robloxgamedev/comments/1xivmfa/anyone_here_building_roblox_games_with_an_mcp/
- https://www.reddit.com/r/robloxgamedev/comments/1vf2xz8/what_is_your_current_roblox_dev_workflow/
- https://www.reddit.com/r/RobloxAiDevelopers/comments/1yeofzl/four_small_roblox_games_all_coded_with_claude/
- https://www.reddit.com/r/RobloxAiDevelopers/comments/1y86r0z/just_got_claude_pro_subscription/
- https://www.reddit.com/r/ClaudeWorkflows/comments/1xaajqr/workflow_building_a_roblox_game_with_claude_code/
- https://www.reddit.com/r/ClaudeGameDev/comments/1xryya7/does_roblox_developing_take_long_for_anyone_else/
- https://www.reddit.com/r/claudeskills/comments/1wsdql0/23_roblox_skills_for_your_workflow/
- https://www.reddit.com/r/roblox/comments/1y9ml27/every_game_literally_looks_the_same_now_because/ (player backlash: "black and orange and overly smooth" AI look; supports our own-art-language plan)

### GitHub and guides
- https://github.com/Chrrxs/robloxstudio-mcp
- https://raw.githubusercontent.com/Chrrxs/robloxstudio-mcp/main/CONTEXT.md
- https://github.com/dnouri/roblox-pi-template/blob/main/AGENTS.md
- https://github.com/MSayib/roblox-dev-skill/blob/master/SKILL.md
- https://github.com/AshExplained/roblox-skills
- https://raw.githubusercontent.com/AshExplained/roblox-skills/main/roblox-playtest-qa/SKILL.md
- https://raw.githubusercontent.com/AshExplained/roblox-skills/main/roblox-world-level-design/SKILL.md
- https://github.com/el4cteo/roblox-skills
- https://github.com/nonlooped/roblox-suite
- https://jsdotlua.github.io/jest-lua/
- https://simplified.media/guides/roblox-unit-testing
- https://vi3w.in/guides/roblox-mcp-vs-rojo
- https://medium.com/@andy.a.g/i-built-a-roblox-game-using-only-ai-agents-heres-what-happened-ed57b553facc

### X / YouTube / Discord (titles and listings only)
- https://x.com/dummerspast39/status/2131349958741602342
- https://www.youtube.com/watch?v=J7-8pSjvToI ("The Rojo + Claude Setup Pros Use", not watched)
- https://www.youtube.com/watch?v=da-wHJpNhBo ("The Real Way to Vibe Code a Roblox Game", not watched)
- https://discord.com/invite/vibecoding (r/vibecoding Discord, public invite page only)
- https://thehiveindex.com/topics/vibe-coding/platform/discord/ (directory only)
