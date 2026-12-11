# Kite Run + Rides — build notes (Opus build agent, night run 2026-12-11)

Spec: `parkour-features.md`. Route graph + play-test log: `kiterun-layout.md`.

## Baseline (taken before any change, Edit mode)
- Descendants: Lobby2 706, Hub 1700, Course_0 555, Course_1 903, Course_2 145, Course_3 1316. Lobby2 collision checksum 503891245 / 366
  (recomputed in place with Lobby2.luau's `collisionChecksum`, no rebuild).
- SHA-256: Movement.client.luau 59654603…7323d3, MoveMath.luau 182613ec…ea7e23b0, Juice.luau d9da667f…2fe965.

## Run it
1. Sync server already serving `src/` on 127.0.0.1:34873 (check `/tools/Sync.luau` answers 200; start ONE only if down).
2. Sync scripts (Edit): `loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/tools/Sync.luau?t=" .. os.clock()))()`
3. Build (Edit): `return loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/tools/maps/KiteRun.luau?t=" .. os.clock()))()`
4. Probe: put the probe source in a temporary ModuleScript `ReplicatedStorage.KiteProbeTmp` in Edit, Play, `require` it on the Client,
   delete it after. Driver: `src/tools/KiteRunProbe.luau` (`P.check(1..4)`). Virtual keys did not reach Play this night — see Gotchas.

## Stage log
- Stage 0: read spec + code; baseline above.
- Stage 1 (done): `Shared/RideMath.luau`, `StarterPlayerScripts/Rides.client.luau`, `Config.Rides`, 2 lines in `Sync.luau`. Play: client
  "[SelfTest] RideMath passed", server "[SelfTest] MoveMath passed", no new errors.
- Stage 2 (done): bench = `KiteRun.luau` with arg "bench". Results table in parkour-features.md. Changes found by the bench:
  - zip mast / end stop were posts ON the line → the rider hit the end post. Now goal-post frames straddling the line (±3.5).
  - along-path rubber-banding 10–15 %: progress was integrated from PreSimulation dt (physics steps differ). Now the body is
    projected onto the path each frame; only sideways / height is pulled at Follow → ≤ 2.2 %.
  - `RideSpeed` attribute cleared on exit (stale value confused the probe).

## Gotchas hit
- Virtual input (`user_keyboard_input` / `user_mouse_input`) did NOT reach Play this session (no InputBegan at all; Studio logs
  "Assistant plugin version changed … restart Studio"). Workaround: `InputAction:Fire` on Movement's `PeelMovement.Jump` and Rides'
  `PeelRides.RideJump` (+ `hum.Jump = true` on the ground), `MoveAction:Fire(Vector2)` for A/D/W. Sprint (IsKeyDown LeftShift) cannot be
  faked → sprint take-offs are simulated as airborne launches at the sprint jump velocity (flat 30, vy 24.43).
- Movement treats a > 60-stud move in one tick as a teleport and zeroes momentum: a probe must stand near the launch point first.
- A probe launched within the catch radius while "settling" catches immediately — settle somewhere else.
- Stage 3 (built, untested): `KiteRun.luau` course section → 106 parts, 4 bananas, checksum 698994367 over 42 colliders.
  Zip mast / stop frames are now props (Kite Line 2's trampoline flight crosses its mast plane).
- Screenshots: `screen_capture` times out ("viewport may not be rendering") even after ShowWindow/SetForegroundWindow on Studio
  (window not iconic) — most likely the desktop is locked / display asleep. Same root cause as the dead virtual input.
- Stage 4 pre-checks (obstacle by obstacle, Play) and the layout fixes they forced:
  - rail hop: rail 3 at 8 to the side never caught (a rail jump with A tapped lands ≈ 13 aside, A held ≈ 19: held A keeps steering
    the whole momentum sideways). Rail 3 now 12 aside and longer forward; E / post 1 moved to its end. Tap: 5/5.
  - post 1: releases ≤ 0.5 s after the catch overshot F → F widened to x 75, z 98.
  - launch pad: M was a thin slab, riders flew under it → M is a solid block whose east face stands 1 stud behind the pad (any flat
    speed is stopped by the face and the bounce rises beside it; W at the top steps onto M).
  - post 2 → rail 4: rail 4 lay on the north map edge; early releases flew into the void (respawned in the Hub). G now runs to the
    north edge, ring raised 1.7, S is the fan landing with parapets on its west / north edges, rail 4 is the clean line over S.
  - kick chimney: both wall tops 32 (symmetric); kick 3 may perch on a top, which drops onto C.
- More fixes from the first full loop + miss pass: chimney walls top 44 (extra kicks crested 32 and flew off the map); post 1 axis
  x 64 (ring point = E's east end, so rail 3's exit chains straight into the swing) + FenceE / FenceS (wrong-side swings flew off the
  SE edge); deck N (28) bridges S and G along the north edge + one north parapet (early post-2 releases crossed the edge); perch top
  30 joined to G (jump-off fell in the gap); G is a solid block and RecoverG sits against its face; RecoverE 4 west (it chained
  into post 1). Probe: the chimney driver now stops kicking once its feet clear C (it used to kick forever and overfly C).
- Stage 4 (done): two consecutive clean checks on build 783483328 (41/41 each, loop + 13 misses) — tables in kiterun-layout.md.
  Slide / sprint jump / wall kick still behave on the course.
- Finish: probe ModuleScript deleted, no Probe/Bench leftovers in the place, Studio in Edit. Counts after: Lobby2 706 (checksum
  503891245 / 366, recomputed in place), Hub 1700, Course_0…3 555 / 903 / 145 / 1316, KiteRun 222. Movement / MoveMath / Juice
  SHA-256 unchanged. Probe kept on disk as `src/tools/KiteRunProbe.luau` (not synced).
- NOT done: screenshots (viewport never rendered this night) — `shots/kiterun/` is empty; take 01–05 next session.

## Stage 1 (day run 2026-12-11, Opus Studio agent) — place version 149
- New: `Config.Rides.Anims` (Hang / Grind, generated), Rides.client plays them on the Animator from catch to exit (stopped in
  `cleanup`, i.e. every exit path incl. death / teleport / character removal); props also placed in PreRender; first-person fade of
  the local rider's own prop parts within 2.2 of the camera. KiteRun.luau: rope 0.7 cream; grips moved to the hands (`HAND_UP` 0.28,
  `HAND_BACK` 0.19, measured); trolley yoke; post hoop + two ribbons. Build: 136 parts, checksum 722916564 over 47, 249 descendants.
- **Dressed trolley model (R3):** pivot = the rope axis at the wheels (the zip's P1 at rest); flat yaw along the line's horizontal
  direction, no pitch: Rides.client only translates the trolley (`rest + path offset`), so a model built pitched would stay pitched.
  Handle across the line at pivot − (HangDrop − 0.28) up and 0.19 back along the line; keep the hanger clear of a ±1.3 head
  (side arms), the first-person eye sits on the root axis ≈ 1.6 up.
- Gotchas: `generate_animation` fails in Play (Edit only). Roblox fires signal connections newest-first and RenderStep binds before
  PreRender, so measure prop-vs-body alignment at PreAnimation (= the rendered frame) or you read a one-frame lag that is not on
  screen. Virtual keyboard reaches Play when Studio is in front (V toggles 1P/3P for captures).
- Results tables (release sweep, real-key loop, handReach, findings): `kiterun-layout.md` "Stage 1 (day run 2026-12-11)".
