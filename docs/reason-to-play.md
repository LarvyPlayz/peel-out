# The "reason to play" revamp (from 2026-12-19)

Owner verdict on the build before it: about 2 / 10. Liked: movement, the 2.5D stages, the walkable map, the puzzles. Missing: nothing can
hurt you, you cannot fight, rewards are invisible, nothing you earn changes how you play. Plan: Stage 0 named bugs, 1 hearts + tail spin +
Bananarang + enemies with tells, 2 Charms and Peel Crates, 3 graphics (The Big Peel first), 4 store. Rules: make nothing worse (the 2.5D
stages only gain things), one play pass and one fix pass per stage, maps are never rebuilt for this (additive builders only).

Owner decisions: tail spin (keeps your speed) + Bananarang; perks work exploring and in friend races, off for records and ranked.

## Stage 0: done, deployed, played once (2026-12-19)

| What | Change | Checked |
|---|---|---|
| Rings | `Config.Grapple.Regrab` 1.6 -> 0.35 | value only |
| Music at 0% | silence at once; fade steps from the louder end | 0.60 -> 0.00 in 0.1 s |
| Bananas | purse beside the Finder in a world, "+N" on every payout, the bunch moment says what it paid, no "+1" on unpaid pickups | purse 0 -> 2 with "+2" on a stomp; the bunch line not seen |
| Fish | 36 / 66 (was 44 / 82); reef current and shrimp trial resized on the live map and in the builder; beat added up per frame, tail lags, body banks; others see the fish (BodyMode "fish") | swims, model sound, tail steps smooth; not seen by a second player |
| Socks (Giant Room, 3) | both sides drawn, 0.08 off the floor, hull collision | seen. This was "the texture that does not load" |
| Laptop | the game is drawn on the screen (FeatureLib/Laptop `gameView`), the map's Pixel blocks stay hidden, the camera stays back on the monitor (`Config.Stage2D.FlatView`), minis flat gold | seen, owner's correction applied (zoomed out, Kevin as he was) |

Not done in Stage 0: the sock's stripes are still soft (vertex colours on a coarse mesh). Crisp stripes need the mesh rebuilt in
`src/art/blender/w3/room2.py` and the W3_Room2 pack exported again: goes with the Stage 3 art batch.

Not tested by anyone yet: a phone, two real players, the ring re-grab by feel, the fish by feel.

## Stage 1a: done, deployed, played once (2026-12-19)

The root cause of "the chatterbox can't damage you" and "no way to attack them": `Baddies` measured the touch with `far`, which counts height
1.6 times over. A standing body's middle is 3 studs up, so `far` was never under 4.8, and teeth, acorns and blobs reach 4.1 at most. Nobody
who was not sliding could be bumped or could stomp. The touch is measured along the floor now.

| What | Where | Checked |
|---|---|---|
| Hearts: 3 while exploring, off in races and in The Big Peel | `Health.luau`, `Config.Combat` | 3 hits took 3 hearts, then the wipe back to the start pad with all 3 |
| Tail spin: Q / click / R1 / SPIN, 0.28 s, reach 6, no velocity change | `Combat.client.luau`, pose in `BodyPose` (`twirl`), `PeelBody` | popped a tooth from 6 studs; the pose itself not seen from outside |
| Bananarang: X / middle click / L1 / THROW, homes on what you look at, stuns 2.2 s | `Combat.client.luau` (`StunUntil` on the enemy; `RangHit` on a `RangSwitch`, which nothing reads yet) | thrown, came back, left a tooth dizzy |
| Wind-up teeth: stop at 11, wind up 0.5 s, lunge at 34, rest 0.8 s, one at a time | `Baddies`, `Config.Combat.Teeth` | lunges hit; the turn-taking and the 34 were set after the pass and only boot-checked |
| Heart drop from a pop when you are short (34%) | `Health.drop` | not seen |
| Hint cards for both moves | `Config.Hints`, `Onboarding` | not seen |

Standing still in the middle of the three teeth costs a heart about every 1.25 s (they still run into you between lunges). Numbers for the
owner to tune by feel: `Config.Combat.Hearts`, `SafeTime`, `Teeth.*`, and the 1.1 s `bonkUntil` in `Baddies`.

The Bananarang is the loose banana model for now and everybody has it (`RangFromStart`): the real one and the mini-boss that hands it over come
with the W8_Foes art pack. Still to do in Stage 1: the other worlds' enemy behaviours, the new Giant Room toys, Big Chatter, switches, placement.

## Owner verdict on PR #4 (2026-12-19, evening) and what was done about it

About 2 / 10 again. Loved: the maps, the map you walk on, the idea, the wall drawings, the paper doorway. Wants it closer to Ocarina of Time, more content, a reason to
bring friends. Named:

| Named | Cause | Now |
|---|---|---|
| Locked and collected bunches look alike | locked = grey in a blue bubble, collected = pale blue ghost | gold = take it; gold in a pink bubble with a padlock = earn it; an empty peel on the floor = you ate it (`BananaLock`, `Bunches`) |
| The marble trial is impossible | two marbles hung 14 and 20 studs over the quilt, which does not bounce; a jump reaches 13 | three lie within a jump, two over the pillows that throw you; 26 s |
| "ME, ME, ME, KEVIN" on the wall | a height chart with nobody's name | the child measured the toys: TEDDY, ROBOT, KEVIN (at your real height, banana for scale) |
| Paper cut-outs stand nowhere, one runs through the wall | (-92, 140) was open floor; the roof one was 2 studs into the wall | the way in is the theatre's own stage door, under the spot where you come on; you step out of the same sheet on stage and leave through another. The brass sheet in Starlight stands in a foot |
| The banana portal is ugly | a closed yellow bud | the gate: two carved bananas over a stone round, a turning aqua eye between them. Same in every world and on the map (`Peelway`, `W.gate`). On the map an empty arch = a world you have not opened |
| Picking up a bunch feels weak | it slid to his hands in 0.3 s | it circles him twice, lands with a jolt, light turns behind it |

## Stage 1b: done, deployed, played once by script (2026-12-19)

| What | Where | Checked |
|---|---|---|
| **Big Chatter**, under the bed in the Giant Room: misses you, bites the floor, spin its key, three times. Has the Bananarang (bunch `GR_bed`; `Config.Combat.RangFromStart` is false now) | `FeatureLib/BigChatter`, `Config.Combat.Chatter` | whole fight, the item moment |
| Tin guards (2): shield stops everything from the front | `Baddies` kind Robot | front spin blocked, back spin pops, Bananarang makes him dizzy |
| Jack-in-the-box: 1.2 s of tune, then out; land on his head = 80 studs up, to the fourth shelf | `FeatureLib/JackBox` | came out on time, threw to 95 |
| Acorns that drop out of the tree, shadow first (4, Canopy) | `Baddies` attribute Drop | fell 27 studs, came for me |
| Crabs raise their claws over themselves; blobs come apart in two; a piranha hit in the air is a step for 2.2 s | `Baddies`, `Chomper` | each seen once |
| Crystals for the Bananarang, one bunch per world | `FeatureLib/RangSwitch`, `W.crystals` | Giant Room only, by attribute, not by hand |
| Five new bunches (77 in all). They are not part of races: folder `Foes/Bananas` | `tools/w3/Foes.luau`, `Config.Worlds[].foes` | counts add up on boot |

Run `Deploy("build", "Foes")` after any map rebuild. Not placed on purpose: the bramble hopper, slam totem and puff drone from `Enemies.luau`: they are still grey-box cushions
and would look cheap next to the rest.

## Stage 2 and the code half of stage 4: done, deployed, opened once (2026-12-19)

| What | Where | Checked |
|---|---|---|
| Nine Charms, one slot, unlocked by a skin, worn with any | `Shared/Charms`, hooks in `Movement`, `Dive`, `Health`, `Baddies`, `BigChatter`, `Pets` | self-test; the strip in SKINS seen. No charm was felt in play |
| Perks off on every clock that counts; a time with perks on is refused | `SpeedrunService.setPerks`, `mayRecord` | self-test |
| Peel Crates: 300 / 600 / 1,000 bananas, odds per item, a free one for the first pop, each boss, day 7, every 5 levels, 3 duel wins (once a day) | `Config.Crates`, `ShopService`, `Rewards.client` | earned one by popping teeth, opened it, reel and reveal seen |
| Titles, duel streak, three quests, the lead pet fetches drops | `Titles.client`, `EconomyService`, `Pets.client` | not seen |
| Shop prices read from Roblox; Heart Refill, Royal Crate and the two rewarded-ad offers | `ShopService`, `AdOffer` | off until the products have ids |

Owner's step, not done: create the passes and products (VIP 399, 2x Bananas 299, Pet Slots 149, bundles 25 / 49 / 99 / 199, Galaxy Egg 75, Royal Crate 99, Heart Refill 10) and put the ids
into `Config.Shop` / `Config.Crates`. Everything with id 0 is hidden.

## Stage 3: partly done (2026-12-19)

Done: real clouds under the Big Peel; late sun through the bedroom window onto the rug; darker, golden Canopy; grass, ferns and flowers lean away from you and the spin (tag Brush);
raised wall panels; knitted socks; heart, Bananarang and crystals are models with their own light. `tools/w3/Polish.luau` does all of it to the live maps, once.
Left alone on purpose: Starlight's light (tried darker, no better) and the Big Peel's and the Isles' (already good).
Smashed things lie in pieces for 6 s. The story has its middle: the theft (intro film), the thing under the bed, the King turning over in his sleep when you take its Bananarang, the King.
Not done: Starlight's tubes and gravity loop, a bounce chain on one planet. The intro film and the stage fly-overs were not remade; the Giant Room's got one more shot (the bed). Every
shot checked: none clips.

## Next, not started
Fighting friends (owner, 2026-12-19). Roblox's own docs list "intentional co-play days per user" among the discovery signals (create.roblox.com/docs/discovery), so this also helps
people find the game. Needs a decision on where it is allowed, and two real players to test.

## Things found on the way (for later stages)
- F / R2 / click fire an active Peel Pop, and F is the Banana Finder in a world. A click also spins now: harmless, both happen.
- The Studio tools put the camera type back to what it was when a call started. A long script that spans a stage fly-over leaves the play
  camera frozen: pictures after that show the wrong place. Start probe scripts after the fly-over has ended.
- `Deploy.luau` leaves "Weave" as plain Fabric on purpose (L2_Weave read as black dots up close). Not a bug.
- Studio uploads only from the session's own folder: `Desktop/Robloxian Games/Peel Out/export`. `assets/export` is listed as shared but refused.
- A fish on land flops three times and is a monkey again: probe scripts must put it in water within a second.
