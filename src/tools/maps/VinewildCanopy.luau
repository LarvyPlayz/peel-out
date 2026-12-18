-- Run in Edit after syncing Config. The optional loader is for disk validation.
local fetch, C = ...
local offline = fetch ~= nil
if not offline then
	assert(not game:GetService("RunService"):IsRunning(), "Build in Edit mode")
	fetch = function(path)
		local url = "http://127.0.0.1:34873/" .. path .. ".luau?t=" .. os.clock()
		return assert(loadstring(game:GetService("HttpService"):GetAsync(url), path))()
	end
	C = require(game:GetService("ReplicatedStorage").Shared.Config:Clone())
end
local V, CF, hex = Vector3.new, CFrame.new, Color3.fromHex
local spec = {
	id = "VinewildCanopy",
	folder = "vinewild",
	sections = 4,
	title = "Vinewild Canopy",
	prefix = "VW_",
	origin = V(6000, 200, 6750),
	biome = "Vinewild",
	preset = "JUNGLE",
	portal = V(-86, 79, 29),
}
function spec.dress(ctx, Kit, D)
	local L = ctx.L
	local function zone(tag, at, radius)
		local p = D.block(tag, CF(at), V(1, 1, 1), "FFFFFF")
		p.Transparency = 1
		p:SetAttribute("Radius", radius)
		p:AddTag(tag)
	end
	local i = 0
	for _, p in ctx.geo:GetChildren() do
		if p.Name == "GaleBark" then
			p.Color, p.Material, p.MaterialVariant = hex("855338"), Enum.Material.Wood, "L2_Bark"
		elseif p:GetAttribute("Dress") == "Deck" then
			i += 1
			local log = p.Name == "PickerLog" or p.Name == "Rack" or p.Name == "Railhead"
			p.Material = if log then Enum.Material.WoodPlanks else Enum.Material.Grass
			p.MaterialVariant = if log then "L2_Planks" else "L2_Moss"
			p.Color = hex(if log then "B87C49" else "81BE57")
			local size = p.Size
			local ledge = p.CFrame * CF(0, 1, 0)
			D.block("RootShelf", ledge * CF(0, -2.4, 0), V(size.X - 0.8, 1.6, size.Z - 0.8), "76543D", "L2_Bark", Enum.Material.Wood)
			for _, side in { -1, 1 } do
				local corner = ledge * CF(side * (size.X / 2 - 1.5), 0, size.Z / 2 - 1)
				D.put(({ "MossPatch_A", "MossPatch_B", "MossPatch_C" })[i % 3 + 1], corner, 0.74)
				D.put(if side == 1 then "LeafPlant_A" else "LeafPlant_B", corner, 0.55)
				D.put(if side == 1 then "VineDrape_A" else "VineDrape_B", corner * CF(0, -0.2, 1), 0.85)
			end
			if size.X >= 20 then
				local at = ledge * CF(-size.X / 2 + 2, 0, -size.Z / 2 + 2)
				D.put(if i % 2 == 0 then "Tree_A" else "Tree_B", at, 1.1)
				D.lantern(at * CF(2, 7, 1))
				zone(if i % 2 == 0 then "FireflyZone" else "FlutterZone", at.Position + V(3, 4, 3), 9)
			end
		end
	end
	-- The banks surround the three playable HydroWater reaches. Keep the canopy
	-- columns outside the swing envelopes and the rescue mushroom ladders.
	for j = 0, 27 do
		local angle = j * math.pi / 14
		local base = CF(L(178 * math.cos(angle), -12, -33 + 199 * math.sin(angle))) * CFrame.Angles(0, -angle, 0)
		local height = 72 + j % 5 * 12
		D.block("Heartwood", base * CF(0, height / 2, 0), V(15, height, 16), "6D4733", "L2_Bark", Enum.Material.Wood)
		D.put("HR_Trunk", base, 1.35 + j % 3 * 0.2)
		local crown = base * CF(0, height - 3, 0)
		D.put(({ "Tree_A", "Palm_A", "Tree_B", "Palm_B" })[j % 4 + 1], crown, 3.8)
		D.put(if j % 2 == 0 then "VineDrape_A" else "VineDrape_B", crown * CF(-8, 0, 0), 2.2)
		if j % 4 == 1 then
			for k = -1, 1 do
				D.put("FallSheet", crown * CF(-9, 0, k * 4) * CFrame.Angles(0, -math.pi / 2, 0), 2.4)
			end
			zone("FireflyZone", (base * CF(-12, 32, 0)).Position, 15)
		end
	end
	local river = D.block("RiverBasin", CF(L(0, -0.55, -33)), V(324, 0.35, 362), "7FF0E0")
	D.flow(river)
	-- A dark river bed keeps broad stretches of moving water below bloom.
	for _, surface in ctx.map:GetDescendants() do
		if surface == river or (surface.Name == "Water" and surface:IsA("BasePart")) then
			surface.Material, surface.Color = Enum.Material.SmoothPlastic, hex("228E96")
			local flow = surface:FindFirstChild("SkywaterFlow")
			if flow then flow.Transparency = 0.48 end
		end
	end
	Kit.cloudSea(L(0, -86, -35), 30, 290, 26, 52, D.root)
end

local summary = fetch("tools/maps/BuildFlagship")(spec, fetch, C)
if not offline then game:GetService("ChangeHistoryService"):SetWaypoint("Build " .. spec.title) end
return summary
