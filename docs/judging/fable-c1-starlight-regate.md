# Fable re-gate verdict — Phase C1 Starlight Courtyard (`Course_3`)

Judge: Fable (art director). Date: 2026-12-10. Supersedes the FAIL in `fable-c1-starlight-gate.md`.
Judged: `assets/preview/C1_Starlight_{Aerial_Dusk, Spawn_Dusk, Aerial_Day, Closeup_Dusk, SE_Underside, LivePowerup}.jpg` against `assets/refs/revamp/2A_starlight_aerial.jpg` and the 14 Zero-Obby rules.

## 1. Verdict

**PASS AFTER S1 + GLBS, with three small tweaks (T1–T3) to ride along on the same rebuild.**

- No rule fails on its own merits in these six frames. The seven hits from the first gate (1, 3, 4, 5, 9, 10, 13) are cleared or downgraded to amber.
- Rule 11 is hit in four of the six frames, but only by the neighbour maps that the queued `OZ = 6000` rebuild moves away. It needs a re-shoot to confirm (see §4).
- Rule 1 passes by the letter: no flat underside is left. The look does not yet match 2A. The corner lobes read as pontoons and the keel as a saucer. Both come from my own B1 numbers, not from Opus's build. T1 fixes them.
- T1–T3 are decor or colour only. None touches a collision part, so checksum `646949750` over 67 parts holds.

## 2. How this was checked

| Claim | Evidence |
|---|---|
| Visual reads | The six screenshots and ref 2A. The previous screenshots were overwritten (same file names), so "before" is my written description in the first verdict, not a side-by-side. |
| Items too small to resolve in the aerials (start gate and bunting, board posts / sill / cap, sign clearance, kick-wall base and cap) | Confirmed in source only: `Kit.luau:710–726`, `FlowLab.luau:240–249`, `Kit.luau:249–250`. **Not seen at readable size.** |
| B11 colour, B13 values, B3 light values | Read from `FlowLab.luau:388`, `WorldFX.client.luau:33–35`, `PowerupService.luau:10–41`. |
| `OZ = 6000` | Present at `FlowLab.luau:43`. Not yet built or shot. |

Not checked: motion (sway, fireflies, water, fungi), the T1–T3 numbers below (starting values, not rendered), and whether 6,000 studs hides the neighbours in daylight.

## 3. Scorecard — 14 Zero-Obby rules

| # | Rule | Gate 1 | Now | Note |
|---|---|---|---|---|
| 1 | Flat underside | FAIL | **PASS AFTER GLBS** + T1 | Uniform skirt band and one hem line round the island. Faces are still fallback wedges. Corners and keel: T1. |
| 2 | Visible truss | pass | **PASS** | Ivy reads as a leafy patch, not a grid. |
| 3 | Glowing floor square or disc | FAIL | **PASS** | Start is a stone medallion (source). Pool reads as dark water with a kerb and a lantern reflection. Compass inlay is matte. |
| 4 | Slab with no base or cap | FAIL | **PASS** | Board has posts, sill and cap; kick walls have base and coping (source; coping line visible in SE). |
| 5 | Empty flat top over 30 studs | FAIL | **PASS** | Inlay, tree and cypress on both roofs. Inlay is clear at dusk, faint by day. |
| 6 | Sheer face without banding | pass | **PASS** | Unchanged. |
| 7 | Neon line on structure | pass | **PASS** | The teal line at deck level reads as painted trim, not glow. |
| 8 | Speckle or zig-zag texture | pass | **PASS (watch)** | Herringbone is strong at player eye in Closeup. It is real brick paving, so it stays. |
| 9 | Floating text | FAIL | **PASS** | "STARLIGHT COURTYARD" in cream on timber, grounded. |
| 10 | Ball tree / one-ellipsoid cloud | FAIL | **AMBER (as agreed)** | Six-lobe dark crowns read as trees. Stays amber until the wave-2 tree mesh. Some cloud clusters still flatten to one ellipse from above. |
| 11 | Another map in view | pass | **PASS AFTER S1** | Hub and legacy courses show in Aerial Dusk, Aerial Day, SE and through the arch in Closeup. |
| 12 | Beige banana | pass | **PASS** | Gold-orange with a dark outline in both dusk close shots. |
| 13 | Glow that is not an object | FAIL | **PASS** + T2 | Pole, brass foot, iron cap: it is a lamp. Globe and light are still too hot. |
| 14 | Pad reads as launchpad | pass | **PASS AFTER GLBS** | Fallback already reads as a trampoline. |

## 4. Fix-by-fix (B1–B14)

| Fix | Result | What I see |
|---|---|---|
| B1 skirts, corners, keel | **TWEAK (T1)** | Skirt band: good, one height, one hem. Corners: nine glossy eggs, fattest at mid-height where the wedges are thinnest, so they read as floats. Keel: its widest ring sits 35 studs below the hem, so the island pinches in and bulges out again; a specular highlight makes it plastic. |
| B2 trees | **PASS (amber)** | See rule 10. |
| B3 power-up lantern | **PASS + T2** | Physical object, rule 13 cleared. The globe blooms to a featureless disc that swallows the cap, and the light paints a lime pool on warm paving. |
| B4 start medallion + gate | **PASS** | Medallion visible on the Summit roof. Gate and bunting confirmed in source only. |
| B5 leaderboard + sign | **PASS** | Title, colours and grounding correct. Opus moved the sign to z −53.8 because my z −54.6 clipped the board by 0.4. That correction is right. |
| B6 kick-wall base and cap | **PASS** | Source, plus the coping line in SE. |
| B7 reflecting pool | **PASS** | The best single fix. Reads as water. |
| B8 roof inlays + cypresses | **PASS** | Optional: darken the inlay to about `A79E9C` if it should read by day. |
| B9 voussoirs + pillar bases | **PASS** | Reads as one stone arch ring, darker than the kick walls. Base course visible. "Cream = kick" is restored. |
| B10 iron lamp posts | **PASS** | Iron post with a hanging lantern. Becomes the Blender lantern on import. |
| Winged fireflies | **PASS (stills only)** | Small warm dashes. One shows a square pale wing as big as its body. Judge in the motion clip. |
| B11 bridge wood | **TWEAK (T3)** | Now reads as lit planks, not magma. But the underside is still the hottest area in Spawn Dusk. |
| B12 ivy | **PASS** | Plaid is gone. |
| B13 dusk grade | **PASS at player eye; open on the aerial** | Player-eye frames are right: navy sky, stars, warm pools. Aerial Dusk is still one electric violet with near-black outer faces, against 2A's navy-to-peach. See below. |
| B14 clouds | **PASS, minor** | Right-hand clusters are lumpy. Two on the left still read as single ellipses from above. Not blocking. |

**On the Aerial Dusk violet.** The B13 values are in `WorldFX.client.luau`, which only runs in Play. If that aerial was captured in Edit mode it does not show the new grade at all. Confirm how it was shot. If it was shot in Play, the violet comes from the sky below the horizon and the missing fill light, and both need a further pass before the thumbnail shot. This does not block the gate: no player sees this angle in a round.

**On S1.** Do not assume 6,000 studs hides the neighbours. At that range a 200-stud island is still a few dozen pixels wide in daylight unless haze or streaming removes it. Check Aerial Day and SE after the rebuild; rule 11 is only cleared when those two frames are clean.

## 5. Remaining tweaks

All three are decor or colour. Numbers are starting values that I have not rendered; tune by eye.

**T1 — Corners and keel. `FlowLab.luau:534–538`.**

Rule for the eye: below the skirt hem the silhouette must only get narrower, never wider.

```lua
-- corners: pulled 3 studs in on both axes, slimmer, matte. sx/sz = sign of the corner's x/z.
blob("CliffCorner", L(c[1] - sx * 3, c[3] - 14, c[2] - sz * 3), Vector3.new(15, 28, 15), ROCK, SAND_M)

-- keel: three tiers, each narrower, all tops at or below −34 (fall-reset plane)
blob("Keel", L(0, -43, 0), Vector3.new(178, 18, 178), hex("34325A"), SAND_M) -- shoulder, widest ring 14 below the hem
blob("Keel", L(4, -60, -3), Vector3.new(132, 52, 126), hex("302E54"), SAND_M) -- belly
blob("Keel", L(9, -84, -7), Vector3.new(74, 66, 68), hex("2C2A4E"), SAND_M)   -- root
```

Net +1 part. The lobes are a stopgap. Re-judge them against the stratified `CliffSkirt` GLBs after import; smooth eggs beside layered rock will probably clash. If they do, the `CliffSkirt_Corner` mesh I listed as optional becomes a wave-2 requirement before Phase D sign-off, alongside the tree mesh.

**T2 — Power-up lantern. `PowerupService.luau:26–34`.** Touch ball size and height unchanged.

- Globe: keep Neon, darken the part colour about 25% (`color:Lerp(Color3.new(), 0.25)`) so the sphere keeps its shape instead of whiting out.
- Light: `Brightness 1.2 → 0.8`, `Range 10 → 8`, and set the light colour to the kind colour lerped 50% toward lantern amber, so the deck is not painted lime, cyan or pink.
- Optional: one thin iron band round the globe's equator (non-colliding, non-touch).
- Unidentified: a pale tile with a dark crack-like line at the pole's foot in `LivePowerup`. It is not the spawn marker (that is transparent, `FlowLab.luau:674`). Opus to identify it in Studio.

**T3 — Bridge underside. `FlowLab.luau:388`.** `8A6242` → about `76604F` (greyer walnut). Done when a lantern, not the soffit, is the hottest thing in Spawn Dusk.

## 6. Re-shoot after the rebuild

Same six frames. Pass conditions:

1. Aerial Day and SE: no other map visible.
2. SE: no pinch-and-bulge under the hem; corners read as rock.
3. LivePowerup: the globe shows a sphere, not a white disc.
4. Add one frame of the Summit roof at player eye, so the start gate, bunting, board posts and sign clearance are seen and not only read from source.
5. The motion clip Phase D still needs.
