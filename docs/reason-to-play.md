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

## Things found on the way (for later stages)
- F / R2 / click fire an active Peel Pop, and F is the Banana Finder in a world. A click also spins now: harmless, both happen.
- The Studio tools put the camera type back to what it was when a call started. A long script that spans a stage fly-over leaves the play
  camera frozen: pictures after that show the wrong place. Start probe scripts after the fly-over has ended.
- `Deploy.luau` leaves "Weave" as plain Fabric on purpose (L2_Weave read as black dots up close). Not a bug.
- Studio uploads only from the session's own folder: `Desktop/Robloxian Games/Peel Out/export`. `assets/export` is listed as shared but refused.
- A fish on land flops three times and is a monkey again: probe scripts must put it in water within a second.
