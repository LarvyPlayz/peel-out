# Nintendo maps, connectors, 2D sections, water, level structure

Evidence tags: [S] = fetched/searched source linked; [K] = general knowledge, not verified this pass (check before relying on exact numbers).
Searches mostly returned wikis and secondary articles; primary interviews gave little on map specifics. Gaps are listed at the end.

## 1. World map (Wonder / 3D World)
- Wonder's map is 3D and open to explore; the team included 3D Mario staff. Players can pick any course; difficulty is shown as stars. Other online players wander the map as non-interfering shadows. [S: [Ask the Developer](https://www.nintendo.com/sg/interview/aqmx/04.html)]
- Wonder map is one contiguous map (like NSMBU) with levels as 3D icons (like 3D World); each level is rated 1-5 stars. [S: [Mario Wiki](https://www.mariowiki.com/Super_Mario_Bros._Wonder)]
- Wonder Seeds are a key-item gate borrowed from 3D Mario (idea came from Super Mario Run work). [S: [Ask the Developer](https://www.nintendo.com/sg/interview/aqmx/04.html)]
- Gating objects live ON the map: Wonder Piranhas guard locked courses until you have enough seeds; each Royal Seed removes one Cloud Piranha; all Royal Seeds open Castle Bowser. [S: [Mario Wiki](https://www.mariowiki.com/Super_Mario_Bros._Wonder)]
- Map-side secrets: Captain Toad hides in most worlds (flower coin reward); Poplins in the overworld break rocks or build bridges for a coin price; Game Over spawns a golden Propeller Flower leading to a coin bonus level. [S: same]
- 3D World's free-roam map was called "a very important element" and let the team place harder levels more freely. [S: [search summary of Mario Wiki](https://mariowiki.com/World_1_(Super_Mario_3D_World))] Captain Toad puzzle courses sit on that map in World 1 and every second world. [S: same]
- Not verified: avatar speed, camera angle, node text, music, path-reveal animation, exact seed costs. [K] only: paths animate open after a clear, a fixed 3/4 high camera, big readable node icons, one stinger sound on entry.

## 2. Why the warp pipe works as glue
- Origin: Miyamoto saw a pipe sticking out of a wall in Kyoto; it solved how to get enemies and the player on and off screen simply. [S: [GamesRadar](https://gamesradar.com/games/super-mario/marios-iconic-pipes-only-exist-because-shigeru-miyamoto-happened-to-see-a-plastic-pipe-sticking-out-of-a-wall-while-wandering-the-streets-of-kyoto)]
- Miyamoto cared that Mario enters from the top, a single clear verb: stand on it, press down. [S: [Iwata Asks NSMB](https://iwataasks.nintendo.com/interviews/wii/nsmb/0/2)]
- Why it survives mismatched worlds [K, my analysis]: one silhouette (tube + wider rim), one saturated colour that no environment owns, one verb (down = go), one sound, and a promise that it always leads to somewhere different but safe. The world can reskin the surroundings; the object itself never changes.
- Odyssey keeps the rule but adds a variant: the 8-bit pipe is voxel-styled outside and NES-styled inside, appears in every kingdom except Cap and Dark Side, and the exit pipe rises from the ground. [S: [Mario Wiki 8-bit pipe](https://www.mariowiki.com/8-bit_pipe)]
- Other glue [K]: ? blocks, flags, coins, Moons. Common rule: the object is identical everywhere and its meaning never changes.

## 3. Themed 2D / 2.5D sections
- Odyssey: 2D sections are entered through 8-bit pipes, Mario turns 8-bit, and sections can wrap around tower walls while the 3D world stays visible. [S: [Twinfinite](https://twinfinite.net/news/nintendo-reveals-super-mario-odyssey-gameplay-amiibo-details-at-e3-2017/), [Power-Up Gaming Seaside 2D](https://powerup-gaming.com/2017/09/20/super-mario-odyssey-2d-section-seaside-kingdom)]
- Also in Odyssey: 2D blocks on walls (Roulette Tower) only reachable under the 8-bit effect, fish gather around a pipe in Bubblaine. [S: [2D block](https://www.mariowiki.com/2D%20block), [8-bit pipe](https://www.mariowiki.com/8-bit_pipe)]
- Odyssey's sections feel connected to the world rather than isolated, unlike Sunshine's. [S: Twinfinite]
- DK Tropical Freeze weaves water into mixed-gameplay levels; currents push into spikes, strong swim controls; Irate Eight is cited as a standout. [S: [search results](https://www.mariowiki.com/Tropical_Freeze)]
- Not verified: Link Between Worlds wall-merge, Kirby 2.5D specifics. [K] Wall-merge works because the same wall is a surface you already walk past in 3D/top-down.

## 4. Underwater / beach
- Subnautica: depth is the progression spine; materials tied to deeper biomes funnel you down. [S: [FeedMe.design summary](https://feedme.design/designing-with-depth-how-subnautica-turns-the-ocean-into-its-greatest-threat)]
- Lighting sets mood, sound lets you hear creatures first, shallows are a retreat, a lit reef whose floor "drops out like a cliff" is the threshold. Do not reveal everything: a fully visible world becomes "a diegetic menu". [S: [Game Developer](https://www.gamedeveloper.com/design/why-you-should-care-about-subnautica)]
- In dark water, wrecks serve as landmarks to avoid getting lost. [S: [radiator blog](https://www.blog.radiator.debacle.us/2018/02/mapping-sea-floors-of-subnautica.html)]
- Odyssey Seaside: Cheep Cheep capture is required for several moons (ocean trench holes, Lighthouse tunnel); Gushen fountains and a ledge moon with a flush button. [S: [Prima](https://primagames.com/eguides/super-mario-odyssey-eguide/seaside-kingdom/marios-itinerary), [Nintendo Life](https://www.nintendolife.com/guides/super-mario-odyssey-seaside-kingdom-power-moon-locations)]
- Gushen on land [S: [Mario Wiki Gushen](https://mariowiki.com/Gushen)]: without its water ball it turns dark gray, moves slowly, leaves a wet trail, and vanishes if released. Direct template for the "fish on land" question: weak, visibly wrong, quickly undone.
- Kingdoms use deliberately different styles and boxy, guiding geometry. [S: [Game Developer](https://gamedeveloper.com/design/what-are-devs-saying-about-the-design-of-i-super-mario-odyssey-i-)]
- Cheep Cheep on land [K]: it flops and returns Mario automatically; the user's "flop 3 times max, then revert" is consistent with this.

## 5. Geysers / spouts
- Captured Gushen jet: limited-time hover-like flight, refills on touching water, Moon, or checkpoint; spin to spray. [S: Mario Wiki Gushen]
- Not verified in this pass: exact rise/fall timing of fountains, Sunshine, TOTK. [K] What makes spouts fun: a visible column (readable width and height), a telegraph (bubbling, rumble, rising mist) before the surge, a soft landing spot on top, steerable air control, a splash and spray on the way out. Annoying: random timing, narrow columns, a launch that ignores your facing, no recovery net.

## 6. Galaxy planetoids
- Core idea: spherical fields plus gravity; Mario launches from one planet and lands on the next without a scene cut. [S: [Iwata Asks Galaxy](https://iwataasks.nintendo.com/interviews/wii/super_mario_galaxy/1/1)]
- A stray jump can be caught by a neighbouring planet's gravity, giving shortcuts. [S: Iwata Asks Galaxy 2]
- Sizes, per-planet content: not verified. [K] One small planet = one idea (a pole, a launch star, an inside-out shell); the underside holds a secret.

## 7. Four-step structure and object-to-object gating
- Intro (safe, no failure), develop, twist (unexpected use), conclude (drop it for the next mechanic). A full cycle in 3D World takes about five minutes. Hayashida credits kishotenketsu. [S: [Engadget](https://www.engadget.com/2015/03/17/super-mario-3d-world-design/), [Nintendo Life](https://www.nintendolife.com/news/2015/03/video_nintendos_four_step_stage_design_is_why_you_love_super_mario_games_so_much)]
- Odyssey: many moons have an intended capture solution but can be skipped with advanced movement; mechanics introduced then dropped is a criticism. [S: Game Developer Odyssey]
- Gating by object (Bob-omb breaks wall, captures required) is [K] and not source-verified here.

## Gaps
Wonder avatar speed/camera/node text, Link Between Worlds, Kirby, geyser timings, planet sizes, Nintendo's pipe-colour rationale were not found in sources.

## 25 rules we can apply
1. One connector object, identical in every world: same silhouette, colour, verb, sound; only its surroundings change.
2. Make the connector colour one no biome uses, so it always pops.
3. Every 2D entrance is a unique themed prop, but all share the same cue (a prompt plus a sound sting).
4. Keep a shared shape-language (rim or frame) across entrance variants so players read them as "the same kind of thing".
5. Surface the section is painted on is the world: coral wall, ship hull, cave wall, not a generic stage.
6. Each 2D section gets its own music variant of the world theme, not a new track.
7. Exit always returns the player to a visible, nearby spot in the 3D world.
8. Show the 2D section's goal from outside before entering (a glimpse through glass, silhouette on a wall).
9. Show difficulty on the map with 1-5 stars on every level node.
10. Map nodes: large icons, big readable name, star rating, collectible count when standing on it.
11. Mix paths and free roam: fixed paths between worlds, free roam inside a hub.
12. Put gate objects on the map itself (a guard that dissolves at N banana bunches), not in a menu.
13. After a clear, animate the newly opened path, with a short camera swing, before returning control.
14. Hide small secrets on the map (a friendly NPC, a rock only an NPC can break, a bonus on Game Over).
15. Seed total gates grow in steps, with one final gate before the finale.
16. Layer water by depth: lit shallows (safe), reef (landmarks), dark trench (reward, danger).
17. Each depth band owns a colour, a light level, a creature set, and one collectible type.
18. Put a visible threshold (cliff edge, drop-off) between known and unknown depth bands.
19. Light is the guide: glow plants, lit wrecks and shafts of light mark routes; darkness marks risk.
20. Place landmark silhouettes (wreck, spire, giant statue) visible from three or more areas for orientation.
21. Every cave has a loop or a shortcut back to the shallows; never a dead-end return trip.
22. Fish form on land: weak and visibly wrong, up to 3 flops, then revert and lose the power-up.
23. Geyser: wide readable column, 1 s telegraph (bubbles, rumble), soft top, steerable, splash on exit.
24. Each small planetoid or island teaches exactly one idea, with a secret on the underside.
25. Use the 4-step cycle per area (safe intro, develop, twist, conclude) and let objects open areas (a carried or captured thing breaks a wall, a power-up is required to pass).
