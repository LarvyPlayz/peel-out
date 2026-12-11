# Kite Run — art plan (Oracle, 2026-12-11). Look target: `refs/key/KR1_kiterun_start_paintover_r1.png`

Rule set: material system v3.1, one hand, soft world / loud gameplay (colour + glow only on things you use), visual meshes
never collide, collision stays the greybox Parts (their sizes are the locked layout). Everything textured; exceptions = glow,
water, far scenery, VFX. Each piece below has a reason (style.md §8b).

## How each kind of greybox piece is dressed
| Greybox | Becomes | How |
|---|---|---|
| Solid blocks (M, G, C, W, T1) and the low parapets | pink-stucco **kite workshops** with flat roofs you run on (S18 / KR1) | the Part stays visible: `L2_Stucco` variant, stucco mid colour; a thin non-colliding `L2_Flagstone` slab on the roof; trims as instanced meshes: `L2_KR_Quoin_12` up every corner, `L2_KR_Coping_12` flat stone edge round the roof (flat: you run over it — no fake rail), `L2_FootSkirt_A` lavender foot, stick-ons `L2_KR_Window`, `L2_KR_Door`, `L2_VineDrape_A/B`, `L2_Blossom`, `L2_KR_LampBracket` + `L2_HangingPod` (separate instance, tag `Sway`) |
| Decks on piers (S, A, B, D, E, F, H, N, Perch, Pier, K1, Q, lane, Crow's Nest) | **plank pier decks** on one fat carved post | deck Part: `L2_Planks`, timber colour; `L2_KR_DeckEdge_12` edge beams with bronze straps along the sides, `L2_KR_DeckScroll` at the corners; pier Part becomes a round Part with `L2_Bark` + `L2_KR_PierFoot` (stone foot at the waterline) + `L2_KR_PierCapital` (bracket fan under the deck) |
| Basin + rim | calm shallow **skywater pool** with a stone kerb | Part: aqua (not Neon — a 150-stud Neon floor would shout louder than the gameplay) + a slow-scrolling `Skywater_Caustic` Texture on top (tag `WaterFlow`); rim Part `L2_StoneFace` + `L2_KR_Coping_12` |
| Tall fences (FenceS / W / E, sail wall behind Q, MWall) | **windbreak sails** (`L2_SailWall_26`) | the collision Part turns invisible; sail walls stand in a row in front of it, scaled to its length |
| Kick walls | the game's flat cream rectangle with one amber band (unchanged, Kit) | `L2_Peel` variant on the Kit parts |
| Kite Lines | `L2_ZipGantry_16` / `L2_ZipGantryStop_13`, `L2_ZipRope_8` tiled along the span, `L2_ZipTrolley` (moving) | at the builder's anchors; trolley pivot = flat yaw only |
| Peel Rails | `L2_Rail_12` modules, `L2_RailPost(_6)`, `L2_RailEnd` | posts stand on small stone feet in the water / on decks |
| Ribbon Posts | `L2_RibbonPost` + `L2_RibbonArm` (moving) | |
| Pinwheels | `L2_PinwheelPost` + `L2_PinwheelWheel_9 / _12` (moving) | |
| Glide Kite | `L2_GlideKite` (moving) + `L2_KitePerch` | |
| Duck beam | `L2_DuckBeam_6` | |
| Trampolines, signs, bananas, swing ring | Kit's own visuals (already real objects) | |

## Backdrop and life (restrained; each has a reason)
- LANTERN lighting (WorldFX does it within 420 of O). Cloud sea below (`L2_CloudFloor`), 3–4 cloud banks, 2 far isles: the
  course floats in the same sky as Peelhaven.
- Far kites on `L2_KiteMast_Sway` at three corners of the basin: a kite village flies kites; they also mark the wind.
- Lantern pods on brackets at every deck that starts a ride (light = "start here"); `Sway` + `GlowBreathe`.
- `FlutterZone` (butterflies) on the two rest decks (F, Q); `FireflyZone` low over the water at the recovery trampolines (they
  mark the way back).
- The pinwheels turn; the candy ropes and teal bars are the only saturated things besides bananas.

## New pieces needed (Blender, "KR kit B") — small, instanced, size-independent of the layout
`L2_KR_Quoin_12`, `L2_KR_Coping_12` (+ `_Corner`), `L2_KR_Window`, `L2_KR_Door`, `L2_KR_LampBracket`, `L2_KR_DeckEdge_12`,
`L2_KR_DeckScroll`, `L2_KR_PierFoot`, `L2_KR_PierCapital`, texture `Skywater_Caustic.png`.

## Checks
Play screenshots from fixed player-height cameras (start deck = KR1's camera; F looking at Pinwheel 1; pier looking along the
glide; Q looking at the big wheel; T1 looking down Kite Line 3; third person on each ride) side by side with KR1 / S22; phone
cost: frame time, triangle count, draw calls, texture memory against style.md §6.
