# PEEL OUT Feature Library (Gameplay Producer, 2026-12-11)

A kit of small parkour gadgets, all built the same way, so every course can mix them. Place version 162 has the library and the
**Feature Gym** (one teach station per feature, `workspace.Maps.FeatureGym`, on the plaza just north of Peelhaven).

![Feature Gym overview](shots/features/gym_overview.jpg)

## How it works (for course builders: Fable, the Producer, anyone)
- **One Model per feature, tagged.** Build it with `src/tools/maps/FeatureKit.luau` (load after Kit:
  `local FK = loadstring(Http:GetAsync(".../tools/maps/FeatureKit.luau?t=" .. os.clock()))()(Kit)`). Inside the Model,
  collidable parts are named `Body*`, trigger volumes `Zone*` (invisible, no collide / query), everything else is a visual prop.
- **One client module per feature:** `StarterPlayerScripts/FeatureLib/<Name>.luau`, run by `Features.client.luau` (watches the
  tags, steps each feature once per frame before physics). Numbers: `Config.Features.<Name>`. Maths: `Shared/FeatureMath.luau`,
  self-tested in Play (`[SelfTest] FeatureMath passed`).
- **Fair in a full server:** every effect acts on the local player only (your crumble falls for you, your plate opens your
  gate). Timed / moving things (timed planks, pendulums, geysers) are pure functions of `workspace:GetServerTimeNow()`, so all
  players see the same rhythm.
- **Moving floors carry you by position.** Movement owns the root's velocity (it rewrites it every tick), so a moving floor
  shifts the rider by the floor's own frame-to-frame motion instead of using `AssemblyLinearVelocity` (that would double-carry
  or be erased). Launches go through Juice's existing bounce hooks (`Juice.triggerBounce` / `Juice.BounceFired`), so
  Movement re-syncs its air state. Movement, MoveMath and Juice are untouched. No climbing, nothing removes an ability.
- **Server Authority:** not used. The game runs client-owned characters with a custom Movement; moving to Server Authority
  is an owner decision and a Movement rewrite (best-practices note, 2026-12-11).
- **Visual language (soft world, loud gameplay; gold = bananas only):** teal = a thing you use; coral = it will move or drop;
  cream streamers and drifting lines = wind; aqua = water; lilac = soft bounce; royal blue = the fixed Spring Pad; glossy pale =
  slick. Sounds: only the 11 sounds Studio ships (creak, splash, wind, boom, tick...).

## The features (status: GYM-TESTED = passed the gym probe; BUILT = module + constructor + gym station, probe pending; ENGINE = an
## existing PEEL OUT mechanic, documented here so designers count it)
| # | Family | Feature | In the village (why it is there) | Tag | Builder kind / FK call | Config | Status | Gym station |
|---|---|---|---|---|---|---|---|---|
| 1 | A Surfaces | Slick Ice Peel | polished peel runners the kids wax for sliding (frosty mornings) | `SlickPeel` (+ `IceSurface`) | `slick` | `Config.Ice` | GYM-TESTED | east C0 |
| 2 | A Surfaces | Sticky Honey | spilt honey round the hive stalls | `Honey` | `honey` | `Features.Goo.Honey` | BUILT | west 1-0 |
| 3 | A Surfaces | Mud | wet garden beds and the mud by the skywater springs | `Mud` | `mud` | `Features.Goo.Mud` | BUILT | west 1-1 |
| 4 | A Surfaces | Rubber Wall (sideways rebound only) | festival bouncy padding on the market corners | `RubberWall` | `rubberWall` | `Features.Rubber` | BUILT | west 1-2 |
| 5 | A Surfaces | Water Skim | shallow rooftop rain ponds and skywater shallows | `Skim` | `skim` | `Features.Skim` | GYM-TESTED | west 1-4 |
| 6 | A Surfaces | Quarter Pipe | curved rain-catcher roofs and the kite-launch ramps | `QuarterPipe` (geometry) | `quarterPipe` | - | BUILT | east C2 |
| 7 | A Surfaces | Slide Tunnel | low roof crawlways and the grain chutes | `SlideTunnel` (geometry) | `slideTunnel` | - | BUILT | west 3-4 |
| 8 | A Surfaces | Peel Boost Strip | a freshly waxed peel runner at a launch lip | `Boost` | `boost` | `Features.Boost` | GYM-TESTED | east B0 |
| 9 | A Surfaces | Conveyor Vine | the woven goods belts that move fruit between stalls | `Conveyor` | `conveyor` | `Features.Conveyor` | GYM-TESTED | east B1 |
| 10 | A Surfaces | Sticky Wall (repeat kicks) | ivy-covered garden walls | `StickyWall` | `Kit.stickyWall` | `Config.WallJump` | ENGINE | - |
| 11 | B Platforms | Crumble Plank | rotten old pier boards | `Crumble` | `crumble` | `Features.Crumble` | GYM-TESTED | east A0 |
| 12 | B Platforms | Tilt Raft | moored fruit barges | `Tilt` | `tilt` | `Features.Tilt` | GYM-TESTED | east A2 |
| 13 | B Platforms | Seesaw | a loading plank balanced on a barrel | `Tilt` | `tilt` (long) | `Features.Tilt` | GYM-TESTED | east A3 |
| 14 | B Platforms | Sinking Lily Pad | giant skywater lily pads | `Sink` | `lily` | `Features.Sink` | GYM-TESTED | east A4 |
| 15 | B Platforms | Drifting Leaf | fallen Heartroot leaves floating on the breeze | `Drift` | `drift` | `Features.Mover` | GYM-TESTED | west 2-1 |
| 16 | B Platforms | Fading Cloud | low cloud tufts that drift through the town | `FadeCloud` | `cloud` | `Features.Fade` | GYM-TESTED | west 1-5 |
| 17 | B Platforms | Bubble Platform | soap bubbles from the laundry lines | `Bubble` | `bubble` | `Features.Fade` | GYM-TESTED | west 1-6 |
| 18 | B Platforms | Flip Panel | swinging shop signs and window shutters | `Flip` | `flip` | `Features.Flip` | GYM-TESTED | west 3-0 |
| 19 | B Platforms | Rhythm Phase Block | bell-beat lantern platforms that light on the bell's count | `Phase` | `phase` | `Features.Phase` | GYM-TESTED | west 1-7 |
| 20 | B Platforms | Colour-Switch Block | festival lanterns that swap colour with each hop (a street game) | `Switch` | `switch` | `Features.Phase` | GYM-TESTED | west 1-8 |
| 21 | B Platforms | Lift / Elevator | the village goods elevators | `Lift` | `lift` | `Features.Mover` | GYM-TESTED | west 2-0 |
| 22 | B Platforms | Ferris Wheel | the festival wheel | `Ferris` | `ferris` | `Features.Ferris` | GYM-TESTED | west 3-1 |
| 23 | B Platforms | Hamster Drum | the mill's treadwheel | `Roller` | `drum` | `Features.Roller` | GYM-TESTED | east C3 |
| 24 | B Platforms | Swaying Rope Bridge | rope bridges between the islands | `RopeBridge` | `ropeBridge` | `Features.Sway` | GYM-TESTED | west 3-2 |
| 25 | B Platforms | Timed Plank | drawbridge planks and shutters on a winch rhythm | `Timed` | `timed` | `Features.Timed` | GYM-TESTED | east B4 |
| 26 | B Platforms | Log Roller | logs on the timber slip | `Roller` | `roller` | `Features.Roller` | GYM-TESTED | east B5 |
| 27 | B Platforms | Swing Platform | cargo pallets hanging from the dock cranes | `Pendulum` | `pendulum` | `Features.Pendulum` | GYM-TESTED | east B3 |
| 28 | C Launchers / air | Spring Pad (fixed) | backyard trampolines | `BouncePad` | `pad` | `Config.Pad` | ENGINE | east A5 |
| 29 | C Launchers / air | Bounce Mushroom (soft) | garden puffcap mushrooms | `SoftBounce` | `mushroom` | `Features.Soft` | GYM-TESTED | east A5 |
| 30 | C Launchers / air | Banana Cannon | the harvest launchers that send fruit between islands | `Cannon` | `cannon` | `Features.Cannon` | GYM-TESTED | east B6 |
| 31 | C Launchers / air | Slingshot | the orchard's fruit slingshot | `Cannon` (Style) | `slingshot` | `Features.Cannon.Pull` | GYM-TESTED | west 3-6 |
| 32 | C Launchers / air | Catapult | the harvest catapult on the terraces | `Cannon` (Style) | `catapult` | `Features.Cannon` | GYM-TESTED | west 3-6 |
| 33 | C Launchers / air | Geyser | skywater springs | `Geyser` | `geyser` | `Features.Geyser` | GYM-TESTED | east B7 |
| 34 | C Launchers / air | Wind Updraft | warm air rising from the windmill vents | `Updraft` | `updraft` | `Features.Updraft` | GYM-TESTED | east A6 |
| 35 | C Launchers / air | Side Gust | draughts blowing out of chimneys and alleys | `Gust` | `gust` | `Features.Gust` | GYM-TESTED | east A7 |
| 36 | C Launchers / air | Air Boost Ring (wind hoop) | festival wind hoops | `LaunchHoop` | `hoop` | `Config.LaunchHoop` | ENGINE | - |
| 37 | C Launchers / air | Pinball Bumper | padded mooring posts | `Bumper` | `bumper` | `Features.Rubber` | GYM-TESTED | west 1-3 |
| 38 | C Launchers / air | Balloon Cluster | festival balloons | `Balloon` | `balloon` | `Features.Balloon` | GYM-TESTED | west 2-8 |
| 39 | C Launchers / air | Low-Gravity Zone | a bubble of Heartroot magic (lavender glow) | `LowGrav` | `lowgrav` | `Features.Flow.LowScale` | GYM-TESTED | west 2-5 |
| 40 | C Launchers / air | Pole Vault | flag poles on the parade route | `Vault` | `vault` | `Features.Vault` | BUILT | west 2-7 |
| 41 | D Rides / grabs | Kite Line (zipline) | kite-flying lines strung between towers | `ZipLine` | `zip` | `Config.Rides.Zip` | ENGINE | Kite Run |
| 42 | D Rides / grabs | Peel Rail (grind) | handrails and roof ridges | `GrindRail` | `rail` | `Config.Rides.Rail` | ENGINE | Kite Run |
| 43 | D Rides / grabs | Ribbon Post (corner swing) | ribbon maypoles on street corners | `SwingPole` | `post` | `Config.Rides.Pole` | ENGINE | Kite Run |
| 44 | D Rides / grabs | Pinwheel | giant festival pinwheels | `SwingWheel` | `pinwheel` | `Config.Pinwheel` | ENGINE | Kite Run |
| 45 | D Rides / grabs | Glide Kite | the village's big carrier kites | `GlideKite` | `kite` | `Config.Glide` | ENGINE | Kite Run |
| 46 | D Rides / grabs | Swing Ring / Crane Hook | dock crane hooks | `GrapplePoint` | `grapple` | `Config.Grapple` | ENGINE | Peelhaven |
| 47 | D Rides / grabs | Monkey Bars (hop line) | fruit drying racks | `MonkeyBar` | `Kit.monkeyBarRow` | `Config.MonkeyBar` | ENGINE | Peelhaven |
| 48 | D Rides / grabs | Leaf-Boat / Cart Track Ride | the banana-harvest cart track / leaf boats on the streams | `Cart` | `cart` | `Features.Track.Cart` | GYM-TESTED | west 3-3 |
| 49 | D Rides / grabs | Portal Pipe | big rain pipes from roof to street | `Pipe` | `pipe` | `Features.Track.Pipe` | GYM-TESTED | west 3-4 |
| 50 | D Rides / grabs | Water Current | gutter streams and irrigation channels | `Current` | `current` | `Features.Flow` | GYM-TESTED | west 2-3 |
| 51 | E Hazards | Pendulum Log | swinging cargo beams on the docks | `Pendulum` (Knock) | `pendulum` | `Features.Pendulum` | GYM-TESTED | east B2 |
| 52 | E Hazards | Rolling Boulder (chase) | runaway coconuts from the harvest | `Boulder` | `boulder` | `Features.Boulder` | GYM-TESTED | west 3-5 |
| 53 | E Hazards | Waterfall (pushes down) | roof gutter spills and skywater falls | `Waterfall` | `waterfall` | `Features.Flow` | GYM-TESTED | west 2-4 |
| 54 | E Hazards | Banana-Peel Slip | peels dropped by the market (a running joke in Peelhaven) | `Slip` | `slip` | `Features.Slip` | BUILT | west 2-6 |
| 55 | E Hazards | Collapsing-Path Chase | an old boardwalk giving way | `Crumble` + ChainId | `bridge` | `Features.Crumble.ChainGap` | GYM-TESTED | east A1 |
| 56 | E Hazards | Airship / Moving Deck | the cloud ferry's deck | `Drift` | `drift` (airship) | `Features.Mover` | BUILT | west 2-2 |
| 57 | F Interaction | Pressure Plate + Gate | the dock's counterweight plates and portcullis | `Plate`, `Gate` | `plate`, `gate` | `Features.Plate` | GYM-TESTED | east C1 |
| 58 | F Interaction | Timed Door | doors on the clock tower's chime | `Gate` (Period) | `timedDoor` | `Features.Plate` | GYM-TESTED | east C5 |
| 59 | F Interaction | Key + Secret Door | a lost key to a locked loft | `Key`, `Gate` (KeyId) | `key`, `keyDoor` | - | GYM-TESTED | west 3-7 |
| 60 | F Interaction | Secret Wall (hidden route) | a hidden passage behind cracked plaster | `SecretWall` | `secretWall` | - | GYM-TESTED | west 3-2 |
| 61 | F Interaction | Ring Run (time attack) | the kite-ring race game | `RingGate` | `ringGate` + `prize` | - | GYM-TESTED | east C4 |
| 62 | F Interaction | Golden Banana (skill reward) | the legendary golden bananas hidden round the sky villages | `GoldenBanana` | `golden` | `Config.Golden` | GYM-TESTED (Play probe, Peelhaven) | Peelhaven x24 |
| 63 | G Power-ups | Zest Rush | zesty citrus from the market: you run like the wind | `PeelPop` Kind ZestRush (-> Powerup Speed) | `peelPop` | `PeelPops.Kinds.ZestRush`, `Powerups.SpeedMult` | GYM-TESTED | orchard 0 |
| 64 | G Power-ups | Spring Seed | a springy seed pod: bouncier legs | `PeelPop` SpringSeed (-> Powerup SuperJump) | `peelPop` | `Powerups.SuperJumpMult` | GYM-TESTED (pickup) | orchard 1 |
| 65 | G Power-ups | Feather Peel | a feather-light peel: floaty fall | `PeelPop` FeatherPeel | `peelPop` | `PeelPops.LowScale` | GYM-TESTED | orchard 2 |
| 66 | G Power-ups | Glide Leaf | a big leaf to hold over your head: hold jump to glide | `PeelPop` GlideLeaf | `peelPop` | `PeelPops.GlideFall` | BUILT | orchard 3 |
| 67 | G Power-ups | Bubble Shield | a soap bubble that catches one fall | `PeelPop` BubbleShield | `peelPop` | `PeelPops.ShieldDrop` | GYM-TESTED | orchard 4 |
| 68 | G Power-ups | Banana Magnet | a magnet-berry: bananas drift to you | `PeelPop` BananaMagnet | `peelPop` | `PeelPops.MagnetRadius` | BUILT | orchard 5 |
| 69 | G Power-ups | Mini Zippit | a tiny-fruit: shrink to fit small gaps | `PeelPop` MiniZippit | `peelPop` | `PeelPops.MiniScale` | GYM-TESTED | orchard 6 |
| 70 | G Power-ups | Big Zippit | a giant-fruit: grow big and heavy, smash cracked crates | `PeelPop` BigZippit + `BreakWall` | `peelPop`, `breakWall` | `PeelPops.BigScale` | GYM-TESTED | orchard 7 |
| 71 | G Power-ups | Phase Fruit | a shimmer-fruit: walk through lavender ghost blocks | `PeelPop` PhaseFruit + `GhostBlock` | `peelPop`, `ghostBlock` | - | GYM-TESTED | north C6 |
| 72 | G Power-ups | Rocket Pop | a fizzing pop: one mid-air burst on a jump press | `PeelPop` RocketPop | `peelPop` | `PeelPops.RocketForward / RocketUp` | BUILT | north C7 |
Yards: north = `Maps.FeatureGym` "Peelhaven Training Yard" (R-local cells), west = `Maps.FeatureGymWest` "West Training Yard" (row-cell), orchard = `Maps.PeelPopOrchard` "Peel Pop Orchard" (Peel Pop stations). Parked: Slow-Mo Berry (a per-player clock would make moving platforms jump when it ends), Sticky Paws (too close to climbing). Not built
(owner decision pending): wall-run. Not built tonight: swinging lanterns as grabs, hanging monkey-bar ride path.

## Placement rules (owner, 2026-12-11: "It all has to blend with the map and the game. Why are you placing things there?")
- Every feature is a real village thing (column "In the village"), and each course picks the ones its place and story would have:
  a harvest district has carts, cannons and conveyor vines; a harbour has rafts, piers, currents; the rooftops have shutters,
  gutters, rain ponds, chimneys and festival props.
- Every feature / ride entry in a section table carries `why = "<route reason + story reason>"`; the validator FAILS an entry
  without one, and LevelBuilder stamps it on the built model as the `Why` attribute (select it in Studio to read it).
- The gyms are the village's training yards: "Peelhaven Training Yard" (north, the runners' school: one practice rig per move)
  and "West Training Yard"; scrap props and practice rigs the runners built, so they belong in the world.
- Teach each feature alone with a safe landing first (the gym does this), then mix it with others.
- Every launcher (boost, cannon, geyser, mushroom, gust, updraft) gets its catcher designed first; the cannon's arc is computed
  by `FeatureMath.cannon` for Movement's air (lands within 2 studs in the self-test; 1.3 studs in Play).
- Anything that drops you (crumble, lily, timed plank, roller) needs a catch floor within one tier and a way back up.
- Per-player features never block another player: a crumbled plank is still solid for everyone else.
- Leave headroom: swinging bodies must clear end decks at full swing (`len x sin(amp)` + half the body).

## Probe results (one probe pass + one fix pass, place 160 -> 162)
All pass: crumble (drops at 0.6 s, respawns at 3.6 s), bridge (0 fallen at 0.4 s, all 8 at 1.9 s), tilt raft (-14 deg toward the
rider), seesaw, conveyor (13.3 / 14 per s), timed plank (out / in / out over 4 s), pendulum swing + knock (rider shoved off the
bridge), spring pad, updraft (to y 46), gust (carried across a 25 pit), cannon (1.3 from target), geyser (y 32), plate + gate
(opens 12, closes after 6 s), slick (IceSurface). Fixed: lily pad sank into the pit floor before dropping you (Depth 5 -> 2.6);
boost lost a third of its speed to ground drag on a low hop (rider lifted 1 stud at launch); mushroom rebound barely depended
on drop height (Restitution 0.9 -> 1.0, MinUp 42 -> 34). Log rollers throw off a rider who stands still: by design.
**The three fixes are pushed but not re-probed yet.**

## Level tools (data-driven sections + automatic reachability check)
The two biggest speed-ups: GPT writes a section as DATA, a script checks every hop against the live Config before anything is
built, and one generic builder places it. Kite Run's existing `Section*.luau` scripts stay as they are.

**1. Section tables + `src/tools/maps/LevelBuilder.luau`.** A section file returns a plain table (numbers and arrays only, no
Roblox API): `{ name, floor = "street", entries = { { kind = "house", name, box = {x0, x1, z0, z1}, top }, { kind = "boost",
center, look, size }, { kind = "zip", a, b, mastFloor, stopFloor }, ... }, hops = { ... } }`. Every kind (houses, decks, parts,
kick walls, start, bananas, goldens, checkpoints, signs, pads, every ride, hoops, decor and all 19 Feature Library features) is
listed at the top of `LevelBuilder.luau`. A course shell (`LanternRooftops.luau`) loads `Section<X>.luau`: a table is validated
and placed by `LevelBuilder(ctx, section)`; a function still runs as a legacy script.

**2. Reachability validator `src/ReplicatedStorage/Shared/Reach.luau`.** Pure Luau, no requires: every call takes the live Config,
so it runs in Studio and offline. It flies Movement's own v6 air (rise / fall gravity, MaxFall, cruise drag, Ground.Tick, the
same integration as MoveMath's self-test) and checks each hop in `hops`:
| move | fields | what it checks |
|---|---|---|
| `jump` | from, to, speed? | reach at walk (20) and sprint (30) from edge to edge, short margin, long margin (overshoot unless `stop`), what catches a short miss |
| `drop` | from, to | walk-off reach onto a lower deck |
| `launch` | flat, vy, h0? | any authored launch: boost strip (62 / 12.7, h0 1.8 measured), ride exits, geysers, gusts |
| `pad` | power, padTop?, speed? | Spring Pad rise (0.558 x Power) reaches the landing; you steer at the apex |
| `kick` | gap, wallTop, maxKicks? | height per kick across the chimney and kicks needed; walls tall enough |
| `slide` | clear | beam clearance >= 3.6 (and whether walkers are blocked) |
| `catch` | ride, hangY | the grab is reachable by a jump from the deck and not by walking under it |
| `cannon` | target | the cannon's (self-tested) target lies on the landing |
Self-test (`[SelfTest] Reach passed` in Play, also first line offline): 8 hops with known outcomes from Kite Run and the gym
(S -> A jump passes, the 25 gust pit fails as a plain jump, the boost clears its 24 pit, B -> C chimney, the M launch pad,
Kite Line 1 catch passes / 6 higher fails / head height fails).

**Commands**
- Validate offline (no Studio): `lune run tools/level/check.luau src/tools/maps/lanternrooftops` (exit 1 on any FAIL).
- Build in Studio (Edit): the course shell, e.g. `return loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/tools/maps/LanternRooftops.luau?t=" .. os.clock()))()`;
  it prints each section's reach report, then places it. Dress after: `.../tools/maps/RooftopsDress.luau`.
- Then ONE probe pass in Studio as a sanity check.

**Live tuning via ConfigService: not built tonight (P1).** Moving Movement's feel numbers onto ConfigService (skill
`rbx-configs-experimentation`) would let the owner's "+8%" tweaks land without a restart, but Movement / MoveMath must stay
byte-identical tonight and they read Config at load. Logged as a P1 idea in decisions.md.

## Family G: Peel Pops (temporary power-ups)
Village fruit at FIXED stands on a route (tag `PeelPop`, attribute `Kind`); free, never sold, never needed for the easy route; they
open fast lines and secret routes. One at a time. Server `PeelPopService` validates a pickup (stand of that kind within 12 of the
player's server position, rate limit) and sets the replicated `PeelPop` / `PeelPopEndsAt` (and Movement's own `Powerup` /
`PowerupEndsAt` for Zest Rush / Spring Seed: Movement unchanged). `PeelPops.client` draws the Mario-style look on everyone (fruit-
colour tint highlight, sparkle aura, Mini / Big size via `Model:ScaleTo`), a timer chip under the golden counter, and runs the
local effect. The validator understands them: a hop with `pop = "ZestRush"` / `"SpringSeed"` / `"FeatherPeel"`. Probe (place 173):
pickups (also by teleport, retried until the server confirms), the chip and tint, Mini through a 3.2 tunnel (3.5 tall), Big (9 tall)
smashing crates, Phase through ghost blocks, Feather (4.9 vs 11 fallen in 0.5 s), Bubble Shield saving a fall. Not probed: Glide
Leaf, Banana Magnet, Rocket Pop.
