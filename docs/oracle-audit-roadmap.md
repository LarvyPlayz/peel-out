# PEEL OUT — Oracle Audit & Roadmap

*2026-12-09. Based on a full read of the 11 scripts in `src/` plus `game-bible.md`, `design.md`, `burg-maps.md`, `burg-mechanics.md`, `movement-v4-plan.md`, `Kit.luau`, `Hub.luau`, `FlowLab.luau`, `Course0.luau`, `BuildMaps.luau`.*

**How to read this.** Every finding cites `File:line`. Everything was found by reading code; nothing was run in Studio (rules of this task). Findings marked **⚠ verify** are certain in the code but their visible severity needs a 2-minute Studio check. Paths are shortened: `Speedrun` = `src/ServerScriptService/SpeedrunService.luau`, `Round` = `RoundService.luau`, `Data` = `DataService.luau`, `Economy` = `EconomyService.luau`, `Powerup` = `PowerupService.luau`, `Main` = `Main.server.luau`, `Movement` / `Juice` / `HUD` / `WorldFX` = the four client scripts, `Config` = `Shared/Config.luau`.

**The short version.** Movement is in good shape. The things around it are not: the tag ↔ speedrun handoff is broken, the R-reset can be abused and can soft-lock the character, bananas can be farmed without playing, leaderboards have no defence and no moderation, and saves have no session lock. The whole quest / calendar system exists on the server with **no UI at all**. Fix those, add splits + ghost + real audio + tag feedback, and the game is ready for the meta loop.

---

## 1. Codebase, Anti-Cheat, DataStore & Multiplayer Audit

### P0 — fix before anything else

| # | Problem | Evidence | Fix |
|---|---|---|---|
| **P0-1** | **Banana Hunt pad breaks Tag.** The Hub `Start` pad sits in the middle of the tag arena. Any player who crosses it (even mid-round) auto-starts a hunt. The server then sets `InCourse = "Hub"`, which removes them from the round and makes them ineligible for every later round. Nothing clears it except dying. It is both an accidental lock-out and a free "can't tag me" escape. Also: there is **no way back from a course** except Esc → Reset Character. | Pad at arena centre: `Hub.luau:246` (portals 18–50 studs away at `:247-249`). Client arms on any pad within 12 studs with no round check: `HUD:326-340`, fires start at `HUD:361-363`. Server sets the attribute: `Speedrun:145`; never cleared on finish (`:185-218`) or reset (`:221-232`). Tag eligibility: `Round:41-43`; mid-round removal: `Round:308`. Only clear: `Main:47-50` (respawn). Only portals built are `Portal_Course_0..3`: `Hub.luau:247`. | Split the two meanings. `InCourse` = *where you are* (set by portal only, cleared by a new `ReturnToHub` remote + a `Portal_Hub` pad at each course end + a HUD button). "In a run" = server-only `runs[player]`. `SpeedrunStart` must not set `InCourse` for non-`Course_*` maps. `Round.eligible` = `InCourse == nil and not SpeedrunService.IsRunning(p)`. `SpeedrunStart` rejects (sends `cancelled`, `reason="in_round"`) while the player is a participant of a live round. Server sets a replicated `InRound` attribute; `HUD` does not arm while it is true. Move the pad off the chase lanes (Section 3). |
| **P0-2** | **R while grappling soft-locks the character.** `releaseGrapple(s, false)` destroys the rope but returns before `ChangeState(Freefall)`. The Humanoid stays in `Physics` forever, and `step` early-returns on `Physics` every frame. The player cannot move until they reset their character. Speedrunners press R mid-swing constantly. | `Movement:370-373` (early return before the state change), called with `false` from the reset handler `Movement:1181-1186`; `step` bails at `Movement:813-815`. The bounce-pad path does it right (`Movement:1033-1036`). | In `releaseGrapple`, always `s.hum:ChangeState(HState.Freefall)` when `Health > 0`; only the fling velocity stays conditional. |
| **P0-3** | **R-reset keeps your momentum, tips the character, and round-trips the server.** (a) Momentum is only dropped when a teleport is > 60 studs. Reset from closer and `airStep` / `groundStep` re-apply the old `airVel` / `carry` on the pad — a "reset boost" start that will become the meta on every board. (b) Reset and portals copy `start.CFrame`, and Kit / Hub start pads are cylinders rotated 90°, so the character is placed rolled on its side **⚠ verify**. (c) Reset drops you ~2 studs and waits for a server teleport, so it is nowhere near `<50 ms`. | (a) `Movement:816-824`; re-apply at `Movement:749` and `:797-798`; reset handler only drops the rope `Movement:1179-1187`. (b) `Speedrun:126`, `Speedrun:229`; rotated pads `Kit.luau:391`, `Hub.luau:246`. (c) `Speedrun:228-230`. | Make reset client-side and instant. On R: `Movement` zeroes all momentum state (one `resetMomentum(s)` used by the teleport branch too: slide, bar, wall memory, `carry`, `airVel`, `moveTime`, `slideQueued`, `longJump`, jump buffer, root velocity), sets `root.CFrame = CFrame.lookAlong(startPos + standHeight, facing)` itself, then fires `SpeedrunReset`. Server only cancels the run. Portals use `CFrame.new(start.Position + offset)`, never `start.CFrame`. `SpeedrunStart` rejects if root speed > 70 (slide burst on the pad tops out near 66, `Config:38-40`). |
| **P0-4** | **Bananas can be farmed without playing.** Each banana pays the moment it is touched, before the run is validated. Restarting clears `collected`. So: grab the first two bananas, press R, repeat ≈ 40–50 🍌/min with a legit client — 3–5× better than actually playing. With an executor (teleport to each banana) it is ≈ 400–600 🍌/min plus XP. A too-fast run only voids the *time*; the bananas are kept. | Pay on touch `Speedrun:177-180`; `collected` reset on every start `Speedrun:148`; start can be re-fired mid-run `Speedrun:134-150`; too-fast run keeps bananas `Speedrun:187-190`; uncapped finish rewards `Speedrun:196`, `:208`; the missing plausibility check is acknowledged at `Speedrun:15`. | (1) A given (map, banana) pays a given player at most once per 120 s (`paidAt[player][key]`). Keeps the instant "+1" feel, kills reset-farming. (2) Finish bonus + finish XP only on a *valid* run, at full rate for the first 5 finishes per map per day, then 20%. PB and first-medal bonuses stay untouched. (3) RunGuard (P0-5) invalidates teleport runs. |
| **P0-5** | **Leaderboards are unprotected and cannot be cleaned.** Movement is client-owned (a deliberate choice, `design.md`). The only checks are an 18-stud radius at touch time and a guessed minimum time. Any executor can post `MinRunMs + 1` on every board. There is no function to delete a time or ban a user, and no map version in the board key, so times survive map rebuilds. | Radius `Speedrun:17`, `:162-176`; min time `Speedrun:187`, values "guessed" `Config:156-157`; board write `Data:197-212`; key is `PB_<mapId>` only `Data:206`. | New `RunGuard.luau` (server, pure functions + one Heartbeat loop over active runs only): **(a)** sample root position at 20 Hz into a 1 s ring buffer; flag any 0.5 s window with horizontal travel > `Momentum.MaxSpeed × 1.25 × 0.5 + 8` studs; 2 flags = run invalid. **(b)** banana pickup = swept check against that buffer, radius 9 (replaces 18 + the 0.35 s wait). **(c)** straight-line speed between consecutive bananas ≤ 120 studs/s. **(d)** `Data.RemoveTime(userId, mapKey)`, a `boardBan` profile flag, and an admin list in `Config`. **(e)** board key `PB_<mapId>_v<Config.MapVersion[mapId]>`; `pbs` keyed the same way. **(f)** store the server trace of any top-10 run — it is both evidence and the WR ghost (Section 2). *Honest limit:* this reduces cheating to "flying at legit top speed"; it cannot be closed fully without server-run movement. Evaluate Roblox **Server Authority** in Sprint 4 (call `get_best_practices` first — I did not verify its current state). |
| **P0-6** | **No session lock on saves.** Load writes a session token but Save never checks it — last writer wins. Sessions are keyed by `Player`, so a fast rejoin to the same server can load before the previous save lands. If the load fails, the player silently plays on a blank profile that never saves. Today this is a rare rollback. The moment pets or Robux purchases exist it becomes lost purchases and duplicated items, so it **gates Sprint 2**. | Token written `Data:139-142`, ignored in Save `Data:262-266` (see the comment at `:263`); sessions by Player `Data:26`, `:122-132`, `:272-275`; silent blank profile `Data:145-150`. | Add a lock inside the profile: `lock = {job = game.JobId, t = os.time()}`. **Load transform:** if a lock from another `JobId` is younger than 300 s, `return nil` (aborts the write); caller retries every 5 s × 6, then `player:Kick` with a friendly message. **Save transform:** if the stored lock belongs to another job, `return nil`, mark unsaveable, kick. Final save writes `lock = nil`; autosave refreshes `t`. Same-server rejoin: a `leaving[userId]` flag that `Load` waits on. Load failure = kick, never a blank profile. Extract the two transforms as pure functions and cover them in `_selfTest`. *(If trading ever ships, switch to the ProfileStore library instead of growing this.)* |

### P1 — real bugs, fix in Sprint 1 unless noted

| # | Problem | Evidence | Fix |
|---|---|---|---|
| P1-1 | Official time can include a 0.35 s lag-grace wait (final banana on a laggy touch = +350 ms). | Wait at `Speedrun:168`, time taken after it at `:186`. | Stamp `os.clock()` at handler entry; RunGuard's swept check removes the wait entirely. |
| P1-2 | A legit run faster than the guessed minimum is silently thrown away. | `Speedrun:187-190`; `Config:156-157`. | Set `MinRunMs` = dev best × 0.75 per map; on trip, tell the player and log it. |
| P1-3 | Falling off the Hub during a Banana Hunt teleports you to a **random** spawn and keeps the timer — an RNG warp in a "no RNG" mode. In tag it is a free escape. | `Main:85-88`. | Active run → treat as reset. In a round → respawn with 2 s of being taggable-but-highlighted (or count as tagged in Classic). |
| P1-4 | A new PB does not show on the in-world board for 60–120 s (board is re-read while the write is still in flight, then cached). | `Speedrun:216-218`; `Data:203-210`, `:246`. | `SubmitTime` patches the cached board in memory instead of clearing it. |
| P1-5 | In-world leaderboard is created from the rotated pad's CFrame → lies on its side on Hub / Course_0 / Course_3 **⚠ verify**. | `Speedrun:69`. | Builders place a `Leaderboard` part (new contract item); the service only fills the text. |
| P1-6 | Round start: IT can tag on the first tick, and 6 shared spawn pads stack players on top of each other. | `Round:255-296` (immunity cleared `:259`); `Hub.luau:266-268`. | 3 s countdown before tags count (`startsAt` in `RoundState`), spread 12–16 spawns, IT revealed during the countdown. |
| P1-7 | An AFK tagger stalls a Classic round for 150 s; AFK players are paid every round. | No idle logic anywhere in `Round`; pay-everyone at `Round:198-219`. | Track studs moved per participant. IT idle 8 s → IT passes to the nearest runner. Rewards need ≥ 150 studs moved. |
| P1-8 | Banana Bomb has no visible fuse, and exploded players look and move like normal players. | `bombEndsAt` is never sent: `Round:54-60` vs `:123`, `:194`, `:291`; elimination is a flag only `Round:179`. | Add `bombEndsAt` and `eliminated` to `RoundState`; ghost eliminated players (transparency, no tag). |
| P1-9 | Join mid-round = wait up to 173 s (150 + 8 + 15). | Participants fixed at `Round:262-267`; timings `Round:12`. | Mid-round join for Classic / Infection with 3 s immunity; rounds 120 s. |
| P1-10 | One toast slot: "YOU WIN" is overwritten in the same frame by "LEVEL UP"; global "X got infected" spam overwrites your own "YOU'RE IT". | `HUD:90-102`, `:156-158`; `Round:212-215`, `:129`. | Two channels: personal banner + a 4-line kill feed (top right). |
| P1-11 | The tagger gets no feedback and no reward for a tag. | `Round:125-137` notifies the target only; `HUD:181-188`. | `TagEvent` remote to all clients (Section 2); +5 🍌 / +10 XP per tag. |
| P1-12 | **Quests, weekly, and the daily calendar have no UI.** No client listens to `EconomyState`; nothing ever fires `ClaimDaily` / `ClaimQuest`. The wallet number only updates at run finish / round end. The finish payload's `bananas`, `newMedal`, `leveledUp` are ignored. | Remotes created `Main:9-10`; pushed `Economy:103-111`; zero references in `HUD`. Wallet from `Profile` only `HUD:144-146`. Unused fields `Speedrun:210-214` vs `HUD:290-307`. | Sprint 1: HUD reads `bananas` from `EconomyState` and shows earned bananas at finish. Sprint 2: the actual menus. |
| P1-13 | Impossible quests: three templates need eggs, which do not exist. 37% of daily rolls and 1 in 6 weeklies contain one. Tag quests are impossible on a solo server. | `Economy:50-51`, `:59`; no `egg_hatched` emitter anywhere. | Remove the egg templates until Sprint 2; guarantee ≥ 2 solo-completable dailies. |
| P1-14 | Any multiplier under 2× gives **+0** on single bananas (`floor(1 × 1.2) = 1`). VIP +20% and every pet bonus would do nothing in runs. | `Economy:117-120`, called with base 1 at `Speedrun:179`. | Per-player fractional carry: add `base × mult` to a float, pay the integer part, keep the remainder. Fix before pets / VIP. |
| P1-15 | Combo is meaningless: every move adds 1, and the slide cooldown (0.16 s) is shorter than the ground grace (0.6 s), so tapping C on flat ground builds an infinite combo. The server's 0.5 s rate limit also drops the peak value. | `Juice:154-161`; `Config:46`, `:151`; `Main:65`. | Repeating the same move twice in a row refreshes the timer but adds nothing (wall kicks excepted). Client reports the peak once, when the combo ends. |
| P1-16 | Mantle can pop you up through a thin slab: it checks headroom above the *landing* but never the path from your head to it **⚠ verify**. | `Movement:512-554` (only clearance test is `:540`). | One blockcast from the root to the landing spot. |
| P1-17 | Client is not streaming-safe **⚠ verify `Workspace.StreamingEnabled`**. Bananas are hooked once per spawn from whatever is loaded; several lines index `Maps.<id>.Bananas` directly; portals teleport without pre-streaming. | `HUD:222-250`, `:276`, `:329`, `:341`; `Speedrun:126`. | Replace the 70 `Touched` hooks with a per-frame swept distance check over the active map's bananas (also gives the magnet in Section 2). Server calls `RequestStreamAroundAsync` before teleporting. |
| P1-18 | Practice mode is not implemented: checkpoints are built but no script reads them, and "Practice Park" has a ranked board. | `Kit.luau:383-388`, `Course0.luau:20-23`, `FlowLab.luau:80`; `Config:160`. | Sprint 3: checkpoint respawn for unranked practice (bible §4). |
| P1-19 | No rate limits on remotes. A far-away `BananaTouched` parks a thread for 0.35 s and fires a reply each time. | `Speedrun:152-176`; `:134`, `:221`. | One small `allow(player, key, perSecond)` helper in `Main`. |
| P1-20 | Tags are point-sampled at 10 Hz with a 6-stud radius. At 100 studs/s closing speed the effective radius is ≈ 3.3 studs; above ≈ 120 a head-on pass can miss entirely. | `Round:13`, `:139-155`, `:300`. | Run the check on Heartbeat with a segment sweep. Tagger-side claim remote is a Sprint 3 option. |

### P2 — polish and cleanup

- **Shutdown double-save:** `PlayerRemoving` and `BindToClose` both save every player (`Data:272-296`).
- **Round crash leftovers:** a crashed round clears the table but leaves `ItHighlight` / `IsIt` on players (`Round:369-376`). Empty `Spawns` or `PowerupSpawns` throws on `math.random(0)` (`Round:118`, `Powerup:79`, `Main:88`).
- **Powerup in a ranked run:** 100 ms window where a just-started Hub runner is still pickup-eligible (`Powerup:47`, `Round:285-287`).
- **Silent start rejection:** HUD stays on "GO WHEN READY!" with no timer (`Speedrun:142-144`).
- **Jump press detection** is a 0.1 s gap heuristic on `JumpRequest` (`Movement:1046-1057`); a re-press inside 100 ms is lost. Use an Input Action `Pressed` like the other four actions.
- **Air velocity vs. corners:** `airStep` re-applies its stored velocity every frame and only one centre ray protects it (`Movement:697-703`, `:749`), so shoulders can snag on corners **⚠ verify**.
- **Dead code / config:** `Slide.BufferTime` + `slideBufferedAt` (`Config:48`, `Movement:90`, `:260`), `Ice.SlideFriction` / `SlideMaxTime` mirrors (`Config:56-57`), duplicated same-wall test (`Movement:161-170` vs `:473-479`), debug attributes (`Movement:235`, `:268`). A queued slide never expires (`Movement:1137`). Both `_selfTest` functions are never called.
- **First-person polish gaps:** hands clip through walls and never hold the rope — it comes out of the chest (`Juice:314-332`, `Movement:392`). Mantle is an instant 5-stud camera pop (`Movement:547`). The rope and pad squash are invisible to other players (`WorldFX:145-151`).
- **HUD:** key hints show "V / R" on touch and gamepad (`HUD:396-399`); touch button positions are an admitted guess (`Movement:1066`); `itLabel` re-pops on every broadcast (`HUD:185-187`); late joiners wait 3 s for round state (`Round:354`).
- **Audio:** the entire soundscape is five stock `rbxasset://` sounds pitch-shifted (`Juice:68-74`, `HUD:52-55`). No landing, grapple, tag, bomb, UI or music. Legacy `Sound` instead of the Audio API.
- **Calendar:** one missed day resets to day 1 (`Economy:93-97`), and there are two different "streaks" (`Data:101-108` vs the calendar).
- **Design drift to decide, not a bug:** the code forbids kicking the same wall twice (`Config:90`, `Movement:161-170`), but `movement-v4-plan.md` §C and `burg-mechanics.md` §5 #1 both say "no same-wall lockout". Playtest both before building more maps around it.
- **Accepted:** `ComboReport` is spoofable (`Main:62-70`) — it only advances a quest.

---

## 2. Dopamine, Retention & Game-Feel Blueprint

Rule for everything below: **speed is sacred.** Nothing may pause, slow, or cover the centre of the screen during a run. Feedback goes to audio, hands, screen edges, and the HUD rim.

### 2.1 Moment-to-moment (every 1–5 seconds) — ranked by return on effort

| # | Feature | What exactly | Where |
|---|---|---|---|
| 1 | **Instant reset** | R = 1 frame, zero momentum, facing the first banana, auto re-armed, soft whoosh + 80 ms FOV snap, attempt counter. This is the single biggest "one more try" lever. | P0-3. `Movement`, `HUD`, `Speedrun`. |
| 2 | **Live splits** | Server stamps each banana with `tMs`. Client shows a 1.2 s popup under the timer: green `-0.24`, red `+0.10`, gold `BEST SPLIT`. Timer text tints green / red while ahead / behind. For any-order hunts, compare "time at Nth banana". Finish shows `-0.412 vs PB` and the gap to the next medal ("Gold in 1.32 s"). | `Speedrun` (add `tMs`, `prevPbMs`, `pbSplits`, `nextMedal`), `Data` (store ≤ 20 ints per map on PB), `HUD`. |
| 3 | **PB ghost** | Client records its own root position at 15 Hz during a run. On PB it becomes the ghost: a translucent runner with your trail colour, local only, no collision. Sprint 1 keeps it in memory for the session; Sprint 2 persists it (~3 KB per map, own DataStore key, accepted only right after a server-confirmed PB, size-capped). Sprint 4 adds WR and friend ghosts from the server traces of top-10 runs. | New `Ghost.luau` (client). |
| 4 | **Banana pickup** | Magnet: within 9 studs the banana visual flies to you in 0.12 s; collect radius 6, swept so it never misses at speed. Gold burst (one shared emitter, like `sparkPart` in `WorldFX:96-120`). "+1" flies to the wallet, wallet counts up. Pitch climbs a pentatonic scale on the *local* count (currently uses the delayed server count, `HUD:243`). Last banana gets its own sting. Hand swipe. No hitstop. | `HUD` (swept check replaces `Touched`), `WorldFX`, `Juice.onGrab()`. |
| 5 | **Tag impact** | `TagEvent {tagger, target, pos, mode}` to everyone. **Tagger:** hand slap, camera punch + FOV kick, crunchy slap sound, "TAGGED Bob! +5 🍌", burst at the hit point (this burst is the sellable "Tag Explosion" slot). **Target:** red edge flash, "YOU'RE IT" slam, heartbeat starts, gamepad rumble. **Everyone else:** kill-feed line + 3D sound + burst. | `Round`, `HUD`, `Juice.onTag(role)`. |
| 6 | **Real audio** | ~25 sounds on the Audio API: footsteps by speed, landing thump scaled by fall speed, slide scrape loop, wall-kick thwack (keep the rising pitch, `Juice:99-101`), grapple zip + release, wind loop that rises above 32 studs/s, pickup ladder, PB fanfare, medal stamps, tag slap, bomb tick, UI clicks. Two music loops (hub, run) + a tag "last 30 seconds" layer. Source from the Roblox Creator Store or own uploads. | New `Sfx.luau`; replaces `makeSound` in `Juice:61-79` and `ping` in `HUD:52-59`. |
| 7 | **Combo heat** | After P1-15 makes combo honest: tiers at 5 / 10 / 15 / 20. Each tier heats the hands (colour → neon glow), tints the speed lines, adds a hand trail, and raises the move-sound pitch. Dropping a 10+ combo plays a soft "aww". Callouts at tier-up: NICE → SPICY → BANANAS!! | `Juice.setHeat`, `HUD:161-170`. |
| 8 | **Callouts** (rim of the screen, never centre) | **SPEED DEMON** — 80+ studs/s held 1 s. **CLUTCH SAVE** — wall kick or grapple while falling > 100 studs/s below the lowest deck. **JUKED!** — the server sees IT within 8 studs and you are still free 1 s later (+2 🍌; cheap to compute in `tagTick`). **PERFECT START** — off the pad inside 0.2 s with a slide. | `Juice`, `HUD`, `Round`. |
| 9 | **Finish sequence** (≤ 2.5 s, R skips it) | Time slam → delta vs PB → medal stamp → bananas count up → XP bar fills → "#14 global · #2 friends" → `[R] retry`. | `HUD:290-307`. |
| 10 | **Hands that act** | Hands hold the grapple rope, slap on tag, swipe on pickup, brace on landing. Shrink and pull them closer to stop wall clipping. | `Juice:286-333`, rope origin `Movement:392`. |

### 2.2 Tag mode polish

**For every mode**
- **Start:** 3-2-1 with an "IT is…" avatar roulette. No tags during the countdown.
- **Reading the tagger:** keep the Highlight; add a red-orange trail on IT, a **proximity heartbeat** for runners (louder and faster under 60 studs, with a red pulse on the screen edge pointing at IT), and a warm screen-edge vignette for whoever is IT.
- **Anti-frustration for IT:** after 10 s without a tag, an edge arrow points to the nearest runner. After 15 s, a small visible "IT rage" speed bump (a tunable; read by `Movement` the same way power-ups are).
- **Tag-back:** 2.0 s immunity shown as a bubble on the ex-tagger (now 1.5 s and invisible, `Round:13`, `:126`); the new IT cannot tag for 0.75 s.
- **Rewards during the round:** per tag, per JUKED, and a +2 🍌 survival tick every 10 s. Constant drip beats one lump at the end.
- **Results:** teleport the top 3 onto a `Podium` in the Hub for 6 s with confetti and an emote slot. Hand out MVP cards — Most Tags, Longest Survivor, Top Speed, Most Jukes (+15 🍌 each) — so most players win *something*.
- **Vote:** the intermission offers 3 cards (mode + modifier) instead of a silent random pick (`Round:256`, `:283`). "Pure skill" vs "Power-ups" is one of the modifiers.

**Per mode**
- **Classic:** score = seconds not IT, shown live. Right now everyone who was never IT ties as a winner (`Round:223-235`).
- **Infection:** survivors glow for the last 30 s (ends hiding stalemates); "LAST ONE STANDING" sting and spotlight.
- **Banana Bomb:** a banana bomb on the holder's head with a visible fuse and a tick that speeds up; fuse shortens each explosion (20 → 17 → 14 s); big cosmetic ragdoll launch and distance-scaled shake; exploded players become ghosts.

**Two new modes (both are small on top of a table-driven `RoundService`)**
- **Freeze Tag** — taggers freeze runners into ice cubes; a free teammate touching the cube shatters it. Co-op rescues are what friend groups clip and share. Server anchors the frozen root.
- **Rising Jam** (floor-is-lava as a *modifier*, usable with any mode) — one neon jam plane rises through the map's layers; touching it tags or eliminates you. Forces vertical play, needs no new movement code, and fits the banana fiction.

### 2.3 Meta loop and non-P2W monetization

**The fairness line (write it on the store page):** inside a timed run or a tag round, money buys only looks. Pets, passes and boosts change banana *income* and nothing else. Cap the total income multiplier (suggest ×3.5).

**What bananas buy**

| Line | Why kids want it | Notes |
|---|---|---|
| **Hand skins** | You stare at your hands all game. Biggest cosmetic surface we have. | `Juice:262-282` is two parts + an outline: a skin is colour, material, mesh, outline colour, optional particles / trail. Tiers: recolours 300–600, patterns 1,500, animated 5,000, legendary (hand trail + custom slap) 15,000 or egg-only. Mirror a glove on the 3P character so others see it. |
| **Trails** | Shown in tag, and your **ghost wears your trail** when friends race it. | Slot already in the profile (`Data:17`). |
| **Tag Explosions** | Plays on everyone's screen when *you* tag. | Confetti, banana splat, ice shatter, pixel burst. |
| **Pets (eggs)** | Collection + income engine. | Sky Egg 250, Crystal Egg 1,000 (bible §7). Rarity odds as in the bible, shown in the UI. **Pity:** Epic+ guaranteed within 40 hatches, Legendary+ within 150. Duplicates fuse 3 → 1 shiny. Income bonus only. |
| **Titles / emotes** | Status. | Mostly earned: medals, weekly rank, "WR Holder". Emotes play on the podium. |

**Come-back-tomorrow systems**
- **Daily calendar** — server side exists. Add one free streak-save per week instead of the hard reset.
- **3 quests + 1 weekly** — server side exists. Add one free reroll per day.
- **Playtime chests** at 5 / 10 / 20 / 30 / 45 / 60 minutes, reset daily. The 20-minute one is a free spin wheel. This delivers the bible's "something to open every ~5 minutes".
- **Leaderboards:** global top 100, friends, this server, and a **weekly board that resets** (the reset is what gives non-WR players a reason to grind). Weekly top 10 / top 100 earn titles and bananas.
- **First session:** first finish → free egg → hatch. Starter Pack offer after the first medal.

**Game passes** (prices are starting points)

| Pass | R$ | Contents |
|---|---|---|
| VIP | 399 | +20% bananas, gold name + chat tag, golden hands + trail, VIP cloud lounge |
| 2× Bananas | 299 | Adds +100% (multipliers add, then cap) |
| Hand Studio | 249 | Colour picker + 6 patterns for your hands. Colours only, so no moderation risk |
| Triple Hatch | 349 | Hatch 3 at once + auto-hatch |
| +2 Pet Slots | 199 | 3 → 5 equipped (bible §7) |
| Trail & Jukebox Pack | 199 | 5 trails + pick the hub track from a **curated** list. Do not ship a free-text audio-ID radio (licensing and moderation risk) |

**Private servers:** make them free and give the owner the controls (pick mode, modifiers, map; kick; free-roam practice). Friend groups are the growth engine; do not put a pass in front of them.

**Developer products (social — the buyer's name goes on everyone's screen)**

| Product | R$ | Effect |
|---|---|---|
| Banana Rain | 49 | 60 s banana shower in the Hub for everyone (capped per player) |
| Power-up Party | 39 | Next round has power-ups on max, "sponsored by ‹name›" |
| Server 2× Luck | 99 | 15 minutes of doubled hatch luck for the server |
| Starter Pack (once) | 99 | 2,000 🍌 + rare hand skin + 1 egg |
| Banana bundles | 49 / 199 / 799 | Skip the grind |
| Sky Pass Premium | per season | Premium track (profile fields already exist, `Data:20`) |

**Compliance, non-negotiable:** Robux eggs and paid luck need the PolicyService paid-random-items check, published odds, and a direct-buy alternative. `ProcessReceipt` returns `PurchaseGranted` only after the save that contains the receipt has succeeded (`Data.RecordReceipt` exists at `Data:186-195` but nothing calls it yet). Call `get_best_practices` for the current rules before writing any of it.

---

## 3. Map & Content Roadmap

### 3.1 Where the maps stand

| Map | Built by | State | Verdict |
|---|---|---|---|
| `Course_3` Flow Lab | `maps/FlowLab.luau` on Kit | Compact (~165 × 165), 4 layers, 12 bananas, designed as a loop for trials *and* tag | **The template.** Tag-enable it first — cheapest new tag map we can get. |
| `Hub` Sky Village | `maps/Hub.luau`, its own copy of the kit (`Kit.luau:4`) | ~270 × 230 studs, y −5 to 48, 20 bananas. Hunt pad and four portals sit in the chase lanes | **Fix, don't rebuild.** |
| `Course_0` Practice Park | `maps/Course0.luau` on Kit | Linear tutorial, 8 stations, checkpoints built but unused | Keep as the tutorial. Wire checkpoints, take it off the ranked boards. |
| `Course_1`, `Course_2` | Legacy `BuildMaps.luau` | Straight strips 584 and 676 studs long, pre-Kit, pre-art-bible neon palette. They break rules 2, 5, 7 and 11 of the 15-rule list — one path, no loops, cannot host tag | **Rebuild both.** Then delete their sections (and the stale Hub section) from `BuildMaps.luau`. |

### 3.2 Order of work

1. **Hub fix-up.** Move the hunt `Start` and all portals to a side "Launch Deck" (solves the physical half of P0-1). Add: return pad target, `Podium`, a `Leaderboard` wall, shop + egg pedestals, 12–16 spread spawns, a `Facing` attribute on `Start`. Migrate onto `Kit.luau`.
2. **Flow Lab → tag-enabled.** Add `Spawns` + `PowerupSpawns`. `RoundService` needs a `currentMap` — today it hard-codes the Hub (`Round:110-121`, `Powerup:68`, `Main:79`).
3. **Rebuild `Course_1`**, then **`Course_2`**, as arenas (below).
4. **Two new maps.**

From here on **every map is both a tag arena and a time trial**: one compact model with `Start`, `Bananas` (10–12, any order), `Spawns`, `PowerupSpawns`, `Leaderboard`, and attributes `MapVersion`, `LightingPreset`, `Facing`. `WorldFX` reads `LightingPreset` instead of its hard-coded table (`WorldFX:36`).

### 3.3 Four themed maps (plus one stretch)

The study of other games gave us *principles* (the 15 rules). The themes, names, props and layouts below are ours and come from our own fiction — floating Skylands kept up by golden bananas. Do not reproduce any other game's map layouts, signature props, or names.

| Map | Slot | Play feel | Signature pieces (all supported by today's movement code) |
|---|---|---|---|
| **Windmill Terraces** | `Course_1` rebuild — beginner | Dense arcade rhythm; a move every 1–2 s; cross in ~6 s | Stacked grass terraces around a turning windmill landmark, bounce pads chained roof to roof, two 1-second archways, a void-edge pad ring as the risky fast line |
| **Twilight Grove** | `Course_2` rebuild — hard | Landmark adventure, most vertical | Giant hollow trunks as wall-kick chimneys (8–11 studs wide), lantern rope bridges, firefly grapple points, vine monkey bars, a sunken pond with pad exits. Uses the existing TWILIGHT preset (`WorldFX:26-35`) |
| **Glacier Bowl** | new | Momentum surf; long carving lines | A Skyland that drifted too high and froze: ice chutes into angled pads, a crevasse to kick up, one fast downhill ice tunnel that launches you out. `Kit.iceRamp` and `Config.Ice` already exist and are barely used |
| **Jam Works** | new | Tight industrial parkour, tag-first | A banana-jam cannery airship: conveyor slides, crane-hook grapples, piston walls, jam vats. Home map of the **Rising Jam** modifier |
| *Starlight Rails* | stretch, post-launch | Precision over a void | The bible's Candy Galaxy theme: ribbon rails and ring platforms linked by monkey bars and grapples |

### 3.4 Process for each map (applies the 15 rules)

1. **Greybox with Kit only.** Scale: 1 ch ≈ 5.5 studs → walkways 11–19 studs wide, chimneys 8–11, layers 18 apart, under 400 parts.
2. **Rule 15 loop test** with zero art. If looping the greybox for 30 seconds is not already fun, fix spacing before decorating.
3. **Contract check.** Add `Kit.validate(map)`: asserts `Start`, bananas `B1..Bn` with no gaps, ≥ 6 spawns, `Leaderboard`, part budget. One assert-based self-check; catches broken maps before a publish.
4. **Calibrate from a recorded dev-best run:** Rainbow = best × 1.05, Gold × 1.2, Silver × 1.5, Bronze × 2.2, `MinRunMs` = best × 0.75. Bump `MapVersion` so old times drop off the board.
5. **Small Kit additions:** `Kit.spawns` (ring), `Kit.leaderboard`, `Kit.returnPad`, `Kit.arch`, `Kit.chimney`.

---

## 4. Phased Execution Plan

Model roles follow the project's standing rule: **Opus 5.5 at high**, **Astra at high or medium (never xhigh)**, **Neon at medium only**. Every sprint starts with `list_roblox_skills` + `get_best_practices`.

### Sprint 1 — P0 fixes + core dopamine + first-person juice

Two lanes with **no shared files**, joined by the frozen contract below. Hand Lane A to Opus 5.5 (high) now.

**Remote / attribute contract for Sprint 1 (frozen)**

| Name | Dir | Payload |
|---|---|---|
| `SpeedrunEvent` `started` | S→C | `mapId, total, startAt, runId, pbMs?, pbSplits?` |
| `SpeedrunEvent` `banana` | S→C | `name, count, total, tMs, runId` |
| `SpeedrunEvent` `rejected` | S→C | `name, runId` |
| `SpeedrunEvent` `finished` | S→C | existing fields + `prevPbMs?, nextMedal? = {name, ms}, runId` |
| `SpeedrunEvent` `cancelled` | S→C | `mapId, runId?, reason?` (`"reset" \| "in_round" \| "too_fast" \| "sync" \| "speed"`) |
| `SpeedrunReset` | C→S | — (server cancels the run only; **client teleports itself**) |
| `ReturnToHub` *(new)* | C→S | — |
| `RoundState` | S→C | existing + `startsAt, bombEndsAt?, participants = {userId}, eliminated = {userId}` |
| `TagEvent` *(new)* | S→all | `tagger, target, pos, mode` |
| `Notify` | S→C | existing + `feed: boolean?` (true = kill feed) |
| Player attr `InRound` | server | bool, replicated |
| Player attr `InCourse` | server | location only; never set for Hub hunts |
| Player attr `RunMap` | client-local | set by `HUD` (armed or running map), read by `Movement` for R |

**Lane B — server (Astra, high).** Files: `DataService.luau`, `EconomyService.luau`, `SpeedrunService.luau`, `RoundService.luau`, `PowerupService.luau`, `Main.server.luau`, `Config.luau` (add `MapVersion`, `Admins`), new `ServerScriptService/RunGuard.luau`.
1. P0-6 session lock, same-server rejoin wait, kick on load failure; call both `_selfTest`s in Studio at boot.
2. P0-1 server half: `InCourse` split, `InRound`, `ReturnToHub`, start rejected during a round.
3. P0-5 RunGuard: sampler, swept pickup (radius 9), banana-to-banana speed, receive-time stamping (P1-1), `RemoveTime` + `boardBan`, versioned board keys.
4. P0-4 payout rules: 120 s per-banana cooldown, daily finish cap.
5. P0-3 server half: no server teleport on reset, portals use `CFrame.new`, speed gate on start.
6. Splits: `tMs`, `pbSplits` in the profile, `prevPbMs`, `nextMedal`.
7. Round fixes: P1-6 countdown, P1-7 AFK, P1-8 fields, P1-11 `TagEvent` + per-tag reward, Heartbeat swept tag check (P1-20), crash cleanup.
8. P1-3 void rule, P1-4 board patch, P1-13 quest pool, P1-14 fractional carry, P1-19 rate limiter, P1-2 `MinRunMs` messaging.

**Lane A — client (Opus 5.5, high).** Files: `Movement.client.luau`, `Juice.luau`, `HUD.client.luau`, `WorldFX.client.luau`, new `StarterPlayerScripts/Ghost.luau`, new `StarterPlayerScripts/Sfx.luau`.
1. P0-2 grapple release state fix.
2. P0-3 `resetMomentum(s)` + instant client reset facing `Start`'s `Facing`; clear run state on R without waiting for the server; ignore events with a stale `runId`.
3. P0-1 client half: do not arm while `InRound`; "Hub" button.
4. Swept banana collection + magnet + burst + "+1" + wallet count-up from `EconomyState` (P1-12, P1-17).
5. Live splits popup, timer tint, new finish sequence (§2.1 #2, #9).
6. PB ghost, session memory only (§2.1 #3).
7. `Sfx.luau` on the Audio API with the full sound list; wind loop; landing thump (§2.1 #6).
8. Tag feedback from `TagEvent`: slap, flash, heartbeat, kill feed; two-channel toasts (P1-10); bomb fuse HUD; countdown.
9. Honest combo (P1-15) + heat tiers + the four callouts.
10. Hands: hold the rope, slap, swipe; mantle blockcast (P1-16).

**Done when (Studio checks):**
- Grapple, press R mid-swing → you can walk immediately.
- Hit 90 studs/s, press R 30 studs from the pad → speed 0, upright, facing the course, armed within one frame.
- Run across the Hub pad during a round → still in the round; after a finished hunt you are in the next round.
- A script that teleports to every banana → run cancelled with `reason="sync"`, no bananas, no board entry.
- Grab two bananas, R, repeat for a minute → wallet moves by 2, not 40.
- Two test clients: A tags B → both see and hear it; kill feed updates.
- Second run on a map shows green / red splits and the ghost.
- `RunGuard` and the lock transforms pass their self-tests.

### Sprint 2 — Playable meta loop

**Server (Astra, high):** new `Shared/Catalog.luau` (items: id, kind, rarity, price, visuals); new `ShopService.luau` (buy, equip, hatch with pity, playtime chests, quest reroll); `DataService` schema v3 (`hands`, `equippedHand`, `tagFx`, `titles`, `pity`, `playtime`, `settings`; reuse existing `skins` / `trails` / `pets` / `index`); set the multiplier provider (pets + passes, capped); ghost persistence; equipped cosmetics replicated as player attributes; PolicyService gate.
**Client (Opus 5.5, high):** new `Menus.client.luau` (shop, inventory, quests + claim, calendar, playtime chests — the first UI for remotes that have existed since v1); new `Hatch.client.luau` (egg shake → crack → rarity reveal, server shout on Legendary+); `Juice.setHandSkin`; trail and pet rendering for all players; egg pedestals; first-session flow (first finish → free egg).
**Neon (medium):** UI visual spec and screenshot reviews; icons for hand skins, eggs, pets.

### Sprint 3 — Tag modes polish + rebuilt maps

**Tag (Opus 5.5, high):** `RoundService` goes table-driven (one definition per mode: start, on-tag, is-over, winners) with `currentMap` rotation; vote cards; podium + MVP cards; mid-round join (P1-9); Freeze Tag; Rising Jam modifier; IT trail, proximity heartbeat, IT arrow, tag-back bubble; Infection and Bomb upgrades from §2.2; checkpoints for practice (P1-18).
**Maps (Opus 5.5, high, in Studio; Neon medium for art review):** Kit additions + `Kit.validate`; Hub fix-up and Kit migration; Flow Lab tag-enable; Windmill Terraces; Twilight Grove; Glacier Bowl; medal calibration and `MapVersion` bumps; retire legacy sections of `BuildMaps.luau`.

### Sprint 4 — Launch polish & monetization

**Astra (high):** new `PurchaseService.luau` — `ProcessReceipt` with save-then-grant, game-pass ownership cache, dev products, the three server-wide events, Starter Pack, gifting; weekly boards; analytics funnel (joined → first slide → first banana → first finish → first round → day-2 return); live-tunable prices, odds and medal times.
**Opus 5.5 (high):** leaderboard UI (global / friends / weekly / server); WR + friend ghosts; Hall of Records statues; settings menu (FOV kick, roll, speed lines, volumes, ghost); Jam Works map; Server Authority evaluation.
**QA (Astra, medium):** phones, tablets and gamepad with the device simulator (touch layout, key hints, rumble); network simulator at 150 ms + 2% loss for pickups and tags; performance profile on a low-end phone; store icon, thumbnails, and the fairness line on the store page.
