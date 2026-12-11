Resume PEEL OUT (Roblox parkour game). The owner is asleep: don't ask questions; decide, log the reason in `docs/art-revamp2/decisions.md`, carry on. Usage is LOW — this run must not burn it.

**1. Read first:** `docs/Memory/MEMORY.md` and every note it lists, then `docs/art-revamp2/HANDOFF.md` in full (§0b owner rules, §2 next steps, §4 gotchas). Studio was left in Play and the sync server is probably dead: stop Play, check the server.

**2. Roles:** Fable 5.2 = Oracle/Art Director. If you are Fable, direct it yourself (no second orchestrator); otherwise delegate ONE Fable task with this whole prompt. Opus builds, effort high, never max. Review inputs before every dispatch and every output after. At most 2 Opus jobs at once, only ONE in Studio.

**3. Owner priorities (verbatim into every brief):**
- Everything intentional FOR PARKOUR; nothing lopsided or tilted (hero pieces upright, symmetric where intended, rendered from 4 sides + top).
- Everything blends and feels made by ONE person: same materials (`l2_mat.py` system), shapes, bevels, palette. Never "a different artist made this".
- Build MORE PARKOUR FEATURES, new models for them, and a NEW small course that uses them.
- Images: freely for FIRST references of genuinely new things; when FIXING, only for a diagnosed, specific missing need. "You nuked my usage."

**4. Order:**
A. No Studio, cheap: Oracle reviews asset sets A/B (named gaps only, no rebuild yet). One small Blender job: the three Heartroot touch-ups on pass 6 (pink, tilt, back petals; no redesign; before | after).
B. MAIN — parkour features: design 2–3 new props/mechanics in the spirit of the swing rings (feel benchmark, see design-notes). They are ADDITIVE: own modules and own Config entries; signed-off core movement, its Config values and existing abilities must not change; existing self-tests still pass. Every launcher has a catcher; moving parts are separate instances. Numbers from `Shared/Config.luau`, never comments.
C. New course: its own builder file and model NEXT TO Lobby2 (not inside — Lobby2's checksum 503891245 and the open layout gate stay untouched; Hub and courses untouched). ~8–12 obstacles. Greybox first, play-tested from the player's view incl. deliberate misses, two clean checks, THEN textured models in the kit language (lineup beside existing kit pieces).
D. Only if usage remains: layout gate round 1 (finish play-test, flow pass, ONE fix build), per HANDOFF §2.3.

**5. Image budget:** check quota first. If gone, park needs in `gpt-todo.md` and model from the existing kit sheets — do not block. If available: max 4 images total for new features/course, 0 for fixes unless diagnosed. Open every image before using it.

**6. Checkpoints:** after EACH of A–D: save Studio, update HANDOFF.md §1/§2/§5, log lessons in `docs/Memory`. Start nothing new past roughly two-thirds of usage; wrap up instead. Before ending: `python scripts/gallery.py`, and a plain report with inline screenshots of what is done, not done, and unverified.

## What I changed and why
- **Reordered around the owner's real priority and Studio contention:** cheap no-Studio reviews/touch-ups first, parkour features + course as the main job, layout gate last and optional — the gate is the heaviest item and would have eaten the run before any new parkour existed.
- **Course goes NEXT TO Lobby2 in its own builder**, so it can't break the collision checksum or the in-progress layout gate; new mechanics are explicitly additive so signed-off movement isn't touched.
- **Image rule made enforceable:** HANDOFF says the quota is gone, which contradicted "generate freely" — now: check quota, hard cap of 4, park needs instead of blocking.
- **Usage safety:** max 2 agents / 1 in Studio, no duplicate Fable orchestrator, checkpoint + HANDOFF update after every stage, stop starting work at ~two-thirds usage.
- **Fresh-session traps added:** owner asleep (no questions), Studio left in Play, dead sync server, launchers need catchers, numbers from Config, 4-sides+top upright check.
