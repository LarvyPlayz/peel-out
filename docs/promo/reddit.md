# Reddit and social drafts

All drafts are factual and based on `docs/` (process: `docs/Memory/subagent-model-roles.md`, `visual-workflow.md`, `docs/art-revamp2/pipeline.md`, `decisions.md`, `report.md`). PEEL OUT is pre-launch: no player numbers anywhere.
`[OWNER: MODEL CREDIT]` = the owner decides how to name the models (e.g. naming each model and vendor, or just "an Art Director model / builder agents / an image model").
Check each subreddit's self-promotion rules before posting. r/ClaudeCode, for example, may want the post to be about the workflow, with the game second. The drafts are written that way.

## Media to attach (pick per post)
| Clip / image | File | Status |
|---|---|---|
| 1P rail → rail → swing-pole chain (the hook) | `promo/footage/final/` (re-shoot) | **Rough capture failed (HUD only, world not rendered). Re-shoot needed.** |
| 3P zipline → rail → Ribbon Post | `promo/footage/final/` | re-shoot |
| Greybox → dressed before/after, same camera | `docs/art-revamp2/shots/kiterun/14_start_rope.jpg` + dressed re-shoot | after the art lands |
| Blender model lineup | `docs/art-revamp2/shots/blender/pass22/pinwheel_6views.png`, `pass17/` | ready |
| Approved reference → in-game (paint-over → model) | `docs/art-revamp2/refs/key/KR1_kiterun_start_paintover_r1.png` | ready (label it "reference paint-over") |
| Trailer | `promo/trailer/out/peelout-trailer.mp4` | after the final footage |
| GIFs (≤ 8 s, 720p, for Reddit inline) | cut from the final clips; see "GIF list" at the end | after re-shoot |

---

## r/ClaudeCode
**Title:** I'm building a Roblox parkour game with a team of AI agents: one model reviews every brief before anyone builds. Here's the workflow.

**Body:**
I'm one person making PEEL OUT, an original parkour game on Roblox (sprint, slide, wall-kick, ziplines, grind rails, swing poles), using a small team of AI agents running in parallel. Three days in, here's what works and what didn't.

**The roles**
- **Art Director / Oracle** ([OWNER: MODEL CREDIT]): writes the style guide and specs, reviews every job's brief *before* it's dispatched, and reviews every output after. Nothing builds on unreviewed work.
- **Builders** ([OWNER: MODEL CREDIT]): write the Luau game code, write Blender Python that builds and textures the 3D models, and wire everything into Roblox Studio through the Studio MCP. Several run at once; only one may write to Studio at a time (a lock file every agent checks).
- **Maths + images** ([OWNER: MODEL CREDIT]): a second model does level-design maths (jump gaps, ride trajectories, landing windows from the real movement numbers) and generates reference images. The Oracle checks its work too.

**The rules that made it work** (they live in an Obsidian vault the agents read and write, so a fresh session picks up where the last stopped):
1. Review before dispatch. Most bad runs came from a builder starting with a vague brief.
2. Measure, don't guess. Movement was tuned from recorded data with self-tests on every build, not by eyeballing numbers.
3. Every reference image gets at least two revision rounds, and every hero model gets a turnaround sheet (front, back, sides, top) before modelling. One-angle models came back crooked.
4. One material system for everything, so it looks made by one person.
5. A hand-off note after every stage, so a cut-off session resumes exactly.

**The pipeline:** Blender Python → GLB with vertex colours → Open Cloud upload → Studio. We measured that Roblox reads glTF vertex colours as sRGB (spec says linear) and that MeshParts silently cap at 20k triangles. Both are now asserts in the export.

**Numbers so far** (Dec 9–11): ~20k lines of Luau across 47 scripts, 135 Blender build scripts, 700+ model renders, 120 reviewed reference images, and a 5-ride system (zipline, grind rail, corner swing, vertical swing wheel, glide kite).

**What went wrong:** agents over-testing one prop while I watched; a "redesign" of a model I liked that made it worse (now a rule: change only the named problem, compare before/after, revert if not clearly better); a builder writing a cp1252 "§" into a source file that broke the toolchain (now every file is UTF-8 with ASCII comments, checked by script).

Clip: [rail-hop chain GIF]. Happy to answer questions about the setup.

---

## r/singularity
**Title:** One person + a team of AI agents built a Roblox parkour game's movement, rides and art pipeline in three days

**Body:**
PEEL OUT is an original Roblox parkour game I'm making with AI agents that have distinct jobs: an Art Director model that reviews every brief and output, builder agents that write the code and 3D models in parallel, and a second model for level maths and reference images ([OWNER: MODEL CREDIT]).

What's real today (pre-launch, no players yet):
- Movement tuned against measured data, with self-tests on every build.
- Five "Rides": you catch them mid-air without a button, keep your speed, and your release decides where you fly.
- A hand-built art style: every model is generated in Blender by code, textured with one shared material system, and reviewed from every side.

The interesting part isn't "AI made a game". It's that review gates, written memory and measurement let a single person run something closer to a small studio. It still takes taste and direction, and the agents make real mistakes (we log them and turn them into rules).

[clip: rides chain] · [image: greybox → dressed, same camera]

---

## r/accelerate
**Title:** Studio-speed game dev with an AI team: 3 days, one person, a Roblox parkour game with its own art pipeline

**Body:**
Short version: I direct; AI agents build. An Art Director model reviews every brief before work starts and every result after. Builder agents write ~20k lines of game code and the Blender scripts that make every 3D model. Another model does the jump and ride maths and the reference images ([OWNER: MODEL CREDIT]). Rules and lessons live in an Obsidian vault the agents read, so every session starts where the last one ended.

Result so far: an original parkour game (PEEL OUT) with signed-off movement, five mid-air "Rides", a shop/quests/pets loop, and a cosy sky-village look that's being dressed right now. It's pre-launch; I'll post real numbers after launch.

What accelerated it most:
1. Parallel builders with one Studio "write lock".
2. A second model doing level-design maths instead of hand-tuning by playtesting.
3. Review-before-dispatch: fewer wasted runs than any amount of "try again".

[clip] · [Blender lineup image]

---

## Devlog thread (X / Bluesky / Threads, 7 posts)
1. Building PEEL OUT: a parkour game on Roblox where you catch ziplines, rails and swing poles mid-air and keep every bit of speed. Made by one person directing a team of AI agents. 🧵 [hook clip]
2. The rule for every ride: no grab button. Touch the teal bar and you're riding; your release moment decides where you fly. Rides chain: rail → hop → rail → swing → land. [chain GIF]
3. The look: a cosy sky-village at golden hour, built around a giant banana tree. Gold is only ever bananas; teal is only ever something you can grab. [greybox → dressed]
4. Every model is built by code in Blender, textured with one shared material set, and checked from all sides before it ships. [lineup image]
5. The team: an Art Director model reviews every brief and every result; builder agents code and model in parallel; another model does jump maths and references ([OWNER: MODEL CREDIT]).
6. Biggest lesson: review before building. Second biggest: measure, don't guess. Our movement is tuned against recorded data with self-tests on every build.
7. Coming soon to Roblox. Follow for the launch. [trailer / key art]

---

## Roblox game-page description (≤ 1,000 characters)
**PEEL OUT** 🍌

Run, slide, wall-kick and swing across a cosy floating sky-village!

🪁 RIDES: catch ziplines, grind rails and swing poles mid-air without pressing a button. Keep your speed, time your release, and chain ride into ride.
🏃 PARKOUR THAT FEELS GOOD: momentum you build, carry and redirect. Hard but fair: instant restart, no luck.
🏅 COURSES & RECORDS: Practice with checkpoints, or go Ranked for Bronze → Rainbow medals and server-timed leaderboards. Race your own ghost.
🍌 BANANA HUNT: find every golden banana on the map in any order. Find your fastest route!
🐾 PETS & STYLE: hatch companions that boost banana income, collect trails and skins. Nothing you buy makes you faster: every record is pure skill.
📅 Daily quests, a login calendar and streaks.

Controls: WASD + Space · Shift sprint · C slide · V camera · R reset. Phone and controller supported.

---

## GIF list (cut from the final footage)
1. `gif_chain.gif`: 1P rail → rail → pole, 4–6 s (main hook).
2. `gif_zip3p.gif`: 3P zipline catch and release onto a deck, 4 s.
3. `gif_before_after.gif`: greybox → dressed crossfade, same camera, 3 s.
4. `gif_swing.gif`: Ribbon Post release into a landing, 3 s.
5. `gif_finale.gif`: Pinwheel / Glide Kite set piece, once the finale is built.
How to make them: `ffmpeg -i clip.mp4 -vf "fps=20,scale=720:-1:flags=lanczos,split[a][b];[a]palettegen[p];[b][p]paletteuse" out.gif` (a full ffmpeg is at `%APPDATA%\Python\Python314\site-packages\imageio_ffmpeg\binaries\`).
