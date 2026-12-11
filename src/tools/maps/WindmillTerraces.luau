-- Builds Workspace.Maps.Course_1 = "Windmill Terraces" (docs/big-revamp-master-plan.md §C3; layout Opus §3.2, art Fable §2.8 C,
-- mounting docs/judging/fable-blender-art-gate-recheck.md). Tag arena + 12-banana Time Trial. Run in Studio Edit mode (execute_luau).
-- Re-runnable. All geometry on Kit.luau. Replaces only Course_1 (Config: MapVersion.Course_1 = 3 drops the Sunny Slide PBs).
-- Origin O = (6000, 0, 0) (Fable C2 S1): ≥ 4,000 studs between map bounding boxes, so no other map is ever in view. Local coords through L(x, y, z); x = east, z = south.
-- ONE landmass: meadow disc r 76 (L0, Y 0) wrapped in cliff skirts + tapered rock underside, Mill Pond basin (Y −6) tucked under the SW
-- rim. Layers: L1 Y 18 (Terrace, Wheelhouse Lookout, Barn eaves), L2 Y 36 (Hilltop), L3 Y 54 (Windmill gallery). No TrussPart.
--
-- Physics: g 196.2; jump apex 8.57. Flat pad rise = Power² / 392.4. Trampolines (Fable C2/C3 ruling): Kit.trampoline(deck + 1.3, …, 2.6)
--   → pad top = deck + 2.6. P95: 2.6 + 23.0 = feet 25.6 above the deck > 18 per layer. tramp() asserts it. Lily toadstool P105 rise 28.1.
-- Millrace Chute: one solid glazed-tile WedgePart (IceSurface), Hilltop south face (z −12, Y 36) → z 14 (Y 18), x 14…26, pitch 34.7°,
--   then a 6-long 5° ice lip wedge (z 14…20) on the Terrace: flies the 14 gap onto the Lookout, the Wheel Wall catches it.
--
-- Windmill (measured in Studio from ReplicatedStorage.Assets.WindmillTower, 24 × 54 × 24, pivot bottom centre, front = local −Z):
--   stone base r ≈ 12 up to local y 15, wall r ≈ 9.8 at y 15…27, eave r 10.6 at y 33. Seated on L2 (Y 36) at (34, ·, −34), front yawed
--   SSE, bearing 145° (Fable W3: door onto the Hilltop deck, sails over the map). Collision follows the mesh: base cylinder r 12.2
--   (Y 36…51) + wall cylinder r 9.8 (Y 51…72).
--   Gallery = kit-built timber horseshoe, r 9.5…14, top Y 54, open across the front ±55° so the sail disc (rotor at tower-local
--   (0, 36, −11.25), yaw 180°, lowest tip Y 55) never sweeps a walkable deck. Head-room gallery → eave (Y 69) = 15.
--
-- Deviations from Opus §3.2 / the C3 brief (spec conflicts):
--   • Tower collision r 12.2 / 9.8 (not r 6) and gallery r 9.5…14 horseshoe (not an r 10 ring + mast): the real mesh is that wide, so an
--     r 6 core / r 10 ring would put players inside the visual. No mast (it would sit inside the mesh).
--   • Hilltop → gallery trampoline (34, 36, −21.5) sat on the tower base → (18.4, 36, −18.4), 22 from the axis, clear of the gallery rim.
--   • Terrace → Hilltop south trampoline (24, 18, −6.6) was inside the Millrace wedge → (37, 18, −6.6); west one (6.6, 18, −30) → z −20.
--   • Chute ends at z 14 (34.7°, Hub's Sunrise Chute is 32.7°) so its 6-stud lip fits ON the Terrace instead of overhanging the gap.
--   • Wheelhouse Lookout block runs to z 60 so the Wheel Wall (z 58…60) stands on it, not on air.
--   • Lily toadstool moved 6 out from the pond centre (the centre sits on the meadow rim, half the cap would be inside the bank).
--   • Spawns: one Meadow (−66, 0, −30) and one Hilltop spawn traded for a Barn-ridge and a Gallery spawn (brief); others nudged off pads.
--
-- Part budget (Kit.count, worst case = no Blender assets): asserted ≤ 720 after Fable's Phase C W1–W9 (Hook Rock's two festoons are
-- 36 of it); < 450 with the nine GLBs.
local Kit = loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/tools/maps/Kit.luau?t=" .. os.clock()))()
local CollectionService = game:GetService("CollectionService")
local C, part, prop = Kit.C, Kit.part, Kit.prop
local hex = Color3.fromHex
local SMOOTH, WOOD, PLANKS, BRICK_M = Enum.Material.SmoothPlastic, Enum.Material.Wood, Enum.Material.WoodPlanks, Enum.Material.Brick
local SAND_M, LIME_M, PAVE_M, SLATE_M = Enum.Material.Sandstone, Enum.Material.Limestone, Enum.Material.Pavement, Enum.Material.Slate
local TILE_M, GLASS, FABRIC = Enum.Material.CeramicTiles, Enum.Material.Glass, Enum.Material.Fabric
local UP = CFrame.Angles(0, 0, math.rad(90)) -- cylinder axis (X) → vertical

-- Windmill palette (Fable §2.8 C): warm brick + sandstone on stone bases, timber shingle, barn red, wheat gold, orchard greens.
local BRICK, SANDSTONE, STONE, COPING = hex("D9764F"), hex("E8CFA0"), hex("8B7D6B"), hex("F3E4C6")
local SHINGLE, BARN, BARN_DK, TIMBER, HUB_BROWN = hex("9A6B45"), hex("C84B3E"), hex("9E3A30"), hex("7A5235"), hex("5A3E28")
local WHEAT, WHEAT_DK, LAWN, ROCK, ROCK_DK = hex("E8C15A"), hex("C9A040"), hex("7DB84A"), hex("C29E76"), hex("A8835C")
local PAVE, ORCHARD, CYPRESS, WATER, SAIL_RED = hex("D9B98A"), hex("4FB357"), hex("2E7D44"), hex("3FD3D0"), hex("D94B3D")

local O = 6000
local function v3(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end
local function L(x: number, y: number, z: number): Vector3
	return Vector3.new(O + x, y, z)
end

local course, maps, M = Kit.newMap("Course_1")
course:SetAttribute("DisplayName", "Windmill Terraces")
course:SetAttribute("LightingPreset", "MORNING")
local geo, deco = M.Geometry, M.Decor
for _, n in { "Spawns", "PowerupSpawns" } do
	M[n] = Instance.new("Folder")
	M[n].Name = n
	M[n].Parent = course
end

-- ── Helpers (local coords) ────────────────────────────────────────────────
-- Collidable box spanning x0..x1, y0..y1, z0..z1.
local function solid(name: string, x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, color: Color3, mat: Enum.Material?): BasePart
	return part({ Name = name, Size = v3(x1 - x0, y1 - y0, z1 - z0), CFrame = CFrame.new(L((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)), Color = color,
		Material = mat or SMOOTH }, geo)
end
-- Prop box grown by `proud` on the four sides (bands, caps, paving).
local function box(name: string, x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, proud: number, color: Color3, mat: Enum.Material?,
	parent: Instance?): BasePart
	return prop({ Name = name, Size = v3(x1 - x0 + proud * 2, y1 - y0, z1 - z0 + proud * 2), CFrame = CFrame.new(L((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)),
		Color = color, Material = mat or SMOOTH }, parent or deco)
end
-- Ellipsoid prop (block + Sphere mesh fills any Size). `pos` is world space.
local function blob(name: string, pos: Vector3, size: Vector3, color: Color3, mat: Enum.Material?, parent: Instance?): BasePart
	local p = prop({ Name = name, Size = size, CFrame = CFrame.new(pos), Color = color, Material = mat or SMOOTH }, parent or deco)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end
-- Vertical cylinder, base at world `base` (prop unless `collide`).
local function column(name: string, base: Vector3, h: number, dia: number, color: Color3, mat: Enum.Material?, parent: Instance?, collide: boolean?): BasePart
	local props = { Name = name, Shape = Enum.PartType.Cylinder, Size = v3(h, dia, dia), CFrame = CFrame.new(base + v3(0, h / 2, 0)) * UP, Color = color,
		Material = mat or SMOOTH }
	return if collide then part(props, parent or geo) else prop(props, parent or deco)
end
-- A footprint as boxes {x0, x1, z0, z1} and corner cylinders {x, z, r}. `slab` lays one Y-band of it: collidable body (proud 0) or prop band.
type Piece = { number }
local function slab(name: string, pieces: { Piece }, y0: number, y1: number, proud: number, color: Color3, mat: Enum.Material, collide: boolean)
	for _, p in pieces do
		if #p == 4 then
			if collide then
				solid(name, p[1], p[2], y0, y1, p[3], p[4], color, mat)
			else
				box(name, p[1], p[2], y0, y1, p[3], p[4], proud, color, mat)
			end
		else
			column(name, L(p[1], y0, p[2]), y1 - y0, (p[3] + proud) * 2, color, mat, if collide then geo else deco, collide)
		end
	end
end
-- Rectangle with radius-r corners (`round` names the rounded corners: NW, NE, SW, SE; the others stay square).
local function roundRect(x0: number, x1: number, z0: number, z1: number, r: number, round: { [string]: boolean }): { Piece }
	local out: { Piece } = { { x0, x1, z0 + r, z1 - r }, { x0 + r, x1 - r, z0, z1 } }
	for k, c in { NW = { x0, z0, 1, 1 }, NE = { x1, z0, -1, 1 }, SW = { x0, z1, 1, -1 }, SE = { x1, z1, -1, -1 } } do
		local cx, cz = c[1] + c[3] * r, c[2] + c[4] * r
		table.insert(out, if round[k] then { cx, cz, r } else { math.min(c[1], cx), math.max(c[1], cx), math.min(c[2], cz), math.max(c[2], cz) })
	end
	return out
end
-- Retaining wall dressing for a footprint whose body runs y0..top: stone base course, a mid band, warm coping (0.18 proud, top + 0.1).
local function retain(pieces: { Piece }, y0: number, top: number)
	slab("BaseCourse", pieces, y0, y0 + 2.5, 0.15, STONE, SLATE_M, false)
	local mid = y0 + (top - y0) * 0.55
	slab("MidBand", pieces, mid - 0.45, mid + 0.45, 0.1, STONE:Lerp(SANDSTONE, 0.5), SAND_M, false)
	slab("Coping", pieces, top - 1.1, top + 0.1, 0.18, COPING, LIME_M, false)
end
-- Trampoline on a deck (Fable ruling: height 2.6, pos = deck + 1.3). Asserts its feet clear `target` by 3+.
local function tramp(x: number, deckTop: number, z: number, power: number, target: number)
	local apex = deckTop + 2.6 + power * power / 392.4
	assert(apex >= target + 3, ("trampoline at (%g, %g) peaks %.1f, needs %.1f"):format(x, z, apex, target + 3))
	return Kit.trampoline(L(x, deckTop + 1.3, z), power, geo, nil, 2.6)
end
local nB = 0
local function b(pos: Vector3)
	nB += 1
	Kit.banana(nB, pos, M.Bananas)
end
-- Fake water sheet (see-through, WorldFX ripples it). 1 part.
local function water(name: string, cf: CFrame, size: Vector3, shape: Enum.PartType?, speed: number?): BasePart
	local w = prop({ Name = name, Shape = shape or Enum.PartType.Block, Size = size, CFrame = cf, Color = WATER, Material = GLASS, Transparency = 0.3,
		CastShadow = false }, deco)
	w:SetAttribute("Speed", speed or 1.5)
	CollectionService:AddTag(w, "WaterFlow")
	return w
end
-- Slim cypress: trunk + two stacked spindles (never one ball). 3 parts.
local function cypress(x: number, z: number, h: number)
	local m = Instance.new("Model")
	m.Name = "Cypress"
	column("Trunk", L(x, 0, z), h * 0.25, 0.9, TIMBER, WOOD, m)
	blob("Spire", L(x, h * 0.5, z), v3(h * 0.26, h * 0.72, h * 0.26), CYPRESS, SMOOTH, m)
	blob("Tip", L(x, h * 0.84, z), v3(h * 0.15, h * 0.36, h * 0.15), ORCHARD, SMOOTH, m)
	m.Parent = deco
end
-- Round hay bale standing on end (flat top = clean 4.5 mantle), collidable, with a darker binding band. 2 parts.
local function hay(x: number, y: number, z: number)
	column("HayBale", L(x, y, z), 4.5, 5, WHEAT, FABRIC, geo, true)
	column("HayBand", L(x, y + 1.6, z), 0.8, 5.2, WHEAT_DK, FABRIC)
end
-- Flush split-rail fence pressed against a wall face (outward normal n), a → b along it: 2 rails + 3 posts, ≤ 0.25 proud. Visual only.
local function fence(a: Vector3, bEnd: Vector3, n: Vector3)
	local len = (bEnd - a).Magnitude
	local cf = CFrame.lookAt((a + bEnd) / 2, bEnd)
	local off = cf:VectorToObjectSpace(n)
	for _, y in { 1.4, 2.7 } do
		prop({ Name = "FenceRail", Size = v3(0.2, 0.35, len), CFrame = cf + n * 0.25 + v3(0, y, 0), Color = TIMBER, Material = WOOD }, deco)
	end
	for k = 0, 2 do
		prop({ Name = "FencePost", Size = v3(0.25, 3.4, 0.5), CFrame = cf * CFrame.new(off * 0.27 + v3(0, 1.7, (k - 1) * len * 0.45)), Color = HUB_BROWN,
			Material = WOOD }, deco)
	end
end
local NORTH, SOUTH, EAST, WEST = v3(0, 0, -1), v3(0, 0, 1), v3(1, 0, 0), v3(-1, 0, 0)
local TRIM = { base = STONE, cap = SHINGLE } -- kick-wall stone base course + shingle coping (Fable rule 4)

-- ── Meadow (L0): ONE disc r 76, cliff skirts + tapered rock underside ─────
-- rock-coloured body so no lawn green shows through skirt seams; the lawn is a flush 0.05 disc on top
part({ Name = "Meadow", Shape = Enum.PartType.Cylinder, Size = v3(18, 152, 152), CFrame = CFrame.new(L(0, -9, 0)) * UP, Color = ROCK, Material = SMOOTH }, geo)
prop({ Name = "MeadowLawn", Shape = Enum.PartType.Cylinder, Size = v3(0.05, 152, 152), CFrame = CFrame.new(L(0, 0.02, 0)) * UP, Color = LAWN }, deco)
blob("Underside", L(0, -16.5, 0), v3(150, 32, 150), ROCK, LIME_M)
blob("Underside", L(5, -40, -4), v3(112, 42, 105), ROCK_DK, LIME_M)
blob("Underside", L(-7, -62, 5), v3(58, 36, 52), ROCK_DK, LIME_M)
local POND = v3(-58, -6, 50)
local VARIANTS = { "A", "B", "C" }
do
	local n, r = 16, 76
	for k = 0, n - 1 do
		local a = (k + 0.5) / n * 2 * math.pi
		local out = v3(math.cos(a), 0, math.sin(a))
		local p = out * r
		if (p - v3(POND.X, 0, POND.Z)).Magnitude > 18 then
			local w = L(p.X, 0, p.Z)
			Kit.cliffSkirt(CFrame.lookAt(w, w - out), deco, VARIANTS[k % 3 + 1], ROCK, LAWN, 2 * r * math.sin(math.pi / n) * 1.08 / 20)
		end
	end
end
task.wait()

-- ── Terrace (L1 Y 18): x −24…48, z −48…20, r 10 corners; west face z −32…−16 is the Barn Alley kick wall ──
local TERRACE: { Piece } = {
	{ -14, 38, -48, 20 }, { -22, 48, -38, 10 }, { -24, -22, -38, -32 }, { -24, -22, -16, 10 },
	{ -14, -38, 10 }, { 38, -38, 10 }, { -14, 10, 10 }, { 38, 10, 10 },
}
slab("Terrace", TERRACE, 0, 18, 0, SANDSTONE, SAND_M, true)
retain(TERRACE, 0, 18)
Kit.wjWall(CFrame.new(L(-23, 9, -24)), v3(2, 18, 16), geo, TRIM) -- Barn Alley, terrace side (face x −24)
-- paving fields (the coping slab is the rest of the deck); kept north of the Millrace lip
box("Paving", -20, 44, 18.1, 18.16, -34, 6, 0, PAVE, PAVE_M)
box("Paving", -10, 34, 18.1, 18.16, -44, 8, 0, PAVE, PAVE_M)

-- ── Hilltop (L2 Y 36): x 12…48, z −48…−12, NE corner rounded; N + E faces are a 36 cliff to the meadow ──
local HILL = roundRect(12, 48, -48, -12, 10, { NE = true })
slab("Hilltop", HILL, 18, 36, 0, BRICK, BRICK_M, true)
retain(HILL, 18, 36)
-- Mill Buttress (L0 → L2): kick wall at right angles to the cream north face → two 90° inside corners at (29 / 31, −49).
Kit.wjWall(CFrame.new(L(27, 18, -48.5)), v3(22, 36, 1), geo, TRIM) -- north face panel, x 16…38 (1 thick, flush on the cliff)
Kit.wjWall(CFrame.new(L(30, 21, -54.5)), v3(2, 42, 11), geo, TRIM) -- buttress x 29…31, z −60…−49
for _, f in { { 4, -51 }, { 22, -53 }, { 44, -54 } } do -- cool north shadow of the cliff
	Kit.fungi(L(f[1], 0, f[2]), deco, "A")
end
task.wait()

-- ── Windmill (L3): mesh tower over kit collision, timber gallery horseshoe, turning rotor ──
-- Fable W3: bearing 145° (SSE). Door opens onto the Hilltop deck, sails face the Lookout and the chute landing. World bearing of a
-- gallery angle = 145° − deg, so PAD_DEG −80 keeps the Hilltop pad and B10 on the tested SW diagonal (bearing 225°).
local TOWER_AT, FACE = L(34, 36, -34), v3(0.574, 0, 0.819)
local towerCF = CFrame.lookAt(TOWER_AT, TOWER_AT + FACE) -- tower local −Z (its front) → SSE
local PAD_DEG = -80
local tower = Kit.visual("WindmillTower", towerCF, nil, deco)
local towerBase = column("TowerBase", TOWER_AT, 15, 24.4, STONE, SLATE_M, geo, true)
local towerWall = column("TowerWall", TOWER_AT + v3(0, 15, 0), 21, 19.6, BRICK, BRICK_M, geo, true)
if tower then
	towerBase.Transparency, towerWall.Transparency = 1, 1
	-- Fable's eave-shadow cover: hub-brown axle bracket 1 stud behind the blades
	prop({ Name = "AxleBracket", Size = v3(5, 4.5, 1.4), CFrame = towerCF * CFrame.new(0, 30.5, -9), Color = HUB_BROWN, Material = WOOD }, deco)
else -- fallback: the collision cylinders show (stone base, brick wall) under an eave ring + 4-wedge shingle cone
	column("Eave", TOWER_AT + v3(0, 33, 0), 3, 21.2, SHINGLE, WOOD)
	for _, o in { EAST, WEST, NORTH, SOUTH } do -- yawed with the tower so a face (not a square corner) sits behind the sails
		local d = towerCF:VectorToWorldSpace(o)
		local c = TOWER_AT + v3(0, 45, 0) + d * 5.3
		prop({ Class = "WedgePart", Name = "TowerCap", Size = v3(21.2, 18, 10.6), CFrame = CFrame.lookAt(c, c + d), Color = SHINGLE, Material = WOOD }, deco)
	end
end
-- Gallery: 10 timber segments (25° each) round the wall, r 9.5…14, Y 51…54, skipping the front ±55° under the sails. Collidable.
local GALLERY_TOP, GALLERY_R = 54, 11.75
local function galleryAt(deg: number, y: number): Vector3
	return (towerCF * CFrame.Angles(0, math.rad(deg), 0) * CFrame.new(0, y - 36, -GALLERY_R)).Position
end
for k = 0, 9 do
	local th = math.rad(55 + 12.5 + 25 * k)
	local seg = part({ Name = "Gallery", Size = v3(2 * 14 * math.tan(math.rad(12.5)), 3, 4.5),
		CFrame = towerCF * CFrame.Angles(0, th, 0) * CFrame.new(0, GALLERY_TOP - 1.5 - 36, -GALLERY_R), Color = SHINGLE, Material = PLANKS }, geo)
	prop({ Name = "GalleryFascia", Size = v3(seg.Size.X, 0.8, 0.15), CFrame = seg.CFrame * CFrame.new(0, -1.1, -2.32), Color = HUB_BROWN, Material = WOOD }, deco)
	if k % 2 == 0 then -- Fable W6: knee strut from the deck's outer underside back into the stone base (root buried at r 11.6)
		local rot = towerCF * CFrame.Angles(0, th, 0)
		local a, bEnd = (rot * CFrame.new(0, GALLERY_TOP - 3 - 36, -13.6)).Position, (rot * CFrame.new(0, 44 - 36, -11.6)).Position
		prop({ Name = "GalleryStrut", Size = v3(0.7, 0.7, (bEnd - a).Magnitude), CFrame = CFrame.lookAt((a + bEnd) / 2, bEnd), Color = HUB_BROWN, Material = WOOD }, deco)
	end
end
-- Rotor at Fable's mount: tower-local (0, 36, −11.25), yaw 180° (file hub faces +Z). Visual only, Spin about its axle (local Z).
local rotorCF = towerCF * CFrame.new(0, 36, -11.25) * CFrame.Angles(0, math.pi, 0)
local rotor = Kit.visual("WindmillRotor", rotorCF, nil, deco)
local rotorFallback = rotor == nil
if not rotor then -- fallback: chunky hub + 4 timber spars with red canvas and a cream stripe (swept r 17, lowest tip Y 55)
	local m = Instance.new("Model")
	m.Name = "WindmillRotor"
	prop({ Name = "Hub", Shape = Enum.PartType.Cylinder, Size = v3(3.1, 6.5, 6.5), CFrame = rotorCF * CFrame.new(0, 0, 0.4) * CFrame.Angles(0, math.rad(90), 0),
		Color = HUB_BROWN, Material = WOOD }, m)
	for k = 0, 3 do
		local arm = rotorCF * CFrame.Angles(0, 0, k * math.pi / 2)
		prop({ Name = "Spar", Size = v3(0.9, 14, 0.7), CFrame = arm * CFrame.new(0, 10, -0.2), Color = HUB_BROWN, Material = WOOD }, m)
		prop({ Name = "Canvas", Size = v3(4.6, 13, 0.25), CFrame = arm * CFrame.new(2.6, 10.3, 0.3), Color = SAIL_RED, Material = FABRIC }, m)
		prop({ Name = "CanvasStripe", Size = v3(1.1, 13, 0.27), CFrame = arm * CFrame.new(2.6, 10.3, 0.3), Color = COPING, Material = FABRIC }, m)
	end
	m.WorldPivot = rotorCF
	m.Parent = deco
	rotor = m
end
local spinner = rotor :: Instance
spinner:SetAttribute("Axis", "Z")
spinner:SetAttribute("SpeedDeg", 10)
CollectionService:AddTag(spinner, "Spin")
-- Lantern on a wall bracket over the back of the gallery.
do
	local axis = Vector3.new(TOWER_AT.X, 64, TOWER_AT.Z)
	local out = (galleryAt(180, 64) - axis).Unit
	Kit.hangingLantern(axis + out * 12.4, deco, out) -- bracket root lands on the wall (r 9.8)
end
task.wait()

-- ── Millrace Chute (signature): solid glazed-tile wedge Hilltop south face → Terrace, 6-stud 5° ice lip, water sheen ──
local chute = part({ Class = "WedgePart", Name = "MillraceChute", Size = v3(12, 18, 26), CFrame = CFrame.new(L(20, 27, 1)) * CFrame.Angles(0, math.pi, 0),
	Color = C.aquaTile, Material = TILE_M, Reflectance = 0.08 }, geo)
local lip = part({ Class = "WedgePart", Name = "MillraceLip", Size = v3(12, 6 * math.tan(math.rad(5)), 6), CFrame = CFrame.new(L(20, 18 + 3 * math.tan(math.rad(5)), 17)),
	Color = C.aquaTile, Material = TILE_M, Reflectance = 0.08 }, geo)
for _, p in { chute, lip } do
	CollectionService:AddTag(p, "IceSurface")
end
for _, s in { -1, 1 } do -- Fable W5: timber flume cladding on both wedge sides (props; collision unchanged)
	prop({ Class = "WedgePart", Name = "FlumeSide", Size = v3(0.3, 18, 26), CFrame = CFrame.new(L(20 + s * 6.15, 27, 1)) * CFrame.Angles(0, math.pi, 0),
		Color = TIMBER, Material = PLANKS }, deco)
end
local function chuteY(z: number): number -- wedge surface height at local z
	return 36 - 18 * (z + 12) / 26
end
do
	local top, bot = L(20, 36, -12), L(20, 18, 14)
	local slope = CFrame.lookAt((top + bot) / 2, bot) -- −Z down the slope, +Y = slope normal
	water("MillraceSheen", slope * CFrame.new(0, 0.05, 0), v3(10.8, 0.04, (bot - top).Magnitude), nil, 3)
	for _, s in { -1, 1 } do
		prop({ Name = "ChuteKerb", Size = v3(0.6, 0.5, (bot - top).Magnitude), CFrame = slope * CFrame.new(s * 5.7, 0.2, 0), Color = HUB_BROWN,
			Material = WOOD }, deco)
	end
end

-- ── Vertical tools: five P95 trampolines (none under a wedge, a gallery or a roof) ──
tramp(12, 0, 25.4, 95, 18) -- Meadow → Terrace (south face)
tramp(-29.4, 0, 4, 95, 18) -- Meadow → Terrace (west face)
tramp(37, 18, -6.6, 95, 36) -- Terrace → Hilltop (south face, east of the chute)
tramp(6.6, 18, -20, 95, 36) -- Terrace → Hilltop (west face)
local HILL_PAD = galleryAt(PAD_DEG, 36) + (galleryAt(PAD_DEG, 36) - TOWER_AT).Unit * (22 - GALLERY_R)
tramp(HILL_PAD.X - O, 36, HILL_PAD.Z, 95, GALLERY_TOP) -- Hilltop → Gallery, 22 from the axis: hold toward the tower
tramp(10.6, 0, 46, 95, 18) -- Meadow → Wheelhouse Lookout
task.wait()

-- ── Red Barn (NW landmark): hayloft arch through along X, walkable 25° gable, cream kick face on the alley ──
solid("BarnNorth", -58, -36, 0, 18, -40, -34, BARN, PLANKS)
solid("BarnSouth", -58, -36, 0, 18, -22, -16, BARN, PLANKS)
solid("BarnLintel", -58, -36, 11, 18, -34, -22, BARN, PLANKS)
for _, z in { { -40, -34 }, { -22, -16 } } do
	box("BarnFoundation", -58, -36, 0, 2.5, z[1], z[2], 0.15, STONE, SLATE_M)
end
box("BarnBeam", -58, -36, 10.4, 11.6, -40, -16, 0.12, HUB_BROWN, WOOD) -- timber girt (also the arch's lintel beam on the west face)
Kit.wjWall(CFrame.new(L(-35, 5.5, -37)), v3(2, 11, 6), geo, TRIM) -- east face (alley) = kick walls round the arch mouth
Kit.wjWall(CFrame.new(L(-35, 5.5, -19)), v3(2, 11, 6), geo, TRIM)
Kit.wjWall(CFrame.new(L(-35, 14.5, -28)), v3(2, 7, 24), geo, TRIM)
-- Gable: two collidable shingle wedges, ridge N–S at x −46, Y 23.6 (25°, normal.Y 0.906 = floor). Tall back (+Z local) → the ridge.
local RISE = 12 * math.tan(math.rad(25))
for _, s in { -1, 1 } do
	part({ Class = "WedgePart", Name = "BarnRoof", Size = v3(24, RISE, 12), CFrame = CFrame.new(L(-46 + s * 6, 18 + RISE / 2, -28)) * CFrame.Angles(0, -s * math.pi / 2, 0),
		Color = SHINGLE, Material = WOOD }, geo)
	local ridge, eave = L(-46, 18 + RISE, -28), L(-46 + s * 12, 18, -28)
	local slope = CFrame.lookAt((ridge + eave) / 2, eave)
	for _, o in { -4.2, 0, 4.2 } do -- shingle courses (0.1 proud)
		prop({ Name = "ShingleCourse", Size = v3(24, 0.1, 1.3), CFrame = slope * CFrame.new(0, 0.05, o), Color = SHINGLE:Lerp(HUB_BROWN, 0.35), Material = WOOD }, deco)
	end
end
prop({ Name = "RidgeBoard", Size = v3(1.4, 0.2, 24), CFrame = CFrame.new(L(-46, 18 + RISE + 0.02, -28)), Color = HUB_BROWN, Material = WOOD }, deco)
do -- hayloft door above the arch's west mouth: dark panel + cream X brace (≤ 0.14 proud)
	local at = CFrame.new(L(-58.06, 14.6, -28))
	prop({ Name = "HayDoor", Size = v3(0.12, 5, 6), CFrame = at, Color = BARN_DK, Material = PLANKS }, deco)
	for _, s in { -1, 1 } do
		prop({ Name = "DoorBrace", Size = v3(0.14, 7.4, 0.6), CFrame = at * CFrame.Angles(s * math.rad(50), 0, 0), Color = COPING, Material = WOOD }, deco)
	end
end
Kit.hangingLantern(L(-46, 11, -28), deco) -- swaying inside the hayloft arch
Kit.hangingLantern(L(-46, 14, -13.4), deco, SOUTH) -- over the barn's south door
Kit.stringLights(L(-34.3, 17.4, -16.6), L(-24.3, 17.4, -12), deco, 5) -- across the alley's south mouth
task.wait()

-- ── Wheelhouse Lookout (SE, L1 18) + Wheel Wall (cream kick backstop) + turning water wheel ──
solid("Lookout", 16, 44, 0, 18, 34, 60, BRICK, BRICK_M)
retain({ { 16, 44, 34, 60 } }, 0, 18)
box("LookoutPaving", 18, 42, 18.1, 18.16, 36, 56, 0, PAVE, PAVE_M)
Kit.wjWall(CFrame.new(L(30, 24, 59)), v3(28, 12, 2), geo, TRIM)
Kit.hangingLantern(L(22, 28, 55.4), deco, NORTH)
do
	local c = L(30, 6, 61.6)
	-- one static collider shaped like the wheel (the visual spins inside it, nothing to run through)
	part({ Name = "WheelBody", Shape = Enum.PartType.Cylinder, Size = v3(3.2, 16.2, 16.2), CFrame = CFrame.new(c) * CFrame.Angles(0, math.rad(90), 0),
		Transparency = 1, Color = TIMBER }, geo)
	local wheel = Instance.new("Model")
	wheel.Name = "WaterWheel"
	prop({ Name = "Axle", Shape = Enum.PartType.Cylinder, Size = v3(3.4, 2.4, 2.4), CFrame = CFrame.new(c) * CFrame.Angles(0, math.rad(90), 0), Color = HUB_BROWN,
		Material = WOOD }, wheel)
	for k = 0, 7 do
		local a = k * math.pi / 4
		prop({ Name = "Rim", Size = v3(2 * 6.6 * math.tan(math.pi / 8) + 0.1, 0.8, 3), CFrame = CFrame.new(c + v3(math.cos(a), math.sin(a), 0) * 6.6) * CFrame.Angles(0, 0, a + math.pi / 2),
			Color = TIMBER, Material = WOOD }, wheel)
		local pa = a + math.pi / 8
		prop({ Name = "Paddle", Size = v3(1.4, 0.3, 3), CFrame = CFrame.new(c + v3(math.cos(pa), math.sin(pa), 0) * 7.3) * CFrame.Angles(0, 0, pa), Color = SHINGLE,
			Material = PLANKS }, wheel)
	end
	for k = 0, 1 do
		prop({ Name = "Spoke", Size = v3(13.2, 0.7, 0.7), CFrame = CFrame.new(c) * CFrame.Angles(0, 0, k * math.pi / 2 + math.pi / 4), Color = HUB_BROWN, Material = WOOD }, wheel)
	end
	wheel.WorldPivot = CFrame.new(c) -- local Z = world Z = the axle
	wheel:SetAttribute("Axis", "Z")
	wheel:SetAttribute("SpeedDeg", 18)
	wheel.Parent = deco
	CollectionService:AddTag(wheel, "Spin")
	-- water: outlet in the wall pours onto the wheel, tailrace runs flush to the rim
	prop({ Name = "Outlet", Size = v3(4.4, 1.6, 0.1), CFrame = CFrame.new(L(30, 16.6, 60.05)), Color = hex("3B3A36") }, deco)
	water("Spill", CFrame.new(L(30, 15.2, 60.25)), v3(3.6, 2.4, 0.2), nil, 4)
	water("Tailrace", CFrame.new(L(30, 0.04, 66.2)), v3(4, 0.06, 5.8), nil, 2)
	for _, s in { -1, 1 } do
		prop({ Name = "TailraceKerb", Size = v3(0.4, 0.3, 5.8), CFrame = CFrame.new(L(30 + s * 2.2, 0.15, 66.2)), Color = STONE, Material = SLATE_M }, deco)
	end
	Kit.waterfallMist(L(30, 0.5, 63.6), deco)
end
task.wait()

-- ── Mill Pond (SW basin, Y −6): half buried under the meadow rim (6-high grassy bank), stone rim, weir + waterfall, lily toadstool ──
local POND_W = L(POND.X, 0, POND.Z)
part({ Name = "PondFloor", Shape = Enum.PartType.Cylinder, Size = v3(6, 32, 32), CFrame = CFrame.new(POND_W + v3(0, -9, 0)) * UP, Color = STONE, Material = SLATE_M }, geo)
water("PondWater", CFrame.new(POND_W + v3(0, -4.8, 0)) * UP, v3(0.3, 31.6, 31.6), Enum.PartType.Cylinder, 1)
blob("PondUnder", POND_W + v3(-4, -15, 4), v3(30, 18, 30), ROCK, LIME_M)
local OUT = math.atan2(POND.Z, POND.X)
for _, off in { -99, -66, -33, 0, 33, 66, 99 } do
	local a = OUT + math.rad(off)
	local weir = off == 33
	local top = if weir then -4.9 else 0
	part({ Name = if weir then "PondWeir" else "PondRim", Size = v3(9.5, top + 12, 2.5), CFrame = CFrame.new(POND_W + v3(math.cos(a) * 15.25, (top - 12) / 2, math.sin(a) * 15.25))
		* CFrame.Angles(0, -a + math.pi / 2, 0), Color = STONE, Material = SAND_M }, geo)
	if weir then -- the pond spills over the weir and off the SW cliff
		local out = v3(math.cos(a), 0, math.sin(a))
		local lipAt = POND_W + v3(0, -4.9, 0) + out * 16.6
		water("Waterfall", CFrame.lookAt(lipAt - v3(0, 35, 0), lipAt - v3(0, 35, 0) + out), v3(6, 70, 0.3), nil, 4)
		water("WeirSpill", CFrame.lookAt(POND_W + v3(0, -4.85, 0) + out * 15.25, POND_W + v3(0, -4.85, 0) + out * 16.25), v3(6, 0.05, 2.6), nil, 4)
		Kit.waterfallMist(lipAt - v3(0, 8, 0), deco)
	end
end
local LILY = L(0, 0, 0) + v3(POND.X, 0, POND.Z).Unit * 82.5 -- 6 out from the pond centre, fully in the open crescent
Kit.mushroom(v3(LILY.X, -1.5 - 0.9, LILY.Z), 105, geo) -- top −1.5 → feet apex 26.6: pops back onto the meadow
task.wait()

-- ── Orchard + farm dressing (all off-route or mantle-height) ──
for i, l in { { -14, 40, 0.4 }, { -21, 53, -0.3 }, { -6, 54, 1.2 } } do -- 3 cream 4.5 log hops (#2 nudged off the W4 Start disc)
	part({ Name = "LogHop" .. i, Shape = Enum.PartType.Cylinder, Size = v3(7, 4.5, 4.5), CFrame = CFrame.new(L(l[1], 2.25, l[2])) * CFrame.Angles(0, l[3], 0),
		Color = COPING, Material = WOOD }, geo)
end
for _, h in { { -38, 0, 4 }, { 58, 0, 16 }, { -16, 18, -14 }, { 44, 18, 16 }, { 40, 18, 50 } } do
	hay(h[1], h[2], h[3])
end
for _, t in { { -48, 26, 1 }, { -60, 32, 0.9 }, { -14, 66, 1 }, { -34, -60, 1.1 }, { 6, -64, 0.9 }, { 58, -40, 1 }, { 56, 44, 0.9 } } do
	Kit.tree(L(t[1], 0, t[2]), deco, t[3])
end
for _, c in { { 64, -6, 22 }, { 66, 20, 20 }, { -64, -36, 22 }, { -6, -62, 20 } } do
	cypress(c[1], c[2], c[3])
end
box("WheatField", 54, 68, 0, 0.08, -14, 6, 0, WHEAT, FABRIC)
for k = 0, 2 do
	box("WheatRow", 55 + k * 4.6, 57.6 + k * 4.6, 0.08, 0.12, -13, 5, 0, WHEAT_DK, FABRIC)
end
fence(L(-14, 0, 20), L(4, 0, 20), SOUTH) -- against the Terrace south face
fence(L(44, 0, 37), L(44, 0, 56), EAST) -- against the Lookout east face
for _, f in { { -30, 5, 50 }, { 2, 6, -58 }, { 60, 5, 2 } } do -- butterflies by day (WorldFX on MORNING)
	Kit.fireflies(L(f[1], f[2], f[3]), 10, deco)
end
do -- cloud sea: clusters of overlapping flattened puffs far below (never one ellipsoid)
	local sea = Instance.new("Folder")
	sea.Name = "CloudSea"
	sea.Parent = course
	local rng = Random.new(11)
	for k = 0, 2 do
		local a = k * math.pi * 2 / 3 + 1.1
		local c = L(math.cos(a) * 240, -180, math.sin(a) * 240)
		for _ = 1, 4 do
			local s = rng:NextNumber(24, 60)
			blob("Cloud", c + v3(rng:NextNumber(-40, 40), rng:NextNumber(-6, 6), rng:NextNumber(-40, 40)), v3(s, s * 0.45, s * 0.85), hex("FFFFFF"), SMOOTH, sea).CastShadow = false
		end
	end
end
task.wait()

-- ── Grapple: brass ring over the Terrace (tested position) hung by Kit's iron hook from "Hook Rock" (Fable W2): a moored sky-rocklet
-- tethered by two festoons to the tower eave and the barn ridge. Props only; no post, no gallows. ──
Kit.grapple(L(-12, 50, -28), geo) -- no craneBase: hook plate top = 54.0
blob("HookRock", L(-12, 58.9, -28), v3(13, 10, 11), ROCK, LIME_M) -- bottom 53.9 swallows the hook plate
blob("HookRock", L(-10.5, 57.5, -27), v3(7, 6, 6.5), ROCK_DK, LIME_M) -- off-centre keel lobe
blob("HookRockTop", L(-12, 61.6, -28), v3(12.4, 4, 10.6), LAWN) -- grass lens
Kit.stringLights(L(-7, 58, -28), L(23.5, 69, -32.6), deco, 8) -- moored to the tower eave (r 10.6, back of the mill)
Kit.stringLights(L(-17, 58, -28), L(-46, 24, -28), deco, 8) -- moored to the barn ridge

-- ── Time Trial: Start, sign, checkpoints, 12 bananas on skill moments ──
-- Fable W4: 14 south of the old spot so the sightline clears the Terrace's south face and shows the mill from the Hilltop coping up.
-- No start gate: its posts would land on LogHop2 and checkpoint 5.
local start = Kit.start(L(-30, 0, 44), course)
local FACING = v3(0.63, 0, -0.77).Unit -- toward the windmill, the south trampoline (B5) and the leaderboard in frame
start:SetAttribute("Facing", FACING)
Kit.sign("Windmill Terraces", O - 20, 0.1, 22, deco, v3(-1, 0, 1), 7)
-- Fable W1: hand-placed hunt Leaderboard (SpeedrunService fills its Front face, so it never makes the bare slab), right of the Start's
-- view axis in front of the Terrace south face, facing the Start. Warm timber on two grounded posts, sill and a shingle cap.
local boardCF = CFrame.lookAt(L(-6, 10, 32), L(-30, 10, 44))
prop({ Name = "Leaderboard", Size = v3(12, 9, 0.6), CFrame = boardCF, Color = hex("4A3525"), Material = WOOD }, course)
prop({ Name = "LeaderboardBack", Size = v3(12.6, 9.6, 0.3), CFrame = boardCF * CFrame.new(0, 0, 0.45), Color = TIMBER, Material = WOOD }, deco)
for _, s in { -1, 1 } do
	prop({ Name = "LeaderboardPost", Size = v3(1.4, 15.4, 1.4), CFrame = boardCF * CFrame.new(s * 6.7, -2.3, 0.2), Color = TIMBER, Material = WOOD }, deco)
end
prop({ Name = "LeaderboardSill", Size = v3(13.4, 0.6, 1.6), CFrame = boardCF * CFrame.new(0, -4.8, 0.2), Color = TIMBER, Material = WOOD }, deco)
prop({ Name = "LeaderboardCap", Size = v3(15.4, 0.8, 2.4), CFrame = boardCF * CFrame.new(0, 5.8, 0.2), Color = SHINGLE, Material = WOOD }, deco)
for i, cp in { { -60, 0, -6 }, { -20, 18, 0 }, { 22, 18, 40 }, { 30, 36, -16 }, { -42, 0, 38 } } do -- CP5 2 off the new Start disc
	Kit.checkpoint(i, L(cp[1], cp[2], cp[3]), M.Checkpoints)
end
b(L(-46, 2.5, -28)) -- B1 hayloft arch, dead centre
b(L(-29, 14, -28)) -- B2 Barn Alley, after kick 1
b(L(-46, 27, -28)) -- B3 above the barn ridge
b(v3(LILY.X, 18, LILY.Z)) -- B4 pond lily's rising column
b(L(12, 14, 25.4)) -- B5 rising column above the south trampoline
b(L(20, chuteY(4) + 2.5, 4)) -- B6 Millrace, mid-slide
b(L(20, 21, 27)) -- B7 mid-air over the lip gap
b(L(30, 24, 55)) -- B8 on the Wheel Wall: slam-kick reward
b(L(27, 38.5, -46)) -- B9 crest of the Buttress corner climb
b(galleryAt(PAD_DEG, GALLERY_TOP + 3)) -- B10 windmill gallery, over the Hilltop pad
b(L(-12, 38, -28)) -- B11 under the grapple ring (tune the rope arc in play)
b(L(-72, 3, -14)) -- B12 meadow rim west of the barn (void edge)

-- ── Tag contracts: 14 plain spawn Parts (zero SpawnLocations), 6 power-up spots ──
local SPAWNS = {
	L(-50, 0, 10), L(-46, 0, -48), L(0, 0, 60), L(56, 0, 30), L(62, 0, -20), L(20, 0, -62), L(-20, 0, -60), -- meadow
	L(-10, 18, 8), L(0, 18, -36), L(40, 18, 8), L(30, 18, 46), -- terrace, lookout
	L(16, 36, -44), L(-45, 18 + RISE - math.tan(math.rad(25)), -24), galleryAt(-90, GALLERY_TOP), -- hilltop, barn ridge, gallery (WSW)
}
for i, p in SPAWNS do
	prop({ Name = "Spawn_" .. i, Size = v3(4, 0.4, 4), CFrame = CFrame.lookAt(p + v3(0, 0.2, 0), TOWER_AT * v3(1, 0, 1) + v3(0, p.Y + 0.2, 0)),
		Transparency = 1 }, M.Spawns)
end
for i, p in { L(-40, 3, -4), L(-6, 21, -20), L(16, 39, -30), L(36, 21, 40), L(-46, 21 + RISE, -36), L(-52, -3, 62) } do
	prop({ Name = "PowerupSpawn_" .. i, Size = v3(2, 2, 2), CFrame = CFrame.new(p), Transparency = 1 }, M.PowerupSpawns)
end

-- ── Builder asserts ──
local spawns, locs = M.Spawns:GetChildren(), 0
for i, s in spawns do
	if s:IsA("SpawnLocation") then
		locs += 1
	end
	local p = (s :: BasePart).CFrame.Position
	assert((p - start.CFrame.Position).Magnitude >= 24, s.Name .. " is within 24 of the Start")
	for j = i + 1, #spawns do
		assert((p - (spawns[j] :: BasePart).CFrame.Position).Magnitude >= 24, s.Name .. " and " .. spawns[j].Name .. " are under 24 apart")
	end
end
assert(#spawns >= 12 and locs == 0, "Windmill wants 12+ Spawns, all plain Parts (no SpawnLocation)")
assert(#M.PowerupSpawns:GetChildren() >= 6, "Windmill wants 6+ PowerupSpawns")
assert(nB == 12 and #M.Bananas:GetChildren() == 12, "Windmill wants 12 bananas B1..B12")
for i = 1, 12 do
	assert(M.Bananas:FindFirstChild("B" .. i), "missing banana B" .. i)
end
assert(course:FindFirstChild("Start") and typeof(start:GetAttribute("Facing")) == "Vector3", "Start needs a Facing")
assert(course:FindFirstChild("Leaderboard"), "Windmill wants a hand-placed, grounded Leaderboard (rule 4)")
for _, d in course:GetDescendants() do
	assert(not d:IsA("TrussPart") and not d:IsA("SpawnLocation"), "no TrussPart / SpawnLocation in Windmill Terraces")
end
assert(Kit.count <= 720, ("Windmill Terraces is over the 720-part budget (%d)"):format(Kit.count))

course.Parent = maps
game:GetService("ChangeHistoryService"):SetWaypoint("Build Windmill Terraces (Course_1)")
print(("Windmill Terraces: %d parts (Kit.count)"):format(Kit.count))
return ("Course_1 (Windmill Terraces) built: %d parts, %d bananas, %d spawns, %d power-up spots, tower %s, rotor %s"):format(Kit.count, nB, #spawns,
	#M.PowerupSpawns:GetChildren(), if tower then "mesh" else "fallback", if rotorFallback then "fallback" else "mesh")
