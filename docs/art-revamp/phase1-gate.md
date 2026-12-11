# Phase 1 gate — 2026-12-10

**Verdict: FAIL** (S1, S3). Three small edits, no mesh rework. Shot in Play with GOLDEN live; nothing edited or saved.

## Checks

- Checksum 57530987 over 121: re-measured, unchanged.
- Hub holds 893 BaseParts (343 MeshParts); `Kit.count` 550 as reported, under 1100.
- Console: only Studio DataStore-access errors, no Luau errors.
- Yellow MeshParts: only the 21 golden bananas. Gold still means collect.
- All 15 windows and 4 arch rings sit 0.3 proud on the outward side, fronts showing. No floaters.

## Shots

| Shot | Verdict | Why |
|---|---|---|
| S1 | **FAIL** | 0 skyline islands visible (needs 3); far cloud ring missing; void is mauve-pink; a moon disc shows below the horizon |
| S2 | PASS | One ring, no sky in the corners, Gate House face sunlit, kick wall lightest, paving not blown |
| S3 | **FAIL** | Windows and lawn pass; roofs read maroon, not orange, under a 14° sun |
| S7 | PASS | Faceted lobed crown, two greens. The moon disc is in frame here too |

Two causes:
- **Render distance.** In this Studio session (quality Automatic) clouds 610 studs from the camera drew and ones at 718 did not. Only one isle azimuth is inside the S1 frame anyway.
- **Sun and haze.** Latitude −41.733 caps the sun at 24°; Decay `#FFF1DC` turns the void pink.

## Fix list (ranked)

1. **`WorldFX.client.luau`, `GOLDEN`.** Tested live; the void turned blue and the roofs orange.
   - `GeographicLatitude = -20`, `ClockTime = 15.0` (sun 31°, direction −0.51, 0.51, −0.69; Z still negative)
   - Atmosphere `Density = 0.22`, `Haze = 1.0`, `Decay = #CFE0FF`
   - Sky setup (line 98): `MoonAngularSize = 0`
2. **`Hub.luau`, skyline loop (line 810).** Untested.
   - Table becomes `{4.95, 320, 40}`, `{5.45, 300, 90}`, `{5.95, 300, 20}`, `{1.15, 330, 70}`, `{2.5, 340, 60}`
   - `Kit.visual` scale `nil` → `0.4`
   - Tint each part `Color:Lerp(hex("B8D0FD"), 0.5)` for the pale-blue silhouette
   - The first three land 537–558 studs from the S1 camera.
3. **`Hub.luau`, cloud rings (line 776).** Untested. Third ring `{8, 700, 0, 2.5}` → `{8, 340, -20, 1.7}`, angle offset `+ math.pi / 8` so it does not stack on the middle ring.

Then reshoot S1 and S3.

## Watch, not blocking

- Lawn `#99BD52` goes chartreuse in direct sun and the flower box reads hot orange. Recheck after fix 1.
- Market arch rings overlap the leaderboard frame by 3 studs (x 11…14); same footprint as the old voussoirs.
- Each RoundTree carries three empty `_Node` models from the import.

## Phase 2 top 3

1. **Underside.** The keel is still a smooth ellipsoid in S1. Replace the `Underside` blobs with the Heartroot mesh, cream glow `#FFF0C2`.
2. **Stone at eye level.** Paving and fountain read grey from the spawn. Use a honey flagstone variant; rebuild the fountain rim as `#D2AE7E` blocks.
3. **Cloud banks.** They read as icosphere clusters. Rebuild with 3–4 broad lobes per ref 05 and add a continuous cloud floor under the island.
