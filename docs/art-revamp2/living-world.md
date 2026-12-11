# Lobby2 — living-world effects (reuse of WorldFX tags)

Owner (2026-12-10): reuse the living-world effects already in `src/StarterPlayer/StarterPlayerScripts/WorldFX.client.luau`; new lanterns must swing; butterflies as at the old Hub spawn. Contracts read from WorldFX (lines 346–549): effects animate only within 300 studs of the camera; only the 4 nearest `GlowBreathe` props keep a PointLight.

| Tag | Contract (attributes) | Where in Lobby2 | Why |
|---|---|---|---|
| `Sway` | `AngleDeg` (6), `Period` (3): pendulum about the **top of the instance's bounds**, random phase, child lights flicker ±8% | Every hanging lantern-pod: `L2_HangingPod` on lantern posts, bollards, balustrade ends, house and stall brackets, gate keystones; `L2_HR_PodCluster` under roots, deck rim and crown; `L2_Bunting`; `L2_Kite_A/B` (AngleDeg 10, Period 5); `L2_HR_BananaBunch` (AngleDeg 3, Period 5) | The lanterns are the scene's lights; swinging lights make the whole plaza breathe. **Requires each swinging thing to be its own instance hung from its top**, not baked into a post or wall mesh. |
| `GlowBreathe` | `Period` (4): Neon parts and PointLights breathe, phase by position | Spawn-pad rings, skywater channel sheets, portal sheets, the Peel's glow core, cascade water | Soft life in everything that glows; costs no extra lights beyond the 4 nearest. |
| `WaterFlow` | `Speed` (1.5): child Textures scroll in V; see-through surfaces ripple; mist emitters only up close | Cascade falls, rim `L2_FallSheet`s (+ a mist marker at lip and foot via `Kit.waterfallMist`), the slide's water bed | Water that moves; mist only near the camera. |
| `Spin` | (see WorldFX line 381) | Golden bananas already use it via `Kit.banana`; nothing else in Lobby2 | Spin is reserved for collectibles so "it spins" keeps meaning "grab it". |
| `FlutterZone` | `Radius` (10): butterflies on figure-8 paths | Spawn terrace flower beds (2), each garden bed by the market (2), Sprout Garden (3), the cascade edges (2) | The butterflies the owner misses from the old Hub spawn. |
| `FireflyZone` | `Radius` (10) | Under the root hall arches (3), the lookout deck (1), Lantern Wharf dock (2), under the Peel (1) | Lantern hour is dusk: fireflies where it is shadowed. `Kit.fireflies` already makes the marker. |
| Ambient sky dust | automatic, follows the camera | everywhere | Already running; its cream colour suits the preset. |

Budget check to run in the first Studio build: emitters and lights these add must stay inside style.md §6 (≤ 24 PointLights, ≤ 30 emitters); `Sway` lights are the lantern lights already counted.

## New effects (Oracle; built with the Studio dress pass)

Owner (2026-12-10): new effects are welcome but must be **intentional and restrained**: each has to make sense in the world (a real creature or object with a reason to be there), add immersion, and not do too much. Fewer, purposeful effects beat many. Every effect is judged against that test, here and again in review of the built scene.

The first draft had nine. Judged against the test, **four stay**:

| # | Effect | Why it makes sense in the world | Where | Restraint / cost |
|---|---|---|---|---|
| N1 | **Peel-fall**: now and then a peel-shaped petal spirals down from the crown | A tree sheds. It ties the crown to the plaza and shows the wind | Under the Peel only | 1 emitter, Rate ≤ 2; never more than ~6 petals in the air |
| N2 | **Wade rings**: ripples round your feet and a small splash when you land in a pool | Water reacts to what touches it; a missed hop becomes a moment | Cascade pools | One shared emitter moved to the player only while their feet are under a pool surface; nothing when dry |
| N3 | **Gust**: every 20–30 s one soft gust crosses the lobby west → east | Wind on a sky island. Bunting, windsocks, kites, pods and big leaves lean together, so the place reads as one air | Everything already tagged `Sway` | No new instances: a travelling phase on `Sway` amplitude (+ ~40% for two seconds); no particles |
| N4 | **Skyfish**: a few small glowing fish in the skywater, sometimes darting up a fall | Living water has something living in it. The lobby's one creature of its own | The two upper cascade pools and the two rim falls nearest the spawn | 4 emitters, Rate ≤ 1 each: you notice one every few seconds, not a shoal; gated by the `WaterFlow` distance rule |

Totals: ≤ 6 new ParticleEmitters, 0 Beams, 0 lights.

**Cut, with the reason:**
- Skywater glints on Beams — the water's motion is already the `WaterFlow` scroll; a second effect on the same surface is piling on.
- Lantern greeting (pods brighten as you pass) — lanterns have no reason to notice anyone.
- Gate draw (motes pulled into portals) — the portal sheet already swirls; decoration for its own sake.
- Spawn bloom, crest dust — game-feel juice, not world; the existing Juice bursts cover landings.
- Fog wisps, sparkle fields, a second flying creature — no job.

Hook points (pass 6): `lantern-hooks.json` lists, per asset, where each `L2_HangingPod` top pivot goes (local studs, Roblox axes, relative to the asset pivot), its fitted scale, the free drop under it and the ±6° swing gap; `ok: false` hooks need a smaller pod or a moved bracket (see `note`). Made by `src/art/blender/l2_lantern_hooks.py`; check sheet `shots/blender/pass6/lantern_hooks.png`.
