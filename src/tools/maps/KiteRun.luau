-- Builds Workspace.Maps.KiteRun ("Kite Run"): the greybox ride course of docs/art-revamp2/parkour-features.md. Route graph, numbers
-- and play-test log: docs/art-revamp2/kiterun-layout.md. Run in Studio Edit mode (execute_luau). Re-runnable. Helpers from Kit.luau.
--   return loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/tools/maps/KiteRun.luau?t=" .. os.clock()))()
-- Pass "bench" to the chunk for the flat ride test bench instead of the course (same map name, same ride constructors).
-- Origin K = (6000, 200, 6200) (= Lobby2's O + 200 south); every coordinate below is LOCAL through L() (x east, z south).
-- Course contract D41 (decisions.md): `Start` disc on S, `Checkpoints.CP1..n`, `Bananas` (optional to finish), empty `Link` folder
-- (Batch 5: kiterun/SectionLink.luau puts Portal_KiteRun in it), attributes Laps / BananasOptional. Still: no other `Portal_*`, no enabled SpawnLocation, no TrussPart,
-- not in RoundService.ARENAS, no PowerupSpawns. LightingPreset LANTERN.
local mode = ...
local Http = game:GetService("HttpService")
local Kit = loadstring(Http:GetAsync("http://127.0.0.1:34873/tools/maps/Kit.luau?t=" .. os.clock()))()
local CollectionService = game:GetService("CollectionService")
local Config = require(game:GetService("ReplicatedStorage").Shared.Config:Clone())
local RZ, RR, RP = Config.Rides.Zip, Config.Rides.Rail, Config.Rides.Pole
local part, prop = Kit.part, Kit.prop
local hex = Color3.fromHex
local SMOOTH, WOOD = Enum.Material.SmoothPlastic, Enum.Material.Wood
local UP = CFrame.Angles(0, 0, math.rad(90)) -- cylinder axis (X) → vertical
-- Where the hands are while the Hang pose (Config.Rides.Anims.Hang) plays, relative to the hanging root: measured in Play
-- (kiterun-layout.md "Stage 1"), mean of LeftHand / RightHand over the loop, owner's avatar. Visual grips sit here.
-- shortcut: one avatar's measurement; other avatars' hands land a little off the grip, measure per rig if it shows.
local HAND_UP, HAND_BACK = 0.28, 0.19 -- above / behind the root centre (the rider faces the travel direction)

-- Lobby2's greybox tones (style.md §4) so the course reads as the same place; teal / coral = the part you use (no gold).
local STONE, TIMBER, BRONZE, CREAM = hex("F7E6C8"), hex("A8683F"), hex("B9803F"), hex("FFF4E0")
local STONE_MID, SKYWATER, ROCK = hex("E3C9A2"), hex("7FF0E0"), hex("D2A27E")
local TEAL, CORAL = hex("2FB8A6"), hex("F2785C")

local K = Vector3.new(6000, 200, 6200)
local function L(x: number, y: number, z: number): Vector3
	return K + Vector3.new(x, y, z)
end

local map, maps, M = Kit.newMap("KiteRun")
map:SetAttribute("DisplayName", "Kite Run")
map:SetAttribute("LightingPreset", "LANTERN")
map:SetAttribute("Laps", true)
map:SetAttribute("BananasOptional", false) -- Batch 2: SpeedrunService finishes a run when EVERY banana is collected
map:SetAttribute("FinishLast", true) -- FinishLast.client: the highest-numbered banana (in the Finish box) only counts last
local Link = Instance.new("Folder")
Link.Name = "Link"
Link.Parent = map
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

---------------------------------------------------------------- bench

if mode == "bench" then
	deck("BenchFloor", -75, 75, 0, 185, 0, geo, STONE_MID)
	-- zip: platform top 20 under the top end, rope 70 long dropping 18 (rope top 34.5: hang point 30 = standing root 23 + 7)
	deck("ZipPlat", -48, -32, 2, 16, 20, geo)
	zipLine("BenchZip", L(-40, 34.5, 18), L(-40, 16.5, 86), K.Y + 20, K.Y, geo)
	-- rail: 60 long, top 8 → 4 over the floor; entry platform behind it (top 12)
	deck("RailPlat", -6, 6, 6, 18, 12, geo)
	grindRail("BenchRail", { L(0, 8, 30), L(0, 4, 90) }, K.Y, geo)
	-- pole: axis (40, 60), ring 12 above the floor, rest arm pointing west; run-in platform top 6 to the south-west
	deck("PolePlat", 26, 40, 80, 94, 6, geo)
	ribbonPost("BenchPole", L(40, 0, 60).X, L(0, 0, 0).Y, L(40, 0, 60).Z, L(0, 12, 0).Y, math.pi, geo)
	-- Kite Run 2.0 rides (kiterun2-spec rows 10-12, shifted onto a second floor east of the first)
	deck("BenchFloor2", 75, 280, 0, 185, 0, geo, STONE_MID)
	-- Pinwheel R 9: run-up deck top 10 heading north, hub 14.5 above it (bottom root = deck + 5.5: a jump catches, a run passes under)
	deck("WheelDeck9", 90, 110, 102, 140, 10, geo)
	pinwheel("BenchWheel9", L(100, 24.5, 100), Vector3.new(0, 0, -1), 9, nil, K.Y, 1, geo)
	-- Pinwheel R 12, MaxSpeed 50 (row 12 at x - 30): Q (16) -> slide ramp -> lane 10.5 (kerbs funnel to x 148.5...153.5 at the lip
	-- z 112) -> wheel plane x 151, forward south, hub 25.5 (bottom root 13.5 = lane standing root + 0.5) -> T1 (solid, top 24, face z 135)
	deck("Q", 136, 166, 60, 90, 16, geo)
	Kit.bridge(L(151, 16, 90), L(151, 10.5, 104), 18, geo, "SlideRamp")
	deck("Lane", 142, 160, 104, 112, 10.5, geo)
	for _, k in { { 142, 148.5 }, { 160, 153.5 } } do
		local a, b = L(k[1], 11.25, 104), L(k[2], 11.25, 112)
		part({ Name = "Kerb", Size = Vector3.new(0.8, 1.5, (b - a).Magnitude), CFrame = CFrame.lookAt((a + b) / 2, b), Color = STONE_MID, Material = SMOOTH }, geo)
	end
	pinwheel("BenchWheel12", L(151, 25.5, 120), Vector3.new(0, 0, 1), 12, 50, K.Y, -1, geo)
	part({ Name = "T1", Size = Vector3.new(28, 24, 24), CFrame = CFrame.new(L(149, 12, 147)), Color = STONE, Material = SMOOTH }, geo)
	-- Glide Kite (row 11 at x + 30, z - 40): pier 6 wide top 25 heading east, kerbs x 90...98, hang root 7 above the standing root
	-- 4 past the pier end, 166 of floor ahead
	deck("Pier", 80, 110, 27, 33, 25, geo)
	for _, z in { 28.5, 31.5 } do
		part({ Name = "Kerb", Size = Vector3.new(8, 1, 0.8), CFrame = CFrame.new(L(94, 25.5, z)), Color = STONE_MID, Material = SMOOTH }, geo)
	end
	glideKite("BenchKite", L(114, 25 + 2.47 + 7 + Config.Glide.HangDrop, 30), Vector3.new(1, 0, 0), geo)
	map.Parent = maps
	return ("KiteRun bench built: %d parts"):format(Kit.count)
end

---------------------------------------------------------------- course (numbers: docs/art-revamp2/kiterun-layout.md)
-- Live physics (Config.luau): sprint 30 / walk 20, jump vy 24.43 under g 61.07 up / 91.61 down (apex 4.89, flat 0.727 s → 21.8 at
-- sprint), root rides 2.47 above the feet, wall kick out 25.06 / vy 27.48 (≈ +5.3 per kick across an 11 gap), pad vy = 0.558·Power.
-- Rides (Config.Rides, measured on the bench): zip hang 4.5 below the rope, end exit ≈ 57 flat / vy ≈ 0; rail ≥ 32, end exit no lift;
-- post r 7 at 38 flat (≈ 30° per 0.1 s), jump release vy 18, hang 3.5 below the ring.
local BASIN = -9 -- skywater catch floor top (15 below the lowest deck, H at 9)
local nB = 0
local function banana(x: number, y: number, z: number)
	nB += 1
	Kit.banana(nB, L(x, y, z), M.Bananas)
end
local function pier(d: BasePart)
	local p, s = d.Position, d.Size
	local top = p.Y - s.Y / 2
	local h = top - (K.Y + BASIN)
	if h > 0.5 then
		part({ Name = "Pier", Size = Vector3.new(math.min(3, s.X - 1), h, math.min(3, s.Z - 1)), CFrame = CFrame.new(p.X, top - h / 2, p.Z),
			Color = ROCK, Material = SMOOTH }, geo)
	end
end
local function deckP(name: string, x0: number, x1: number, z0: number, z1: number, topY: number, color: Color3?): BasePart
	local d = deck(name, x0, x1, z0, z1, topY, geo, color)
	pier(d)
	return d
end
local function pad(name: string, x: number, deckTop: number, z: number, power: number): BasePart
	local h = Kit.trampoline(L(x, deckTop + 0.7, z), power, geo)
	h.Name = name
	return h
end

-- catch floor: one shallow skywater basin under the whole course
part({ Name = "Basin", Size = Vector3.new(150, 2, 185), CFrame = CFrame.new(L(0, BASIN - 1, 92.5)), Color = SKYWATER, Material = SMOOTH }, geo)

-- 0 / 1: Start deck S (30) → run-jump gap 14 → deck A (30)
deckP("S", -66, -50, 0, 22, 30)
Kit.sign("KITE RUN", L(-58, 0, 0).X - 5, L(0, 30, 0).Y, L(0, 0, 18).Z, deco, Vector3.new(0, 0, 1))
deckP("A", -66, -50, 36, 58, 30)
Kit.sign("JUMP TO GRAB", L(-64, 0, 0).X, L(0, 30, 0).Y, L(0, 0, 44).Z, deco, Vector3.new(0, 0, -1))
-- 2: Kite Line 1, mast 14 above A, 70 long, drops 18 → deck B (hang root 39.5 at the top = standing root 32.5 + 7: a jump catches)
zipLine("KiteLine1", L(-58, 44, 54), L(-58, 26, 124), K.Y + 30, K.Y + 14, geo)
banana(-58, 38, 61) -- B1: on the rider's line just past the exit lock (Batch 2 probe: 0.5 off the root path)
-- B catches every release: early jump-offs land from z ≈ 88 on, the end exit (≈ 57 flat, vy ≈ 0) lands ≈ 20 past the stop
deckP("B", -66, -50, 78, 162, 14)
-- 3: kick chimney (inner faces 11 apart) at B's south end up to ledge C (10 above B; kick 2's flight peaks ≈ 15.6 above B)
Kit.wjWall(CFrame.new(L(-66.25, 14 + 15, 154)), Vector3.new(5.5, 30, 16), geo) -- tops 44: Play showed extra kicks cresting an 18-high wall flew off the map west
Kit.wjWall(CFrame.new(L(-49.75, 14 + 15, 154)), Vector3.new(5.5, 30, 16), geo) -- the only way out is south onto C
local C = deck("C", -66, -36, 162, 178, 24, geo)
C.Size, C.CFrame = Vector3.new(30, 12, 16), CFrame.new(L(-51, 18, 170)) -- a solid block: its north face ends B (the zip's back wall)
-- Batch 2: a chimney landing carries ~25 south; with no input the body slid off C's south edge and over the rim (left the map)
part({ Name = "Parapet", Size = Vector3.new(30, 4, 1.5), CFrame = CFrame.new(L(-51, 26, 177.25)), Color = STONE_MID, Material = SMOOTH }, geo)
-- 4: Peel Rail 1, 50 long, 25.2 → 23.2 (starts 1.2 over C) → deck D (end exit ≈ 35 flat, lands ≈ 8 on)
grindRail("PeelRail1", { L(-52, 25.2, 170), L(-2, 23.2, 170) }, K.Y + BASIN, geo)
banana(-6, 25.8, 170) -- B2: rider's root near the rail end (C -> D is a 38 gap: every player rides it)
deckP("D", 2, 18, 162, 178, 20)
-- 5: rail hop. Rail 2 (from over D) ends in the open; rail 3 runs 12 to the left (north), 3 lower, overlapping 8 and reaching 20
-- further. Measured (Play): a rail jump with A tapped crosses rail-3 height ≈ 13 to the side and 10–18 ahead; A HELD keeps steering
-- the whole momentum sideways (≈ 19 side) and lands on E's west end or the basin (recovery pad → E).
grindRail("PeelRail2", { L(10, 21.2, 170), L(34, 20.2, 170) }, K.Y + BASIN, geo)
grindRail("PeelRail3", { L(26, 17.6, 158), L(54, 17.0, 158) }, K.Y + BASIN, geo)
deckP("E", 22, 64, 150, 166, 15) -- s7 fix 1: grown west under Peel Rail 3 so a missed hop (8-19 aside) lands on a deck
-- 6: Ribbon Post 1: U-turn at the far east end. Rail 3's end exit lands on E heading east along z 158; jump (or just run off E's
-- end) into the ring: hang root 19.5 sits between a run-off (root ≈ 17.5) and a jump apex (≈ 22.4). Orbit r 7 round (64, 151) →
-- release heading west after ≈ 180° (north point (64, 144)) → fan deck F.
ribbonPost("RibbonPost1", L(64, 0, 0).X, K.Y + BASIN, L(0, 0, 151).Z, K.Y + 23, math.pi / 2, geo) -- ring point = E's east end
-- swings entered from the wrong side (clockwise) and released early flew off the east / south edge (Play): fence walls on both
-- FenceE shortened to z 138...185 (kiterun2-spec s4): Kite Line 3 crosses x 74 near z 130
part({ Name = "FenceE", Size = Vector3.new(1.5, 39, 47), CFrame = CFrame.new(L(74.25, BASIN + 19.5, 161.5)), Color = STONE_MID, Material = SMOOTH }, geo)
part({ Name = "FenceS", Size = Vector3.new(38.5, 39, 1.5), CFrame = CFrame.new(L(54.25, BASIN + 19.5, 184.25)), Color = STONE_MID, Material = SMOOTH }, geo)
-- player-view check: a Ribbon Post 2 release ~0.53 s after the catch flew west over S and past the basin edge (200-stud fall)
part({ Name = "FenceW", Size = Vector3.new(1.5, 62, 62), CFrame = CFrame.new(L(-74.25, BASIN + 31, 31)), Color = STONE_MID, Material = SMOOTH }, geo)
deckP("F", 20, 75, 98, 148, 13) -- fan: measured releases 0.45–0.65 s after the catch land x 50–73, z 114–135
-- 7: slide ramp off F's west edge → H (9) with the launch trampoline → up onto deck M under Kite Line 2's trolley
local ramp = Kit.bridge(L(20, 13, 122), L(6, 9, 122), 14, geo, "SlideRamp")
ramp.Color = STONE
deckP("H", -7, 6, 113, 131, 9)
-- The pad sits 1 stud from M's east face. Measured (Play): with M's edge 12 west of the pad, walkers cleared it but faster arrivals
-- (run / slide off the ramp) reached the face before rising past M's top and fell to the basin. Now any flat speed is stopped by
-- the face and the bounce carries you straight up beside it: hold W at the top to step onto M (apex feet ≈ 55, M 48). No W: you
-- drop back on the pad / H and go again. Power 140 → vy 78.
pad("LaunchPad", -1, 9, 122, 140)
-- solid blocks: the face must reach down past H. s7 fix 2: the north-west strip x -46...-14, z 108...124 sits at 40 (Kite Line 2's
-- riders dropped below 48 north of z 118); the east strip by the launch pad and the south part stay 48
local function block(name: string, x0: number, x1: number, z0: number, z1: number, topY: number, color: Color3?): BasePart
	return part({ Name = name, Size = Vector3.new(x1 - x0, topY - BASIN, z1 - z0), CFrame = CFrame.new(L((x0 + x1) / 2, (topY + BASIN) / 2, (z0 + z1) / 2)),
		Color = color or STONE, Material = SMOOTH }, geo)
end
block("M", -46, -7, 124, 150, 48)
block("M", -14, -7, 108, 124, 48)
block("MLow", -46, -14, 108, 124, 40)
part({ Name = "MWall", Size = Vector3.new(2, 20, 42), CFrame = CFrame.new(L(-45, 40 + 10, 129)), Color = STONE_MID, Material = SMOOTH }, geo) -- down to the low strip
-- 8: Kite Line 2, mast 14 above M (trolley over M's south part), 90 north, drops 26 → deck G; the early jump-off perch sits under
-- the line (feet clear it by 4.5) with a banana
zipLine("KiteLine2", L(-30, 62, 142), L(-30, 36, 52), K.Y + 48, K.Y + 26, geo)
-- perch top 30 joins G's south edge (Play: a jump-off at 1.0 s fell into a 14 gap between them); the riders' feet clear its north
-- end by 3.1
deckP("Perch", -36, -24, 66, 94, 30)
local G = deck("G", -38, -22, 0, 66, 26, geo) -- the end exit (≈ 57 flat) lands ≈ z 36; the north part catches early post-2 releases
G.Size, G.CFrame = Vector3.new(16, 26 - BASIN, 66), CFrame.new(L(-30, (26 + BASIN) / 2, 33)) -- solid: RecoverG rises along its face
-- 9: Ribbon Post 2: run north on G, jump at the ring (east point (−30, 26), hang root 33.5; standing root 28.5 is 5 off, so only
-- a jump catches) → 90° → release west at (−37, 19). Measured: a release has to be within ≈ 2 of a rail's line to catch it, so S
-- itself is the fan landing (a jump release reaches S's edge 13 on with the feet ≈ 2 above it) and Peel Rail 4 is the clean line
-- over it; parapets on S's west and north edges stop over-long releases (they flew off the map before).
ribbonPost("RibbonPost2", L(-37, 0, 0).X, K.Y + 26, L(0, 0, 26).Z, K.Y + 37, 0, geo) -- hang root 33.5: release feet 31 > S 30
grindRail("PeelRail4", { L(-40, 33.4, 19), L(-56, 32.6, 19) }, K.Y + BASIN, geo)
part({ Name = "Parapet", Size = Vector3.new(1.5, 5, 22), CFrame = CFrame.new(L(-65.25, 32.5, 11)), Color = STONE_MID, Material = SMOOTH }, geo)
-- releases before ≈ 0.35 s head NNW and crossed the north edge west of G (Play): deck N bridges S (30) and G (26) at 28 (steps of 2
-- walk up) and one north parapet runs along all three
deckP("N", -50, -38, 0, 16, 28)
part({ Name = "Parapet", Size = Vector3.new(42.5, 11, 1.5), CFrame = CFrame.new(L(-43.25, 30.5, 0.75)), Color = STONE_MID, Material = SMOOTH }, geo)

-- recovery trampolines on the basin (pad top −7.6), 7 out from a deck edge: walk on, steer onto the deck at the apex
pad("RecoverB", -43, BASIN, 100, 108) -- apex feet ≈ 22 (B 14)
pad("RecoverE", 54, BASIN, 173, 110) -- apex feet ≈ 23 (E 15); at x 58 the bounce chained into post 1
pad("RecoverG", -16, BASIN, 44, 128) -- against G's face (slab versions met its underside or overflew it in Play); apex feet ≈ 34

pad("RecoverS", -44, BASIN, 40, 128) -- s7 fix 3: against G's west face (late Ribbon Post 2 releases fall in the S-G slot); like RecoverG

---------------------------------------------------------------- section B: east loop (kiterun2-spec s4 rows 10-13, s6, s7)
-- 10: Pinwheel 1 "First Spin", F -> W. Wheel plane N-S at x 40, forward north, R 9, MaxSpeed 44; bottom root 18.5 = F + 5.5 (a jump
-- from F catches, a runner passes under). Release 52-84 deg past the bottom -> W; early -> W's face -> apron; none -> back on F.
block("Apron", 30, 50, 83, 98, 13) -- solid: RecoverW rises along its west face
block("W", 30, 50, 58, 83, 25)
pinwheel("Pinwheel1", L(40, 27.5, 96), Vector3.new(0, 0, -1), 9, 44, K.Y + 13, 1, geo) -- post axis x 46 (A = +x)
Kit.sign("JUMP TO SPIN", L(33, 0, 0).X, L(0, 13, 0).Y, L(0, 0, 110).Z, deco, Vector3.new(0, 0, 1)) -- beside the take-off lane, not in it
banana(40, 27.5 - 9 * math.cos(math.rad(30)), 96 - 9 * math.sin(math.rad(30))) -- B3: 30 deg past the bottom, before any release
-- 11: Glide Kite 1, W -> Q. Pier 6 wide top 25 heading east (kerbs x 60...68, x 68...76 clear for the jump); kite bar so the hang
-- root (84, 34.47, 70) = standing root + 7. K1 island (release 0.27-0.76 s), Q (ride it out), sail wall flush with Q's east edge.
deckP("KitePier", 50, 80, 67, 73, 25)
for _, z in { 68.5, 71.5 } do
	part({ Name = "Kerb", Size = Vector3.new(8, 1, 0.8), CFrame = CFrame.new(L(64, 25.5, z)), Color = STONE_MID, Material = SMOOTH }, geo)
end
glideKite("GlideKite1", L(84, 25 + 2.47 + 7 + Config.Glide.HangDrop, 70), Vector3.new(1, 0, 0), geo)
deckP("K1", 116, 140, 60, 80, 20)
block("Q", 160, 198, 50, 90, 16) -- solid: RecoverQ rises along its west face
part({ Name = "SailWall", Size = Vector3.new(2, 46 - BASIN, 52), CFrame = CFrame.new(L(199, (46 + BASIN) / 2, 70)), Color = STONE_MID, Material = SMOOTH }, geo)
-- 12: slide ramp off Q's south edge -> lane (kerbs funnel to x 178.5...183.5 at the lip z 112) -> Pinwheel 2 "Big Spin" (R 12,
-- MaxSpeed 40: Oracle steer 2, release window onto T1 ~0.156 s) -> T1. Dropping off the lip at any speed catches (bottom root 13.5).
local ramp2 = Kit.bridge(L(181, 16, 90), L(181, 10.5, 104), 18, geo, "SlideRamp")
ramp2.Color = STONE
block("Lane", 172, 190, 104, 112, 10.5) -- solid: RecoverT rises along its south face
for _, k in { { 172, 178.5 }, { 190, 183.5 } } do
	local a, b = L(k[1], 11.25, 104), L(k[2], 11.25, 112)
	part({ Name = "Kerb", Size = Vector3.new(0.8, 1.5, (b - a).Magnitude), CFrame = CFrame.lookAt((a + b) / 2, b), Color = STONE_MID, Material = SMOOTH }, geo)
end
-- duck beam over the ramp's WEST half only (x 172...178, z 96, clear 3.8 over the ramp: slide under it; walkers use the east half),
-- cantilevered from a post off the ramp's west edge
local rampY96 = 16 - 5.5 * (96 - 90) / 14
part({ Name = "DuckBeam", Size = Vector3.new(6, 1.4, 1), CFrame = CFrame.new(L(175, rampY96 + 3.8 + 0.7, 96)), Color = TIMBER, Material = WOOD }, geo)
part({ Name = "DuckPost", Size = Vector3.new(1.4, rampY96 + 5.2 - BASIN, 1.4), CFrame = CFrame.new(L(171.25, (rampY96 + 5.2 + BASIN) / 2, 96)), Color = TIMBER,
	Material = WOOD }, geo)
part({ Name = "WheelFooting", Size = Vector3.new(3, -BASIN, 3), CFrame = CFrame.new(L(187, BASIN / 2, 120)), Color = ROCK, Material = SMOOTH }, geo)
pinwheel("Pinwheel2", L(181, 25.5, 120), Vector3.new(0, 0, 1), 12, 40, K.Y, -1, geo) -- post axis x 187 (A = -x, side -1)
banana(181, 14, 111.5) -- B4: the lip of the kerb funnel (5 wide): every Pinwheel 2 rider crosses it
block("T1", 165, 193, 135, 159, 24)
-- Batch 2: a low Pinwheel 2 release (0.40 s) snags the body on T1's north lip (Freefall, root 24.4, vy ~0). With NoWallJump on T1
-- it could not kick, jump or drop: stranded (Play). Instead a 1-deep step 2 below the top: the body lands on it and walks up
-- (Play: 0.40 / 0.44 -> step -> T1; 0.36 -> basin by RecoverT). No tag, so the wall kick stays as a second way out.
part({ Name = "T1Step", Size = Vector3.new(28, 1, 1), CFrame = CFrame.new(L(179, 21.5, 134.5)), Color = STONE_MID, Material = SMOOTH }, geo)
-- 13: Kite Line 3 "the long one", T1 -> F: 128 long, -14; gantry on T1's west end; the end exit crosses F onto the ramp (speed line
-- -> launch pad -> M). Crow's Nest under the line (jump off when the trolley passes x ~ 130), Peel Rail 5 from it down onto F.
zipLine("KiteLine3", L(164, 38, 140), L(38, 24, 126), K.Y + 24, K.Y + 13, geo)
deckP("CrowsNest", 102, 109, 129, 137, 20)
grindRail("PeelRail5", { L(104, 21.2, 133), L(72, 15, 133) }, K.Y + BASIN, geo) -- >= 3.2 below a Kite Line 3 rider's feet

-- east catch floor + recovery pads (each 1 from a solid face) + basin rim (s7 fix 4: 6 high, 2 thick, round old + east basin)
part({ Name = "Basin", Size = Vector3.new(125, 2, 145), CFrame = CFrame.new(L(137.5, BASIN - 1, 92.5)), Color = SKYWATER, Material = SMOOTH }, geo)
pad("RecoverW", 24, BASIN, 91, 105) -- -> apron / F
pad("RecoverQ", 154, BASIN, 70, 115) -- -> Q
pad("RecoverT", 176, BASIN, 118, 100) -- -> lane; spec x 186 sat on Pinwheel 2's post (187, 120): mirrored to the plane's west side
pad("RecoverF", 81, BASIN, 133, 110) -- -> F
for _, r in { { -75, 75, 0, 2 }, { 73, 75, 0, 22 }, { 75, 200, 20, 22 }, { 198, 200, 20, 165 }, { 75, 200, 163, 165 }, { 73, 75, 163, 185 },
	{ -75, 75, 183, 185 }, { -75, -73, 0, 185 } } do
	part({ Name = "Rim", Size = Vector3.new(r[2] - r[1], 6, r[4] - r[3]), CFrame = CFrame.new(L((r[1] + r[2]) / 2, BASIN + 3, (r[3] + r[4]) / 2)),
		Color = STONE_MID, Material = SMOOTH }, geo)
end

---------------------------------------------------------------- D41 course contract parts
Kit.start(L(-58, 30, 8), map, Vector3.new(0, 0, 1))
-- Batch 2: own Leaderboard (SpeedrunService fills it). Without one the server makes a COLLIDABLE 14 x 18 board 16 south of
-- Start, i.e. across the S -> A jump lane (it stopped the probe at S's edge). This one stands on the north parapet, no collision.
prop({ Name = "Leaderboard", Size = Vector3.new(14, 18, 0.8), CFrame = CFrame.lookAt(L(-58, 45, 0.4), L(-58, 45, 1.4)), Color = hex("4A3525"),
	Material = WOOD }, map)
local function checkpoint(i: number, x: number, y: number, z: number): BasePart
	return Kit.checkpoint(i, L(x, y, z), M.Checkpoints)
end
checkpoint(1, 47, 13, 123) -- F
checkpoint(2, 179, 24, 147) -- T1

---------------------------------------------------------------- section files (C / D / E)
-- Sections C / D / E live in their own files (written by other agents): src/tools/maps/kiterun/Section<X>.luau. Each returns
-- function(ctx). Missing file (404) = section not built yet: skipped. A section that throws is reported and skipped (parts it made
-- before the error stay). ctx fields:
--   K, L(x, y, z) -> world        origin and K-local -> world (x east, z south, heights = deck tops)
--   map, M (Bananas / Checkpoints / Geometry / Decor folders), geo, deco, Link (empty folder), Kit, Config, CollectionService
--   part / prop (Kit), rod, attach, deck(name, x0, x1, z0, z1, top, parent, color?), deckP (deck + pier pillar), block (solid to the
--   basin), pier, pad(name, x, deckTop, z, power), banana(x, y, z) (numbering continues), checkpoint(i, x, y, z) (into Checkpoints)
--   zipLine, grindRail, ribbonPost, pinwheel, glideKite (ride constructors, WORLD positions), BASIN, UP, HAND_UP, colors
-- Box rule: parts made by sections only need the 3D LANTERN limit sqrt(x^2 + (z + 200)^2 + y^2) <= 414 (K-local).
local ctx = {
	K = K, L = L, map = map, M = M, geo = geo, deco = deco, Link = Link, Kit = Kit, Config = Config, CollectionService = CollectionService,
	part = part, prop = prop, rod = rod, attach = attach, deck = deck, deckP = deckP, block = block, pier = pier, pad = pad, banana = banana,
	checkpoint = checkpoint, zipLine = zipLine, grindRail = grindRail, ribbonPost = ribbonPost, pinwheel = pinwheel, glideKite = glideKite,
	BASIN = BASIN, UP = UP, HAND_UP = HAND_UP,
	colors = { STONE = STONE, STONE_MID = STONE_MID, TIMBER = TIMBER, BRONZE = BRONZE, CREAM = CREAM, SKYWATER = SKYWATER, ROCK = ROCK, TEAL = TEAL,
		CORAL = CORAL },
}
-- Batch 4: section F places Feature Library pieces (src/tools/maps/FeatureKit.luau)
ctx.FK = loadstring(Http:GetAsync("http://127.0.0.1:34873/tools/maps/FeatureKit.luau?t=" .. os.clock()))()(Kit)
local mine = {}
for _, d in map:GetDescendants() do
	mine[d] = true
end
for _, s in { "C", "D", "E", "F", "Link" } do -- Link (Batch 5): Portal_KiteRun on Lobby2's spawn terrace, LANTERN-limit checked
	local ok, src = pcall(function()
		return Http:GetAsync("http://127.0.0.1:34873/tools/maps/kiterun/Section" .. s .. ".luau?t=" .. os.clock())
	end)
	if ok and type(src) == "string" and #src > 0 then
		local built, err = pcall(function()
			local fn = assert(loadstring(src, "=Section" .. s))
			fn()(ctx)
		end)
		print(("Kite Run section %s: %s"):format(s, if built then "built" else "FAILED: " .. tostring(err)))
	end
end

---------------------------------------------------------------- contracts + collision lock (Lobby2's checksum, local to K)
assert(map:FindFirstChild("Start") and map.Start:IsA("BasePart"), "Kite Run needs its Start disc (D41)")
for _, d in map:GetDescendants() do
	assert(not d:IsA("TrussPart"), "no TrussPart in Kite Run")
	assert(string.sub(d.Name, 1, 7) ~= "Portal_" or d:IsDescendantOf(Link), d.Name .. ": Portal_* parts belong in Link only")
	assert(not (d:IsA("SpawnLocation") and d.Enabled), d.Name .. " must not be an enabled SpawnLocation")
	if d:IsA("BasePart") then
		local p = d.Position - K
		if mine[d] then
			-- x -75...200; z 0...185 west of x 75, z 20...165 east of it (kiterun2-spec s4)
			local zOk = if p.X <= 75.5 then p.Z >= -0.5 and p.Z <= 185.5 else p.Z >= 19.5 and p.Z <= 165.5
			assert(p.X >= -75.5 and p.X <= 200.5 and zOk and p.Y >= -20, d:GetFullName() .. " is outside the Kite Run box")
		else
			assert(math.sqrt(p.X ^ 2 + (p.Z + 200) ^ 2 + p.Y ^ 2) <= 414 and p.Y >= -20, d:GetFullName() .. " is outside the LANTERN limit")
		end
		if d.CanCollide and d.Name ~= "Start" then -- the Kit start disc is 0.6 thick by design
			assert(math.min(d.Size.X, d.Size.Y, d.Size.Z) >= 0.7 - 1e-3, d.Name .. " is a collidable part thinner than 0.7")
		end
	end
end
local LOCK_TAGS = { "BouncePad", "MonkeyBar", "GrapplePoint", "IceSurface", "StickyWall", "BananaSpin", "LaunchHoop", "ZipLine", "GrindRail", "SwingPole",
	"SwingWheel", "GlideKite" }
local sum, colliders = 0, 0
for _, d in map:GetDescendants() do
	if d:IsA("BasePart") then
		local kind = nil
		for _, t in LOCK_TAGS do
			if CollectionService:HasTag(d, t) then
				kind = t
			end
		end
		if kind or d.CanCollide then
			local function r(v: number): number
				return math.floor(v * 100 + 0.5)
			end
			local p, s = d.CFrame.Position - K, d.Size
			local row = string.format("%s|%d|%d|%d|%d|%d|%d", kind or d.ClassName, r(p.X), r(p.Y), r(p.Z), r(s.X), r(s.Y), r(s.Z))
			if kind == "SwingWheel" or kind == "GlideKite" then -- ride tuning + facing are part of the layout
				local lv = d.CFrame.LookVector
				row ..= string.format("|%d|%d|%d|%d", r(d:GetAttribute("Radius") or 0), r(d:GetAttribute("MaxSpeed") or 0), r(lv.X), r(lv.Z))
			end
			local rh = 0
			for i = 1, #row do
				rh = (rh * 131 + string.byte(row, i)) % 1000000007
			end
			sum = (sum + rh) % 1000000007
			colliders += 1
		end
	end
end
print(("Kite Run collision checksum %d over %d parts; Kit.count %d, %d instances, %d bananas"):format(sum, colliders, Kit.count,
	#map:GetDescendants(), nB))
map.Parent = maps
game:GetService("ChangeHistoryService"):SetWaypoint("Build Kite Run")
return ("KiteRun built: %d parts, %d bananas, checksum %d over %d"):format(Kit.count, nB, sum, colliders)
