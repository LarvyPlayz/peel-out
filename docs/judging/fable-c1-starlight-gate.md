# Fable gate verdict — Phase C1 Starlight Courtyard (`Course_3`)

Judge: Fable (art director). Date: 2026-12-10.
Judged: `assets/preview/C1_Starlight_{Aerial_Dusk, Spawn_Dusk, Aerial_Day, Closeup_Dusk}.jpg` against `assets/refs/revamp/2A_starlight_aerial.jpg`, `2B_starlight_player.jpg`, the 12 rules in `fable-art-world-verdict.md` §2.9 and rules 13–14 in `big-revamp-master-plan.md` §Phase D.

## 1. Verdict

**FAIL as captured. Seven of the 14 rules are hit (1, 3, 4, 5, 9, 10, 13). One hit fails the map.**

This is a fixable fail, not a rebuild:

- The GLB import on its own clears **none** of the seven. It upgrades four prop families and half of rule 1.
- Every remaining fix is a visual-shell edit. None touches the collision skeleton, so checksum `646949750` over 67 parts holds.
- Path to pass: import the GLBs, apply B1–B8, re-shoot the same four frames. B9–B14 are polish and can ride along.

**Approved as built — do not touch:** the layout and three-building read, the pergola over the monkey bars, the hoist jib and brass grapple ring, the aqua slide and its trestle, the lantern clock tower (cap, clocks, quoins), lit inset windows, the toadstools on their moss shelves, cream timber-framed kick walls as the lightest verticals, and the player-eye dusk mood around the gatehouse.

## 2. How this was checked

| Claim | Evidence |
|---|---|
| Visual reads | The four screenshots and both refs. |
| Skirt module sizes | Read-only Studio query of `Course_3.Decor` `CliffRock` parts: heights 7.8 to 42.0 studs, depths 2.1 to 10.1. |
| Tree and lantern-post assets | Read-only Studio query of `ReplicatedStorage.Assets`: `PuffyCloudTree` and `LanternPost` are each one `MeshPart` (`body_geom`) with a baked `TextureID`, `Color` `a3a2a5`. |
| Neon inventory | Same query: 69 Neon parts, all on the allow-list (bulbs, fungi caps, lantern glass, windows, pool underlay, lantern core). No Neon ball exists in the built map. |
| Cyan dot | Inferred from `PowerupService.luau` and the spawn coordinates. **Not seen live**: Studio was in Edit mode, and pickups only exist in Play. |
| Leaderboard and sign overlap (B5) | Computed from `SpeedrunService.luau:140` and `FlowLab.luau:241`. **Not seen live.** |

Not judged: motion (lantern sway, fungi breathing, winged fireflies, water). Stills cannot show it and no clip was supplied. Phase D still needs the clip.

## 3. Scorecard

"After A" means after the GLB import only. "After A+B" means after B1–B8 as well.

| # | Fail condition | Now | After A | After A+B | Where it shows |
|---|---|---|---|---|---|
| 1 | Box or disc with a visible flat underside | **FAIL** | FAIL | pass | Aerial Day: flat wedge skirts, notched corners, five separate hanging blocks |
| 2 | Visible `TrussPart` | pass | pass | pass | None. Watch the ivy grid (B12). |
| 3 | Glowing square or disc on the floor | **FAIL** | FAIL | pass | Yellow `Start` disc; reflecting pool reads as a cyan pad |
| 4 | Free-standing slab with no base and no cap | **FAIL** | FAIL | pass | Canyon walls, ridge backstop, chimney walls; the leaderboard slab |
| 5 | Flat single-colour top over 30 studs, nothing on it | **FAIL** | FAIL | pass | East Ridge roof (36 × 70), SW Tower roof (32 × 42) |
| 6 | Sheer face over 12 studs with no banding | pass | pass | pass | L2 buildings are banded. L1 terraces have two bands; acceptable. |
| 7 | Neon line on structure | pass | pass | pass | None |
| 8 | Speckle, sparkle or zig-zag texture | pass | pass | pass | `Pavement` herringbone reads as one colour at 60 studs. Watch only. |
| 9 | Text floating in the air | **FAIL** | FAIL | pass | "COURSE 3" board hangs 1.3 studs above the Summit roof, no posts |
| 10 | Ball tree, or single-ellipsoid cloud | **FAIL** | FAIL | amber | Four cotton-candy `PuffyCloudTree`s. Amber until the wave-2 tree mesh. |
| 11 | Another map in view | pass | pass | pass | None in the four frames |
| 12 | Beige banana | pass | pass | pass | Gold in the close-up. Reads amber-bronze at distance in dusk: needs the 10 and 30 stud banana shots Phase D already asks for. |
| 13 | Glow that is not a physical object | **FAIL** | FAIL | pass | Power-up pickup: floating Neon ball, sparkles, a light that repaints the tower |
| 14 | Pad reads as a launchpad | pass | pass | pass | Fallback trampoline already reads as a trampoline. Toadstools are clear. |

## 4. The items you asked about

**Cliff skirts and corners (Aerial Day).** Three separate defects, and the GLBs fix only the first.

1. *Flat faceted faces.* The fallback is one flat wedge per module. The approved `CliffSkirt_A/B/C` strata and lobed bottoms fix this. **(A)**
2. *Mismatched module size.* `skirt()` sets scale to `run / n / 20`, so a 10-stud run gets a 7.8-tall skirt and a 96-stud run gets 42-tall ones. Neighbouring faces end at different depths and heights. The GLB route uses the same scale, so the mismatch survives the import. **(B1)**
3. *Open corners.* A module ends square, so each of the nine convex corners has a depth × depth notch with sky showing through. The GLBs are flat-backed straight modules with identical end profiles; they tile along a face but cannot turn a corner. **Corner plugs are needed even with the Blender skirts. (B1)**

A tapered underside is also needed. The five per-deck ellipsoids are narrower than the skirt curtains, so from above the map reads as five blocks on five teeth, not one island as in 2A. One shared keel fixes it. **(B1)**

**`PuffyCloudTree` on the dark roofs.** Your texture guess is right, and there is a second cause. The asset is one textured `MeshPart`, so tinting can only darken all of it. And `canopyTree` only recolours parts whose green channel is dominant; a grey `a3a2a5` part never matches, so nothing is recoloured at all. The asset cannot be made canon. Stop using it in this map. Trees are not in the nine GLBs, so this is not an import fix. **(B2)**

**Yellow `Start` disc.** Fails rule 3 by read: in daylight it is the classic obby spawn pad. Canon (§2.6) is a timber start gate with bunting over a stone inlay. The disc's size and position are in the checksum, so change only its colour and add props. **(B4)**

**"COURSE 3" board.** Not built by `FlowLab.luau`. `SpeedrunService.boardLabel` creates a 14 × 18 × 1 arcade-purple slab at `Start + (0, 10, 16)` with pure-yellow text. It hangs 1.3 studs above the roof with no posts, base or cap, and it titles the map "COURSE 3" instead of "STARLIGHT COURTYARD". Hits rules 4 and 9. **(B5)**

**Cyan dot at the clock tower's left base (Spawn Dusk).** High confidence it is a `Powerup_Speed` pickup:

- `PowerupService.makePickup` builds a 3-stud Neon ball in RGB 0, 230, 255 with a `PointLight` (brightness 3, range 14) and a sparkle emitter.
- `PowerupSpawn_2` sits at local (0, 21, 8.5); the pickup spawns 3 above it, 2.5 studs off the spire's south face. From that camera it lands exactly at the tower's left base, about 6 studs over the roof.
- No Neon ball exists in the built map, so it is not builder geometry.

The same light explains the cyan wash up the tower base. A green `SuperJump` pickup explains the neon-green lawn and the green glow on the East Ridge roof in Aerial Dusk.

Do not remove it: it is gameplay. Change it. As built it is the "floating blue dot" the master plan cut when it deleted `Kit.orb`, and it fails rule 13 in every tag round on every arena. **(B3)**

**Gatehouse voussoirs.** Weak. Five large flat plates per arch read as fanned playing cards, with wedge gaps between them. At `#C2B8C9` they are also near-white at dusk and compete with the cream kick walls, which breaks "cream = kick". Use nine tighter, darker stones, plus jamb stones and a base course on the pillars. The lanterns in each arch are placed correctly. **(B9)**

**Kick wall timber framing.** Approved as a look: cream panels in dark frames are the lightest verticals in both aerials, and the amber band reads. Keep `SmoothPlastic` on the bodies; `Plaster` would change friction on a locked skeleton. The gap is rule 4: the tall free-standing walls (canyon pair at 50 and 54, ridge backstop, chimney sides) have a timber sill and head rail but no stone base or tile cap, so on the skyline they read as billboards. §2.6 and §2.8 B ask for both. **(B6)**

**Reflecting pool.** Canon item, wrong read. It renders as a flat, uniform, bright cyan rectangle with a thin white edge: a glowing pad, not water. 2B shows dark teal water, a chunky kerb and reflections. It cannot be sunk (zero collision changes), so fake the depth: darker underlay, more reflective skin, a dark centre, a wider kerb, less light. **(B7)**

**Ivy sticky wall.** Reads as "green = sticky" from across the map. Good. But three full-width bands crossed by four straight vines make a plaid grid, and from the aerial a green grid on a tower starts to look like a truss. Break the grid. Not gate-blocking. **(B12)**

**Brass grapple ring on the hoist beam.** Approved. A timber jib with a brace and a chain reads as a crane, exactly per §2.6. `GrappleRing.glb` is in `assets/export` but not in Studio and not on your approved-nine list. I found no gate record for it. The octagon fallback is acceptable; import the mesh only if it has passed a gate.

**Aqua slide.** Approved. Ice deck, aqua-tile fascia, water sheen and trestle read as a water slide in both lights.

**Dusk lighting contrast.** Split verdict.

- *Player eye:* good. Warm lantern pools on lilac stone, navy sky with stars.
- *Aerial:* too crushed and too electric. The background is one flat violet with no horizon, and every outer face goes near-black. 2A has a navy-to-peach gradient and readable cliffs. **(B13)**
- *Bridge decks:* peach `Sky_PeachWood` glows red-orange under the lanterns. In Spawn Dusk the bridge underside is the hottest thing in frame, and in Aerial Dusk the two bridges read as glowing red slabs. That is the old "magma" read coming back. **(B11)**
- *`LanternPost` ×4:* an old baked-texture mesh. White candy-cane posts with unlit heads. Off-canon; cannot be tinted. **(B10)**

## 5. Fix list

### (A) Fixed by importing the approved GLBs — no code

| # | Asset | What it replaces | Check at import |
|---|---|---|---|
| A1 | `CliffSkirt_A/B/C` | Flat wedge faces (22 modules) | **Partial for rule 1**: faces only. Corners, scale and keel are B1. Confirm each `MeshPart`'s local X runs along the module (B1's stretch assumes it). |
| A2 | `HangingLantern` | Iron hood + yellow block + tassel (8) | Glass object named `Glass` or `HangingLantern_Glass`, or it will not go Neon. Pivot at the hook, or Sway swings wrong. |
| A3 | `FungiCluster_A/B/C` | Cyan discs on a lime plate (4) | Caps object named `Caps` or `FungiCluster_X_Caps`. |
| A4 | `Trampoline` | Fallback disc on four legs (5) | Child named `Mat` for the squash. Bed top flush with hitbox top. |

`WindmillRotor` is not used in C1. Import all in one session; part count falls from 752 to roughly 590.

**Order matters.** B1–B12 add about 95 parts by my count. In fallback mode that lands on the 850 assert. Import first, or the build may trip it.

### (B) Code fixes, in priority order

**B1 — Cliff skirt system (rule 1). `FlowLab.luau:113–122`, `Kit.luau:609–631`.**

One module size round the whole island, stretched along the face only:

```lua
-- FlowLab.luau, replaces skirt()
local SKIRT_S = 1.6 -- every module 28.8 tall; was run/n/20 (7.8…42 tall on one island)
local skirtN = 0
local function skirt(x0: number, z0: number, x1: number, z1: number, out: Vector3, topY: number)
	local a, b = L(x0, topY, z0), L(x1, topY, z1)
	local len = (b - a).Magnitude
	local n = math.max(1, math.floor(len / (20 * SKIRT_S) + 0.5))
	for i = 1, n do
		skirtN += 1
		local c = a:Lerp(b, (i - 0.5) / n)
		Kit.cliffSkirt(CFrame.lookAt(c, c - out), deco, ({ "A", "B", "C" })[skirtN % 3 + 1], ROCK, MOSS, SKIRT_S, len / n)
	end
end
```

```lua
-- Kit.cliffSkirt: add a 7th param `width: number?`
local s = scale or 1
local w = width or 20 * s            -- the fallback already uses w; delete its `local w = 20 * s`
-- mesh branch, inside the partsOf(m) loop, before the recolour:
local k = w / (20 * s)
if k ~= 1 then
	local rel = cf:ToObjectSpace(p.CFrame)
	p.Size = Vector3.new(p.Size.X * k, p.Size.Y, p.Size.Z) -- assumes MeshPart X ∥ module X: check on first import
	p.CFrame = cf * CFrame.new(rel.X * k, rel.Y, rel.Z) * rel.Rotation
end
```

Corner buttresses and one keel, after the `skirt(...)` calls (`FlowLab.luau:517`):

```lua
-- A module ends square, so each convex corner left a depth × depth notch. One rounded rock lobe per corner.
for _, c in { { -82, -82, 0 }, { -50, -82, 0 }, { 46, -82, 0 }, { 82, -82, 0 }, { 82, 82, 0 }, { 46, 82, 0 },
	{ -30, 72, -1.5 }, { -50, 82, 0 }, { -82, 82, 0 } } do
	blob("CliffCorner", L(c[1], c[3] - 15, c[2]), Vector3.new(19, 30, 19), ROCK) -- top = the skirt's top line, never above it
end
-- One keel ties the five deck lobes into a single tapering island. Top at −34 = the fall-reset plane, so nobody falls into it.
blob("Keel", L(0, -64, 0), Vector3.new(170, 60, 170), hex("34325A"))
blob("Keel", L(8, -92, -6), Vector3.new(90, 70, 84), hex("2C2A4E"))
```

Optional follow-up, not gate-blocking: a Blender `CliffSkirt_Corner`, a 90° lathe of the shared 38-point end profile, to replace the nine blobs.

**B2 — Trees (rule 10). `FlowLab.luau:145–162`.**

Delete lines 146–154 (the `PuffyCloudTree` branch). Widen the canopy from three balls to six flattened lobes so it reads as one lumpy crown:

```lua
for i, c in { { 0.2, 11.0, 0.1, 8.4, GREEN }, { -3.0, 8.6, 1.8, 6.6, GREEN_DEEP }, { 2.8, 9.0, -1.9, 6.8, GREEN_DEEP },
	{ 0.6, 8.2, -3.2, 6.0, GREEN }, { -1.2, 8.0, 3.2, 5.6, GREEN_DEEP }, { 0, 13.2, -0.6, 5.0, GREEN } } do
	blob("Leaves" .. i, L(x + c[1] * s, y + c[2] * s, z + c[3] * s), Vector3.new(c[4], c[4] * 0.7, c[4] * 0.92) * s, c[5], SMOOTH, m)
end
```

This is an interim. Rule 10 stays amber until the wave-2 `RoundTree` mesh replaces it; that must happen before the final Phase D sign-off.

**B3 — Power-up pickup (rule 13). `PowerupService.luau:20–45`. Outside Kit/FlowLab; applies to every arena.**

Keep the 3-stud touch ball where it is (size and height decide whether a standing player can grab it). Change the look to a festival lantern on a pole:

- Light: `Range 14 → 10`, `Brightness 3 → 1.2`.
- Delete the sparkle `ParticleEmitter` and its `Attachment` (lines 35–44).
- Add three anchored, non-colliding, non-touch, non-query children of `p`: an iron pole (cylinder, 0.35 thick) from the deck to the ball's underside, a brass foot disc (1.6 wide, 0.2 tall), an iron cap (1.3 wide, 0.3 tall) on top. They are destroyed with `p` on pickup.
- Tone the kind colours toward the map palettes. Suggested: Speed `#35C6D9`, SuperJump `#B8E05A`, GeckoGrip `#F27BC0`. Tune by eye.

The globe stays Neon; lantern glass is on the §2.5 allow-list. A glowing lantern on a pole is a physical object. A glowing ball in the air is not.

**B4 — Start (rule 3). `Kit.luau:685–692`, `FlowLab.luau:239`.**

Colour and props only. The disc's `Size` and `CFrame` are checksum rows; leave them.

```lua
function Kit.start(top: Vector3, parent: Instance, facing: Vector3?)
	local disc = part({ ...same Name / Shape / Size / CFrame..., Color = C.medallion, Material = SMOOTH }, parent) -- was C.gold
	prop({ Name = "Inset", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.62, 4.4, 4.4), CFrame = disc.CFrame, Color = C.brass, Material = METAL }, disc)
	-- keep the four stone ring strips
	if facing then -- timber start gate with bunting, across the run direction
		local base = CFrame.lookAt(top, top + Vector3.new(facing.X, 0, facing.Z))
		for _, s in { -1, 1 } do
			prop({ Name = "GatePost", Size = Vector3.new(0.9, 9, 0.9), CFrame = base * CFrame.new(s * 7.2, 4.5, 0), Color = C.timber, Material = WOOD }, disc)
		end
		prop({ Name = "GateBeam", Size = Vector3.new(15.6, 0.9, 0.9), CFrame = base * CFrame.new(0, 9.2, 0), Color = C.timber, Material = WOOD }, disc)
		for k = -3, 3 do
			prop({ Name = "Bunting", Size = Vector3.new(1.3, 1.5, 0.1), CFrame = base * CFrame.new(k * 2, 8, 0),
				Color = ({ C.lantern, C.aquaTile, C.plaster })[k % 3 + 1] }, disc)
		end
	end
	return disc
end
```

`FlowLab.luau:239` becomes `Kit.start(L(-58, 36, -74), course, EAST)`. Posts land at z −81.2 and −66.8; the south post is about 5 studs off the run line to the chute mouth. Opus to confirm that clearance by eye.

**B5 — Leaderboard (rules 4 and 9). `SpeedrunService.luau:137–138, 158, 176–178`, plus props in `FlowLab.luau`.**

- `:137–138` default board: `Color3.fromHex("4A3525")`, `Enum.Material.Wood`.
- `:158` text colour: `Color3.fromHex("FFF1DC")`, matching `Kit.sign`.
- `:176–178` title: use the map's `DisplayName` attribute in upper case when it is a string; fall back to the current logic.
- Do not move or resize the board. It is collidable and was part of every tested run.

Ground it with props in `FlowLab.luau`. The board is at local (−58, 46.3, −58), spanning x −65…−51 and y 37.3…55.3:

```lua
for _, x in { -65.5, -50.5 } do
	box("BoardPost", x - 0.5, x + 0.5, 36.1, 56, -58.6, -57.4, 0, C.timber, WOOD)
end
box("BoardSill", -66, -50, 36.1, 37.3, -58.7, -57.3, 0, STONE, SLATE_M) -- fills the 1.3 gap under the board
box("BoardCap", -66.4, -49.6, 55.3, 56.2, -58.9, -57.1, 0, TEAL, Enum.Material.ClayRoofTiles)
```

Likely clip to confirm in Play: the comment at `FlowLab.luau:237` places the board at (−68, 36, −58), but `SpeedrunService` adds the offset in world space, so it is at (−58, 46.3, −58). The "ICE SLIDE" sign at `:241` (x −51.4, z −60…−54) then passes through the board's east end. If confirmed, change `:241` to `sign("ICE SLIDE → MUSHROOM → FLY!", -51.4, 36, -54.6, WEST, 5)`.

**B6 — Kick wall base and cap (rule 4). `Kit.luau:236–249`, `FlowLab.luau:192–194`.**

```lua
function Kit.wjWall(cf: CFrame, size: Vector3, parent: Instance, trim: { base: Color3, cap: Color3 }?)
	-- body, band, posts unchanged
	-- inside the s loop: only add the two "FrameRail" sleeves when `not trim`
	if trim then -- garden wall: stone base course + tile coping, both flush with the wall's top and bottom
		sleeve(cf, size, parent, "WallBase", 0, -size.Y / 2 + 1, long + 0.3, 2, 0.18, trim.base, Enum.Material.Slate)
		sleeve(cf, size, parent, "WallCap", 0, size.Y / 2 - 0.6, long + 0.3, 1.2, 0.18, trim.cap, Enum.Material.ClayRoofTiles)
	end
```

In `FlowLab.luau`'s `wj()` pass `{ base = STONE, cap = TEAL }`. Other maps pass nothing and are unchanged. Part count is unchanged (two rails become two trims).

**B7 — Reflecting pool (rules 3 and 13 by read). `FlowLab.luau:564–574`.**

| Line | Change |
|---|---|
| 564 `PoolRim` | Widen the kerb: x 12.6…29.4, z 17.6…28.0 (stops at `HopS`). Height unchanged. |
| 565 `PoolGlow` | Colour `2FD4C8` → `1A8F9C`. |
| 567 light | Brightness 1.4 → 0.7, range 18 → 14. |
| 571–572 `PoolWater` | Colour `6FE6E8` → `2FA9B8`, transparency 0.35 → 0.3, reflectance 0.15 → 0.4. |
| new | `box("PoolDeep", 16, 26, 0.165, 0.175, 20.6, 25.4, 0, hex("12566B"))`: a matte dark centre that fakes depth. |

**B8 — Empty roofs (rule 5). `FlowLab.luau`, after the lawns (`:233`).**

Flush only. Both roofs are landing zones.

```lua
box("RoofInlay", 49, 79, 36.1, 36.13, -79, -15, 0, hex("BDB4AE"), PAVE_M) -- East Ridge: two-tone paving
box("RoofInlay", -79, -53, 36.1, 36.13, 43, 79, 0, hex("BDB4AE"), PAVE_M) -- SW Tower
cypress(79.5, 36, -79.5, 13) -- East Ridge NE dead corner
cypress(-79.5, 36, 43, 13)   -- SW Tower NW dead corner
```

**B9 — Voussoirs and gatehouse base. `FlowLab.luau:292–304`.**

Nine stones per face, darker than the kick walls. Alternate the thickness so the overlaps do not z-fight:

```lua
for k = 0, 8 do
	local th = (k + 0.5) * math.pi / 9
	local key = k == 4
	local r = if key then 8.8 else 8.5
	prop({ Name = if key then "Keystone" else "Voussoir",
		Size = Vector3.new(if key then 3.6 else 3.5, if key then 3.8 else 3, if k % 2 == 0 then 0.36 else 0.32),
		CFrame = CFrame.new(L(ax + math.cos(th) * r, 4 + math.sin(th) * r, side * 11)) * CFrame.Angles(0, 0, th - math.pi / 2),
		Color = if key then hex("CFC7BE") else hex("9A93B0"), Material = SAND_M }, geo)
end
```

Add a real base course to the three pillars (the code has none):

```lua
for _, px in { { -26, -19 }, { -5, 5 }, { 19, 26 } } do
	box("GateBase", px[1], px[2], 0, 2, -11, 11, 0.15, STONE, SLATE_M)
end
```

**B10 — Lantern posts. `FlowLab.luau:595–598`.**

Replace the four `Kit.dress("LanternPost", …)` calls with an iron post carrying a real hanging lantern (which becomes the Blender lantern on import):

```lua
for _, p in { { -30, -14, 1 }, { 30, 14, -1 }, { -30, 14, 1 }, { 30, -14, -1 } } do
	column("LampPost", L(p[1], 0, p[2]), 10.4, 0.55, C.iron, Enum.Material.Metal)
	Kit.hangingLantern(L(p[1] + p[3] * 2.6, 9.6, p[2]), deco, Vector3.new(p[3], 0, 0))
end
```

**B11 — Bridge decks. `FlowLab.luau:372–377`.** In the existing loop add `br[1].Color = hex("8A6242")`. Colour only; material and friction unchanged.

**B12 — Ivy grid. `Kit.luau:258–266`.** Delete the three full-width `Ivy` bands. Tilt the four vines with `roll` at ±4° so they are not parallel. Grow `LEAVES` from 6 to 12 entries in three sizes (1.4, 2.2, 3.0) and both greens.

**B13 — Dusk grade. `WorldFX.client.luau:33, 35` (outside Kit/FlowLab). Starting values, tune by eye against 2A.**

- Atmosphere: `Density 0.28 → 0.2`, `Haze 1.6 → 1.0`, `Color (150,120,230) → (92,86,160)`, `Decay (255,110,180) → (255,150,170)`.
- ColorCorrection: `Saturation 0.28 → 0.18`.

**B14 — Cloud clusters. `FlowLab.luau:623–629`.** Six puffs per cluster instead of four, with a wider size range (16–56) and ±8 of height jitter. In Aerial Day one cluster reads as a single ellipsoid.

## 6. Accepted compromise

Planters, cypresses, sign posts and the new gate posts are pass-through props on walkable decks. §2.1 wants matching collision in dead zones, but C1 is locked to zero collision changes. Accepted for this map only, on one condition: pass-through dressing stays in dead corners and never in a run lane.

## 7. Re-gate

Re-shoot the same four frames after the import and B1–B8. Add, because Phase D asks for them and this set lacks them:

- One aerial from the south-east, low enough to show the underside and two corners.
- One frame taken during a live tag round with a power-up in view.
- The motion clip.
