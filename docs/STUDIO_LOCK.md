# Studio lock (shared by all running agents)

Two big jobs now run at once: Fable's Kite Run 2.0 run (maps, art, rides) and the Ship Producer run (game systems: UI, economy, shop, mobile, onboarding, leaderboards). Only ONE agent may write to Studio at a time: execute_luau that changes the place, script pushes, Play tests, save_place.

**Rules**
- Before any Studio write or Play session, read the line below. If it is FREE, or the claim is older than 45 minutes, replace it with your claim. Then work.
- Release it (set it back to FREE) as soon as your Studio slot ends. Keep slots short: prepare everything on disk first (code type-checked with luau-lsp, tests run), then push and test in one go.
- Read-only Studio calls (get_studio_state, script reads, Edit-mode screenshots) need no lock.
- Never overwrite another agent's files: the Ship Producer owns new system files; Fable owns maps, art, rides and Config.Rides / Config tables it created. Shared files (Config.luau, HUD.client.luau, Main.server.luau): append-only edits, re-read the file immediately before writing.

**Current holder:**
FREE (last released by gemini-helium — V3 sync, 4-world rebuild, Peelhaven KiteRun overlap cleanup, Play-verify & 8 v3 shots, saved place version 206)
