# STEER: live direction from the lead (re-read at the start of EVERY stage, batch or Studio slot)

Messages from the lead only reach you between turns. This file is how the lead steers you mid-run. Re-read it before each stage and obey the newest lines.

## In force now (2026-12-11 evening)
1. **GREYBOX GAMEPLAY ONLY TONIGHT.** No art in Studio: no dressing, no biome art, no new meshes, no lobby decoration. Only these jobs may take the Studio lock: set builders, level builders, progression/UI wiring, and a portal or link part when it's needed for play. Any art job that is running must stop at a safe point and free the lock.
2. **Split.** The Gameplay run builds Sets 1–3 and owns the shared tools (builder, FeatureKit, validator). Fable builds Sets 4–6 as data tables only.
3. **Build a set in ONE Edit-mode call,** and only after the data validator passes. No Play and no screenshots per rep.
4. **Test budget per set:** ONE scripted probe Play (reps 1, 10, 20 and the finale) plus ONE fix pass. If a rep still fails, park it (log it) and move on.
5. **The validator is the greybox reviewer.** Fable signs off the difficulty curve once, then no review gate before each job.
6. **Finales are data tables built with FeatureKit,** not hand-placed.
7. **Don't stop and ask mid-build.** Decide, and list your guesses under "Assumptions" in your report.
8. **Code:** edit scripts only in `src/` and push them. Never edit synced scripts inside Studio. Code run through MCP lives in a separate Luau VM (a different `require()` copy), so test game code in a Play session, not through `execute_luau` requires.
9. **No GPT. Never use max effort.**
