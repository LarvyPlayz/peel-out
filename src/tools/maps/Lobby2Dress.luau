-- Studio Edit, after Lobby2.luau and asset normalization. Re-run after each build.
-- return loadstring(game.HttpService:GetAsync("http://127.0.0.1:34873/tools/maps/Lobby2Dress.luau?t=" .. os.clock()))()
assert(not game:GetService("RunService"):IsRunning(), "Run the dresser in Edit")
local CollectionService = game:GetService("CollectionService")
local assets = game:GetService("ReplicatedStorage"):FindFirstChild("Assets")
local maps = workspace:FindFirstChild("Maps")
local lobby = assert(maps and maps:FindFirstChild("Lobby2"), "Build Lobby2 first")
local V, CF, hex = Vector3.new, CFrame.new, Color3.fromHex
local O = V(6000, 200, 6000)
local function yaw(a)
	return CFrame.Angles(0, math.rad(a), 0)
end
local function at(x, y, z, a)
	return CF(O + V(x, y, z)) * yaw(a or 0)
end

-- Compute live collision checksum from the builder so layout expansions update cleanly.
local LOCK_TAGS = { "BouncePad", "MonkeyBar", "GrapplePoint", "IceSurface", "StickyWall", "BananaSpin", "LaunchHoop" }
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
				local p, s = d.CFrame.Position - O, d.Size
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

local before, count = collisionChecksum(lobby)
print(("Lobby2Dress baseline checksum: %d / %d"):format(before, count))
local old = lobby:FindFirstChild("Dress")
if old then
	-- Restore only proxies we covered. A kit piece can disappear between imports.
	for _, ref in old:GetChildren() do
		if ref:IsA("ObjectValue") and ref.Value and ref.Value:IsA("BasePart") and ref.Value:IsDescendantOf(lobby) then
			ref.Value.Transparency = ref:GetAttribute("Original")
			local origShadow = ref:GetAttribute("OriginalCastShadow")
			if origShadow ~= nil then
				ref.Value.CastShadow = origShadow
			end
		end
	end
	old:Destroy()
end
local original = lobby:GetDescendants()
local function folder(name, parent)
	local f = Instance.new("Folder")
	f.Name, f.Parent = name, parent
	return f
end
local dress = folder("Dress", lobby)
local town, tree, rim = folder("Village", dress), folder("Heartroot", dress), folder("Skyline", dress)
local portals = folder("Portals", dress)
local missing, lights, placed = {}, 0, 0
for _, p in original do
	if p:IsA("PointLight") then lights += 1 end
end

local function flow(p, faces)
	p.MaterialVariant, p.Material, p.Color = "", Enum.Material.Neon, hex("7FF0E0")
	for _, d in p:GetChildren() do
		if d:IsA("Texture") and d.Name == "SkywaterFlow" then d:Destroy() end
	end
	for _, face in faces do
		local t = Instance.new("Texture")
		t.Name, t.Texture = "SkywaterFlow", "rbxassetid://87656556250953"
		t.Face, t.Color3 = face, hex("BFFAF0")
		t.StudsPerTileU, t.StudsPerTileV = 12, 12
		t.Parent = p
	end
	p:AddTag("WaterFlow")
end
local top = { Enum.NormalId.Top }
local vertical = { Enum.NormalId.Front, Enum.NormalId.Back }

local function put(name, cf, parent, scale)
	local src = assets and assets:FindFirstChild(name)
	if not (src and src:IsA("Model") and src:FindFirstChildWhichIsA("MeshPart", true)) then
		if not missing[name] then warn("Lobby2Dress missing " .. name) end
		missing[name] = true
		return nil
	end
	local m = src:Clone()
	if scale then m:ScaleTo(m:GetScale() * scale) end
	m:PivotTo(cf)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			if string.find(p.Name, "__Water") then
				flow(p, if name == "L2_HR_Cascade" then { top[1], vertical[1], vertical[2] } else vertical)
			end
		elseif p:IsA("PointLight") then
			p:Destroy()
		end
	end
	m.Parent = parent or town
	placed += 1
	return m
end

local function sway(m, angle)
	if m then
		m:SetAttribute("AngleDeg", angle or 5)
		m:SetAttribute("Period", 3.8)
		m:AddTag("Sway")
	end
end
local function pod(name, cf, parent, scale, lit)
	local m = put(name, cf, parent, scale)
	if not m then return end
	sway(m, 4)
	m:AddTag("GlowBreathe")
	local glass = m:FindFirstChild(name .. "__Glow", true) or m:FindFirstChildWhichIsA("BasePart", true)
	if lit and glass and lights < 20 then
		local light = Instance.new("PointLight")
		light.Shadows, light.Range, light.Brightness = false, 17, 1.3
		light.Color, light.Parent = hex("FFC79A"), glass
		lights += 1
	end
end

-- lantern-hooks.json, in the local frame of each normalized shell.
local hooks = {
	L2_LanternPost = { { 1.775, 10.285, 0, 0.85 } },
	L2_GrandGate = { { 0, 20.847, 0, 1.2 } },
	L2_SmallGate = { { 0, 12.732, 0, 0.8 } },
	L2_House_A = { { 1.1, 6.1, 11.25, 0.45 }, { -8.7, 7.7, 11.55, 0.45 } },
	L2_House_B = { { 5, 6.9, 10.95, 0.6 }, { 8, 8.6, -10.95, 0.6 }, { -12.95, 8.6, -6, 0.6 } },
	L2_House_C = { { -7.2, 7.7, 10.95, 0.6 }, { 7.2, 7.7, 10.95, 0.6 }, { 8, 7.5, -10.95, 0.6 } },
	L2_YardTower = { { 2.4, 6.7, 10.95, 0.6 }, { 6.25, 28.1, 6.25, 0.75 } },
}
local function shell(name, cf, parent, scale)
	local m = put(name, cf, parent, scale)
	if m then
		for i, hook in hooks[name] or {} do
			local s = scale or 1
			pod("L2_HangingPod", cf * CF(V(hook[1], hook[2], hook[3]) * s), parent, hook[4] * s, i == 1)
		end
	end
	return m
end

local function cover(p, fitted)
	if not fitted or p.Transparency == 1 then return end
	local ref = Instance.new("ObjectValue")
	ref.Name, ref.Value = "Covered", p
	ref:SetAttribute("Original", p.Transparency)
	ref:SetAttribute("OriginalCastShadow", p.CastShadow)
	ref.Parent = dress
	p.Transparency = 1
	p.CastShadow = false -- prevent invisible greybox proxies from casting dark box shadows
end
local function part(name, cf, size, parent)
	local p = Instance.new("Part")
	p.Name, p.CFrame, p.Size = name, cf, size
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.CastShadow, p.Parent = false, parent
	return p
end
local function waterSurface(p)
	-- The animated texture and tag live on a new surface, never on a collider.
	local skin = part("Skywater", p.CFrame * CF(0, p.Size.Y / 2 + 0.018, 0), V(p.Size.X, 0.03, p.Size.Z), town)
	flow(skin, top)
	skin.Transparency = 0.22
end

-- The root halls share a datum. The deck, hut and crown have their own pivots.
local rootA = put("L2_HR_RootHall_A", CF(O), tree)
local rootB = put("L2_HR_RootHall_B", CF(O), tree)
local covered = {
	Trunk = put("L2_HR_Trunk", CF(O), tree),
	RootStair = put("L2_HR_Stair", CF(O), tree),
	Cascade = put("L2_HR_Cascade", CF(O), tree),
	Deck = put("L2_HR_Deck", at(0, 26, 0), tree),
	TreehouseHut = put("L2_HR_Hut", at(10.124, 26, -12.0654, -40), tree),
}
local crown = put("L2_HR_Peel", at(1, 43, 0), tree)
if crown then crown:AddTag("GlowBreathe") end
-- Prevent dark boxy shadow artifacts above the Heartroot root arch from deck/hut/portal proxy geometry
for _, m in { rootA, rootB, covered.Deck, covered.TreehouseHut, covered.PortalSheet_Courses } do
	if m then
		for _, dp in m:GetDescendants() do
			if dp:IsA("BasePart") then dp.CastShadow = false end
		end
	end
end
for _, p in original do
	if p:IsA("BasePart") and (p.Name == "VaultBoss" or p.Name:match("^Deck_") or p.Name == "TrunkCollar") then
		p.CastShadow = false
	end
end
-- heartroot-dress.json hangers, in order. All 22 yaw values are zero.
local hangers = {
	{ "L2_HR_BananaBunch", at(6.8, 41.88, 20.92, 0), "peel" },
	{ "L2_HR_BananaBunch", at(15.25, 44.4, 23.48, 0), "peel" },
	{ "L2_HR_BananaBunch", at(-25.7, 31.79, 17.33, 0), "peel" },
	{ "L2_HR_BananaBunch", at(-33.53, 31.69, 15.64, 0), "peel" },
	{ "L2_HangingPod", at(17.32, 40.94, 10, 0), "peel" },
	{ "L2_HangingPod", at(22.52, 36, 13, 0), "peel" },
	{ "L2_HangingPod", at(30.31, 31.77, 17.5, 0), "peel" },
	{ "L2_HangingPod", at(-20, 12.5, 6, 0), "root" },
	{ "L2_HangingPod", at(-12, 17.14, 22, 0), "root" },
	{ "L2_HangingPod", at(-8, 20.01, -6, 0), "root" },
	{ "L2_HangingPod", at(0, 19.89, -8, 0), "root" },
	{ "L2_HangingPod", at(10, 17.16, 30, 0), "root" },
	{ "L2_HangingPod", at(18, 13.93, 18, 0), "root" },
	{ "L2_HangingPod", at(20, 17.96, 30, 0), "root" },
	{ "L2_HangingPod", at(26, 10.04, 8, 0), "root" },
	{ "L2_HR_BananaBunch", at(20.92, 58.14, -6.8, 0), "peel" },
	{ "L2_HR_BananaBunch", at(-20.92, 57.64, -6.8, 0), "peel" },
	{ "L2_HangingPod", at(0, 59.2, -32, 0), "peel" },
	{ "L2_HangingPod", at(29.44, 58.61, -17, 0), "peel" },
	{ "L2_HangingPod", at(-9.3, 22.9, -16.11, 0), "deck" },
	{ "L2_HangingPod", at(9.3, 22.9, -16.11, 0), "deck" },
	{ "L2_HangingPod", at(16.72, 22.9, -8.15, 0), "deck" },
}
for _, row in hangers do
	local mount = row[3]
	if (mount == "peel" and crown) or (mount == "deck" and covered.Deck) or (mount == "root" and rootA and rootB) then
		if row[1] == "L2_HR_BananaBunch" then
			sway(put(row[1], row[2], tree), 3)
		else
			pod(row[1], row[2], tree, 1, mount == "root")
		end
	end
end
-- The JSON only specifies single pods. Extra clusters meet the underside of
-- L2_HR_Peel__PeelInner at these two measured rear canopy points.
if crown then
	pod("L2_HR_PodCluster", at(-32, 52.38, -24), tree, 1, false)
	pod("L2_HR_PodCluster", at(32, 51.98, -24), tree, 1, false)
end

covered.SpawnStair = put("L2_StairArc", at(0, 0, 56))
covered.GateStep = put("L2_GateSteps", at(0, 0, -56.5))
covered.GrandGate = shell("L2_GrandGate", at(0, 4, -72), town)
covered.PortalSheet_Courses = put("L2_PortalSwirl_Grand", at(0, 5.2, -72))
covered.GrappleCrane = put("L2_CraneArm", at(-42, 0, -30, -53.1301))
covered.House_E1 = shell("L2_House_A", at(55, 0, -26, -90), town)
covered.House_E2 = shell("L2_House_B", at(59, 0, 1, -90), town)
covered.House_E3 = shell("L2_House_C", at(53, 0, 27, -90), town)
covered.YardTower = shell("L2_YardTower", at(-57, 0, -25, 90), town)
covered.MarketStall = put("L2_MarketStall", at(43, 0, 44, -90))
local workshops = { W1 = put("L2_Workshop_B", at(126, 2, -60.75)), W2 = put("L2_Workshop_A", at(132, 2, -104)) }
local garden = at(-133.4243, -11, 102.1597)
covered.GardenBowl = put("L2_GardenBowl", garden * yaw(127.416))
local porch = put("L2_GardenPorch", garden * yaw(127.416))
local sectors = true
for k = 0, 9 do
	local sector = put("L2_GardenTerrace", garden * yaw(82.416 - 30 * k))
	sectors = sectors and sector ~= nil
end
covered.GardenTerrace = sectors and porch and covered.GardenBowl
for i = 0, 5 do
	put(if i % 2 == 0 then "L2_PlazaSector_A" else "L2_PlazaSector_B", at(0, 0.04, 0, i * 60), nil, 118 / 70)
end
-- Golden lantern rows framing the expanded r=118 sunlit outer promenade
for i = 0, 11 do
	local ang = i * 30 + 15
	local f = at(0, 0, 0, ang)
	shell("L2_LanternPost", f * CF(0, 0, 112) * yaw(180), town, 0.9)
end
for _, a in { 0, 180 } do put("L2_TerraceSector", at(0, 4.04, -87, a)) end
for _, d in { -1, 1 } do
	shell("L2_LanternPost", at(27.9*d, 3, 61, -90*d), town, 0.82)
	put("L2_FlowerBed", at(21*d, 3, 61), town, 0.65)
	put("L2_PavingEdge", at(15*d, 0.04, 55, 180))
	put("L2_PavingEdge", at(25*d, 0.04, 55, 180))
	put("L2_Bush_A", at(32*d, 0, 48), town, 0.7)
end


-- Resolve multi-piece slots before visiting their children (no traversal-order dependency).
local mounts = {}
for _, p in original do
	if not p:IsA("BasePart") then continue end
	local n, cf = p.Name, p.CFrame
	local district = n:match("^PortalSheet_(.+)")
	if district and district ~= "Courses" then
		local base = cf * CF(0, -6, 0)
		covered["SmallGate_" .. district] = shell("L2_SmallGate", base, town)
		covered[n] = put("L2_GateDoors", base)
	elseif n == "ShopHouse" then
		covered.ShopHouse = put("L2_ShopHouse", cf * CF(0, -6, 0))
	elseif n == "Sprout" then
		covered.Landmark_Sprout = put("L2_Sprout", CF(p.Position - V(0, 15, 0)) * yaw(-37.416))
	elseif n == "GrapplePoint" then
		mounts[p] = put("L2_GrappleRing", cf)
	elseif n == "LaunchHoop" then
		mounts[p] = put("L2_LaunchHoop", cf)
		if mounts[p] then sway(put("L2_LaunchHoop_Ribbon", cf), 3) end
	elseif n == "BouncePad" then
		mounts[p] = put("L2_Trampoline", cf * CF(0, -0.7, 0))
	elseif n == "MonkeyBar" then
		mounts[p] = put("L2_BarRung", cf)
	elseif n:match("^Landmark_") and not n:match("_Top$") then
		local name = "L2_" .. n:sub(10)
		if name == "L2_KiteMast" and p.Size.X == 28 then name = "L2_KiteMast_28" end
		local base = CF(p.Position - V(0, p.Size.X / 2, 0))
		mounts[p] = put(name, base)
		if mounts[p] and name ~= "L2_LanternMast" then sway(put(name .. "_Sway", base), 4) end
	end
end

local finishes = {
	Flagstone = { Enum.Material.Slate, "EBC4B0" }, StoneFace = { Enum.Material.Slate, "DEACA4" },
	Stucco = { Enum.Material.Plaster, "F2CBB8" }, Planks = { Enum.Material.WoodPlanks, "B8774E" },
	Bark = { Enum.Material.Wood, "AD6C5C" }, Bronze = { Enum.Material.Metal, "A96F4F" },
	Grass = { Enum.Material.Grass, "87BE61" }, Leaf = { Enum.Material.Grass, "6DB85C" },
	Rock = { Enum.Material.Rock, "A57DA1" }, RoofTile = { Enum.Material.Slate, "EB785D" },
	CanvasCoral = { Enum.Material.Fabric, "F2785C" }, TealWood = { Enum.Material.WoodPlanks, "40BEAA" },
}
local finish = {
	Plaza = "Flagstone", SpawnTerrace = "Flagstone", GateTerrace = "Flagstone", GateStep = "Flagstone",
	SpawnStair = "Flagstone", GardenTerrace = "Flagstone", GardenBowl = "Grass", DistrictGround = "Grass",
	Promenade_Deck = "Flagstone", Promenade_Skirt = "Rock", Trunk = "Bark", VaultBoss = "Bark",
	TreehouseHut = "Planks", Deck = "Planks", MarketStall = "RoofTile", Workshop = "Stucco",
	WorkshopRoof = "RoofTile", YardTower = "Stucco", ShopHouse = "Stucco", WharfDock = "Planks",
	Boardwalk = "Planks", PierDeck = "Planks", RestPlatform = "Planks", Cart = "Planks",
	RopeBridge = "Planks", SignPost = "Planks", Sign_NoticeBoard = "Planks", KickCrate = "Planks",
	CrateStack_E3 = "Planks", GrappleCrane = "Planks", GrappleRing = "Bronze", Ring_Cascade = "Bronze",
	MonkeyBar = "Bronze", Trampoline = "TealWood", Hoop_Launch = "CanvasCoral", Hedge = "Leaf",
	HighIslet = "Grass", SlideBeam = "Planks", Hurdle = "Planks", Ledge = "Planks",
}
local function style(p, k, color)
	local spec = finishes[k]
	p.Material, p.MaterialVariant, p.Color = spec[1], "L2_" .. k, hex(color or spec[2])
end
local function restyle(p, slot)
	local n = p.Name
	if slot:match("^KickBlock") then
		style(p, "Stucco", if n == "Stripe" then "FFB870" else "FFF1DC")
	elseif n:match("^PoolFloor") or (slot == "SlideChute" and not n:match("Wall")) then
		p.MaterialVariant, p.Material, p.Color = "", Enum.Material.Neon, hex("7FF0E0")
		waterSurface(p)
	elseif slot:match("^PortalSheet") then
		p.MaterialVariant, p.Material, p.Color, p.Transparency = "", Enum.Material.Glass, hex("58C4BE"), 0.42
	elseif slot:match("^Root") or slot:match("^Secondary") then style(p, "Bark")
	elseif slot:match("^Awning") then style(p, "CanvasCoral")
	elseif n:match("Roof$") or n:match("_Hut$") then style(p, "RoofTile")
	elseif slot:match("^House_") then style(p, "Stucco")
	elseif slot:match("^FloatRock") then style(p, "Rock")
	elseif slot:match("^Bridge_") or slot:match("^Landmark_") then style(p, "Planks")
	elseif slot:match("^SpawnPad") then style(p, "TealWood")
	elseif n:match("^Causeway") or n:match("^Slab") then style(p, "Flagstone")
	elseif n == "Ring" and slot ~= "Hoop_Launch" then style(p, "TealWood")
	else style(p, finish[slot] or "StoneFace") end
end
local function bays(p, name, count)
	local step = p.Size.Z / count
	local full = true
	for i = 1, count do
		local cf = p.CFrame * CF(0, -p.Size.Y/2, step * (i - (count+1)/2))
		if not put(name, cf) then full = false end
	end
	return full
end
local slots = 0
for _, p in original do
	if not p:IsA("BasePart") then continue end
	local slot = p:GetAttribute("Dress")
	if not slot or slot == "Camera" or slot == "Banana" or slot == "PlazaPullStar" or slot == "PlazaMural" then continue end
	slots += 1
	local n, cf, size = p.Name, p.CFrame, p.Size
	local bottom = cf * CF(0, -size.Y / 2, 0)
	local fitted = covered[slot]
	restyle(p, slot)
	if slot:match("^SpawnPad_") then
		fitted = put("L2_SpawnPad", cf * CF(0, -0.5, 0))
		if fitted then fitted:AddTag("GlowBreathe") end
	elseif slot:match("^Root%u%u$") or slot:match("^Secondary_") or slot == "VaultBoss" then
		fitted = rootA and rootB
	elseif slot == "YardTower" and n:match("^ChuteHead") then
		fitted = nil -- independent buttress west of the belfry
	elseif slot == "Workshop" or slot == "WorkshopRoof" then
		fitted = workshops[n:sub(1, 2)]
	elseif slot == "Awning_A" or slot == "Awning_B" then
		fitted = put("L2_" .. slot, CF(p.Position.X + 2.5, O.Y, p.Position.Z) * yaw(-90), town, size.X/9)
	elseif n == "BowlRamp" then fitted = covered.GardenBowl
	elseif slot == "Hedge" then
		fitted = put(if n == "LeafWall" then "L2_Hedge_Leaf" elseif size.X < 13 then "L2_Hedge_Short" else "L2_Hedge", bottom)
	elseif slot == "LookoutPlanter" then fitted = put("L2_Planter", bottom)
	elseif slot == "RestPlatform" then fitted = put("L2_RestPlatform", bottom)
	elseif slot == "PierDeck" then fitted = bays(p, "L2_DeckStraight", 6)
	elseif slot == "WharfDock" then fitted = bays(p, "L2_DeckStraight_W16", 3)
	elseif slot == "Boardwalk" then fitted = bays(p, "L2_DeckStraight_W10", 4)
	elseif slot:match("^FloatRock") then fitted = put("L2_FloatRock", CF(p.Position + V(0, 3, 0)), rim)
	elseif slot == "HighIslet" then
		put("L2_HighIslet", CF(p.Position + V(0, 2.94, 0)), rim, size.Y/15)
	elseif slot == "DistrictGround" then
		put("L2_IsletBody", CF(p.Position + V(0, size.X/2-0.12, 0)), rim, 2)
	elseif slot == "CrateStack_E3" or slot == "KickCrate" then
		-- The collision includes a buried half-stud. Stack from the walkable top down.
		for i = 1, math.floor(size.Y/4) do
			put("L2_Crate", cf * CF(0, size.Y/2 - i*4.5, 0), town, 1.5)
		end
	elseif slot:match("^Bridge_") and slot ~= "Bridge_Rail" then
		for _, d in { -1, 1 } do
			put("L2_BridgeSpan", cf * CF(0, size.Y/2, d*size.Z/4), town, size.Z/32)
			for _, side in { -1, 1 } do
				put("L2_BridgePost", cf * CF(4.35*side, 0, d*(size.Z/2-1)), town, 0.74)
			end
		end
	elseif n == "NoticeBoard" then
		put("L2_NoticeBoard", CF(p.Position.X, O.Y+6, p.Position.Z) * cf.Rotation, town, 0.67)
	elseif mounts[p] then
		fitted = mounts[p]
	elseif mounts[p.Parent] and n ~= "Chain" and n ~= "Hook" then
		fitted = mounts[p.Parent]
	end
	cover(p, fitted)
end

-- Keep the middle of the approach open. Clamp L2_IslandKeel strictly below PlazaDisc (Y = -6)
-- so zero stray purple/white keel ribbons can poke up through the left side of the spawn terrace (v2_02).
local keel = put("L2_IslandKeel", at(0, -6, 0), rim, 118 / 70)
if keel then
	local bcf, bsz = keel:GetBoundingBox()
	local topY = bcf.Position.Y + bsz.Y * 0.5
	local targetTopY = O.Y - 6.4
	if topY > targetTopY then
		keel:PivotTo(keel:GetPivot() + V(0, targetTopY - topY, 0))
	end
end
for i = 0, 11 do
	local f = at(0, 0, 0, i * 30)
	if i ~= 0 and i ~= 6 then put("L2_GrassSkirt", f * CF(0, -0.14, 117.8), rim, 118 / 70) end
end
for i, a in { -32, -40, -63, -144, 29, 49, 119, 148 } do
	local f = at(0, 0, 0, a)
	put(({ "L2_Tree_A", "L2_Tree_B", "L2_Tree_A", "L2_Tree_B" })[(i-1)%4+1], f * CF(0, 0, 108), rim, 0.95)
	put("L2_Bush_B", f * CF(4, 0, 106), rim)
	put("L2_FlowerBed", f * CF(-4, 0, 106), rim, 0.9)
end
for _, cf in { at(55, 17.5, -15.6), at(55, 23.4, 12.3), at(53, 13, 36.3),
	at(126, 19.5, -31.7), at(132, 21.5, -97.7) } do
	sway(put("L2_Bunting", cf), 4)
end
put("L2_Windsock", at(121, 23.4, -40), rim)
put("L2_Windsock", at(-125, 9.4, -58, 135), rim)
for _, a in { 33, 135, 212, 303 } do
	local f = at(0, 0, 0, a)
	put("L2_FallSheet", f * CF(0, -0.15, 118.4), rim)
	put("L2_FallSheet", f * CF(2.8, -0.15, 118.4), rim, 0.94)
end
-- Cloud sea dropped far below all walkways and bridges so sightlines stay crisp and cloud-free
local clouds = {}
for x = -1, 1 do
	for z = -1, 1 do
		local c = put("L2_CloudFloor", at(x*260, -155, z*260), rim)
		if c then table.insert(clouds, c) end
	end
end
for i = 0, 7 do
	local f = at(0, 0, 0, 22.5 + i*45)
	put(if i%2 == 0 then "L2_FarIsle_A" else "L2_FarIsle_B", f * CF(0, 12 + 13*(i%3), 385), rim)
	local c = put(if i%2 == 0 then "L2_Cloud_A" else "L2_Cloud_B", f * CF(0, -125, 340), rim)
	if c then table.insert(clouds, c) end
end
-- Safety check: verify zero cloud bounding boxes overlap within 30 studs vertically / 35 studs horizontally of any walkable collider
do
	local collidersList = {}
	for _, p in original do
		if p:IsA("BasePart") and p.CanCollide then
			local pcf, psz = p.CFrame, p.Size
			local rx, ux, lx = pcf.RightVector, pcf.UpVector, pcf.LookVector
			local wh = V(
				(math.abs(rx.X) * psz.X + math.abs(ux.X) * psz.Y + math.abs(lx.X) * psz.Z) * 0.5,
				(math.abs(rx.Y) * psz.X + math.abs(ux.Y) * psz.Y + math.abs(lx.Y) * psz.Z) * 0.5,
				(math.abs(rx.Z) * psz.X + math.abs(ux.Z) * psz.Y + math.abs(lx.Z) * psz.Z) * 0.5
			)
			table.insert(collidersList, { pcf.Position, wh })
		end
	end
	local badClouds = 0
	for _, cm in clouds do
		local cfC, szC = cm:GetBoundingBox()
		local hc = szC * 0.5
		local hit = false
		for _, col in collidersList do
			local cp, ch = col[1], col[2]
			local dx = math.max(0, math.abs(cfC.Position.X - cp.X) - (hc.X + ch.X))
			local dz = math.max(0, math.abs(cfC.Position.Z - cp.Z) - (hc.Z + ch.Z))
			local dy = math.max(0, math.abs(cfC.Position.Y - cp.Y) - (hc.Y + ch.Y))
			if dy < 30 and math.sqrt(dx * dx + dz * dz) < 35 then
				hit = true
				break
			end
		end
		if hit then
			badClouds += 1
			warn("Lobby2Dress cloud too close to walkable collider: " .. cm.Name)
		end
	end
	assert(badClouds == 0, ("Lobby2Dress cloud clearance failed (%d clouds within 30v/35h)"):format(badClouds))
end

-- Hide any stray Skyline mesh part protruding into the spawn terrace foreground sightline (v2_02).
do
	local cleared = 0
	for _, p in rim:GetDescendants() do
		if p:IsA("BasePart") then
			local rel = p.Position - O
			if rel.X > -68 and rel.X < 68 and rel.Z > 38 and rel.Z < 96 and rel.Y > 0.6 and rel.Y < 48 then
				p.Transparency = 1
				p.CastShadow = false
				cleared += 1
			end
		end
	end
	if cleared > 0 then
		print(("Lobby2Dress: hid %d stray Skyline part(s) blocking spawn terrace"):format(cleared))
	end
end

-- Remove legacy KiteRun.Link gate overlapping Spawn_1..8 and drop KiteRun's giant backdrop cloud below Peelhaven (v3).
do
	local kr = maps:FindFirstChild("KiteRun")
	if kr then
		local krLink = kr:FindFirstChild("Link")
		if krLink then
			krLink:Destroy()
			print("Lobby2Dress: removed legacy KiteRun.Link gate overlapping Peelhaven spawn terrace")
		end
		local krDress = kr:FindFirstChild("Dress")
		local krBackdrop = krDress and krDress:FindFirstChild("Backdrop")
		if krBackdrop then
			for _, m in krBackdrop:GetChildren() do
				if m:IsA("Model") and m.Name == "L2_Cloud_C" then
					local bcf, bsz = m:GetBoundingBox()
					if bcf.Position.Y + bsz.Y * 0.5 > O.Y - 40 then
						m:PivotTo(m:GetPivot() - V(0, 170, 0))
						print("Lobby2Dress: dropped KiteRun.Dress.Backdrop.L2_Cloud_C below Peelhaven")
					end
				end
			end
		end
	end
end

-- Update Hub TutorialSign caption cleanly to match the actual portal layout and remove any stale PopLabel.
do
	local hubSign = lobby:FindFirstChild("TutorialSign_HubIntro", true)
	if hubSign then
		hubSign:SetAttribute("Topic", "HubIntro")
		hubSign:SetAttribute("Title", "Peelhaven Guide")
		hubSign:SetAttribute("Caption", "Walk straight ahead to the carved stone arches for The Giant Room, Emerald Canopy, Starlight Pipeway, and Training Yard!")
		local dupLabel = hubSign:FindFirstChild("PopLabel", true)
		if dupLabel then
			dupLabel:Destroy()
		end
	end
end

-- Warm carved stone & timber portal archways spaced 25+ studs ahead of Spawn_1 (clear postcard view of Heartroot).
-- Non-colliding decorative framing + untagged CanTouch Portal_<MapId> trigger inside each arch.
local function portalArch(mapId: string, labelText: string, accentHex: string, cf: CFrame)
	local m = Instance.new("Model")
	m.Name = "PortalArch_" .. mapId
	m.Parent = portals
	local function decoPart(name: string, lcf: CFrame, sz: Vector3, colorHex: string, mat: Enum.Material, matVar: string?)
		local p = part(name, cf * lcf, sz, m)
		p.Color = hex(colorHex)
		p.Material = mat
		p.CastShadow = true
		if matVar then
			p.MaterialVariant = matVar
		end
		return p
	end
	for _, sx in { -1, 1 } do
		decoPart("StonePlinth", CF(sx * 4.8, 0.9, 0), V(2.4, 1.8, 2.8), "D9BE96", Enum.Material.Slate, "L2_Flagstone")
		decoPart("StonePillar", CF(sx * 4.8, 5.4, 0), V(1.8, 7.6, 2.2), "E6CFA8", Enum.Material.Slate, "L2_StoneFace")
		decoPart("TimberTrim", CF(sx * 3.85, 5.4, 0), V(0.45, 7.4, 2.35), "8C5630", Enum.Material.WoodPlanks, "L2_Planks")
	end
	decoPart("TimberLintel", CF(0, 9.7, 0), V(12.2, 1.6, 2.8), "8C5630", Enum.Material.WoodPlanks, "L2_Planks")
	decoPart("StoneCoping", CF(0, 10.9, 0), V(13.0, 0.9, 3.3), "D9BE96", Enum.Material.Slate, "L2_Flagstone")
	decoPart("CrestAccent", CF(0, 10.3, 1.5), V(2.6, 0.8, 0.3), accentHex, Enum.Material.SmoothPlastic)

	-- Soft translucent portal glass + live touch trigger (Portal_<MapId>)
	local door = part("Portal_" .. mapId, cf * CF(0, 4.9, 0), V(7.2, 8.2, 0.45), portals)
	door.Material = Enum.Material.Glass
	door.Color = hex(accentHex)
	door.Transparency = 0.46
	door.CastShadow = false
	door.CanTouch = true

	-- Crisp warm signboard mounted directly onto the timber lintel
	local board = decoPart("ArchSign", CF(0, 12.1, 0), V(9.6, 1.9, 0.4), "FFF1CF", Enum.Material.Plaster, "L2_Stucco")
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local sg = Instance.new("SurfaceGui")
		sg.Face = face
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 48
		sg.LightInfluence = 0.2
		local txt = Instance.new("TextLabel")
		txt.Size = UDim2.fromScale(0.94, 0.84)
		txt.Position = UDim2.fromScale(0.03, 0.08)
		txt.BackgroundTransparency = 1
		txt.Font = Enum.Font.FredokaOne
		txt.TextScaled = true
		txt.Text = labelText
		txt.TextColor3 = hex("3B2542")
		txt.Parent = sg
		sg.Parent = board
	end
end

-- Front & center flanking Heartroot (Z = 34..40, leaving Spawn_1 at Z = 64..67 + 25 studs completely open!)
for _, item in {
	{ "GiantRoom", "THE GIANT ROOM", "E89D4F", at(-15, 0, 34, 8) },
	{ "VinewildCanopy", "EMERALD CANOPY", "5EB86B", at(-31, 0, 40, 22) },
	{ "StarlightPipeway", "STARLIGHT PIPEWAY", "A474EC", at(15, 0, 34, -8) },
	{ "FeatureGym", "TRAINING YARD", "2FB8A6", at(31, 0, 40, -22) },
	{ "ApexGauntlet", "APEX GAUNTLET", "E07A5F", at(-46, 0, 49, 36) },
	{ "KiteRun", "KITE RUN", "5BAED6", at(46, 0, 49, -36) },
	{ "LanternRooftops", "LANTERN ROOFTOPS", "D99A4E", at(58, 0, 62, -48) },
} do
	portalArch(item[1], item[2], item[3], item[4])
end
local after, colliders = collisionChecksum(lobby)
assert(after == before and colliders == count, "Lobby2 collision lock changed")
game:GetService("ChangeHistoryService"):SetWaypoint("Dress Peelhaven")
return ("Lobby2: %d visuals, %d lights, checksum %d / %d"):format(placed,lights,after,colliders)
