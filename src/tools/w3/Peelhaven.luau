-- Peelhaven Plaza, rebuilt on its own sky (nothing else within 2500 studs) as a wheel: the Heartroot in the middle, a court and a
-- canal round it, four avenues. You spawn at the south end of one avenue looking down it; each of the other three ends in one world
-- gate on its own islet. The four quarters between the avenues each do one job: market (SE), play park (SW), the fourth gate (NW), the
-- daily crate and the hall of looks (NE). Map id stays Lobby2.
return function(W, _fetch)
	local V, hex = Vector3.new, W.hex
	local put, cf, L, part = W.put, W.cf, W.L, W.part
	local CS = game:GetService("CollectionService")
	local RS = game:GetService("ReplicatedStorage")
	local PI = math.pi
	local old = workspace.Maps:FindFirstChild("Lobby2")
	local OLD_O = V(6000, 200, 6000)
	local O = V(6000, 200, 2600)
	-- the Heartroot (art + its climbable collision) comes from the old plaza, or from the rebuilt one on a second run
	local from = if old and old:GetAttribute("W3") then O else OLD_O
	local keep = Instance.new("Model")
	keep.Name = "Heartroot"
	for _, src in if old and old:GetAttribute("W3") then { old.Geometry.Heartroot } else { old.Dress.Heartroot, old.Geometry.Heartroot, old.Geometry.Skywater } do
		for _, c in src:Clone():GetChildren() do
			if not c:IsA("ObjectValue") then c.Parent = keep end
		end
	end
	for _, d in keep:GetDescendants() do if d:IsA("ObjectValue") then d:Destroy() end end
	W.map("Lobby2", O, { DisplayName = "Peelhaven", LightingPreset = "LANTERN", W3 = true })
	W.model:SetAttribute("MapKind", nil)
	for _, n in { "Spawns", "Cameras" } do
		W.M[n] = Instance.new("Folder")
		W.M[n].Name, W.M[n].Parent = n, W.model
	end
	keep.WorldPivot = CFrame.new(from)
	keep:PivotTo(CFrame.new(O))
	keep.Parent = W.geo
	local solo, ghost = { solo = true }, { solo = true, ghost = true }

	-- an L2 model from the old kit, made solid
	local function old2(name: string, x: number, y: number, z: number, yaw: number, scale: number?, soft: boolean?)
		local m = W.Kit.visual(name, cf(x, y, z, yaw), scale, W.geo)
		if m and not soft then
			for _, p in m:GetDescendants() do
				if p:IsA("MeshPart") then
					p.CanCollide, p.CanQuery = true, true
					pcall(function() p.CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition end)
				end
			end
			if m:IsA("Model") then table.insert(W.placed, m) end
		end
		return m
	end
	local function pol(deg: number, r: number): (number, number) -- 0 = east, 90 = south
		return r * math.cos(math.rad(deg)), r * math.sin(math.rad(deg))
	end

	---------------------------------------------------------------- ground, court, canal, avenues
	put("H_Isle", cf(0, 0, 0), solo)
	put("H_Court", cf(0, 0, 0), solo)
	put("H_Canal", cf(0, 0, 0), solo)
	for i = 0, 47 do -- canal water, 48 short slabs so it stays a ring
		local x, z = pol(i * 7.5, 97)
		local w = part("CanalWater", cf(x, 0.5, z, -i * 7.5), V(12.4, 0.5, 12.9), "6FD6DC", Enum.Material.Glass, { Transparency = 0.25, CanCollide = false, CastShadow = false })
		if i % 4 == 0 then CS:AddTag(w, "WaterFlow") end
	end
	for i, a in { 0, 90, 180, 270 } do
		local yaw = 90 - a
		local x, z = pol(a, 97)
		put("H_Bridge_S", cf(x, 0.5, z, yaw), solo)
		x, z = pol(a, 126)
		put("H_Avenue", cf(x, 0, z, yaw), solo)
		x, z = pol(a, 166)
		put("H_Bridge_L", cf(x, 0.4, z, yaw), solo)
		x, z = pol(a, 222)
		put(if i % 2 == 0 then "H_Islet_A" else "H_Islet_B", cf(x, 0, z, i * 70), { solo = true, scale = if i % 2 == 0 then 1 else 1.1 })
		x, z = pol(a, 200)
		put("H_Avenue", cf(x, 0, z, yaw), solo)
		for _, s in { -1, 1 } do -- lanterns only where a path turns a corner
			for _, r in { 114, 139 } do
				local dx, dz = pol(a, r)
				local ox, oz = pol(a + 90, 16.5 * s)
				old2("L2_LanternPost", dx + ox, 0, dz + oz, yaw + (if s > 0 then 90 else -90), 1.1)
			end
		end
	end

	---------------------------------------------------------------- south islet: spawn
	for i = 0, 7 do
		local x, z = (i - 3.5) * 8.4, 226 + math.abs(i - 3.5) * 1.6
		local pad = old2("L2_SpawnPad", x, -0.5, z, 180, nil, true)
		if pad then pad.Parent = W.deco end
		W.Kit.prop({ Name = "Spawn_" .. ({ 7, 5, 3, 1, 2, 4, 6, 8 })[i + 1], Size = V(6, 0.4, 6), CFrame = cf(x, 0.6, z, 180), Transparency = 1 }, W.M.Spawns)
	end
	do -- where the engine puts you before Lobby2Spawn does: without one you fall out of the sky first
		local s = Instance.new("SpawnLocation")
		s.Name, s.Anchored, s.CanCollide, s.CanQuery, s.Transparency, s.Neutral, s.Duration = "FirstSpawn", true, false, false, 1, true, 0
		s.Size, s.CFrame, s.Parent = V(6, 0.4, 6), W.M.Spawns.Spawn_1.CFrame, W.M.Spawns.Parent
	end
	put("H_Tree_B", cf(-26, 0, 244, 20))
	put("H_Tree_B", cf(27, 0, 243, 130), { scale = 0.9 })
	put("H_Tree_A", cf(0, 0, 254, 60), { scale = 1.1 })
	-- finger post at the first choice you make: the court's edge
	local post = put("H_Signpost", cf(19, 0.6, 84, 0), { scale = 1.15 })
	for i, s in { { 15, 1, "GIANT ROOM" }, { 12, -1, "STARLIGHT PIPEWAY" }, { 9, 1, "DAILY CRATE" }, { 6, -1, "EMERALD CANOPY" } } do
		local b = W.Kit.prop({ Name = "SignText" .. i, Size = V(10, 2.6, 1.1), CFrame = cf(19 + s[2] * 6.4, 0.6 + s[1] * 1.15, 84), Transparency = 1 }, W.deco)
		for _, f in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local g = Instance.new("SurfaceGui")
			g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = f, Enum.SurfaceGuiSizingMode.PixelsPerStud, 40, 0.3
			local t = Instance.new("TextLabel")
			t.Size, t.BackgroundTransparency, t.Text, t.TextScaled, t.Font, t.TextColor3 = UDim2.fromScale(1, 1), 1, s[3], true, Enum.Font.FredokaOne, hex("FFF8EA")
			t.Parent, g.Parent = g, b
		end
	end
	_ = post

	---------------------------------------------------------------- the world gates
	local function title(world: string, text: string, x: number, y: number, z: number, yaw: number, accent: string) -- Bunches.client writes the second line
		local b = W.Kit.prop({ Name = "GateTitle", Size = V(62, 17, 0.2), CFrame = cf(x, y + 5, z, yaw), Transparency = 1 }, W.deco)
		b:SetAttribute("World", world)
		CS:AddTag(b, "GateTitle")
		for _, f in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local g = Instance.new("SurfaceGui")
			g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.Brightness = f, Enum.SurfaceGuiSizingMode.PixelsPerStud, 16, 0, 1
			for i, s in { { text, 0, 0.66, "FFFFFF" }, { "", 0.68, 0.3, accent } } do
				local t = Instance.new("TextLabel")
				t.Position, t.Size, t.BackgroundTransparency = UDim2.fromScale(0, s[2]), UDim2.fromScale(1, s[3]), 1
				t.Text, t.TextScaled, t.Font, t.TextColor3 = s[1], true, Enum.Font.FredokaOne, hex(s[4])
				local st = Instance.new("UIStroke")
				st.Color, st.Thickness, st.Parent = hex("3B2542"), if i == 1 then 5 else 3, t
				t.Name = if i == 1 then "Name" else "State"
				t.Parent = g
			end
			g.Parent = b
		end
	end
	-- east: the Giant Room's door, toys spilling out of it
	put("H_GateRoom", cf(236, 0.4, 0, -90))
	W.portal("GiantRoom", cf(237.6, 20, 0), V(3, 38, 24))
	title("GiantRoom", "THE GIANT ROOM", 234, 59, 0, 90, "FFE0A0")
	put("G_Ball", cf(212, 0, -31, 40), { scale = 0.62 })
	put("G_Teddy", cf(214, 0, 32, -130), { scale = 0.36 })
	put("G_Block_B", cf(196, 0, -22, 24), { scale = 0.62 })
	for i, c in { "E8745A", "E9B44C", "3FA79B", "4C86C8", "7C5296" } do -- crayon fence
		put("G_Crayon", cf(246 + (i % 2) * 2, -1, 22 + i * 4 - 8, i * 40), { scale = 0.42, color = hex(c) })
		put("G_Crayon", cf(246 + (i % 2) * 2, -1, -22 - i * 4 + 8, i * 40), { scale = 0.42, color = hex(c) })
	end
	-- north: the Emerald Canopy's stump
	put("H_GateForest", cf(0, 0.2, -236, 0))
	W.portal("VinewildCanopy", cf(0, 17, -237.6), V(22, 33, 3))
	title("VinewildCanopy", "EMERALD CANOPY", 0, 60, -234, 0, "C8F59A")
	for i, t in { { -30, -240, "A", 0.42 }, { 31, -238, "C", 0.4 }, { -20, -252, "B", 0.5 }, { 18, -254, "A", 0.46 } } do
		put("T_Tree_" .. t[3], cf(t[1], 0, t[2], i * 80), { scale = t[4], solo = true })
	end
	for i, f in { { -24, -214, "T_Fern" }, { 24, -212, "T_Fern" }, { -30, -222, "T_Flowers" }, { 28, -224, "T_Shrooms" }, { -18, -206, "T_Grass" }, { 19, -204, "T_Grass" } } do
		put(f[3], cf(f[1], 0, f[2], i * 50), ghost)
	end
	-- west: Starlight Pipeway's bronze ring
	do -- the moon itself, gate-sized: you walk in under its chin
		local moon = cf(-240, 24, 0, 90)
		for _, n in { "M_Moon", "M_LoopPipes", "M_MoonPipes", "M_MoonFace" } do put(n, moon * CFrame.Angles(0, PI, 0), { ghost = true, solo = true, scale = 0.2 }) end
	end
	W.portal("StarlightPipeway", cf(-237, 21, 0), V(3, 28, 26))
	title("StarlightPipeway", "STARLIGHT PIPEWAY", -234, 60, 0, -90, "BFE6FF")
	for i, t in { { -222, 28, "A", 0.8 }, { -224, -29, "B", 0.85 }, { -206, -28, "A", 0.6 } } do put("S_Tree_" .. t[3], cf(t[1], 0, t[2], i * 70), { scale = t[4] }) end
	put("S_Crystals", cf(-206, 0, 28, 0), { scale = 0.8 })
	for _, s in { -1, 1 } do put("S_Lamp", cf(-196, 0, s * 17, 90)) end

	---------------------------------------------------------------- SE quarter: the market. Shops on one curve, fronts to the canal, room to walk
	for _, h in { { "L2_House_A", 20, 134 }, { "L2_ShopHouse", 34, 136 }, { "L2_House_B", 47, 134 }, { "L2_House_C", 61, 136 } } do
		local x, z = pol(h[2], h[3])
		old2(h[1], x, 0, z, -90 - h[2])
	end
	for _, s in { { 27, 113, "L2_MarketStall" }, { 54, 113, "L2_MarketStall" }, { 40, 112, "L2_Cart" } } do
		local x, z = pol(s[2 - 1], s[2])
		old2(s[3], x, 0, z, 90 - s[1], 1.2)
	end
	---------------------------------------------------------------- SW quarter: play park, one of each toy with clear floor between
	for _, t in { { 112, 128, 70 }, { 124, 140, 92 } } do
		local x, z = pol(t[1], t[2])
		W.Kit.trampoline(L(x, 0.6, z), t[3], W.geo)
	end
	do
		local x, z = pol(140, 126)
		W.FK.wallRunBoard(CFrame.lookAt(L(x, 8, z), L(0, 8, 0)), V(30, 14, 2), W.geo, nil)
		x, z = pol(156, 136)
		W.Kit.grapple(L(x, 24, z), W.geo, L(x + 7, 0, z + 7))
		x, z = pol(148, 112)
		old2("L2_NoticeBoard", x, 0, z, 90 - 148 + 180)
	end
	---------------------------------------------------------------- NW quarter: the fourth gate, a sandcastle with the sea behind it
	do
		local x, z = pol(225, 136)
		local face = CFrame.lookAt(L(x, 0.2, z), L(0, 0.2, 0))
		put("I6_GateIsles", face, solo)
		local p = W.portal("TidepeelIsles", face * CFrame.new(0, 15, 2), V(22, 30, 3))
		_ = p
		part("GateSea", face * CFrame.new(0, 15, 3.4), V(24, 31, 0.6), "3CCBE0", Enum.Material.Glass, { Transparency = 0.3, CanCollide = false, CanQuery = false, CastShadow = false })
		local yaw = select(2, face:ToOrientation())
		title("TidepeelIsles", "TIDEPEEL ISLES", x, 64, z, math.deg(yaw), "FFE6B0")
		for i, t in { { -24, 3, "A", 0.7 }, { 25, 2, "A", 0.62 }, { -32, -10, "B", 0.5 } } do put("I6_Palm_" .. t[3], face * CFrame.new(t[1], -0.6, t[2]) * CFrame.Angles(0, i, 0), { solo = true, scale = t[4] }) end
		put("I6_Conch", face * CFrame.new(19, 0, -9), { solo = true, scale = 0.8 })
		put("I6_Bucket", face * CFrame.new(-19, 0, -8), { solo = true, scale = 0.7 })
		put("I6_BeachBall", face * CFrame.new(14, 2.6, -14), { solo = true, scale = 0.45 })
	end
	---------------------------------------------------------------- NE quarter: the daily crate on its plinth, and the hall of looks (one figure per unlockable skin)
	do
		local x, z = pol(315, 126)
		local face = CFrame.lookAt(L(x, 0, z), L(0, 0, 0))
		part("CratePlinth", face * CFrame.new(0, 0.7, 0) * CFrame.Angles(0, 0, PI / 2), V(1.4, 24, 24), "FFF1D6", Enum.Material.Slate, { Shape = Enum.PartType.Cylinder })
		part("CratePlinth", face * CFrame.new(0, 1.9, 0) * CFrame.Angles(0, 0, PI / 2), V(1.2, 17, 17), "C9A8FF", Enum.Material.Slate, { Shape = Enum.PartType.Cylinder })
		local crate = Instance.new("Model")
		crate.Name, crate.WorldPivot = "DailyCrate", face * CFrame.new(0, 2.5, 0)
		for _, a in { { "G4_Crate", CFrame.identity }, { "G4_CrateLid", CFrame.new(0, 6.4, 3.5) } } do
			local m = put(a[1], face * CFrame.new(0, 2.5, 0) * a[2], { solo = true, parent = crate })
			m.Name = if a[1] == "G4_Crate" then "Box" else "Lid"
		end
		CS:AddTag(crate, "DailyCrate")
		crate.Parent = W.geo
		for i = 1, 8 do -- skins from Shared/Skins.List in order, on an arc either side of the crate
			local a = 315 + (if i <= 4 then -(5 - i) * 7.2 - 4 else (i - 4) * 7.2 + 4)
			local px, pz = pol(a, 138)
			local pad = part("SkinStand", CFrame.lookAt(L(px, 0.9, pz), L(0, 0.9, 0)) * CFrame.Angles(0, 0, PI / 2), V(1.8, 8, 8), "FFF1D6", Enum.Material.Slate, { Shape = Enum.PartType.Cylinder })
			pad:SetAttribute("Index", i)
			pad:SetAttribute("Stand", CFrame.lookAt(L(px, 1.8, pz), L(0, 1.8, 0)))
			CS:AddTag(pad, "SkinStand")
		end
	end

	---------------------------------------------------------------- trees and planting: framing the quarters, never in a sight line
	for i, t in { { 8, 149, "A", 0.9 }, { 74, 150, "C", 0.9 }, { 108, 150, "B", 1 }, { 133, 148, "A", 1.1 }, { 168, 146, "C", 1 }, { 192, 146, "B", 1 }, { 208, 140, "A", 0.9 }, { 243, 142, "A", 1 }, { 258, 146, "C", 1 },
		{ 282, 146, "B", 1 }, { 345, 148, "A", 1 }, { 20, 112, "B", 0.7 }, { 73, 112, "A", 0.7 }, { 106, 112, "C", 0.75 }, { 165, 112, "B", 0.7 }, { 196, 112, "A", 0.7 }, { 254, 112, "B", 0.75 }, { 286, 112, "C", 0.7 }, { 342, 112, "A", 0.7 } } do
		local x, z = pol(t[1], t[2])
		put("H_Tree_" .. t[3], cf(x, 0, z, i * 63), { scale = t[4] })
	end
	for i = 0, 35 do
		local x, z = pol(i * 10 + 5, 109 + (i % 3) * 2)
		local a = (i * 10 + 5) % 90
		if a > 12 and a < 78 then put(if i % 2 == 0 then "T_Flowers" else "T_Grass", cf(x, 0, z, i * 40), ghost) end
	end
	for _, s in { -1, 1 } do
		put("H_Fountain", cf(s * 31, 0, 130, 0))
		part("FountainWater", cf(s * 31, 2.6, 130) * CFrame.Angles(0, 0, PI / 2), V(0.5, 20, 20), "7FE0E4", Enum.Material.Glass, { Shape = Enum.PartType.Cylinder, Transparency = 0.25, CanCollide = false })
		W.Kit.waterfallMist(L(s * 31, 11, 130), W.deco)
	end

	---------------------------------------------------------------- sky: balloons, and clouds kept low and far so nothing hides the plaza
	for i, b in { { 190, 70, 170 }, { -210, 96, 150 }, { -170, 120, -190 }, { 230, 110, -170 } } do
		put("H_Balloon", cf(b[1], b[2], b[3], i * 50), { ghost = true, solo = true, scale = 0.9, tag = "Sway", attrs = { AngleDeg = 2.5, Period = 8 + i } })
	end
	local sky = Instance.new("Model")
	sky.Name = "CloudRing"
	for i = 1, 26 do
		local a, r = i * 137.5, 470 + (i * 83) % 620
		local x, z = pol(a, r)
		local high = i % 6 == 0
		local m = put("H_Cloud_" .. ({ "A", "B", "C", "D" })[i % 4 + 1], cf(x, if high then 230 + (i * 13) % 60 else -120 - (i * 31) % 70, z, i * 47),
			{ ghost = true, solo = true, noShadow = true, scale = if high then 1 else 1.2 + (i % 5) * 0.3 })
		m.Parent = sky
	end
	sky.WorldPivot = cf(0, 0, 0)
	sky:SetAttribute("Axis", "Y")
	sky:SetAttribute("SpeedDeg", 0.25)
	CS:AddTag(sky, "Spin")
	sky.Parent = W.deco

	for i, c in { { 0, 26, 262, 0, 14, 0 }, { 120, 60, 190, 0, 10, 0 }, { -260, 90, 260, 0, 0, 0 } } do
		W.Kit.prop({ Name = "C" .. i, Size = Vector3.one, CFrame = CFrame.lookAt(L(c[1], c[2], c[3]), L(c[4], c[5], c[6])), Transparency = 1, CastShadow = false }, W.M.Cameras)
	end
	W.zone("FlutterZone", L(0, 8, 140), 20)
	W.zone("FireflyZone", L(0, 12, 0), 26)
	for _, n in { "Playground", "RooftopDash" } do -- their hiding places and roofs were the old plaza's
		local m = workspace.Maps:FindFirstChild(n)
		if m then m:Destroy() end
	end
	return W.done({ lobby = 1 })
end
