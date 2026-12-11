# Judge 2 Verdict: Gameplay, Movement and Level Architecture

*Judge: Opus (Lead Gameplay / Movement / Level Architecture). Read-only review. No Luau or Studio changes were made.*
*Files read: `Config.luau`, `Movement.client.luau`, `HUD.client.luau` (speedo + pad arming), `RoundService.luau`, `SpeedrunService.luau`, `PowerupService.luau`, `Main.server.luau`, `tools/maps/Hub.luau`, `FlowLab.luau`, `Course0.luau`, `Kit.luau`, `tools/BuildMaps.luau`, `docs/burg-maps.md`, `docs/movement-v5-spec.md`, `docs/oracle-audit-roadmap.md`.*

---

## 0. Verdict in one screen

| Ask | Verdict | Size of fix |
|---|---|---|
| Jump+Slide hits ~65 | **The cause is a hop chain, not one press.** One simultaneous press gives **49**. Holding both keys chains slide → long jump → land → slide, and each hop climbs until it reaches `Slide.MaxEntrySpeed = 66`. At that point takeoff is **71**, landing is **60.5**, and the HUD average is **~65**. | 2 Config values + 2 short code edits. The flat chain then settles at **54.5** peak (46.5 at landing). Downhill speed is **kept, never cut**. |
| Hub "still pretty bad" | Every complaint holds. The plaza is one flat 120-stud disc, 7 floating cylinder islands hang off it, and they are joined by 50–60-stud planks and 6 TrussPart ladders. The 6 spawns sit in a 22-stud ring, and the hunt pad and portals are in the middle of the arena. | Rebuild on `Kit.luau` as **"Suncrest Plaza"**: one connected landmass, a ring of L1 rooftops round a courtyard, a clocktower at L2/L3, a side Launch Deck, 14 spawns. Spec in §2. |
| Tag on real Tag maps | The server is hardcoded to `"Hub"` in **5 places** (list below). There is also an **escape bug**: a player being chased can run into a course portal and leave the round with no penalty. | About 40 lines across `RoundService`, `PowerupService`, `Main`, one guard in `SpeedrunService`, and 3 lines in `WorldFX`. Spec in §3.1. |
| New Course_1 | **Retire `BuildMaps.luau`.** It is a hazard: line 333 `oldMaps:Destroy()` wipes Hub, Course_0 **and** Course_3 every time it runs. Replace it with `tools/maps/WindmillTerraces.luau` on Kit. | Full greybox spec in §3.2: 12 bananas, 14 spawns, every launch worked out. |

All three map designs share **one layer system: L0 = 0, L1 = 18, L2 = 36, L3 = 52–54**. These are Flow Lab's heights, and Flow Lab has already proven the pad numbers for them. **One lime trampoline (Power 95) always climbs exactly one layer, with 6.4 studs to spare.** Players learn that once and can use it on every map. This is the "gameplay and graphics together" rule in practice: the same mechanic always looks the same and always does the same thing.

---

## 1. Simultaneous Jump+Slide: diagnosis and tuning

### 1.1 Constants involved (`Config.luau`)

| Name | Line | Value |
|---|---|---|
| `Sprint.MaxSpeed` | 8 | 30 |
| `Slide.Boost` | 38 | 14 |
| `Slide.BurstSpeed` | 39 | 45 |
| `Slide.MaxEntrySpeed` | 40 | **66** ← the ceiling the chain climbs to |
| `LongJump.HorizMult` / `HorizAdd` / `Up` | 82–84 | 1.03 / 3 / 52 |
| `Air.CruiseFloor` / `OverspeedDecay` | 22–23 | 30.6 / 0.30 |
| `Momentum.MaxSpeed` | 14 | 95 |

### 1.2 Line-by-line trace

**A. Both keys in the same frame, running at 30.** Both input events fire before `PreSimulation`, so the key order does not matter:

1. `slideAction.Pressed` (`Movement:1376`): `s.grounded` is true, so `trySlide` runs (`:340`).
   `slideSpeed = min(max(30 + 14, 45·1), 66·1)` = **45** (`:354–355`).
2. `JumpRequest` (`:1294`) calls `onJumpPressed` (`:834`). The state is Running, so the function returns at `:849–850` and the Humanoid jumps by itself.
3. `step` → `groundStep` → `updateSlide` (`:1008–1009`) drives `WalkSpeed = 45`.
4. During simulation the Humanoid enters Jumping and fires `StateChanged` (`:1238`). `s.sliding` is true, so it stores `s.longJump = {dir, speed = 45}` (`:1243`).
5. On the next `step`, `st == Jumping` takes the air branch. The slide ends with reason "jumped" (`:1084–1096`) and the long jump is applied (`:1099–1104`):
   `h = min(max(45, 30)·1.03 + 3, 95)` = **49.35** horizontal, `vy = 52`.

**A single simultaneous press peaks at 49, not 65.**

**B. Holding both keys: the chain that reads "65".** With Jump held, the Humanoid jumps again on every landing (and `Jump.BufferTime` covers re-presses). With Slide held, `groundStep` calls `trySlide` on the landing frame (`:1001–1003`). Each hop:

- **Air time:** `vy 52`, no heavy fall (the long jump sets `heavyFall = false` at `:1103`) → `2·52/196.2` = **0.53 s**.
- **Air drag:** the long-jump speed is above `CruiseFloor`, so it bleeds by `e^(−0.30·0.53)` = **×0.853** (`:948–950`).
- **Landing slide:** `min(max(v_land + 14, 45), 66)`.
- **Next long jump:** `slide·1.03 + 3`.

| Hop | Slide entry | Long-jump takeoff | Landing |
|---|---|---|---|
| 1 | 45 | 49.4 | 42.1 |
| 2 | 56.1 | 60.8 | 51.9 |
| 3 | 65.9 | 70.9 | 60.5 |
| 4 onward | **66 (capped)** | **71.0** | **60.5** |

The HUD speedometer shows flat speed (`HUD:964–966`). It swings between 60 and 71, which reads as **"consistently ~65"**. That matches the owner's report.

**Root cause:** two boosts stack on every hop. `Slide.Boost` (+14) and the long-jump bonus (×1.03 + 3) are both applied each time. The only limit is `MaxEntrySpeed 66`, which is far above the 55 the owner wants.

**Second bug on the same line:** `MaxEntrySpeed` also **cuts speed down**. Landing at 80 onto an ice chute and sliding drops you to 66 (`:354–355`). That is the opposite of "downhill carries".

### 1.3 The fix

Use the same "boost up to a cap, never slow you down" rule that wall kicks already use (`WJ.BoostCap`, `:629`).

**Config (`Config.luau`):**
```lua
-- Slide (line 40), new meaning:
MaxEntrySpeed = 50, -- Boost/Burst never lift a slide start above this; faster entries (slopes, landings) are kept, never cut
-- LongJump (add after line 83):
BoostCap = 55, -- the long-jump bonus never lifts you above this; faster slides keep their speed (no bonus, no cut)
```

**`trySlide` (`Movement:354–355`):**
```lua
local cap = Slide.MaxEntrySpeed * speedMult()
local entry = v.Magnitude
s.slideSpeed = if entry >= cap
	then math.min(entry, Momentum.MaxSpeed) -- already fast (downhill/landing): keep it, never cut
	else math.min(math.max(entry + Slide.Boost, Slide.BurstSpeed * speedMult()), cap)
```

**Long-jump apply (`Movement:1101`):**
```lua
local cap = LJ.BoostCap * speedMult()
local base = math.max(lj.speed, LJ.MinBase)
local h = math.min(if base >= cap then base else math.min(base * LJ.HorizMult + LJ.HorizAdd, cap), Momentum.MaxSpeed)
```

Both functions are continuous at their caps (entry 49 → 50, entry 50 → 50, entry 51 → 51), so there is no speed cliff.

**Results:**

| Case | Now | After |
|---|---|---|
| One simultaneous press from a run | 49.4 | **49.4** (unchanged) |
| Held chain, takeoff / landing | 71 / 60.5 | **54.5 / 46.5** |
| Tap C, then Space 0.1 s later (v5 acceptance test 3) | ~45 | ~45 (unchanged, below the cap) |
| Flow Lab ice chute lip, slide speed 65–74 | long jump 70–79 | **long jump 65–74 (kept)** |
| Landing at 80 on a chute, then sliding | cut to 66 | **80 kept** |
| Speed power-up chain | ~92 | ~74 (both caps × 1.35) |

**Tuning rule for the owner:** flat chain peak ≈ `MaxEntrySpeed × 1.03 + 3`, limited by `BoostCap`.
- 50 / 55 → 54.5
- 52 / 57 → 56.6
- 55 / 60 → 59.7

Two numbers, no code. Change them for the "I'll test that" pass.

**Maps that depend on these speeds were checked:**
- **Flow Lab catapult (`FlowLab:131–134`)** uses the slide speed into the mushroom, not a long jump. Unchanged.
- **Course_0 station 2** (slide at ~36, `:58`) is below the cap. Unchanged.
- **Course_0 BigRamp gap 38** needs h ≥ 58 (air time 0.655 s at today's `vy 52`). Slope slides now reach ~86 and keep it. Passes.
- **Course_0 FinalRamp gap 30** needs h ≥ 48. Slope slides reach ~71. Passes.
- **`SpeedrunService:29`:** the `MAX_START_SPEED = 70` comment mentions 66. Update the comment. The value can stay.

### 1.4 Other movement rough edges (ranked)

1. **The tech depends on key order (P1, feel).** If Slide arrives one frame after the Humanoid has already entered Jumping, `slideAction.Pressed` still sees the stale `s.grounded = true` (`:1383`). `trySlide` starts a slide, and `step` ends it on the same frame as `"airborne:Jumping"` (`:1088`). The result is a normal jump plus a phantom slide: an animation blip and a free `Juice.addMove("slide")` combo point.
   **Fix:** record `s.jumpAt = now` in `StateChanged`. In `slideAction.Pressed`, call `trySlide` only when `s.grounded and s.hum:GetState() ~= HState.Jumping`. Otherwise, if `s.jumpCutArmed and now - s.jumpAt <= LJ.Grace and not s.longJump`, store `s.longJump = {dir = flat(v).Unit, speed = <same entry formula>}` so it applies on the next air step. Move the entry formula into a small `slideEntry(speed)` function shared with `trySlide`. "Press both" then gives the same long jump in either order, which is what makes Burg's tech feel reliable.
2. **`trySlide` re-captures `s.baseHipHeight` on every slide (`:356`).** It does nothing today only because `HipDrop = 0`. If anyone sets HipDrop again, the hip height ratchets down with each slide. Delete the line; the value is already captured at spawn (`:1165`).
3. **The landing slide reads the root velocity after the Humanoid's landing step (`:344`).** That reading can come in under `s.carry`, which is the air speed we just had. This is the main source of spread between chain hops. Use `math.max(v.Magnitude, s.carry)` on the landing call path.
4. **Stale physics comments in map headers.** They will mislead the next builder:
   - `Course0.luau:5` says "long jump h = max(slide,30)·1.05+6 with vy 50"
   - `FlowLab.luau:12` says "slide-jump h 44…48"

   Correct to `·1.03+3, vy 52, BoostCap 55`.
5. **Not bugs, kept on purpose:** the overspeed air drag (~15% per long-jump hop), the floaty long-jump arc, and `Slide.MaxTime 0.6` on flat ground.

### 1.5 Acceptance checks (client probe: HUD speedo + `SlideStart`/`SlideEnd` attributes)

1. Flat run, press both together: `SlideStart` = 45, peak speedo ≈ 49.
2. Hold both for 6 hops on flat: speedo peaks settle at 54–55 and never pass 55.
3. Flow Lab ice chute, slide-jump at the lip: horizontal ≥ 65, equal to the lip speed.
4. Land on the Course_0 BigRamp at 60+ and press C: `SlideStart` ≥ 60, not 50.
5. Press Slide one frame *after* Space (with fix 1.4.1): same ~49 long jump, and no `"airborne:Jumping"` in `SlideEnd`.

---

## 2. Hub redesign: "Suncrest Plaza"

### 2.1 Why `Hub.luau` feels empty, blocky and disconnected

| Symptom | Cause in code | Burg rule broken |
|---|---|---|
| Empty | `Plaza` is one flat 120-diameter disc at Y 0 (`:165`). The only height in it is a 10×30×10 box (`:193`). It takes ~4 s to cross with no events. | 1 (2-second), 3 (3 layers) |
| Disconnected | 7 separate cylinder islands float over the void (`:168–174`). Bridges are 44–60 studs long (`:180–184`), which is 1.5–2 s of empty plank. | 5, 7 |
| Blocky | Islands are plain cylinders with a rim; spire and perches are raw boxes; nothing connects to anything else. | 9, 14 |
| Ladder-driven | 6 `TrussPart` ladders are the main way up (`:176, :194, :201, :206, :259`). Climbing is slow and hands-off. | 6 |
| Unsafe geometry | Hub has its own copies of `part/bridge/wjWall`. Its bridges are **1.2 thick** (`:96`), against the v5 rule of ≥ 2.0 (Kit `:132` already follows it). | v5 §2.8 |
| P0-1 physical | The hunt `Start` pad is at (0, 0.3, −30) (`:210`). The portals are 22–50 studs from the centre (`:211`). Both sit in the main chase lane. | roadmap P0-1 |
| Spawn clumping | 6 spawns in a 22-radius ring round one point (`:230–233`). The first tagger starts within 25 studs of everyone. | — |

### 2.2 Layout: one landmass in layers (Hub origin (0, 0, 0), x = east, z = south)

The ground is a main disc of radius 84 plus a south lobe (Launch Deck), built from overlapping `Kit.island` discs. There is no void between areas that people walk through.

| Zone | Bounds (x, z) | Top Y | Role |
|---|---|---|---|
| **Courtyard** (L0) | −36…36, −36…36 | 0 | Social centre. Fountain at (0, 0, 0), rim top 4.5 (mantle height), **lily trampoline P95** in the basin: feet 28.9, a "fountain pop" juke. |
| **Market Hall** (N, L1) | −28…28, −58…−38 | 18 | Two **1-second arches** at x −24…−14 and 14…24 (10 wide × 11 tall × 20 long = 0.67 s, daylight at both ends). |
| **Server Leaderboard Wall** | Hall south face x −14…14, z −38 | 0…16 | 28 × 16 SurfaceGui panel, flush (≤ 0.25 stud proud). Tagged `NoWallJump` and coloured dark plum, so it never reads as a kick wall. |
| **3D Podium** | z −34…−28, centred x 0 | 1st 4.5 / 2nd 3 (x −7) / 3rd 1.5 (x 7), each 6×6 | Doubles as a courtyard obstacle you can mantle (2-second rule). Model `Podium` with `Spot1..3` attachments for avatars. |
| **Clock House** (E, L1) | 38…58, −28…28 | 18 | Roof run. |
| **Clocktower** (L2/L3) | tower 44…56, −12…0 | deck **36**; belfry roof slab Y 50…52 over 42…58, −14…2 | Landmark #1. Bell: a collidable ball r 2.5 at Y 46. A jump hits it. |
| **Egg Pavilion** (W) | −58…−38, −28…28 | open sides, roof slab 16…18 (L1) | 16 of headroom: jump apex + body = 13.5, no head bonk. `EggPedestal_1..3` at (−48, 0, −12 / 0 / 12), 2 high, mantle-able. `ShopCounter` at (−56, 0, 0). |
| **Gate House** (S, L1) | −28…28, 38…58 | 18 | **Launch Gate** arch x −6…6 (12 × 11 × 20). The only covered way to the deck. |
| **Corner lanes** ×4 | e.g. NE: between (28, −38) and (38, −28) | 0 | 14 wide (2.8 ch). The roof corner-to-corner gap is **14**: a flat running jump covers 16.2, so 2 spare (risk/reward, rule 12). |
| **Outer Ring** (L0) | annulus r ~60…84 | 0 | The "around" lane, broken up by the 4 corner landmarks below. |
| **NW Lookout Rock** (L2) | solid cylinder r 12 at (−64, ·, −64) | 36 | Landmark #2. Cream 90° inside corner on its SE side: L0→L2 in 4 alternating kicks (8.57 + ~7 per kick ≥ 36, then mantle). |
| **NE Sunflower Rim** | 3 floating toadstools over the cloud sea, tops 10.5 | — | Flow Lab Signature 5 chain (`FlowLab:256–263`, P105/95/95): a risky shortcut between the Market and Clock House roofs. |
| **SE Waterfall Pool** (L0 basin) | `Kit.island` r 14 at (50, −6, 70), half under the main rim | −6 | Burg pond. Exits: mantle out of the 6-high rim anywhere (jump, then mantle in the air), plus a **lily mushroom P105**. Backed by the **Waterfall Cliff** (z 82…84, Y −6…20, cream, kickable) with the `SkyWaterfall` asset on its face: the backstop is also the visual. |
| **SW Orchard** | outer ring SW | 0 | 3 cream log hops (4.5) and trees. **4 cream mantle steps** (4.5 / 9 / 13.5 / 18) up the Gate House west face: the casual way onto the roofs. No stairs or ladders. |
| **Launch Deck** (S lobe) | `Kit.island` r 30 at (0, 0, 96) | 0 | §2.4. |

**Signature speed line: Sunrise Chute.** A **solid** ice wedge from the clocktower deck (z 0, Y 36) down to the Clock House south edge (z 28, Y 18), 12 wide at x 44…56, pitch ≈ 32.7°.
- Slide speed: from 45, `196.2·sin 32.7·0.75·1.2` = 95.4/s² over 33.3 studs → **~91**, under the 95 cap.
- The lip launches south over the SE lane into the Waterfall Pool.
- The **Waterfall Cliff** catches every overshoot, including a long jump that keeps 91. A slam-kick off it (`ImpactMemory`) sends you back into the ring.

**New Kit helper needed: `Kit.wedge(top, bottom, width, ice?)`.** It builds one solid `WedgePart`. Kit's ramps are 2-thick slabs over air (`Kit:143–150`). Over a roof, that leaves a gap under the ramp that is too low to stand in, which means head bonks and camera clipping. Under the zero-clip rule, every roof chute must be solid all the way down.

### 2.3 The parkour loop: "Suncrest Circuit" (roof → courtyard → roof, ~20 s, a move every 1–2 s)

1. **Courtyard → Market roof:** trampolines **P95** at (±28, 0, −32.6), 5.4 off the hall face. Feet 24.4 > 18 (Flow Lab `:175–178`).
2. **Run the Market roof east → jump the 14 NE corner gap → Clock House roof** (or take the risky Sunflower Rim mushroom chain).
3. **Clock House → clocktower deck (36):** either the inside corner made by the tower's west face and a cream buttress along z −12 (2 kicks: 18 + 8.57 + 2 kicks ≈ 42.5, then mantle; Flow Lab 2b), or trampoline **P95** at (50, 18, 5.4) → feet 42.4.
4. **Optional:** grapple ring at (0, 58, −10), 51 from the deck (range 60). Swing over the courtyard and drop onto the Pavilion or Market roof.
5. **Sunrise Chute** → lip → Waterfall Pool / cliff slam-kick → lily mushroom out → back into the courtyard through the SE lane. **Loop closed.**

Every leg has an "over / under / around" choice:
- **over:** roofs
- **under:** arches, Launch Gate, Pavilion interior
- **around:** Outer Ring

### 2.4 Launch Deck: the physical half of P0-1

- **Location:** the south lobe, reached through the Launch Gate arch or from either side of the Outer Ring (3 ways in, so it is not a dead end).
- It is **not on any loop**. The Circuit never passes through it.
- **4 portals** in a fan at z 108, x −30 / −10 / 10 / 30, all facing north, with `PortalArch` visuals:
  - `Portal_Course_0` Practice Park
  - `Portal_Course_1` **Windmill Terraces**
  - `Portal_Course_2` legacy, label per the existing place
  - `Portal_Course_3` Flow Lab
- **Hunt `Start`** via `Kit.start` at (0, 0, 80), with attribute `Facing = 0`: you face north into the village. It is 22 studs from the gate mouth, more than 30 from every spawn, and more than 70 from the courtyard centre.
- **Hunt `Leaderboard` part** at (−24, 10, 80), facing east. It must be placed by hand; otherwise `SpeedrunService:134–141` auto-places one at start + (0, 10, 16), which lands between the portals.

### 2.5 Spawns: 14 parts in `Hub.Spawns`, each ≥ 24 studs from the others

| Where | Positions |
|---|---|
| Courtyard (keep as `SpawnLocation`, Neutral; Roblox respawns only here) | (−24, 0, −20) · (24, 0, −20) · (−24, 0, 20) · (24, 0, 20) |
| Roofs (plain invisible Parts) | Market (−18, 18, −48), (18, 18, −48) · Clock House (48, 18, 18) · Gate House (−18, 18, 48), (18, 18, 48) · Pavilion (−48, 18, 0) |
| Outer Ring (plain Parts) | (−72, 0, 10) · (0, 0, −72) · (72, 0, −40) · (−50, 0, 60) |

`RoundService.spreadToSpawns` and `SpeedrunService.HubSpawn` already accept any `BasePart` in the folder.

**`PowerupSpawns` (8):** one per zone. Courtyard (0, 3, 20), each roof +3, Lookout Rock top, Waterfall Pool.

### 2.6 Art direction tied to the mechanics (so it doesn't read as a Roblox obby)

**Palette:** keep `SKY`, the Sunny Skylands look: cream, mint, lavender and peach bodies under gold accents. Every walk surface gets a `Kit.deck`-style skin: 0.15 overhang plus an edge line (Flow Lab `skin()`, `:49–53`). That gives soft edges with no snag.

**One mechanic, one look, on every map:**

| Mechanic | Look |
|---|---|
| Bounce | Lime trampoline or red spotted mushroom |
| Kickable wall | Cream with the amber stripe |
| Slide surface | Cyan ice |
| Grab | Gold bar |
| Grapple | Cyan ring |

Roof tops are terracotta-peach with mint garden edges. Rounded corner caps (cylinders r 6–10) go on every L1 block, so the plan reads as a village and not a grid.

**Not allowed:** collidable fences, or any decoration that sticks out more than 0.25 past what you can touch (v5 §2.8). Edges are marked with flush flower borders and the edge line instead.

**Part budget:** follow Flow Lab and add `assert(Kit.count < 700)`. Also assert 14 spawns, 20 bananas, a Start with `Facing`, and a `Leaderboard`.

Bump **`MapVersion.Hub` → 3** and re-time `Medals.Hub` after the first real runs. Keep the 20-banana hunt, about 3 per zone, placed on the skill moments above: arch centres, the bell, the chute lip, the cliff kick, the lily apex, the Lookout Rock top, and the Sunflower chain.

---

## 3. Multi-map Tag rotation and dedicated arenas

### 3.1 Where `"Hub"` is hardcoded on the server, and the changes needed

| # | Where | Today | Change |
|---|---|---|---|
| 1 | `RoundService.luau:162–186` `spreadToSpawns` | `maps:FindFirstChild("Hub")` | Take an `arenaId` argument |
| 2 | `PowerupService.luau:71–73` `Start` | reads `Maps.Hub.PowerupSpawns` | `Start(map: Model, remote, eligible)`. Pickups already parent to `(at.Parent).Parent`, which is the map (`:66`). |
| 3 | `Main.server.luau:95–98, 203–217` void loop | an `InRound` player who falls goes to a **Hub** spawn: out of the arena | `pos = if InRound then RoundService.SpawnPos() or pos else pos` |
| 4 | `RoundService.luau:594–601` CharacterAdded | a participant who respawns (death or reset) stays in the Hub | if `participants[p] and arenaId ~= "Hub"`, run `task.defer(SpeedrunService.Teleport, p, RoundService.SpawnPos())` |
| 5 | `WorldFX.client.luau:108` lighting zone | `InCourse or "Hub"` | `InCourse or InArena or "Hub"`, and also listen to `InArena` changes |
| — | `SpeedrunService.luau:102–113` `HubSpawn` | correct: Return-to-Hub really means the Hub | keep |
| **bug** | `SpeedrunService.luau:326–334` portal `Touched` | **no `InRound` check**: a hunted runner dives into a portal, gets `InCourse` set, and `RoundService:547` drops them from the round. A free escape. | add `or player:GetAttribute("InRound") == true` to the early return at `:329` |

**New code in `RoundService`:**
```lua
local ARENAS = { "Hub", "Course_3", "Course_1" }
local arenaId = "Hub"

local function arenaModel(id: string): Instance?
	local maps = workspace:FindFirstChild("Maps")
	return maps and maps:FindFirstChild(id)
end

-- An arena qualifies if it has Spawns and nobody is speedrunning in it (no tag mob through a live time trial).
local function pickArena(): string
	local pool = {}
	for _, id in ARENAS do
		local m = arenaModel(id)
		local busy = false
		for _, p in Players:GetPlayers() do
			busy = busy or p:GetAttribute("InCourse") == id
		end
		if m and m:FindFirstChild("Spawns") and not busy then
			table.insert(pool, id)
		end
	end
	return if #pool > 0 then pool[math.random(#pool)] else "Hub"
end

function RoundService.SpawnPos(): Vector3? -- random spawn in the live arena
	local f = arenaModel(arenaId)
	f = f and f:FindFirstChild("Spawns")
	local pads = {}
	for _, s in (if f then f:GetChildren() else {}) do
		if s:IsA("BasePart") then
			table.insert(pads, s)
		end
	end
	return if #pads > 0 then pads[math.random(#pads)].Position else nil
end
```

**In `runRound`:**
1. Set `arenaId = pickArena()` before `spreadToSpawns(players, arenaId)`.
2. Set the `InArena = arenaId` attribute on each participant.
3. Add `map = arenaId` to the `broadcast()` payload, so the HUD can say "CLASSIC TAG @ FLOW LAB".
4. Pass `arenaModel(arenaId)` to `PowerupService.Start`.
5. Use `COUNTDOWN = if arenaId == "Hub" then 3 else 5`. This allows for `RequestStreamAroundAsync` when the arena is 600–900 studs away.

**In `cleanup()`** (it runs after every round, including a crashed one, and on the second call it has nothing to do), **before** `table.clear(participants)`:
1. `if arenaId ~= "Hub" then spreadToSpawns(list(participants), "Hub") end`
2. Clear `InArena` on everyone.
3. Set `arenaId = "Hub"`.

Without this, players are left in Course_3 with no `InCourse`, so no Hub button (`HUD:819`). Falling off the map would be their only way back.

Also clear `InArena` in `removeParticipant`.

**Already correct, no change:**
- the swept tag check after a teleport (`MAX_SWEEP_STEP`, `:258`)
- the client momentum reset on a jump of more than 60 studs (`Movement:1040`)
- `eligible()` (`InCourse == nil`)
- the HUD not arming pads while `InRound` (`HUD:844–859`)

**Every arena must have** (`assert` in each builder):
- `Spawns`: 12 or more **plain invisible Parts**. Never `SpawnLocation` outside the Hub, or Roblox will respawn players in arenas.
- `PowerupSpawns`: 6 or more.
- the existing `Start` + `Bananas` for its time trial.

**Course_3 (Flow Lab)** has neither folder today. Add them:
- **Spawns** (local coordinates through `L()`): (−66, 36, −66), (−66, 18, −30), (−66, 22.5, 20), (−66, 36, 60), (60, 36, −60), (64, 36, −24), (64, 18, 50), (−30, 0, −30), (30, 0, −30), (−30, 0, 30), (30, 0, 30), (−18, 18, 6) (central roof, clear of the spire at ±6), (−40, 0, 60), (62, 0, 8).
- **PowerupSpawns:** (0, 3, −30), (0, 21, 0), (−66, 25.5, 0), (64, 39, −40), (64, 21, 60), (−40, 3, 60).

Flow Lab's own header already describes it as "one continuous 3D loop for Time Trial + Tag", so it needs no geometry changes.

### 3.2 Course_1 "Windmill Terraces": a Tag and Time Trial arena

**Retire the legacy Course_1 obby strip.** It is the long run in `BuildMaps.luau:610–725`: Sunny Slide, a 600-stud straight line with single paths, ladders and safety floors.

**Delete `BuildMaps.luau` from `src/tools`:**
- It destroys all of `Workspace.Maps` (`:330–334`) and rebuilds an old Hub. Running it again wipes the current Hub, Course_0 and Course_3.
- The Course_2 that already exists in the place file is kept as long as nobody runs the script.

The new builder is **`src/tools/maps/WindmillTerraces.luau`**:
- `Kit.newMap("Course_1")`, which replaces only Course_1
- `DisplayName = "Windmill Terraces"`, `LightingPreset = "SKY"` (WorldFX already maps Course_1 to SKY, `:18`)
- origin `O = (600, 0, 0)`, local coordinates through `L(x, y, z) = (600 + x, y, z)`

**Concept:** a farm hill of stacked, rounded terraces that climb from the SW (Mill Pond, low) to the NE (Windmill, high). From almost anywhere on the map you can see up to the windmill, and the sails are visible from all 14 spawns. **Footprint:** meadow disc r 76, about 5–6 s to cross (rule 7).

#### Zones and layers

| Zone | Build | Top Y |
|---|---|---|
| **Meadow** (L0) | `Kit.island("Meadow", 0, 0, 0, 76)` | 0 |
| **Terrace** (L1) | solid block x −24…48, z −48…20, corners rounded with cylinder caps r 10, lavender-rock body + grass skin | 18 |
| **Hilltop** (L2) | solid block x 12…48, z −48…−12. Shares the Terrace's N and E edges, so those sides are a **36-high cliff** straight down to the Meadow (organic asymmetry). | 36 |
| **Windmill** (L3) | tower cylinder r 6 at (34, ·, −34), Y 36→54; **gallery** disc r 10 with top 54; slim collidable mast r 1.5; cap **bottom at Y 70** (16 clearance: jump apex + body = 68 < 70, no camera through the cap). Sails are props at Y 56–90, visual only. | 54 |
| **Red Barn** (NW, landmark) | block x −58…−34, z −40…−16, eaves 18. **Real collidable gable**: ridge runs N-S at x −46, Y 23.6 (25° pitch; slopes count as floor at normal.Y = 0.906). **Hayloft arch** through it along x: z −34…−22, Y 0…11, 24 long = **0.8 s**, daylight at both ends. | 18 / 23.6 |
| **Barn Alley chimney** | x −34…−24, z −40…−16: **10 wide** between the Barn east face and the Terrace west face, both cream kick panels | L0→L1 |
| **Mill Buttress** | cream wall x 30…31, z −60…−48, Y 0…42, at right angles to the Hilltop north face. Makes two 90° inside corners at (30, −48). | L0→L2 |
| **Wheelhouse Lookout** (SE) | block x 16…44, z 34…58, top 18. **Wheel Wall** backstop along its south edge, z 58…60, Y 18…30, cream (kickable), with the water-wheel prop flush on its outer face. | 18 |
| **Mill Pond** (SW, low) | `Kit.island` r 16 at (−58, −6, 50). It sits 76.3 from centre, so its inner half is buried under the meadow rim: a half-disc basin with a 6-high stone bank. | −6 |
| **Orchard** (S/SW meadow) | 3 cream 4.5 log hops + trees, so no meadow stretch runs over ~40 studs without an event | 0 |

#### Vertical tools (rule 6: four kinds) with the math

Shared values: g = 196.2, jump vy = 57.75 (apex 8.5), trampoline top 1.4 above its deck, toadstool top 5.4, rise = P²/392.4.

| Tool | Placement (local) | Math |
|---|---|---|
| **Trampoline P95** Meadow→Terrace | (12, 0, 25.4) south face · (−29.4, 0, 4) west face | rise 23.0 → feet 24.4 > 18 (+6.4) |
| **Trampoline P95** Terrace→Hilltop | (24, 18, −6.6) · (6.6, 18, −30) | feet 42.4 > 36 |
| **Trampoline P95** Hilltop→Gallery | (34, 36, −21.5): 12.5 from the tower axis, 2.5 outside the gallery edge, so a 1.5-stud gap for the body | feet 60.4 > 54; hold toward the tower to land |
| **Trampoline P95** Meadow→Lookout | (10.6, 0, 46) | feet 24.4 > 18 |
| **Barn Alley chimney** | 10 wide | ≥ Flow Lab's 11-wide numbers (+6.2 per kick): 8.57 + 2 kicks ≈ 21 > 18, then mantle |
| **Buttress corner** | alternate the Hilltop N face and the buttress | 8.57 + 4 kicks (~7 each) ≈ 36.6, then mantle (Flow Lab 2a/2b pattern) |
| **Millrace Chute** (signature) | **solid ice wedge** (`Kit.wedge`) from Hilltop south face (z −12, Y 36) to the Terrace south edge (z 20, Y 18), x 14…26, pitch 29.4°, 5° lip | from 45: accel 196.2·sin 29.4·0.75·1.2 = 86.7/s² over 36.7 → **~91**. Lip → 14 gap to the Lookout: lands in ~0.15 s, the Wheel Wall catches it, slam-kick back NW. |
| **Lily mushroom P105** (pond exit) | pond centre (−58, −6, 50) | top −0.6 → feet 27.5: bounce out onto the meadow |
| **Grapple ring** | (−12, 50, −28) | 36.7 from the gallery edge, ~43 from the barn ridge (range 60) |

**Casual player route:** trampolines and walking up the Millrace wedge (29° is walkable). **No ladders.**

#### Loops for Tag (rule 5: no dead ends, every basin has 2+ exits)

1. **Ground loop:** Meadow ring → Barn arch → Orchard hops → under the Lookout's west flank → NE cliff foot → back to the Barn.
2. **Vertical loop:** trampoline up to the Terrace → trampoline up to the Hilltop → **Millrace** → Lookout → Wheel slam-kick or drop to the Meadow → trampoline up again.
3. **Barn knot (over/under/around):**
   - under: through the arch
   - up: kick the alley to the Terrace
   - over: jump the 10 alley west onto the barn roof, gable-slide off the west eave
   - around: the meadow lane

   Gable slide: 25° over 13.2 studs from 45 → ~60.5. Meadow runout west of the barn is ~14, so slide *without* jumping, or long-jump north or south along the rim.
4. **Pond:** two exits (the bank mantle anywhere on it, the lily).

#### 12 bananas (Time Trial, any order: each one marks a skill moment)

| # | Local position | Moment |
|---|---|---|
| B1 | (−46, 2.5, −28) | Hayloft arch, dead centre |
| B2 | (−29, 14, −28) | Barn Alley, after kick 1 |
| B3 | (−46, 27, −28) | Above the barn ridge (roof run) |
| B4 | (−58, 20, 50) | Pond lily's rising column |
| B5 | (12, 14, 25.4) | Rising column above the south trampoline |
| B6 | (20, 29.5, 4) | Millrace, mid-slide (wedge surface 27 at z 4) |
| B7 | (20, 21, 27) | Mid-air over the Millrace lip gap |
| B8 | (30, 24, 55) | On the Wheel Wall: slam-kick reward |
| B9 | (27, 38.5, −46) | Crest of the Buttress corner climb |
| B10 | (34, 57, −27) | Windmill gallery, beside the mast |
| B11 | (−12, 38, −28) | Under the grapple ring (**tune the rope arc in greybox**) |
| B12 | (−66, 3, −10) | Meadow rim edge west of the barn (void-edge risk, rule 12) |

**Start:** `Kit.start` at L(−30, 0, 30), with attribute `Facing` pointing NE toward B5 and the windmill.

**Config:**
- `Medals.Course_1 = { Rainbow = 28000, Gold = 35000, Silver = 46000, Bronze = 70000 }` (estimate; retune from dev runs)
- `MinRunMs.Course_1 = 16000`
- **`MapVersion.Course_1 = 3`**, so the legacy Sunny Slide PBs drop off
- Change the Hub portal label to "Windmill Terraces"

#### 14 Tag spawns (plain Parts) and 6 power-up spots

| Layer | Spawns (local) |
|---|---|
| Meadow L0 (8) | (−50, 0, 10), (−30, 0, 52), (0, 0, 60), (56, 0, 30), (62, 0, −20), (20, 0, −62), (−20, 0, −60), (−66, 0, −30) |
| Terrace L1 (3) | (−10, 18, 8), (0, 18, −36), (40, 18, 8) |
| Lookout L1 (1) | (30, 18, 46) |
| Hilltop L2 (2) | (20, 36, −20), (44, 36, −16) |

**PowerupSpawns:** (−40, 3, −4), (0, 21, −20), (30, 39, −30), (30, 21, 46), (−20, 3, 62), (60, 3, −40).

#### Burg 15-rule check

| Rule | Status |
|---|---|
| 1 Two-second rule | ✓ hops, arches and trampolines every ~40 studs |
| 2 Three or more layers | ✓ 4 layers + basin |
| 3 85% open sky | ✓ only covered parts: hayloft (0.8 s) and under the gallery |
| 4 Short tunnels | ✓ |
| 5 Loops | ✓ |
| 6 Height tools | ✓ trampolines, chimney/corner kicks, wedge ramp, grapple |
| 7 Footprint | ✓ 5–6 s to cross |
| 8 Widths | ✓ lanes ≥ 10; NE Terrace catwalk ~10 |
| 9 Landmarks | ✓ Windmill, Barn, Wheelhouse, Pond |
| 10 Colour-coding | ✓ via §2.6 |
| 11 Over/under/around | ✓ Barn knot |
| 12 Risk edges | ✓ B12, rim long jumps |
| 13 Palette | ✓ SKY + barn red accent |
| 14 Snag-free | ✓ only if the zero-clip rules below are followed |
| 15 Greybox loop test first | do it before any decor |

#### Zero-clip rules (v5 §2.8, enforced by the builder)

- Every collidable free-standing part is ≥ 2 thick. All chutes are **solid wedges**.
- Decor sticks out ≤ 0.25 past what you can touch. Grass skin overhang is 0.15.
- No collidable fences or rails.
- Mushroom and trampoline frames sit **5.4 clear** of the face they climb.
- Every head-room stack is ≥ 14 (gallery 54 → cap 70; pavilion 0 → 16).
- `assert`: 12 bananas, 14 spawns, 6 power-up spots, `Start` has `Facing`, `Kit.count < 600`.

---

## 4. Build order and risks

1. **Movement patch** (§1.3, plus fix 1.4.1 if wanted). One PR, then an owner test pass on `MaxEntrySpeed` / `BoostCap`.
2. **Server rotation + portal guard + `InArena`** (§3.1), plus `Spawns`/`PowerupSpawns` folders added to Flow Lab. Rotation then works with Hub + Flow Lab before any new map exists.
3. **`Kit.wedge`**, then the **Windmill Terraces** greybox. Run rule 15's 30-second loop test **before decor**. Delete `BuildMaps.luau`.
4. **Suncrest Plaza** rebuild on Kit. P0-1 is fully closed once the Launch Deck lands.

**Risks:**
- **Not verified in Studio (owner should know).** This review ran the movement numbers by hand from Config and the code. The map coordinates are greybox targets, not measured geometry: the builder's `assert`s and a play-test must confirm the gaps, the head-room, the B11 grapple arc and the Sunrise/Millrace overshoot catches.
- **Rotating onto Course_3 or Course_1** means a 5 s countdown plus streaming. Watch for late arrivals on slow devices.
- **Skipped:** server-wide board data source (the Podium/Leaderboard *wall* needs a small feed), egg/shop prompts (Economy judge), rotating windmill sails (static for v1).
