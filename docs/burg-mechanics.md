# Burg Tag — Movement Mechanics Specification

> **Sources studied (frame-by-frame at 5–30 fps + audio):**
> 1. **Rooftops** (1st, `0:21.966`, speedometer ON): `https://youtu.be/5REOroe8Gf8`
> 2. **Lobby** (1st, `0:20.813`, speedometer ON): `https://youtu.be/pMtrmMgyYSI`
> 3. **Outpost** (1st, `0:31.40` / `0:31.085+`, speedometer ON): `https://youtu.be/VXqAl8cU26M`
> 4. **Power Plant** (1st, `0:23.483`, speedometer OFF): `https://youtu.be/od6ihyFMrB4`
> 5. **Wiggle World** (1st, `0:23.967`, speedometer OFF): `https://youtu.be/GkRJsuceNWE`
>
> **Reference baseline:** Base flat sprint speed **`1.00×` = `9.82–9.83 u/s`** (observed identically on Rooftops, Lobby, and Outpost). All speeds below are expressed both in raw `u/s` and as multiples of `1.00×` (`9.825 u/s`). All timestamps use the **in-game run timer** (`M:SS.mmm`) unless explicitly prefixed with `v=` (video timestamp).

---

## 0. Corrections to `docs/flow-study.md`

The earlier study (`docs/flow-study.md`, based on a single 22.633s Rooftops run) got the slide-jump/slope rhythm right, but **missed or misidentified four critical facts** revealed by these 5 WR runs:

1. **Wall jumping is a PRIMARY locomotion engine, not a minor glance.** `flow-study.md` noted "zero multi-wall-jump chains" because Rooftops is dominated by mushroom bounce pads. Across **Lobby**, **Power Plant**, and **Wiggle World**, players chain **same-wall forward wall jumps** to run along walls and **4–5 rapid alternating/corner wall kicks** to scale vertical shafts in ~1.2–1.5s.
2. **There are NO grind rails in Rooftops.** `flow-study.md` saw `3.00 u/s` next to a white pole and inferred a "downhill grind rail." Frame-by-frame inspection of Rooftops (`0:10.64–0:10.84`) and Outpost (`0:10.28–0:10.48`) proves `3.00 u/s` (`0.31×`) is the **ledge-mantle / crouch-climb horizontal speed**; the white poles on Rooftops are mushroom stems. (No grind rails appear in any of the 5 WR runs.)
3. **Overspeed decay follows an exact exponential curve down to a hard air-cruise floor.** Above `~10.00 u/s`, airborne speed decays by `×0.9704` per `0.10s` (`v(t) = v0 * e^(-0.30 * t)`, ~`26%/s`). At or below `9.83–10.00 u/s` (`1.00–1.02×`), air drag is **strictly `0`** (observed holding flat at `9.83`, `9.84`, `9.97`, `10.00`, and even `8.73 u/s` for 1.2–3.0s straight).
4. **Landing without sliding snaps overspeed back to `1.00×` (`9.82–9.83 u/s`).** Carrying overspeed across ground requires **sliding** or **immediately jumping/slide-jumping** (`Lobby 0:00.96→0:01.06`: `11.50 → 9.82` on a normal landing; `Rooftops 0:08.64→0:08.84`: `15.45 → 9.88 → 9.82`). Plain bunny-hopping without a slide or wall-kick does **not** generate overspeed.

---

## 1. Wall Jumps (Deep Dive)

This is the single biggest reason a naive implementation "doesn't feel like Burg Tag."

### 1.1 Exact Mechanics

> **Superseded (2026-12-10)** by the owner's `effective_config` (build 26778557) and `docs/movement-v6-port.md`: same-face rule N·lastKickN < 0.66, a 10-tick wall slide, no cooldown, normal push 0.81× sprint (8 u), no along-wall boost. The footage notes below are kept as observations only.
- **No wall-running, no wall-sliding, no wall-stick:** Verified at **30 fps** (`Lobby 0:03.925–0:04.564` and `0:17.663–0:17.760`). Contact lasts **0–2 frames (`<0.05s`)**. Pressing Jump while airborne near/against a vertical (or near-vertical) wall triggers an **instantaneous kick** on the very next physics tick.
- **No same-wall lockout — you CAN "run along" a single flat wall:** Players repeatedly jump off the **exact same wall** while moving forward (`Lobby 0:03.957` → `0:04.564`, `0.60s` apart; `Lobby 0:10.261` → `0:10.759`, `0.50s` apart).
- **Kick direction (THE critical secret):**
  - **Strong UPWARD impulse:** Roughly `1.2–1.8H` (character heights) of vertical gain per kick, resetting downward fall velocity immediately.
  - **Strong FORWARD preservation + boost along look/travel direction:** The player looks **forward** parallel to the wall (not away from it) and is propelled *forward* along the wall at **`1.40–1.57×` base speed (`13.7–15.4 u/s`)**.
  - **GENTLE outward kick along wall normal:** Just enough push away from the wall to detach cleanly without flinging the player across the room. Because the normal push is gentle and air control is strong, the player can steer right back onto the *same* wall in `0.5–0.6s` to chain forward wall jumps, OR stare straight up in a 90° corner/narrow shaft and chain vertical kicks without getting ejected.
- **Speed before → after (from 30 fps speedometer):**
  - From base cruise (`~9.9–10.0 u/s`, `1.01×`) along a wall: spikes in **1 frame** to **`13.7–14.7 u/s` (`1.40–1.50×`)** (`+3.8 to +4.8 u/s`).
  - From already-elevated overspeed (`12.2–13.5 u/s`, `1.25–1.37×`): **adds** `+2.0 to +2.1 u/s`, re-peaking to **`14.3–15.4 u/s` (`1.46–1.57×`)** (`Lobby 0:04.564`: `12.24 → 14.33`; `Lobby 0:17.760`: `13.46 → 15.43`). It does **not** clamp you down to base speed!
  - Tight corner/glance kicks at lower entry speed or sharper angle: `10.0–11.5 → 11.5–12.7 u/s` (`1.17–1.29×`).
- **Cooldown / cadence & max chain count:**
  - **No hard cap observed** on consecutive wall jumps without touching ground. Observed chains: **2 in a row** on a single flat wall (limited only by wall length), and **4–5 in a row** in vertical shafts/corners (`Power Plant`, `Wiggle World`).
  - Minimum interval between kicks in a vertical corner/shaft: **`~0.30–0.40s`** (`Power Plant 0:05.68–0:07.18`: 5 kicks in `1.5s`; `Wiggle World 0:01.56–0:02.86`: 4–5 kicks in `1.3s`).
  - Interval between same-wall forward kicks: **`~0.50–0.60s`** (time to arc slightly away and air-strafe back to the wall).
- **Can you climb a single flat wall straight up?** Not observed in isolation — every vertical climb in the 5 runs uses either a **90° interior corner** (`Wiggle World 0:01.56–0:02.86`) or a **narrow 2-wall chimney/shaft** (`Power Plant 0:05.68–0:07.18`, `0:21.98–0:23.38`). A single flat wall is used to **gain height while moving forward** (diagonal climb/wall-run replacement).
- **Camera & hand behavior:**
  - **No camera lock or forced yaw turn** — player retains 100% mouse look freedom (can look straight ahead along a wall or straight up in a chimney).
  - **Subtle camera roll (`~3–5°`)** tilting *away* from the wall on kick (`Lobby 0:03.957` tilts CCW off right wall; `0:17.760` tilts CW off left wall), easing back to `0°` over `~0.3–0.4s`.
  - **Hand feedback:** The floating pill hand on the wall side briefly lifts/flares upward on kick (`Power Plant 0:06.68`, `Wiggle World 0:02.26–0:02.75`, `Lobby 0:17.76`).
  - **Audio cue:** Crisp, punchy **"thwack/pop"** on every wall kick.

### 1.2 Every Observed Wall-Jump Instance (All 5 Runs)

| Run | In-Game Time | Wall / Setup | Speed Before → After (`u/s` & `×base`) | Direction / Result |
|---|---|---|---|---|
| **Lobby** | `0:03.957` | Right black wall (kick #1) | `9.94 → 14.72` (`1.01× → 1.50×`) | Launched forward + up along wall; gentle left push; ~4° CCW roll. |
| **Lobby** | `0:04.564` | **Same** right black wall (kick #2, `+0.61s`) | `12.24 → 14.33` (`1.25× → 1.46×`) | Re-peaked speed + height along same wall; cleared onto blue ledge. |
| **Lobby** | `0:08.864` | Right blue pillar (tight corner) | `10.01 → 13.73` (`1.02× → 1.40×`) | Whipped around 90° corner forward onto orange walkway. |
| **Lobby** | `0:09.554` | Right orange wall/ledge edge | `11.29 → 12.66` (`1.15× → 1.29×`) | Small forward/up redirect off orange face into corridor. |
| **Lobby** | `0:10.261` | Right orange wall (kick #1) | `10.58 → 11.47` (`1.08× → 1.17×`) | Forward hop along narrow ledge next to wall. |
| **Lobby** | `0:10.759` | **Same** right orange wall (kick #2, `+0.50s`) | `9.98 → 12.31` (`1.02× → 1.25×`) | Second forward boost along same wall toward Banana #6. |
| **Lobby** | `0:11.464` | Right orange pillar glance | `10.28 → 11.35` (`1.05× → 1.16×`) | Brief height/speed nudge to clear gap to next ledge. |
| **Lobby** | `0:17.760` | Left blue wall (high-speed entry) | `13.46 → 15.43` (`1.37× → 1.57×`) | Added `+1.97 u/s` onto existing slide-jump overspeed; ~4° CW roll; cleared onto high black walkway. |
| **Rooftops** | `0:12.840` | Brick corridor wall / bounce combo | `9.82 → 16.59` (`1.00× → 1.69×`) | Combined bounce pad + wall-graze launch up to mid bridge (not pure wall kick). |
| **Outpost** | `0:20.685` | Right curved asteroid wall | `9.85 → 10.21` (`1.00× → 1.04×`) | Shallow glance/redirect off sloped rock wall while crossing void. |
| **Power Plant** | `0:04.98–0:05.38` | Right green corrugated wall | *Not observable (HUD off)* | 1–2 forward kicks along wall over slime gap to enter shaft. |
| **Power Plant** | `0:05.68–0:07.18` | Vertical chimney/corner (4–5 kicks, ~0.35s apart) | *Not observable (HUD off)* | Looked straight up; scaled ~6–8H vertically in 1.5s, grabbing Banana #4 mid-climb (`0:06.634`). |
| **Power Plant** | `0:21.98–0:23.38` | Final vertical shaft/corner (4–5 kicks) | *Not observable (HUD off)* | Rapid alternating kicks straight up to Banana #10 (`0:23.483`). |
| **Wiggle World** | `0:01.56–0:02.86` | 90° mesh/solid corner (4–5 kicks, ~0.30s apart) | *Not observable (HUD off)* | Scaled ~5–6H straight up corner in 1.3s directly to Banana #2 (`0:03.147`). |
| **Wiggle World** | `0:17.46–0:18.26` | Narrow canyon: left mesh wall → right green wall (2 kicks) | *Not observable (HUD off)* | Alternating wall kicks across narrow gap to climb toward Banana #8. |
| **Wiggle World** | `0:19.36–0:19.86` | Interior orange/green pillar (1–2 kicks) | *Not observable (HUD off)* | Vertical boost onto upper walkway toward Banana #9. |

---

## 2. Complete Mechanics Breakdown

*(All multiples relative to base sprint speed `1.00× = 9.825 u/s`.)*

### 2.1 Ground Movement
- **Base sprint speed:** **`9.82–9.83 u/s` (`1.00×`)** — constant with zero stamina bar.
- **Acceleration:** Near-instant (`<0.20s` from near-stop to full sprint: `Rooftops 0:18.44→0:18.64` goes `2.46 → 9.28 u/s` in `0.20s`, implying `~35–45 u/s²`; `Lobby 0:00.00→0:00.14` goes `0.00 → 7.45 → 9.82` in `<0.14s`, implying `~70+ u/s²` from standstill).
- **Strafing / turning:** Instant, crisp directional changes on ground with zero momentum skid/inertia at base speed.
- **Landing:** **Zero landing stun or speed penalty** from any drop height (3–6H+). However, landing cleanly *without* sliding or jumping immediately clamps ground speed back to `1.00×` (`9.82–9.83 u/s`).

### 2.2 Jumping & Bunny-Hopping
- **Normal jump height:** Roughly **`~1.0–1.2H`** (character heights); air time on flat ground `~0.55–0.65s` (except Outpost's low-gravity space map).
- **Plain bunny-hop (jump without slide):** **Does NOT gain speed.** Jumping from `9.82 u/s` gives `~9.83–10.00 u/s` (`1.00–1.02×`).
- **Overspeed preservation via hops:** Jumping *out of a slide* or *off a wall* locks overspeed into the air (subject to exponential `e^(-0.30t)` decay). Touching ground flat resets overspeed to `1.00×` unless you immediately trigger another slide.

### 2.3 Air Control & Air Drag (Exact Law)
- **Air control:** Very strong. Players smoothly steer 45–90° mid-air around pillars, onto narrow platforms, and back onto the same wall for consecutive wall kicks without losing horizontal speed.
- **Air drag = TWO-REGIME LAW (verified across Lobby, Rooftops, Outpost):**
  1. **At or below air-cruise floor (`≤ 10.00 u/s`, `~1.02×`):** **ZERO air drag.** Speed holds dead-flat (`9.83` for 2.0s on Rooftops `0:14.04–0:16.04`; `10.00` for 0.6s on Lobby `0:20.16–0:20.66`; `9.84` for 3.0s on Outpost `0:21.07–0:24.08`; `8.73` for 1.2s on Outpost `0:29.28–0:30.49`).
  2. **Above air-cruise floor (`> 10.00 u/s`):** **Smooth exponential decay** at `k ≈ 0.30 s⁻¹`:
     $$v(t) = \max\left(v_{\text{floor}},\; v_0 \cdot e^{-0.30\, t}\right)$$
     Observed ratios every `0.10s`: `0.9704 ± 0.0005` (`14.19 → 13.77 → 13.36 → 12.97 → 12.58 → 12.21 → 11.85 → 11.50` in Lobby `0:00.26–0:00.96`; `20.31 → 19.12 → 18.01 → 16.96` per `0.20s` = `0.9417 = 0.9704²` in Outpost `0:14.89–0:15.48`).

### 2.4 Slide & Slide-Jump
- **Trigger:** Crouch input while moving at sprint speed on flat ground or slopes (camera dips low; both hands flare outward; soft scrape/whoosh audio).
- **Flat-ground slide-jump burst:** Instant horizontal impulse from `1.00×` (`9.82`) up to **`1.38–1.52×` (`13.6–14.9 u/s`)** — e.g. `Lobby 0:00.26`: `9.82 → 14.19` (`1.44×`); `Lobby 0:01.26`: `9.83 → 14.32` (`1.46×`); `Lobby 0:11.86`: `9.85 → 14.89` (`1.52×`); `Rooftops 0:18.84`: `9.28 → 14.11` (`1.44×`).
- **Duration:** On flat ground, players cancel the slide into a jump almost immediately (`~0.05–0.15s`) to carry peak velocity into the air. On downhill slopes/pipes (`Lobby 0:16.57–0:17.15`, `Rooftops 0:06.04–0:06.44`, `Power Plant 0:17.7–0:19.6`), players hold the slide for **`0.4–2.0s`** while accelerating continuously.
- **Downhill slope slide speed:** Builds rapidly to **`1.70–2.20×` (`16.8–21.6 u/s`)** (`Lobby 0:17.06`: `16.84 u/s` = `1.71×`; `Rooftops 0:06.44`: `21.03 u/s` = `2.14×`; `Rooftops 0:07.44`: `21.60 u/s` = `2.20×`; `Outpost 0:14.68`: `21.56 u/s` = `2.19×`).
- **Re-peaking:** Landing from an overspeed slide-jump onto another downhill slope and sliding again immediately re-peaks velocity (`Rooftops 0:07.24→0:07.44`: `16.54 → 21.60 u/s`, `+5.06 u/s`).
- **Curved-pipe surfing:** On Power Plant (`0:17.7–0:19.6`), players slide continuously along curved sloped walls/channels, steering smoothly around bends and jumping over cross-pipes without breaking flow.

### 2.5 Bounce Pads (Flat & Angled)
- **Flat bounce pads** (red/white mushrooms on Rooftops, black trampolines on Wiggle World `0:08.5`, green pads on Outpost):
  - Huge vertical launch (`~3–5H`), comedic "boing" audio.
  - Horizontal speed is preserved at `~1.00×` (`9.83 u/s`) on a normal forward entry (`Rooftops 0:14.04`), or drops to `0.22–0.49×` (`2.18–4.81 u/s`) if the player intentionally brakes/drops vertically onto the pad (`Rooftops 0:00.64–0:01.84`).
- **Angled bounce pads** (tilted mushrooms on Rooftops `0:03.64`):
  - Launch along the tilted surface normal, converting bounce energy into **`2.08–2.47×` horizontal speed** (`20.42 u/s` in Rooftops 21.97s; `24.29 u/s` in earlier 22.63s run), decaying at the standard `e^(-0.30t)` rate in air.

### 2.6 Ledge Mantle / Vault
- **Behavior:** Approaching a ledge at chest/eye height pulls the player cleanly up onto the top surface (`Rooftops 0:10.44–0:11.04`, `Outpost 0:10.08–0:10.88`).
- **Speed profile:** Horizontal speed reads **`3.00 u/s` (`0.31×`)** for `~0.2–0.4s` during the climb-over, then snaps **instantly** to `9.82 u/s` (`1.00×`) with zero stumble or recovery lock.

### 2.7 Other Mechanics
- **Low gravity (map-specific):** Outpost (space/asteroid map) uses noticeably lower gravity, yielding `2–3s` hangtimes across huge gaps (`Outpost 0:21.07–0:24.08`), while horizontal speeds and `e^(-0.30t)` decay remain identical.
- **Teleporters / Portals (map-specific):** Outpost (`0:27.284`) has a green-flash portal that teleports the player while preserving `9.82 u/s` (`1.00×`).
- **Instant reset:** Single-key (`E`, shown in bottom-left HUD) zero-latency reset to `0:00.000` (seen at start of Rooftops, Lobby, Power Plant, Wiggle World).
- **Double jump / Air dash / Grapple / Grind rails:** **Not observed** in any of the 5 runs.
- **Roll-landing:** Mentioned in community descriptions of Burg Tag, but **not observable** as a distinct visual/speed mechanic separate from crouch-slide landings in these 5 videos.

---

## 3. Camera, HUD & Game Feel

- **Perspective & viewmodel:** Pure first-person with **two floating oval/pill hands** in the lower left/right corners. They bob gently while running, flare outward during slides/high speed, and reach/lift on the wall side during wall kicks — giving constant kinesthetic state feedback without cluttering the center screen.
- **FOV:** Wide (~**`100–110°`**), amplifying peripheral optic flow through tight brick tunnels, pipes, and neon play-structures. (Dynamic FOV scaling with speed is subtle or absent; **not clearly observable** beyond strong geometric parallax.)
- **Camera motion:**
  - Low vertical dip on crouch/slide.
  - Subtle **`~3–5°` roll away from the wall** on wall kicks (snappy impulse, smooth return over `~0.35s`).
  - Zero forced camera rotation, zero hitstop on pickups, zero landing camera-shake stun.
- **HUD:**
  - Tiny yellow **live horizontal speedometer directly below the center dot crosshair** (toggleable; enabled in Rooftops, Lobby, Outpost).
  - Top-left live split table with green/red deltas, top-center run timer, off-screen yellow banana directional arrows, thick cyan outline on active collectibles.
- **Audio cues (directly observed):** Crisp footsteps, punchy **"thwack/pop"** on every wall kick (huge rhythmic feedback during 4–5 kick climbs), soft slide whoosh, bright **"boing"** on bounce pads, clean **"pop/blip"** on pickups.

---

## 4. Pacing & Run Rhythm

- **Input cadence:** Every **`~0.35–0.70s`** in technical wall-jump/slide maps (Lobby, Power Plant, Wiggle World) and **`~0.8–1.5s`** in big-air bounce/low-grav maps (Rooftops, Outpost). During vertical wall-kick climbs, jump inputs fire every **`~0.30–0.40s`**.
- **Airborne vs. grounded time (estimated across the 5 runs):**
  - **Lobby:** ~**75–80% airborne** (almost continuous chain of slide-jumps and wall-jumps; ground is only touched to re-trigger slide-jumps).
  - **Rooftops:** ~**70–75% airborne** (bounce pads + long slide-jump arcs).
  - **Outpost:** ~**75–80% airborne** (low-gravity arcs + slope slide-jumps).
  - **Power Plant:** ~**65–70% airborne** (long slime-pipe slides + vertical wall-kick shafts).
  - **Wiggle World:** ~**55–65% airborne** (more tight corridor sprints/slides between wall-kick climbs).
- **Speed evolution across a run:** A constant **sawtooth wave** riding above `1.00×` (`9.83 u/s`):
  - Flat/wall-kick rhythm oscillates between **`1.00×` and `1.45–1.57×`** (`9.8–15.4 u/s`).
  - Downhill slides spike to **`1.70–2.20×`** (`16.8–21.6 u/s`).
  - Angled bounce pads spike to **`2.08–2.47×`** (`20.4–24.3 u/s`).
  - Because overspeed decays smoothly (`~26%/s`) and never hits a hard wall mid-air, players constantly look for the next slide, slope, or wall kick to re-peak before dropping back to `1.00×`.

---

## 5. Top 12 Most Important Differences to Implement (Ranked)

> **Items 1–3 superseded (2026-12-10)** by the owner's reference data; see `docs/movement-v6-port.md`.

1. **Allow repeated same-wall forward wall jumps with gentle normal push** — Remove any "must alternate walls" lock; apply only a gentle outward normal impulse (`~0.35–0.50×` base speed) so players can air-strafe back onto the same wall in `0.5–0.6s` and "run along" walls.
2. **Preserve AND boost forward velocity on wall kicks (`1.40–1.57×`)** — Never overwrite horizontal speed to a low constant. Launch along the player's look/travel direction projected onto the wall plane: `max(1.45×, currentSpeed + 0.20×)` (capped around `~1.60×`), plus `~1.2–1.8H` upward lift.
3. **Make wall kicks instantaneous (`0ms` stick/slide) with a short `0.25–0.30s` cooldown** — No wall-run state, no wall-slide friction. Pressing Jump near any wall while airborne pops you off immediately, enabling 4–5 kick vertical corner/chimney climbs in `1.3–1.5s`.
4. **Implement the exact two-regime air drag law** — Above `1.02×` (`10.0 u/s`), decay horizontal air speed exponentially: `v *= exp(-0.30 * dt)` (`~3%` per `0.1s`). At or below `1.02×`, apply **zero air drag** so arcs hold flat indefinitely.
5. **Give generous, lossless mid-air steering** — Players must be able to curve 45–90° mid-air around pillars and steer back into walls without losing horizontal speed (rotate velocity smoothly toward wish-dir while preserving magnitude).
6. **Make flat slide-jumps a reliable `1.45–1.52×` speed burst** — Tapping Crouch → Jump on flat ground must instantly burst from `1.00×` to `~1.45×` (`+45%`) and carry that velocity into the air.
7. **Make downhill slope sliding accelerate up to `2.20×` (`+120%`)** — Holding Crouch on downhill slopes should ramp speed rapidly (`1.0× → 2.1–2.2×` in `~0.5–0.6s`) and allow re-peaking when landing onto a second slope.
8. **Snappy ground acceleration (`<0.15s` to `1.00×`) and zero landing stun** — Never pause or slow the player on drops from height; ground acceleration should feel instant (`~50–70 u/s²` equivalent) with crisp strafing.
9. **Add both flat and angled bounce pads (`2.1–2.5×` horizontal launch)** — Flat pads give `3–5H` vertical lift while preserving `1.00×` horizontal speed; angled pads launch along their tilted normal up to `~2.4×` base speed.
10. **Fast, stumble-free ledge mantling (`0.2–0.35s`, instant snap to `1.00×`)** — Auto/jump mantle ledges at chest/eye height at `~0.31×` horizontal crawl during climb, then immediately restore `1.00×` sprint with zero recovery delay.
11. **Kinesthetic first-person feedback (hands, subtle `3–5°` wall-kick roll, wide `100–105°` FOV, punchy wall-kick SFX)** — Simple floating hands that flare on slides and lift on wall kicks + a crisp "thwack" sound + subtle camera roll sell the speed and rhythm without motion sickness or camera lock.
12. **Live speedometer under the crosshair + instant single-key reset (`<100ms`)** — Placing the raw horizontal speed number right beneath the center dot teaches players slide-jumping, wall-kick boosts, and slope chaining organically without a tutorial.
