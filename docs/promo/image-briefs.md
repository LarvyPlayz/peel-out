# Key art and thumbnail briefs (for the GPT astra paint-over job)

**Status:** briefs written 2026-12-11. Waiting for GPT (usage limit until ~16:16) and, ideally, for Fable's dressed Kite Run (HANDOFF §8).
**Job:** `delegate_task` → providerInstanceId `codex`, model `gpt-6.2-astra`, reasoningEffort `low`. One job per round; all five images per round.
**Rounds:** r0 → Promo review (named fixes) → r1 → review → r2 if anything is still named. Open every image before accepting it. Keep every round on disk: `docs/promo/art/<name>_r<N>.png`.

## Truth rule (Roblox thumbnail policy + our own rule)
Every image is a **paint-over of a real Studio frame**. Keep the camera, composition, layout, the character's pose, and the position of every deck, rail, rope, post and banana exactly. Repaint only surfaces, light and finish, toward the approved dressed look. Don't add new geometry, platforms, routes, characters or creatures. Don't put fake UI on it. A player who opens the game must recognise the place.
- **Better base:** if the dressed course has landed, re-shoot the same angles in Play (recipe: `promo/capture/`) and paint over those instead. The truth gap then shrinks to finish only.

## Inputs for every image
1. The base Studio frame (listed per image below).
2. **Look target:** `docs/art-revamp2/refs/key/KR1_kiterun_start_paintover_r1.png` (approved paint-over of the start deck: plank decks with scroll-end beams on one fat carved post, pink stucco workshops with quoins and teal shutters plus vines, a calm aqua basin with a stone kerb, goal-post gantries).
3. **Ride kit:** `docs/art-revamp2/refs/kit/S21_rides_kit.png`, `S22b_kite_kit_r1.png` (teal grab bar, rope look).
4. **Character:** the Zippit as it appears in the base frame (round-eared caramel critter, cream sweater). Keep it on-model; don't redesign it.

## Shared style rules (put them in every prompt)
- Soft world, loud gameplay. Calm, low-saturation pastel world (warm stucco pink, timber, pale stone, lavender sky). Saturation and glow go **only** on things you interact with.
- **Gold or saturated yellow = bananas only.** Nothing else gold: no gold trim, gold sun rays or gold text.
- Teal = ride grab bars and rail bands only. Pink = portals.
- Magic comes from golden-hour light, haze and bloom, not neon. No floating orbs and no random particles.
- Hand-crafted stylised finish (painted wood grain, chunky bevels, soft AO), "made by one person". It must not look like default Roblox blocks, and it must not look like any other game.
- Original IP only: no logos, characters or art style of other games.

## Deliverables
| ID | Size | Base frame (real Studio) | What it sells | Notes |
|---|---|---|---|---|
| **T1 "Ride the line"** | 1920×1080 | `docs/art-revamp2/shots/kiterun/06_third_person_zip.jpg` | Zipline speed | Zippit hangs from the teal bar; motion streaks stay as in-game speed lines; banana on the left deck stays gold. Remove the HUD. |
| **T2 "Grind"** | 1920×1080 | `docs/art-revamp2/shots/kiterun/13_rail_3p_pose.jpg` | Rail grind at sunset | Rail = timber with the teal band; sun disc behind; the basin below repainted per KR1. Remove the HUD. |
| **T3 "Swing"** | 1920×1080 | `docs/art-revamp2/shots/kiterun/12_post_3p_hands.jpg` | Ribbon Post swing | Teal grip ring around the character; carved post per kit; keep both bananas. Remove the HUD. |
| **I1 icon** | 512×512 | crop of the Zippit's face from `13_rail_3p_pose.jpg` | Character + speed | Head and shoulders, three-quarter view, one teal rail streak behind, plain lavender-to-peach backdrop. No text: the icon must read at 50 px. |
| **K1 banner** | 3840×1280 (3:1) | `docs/art-revamp2/shots/kiterun/14_start_rope.jpg` (start deck, wide) **or** a dressed re-shoot of the course overview | The world + title | Title "PEEL OUT" in the right third, chunky rounded hand-lettered wordmark in cream with a timber-brown outline (NOT gold). Leave sky space for it. |

Roblox also accepts thumbnails at 768×432. Export a downscaled copy of each T image as `*_768.png`.

## Review checklist (the Promo Producer fills this in per round)
1. Same composition as the base frame? Overlay at 50 % and check that decks, rails, posts and bananas line up.
2. Gold only on bananas?
3. Is any element missing from the base frame, or added to it?
4. Does the character stay on-model?
5. Does it read at thumbnail size (downscale to 384 px wide)?
6. Is the title lettering legible (banner only)?
