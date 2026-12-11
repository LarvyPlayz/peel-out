# Fable gate verdict — Phase C2 Suncrest Plaza (`Hub`)

Judge: Fable (art director). Date: 2026-12-10.
Judged: `assets/preview/C2_Suncrest_{Slice_Spawn, Aerial, LaunchDeck, Chute_Water}.jpg` against `assets/refs/revamp/1A_suncrest_aerial.jpg` (layout canon), `1B_suncrest_spawn.jpg` (materials and props), the 12 rules in `fable-art-world-verdict.md` §2.9 and rules 13–14 in `big-revamp-master-plan.md` §Phase D.

## 1. Verdict

**FAIL as captured. Six of the 14 rules are hit (1, 3, 4, 5, 10, 11). One hit fails the map.**

Two more blockers sit outside the 14 and I am ruling on them as art director: the grapple crane reads as a gallows over the town square, and the hero spawn frame is mostly fountain wall.

This is a dressing fail, not a layout fail:

- The layout matches 1A: four flat-roofed buildings round a fountain court, clocktower with slide on the east house, open egg pavilion west, gate lobe south, pond and waterfall south-east, rock outcrop north-west.
- The GLB import plus C1 fixes B1–B5 clear rule 3 only. Rules 1 and 10 improve but do not clear without Hub edits.
- Every Suncrest fix below is a prop, colour or placement edit except three small collision changes (fountain rim height, two spawn positions, optional deck parapet). Those need one Play re-check each.

**Approved as built — do not touch:** the building footprints and flat terracotta terraces with cream coping, the base / body / timber-band / coping facade banding, the belfry with hipped cap and sun weathervane, the open timber pavilion with eggs, the Twilight Grove gate (slate, shutters, lantern, fungi), the Practice Park garden arch as a concept, red toadstools, cypresses, grounded signs, the gold monument, and the gate arc with Practice Park on the arch axis.

## 2. How this was checked

| Claim | Evidence |
|---|---|
| Visual reads | The four screenshots and both refs. |
| Map positions and spacing | Read-only Studio query of `Workspace.Maps` bounding boxes: `Course_0` centre (−641, −91, −307), `Course_1` (600, 10, −300), `Course_2` (1161, 15, −346), `Course_3` (23, −65, 1186) with a 1,134 × 751 footprint, `Hub` at the origin. `StreamingEnabled` is false. |
| Tree asset | Same query: `Hub.Decor` holds 8 `PuffyCloudTree` models. The nine GLBs are not in `ReplicatedStorage.Assets`. |
| Part count | Same query: 646 `BasePart`s in `Hub` (fallback mode). |
| Lighting | Same query: the stills were shot under Edit-mode Lighting (clock 16.2, Atmosphere density 0.26, haze 1.6, lilac colour), **not** the `SKY` preset that `WorldFX` applies in Play. |
| Sight-line geometry (spawn, leaderboard, crane) | Computed from `Hub.luau` coordinates. **Not seen live.** |
| Fog reach at distance | Estimated from one frame. **Not measured.** |

Not judged: motion, butterflies, Play lighting, power-up pickups, the runtime text on the hunt `Leaderboard`. None of these show in Edit-mode stills.

## 3. Scorecard

"After A + B1–B5" = GLB import and the C1 cross-map fixes, no Hub edits. "After S" = the Suncrest fixes in §6 as well.

| # | Fail condition | Now | After A + B1–B5 | After S | Where it shows |
|---|---|---|---|---|---|
| 1 | Box or disc with a visible flat underside | **FAIL** | FAIL | pass | Flat wedge skirts in two sizes; paved cylinder wall exposed where the deck lobe meets the island; Lookout Rock is a tin can; pool underside is one tan ball |
| 2 | Visible `TrussPart` | pass | pass | pass | None (asserted) |
| 3 | Glowing square or disc on the floor | **FAIL** | pass | pass | Yellow `Start` disc in a white square, Launch Deck. B4 recolours it. |
| 4 | Free-standing slab with no base and no cap | **FAIL** | FAIL | pass | Waterfall Cliff: a 16 × 32 cream slab standing alone at the cliff edge. Hunt leaderboard has posts but no cap. |
| 5 | Flat single-colour top over 30 studs, nothing on it | **FAIL** | FAIL | pass | South-east lawn, about 40 × 45 of bare mint. Roofs pass by the letter (20 wide) but read empty against 1A. |
| 6 | Sheer face over 12 studs with no banding | pass | pass | pass | Amber: the chute's side is one 18-tall aqua triangle (S9). |
| 7 | Neon line on structure | pass | pass | pass | Amber by read: the rill is a bright cyan stripe with a kink (S13). |
| 8 | Speckle, sparkle or zig-zag texture | amber | amber | pass | `Pavement` herringbone: navy joints on cream at spawn eye and across the whole deck (S12). |
| 9 | Text floating in the air | pass | pass | pass | All text is on boards with posts. |
| 10 | Ball tree, or single-ellipsoid cloud | **FAIL** | see §5 | amber | 8 cotton-candy `PuffyCloudTree`s. Amber until the wave-2 tree mesh. |
| 11 | Another map in view | **FAIL** | FAIL | pass | `Course_3` dead centre above the Practice Park gate; `Course_0` upper left of both aerials |
| 12 | Beige banana | pass | pass | pass | Gold at every distance shown |
| 13 | Glow that is not a physical object | pass | pass | pass | Nothing in frame. Pickups only exist in Play; B3 covers them. |
| 14 | Pad reads as a launchpad | pass | pass | pass | Fallback trampolines and toadstools read correctly. |

## 4. The items you asked about

**Rule 11, other maps in view.** Confirmed in three of four frames. The maps sit 700–1,200 studs apart with streaming off, so every map always renders. My own §2.2 rule 6 already asked for 4,000 studs; the build never applied it.

Use 6,000, not 3,000. `Course_3` at about 850 studs still shows strong contrast under the thicker Edit atmosphere, and the Play `SKY` preset is thinner (density 0.2, haze 1.0). I cannot measure extinction from stills, so 6,000 is a margin, and it is cheap: bounding boxes reach 570 studs from their origins.

| Map | Where set | Now | New |
|---|---|---|---|
| `Hub` | `Hub.luau` | (0, 0, 0) | unchanged |
| `Course_0` Practice Park | `Course0.luau:16` | `X = -700` | `X = -6000`, re-run |
| `Course_1` | no builder | centre (600, ·, −300) | `PivotTo` + (5400, 0, 300) → (6000, ·, 0) |
| `Course_2` | no builder | centre (1161, ·, −346) | `PivotTo` + (−1161, 0, −5654) → (0, ·, −6000) |
| `Course_3` Starlight | `FlowLab.luau:42` | `OZ = 900` | `OZ = 6000`, re-run |

Rules that go with it:

- Measure gaps between bounding boxes including cloud seas, not origins. Minimum 4,000 between any two boxes; this layout gives 5,300 or more.
- Do not hide maps with fog. An `Atmosphere` overrides `FogEnd`, and enough density to hide a map at 900 studs washes out the plaza.
- The Flow Lab checksum is computed in local coordinates (`FlowLab.luau:679`), so moving `OZ` does not change it. A grep of `src` found no other hard-coded map coordinates.
- Not checked: `RunGuard` flags a 200-stud jump in one sample. Portals already jump 700–900, so an exemption exists; confirm it has no distance cap.
- Gate test: in Play at graphics level 10, stand on the belfry roof (Y 52), at the grapple apex and on the Launch Deck. Pan 360° and look down. Zero foreign pixels.
- Only if a ghost survives that test: hide non-current maps on the client with `LocalTransparencyModifier`. Do not unparent them; the character is simulated on the client and would fall through a missing map on teleport.

**Hero spawn framing.** Yes, the rim blocks the shot, and the cause is height more than position. The rim top is 4.5 studs, which is eye height. The spawn is 7.5 studs from it, so the rim fills about 71° of the frame. Everything behind it is cut off at the knees: the water, the courtyard floor, the arch jambs, the hero trampoline and kick wall. Both refs show a knee-high kerb with the water visible.

Fix both (S8):

1. Drop the rim to 2.2 and lower the basin and water with it. The plinth top stays at 6, so the monument does not move.
2. Swap the hero spawn to the north-west, (−14, −22). From (8, −20) the plinth sits exactly in front of the hero trampoline and kick wall and touches the arch's west jamb. From (−14, −22) the plinth's shadow on the Gate House face falls at x 15…33, so the arch (x −6…6), the kick wall (x −24…−12) and the trampoline are all clear, with the fountain-pop trampoline in the right foreground.

**Grapple crane.** Agreed, and it is worse than stark: a 45-stud bare post, a 42-stud arm and a hanging loop over the town square is a gallows with a noose.

Neither of your two alternatives works with the ring where it is:

- A cable from the Clocktower to Lookout Rock crosses x = 0 at about z −31, Y 45. The tested ring is at (0, 58, −10): 21 studs away and 13 higher. Using the cable means moving the ring and re-testing the swing.
- A bell-gable arch cannot reach a point 28 studs out from the hall face and 40 above its roof.

The ring is at Y 58 and the tallest thing in the map is the tower cap at about 58. So any grounded support needs a 45-stud mast, which is the same silhouette again.

**Ruling: hang the ring from a small moored sky-rock, "Hook Rock".** 1A already shows floating rocklets round the island, and the whole map is a floating rock. It needs no mast, the `GrapplePoint` does not move, and `Kit.grapple` without `craneBase` already builds a hook and chain. Three rock blobs plus two bunting lines down to the tower and the hall so it reads as tethered (S2).

**Waterfall pool, cliff and skirt seams.** Five separate defects.

1. *Waterfall Cliff* is a cream billboard on the skyline: rule 4. It should be a kick panel set in a rock face. Back it with rock on the void side (S4).
2. *Pool rim* is `COPING` on `Sandstone`, which renders as cold white marble slabs. Canon is warm rounded boulders. Colour only, plus a few boulders (S4).
3. *`PoolUnder`* is one smooth 34-stud ellipsoid. From the south-east it is a tan ball stuck under the cliff (S4).
4. *Skirt seams.* The disc uses 16 modules at scale 1.77 (31.9 tall); the lobe uses 8 at scale 1.24 (22.3 tall). Two skirt heights on one island is the C1 mismatch again, and B1's `width` parameter does not fix it unless `skirtRing` uses it. The lobe turns 45° per joint, which leaves an open wedge even with the Blender modules (S3).
5. *Lobe junction.* Where the two circles meet, at (±25.4, 80.1), every skirt is skipped. The `LaunchDeck` cylinder's own side shows there: a 10-tall herringbone wall, bottom-left of the Chute frame. The `Ground` cylinder is `LAWN` on its sides too, so any skipped skirt shows green plastic (S3).

**Launch Deck and the four gates.**

- *Twilight Grove:* good. The two moss pads sit on the lintel like lily pads; drape them over the corners (lower by 0.4, taller, one drip each).
- *Practice Park:* reads as a garden arch. Five straight blocks make a kinked hoop; use seven. Not blocking.
- *Starlight Courtyard:* the weakest. A solid saturated cyan post-and-lintel is the classic obby checkpoint arch. Make it Starlight stone with aqua tile as inlay only (S10).
- *Windmill Terraces:* the finial does not read as a windmill. A ribbed red ball with red and cream sails is a lollipop with a plus sign. Use the approved `WindmillRotor` mesh at mini scale, with a four-cream-sail fallback (S10).
- *All four:* 2 × 2 posts with no base and no cap, standing on a bare disc at a cliff edge. Add a stone base to each pillar and a coping to each lintel (S10). A low parapet between the gates, as in 1A, would ground them further; optional because it adds collision.
- *Signs:* fine. Each stands against its own gate's pillar and is legible.
- *Floor medallions:* matte stone with a brass inset. Pass.
- *Hunt `Leaderboard`:* wrong orientation. It faces due east, so from the arch mouth it is seen at about 70° off-axis, nearly edge-on, and from the Start disc you must turn 90° left. Angle it to face (0, 71): about 20° off-axis from both. It is also the largest dark mass on the deck with no cap. It is hand-placed, so B5's recolour of the default board does not reach it (S10).
- *`Start`:* B4 fixes the colour. Pass `NORTH` as `facing` to get the bunting gate (S5).

**Facades, windows, roofs, bunting, monument, lighting.**

- *Facades:* banding is right; density is wrong. The whole map has five windows and none on the outer faces. From the south-east, the Clock House and Gate House are blank white boxes with a brown stripe. The Clock House shows the courtyard a 56-stud wall with two windows and no door. 1A has arched doors, flower boxes and wall lanterns on every face (S11).
- *Stucco tone:* `FFF1DC` blows out to pure white in this light and matches the kick-wall cream. That breaks "cream = kick": the hero kick wall is only told apart by its frame. Take the stucco one step warmer so kick walls stay the lightest verticals (S11).
- *Roofs:* flat terracotta with cream coping matches canon. They read bare: one or two 3-stud green dots on a 56-stud roof. 1A has four or more parapet planters per roof (S7).
- *Bunting:* too small and too sparse. Flags of 1.1 × 1.5 at one per 5 studs read as confetti (S11).
- *Monument:* pass. Gold, legible, the hero object. A second bowl tier under it would match 1A (S8).
- *Fountain jets:* four cyan sticks poking over the rim. Fix with the rim (S8).
- *Chute:* a large pale wedge with an aqua side, the biggest single shape in the plaza. It reads as an obby ramp. Keep the solid wedge (gameplay ruling); dress it (S9).
- *Lawn:* `5CC46A` on `SmoothPlastic` renders mint. Canon grass is warmer. Try `6DBB4F`.
- *Lighting:* cannot be gated from these frames; they were not shot under the `SKY` preset. Two things to check in the Play re-shoot: the void below the horizon must be blue with cloud, not flat violet, and cream must not clip to white. If either fails, the likely causes are `SKY`'s pink `Decay` (255, 170, 225) and `Brightness` 2.6. `SKY` is shared with `Course_1`.

## 5. (A) Already fixed by the GLB import and B1–B5

| Item | What it fixes in Suncrest | Still needs a Hub edit? |
|---|---|---|
| `CliffSkirt_A/B/C` | Flat wedge faces on 19 modules | **Yes.** Faces only. Height mismatch, lobe joints and the junction are S3. |
| `Trampoline` | Fallback disc on legs, ×5 | No |
| `HangingLantern` | Iron hood and yellow block, ×6 | No |
| `FungiCluster_A/B/C` | Cyan discs on a mound, ×3 | No |
| `WindmillRotor` | Nothing by itself: the gate's mini rotor is hand-built | **Yes**, S10 |
| B1 cliff skirt `width` + plugs | Nothing until `skirtRing` passes one scale and a width | **Yes**, S3 |
| B2 trees | Only if B2 changed `Kit.tree`. C1's B2 edited `FlowLab.luau`'s own tree function; `Hub.luau:620` calls `Kit.tree`, which still defaults to `PuffyCloudTree`. | **Check**, S6 |
| B3 lantern power-ups | All 8 `PowerupSpawns` | No |
| B4 `Kit.start` | Yellow disc → stone medallion (rule 3) | One word for the gate, S5 |
| B5 leaderboard | Text colour and title on the hunt board | Board colour and angle are S10 |

Import first. The S fixes add about 185 parts, which puts the fallback build near 830 of the 850 assert.

## 6. (B) Suncrest fixes, in priority order

Gate-blocking: S1–S8. Polish that can ride along: S9–S14.

**S1 — Map spacing (rule 11). Cross-map, not `Hub.luau`.** The table and rules in §4.

**S2 — Hook Rock replaces the crane. `Hub.luau:329–333`.**

```lua
local grapple = Kit.grapple(v3(0, 58, -10), geo) -- no craneBase: hook plate top = 62.0
-- Hook Rock: a moored sky-rocklet (1A's floating rocks) carries the ring. Props; nobody reaches Y 62.
blob("HookRock", v3(0, 66.9, -10), v3(13, 10, 11), ROCK, LIME_M)      -- bottom 61.9 swallows the hook plate
blob("HookRock", v3(1.5, 65.5, -9), v3(7, 6, 6.5), ROCK_DK, LIME_M)   -- off-centre keel lobe, bottom 62.5
blob("HookRockTop", v3(0, 69.6, -10), v3(12.4, 4, 10.6), LAWN)        -- grass lens
bunting(v3(5, 66, -10), v3(44, 52, -6), 8)   -- mooring line to the belfry
bunting(v3(0, 66, -15), v3(0, 18, -40), 8)   -- mooring line to the Market Hall parapet
```

Delete the `CranePost` block. The banana at (0, 47, −4) stays.

**S3 — One island, one skirt (rule 1). `Hub.luau:171–172, 184–203`. Needs B1's `width` parameter.**

```lua
-- :171 Ground: Color = ROCK (was LAWN: its side showed green wherever a skirt is skipped). Material unchanged.
prop({ Name = "Lawn", Shape = Enum.PartType.Cylinder, Size = v3(0.05, 168, 168), CFrame = CFrame.new(0, 0.025, 0) * UP, Color = LAWN }, deco)
-- :172 LaunchDeck: Color = ROCK. Material unchanged; DeckPaving already covers the top.

local SKIRT_S = 1.25 -- one module height (22.5) on both rings; was 31.9 on the disc, 22.3 on the lobe
local function skirtRing(cx: number, cz: number, r: number, skip: (Vector3) -> boolean)
	local n = math.floor(2 * math.pi * r / (20 * SKIRT_S) + 0.5) -- 21 on the disc, 8 on the lobe
	local half = math.pi / n
	for k = 0, n - 1 do
		local a = (k + 0.5) / n * 2 * math.pi
		local out = v3(math.cos(a), 0, math.sin(a))
		if not skip(v3(cx, 0, cz) + out * r) then
			skirtN += 1
			local p = v3(cx, 0, cz) + out * (r * math.cos(half)) -- module ENDS on the rim: no sky sliver behind a straight back
			Kit.cliffSkirt(CFrame.lookAt(p, p - out), deco, VARIANTS[skirtN % 3 + 1], ROCK, LAWN, SKIRT_S, 2 * r * math.sin(half) * 1.04)
			if half * 2 > math.rad(24) then -- sharp joint (the lobe turns 45°): one rock lobe closes the wedge
				local j = v3(cx, -11.4, cz) + v3(math.cos(a + half), 0, math.sin(a + half)) * (r + 2.5)
				blob("CliffCorner", j, v3(9, 22, 9), ROCK, LIME_M) -- top −0.4, never above the rim
			end
		end
	end
end
-- the two calls drop their `n` argument
for _, s in { -1, 1 } do -- junction buttress where the lobe meets the disc
	blob("CliffCorner", v3(s * 28, -13.2, 82), v3(18, 26, 18), ROCK, LIME_M)
end
```

Opus to confirm with one top-down and one low south-west screenshot.

**S4 — Lookout Rock, Waterfall Cliff, pool (rules 1 and 4). `Hub.luau:535–541, 582–602`.** All props, all on the void side.

```lua
-- Lookout Rock: break the cylinder silhouette. Tops stay under 35.5 (the landing is 36).
for _, l in { { -75, 10, -60, 13, 34, 12 }, { -70, 6, -75, 15, 28, 13 }, { -58, 12, -75, 12, 30, 11 }, { -76, 20, -68, 10, 30, 10 } } do
	blob("RockLobe", v3(l[1], l[2], l[3]), v3(l[4], l[5], l[6]), if l[2] > 15 then ROCK else ROCK_DK, LIME_M)
end
-- Waterfall Cliff: the kick panel becomes the face of a rock outcrop. Crown stops at the wall top (20).
blob("CliffBack", v3(50, 0, 88.5), v3(24, 40, 10), ROCK, LIME_M)
blob("CliffBack", v3(40.5, -3, 85.5), v3(9, 30, 8), ROCK_DK, LIME_M)
blob("CliffBack", v3(59.5, -1, 85.5), v3(9, 34, 8), ROCK_DK, LIME_M)
-- :584 PoolUnder: one ball → two tapering lobes
blob("PoolUnder", v3(53, -19, 74), v3(32, 28, 30), ROCK, LIME_M)
blob("PoolUnder", v3(56, -36, 77), v3(18, 30, 17), ROCK_DK, LIME_M)
```

- `:590` `PoolRim` / `PoolWeir`: `Color = BASE` (was `COPING`). Keep `SAND_M`.
- Add four or five boulders (3–5 studs, `ROCK`) on the outer rim line, beyond r 16.5 from the pool centre.
- When C1's B6 lands (`trim` on `Kit.wjWall`), pass `{ base = BASE, cap = TERRA }` at `:602`.

**S5 — Start gate. `Hub.luau:521`.** `Kit.start(v3(0, 0, 80), hub, NORTH)` once B4 is in. Posts land at x ±7.2, outside the 14-wide `GatePath`.

**S6 — Trees (rule 10). `Kit.luau:418–434`, shared.** If B2 did not already do it: `Kit.tree` must never default to `PuffyCloudTree`, and its fallback canopy becomes the six flattened lobes from C1's B2 instead of three balls. Suncrest then needs no edit. Stays amber until the wave-2 tree mesh.

**S7 — Empty lawn and roofs (rule 5). `Hub.luau`, after the trees (`:621`) and in `terrace()` (`:80`).**

```lua
local function meadow(x: number, z: number, w: number) -- flush darker patch + 3 flower dots, all under 0.5 tall
	blob("Meadow", v3(x, 0.02, z), v3(w, 0.3, w * 0.7), hex("4DB35C"))
	for k = 1, 3 do
		blob("Flower", v3(x + math.cos(k * 2.1) * w * 0.3, 0.25, z + math.sin(k * 2.1) * w * 0.25), v3(0.9, 0.5, 0.9), FLAG_COLORS[k + 2])
	end
end
for _, m in { { 34, 50, 14 }, { 66, 44, 16 }, { 70, 22, 12 }, { 66, 60, 10 }, { -20, -70, 14 }, { 8, -72, 12 }, { -70, 20, 14 }, { -44, 62, 12 } } do
	meadow(m[1], m[2], m[3])
end
-- terrace(): a flush two-tone tile panel
box("RoofInlay", x0 + 4, x1 - 4, top + 0.16, top + 0.19, z0 + 4, z1 - 4, 0, hex("D4664F"), CLAY_M)
```

Planters: at least three per roof, in corners more than 6 studs from any trampoline apex, chute, kick-wall top-out or toadstool landing. Opus picks the corners.

**S8 — Fountain and hero spawn. `Hub.luau:207–220, 653`.**

| Line | Change |
|---|---|
| 208 `FountainBasin` | Height 1.5 → 0.6, centre Y 0.3 |
| 211 `FountainRim` | `Size.Y` 4.5 → 2.2, centre Y 1.1, `Color = BASE` |
| 214 `FountainWater` | Y 2.6 → 1.5 |
| 215 `Plinth` | Base Y 1.5 → 0.6, height 4.5 → 5.4 (top stays 6) |
| 217–220 `Jet` | Four thin arcs (0.35 thick, `DFF8FF`, transparency 0.45) from the plinth cap edge (r 3, Y 5.6) down to the water (r 6.5, Y 1.5) |
| new | Second tier: `COPING` bowl, 9 wide, 0.8 tall, top at 5.7, with a water disc 8 wide on it |
| 653 spawns | `{ { -14, -22 }, { 26, -14 }, { -26, 18 }, { 24, 20 } }` |

The new spawn set passes the builder's 24-stud assert; the tightest pair is (26, −14) to the roof spawn at (41, 18, −22), 24.8 apart. Update the header comment at `:18–19`. Play re-check: the rim is collidable, so re-run the fountain-pop trampoline and one courtyard juke.

**S9 — Chute dressing. `Hub.luau:415–426`.** Collision unchanged.

- Clad both sides in stucco so only the top is aqua: two `WedgePart` props, `Size = v3(0.3, 18, 28)`, at `CFrame.new(50 ± 6, 27, 14) * CFrame.Angles(0, math.pi, 0)`, `STUCCO` / `PLASTER`, plus a `BASE` course 2.5 tall along z 0…24.
- `ChuteSheen`: set `Transparency = 0.7` after creating it. The glass sheet reflects sky and turns the slide white.
- `ChuteKerb`: 0.6 × 0.5 box → 1.1-diameter cylinder along the slope, `1E9FB5`.

**S10 — Launch Deck. `Hub.luau:463–528`.**

```lua
-- every gate, before the garden branch: stone base under each pillar
for _, s in { -1, 1 } do
	prop({ Name = "GateBase", Size = v3(2.7, 1.4, 2.7), CFrame = at(s * 5, 0.7, 0), Color = BASE, Material = SAND_M }, deco)
end
-- the three lintel gates: coping (raise the windmill tower, moss and string lights by 0.5)
prop({ Name = "GateCap", Size = v3(14, 0.5, 3.2), CFrame = at(0, 12.25, 0), Color = COPING, Material = SAND_M }, deco)
-- Starlight ("tile"): pillar and lintel become hex("8E88A8") Slate, aqua only as inlay
for _, s in { -1, 1 } do
	prop({ Name = "TileInlay", Size = v3(1.4, 7, 0.12), CFrame = at(s * 5, 5.6, -1.02), Color = C.aquaTile, Material = TILE_M }, deco)
end
prop({ Name = "TileInlay", Size = v3(11, 1.2, 0.12), CFrame = at(0, 11, -1.22), Color = C.aquaTile, Material = TILE_M }, deco)

-- hunt Leaderboard, replaces :524–528
local boardCF = CFrame.lookAt(v3(-24, 10, 80), v3(0, 10, 71)) -- ~20° off-axis from the arch mouth AND the Start (was edge-on from the arch)
prop({ Name = "Leaderboard", Size = v3(12, 9, 0.6), CFrame = boardCF, Color = hex("4A3525"), Material = WOOD }, hub)
prop({ Name = "LeaderboardBack", Size = v3(12.6, 9.6, 0.3), CFrame = boardCF * CFrame.new(0, 0, 0.45), Color = C.timber, Material = WOOD }, deco)
for _, s in { -1, 1 } do
	prop({ Name = "LeaderboardPost", Size = v3(1.4, 15.4, 1.4), CFrame = boardCF * CFrame.new(s * 6.7, -2.3, 0.2), Color = C.timber, Material = WOOD }, deco)
end
prop({ Name = "LeaderboardCap", Size = v3(15.4, 0.8, 2.4), CFrame = boardCF * CFrame.new(0, 5.8, 0.2), Color = TERRA, Material = CLAY_M }, deco)
```

- Windmill finial (`:491–504`): use `Kit.visual("WindmillRotor", at(0, 14.6, -1.6) * CFrame.Angles(0, math.pi, 0), …)` scaled to a 6.5-stud sail circle, same pivot and `Spin` tag. Fallback: four sails, all `COPING` on a `TIMBER` spar, 3.4 long. Cap: a squashed `TERRA` dome (3.2 × 2.2 × 3.2, `SmoothPlastic`), not a ribbed ball.
- `ServerLeaderboardWall` (`:281`): `Color = hex("4A3525")` to match. Keep the gold title.

**S11 — Facades. `Hub.luau:84–92, 34, 142–166, 625–628`.**

- `window()`: add a flower box, `v3(3, 0.7, 0.5)` at `cf * CFrame.new(0, -2.3, -0.25)`, `TERRA`, with a small green and pink top.
- Ten more windows at Y 7: Clock House east face z −16 / 0 / 16, south face x 48, north face x 48; Gate House south face x ±18, east end z 48; Market Hall both ends z −48.
- Clock House west face: a timber plank door (5 × 7.5, flush) in a `COPING` stone surround at z 0, and two bracket lanterns: `Kit.hangingLantern(v3(35.4, 9.5, ±8), deco, WEST)`.
- `STUCCO`: `FFF1DC` → `F6E3C2`, or whatever lands one step darker than `Kit.wjWall`'s panel under the Play preset.
- Bunting: flag `v3(0.08, 1.5, 1.1)` → `v3(0.08, 2.4, 1.8)`; hero lines `n` 6 → 10.

**S12 — Paving (rule 8). `Hub.luau:173–176, 345`.** Props only; leave the collidable `LaunchDeck` alone. Shoot A/B at spawn eye: (a) `Pavement` everywhere, as now; (b) `Limestone` for `CourtyardPaving`, `DeckPaving` and `PavilionFloor`, with `Pavement` kept on `GatePath` and `FountainRing`. I expect (b): it cuts the zig-zag by about 80% and makes the path lead to the gate.

**S13 — Water and cloud. `Hub.luau:259–266, 595, 633–649`.**

- Rill: water `2FA9B8`, 1.4 wide in a 4.4-wide stone channel, three or four gentle bends instead of one kink at (36, 36).
- Waterfall: 6 → 8 wide, plus a second 3-wide near-white sheet 0.2 in front as a foam streak.
- Cloud floor: 1A's island sinks into cloud. Add three clusters at r 120–160, Y −50…−70.
- Skyline: after S1 the sky is empty. §2.2 rule 6 asks for 3–5 distant silhouettes at 800–1,500 studs; build them as decor inside `Hub`. Not gate-blocking.

**S14 — Lighting.** Re-shoot in Play under `SKY`, then judge against the two checks in §4.

## 7. Accepted compromise

Same as C1 §6: planters, flower boxes, meadow patches and gate bases are pass-through props. Accepted on the same condition: nothing taller than 0.5 studs in a run lane, and nothing pass-through on a landing zone.

## 8. Re-gate

After the import, B1–B5 and S1–S8, re-shoot **in Play under the `SKY` preset**:

- The same four frames. The spawn frame is taken from the new hero spawn at player eye height.
- A 360° pan from the belfry roof (the rule 11 test).
- A low aerial from the south-west showing the lobe junction and underside.
- A top-down of the skirt ring.
- One frame during a tag round with a power-up in view.
- The motion clip: weathervane, mini windmill, lanterns, water, butterflies.
