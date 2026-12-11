-- Builds Workspace.Maps.FeatureGymWest: teach stations for Feature Library wave 2 (docs/art-revamp2/feature-library.md), west of
-- Peelhaven (Lobby2-local x -400..-220, z -60..60; Lobby2's west edge is x -167). Run in Studio Edit, re-runnable:
--   return loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/tools/maps/FeatureGym2.luau?t=" .. os.clock()))()
-- Origin O = Lobby2's (6000, 200, 6000); local x east, z south. Two rows of 9 cells (20 wide, 58 deep), walked south -> north,
-- sign at each cell's south edge. Floor top 2, pits 3 deep (top -1). LightingPreset LANTERN (inside the 420 zone).
local Http = game:GetService("HttpService")
local Kit = loadstring(Http:GetAsync("http://127.0.0.1:34873/tools/maps/Kit.luau?t=" .. os.clock()))()
local FK = loadstring(Http:GetAsync("http://127.0.0.1:34873/tools/maps/FeatureKit.luau?t=" .. os.clock()))()(Kit)
local part = Kit.part
local hex = Color3.fromHex
local STONE, STONE_MID, AQUA, STUCCO = hex("F7E6C8"), hex("E3C9A2"), hex("56CFC8"), hex("F3D2C1")
local O = Vector3.new(6000, 200, 6000)
local function L(x: number, y: number, z: number): Vector3
	return O + Vector3.new(x, y, z)
end
local FLOOR, PIT = 2, -1
local N = Vector3.new(0, 0, -1)

local map, maps, M = Kit.newMap("FeatureGymWest")
map:SetAttribute("DisplayName", "West Training Yard")
map:SetAttribute("LightingPreset", "LANTERN")
local geo, deco = M.Geometry, M.Decor

local function slab(name: string, x0: number, x1: number, z0: number, z1: number, top: number, color: Color3?): BasePart
	return part({ Name = name, Size = Vector3.new(math.abs(x1 - x0), 2, math.abs(z1 - z0)), CFrame = CFrame.new(L((x0 + x1) / 2, top - 1, (z0 + z1) / 2)),
		Color = color or STONE, Material = Enum.Material.SmoothPlastic, Variant = "L2_Flagstone" }, geo)
end
local function block(name: string, x0: number, x1: number, z0: number, z1: number, top: number): BasePart
	return part({ Name = name, Size = Vector3.new(x1 - x0, top - PIT, math.abs(z1 - z0)), CFrame = CFrame.new(L((x0 + x1) / 2, (top + PIT) / 2, (z0 + z1) / 2)),
		Color = STUCCO, Material = Enum.Material.SmoothPlastic, Variant = "L2_Stucco" }, geo)
end
local function cell(cx: number, zs: number, zn: number, title: string, pit: { number }?)
	local x0, x1 = cx - 10, cx + 10
	if pit then
		slab("Floor", x0, x1, zs, pit[1], FLOOR)
		slab("Floor", x0, x1, pit[2], zn, FLOOR)
		slab("PitWater", x0, x1, pit[1], pit[2], PIT, AQUA)
	else
		slab("Floor", x0, x1, zs, zn, FLOOR)
	end
	for _, x in { x0, x1 } do
		part({ Name = "Divider", Size = Vector3.new(1, 4, math.abs(zs - zn)), CFrame = CFrame.new(L(x, FLOOR + 2, (zs + zn) / 2)), Color = STONE_MID,
			Material = Enum.Material.SmoothPlastic, Variant = "L2_StoneFace" }, geo)
	end
	Kit.sign(title, L(cx - 6, 0, 0).X, L(0, FLOOR, 0).Y, L(0, 0, zs - 1.5).Z, deco, Vector3.new(0, 0, 1))
end
local function backstop(cx: number, z: number, h: number)
	part({ Name = "Backstop", Size = Vector3.new(20, h, 1.5), CFrame = CFrame.new(L(cx, FLOOR + h / 2, z)), Color = STONE_MID, Material = Enum.Material.SmoothPlastic }, geo)
end
local function top(cx: number, z: number, y: number?): CFrame -- a surface centre at floor height, facing north
	return CFrame.lookAlong(L(cx, y or FLOOR, z), N)
end
local function cx(i: number): number
	return -390 + 20 * i
end

---------------------------------------------------------------- row 1: z 0 .. -58
local S1, N1 = 0, -58
do -- Honey: run through it, then a 12 gap: from honey you only just make it, from the floor easily
	local c = cx(0)
	cell(c, S1, N1, "STICKY HONEY", { -36, -48 })
	FK.honey(top(c, -21, FLOOR + 0.05), Vector3.new(18, 1, 26), geo)
end
do -- Mud: heavy, and it eats your jump: the 3.5 step can only be jumped from clean ground
	local c = cx(1)
	cell(c, S1, N1, "MUD")
	FK.mud(top(c, -21, FLOOR + 0.05), Vector3.new(18, 1, 22), geo)
	block("Step", c - 9.5, c + 9.5, -36, -58, FLOOR + 3.5)
end
do -- Rubber wall: run north into the angled wall and it throws you sideways
	local c = cx(2)
	cell(c, S1, N1, "RUBBER WALL")
	FK.rubberWall(CFrame.new(L(c, FLOOR + 4, -32)) * CFrame.Angles(0, math.rad(35), 0), Vector3.new(16, 8, 1.5), geo)
end
do -- Pinball bumpers: a triangle of posts
	local c = cx(3)
	cell(c, S1, N1, "BUMPERS")
	for _, p in { { 0, -22 }, { -5, -32 }, { 5, -32 }, { 0, -42 } } do
		FK.bumper(L(c + p[1], FLOOR, p[2]), geo)
	end
end
do -- Water skim: the boost strip gets you over 34: skim across; sprinting alone (30) sinks you
	local c = cx(4)
	cell(c, S1, N1, "WATER SKIM", { -12, -50 })
	FK.boost(top(c, -8), Vector3.new(6, 1, 4), geo)
	FK.skim(top(c, -31), Vector3.new(18, 1, 38), geo)
end
do -- Fading clouds: keep moving, each one thins out under you
	local c = cx(5)
	cell(c, S1, N1, "FADING CLOUDS", { -12, -50 })
	for k = 0, 3 do
		FK.cloud(L(c + (if k % 2 == 0 then -3 else 3), FLOOR, -16 - k * 9.5), 7, geo)
	end
end
do -- Bubbles: each pops a moment after you land and hops you up to the next, higher one
	local c = cx(6)
	cell(c, S1, N1, "BUBBLES", { -12, -50 })
	for k = 0, 3 do
		FK.bubble(L(c, FLOOR + k * 3, -17 - k * 8), 3, geo)
	end
	block("Ledge", c - 9.5, c + 9.5, -50, -58, FLOOR + 12)
end
do -- Rhythm blocks: alternate blocks swap on the beat (blink = about to vanish)
	local c = cx(7)
	cell(c, S1, N1, "RHYTHM BLOCKS", { -12, -50 })
	for k = 0, 5 do
		FK.phase(top(c, -15 - k * 6.4), Vector3.new(5, 2, 4.4), k % 2, geo)
	end
end
do -- Colour switch: every jump flips which colour is solid; they alternate, so jump block to block
	local c = cx(8)
	cell(c, S1, N1, "COLOUR SWITCH", { -12, -50 })
	for k = 0, 5 do
		FK.switch(top(c, -15 - k * 6.4), Vector3.new(5, 2, 4.4), if k % 2 == 0 then "B" else "A", geo)
	end
end

---------------------------------------------------------------- row 2: z 60 .. 2
local S2, N2 = 60, 0
do -- Lift: ride it up to the ledge (top 20)
	local c = cx(0)
	cell(c, S2, N2, "LIFT")
	FK.lift(top(c, 34), Vector3.new(8, 1, 8), 18, geo)
	block("Ledge", c - 9.5, c + 9.5, 2, 26, FLOOR + 18)
end
do -- Drifting leaf: hop on as it passes and ride it over the water
	local c = cx(1)
	cell(c, S2, N2, "DRIFTING LEAF", { 54, 8 })
	FK.drift(top(c, 48), Vector3.new(8, 1, 8), Vector3.new(0, 0, -34), geo, 7)
end
do -- Airship deck: a bigger deck that rises as it crosses
	local c = cx(2)
	cell(c, S2, N2, "AIRSHIP DECK", { 54, 8 })
	FK.drift(top(c, 48), Vector3.new(12, 1, 10), Vector3.new(0, 6, -30), geo, 9, true)
	block("Ledge", c - 9.5, c + 9.5, 2, 8, FLOOR + 6)
end
do -- Water current: wade in and it carries you north (walking against it is slow)
	local c = cx(3)
	cell(c, S2, N2, "WATER CURRENT")
	FK.current(CFrame.lookAlong(L(c, FLOOR + 3, 31), N), Vector3.new(14, 6, 40), geo)
end
do -- Waterfall: the spring under the fall gets pushed back down; the one beside it reaches the ledge (top 16)
	local c = cx(4)
	cell(c, S2, N2, "WATERFALL")
	block("Ledge", c - 9.5, c + 9.5, 2, 20, FLOOR + 16)
	Kit.trampoline(L(c - 4, FLOOR + 0.7, 30), 95, geo)
	Kit.trampoline(L(c + 5, FLOOR + 0.7, 30), 95, geo)
	FK.waterfall(CFrame.lookAlong(L(c - 4, FLOOR + 14, 26), Vector3.new(0, 0, 1)), Vector3.new(8, 24, 4), geo)
end
do -- Low gravity: the 34 pit is too long for a jump, but inside the lavender zone you float across
	local c = cx(5)
	cell(c, S2, N2, "LOW GRAVITY", { 50, 12 })
	FK.lowgrav(CFrame.new(L(c, FLOOR + 10, 31)), Vector3.new(18, 20, 38), geo)
	backstop(c, 1.25, 8)
end
do -- Banana-peel slips: run over them for a skid
	local c = cx(6)
	cell(c, S2, N2, "PEEL SLIP")
	FK.slip(top(c, 36, FLOOR + 0.05), Vector3.new(10, 1, 6), geo)
end
do -- Pole vault: sprint into the pole and you vault the hedge (top 11)
	local c = cx(7)
	cell(c, S2, N2, "POLE VAULT")
	FK.vault(L(c, FLOOR, 42), N, geo)
	block("Hedge", c - 9.5, c + 9.5, 30, 34, FLOOR + 9)
end
do -- Balloons: grab them and float up, steer north onto the ledge (top 30), jump to let go
	local c = cx(8)
	cell(c, S2, N2, "BALLOONS")
	FK.balloon(L(c, FLOOR + 1, 40), geo)
	block("Ledge", c - 9.5, c + 9.5, 2, 24, FLOOR + 28)
end

---------------------------------------------------------------- row 3 (wave 3): z 118 .. 60, cells x -380..-220 (the LANTERN zone)
local S3, N3 = 118, 60
local function cx3(i: number): number
	return -370 + 20 * i
end
do -- Flip panels: they wobble, then turn over; cross between flips
	local c = cx3(0)
	cell(c, S3, N3, "FLIP PANELS", { 110, 68 })
	for k = 0, 3 do
		FK.flip(CFrame.new(L(c, FLOOR, 104 - k * 10)), Vector3.new(8, 1, 8), geo, k * 0.4)
	end
end
do -- Ferris wheel: board a gondola at the bottom, step off at the top onto the ledge (top 26)
	local c = cx3(1)
	cell(c, S3, N3, "FERRIS WHEEL")
	FK.ferris(CFrame.lookAlong(L(c, FLOOR + 17, 92), Vector3.new(1, 0, 0)), 12, 6, 6, geo, 26)
	block("Ledge", c - 9.5, c + 9.5, 60, 74, FLOOR + 26)
end
do -- Rope bridge over the pit, then a wall with a secret way through (walk into the cracked panel)
	local c = cx3(2)
	cell(c, S3, N3, "ROPE BRIDGE + SECRET WALL", { 110, 76 })
	FK.ropeBridge(L(c, FLOOR, 110), L(c, FLOOR, 76), 9, 5, geo)
	block("Wall", c - 9.5, c - 2.5, 66, 68, FLOOR + 10)
	block("Wall", c + 2.5, c + 9.5, 66, 68, FLOOR + 10)
	FK.secretWall(CFrame.new(L(c, FLOOR + 5, 67)), Vector3.new(5, 10, 2), geo)
end
do -- Leaf boat: step into the boat, it rides the stream north (jump to bail out)
	local c = cx3(3)
	cell(c, S3, N3, "LEAF BOAT RIDE")
	FK.cart({ L(c, FLOOR, 110), L(c, FLOOR, 96), L(c + 4, FLOOR, 84), L(c, FLOOR, 66) }, geo, true)
end
do -- Portal pipe up to the ledge (top 16), slide tunnel back down
	local c = cx3(4)
	cell(c, S3, N3, "PIPE + SLIDE TUNNEL")
	block("Ledge", c - 9.5, c + 9.5, 60, 72, FLOOR + 16)
	FK.pipe({ L(c - 5, FLOOR, 110), L(c - 5, FLOOR + 16, 80), L(c - 5, FLOOR + 16, 68) }, geo)
	FK.slideTunnel(L(c + 5, FLOOR + 16, 72), L(c + 5, FLOOR, 104), 5, 4, geo)
end
do -- Boulder chase: boulders roll down the lane toward you; dodge into the side bays
	local c = cx3(5)
	cell(c, S3, N3, "BOULDER CHASE")
	FK.boulder(L(c, FLOOR + 4, 64), 4, Vector3.new(0, 0, 50), geo, 0)
	FK.boulder(L(c, FLOOR + 4, 64), 4, Vector3.new(0, 0, 50), geo, 3.5)
	for _, z in { 98, 82 } do
		block("Bay", c - 9.5, c - 6, z - 3, z + 3, FLOOR + 6)
	end
end
do -- Slingshot (left) and catapult (right): two launchers, two ledges
	local c = cx3(6)
	cell(c, S3, N3, "SLINGSHOT + CATAPULT")
	block("Ledge", c - 9.5, c + 9.5, 60, 70, FLOOR + 20)
	FK.slingshot(L(c - 5, FLOOR, 104), L(c - 5, FLOOR + 20 + 3, 64), geo)
	FK.catapult(L(c + 5, FLOOR, 104), L(c + 5, FLOOR + 20 + 3, 64), geo)
end
do -- Key + secret door: grab the key on the platform, the teal-locked door opens for good
	local c = cx3(7)
	cell(c, S3, N3, "KEY + KEY DOOR")
	block("KeyPlinth", c - 9.5, c - 4.5, 100, 108, FLOOR + 4)
	FK.key(L(c - 7, FLOOR + 4, 104), "GymKey", geo)
	block("Wall", c - 9.5, c - 4, 80, 82, FLOOR + 12)
	block("Wall", c + 4, c + 9.5, 80, 82, FLOOR + 12)
	FK.keyDoor(CFrame.new(L(c, FLOOR + 6, 81)), Vector3.new(8, 12, 1.5), "GymKey", geo)
end

Kit.sign("WEST TRAINING YARD", L(-216, 0, 0).X, L(0, FLOOR, 0).Y, L(0, 0, 4).Z, deco, Vector3.new(1, 0, 0), 9)
slab("Approach", -220, -200, -58, 118, FLOOR) -- the walk-in strip from Peelhaven's west side
slab("Path", -200, -168, -4, 4, FLOOR) -- joins Lobby2's west rim

for _, d in map:GetDescendants() do
	if d:IsA("BasePart") then
		local p = d.Position - O
		assert(p.Magnitude <= 412 and p.X <= -167, d:GetFullName() .. " is outside the gym box / LANTERN zone")
		if d.CanCollide then
			assert(math.min(d.Size.X, d.Size.Y, d.Size.Z) >= 0.7 - 1e-3, d:GetFullName() .. " is a collidable part thinner than 0.7")
		end
	end
end
map.Parent = maps
game:GetService("ChangeHistoryService"):SetWaypoint("Build Feature Gym West")
return ("FeatureGymWest built: %d parts, %d instances"):format(Kit.count, #map:GetDescendants())
