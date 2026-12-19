# Banana Bunch revamp (2026-12-18)

Owner verdict on the last build: 1.5 / 10. Movement, the 2D stages, the planets and the water stand out. The rest is "run about and grab
bananas". This is the plan that answers it, one line per decision with the reason.

## The loop
1. **Banana Bunch = the only big collectible.** Golden hand of five, with a name. Found once, saved for life, shown as a pale ghost after
   that. Old "regular" and "golden" bananas merge into it: two kinds that looked the same told the player nothing.
2. **Loose bananas only where they count:** the 3 minis of a 2D stage, and the 5 of a Banana Trial. Both wake a bunch. Nothing is lying on
   a route just to be run through.
3. **Bunches open worlds.** Giant Room (0) -> Emerald Canopy (4) -> Tidepeel Isles (10) -> Starlight Pipeway (18). The world map shows how many
   are missing. That is the first hour.
4. **Get a bunch = a moment:** the world stops, Kevin holds it up, its name lands on screen, the count ticks, "3 more open X". The pose he
   strikes is the thing we sell (looks only).
5. **Wake a bunch = you are shown where it is.** Every lock (puzzle, password, 2D stage, trial, enemies) cuts to the bunch as it appears and
   back. Never in a race.
6. **Explore is the default, Race is a choice.** No clock on screen until you step on the stopwatch pad (solo time attack) or accept a duel.
   In a race all bunches are back, nothing cuts away.

## Rules a 9-year-old can guess
- **Run through light things, slide through heavy things.** Heavy ones carry a stencil of a sliding monkey. Run into one and it shudders and
  tells you to slide.
- **A pipe you can enter is open and glows; a pipe that only lets you out has a lid.** It flips open to spit you out and slams shut.
- **One good swing is enough.** You are thrown into the arc at speed, the bunch is at the end of the throw, and you cannot hang on the
  same ring twice without landing.
- **Arrows on the floor say which way is down.** Step on them and gravity flips.

## Puzzles: each one is its own toy, with a card on screen that shows its slots
| World | Puzzle |
|---|---|
| Giant Room | letter blocks (P E E L); xylophone; Kevin's laptop: a real keyboard you type on with your feet, then you go INTO the screen: a flip-gravity 2D stage |
| Emerald Canopy | fairy ring; three totems: stomp to turn their faces until they match the mural; a Trial over the pond |
| Tidepeel Isles | singing clams (repeat the tune, 3 -> 5 notes); ship in a bottle (2D); fish-only ring race |
| Starlight | star chips; boiler (2D); the flip corridor |

## New world: Tidepeel Isles
A sandcastle the size of a hill in a warm sea, and the things a giant left on the beach. Pick the **Fin Fruit** and you ARE a fish: no breath to
count, twice as fast, leaps out like a dolphin, flops about on sand. Standing columns of water lead up to islets that float.

## Enemies (one per world, stomp / slide / bump)
Chattering wind-up teeth, angry acorns, crabs, one-eyed moon blobs. Bump = knocked back, never dead. Stomp = bounce + a few bananas for the purse.

## Cut or parked
- Cut: bananas that were only on the way, the double on the west limb, the always-on timer, beacons on every banana.
- Old maps (sets, courses, gyms: 50k of 61k instances, all sent to every joining player) go to ServerStorage.ArchivedMaps. Nothing is deleted.

## State (2026-12-18, evening)
- Built and in the place: Peelhaven with four gates, Giant Room 16, Emerald Canopy 15, Tidepeel Isles 14, Starlight Pipeway 16 = 61 bunches.
- Art packs W6_Core, W6_Isles, W6_Hands (`src/art/blender/w3/core6.py`, `isles6.py`, `hands6.py`). Hands: forearm plus open / fist / flat.
- Rebuild a map: `tools/w3/Deploy` "build". A build that fails half way keeps the old map now (Kit.newMap): the first Peelhaven rebuild did not,
  and the lobby tree had to be made again from tools/maps/Lobby2 + Lobby2Dress.
- Reach to design with: a jump is 4.9 high, a fish leaps 27, a bounce pad's `rise` lands you about rise + 6 over the pad.
- Never tried: a duel with two real players, phone, gamepad, the chimney and the sky route of the Isles end to end, the totem tomb.
- Passes King, PartySmash, Radio and AuraPose have id 0 in Config.Shop: hidden until the owner makes them on Roblox.
