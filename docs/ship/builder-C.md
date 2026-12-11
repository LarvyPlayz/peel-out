# Ship Builder C: onboarding, audio, badges, analytics, player-list board (2026-12-11)

## Files
| File | What |
|---|---|
| `src/ServerScriptService/ProgressService.luau` (new) | `Init(remotes)` makes `HintState` / `HintSeen`; badges; board score; analytics; `_selfTest()` |
| `src/StarterPlayer/StarterPlayerScripts/Onboarding.client.luau` (new) | hint cards, triggers, device-correct input names |
| `src/StarterPlayer/StarterPlayerScripts/Music.client.luau` (new) | Audio API lobby/run music with crossfade |
| `src/StarterPlayer/StarterPlayerScripts/Sfx.luau` (edited) | every Sound now plays through SoundGroup `PeelSfx`, Volume = attribute `SetSfxVolume` (default 1), live. Public API unchanged |
| `src/ServerScriptService/EconomyService.luau` (edited) | only `EconomyService.Changed` (BindableEvent) fired from `Grant` and `Spend`: (player, +granted / -cost, source / reason, balance after) |
| `docs/ship/config-append-C.luau` | `Config.Badges`, `Config.Music`, `Config.Leaderboard`, `Config.Hints` |

## Producer integration (Main.server.luau)
```lua
local ProgressService = require(script.Parent.ProgressService)
-- self-test table:  ProgressService = ProgressService._selfTest,
ProgressService.Init(remotes) -- after EconomyService.Init / SpeedrunService.Init
```
Append `config-append-C.luau` to Config first (ProgressService asserts it is there).

## Hints
Card: cream panel, plum text, left rim (above the control hint on keyboard/gamepad; mid-left above the thumbstick on touch), 4 s, one at a time, queued, soft `click` cue. Reduced motion (`SetReducedMotion`) = no slide/bounce. Text re-renders when PreferredInput changes. Hidden during a live timed run (except reset). Seen = `profile.hints[id]`.

| id | Trigger | Keyboard | Gamepad | Touch |
|---|---|---|---|---|
| sprint | first spawn | Hold Shift while moving to sprint | Push the left stick (you always sprint) to sprint | Drag the thumbstick (you always sprint) to sprint |
| jump | first spawn | Press Space to jump | Press A to jump | Press the jump button to jump |
| slide | first spawn | Hold C while running to slide | Hold B ... | Hold SLIDE ... |
| wallkick | airborne with a collidable wall within 3.5 studs | In the air by a wall? Press Space to kick off it | ... A ... | ... the jump button ... |
| grapple | `GrapplePoint` within 40 studs + on screen | Hold E near a ringed point to swing, let go to fling | X | GRAB |
| bounce | `BouncePad` | Land on a bounce pad to launch up | same | same |
| hoop | `LaunchHoop` | Fly through a hoop for a big boost | same | same |
| bar | `MonkeyBar` | Fly into monkey bars to hop across | same | same |
| zip (Kite Line) | `ZipLine` | Jump onto the line to ride it, Space to let go | A | the jump button |
| rail (Peel Rail) | `GrindRail` | Land on the rail to grind, Space to hop off | A | the jump button |
| pole (Ribbon Post) | `SwingPole` | Jump into the ring to swing round, Space to fling off | A | the jump button |
| wheel (Pinwheel) | `SwingWheel` | Fly into it moving forward to spin, Space to let go | A | the jump button |
| kite (Glide Kite) | `GlideKite` | Jump into the bar at speed to glide, Space to drop | A | the jump button |
| reset | first run start (SpeedrunEvent `started`) | Messed up? Press R to restart the run instantly | D-pad Up | RESET |

Proximity hints never trigger during a run. Copy lives in `Config.Hints.List` (tokens `{jump} {slide} {grapple} {reset} {sprint}`).

## Badges the owner creates (Creator Hub -> the game -> Badges), paste ids into `Config.Badges.Ids`
| Config key | Name | Description |
|---|---|---|
| Welcome | Welcome to PEEL OUT | Joined the game for the first time |
| FirstFinish | First Finish | Finished your first run |
| Bronze | Bronze Peeler | Earned a Bronze medal on any course |
| Silver | Silver Peeler | Earned a Silver medal on any course |
| Gold | Gold Peeler | Earned a Gold medal on any course |
| Rainbow | Rainbow Peeler | Earned a Rainbow medal on any course |
| AllCourses | Course Collector | Finished every course |
| Streak7 | Week Streak | Played 7 days in a row |
| Level10 | Level 10 | Reached level 10 |

Id 0 = skipped. Awarded once (pcall `AwardBadgeAsync`, recorded in `profile.badges`), checked on join, after every finish and every 120 s. A better medal also awards the lower ones. `AllCourses` = `Config.Badges.AllCourses` (add KiteRun when it ships).

## Player-list leaderboard
OrderedDataStore **`Board_LifetimeXP_v1`**, key `tostring(UserId)`, value = lifetime XP (XP of every completed level + current xp; pay-proof, unlike bananas). Written on join (default row), every 120 s if changed, and on leave, in pcall. **[OWNER]** Creator Hub -> Leaderboards -> register `Board_LifetimeXP_v1` as the Active leaderboard (published game only). leaderstats (Here tab) is unchanged in Main.

## Analytics (server, AnalyticsService)
- Economy, currency `Bananas`: Source on every `Grant` (transactionType `IAP` for source `purchase`, `TimedReward` for `daily`, else `Gameplay`; itemSku = source), Sink on every `Spend` (`Shop`, itemSku = reason). endingBalance = balance after.
  **Gap:** quest claims and the daily calendar call `DataService.AddBananas` directly (not Grant), so they log nothing. Fix later by routing them through `Grant(..., "quest" / "daily")` (both already skip the multiplier).
- Onboarding funnel: 1 Player Joined, 2 First Course Start (client HintSeen "reset" + server `IsRunning` check), 3 First Finish, 4 First Medal. Progress in `profile.stats.ftue`; players with level > 1 or bananas earned are treated as already onboarded.
- Custom `CourseFinished`, value = seconds, fields `Map - <id>`, `Medal - <name|None>`, `PB - Yes|No`.
- Budget: 1 currency, 1 funnel (onboarding), 1 custom event name.

## Music (Config.Music)
| Slot | Asset id | Title | Licence |
|---|---|---|---|
| Lobby | 1841083941 | Fun Times | APMOfficial (Roblox-licensed APM library, free on Creator Store). Mood not auditioned |
| Run | 1842314760 | All the Good Times (a) | APMOfficial, "warm, optimistic activity", 121 s |

**TODO owner:** audition both in Studio (Toolbox -> Audio) and swap ids if they don't fit; 0 = silence. AudioPlayer -> Wire -> AudioDeviceOutput, looping; crossfade `Fade` s on run start / finish / cancel; volume = `SetMusicVolume` (fallback `Config.Music.Volume` 0.5). No new SFX ids: Sfx keeps the 11 built-in clips.

## Studio test steps (Producer)
1. Append the config, wire Main, Play. Output: `[SelfTest] ProgressService passed`. No `[ProgressService]` errors.
2. New profile (Studio local profile): sprint, jump, slide cards appear bottom-left one after another, 4 s each. Re-spawn: they don't repeat.
3. Jump against a wall: wall kick card. Walk toward a grapple point / bounce pad / hoop / bar / ride: its card once it's on screen within 40 studs.
4. Step on a Start pad: reset card shows during the countdown/run; other cards stay hidden until the run ends.
5. Device Emulator: switch to a phone (card moves mid-left, says SLIDE / GRAB / RESET) and to a controller (says B / X / D-pad Up) while a card is up.
6. Music: lobby track plays; starting a run fades to the run track; finish / reset fades back. Set `SetMusicVolume` / `SetSfxVolume` on the LocalPlayer (Menu sliders or command bar) and hear both change live; 0 = silent.
7. Toggle `SetReducedMotion` = true: cards appear without the slide.
8. Badges / board / analytics only work in a published game with API access; in Studio expect at most a warn from the board write.
