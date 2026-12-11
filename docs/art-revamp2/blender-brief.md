# Lobby2 Blender brief (shared by every asset agent)

You model assets for "Peelhaven", the new lobby of an original Roblox parkour game. The Oracle (art director) will put each of your renders next to the kit-sheet entry and reject anything that does not match it or that looks basic. The previous revamp failed because the meshes looked like primitives. **Phenomenal, sculpted, intentional** is the bar; "a box with a roof" is a fail.

## Read first
- `docs/art-revamp2/style.md` — the rules. §2 signatures, §3 shape language, §4 palette, §9 acceptance.
- `docs/art-revamp2/assets.md` — your family's table (sizes, tri budgets, notes).
- Key art (the scene): `docs/art-revamp2/refs/key/K1_hero_spawn.png`, `K2_aerial.png`, `K10_mood_morning.png` (same scene in neutral daylight: best for local colour), plus the ones named in your task.
- Kit sheets: `docs/art-revamp2/refs/kit/S01…S12`. `S11_construction_rules.png` shows how curls, roofs, ashlar and gradients are built. Your task names your sheets. **Open the images and look at them.** Scale figures on the sheets are unreliable; sizes come from assets.md.
- `docs/art-revamp2/pipeline.md` and `src/art/blender/common.py` (helpers: `run`, `paint`, `render_sheet`, `curl`, `chunky_box`, `sweep`, `lathe`, `lobes`, `prism`, `fit`, `bevel`, `subsurf` …) and `src/art/blender/_pipeline_test.py` (a working example of the vertex-colour pipeline).
- `docs/art-revamp2/lobby2-build-notes.md` and, when it exists, `docs/art-revamp2/lobby2-collision.json` — the collision footprints your mesh must wrap (walkable tops must sit exactly on the collision tops; nothing visual may stick up through a walkable surface by more than 0.15 stud; visual walls sit 0–0.3 outside the collision box).

## Technical rules
- Blender 5.3 headless: `"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b --factory-startup --python-exit-code 1 -P src/art/blender/<script>.py`.
- One script per asset (or per small set), named `src/art/blender/l2_<family>_<thing>.py`. **Do not edit `common.py`** (five agents share it); put extra helpers in your own `l2_<family>_util.py`. Do not edit other agents' files or `build_all.py`.
- Asset names are prefixed `L2_` (e.g. `L2_House_A`). Export through `common.run(...)` with `sheet=` so you get the 1024 px review renders with the scale dummy: at least two views (front three-quarter and back three-quarter).
- **Colour = vertex colours** via `common.paint()` (raw sRGB hexes from style.md §4; three tones lit/mid/shade per family; several families in ONE mesh object using the `faces=` filter). The gradient is per vertex, so tall flat faces need horizontal cuts. Give neighbouring blocks/slabs/tiles small tint variation (±4% value) so surfaces are alive.
- **One mesh object per asset**, plus optional `<Name>_Glow` (things that become Neon in Roblox: lantern-pod glass, window panes, skywater sheets; paint them their glow hex) and `<Name>_Water`. Nothing else.
- Closed, single-sided geometry only (Roblox ignores double-sided). No n-gons left unresolved, no internal faces that eat budget, no z-fighting coplanar faces. Flat shading for stone/timber facets, smooth with sharp-angle splits for organic curls where it reads better.
- Stay within the tri budget — and **use it**: an asset at 25% of budget is under-detailed. Detail goes into silhouette: bevels, curls, scallops, block joints, brackets, vines, pods, flower boxes.
- Pivot bottom-centre unless assets.md says otherwise; the asset's front faces Blender −Y. Size must match assets.md within 3% (or the collision footprint when one exists).
- 1 stud = 0.28 m (`common.s()`).

## Art rules you will be judged on
1. Silhouette first: does the black shape alone read as the kit-sheet entry? Curled tips present and generous (a curl is a thick tapering spiral of at least 270°, never a little hook)?
2. Chunky: nothing thinner than 0.6 stud; edges bevelled 0.25–1 stud.
3. Three tones, warm top to lavender foot, on every family. No single flat colour anywhere. No gold / saturated yellow (peel cream `#FFEFCF` is the lightest warm).
4. Looks made by the same hand as K1.
5. It must not look like Blender primitives: no visible untouched cubes, cylinders or icospheres.

## Self-review loop (mandatory)
After each build, open your render PNG **and** the kit sheet, compare them, write down three concrete differences, fix them, re-render. Do at least three rounds per major asset. When done, make a contact sheet `assets/preview/lobby2/<family>_contact.png` (a grid montage of every asset's first view, labelled with the asset name; use Pillow or Blender) so the Oracle can review the family at a glance.

## Final reply (under 250 words)
List each asset: name, tris / budget, size in studs, pivot, front direction, glow/water objects. Give the contact-sheet path. Name the weakest asset honestly and what you would do next on it.
