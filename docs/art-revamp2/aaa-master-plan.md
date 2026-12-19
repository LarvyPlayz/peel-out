# PEEL OUT — AAA Prototype Master Plan (Gemini 4 Neon Design Spec, 2026-12-18)

Owner mandate: Elevate PEEL OUT from a mid greybox obby feel into an unmistakable **AAA Steam/console-grade momentum parkour prototype** — genuinely hard, deeply creative, visually cohesive with Peelhaven's Lanternroot art bible, zero greybox at spawn, powered by swing-ring-level kinetic mechanics, VHOLUME-style wall-running, Mario Odyssey/Wonder active power-ups & playful enemies, real Blender 3D models, and all 6 biome Sets playable and dressed.

## Visual Concept Anchors (Generated via Nano Banana from Peelhaven Gallery)
All new mechanics, Blender models, courses, and biome passes MUST match these 4 sheets + the existing `K1_hero_spawn_r2.png`, `KR1_kiterun_start_paintover_r1.png`, `S13_material_sheet.png`, `S20_parkour_pieces_kit_r1.png`, `S21_rides_kit.png`:
1. `docs/art-revamp2/refs/aaa/AAA_01_kinetic_parkour_kit.png` — Curved Wall-Run Billboard, Elastic Sky-Slingshot Ring, Ninja Salmon-Ladder Peg Rack, Swinging Dock-Crane Grapple Rig, Carved Slam-Totem Crusher, Hydro-Skim Aqueduct Channel.
2. `docs/art-revamp2/refs/aaa/AAA_02_powerups_and_enemies.png` — Gale Stride, Flare Citrus (+ Sun-Bell Switch), Bloom Pod, Anchor Lash; Bramble Hopper, Puff-Drone, Orchard Turret-Totem.
3. `docs/art-revamp2/refs/aaa/AAA_03_apex_gauntlet_keyart.png` — Flagship hard master course "Apex Sky-Gauntlet" soaring beside Peelhaven's Heartroot tree.
4. `docs/art-revamp2/refs/aaa/AAA_04_biome_mastery_progression.png` — 6-biome architectural & difficulty escalation (Peelhaven, Vinewild, Dunewake, Stormkeep, Frostpeel, The Flickerweave).

## Hard Non-Negotiable Rules
- **GAMEPLAY-FIRST LAYOUT (Owner Reminder 2026-12-18):** NEVER port or copy a map layout directly from AI concept art! Concept images decide ONLY the art style, materials, colors, lighting mood, and asset silhouettes. Every jump gap, wall-run angle, swing-ring arc, landing deck, sightline, recovery river/floor, and route branch MUST be engineered from real `Config.luau` movement numbers and pass `Shared/Reach.luau` + Play testing so the parkour genuinely flows and makes sense!
- **Owner's Favorite Visual Direction — Lush Green Forest / Vinewild Canopy:** The owner especially loves the sunlit lush green forest/grassy canopy look (top-center panel of `AAA_04_biome_mastery_progression.png`). In addition to dressed Peelhaven, `ApexGauntlet`, and Sets 4–6, build a dedicated, gameplay-first, fully dressed **Vinewild Canopy (`Maps.VinewildCanopy`)** forest parkour course with giant braided trunks, sunlit grass/moss platforms, rope bridges, waterfalls, hydro-skim river basin below, hanging vine-ring swings, timber wall-run panels, Bramble Hoppers, and Puff-Drones!
- **Original IP only.** Principles from VHOLUME, Mirror's Edge, Mario Wonder/Odyssey/Galaxy, Donkey Kong, Cyber Hook, Titanfall 2, American Ninja Warrior; 100% original Peelhaven fiction and art.
- **Colour grammar (never broken):** Teal `#2FB8A6` / Cyan `#5BE7FF` = interactable use/grab/run/bounce-crown; Coral `#F2785C` = kinetic moving/elastic/fire/hazard tell; Aqua `#7FF0E0` = skywater; **Gold `#FFC83D` = collectible bananas ONLY.**
- **Fairness:** Zero P2W. Power-ups are fixed world stands ("Peel Pops"), never sold.
- **Keep `Movement.client.luau` and `MoveMath.luau` stable:** Additive rides/mechanics take `Humanoid:ChangeState(Physics)` with `Player:SetAttribute("Ride", kind)` and exit cleanly via `Freefall` + `Juice.BounceFired:Fire(exitVel)` (exact proven hand-over used by `Rides.client.luau`, `Pinwheel.client.luau`, `GlideKite.client.luau`).
- **UTF-8, LF line endings, ASCII-only Luau comments.** Every new script must pass `luau-lsp analyze` and every new map data table must pass `lune run tools/level/check.luau` (or its dedicated validator).
- **Studio Safety:** Only ONE Studio writer at a time (`docs/STUDIO_LOCK.md`). Preserve Lobby2 collision checksum (`503891245` over 366 colliders) and never alter `Hub` or `Course_0..3`.

---

## Pillar 1: New Kinetic Parkour Mechanics (Swing-Ring Feel Benchmark)

### 1.1 VHOLUME Momentum Wall-Run (`WallRun.client.luau` + `Shared/WallRunMath.luau`)
- **Trigger:**
  - Always active on `CollectionService` tag **`WallRun`** (curved/flat honey-timber billboards with glowing teal directional chevron band: `L2_WallRunBoard`).
  - Also active on **ANY vertical collidable wall** (not tagged `NoWallJump`, `math.abs(normal.Y) < 0.25`) while player has Peel Pop **`GaleStride`**!
  - Entry condition: airborne, `Ride == nil`, horizontal speed along wall tangent ≥ `Config.WallRun.MinEntry` (`16`), lateral raycast hit within `2.8` studs on left or right side, not on cooldown for the same wall normal (`0.32s` per-wall recatch lock).
- **Physics:**
  - Enters `Physics` state, sets `Ride = "wallrun"`, drives root with `LinearVelocity` + `AlignOrientation` along the wall tangent.
  - Speed = `clamp(max(entryAlongWall, MinSpeed 34) * (GaleStride and 1.18 or 1.0), 34, 58)` studs/s, with gentle initial lift (`vy = +5` easing down to `-7` over `MaxDuration = 1.75s` or `2.3s` with `GaleStride`).
  - Smooth camera bank **11° away from the wall** via `Juice.setCameraTilt(deg)` (restored smoothly to `0°` on exit).
  - Mint-cyan wind-ribbon trail & rapid rhythmic footstep clacks (`Sfx.cue("step", ...)`).
- **Exits:**
  - **Fresh Jump press (Slingshot Wall-Run Kick!):** `exitVel = wallTangent * max(speed * 1.12, 38) + wallNormal * 26 + Vector3.yAxis * 28` — huge crisp directional slingshot that lets you chain billboard-to-billboard across deep sky chasms!
  - **Slide/Crouch press or wall ends or timer expires:** clean release preserving forward tangent momentum (`wallTangent * speed + wallNormal * 6 + Vector3.yAxis * 4`).
- **Pure math + self-test:** `Shared/WallRunMath.luau` exports `computeRunVelocity`, `computeExitVelocity`, `canAttach`, `selfTest(Config)` printing `[SelfTest] WallRunMath passed`.

### 1.2 Elastic Sky-Slingshot Ring (`FeatureLib/SlingRing.luau`)
- Tag: `SlingRing`. Model has `Body*` yoke posts, `Ring` grab handle, `CordL`/`CordR` beams/ropes, `Zone` catch sphere/box, attributes `AimDir` (`Vector3`), `Power` (default `92`), `Lift` (default `38`), `ChargeTime` (`0.75`).
- Airborne or running into the teal grab ring (`dist <= 4.5`) latches player in `Physics` (`Ride = "sling"`), smoothly pulls the ring & player back `6.5` studs along `-aimDir` as the coral cords stretch taut and pitch rises!
- **Active Timing Skill:** Releasing Jump (or pressing Jump) during the **Sweet Spot (`55%–90%` charge)** fires at **`1.22×` power** with a `"SWEET SLING!"` callout + golden-teal burst! Auto-releases at `100%` at `1.0×` power so nobody gets stuck. Camera/A-D allows ±18° horizontal aim steering before release!

### 1.3 Ninja Salmon-Ladder Peg Rack (`FeatureLib/CatchPeg.luau`)
- Tag: `CatchPeg`. Model has twin notched timber uprights and `Rung1..RungN` teal horizontal bars spaced `6.5` studs vertically.
- Airborne touching a rung (within `3.0` studs, not rising rapidly) briefly catches you (`Ride = "peg"`, `0.12s` crisp hang).
- Pressing Jump within the rhythm window (`0.05–0.42s`) launches you explosively upward (`vy = 35`) to snap cleanly to the next rung, raising chime pitch each rung (`"PEG CHAIN x3!"`). At the top rung (or holding W/A/D away from the rack), Jump flings you forward-upward (`forward * 30 + up * 26`) onto the upper deck!

### 1.4 Swinging Moving-Crane Grapple (`FeatureLib/MovingGrapple.luau`)
- Tag: `MovingGrapple`. Model has `Pivot` crane mast, `Boom` articulated arm, `Rope`, `Ring` (which ALSO carries tag `GrapplePoint` so Movement's native swing-ring physics works seamlessly!).
- Deterministically oscillates/orbits on `workspace:GetServerTimeNow()` (`AmpDeg`, `Period`, `Mode = "sweep" | "pendulum"`).
- Keeps the `GrapplePoint` part synchronized with the swinging crane tip every PreSimulation frame and grants a bonus tangential sling kick on release!

### 1.5 Hydro-Skim & Buoyant Skywater (`FeatureLib/HydroWater.luau` + upgraded `Shallows.luau`)
- Tag: `HydroWater` (and upgrades `TrainingPool`).
- **Stone-Skipping:** Entering while falling/sliding with flat speed ≥ `24` studs/s bounces you cleanly off the surface (`vy = 22`, keeping `96%` horizontal speed, up to 3 consecutive skips per air chain with `"WATER SKIP x2!"` + aqua foam bursts!).
- **Buoyant Surface:** Entering slowly smoothly supports you bobbing at surface height (never dropping through into empty void!) with splash rings, wake particles, and a clean springy jump-out (`vy = 28`)!

### 1.6 Physics Upgrades on Existing Features
- **All Trampolines (`WorldFX.client.luau` `BouncePad`):** Scale upward launch with incoming fall speed! `bonus = math.clamp((fallSpeed - 28) * 0.42, 0, baseSpeed * 0.48)`, so dropping from a tall tower or Meteor-Slamming into a trampoline gives a HUGE super-bounce!
- **Geyser (`FeatureLib/Geyser.luau`):** Smooth bobbing crest ride + upgraded animated translucent water column + billowing crest foam emitter + clearer anticipation bubble tell!
- **Ring Run (`FeatureLib/RingRun.luau`):** Crisp glowing active-ring pulse, directional guide beam to the next gate, clear countdown chime & callout!

---

## Pillar 2: Mario-Style Active Power-Ups ("Peel Pops v2") & Playful Parkour Enemies

### 2.1 Active Peel Pop Power-Ups (`PeelPops.client.luau` + `Config.PeelPops`)
All 10 existing Peel Pops remain intact, plus 4 high-agency flagship active powers:
1. **`GaleStride` (14s, `#48E5C2`):** Unlocks **VHOLUME Wall-Run on ANY vertical wall** + +18% wall-run speed + mint-cyan wind ribbon trail on hands/character!
2. **`FlareCitrus` (14s, `#FF6E40`):** Press **F / Left-Click (when UI closed) / ButtonR2 / touch Fire button** to throw bouncing luminous coral-orange fire-citrus orbs (4 charges, 0.35s cooldown, gravity-bouncing projectile simulated client-side):
   - Rings `FlareSwitch` sun-bells from midair (opening gates/bridges/boosts for 8s!).
   - Pops/stuns `BrambleHopper` and `PuffDrone` enemies into temporary super-bounce pads / updrafts!
   - Shatters `BreakWall` cracked crates from range!
3. **`BloomPod` v2 (14s, `#6FD9AD`):** Uses the **real Blender `L2_BloomPod` lotus blossom mesh** from `ReplicatedStorage.Assets` (fallback to styled petals if absent). Midair `AirAction` tosses a spinning unfurling spring blossom ahead of you (or directly beneath you if holding Slide); landing within `4.0` studs launches you upward (`vy = 42`) with a petal explosion!
4. **`AnchorLash` (14s, `#5BE7FF`):**
   - **Meteor Slam:** Press Slide (`C`/`Ctrl`/`ButtonB`) while airborne → steep fast dive (`vy = -78`) with cyan streak; landing on ANY `BouncePad`, `SoftBounce`, or `BrambleHopper` fires a **1.45× MEGA SUPER-BOUNCE** + camera punch + shockwave ring!
   - **Silk Whip-Pull:** Press `AirAction` midair → launches a glowing cyan tether beam forward to pull you explosively toward the nearest forward ledge/ring/enemy within 38 studs (`vel = dir * 48 + up * 18`)!

### 2.2 Intentionally Placed Playful Enemies (`FeatureLib/Enemies.luau`)
Placed intentionally in designated gauntlet/set zones (never random spam):
1. **`BrambleHopper` (`L2_BrambleHopper`):** Patrols along `Span` studs on `ServerTimeNow()`.
   - **Stomp from above:** Mario super-bounce (`vy = 46`, keeps horizontal speed + refreshes air action + `"STOMP BOUNCE!"` + squash tween!).
   - **Side collision:** Fair knockback bonk (`28` studs/s away + `10` up) with brief invuln (0.8s).
   - **Hit by `FlareCitrus`:** Flips onto its shell in sparkles, becoming an extra-wide safe spring pad for 5s!
2. **`PuffDrone` (`L2_PuffDrone`):** Hovers in a rhythmic aerial figure-8/vertical bob over sky chasms.
   - **Stomp top cushion:** Aerial chain-bounce (`vy = 42` + forward boost `12`, refreshes air action!) so skilled players chain 3–4 Puff-Drones across giant gaps!
   - **Hit by `FlareCitrus`:** Bursts into a 4-second upward **Wind Updraft**!
3. **`SlamTotem` (`L2_SlamTotem`):** Carved honey-stone totem with glowing coral eyes suspended above a path.
   - Shakes with dust & bright coral eye flash (`0.65s` tell) → slams down fast with camera thump & dust ring → pauses `1.1s` → rises smoothly back up carrying any player standing on its flat teal crown (`F.move(..., true)`) up to a high secret ledge!
4. **`FlareSwitch` (`L2_FlareSwitch`):** Hanging bronze sun-bell target linked by `GateId` to any `Gate` / drawbridge / `LaunchHoop` — hit with `FlareCitrus` (or close aerial touch) to chime & trigger!

---

## Pillar 3: AAA Graphics Leap, Blender Models & Eyesore Fixes

1. **Insert ALL Missing Uploaded `L2_*` Blender Models into `ReplicatedStorage.Assets`:**
   - Upload & normalize the 8 new Blender models (`L2_WallRunBoard`, `L2_SlingRing`, `L2_CatchPeg`, `L2_BloomPod`, `L2_BrambleHopper`, `L2_PuffDrone`, `L2_SlamTotem`, `L2_FlareSwitch`).
   - Insert ALL missing already-uploaded `L2_*` models from `assets/export/asset_ids.json` (especially `L2_HR_*` Heartroot tree parts, `L2_House_A/C`, `L2_Workshop_A/B`, `L2_ShopHouse`, `L2_MarketStall`, `L2_YardTower`, `L2_SpawnPad`, `L2_StairArc`, `L2_BridgePost/Span`, `L2_Sprout`, `L2_Tree_A/B`, `L2_Palm_A/B`, `L2_IslandKeel`, `L2_FallSheet`, `L2_Trampoline`, `L2_GrappleRing`, `L2_LaunchHoop`, `L2_PortalSwirl`, `L2_PortalSwirl_Grand`, `L2_CraneArm`, `L2_Bunting`, `L2_Windsock`, `L2_SmallGate`, `L2_GateDoors*`, `L2_Hedge*`, `L2_ChannelKerb*`, `L2_Chute*`).
2. **Dress `Lobby2` (Peelhaven Spawn) Completely (`src/tools/maps/Lobby2Dress.luau`):**
   - Assemble the full Heartroot tree (`L2_HR_RootHall_A/B`, `L2_HR_Trunk`, `L2_HR_Stair`, `L2_HR_Cascade`, `L2_HR_Deck`, `L2_HR_Hut`, `L2_HR_Peel`, plus hanging `L2_HR_BananaBunch` & `L2_HR_PodCluster` from `heartroot-dress.json`).
   - Dress every plaza slab, house, workshop, market stall, spawn pad, skywater cascade (glowing aqua Neon + scrolling `Skywater_Flow`), Grand Gate + `L2_PortalSwirl_Grand`, lanterns (`Sway` + `GlowBreathe`), cloud sea, and far islets — preserving `Lobby2`'s exact collision checksum!
   - Place clean, readable portals on the Spawn Terrace / Plaza to `ApexGauntlet`, `FeatureGym`, `KiteRun`, `LanternRooftops`, and `SetsHub`!
3. **Dress `FeatureGym` + `Tideworks` + `KineticWing` (`src/tools/maps/FeatureGymDress.luau`):**
   - Full Lanternroot architecture, stone kerbs, stucco towers with windows/quoins/coping, timber posts, swaying lanterns, flowing skywater pools, banners — zero bare plastic greybox!
4. **Fix Live Play Screenshot Eyesores:**
   - **`Juice.luau` 1P Hands:** Replace blinding neon-magenta glowing bowling-pin hands with warm stylized Zippit gloves + subtle glowing wrist-cuffs (teal/peach/coral per heat tier, NEVER blinding full-mesh neon pink blobs!). Add `Juice.setCameraTilt(deg)` for VHOLUME wall-run bank!
   - **`HUD.client.luau`:** Tuck speedrun timer, banana counter, and split popup into a sleek compact top-center Candy-Glass bar (`Y = 0.04–0.13`), shrink & style `comboLabel` into a crisp right-edge pill so the center 65% of the screen stays 100% open!
   - **`Kit.luau` Signs:** Restyle `Kit.sign` into warm honey-timber / cream-parchment Lanternroot boards with `FredokaOne` text and clean framing!
   - **`WorldFX.client.luau`:** Polish `LANTERN`, `JUNGLE`, `DESERT`, `STORM`, `AURORA`, and `WEAVE` lighting presets for richer raking shadows, crisp atmosphere separation, and vibrant (non-blown-out) bloom!

---

## Pillar 4: Hard Flagship Master Course + Complete 6-Biome Explorable Sets

1. **`Maps.ApexGauntlet` ("Apex Sky-Gauntlet"):**
   - Origin `(6000, 200, 5400)` (dramatic northern skyline visible from Peelhaven & Training Yard, `LightingPreset = "LANTERN"`).
   - 5 escalating hard sections chaining Wall-Run Billboards, Gale Stride, Moving Crane Grapple Swings, Elastic Sky-Slingshot Rings, Ninja Salmon-Ladder Pegs, Peel Rails, Bramble Hoppers, Puff-Drones, Slam-Totems, Flare Citrus + Flare Bell Switches, Bloom Pod v2, Anchor Lash Meteor-Slam Super-Trampolines, Hydro-Skim Aqueduct, Geyser Crest Ride, Pinwheel, Glide Kite, and final Crescent Crown Ring Run!
   - Fully dressed in `L2_*` Lanternroot art, 15 required bananas + 5 hidden skill goldens, registered in `Config.CourseMaps`, `Config.Menu.Order`, `Config.Medals`, and linked from Lobby2!
2. **`Maps.FeatureGym` + `KineticWing.luau`:**
   - Adds 10 dedicated interactive showcase stations for all new kinetic mechanics, active Peel Pops, and enemies right next to `FeatureGym` / `Tideworks`, all fully dressed!
3. **Complete All 6 Biome Sets (Sets 4, 5, 6 Built & Dressed!):**
   - **Set 4 `Stormkeep` (Clockwork Castle, `STORM`):** Validate & build existing `sets/S4.luau` + `Stormkeep.luau`, upgrade signature rooms with Slam-Totems & Moving Grapple Chandeliers, dress with `BiomeDress.luau`, wire `SetsHub`!
   - **Set 5 `Frostpeel` ("Aurora Rift" — Northern Lights Glacier & Hot-Spring Rift, `AURORA`):** Redesigned per owner feedback away from a cliché ice kingdom into a unique **Aurora Rift** (`AAA_06_castle_and_aurora_rift.png` right panel): starry mint-and-rose Northern Lights over colossal glacier arches, a wedged wooden sky-ship landmark, steaming turquoise geothermal hot-springs & geysers, sweeping bronze-and-teal ice-luge grind rails, warm glowing lantern-pod grip islands, and the suspended crystal Heartroot bloom! Built on the validated 4-layer map (`sets/S5.luau` + `Frostpeel.luau`), dressed in `BiomeDress.luau` with `AURORA` lighting!
   - **Set 4 `Stormkeep` ("Stormkeep Spire" — Exterior Approach-to-Summit Castle, `STORM`):** Per owner feedback (`AAA_06_castle_and_aurora_rift.png` left panel): open-air exterior approach across crags & chained drawbridge weaving in and out of outer battlements, curved wall-run boards, swinging chandelier grapple rings, and slam-totems up to the open-air bell-spire summit!
   - **Set 6 `Flickerweave` (The Cosmic Loom, `WEAVE`):** 4-layer explorable endgame map (`sets/S6.luau` + `Flickerweave.luau`), 20 unique rooms + Pattern-Tree Master Finale, beat blocks, color-switch patches, wall-run threads, slingshots, enemies, active power-ups, dressed with `BiomeDress.luau`!
   - **Generalized `SetMapGates.client.luau`:** Handles per-layer banana-count stair gates & signage cleanly for Stormkeep, Frostpeel, AND Flickerweave!
   - **Dress Sets 1–3** with `BiomeDress.luau` so every biome (including **Dunewake Bazaar** Middle Eastern wind-towers & indigo shade sails and **Vinewild Canopy** lush sunlit forest) looks rich and cohesive!

---

## Pillar 5: Animated Title Screen & Interactive Sky-Archipelago World Map UI (`StartMenu.client.luau`)

Per owner direction (anchored to `docs/art-revamp2/refs/aaa/AAA_05_world_map_ui.png`):
1. **Cinematic Animated Start Screen on Join:**
   - Smooth orbiting camera framing dressed Peelhaven's Heartroot tree & glowing skywater cascades with soft `DepthOfFieldEffect` background blur.
   - Stylized Lanternroot **PEEL OUT** title emblem with spring-eased entrance tweens and 3 tactile glossy Candy-Glass buttons:
     - **`WORLD MAP`** (slides smoothly into the animated Interactive World Selection Map!)
     - **`FREE ROAM PEELHAVEN`** (smoothly zooms camera behind the character into Lobby2 and fades out DOF!)
     - **`KINETIC TRAINING YARD`** (animated transition straight into the dressed FeatureGym + KineticWing showcase!)
2. **Animated Sky-Archipelago World Map Level Select (re-openable anytime from top bar `MAP` / `M`):**
   - Fullscreen dreamy twilight-indigo animated backdrop with twinkling stars, drifting cloud wisps, and glowing animated light-thread paths connecting 6 interactive World Island nodes:
     1. **World 1 — Peelhaven Sky Village** (Courses: `ApexGauntlet`, `KiteRun`, `LanternRooftops`, `FeatureGym`, Set 1 Reps)
     2. **World 2 — Vinewild Canopy** (Lush Green Forest flagship `VinewildCanopy` + Set 2)
     3. **World 3 — Dunewake Bazaar** (Middle Eastern wind-towers & desert dunes + Set 3)
     4. **World 4 — Stormkeep Spire** (Exterior-to-Summit Clockwork Castle `Stormkeep`)
     5. **World 5 — Aurora Rift** (Northern Lights Glacier & Hot-Spring Rift `Frostpeel`)
     6. **World 6 — The Flickerweave** (Cosmic Loom Endgame `Flickerweave`)
   - Selecting any World node plays a crisp chime, springs a pulsing cyan-teal halo + coral marker pin onto the selected island, and slides/refreshes the frosted cream **Candy-Glass Preview Card** on the right showing: world banner artwork (or stylized gradient preview + uploaded Open Cloud thumbnails from `AAA_04`/`AAA_05`), star difficulty rating, banana/medal progress, mechanic tags, course sub-tabs (for multi-course worlds like Peelhaven), and a glossy teal **`LAUNCH RUN ▶`** button!
   - Launching any world/course plays a smooth **animated cloud/iris transition wipe** (`TweenService`) while teleporting via `MenuService` / `SetService` / `GoToCourse`, then cleanly reveals the world!
