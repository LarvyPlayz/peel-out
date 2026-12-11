# STEER: live direction from the lead (re-read at the start of EVERY stage, batch or Studio slot)

Messages from the lead only reach you between turns. This file is how the lead steers you mid-run. Re-read it before each stage and obey the newest lines.

## NEWEST: owner direction 2026-12-11 ~19:40. This overrides "linear reps in the air".

**Courses are MAPS, not linear obbies floating in the air.** Build them like the lobby: places you explore, going around them to collect bananas. Think "Housing parkour" builds in Minecraft: one big structure with LAYERS (floors), where each layer, and sometimes each room, has its own unique creation or gimmick. NEVER a straight line in the sky; that's boring and everyone does it.

How sets and reps map onto this:
- **A SET is one big themed MAP**, such as a giant tree tower, a castle, an ice palace or a desert ruin. The big difficulty jump happens between maps.
- **A map has about 4–5 LAYERS** stacked or spread out. Each layer has a small hub plus about 4–5 ROOMS or areas, and each room is one REP: a short parkour challenge with its own unique creation, ending in a golden banana. That makes about 20 reps per map.
- **Non-linear:** a layer's rooms can be done in any order. Collecting N bananas on a layer opens the way to the next layer, which is harder. Add secret routes, shortcuts between layers, and hidden bananas for exploring.
- **Unique creations:** no two rooms are the same idea. Each one has a memorable gimmick, built from the Feature Library and power-ups, and each fits the map's theme (the "why here" rule still applies).
- **The finale** sits at the top or end of the map: a longer showpiece run. Kite Run 2.0 can stay as a showcase finale course.
- **Speedrun mode:** time to collect all the bananas in a map, plus a per-room best time.
- **Keep the existing tools:** data tables, the builder, FeatureKit and the validator. Rooms are just data, placed inside the map's shell. Reps already built as linear strips can be re-housed as rooms, so nothing gets thrown away.

## Still in force (2026-12-11 evening)
1. **GREYBOX GAMEPLAY ONLY TONIGHT.** No art in Studio: no dressing, no biome art, no new meshes, no lobby decoration. Only these jobs may take the Studio lock: set builders, level builders, progression/UI wiring, and a portal or link part when it's needed for play. Any art job that is running must stop at a safe point and free the lock.
2. **Split.** The Gameplay run builds Sets 1–3 and owns the shared tools (builder, FeatureKit, validator). Fable builds Sets 4–6 as data tables only.
3. **Build a set in ONE Edit-mode call,** and only after the data validator passes. No Play and no screenshots per rep.
4. **Test budget per set:** ONE scripted probe Play (reps 1, 10, 20 and the finale) plus ONE fix pass. If a rep still fails, park it (log it) and move on.
5. **The validator is the greybox reviewer.** Fable signs off the difficulty curve once, then no review gate before each job.
6. **Finales are data tables built with FeatureKit,** not hand-placed.
7. **Don't stop and ask mid-build.** Decide, and list your guesses under "Assumptions" in your report.
8. **Code:** edit scripts only in `src/` and push them. Never edit synced scripts inside Studio. Code run through MCP lives in a separate Luau VM (a different `require()` copy), so test game code in a Play session, not through `execute_luau` requires.
9. **No GPT. Never use max effort.**
