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
| Starlight | boiler | run and jump | clockwork (no ropes) |

## Water (the standard for later seas)
Three bands by depth, each with its own colour, light, life and landmarks: sunny reef, the drop-off with the giant's lost things, the trench and its caves. Every cave has a second way out.
Fish on land: three flops, then Kevin is Kevin again.

## Things that open things
Boomers: a critter that blows up where you lead it (alarm clock, chestnut, pufferfish, baby comet). Cracked walls with the burst sign need one. Geysers share their pressure: cork one and the next goes higher.
Currents only a fish beats. Pearls open the seal in the trench.

## Cutscenes
Root cause of the clipping: most scenery is built with CanQuery off, so the camera's ray checks never saw it. Now every shot is tried beforehand against everything you can see (Shared camera check), and the authored
shots are checked in Studio by `tools/w3/ShotCheck`.
