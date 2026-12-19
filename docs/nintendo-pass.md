# The Nintendo pass (2026-12-18, night)

Owner verdict on the last build: 3.8 / 10 as a prototype, 1.75 / 10 as a game. Research: `docs/research/nintendo-maps-and-levels.md`, `docs/research/retention-money-humour.md`.

## What makes it one game
1. **The Peelway.** A giant banana bud: four peels fold open when you come near, you hop in, they zip shut. One shape, one colour (banana gold + aqua throat), one sound, in every world and on the
   world map. You arrive out of it, you go home in it, the level pads on the map are it. Brass pipes stay in Starlight Pipeway only, because there plumbing IS the place.
2. **The Kevin-shaped hole.** Anything that makes you flat is a sheet of what that place is made of with Kevin's outline cut out of it: craft paper, bark, brass. Same cue, never the same thing.
3. **Kevin cam.** In every cutscene Kevin watches from a little facecam and reacts, deadpan.

## 2D sections: each has its own rule of movement and its own picture
| World | Section | Moves like | Looks like |
|---|---|---|---|
| Giant Room | toy theatre (the only theatre) | run and jump | paper play |
| Giant Room | laptop | jump turns gravity over | pixels |
| Emerald Canopy | the Bark Walk: round and round the old tree, up to the treehouse | run and jump, the world turns with you | carved bark, moss, fireflies |
| Tidepeel Isles | message in a bottle | swim | an aquarium in a bottle |
| Starlight | star chart, seen through the telescope | every disc has its own gravity | gold lines on a night sky |
| Starlight | boiler | run and jump | clockwork over molten star |

## Water (the standard for later seas)
Three bands by depth, each with its own colour, light, life and landmarks: sunny reef, the drop-off with the giant's lost things, the trench and its caves. Every cave has a second way out.
Fish on land: three flops, then Kevin is Kevin again.

## Things that open things
Boomers: a critter that blows up where you lead it (alarm clock, chestnut, pufferfish, baby comet). Cracked walls with the burst sign need one. Geysers share their pressure: cork one and the next goes higher.
Currents only a fish beats. Pearls open the seal in the trench.

## Cutscenes
Root cause of the clipping: most scenery is built with CanQuery off, so the camera's ray checks never saw it. Now every shot is tried beforehand against everything you can see (Shared camera check), and the authored
shots are flown in Studio by `Deploy("shots")`: it names every spot where the camera touches something or something stands in the picture. "no shot clips" is the only good answer. Run it after every map rebuild.

## The boss
King Peel (`FeatureLib/King`, `tools/w3/BigPeel`), the castle at the end of the map, alive. Opens at 40 of the 68 bunches in the four worlds; has 4 of his own. Three rounds: he slams, sweeps and bounces, then spits an alarm clock
that chases you; bring it back to him, his arms flop down, run up one, land in the crown. Four hearts, a lost round starts again, not the fight. Own fight for every player. His bunches: beat him, beat him unhurt, be thrown
by him, climb the loot hill.

## Coming back, and money that is not pay-to-win
- First minutes: 14 s film, one key to skip, dropped three steps from the first bunch. Funnel "FirstBunches" in the Creator Dashboard shows where people stop (1, 2, 3, 5, 8, 12, 20, 40 bunches).
- The film waits for `Player.Presence`, so Roblox's own pre-roll ads on phones do not eat it.
- Roblox's "notify me" prompt once, after the fourth bunch (`ExperienceNotificationService`).
- Bunches are the first number on the player list. Gifts at 2, 7, 15, 25, 40 and 55 minutes, daily crate, rewarded video and looks-only passes were already there; most passes still have id 0 in `Config.Shop` (owner creates them).

## State, 2026-12-18 night
Built and deployed. Run by script: whole boss fight, geysers, fish, turtle, pufferfish and alarm clock walls, banana planet, travel from the map. Entered and moved about in, not finished: theatre, Bark Walk, star chart, bottle. Built but never run: pearl door, clams, pressure puzzle, currents, trials with the new pickups, apple worm hole, chestnut and comet walls. Not played by a person, on a phone or with two players.
Assets: W7_Two 104440311461018, W7_King 115447638906296, W7_Core 132849245052724, W7_Hands 108986516070096, W7_Land 135779602034860, W7_Map 75406374821246, W7_Deep 95039482677886, W3_Code 115695877685259.
