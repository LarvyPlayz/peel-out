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

## Things found on the way (for later stages)
- F is the Banana Finder in a world (Rewards.client). The tail spin needs another key.
- `Deploy.luau` leaves "Weave" as plain Fabric on purpose (L2_Weave read as black dots up close). Not a bug.
- Studio uploads only from the session's own folder: `Desktop/Robloxian Games/Peel Out/export`. `assets/export` is listed as shared but refused.
- A fish on land flops three times and is a monkey again: probe scripts must put it in water within a second.
