-- Builds Workspace.Maps.Hub = "Suncrest Plaza" (docs/big-revamp-master-plan.md §C2; layout Opus §2.2–2.5, art Fable §2.8 A, refs
-- assets/refs/revamp/1A (layout canon) + 1B (materials only: every walkable roof is a FLAT terracotta terrace with cream coping)).
-- Tag arena + 20-banana Banana Hunt. Run in Studio Edit mode (execute_luau). Re-runnable. All geometry on Kit.luau.
-- Origin (0, 0, 0), x = east, z = south. ONE landmass: main disc r 84 (Y 0) + south Launch Deck lobe r 30 at (0, 0, 96), cliff skirts
-- + tapered rock underside all round. Layers: L0 Y 0 (courtyard, outer ring, deck), L1 Y 18 (four building roofs), L2 Y 36 (clocktower
-- deck, Lookout Rock), belfry roof 50…52. No TrussPart, no void between walkable areas, all water fake (props, no Terrain = no Swimming).
--
-- Physics: g 196.2; run 30; jump apex 8.57; flat running jump 16.2. Flat pad: rise = Power² / 392.4.
-- Trampolines (Fable C2 seating ruling): Kit.trampoline(pos = deckTop + 1.3, …, height 2.6) → pad top = deckTop + 2.6, mesh feet flush.
--   P95: 2.6 + 23.0 = feet 25.6 above the deck → clears an 18 roof (courtyard) / a 36 deck from an 18 roof (43.6). tramp() asserts it.
-- Toadstools: hitbox top = `top`; P105 rise 28.1, P95 rise 23.0.
-- Sunrise Chute: one solid glazed-tile WedgePart (IceSurface), clocktower deck (z 0, Y 36) → Clock House south edge (z 28, Y 18),
--   x 44…56, pitch 32.7°, solid down to the roof (no gap to bonk under). Launches south over the SE lane into the Waterfall Pool.
--
-- Deviations from Opus §2.2–2.5 (conflicts in the spec):
--   • Clocktower trampoline moved from (50, 18, 5.4) (inside the chute wedge) to the tower's north face (50, 18, −17.4).
--   • Clock House roof spawn (48, 18, 18) is inside the chute too → (41, 18, −22).
--   • Hero spawn (−14, 0, −22) sits NORTH-WEST of the fountain (Fable C2 S8) so the first frame is a knee-high rim → Launch Gate arch →
--     Practice Park gate with the plinth clear of the arch, kick wall and trampoline (from Opus's (±24, ·, ±20) the 20-long arch tunnel
--     is opaque; from (8, −20) the plinth hid the hero kick wall). Courtyard SpawnLocations all face the Launch Gate.
--   • Portal gates on an arc round (0, 92) r 22 (not a straight z 108 row) so Practice Park sits ON the arch axis (master plan).
--   • Fountain pop trampoline beside the rim (inner basin is too narrow for a 10-wide pad round the plinth).
--
-- Part budget (Kit.count, worst case = no Blender assets): asserted ≤ 1100; bananas alone are 160 of it in fallback. Measured after Fable
-- C2 S1–S13 (Lune): 1072 all-fallback, 914 with today's Studio assets (GoldenBanana / GrappleRing / CrystalCluster), 751 once the nine
-- C2 GLBs (CliffSkirt_A/B/C, Trampoline, HangingLantern, FungiCluster_A/B/C, WindmillRotor) are imported too.
local Kit = loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/tools/maps/Kit.luau?t=" .. os.clock()))()
local CollectionService = game:GetService("CollectionService")
local C, part, prop = Kit.C, Kit.part, Kit.prop
local hex = Color3.fromHex
local SMOOTH, PLASTER, WOOD, PLANKS = Enum.Material.SmoothPlastic, Enum.Material.Plaster, Enum.Material.Wood, Enum.Material.WoodPlanks
local SAND_M, LIME_M, PAVE_M, CLAY_M = Enum.Material.Sandstone, Enum.Material.Limestone, Enum.Material.Pavement, Enum.Material.ClayRoofTiles
local TILE_M, GLASS, METAL, NEON = Enum.Material.CeramicTiles, Enum.Material.Glass, Enum.Material.Metal, Enum.Material.Neon
local UP = CFrame.Angles(0, 0, math.rad(90)) -- cylinder axis (X) → vertical

-- Suncrest palette (Fable §2.8 A): cream stucco on darker sandstone, terracotta terraces, teal shutters, sun gold, lawn, warm limestone.
-- STUCCO one step warmer than Kit.wjWall's plaster (Fable C2 S11) so cream kick walls stay the lightest verticals.
-- Art revamp palette (docs/art-revamp/locked.md §2): terracotta, timber, teal, rock, grass re-sampled; stucco / coping / honey unchanged.
local STUCCO, BASE, COPING, TERRA = hex("F6E3C2"),hex("D2AE7E"), hex("F3E4C6"), hex("DB7542")
local TEAL, GOLD, LAWN, ROCK, ROCK_DK = hex("3C918D"), hex("FFC83D"), hex("99BD52"), hex("DAA171"), hex("A67461")
local PAVE, PAVE_DK, TIMBER, WATER = hex("E9D3A6"), hex("D7BC8C"), hex("7E4A29"), hex("3FD3D0")
local GREEN, GREEN_DK, TRUNK = hex("6E9C44"), hex("3F7436"), hex("AB663B")

local hub, maps, M = Kit.newMap("Hub")
hub:SetAttribute("DisplayName", "Suncrest Plaza")
hub:SetAttribute("LightingPreset", "GOLDEN")
M.Checkpoints:Destroy() -- the hunt is any-order: no checkpoints
local geo, deco = M.Geometry, M.Decor
for _, n in { "Spawns", "PowerupSpawns" } do
	M[n] = Instance.new("Folder")
	M[n].Name = n
	M[n].Parent = hub
end

-- ── Helpers ───────────────────────────────────────────────────────────────
local function v3(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end
-- Collidable box spanning x0..x1, y0..y1, z0..z1.
local function solid(name: string, x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, color: Color3, mat: Enum.Material?): BasePart
	return part({ Name = name, Size = v3(x1 - x0, y1 - y0, z1 - z0), CFrame = CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), Color = color,
		Material = mat or SMOOTH }, geo)
end
-- Prop box grown by `proud` on the four sides (bands, caps, paving).
local function box(name: string, x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, proud: number, color: Color3, mat: Enum.Material?,
	parent: Instance?): BasePart
	return prop({ Name = name, Size = v3(x1 - x0 + proud * 2, y1 - y0, z1 - z0 + proud * 2), CFrame = CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2),
		Color = color, Material = mat or SMOOTH }, parent or deco)
end
-- Ellipsoid prop (block + Sphere mesh fills any Size).
local function blob(name: string, pos: Vector3, size: Vector3, color: Color3, mat: Enum.Material?, parent: Instance?): BasePart
	local p = prop({ Name = name, Size = size, CFrame = CFrame.new(pos), Color = color, Material = mat or SMOOTH }, parent or deco)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end
-- Vertical cylinder, base at `base` (prop unless `collide`).
local function column(name: string, base: Vector3, h: number, dia: number, color: Color3, mat: Enum.Material?, parent: Instance?, collide: boolean?): BasePart
	local props = { Name = name, Shape = Enum.PartType.Cylinder, Size = v3(h, dia, dia), CFrame = CFrame.new(base + v3(0, h / 2, 0)) * UP, Color = color,
		Material = mat or SMOOTH }
	return if collide then part(props, parent or geo) else prop(props, parent or deco)
end
-- Flat walkable roof terrace at `top`: cream stone coping band (0.18 proud, top +0.1) + terracotta tile field inset 1.4 + a flush
-- darker tile inlay inset 4 (two-tone roof, Fable C2 S7). 3 parts.
local function terrace(x0: number, x1: number, z0: number, z1: number, top: number)
	box("Coping", x0, x1, top - 1.1, top + 0.1, z0, z1, 0.18, COPING, LIME_M)
	box("RoofTile", x0 + 1.4, x1 - 1.4, top + 0.1, top + 0.16, z0 + 1.4, z1 - 1.4, 0, TERRA, CLAY_M)
	box("RoofInlay", x0 + 4, x1 - 4, top + 0.16, top + 0.19, z0 + 4, z1 - 4, 0, hex("C4623A"), CLAY_M)
end
-- Window on a wall point with outward normal (nx, nz): dark pane + two teal shutters (≤ 0.12 proud) + a terracotta flower box with a
-- green and pink top (0.5 proud). 6 parts.
local function window(x: number, y: number, z: number, nx: number, nz: number)
	local at = v3(x, y, z)
	local cf = CFrame.lookAt(at, at + v3(nx, 0, nz)) -- front (−Z) faces out
	if Kit.visual("WindowShuttered", cf, nil, deco) then -- pivot = back-plane centre, front faces −Z
		return
	end
	prop({ Name = "Window", Size = v3(2.6, 3.6, 0.08), CFrame = cf * CFrame.new(0, 0, -0.04), Color = hex("3B4656") }, deco)
	for _, s in { -1, 1 } do
		prop({ Name = "Shutter", Size = v3(1.4, 3.8, 0.12), CFrame = cf * CFrame.new(s * 2.05, 0, -0.06), Color = TEAL, Material = WOOD }, deco)
	end
	prop({ Name = "FlowerBox", Size = v3(3, 0.7, 0.5), CFrame = cf * CFrame.new(0, -2.3, -0.25), Color = TERRA, Material = CLAY_M }, deco)
	blob("FlowerBoxGreen", (cf * CFrame.new(0, -1.85, -0.25)).Position, v3(2.8, 0.5, 0.45), GREEN)
	blob("FlowerBoxBloom", (cf * CFrame.new(0.5, -1.7, -0.3)).Position, v3(1.6, 0.4, 0.35), hex("FF9EC4"))
end
-- Round voussoir arch on a face plane z = faceZ over an opening centred at x = ax: 5 stones on a ring of radius r springing at `spring`
-- (stone 3 tall → crown intrados = spring + r − 1.5 = the opening top), 0.18 proud each side of the face. 5 parts.
-- ArchRing mesh (intrados r 5 · scale, pivot springing-line centre on its back plane) facing `out` (±1 along z) when imported.
local function voussoirs(ax: number, faceZ: number, spring: number, r: number, stoneW: number, out: number, scale: number)
	local at = v3(ax, spring, faceZ)
	if Kit.visual("ArchRing", CFrame.lookAt(at, at + v3(0, 0, out)), scale, deco) then
		return
	end
	for k = 0, 4 do
		local th = (k + 0.5) * math.pi / 5
		local key = k == 2
		local rr = if key then r + 0.4 else r
		prop({ Name = if key then "Keystone" else "Voussoir", Size = v3(if key then stoneW * 0.85 else stoneW, if key then 3.8 else 3, 0.36),
			CFrame = CFrame.new(ax + math.cos(th) * rr, spring + math.sin(th) * rr, faceZ) * CFrame.Angles(0, 0, th - math.pi / 2),
			Color = if key then COPING else BASE, Material = SAND_M }, deco)
	end
end
-- Stone planter box (prop, dead corner) with a hedge top; roofs use w 4 so three read per roof (Fable P5). 2 parts.
local function planter(x: number, y: number, z: number, w: number)
	box("Planter", x - w / 2, x + w / 2, y, y + 1.4, z - w / 2, z + w / 2, 0, BASE, SAND_M)
	blob("Flowers", v3(x, y + 1.6, z), v3(w * 0.9, 1.4, w * 0.9), GREEN)
end
-- Slim cypress: trunk + two stacked spindles (never one ball). 3 parts.
local function cypress(x: number, z: number, h: number)
	if Kit.visual("Cypress", CFrame.new(x, 0, z), h / 24, deco) then -- 24 tall at scale 1, pivot bottom-centre
		return
	end
	local m = Instance.new("Model")
	m.Name = "Cypress"
	column("Trunk", v3(x, 0, z), h * 0.25, 0.9, TRUNK, WOOD, m)
	blob("Spire", v3(x, h * 0.5, z), v3(h * 0.26, h * 0.72, h * 0.26), GREEN_DK, SMOOTH, m)
	blob("Tip", v3(x, h * 0.84, z), v3(h * 0.15, h * 0.36, h * 0.15), GREEN, SMOOTH, m)
	m.Parent = deco
end
-- Trampoline on a deck (Fable C2 ruling: height 2.6, pos = deck + 1.3). Asserts its feet clear `target` by 3+.
local function tramp(x: number, deckTop: number, z: number, power: number, target: number)
	local apex = deckTop + 2.6 + power * power / 392.4
	assert(apex >= target + 3, ("trampoline at (%g, %g) peaks %.1f, needs %.1f"):format(x, z, apex, target + 3))
	return Kit.trampoline(v3(x, deckTop + 1.3, z), power, geo, nil, 2.6)
end
-- Toadstool whose hitbox TOP is at `top`.
local function mush(x: number, top: number, z: number, power: number)
	return Kit.mushroom(v3(x, top - 0.9, z), power, geo)
end
local nB = 0
local function b(x: number, y: number, z: number)
	nB += 1
	Kit.banana(nB, v3(x, y, z), M.Bananas)
end
-- Fake water sheet (see-through, WorldFX ripples it). 1 part.
local function water(name: string, cf: CFrame, size: Vector3, shape: Enum.PartType?, speed: number?): BasePart
	local w = prop({ Name = name, Shape = shape or Enum.PartType.Block, Size = size, CFrame = cf, Color = WATER, Material = GLASS, Transparency = 0.3,
		CastShadow = false }, deco)
	w:SetAttribute("Speed", speed or 1.5)
	CollectionService:AddTag(w, "WaterFlow")
	return w
end
-- Bunting: n pennants (props) hanging from a sagging cord a → b; the cord is Beams between the flags (no parts). n parts.
local FLAG_COLORS = { TEAL, TERRA, GOLD, hex("FFFFFF"), hex("FF9EC4") }
local function bunting(a: Vector3, bEnd: Vector3, n: number)
	local sag = math.max(1, (bEnd - a).Magnitude * 0.06)
	local dir = Vector3.new(bEnd.X - a.X, 0, bEnd.Z - a.Z).Unit
	local prev: Attachment? = nil
	for i = 1, n do
		local t = i / (n + 1)
		local p = a:Lerp(bEnd, t) - v3(0, 4 * sag * t * (1 - t), 0)
		-- Rx(π) flips the wedge: full edge on top (on the cord), point hanging down
		-- bold pennants (Fable C2 S11: 1.5 × 1.1 read as confetti)
		local flag = prop({ Class = "WedgePart", Name = "Flag", Size = v3(0.08, 2.4, 1.8), CFrame = CFrame.lookAt(p, p + dir) * CFrame.new(0, -1.2, 0) * CFrame.Angles(math.pi, 0, 0),
			Color = FLAG_COLORS[(i - 1) % #FLAG_COLORS + 1], CastShadow = false }, deco)
		local att = Instance.new("Attachment")
		att.Position = v3(0, -1.2, 0) -- = the cord point (flag's local +Y is world down)
		att.Parent = flag
		if prev then
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = prev, att
			beam.Width0, beam.Width1, beam.FaceCamera, beam.Segments = 0.08, 0.08, true, 2
			beam.Color, beam.Transparency, beam.LightInfluence = ColorSequence.new(hex("F3E4C6")), NumberSequence.new(0), 1
			beam.Parent = flag
		end
		prev = att
	end
end
local NORTH, SOUTH, EAST, WEST = v3(0, 0, -1), v3(0, 0, 1), v3(1, 0, 0), v3(-1, 0, 0)

-- ── Ground: ONE landmass ──────────────────────────────────────────────────
-- Main disc Y −18…0 and the Launch Deck lobe Y −10…0 overlap at z 66…84; both tops are hidden under paving where they meet.
-- Both cylinders are warm rock on the sides (Fable C2 S3: no green / paved cylinder wall wherever a skirt is skipped); the lawn is a
-- flush prop disc. Paving (S12): warm Limestone fields, Pavement only on the path fountain → Launch Gate and the fountain ring.
part({ Name = "Ground", Shape = Enum.PartType.Cylinder, Size = v3(18, 168, 168), CFrame = CFrame.new(0, -9, 0) * UP, Color = ROCK, Material = SMOOTH }, geo)
prop({ Name = "Lawn", Shape = Enum.PartType.Cylinder, Size = v3(0.05, 168, 168), CFrame = CFrame.new(0, 0.025, 0) * UP, Color = LAWN }, deco)
part({ Name = "LaunchDeck", Shape = Enum.PartType.Cylinder, Size = v3(10, 60, 60), CFrame = CFrame.new(0, -5, 96) * UP, Color = ROCK, Material = PAVE_M }, geo)
box("CourtyardPaving", -36, 36, 0, 0.08, -36, 36, 0, PAVE, LIME_M)
prop({ Name = "FountainRing", Shape = Enum.PartType.Cylinder, Size = v3(0.1, 34, 34), CFrame = CFrame.new(0, 0.07, 0) * UP, Color = PAVE_DK, Material = PAVE_M }, deco)
prop({ Name = "DeckPaving", Shape = Enum.PartType.Cylinder, Size = v3(0.1, 59.6, 59.6), CFrame = CFrame.new(0, 0.06, 96) * UP, Color = PAVE_DK, Material = LIME_M }, deco)
box("GatePath", -7, 7, 0, 0.1, 17, 68, 0, PAVE, PAVE_M) -- fountain ring edge → through the Launch Gate arch → deck
-- Tapered limestone underside: broad lens (top hidden inside the ground slab, equator r 83 at its −18 floor) + two keels.
blob("Underside", v3(0, -18.2, 0), v3(166, 36, 166), ROCK, LIME_M)
local KEEL = ROCK:Lerp(ROCK_DK, 0.2) -- Fable P4 + final gate: shaded underside still read chocolate at 0.5, so keep it near the skirt's lit rock
blob("Underside", v3(6, -44, -4), v3(124, 46, 116), KEEL, LIME_M)
blob("Underside", v3(-8, -68, 6), v3(64, 40, 58), KEEL, LIME_M)
blob("Underside", v3(0, -10.2, 98), v3(58, 20, 58), ROCK, LIME_M)
blob("Underside", v3(2, -26, 100), v3(36, 28, 34), ROCK_DK, LIME_M)
-- Cliff skirts round both rims (modules buried in the other lobe / the pool / the Lookout Rock are skipped). Fable C2 S3: ONE module
-- height on both rings (scale 1.25 = 22.5 tall), stretched along the chord with Kit.cliffSkirt's `width`; each module ENDS on the rim
-- (no sky sliver behind a straight back); sharp joints (the lobe turns 45°) get a rock plug, the lobe/disc junction two buttresses.
local VARIANTS = { "A", "B", "C" }
local SKIRT_S = 1.25
local skirtN = 0
local function skirtRing(cx: number, cz: number, r: number, skip: (Vector3) -> boolean)
	local n = math.floor(2 * math.pi * r / (20 * SKIRT_S) + 0.5) -- 21 on the disc, 8 on the lobe
	local half = math.pi / n
	for k = 0, n - 1 do
		local a = (k + 0.5) / n * 2 * math.pi
		local out = v3(math.cos(a), 0, math.sin(a))
		if not skip(v3(cx, 0, cz) + out * r) then
			skirtN += 1
			local p = v3(cx, 0, cz) + out * (r * math.cos(half))
			Kit.cliffSkirt(CFrame.lookAt(p, p - out), deco, VARIANTS[skirtN % 3 + 1], ROCK, LAWN, SKIRT_S, 2 * r * math.sin(half) * 1.04)
			if half * 2 > math.rad(24) then -- sharp joint: one rock lobe closes the wedge (top −0.4, never above the rim)
				local j = v3(cx, -11.4, cz) + v3(math.cos(a + half), 0, math.sin(a + half)) * (r + 2.5)
				blob("CliffCorner", j, v3(9, 22, 9), ROCK, LIME_M)
			end
		end
	end
end
local POOL, ROCK_C, LOBE = v3(50, 0, 70), v3(-64, 0, -64), v3(0, 0, 96)
skirtRing(0, 0, 84, function(p)
	return (p - LOBE).Magnitude < 31 or (p - POOL).Magnitude < 16 or (p - ROCK_C).Magnitude < 13
end)
skirtRing(0, 96, 30, function(p)
	return p.Magnitude < 85
end)
for _, s in { -1, 1 } do -- junction buttresses where the lobe meets the disc (the skipped-skirt seam at (±25.4, 80.1))
	blob("CliffCorner", v3(s * 28, -13.2, 82), v3(18, 26, 18), ROCK, LIME_M)
end
task.wait()

-- ── Courtyard (L0): banana fountain, fountain-pop trampoline ──────────────
-- Basin floor (Y 0…0.6, r 10) inside a 12-stone knee-high rim (r 10…12.5, top 2.2: Fable C2 S8 opens the spawn frame over the water);
-- fake water; plinth top 6 with the monument; a second-tier bowl under the cap spills four thin arcs into the basin.
part({ Name = "FountainBasin", Shape = Enum.PartType.Cylinder, Size = v3(0.6, 20.4, 20.4), CFrame = CFrame.new(0, 0.3, 0) * UP, Color = BASE, Material = SAND_M }, geo)
for k = 0, 11 do
	local a = k * math.pi / 6
	part({ Name = "FountainRim", Size = v3(6.7, 2.2, 2.5), CFrame = CFrame.new(math.cos(a) * 11.25, 1.1, math.sin(a) * 11.25) * CFrame.Angles(0, -a + math.pi / 2, 0),
		Color = BASE, Material = SAND_M }, geo)
end
water("FountainWater", CFrame.new(0, 1.5, 0) * UP, v3(0.2, 20.2, 20.2), Enum.PartType.Cylinder, 1)
column("Plinth", v3(0, 0.6, 0), 5.4, 6, BASE, SAND_M, geo, true)
column("PlinthCap", v3(0, 5.85, 0), 0.3, 6.36, COPING, SAND_M)
column("FountainBowl", v3(0, 4.9, 0), 0.8, 9, COPING, SAND_M)
water("BowlWater", CFrame.new(0, 5.72, 0) * UP, v3(0.08, 8, 8), Enum.PartType.Cylinder, 1)
for k = 0, 3 do -- four thin spills: bowl lip (r 4.3, Y 5.75) → basin water (r 6.5, Y 1.5)
	local a = k * math.pi / 2 + math.pi / 4
	local out = v3(math.cos(a), 0, math.sin(a))
	local p0, p1 = out * 4.3 + v3(0, 5.75, 0), out * 6.5 + v3(0, 1.5, 0)
	local j = water("Jet", CFrame.lookAt((p0 + p1) / 2, p1), v3(0.35, 0.35, (p1 - p0).Magnitude), nil, 3)
	j.Color, j.Transparency = hex("DFF8FF"), 0.45
end
-- Monument: the GoldenBanana mesh scaled to 10 studs long when imported, else a 6-segment sculpted golden banana (~9 tall). Props.
local mono = Kit.visual("GoldenBanana", CFrame.new(0, 12, 0) * CFrame.Angles(0, 0.5, 0), nil, deco)
if mono then
	if mono:IsA("Model") then
		local ext = mono:GetExtentsSize()
		mono:ScaleTo(mono:GetScale() * 10 / math.max(ext.X, ext.Y, ext.Z))
		local bcf, bsize = mono:GetBoundingBox()
		mono:PivotTo(mono:GetPivot() + v3(0, 6 - (bcf.Y - bsize.Y / 2), 0))
	elseif mono:IsA("BasePart") then
		mono.Size *= 10 / math.max(mono.Size.X, mono.Size.Y, mono.Size.Z)
		mono.CFrame = CFrame.new(0, 6 + mono.Size.Y / 2, 0) * mono.CFrame.Rotation
	end
	for _, d in mono:GetDescendants() do
		if d:IsA("BasePart") then
			d.Color, d.Reflectance = GOLD, 0.2
		end
	end
else
	local R = 6
	local pose = CFrame.new(-R * 0.35, 6 + R * 0.78, 0) * CFrame.Angles(0, 0.5, 0)
	local function seg(theta: number, along: number): CFrame -- point on the arc, local X along the peel (Kit sculpt, ×4)
		return pose * CFrame.new(R * (0.85 - math.cos(theta)), R * math.sin(theta), 0) * CFrame.Angles(0, 0, math.rad(90) - theta) * CFrame.new(along, 0, 0)
	end
	for k, d in { 0.5, 0.78, 0.9, 0.78, 0.5 } do
		blob("Monument", Vector3.zero, v3(4.2, d * 4, d * 4), GOLD).CFrame = seg(math.rad((k - 3) * 24), 0)
	end
	prop({ Name = "MonumentStem", Shape = Enum.PartType.Cylinder, Size = v3(2, 1.1, 1.1), CFrame = seg(math.rad(50), 1.4), Color = hex("8A5A1E") }, deco)
end
for _, d in deco:GetChildren() do
	if d.Name == "Monument" and d:IsA("BasePart") then
		d.Reflectance = 0.2
	end
end
-- Fountain pop: P95 beside the west rim → feet 25.6 (juke over the courtyard / onto the Pavilion edge).
tramp(-18, 0, 6, 95, 18)
b(-18, 22, 6) -- fountain-pop apex

-- Water line part 1: flush rill (stone channel + water) from the fountain to the SE lane and on to the pool (part 2 below).
-- Fable C2 S13: soft teal water 1.4 wide in a 4.4-wide stone channel, meandering in gentle bends (no straight cyan stripe). Segments
-- overlap 1 stud at each bend (covers the outer-corner wedge) and alternate 0.005 in height so the overlaps never z-fight.
local RILL = { v3(9, 0, 9), v3(20, 0, 19), v3(31, 0, 27), v3(40, 0, 40), v3(44, 0, 54), v3(48.6, 0, 68.1) }
for i = 1, #RILL - 1 do
	local a, c = RILL[i], RILL[i + 1]
	local cf, len = CFrame.lookAt((a + c) / 2, c), (c - a).Magnitude + 2
	local dy = (i % 2) * 0.005
	prop({ Name = "RillStone", Size = v3(4.4, 0.12, len), CFrame = cf * CFrame.new(0, 0.075 + dy, 0), Color = BASE, Material = SAND_M }, deco)
	water("Rill", cf * CFrame.new(0, 0.15 + dy, 0), v3(1.4, 0.04, len), nil, 2).Color = hex("2FA9B8")
end

-- ── Podium (z −34…−28) + Server Leaderboard Wall on the Market Hall's south face ─
local podium = Instance.new("Model")
podium.Name = "Podium"
for i, s in { { 0, 4.5, GOLD }, { -7, 3, hex("D9DEE4") }, { 7, 1.5, hex("D59A62") } } do
	local step = part({ Name = "Step" .. i, Size = v3(6, s[2], 6), CFrame = CFrame.new(s[1], s[2] / 2, -31), Color = COPING, Material = LIME_M }, podium)
	prop({ Name = "Plaque", Size = v3(3.4, math.min(1.2, s[2] - 0.3), 0.1), CFrame = CFrame.new(s[1], s[2] / 2, -27.95), Color = s[3], Material = METAL }, podium)
	local spot = Instance.new("Attachment")
	spot.Name = "Spot" .. i
	spot.Position = v3(0, s[2] / 2, 0)
	spot.Parent = step
end
podium.Parent = hub
-- Flush dark board (0.05 proud of the hall face) + timber frame (0.2 proud), tagged NoWallJump: it never reads as a kick wall.
local wall = part({ Name = "ServerLeaderboardWall", Size = v3(28, 16, 2), CFrame = CFrame.new(0, 8, -38.95), Color = hex("4A3525"), Material = WOOD }, hub)
CollectionService:AddTag(wall, "NoWallJump")
local wallGui = Instance.new("SurfaceGui")
wallGui.Face, wallGui.SizingMode, wallGui.PixelsPerStud, wallGui.LightInfluence = Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 20, 0.3
wallGui.Parent = wall
local title = Instance.new("TextLabel")
title.Name, title.Size, title.Position = "Title", UDim2.fromScale(0.9, 0.14), UDim2.fromScale(0.05, 0.04)
title.BackgroundTransparency, title.Font, title.TextScaled = 1, Enum.Font.FredokaOne, true
title.Text, title.TextColor3 = "SUNCREST CHAMPIONS", hex("FFD46B")
title.Parent = wallGui
for _, r in { { 0, 15.6, 28.6, 0.8 }, { 0, 0.4, 28.6, 0.8 }, { -13.9, 8, 0.8, 16 }, { 13.9, 8, 0.8, 16 } } do
	prop({ Name = "BoardFrame", Size = v3(r[3], r[4], 0.3), CFrame = CFrame.new(r[1], r[2], -37.95), Color = C.timber, Material = WOOD }, deco)
end
task.wait()

-- ── Market Hall (N, L1 18): two 1-second arches (x −24…−14, 14…24; 10 × 11 × 20), stalls with awnings on the north face ──
solid("MarketPierW", -28, -24, 0, 11, -58, -38, STUCCO, PLASTER)
solid("MarketPierM", -14, 14, 0, 11, -58, -38, STUCCO, PLASTER)
solid("MarketPierE", 24, 28, 0, 11, -58, -38, STUCCO, PLASTER)
solid("MarketRoofSlab", -28, 28, 11, 18, -58, -38, STUCCO, PLASTER)
terrace(-28, 28, -58, -38, 18)
for _, p in { { -28, -24 }, { -14, 14 }, { 24, 28 } } do
	box("BaseCourse", p[1], p[2], 0, 3, -58, -38, 0.15, BASE, SAND_M)
end
box("TimberBeam", -28, 28, 11, 12, -58, -38, 0.15, TIMBER, WOOD)
for _, ax in { -19, 19 } do
	voussoirs(ax, -38, 6, 6.5, 4, 1, 1)
	Kit.hangingLantern(v3(ax, 11, -38.6), deco)
	b(ax, 2.5, -48) -- dead centre of each arch
end
-- Stalls (outer ring side): collidable counter + 2-thick collidable awning (cream with terracotta stripes). Decor since mantles
-- were removed (the Market roof is reached by the P95 trampolines below).
for _, x in { -8, 8 } do
	solid("StallCounter", x - 4, x + 4, 0, 3.5, -61.5, -58, TIMBER, PLANKS)
	local aw = part({ Name = "Awning", Size = v3(9, 2, 4.4), CFrame = CFrame.new(x, 8.6, -60) * CFrame.Angles(math.rad(-20), 0, 0), Color = hex("FFF6E6"),
		Material = Enum.Material.Fabric }, geo)
	for _, s in { -3.6, 0, 3.6 } do
		prop({ Name = "AwningStripe", Size = v3(1.8, 0.05, 4.4), CFrame = aw.CFrame * CFrame.new(s, 1.02, 0), Color = TERRA, Material = Enum.Material.Fabric }, deco)
	end
end
for _, x in { -20, 20 } do
	window(x, 7, -58, 0, -1)
end
for _, s in { -1, 1 } do -- both ends (Fable C2 S11)
	window(s * 28, 7, -48, s, 0)
end
planter(-25, 18.1, -55, 4)
planter(25, 18.1, -41, 4)
planter(-12, 18.1, -55.5, 4) -- north parapet, off every run line (Fable C2 S7: 3+ per roof)
-- Courtyard → Market roof: P95 trampolines 5.4 off the hall face → feet 25.6 > 18.
tramp(-28, 0, -32.6, 95, 18)
tramp(28, 0, -32.6, 95, 18)
-- Grapple ring over the courtyard (tested position), hung by Kit's iron hook + chain from "Hook Rock" (Fable C2 S2): a small moored
-- sky-rocklet tethered to the belfry and the Market Hall parapet by two bunting lines. Props; nobody reaches Y 62.
Kit.grapple(v3(0, 58, -10), geo) -- no craneBase: hook plate top = 62.0
blob("HookRock", v3(0, 66.9, -10), v3(13, 10, 11), ROCK, LIME_M) -- bottom 61.9 swallows the hook plate
blob("HookRock", v3(1.5, 65.5, -9), v3(7, 6, 6.5), ROCK_DK, LIME_M) -- off-centre keel lobe, bottom 62.5
blob("HookRockTop", v3(0, 69.6, -10), v3(12.4, 4, 10.6), LAWN) -- grass lens
bunting(v3(5, 66, -10), v3(44, 52, -6), 8) -- mooring line to the belfry
bunting(v3(0, 66, -15), v3(0, 18, -40), 8) -- mooring line to the Market Hall parapet
b(0, 47, -4) -- swing under the grapple ring

-- ── Egg Pavilion (W, open-sided, roof slab 16…18 = 16 headroom, walkable terrace at 18) ──
for _, x in { -57, -39 } do
	for _, z in { -27, -9, 9, 27 } do
		solid("PavilionPost", x - 1, x + 1, 0, 16, z - 1, z + 1, TIMBER, WOOD)
	end
end
solid("PavilionRoof", -58, -38, 16, 18, -28, 28, STUCCO, PLASTER)
terrace(-58, -38, -28, 28, 18)
box("Fascia", -58, -38, 16, 16.9, -28, 28, 0.15, TIMBER, WOOD)
box("PavilionFloor", -58, -38, 0, 0.1, -28, 28, 0, PAVE_DK, LIME_M)
local EGGS = { hex("FFC4D6"), hex("BFE3FF"), hex("C8F2D2") }
for i, z in { -12, 0, 12 } do
	solid("EggPedestal_" .. i, -50, -46, 0, 2, z - 2, z + 2, COPING, LIME_M)
	-- egg: collidable ball (what you'd bump) under an egg-shaped shell, two darker spots
	part({ Name = "Egg", Shape = Enum.PartType.Ball, Size = v3(3.2, 3.2, 3.2), CFrame = CFrame.new(-48, 3.7, z), Color = EGGS[i], Transparency = 1 }, geo)
	blob("EggShell", v3(-48, 4.2, z), v3(3.4, 4.4, 3.4), EGGS[i])
	do
		local a = i * 2.2
		blob("EggSpot", v3(-48 + math.cos(a) * 1.62, 4.4, z + math.sin(a) * 1.62), v3(1.2, 1.2, 1.2), EGGS[i]:Lerp(hex("FFFFFF"), 0.55))
	end
end
b(-48, 6.5, 0) -- over the middle egg (mantle the pedestal)
solid("ShopCounter", -57.5, -54.5, 0, 3.5, -5, 5, TIMBER, PLANKS)
box("CounterTop", -57.5, -54.5, 3.5, 3.7, -5, 5, 0.15, COPING, SAND_M)
Kit.hangingLantern(v3(-48, 16, -6), deco)
Kit.fungi(v3(-40.5, 0, -18), deco, "A") -- shade under the eaves (hero frame)
planter(-55, 18.1, -25, 4)
planter(-55, 18.1, 25, 4) -- west (outer) parapet: the east edge and SE corner are landings (fountain pop, SW gap)
planter(-55, 18.1, 0, 4)
task.wait()

-- ── Clock House (E, L1 18) + Clocktower (deck 36, belfry 36…50, roof slab 50…52, cone + sun weathervane) ──
solid("ClockHouse", 38, 58, 0, 18, -28, 28, STUCCO, PLASTER)
terrace(38, 58, -28, 28, 18)
box("BaseCourse", 38, 58, 0, 3, -28, 28, 0.15, BASE, SAND_M)
box("TimberBeam", 38, 58, 11, 12, -28, 28, 0.15, TIMBER, WOOD)
for _, z in { -16, 16 } do
	window(38, 7, z, -1, 0)
end
for _, z in { -16, 0, 16 } do -- east (outer) face
	window(58, 7, z, 1, 0)
end
window(48, 7, 28, 0, 1)
window(48, 7, -28, 0, -1)
-- Courtyard face: timber plank door in a stone surround (flush, in front of the base course) + two bracket lanterns.
prop({ Name = "DoorSurround", Size = v3(0.12, 8.3, 6.6), CFrame = CFrame.new(37.79, 4.15, 0), Color = COPING, Material = SAND_M }, deco)
prop({ Name = "Door", Size = v3(0.1, 7.5, 5), CFrame = CFrame.new(37.7, 3.75, 0), Color = TIMBER, Material = PLANKS }, deco)
for _, z in { -8, 8 } do
	Kit.hangingLantern(v3(35.4, 9.5, z), deco, WEST)
end
-- Parapet planters: the roof's free corners are all landings (NE gap, toadstool chain, tower trampoline) or beside the chute, so the
-- three troughs hang on the outer east face under the coping, off every walkable surface.
for _, z in { -16, 0, 16 } do
	box("Planter", 58, 59.2, 15.2, 16.6, z - 3, z + 3, 0, BASE, SAND_M)
	blob("Flowers", v3(58.6, 16.8, z), v3(1.3, 1.2, 5.6), GREEN)
end
solid("Clocktower", 44, 56, 18, 36, -12, 0, STUCCO, PLASTER)
box("TowerBase", 44, 56, 18, 20.5, -12, 0, 0.15, BASE, SAND_M)
terrace(44, 56, -12, 0, 36)
for _, q in { { 45, -11 }, { 55, -11 }, { 45, -1 }, { 55, -1 } } do
	solid("BelfryColumn", q[1] - 1, q[1] + 1, 36, 50, q[2] - 1, q[2] + 1, COPING, LIME_M)
end
solid("BelfryRoof", 42, 58, 50, 52, -14, 2, STUCCO, PLASTER)
box("BelfryCornice", 42, 58, 50, 50.6, -14, 2, 0.15, TIMBER, WOOD)
for _, o in { EAST, WEST, NORTH, SOUTH } do -- small terracotta cone cap (nobody walks here)
	local c = v3(50, 55, -6) + o * 3
	prop({ Class = "WedgePart", Name = "TowerCap", Size = v3(12, 6, 6), CFrame = CFrame.lookAt(c, c + o), Color = TERRA, Material = CLAY_M }, deco)
end
-- Golden sun weathervane (Spin about Y): mast, sun disc, 8 rays, arrow. 7 parts.
local vane = Instance.new("Model")
vane.Name = "Weathervane"
column("VaneMast", v3(50, 57.5, -6), 5, 0.35, C.iron, METAL, vane)
prop({ Name = "Sun", Shape = Enum.PartType.Cylinder, Size = v3(0.3, 2.4, 2.4), CFrame = CFrame.new(50, 63, -6), Color = GOLD, Material = METAL }, vane)
for k = 0, 3 do
	prop({ Name = "SunRay", Size = v3(0.2, 3.8, 0.35), CFrame = CFrame.new(50, 63, -6) * CFrame.Angles(k * math.pi / 4, 0, 0), Color = GOLD, Material = METAL }, vane)
end
prop({ Name = "Arrow", Size = v3(0.2, 0.25, 4.6), CFrame = CFrame.new(50, 61, -6), Color = C.iron, Material = METAL }, vane)
vane.WorldPivot = CFrame.new(50, 60, -6)
vane:SetAttribute("Axis", "Y")
vane:SetAttribute("SpeedDeg", 10)
vane.Parent = deco
CollectionService:AddTag(vane, "Spin")
-- Bell: collidable bronze ball r 2.5 at Y 46 — jump from the deck (feet apex 44.6) and bonk it. Yoke to the roof slab.
part({ Name = "Bell", Shape = Enum.PartType.Ball, Size = v3(5, 5, 5), CFrame = CFrame.new(50, 46, -6), Color = hex("B8863B"), Material = METAL }, geo)
box("BellYoke", 47, 53, 48.4, 50, -6.4, -5.6, 0, TIMBER, WOOD)
b(50, 44, -1.5) -- beside the bell (jump in the belfry)
-- Clock on the tower's west face (seen from the courtyard).
do
	local at = v3(44, 29, -6)
	local cf = CFrame.lookAt(at, at + WEST) * CFrame.Angles(0, math.rad(90), 0)
	prop({ Name = "ClockFace", Shape = Enum.PartType.Cylinder, Size = v3(0.12, 6, 6), CFrame = cf * CFrame.new(0.06, 0, 0), Color = COPING }, deco)
	prop({ Name = "ClockHand", Size = v3(0.06, 2.4, 0.35), CFrame = cf * CFrame.new(0.14, 1, 0), Color = C.timber }, deco)
	prop({ Name = "ClockHand", Size = v3(0.06, 0.35, 1.8), CFrame = cf * CFrame.new(0.14, 0, 0.75), Color = C.timber }, deco)
end
-- Clock House roof → tower deck: P95 on the tower's north side → feet 43.6 > 36.
tramp(50, 18, -17.4, 95, 36)
b(50, 32, -17.4) -- in the tower trampoline's rising column
-- Sunrise Chute: yaw π puts the wedge's tall back at world −Z (z 0, Y 36), slope down to z 28 at the roof (Y 18). Glazed aqua tile.
local chute = part({ Class = "WedgePart", Name = "SunriseChute", Size = v3(12, 18, 28), CFrame = CFrame.new(50, 27, 14) * CFrame.Angles(0, math.pi, 0),
	Color = C.aquaTile, Material = TILE_M, Reflectance = 0.08 }, geo)
CollectionService:AddTag(chute, "IceSurface")
do -- Fable C2 S9 dressing, collision unchanged: stucco side cladding + sandstone base course, clear sheen, round aqua kerbs.
	local top, bot = v3(50, 36, 0), v3(50, 18, 28)
	local slope = CFrame.lookAt((top + bot) / 2, bot) -- −Z down the slope, +Y = slope normal
	water("ChuteSheen", slope * CFrame.new(0, 0.05, 0), v3(10.8, 0.04, (bot - top).Magnitude), nil, 3).Transparency = 0.7
	for _, s in { -1, 1 } do
		prop({ Name = "ChuteKerb", Shape = Enum.PartType.Cylinder, Size = v3((bot - top).Magnitude, 1.1, 1.1), CFrame = slope * CFrame.new(s * 5.7, 0.2, 0)
			* CFrame.Angles(0, math.rad(90), 0), Color = hex("1E9FB5"), Material = TILE_M }, deco)
		prop({ Class = "WedgePart", Name = "ChuteCladding", Size = v3(0.3, 18, 28), CFrame = CFrame.new(50 + s * 6, 27, 14) * CFrame.Angles(0, math.pi, 0),
			Color = STUCCO, Material = PLASTER }, deco)
		box("ChuteBase", 50 + s * 6 - 0.25, 50 + s * 6 + 0.25, 18, 20.5, 0, 24, 0, BASE, SAND_M)
	end
end
b(50, 21, 31) -- off the chute lip
task.wait()

-- ── Gate House (S, L1 18) — HERO SLICE: Launch Gate arch (x −6…6, 12 × 11 × 20), kick wall + trampoline, sign, lantern ──
solid("GateHouseW", -28, -6, 0, 18, 38, 58, STUCCO, PLASTER)
solid("GateHouseE", 6, 28, 0, 18, 38, 58, STUCCO, PLASTER)
solid("GateLintel", -6, 6, 11, 18, 38, 58, STUCCO, PLASTER)
terrace(-28, 28, 38, 58, 18)
box("BaseCourse", -28, -6, 0, 3, 38, 58, 0.15, BASE, SAND_M)
box("BaseCourse", 6, 28, 0, 3, 38, 58, 0.15, BASE, SAND_M)
box("TimberBeam", -28, 28, 11, 12, 38, 58, 0.15, TIMBER, WOOD)
for _, fz in { 38, 58 } do
	voussoirs(0, fz, 5, 7.5, 4.6, if fz == 38 then -1 else 1, 1.2)
	Kit.hangingLantern(v3(0, 11, fz + (if fz == 38 then 0.6 else -0.6)), deco) -- swaying lantern in each mouth of the arch
end
window(18, 7, 38, 0, -1)
for _, x in { -18, 18 } do -- deck-facing south face
	window(x, 7, 58, 0, 1)
end
window(28, 7, 48, 1, 0) -- east end (the west end carries the mantle steps)
planter(-25.5, 18.1, 55.5, 4)
planter(25.5, 18.1, 55.5, 4)
planter(0, 18.1, 55.5, 4) -- over the arch's south mouth, 7.5 off the roof's run line
-- Hero kick wall (cream, timber-framed) on the north face west of the arch + backyard trampoline framed in front of it.
Kit.wjWall(CFrame.new(-18, 9, 37), v3(12, 18, 2), geo)
tramp(-18, 0, 30.4, 95, 18)
b(-18, 21, 33) -- top of the trampoline / kick-wall climb
Kit.sign("Launch Deck", 10, 0.1, 35.4, deco, NORTH, 6)
-- Banana trail: courtyard → through the arch (last one at the arch's dead centre).
b(3, 2.5, 22)
b(0, 2.5, 30)
b(0, 2.5, 48)
-- Casual way up: 4 cream mantle steps (4.5 / 9 / 13.5 / 18) stepping out from the west face. No stairs, no ladders.
for i = 1, 4 do
	local x1 = -28 - (4 - i) * 4
	solid("MantleStep" .. i, x1 - 4, x1, 0, i * 4.5, 44, 52, COPING, LIME_M)
	box("StepCap", x1 - 4, x1, i * 4.5 - 0.6, i * 4.5 + 0.06, 44, 52, 0.12, BASE, SAND_M)
end
task.wait()

-- ── Launch Deck (S lobe): 4 gates on an arc round (0, 92) r 22, each facing the deck centre; Start + hand-placed Leaderboard ──
local function gate(i: number, label: string, theta: number, style: string)
	local g = v3(22 * math.sin(theta), 0, 92 + 22 * math.cos(theta))
	local cf = CFrame.lookAt(g, v3(0, 0, 92)) -- −Z toward the deck centre, X along the rim
	local function at(x: number, y: number, z: number): CFrame
		return cf * CFrame.new(x, y, z)
	end
	-- invisible trigger over a flush round stone medallion
	part({ Name = "Portal_Course_" .. i, Size = v3(8, 8, 3), CFrame = at(0, 4, 0), Transparency = 1, CanCollide = false, CanTouch = true, CanQuery = false }, hub)
	prop({ Name = "Medallion", Shape = Enum.PartType.Cylinder, Size = v3(0.3, 7.5, 7.5), CFrame = at(0, 0.1, -1) * UP, Color = C.medallion, Material = LIME_M }, deco)
	prop({ Name = "MedallionInset", Shape = Enum.PartType.Cylinder, Size = v3(0.32, 2.8, 2.8), CFrame = at(0, 0.1, -1) * UP, Color = C.brass, Material = METAL }, deco)
	Kit.sign(label, (cf * Vector3.new(-8.5, 0, -1.5)).X, 0.1, (cf * Vector3.new(-8.5, 0, -1.5)).Z, deco, cf.LookVector, 6)
	-- Starlight ("tile") is twilight Slate stone with aqua tile as inlay only (Fable C2 S10: a solid cyan arch reads as an obby checkpoint)
	local pillar = if style == "garden" then TIMBER elseif style == "stucco" then STUCCO elseif style == "tile" then hex("8E88A8") else hex("7D8A74")
	local pmat = if style == "garden" then WOOD elseif style == "stucco" then PLASTER else Enum.Material.Slate
	for _, s in { -1, 1 } do
		part({ Name = "GatePillar", Size = v3(2, 10, 2), CFrame = at(s * 5, 5, 0), Color = pillar, Material = pmat }, geo)
		prop({ Name = "GateBase", Size = v3(2.7, 1.4, 2.7), CFrame = at(s * 5, 0.7, 0), Color = BASE, Material = SAND_M }, deco)
	end
	if style == "garden" then -- Practice Park: flowered warm-timber garden arch (round top of 7 timber blocks + flower clusters)
		for k = 0, 6 do
			local th = (k + 0.5) * math.pi / 7
			prop({ Name = "ArchTimber", Size = v3(2.6, 1.2, 1.4), CFrame = at(math.cos(th) * 5, 10 + math.sin(th) * 5, 0) * CFrame.Angles(0, 0, th - math.pi / 2),
				Color = TIMBER, Material = WOOD }, deco)
		end
		for k, f in { { -5, 10.5, hex("FF8FB8") }, { 5, 10.5, hex("FFE27A") }, { -3, 14.3, hex("FFFFFF") }, { 3, 14.3, hex("FF8FB8") }, { 0, 15.3, hex("C9A8FF") } } do
			blob("Flowers", (at(f[1], f[2], 0)).Position, v3(2.2, 1.6, 2), if k % 2 == 0 then GREEN else f[3])
		end
		return
	end
	part({ Name = "GateLintel", Size = v3(13, 2, 2.4), CFrame = at(0, 11, 0), Color = if style == "stucco" then COPING else pillar, Material = pmat }, geo)
	prop({ Name = "GateCap", Size = v3(14, 0.5, 3.2), CFrame = at(0, 12.25, 0), Color = COPING, Material = SAND_M }, deco)
	if style == "stucco" then -- Windmill Terraces: cream stucco + sandstone, mini windmill finial (sails Spin)
		column("WindmillTower", at(0, 12.5, 0).Position, 4, 2.6, STUCCO, PLASTER)
		blob("WindmillCap", at(0, 16.5, 0).Position, v3(3.2, 2.2, 3.2), TERRA) -- squashed dome, not a ribbed ball
		-- WindmillRotor mesh scaled to a 6.5-stud sail circle, else four cream sails on timber spars. Pivot sits 0.5 in front of the cap.
		local pivot = at(0, 15.1, -2.1) * CFrame.Angles(0, math.pi, 0)
		local rotor = Instance.new("Model")
		rotor.Name = "MiniRotor"
		local mesh = Kit.visual("WindmillRotor", pivot, nil, rotor)
		if mesh and mesh:IsA("Model") then
			local ext = mesh:GetExtentsSize()
			mesh:ScaleTo(mesh:GetScale() * 6.5 / math.max(ext.X, ext.Y))
		elseif mesh and mesh:IsA("BasePart") then
			mesh.Size *= 6.5 / math.max(mesh.Size.X, mesh.Size.Y)
		else
			prop({ Name = "Hub", Shape = Enum.PartType.Cylinder, Size = v3(0.6, 1, 1), CFrame = pivot * CFrame.Angles(0, math.rad(90), 0), Color = TIMBER, Material = WOOD }, rotor)
			for k = 0, 3 do
				local arm = pivot * CFrame.Angles(0, 0, k * math.pi / 2)
				if k < 2 then -- two crossing spars, 3.4 per arm
					prop({ Name = "Spar", Size = v3(0.25, 6.8, 0.2), CFrame = arm * CFrame.new(0, 0, -0.1), Color = TIMBER, Material = WOOD }, rotor)
				end
				prop({ Name = "Sail", Size = v3(0.9, 2.6, 0.12), CFrame = arm * CFrame.new(0.55, 1.95, 0), Color = COPING, Material = Enum.Material.Fabric }, rotor)
			end
		end
		rotor.WorldPivot = pivot
		rotor:SetAttribute("SpeedDeg", 60)
		rotor.Parent = deco
		CollectionService:AddTag(rotor, "Spin")
	elseif style == "tile" then -- Starlight Courtyard: aqua tile inlay on twilight stone + warm string lights in front of the cap
		for _, s in { -1, 1 } do
			prop({ Name = "TileInlay", Size = v3(1.4, 7, 0.12), CFrame = at(s * 5, 5.6, -1.02), Color = C.aquaTile, Material = TILE_M }, deco)
		end
		prop({ Name = "TileInlay", Size = v3(11, 1.2, 0.12), CFrame = at(0, 11, -1.22), Color = C.aquaTile, Material = TILE_M }, deco)
		Kit.stringLights((at(-6.2, 12.8, -1.8)).Position, (at(6.2, 12.8, -1.8)).Position, deco, 5)
	else -- Twilight Grove (coming soon): mossy stone, half-open timber shutters, a lantern, fungi at the foot; trigger still live
		for _, s in { -1, 1 } do
			blob("Moss", (at(s * 3.5, 12.6, 0)).Position, v3(4.5, 0.9, 2.6), hex("5E8F55"))
			prop({ Name = "Shutter", Size = v3(3.6, 8.6, 0.3), CFrame = at(s * 3.2, 4.4, -1.4) * CFrame.Angles(0, s * math.rad(40), 0), Color = TIMBER, Material = WOOD }, deco)
		end
		Kit.hangingLantern((at(0, 10, -1.6)).Position, deco)
		Kit.fungi((at(6.8, 0, -1.6)).Position, deco, "C")
	end
end
gate(0, "Practice Park", 0, "garden") -- on the Launch Gate arch axis
gate(1, "Windmill Terraces", math.rad(-45), "stucco")
gate(3, "Starlight Courtyard", math.rad(45), "tile")
gate(2, "Twilight Grove", math.rad(90), "moss")
-- Hunt Start on the deck apron, facing north into the village (Facing 0 = −Z).
local start = Kit.start(v3(0, 0, 80), hub, NORTH) -- stone medallion + timber bunting start gate (posts x ±7.2, outside GatePath)
start:SetAttribute("Facing", 0)
-- Hand-placed hunt Leaderboard (SpeedrunService fills its Front face): west edge of the deck, angled to face (0, 71) so it reads ~20°
-- off-axis from both the arch mouth and the Start (was edge-on from the arch). Warm timber on two grounded posts, sill and tile cap.
local boardCF = CFrame.lookAt(v3(-24, 10, 80), v3(0, 10, 71))
prop({ Name = "Leaderboard", Size = v3(12, 9, 0.6), CFrame = boardCF, Color = hex("4A3525"), Material = WOOD }, hub)
prop({ Name = "LeaderboardBack", Size = v3(12.6, 9.6, 0.3), CFrame = boardCF * CFrame.new(0, 0, 0.45), Color = C.timber, Material = WOOD }, deco)
for _, s in { -1, 1 } do
	prop({ Name = "LeaderboardPost", Size = v3(1.4, 15.4, 1.4), CFrame = boardCF * CFrame.new(s * 6.7, -2.3, 0.2), Color = C.timber, Material = WOOD }, deco)
end
prop({ Name = "LeaderboardSill", Size = v3(13.4, 0.6, 1.6), CFrame = boardCF * CFrame.new(0, -4.8, 0.2), Color = C.timber, Material = WOOD }, deco)
prop({ Name = "LeaderboardCap", Size = v3(15.4, 0.8, 2.4), CFrame = boardCF * CFrame.new(0, 5.8, 0.2), Color = TERRA, Material = CLAY_M }, deco)
for _, x in { -14, 14 } do -- slim cypresses behind the Gate House roof (hero frame)
	cypress(x, 64, 26)
end
task.wait()

-- ── NW Lookout Rock (L2 36): limestone pillar at the cliff edge, 90° kick corner on its SE side (L0 → L2 in 4 kicks) ──
part({ Name = "LookoutRock", Shape = Enum.PartType.Cylinder, Size = v3(76, 24, 24), CFrame = CFrame.new(-64, -2, -64) * UP, Color = ROCK, Material = LIME_M }, geo)
prop({ Name = "LookoutLawn", Shape = Enum.PartType.Cylinder, Size = v3(0.12, 23.8, 23.8), CFrame = CFrame.new(-64, 36.06, -64) * UP, Color = LAWN }, deco)
for _, y in { 12, 24 } do
	prop({ Name = "Strata", Shape = Enum.PartType.Cylinder, Size = v3(1.2, 24.3, 24.3), CFrame = CFrame.new(-64, y, -64) * UP, Color = ROCK_DK, Material = LIME_M }, deco)
end
-- Sculpted lobes break the cylinder silhouette (Fable C2 S4), void side only; tops stay under 35.5 (the landing is 36).
for _, l in { { -75, 10, -60, 13, 34, 12 }, { -70, 6, -75, 15, 28, 13 }, { -58, 12, -75, 12, 30, 11 }, { -76, 20, -68, 10, 30, 10 } } do
	blob("RockLobe", v3(l[1], l[2], l[3]), v3(l[4], l[5], l[6]), if l[2] > 15 then ROCK else ROCK_DK, LIME_M)
end
blob("RockKeel", v3(-64, -42, -64), v3(22, 24, 22), KEEL, LIME_M)
blob("RockRoot", v3(-62, -30, -58), v3(22, 30, 20), ROCK_DK, LIME_M) -- Fable P4: inward root, the column grows out of the keel
solid("KickCorner", -56, -52, 0, 36, -56, -52, ROCK, LIME_M)
Kit.wjWall(CFrame.new(-46, 18, -54), v3(12, 36, 4), geo) -- face south (z −52)
Kit.wjWall(CFrame.new(-54, 18, -46), v3(4, 36, 12), geo) -- face east (x −52)
b(-47, 22, -47) -- mid-climb in the kick corner
b(-64, 39, -64) -- Lookout Rock top
do -- pulsing crystal cluster + shaded fungi at the rock's foot
	local cr = Kit.visual("CrystalCluster", CFrame.new(-48, 0, -64), nil, deco)
	if not cr then
		local m = Instance.new("Model")
		m.Name = "CrystalCluster"
		for k, c in { { 0, 0, 4.5, 0.2 }, { 1.4, 0.8, 3, -0.35 }, { -1.2, 0.6, 2.4, 0.45 } } do
			prop({ Name = "Crystal", Size = v3(1.3, c[3], 1.3), CFrame = CFrame.new(-48 + c[1], c[3] / 2 - 0.3, -64 + c[2]) * CFrame.Angles(c[4], k, c[4] * 0.6),
				Color = hex("DCEBFF"), Material = GLASS, Transparency = 0.15 }, m)
		end
		prop({ Name = "CrystalCore", Size = v3(0.6, 2.6, 0.6), CFrame = CFrame.new(-48, 1.2, -64) * CFrame.Angles(0.2, 0, 0), Color = hex("BFE0FF"), Material = NEON }, m)
		m.Parent = deco
		cr = m
	end
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Shadows = hex("BFE0FF"), 1, 12, false
	light.Parent = (cr :: Instance):FindFirstChildWhichIsA("BasePart", true) or cr
	CollectionService:AddTag(cr :: Instance, "GlowBreathe")
	Kit.fungi(v3(-43, 0, -59.5), deco, "A")
end

-- ── NE Sunflower Rim: P105 / P95 / P95 toadstool chain, Market roof → (over the rim) → Clock House roof; rock pedestals under each ──
for i, t in { { 42, -66, 105 }, { 64, -56, 95 }, { 66, -36, 95 } } do
	local bottom = if i == 2 then -10 else 0 -- the middle one grows from a rock spur jutting out of the cliff
	part({ Name = "ToadstoolRock", Shape = Enum.PartType.Cylinder, Size = v3(4 - bottom, 6, 6), CFrame = CFrame.new(t[1], (bottom + 4) / 2, t[2]) * UP, Color = ROCK,
		Material = LIME_M }, geo)
	if i == 2 then
		blob("SpurUnder", v3(t[1], -12, t[2]), v3(9, 12, 9), ROCK_DK, LIME_M)
	end
	mush(t[1], 10.5, t[2], t[3])
end
b(53, 30, -61) -- apex of the first hop
b(33, 21, -33) -- over the 14-wide NE corner gap (Market roof ↔ Clock House roof)
b(-33, 21, 33) -- over the SW corner gap (Gate House roof ↔ Pavilion roof)

-- ── SE Waterfall Pool (Y −6): crescent outside the r 84 rim, stone rim blocks, lily toadstool, kickable Waterfall Cliff ──
part({ Name = "PoolFloor", Shape = Enum.PartType.Cylinder, Size = v3(6, 28, 28), CFrame = CFrame.new(50, -9, 70) * UP, Color = BASE, Material = SAND_M }, geo)
water("PoolWater", CFrame.new(50, -5, 70) * UP, v3(0.3, 28, 28), Enum.PartType.Cylinder, 1)
-- Fable C2 S4: two tapering rock lobes under the pool (was one tan ball), warm stone rim + a few boulders on the outer rim line.
blob("PoolUnder", v3(53, -19, 74), v3(32, 28, 30), ROCK, LIME_M)
blob("PoolUnder", v3(56, -36, 77), v3(18, 30, 17), ROCK_DK, LIME_M)
local OUT = math.atan(70 / 50) -- outward direction of the pool from the island centre
for _, off in { -99, -66, -33, 0, 82, 99 } do -- 33…66 is covered by the Waterfall Cliff
	local a = OUT + math.rad(off)
	local weir = off == -66
	local top = if weir then -4.9 else 0
	part({ Name = if weir then "PoolWeir" else "PoolRim", Size = v3(9.5, top + 12, 2.5), CFrame = CFrame.new(50 + math.cos(a) * 15.25, (top - 12) / 2, 70 + math.sin(a) * 15.25)
		* CFrame.Angles(0, -a + math.pi / 2, 0), Color = BASE, Material = SAND_M }, geo)
	if weir then -- water line part 3: the pool spills over the weir and off the cliff into the clouds (8 wide + a white foam streak)
		local out = v3(math.cos(a), 0, math.sin(a))
		local lip = v3(50, -4.9, 70) + out * 16.6
		local fallCF = CFrame.lookAt(lip - v3(0, 35, 0), lip - v3(0, 35, 0) + out)
		water("Waterfall", fallCF, v3(8, 70, 0.3), nil, 4)
		local foam = water("WaterfallFoam", fallCF * CFrame.new(0.8, 0, -0.2), v3(3, 70, 0.1), nil, 5)
		foam.Color, foam.Transparency = hex("F2FCFF"), 0.25
		water("WeirSpill", CFrame.lookAt(v3(50, -4.85, 70) + out * 15.25, v3(50, -4.85, 70) + out * 16.25), v3(8, 0.05, 2.6), nil, 4)
	end
end
for i, off in { -108, -84, -42, -12 } do -- boulders hang past the rim's outer face (r 16.5): never on the rim top
	local a = OUT + math.rad(off)
	local s = 3 + (i % 3)
	blob("PoolBoulder", v3(50 + math.cos(a) * (16.5 + s / 2), -1, 70 + math.sin(a) * (16.5 + s / 2)), v3(s, s * 0.8, s), ROCK, LIME_M)
end
-- Water line part 2: the rill pours over the main rim into the pool (cascade + mist at its foot).
water("Cascade", CFrame.lookAt(v3(48.95, -2.4, 68.6), v3(48.95, -2.4, 68.6) + v3(0.581, 0, 0.814)), v3(2.4, 4.8, 0.2), nil, 4)
Kit.waterfallMist(v3(49.8, -5, 70), deco)
Kit.wjWall(CFrame.new(50, 4, 83), v3(16, 32, 2), geo, { base = BASE, cap = TERRA }) -- Waterfall Cliff: pool floor −6 … 20, kick back into the ring
-- …set in a rock outcrop on the void side (Fable C2 S4: no bare cream billboard back). Crown stops at the wall top (20).
blob("CliffBack", v3(50, 0, 88.5), v3(24, 40, 10), ROCK, LIME_M)
blob("CliffBack", v3(40.5, -3, 85.5), v3(9, 30, 8), ROCK_DK, LIME_M)
blob("CliffBack", v3(59.5, -1, 85.5), v3(9, 34, 8), ROCK_DK, LIME_M)
b(50, 10, 80.5) -- high on the Waterfall Cliff (needs the kick)
mush(56, -3, 74, 105) -- lily toadstool: top −3 → apex 25.1
b(56, 24, 74) -- lily apex

-- ── SW Orchard: 3 mantle-able log hops (4.5) ──
for i, l in { { -58, 40, 0.4 }, { -68, 48, -0.3 }, { -57, 52, 1.2 } } do
	part({ Name = "LogHop", Shape = Enum.PartType.Cylinder, Size = v3(7, 4.5, 4.5), CFrame = CFrame.new(l[1], 2.25, l[2]) * CFrame.Angles(0, l[3], 0), Color = TRUNK,
		Material = WOOD }, geo)
	if i == 2 then
		b(l[1], 7, l[2]) -- hop the middle log
	end
end
task.wait()

-- ── Life: trees in clusters, cypresses, bunting, butterflies (FireflyZone → pastel butterflies on SKY) ──
for _, t in { { -40, -72, 1 }, { -30, -77, 0.8 }, { 22, -74, 1.1 }, { 74, 4, 1, "BananaPalm" }, { -66, 64, 1.1 }, { -76, 34, 0.9, "BananaPalm" },
	{ -40, 70, 0.9 }, { 30, 70, 1, "BananaPalm" } } do
	Kit.tree(v3(t[1], 0, t[2]), deco, t[3], t[4])
end
-- Meadow patches (Fable C2 S7): flush darker grass + 3 flower dots, all ≤ 0.5 tall, kept inside r 80, off the rill, pool and paving.
for _, m in { { 34, 48, 10 }, { 62, 40, 12 }, { 68, 20, 12 }, { 50, 40, 8 }, { -20, -70, 14 }, { 8, -72, 12 }, { -70, 20, 14 }, { -42, 60, 12 } } do
	local x, z, w = m[1], m[2], m[3]
	blob("Meadow", v3(x, 0.02, z), v3(w, 0.3, w * 0.7), GREEN)
	for k = 1, 3 do
		blob("Flower", v3(x + math.cos(k * 2.1) * w * 0.3, 0.25, z + math.sin(k * 2.1) * w * 0.25), v3(0.9, 0.5, 0.9), FLAG_COLORS[k + 2])
	end
end
for _, c in { { -32, -64, 22 }, { 34, -62, 20 }, { 64, -8, 24 }, { -78, -4, 22 } } do
	cypress(c[1], c[2], c[3])
end
bunting(v3(-37.8, 17, 22), v3(-8, 17, 37.8), 10) -- hero frame: Pavilion → Gate House
bunting(v3(8, 17, 37.8), v3(37.8, 17, 22), 10) -- Gate House → Clock House
bunting(v3(28.2, 16.5, -42), v3(42, 16.5, -28.2), 4) -- NE lane
bunting(v3(-42, 16.5, 28.2), v3(-28.2, 16.5, 42), 4) -- SW lane
for _, f in { { -12, 5, 30 }, { 12, 5, 30 }, { -66, 6, 60 }, { 74, 6, 10 }, { -36, 6, -72 } } do
	Kit.fireflies(v3(f[1], f[2], f[3]), 10, deco)
end
-- Cloud sea (locked.md §3.7): flat-bottomed CloudBank meshes on three rings, bank i of n at 2πi/n, cycling whichever variants are
-- imported. Fallback (none imported): today's clusters of overlapping flattened puffs far below (never one ellipsoid).
local ASSETS = game:GetService("ReplicatedStorage"):FindFirstChild("Assets")
local banks = {}
for _, v in VARIANTS do
	if ASSETS and ASSETS:FindFirstChild("CloudBank_" .. v) then
		table.insert(banks, "CloudBank_" .. v)
	end
end
if #banks > 0 then
	local sea = Instance.new("Folder")
	sea.Name = "CloudSea"
	sea.Parent = hub
	for k, ring in { { 6, 150, -60, 1 }, { 8, 290, -120, 1.5 }, { 8, 340, -20, 1.7 } } do -- n, r, Y, scale; ring 3 pulled in from 700 (didn't render)
		for i = 0, ring[1] - 1 do
			local a = 2 * math.pi * i / ring[1] + (if k == 3 then math.pi / 8 else 0) -- offset so ring 3 doesn't stack on ring 2
			Kit.visual(banks[i % #banks + 1], CFrame.new(math.cos(a) * ring[2], ring[3], math.sin(a) * ring[2]) * CFrame.Angles(0, -a, 0), ring[4], sea)
		end
	end
else
	local sea = Instance.new("Folder")
	sea.Name = "CloudSea"
	sea.Parent = hub
	local rng = Random.new(7)
	for k = 0, 2 do
		local a = k * math.pi * 2 / 3 + 0.6
		local c = v3(math.cos(a) * 260, -190, math.sin(a) * 260)
		for _ = 1, 4 do
			local s = rng:NextNumber(24, 60)
			blob("Cloud", c + v3(rng:NextNumber(-40, 40), rng:NextNumber(-6, 6), rng:NextNumber(-40, 40)), v3(s, s * 0.45, s * 0.85), hex("FEF2EC"), SMOOTH, sea)
		end
	end
	for k = 0, 2 do -- Fable C2 S13: a nearer cloud floor the island sinks into (r 120…160, Y −50…−70), 4-puff clusters
		local a, r = k * math.pi * 2 / 3 + 1.6, 120 + k * 20
		local c = v3(math.cos(a) * r, -60, math.sin(a) * r)
		for _ = 1, 4 do
			local s = rng:NextNumber(26, 52)
			blob("Cloud", c + v3(rng:NextNumber(-26, 26), rng:NextNumber(-10, 10), rng:NextNumber(-26, 26)), v3(s, s * 0.45, s * 0.85), hex("FEF2EC"), SMOOTH, sea)
		end
	end
	for _, d in sea:GetChildren() do
		(d :: BasePart).CastShadow = false
	end
end
-- Skyline (Fable C2 S13, §2.2 rule 6): three tiny distant floating rocklets on the diagonals, clear of every map axis. Silhouette
-- scenery only (props, 220…340 out).
-- Art revamp: SkylineIsle mesh at each entry (+2 more, locked.md §3.8), these two blobs as fallback.
for _, r in { { 4.95, 220, 40 }, { 5.45, 220, 90 }, { 5.95, 220, 20 }, { 1.15, 330, 70 }, { 2.5, 340, 60 } } do -- phase1-gate fix 2; first three at r 220 (at 300+ they hazed out in S1)
	local c = v3(math.cos(r[1]) * r[2], r[3], math.sin(r[1]) * r[2])
	local isle = Kit.visual("SkylineIsle", CFrame.new(c) * CFrame.Angles(0, r[1], 0), 0.4, deco)
	if isle then
		for _, d in { isle, table.unpack(isle:GetDescendants()) } do
			if d:IsA("BasePart") then
				d.Color = d.Color:Lerp(hex("B8D0FD"), 0.5) -- pale-blue silhouette
			end
		end
		continue
	end
	for _, l in { { 0, 0, 80, 46, 66, ROCK }, { 0, 20, 74, 12, 60, LAWN } } do
		blob("SkylineRock", c + v3(l[1], l[2], 0), v3(l[3], l[4], l[5]), l[6], if l[6] == LAWN then SMOOTH else LIME_M).CastShadow = false
	end
end

-- ── Contracts: 14 spawns (4 courtyard SpawnLocations facing the Launch Gate + 10 plain parts), 8 power-up spots ──
local GATE_MOUTH = v3(0, 0.2, 48)
for i, s in { { -14, -22 }, { 26, -14 }, { -26, 18 }, { 24, 20 } } do -- Spawn_1 = hero spawn (Fable C2 S8)
	local at = v3(s[1], 0.2, s[2])
	local sp = part({ Class = "SpawnLocation", Name = "Spawn_" .. i, Size = v3(6, 0.4, 6), CFrame = CFrame.lookAt(at, GATE_MOUTH), Transparency = 1,
		CanCollide = false, CanTouch = false, CanQuery = false }, M.Spawns) :: SpawnLocation
	sp.Neutral, sp.Enabled, sp.Duration = true, true, 0
	local dec = sp:FindFirstChildOfClass("Decal")
	if dec then
		dec:Destroy()
	end
end
for i, s in { { -18, 18, -48 }, { 18, 18, -48 }, { 41, 18, -22 }, { -18, 18, 48 }, { 18, 18, 48 }, { -48, 18, 0 }, { -72, 0, 10 }, { 0, 0, -72 },
	{ 76, 0, -24 }, { -50, 0, 60 } } do
	prop({ Name = "Spawn_" .. (i + 4), Size = v3(4, 0.4, 4), CFrame = CFrame.new(s[1], s[2] + 0.2, s[3]), Transparency = 1 }, M.Spawns)
end
for i, s in { { -22, 3, -2 }, { -6, 21, -46 }, { 41, 21, 6 }, { -48, 21, 12 }, { 0, 21, 48 }, { -66, 39, -68 }, { 46, -3, 76 }, { -74, 3, -16 } } do
	prop({ Name = "PowerupSpawn_" .. i, Size = v3(2, 2, 2), CFrame = CFrame.new(s[1], s[2], s[3]), Transparency = 1 }, M.PowerupSpawns)
end

-- ── Builder asserts ──
local spawns, locs = M.Spawns:GetChildren(), 0
for i, s in spawns do
	if s:IsA("SpawnLocation") then
		locs += 1
	end
	local p = (s :: BasePart).CFrame.Position
	assert((p - start.CFrame.Position).Magnitude > 30, s.Name .. " is within 30 of the hunt Start")
	for j = i + 1, #spawns do
		assert((p - (spawns[j] :: BasePart).CFrame.Position).Magnitude >= 24, s.Name .. " and " .. spawns[j].Name .. " are under 24 apart")
	end
end
assert(#spawns == 14 and locs == 4, "Suncrest wants 14 Spawns (4 SpawnLocations + 10 plain Parts)")
assert(#M.PowerupSpawns:GetChildren() == 8, "Suncrest wants 8 PowerupSpawns")
assert(nB == 20 and #M.Bananas:GetChildren() == 20, "Suncrest wants 20 bananas B1..B20")
for i = 1, 20 do
	assert(M.Bananas:FindFirstChild("B" .. i), "missing banana B" .. i)
end
for i = 0, 3 do
	assert(hub:FindFirstChild("Portal_Course_" .. i), "missing Portal_Course_" .. i)
end
assert(start:GetAttribute("Facing") == 0 and start.CFrame.Position.Magnitude > 70, "Start needs Facing and must sit > 70 from the courtyard centre")
assert(hub:FindFirstChild("Leaderboard") and hub:FindFirstChild("Podium") and hub:FindFirstChild("ServerLeaderboardWall"), "Leaderboard / Podium / wall missing")
for _, d in hub:GetDescendants() do
	assert(not d:IsA("TrussPart"), "no TrussPart in Suncrest Plaza")
	assert(d.Name ~= "PuffyCloudTree", "no PuffyCloudTree in Suncrest Plaza (Fable C1 B2 / C2 S6)")
end
assert(Kit.count <= 1100, ("Suncrest Plaza is over the 1100-part fallback budget (%d)"):format(Kit.count))
-- Collision lock (ported from FlowLab): rows = every colliding BasePart + every gameplay part, "kind|x|y|z|sx|sy|sz" in 0.01 studs,
-- checksum = Σ row hashes mod 1e9+7 (order-free). Art passes are visual only, so the skeleton must hash to the pre-revamp value.
local EXPECTED_CHECKSUM, EXPECTED_COLLIDERS = 57530987, 121 -- recorded from the pre-revamp builder (2026-12-10)
local LOCK_TAGS = { "BouncePad", "MonkeyBar", "GrapplePoint", "IceSurface", "StickyWall", "BananaSpin" }
local function collisionChecksum(model: Instance): (number, number)
	local h, n = 0, 0
	local function r(v: number): number
		return math.floor(v * 100 + 0.5)
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local kind = if d.Name == "Start" then "Start" else nil
			for _, t in LOCK_TAGS do
				if CollectionService:HasTag(d, t) then
					kind = t
				end
			end
			if kind or d.CanCollide then
				local p, s = d.CFrame.Position, d.Size
				local row = string.format("%s|%d|%d|%d|%d|%d|%d", kind or d.ClassName, r(p.X), r(p.Y), r(p.Z), r(s.X), r(s.Y), r(s.Z))
				local rh = 0
				for i = 1, #row do
					rh = (rh * 131 + string.byte(row, i)) % 1000000007
				end
				h = (h + rh) % 1000000007
				n += 1
			end
		end
	end
	return h, n
end
local sum, colliders = collisionChecksum(hub)
print(("Suncrest Plaza collision checksum %d over %d parts (expected %s over %s)"):format(sum, colliders, tostring(EXPECTED_CHECKSUM), tostring(EXPECTED_COLLIDERS)))
assert(EXPECTED_CHECKSUM == nil or (sum == EXPECTED_CHECKSUM and colliders == EXPECTED_COLLIDERS), "Suncrest Plaza changed the collision skeleton (re-skin only!)")

hub.Parent = maps
for _, n in { "Baseplate", "SpawnLocation" } do
	local x = workspace:FindFirstChild(n)
	if x then
		x:Destroy()
	end
end
game:GetService("ChangeHistoryService"):SetWaypoint("Build Suncrest Plaza (Hub)")
return ("Hub (Suncrest Plaza) built: %d parts, %d bananas, %d spawns, %d power-up spots, checksum %d over %d"):format(Kit.count, nB, #spawns,
	#M.PowerupSpawns:GetChildren(), sum, colliders)
