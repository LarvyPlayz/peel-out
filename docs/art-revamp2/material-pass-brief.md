# Family material pass — shared brief (read in full before starting)

You are reworking one family of Blender models for "Peelhaven", the lobby of an original Roblox parkour game. The shapes are approved. The art director has named, per asset, exactly what is missing against the approved targets. **Fix the named gaps and apply the material system. Do nothing else**: no redesigns, no new assets except the ones listed as NEW for your family, no changes to approved silhouettes, sizes, pivots, footprints, facing or names.

## Read first
1. `docs/art-revamp2/refs/review-models-pass1.md` — the section for your family is your task list. Each line is a named gap you must close and report on.
2. `docs/art-revamp2/material-pass-guide.md` — how to convert a script with `src/art/blender/l2_mat.py` (split by material, calibration, wear, which material for which surface, budgets, commands, mistakes already hit).
3. `docs/art-revamp2/style.md` (§2 signatures, §4 palette, §5 materials, §6 budgets), `docs/art-revamp2/purpose.md` (where each asset is used and why), `docs/art-revamp2/blender-brief.md` (modelling rules: chunky, bevelled, closed single-sided meshes, curls are generous).
4. The targets named in your family's section (open the images) and the built reference: `docs/art-revamp2/shots/blender/pass4/pilot_lineup.png` and the pilot scripts (`l2_stone_*.py` for GrandGate/Balustrade/LanternPost/PlazaSector_A, `l2_house_*.py` for House_B). Your assets must sit beside those as one kit.
5. Footprints: `docs/art-revamp2/lobby2-collision.json`, `heartroot-collision.json`, `lobby2-build-notes.md`. A layout pass is running in Studio and may move things: re-read these files just before you finish and re-fit anything that changed.

## Rules
- Do not touch Roblox Studio. Do not edit `common.py`, `l2_mat.py`, `materials.json` or the textures; if you believe one of them is wrong, say so in your reply with evidence (do not work around it per asset). Do not edit other families' scripts.
- Blender 5.3 headless: `"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b --factory-startup --python-exit-code 1 -P src/art/blender/<script>.py`.
- Budgets (style.md §6): 20,000 tris per material part (asserted); building / gate ≤ 6k; prop ≤ 2k (≤ 1.2k if placed more than 10 times); foliage ≤ 2k; cloud ≤ 1.2k; far isle ≤ 1k; hero tree parts as stated in your task.
- Gold rule: nothing gold or saturated yellow. Metal is Bronze. Bananas on the tree are green.
- Every asset keeps a purpose (purpose.md). If a named gap cannot be closed without breaking a footprint or budget, stop on that asset and report the conflict instead of guessing.

## Self-review (mandatory, per asset)
Use `python src/art/blender/l2_mat_compare.py <Asset>` (add a crop of your target sheet to `CROPS`) to put your textured render beside its target. At least three rounds: write the three biggest remaining differences, fix, re-render. Stop when the named gaps are closed, not when it is "better".

## Deliver
- All review images in `assets/preview/lobby2/` AND copied to `docs/art-revamp2/shots/blender/pass5/`: `<Asset>_compare.png` for every asset, and `<family>_lineup.png` — every asset of your family at one scale with the block figure, under the lantern-hour beauty light, with at least two pilot assets in frame for comparison.
- Final reply (under 300 words): per asset — each named gap: closed / partly / not, tris, parts → materials; anything in the tool or textures you think is wrong; footprint changes the Studio builder must know.
