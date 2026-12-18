-- Builds Workspace.Maps.FeatureGym: one teach station per Feature Library feature (docs/art-revamp2/feature-library.md), on
-- the plaza between Peelhaven (south) and Lantern Rooftops (north). Run in Studio Edit (execute_luau), re-runnable:
--   return assert(loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/tools/maps/FeatureGym.luau?t=" .. os.clock())))()
-- Origin R = (6000, 200, 5860) (Lantern Rooftops' origin); local x east, z south. Cells 20 wide, walked from south to north,
-- sign at each cell's south-west corner. Gym floor top 2; pits are 3 deep (top -1): a jump gets you out (apex 4.89).
-- Not a course: no Start / Bananas. LightingPreset LANTERN.
local Http = game:GetService("HttpService")
local Kit = assert(loadstring(Http:GetAsync("http://127.0.0.1:34873/tools/maps/Kit.luau?t=" .. os.clock())))()
local FK = assert(loadstring(Http:GetAsync("http://127.0.0.1:34873/tools/maps/FeatureKit.luau?t=" .. os.clock())))()(Kit)
local Config = require(game:GetService("ReplicatedStorage").Shared.Config:Clone())
local part = Kit.part
local hex = Color3.fromHex
local STONE, STONE_MID, AQUA, STUCCO = hex("F7E6C8"), hex("E3C9A2"), hex("56CFC8"), hex("F3D2C1")
local R = Vector3.new(6000, 200, 5860)
local function L(x: number, y: number, z: number): Vector3
	return R + Vector3.new(x, y, z)
end
local FLOOR, PIT = 2, -1

local map, maps, M = Kit.newMap("FeatureGym")
map:SetAttribute("DisplayName", "Peelhaven Training Yard") -- the runners' school: one practice rig per move
map:SetAttribute("LightingPreset", "LANTERN")
local geo, deco = M.Geometry, M.Decor

local function slab(name: string, x0: number, x1: number, z0: number, z1: number, top: number, color: Color3?, thick: number?): BasePart
	local t = thick or 2
	return part({ Name = name, Size = Vector3.new(math.abs(x1 - x0), t, math.abs(z1 - z0)), CFrame = CFrame.new(L((x0 + x1) / 2, top - t / 2, (z0 + z1) / 2)),
		Color = color or STONE, Material = Enum.Material.SmoothPlastic, Variant = "L2_Flagstone" }, geo)
end
local function block(name: string, x0: number, x1: number, z0: number, z1: number, top: number): BasePart
	return part({ Name = name, Size = Vector3.new(x1 - x0, top - PIT, math.abs(z1 - z0)), CFrame = CFrame.new(L((x0 + x1) / 2, (top + PIT) / 2, (z0 + z1) / 2)),
		Color = STUCCO, Material = Enum.Material.SmoothPlastic, Variant = "L2_Stucco" }, geo)
end

-- a cell: floor before / after an optional pit band (z south..north, so zs > zn), water pit, dividers, sign
local function cell(cx: number, zs: number, zn: number, title: string, pit: { number }?)
	local x0, x1 = cx - 10, cx + 10
	if pit then
		slab("Floor", x0, x1, zs, pit[1], FLOOR)
		slab("Floor", x0, x1, pit[2], zn, FLOOR)
		slab("PitWater", x0, x1, pit[1], pit[2], PIT, AQUA)
	else
		slab("Floor", x0, x1, zs, zn, FLOOR)
	end
	for _, x in { x0, x1 } do -- dividers (collidable, waist high)
		part({ Name = "Divider", Size = Vector3.new(1, 4, math.abs(zs - zn)), CFrame = CFrame.new(L(x, FLOOR + 2, (zs + zn) / 2)), Color = STONE_MID,
			Material = Enum.Material.SmoothPlastic, Variant = "L2_StoneFace" }, geo)
	end
	Kit.sign(title, L(cx - 6, 0, 0).X, L(0, FLOOR, 0).Y, L(0, 0, zs - 1.5).Z, deco, Vector3.new(0, 0, 1))
end
local function backstop(cx: number, z: number, h: number)
	part({ Name = "Backstop", Size = Vector3.new(20, h, 1.5), CFrame = CFrame.new(L(cx, FLOOR + h / 2, z)), Color = STONE_MID, Material = Enum.Material.SmoothPlastic }, geo)
end

---------------------------------------------------------------- row A: z -16 .. -46
local A0, A1 = -16, -46
local function cxA(i: number): number
	return -52 + 20 * i
end
-- A0 Crumble: three planks over a 14 pit
do
	local cx = cxA(0)
	cell(cx, A0, A1, "CRUMBLE", { -24, -38 })
	for k = 0, 2 do
		local z = -24 - 14 * (k + 0.5) / 3
		FK.crumble(CFrame.new(L(cx, FLOOR - 0.5, z)), Vector3.new(6, 1, 14 / 3 - 0.2), geo)
	end
end
-- A1 Collapsing bridge: 8 planks over a 24 pit, falling in order behind you
do
	local cx = cxA(1)
	cell(cx, A0, A1, "COLLAPSING BRIDGE", { -19, -43 })
	FK.bridge(L(cx, FLOOR - 0.5, -19), L(cx, FLOOR - 0.5, -43), 8, 6, geo, "GymBridge")
end
-- A2 Tilt raft: 10 x 14 raft, hinge along the run: stay on the centre line or it tips you into the water
do
	local cx = cxA(2)
	cell(cx, A0, A1, "TILT RAFT", { -21, -41 })
	FK.tilt(CFrame.lookAt(L(cx, FLOOR - 1, -31), L(cx, FLOOR - 1, -32)), Vector3.new(10, 1, 16), geo)
end
-- A3 Seesaw: 22 long along the run, hinge across it: walk up, it tips down in front of you
do
	local cx = cxA(3)
	cell(cx, A0, A1, "SEESAW", { -19, -43 })
	FK.tilt(CFrame.lookAt(L(cx, FLOOR - 1, -31), L(cx + 1, FLOOR - 1, -31)), Vector3.new(22, 1, 5), geo, "Seesaw")
end
-- A4 Lily pads: three pads (r 3) over water, keep moving
do
	local cx = cxA(4)
	cell(cx, A0, A1, "LILY PADS", { -19, -43 })
	for k, z in { -24, -31, -38 } do
		FK.lily(L(cx + (if k % 2 == 0 then 3 else -3), FLOOR, z), 3, geo)
	end
end
-- A5 Soft vs Spring: spring pad (fixed) onto a tower (top 14) -> drop onto the mushroom (soft: drop higher, fly higher) -> ledge 20
do
	local cx = cxA(5)
	cell(cx, A0, A1, "SOFT vs SPRING")
	Kit.trampoline(L(cx - 6, FLOOR + 0.7, -21), 85, geo)
	block("Tower", cx - 9.5, cx - 2.5, -26, -34, 14)
	FK.mushroom(L(cx + 3, FLOOR + 1.5, -30), geo)
	block("Ledge", cx - 2, cx + 9.5, -38, -46, 20)
end
-- A6 Updraft: ride the column up, drift north onto the ledge (top 24)
do
	local cx = cxA(6)
	cell(cx, A0, A1, "UPDRAFT")
	FK.updraft(L(cx, FLOOR, -27), 32, 4.5, geo)
	block("Ledge", cx - 9.5, cx + 9.5, -35, -46, 24)
end
-- A7 Gust: a 25 pit (a plain sprint jump falls 3 short); the gust over it blows north and carries you across
do
	local cx = cxA(7)
	cell(cx, A0, A1, "GUST", { -18, -43 })
	FK.gust(CFrame.lookAt(L(cx, FLOOR + 6, -28), L(cx, FLOOR + 6, -29)), Vector3.new(14, 10, 12), geo)
	backstop(cx, -46.75, 8)
end

---------------------------------------------------------------- row B: z -48 .. -90
local B0, B1 = -48, -90
local function cxB(i: number): number
	return -52 + 20 * i
end
-- B0 Boost strip at the lip of a 24 pit: run over it and it skims you across
do
	local cx = cxB(0)
	cell(cx, B0, B1, "BOOST STRIP", { -54, -78 })
	FK.boost(CFrame.lookAt(L(cx, FLOOR, -51.5), L(cx, FLOOR, -52.5)), Vector3.new(6, 1, 4), geo)
	backstop(cx, -90.75, 6)
end
-- B1 Conveyor: a vine walkway over the pit running back toward you: sprint
do
	local cx = cxB(1)
	cell(cx, B0, B1, "CONVEYOR VINE", { -51, -85 })
	FK.conveyor(CFrame.lookAt(L(cx, FLOOR, -68), L(cx, FLOOR, -67)), Vector3.new(6, 1, 34), 14, geo)
end
-- B2 Pendulum logs: a 6-wide plank bridge with two logs swinging across it: time your run
do
	local cx = cxB(2)
	cell(cx, B0, B1, "PENDULUM LOGS", { -51, -87 })
	slab("Bridge", cx - 3, cx + 3, -51, -87, FLOOR, hex("A8683F"))
	for k, z in { -62, -76 } do
		FK.pendulum(CFrame.lookAt(L(cx, FLOOR + 17, z), L(cx, FLOOR + 17, z - 1)), 12, Vector3.new(4.5, 3, 3), true, geo, (k - 1) * 1.05)
	end
end
-- B3 Swing platforms: two platforms swinging along the run over the pit, half a swing apart
do
	local cx = cxB(3)
	cell(cx, B0, B1, "SWING PLATFORMS", { -51, -87 })
	for k, z in { -61.5, -76.5 } do -- amp 20: reach 10.2 from the centre, never over the end floors
		FK.pendulum(CFrame.lookAt(L(cx, FLOOR - 0.5 + 18, z), L(cx + 1, FLOOR - 0.5 + 18, z)), 18, Vector3.new(8, 1, 7), false, geo, (k - 1) * 2.1, 20)
	end
end
-- B4 Timed planks: three planks out of alternating side walls, cascading
do
	local cx = cxB(4)
	cell(cx, B0, B1, "TIMED PLANKS", { -51, -85 })
	block("SideWall", cx - 10, cx - 6, -51, -85, 10) -- the housings the planks slide into
	block("SideWall", cx + 6, cx + 10, -51, -85, 10)
	for k, z in { -57, -67, -77 } do
		local s = if k % 2 == 1 then -1 else 1
		local c = L(cx + s * 3, FLOOR - 0.5, z)
		FK.timed(CFrame.lookAt(c, c - Vector3.new(s, 0, 0)), Vector3.new(5, 1, 6), geo, (k - 1) * 0.7)
	end
end
-- B5 Log rollers: two logs across the pit; their tops pull you back
do
	local cx = cxB(5)
	cell(cx, B0, B1, "LOG ROLLERS", { -51, -85 })
	for _, z in { -59, -74 } do
		FK.roller(CFrame.lookAt(L(cx, FLOOR - 2.5, z), L(cx, FLOOR - 2.5, z + 1)), 14, 2.5, geo) -- LookVector south: pulls you back
	end
end
-- B6 Banana cannon: walk into the breech, it fires you onto the high ledge (top 22)
do
	local cx = cxB(6)
	cell(cx, B0, B1, "BANANA CANNON")
	block("Ledge", cx - 9.5, cx + 9.5, -78, -90, 22)
	FK.cannon(L(cx, FLOOR, -58), L(cx, 22 + 3, -84), geo)
end
-- B7 Geyser: wait for the rumble, stand in it as it erupts, steer onto the ledge (top 26)
do
	local cx = cxB(7)
	cell(cx, B0, B1, "GEYSER")
	FK.geyser(L(cx, FLOOR, -60), 34, geo)
	block("Ledge", cx - 9.5, cx + 9.5, -68, -90, 26)
end

---------------------------------------------------------------- row C: z -92 .. -124
local C0, C1 = -92, -124
-- C0 Slick peel: slide down the glossy run (keeps your speed), jump the 14 pit at its end
do
	local cx = -52
	cell(cx, C0, C1, "SLICK PEEL", { -110, -122 })
	FK.slick(CFrame.new(L(cx, FLOOR + 0.05, -101)), Vector3.new(8, 1, 18), geo)
end
-- C1 Pressure plate + gate: step on the plate, the gate across the lane opens for 6 s
do
	local cx = -32
	cell(cx, C0, C1, "PLATE + GATE")
	FK.plate(L(cx - 5, FLOOR, -97), "GymGate", geo)
	block("LaneWall", cx - 10, cx - 5, -106, -114, 14)
	block("LaneWall", cx + 5, cx + 10, -106, -114, 14)
	FK.gate(CFrame.new(L(cx, FLOOR + 6, -110)), Vector3.new(10, 12, 1.5), "GymGate", geo)
	block("GateBack", cx - 9.5, cx + 9.5, -123, -124, 14)
end

-- C2..C5 (wave 3): quarter pipe, hamster drum, ring run, timed door
do -- Quarter pipe: sprint (or slide) up the curve and it tips you skyward
	local cx = -12
	cell(cx, C0, C1, "QUARTER PIPE")
	FK.quarterPipe(CFrame.lookAlong(L(cx, FLOOR, -108), Vector3.new(0, 0, -1)), 16, 14, geo, 40)
end
do -- Hamster drum: a big rolling drum over the pit; run on top of it
	local cx = 8
	cell(cx, C0, C1, "HAMSTER DRUM", { -98, -118 })
	FK.drum(CFrame.lookAlong(L(cx, FLOOR - 7, -108), Vector3.new(0, 0, 1)), 16, geo)
end
do -- Ring run: spring into the first ring, then through all four in 8 s; the prize banana appears on the far ledge
	local cx = 28
	cell(cx, C0, C1, "RING RUN")
	Kit.trampoline(L(cx, FLOOR + 0.7, -96), 80, geo)
	for k = 1, 4 do
		FK.ringGate(CFrame.lookAlong(L(cx + (if k % 2 == 0 then 4 else -4), FLOOR + 12, -98 - k * 5), Vector3.new(0, 0, -1)), "GymRings", k, 4, 8, geo)
	end
	block("PrizeLedge", cx - 9.5, cx + 9.5, -118, -124, 8)
	FK.golden("GYM_RINGS", L(cx, 8 + 2.5, -121), geo):SetAttribute("RevealBy", "GymRings")
end
do -- Timed door: it opens for a few seconds every 7 s (shared clock)
	local cx = 48
	cell(cx, C0, C1, "TIMED DOOR")
	block("LaneWall", cx - 10, cx - 5, -106, -114, 14)
	block("LaneWall", cx + 5, cx + 10, -106, -114, 14)
	FK.timedDoor(CFrame.new(L(cx, FLOOR + 6, -110)), Vector3.new(10, 12, 1.5), 7, geo)
end

-- C6..C7 (Peel Pops): Phase Fruit through the ghost wall, Rocket Pop over the 34 pit
do
	local cx = 68
	cell(cx, C0, C1, "PHASE FRUIT")
	FK.peelPop(L(cx + 5, FLOOR, -96), "PhaseFruit", geo, Config.PeelPops.Kinds.PhaseFruit.color)
	FK.ghostBlock(CFrame.new(L(cx, FLOOR + 6, -110)), Vector3.new(19, 12, 2), geo)
end
do
	local cx = 88
	cell(cx, C0, C1, "ROCKET POP", { -99, -121 })
	FK.peelPop(L(cx + 5, FLOOR, -95), "RocketPop", geo, Config.PeelPops.Kinds.RocketPop.color)
end

Kit.sign("TRAINING YARD", L(-62, 0, 0).X + 6, L(0, FLOOR, 0).Y, L(0, 0, -13).Z, deco, Vector3.new(0, 0, 1), 9)
slab("Approach", -62, 108, -5, -16, FLOOR) -- the walk-in strip from Peelhaven's side

local tideworks = assert(loadstring(Http:GetAsync("http://127.0.0.1:34873/tools/maps/Tideworks.luau?t=" .. os.clock())))()
tideworks(Kit, FK, map)
local KineticWing = assert(loadstring(Http:GetAsync("http://127.0.0.1:34873/tools/maps/KineticWing.luau?t=" .. os.clock())))()
KineticWing(Kit, FK, map)

---------------------------------------------------------------- checks
for _, d in map:GetDescendants() do
	if d:IsA("BasePart") then
		local p = d.Position - R
		assert(p.Z <= -4 and p.X ^ 2 + p.Y ^ 2 + (p.Z - 140) ^ 2 <= 412 ^ 2, d:GetFullName() .. " is outside the LANTERN zone")
		if d.CanCollide then
			assert(math.min(d.Size.X, d.Size.Y, d.Size.Z) >= 0.7 - 1e-3, d:GetFullName() .. " is a collidable part thinner than 0.7")
		end
	end
end
local tags = {}
for _, t in { "Crumble", "Tilt", "Sink", "SoftBounce", "Updraft", "Gust", "Boost", "Conveyor", "Pendulum", "Timed", "Roller", "Cannon", "Geyser",
	"SlickPeel", "Plate", "Gate", "BouncePad" } do
	local n = 0
	for _, d in map:GetDescendants() do
		if game:GetService("CollectionService"):HasTag(d, t) then
			n += 1
		end
	end
	assert(n > 0, "gym has no " .. t)
	table.insert(tags, t .. "=" .. n)
end
map.Parent = maps
game:GetService("ChangeHistoryService"):SetWaypoint("Build Feature Gym")
return ("FeatureGym built: %d parts, %d instances; %s"):format(Kit.count, #map:GetDescendants(), table.concat(tags, " "))
