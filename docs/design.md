# PEEL OUT — design (v1)

Original Roblox parkour-tag + banana speedrun game. Same genre/mechanics as games we like
(movement-first tag, timed banana collection, world records) but our own name, map, art and code.
**No decompiled or copied code/assets from any existing game.**

## Why
Make money for the family; something the owner and friends actually want to grind. Success = friends
keep queuing speedruns to beat each other's times, and new players stick past the first 2 minutes.

## Goals (v1)
- Movement that feels great on keyboard AND phone: sprint, slide, wall jump, ladders, grapple swing.
- Speedrun mode: collect every banana on a course, server-timed, personal bests, global top-10, medals.
- Tag modes on one polished hub map: Classic Tag, Infection, Banana Bomb (hot potato).
- Random power-ups in tag rounds (sometimes on, sometimes off).
- Vibrant "dopamine" juice: pops, pitch-rising collect sounds, FOV kick, speed lines, combo meter,
  big NEW RECORD banners, XP bar after every run/round.

## Non-goals (v1)
Paid loot boxes, trading, pets, multiple big maps, custom avatars, ghost replays (v2), mobile-specific UI art.

## Anti-goals
- Pay-to-win (no paid movement/power-up advantages). Cosmetics only.
- Wall climbing as a base move (too strong). Only via a short power-up.
- Client-trusted run times or tags.

## Approach (decided)
- Custom client-side movement on the default Humanoid character (owner chose parkour style "B").
  Reason: slide/wall-jump/grapple need fine control; Character Controller Library custom abilities are beta-gated.
  shortcut: movement is client-authoritative like most Roblox obbies; speedrun times are server-validated.
- Ladders = TrussPart (native Humanoid climbing, zero code).
- Server owns: timers, banana validation, tagging (distance checks), power-up spawns, data.

## Layout (Studio paths; source of truth is `src/` on disk, pushed into Studio by the lead)
```
ReplicatedStorage/Shared/Config      (ModuleScript)  all tunables
ReplicatedStorage/Remotes/*          (RemoteEvents, created by server bootstrap)
ServerScriptService/Main             (Script)        bootstrap
ServerScriptService/DataService      (ModuleScript)  profiles + leaderboards   [Astra]
ServerScriptService/SpeedrunService  (ModuleScript)                            [lead]
ServerScriptService/RoundService     (ModuleScript)  tag modes                 [lead]
ServerScriptService/PowerupService   (ModuleScript)                            [lead]
StarterPlayer/StarterPlayerScripts/Movement (LocalScript)  + Juice (ModuleScript)  [Opus]
StarterPlayer/StarterPlayerScripts/HUD      (LocalScript)                      [lead]
Workspace/Maps/<MapId>  built by a generator script                            [Neon]
```

## Map contract (Neon builds, everyone reads)
- `Workspace.Maps.Hub` — tag arena + lobby. Contains `Spawns` folder (SpawnLocation parts),
  `PowerupSpawns` folder (anchored invisible Parts).
- `Workspace.Maps.Course_<n>` — speedrun courses. Each has `Start` (Part, players stand on it to arm the run),
  `Bananas` folder (Parts named `B1..Bn`, CanCollide=false, CanTouch=true), and optional `Ladders`.
- Any Part tagged (CollectionService) `GrapplePoint` = swing anchor. Any Part tagged `WallJump`=false opts a wall OUT of wall jumps
  (default: every vertical surface is wall-jumpable).
- Palette: saturated candy colors (hot pink, lime, electric cyan, banana yellow, purple), Neon accents, bright sky.

## Remotes (ReplicatedStorage.Remotes)
| Name | Dir | Payload |
|------|-----|---------|
| SpeedrunStart | C→S | mapId: string |
| BananaTouched | C→S | mapId: string, bananaName: string |
| SpeedrunReset | C→S | — |
| SpeedrunEvent | S→C | {kind="started"/"banana"/"finished"/"cancelled", mapId, count, total, timeMs, pbMs, isPB, medal} |
| RoundState | S→C | {mode, phase="intermission"/"playing"/"results", endsAt (workspace:GetServerTimeNow()), taggers={userId}} |
| Powerup | S→C | {kind, duration} |
| Notify | S→C | {text, color: Color3?} |
| Profile | S→C | {xp, level, bananas, pbs={[mapId]=ms}} |

## Movement spec (Opus)
Sprint default (WalkSpeed ramps 18→28 over ~1s of continuous movement, resets when stopping).
Slide: crouch key (C / LeftCtrl / mobile button) while moving fast → burst + low friction ~0.8s, faster downhill, jump out of slide keeps momentum.
Wall jump: in air, touching a vertical wall, press jump → kick away from wall + up; max 3 chained before touching ground; not the same wall twice in a row.
Grapple: press E (mobile button) when a `GrapplePoint` is within 60 studs and in view → rope (RopeConstraint/Beam visual) + pendulum swing; release = fling with velocity kept.
Coyote time 0.12s, jump buffer 0.12s. Air strafing control.
Juice: FOV kick with speed, speed lines above 30 studs/s, landing squash camera bob, combo meter (+1 per distinct move chained without stopping, shown on HUD via `Juice` signal).
Instant restart key R in speedrun (fires SpeedrunReset).
Power-up hooks: `player:GetAttribute("Powerup")` values `Speed`, `SuperJump`, `GeckoGrip` (wall climb 3s).

## Speedrun rules (lead)
Run arms on Start pad, starts on leaving it. Server stores start time; each BananaTouched verified by root
within 14 studs of the banana and not already collected. Finish = last banana. Time = server clock.
Reject times under Config.MinRunMs[mapId]. Medals: Bronze/Silver/Gold/Rainbow thresholds per course in Config.

## Tag modes (lead)
Round loop: 15s intermission → vote/pick mode → 150s round → 8s results. Needs ≥2 players (solo = free roam + speedrun).
Classic: 1 tagger, tag passes; most time un-it wins. Infection: tagged join taggers; survivors win at time.
Banana Bomb: holder explodes at timer, tag passes the bomb.
Tags: server checks every 0.1s, distance ≤ 6 studs, 1.5s tag-back immunity.
Power-ups: 50% of rounds, spawn every 20s at PowerupSpawns.

## Data (Astra)
Profile key `u_<UserId>`: {v=1, xp, level, bananas, pbs={[mapId]=ms}, streakDays, lastLoginDay}.
OrderedDataStore `PB_<mapId>` keyed `tostring(UserId)`, value = ms (lower is better, GetSortedAsync ascending).

## Left to builders
Exact tunable numbers, sound IDs, particle details, map geometry within the contract.
