-- BiomeBoard: one small identical test scene per biome, dressed by BiomeDress, for judging the six looks side by side
-- (docs/art-revamp2/biome-kit-notes.md). Temporary maps workspace.Maps.Board_<Biome>, far from every other map
-- (x 30000, z 30000 + 400 i). Run in Studio Edit; pass "clear" to delete the boards again:
--   return loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/tools/maps/BiomeBoard.luau?t=" .. os.clock()))()
--   return loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/tools/maps/BiomeBoard.luau?t=" .. os.clock()))("clear")
-- Shot (same relative camera for every board): camera at O + (0, 20, 44) looking at O + (0, 7, -6); player on deck D1.
local mode = ...
local Http = game:GetService("HttpService")
local BASE = "http://127.0.0.1:34873/"
local function fetch(path: string): any
	return (loadstring(Http:GetAsync(BASE .. path .. "?t=" .. os.clock()), "=" .. path) :: any)()
end
local Biomes = fetch("tools/maps/Biomes.luau")
local maps = workspace:WaitForChild("Maps")
for _, m in maps:GetChildren() do
	if m.Name:sub(1, 6) == "Board_" then
		m:Destroy()
	end
end
if mode == "clear" then
	return "BiomeBoard: boards removed"
end
local Kit = fetch("tools/maps/Kit.luau")
local dressSrc = Http:GetAsync(BASE .. "tools/maps/BiomeDress.luau?t=" .. os.clock())
local HEROES = {
	Peelhaven = { "Sapling" },
	Vinewild = { "Trunk", "HangingLeaf", "VineCurtain", "RuinArch", "Sapling" },
	Dunewake = { "ShadeSail", "WellTower", "KiteSled", "RockArch", "Sapling" },
	Stormkeep = { "Tower", "Drawbridge", "Portcullis", "Chandelier", "Sapling" },
	Frostpeel = { "Sapling" },
	Flickerweave = { "Sapling" },
}
local SMOOTH = Enum.Material.SmoothPlastic
local GREY = Color3.fromHex("C8C8C8")
local out = {}
for i, key in Biomes.Order do
	local O = Vector3.new(30000, 300, 30000 + 400 * (i - 1))
	local map, _, M = Kit.newMap("Board_" .. key)
	local geo = M.Geometry
	local function box(name: string, c: Vector3, size: Vector3, attrs: { [string]: any }?): BasePart
		local p = Kit.part({ Name = name, Size = size, CFrame = CFrame.new(O + c), Color = GREY, Material = SMOOTH }, geo)
		for k, v in (attrs or {}) :: { [string]: any } do
			p:SetAttribute(k, v)
		end
		return p
	end
	box("Street", Vector3.new(0, -1, 0), Vector3.new(70, 2, 50))
	local h = box("HouseA", Vector3.new(-20, 7, -10), Vector3.new(12, 14, 12), { Dress = "House" })
	Kit.prop({ Name = "RoofSlab", Size = Vector3.new(12, 0.2, 12), CFrame = CFrame.new(O + Vector3.new(-20, 14.1, -10)), Color = GREY, Material = SMOOTH }, h)
	box("TowerBlock", Vector3.new(20, 10, -12), Vector3.new(10, 20, 10))
	box("D1", Vector3.new(0, 7, 0), Vector3.new(14, 2, 14), { Dress = "Deck" })
	box("Pier", Vector3.new(0, 3, 0), Vector3.new(3, 6, 3))
	box("D2", Vector3.new(-2, 5, 18), Vector3.new(12, 2, 12), { Dress = "Deck" })
	box("Pier", Vector3.new(-2, 2, 18), Vector3.new(3, 4, 3))
	box("Rock", Vector3.new(-14, 2.5, 10), Vector3.new(6, 5, 6))
	box("Water", Vector3.new(18, 0.4, 12), Vector3.new(16, 0.8, 12))
	box("Sail", Vector3.new(-20, 18, -2), Vector3.new(9, 0.3, 6))
	Kit.wjWall(CFrame.new(O + Vector3.new(10, 5, -14)), Vector3.new(10, 10, 2), geo)
	Kit.trampoline(O + Vector3.new(-4, 8.7, 3), 60, geo)
	Kit.banana(1, O + Vector3.new(3, 10.5, 0), M.Bananas)
	Kit.start(O + Vector3.new(-2, 6, 18), map, Vector3.new(0, 0, -1))
	-- hero markers in a row behind the scene (chandelier hangs at 16)
	local list = HEROES[key]
	for j, name in list do
		local x = -30 + (j - 0.5) * 60 / #list
		local y = if name == "Chandelier" then 16 else 0
		local mk = Kit.part({ Name = "Hero_" .. name, Size = Vector3.new(2, 2, 2), CFrame = CFrame.new(O + Vector3.new(x, y + 1, -26)), Transparency = 1,
			CanCollide = false, CanQuery = false, CanTouch = false }, geo)
		mk:SetAttribute("Scale", if #list > 1 then 0.8 else 1.2)
	end
	map:SetAttribute("Biome", key)
	map:SetAttribute("LightingPreset", (Biomes :: any)[key].preset)
	map:SetAttribute("DisplayName", "Biome board: " .. key)
	map.Parent = maps
	local line = (loadstring(dressSrc, "=BiomeDress") :: any)(map)
	table.insert(out, line)
	task.wait()
end
return table.concat(out, "\n")
