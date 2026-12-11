---
name: roblox-toolchain
description: "Which Roblox dev tools are installed for PEEL OUT, how to run them, and which Studio MCP tools/skills to use for testing (researched 2026-12-11)"
metadata:
  node_type: memory
  type: reference
  originSessionId: 291304d9-44ea-407f-89ed-5e7687c7fadb
  modified: 2026-12-11T18:03:55.844Z
---

Researched 2026-12-11 after the owner said tool setup was thin.

**Installed (global, via rokit; `~/.rokit/rokit.toml`)**
- `luau-lsp` 1.70.1, a static type checker. Run it on changed Luau before pushing to Studio:
  `cd tools-cache && rojo sourcemap peelout.project.json -o sourcemap.json && luau-lsp analyze --definitions=@roblox=globalTypes.d.luau --sourcemap=sourcemap.json <files>`
  `tools-cache/` holds the Roblox type definitions (`globalTypes.d.luau`) and a project file mapping `src/`. Re-download the definitions from JohnnyMorganz/luau-lsp `scripts/` when the API changes.
- `rojo` 7.7.1, used only for the sourcemap. Live sync stays our own http.server + UpdateSourceAsync, with no Rojo Studio plugin.
- `selene`, `stylua`, `wally`, `lune` (lune is pinned in rokit).
- Rokit needs `rokit trust <tool>` before `rokit add --global`.

**Art/sound tools (installed by GPT, 2026-12-11; details and licences in docs/art-revamp2/graphics-leap.md)**
- The Better Baker 5.1.1 (Blender extension, headless baking works).
- FFmpeg 9.0.2 (skybox cubemaps).
- jsfxr 1.4.1 (SFX WAVs).
- Poly Haven CC0 library in `assets/library/polyhaven/` (5 material sets, 2 sunset HDRIs).
- Material Maker crashed on scripted export, so it was removed.
- Paid or login-only, so NOT used: Mixamo (Adobe ID), Cascadeur, Gaea, World Machine (commercial licence).

**Studio MCP tools/skills to use for testing (unused until 2026-12-11)**
- `video_capture` (Client, in Play): ride smoothness, full laps, clips for the owner.
- `character_navigation`: walk the character to a spot for player-view checks.
- Skills:
  - `rbx-unit-test`: real Luau unit tests.
  - `rbx-device-simulator-lua`: phone and gamepad layouts.
  - `rbx-perf-profiling` and `rbx-scene-analysis`: phone cost.
  - `rbx-network-simulator`: latency.

**Considered and skipped**
- Marketplace build plugins (F3X, Archimedes, Brushtool and similar) only help when building by hand; agents build with `execute_luau`. Suggest them only if the owner builds by hand.
- The official Roblox Blender add-on is a GUI uploader; our headless Open Cloud path (`pipeline.md`) already does this.
- Studio's built-in **Script Sync** (full release, June 2026) could replace our http.server sync, but switching mid-run is risky. Consider it between runs; the owner has to enable it in Studio.

**Level tools (2026-12-11, Gameplay Producer; details in docs/art-revamp2/feature-library.md)**
- Sections are DATA tables (`src/tools/maps/<course>/Section<X>.luau` return a table); `src/tools/maps/LevelBuilder.luau` places any table; the Feature Library constructors are in `src/tools/maps/FeatureKit.luau`.
- Validate reachability offline BEFORE building: `lune run tools/level/check.luau src/tools/maps/lanternrooftops` (pure `Shared/Reach.luau` on the live Config; exit 1 on FAIL). lune loads Config with `@lune/roblox` globals (Color3, BrickColor).
- Build: run the course shell in Studio Edit (it validates + builds each section), dress with `RooftopsDress.luau`, then ONE probe pass.

**Lesson:** files written on Windows must be UTF-8. A cp1252 "§" in `Config.luau` broke Rojo and luau-lsp. See [[lessons-mistakes]], [[peel-out-project]].

**Speed lessons (docs/research/vibe-coding-roblox.md, 2026-12-11):**
- **Steering:** `docs/STEER.md` is the live steering file. Every run re-reads it at the start of each stage.
- **Version control:** the project is a git repo since 2026-12-11 (baseline 563fc02); commit after each batch. Large binaries are ignored.
- **Code in `src/`:** edit scripts only in `src/` and push them; never edit synced scripts in Studio.
- **Separate VMs:** MCP `execute_luau` runs in a separate Luau VM, so its `require()` gives different module copies. Test game code in Play.
- **Parallel builds:** they can use a second Studio opened on a local copy of the place, targeted by its `studio_id`. Cap it at 2 Studios.
- **Builder briefs:** keep them slim (paths, Config numbers, test budget, what "done" means). Builders don't stop to ask; they list guesses under "Assumptions".
- **Next-run candidates:** Studio Script Sync, and the community Roblox MCP (`eval_server_runtime`).
