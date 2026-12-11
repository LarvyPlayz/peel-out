# Oracle Art Gate — Wave 1 reference gallery

Judge: Fable 5.2 · 2026-12-10 · 8 of 10 images (Set 3 not generated: Gemini capacity cap)
Criteria: `docs/big-revamp-master-plan.md` Appendix ("Judge for" / "Reject" per set) plus STYLE LOCK and MESH LOCK.
Images: `assets/refs/revamp/`

## Verdicts

| Set | Images | Verdict | Winner / canon | Blocks the build? |
|---|---|---|---|---|
| 1 Suncrest Plaza | `1A`, `1B` | **APPROVED WITH NOTES** | `1A` is canon for layout and roofs. `1B` is a materials/prop reference only: its roofs are overruled. | No. Redo `1B` when Gemini is back (prompt fix below), before the C2 slice screenshot. |
| 2 Starlight Courtyard | `2A`, `2B` | **APPROVED WITH NOTES** | `2B` is canon for kick walls, trampoline, fireflies and lighting. `2A` is canon for massing, tower top and mood. | No. |
| 3 Trampoline | none (`3A`/`3B` skipped) | **APPROVED TO BUILD without 3A/3B** | Royal blue pad (the `3A` look), taken from `2B` (primary) and `1B`. | No. Do not wait 4 hours. |
| 4 Glow kit | `4A`, `4B` | **APPROVED — split winner** | **Fungi: `4A`. Lantern: `4B`.** | No. |
| 5 Windmill | `5A`, `5B` | **APPROVED WITH NOTES** | `5A` ready as tower `hintImage`. `5B` ready as rotor modelling target. | No. |

No image shows sci-fi, neon edge lines, magma or zig-zag lava, text or UI. The two real criteria hits are the pitched roofs in `1B` and the bare firefly dots in `2A`.

## Set 1 — Suncrest Plaza

**`1A` aerial: passes every "Judge for" item.**
- One connected landmass with layered tan cliffs and grass overhang. The small specks in the sky are the distant islands the prompt asked for.
- Four different buildings around the courtyard with open corner lanes. They read as a village, not boxes: arches, awnings, shutters, timber posts and planters break every face.
- All four main roofs are flat terracotta terraces with a cream coping. The only pitched roof is the bell-tower cap, which the plan allows.
- Fountain with the gold banana statue is the clear focal point.
- The three Launch Deck gates differ: flowered timber, stucco with a mini-windmill, blue tile with string lights.
- Trampoline is small but reads correctly (black mat, blue ring) beside the market hall.
- Every glow has an object: wall lanterns, teal mushrooms, crystals. No floating lights.

**`1B` spawn-eye: hits a listed reject condition.**
- The gate house has a pitched terracotta tile roof, the pavilion has a pitched timber roof and the house behind it has a pitched tile roof. The prompt asked for a flat roof terrace, and "pitched roofs on the main buildings" is a reject.
- Everything else is good and worth keeping as reference: stucco and sandstone materials, the keystone lantern, the blank signboard, egg pedestals, banana trail, fountain rim, bell in the tower, and a trampoline that reads as a trampoline at once.

**Build notes**
- Roofs follow `1A` only. Nobody builds a sloped tile roof from `1B`.
- Lanterns hang from the arch keystone as in `1B`, not as wall sconces as in `1A`.
- The slide in `1B` stands on thin timber stilts. Build it as the solid tiled wedge the plan specifies.
- The trail bananas in `1B` are plain yellow. In game they stay the gold `GoldenBanana`.
- `1B` redo prompt change: replace the roof wording with "the gate house roof is completely flat with a low cream stone parapet and planter boxes; the pavilion roof is a flat timber deck; no sloped or tiled roof anywhere except the small cone cap of the bell tower".

## Set 2 — Starlight Courtyard

**Unmistakably blue hour: yes, both images.** Indigo sky, magenta-peach horizon, first stars, warm lantern pools against blue-violet shade.

**Distinct from the Hub: yes.** Lilac-grey plaster on dark stone, sandstone-grey flat roofs, stacked terraces and stairs, a teal tower cap. It does not read as Suncrest at night.

**Cream kick walls as the brightest verticals: `2B` yes, `2A` no.**
- `2B` nails it: a cream panel in a dark timber frame, lit by a bracket lantern, clearly the lightest wall in the frame.
- `2A` contains no cream panels at all. Every wall is lilac-grey, and the brightest verticals are the lit arch interiors. Kick-wall positions come from the fixed Flow Lab skeleton, so this does not block, but `2A` must not be used as the kick-wall reference.

**Zero edge lines: pass. Zero magma: pass. Zero floating dots: `2B` pass, `2A` fail.**
- `2A` draws the fireflies as bare yellow dots, and a few sit out over the cliff edge and in open sky. Those dots are not canon.
- `2B` shows the correct version: two winged fireflies inside the tree canopy. That is the `Flutter` target.
- Ground glow in both images sits directly under mushrooms and the pool, so it is cast light from an object, not floor glow.

**Build notes**
- Tower: the two images disagree. Canon is `2A` (teal tiled cap with a lit lantern room, rising from the gatehouse roof). A clock face from `2B` may sit below the lantern room with tick marks only, no numerals.
- Chevron: `2B` paints it across the full panel width, larger than the "small band" in the plan. Keep one matte amber band, no emissive, well under a fifth of the panel height.
- No terracotta in Starlight. `2B` has pitched red-tile roofs in the background and a small tile awning; leave them out.
- Pool: `2B` shows a raised stone kerb. Build the kerb flush so it is not a trip edge.
- Monkey-bar rungs are plain timber in `2A`. They stay yellow in game so the mechanic reads.

## Set 3 — Trampoline (no isolated image)

**Ruling: build `trampoline.py` now. `2B` plus the existing dimensions are enough.**

- `2B` shows the trampoline large, in three-quarter view, with every part the brief asks for: matte black mat at roughly 70% of the diameter, thick royal blue safety ring, grey steel tube legs, squat profile, no net, no visible springs. `1B` shows the same object from a second angle and agrees.
- The dimensions are already fixed by code, not by the image. `Kit.trampoline` uses a 10 × 1.4 × 10 hitbox with its top 0.7 above `pos`, and the plan sets the mesh at 10.6 wide with the pad top at 1.4. `common.py` already has `torus()` and `sweep()`.
- The Art Gate still happens: the Blender preview PNG is the gate image for this asset. If that preview fails, generate `3A` then.
- Variant decision: both scene images show the plain royal blue ring, so the blue pad is the winner by default. The two-tone `3B` look was never seen and is dropped.

**Modelling notes**
- Three named objects: `Frame` (ring plus legs), `Pad`, `Mat`. The top of `Mat` and `Pad` must sit exactly at the hitbox top.
- Four short, wide U-shaped tube legs as in the plan. `2B` draws them as a thin continuous zig-zag tube; do not copy that. Tube diameter at least 0.35 studs.
- Details the scene images are too small to show come from the `3A` prompt text: eight panel seams on the pad, thin yellow piping, one pale stitched ring on the mat.
- Height: use the plan's ratio (about one sixth of the diameter). `2B` draws it a little taller than that.
- One inconsistency to settle before modelling: the plan gives "pad top at 1.4" for Blender but "10.6 × 1.7 × 10.6" for the `generate_mesh` fallback. The hitbox says 1.4.

## Set 4 — Glow kit

**Winner: `4A` fungi + `4B` lantern.**

| | `4A` | `4B` |
|---|---|---|
| Fungi | **Winner.** Five smooth dome caps on stout stems, clear height steps, no fragile detail. | Seven caps, thinner stems, frilled skirts on every stem and visible gills under the flat cap. Too fussy to survive as chunky geometry at prop scale. |
| Lantern | Rounded glass needs curved panels. The hang point is a thin S-hook plus a chain link over a timber bar, which is close to the "chains or cords" reject, and the bar belongs to the world, not the prop. | **Winner.** Thick iron ring is an obvious, sturdy sway pivot. Six flat panels in a thick frame are trivial clean geometry for a `Neon` `Glass` part. It also matches the lanterns already drawn in `1B` and `2B`. |

**Halo check: both pass.** White background, no ground shadow, no rays, no bloom. Caps read as the glowing part by colour alone in both. The glass is opaque frosted amber in both.

**Modelling notes — `fungi_cluster.py` (from `4A`)**
- Five caps, tallest about twice the smallest, stems at least a third of the cap width.
- Caps one flat colour. The painted inner gradient is not modelled. The pale spots disappear under `Neon`, so make them separate faces or drop them.
- Mound: a rounded rock with one chunky moss cap. Leave out the thin grass blades.
- For variants B and C, change count and heights and borrow the single wide flat cap from `4B`, without skirts or gills.

**Modelling notes — `hanging_lantern.py` (from `4B`)**
- Pivot at the centre of the iron ring. Ring is a thick torus.
- `Glass` is six flat inset opaque panels, one flat colour. Do not model the bright centre gradient.
- Roof is one faceted six-sided cone. Skip the plank grooves. Tassel is one solid teardrop.

## Set 5 — Windmill

**`5A` is ready as the `hintImage` for the tower and cap.**
- Reads as a windmill at thumbnail size. Brick tower, fieldstone base, arched door, teal shutters, shingle cone cap with a finial, clear hub and axle.
- No balcony or gallery, as required. Pure white background, no shadow, no halo, no neon.
- Taper check passes: the body narrows to about two thirds of the base width, so at a 24-stud base it is about 16 studs under the cap and a 12-stud collision cylinder stays hidden.

**`5B` is ready as the modelling target for `windmill_rotor.py`.**
- Straight front view, four sails in a cross, hub dead centre so the pivot is obvious.
- Lattice bars are thick enough to model. Red and cream stripes are clear.

**Build notes**
- The sails in `5A` cover part of the tower front and cap, so the generator will invent what is behind them. Discard the generated sails as planned and check the tower face for leftover sail fragments or baked sail shapes.
- Keep the axle stub from `5A` as the rotor mount.
- Collision: the visible tower base is about twice the width of a 12-stud cylinder, so players could walk about 6 studs into the brick at ground level. Size the collider to the mesh at player height.
- Rotor: `5B` is canon over the one-sided ladder sails in `5A`. In `5B` each sail only touches the hub at a corner, so model one continuous thick stock through the hub per sail pair.
- Canvas: flat panels set slightly behind the lattice, stripes as separate colour faces, visible from both sides. Do not model the scalloped sag.
- `5B` carries no depth information. Take hub depth and axle length from `5A`.
- Rotor diameter is not specified in the plan. My estimate from `5A` is about 1.5 times the tower base width (roughly 36 studs at a 24-stud base). Tune it so the tips clear the gallery rim and the ground.

## Follow-ups

1. Start now: `trampoline.py`, `fungi_cluster.py` (`4A`), `hanging_lantern.py` (`4B`), `windmill_rotor.py` (`5B`), tower `generate_mesh` (`5A`).
2. When Gemini is back: redo `1B` only, with the flat-roof wording. `3A`/`3B` only if the trampoline preview fails.
3. Owner approves the winners (Phase B gate), then the family line-up screenshot.

Not checked: `2A` against the real Flow Lab collision layout (the skeleton is fixed in code, the image only locks the look), and whether `generate_mesh` separates the `5A` sails cleanly.
