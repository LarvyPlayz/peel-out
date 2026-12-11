# Ship Builder D: pets on the client (3D followers + egg hatch reveal)

## Files
- `src/ReplicatedStorage/Shared/PetLook.luau` (ModuleScript): builds each pet kind as a small original critter Model from parts. Exposes `build(kindId, rarity?)`, `info(kindId) -> name, rarity, bonusPct` (from `Config.Pets.Kinds`), `slot(i, n)`, `parseEquipped(raw, max)`, `shimmer(t)`, `isGold(c)`, `RarityColor`, pure `_selfTest()`.
- `src/StarterPlayer/StarterPlayerScripts/Pets.client.luau` (LocalScript): followers for every player, plus the hatch reveal overlay.
- No Config rows of my own. I read Builder B's `Config.Pets.Kinds` (`docs/ship/config-append-B.luau`) and the `EquippedPets` attribute / `PetHatched` remote from ShopService.

## Producer integration
- Main.server: add `require(ReplicatedStorage.Shared.PetLook)._selfTest()` next to the other self-tests. It prints `[SelfTest] PetLook passed`. It asserts that every `Config.Pets.Kinds` id has a designed look, every part is inert (Anchored, no collide/query/touch, Massless, no shadow), each pet stays within 6..16 parts, no part is gold, the Mythic shimmer never hits the gold hue, the follow slots sit behind the owner and are symmetric without overlapping, and the attribute parser survives junk.
- Nothing to add for the client: Rojo syncs `Pets.client.luau` into StarterPlayerScripts.
- **Config.luau is broken right now (not mine):** line 416 reads `Names = { Course_0 = "Practice Park" } -- ... :: { [string]: string },`. The cast and the comma ended up inside the comment, so the file does not parse. Fix: `Names = { Course_0 = "Practice Park" } :: { [string]: string }, -- Course_3 / Hub use their DisplayName`.

## Look
- Each pet has a big round head on a small round body, big dark eyes with a white shine, and a lighter muzzle. Kind features: ears (pointy, round, long, floppy, tuft or big), tail (puff, long, fluffy, thin or fluke), wings (feather, bat, fin or flipper), and on top antlers, horns or a mane. Colours are soft pastels. The rounded pieces are Parts with a Sphere SpecialMesh (ellipsoids).
- Rarity shows as a restrained neck collar: Common has none; Rare gets a cyan collar; Epic a lavender collar plus a soft sparkle (3 particles/s); Legendary a pink Neon collar, the sparkle and a small PointLight (range 5); Mythic a slow pastel-rainbow collar and light that skip the gold hue band. There are no bubbles or orbs, so it always reads as a creature.
- Part counts are 9..13 per pet, against a hard cap of 16.

## Add a new pet kind
1. Builder B / Config: add `Config.Pets.Kinds.<id> = { name, rarity, bonus }` and put the id in an egg `pool`.
2. PetLook: add one row to `LOOKS` with that id: `{ body, muzzle, ears, tail, wings, top, accent? }`, using pastel hex colours only (never gold or saturated yellow).
3. Run the self-test. It fails if a Config kind has no look.
A brand-new feature shape is an entry in `EARS`, `WINGS` or `TAILS`: one-sided size, position and roll, mirrored automatically.

## Follow behaviour
- Each pet sits in a slot on an arc behind and beside its owner: radius 3.5, 0.6 rad between pets, 0.6 studs above the root. It follows on a spring (K 55, damping 12, slightly under-damped) and never trails more than 10 studs. A jump of more than 60 studs (a teleport) snaps it into place. Each pet yaws toward its direction of travel, or toward the owner's facing when it is slow, and dips its nose by up to 0.35 rad at speed.
- When the owner is moving the pets bob gently like fireflies (0.15 studs). When the owner has stood still for 1.2 s they hop instead. `SetReducedMotion` turns off the bob, hop and tilt.
- During the local player's timed run (between `SpeedrunEvent` started and finished/cancelled) the local player's pets are hidden. Other players' pets stay visible.

## Perf budget I designed for
- One `RunService.PreRender` connection for all pets and one `workspace:BulkMoveTo` per frame. Nothing is welded or physical, because every part is anchored and moved by CFrame.
- At most 5 pets per player. Pets more than 150 studs from the camera are unparented (no render, no update). Between 60 and 150 studs they update at 15 Hz.
- Worst case for a full 30-player server: 30 x 5 x 13 = about 1,950 anchored parts, though only those within 150 studs are in the scene. Typical (3 pets each, half the players nearby) is about 600 parts moved per frame in one bulk call. Lights only exist on Legendary and Mythic pets, which are rare.
- Phone check for the Producer: MicroProfiler with 10+ players nearby, all with 5 pets. If PreRender goes over about 0.5 ms, lower `SLOW_DIST`.

## Hatch reveal
- Triggered by `PetHatched` (kindId, rarity, eggId). Total length is 3.0 s: the egg wobbles on its base (0.85 s), swells and cracks with a white flash (0.25 s), then the pet spins in a ViewportFrame with its name in plum, its rarity in the rarity colour (Mythic shimmers) and "+X% bananas" in gold (gold is allowed because it's a banana amount).
- Clicking, tapping or pressing ButtonA skips it. The full-screen button becomes `GuiService.SelectedObject` while the reveal shows, and the previous selection is restored afterwards.
- It never shows during a live run. Reveals are queued until finished/cancelled. If a run starts mid-reveal, the reveal closes (the pet is already in the inventory). Reduced motion gives a smaller wobble, no flash and a slow spin.

## Studio test steps (Producer)
1. Play (1 player). In the server command bar:
   `game.Players:GetPlayers()[1]:SetAttribute("EquippedPets", '["puffling","kitefin","breezy_fox","storm_owl","comet_cat"]')`
   Five critters, one of each rarity, should follow in an arc. Then check sprint/slide (lag at most 10 studs, nose dips), standing still (they hop after 1.2 s), and reset/teleport (they snap).
2. Run a course from the Start pad. Your pets should vanish at the start and come back at the finish. A second test client should still see them.
3. Set `game.Players:GetPlayers()[1]:SetAttribute("EquippedPets", '["aurora_drake","nope",3]')`: you should get a drake plus a lavender-grey fallback critter, and the `3` is ignored.
4. Hatch: `game.ReplicatedStorage.Remotes.PetHatched:FireClient(game.Players:GetPlayers()[1], "comet_cat", "Mythic", "egg_sky")`. The reveal should run for 3 s, and a click should skip it. Fire it 3 times quickly: the reveals play one after another. Fire it during a run: it waits until the run ends. (`PetHatched` only exists once ShopService.Init has run.)
5. LocalPlayer `SetReducedMotion = true` (Menu setting): there should be no bob, hop or tilt.
