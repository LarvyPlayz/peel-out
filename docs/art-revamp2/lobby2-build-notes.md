# Lobby2 "Peelhaven" — greybox build notes

Builder: `src/tools/maps/Lobby2.luau` (collision + gameplay layer only, on-palette SmoothPlastic), rebuilt for the **Heartroot v2**
collision (`heartroot-collision.json` → generated `src/tools/maps/Lobby2Heartroot.luau` via `python src/tools/maps/gen_heartroot.py`)
and play-tested on 2026-12-10. Route graph, nodes, sight lines and the per-edge play-test record: **`layout.md`**. Lighting: preset
`LANTERN` in `src/StarterPlayer/StarterPlayerScripts/WorldFX.client.luau`. Kit.luau is unchanged.

**Collision lock: checksum `503891245` over `366` rows** (expansion pass, 2026-12-10: 338 colliding parts — 141 Heartroot / cascade
boxes, the trunk now two cylinders — plus 6 MonkeyBar, 2 GrapplePoint, 2 LaunchHoop (now in LOCK_TAGS), 1 BouncePad, ice surfaces,
18 BananaSpin), 706 instances, 529 BaseParts, 507 Kit parts. Budget 650 rows / 2500 instances (asserted). Previous lock (core only):
`561407380` over `229`. An art pass that changes collision must re-record it on purpose.

## Run it (Studio, Edit mode)

1. Serve `src/`: `python -m http.server 34873 --bind 127.0.0.1` (run in `src/`; `127.0.0.1:34873` must be in the MCP HTTP allow list).
2. Sync scripts (WorldFX carries `LANTERN`): `execute_luau` →
   `loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/tools/Sync.luau?t=" .. os.clock()))()`
3. Build: `execute_luau` →
   `return loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/tools/maps/Lobby2.luau?t=" .. os.clock()))()`
   → `Lobby2 (Peelhaven) built: 507 parts, 18 bananas, 8 spawn pads, checksum 503891245 over 366`. Re-runnable (old copy destroyed).
4. Play-test: Play, then paste `src/tools/Lobby2Probe.luau` into `execute_luau` on the **Client** (loadstring and client HTTP are off
   there); it sets `_G.P` (`P.drive`, `P.chimney`, `P.grap`, `P.crestPts`, expansion: `P.kick`, `P.swing`, `P.firstLand`). Faster: in Edit,
   put the probe source in a ModuleScript `ReplicatedStorage.Lobby2ProbeTmp`, start Play and `require` it on the Client (delete it after).
   Probe pitfall: never zero the move input on the same frame as a jump (`hold = false` on the next waypoint) — ground drag kills the
   run-up before take-off and the jump goes straight up. Sprint = `user_keyboard_input` keyDown LeftShift (keyUp after).
   If `start_stop_play` wedges: `task.spawn(function() game:GetService('StudioTestService'):ExecutePlayModeAsync({}) end)`.

Checked on this build: Hub / Course_0…3 descendant counts identical before and after (1700 / 555 / 903 / 145 / 1316); builder contracts
pass (8 pads, 18 bananas, 8 cameras, no Start, no `Portal_*`, no TrussPart, colliders ≥ 0.7 thick — the art-derived root legs are 0.72 —
and < 400 from O, nothing collidable within 13 of the floor over the hall path x −7…7, z −52…54 except the causeway, the spawn ramp's
foot and the chute lip); no tree box intersects anything but the plaza, deck, toe steps and (by design) the spawn ramp's foot.

## Where it lives and why

`workspace.Maps.Lobby2`, origin O = (6000, 200, 6000). Checked every reader of `workspace.Maps`:

| System | What it keys on | Lobby2 |
|---|---|---|
| SpeedrunService (`course`, BananaTouched, HUD arming, Movement reset) | a `Start` part + `Bananas` folder | no `Start` → never runnable |
| SpeedrunService.Init portal wiring | any BasePart named `Portal_*` under Maps | sheets are `PortalSheet_*` (builder asserts) |
| RoundService / PowerupService | fixed `ARENAS = {Hub, Course_3, Course_1}`, `PowerupSpawns` | not listed, no PowerupSpawns |
| Roblox spawning | enabled SpawnLocations | pads are plain props (builder asserts) |
| WorldFX `presetFor` / zones | `LightingPreset` attribute + 420-stud radius round O | `LANTERN` |

Bananas are **visual-only** route markers (no `Start`, so nothing collects them; WorldFX still spins/outlines them).

## LANTERN sun (pinned in Studio)

**Superseded by D21 (2026-12-10):** the sun now sits low in the south-west, behind-left of the spawn view: ClockTime 16.03,
GeographicLatitude 69.75 → (−0.602, 0.341, 0.722), ~20° up. See `lighting.md`. The text below is the earlier pin, kept for history.

Grid search over `Lighting:GetSunDirection()` (lat −89…89 step 1, time 0…24 step 0.1, then refined): **ClockTime 15.15,
GeographicLatitude −45.85** → sun direction (−0.259, 0.239, −0.936), 0.03° from the target (−0.26, 0.24, −0.94). From C1 the sun sits
left of the trunk, ~14° up (see C1.jpg). Verified in Play: at a Lobby2 pad the client reads 15.15 / −45.85; teleported to the Hub
it switches back to the Hub preset (15.00 / −20), and on again when you return.

## Physics used (live `Config.luau`)

Walk 20 / sprint 30, jump apex 4.89, jump-up ≤ 4.5, wall kick ≈ +5.3 per kick across 11, never the same face twice, monkey bar =
instant re-jump, grapple range 60, floors ≤ 45°. The character collides through a 2 × 2 root riding 1.47 above the feet: step risers
stall a walk (stairs are ramps), parapets need 3.5, catch walls need the feet apex + 1.5. Reach table and margins: `layout.md`.

## What changed for Heartroot v2 (2026-12-10)

- **Tree from the JSON (141 boxes):** sub-Models `Heartroot/RootSE|RootNE|RootNW|RootSW|SecondaryLegs` + `Trunk`, `VaultBoss`; cascade
  boxes in `Skywater`. Each part keeps `Dress` (`RootSE`… / `RootStair` / `Trunk` / `VaultBoss` / `Cascade` / `Secondary_n_Leg`) and
  attribute `Group` (walk / stair / body / trunk / cascade). The old Root* / Stair* / Slab / Bed / Water / Cascade parts are gone.
- **Root-toe steps** (collision only, top 2.3) at the SE / NE / NW knuckles (4.6): SE / NW 7 × 6.3 in front, NE 4 × 4.3 beside (kept
  south of z −43, the chute run-out lane).
- **Spawn:** the causeway lands at z 53.8, so the spawn moved 10 south: 20.6° ramp z 52…60 under the art's 1-stud treads, cheek walls
  x ±7…9.2 (2.3 → flush), apron x ±30 z 60…72, pads on an arc r 120 round (0, 3, 184). Side ramps and the r-14 lobe removed.
- **Gate:** steps → one 24° ramp z −52…−61; art front steps 0.4 / 0.8 / 1.2 → a 28° ramp z −66.15…−68.4 + threshold (x ±8, top 5.2);
  gate lobe centre (0, −87) so it no longer pokes above the ramp.
- **Market:** Awning_E1 removed (the NE root fills its run-out); roof huts E1 x 58…64 z −36…−29 to 23.2, E2 x 61.6…68 z 4.6…12 to 29.4,
  E3 x 56…62 z 29…36 to 19; parapets 1 wide × 3.5 above the roof on E1 N, E2 E, E3 S (x 51…56) and E3 E; crate stack 2 east (x 36…51).
- **Yard:** trampoline removed (see layout.md); kiosk x −53.6…−48 z −34…−28.5 to 27.6; KickBlock_E 3 thick (x −51.5…−48.5) top 24,
  KickBlock_W top 30, both Lobby2-local plain cream with one amber stripe; tower rim screen x −66…−65 z −34…−16 to Y 30; chute-head
  parapets W + N; crane post (−42, 0, −30) and the ring visuals turned 90° to face the tower (the trigger ball is unchanged).
- **Monkey bars** bronze, knobs + rails timber (gold = collectible only).
- **Cameras:** C1–C4 / C7 / C8 as before (shifted with the spawn); C5 → (−50, 8, 34), C6 → (−13, 33, 12).

## Captures

`docs/art-revamp2/shots/layout/`: `top.jpg` (520 above, FOV 22, north up), `C1…C8.jpg` (Cameras folder, FOV 70) and 24 node → next-node
shots `N<id>_to_N<id>.jpg` (eye ≈ feet + 4, FOV 90). Play, LANTERN on (15.15 / −45.85 read back), HUD ScreenGuis disabled, PeelMovement
`Camera` toggled out of 1P (no viewmodel), character parked on the Shop islet, camera pinned at `RenderPriority.Last + 10`; bananas within
7 studs of the eye hidden for that frame only. `shots/greybox/` keeps the previous build's C1…C8.

## Expansion (2026-12-10)

Three districts (Sprout Garden SW, Kite Pier NE, Lantern Wharf NW), the Promenade lane under the SW / W rim, the Sky Loop (hoops →
two high islets → chute onto E2), the cascade swing, the rooftop bunting run, awning / balcony / stall / coping colliders, and the
E2-hut and trunk collision corrections. Graph, margins, Play record, rulings and cuts: `layout.md` → EXPANSION. Captures:
`shots/layout2/`. Every BasePart now carries a `Dress` slot (the builder asserts it; Kit gameplay pieces get theirs in a final pass).

### Expansion footprints (main pieces; every row is in `lobby2-collision.json`)

| Dress slot | Piece | Footprint (local) | Top |
|---|---|---|---|
| GardenBowl | GardenFloor | cylinder r 34 at (−133.4, ·, 102.2) | −5 |
| GardenTerrace | Terrace ×20, Porch, PorchLanding | ring r 11…34 (60° open toward the core: porch r 24…40) | 2 |
| Hedge | Hedge ×12 (+ SI1 leaf wall ×3) | r 33…34.5 | 9 (SI1: 44) |
| Stair_Straight | BowlRamp, DockStair, StairA, StairB | ramps 25.8° / 27.9° / 22.6° / 16.5° | |
| Trampoline | BouncePad (Power 67) | 10 × 1.4 × 10 at the bowl centre | −4.8 |
| LookoutPlanter / KickBlock | planter 10 × 10; blocks 10 × 2, 6 off its ±u faces | at C + 21 w | 8.5 / 12 |
| DistrictGround | PierGround / Wharf | r 32 at (136, ·, −78.8) / (−130.9, ·, −70) | 2 / 6 |
| Workshop / WorkshopRoof | W1 x 120…132 z −70.5…−51 (roof to z −32); W2 x 110…154 z −110…−98 | | 20 / 22 |
| Cart / Ledge | HandCart x 112…117 z −98…−93; Ledge x 119 / 131 / 143 (+10), z −98…−95 | | 6.5 / 10.2 / 13.9 / 17.6 |
| PierDeck | x 120…132, z −52…2 | | 2 |
| Hoop_Launch | A (126, 22.5, −29.5) 30° Speed 85; B (126, 28.3, −8.4) 60° Speed 80 | 10 × 10 × 1 | |
| HighIslet | SI1 (126, ·, 16) r 12; SI2 (63.3, ·, −56) r 10 | | 38 / 46 |
| RopeBridge | SI1 → SI2, 6 wide + rails | | 38 → 46 |
| SlideChute | sky chute x 63.3 z −46.5 → −8.5 (7 wide, walls); DockSlide (ice) | | 46 → 24; 6 → −6 |
| WharfDock / Boardwalk / SlideBeam | dock 16 × 25; boardwalk 10 wide to the lane; beam bottom deck + 3.8 | | −6 / −6 → −10 |
| Promenade_Deck / Promenade_Skirt | lane r 69.5…84, θ 48…102 (9 × 6°); skirt r 66…70.5 to −5.9 | | −10 |
| Balustrade | all new rails / parapets, 1.5 wide, 3.5 above the walk | | |
| Hurdle | θ 62 / 68 / 86, r 70.5…84 | 1.9 thick | −8 |
| RestPlatform | 12 × 12 mid-bridge ×3 | | 1 / 1 / 3 |
| MarketStall / SpawnBalustrade | stall x 39…47 z 41…47; coping (42, 44) → (27, 62), 3 wide | | 9 / 6 |
| Awning_A/B | wedges 9 (E3: 8) × 5 on E1 / E2 / E3 west faces | 8 → 6.2 | |
| House_E2 | E2_Balcony x 52…60 z 12…14.5; E2_Hut x 58.5…68.05 z 2…12.05 | | 11 / 30.8 |
| Trunk | Trunk r 8 Y 24…32; TrunkCollar r 12.5 Y 32…40 (3° lean) | | |
| Ring_Cascade | grapple ring (16, 42, 31), no crane | | |

### Coverage: NEW slots (from `python src/art/coverage_audit.py`)

| Slot | What it is, size | What a player does on it |
|---|---|---|
| Awning_A / Awning_B | shopfront awning wedge 9 × 5, 8 → 6.2 high | lands from a roof drop and slides off to the street |
| Balustrade | rail / parapet, 1.5 wide × 3.5 above the walk (lane, pier, roofs, dock, boardwalk, porch, stairs) | is stopped by it; can hop onto its top |
| Boardwalk | 10 × 22 plank walk, −6 → −10 | runs / slides from the dock onto the lane |
| Cart | hand cart, box 5 × 5 × 4.5 | first jump-up of the ledge course |
| DistrictGround | district disc r 32 (Kite Pier, Lantern Wharf) | walks the district |
| GardenBowl | bowl floor r 34 (visible r 11), 7 below the terrace | runs across it onto the trampoline |
| GardenTerrace | terrace ring r 11…34 + porch | lands on it from the pad; walks round to the gate |
| GrappleCrane / GrappleRing | yard crane + ring (core) | grapples and swings to the deck |
| Hedge | leaf wall 18 × 7 × 1.5 | is caught by it (garden rim, SI1 back wall) |
| HighIslet | floating islet r 10–12, 6 thick | lands from the hoops; crosses to the chute |
| Hoop_Launch | launch ring, 10 opening (+ kite marker) | flies through it and is launched |
| Hurdle | 14 × 2 × 1.9 timber hurdle | jumps it on the lap |
| KickBlock / KickBlock_E / _Low / _W | cream kick block with amber band (SG 10 × 17 × 2; yard 5 / 3 × 25–31 × 12) | wall-kicks off it |
| Landmark_KiteMast / _LanternMast / _SkyMast / _Sprout | district landmark (mast 1.6 × 28–34; sprout 3 × 30) | sees it from spawn / the deck; never touches it |
| Ledge | 10 × 3 × 1.5 wall ledge | hops along it up W2 |
| LookoutPlanter | 10 × 10 × 6.5 raised planter | kicks up onto it; the sprout's base |
| MarketStall | 8 × 6 × 10 stall with a flat roof | runs over its roof on the bunting run |
| MonkeyBar | bar rungs + rails (core + Kite Pier) | swings across |
| PierDeck | 12 × 54 pier deck over the cloud | walks out under the hoop line |
| PortalSheet_* | portal sheets (4) | walks through to a mode |
| Promenade_Deck / Promenade_Skirt | curved lane 14 wide at −10 / retaining wall under the rim | runs the lap |
| RestPlatform | 12 × 12 mid-bridge platform | pauses; stair B arrives at the SG one |
| Ring_Cascade | grapple ring on a chain from the SE crown petal | swings from E3 to the west plaza |
| RopeBridge | 6 × 46 plank bridge with rope rails | walks SI1 → SI2 |
| ShopHouse | 16 × 12 × 12 house on the wharf | landmark / shop front (not reachable) |
| SlideBeam | beam 13 wide, bottom 3.8 above the deck | slides under it |
| SpawnBalustrade | spawn coping 3 × 23, top 6 | runs it from the stall down to spawn |
| SpawnTerrace | spawn apron 60 × 12 | spawns here |
| Stair_Straight | straight stair ramps (bowl, dock, stairs A / B) | walks up / down |
| Trampoline | 10 × 10 pad | bounces out of the bowl |
| WharfDock | 16 × 25 dock at −6 | lands from the slide / stair |
| Workshop / WorkshopRoof | long-eaved workshops (W1 12 × 20, W2 44 × 12) | runs the roofs; bars between them |

## FOOTPRINT (for the mesh authors)

> The table below is the **pre-expansion** core read-back (its Islet_* / old bridge rows no longer exist). `lobby2-collision.json` is current: 529 rows, every BasePart, with dress slots.

Every collision part and dress placeholder, read back from Studio after the final build, is in **`lobby2-collision.json`** (220 rows:
`cframe` = `GetComponents()` local to O, `eulerXYZdeg`, `size`, `dress`, plus `group` on the 141 Heartroot / cascade boxes, which are not
repeated below — see `heartroot-collision.json`). Roblox axes (x east, y up, z south); Roblox → Blender: (x, y, z) → (x, −z, y). Cylinder
axis = local X; WedgePart = tall face at local +Z. Meshes must not add collision. Readings that matter: stairs / steps are ramps through
the art's tread noses (spawn 20.6°, gate 24°, gate front 28°); parapets stand 3.5 above their roofs (art balustrades are lower — an
invisible top is fine) and the tower's rim screen reaches Y 30 (art: a belfry screen or tall balustrade); kick blocks W 30 / E 24 / low 9.

| Dress slot | Part | Shape | Collide | Position (x, y, z) | Size (x, y, z) | Rot XYZ° |
|---|---|---|---|---|---|---|
| Bridge_Practice | Bridge_Practice | Block | y | (-69.152, -2.995, 52.992) | (8, 2, 38.5706) | (-170.3, 52.2, 172.3) |
| Bridge_Shop | Bridge_Shop | Block | y | (-59.233, 2.012, -58.959) | (8, 2, 39.075) | (45.6, 77.6, -44.9) |
| Bridge_Tag | Bridge_Tag | Block | y | (65.45, 0.002, -51.886) | (8, 2, 33.005) | (9.7, -68.9, 9) |
| CrateStack_E3 | Crate_1 | Block | y | (38.5, 1.75, 38.5) | (5, 5.5, 5) | (0, 0, 0) |
| CrateStack_E3 | Crate_2 | Block | y | (43.5, 4, 38.5) | (5, 10, 5) | (0, 0, 0) |
| CrateStack_E3 | Crate_3 | Block | y | (48.5, 6.25, 38.5) | (5, 14.5, 5) | (0, 0, 0) |
| Deck | Deck_1 | Block | y | (-3.919, 24.5, 12.918) | (11.53, 3, 11) | (180, 16.9, -180) |
| Deck | Deck_2 | Block | y | (-10.435, 24.5, 8.565) | (11.53, 3, 11) | (180, 50.6, -180) |
| Deck | Deck_3 | Block | y | (-13.435, 24.5, 1.323) | (11.53, 3, 11) | (180, 84.4, -180) |
| Deck | Deck_4 | Block | y | (-11.906, 24.5, -6.364) | (11.53, 3, 11) | (0, 61.9, 0) |
| Deck | Deck_5 | Block | y | (-6.364, 24.5, -11.906) | (11.53, 3, 11) | (0, 28.1, 0) |
| Deck | Deck_6 | Block | y | (1.323, 24.5, -13.435) | (11.53, 3, 11) | (0, -5.6, 0) |
| Deck | Deck_7 | Block | y | (8.565, 24.5, -10.435) | (11.53, 3, 11) | (0, -39.4, 0) |
| Deck | Deck_8 | Block | y | (12.918, 24.5, -3.919) | (11.53, 3, 11) | (0, -73.1, 0) |
| FloatRock_1 | FloatRock_1 | Cylinder | y | (85, 11, -20) | (6, 12, 12) | (0, 0, 90) |
| FloatRock_2 | FloatRock_2 | Cylinder | y | (111, 7, -27) | (6, 12, 12) | (0, 0, 90) |
| FloatRock_3 | FloatRock_3 | Cylinder | y | (112, 3, -54) | (6, 12, 12) | (0, 0, 90) |
| GateStep | GateStep | Wedge | y | (0, 2, -56.5) | (38, 4, 9) | (180, 0, -180) |
| GateTerrace | GateApron | Block | y | (0, 1, -63.5) | (38, 6, 5) | (0, 0, 0) |
| GateTerrace | GateLobe | Cylinder | y | (0, 1, -87) | (6, 52, 52) | (0, 0, 90) |
| GrandGate | GateFrontSteps | Wedge | y | (0, 4.6, -67.275) | (29.6, 1.2, 2.25) | (180, 0, -180) |
| GrandGate | GateThreshold | Block | y | (0, 3.6, -71.45) | (16, 3.2, 6.1) | (0, 0, 0) |
| GrandGate | GrandGatePost | Block | y | (10.5, 16, -72) | (5, 24, 5) | (0, 0, 0) |
| GrandGate | GrandGatePost | Block | y | (-10.5, 16, -72) | (5, 24, 5) | (0, 0, 0) |
| House_E1 | E1_Body | Block | y | (55, 5, -26) | (18, 22, 20) | (0, 0, 0) |
| House_E1 | E1_Hut | Block | y | (61, 20.1, -32.5) | (6, 6.2, 7) | (0, 0, 0) |
| House_E1 | E1_Parapet_N | Block | y | (52, 19.25, -35.5) | (12, 4.5, 1) | (0, 0, 0) |
| House_E1 | E1_Roof | Block | y | (55, 17, -26) | (18, 2, 20) | (0, 0, 0) |
| House_E2 | E2_Body | Block | y | (59, 8, 1) | (18, 28, 22) | (0, 0, 0) |
| House_E2 | E2_Hut | Block | y | (64.8, 26.2, 8.3) | (6.4, 6.4, 7.4) | (0, 0, 0) |
| House_E2 | E2_Parapet_E | Block | y | (67.5, 25.25, -2.7) | (1, 4.5, 14.6) | (0, 0, 0) |
| House_E2 | E2_Roof | Block | y | (59, 23, 1) | (18, 2, 22) | (0, 0, 0) |
| House_E3 | E3_Body | Block | y | (53, 2.75, 27) | (18, 17.5, 18) | (0, 0, 0) |
| House_E3 | E3_Hut | Block | y | (59, 15.75, 32.5) | (6, 6.5, 7) | (0, 0, 0) |
| House_E3 | E3_Parapet_E | Block | y | (61.5, 14.75, 23.5) | (1, 4.5, 11) | (0, 0, 0) |
| House_E3 | E3_Parapet_S | Block | y | (53.5, 14.75, 35.5) | (5, 4.5, 1) | (0, 0, 0) |
| House_E3 | E3_Roof | Block | y | (53, 12.5, 27) | (18, 2, 18) | (0, 0, 0) |
| Islet_Practice | IsletBody | Cylinder | y | (-94, -7, 72) | (6, 28, 28) | (0, 0, 90) |
| Islet_Shop | IsletBody | Cylinder | y | (-92, 3, -64) | (6, 32, 32) | (0, 0, 90) |
| Islet_Tag | IsletBody | Cylinder | y | (92, -1, -62) | (6, 28, 28) | (0, 0, 90) |
| KickBlock_E | KickBlock_E | Block | y | (-50, 11.5, -10) | (3, 25, 12) | (0, 0, 0) |
| KickBlock_Low | KickBlock_Low | Block | y | (-65, 4, -1) | (5, 10, 6) | (0, 0, 0) |
| KickBlock_W | KickBlock_W | Block | y | (-65, 14.5, -10) | (5, 31, 12) | (0, 0, 0) |
| KickCrate | KickCrate | Block | y | (-65, 1.75, 4.5) | (5, 5.5, 5) | (0, 0, 0) |
| Plaza | PlazaDisc | Cylinder | y | (0, -3, 0) | (6, 140, 140) | (0, 0, 90) |
| PortalSheet_Courses | PortalSheet_Courses | Block | n | (0, 14, -72) | (16, 17.6, 0.4) | (0, 0, 0) |
| PortalSheet_Practice | PortalSheet_Practice | Block | n | (-101.145, 2, 77.473) | (10, 12, 0.4) | (-180, 52.6, -180) |
| PortalSheet_Shop | PortalSheet_Shop | Block | n | (-101.03, 12, -70.282) | (10, 12, 0.4) | (0, 55.2, 0) |
| PortalSheet_Tag | PortalSheet_Tag | Block | n | (99.463, 8, -67.03) | (10, 12, 0.4) | (0, -56, 0) |
| RootNE | RootToe_NE | Block | y | (14.644, 0.65, -39.666) | (4, 3.3, 4.3) | (180, -50.8, -180) |
| RootNW | RootToe_NW | Block | y | (-44.63, 0.65, 3.392) | (7, 3.3, 6.3) | (0, -10.5, 0) |
| RootSE | RootToe_SE | Block | y | (37.382, 0.65, -10.05) | (7, 3.3, 6.3) | (180, -0.6, -180) |
| SlideChute | IceChute | Block | y | (-35.885, 10.101, -45) | (10, 2, 50.1856) | (-90, -64, -90) |
| SlideChute | IceChuteLip | Block | y | (-9.818, -0.735, -45) | (10, 2, 5.9999) | (90, -85, 90) |
| SmallGate_Practice | SmallGatePost | Block | y | (-97.193, 3, 82.634) | (3, 14, 3) | (-180, 52.6, -180) |
| SmallGate_Practice | SmallGatePost | Block | y | (-105.097, 3, 72.311) | (3, 14, 3) | (-180, 52.6, -180) |
| SmallGate_Shop | SmallGatePost | Block | y | (-104.743, 13, -64.947) | (3, 14, 3) | (0, 55.2, 0) |
| SmallGate_Shop | SmallGatePost | Block | y | (-97.316, 13, -75.617) | (3, 14, 3) | (0, 55.2, 0) |
| SmallGate_Tag | SmallGatePost | Block | y | (103.098, 9, -61.641) | (3, 14, 3) | (0, -56, 0) |
| SmallGate_Tag | SmallGatePost | Block | y | (95.829, 9, -72.419) | (3, 14, 3) | (0, -56, 0) |
| SpawnPad_1 | Spawn_1 | Block | n | (-25.973, 3.2, 66.845) | (6, 0.4, 6) | (0, -21.2, 0) |
| SpawnPad_2 | Spawn_2 | Block | n | (-18.625, 3.2, 65.454) | (6, 0.4, 6) | (0, -15.9, 0) |
| SpawnPad_3 | Spawn_3 | Block | n | (-11.204, 3.2, 64.524) | (6, 0.4, 6) | (0, -9.9, 0) |
| SpawnPad_4 | Spawn_4 | Block | n | (-3.739, 3.2, 64.058) | (6, 0.4, 6) | (0, -3.3, 0) |
| SpawnPad_5 | Spawn_5 | Block | n | (3.739, 3.2, 64.058) | (6, 0.4, 6) | (0, 3.3, 0) |
| SpawnPad_6 | Spawn_6 | Block | n | (11.204, 3.2, 64.524) | (6, 0.4, 6) | (0, 9.9, 0) |
| SpawnPad_7 | Spawn_7 | Block | n | (18.625, 3.2, 65.454) | (6, 0.4, 6) | (0, 15.9, 0) |
| SpawnPad_8 | Spawn_8 | Block | n | (25.973, 3.2, 66.845) | (6, 0.4, 6) | (0, 21.2, 0) |
| SpawnStair | SpawnStair | Wedge | y | (0, 1.5, 56) | (14, 3, 8) | (0, 0, 0) |
| SpawnStair | StairCheek | Block | y | (8.1, 0.662, 57.017) | (2.2, 4, 6.4381) | (173.8, 0, -180) |
| SpawnStair | StairCheek | Block | y | (-8.1, 0.662, 57.017) | (2.2, 4, 6.4381) | (173.8, 0, -180) |
| SpawnTerrace | SpawnApron | Block | y | (0, -1, 66) | (60, 8, 12) | (0, 0, 0) |
| TreehouseHut | TreehouseHut | Block | n | (10.124, 30, -12.065) | (7, 8, 6.5) | (0, -40, 0) |
| YardTower | ChuteHead | Block | y | (-62, 8, -42) | (8, 28, 16) | (0, 0, 0) |
| YardTower | ChuteHead_Parapet_N | Block | y | (-61.5, 23.25, -49.5) | (7, 4.5, 1) | (0, 0, 0) |
| YardTower | ChuteHead_Parapet_W | Block | y | (-65.5, 23.25, -42) | (1, 4.5, 16) | (0, 0, 0) |
| YardTower | TowerKiosk | Block | y | (-50.8, 24.3, -31.25) | (5.6, 6.6, 5.5) | (0, 0, 0) |
| YardTower | Tower_Parapet_W | Block | y | (-65.5, 25.5, -25) | (1, 9, 18) | (0, 0, 0) |
| YardTower | YardTower | Block | y | (-57, 8, -25) | (18, 28, 18) | (0, 0, 0) |
