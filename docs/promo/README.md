# PEEL OUT promo kit: status and assets

**STATUS (2026-12-11 12:42): PAUSED by the lead** (the owner asked to cut usage). Resume later tonight, after Fable's art lands (check HANDOFF §8 for "dressed").
Nothing is running: no child agents, Studio lock FREE, Studio in Edit, place untouched (version 151).

## Done so far
| Asset | Path | Notes |
|---|---|---|
| Rough clip: 3P zip → rail → Ribbon Post | `promo/footage/rough/r01_3p_zip_rail_pole.mp4` | Greybox Kite Run, LANTERN lighting, HUD visible |
| Rough clip: 1P trampoline → zip → rail → **rail-hop chain (rail > rail > pole)** → pole | `promo/footage/rough/r02_1p_tramp_zip_rail_hop_pole.mp4` | Best "rides chaining" material so far |
| Rough clip: cinematic orbit + low dolly, HUD hidden | `promo/footage/rough/r03_flyover_orbit_dolly.mp4` | Camera-only; establishing shot |
| Capture recipe + scripts | `promo/capture/` (`README.md`, `po_helpers.luau`, `trials.luau`, `flyover.luau`, `front.ps1`) | Repeatable. The same commands re-shoot the final footage once the course is dressed |

The clips are small (0.4–0.8 MB). Check their resolution before you use them; the final pass may need a larger Studio window. ffmpeg is not on PATH; Remotion ships its own (`npx remotion ffprobe`).

## Not started yet (exact next steps, in order)
1. **Market brief `docs/promo/market.md`.** The GPT sol job (codex, gpt-6.2-sol, medium) **failed: the GPT usage limit is reached until 16:16**. Re-dispatch the same brief once it resets. The full brief is in this run's thread; in short: Roblox DAU, payouts and DevEx from ir.roblox.com; a table of the top obby / parkour / movement games with CCU and visits (the roblox / rolimons providers in Firecrawl); 2025–26 trends; Steam comparables; "where PEEL OUT fits"; risks. Every number needs a source URL. PEEL OUT is pre-launch, with no traction numbers.
2. **Deck content `docs/promo/deck.md`** (11 slides, plus an image for each): problem/opportunity · the game · core loop · what's different (feel-first parkour + rides, hand-crafted look) · rides showcase · monetisation (cosmetic only, nothing affects movement; from `docs/game-bible.md` §7–8 and `docs/ship/prices.md`) · retention (quests, streak, medals, ghosts, leaderboards; from `docs/ship/launch-checklist.md`) · roadmap (Kite Run 2.0 → Lobby2 Peelhaven → tag modes → more courses) · AI-native pipeline · market (from market.md) · the ask ([OWNER] amounts). Writing it needs no GPT.
3. **Reddit drafts `docs/promo/reddit.md`.** r/accelerate, r/singularity and r/ClaudeCode posts, a devlog thread and the Roblox game-page description. Sources for the process: `docs/Memory/subagent-model-roles.md`, `visual-workflow.md`, `docs/art-revamp2/pipeline.md`, `decisions.md`, `report.md`. Use an [OWNER] placeholder for the model credit wording. Attach the clips list above. No GPT needed.
4. **Trailer (Remotion) `promo/trailer/`.** Load the skills `remotion-best-practices` → `remotion-create`, then `remotion-render`. 30–45 s at 30 fps, 1920×1080. Draft shot list:
   | # | Time | Shot | Source |
   |---|---|---|---|
   | 1 | 0–2 s | HOOK: 1P rail-hop chain mid-air, hard cut in, title flash "PEEL OUT" | r02 (rail > rail > pole) |
   | 2 | 2–6 s | Establishing orbit of the sky course at golden hour | r03 orbit |
   | 3 | 6–14 s | Speed: trampoline launch → zipline, 1P | r02 |
   | 4 | 14–22 s | Rides chaining in 3P: zip → rail → Ribbon Post swing (cards: "CATCH · RIDE · RELEASE") | r01 |
   | 5 | 22–30 s | Sky-village look: low dolly past the decks, Heartroot tree and Lobby2 once dressed | r03 dolly + final |
   | 6 | 30–36 s | Finale: Pinwheel / Glide Kite set piece once built, else the Ribbon Post release | final pass |
   | 7 | 36–40 s | Logo / title card "PEEL OUT" | key art banner |
   | 8 | 40–44 s | "Coming soon to Roblox" card | — |
   Build it with placeholder `<OffthreadVideo>` slots named by shot, so final assembly means dropping files into `promo/trailer/public/footage/`. Music: a CC0 track (note its licence) or an empty slot.
5. **Final capture pass** (after the art lands): claim the lock, re-check the trial coordinates against the dressed course, re-shoot r01–r03 plus the Lobby2 / Heartroot flyover and the finale set piece; also take 1920×1080 stills for the paint-overs. Release the lock.
6. **Key art and thumbnails**: a GPT astra job (codex, gpt-6.2-astra, low), blocked by the same GPT limit. Paint over REAL Studio stills of the dressed course: an icon (512×512), 3 thumbnails (1920×1080) and a wide "PEEL OUT" banner; at least 2 revision rounds; open every image. Gold = collectibles only. The existing approved paint-over `docs/art-revamp2/refs/key/KR1_kiterun_start_paintover_r1.png` shows the target look of the dressed start deck.

## Owner to-dos (so far)
- Decide the model-credit wording for the Reddit posts ([OWNER]).
- Fill in the deck's ask amounts ([OWNER]).
