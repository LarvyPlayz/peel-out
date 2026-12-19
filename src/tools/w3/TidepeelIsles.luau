-- Tidepeel Isles: a warm shallow sea, and on it what a giant left on the beach. A sandcastle the size of a hill in the middle; round it a
-- storm in a bottle, a wreck, a whale with a cold, a wall of water standing up by itself. The one new thing: eat a Fin Fruit and you are a
-- fish (FeatureLib/FinFruit), and everything that was a long swim is a playground.
-- Sea level is y 0. Fourteen bunches; the castle can be taken from the beach (spade, walls, kite line, parasols, chimney) or from the sky
-- (the standing water, the floating islets, the long kite line in).
return function(W, _fetch)
	local V, hex = Vector3.new, W.hex
	local put, cf, L, part = W.put, W.cf, W.L, W.part
	local CS = game:GetService("CollectionService")
	local terrain = workspace.Terrain
	local PI = math.pi
	local O = V(12000, 200, 6000)
	W.map("TidepeelIsles", O, { DisplayName = "Tidepeel Isles", LightingPreset = "ISLES", FinishLast = false, FallDepth = 100, Goal = "Find all 14 bunches round the giant sandcastle" })
	local solo, ghost = { solo = true }, { solo = true, ghost = true }
	local rng = Random.new(11)
	local SAND = "F0D7A0"

	---------------------------------------------------------------- the sea floor and the islands (terrain)
	local FLOOR = -40
	local isles = { -- x, z, radius of the flat part, its height, how far the beach runs out
		{ 0, 250, 46, 5, 30 }, { 0, -30, 104, 6, 30 }, { -180, 62, 50, 4, 26 }, { 180, 62, 46, 4, 26 }, { -150, -156, 34, 4, 24 },
		{ -10, 190, 9, 2.4, 16 }, { 12, 160, 8, 2.2, 16 }, { -8, 128, 9, 2.4, 16 }, { 30, 204, 8, 2.4, 14 }, { -98, 186, 12, 1.5, 16 }, { 96, -150, 9, 2.4, 16 },
	}
	local function smooth(a: number, b: number, x: number): number
		local t = math.clamp((x - a) / (b - a), 0, 1)
		return t * t * (3 - 2 * t)
	end
	local function ground(x: number, z: number): number
		local h = FLOOR + 5 * math.noise(x * 0.014, z * 0.014, 2) + 1.6 * math.noise(x * 0.05, z * 0.05, 7)
		for _, s in isles do
			local d = math.sqrt((x - s[1]) ^ 2 + (z - s[2]) ^ 2) + 5 * math.noise(x * 0.03, z * 0.03, s[3])
			local k = smooth(s[3] + s[5] * 1.7, s[3], d)
			if k > 0 then h = math.max(h, FLOOR + (s[4] - FLOOR) * k + (if k > 0.97 then 0.5 * math.noise(x * 0.06, z * 0.06, 4) else 0)) end
		end
		return h
	end
	do
		local MAT = Enum.Material
		-- our own sand: one free slot, so the Canopy's river sand keeps its colour (custom slots are painted through SolidMaterialIndex)
		local slot = nil
		for i = 23, 62 do
			local s = terrain:GetMaterialSlot(i)
			local v = s and (if typeof(s) == "table" then s.MaterialVariant or s[2] else nil)
			if not s or v == "L2_Sand" then slot = i break end
		end
		assert(slot, "no free terrain slot")
		terrain:SetMaterialSlot(slot, MAT.Sand, "L2_Sand", hex(SAND))
		local RES, SX, SY = 4, 664, 92
		local base = O + V(-SX / 2, -72, -SX / 2)
		base = V(math.floor(base.X / 4) * 4, math.floor(base.Y / 4) * 4, math.floor(base.Z / 4) * 4)
		local n, ny = SX / RES, SY / RES
		for x0 = 0, n - 1, 24 do
			local w = math.min(24, n - x0)
			local idx, occ = table.create(w), table.create(w)
			for i = 1, w do
				idx[i], occ[i] = table.create(ny), table.create(ny)
				for j = 1, ny do idx[i][j], occ[i][j] = table.create(n), table.create(n) end
				for k = 1, n do
					local h = ground(base.X - O.X + (x0 + i - 0.5) * RES, base.Z - O.Z + (k - 0.5) * RES)
					for j = 1, ny do
						local o = math.clamp((h - (base.Y - O.Y + (j - 1) * RES)) / RES, 0, 1)
						occ[i][j][k], idx[i][j][k] = o, if o > 0 then slot else 1
					end
				end
			end
			terrain:WriteVoxelChannels(Region3.new(base + V(x0 * RES, 0, 0), base + V((x0 + w) * RES, SY, SX)), RES, { SolidMaterialIndex = idx, SolidOccupancy = occ })
			task.wait()
		end
	end

	---------------------------------------------------------------- the sea
	local HALF = 318
	local sea = W.FK.diveBox(CFrame.new(L(0, -32, 0)), V(HALF * 2, 64, HALF * 2), W.geo, { L(20, -30, 180), L(-60, -32, 150), L(120, -34, -120), L(150, -32, -150), L(100, -32, 170), L(-150, -30, -60), L(190, -32, -50), L(-120, -34, 140) }, false)
	local function skin(p: BasePart, tu: number, tv: number, speed: number, alpha: number)
		for _, f in { Enum.NormalId.Top, Enum.NormalId.Bottom } do
			local t = Instance.new("Texture")
			t.Name, t.Face, t.Texture, t.Color3, t.Transparency, t.StudsPerTileU, t.StudsPerTileV, t.Parent = "SkywaterFlow", f, "rbxassetid://87656556250953", hex("E8FFFF"), alpha, tu, tv, p
		end
		p:SetAttribute("Speed", speed)
		CS:AddTag(p, "WaterFlow")
	end
	for i = 0, 3 do -- four sheets: one part that big would light as one flat colour
		local x, z = (i % 2 - 0.5) * HALF, (i // 2 - 0.5) * HALF
		local p = part("Sea", cf(x, -0.15, z), V(HALF, 0.3, HALF), "2FC2D6", Enum.Material.Glass, { Transparency = 0.38, Reflectance = 0.06, CanCollide = false, CanQuery = false, CastShadow = false })
		skin(p, 70, 90, 2.5, 0.8)
		p.Parent = sea
	end
	for _, w in { { HALF + 600, 0, 1200, HALF * 2 }, { -HALF - 600, 0, 1200, HALF * 2 }, { 0, HALF + 600, HALF * 2 + 2400, 1200 }, { 0, -HALF - 600, HALF * 2 + 2400, 1200 } } do -- and on to the horizon
		skin(part("Horizon", cf(w[1], -0.5, w[2]), V(w[3], 0.6, w[4]), "1C7F9C", Enum.Material.SmoothPlastic, { CanCollide = false, CanQuery = false, CastShadow = false }), 110, 140, 2, 0.85)
	end
	for _, w in { { HALF + 2, 0, 4, HALF * 2 }, { -HALF - 2, 0, 4, HALF * 2 }, { 0, HALF + 2, HALF * 2, 4 }, { 0, -HALF - 2, HALF * 2, 4 } } do
		part("Edge", cf(w[1], 20, w[2]), V(w[3], 190, w[4]), "FFFFFF", nil, { Transparency = 1, CanQuery = false, CastShadow = false })
	end
	for i = 0, 27 do -- buoys say where it ends
		local a = i / 28 * 2 * PI
		local x, z = math.clamp(math.cos(a) * 440, -HALF + 8, HALF - 8), math.clamp(math.sin(a) * 440, -HALF + 8, HALF - 8)
		local b = put("I6_BeachBall", cf(x, 0.6, z, i * 50), { solo = true, ghost = true, scale = 0.45, tag = "Drift", attrs = { Offset = V(0, 1.2, 0), Period = 3 + i % 3 } })
		_ = b
	end

	local function on(asset: string, x: number, z: number, yaw: number?, opts: { [string]: any }?, up: number?)
		local o = opts or {}
		if o.solo == nil then o.solo = true end
		return put(asset, cf(x, ground(x, z) + (up or 0), z, yaw), o)
	end
	local function parasol(x: number, z: number, top: number, rise: number, foot: number?, yaw: number?)
		local y = foot or ground(x, z) - 1
		local c = put("I6_ParasolTop", cf(x, top - 3.4, z, yaw or x * 7), { solo = true })
		local pole = put("I6_ParasolPole", cf(x, y, z), { solo = true, ghost = true })
		for _, p in pole:GetDescendants() do
			if p:IsA("BasePart") then
				p.Size = V(p.Size.X, top - 2 - y, p.Size.Z)
				p.CFrame = cf(x, y + (top - 2 - y) / 2, z)
			end
		end
		W.bounce(c, cf(x, top - 1.2, z), V(14.5, 3.4, 14.5), rise)
	end
	local function duck(x: number, z: number, rise: number, yaw: number)
		local d = put("I6_DuckRing", cf(x, 0.4, z, yaw), { solo = true })
		W.bounce(d, cf(x, 2, z), V(14, 3.4, 14), rise)
	end

	---------------------------------------------------------------- the start beach
	put("I6_Jetty", cf(0, 4.6, 206, 0), solo)
	on("I6_Shack", -30, 262, 130, { solo = false })
	for _, t in { { -20, 283, "A", 40, 1 }, { 24, 284, "A", 200, 1.1 }, { -42, 238, "A", 100, 0.9 } } do on("I6_Palm_" .. t[3], t[1], t[2], t[4], { scale = t[5] }, -1) end
	local palm = on("I6_Palm_B", 33, 256, 20, nil, -1)
	parasol(12, 244, 10.5, 29) -- a jump is 4.9 high: the first of a row stands low
	parasol(21, 262, 31, 24)
	on("I6_Lounger", -8, 262, 190)
	on("I6_Towel", 2, 262, 172, nil, 0.1)
	on("I6_Conch", -14, 224, 50)
	on("I6_Starfish", 20, 226, 10, nil, 0.1)
	on("I6_Bucket", 36, 232, 30, { scale = 0.8 })
	W.board(cf(-16, 11.6, 274, 200), V(9, 11.6, 0.6), "F3D9A0", "5A3A1E", Enum.Material.WoodPlanks)
	for _, s in { -3.8, 3.8 } do part("BoardPost", cf(-16, 8.5, 274, 200) * CFrame.new(s, 0, 0.7), V(0.8, 9.6, 0.8), "8A5B34", Enum.Material.Wood) end
	W.raceArch(17, 5, 272, 200)
	W.portal("Lobby2", cf(0, 12, 290), V(12, 14, 3))
	put("I6_GateIsles", cf(0, 4, 294, 180), { solo = true, scale = 0.5 })
	W.start(0, 5.4, 256, V(0, 0, -1))

	-- Fin Fruit: one where you cannot miss it, the rest where you will want one
	local function fin(x: number, z: number)
		local at = cf(x, ground(x, z) - 0.2, z, x)
		local m = W.group("FinFruit", at)
		put("I6_FinBush", at, { ghost = true, solo = true, parent = m })
		local f = put("I6_FinFruit", at * CFrame.new(0, 7.6, 0), { ghost = true, solo = true, parent = m })
		f.Name = "Fruit"
		W.light(f:FindFirstChildWhichIsA("BasePart"), "7FF0E0", 18, 1.6)
		CS:AddTag(m, "FinFruit")
	end
	for _, f in { { 30, 204 }, { -8, 128 }, { 96, -150 }, { -138, 34 }, { 142, 88 }, { -96, 8 }, { -126, -138 } } do fin(f[1], f[2]) end

	-- sandbars across, a duck trail west to the sea stack
	on("I6_Starfish", 12, 160, 40, nil, 0.1)
	on("I6_Scallop", -12, 192, 10)
	duck(-52, 222, 15, 60)
	duck(-72, 206, 26, 40)
	duck(-88, 200, 50, 20)
	local stack = put("I6_SeaStack", cf(-100, -4, 178, 30), solo)

	---------------------------------------------------------------- the castle
	local K = V(0, 6, -30)
	local D1, D2, D3 = K.Y + 28, K.Y + 54, K.Y + 78
	put("I6_Keep", cf(K.X, K.Y, K.Z, 180), solo)
	put("I6_Gatehouse", cf(0, K.Y, 36, 180), solo)
	for _, s in { -1, 1 } do
		put("I6_Wall", cf(s * 40, K.Y, 36, 180), solo)
		put("I6_Tower", cf(s * 71, K.Y, 34), solo)
		put("I6_TowerCone", cf(s * 72, K.Y, -96, s * 40), solo)
		put("I6_Wall", cf(s * 72, K.Y, -2, 90), solo)
		put("I6_Wall", cf(s * 72, K.Y, -62, 90), { solo = true, scale = 0.98 })
		local b = put("I6_BeachBall", cf(s * 25, K.Y + 18 + 3.2, 36), { solo = true, scale = 0.55 }) -- over the gatehouse in one bounce
		W.bounce(b, cf(s * 25, K.Y + 21.4, 36), V(6.4, 6, 6.4), 17)
	end
	put("I6_Spade", cf(-40, K.Y + 0.6, 101, 0, 16.4), solo) -- somebody's spade, left leaning on the wall: the road in
	on("I6_Bucket", -64, 78, 20)
	-- east tower to the keep: the flag line
	W.ride("ZipLine", { L(64, K.Y + 48, 26), L(39, D1 + 8, -26) }, "FF6F61", 0.45)
	for _, p in { { 64, 26, K.Y + 34, 14 }, { 39, -26, D1, 8 } } do part("FlagPole", cf(p[1], p[3] + p[4] / 2, p[2]), V(0.9, p[4] + 1, 0.9), "A9713F", Enum.Material.Wood) end
	-- first deck to second: parasols stuck in the wall
	for i, a in { { 162, D1 + 5, 20 }, { 190, D1 + 18, 16 } } do
		local t = math.rad(a[1])
		parasol(K.X + 41 * math.cos(t), K.Z + 41 * math.sin(t), a[2], a[3], D1 - 1, i * 40)
	end
	-- second to third: a chimney somebody dug with two fingers. Kick from side to side
	do
		local at = CFrame.lookAt(L(25.5, D2, K.Z), L(0, D2, K.Z))
		for _, s in { -1, 1 } do part("Chimney", at * CFrame.new(s * 6, 12.4, 0), V(3, 25, 10), "E6C487", Enum.Material.Sand, { MaterialVariant = "L2_Sand" }) end
	end
	-- the hall: four clams with good voices
	W.clams("choir", cf(K.X, K.Y + 0.6, K.Z), 11, "3,4,5")
	W.light(part("HallLight", cf(K.X, K.Y + 17, K.Z), V(1, 1, 1), "FFE3B0", nil, { Transparency = 1, CanCollide = false, CanQuery = false }), "FFD9A0", 60, 1.8)
	-- the long way home
	W.ride("ZipLine", { L(0, D3 + 18, K.Z + 14), L(0, 18, 226) }, "FF6F61", 0.5)
	part("FlagPole", cf(0, D3 + 9.5, K.Z + 14), V(1, 20, 1), "A9713F", Enum.Material.Wood)
	part("FlagPole", cf(0, 11, 226), V(1, 15, 1), "A9713F", Enum.Material.Wood)
	for i, t in { { -96, 44, "A" }, { 98, 48, "A" }, { -100, -60, "B" }, { 100, -70, "A" }, { 30, 84, "A" }, { -84, 70, "A" } } do on("I6_Palm_" .. t[3], t[1], t[2], i * 70, { scale = 0.9 + i % 3 * 0.1 }, -1) end
	W.trial("wall", cf(-52, K.Y + 18, 36), { V(-36, K.Y + 23, 36), V(0, K.Y + 32, 36), V(38, K.Y + 23, 36), V(72, K.Y + 23, 8), V(72, K.Y + 23, -20) }, 15)

	---------------------------------------------------------------- west: the storm in a bottle (2D)
	do
		local at = L(-184, 4 + 31, 60)
		local face = CFrame.lookAlong(at, V(1, 0, 0.36).Unit) -- out toward the player's camera; +x of the stage is the player's left
		put("I6_Bottle", face, { solo = true })
		local rock_ = { dx = 0, dy = 3, period = 5, phase = 0 }
		local function move() return table.clone(rock_) end
		local pin, pout = (face * CFrame.new(52, -31, -20)).Position, (face * CFrame.new(-56, -31, -16)).Position
		for _, p in { pin, pout } do
			put("A_RoofPipe", CFrame.new(V(p.X, O.Y + ground(p.X - O.X, p.Z - O.Z) - 1, p.Z)), { solo = true, color = hex("FF7A5C") })
		end
		local function mouth(p: Vector3): Vector3 return V(p.X, O.Y + ground(p.X - O.X, p.Z - O.Z) + 8, p.Z) end
		W.inlet(mouth(pin) - V(0, 0.6, 0), 4.6)
		local out = (V(O.X, 0, O.Z) - V(pout.X, 0, pout.Z)).Unit
		W.lid(mouth(pout) + V(0, 0.1, 0), math.deg(math.atan2(-out.X, -out.Z)), 1.1, "FF7A5C")
		local stage = W.FK.stage2d({
			name = "BottleStorm", cf = face, size = Vector2.new(84, 48), entry = Vector2.new(37, -11), exit = Vector2.new(-36, 3.6), banana = "bottle",
			entryMouth = mouth(pin), exitMouth = mouth(pout) + V(0, 1, 0), exitFling = out * 18 + V(0, 34, 0),
			items = {
				{ x = 34.5, y = -18.5, w = 15, h = 6, kind = "solid" }, -- barrel pier
				{ x = 20, y = -16, w = 6.5, h = 2, kind = "oneway", move = { dx = 0, dy = 5, period = 3.2, phase = 0 } }, -- barrel
				{ x = 0, y = -13, w = 26, h = 3, kind = "solid", move = move() }, -- the ship
				{ x = 9, y = -7.5, w = 8, h = 8, kind = "solid", move = move() }, -- its stern castle
				{ x = -8, y = -10, w = 6, h = 3, kind = "bounce", move = move() }, -- its cannon
				{ x = 2, y = 5, w = 9, h = 1.4, kind = "oneway", move = move() }, -- its crow's nest
				{ x = 17, y = 12, w = 11, h = 1.4, kind = "oneway" }, { x = -13, y = 13, w = 11, h = 1.4, kind = "oneway" }, -- clouds
				{ x = -19.5, y = -17, w = 4, h = 14, kind = "hazard", move = { dx = 0, dy = 11, period = 4.2, phase = 0 } }, -- something with suckers
				{ x = -35, y = -2, w = 15, h = 3, kind = "solid" }, -- the neck
				{ x = 0, y = -23.5, w = 86, h = 3, kind = "hazard" },
				{ x = 20, y = -7, w = 2.4, h = 2.4, kind = "mini" }, { x = 17, y = 16.4, w = 2.4, h = 2.4, kind = "mini" }, { x = -13, y = 17.4, w = 2.4, h = 2.4, kind = "mini" },
			},
		}, W.geo)
		local function on2(asset: string, x: number, y: number, z: number?, item: number?, o: { [string]: any }?)
			local t = o or {}
			t.ghost, t.solo, t.parent = true, true, if item then stage else nil
			local m = put(asset, face * CFrame.new(x, y, z or -3), t)
			if item then m.Name = "Item" .. item end
			return m
		end
		on2("A_Dock", 34.5, -18.5)
		on2("A_Elbow", 37, -11.8)
		on2("I6_BtBarrel", 20, -15, nil, 2)
		on2("I6_BtShip", 0, -11.5, -2.4, 3)
		on2("I6_BtDrum", -8, -8.5, nil, 5)
		on2("I6_BtCrow", 2, 5.7, nil, 6)
		on2("I6_BtCloud", 17, 12.7)
		on2("I6_BtCloud", -13, 13.7)
		on2("I6_BtTentacle", -19.5, -24, nil, 9)
		on2("A_Dock", -35, -3.4)
		on2("A_Chimney", -36, 5.4)
		for i, w in { { -0.8, -19.6, 2.6 }, { -4.4, -20.6, -2.4 } } do
			local m = on2("I6_BtWaves", 0, w[2], w[1])
			m:SetAttribute("Offset", V(w[3], 0, 0))
			m:SetAttribute("Period", 2.8 + i * 0.5)
			CS:AddTag(m, "Drift")
		end
		for _, x in { -26, 2, 30 } do
			local l = Instance.new("SpotLight")
			l.Color, l.Range, l.Angle, l.Brightness, l.Face, l.Parent = hex("E8F4FF"), 48, 110, 1.4, Enum.NormalId.Front, part("StageLight", face * CFrame.new(x, 20, -14) * CFrame.Angles(math.rad(-30), PI, 0), V(1, 1, 1), "FFFFFF", nil, { Transparency = 1, CanCollide = false, CanQuery = false })
		end
	end
	on("I6_Palm_A", -222, 46, 60, nil, -1) -- behind the bottle: nothing stands between the stage and its camera
	on("I6_Conch", -150, 96, 200, { scale = 1.4 })

	---------------------------------------------------------------- east: crab flats
	for _, c in { { 168, 44 }, { 196, 58 }, { 178, 86 } } do W.baddie("Crab", c[1], ground(c[1], c[2]), c[2], 26, "crabs") end
	on("I6_Lounger", 204, 84, 220)
	on("I6_Towel", 152, 66, 80, nil, 0.1)
	on("I6_Palm_A", 208, 40, 10, nil, -1)
	on("I6_Palm_B", 162, 20, 80, { scale = 0.8 }, -1)
	on("I6_Scallop", 186, 100, 160, { scale = 1.3 })
	parasol(188, 34, 9.5, 16)

	---------------------------------------------------------------- south-east: the race course for things with fins
	put("I6_RockArch", cf(118, ground(118, 146) - 1, 146, 62), solo)
	do
		local pts = { { 64, 172 }, { 92, 160 }, { 118, 146 }, { 140, 168 }, { 134, 198 }, { 106, 214 }, { 78, 206 }, { 62, 190 } }
		local out = {}
		for i, p in pts do
			local y = math.max(ground(p[1], p[2]) + 7, -20 - 5 * math.sin(i * 1.3))
			out[i] = V(p[1], y, p[2])
			local q = pts[i % #pts + 1]
			put("I6_BubbleRing", CFrame.lookAt(L(p[1], y, p[2]), L(q[1], y, q[2])), ghost)
		end
		W.snap(W.trial("fast", cf(52, ground(52, 184) + 1, 184), out, 5.6))
	end

	---------------------------------------------------------------- north-east: the wreck
	local SX, SZ = 168, -196
	local sg = ground(SX, SZ)
	put("I6_Galleon", cf(SX, sg - 1, SZ, 0), solo)
	put("I6_Mast", cf(SX, sg + 4, SZ + 14, 20), solo)
	do -- cargo in the hole in her side
		local at = cf(SX - 15, sg + 5, SZ, 90)
		local m = W.FK.smash("Cargo", at, W.geo, { Sound = "wood", Wet = true })
		for i, c in { { -4.4, -5 }, { 2, -5 }, { -1.4, 1.6 }, { 5, 1.4 } } do put("M_Crate", at * CFrame.new(c[1], c[2], 0) * CFrame.Angles(0, i * 0.2, 0), { solo = true, parent = m, scale = 1.5 }) end
		part("Plug", at, V(16, 13, 4), "8A5B34", nil, { Transparency = 1, CastShadow = false }).Parent = m
		W.stencil(at * CFrame.new(0, 0.6, 4), m, 1.4)
	end
	W.light(part("HoldLight", cf(SX, sg + 9, SZ), V(1, 1, 1), "BFF6FF", nil, { Transparency = 1, CanCollide = false, CanQuery = false }), "8FE4FF", 34, 1.6)
	put("C5_Chest", cf(SX + 5, sg + 2, SZ + 8, 200), { solo = true, scale = 1.2 })

	---------------------------------------------------------------- east: the whale. It has a cold
	local WX, WZ = 226, -64
	put("I6_Whale", cf(WX, 0, WZ, 24), { solo = true })
	put("I6_WhaleTail", cf(WX, 0, WZ, 24) * CFrame.new(0, 1.9, 37), { solo = true, tag = "Sway", attrs = { AngleDeg = 9, Period = 5.2, Rooted = true } })
	W.FK.geyser(L(WX, 11, WZ) + cf(0, 0, 0, 24):VectorToWorldSpace(V(0, 0, -12)), 40, W.geo, 0)

	---------------------------------------------------------------- north-west: a wall of water standing up by itself, and what it feeds
	local CX, CZ, CT = -168, -52, 94
	do
		local m = W.FK.diveBox(CFrame.new(L(CX, CT / 2 - 8, CZ)), V(17, CT + 16, 17), W.geo, { L(CX, 20, CZ), L(CX, 55, CZ) }, false)
		local p = part("Column", cf(CX, CT / 2 - 3, CZ) * CFrame.Angles(0, 0, PI / 2), V(CT + 6, 18, 18), "3CCBE0", Enum.Material.Glass, { Shape = Enum.PartType.Cylinder, Transparency = 0.42, CanCollide = false, CanQuery = false, CastShadow = false })
		p.Parent = m
		W.Kit.waterfallMist(L(CX, 1, CZ), W.deco)
		W.Kit.waterfallMist(L(CX, CT + 1, CZ), W.deco)
		W.FK.fish("Banana", 2, cf(CX, 45, CZ), V(10, 70, 10), W.deco, 1, 6)
	end
	put("I6_SkyIsle_A", cf(-138, CT - 1, -76, 40), solo)
	put("I6_SkyIsle_B", cf(-116, CT + 2.6, -98, 10), { solo = true, scale = 0.55 })
	put("I6_SkyIsle_B", cf(-100, CT + 6, -118, 120), solo)
	put("I6_SkyIsle_B", cf(-44, CT + 12, -150, 220), solo)
	put("I6_Palm_A", cf(-146, CT - 2, -84, 50), { solo = true, scale = 0.7 })
	local ball = put("I6_BeachBall", cf(-96, CT + 11.5, -121), solo)
	W.bounce(ball, cf(-96, CT + 12, -121), V(11, 11, 11), 34)
	W.ride("ZipLine", { L(-40, CT + 24, -142), L(-8, D3 + 9, K.Z - 14) }, "FF6F61", 0.45)
	part("FlagPole", cf(-40, CT + 18, -142), V(0.9, 13, 0.9), "A9713F", Enum.Material.Wood)
	part("FlagPole", cf(-8, D3 + 4.5, K.Z - 14), V(0.9, 10, 0.9), "A9713F", Enum.Material.Wood)
	-- the rival architects' island: five small castles, very kickable
	do
		local at = cf(-150, ground(-150, -156), -156)
		local m = W.FK.puzzle("KickCastles", at, { Kind = "Smash", Banana = "kick", Done = "DEMOLISHED!", Card = "KICK THEM ALL", Icon = "🏰", Near = 46 }, {}, W.geo)
		for i = 0, 4 do
			local a = i / 5 * 2 * PI + 0.4
			local x, z = -150 + 20 * math.cos(a), -156 + 20 * math.sin(a)
			local c = cf(x, ground(x, z) - 0.1, z, i * 40)
			local s = W.FK.smash("SandCastle" .. i, c, m, { Light = true, Sound = "pot" })
			for k, q in { { -3.6, 0, -3.6 }, { 3.6, 0, -3.6 }, { -3.6, 0, 3.6 }, { 3.6, 0, 3.6 } } do put("I6_MiniTower", c * CFrame.new(q[1], 0, q[3]) * CFrame.Angles(0, k, 0), { solo = true, parent = s }) end
			for k = 0, 3 do put("I6_MiniBlock", c * CFrame.Angles(0, k * PI / 2, 0) * CFrame.new(0, 0, -3.6), { solo = true, parent = s }) end
			put("I6_MiniTower", c * CFrame.new(0, 2, 0), { solo = true, parent = s, scale = 1.4 })
		end
	end
	on("I6_Palm_A", -172, -172, 120, nil, -1)

	---------------------------------------------------------------- under water: who lives here
	local function reef(x: number, z: number, n: number, r: number)
		for i = 1, n do
			local a, d = rng:NextNumber(0, 2 * PI), r * math.sqrt(rng:NextNumber())
			local px, pz = x + d * math.cos(a), z + d * math.sin(a)
			local g = ground(px, pz)
			local open = true -- the stopwatch, its rings and the bunch stay clear
			for _, c in { { 52, 184 }, { 84, 184 }, { 64, 172 }, { 92, 160 }, { 118, 146 }, { 140, 168 }, { 134, 198 }, { 106, 214 }, { 78, 206 }, { 62, 190 } } do
				if (px - c[1]) ^ 2 + (pz - c[2]) ^ 2 < 100 then open = false end
			end
			if g < -9 and open then
				local k = ({ "C5_Branch", "C5_Fan", "C5_Tube", "C5_Anemone", "C5_Brain", "C5_Branch", "S5_RockA", "S5_RockB" })[i % 8 + 1]
				put(k, cf(px, g - 0.5, pz, i * 67), { solo = true, ghost = k ~= "C5_Brain" and string.sub(k, 1, 2) == "C5", scale = rng:NextNumber(1.2, 2.2) })
			end
		end
	end
	for _, r in { { 40, 170, 18, 34 }, { -60, 150, 16, 34 }, { 118, 150, 16, 30 }, { 150, -150, 16, 40 }, { -170, -60, 12, 26 }, { 210, -40, 12, 30 }, { -110, 130, 10, 24 } } do reef(r[1], r[2], r[3], r[4]) end
	for i = 1, 22 do
		local a, d = i * 2.4, 150 + (i * 53) % 130
		local x, z = d * math.cos(a), d * math.sin(a)
		local g = ground(x, z)
		if g < -24 then put("C5_Kelp", cf(x, g - 0.5, z, i * 50), { ghost = true, solo = true, scale = 1.1 + i % 3 * 0.3, tag = "Sway", attrs = { AngleDeg = 3, Period = 4.4 + i % 3, Rooted = true } }) end
	end
	for _, f in { { "Tang", 9, 60, 178, 60 }, { "Angel", 6, -50, 160, 50 }, { "Clown", 8, 110, 150, 46 }, { "Jelly", 6, 150, -150, 60 }, { "Puffer", 3, -150, -20, 50 }, { "Tang", 8, 190, -40, 60 }, { "Banana", 2, 40, 190, 60 } } do
		W.FK.fish(f[1], f[2], cf(f[3], -20, f[4]), V(f[5], 16, f[5]), W.deco, 1.1, 8)
	end
	for i = 0, 11 do
		local a = i * 0.9
		local x, z = 60 * math.cos(a) + 30, 40 * math.sin(a) + 176
		W.FK.shaft(L(x, 0, z), L(x - 10, -36, z + 6), 6, 16, W.deco)
	end

	---------------------------------------------------------------- fourteen bunches
	W.bunch("palm", "Beach Day", "Bounce up the parasols to the tall palm", 33, 50, 256)
	W.bunch("fast", "Fast Fish", "Ring the stopwatch on the sea floor. You will need fins", 84, -18, 184)
	W.bunch("duck", "Sitting Duck", "Three ducks in a row, and a rock with a view", -100, 43, 178)
	W.bunch("wall", "Rampart Run", "Somebody left a stopwatch on the castle wall", -71, K.Y + 39.6, 34)
	W.bunch("choir", "Great Hall Choir", "The castle has a hall, the hall has a choir", K.X, K.Y + 12, K.Z, { view = V(0.3, 0.5, 1) })
	W.bunch("king", "King of the Castle", "The top of the sandcastle", K.X, D3 + 6, K.Z)
	W.bunch("bottle", "Storm in a Bottle", "There is a ship in that bottle, and a storm", -152, ground(-152, 34) + 6, 34)
	W.bunch("crabs", "Crab Rave", "Three crabs own the east beach", 180, ground(180, 62) + 6, 62)
	W.bunch("hold", "Captain's Snacks", "Cargo is blocking the hole in the wreck. Dash", SX + 2, sg + 9, SZ - 6, { view = V(-1, 0.2, 0.1) })
	W.bunch("nest", "Crow's Nest", "Only a fish can jump as high as that mast", SX, sg + 4 + 62, SZ + 14)
	W.bunch("whale", "Bless You", "The whale has a cold. Stand well back. Or do not", WX - 4.9, 58, WZ - 11)
	W.bunch("column", "The Tall Drink", "Swim up the water that stands by itself, and leap", CX, CT + 14, CZ)
	W.bunch("sky", "Cloud Nine", "Follow the islets that float", -44, CT + 18, -150)
	W.bunch("kick", "Planning Permission", "The little castles in the north-west have none", -150, ground(-150, -156) + 7, -156)
	W.finish(K.X, D3 + 6, K.Z, V(12, 10, 12))
	_, _ = palm, stack
	for i = 1, 18 do
		local a, r = i * 2.4, 420 + (i * 97) % 420
		put("H_Cloud_" .. ({ "A", "B", "C", "D" })[i % 4 + 1], cf(r * math.cos(a), 120 + (i * 37) % 90, r * math.sin(a), i * 50), { ghost = true, solo = true, scale = 1.2 + (i % 5) * 0.3, noShadow = true })
	end
	return W.done()
end
