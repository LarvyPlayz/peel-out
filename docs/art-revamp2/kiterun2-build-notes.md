# Kite Run 2.0, Stage 2a: Pinwheel + Glide Kite engine + bench (Opus Studio builder, 2026-12-11)

Spec: `kiterun2-spec.md` s1-s3 + s7. Stopped early on owner order ("stop testing now"): the bench is PARTIAL. Everything below
is either measured in Play or marked NOT MEASURED. Place saved as **version 151** (Studio in Edit, course rebuilt, no
probe / bench leftovers, lock FREE).

## What was built (files)
- `src/ReplicatedStorage/Shared/AirRideMath.luau` - pure maths: wheel frame / point / tangent / angle / spin / distance to the
  circle (incl. off-plane), in-plane velocity, wheel speed, release velocity, re-arm rule; glide speed / velocity / exits /
  blocked timer; yaw of a direction, yaw error, yaw gate, `yawRate` (feed-forward + gain 15/s). `selfTest(Config)` asserts
  relative to Config ("[SelfTest] AirRideMath passed").
- `src/StarterPlayer/StarterPlayerScripts/RideBody.luau` (ModuleScript) - shared hand-over for the two air rides: Physics
  state, LinearVelocity + AlignOrientation, Hang pose, `Ride` attribute, exit via `Juice.BounceFired`, fresh-jump input
  context `PeelAirRides.RideJump` (Space / ButtonA + touch JumpRequest), first-person prop fade.
- `src/StarterPlayer/StarterPlayerScripts/Pinwheel.client.luau` - tag `SwingWheel`.
- `src/StarterPlayer/StarterPlayerScripts/GlideKite.client.luau` - tag `GlideKite`.
- `src/StarterPlayer/StarterPlayerScripts/RideGuard.client.luau` - grapple guard for ALL rides (watches the `Ride` attribute).
- `Rides.client.luau`: one-ride guard (no catch while `Ride` is set), facing fix (yaw rate instead of zeroed spin), Kind casts.
- `Config.luau`: appended `Pinwheel`, `Glide` (no existing value changed).
- `tools/Sync.luau`: + AirRideMath, RideBody, RideGuard, Pinwheel, GlideKite.
- `tools/maps/KiteRun.luau`: constructors `pinwheel` / `glideKite`, bench additions, Ribbon Post hoop turned to the radial
  plane, `GrapplePoint` assert removed, `SwingWheel` / `GlideKite` added to `LOCK_TAGS` (attributes not yet in the checksum row).
- `tools/KiteRun2Probe.luau` - bench probe (not synced).

## Map constructors (KiteRun.luau) - for the course builder
All positions WORLD (use `L(x, y, z)`); `UP`, `HAND_UP` (0.28), colours are the file's locals.

```lua
pinwheel(name: string, hub: Vector3, forward: Vector3, radius: number, maxSpeed: number?, floorY: number, side: number,
	parent: Instance): BasePart
```
- `hub` = centre of the circle the ROOT travels (bottom root = hub.Y - radius). The visual wheel pivot is hub + 0.28 up.
- `forward` = wheel forward (flattened); plane = forward x up; one-way catch along +forward.
- `radius` -> attribute `Radius`; `maxSpeed` (nil = Config.Pinwheel.MaxSpeed) -> attribute `MaxSpeed`.
- `floorY` = world Y the post stands on; `side` = +1 / -1: the post stands at hub + A * side * 6 with A = forward x up
  (forward north (0,0,-1) -> A = +x; forward south (0,0,1) -> A = -x, so the spec's row 12 post at +x needs side = -1).
- Builds: Model `name` { hub part `SwingWheel` (tagged, invisible, no collide/query), Model `Wheel` under it (4 teal
  GrabBars 3.2 long parallel to the axle at the tips, coral / cream Vane slabs on the post side, HubDisk, Axle), collidable
  `WheelPost` cylinder d 1.8 from floorY to pivot + 1.5 }. Returns the hub part.

```lua
glideKite(name: string, bar: Vector3, facing: Vector3, parent: Instance): BasePart
```
- `bar` = the grab bar (hang root = bar - Config.Glide.HangDrop). Spec rule: hang root = standing root + 7 at the pier end,
  i.e. bar = pierTop + 2.47 + 7 + 0.28.
- `facing` = kite facing (flattened) = the only direction it catches (within MaxYaw).
- Builds: Model `name` { tagged invisible part `GlideKite` at the bar, Model `Kite` under it (teal GrabBar 3.2, two cream
  Strings, Spar, coral diamond Sail) }. Returns the tagged part. No collidable parts.

## Final Config tables (start values unchanged - no measurement asked for a change)
```lua
Pinwheel = { Radius = 9, CatchRadius = 3.0, MinEntry = 12, MinSpeed = 34, Boost = 4, MaxSpeed = 62, ReleaseUp = 0,
	MaxAngle = 540, Recatch = 0.4, IdleDeg = 25 }
Glide = { CatchRadius = 4.0, HangDrop = 0.28, MinEntry = 10, MinSpeed = 36, MaxSpeed = 46, Sink = 5, Steer = 0, MaxYaw = 10,
	MaxTime = 2.4, ReleaseUp = 14, ReturnTime = 2.0 }
```

## Checks that passed
- Play prints "[SelfTest] MoveMath passed" (server), "[SelfTest] RideMath passed" and "[SelfTest] AirRideMath passed"
  (client); no errors / warnings from our scripts (only the old DataStore-in-Studio warnings).
- Pre-Play check in Edit (no Play needed; the rbx-unit-test skill's harness runs only in Play, so not used):
  `local S = game.ReplicatedStorage.Shared local f = Instance.new("Folder") for _, n in {"Config","RideMath","AirRideMath"} do
  S[n]:Clone().Parent = f end local C = require(f.Config) print(require(f.RideMath).selfTest(C), require(f.AirRideMath).selfTest(C)) f:Destroy()`
- luau-lsp analyze (tools-cache) on AirRideMath, RideBody, RideGuard, Pinwheel, GlideKite, Rides, Config: only
  "Unknown require: unsupported path" for the `Shared:WaitForChild(..) :: ModuleScript` / Juice requires (known, harmless);
  the Kind union errors in Rides are fixed. All .luau under src decode as UTF-8; new code is ASCII + LF.
- Movement / MoveMath / Juice / WorldFX / Kit SHA-256 prefixes unchanged (59654603ae1cac8b, 182613ecdf9f80c0,
  d9da667f847c5175, 50e1b519476554e3, a716b74ed010bf56).
- Course rebuilt from KiteRun.luau: **136 parts, 4 bananas, checksum 722916564 over 47, 249 descendants** (the hoop turn is
  props only). Lobby2 706, Hub 1700, Course_0..3 = 555 / 903 / 145 / 1316 (Lobby2 checksum not recomputed: Lobby2 untouched).

## Bench (Play) - measured
Bench geometry (`KiteRun.luau "bench"`, local K coords): R 9 wheel hub (100, 24.5, 100) forward north, run-up deck top 10
z 102..140; R 12 wheel hub (151, 25.5, 120) forward south MaxSpeed 50, Q top 16 -> slide ramp -> lane 10.5 (kerbs to
x 148.5..153.5 at lip z 112) -> T1 solid top 24 face z 135; Glide pier top 25 x 80..110 z 27..33, kite bar (114, 34.75, 30)
facing east.

### Pinwheel R 9 (default MaxSpeed 62), sprint entry
- Catches at real keys (W + LeftShift, Space): **10 / 10** (12 cycles; 2 cycles did not start on the deck - probe re-place
  pressed mid-flight - and never reached the wheel; not counted). Catch point θ = -43..-50 deg (before the bottom).
- Ride speed 38.0 (entry 30 sprint -> 34 floor + 4); one catch 38.6, one 40.6 (faster entry). Speed error after 0.15 s
  (body velocity vs intended): **0.6-1.3 %**. Facing vs the wheel's forward at 0.2 s: 0.0 deg.
- Auto release after 540 deg at 2.20-2.27 s (θ 133-145), lands back on the run-up deck. Ends Running, `Ride` cleared,
  no leftover constraint.
- Release sweep (scripted launch at sprint jump velocity, jump press timed from the catch; θ measured at the release frame;
  exit |v| = 38.0 every time; "cross" = forward distance from the bottom point where the root comes back down to the
  bottom root height; no air input):

| θ (deg) | press after catch (s) | exit flat / vy | apex over bottom root | cross (fwd) | spec (θ: apex / cross) |
|---|---|---|---|---|---|
| 14 | 0.27 | 36.9 / 9.0 | 0.8 | 12.2 | - |
| 29 | 0.33 | 33.2 / 18.4 | 3.8 | 22.6 | - |
| 42 | 0.38 | 28.4 / 25.3 | 7.4 | 29.0 | 45: 8.55 / 29.8 |
| 49 | 0.42 | 24.8 / 28.8 | 9.7 | 30.0 | - |
| 62 | 0.47 | 18.1 / 33.4 | 13.5 | 27.5 | 60: 13.37 / 28.3 |
| 73 | 0.52 | 11.2 / 36.3 | 17.3 | 22.2 | 75: 17.70 / 20.7 |
| 89 | 0.58 | 0.7 / 38.0 | 20.3 | 10.1 | 90: 20.82 / 9.0 |
| 102 | 0.63 | -7.7 / 37.2 | 21.8 | -1.4 | - |
| 118 | 0.70 | -17.7 / 33.6 | 22.2 | -14.0 | - |
| 134 | 0.77 | -26.4 / 27.4 | 21.1 | -23.1 | - |
| 150 | 0.84 | -32.9 / 19.0 | 19.6 | -25.4 | - |
| 162 | 0.88 | -36.2 / 11.6 | 18.6 | -24.0 | - |
| 178 | 0.95 | -38.0 / 1.1 | 18.0 | -22.4 | 180: flies back, crosses 21.7 behind |
| 190 | 1.00 | -37.4 / -6.8 | 17.7 | -21.3 | - |
| 211 | 1.08 | -32.7 / -19.3 | 16.4 | -18.2 | - |
Agreement with the spec's table: within 0.1-1.5 studs once the angle difference is allowed for (no difference > 10 %; the
spec values are at round angles, ours at the measured release angle). Angular rate on the circle 242 deg/s; the body needs
≈ 0.15 s to be pulled from the catch point (2.3 outside the circle) onto it, so θ vs press time is not linear early.
Real-key releases: 0.44 s -> 59 deg (lands 62 ahead on the floor), 0.62 s -> 109 deg, 0.77 s -> 139 deg, 0.98 s -> 217 deg.
- Self-recatch: none of the 14 sweep releases or the 10 real-key rides re-caught the wheel (incl. 89-118 deg, which fall
  back through the circle); every 540 deg no-press ride ended once. (Not a dedicated 10-release 60-100 deg run.)

### Pinwheel R 12, MaxSpeed 50, off the lip (spec row 12 geometry)
- Walk off the lip, real keys, lane x 149 / 150 / 151 / 152 / 153: **5 / 5 caught** (catch at z 114.7-114.9, root 11.9-12.4,
  ride 38.0, speed error 0.6-0.9 %).
- Sprint off the lip (real keys, from Q down the ramp): **1 / 1** (entry 31.4, ride 38, catch z 116.4).
- Slide off the lip (real keys, sprint + C from Q): **1 / 1** (entry 48.3, ride capped at 50, catch (151, 12.2, 118.5),
  speed error 0.2 %); no press -> 540 deg, released at 172 deg flying back north at 47 flat, landed on the slide ramp.
- Release window to T1 (top 24, face 3 past the rim), scripted, measured θ at the release frame:
  - ride 38 (sprint / walk entry): T1 from θ 56 (press 0.50 s) to 85 (0.67 s); 52-55 -> hit T1's face -> floor; 92 -> floor
    9.5 ahead. **Window ≈ 0.164 s** (29 deg at 181 deg/s).
  - ride 50 (slide entry, launched at the real catch point): T1 from θ 54 (0.265 s) to 86 (0.399 s); 51 -> floor;
    90 -> floor. **Window ≈ 0.134 s** (frame resolution 0.017 s: between 0.134 and 0.167).
  - Both ≥ 0.12 s -> the bench rule needs no change: R 12, T1 top 24 kept.
  - Caveat: releases at the low edge (θ 54-64) land at 15.1-15.3 past the hub = on T1's very edge (the body scrapes up the
    face and stands on the lip); clean landings ≥ 2 onto T1 start at θ ≈ 66 at ride 50 (window ≈ 0.084 s if only those count).

### Glide Kite - NOT MEASURED (the owner's stop came first)
Built and running in Play (selfTest passes, no errors), but no flight was driven.

### Facing fix (Rides.client), grapple sink, device checks - NOT MEASURED
- Pinwheel facing vs forward: 0.0 deg at 0.2 s (all rides above). The Ribbon Post / zip / rail facing after the fix was
  NOT measured in Play (target: within 15 deg after 0.2 s; the selfTest's controller check passes for a target turning
  300 deg/s from a 90 deg start).
- Grapple sink: built (`RideGuard`: Priority 2000, Sink, E + ButtonX while `Ride` is set; touch GRAB button hidden while
  riding, because Sink only covers bound KeyCodes). NOT proven in Play.
- Video clips, device simulator (touch / gamepad), unit-test harness: skipped (owner stop).

## FAILING / NOT MEASURED (exact; for the GPT tuning pass)
Nothing measured has failed. Not reached:
1. Glide Kite: catch window along the pier for a sprint jump; flights at release 0.4 / 0.8 / 1.2 / 1.6 / 2.0 s and auto
   (2.4 s); yaw gate (20 deg diagonal must not catch, 8 deg must); floor exit into a raised deck; blocked exit into a wall.
   Expected from the maths (no drift): flat 36 for a sprint entry, sink 5/s, auto release after 2.4 s = 86 flat / 12 down.
2. Pinwheel R 12: sprint and slide off the lip at 5 lane positions each (only 1 each, both centre line x 151).
3. Pinwheel R 12 window at ride 50 counts edge landings (θ 54-64 land 0.1-0.3 past T1's face top edge): if those are not
   acceptable, the clean window is ≈ 0.084 s (θ 66-86) < 0.12 s, and R or T1 needs the tuning pass.
4. Self-recatch: dedicated 10 releases between 60 and 100 deg (none of the incidental ones re-caught).
5. Ride facing after the fix on Ribbon Post / Kite Line / Peel Rail (Play), and the Ribbon Post hoop sitting in the hands
   after its turn to the radial plane (visual, not checked).
6. Grapple sink proof (E with a GrapplePoint in range mid-ride, then off the ride); touch GRAB hide; gamepad ButtonX.
7. Death / reset / teleport mid-ride on the new rides (code path = RideBody.lost -> stop(nil): destroys constraints, stops
   the pose, clears `Ride`, Freefall; not driven).
8. Ride-to-ride (kite release into a wheel).
9. Screenshots 20-23 and the two video clips.

## Known limits (also `shortcut:` comments in code)
- Wheel / kite motion is local to each client (others see them idle / at the perch).
- The wheel's bar meets the hands 0.19 off (the Hang pose holds the hands 0.19 behind the root; the pivot is only raised 0.28).
- `Glide.Steer` is implemented (re-anchors the line and turns the heading) but untested; it is 0.
- Bench release angles depend on frame timing of the press (one frame = 3-4 deg at these speeds).
- The tagged `SwingWheel` / `GlideKite` attributes are not yet part of the KiteRun checksum rows (tags are).

## Section files (Batch 1, 2026-12-11) - for the section C / D / E writers
`KiteRun.luau` loads `src/tools/maps/kiterun/Section<X>.luau` for X = C, D, E after section B and before the contract asserts
and the checksum. Each file returns `function(ctx)`. A missing file (404) is skipped silently; a file that fails to compile or
throws is printed as `Kite Run section X: FAILED: <err>` and skipped (parts it made before the error stay in the map).
`ctx` fields (all positions WORLD unless the helper says K-local):
- `K`, `L(x, y, z)` (K-local -> world; x east, z south, heights = deck tops), `BASIN` (-9), `UP` (cylinder-vertical CFrame),
  `HAND_UP` (0.28).
- `map`, `M` (folders `Bananas`, `Checkpoints`, `Geometry`, `Decor`), `geo`, `deco`, `Link` (empty folder for `Portal_*`), `Kit`,
  `Config` (a clone of Shared.Config), `CollectionService`.
- `part`, `prop` (Kit), `rod(name, a, b, d, color, parent, mat?)`, `attach(part, name, worldPos)`.
- K-local helpers: `deck(name, x0, x1, z0, z1, top, parent, color?)`, `deckP(name, x0, x1, z0, z1, top, color?)` (deck + pier pillar
  to the basin), `block(name, x0, x1, z0, z1, top, color?)` (solid down to the basin; what recovery pads rise against),
  `pier(deckPart)`, `pad(name, x, deckTop, z, power)` (Kit trampoline, use deckTop = BASIN for recovery pads),
  `banana(x, y, z)` (numbering continues after section B: B1..B10 are taken), `checkpoint(i, x, y, z)` (Kit checkpoint into
  `Checkpoints`; CP1 F and CP2 T1 are taken).
- Ride constructors (world positions): `zipLine(name, a, b, mastFloorY?, stopFloorY?, parent)`, `grindRail(name, pts, postFloorY?, parent)`,
  `ribbonPost(name, x, floorY, z, ringY, restAngle, parent)`, `pinwheel(name, hub, forward, radius, maxSpeed?, floorY, side, parent)`,
  `glideKite(name, bar, facing, parent)` (signatures and meaning: "Map constructors" above).
- `colors` = STONE, STONE_MID, TIMBER, BRONZE, CREAM, SKYWATER, ROCK, TEAL, CORAL.
Box rule: section B and the old loop keep the flat box (x -75..200; z 0..185 west of x 75, z 20..165 east of it); parts made by a
section file only have to pass the 3D LANTERN limit `sqrt(x^2 + (z + 200)^2 + y^2) <= 414` (K-local) and y >= -20. All the
other asserts (no TrussPart, `Portal_*` only under `Link`, no enabled SpawnLocation, collidable parts >= 0.7 thick) and the
checksum (tags + every collidable part; `SwingWheel` / `GlideKite` rows also carry Radius, MaxSpeed and facing) apply to them.
