-- The world map: a toy of the whole game on a table, cut from art/blender/w3/map_land.json. What you walk on and where you may walk is in
-- Shared/MapLand; this puts the places on it: real buildings and trees of the worlds, a third of their size. Walked by WorldMap.client.
-- Nothing tall stands in front (south) of a path: the camera looks in from there.
return function(W, _fetch)
	local V, hex = Vector3.new, W.hex
	local CS = game:GetService("CollectionService")
	local RS = game:GetService("ReplicatedStorage")
	local Config = require(RS.Shared.Config:Clone())
	local Land = require(RS.Shared.MapLand:Clone())
	local MapMath = require(RS.Shared.MapMath:Clone())
	W.map("WorldMap", Config.WorldMap.Origin, { DisplayName = "World Map", LightingPreset = "SKY" })
	W.model:SetAttribute("MapKind", "Menu")
	local put, cf, part = W.put, W.cf, W.part
	local SM = Enum.Material.SmoothPlastic
	local lib = game:GetService("ServerStorage").W3Assets

	local function deco(name: string, x: number, y: number, z: number, yaw: number?, scale: number?, o: { [string]: any }?): Model
		local t = o or {}
		t.solo, t.ghost, t.scale = true, true, scale or 1
		return put(name, cf(x, y, z, yaw), t)
	end
	-- you walk round it. r = studs
	local function block(m: Model, field: string, r: number): Model
		m:SetAttribute("Blocks", field)
		m:SetAttribute("BlockR", r)
		return m
	end
	local function drift(m: Model, off: Vector3, period: number): Model
		m:SetAttribute("Offset", off)
		m:SetAttribute("Period", period)
		CS:AddTag(m, "Drift")
		return m
	end
	local function critter(kind: string, x: number, y: number, z: number, scale: number)
		local m = W.group("Critter" .. kind, cf(x, y, z))
		for _, b in W.BODY[kind] do put(b[1], cf(x, y, z) * b[3], { ghost = true, solo = true, parent = m }) end
		m:ScaleTo(scale)
		m:SetAttribute("Critter", kind)
	end

	---------------------------------------------------------------- ground and water
	for i = 1, 60 do
		if not lib:FindFirstChild("Land_" .. i) then break end
		local m = put("Land_" .. i, cf(0, 0, 0), { solo = true, ghost = true })
		for _, p in m:GetDescendants() do if p:IsA("BasePart") then p.CollisionFidelity = Enum.CollisionFidelity.Box if p.Name == "Plain" then p.Material, p.MaterialVariant = Enum.Material.SmoothPlastic, "" end end end
	end
	local function water(x: number, z: number, sx: number, sz: number, color: string, alpha: number)
		local p = part("Sea", cf(x, Land.sea, z), V(sx, 0.6, sz), color, if alpha > 0 then Enum.Material.Glass else SM, { Transparency = alpha, Reflectance = 0.05, CanCollide = false, CanQuery = false, CastShadow = false })
		local t = Instance.new("Texture")
		t.Name, t.Face, t.Texture, t.Color3, t.Transparency, t.StudsPerTileU, t.StudsPerTileV, t.Parent = "SkywaterFlow", Enum.NormalId.Top, "rbxassetid://87656556250953", hex("F2FFFF"), 0.72, 46, 60, p
		p:SetAttribute("Speed", 2.5)
		CS:AddTag(p, "WaterFlow")
	end
	for ix = 0, 5 do -- one sea to the horizon, in sheets: a single part that big lights as one flat colour
		for iz = 0, 3 do water(-560 + ix * 360, -560 + iz * 330, 360, 330, "35C9E0", 0.22) end
	end
	for ix = 0, 1 do part("SeaBed", cf(-200 + ix * 1080, Land.sea - 8, -65), V(1080, 1, 1320), "2AA7C8", SM, { CanCollide = false, CanQuery = false, CastShadow = false }) end

	---------------------------------------------------------------- paths: stones you see, the way you follow. S = how far along each stone lies
	local lines = {}
	for _, def in Land.paths do
		local l = MapMath.line(def)
		lines[def.id] = l
		local folder = W.group("Path_" .. def.id, cf(0, 0, 0))
		local n = math.floor(l.len / 5.6)
		for i = 0, n do
			local s = l.len * i / n
			local p, d = MapMath.along(l, s)
			local yaw = math.deg(math.atan2(-d.X, -d.Z))
			local m: Model
			if def.raft then
				if s < 8 or s > l.len - 8 then continue end
				m = put("I6_BeachBall", cf(p.X, Land.sea + 0.4, p.Z + 9, i * 60), { solo = true, ghost = true, scale = 0.14, parent = folder })
				drift(m, V(0, 0.6, 0), 2.4 + i % 3 * 0.5)
			else
				m = put("P7_Stone", cf(p.X, p.Y + 0.14, p.Z, yaw + 90 + (i % 3 - 1) * 7), { solo = true, ghost = true, scale = if def.stairs and p.Y > 4 then 1.15 else 0.95, parent = folder })
				if def.stairs and p.Y > 4 and i % 2 == 0 then W.light(m:FindFirstChildWhichIsA("BasePart") :: BasePart, "BFD4FF", 9, 0.8) end
			end
			m:SetAttribute("S", s)
		end
		if def.gate then -- a stone Kevin across the way, looking out at you (the camera)
			local p = MapMath.along(l, MapMath.near(l, def.gate_at[1], def.gate_at[2]))
			local at = cf(p.X, p.Y, p.Z, 180)
			local g = W.group("Gate_" .. def.gate, at)
			local face = put("P7_Gate", at, { solo = true, ghost = true, parent = g })
			face.Name = "Face"
			put("P7_GateTeeth", at, { solo = true, ghost = true, parent = g }).Name = "Teeth"
			local plate = part("Plate", at * CFrame.new(0, 18.5, -4.3), V(6, 4, 0.2), "FFFFFF", SM, { Transparency = 1, CanCollide = false, CanQuery = false })
			plate.Parent = face
			local s, t = Instance.new("SurfaceGui"), Instance.new("TextLabel")
			s.Face, s.CanvasSize, s.LightInfluence, s.Parent = Enum.NormalId.Front, Vector2.new(300, 200), 0.2, plate
			t.Size, t.BackgroundTransparency, t.Font, t.TextScaled, t.TextColor3, t.Text, t.Parent = UDim2.fromScale(1, 1), 1, Enum.Font.FredokaOne, true, hex("FFD43F"), "", s
			local st = Instance.new("UIStroke")
			st.Thickness, st.Color, st.Parent = 12, hex("3A2A1A"), t
		end
	end

	---------------------------------------------------------------- stops: a pad on the path, its little Peelway behind, a flag for what you found
	for id, d in Land.nodes do
		local y = if d.field then Land.fields[d.field].y else d.at[3]
		local m = W.group("Node_" .. id, cf(d.at[1], y, d.at[2]))
		put("P7_Node", cf(d.at[1], y - 0.95, d.at[2], 180), { solo = true, ghost = true, parent = m }).Name = "Pad"
		if d.kind == "shop" or d.kind == "gifts" then continue end
		local at, k = cf(d.at[1], y, d.at[2] - 8.5, 180), if d.kind == "flat" then 0.48 else 0.66
		put("K7_PeelBase", at, { solo = true, ghost = true, scale = k, parent = m }).Name = "Base"
		for i = 0, 3 do put("K7_Petal", at * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 1.6 * k, -4.6 * k), { solo = true, ghost = true, scale = k, parent = m }).Name = "Petal" .. (i + 1) end
		if d.kind ~= "lobby" then put("P7_Flag", cf(d.at[1] + 6.6, y, d.at[2] - 5, 180), { solo = true, ghost = true, parent = m }).Name = "Flag" end
		W.light(part("PadGlow", cf(d.at[1], y + 4, d.at[2] - 8.5), V(1, 1, 1), "FFFFFF", nil, { Transparency = 1, CanCollide = false, CanQuery = false }), if d.kind == "flat" then "FF9CC8" else "FFE08A", 16, 0.9)
	end

	---------------------------------------------------------------- Kevin's yard
	block(deco("P7_Shop", -34, 0, -10, 168), "yard", 9)
	block(deco("H_Tree_C", 30, 0, -22, 40, 0.8), "yard", 4)
	block(deco("H_Tree_A", -8, 0, -27, 0, 0.75), "yard", 4)
	deco("H_Tree_B", -50, 0, -26, 80, 0.8)
	deco("H_Tree_A", 22, 0, -50, 10, 0.9)
	deco("H_Tree_C", -6, 0, -46, 200, 0.95)
	deco("H_Tree_B", 46, 0, -46, 120, 0.85)
	deco("H_Fountain", 6, -0.4, -38, 0, 0.62)
	block(deco("H_Signpost", 37, 0, -8, 150, 0.42), "yard", 3)
	do -- the gift tree: it grows parcels
		local t = block(deco("H_Tree_C", 33, 0, 23, 300, 0.62), "yard", 4)
		_ = t
		for i, g in { { 27.5, 20, 0.34, 20 }, { 37, 30, 0.42, -30 }, { 29, 30, 0.3, 60 } } do deco("G4_Gift", g[1], 0, g[2], g[4], g[3] + i * 0.02) end
	end
	for i = 0, 10 do -- a fence of crayons along the front
		local a = math.rad(200 - i * 15)
		local c = deco("G_Crayon", -14 + 45 * math.cos(a), 0.4, 6 + 34 * math.sin(a), i * 30, 0.2)
		for _, p in c:GetChildren() do if p:IsA("BasePart") then p.Color = hex(({ "FF5A4B", "FF9A3D", "2FD3B4", "3F9BFF", "E85FC0" })[i % 5 + 1]) end end
	end
	drift(deco("H_Balloon", -62, 30, -70, 0, 0.5), V(26, 5, 0), 22)
	drift(deco("H_Balloon", 52, 34, -84, 90, 0.42), V(-18, 6, 8), 26)
	for i, f in { { -14, 22 }, { 2, 27 }, { -38, 18 }, { 44, 12 }, { -46, 4 }, { 18, -34 } } do deco("T_Flowers", f[1], 0, f[2], i * 70, 0.5) end

	---------------------------------------------------------------- Bedtime Hill: the house the Giant Room is in
	deco("P7_House", 93, 1, -42, 180)
	deco("H_Tree_A", 66, 1, -38, 30, 0.75)
	deco("H_Tree_B", 120, 1, -34, 30, 0.7)
	for i, b in { { "P", 70, -12 }, { "E", 76, -14 }, { "E", 82, -13 }, { "L", 103, -14 } } do deco("G_Block_" .. b[1], b[2], 1, b[3], 180 + (i % 2) * 14 - 7, 0.34) end
	deco("G_Teddy", 112, 1, -14, 200, 0.16)
	deco("G_Ball", 74, 1.8, 10, 0, 0.18)
	do -- the theatre stands by its pad
		local at = cf(74, 5.2, 34, 200)
		put("A_Theatre", at, { solo = true, ghost = true, scale = 0.19 })
		put("A_Sign", at * CFrame.new(1.2, 6.9, 1), { solo = true, ghost = true, scale = 0.19, glow = 0.5 })
		deco("H_Tree_C", 108, 0, 44, 10, 0.55)
	end

	---------------------------------------------------------------- Emerald woods
	deco("T_Tree_C", 205, 4, -52, 20, 0.62)
	for i, t in { { 172, -36, "A", 0.3 }, { 152, -32, "B", 0.32 }, { 232, -44, "B", 0.36 }, { 240, -22, "A", 0.28 }, { 186, -60, "A", 0.36 }, { 226, -64, "C", 0.34 } } do deco("T_Tree_" .. t[3], t[1], 3.6, t[2], i * 60, t[4]) end
	block(deco("T_Tree_B", 182, 3.8, -8, 70, 0.17), "woods", 3)
	block(deco("T_Tree_A", 196, 3.8, 18, 170, 0.15), "woods", 3)
	block(deco("T_Stump", 152, 4, 20, 0, 0.42), "woods", 7)
	block(deco("T_Log", 226, 4, 8, 60, 0.2), "woods", 5)
	for i, s in { { 176, -22, 0.4 }, { 222, -26, 0.46 }, { 214, 14, 0.3 }, { 160, 8, 0.26 } } do
		deco("F_ToadCap", s[1], 4 + 9 * s[3] * 2, s[2], i * 80, s[3] * 1.2)
		deco("F_ToadStem", s[1], 4 + 4 * s[3], s[2], i * 80, s[3] * 1.2)
	end
	for i, f in { { 168, -16 }, { 190, -22 }, { 216, 4 }, { 180, 34 }, { 206, 26 }, { 158, 30 }, { 232, -8 } } do deco(if i % 2 == 0 then "T_Fern" else "T_GlowShrooms", f[1], 3.8, f[2], i * 50, 0.34) end
	block(deco("T_Rock_A", 168, 3, 0, 40, 0.34), "woods", 4)
	W.zone("FireflyZone", W.L(190, 10, 0), 22)
	W.zone("FlutterZone", W.L(0, 6, 0), 26)
	for _, a in { { 190, 26 }, { 172, 10 } } do critter("Acorn", a[1], 4, a[2], 0.55) end

	---------------------------------------------------------------- Flip-Flop Beach, the sea, Castle Isle
	for i, p in { { 276, -14, 0.6 }, { 314, -26, 0.66 }, { 332, 4, 0.5 }, { 292, -30, 0.72 } } do deco("I6_Palm_" .. (if i % 2 == 0 then "B" else "A"), p[1], -3.4, p[2], i * 80, p[3]) end
	block(deco("I6_Shack", 300, -3, -14, 190, 0.72), "beach", 9)
	for i, p in { { 286, 28 }, { 310, 34 } } do
		deco("I6_ParasolPole", p[1], -3.4, p[2], 0, 0.62)
		deco("I6_ParasolTop", p[1], 4.6, p[2], i * 30, 0.62)
		deco("I6_Towel", p[1] + 5, -2.9, p[2] - 1, 10 - i * 14, 0.6)
	end
	deco("I6_Bucket", 270, -3, 22, 0, 0.4)
	for _, c in { { 300, 20 }, { 318, 8 }, { 284, 12 } } do critter("Crab", c[1], -3, c[2], 0.55) end
	put("P7_Raft", cf(334, Land.sea + 0.6, 19, -90), { solo = true, ghost = true }).Name = "MapRaft"
	put("I6_Whale", cf(352, Land.sea, -26, 70), { solo = true, ghost = true, scale = 0.46 })
	put("I6_WhaleTail", cf(352, Land.sea, -26, 70) * CFrame.new(0, 0.9, 17), { solo = true, ghost = true, scale = 0.46, tag = "Sway", attrs = { AngleDeg = 9, Period = 5.2, Rooted = true } })
	deco("I6_DuckRing", 372, Land.sea + 0.2, 34, 30, 0.5)
	deco("I6_Keep", 410, -3, -38, 180, 0.34)
	for _, s in { -1, 1 } do
		deco("I6_Tower", 410 + s * 22, -3, -26, 0, 0.34)
		deco("I6_Wall", 410 + s * 12, -3, -24, 180, 0.34)
	end
	for i, p in { { 386, -6, 0.5 }, { 442, -18, 0.56 } } do deco("I6_Palm_A", p[1], -3.4, p[2], i * 100, p[3]) end
	put(if lib:FindFirstChild("I7_Bottle") then "I7_Bottle" else "I6_Bottle", cf(454, 3.4, 20, 200), { solo = true, ghost = true, scale = 0.2 })
	critter("Crab", 400, -3, 14, 0.5)

	---------------------------------------------------------------- Starlight Steps: a cloud you can walk on, a small moon, planets on no strings
	local function cloud(x: number, y: number, z: number, r: number, tint: string)
		part("CloudTop", cf(x, y - 2.5, z) * CFrame.Angles(0, 0, math.pi / 2), V(5, r * 2 + 3, r * 2 + 3), tint, SM, { Shape = Enum.PartType.Cylinder, CanCollide = false, CanQuery = false, CastShadow = false })
		local n = math.round(r * 0.75)
		for i = 0, n - 1 do
			local a = i / n * 2 * math.pi
			local q = 7 + 4 * math.abs(math.sin(i * 2.4))
			part("CloudPuff", cf(x + (r + 0.5) * math.cos(a), y - 2.2 - q * 0.42, z + (r + 0.5) * math.sin(a)), V(q * 2, q * 1.6, q * 2), tint, SM, { Shape = Enum.PartType.Ball, CanCollide = false, CanQuery = false, CastShadow = false })
		end
	end
	for _, c in Land.fields.cloud.circles do cloud(c[1], 32, c[2], c[3] + 3, "EDE6FF") end
	cloud(606, 34.6, 0, 13, "D9CDF5")
	cloud(668, 41.8, -26, 15, "B9A9DE")
	local moon = cf(518, 78, -78, 0)
	for _, n in { "M_Moon", "M_MoonPipes", "M_MoonFace" } do
		for _, p in put(n, moon, { solo = true, ghost = true, scale = 0.3 }):GetDescendants() do if n == "M_Moon" and p:IsA("BasePart") then p.Material, p.Color = Enum.Material.Sand, hex("E7E0F2") end end
	end
	drift(deco("M_PlanetCandy", 588, 62, -62, 10, 0.5), V(0, 3, 0), 6)
	drift(deco("M_PlanetRing", 480, 48, -54, 10, 0.55), V(0, 2.4, 0), 7)
	drift(deco("M_PlanetGarden", 622, 78, -86, 10, 0.42), V(0, -3, 0), 8)
	for i, s in { { 498, 48, -34 }, { 534, 60, -44 }, { 576, 50, -38 }, { 604, 62, -50 }, { 640, 70, -60 } } do
		local m = put("S_Star", cf(s[1], s[2], s[3], 180), { solo = true, ghost = true, scale = 0.55, tag = "Spin", attrs = { Axis = "Y", SpeedDeg = 30 + i * 6 } })
		_ = m
	end
	block(deco("M_Telescope", 552, 32, 8, 160, 0.3), "cloud", 3)
	critter("Blob", 534, 32, 4, 0.6)

	---------------------------------------------------------------- the last place there is
	deco("P7_BigPeel", 668, 41.5, -74, 180, 0.9)
	for i, c in { { 612, 20, -96 }, { 660, 24, -120 }, { 720, 22, -90 }, { 730, 30, -30 } } do deco("H_Cloud_" .. ({ "A", "B", "C", "D" })[i], c[1], c[2], c[3], i * 70, 0.42, { noShadow = true, tint = nil, color = hex("A99ACB") }) end
	for i = 0, 8 do -- where the sea ends the clouds begin
		deco("H_Cloud_" .. ({ "A", "B", "C", "D" })[i % 4 + 1], 500 + i * 34, -16 + (i % 3) * 5, 34 - (i % 2) * 70, i * 50, 0.36, { noShadow = true })
	end
	for i = 0, 6 do drift(deco("H_Cloud_" .. ({ "D", "B" })[i % 2 + 1], -60 + i * 78, 44 + (i % 3) * 10, -120 - (i % 2) * 30, i * 40, 0.3, { noShadow = true }), V(22, 0, 0), 30 + i * 3) end
	for i, h in { { 20, -210, "I6_RockArch", 1.5 }, { 130, -250, "I6_SeaStack", 1.7 }, { 250, -230, "I6_RockArch", 1.2 }, { 330, -190, "I6_SeaStack", 1.2 }, { -120, -190, "I6_SeaStack", 1.5 }, { -170, -60, "I6_RockArch", 0.9 } } do deco(h[3], h[1], Land.sea - 3, h[2], i * 50, h[4]) end
	return W.done({ lobby = true })
end
