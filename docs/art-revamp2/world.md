# PEEL OUT — one world, six places (draft v0, design only)

Status: **draft**. Images for each area go through the same loop as the lobby (scene → kit sheet → Oracle notes → regenerate, ≥ 2 rounds) in `refs/world/`. Only the lobby is built this run.

## The idea that ties it together

The whole game is **one sky archipelago grown from one plant**. Every island hangs off the same Heartroot system; you can see its roots under every keel and its skywater in every channel. Each place is a different *part of the plant* at a different *hour*, built from the **same kit and the same materials** (docs/art-revamp2/style.md, material sheet S13). An area may change exactly three things:

1. **Hour** — its lighting preset.
2. **Accent** — one banner/flower colour from the approved accent list, used on bunting, awnings, blossoms and its gate pennant.
3. **Signature set piece** — one big shape only it has.

It may never change: the peel-curl ending, the three-tone warm-top/lavender-foot painting, the stone/timber/roof/bark/leaf/rock materials, the lantern-pods, skywater, the gate family, gameplay readables (cream kick blocks with an amber stripe, blue trampoline, bronze ring with cyan band, gold = collectible only).

## Layout rule
The scene images in `refs/world/` show each area's LOOK only. Their layouts are not to be built: image generators draw pads that launch at nothing, stairs to nowhere and rings with no landing. Each area's layout is designed from gameplay first (route graph from `Shared/Config.luau` numbers, every element with a purpose, landing and destination, line of sight to the next node, run in Play), then dressed with this kit. Known layout nonsense in the current images, not to be copied: Rootdeep's trampoline aimed at a waterfall, its stair climbing to a floating ring, and the trampoline beside that ring.

## Places

| # | Place | Mode | Plant part | Hour | Accent | Signature |
|---|---|---|---|---|---|---|
| 1 | **Peelhaven** | Lobby | The crown | Lantern hour | Coral + teal | The Great Peel over the root hall |
| 2 | **Sprout Steps** | Practice park | Seedlings | Fresh morning | Mint + blossom pink | A nursery of sapling stacks: tall rock stacks each capped with a garden and one baby peel-sprout; gentle, wide, forgiving |
| 3 | **Windward Terraces** | First speedrun course | The leaves | Bright afternoon | Sky blue + cream | Leaf-sail windmills on stepped farm terraces; skywater aqueduct slides |
| 4 | **Rootdeep** | Speedrun course 2 | The roots | Blue hour, under the island | Aqua + lavender | A hanging village inside the root tangle beneath an island: kick chimneys between roots, pod lanterns the main light |
| 5 | **Low Market** | Tag arena | The trunk town | Golden afternoon | Coral + canvas | Dense flat rooftops, awnings, canal bridges, one bell tower with a peel-petal cap |
| 6 | **Kiteworks** | Tag arena | The seeds on the wind | Breezy clear day | Teal + coral ribbons | Kite-makers' cliff workshops: stepped roofs, windsock lines that mark routes, kite-line grapple rings |

## Transitions

- **Gates.** Every exit from the lobby is the same horned gate with a standing sheet of skywater. A pennant and the blossom colour beside it carry the destination's accent; a carved glyph on the keystone shows its plant part (crown, sprout, leaf, root, trunk, seed).
- **The Peelway.** Stepping through, you arrive on a short root-bridge under a matching arrival gate, with the Great Peel visible small on the horizon behind you. Every area keeps the Peelhaven crown in its skyline, so you always know where home is.
- **Hour as distance.** Lighting presets blend over 1.2 s at the gate (already supported by WorldFX).

## Reuse table (what each place takes from the lobby kit)

| Kit family | Sprout Steps | Windward | Rootdeep | Low Market | Kiteworks |
|---|---|---|---|---|---|
| Stone kit (flagstone, ashlar, balustrade, stairs) | paths, pad rings | terrace walls, aqueduct | stair fragments | everything | workshop bases |
| Houses / roofs | one gatehouse | farm sheds, mill bodies | hanging huts | whole kit, denser | workshops with long eaves |
| Heartroot roots | small curls | root bridges | everywhere, giant | under bridges | cliff anchors |
| Foliage | saplings, leaf rosettes | crop rows, palms | hanging vines, fungi | planters | wind-bent palms |
| Rock / island | rock stacks | terraced keel | inverted keel | low keel | tall cliffs |
| Sky set | same clouds, low | same, high | cloud floor close below | same | streaming wisps |
| Props | few | carts, sacks, barrels | pods, rope | all | spools, kites, windsocks |
| Gameplay readables | identical everywhere | | | | |

New meshes an area needs beyond the lobby kit should be ≤ 8.

## Oracle review of world round 0 (2026-12-10) → notes for round 1 (queued in gpt-todo.md)

Verdict: **the lobby kit extends.** The same houses, gates, balustrades, bollards, kick blocks, trampolines, cranes and skywater carry every area, and each reads as a different place. Images: `refs/world/`.

| Image | Verdict | Round-1 notes |
|---|---|---|
| W1 Sprout Steps scene r1 | Accept direction | Still too warm: make it true fresh morning (pale blue sky, cool light); more empty space between stacks so routes read. |
| W2 Windward Terraces scene r1 | **Strong: target.** Leaf-sail windmills, aqueduct slide, terraces, lobby tree on the horizon. | Crops read yellow-gold: make them green/cream (gold = collectible only). |
| W3 Rootdeep scene | **Strong: target.** Blue hour under the roots, pods and skywater as light. | Add a clearer kick-chimney route; teal seed-pod lanterns are a good area-specific variant: keep. |
| W4 Low Market, W5 Kiteworks, W6 gate transition | Accept (light review) | W6 repeats the Peel tree in the foreground: only the horizon one stays. |
| W4k Low Market kit | **Accept: this is the reuse proof** (row 1 = Blender houses, balustrade, awning, crates; row 2 = bell cap, canal bridge, canal kerb, awnings). | Bell is gold: make it dark bronze. |
| W2k, W3k | Redo at 3:2 (came out 3:1). | — |
| W6k gates kit | Accept with note | GrandGate must stay stone-topped (no coral roof trim); pennant + keystone glyph are the only differences between gates. |
| W7 world map | Accept direction | Rootdeep is drawn as a ship: it must be the underside of an island. Give each island its own hour (currently all sunset). Six places, not seven. |

New pieces confirmed for later areas (≤ 8 each, same materials): leaf-sail windmill + aqueduct arch (Windward); hanging hut cradle, root walkway, teal seed-pod lantern (Rootdeep); bell cap, canal bridge, canal kerb (Low Market); kite line + spool, long-eave workshop roof (Kiteworks); sapling stack cap, baby peel-sprout (Sprout Steps); pennant + six keystone glyphs (gates).

## Oracle review of world round 1 (2026-12-10)
Named fixes that landed: W1_r2 is a true fresh morning with open air between the stacks and uses the Blender house; W7_r1 shows exactly six places with Rootdeep hanging under its island and the lobby tree at the centre; all kit sheets are 3:2 with a reuse row and a new-pieces row.
Still open (round 2, only these): the Low Market bell is still gold on W7_r1 (must be dark bronze); W3_r1's masonry flue hides the kick chimney between the two kick blocks; W1k lacks the sapling stack cap on its own; W2k/W3k/W5k/W6k have extra rows (trim to two). W1 and W2 have had two revision rounds; W3–W7 and the kits have had one.
Reminder (layout rule above): these scenes are LOOK targets. No route in them is to be built as drawn.
