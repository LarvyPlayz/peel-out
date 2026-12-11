# PEEL OUT — Launch checklist (Ship Producer, 2026-12-11)

**Checkpoint (batch 1 in Studio, place version 152):** menus (Play / Quests+Daily / Shop / Settings), ShopService (one ProcessReceipt, passes, bundles, trails, eggs, pets, PolicyService), onboarding hints, music, badges, analytics, lifetime-XP board, pet followers + hatch reveal, ghost toggle. Play on a Galaxy A06 viewport: all self-tests pass (incl. MoveMath / RideMath), GO teleports to a course, daily claim pays, shop + quests render, pets follow, hatch reveal plays. Shots: `docs/ship/shots/`. Open: hatch card clips at the bottom on short phones; menu bar edge vs thumbstick on short phones; ids 0 everywhere until the owner creates products / badges.

Scope: everything that is NOT maps, art or rides (those are Fable's Kite Run 2.0 run).
Status: **done** / **partial** / **missing**. Priority: **P0** can't launch without it · **P1** launch week · **P2** later.
Owner-only items are marked **[OWNER]**.

## Audit baseline (read from code + live Studio, 2026-12-11)
- Spawn: the old **Hub** is the real spawn (4 SpawnLocations in `Maps.Hub.Spawns`). Lobby2 (Peelhaven) and KiteRun are NOT linked (by design, Fable's work).
- Runnable courses (Start + Bananas): Course_0 (10), Course_1 (12), Course_2 (15), Course_3 (12), Hub Banana Hunt (20). KiteRun has no `Start` / `Bananas` yet (being rebuilt by Fable).
- Server systems already solid: DataService (session lock, 3× retry with backoff, v1→v2 migration via defaults, `u_<UserId>` keys, receipts ledger, autosave 120 s, BindToClose), EconomyService (bananas, multiplier hook, 3 daily + weekly quests, 7-day calendar, streak), SpeedrunService (server-timed, RunGuard anti-cheat, medals, PB OrderedDataStores, in-world boards, daily payout cap), RoundService (tag, currently `TagEnabled = false`), PowerupService.
- Input: Movement already uses the **Input Action System** (InputContext/InputAction/InputBinding: Slide C/LCtrl/ButtonB, Grapple E/ButtonX, Reset R/DPadUp, Camera V) with touch buttons shown on `PreferredInput == Touch`; Rides use their own Jump context. Untested on a device.
- Missing entirely: MarketplaceService / ProcessReceipt / game passes / shop, PolicyService, pets/eggs, cosmetics equip, badges, AnalyticsService, settings menu, music, quest/daily UI (server exists but HUD only shows the wallet), course-select menu, onboarding hints.

## Core and playability
| Item | Status | Pri | Notes / owner of the fix |
|---|---|---|---|
| New player spawn → Hub, portals to Course_0…3 | done | P0 | Hub portals (`Portal_*`) teleport to each Start |
| One-tap **course select** (Play menu: every course + Hub hunt, PB, medal, Go) | done (v152) | P0 | Ship: `Menu.client` + server `GoToCourse` remote; no map edits needed. Phones can't find portals fast |
| Kite Run as a real course (Start pad, Bananas folder, Finish, medals, MinRunMs, MapVersion, board) | missing | P1 | Code is generic: any `Maps/<id>` with `Start` + `Bananas` is a course. Needs Fable's geometry + measured times → logged in `decisions.md`. Ship adds the Config rows + menu entry when Fable's Start exists |
| Restart / respawn speed (one-action restart, falls recoverable) | done | P0 | R / DPadUp / RESET button = instant local reset; void fall → Hub/Start in ≤ 0.25 s. Research #4: verify on a phone; Play cards show the restart input per device |
| Times + own-best ghost (optional, toggleable) | partial | P0 | PB, splits, medal + next-medal target already on the finish screen; `Ghost.luau` own-PB ghost exists (session memory only). Ship added the **Show ghost** toggle (attribute `SetGhost`, Settings menu). Persisted ghosts = P2 |
| Checkpoints (Practice mode) | missing | P2 | Bible §4 Practice mode; Ranked (no checkpoints) is what ships |
| First-time onboarding hints (each move + each ride) | done (v152) | P0 | Ship: `Onboarding.client`, device-correct prompts via PreferredInput, saved in `profile.hints` |
| Settings menu (FOV, camera 1P/3P, music, SFX, reduced motion, ghost) | done (v152; panel not screenshotted) | P0 | Ship: in `Menu.client`; reduced motion = runtime Config.Camera overrides (Juice untouched); saved in `profile.settings` |
| SFX coverage | partial | P1 | SFX volume setting built; `Sfx.luau` uses the 11 built-in rbxasset sounds only (legacy `Sound`) |
| Music | built (disk; owner auditions 2 APM tracks) | P1 | Ship: Audio API (AudioPlayer → AudioDeviceOutput), volume from settings |

## Research folded in (docs/research/parkour-games.md, 2026-12-11)
- Players hate "a mistake eats more practice than it teaches" (stalling restart, whole-run loss) → instant restart stays P0 and is shown on every Play card.
- "Finish you only recognise after arrival" → course finish must be readable: ask Fable for a visible finish marker on Kite Run (logged with the link request).
- Touch awkwardness + camera realignment → device pass on a low-end phone is P0, not P1.
- Retention = a reason to rerun a short section: PB + next-medal target + ghost one step away (P0 menu work); medals / clean-chain challenges as prestige, never pay-to-win (kept: nothing purchasable touches movement).

## Mobile and gamepad
| Item | Status | Pri | Notes |
|---|---|---|---|
| Moves on touch (jump, slide, grab, reset, cam buttons) | partial | P0 | Built on IAS + touch buttons; **untested** → Device Simulator pass |
| Moves on gamepad | partial | P0 | Bindings exist (A/B/X/DPadUp); camera toggle has no gamepad key; untested |
| Rides on touch/gamepad: auto-catch + ONE deliberate release | partial | P0 | Jump action bound Space/ButtonA + JumpRequest on touch; Pinwheel/Glide untested. Research #6: test jump-release while steering + looking, a jump held through the catch, low frame rate, camera facing after recovery — on the low-end phone profile (Galaxy A06) |
| Menus usable on touch + gamepad (big buttons, selection) | partial (phone layout checked; gamepad nav untested) | P0 | Ship: new menus sized ≥ 44 px, GuiService selection for gamepad |
| `Workspace.PlayerScriptsUseInputActionSystem` = Enabled | unknown | P1 | **[OWNER]** scripts can't read/set it; check in Studio properties |

## Progression and retention
| Item | Status | Pri | Notes |
|---|---|---|---|
| XP + levels | done | P0 | XP bar on HUD |
| Daily login calendar (7 days) + streak | done (v152) | P0 | Server done; **no claim UI** → Ship: Quests/Daily panel |
| Daily + weekly quests | done (v152) | P0 | Server done; **no UI** → same panel |
| Per-course leaderboards (PB, in-world board) | done | P0 | `PB_<map>_v<n>` OrderedDataStores |
| Player-list Global/Friends leaderboard | built (disk; `Board_LifetimeXP_v1`) | P1 | leaderstats Level + Bananas exist. Ship writes one OrderedDataStore score per player; **[OWNER]** registers it in Creator Hub → "Active leaderboard" |
| Badges (first finish, each medal, Rainbow, streak 7) | built (disk; ids 0 until owner creates 9) | P1 | Ship: config-driven `BadgeService` with placeholder IDs; **[OWNER]** creates badges |
| Sky Pass season | missing | P2 | profile.pass exists |

## Economy and monetization (game-bible §7–§9)
| Item | Status | Pri | Notes |
|---|---|---|---|
| Central idempotent `ProcessReceipt` (NotProcessedYet unless granted + saved) | done (v152; self-tested, Producer-reviewed) | P0 | Ship: `ShopService`; receipts ledger already in DataService |
| Game passes: VIP, 2× Bananas, +2 Pet Slots | missing | P0 | Ship: config-driven, placeholder IDs, multiplier via `EconomyService.SetMultiplierProvider` |
| Dev products: banana bundles | missing | P0 | Ship: placeholder IDs |
| Shop UI (passes, bundles, cosmetics) | done (v152) | P0 | Ship: in `Menu.client` |
| Cosmetic trails (banana-bought, equip) | missing | P1 | Ship: Trail on the character, never affects movement |
| Pets / Sky Eggs (odds shown, PolicyService gate, direct-buy alternative, banana-income only) | missing | P1 | Needs pet models (art) — server + odds + gate can ship first, behind a Config flag |
| Nothing purchasable affects movement | done | P0 | Kept: only banana income + cosmetics; asserted in ShopService self-test |
| Prices approved | proposed | P0 | **[OWNER]** approve `docs/ship/prices.md` (GPT sol: passes 399/299/149 R$, bundles 25–199 R$, Sky Egg 250 bananas, pet bonus cap +100% → max 4.8× income) |
| Paid boosts kept out of rankings | in progress | P0 | Bought bananas don't raise lifetime stat; player-list board scores lifetime XP. Known leftover: leaderstats "Bananas" (Here tab) still shows lifetime bananas incl. pass multipliers |
| Analytics (economy, funnel, custom) | built (disk) | P1 | Ship: AnalyticsService economy/funnel events (rbx-instrument-analytics) |

## Data safety
| Item | Status | Pri | Notes |
|---|---|---|---|
| Session locking | done | P0 | lock {job,t}, TTL 300, kick on steal |
| Retries / backoff | done | P0 | 3 tries, 1 s / 2 s |
| Schema migration | done | P0 | v1→v2 + fillDefaults for new fields |
| User IDs in keys (RTBF) | done | P0 | `u_<UserId>` with userIds passed; **[OWNER]** register template `u_{UserId}` in Data Stores Manager → RTBF |
| Receipts ledger trimmed to 200 | done | P0 | |

## Polish
| Item | Status | Pri | Notes |
|---|---|---|---|
| HUD rims (timer, splits, wallet, XP, feed) | done | P0 | centre kept clear during runs |
| Menus in the art style (soft world, loud gameplay; gold = collectibles only) | missing | P0 | Ship: cream/lavender panels, cyan for "grab/go", pink for teleport; gold ONLY for the banana count |
| Phone performance | unknown | P1 | Measure after Fable's art lands (rbx-perf-profiling) |

## Publish (owner only)
| Item | Status | Pri |
|---|---|---|
| Icon 512×512, 3+ thumbnails | missing | P0 [OWNER] |
| Description + genre | missing | P0 [OWNER] |
| Maturity / content questionnaire (declare paid random items if eggs ship) | missing | P0 [OWNER] |
| Create passes/products in Creator Hub, paste IDs into `Config.Shop` | missing | P0 [OWNER] |
| Create badges, paste IDs into `Config.Badges` | missing | P1 [OWNER] |
| Enable API access for DataStores in Game Settings → Security | check | P0 [OWNER] |
| Register Active leaderboard + RTBF template | missing | P1 [OWNER] |
