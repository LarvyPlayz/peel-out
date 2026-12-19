---
name: lessons-mistakes
description: "Mistakes I made on PEEL OUT that are worth not repeating (★ = made twice or more); check before movement, art or Studio work"
metadata:
  node_type: memory
  type: feedback
  originSessionId: 291304d9-44ea-407f-89ed-5e7687c7fadb
  modified: 2026-12-11T04:22:23.179Z
---

Add an entry whenever a mistake costs the owner time, and ★ it if it happens again. Keep each one to the lesson.

## Process
- ★ **Reporting done without checking from the player's view.** Runs came back "finished" but broken ("I work 20 min and it's broken"). Verify in Play from the player camera (screenshot or probe) before saying done.
- ★ **Guessing instead of measuring.** Air control went through clamp → Quake → W-strip → per-axis before anyone measured the reference game. Measure first (rec.ps1 / burg.ps1), then model it. → [[owner-working-style]]
- ★ **Trusting the readout over the feel.** Sideways drift showed correct numbers but felt 1.9× too far; the cause was the order of operations (`hum:Move` after the Humanoid had read its input; fixed by PreAnimation). When the owner says it feels wrong and the numbers look right, suspect the pipeline, and measure actual displacement.
- ★ **Reviewing without revising.** The Oracle reviewed images, but nothing got regenerated afterwards. A review only counts once the fixes it names have been made. → [[art-revision-process]]
- **Agents built before the Oracle reviewed their inputs.** Review before dispatch. → [[subagent-model-roles]]
- **GPT got only the old refs, not the Blender renders**, so images drifted from the real models.
- ★ **Generating too many reference images.** The owner felt image gen was overused and the quota ran out. Make each image count: diagnose what is missing first, and prefer paint-overs of in-game or Blender shots (like HT7) to fresh scenes. Rule: generate more freely for FIRST references of genuinely new things; when fixing, only for a diagnosed, specific missing need.
- **Spending heavy usage on something simple** (air feel); the owner noticed. Scope the job before fanning out.

- ★ **Modelling a hero asset from one angle.** Heartroot F1 spent ages on "crooked / too big" because there was no back, side or top reference, and it missed the upper tier and layering. Make turnaround sheets plus an asset card before modelling. → [[visual-workflow]]
- **Turnaround views that contradict each other** (Heartroot top view didn't match the back or sides; the owner caught it). Cross-check every view (count roots, tiers, the stair and the crown in each one) before approving, and regenerate or derive the views that disagree.
- ★ **Reworking a liked asset into something worse.** (It happened again: the Heartroot crown got a full redo after the owner said "only fix the top", and it wasted usage.) The Heartroot rework drifted from the version the owner liked, when only the crown needed fixing. Keep the liked version as the baseline, change only the named problem, and compare old and new side by side; revert if the new one isn't clearly better.
- ★ **Hero assets that only work from the front.** The Heartroot crown looked bald from behind and tilted. Hero pieces must read in 360° and stand upright: render all sides and check them before approving.
- **Regenerating without the original intent.** A fresh image call without the approved image and a written spec drifts into a different design. Always pass the approved image and the asset card.

- **"No GPT" didn't stop GPT jobs that were already running.** A queued message only arrives when the run's turn ends, so a run had already started a GPT child. An old GPT image job from the night before was also still alive. When the owner bans a model, list every running thread (`t3_thread_list` with includeSubagents) and send a steer message to each parent to cancel its children right away.

## Movement
- ★ **Fixing feel by blocking an ability** (corner kicks gated, turn boost removed outright). The owner wants the mechanic changed (kick further off the wall), never taken away. Removing the exploitable turn boost also killed the speed-up they liked: keep the intended feel when closing an exploit.
- ★ **Outdated Roblox APIs from memory** (GetControls, MoveDirection-based input). Check get_best_practices and the Input Action System first.
- **Blockcast skips parts it starts inside**, and a yaw-rotated thin box leaves gaps at corners. Use yaw-free square boxes and test inside corners.
- **Self-tests with hard-coded tuned values** broke on every % tweak. Assert relative to Config.

## Art / maps
- **Copying layout from concept images** (pads aimed at nothing, stairs to nowhere). → [[layout-gameplay-first]]
- **Dropping existing living features in a rebuild** (swinging lanterns, butterflies). Before rebuilding an area, list what the old one had that the owner liked.
- **Phase 1 failed on things only visible from spawn**: missing skyline, pink void, a giant moon (saved Sky MoonAngularSize), maroon roofs. Check the default Sky and Lighting, and shoot from spawn at player height.
- **Studio gotchas:** start_stop_play can wedge (use StudioTestService:ExecutePlayModeAsync); a minimised Studio captures blank screenshots; the sync http server dies at the 2-hour limit; importer meshes come in yawed 180° with package links. For fixed-camera captures in Play, set the client's `Config.Camera.BaseFOV = 70` (runtime only), or Juice's FOV lerp shifts the framing between frames.
- **Slide run-outs need a head-on stop or a long lane.** Any held slide down a 12–22 drop leaves at 58–95 studs/s and only a wall ends it; a round trunk deflected sliders off the Lobby2 deck (2/7). End chutes square into a flat wall or onto a long fenced lane.
- **Probe artefact:** zeroing move input on the jump frame kills the run-up (ground drag) and the jump goes straight up — keep W held through take-off.
- **Sun placed behind the hero (backlit spawn view).** Every player-facing surface was in shadow, so no tuning could match the front-lit key art; the sun had to move (D21). Check sun vs camera direction before tuning colour.

## From Revamp 2 (Fable's run report, docs/art-revamp2/report.md)
- ★ **Moving things baked into static meshes.** Lanterns were modelled into posts, so they couldn't `Sway`. Anything that moves is its own instance.
- ★ **Stale numbers from comments.** A brief quoted a jump apex of 8.57 from an old comment; the live value is 4.89. Read `Shared/Config.luau` at the start of layout work.
- **Mass-producing before the pipeline is proven.** About 95 models were built flat, then all of them reworked. Order: pipeline spike → material spike → pilot of 5 → families.
- **Collision dictating a hero shape.** For hero pieces the art leads and collision is derived from the mesh, then play-tested.
- **Judging colour in a preview that doesn't match Roblox.** Check one textured asset in Studio under the real lighting preset before trusting renders; fix the preset, not the models.
- **The importer silently cuts meshes to 20,000 tris.** Assert the cap in the export.
- **Launchers with no catcher** (trampolines and slides throwing players into the void). Design the landing before the launcher.
- **Opening every generated image before it's used as an input.** Wrong content can sit under the right filename. Brief kit sheets with "ONLY this family".
- **A one-sided shear or "swirl" on a hero piece reads as a tilt.** The Heartroot crown looked lopsided from the spawn camera because a Y-only pinwheel shear pulled one side toward the camera, plus left / right specs that differed by a degree or a stud. For anything meant to be symmetric, build one side and mirror it, and assert the symmetry in the build script (max x, top z, mean x).

- **Studio captures time out when the window is not in front.** A whole night's build came back with no screenshots ("viewport not rendering") although the screen was not locked: the Studio window was behind others / the display asleep. Before any capture job, bring Studio to the foreground (user32 `ShowWindow` + `SetForegroundWindow`, a 2-pixel `mouse_event`) and take one test capture; tell the build agent how to do it.
- **Ride-style mechanics: place the body on the path each frame.** Driving a rider by adding up frame times jittered 10–15 %; computing the path position and setting it each step held speed within 2 %. New mechanics hook into movement without editing it: Humanoid `Physics` state while riding (Movement steps aside), `Juice.BounceFired:Fire(v)` on exit.
- **A launcher aimed at a moving-speed-dependent catch fails.** Trampoline → zipline handle only worked at one arrival speed; a solid deck between them (launcher → deck → ride) is the catcher. Rail-to-rail hops: a tapped A/D carries about 13 sideways, a held one about 19, so parallel rails sit 12 apart, not 8.
- **Catcher tables from three hand-picked angles.** My Kite Run 2.0 spec claimed landing windows from a few release angles; a second opinion sweeping every 10° found a 0.05 s window, a self-recatch (a released rider starts ON the catch circle) and a diagonal glide that left the map. For any orbit / free-flight ride, sweep the whole release range and every catchable heading before writing "catcher", and give every ride a no-self-recatch rule.
- **Non-UTF-8 bytes in a source file.** A builder wrote "§" into `Config.luau` as a cp1252 byte (0xA7); the file stopped being valid UTF-8 and Rojo / luau-lsp refused it. Write every file as UTF-8 explicitly (Python `encoding='utf-8', newline='
'`; PowerShell `-Encoding utf8`), keep code comments ASCII, and after a build run `bytes.decode('utf-8')` over `src/**/*.luau` plus the type check (`tools-cache/`: `rojo sourcemap peelout.project.json -o sourcemap.json && luau-lsp analyze --definitions=@roblox=globalTypes.d.luau --sourcemap=sourcemap.json <files>`).
- ★ **Test loops on one prop while the owner watches.** A builder benched the new Pinwheel over and over (my brief asked for 10 catches, sweeps every 15°, window studies) and the owner called it out: "playtesting on this windmill over and over, way too much." (Second complaint the same day about over-testing.) Rule: ONE test pass + ONE fix pass per feature or section; if it still fails, park it off the critical route and move on. Never tune feel by testing: give GPT sol the Config values and the failing cases and take tuned values with margins, then build once, test once. Write briefs with a test BUDGET (count of Play sessions), not an open list of studies.

See [[design-notes]], [[visual-workflow]].
- **Measuring a moving prop against the body in the wrong frame phase.** A trolley looked 0.65 behind the hands only because the probe read positions before Rides' PreRender handler ran (Roblox fires connections newest-first; RenderStep binds run before PreRender). Measure prop-vs-body alignment at PreAnimation, which is what was rendered.
- **Fixing a visual grip without checking the rider's real facing.** The Ribbon Post rider turns only slowly (angular velocity zeroed each step), so a ring built for "facing the travel line" sat edge-on through the face. Measure the facing in Play before shaping a grip.
- **Python `open()` on Windows writes cp1252 by default.** A "§" in a Config comment made the file invalid UTF-8 (Rojo / luau-lsp refused it). Always pass `encoding="utf-8", newline="
"`, keep .luau comments ASCII.
- **Over-benching a ride the owner is watching.** Stage 2a re-ran Pinwheel trials far past "it works" and the owner had to stop it. Once a ride catches, rides and releases and the self-tests print, take one sweep, write the numbers down and hand the tuning to maths.

## From the Ship run (2026-12-11)
- **Studio MCP mouse clicks miss under the Device Simulator** (they land about one 70-px button off; the first click also flips PreferredInput to keyboard, hiding the touch buttons). For UI checks on a simulated phone, open panels with their keyboard shortcut or fire the remotes from a Client `execute_luau`, and take the touch-layout screenshot BEFORE any injected input.
- **`execute_luau` gets its own copy of ModuleScripts** (`require(DataService)` there returns a fresh module, `Get(player)` = nil). Test live server state through remotes / attributes, not by requiring services from the tool.
- **Too many agents at once costs the owner usage.** Owner rule (2026-12-11): Claude only, at most ONE builder child at a time; do small jobs (reviews, config merges, wiring) yourself.
- **UI that only got looked at, never clicked on PC.** Two UI bugs survived a reviewed batch: a UIGradient on a TextButton also tints its TEXT (white on teal went invisible), and first-person LockCenter pins the mouse at the screen centre, so menu clicks never reached the buttons until `Modal = true` was set on a visible button. For UI checks, click one real button on desktop, and know that MCP clicks land at the centre while the mouse is locked.
- **Glass hides glass (2026-12-18):** a see-through part behind a `Glass` part is not drawn, so water in a Glass tank looks empty. Make the pane SmoothPlastic.
- **Captures after a camera jump show far-away terrain (2026-12-18):** the ground near the new spot is missing for a second or two. Wait and capture again before calling it a bug. A minimised Studio captures a black scene.
