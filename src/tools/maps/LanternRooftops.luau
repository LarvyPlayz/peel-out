-- Builds Workspace.Maps.LanternRooftops ("Lantern Rooftops"): the second full PEEL OUT course, Peelhaven's upper town at lantern
-- hour (Gameplay Producer run 2026-12-11; decisions.md "Lantern Rooftops"). Design + numbers: docs/lantern/rooftops-layout.md.
-- Run in Studio Edit mode (execute_luau), re-runnable:
--   return loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/tools/maps/LanternRooftops.luau?t=" .. os.clock()))()
-- Origin R = (6000, 200, 5860) = Lobby2's O + 140 north; every coordinate below is LOCAL through L() (x east, z south, so the
-- course lies at z < 0). Box: z <= -5 (Lobby2 ends at O-local z -109 = R-local z +31), and inside the LANTERN zone
-- x^2 + y^2 + (z - 140)^2 <= 410^2 (WorldFX applies LANTERN within 420 of O), y >= -20.
-- Course contract (D41 / decisions.md ruling): `Start` disc, `Bananas` (ALL required: a run finishes when every one is
-- collected; main line only, last one inside the finish), `Checkpoints.CP1..n`, `Finish` trigger, empty `Link` folder.
-- Skill rewards are NOT in `Bananas`: they go in `GoldenBananas` (tag "GoldenBanana", saved per player by GoldenService).
-- Falling below Start.Y - 70 resets the run (HUD), so a street-level catch floor + recovery pads sit under the whole course.
-- shortcut: the ride constructors below are a verbatim copy of KiteRun.luau's (Fable's file, not to be edited during its run);
-- move both onto one shared RideKit module after launch.
local Http = game:GetService("HttpService")
local Kit = loadstring(Http:GetAsync("http://127.0.0.1:34873/tools/maps/Kit.luau?t=" .. os.clock()))()
local CollectionService = game:GetService("CollectionService")
local Config = require(game:GetService("ReplicatedStorage").Shared.Config:Clone())
local RZ, RP = Config.Rides.Zip, Config.Rides.Pole
local part, prop = Kit.part, Kit.prop
local hex = Color3.fromHex
local SMOOTH, WOOD = Enum.Material.SmoothPlastic, Enum.Material.Wood
local UP = CFrame.Angles(0, 0, math.rad(90)) -- cylinder axis (X) -> vertical
local HAND_UP, HAND_BACK = 0.28, 0.19 -- KiteRun.luau's measured hang-pose hand offset (same riders, same grips)

-- Kite Run's greybox tones (style.md s4): same place, same hand. Teal / coral = the part you use; gold = bananas only.
local STONE, TIMBER, BRONZE, CREAM = hex("F7E6C8"), hex("A8683F"), hex("B9803F"), hex("FFF4E0")
local STONE_MID, SKYWATER, ROCK = hex("E3C9A2"), hex("7FF0E0"), hex("D2A27E")
local TEAL, CORAL = hex("2FB8A6"), hex("F2785C")
local ROOF, STUCCO = hex("C98B7A"), hex("F3D2C1") -- rooftop tiles (muted terracotta) and pink stucco walls

local K = Vector3.new(6000, 200, 5860)
local function L(x: number, y: number, z: number): Vector3
	return K + Vector3.new(x, y, z)
end

local map, maps, M = Kit.newMap("LanternRooftops")
map:SetAttribute("DisplayName", "Lantern Rooftops")
map:SetAttribute("LightingPreset", "LANTERN")
local Link = Instance.new("Folder")
Link.Name = "Link"
Link.Parent = map
local Golden = Instance.new("Folder")
Golden.Name = "GoldenBananas"
Golden.Parent = map
local geo, deco = M.Geometry, M.Decor

---------------------------------------------------------------- ride constructors (shared by bench + course)

-- rod between two points (cylinder along X), visual only
local function rod(name: string, a: Vector3, b: Vector3, d: number, color: Color3, parent: Instance, mat: Enum.Material?): BasePart
	return prop({ Name = name, Shape = Enum.PartType.Cylinder, Size = Vector3.new((b - a).Magnitude, d, d),
		CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0), Color = color, Material = mat or SMOOTH }, parent)
end

local function attach(p: BasePart, name: string, world: Vector3)
	local a = Instance.new("Attachment")
	a.Name = name
	a.Parent = p
	a.WorldPosition = world
end

-- Kite Line: rope from mast top `a` (higher) to end stop `b`. Tagged rope part (no collide / query), P1 = a, P2 = b.
-- Trolley (separate Model, moved by Rides.client): wheel block on the rope + hanger + teal T-handle across the line in the
-- hands (HAND_UP above the hang point). The trolley only translates along the line (no pitch): a dressed model keeps flat yaw.
-- Mast and end-stop posts stand on the given floor heights (collidable timber, placed behind / beyond the rope ends).
local function zipLine(name: string, a: Vector3, b: Vector3, mastFloorY: number?, stopFloorY: number?, parent: Instance): BasePart
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	local rope = rod("ZipLine", a, b, 0.7, CREAM, m, Enum.Material.Fabric) -- 0.7 cream: reads against the pink sky from S
	CollectionService:AddTag(rope, "ZipLine")
	attach(rope, "P1", a)
	attach(rope, "P2", b)
	local dir = Vector3.new(b.X - a.X, 0, b.Z - a.Z).Unit
	local tr = Instance.new("Model")
	tr.Name = "Trolley"
	local hang = a - Vector3.new(0, RZ.HangDrop, 0)
	prop({ Name = "Wheels", Size = Vector3.new(1.4, 1.2, 2.2), CFrame = CFrame.lookAt(a, a + dir) * CFrame.new(0, 0.1, 0), Color = TIMBER,
		Material = WOOD }, tr)
	local grip = hang + Vector3.new(0, HAND_UP, 0) - dir * HAND_BACK
	-- yoke: a single centre hanger ran through the rider's head (and the first-person camera); side arms clear both
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local top = Vector3.new(grip.X, a.Y - 0.8, grip.Z)
	rod("Hanger", a, top, 0.25, BRONZE, tr, Enum.Material.Metal)
	rod("YokeBar", top - side * 1.75, top + side * 1.75, 0.25, BRONZE, tr, Enum.Material.Metal)
	for _, s in { -1, 1 } do
		rod("YokeArm", top + side * (s * 1.75), grip + side * (s * 1.75), 0.25, BRONZE, tr, Enum.Material.Metal)
	end
	prop({ Name = "Handle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3.75, 0.45, 0.45), CFrame = CFrame.lookAt(grip, grip + dir), -- axis across the line
		Color = TEAL }, tr)
	tr.WorldPivot = CFrame.new(a)
	tr.Parent = rope
	-- mast and end stop are goal-post frames straddling the line (posts 3.5 to each side, crossbar above the rope), so the rider
	-- passes between them (a post on the line stopped the body dead on the bench). Props: the Kite Line 2 bounce crosses its mast plane.
	local function frame(at: Vector3, floorY: number, pname: string)
		for _, s in { -1, 1 } do
			local q = at + side * (s * 3.5)
			prop({ Name = pname, Size = Vector3.new(1.4, at.Y + 2 - floorY, 1.4), CFrame = CFrame.new(q.X, (at.Y + 2 + floorY) / 2, q.Z),
				Color = TIMBER, Material = WOOD }, m)
		end
		prop({ Name = pname .. "Bar", Size = Vector3.new(8.4, 1, 1.4), CFrame = CFrame.lookAt(at + Vector3.new(0, 1.5, 0), at + Vector3.new(0, 1.5, 0) + dir),
			Color = TIMBER, Material = WOOD }, m)
	end
	if mastFloorY then
		frame(a - dir * 1.5, mastFloorY, "ZipMast")
	end
	if stopFloorY then
		frame(b + dir * 1.5, stopFloorY, "ZipStop")
		prop({ Name = "ZipStopPad", Size = Vector3.new(2.2, 2.2, 1), CFrame = CFrame.lookAt(b + dir * 0.6, b + dir * 2), Color = CORAL }, m)
	end
	return rope
end

-- Peel Rail along the top line `pts` (feet ride on it). Bar segments (tagged first segment carries P1..Pn) with a teal cap stripe,
-- posts every ~12 studs down to `postFloorY` (props: the ride holds you; nothing to snag).
local function grindRail(name: string, pts: { Vector3 }, postFloorY: number?, parent: Instance): BasePart
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	local tagged: BasePart? = nil
	for i = 2, #pts do
		local a, b = pts[i - 1] - Vector3.new(0, 0.35, 0), pts[i] - Vector3.new(0, 0.35, 0)
		local bar = rod("RailBar", a, b, 0.7, TIMBER, m, WOOD)
		rod("RailCap", a + Vector3.new(0, 0.2, 0), b + Vector3.new(0, 0.2, 0), 0.4, TEAL, m)
		if not tagged then
			tagged = bar
		end
	end
	local t = tagged :: BasePart
	CollectionService:AddTag(t, "GrindRail")
	for i, p in pts do
		attach(t, "P" .. i, p)
	end
	if postFloorY then
		for i = 2, #pts do
			local a, b = pts[i - 1], pts[i]
			local n = math.max(1, math.floor((b - a).Magnitude / 12))
			for k = (if i == 2 then 0 else 1), n do
				local p = a:Lerp(b, k / n)
				prop({ Name = "RailPost", Size = Vector3.new(0.8, p.Y - 0.7 - postFloorY, 0.8), CFrame = CFrame.new(p.X, (p.Y - 0.7 + postFloorY) / 2, p.Z),
					Color = TIMBER, Material = WOOD }, m)
			end
		end
	end
	return t
end

-- Ribbon Post: timber post at (x, floorY, z) up to ringY + 3; tagged post = axis. Arm (separate Model, pivot on the axis): bronze
-- swivel beam out to Radius at RestAngle, a short bar at the tip, two ribbons down to a teal ring in the hands (root hangs
-- ringY - HangDrop, hands HAND_UP above it). RingY / the catch circle are unchanged: only the visual ring hangs lower.
-- The rider faces the travel line (Rides.client steers the yaw, Stage 2a), so the hands spread across it, radially: the hoop's
-- plane is the radial plane (arm + up) and the ribbons hang 1.3 to either side of the head along the arm.
local function ribbonPost(name: string, x: number, floorY: number, z: number, ringY: number, restAngle: number, parent: Instance): BasePart
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	local top = ringY + 3
	local post = part({ Name = "SwingPole", Shape = Enum.PartType.Cylinder, Size = Vector3.new(top - floorY, 1.8, 1.8),
		CFrame = CFrame.new(x, (top + floorY) / 2, z) * UP, Color = TIMBER, Material = WOOD }, m)
	CollectionService:AddTag(post, "SwingPole")
	post:SetAttribute("Radius", RP.Radius)
	post:SetAttribute("RingY", ringY)
	post:SetAttribute("RestAngle", restAngle)
	prop({ Name = "Finial", Shape = Enum.PartType.Ball, Size = Vector3.new(2.4, 2.4, 2.4), CFrame = CFrame.new(x, top + 0.6, z), Color = CORAL }, m)
	local arm = Instance.new("Model")
	arm.Name = "Arm"
	local pivot = Vector3.new(x, ringY + 2, z)
	local out = Vector3.new(math.cos(restAngle), 0, math.sin(restAngle))
	local tip = pivot + out * RP.Radius
	prop({ Name = "Swivel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 2.4, 2.4), CFrame = CFrame.new(pivot) * UP, Color = BRONZE,
		Material = Enum.Material.Metal }, arm)
	rod("ArmBeam", pivot, tip, 0.5, BRONZE, arm, Enum.Material.Metal)
	local ring = Vector3.new(tip.X, ringY - RP.HangDrop + HAND_UP, tip.Z)
	rod("RibbonBar", tip - out * 1.3, tip + out * 1.3, 0.25, BRONZE, arm, Enum.Material.Metal)
	for _, s in { -1, 1 } do
		rod("Ribbon", tip + out * (s * 1.3), ring + out * (s * 1.3), 0.2, CORAL, arm, Enum.Material.Fabric)
	end
	-- open hoop (8 segments, r 1.3): a solid disk at hand height hid the rider's face
	local hoop = Instance.new("Model")
	hoop.Name = "Ring"
	for k = 0, 7 do
		local function rim(i: number): Vector3
			local t = i * math.pi / 4
			return ring + out * (math.cos(t) * 1.3) + Vector3.new(0, math.sin(t) * 1.3, 0)
		end
		rod("RingSeg", rim(k), rim(k + 1), 0.3, TEAL, hoop)
	end
	hoop.WorldPivot = CFrame.new(ring)
	hoop.Parent = arm
	arm.WorldPivot = CFrame.new(pivot)
	arm.Parent = post
	return post
end

-- Pinwheel (kiterun2-spec s1, s7): tagged hub part (invisible, no collide / query) = centre of the ROOT's circle, LookVector =
-- forward. Wheel (separate Model spun by Pinwheel.client, pivot HAND_UP above the hub, bar 1 at the bottom): a teal cross-bar
-- 3.2 long parallel to the axle at each of the four tips (in the hands at any angle), coral / cream vane slabs beside the
-- riding plane on the post side, an axle out to a collidable timber post `side` x 6 along the axle (A = forward x up).
local function pinwheel(name: string, hub: Vector3, forward: Vector3, radius: number, maxSpeed: number?, floorY: number, side: number,
	parent: Instance): BasePart
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	local F = Vector3.new(forward.X, 0, forward.Z).Unit
	local A = F:Cross(Vector3.yAxis)
	local hubPart = prop({ Name = "SwingWheel", Size = Vector3.new(1, 1, 1), CFrame = CFrame.lookAlong(hub, F), Transparency = 1 }, m)
	CollectionService:AddTag(hubPart, "SwingWheel")
	hubPart:SetAttribute("Radius", radius)
	if maxSpeed then
		hubPart:SetAttribute("MaxSpeed", maxSpeed)
	end
	local pivot = hub + Vector3.new(0, HAND_UP, 0)
	local wheel = Instance.new("Model")
	wheel.Name = "Wheel"
	for k = 0, 3 do
		local t = k * math.pi / 2
		local out = F * math.sin(t) - Vector3.yAxis * math.cos(t) -- from the pivot to bar k (bar 1 = bottom at rest)
		local tip = pivot + out * radius
		rod("GrabBar", tip - A * 1.6, tip + A * 1.6, 0.45, TEAL, wheel)
		-- vane: from near the hub to just under the bar, on the post side (its face touches the bar end), leading the bar
		local r0, r1 = 1.4, radius - 0.3
		local lead = F * math.cos(t) + Vector3.yAxis * math.sin(t)
		prop({ Name = "Vane", Size = Vector3.new(0.3, r1 - r0, 2.8),
			CFrame = CFrame.fromMatrix(pivot + A * (side * 1.75) + out * ((r0 + r1) / 2) + lead * 1.4, A, out),
			Color = if k % 2 == 0 then CORAL else CREAM, Material = Enum.Material.Fabric }, wheel)
	end
	rod("HubDisk", pivot + A * (side * 1.75), pivot + A * (side * 2.35), 2.8, BRONZE, wheel, Enum.Material.Metal)
	rod("Axle", pivot + A * (side * 2.0), pivot + A * (side * 6), 0.8, BRONZE, wheel, Enum.Material.Metal)
	wheel.WorldPivot = CFrame.new(pivot)
	wheel.Parent = hubPart
	local postAt = hub + A * (side * 6)
	part({ Name = "WheelPost", Shape = Enum.PartType.Cylinder, Size = Vector3.new(pivot.Y + 1.5 - floorY, 1.8, 1.8),
		CFrame = CFrame.new(postAt.X, (pivot.Y + 1.5 + floorY) / 2, postAt.Z) * UP, Color = TIMBER, Material = WOOD }, m)
	return hubPart
end

-- Glide Kite (kiterun2-spec s2, s7): tagged invisible part at the BAR, LookVector = the kite's facing. Kite (separate Model moved
-- by GlideKite.client, pivot = the bar): teal bar 3.2 across the chest, two cream strings rising beside the head, a coral
-- diamond sail above.
local function glideKite(name: string, bar: Vector3, facing: Vector3, parent: Instance): BasePart
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	local F = Vector3.new(facing.X, 0, facing.Z).Unit
	local tagged = prop({ Name = "GlideKite", Size = Vector3.new(1, 1, 1), CFrame = CFrame.lookAlong(bar, F), Transparency = 1 }, m)
	CollectionService:AddTag(tagged, "GlideKite")
	local kite = Instance.new("Model")
	kite.Name = "Kite"
	local side = F:Cross(Vector3.yAxis)
	rod("GrabBar", bar - side * 1.6, bar + side * 1.6, 0.45, TEAL, kite)
	local top = bar + Vector3.new(0, 6, 0)
	for _, s in { -1, 1 } do
		rod("String", bar + side * (s * 1.6), top + side * (s * 0.6), 0.2, CREAM, kite, Enum.Material.Fabric)
	end
	rod("Spar", top - side * 0.6, top + side * 0.6, 0.25, TIMBER, kite, WOOD)
	prop({ Name = "Sail", Size = Vector3.new(5.5, 5.5, 0.3), CFrame = CFrame.lookAlong(top + Vector3.new(0, 3.4, 0), F) * CFrame.Angles(math.rad(-20), 0, 0)
		* CFrame.Angles(0, 0, math.rad(45)), Color = CORAL, Material = Enum.Material.Fabric }, kite)
	kite.WorldPivot = CFrame.lookAlong(bar, F)
	kite.Parent = tagged
	return tagged
end

local function deck(name: string, x0: number, x1: number, z0: number, z1: number, topY: number, parent: Instance, color: Color3?): BasePart
	return part({ Name = name, Size = Vector3.new(x1 - x0, 2, z1 - z0), CFrame = CFrame.new(L((x0 + x1) / 2, topY - 1, (z0 + z1) / 2)),
		Color = color or STONE, Material = SMOOTH }, parent)
end

---------------------------------------------------------------- helpers for the sections
local STREET = 0 -- catch floor top (the lanes between the houses); Start sits >= 30 above it, so no fall resets the run
local nB, nG = 0, 0
local function banana(x: number, y: number, z: number)
	nB += 1
	Kit.banana(nB, L(x, y, z), M.Bananas)
end
-- skill reward: same banana look, its own folder + tag; GoldenService saves it per player (Id is stable across rebuilds)
local FK = loadstring(Http:GetAsync("http://127.0.0.1:34873/tools/maps/FeatureKit.luau?t=" .. os.clock()))()(Kit)
local function golden(x: number, y: number, z: number)
	nG += 1
	return FK.golden("LR" .. nG, L(x, y, z), Golden)
end
local function pier(d: BasePart)
	local p, s = d.Position, d.Size
	local top = p.Y - s.Y / 2
	local h = top - (K.Y + STREET)
	if h > 0.5 then
		part({ Name = "Pier", Size = Vector3.new(math.min(3, s.X - 1), h, math.min(3, s.Z - 1)), CFrame = CFrame.new(p.X, top - h / 2, p.Z),
			Color = ROCK, Material = SMOOTH }, geo)
	end
end
local function deckP(name: string, x0: number, x1: number, z0: number, z1: number, topY: number, color: Color3?): BasePart
	local d = deck(name, x0, x1, z0, z1, topY, geo, color)
	d:SetAttribute("Dress", "Deck")
	pier(d)
	return d
end
-- a house: solid block from the street up to its roof (topY), stucco walls; roof slab colour on top
local function house(name: string, x0: number, x1: number, z0: number, z1: number, topY: number, color: Color3?): BasePart
	local b = part({ Name = name, Size = Vector3.new(x1 - x0, topY - STREET, z1 - z0), CFrame = CFrame.new(L((x0 + x1) / 2, (topY + STREET) / 2, (z0 + z1) / 2)),
		Color = color or STUCCO, Material = SMOOTH }, geo)
	prop({ Name = "RoofSlab", Size = Vector3.new(x1 - x0, 0.2, z1 - z0), CFrame = CFrame.new(L((x0 + x1) / 2, topY + 0.1, (z0 + z1) / 2)), Color = ROOF,
		Material = SMOOTH }, b)
	b:SetAttribute("Dress", "House") -- RooftopsDress.luau finds buildings by this, whatever the section named them
	return b
end
local block = house
local function pad(name: string, x: number, deckTop: number, z: number, power: number): BasePart
	local h = Kit.trampoline(L(x, deckTop + 0.7, z), power, geo)
	h.Name = name
	return h
end
-- wind hoop (SectionD's / Lobby2's): invisible tagged disc + 12 coral / cream ring props; axis = fwd; Speed fixed
local function hoop(name: string, pos: Vector3, fwd: Vector3, speed: number): BasePart
	local cf = CFrame.lookAt(pos, pos + fwd.Unit)
	local h = part({ Name = "LaunchHoop", Size = Vector3.new(10, 10, 1), CFrame = cf, Transparency = 1, CanCollide = false, CanQuery = false,
		CanTouch = false }, geo)
	CollectionService:AddTag(h, "LaunchHoop")
	h:SetAttribute("Speed", speed)
	h:SetAttribute("HoopName", name)
	local R = 5.5
	for k = 0, 11 do
		local th = k * math.pi / 6
		prop({ Name = "Ring", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2 * R * math.sin(math.pi / 12) + 0.15, 1, 1),
			CFrame = cf * CFrame.new(math.cos(th) * R * math.cos(math.pi / 12), math.sin(th) * R * math.cos(math.pi / 12), 0) * CFrame.Angles(0, 0, th + math.pi / 2),
			Color = if k % 2 == 0 then CORAL else CREAM }, h)
	end
	return h
end
local function checkpoint(i: number, x: number, y: number, z: number): BasePart
	return Kit.checkpoint(i, L(x, y, z), M.Checkpoints)
end

-- catch floor: the street level under the whole box (sections add lanes / stairs / recovery pads on it)
part({ Name = "Street", Size = Vector3.new(420, 2, 290), CFrame = CFrame.new(L(0, STREET - 1, -150)), Color = STONE_MID, Material = SMOOTH }, geo)

---------------------------------------------------------------- sections (src/tools/maps/lanternrooftops/Section<X>.luau)
-- Each returns function(ctx). Missing file = skipped; a section that throws is reported (parts made before the error stay).
-- ctx: FK (FeatureKit: the Feature Library constructors), K, L(x, y, z) -> world, map, M (Bananas / Checkpoints / Geometry / Decor), geo, deco, Link, Golden, Kit, Config,
-- CollectionService, part, prop, rod, attach, deck(name, x0, x1, z0, z1, top, parent, color?), deckP (deck + pier), house /
-- block (solid street -> top), pier, pad(name, x, deckTop, z, power), banana(x, y, z) (required, main line), golden(x, y, z) (skill
-- reward), checkpoint(i, x, y, z), hoop(name, worldPos, fwd, speed), zipLine, grindRail, ribbonPost, pinwheel, glideKite (WORLD
-- positions, as in KiteRun.luau), STREET, UP, HAND_UP, colors. Kit also has wjWall, grapple (swing rings), trampoline, bridge,
-- rampWithLip, sign, start, hangingLantern, stringLights, banner, tree, chevrons, fireflies.
local ctx = {
	FK = FK, K = K, L = L, map = map, M = M, geo = geo, deco = deco, Link = Link, Golden = Golden, Kit = Kit, Config = Config,
	CollectionService = CollectionService, part = part, prop = prop, rod = rod, attach = attach, deck = deck, deckP = deckP, house = house,
	block = block, pier = pier, pad = pad, banana = banana, golden = golden, checkpoint = checkpoint, hoop = hoop, zipLine = zipLine,
	grindRail = grindRail, ribbonPost = ribbonPost, pinwheel = pinwheel, glideKite = glideKite, STREET = STREET, UP = UP, HAND_UP = HAND_UP,
	colors = { STONE = STONE, STONE_MID = STONE_MID, TIMBER = TIMBER, BRONZE = BRONZE, CREAM = CREAM, SKYWATER = SKYWATER, ROCK = ROCK, TEAL = TEAL,
		CORAL = CORAL, ROOF = ROOF, STUCCO = STUCCO },
}
-- Level tools: section files may return a data TABLE (validated by Shared/Reach, placed by LevelBuilder) or a function (legacy)
local Reach = loadstring(Http:GetAsync("http://127.0.0.1:34873/ReplicatedStorage/Shared/Reach.luau?t=" .. os.clock()))()
local LevelBuilder = loadstring(Http:GetAsync("http://127.0.0.1:34873/tools/maps/LevelBuilder.luau?t=" .. os.clock()))()
for _, s in { "A", "B", "C", "D" } do
	local ok, src = pcall(function()
		return Http:GetAsync("http://127.0.0.1:34873/tools/maps/lanternrooftops/Section" .. s .. ".luau?t=" .. os.clock())
	end)
	if ok and type(src) == "string" and #src > 0 then
		local built, err = pcall(function()
			local v = assert(loadstring(src, "=LRSection" .. s))()
			if type(v) == "table" then -- data section (Level tools): validate, then the generic builder places it
				local pass, lines = Reach.validate(Config, v)
				print(table.concat(lines, string.char(10)))
				if not pass then
					warn(("Lantern Rooftops section %s: some hops FAIL the reach check (built anyway; see above)"):format(s))
				end
				local made, problems = LevelBuilder(ctx, v)
				for _, msg in problems do
					warn("Lantern Rooftops section " .. s .. ": " .. msg)
				end
				print(("Lantern Rooftops section %s: %d entries placed"):format(s, made))
			else
				v(ctx)
			end
		end)
		print(("Lantern Rooftops section %s: %s"):format(s, if built then "built" else "FAILED: " .. tostring(err)))
	end
end

---------------------------------------------------------------- contract + box checks
assert(map:FindFirstChild("Start") and map.Start:IsA("BasePart"), "Lantern Rooftops needs its Start disc")
assert(#M.Bananas:GetChildren() > 0, "Lantern Rooftops needs main-line bananas")
local startY = map.Start.Position.Y
for _, d in map:GetDescendants() do
	assert(not d:IsA("TrussPart"), "no TrussPart")
	assert(string.sub(d.Name, 1, 7) ~= "Portal_" or d:IsDescendantOf(Link), d.Name .. ": Portal_* parts belong in Link only")
	assert(not (d:IsA("SpawnLocation") and d.Enabled), d.Name .. " must not be an enabled SpawnLocation")
	if d:IsA("BasePart") and not d:IsDescendantOf(Link) then
		local p = d.Position - K
		if d.Name ~= "Street" then
			assert(p.Z <= -4 and p.X ^ 2 + p.Y ^ 2 + (p.Z - 140) ^ 2 <= 412 ^ 2 and p.Y >= -20, d:GetFullName() .. " is outside the Lantern Rooftops box")
		end
		if d.CanCollide and d.Name ~= "Start" then
			assert(math.min(d.Size.X, d.Size.Y, d.Size.Z) >= 0.7 - 1e-3, d:GetFullName() .. " is a collidable part thinner than 0.7")
		end
	end
end
for _, b in M.Bananas:GetChildren() do
	assert(b.Position.Y > startY - 60, b.Name .. " is below the fall-reset line")
end
map.Parent = maps
game:GetService("ChangeHistoryService"):SetWaypoint("Build Lantern Rooftops")
return ("LanternRooftops built: %d parts, %d bananas, %d golden, %d checkpoints, %d instances"):format(Kit.count, nB, nG,
	#M.Checkpoints:GetChildren(), #map:GetDescendants())
