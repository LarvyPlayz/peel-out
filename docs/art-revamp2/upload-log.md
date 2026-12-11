# Upload log — day run 2026-12-11

Open Cloud uploads through `open_cloud_invoke` (POST/PATCH `/assets/v1/assets`, polled `/assets/v1/operations/<id>`), creator user `11737093206`. Nothing touched the Studio place.

Time: 12:16 → 12:29 local (about 13 min).

## Counts

| | Count |
|---|---|
| GLBs uploaded (new Model ids, revision 1) | 164 |
| GLBs patched (new revision, same id) | 1 (`L2_House_B` → revision 2, id 91070080122600) |
| Texture maps uploaded (Image) | 8 |
| Skipped (over 20,000-tri part cap) | 0 |
| Pending moderation | 0 |
| Failed | 0 |

All 173 uploads were moderated **Approved**. `Petal_Detail.png` showed `Reviewing` at first and was Approved on a re-check a minute later.

## What went up

- **Ride kit (priority 1):** all 15.
- **Kite Run dressing (priority 2):** all of it, `L2_Deck*` included. `L2_LanternPost` already had an id from the pilot, so it was not uploaded again.
- **Peelhaven lobby and everything else `L2_*` (priority 3):** every manifest entry that had no id.
- **Late `L2_KR_*` arrivals:** 3 new entries showed up in the manifest during the run: `L2_KR_PierCapital_5`, `L2_KR_PierFoot_5` and `L2_KR_PierPost_12`. All 3 were uploaded. Every `L2_KR_*` GLB was uploaded after its latest file change.
- **Pinwheels:** `docs/art-revamp2/shots/blender/pass21/pinwheel_6views.png` existed when the rest of the queue was done, so `L2_PinwheelWheel_9` (119743100772073) and `L2_PinwheelWheel_12` (99261089930373) went up last. Note: their GLBs (12:22) are newer than `pinwheel_6views.png` (12:18).
- **Textures** (`assets/export/tex/asset_ids.json`): `Petal_Detail/Normal/Rough`, `Cloud_Detail/Normal/Rough`, `Skywater_Flow`, `Skywater_Caustic`. `Petal_Color` and `Cloud_Color` were not uploaded because the pattern in `materials.luau` ships `_Detail` for these (only Canvas/TealWood ship `_Color`). `Skywater_Still.png` was not on the list.

## Triangle cap

Every part of every uploaded GLB is at or under 20,000 triangles, based on the manifest. None were over.

## Where the ids are

- Models: `assets/export/asset_ids.json` (171 entries; day-run entries have the note `day run 2026-12-11`).
- Images: `assets/export/tex/asset_ids.json` → `maps`.

## Not done

- The new Petal/Cloud ids are not in `docs/art-revamp2/studio/materials.luau` yet. That is the next step for whoever builds those MaterialVariants.
- Every `L2_*` entry in the manifest now has an id. If more `L2_KR_*` exports land after 12:29, they need another upload pass.
