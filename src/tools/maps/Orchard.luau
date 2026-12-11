-- Builds Workspace.Maps.PeelPopOrchard: the training stations for Feature Library family G, Peel Pops (temporary power-ups), in the
-- orchard south-west of Peelhaven (Lobby2-local x -360..-200, z 118..178). Each cell: the fruit stand at the north end, then the
-- obstacle that ONLY that pop opens (the plain route is shown failing beside it). Run in Studio Edit, re-runnable:
--   return loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/tools/maps/Orchard.luau?t=" .. os.clock()))()
local Http = game:GetService("HttpService")
local Kit = loadstring(Http:GetAsync("http://127.0.0.1:34873/tools/maps/Kit.luau?t=" .. os.clock()))()
local FK = loadstring(Http:GetAsync("http://127.0.0.1:34873/tools/maps/FeatureKit.luau?t=" .. os.clock()))()(Kit)
local Config = require(game:GetService("ReplicatedStorage").Shared.Config:Clone())
local PP = Config.PeelPops
local part = Kit.part
local hex = Color3.fromHex
local STONE, STONE_MID, AQUA, STUCCO = hex("F7E6C8"), hex("E3C9A2"), hex("56CFC8"), hex("F3D2C1")
local O = Vector3.new(6000, 200, 6000)
local function L(x: number, y: number, z: number): Vector3
	return O + Vector3.new(x, y, z)
end
local FLOOR, PIT = 2, -1
local map, maps, M = Kit.newMap("PeelPopOrchard")
map:SetAttribute("DisplayName", "Peel Pop Orchard")
map:SetAttribute("LightingPreset", "LANTERN")
local geo, deco = M.Geometry, M.Decor

local function slab(name: string, x0: number, x1: number, z0: number, z1: number, top: number, color: Color3?): BasePart
	return part({ Name = name, Size = Vector3.new(math.abs(x1 - x0), 2, math.abs(z1 - z0)), CFrame = CFrame.new(L((x0 + x1) / 2, top - 1, (z0 + z1) / 2)),
		Color = color or STONE, Material = Enum.Material.SmoothPlastic, Variant = "L2_Flagstone" }, geo)
end
local function block(name: string, x0: number, x1: number, z0: number, z1: number, y0: number, top: number): BasePart
	return part({ Name = name, Size = Vector3.new(x1 - x0, top - y0, math.abs(z1 - z0)), CFrame = CFrame.new(L((x0 + x1) / 2, (top + y0) / 2, (z0 + z1) / 2)),
		Color = STUCCO, Material = Enum.Material.SmoothPlastic, Variant = "L2_Stucco" }, geo)
end
local ZN, ZS = 118, 178 -- north (entry, toward Peelhaven) .. south
local function cell(cx: number, title: string, pit: { number }?)
	local x0, x1 = cx - 10, cx + 10
	if pit then
		slab("Floor", x0, x1, ZN, pit[1], FLOOR)
		slab("Floor", x0, x1, pit[2], ZS, FLOOR)
		slab("PitWater", x0, x1, pit[1], pit[2], PIT, AQUA)
	else
		slab("Floor", x0, x1, ZN, ZS, FLOOR)
	end
	for _, x in { x0, x1 } do
		part({ Name = "Divider", Size = Vector3.new(1, 4, ZS - ZN), CFrame = CFrame.new(L(x, FLOOR + 2, (ZN + ZS) / 2)), Color = STONE_MID,
			Material = Enum.Material.SmoothPlastic, Variant = "L2_StoneFace" }, geo)
	end
	Kit.sign(title, L(cx - 6, 0, 0).X, L(0, FLOOR, 0).Y, L(0, 0, ZN + 1.5).Z, deco, Vector3.new(0, 0, -1))
end
local function stand(cx: number, kind: string)
	FK.peelPop(L(cx + 5, FLOOR, ZN + 6), kind, geo, PP.Kinds[kind].color)
end
local function backstop(cx: number, z: number, h: number)
	part({ Name = "Backstop", Size = Vector3.new(20, h, 1.5), CFrame = CFrame.new(L(cx, FLOOR + h / 2, z)), Color = STONE_MID, Material = Enum.Material.SmoothPlastic }, geo)
end
local function cx(i: number): number
	return -350 + 20 * i
end

do -- Zest Rush: a 26 gap; a plain sprint jump (21.8) falls short, Zest Rush (40) clears it
	local c = cx(0)
	cell(c, "ZEST RUSH", { 132, 158 })
	stand(c, "ZestRush")
end
do -- Spring Seed: a ledge 7 up; a plain jump rises 4.9, Spring Seed 7.8
	local c = cx(1)
	cell(c, "SPRING SEED")
	stand(c, "SpringSeed")
	block("Ledge", c - 9.5, c + 9.5, 140, ZS, PIT, FLOOR + 7)
end
do -- Feather Peel: a 34 pit; floaty arcs carry you across
	local c = cx(2)
	cell(c, "FEATHER PEEL", { 130, 164 })
	stand(c, "FeatherPeel")
	backstop(c, ZS - 0.75, 8)
end
do -- Glide Leaf: spring onto the tower, then hold jump and glide over the 36 pit
	local c = cx(3)
	cell(c, "GLIDE LEAF", { 134, 170 })
	stand(c, "GlideLeaf")
	Kit.trampoline(L(c - 5, FLOOR + 0.7, ZN + 6), 90, geo)
	block("Tower", c - 9.5, c + 9.5, 126, 134, PIT, FLOOR + 20)
end
do -- Bubble Shield: up on the tower, walk the narrow beam; fall off and the bubble puts you back
	local c = cx(4)
	cell(c, "BUBBLE SHIELD")
	stand(c, "BubbleShield")
	Kit.trampoline(L(c - 5, FLOOR + 0.7, ZN + 6), 90, geo)
	block("Tower", c - 9.5, c + 9.5, 126, 134, PIT, FLOOR + 20)
	part({ Name = "Beam", Size = Vector3.new(1.2, 1, 32), CFrame = CFrame.new(L(c, FLOOR + 19.5, 150)), Color = hex("A8683F"), Material = Enum.Material.Wood }, geo)
	block("Tower", c - 9.5, c + 9.5, 166, ZS, PIT, FLOOR + 20)
end
do -- Banana Magnet: the golden banana on the slim pillar is out of reach - unless it comes to you
	local c = cx(5)
	cell(c, "BANANA MAGNET")
	stand(c, "BananaMagnet")
	block("Pillar", c - 0.75, c + 0.75, 149.25, 150.75, PIT, FLOOR + 11.5)
	FK.golden("ORCH_MAGNET", L(c, FLOOR + 14, 150), geo) -- jump apex root ~ FLOOR + 9.2: ~5 short of plain reach (6), well inside the magnet (8.5)
end
do -- Mini Zippit: the gap in the wall is 3.2 high: too low even to slide under (3.6), fine when you are small
	local c = cx(6)
	cell(c, "MINI ZIPPIT")
	stand(c, "MiniZippit")
	block("Wall", c - 10, c - 1.2, 148, 150, FLOOR, FLOOR + 12)
	block("Wall", c + 1.2, c + 10, 148, 150, FLOOR, FLOOR + 12)
	block("Lintel", c - 1.2, c + 1.2, 148, 150, FLOOR + 3.2, FLOOR + 12)
end
do -- Big Zippit: cracked crates block the lane: only a Big Zippit smashes through
	local c = cx(7)
	cell(c, "BIG ZIPPIT")
	stand(c, "BigZippit")
	FK.breakWall(CFrame.new(L(c, FLOOR + 5, 150)), Vector3.new(19, 10, 3), geo)
end
Kit.sign("PEEL POP ORCHARD", L(-212, 0, 0).X, L(0, FLOOR, 0).Y, L(0, 0, 114).Z, deco, Vector3.new(1, 0, 0), 9)
slab("Path", -210, -200, 110, ZS, FLOOR)

for _, d in map:GetDescendants() do
	if d:IsA("BasePart") then
		local p = d.Position - O
		assert(p.Magnitude <= 412 and p.X <= -195, d:GetFullName() .. " is outside the orchard box / LANTERN zone")
		if d.CanCollide then
			assert(math.min(d.Size.X, d.Size.Y, d.Size.Z) >= 0.7 - 1e-3, d:GetFullName() .. " is a collidable part thinner than 0.7")
		end
	end
end
map.Parent = maps
game:GetService("ChangeHistoryService"):SetWaypoint("Build Peel Pop Orchard")
return ("PeelPopOrchard built: %d parts"):format(Kit.count)
