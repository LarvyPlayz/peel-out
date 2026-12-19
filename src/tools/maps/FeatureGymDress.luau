-- Run after the gym, west yard and orchard builders. Only replace our visual folder.
assert(not game:GetService("RunService"):IsRunning(), "Dress in Edit mode")
local function chunk(name)
	local url = "http://127.0.0.1:34873/tools/maps/" .. name .. ".luau?t=" .. os.clock()
	return assert(loadstring(game:GetService("HttpService"):GetAsync(url), name))
end
local Kit = chunk("Kit")()
local factory = chunk("LanternDress")()
local features = chunk("KiteRunDress")
local maps = assert(workspace:FindFirstChild("Maps"))
local budget, targets = { left = 20 }, {}
for _, name in { "FeatureGym", "FeatureGymWest", "PeelPopOrchard" } do
	local map = maps:FindFirstChild(name)
	if not map then continue end
	local old = map:FindFirstChild("Dress")
	if old then old:Destroy() end
	for _, item in map:GetDescendants() do
		if item:IsA("Light") then
			budget.left -= 1
		end
	end
	table.insert(targets, map)
end
local CF, V, hex = CFrame.new, Vector3.new, Color3.fromHex
local function style(p, variant, material, color)
	p.Material, p.MaterialVariant, p.Color = material, "L2_" .. variant, hex(color)
end
local function dress(map)
	local original = map:GetDescendants()
	local locked = {}
	for _, p in original do
		if p:IsA("BasePart") and p.CanCollide then locked[p] = { p.CFrame, p.Size } end
	end
	if game:GetService("ReplicatedStorage"):FindFirstChild("Assets") then features(map) end
	local D = factory(Kit, map, budget)
	local gardens, count = {}, 0
	for _, p in original do
		if not p:IsA("BasePart") or p:IsA("MeshPart") then continue end
		local n, size, cf = p.Name, p.Size, p.CFrame
		if n == "PoolBed" then
			-- An opaque stone underside shields the lower stations from the water above.
			style(p, "StoneFace", Enum.Material.Slate, "719DA8")
		elseif n == "PitWater" or p:HasTag("TrainingPool") or p:HasTag("WaterFlow") then
			D.flow(p)
		elseif n == "Divider" or n == "Kerb" then
			style(p, "StoneFace", Enum.Material.Slate, "DCBDA0")
			D.block(
				"KerbCap",
				cf * CF(0, size.Y / 2 - 0.1, 0),
				V(size.X + 0.14, 0.23, size.Z),
				"FFF0D3",
				"L2_Flagstone",
				Enum.Material.Slate
			)
			-- Adjacent stations can share a divider. Plant only one end per location.
			local at = cf * CF(0, size.Y / 2, size.Z / 2 - 2)
			local key = tostring(at.Position)
			if gardens[key] then continue end
			gardens[key], count = true, count + 1
			D.put(if count % 2 == 0 then "Bush_A" else "Bush_B", at, 0.43)
			D.put("FlowerBed", at * CF(0, 0, -2), 0.38)
			if count % 4 == 1 then
				D.put(if count % 8 == 1 then "Tree_A" else "Tree_B", at * CF(0, 0, -5), 0.52)
				Kit.banner(at.Position, hex("F2785C"), D.root)
				D.put("Bunting", at * CF(0, 9, -6) * CFrame.Angles(0, math.pi / 2, 0), 0.62)
				D.put("KR_LampBracket", at * CF(0, 6, 0), 0.7)
				D.lantern(at * CF(0, 5, 1.5))
			end
		elseif
			p.CanCollide
			and p.Transparency < 1
			and (p.Parent == map.Geometry or p:FindFirstAncestor("KineticWing") or p:FindFirstAncestor("Tideworks"))
		then
			if n == "Body" or p.Material == Enum.Material.Neon or p:IsA("TrussPart") or p:HasTag("BouncePad") then continue end
			if size.Y >= 6 and math.max(size.X, size.Z) >= 5 then
				style(p, "Stucco", Enum.Material.Plaster, "F3D2C1")
				if not p:FindFirstAncestor("Tideworks") then D.tower(cf, size) end
			elseif size.X >= 3 and size.Z >= 3 then
				if n:find("Walk") or n == "Lookout" or n == "RunUp" or n == "Approach" then
					style(p, "Planks", Enum.Material.WoodPlanks, "BC8053")
				else
					style(p, "Flagstone", Enum.Material.Slate, "F7E6C8")
				end
			end
		end
	end
	for p, old in locked do
		assert(p.CanCollide and p.CFrame == old[1] and p.Size == old[2], p:GetFullName())
	end
end
for _, map in targets do
	dress(map)
end
game:GetService("ChangeHistoryService"):SetWaypoint("Dress training yards")
return ("Dressed %d training maps"):format(#targets)
