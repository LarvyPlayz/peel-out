# Movement v4 & Flow Arena v2 Plan (Finalized with 30fps Study)

*Prepared by Gemini 4 Neon from [burg-mechanics.md](file:///C:/Users/Owner/.t3/scratch/2026-12-09-yo-so-i-m-gonna-934a0995/docs/burg-mechanics.md) (5-map 30fps frame-by-frame study), [burg-maps.md](file:///C:/Users/Owner/.t3/scratch/2026-12-09-yo-so-i-m-gonna-934a0995/docs/burg-maps.md) (5-map level-design study), and a direct audit of `Config.luau`, `Movement.client.luau`, `Juice.luau`, and `FlowLab.luau`.*

---

## 1. Root-Cause Audit: Why v3 Didn't Feel Right

1. **Wall jumps fought forward momentum (`Movement.client.luau:395–413`, `Config.luau:71–80`):**
   - `MaxChain = 3` hard-capped chaining; `part == s.lastWall` banned kicking off the same wall twice.
   - `KickOut = 30` shoved you sideways away from the wall while `KeepTangent = 0.9` **cut** forward speed by 10% and `ControlLock = 0.18s` froze air steering.
   - Wall-slide friction slowed drops unnecessarily instead of instantaneous `0ms` kicks.
2. **Wrong air drag & sluggish ground ramp (`Config.luau:6–23`):**
   - `Air.Drag = 0.1` bled speed even at base cruise; `Sprint.RampTime = 0.6s` felt sluggish vs. Burg Tag's `<0.15s` snap to `1.00×`.
3. **Third-person at 80° FOV killed speed & spatial feel:**
   - First-person + wide `100°` FOV + floating pill hands + `3–5°` wall-kick roll + punchy wall-kick audio is central to the genre's feel.
4. **Flow Lab broke the core map rules (`FlowLab.luau:103–119`):**
   - Built a 96-stud flat enclosed box tunnel with no slope or launch payoff, and spread out wide flat decks instead of a compact, 85%+ open-air, 4-layer vertical jungle gym.

---

## 2. Movement v4 Spec (Clean-Room Roblox Luau, Base Sprint `1.00× = 30 studs/s`)

All tunables live in `src/ReplicatedStorage/Shared/Config.luau`.

### A. Ground Sprint & Landing (`Config.Sprint`, `Config.Momentum`)
- **Base sprint:** `MaxSpeed = 30`, `BaseSpeed = 24`, `RampTime = 0.14` (snappy `<0.15s` reach to full `1.00×`), `StopGrace = 0.10`.
- **Zero landing stun** from any drop height.
- **Sawtooth overspeed loop:** Landing cleanly *without* sliding or buffering a jump bleeds carried overspeed quickly back to `30` (`GroundDecay = 40`, or snaps if walking normally), whereas pressing/queuing **Slide (`C` / `LeftCtrl`)** on landing immediately re-peaks speed (`44–46` flat, up to `66–75` downhill).

### B. Exact Two-Regime Air Drag & Lossless Air Steering (`Config.Air`)
- **Air-cruise floor:** `CruiseFloor = 30.6` (`1.02×` base sprint).
- **Exact drag law (from 30fps study §2.3):**
  - If horizontal air speed `<= CruiseFloor`: **ZERO drag** (holds dead-flat across 2–3s jumps).
  - If horizontal air speed `> CruiseFloor`: exponential overspeed decay `speed = math.max(CruiseFloor, speed * math.exp(-0.30 * dt))` (`OverspeedDecay = 0.30`).
- **Lossless, generous mid-air steering:** `StrafeSpeed = 30`, `Accel = 80`, `TurnRate = 3.2` — smoothly curves existing velocity toward wish direction (`45–90°` turns around corners and right back onto the same wall for consecutive wall kicks) without bleeding horizontal speed.

### C. Instantaneous, Forward-Boosting Wall Jumps (`Config.WallJump` & `Movement.client.luau`)
- **Instant `0ms` kick — remove wall-slide friction stall:** No wall-run state, no slow wall-slide stick. Pressing Jump while airborne near any valid wall fires immediately.
- **No hard 3-jump cap & NO same-wall lockout:**
  - Remove `MaxChain` cap and remove `part == s.lastWall` block.
  - Use a short **wall-kick cooldown** (`Cooldown = 0.25s`, allowing ~3.5–4 kicks/sec in vertical corners/chimneys, matching the observed `0.30–0.40s` cadence).
  - Add a **wall-coyote window** (`CoyoteTime = 0.12s`): remember the last wall hit & normal for `0.12s` after brushing past a wall so slightly late Space presses still fire cleanly.
- **Kick direction & speed math (30fps study §1.1 & §5 #1–2):**
  - Project the player's forward look / wish direction onto the wall plane to get tangent direction `tDir` (falling back to existing tangent velocity if wish is zero).
  - **Forward boost:** `newTangentSpeed = math.max(curTangentSpeed + 6, 44)` capped at `50` (`1.67×`), *preserving* higher entry speeds if already `> 50` (never clamps you down if entering off a slope or angled pad!).
  - **Gentle outward push along wall normal:** `KickOut = 13` (`~0.43×` base speed — detaches cleanly without flinging you away, so you can steer back onto the same wall in `0.5s` OR climb 90° corners/shafts straight up!).
  - **Strong vertical lift:** `KickUp = 56` (`~8` studs / `1.4–1.6H` rise, immediately resetting downward fall velocity), `heavyFall = false`, `jumpCutArmed = false`.
  - **Tiny control lock:** `ControlLock = 0.04s` (down from `0.18s`) so air steering responds immediately.
  - **Zero forced camera yaw turn.**

### D. Slide, Slide-Jump, Mantle & Bounce Pads (`Config.Slide`, `Config.LongJump`, `Config.Mantle`)
- **Flat slide-jump burst:** `Slide.Boost = 14`, `Slide.BurstSpeed = 44`, `Slide.MaxEntrySpeed = 66` (`~1.47×` flat burst), downhill `SlopeAccel = 0.72` so downhill slides rapidly build to `60–72+` (`2.0–2.4×`), `Momentum.MaxSpeed = 95`.
- **Long jump / slide-jump:** `HorizMult = 1.03`, `HorizAdd = 3`, `Up = 52`, `heavyFall = false`.
- **Stumble-free ledge mantle:** Instant or fast (`0.15s`) vault onto ledges up to `5.5` studs, snapping straight to `>= 30` sprint speed with zero recovery lock.
- **Flat & angled bounce pads:** Keep existing angled-normal launch (`2.1–2.5×` horizontal speed on 35–45° tilted pads, `heavyFall = false`) and clean vertical lift on flat pads.

### E. First-Person Camera, Floating Hands, Roll & SFX (`Juice.luau` + `Config.Camera`)
- **First-person by default** (`CameraMinZoomDistance = 0.5, CameraMaxZoomDistance = 0.5`), with **`V` key (and mobile touch button)** toggling cleanly between First-Person and Third-Person (`12`-stud orbit).
- **Wide FOV:** `BaseFOV = 100`, subtle speed ramp (`MaxFOVBoost = 12` from `32 → 85` studs/s), `MoveKickFOV = 3`.
- **Wall-kick camera roll:** Snap `4.5°` roll *away* from the wall normal (`sign = rightVector:Dot(wallNormal)`) on each wall kick, smoothly decaying back to `0°` over `~0.35s` (applied via `camera.CFrame *= CFrame.Angles(0, 0, rollRad)` after camera update in `BindToRenderStep` at `Camera.Value + 1`).
- **Floating stylized cartoon pill hands (1P only):** Two clean client-only smooth-plastic pill hands (hidden in 3P) positioned in lower-left/lower-right camera space:
  - gentle rhythmic bob scaled by ground speed,
  - flare low & outward while sliding or at overspeed,
  - punch/lift on the wall side during wall-kicks,
  - reach up during mantles.
- **Crisp audio cues (client-side via `SoundService:PlayLocalSound`):**
  - Punchy wall-kick **"thwack/pop"** (pitch slightly rising across a chain for dopamine rhythm!),
  - subtle slide whoosh & mantle pop.

---

## 3. Flow Arena v2 Spec (`Course_3` — Rebuilding `src/tools/maps/FlowLab.luau`)

Follow every rule of [burg-maps.md](file:///C:/Users/Owner/.t3/scratch/2026-12-09-yo-so-i-m-gonna-934a0995/docs/burg-maps.md) §5 (`1 ch ≈ 5.5 studs`):

- **Delete the 96-stud flat box tunnel completely.**
- **Compact ~165 × 165 stud footprint** (at `OZ = 900`), **85%+ open sky**, **4 vertical layers** (`L0=0`, `L1=18`, `L2=36`, `L3=54`), `< 400` parts, `12` bananas (`B1..B12`), `6` checkpoints (`CP1..CP6`).
- **The 2-Second Rule:** Never >20 studs of flat travel without a bounce pad, jump gap, slope, 1-second archway, wall-skim wall, or route split.
- **Signature movement playgrounds integrated into a seamless 3D loop (great for both Time Trial and Tag):**
  1. **Long Same-Wall Forward Skim Lane (East Canyon):** A clean 70-stud vertical wall bordering a sky gap so players chain 2–3 forward wall jumps off the *same* wall straight through a mid-air banana onto L2.
  2. **Two 90° Inside-Corner Vertical Climbs + One 11-Stud Chimney:** Let players stare up and chain 4–5 rapid `0.3s` wall kicks (`L0 → L2` or `L1 → L3`) just like Power Plant & Wiggle World.
  3. **Two 1-Second Open Archways:** Wide (`14 wide × 11 tall × 22 long`) brick/stone underpasses with clear daylight straight through and a banana dead-center.
  4. **Downhill Slide-Chute → Angled Bounce Pad Combo:** A steep `18°` downhill slide ramp that launches straight onto a `35°` angled catapult pad across the arena.
  5. **Over / Under / Around Central Spire + Void Bounce Ring:** 3+ routes between every zone, zero dead ends, bold toy-like color separation (mint grass tops, warm cream/terracotta walls, unmistakable cloud bounce pads, glowing striped wall-jump faces).

---

## 4. Execution Delegation

| Model | Setting | Assignment |
|---|---|---|
| **Claude Opus 5.5** | `effort: "medium"` | **Delegate A:** Implement Movement v4 (`Config.luau`, `Movement.client.luau`, `Juice.luau`). |
| **Claude Opus 5.5** | `effort: "medium"` | **Delegate B:** Rebuild `FlowLab.luau` (Flow Arena v2) following `docs/burg-maps.md` & `docs/movement-v4-plan.md`. |
| **GPT-6.2 Astra** | `reasoningEffort: "medium"` | **Delegate C (after A & B):** Add center dot + `V: 1P/3P` hint to `HUD.client.luau`, sync all scripts + rebuild `Course_3` in Studio, run real-input Studio physics tests (same-wall chain, 90° corner climb, two-regime air drag, full speedrun), and save place. |
