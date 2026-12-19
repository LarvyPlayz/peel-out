-- Tidepeel Isles: a warm sea, and on it and under it what a giant left on the beach. A sandcastle the size of a hill in the middle; round it a message
-- in a bottle, a wreck, a whale with a cold, three geysers on one pipe. Eat a Fin Fruit and you are a fish (FeatureLib/FinFruit).
-- The sea goes down in three bands (docs/nintendo-pass.md): the sunny reef (to -40), the Blue past its edge, where the giant's lost things lie (-100), and
-- the Crack, a trench along the west and north (-182). Under the castle is the Sunken Hall, a cave with air in it and four ways in: the arch in the
-- reef's cliff, a hole in the reef that blows (fish only), the well in the castle yard, and a tunnel to the trench somebody has walled up.
-- Sea level is y 0.
return function(W, _fetch)
	local V, hex = Vector3.new, W.hex
	local put, cf, L, part = W.put, W.cf, W.L, W.part
	local CS = game:GetService("CollectionService")
	local terrain = workspace.Terrain
	local PI = math.pi
	local O = V(12000, 200, 6000)
	W.map("TidepeelIsles", O, { DisplayName = "Tidepeel Isles", LightingPreset = "ISLES", FinishLast = false, FallDepth = 240, Goal = "Find all 19 bunches, over the water and under it" })
	local solo, ghost = { solo = true }, { solo = true, ghost = true }
	local rng = Random.new(11)
	local SAND = "F0D7A0"

	---------------------------------------------------------------- the sea floor and the islands (terrain)
	local isles = { -- x, z, radius of the flat part, its height, how far the beach runs out
		{ 0, 250, 46, 5, 30 }, { 0, -30, 104, 6, 30 }, { -180, 62, 50, 4, 26 }, { 180, 62, 46, 4, 26 }, { -150, -156, 34, 4, 24 },
		{ -10, 190, 9, 2.4, 16 }, { 12, 160, 8, 2.2, 16 }, { -8, 128, 9, 2.4, 16 }, { 30, 204, 8, 2.4, 14 }, { 96, -150, 9, 2.4, 16 }, { -166, -46, 22, 3, 22 },
	}
	local function smooth(a: number, b: number, x: number): number
		local t = math.clamp((x - a) / (b - a), 0, 1)
		return t * t * (3 - 2 * t)
	end
	local reefs = { { 30, 50, 150 }, { 44, 200, 124 }, { 176, -90, 138 }, { 130, 90, 150 } } -- x, z, r: where the sea is shallow. The rest is the Blue
	local crack = { V(-236, 0, 262), V(-280, 0, 150), V(-292, 0, 10), V(-262, 0, -120), V(-196, 0, -226), V(-70, 0, -284), V(70, 0, -290), V(190, 0, -300) }
	local function segDist(x: number, z: number): number
		local best = 1e9
		for i = 1, #crack - 1 do
			local a, b = crack[i], crack[i + 1]
			local dx, dz = b.X - a.X, b.Z - a.Z
			local t = math.clamp(((x - a.X) * dx + (z - a.Z) * dz) / (dx * dx + dz * dz), 0, 1)
			best = math.min(best, math.sqrt((x - a.X - dx * t) ^ 2 + (z - a.Z - dz * t) ^ 2))
		end
		return best
	end
	local function bed(x: number, z: number): number -- the sea floor without the islands
		local edge = 1e9
		for _, r in reefs do edge = math.min(edge, math.sqrt((x - r[1]) ^ 2 + (z - r[2]) ^ 2) - r[3]) end
		edge += 13 * math.noise(x * 0.022, z * 0.022, 9) + 5 * math.noise(x * 0.07, z * 0.07, 4)
		local shelf = -33 + 5 * math.noise(x * 0.014, z * 0.014, 2) + 1.6 * math.noise(x * 0.05, z * 0.05, 7)
		local blue = -100 + 9 * math.noise(x * 0.012, z * 0.012, 6) + 2.5 * math.noise(x * 0.06, z * 0.06, 1)
		local h = shelf + (blue - shelf) * smooth(-2, 26, edge)
		local t = segDist(x, z) + 6 * math.noise(x * 0.04, z * 0.04, 8)
		return h + (-182 + 4 * math.noise(x * 0.05, z * 0.05, 3) - h) * smooth(27, 13, t)
	end
	local function ground(x: number, z: number): number
		local h = bed(x, z)
		local floor = h
		for _, s in isles do
			local d = math.sqrt((x - s[1]) ^ 2 + (z - s[2]) ^ 2) + 5 * math.noise(x * 0.03, z * 0.03, s[3])
			local k = smooth(s[3] + s[5] * 1.7, s[3], d)
			if k > 0 then h = math.max(h, floor + (s[4] - floor) * k + (if k > 0.97 then 0.5 * math.noise(x * 0.06, z * 0.06, 4) else 0)) end
		end
		return h
	end
	-- the caves: tubes { a, b, radius } and rooms { centre, radii }. < 0 is hollow
	local MOUTH, HALL, LANDING, SHAFT = V(-108, -66, 142), V(8, -74, -20), V(54, -46, -30), V(57, 0, -30)
	local tubes = {
		{ MOUTH, V(-74, -66, 108), 11 }, { V(-74, -66, 108), V(-44, -72, 52), 10 }, { V(-44, -72, 52), V(-20, -74, 6), 11 },
		{ V(58, -24, 100), V(44, -52, 62), 8.5 }, { V(44, -52, 62), V(22, -70, 16), 9 },
		{ V(0, -88, -58), V(-14, -102, -116), 10 }, { V(-14, -102, -116), V(-36, -124, -180), 10 }, { V(-36, -124, -180), V(-66, -146, -262), 11 },
		{ V(SHAFT.X, -46, SHAFT.Z), V(SHAFT.X, 14, SHAFT.Z), 9.6 },
		{ V(-196, -164, -226), V(-158, -158, -196), 9 },
	}
	local rooms = { { HALL, V(54, 37, 46) }, { V(-146, -156, -186), V(25, 19, 25) } }
	local function hollow(p: Vector3): number
		local best = 1e9
		for _, t in tubes do
			local ab = t[2] - t[1]
			local u = math.clamp((p - t[1]):Dot(ab) / ab:Dot(ab), 0, 1)
			best = math.min(best, (p - t[1] - ab * u).Magnitude - t[3])
		end
		for _, r in rooms do
			local q = (p - r[1]) / r[2]
			best = math.min(best, (q.Magnitude - 1) * math.min(r[2].X, r[2].Y, r[2].Z))
		end
		local l = p - LANDING -- a flat-floored room on the east side of the hall: the floor of it is just over the water
		best = math.min(best, math.max(math.abs(l.X) - 20, math.abs(l.Z) - 21, -11 - l.Y, l.Y - 12))
		if best > -9 and best < 9 then best += 3.4 * math.noise(p.X * 0.06, p.Y * 0.08, p.Z * 0.06) + 1.4 * math.noise(p.X * 0.17, p.Y * 0.17, p.Z * 0.17) end
		if math.abs(l.X) < 20 and math.abs(l.Z) < 21 and l.Y < -11 and l.Y > -30 and p.X > 36 then best = math.max(best, 4) end -- solid under the landing
		return best
	end
	do
		local MAT = Enum.Material
		-- our own sand and reef rock: free slots, so the Canopy's river sand keeps its colour (custom slots are painted through SolidMaterialIndex)
		local taken = {}
		local function slotFor(material: Enum.Material, variant: string, color: string): number
			local free
			for i = 23, 62 do
				local q = terrain:GetMaterialSlot(i)
				local v = q and (if typeof(q) == "table" then q.MaterialVariant or q[2] else nil)
				if not taken[i] and v == variant then free = i break end
				if not taken[i] and not q and not free then free = i end
			end
			assert(free, "no free terrain slot")
			taken[free] = true
			terrain:SetMaterialSlot(free, material, variant, hex(color))
			return free
		end
		local slot, rock = slotFor(MAT.Sand, "L2_Sand", SAND), slotFor(MAT.Rock, "L2_Rock", "8E88B4")
		local RES, SX, SY, LOW = 4, 664, 224, -204
		local base = O + V(-SX / 2, LOW, -SX / 2)
		base = V(math.floor(base.X / 4) * 4, math.floor(base.Y / 4) * 4, math.floor(base.Z / 4) * 4)
		local n, ny = SX / RES, SY / RES
		for x0 = 0, n - 1, 8 do
			local w = math.min(8, n - x0)
			local idx, occ = table.create(w), table.create(w)
			for i = 1, w do
				idx[i], occ[i] = table.create(ny), table.create(ny)
				for j = 1, ny do idx[i][j], occ[i][j] = table.create(n), table.create(n) end
				local x = base.X - O.X + (x0 + i - 0.5) * RES
				for k = 1, n do
					local z = base.Z - O.Z + (k - 0.5) * RES
					local h = ground(x, z)
					local steep = math.abs(ground(x + 3, z) - h) + math.abs(ground(x, z + 3) - h) > 4.6
					local caves = x > -210 and x < 92 and z > -290 and z < 166
					for j = 1, ny do
						local y = base.Y - O.Y + (j - 1) * RES
						local o = math.clamp((h - y) / RES, 0, 1)
						local mat = if steep and h < -6 or h - y > 9 then rock else slot
						if o > 0 and caves and y > -190 then
							local c = hollow(V(x, y + RES / 2, z))
							if c < 4 then
								o = math.min(o, math.clamp(c / RES + 0.5, 0, 1))
								mat = rock
							end
						end
						occ[i][j][k], idx[i][j][k] = o, if o > 0 then mat else 1
					end
				end
			end
			terrain:WriteVoxelChannels(Region3.new(base + V(x0 * RES, 0, 0), base + V((x0 + w) * RES, SY, SX)), RES, { SolidMaterialIndex = idx, SolidOccupancy = occ })
			task.wait()
		end
	end

	---------------------------------------------------------------- the sea
	local HALF = 318
	local sea = W.FK.diveBox(CFrame.new(L(0, -102, 0)), V(HALF * 2, 204, HALF * 2), W.geo, { L(20, -28, 180), L(-40, -30, 150), L(120, -30, -120), L(150, -28, -150), L(100, -28, 170), L(190, -28, -50), -- the reef
		L(-96, -64, 122), L(-58, -68, 80), L(-10, -78, 10), L(20, -84, -50), L(-20, -106, -136), L(-50, -134, -214), -- the caves
		L(-200, -92, 120), L(-150, -92, 220), L(-230, -120, -60), L(-190, -160, -214), L(30, -170, -286), L(-284, -170, 60), L(-110, -92, -170) }, false) -- the Blue and the Crack
	local function block(name: string, at: Vector3, size: Vector3, push: Vector3?)
		local p = part(name, cf(at.X, at.Y, at.Z), size, "FFFFFF", nil, { Transparency = 1, CanCollide = false, CanQuery = false, CastShadow = false })
		p:SetAttribute("Push", push)
		p.Parent = sea
	end
	local POOL = -58 -- the water's surface in the Sunken Hall
	block("DryHall", V(18, POOL + 18, -22), V(132, 36, 100))
	block("DryShaft", V(SHAFT.X, POOL + 32, SHAFT.Z), V(30, 64, 30))
	block("CurrentReef", V(50, -40, 80), V(30, 50, 54), V(7.4, 20.5, 23)) -- the hole in the reef blows out, harder than a monkey can swim (25) and softer than a fish (Config.Fish.Speed 36)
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
	for i, y in { -46, -72, -98 } do -- seen from above, the deep is dark (FeatureLib/Dive puts these away when you are under)
		CS:AddTag(part("DepthSheet", cf(0, y, 0), V(HALF * 2, 0.2, HALF * 2), ({ "1B6FB4", "124E93", "0B2F6C" })[i], Enum.Material.SmoothPlastic, { Transparency = 0.55, CanCollide = false, CanQuery = false, CastShadow = false }), "DepthSheet")
	end
	for _, w in { { HALF + 2, 0, 4, HALF * 2 }, { -HALF - 2, 0, 4, HALF * 2 }, { 0, HALF + 2, HALF * 2, 4 }, { 0, -HALF - 2, HALF * 2, 4 } } do
		part("Edge", cf(w[1], -40, w[2]), V(w[3], 340, w[4]), "FFFFFF", nil, { Transparency = 1, CanQuery = false, CastShadow = false })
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
	W.peelway(cf(0, ground(0, 276) - 0.2, 276), { home = true, out = V(0, 34, -26) })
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
	for _, f in { { 30, 204 }, { -8, 128 }, { 96, -150 }, { -138, 34 }, { 142, 88 }, { -150, -60 }, { -84, 36 } } do fin(f[1], f[2]) end

	on("I6_Starfish", 12, 160, 40, nil, 0.1)
	on("I6_Scallop", -12, 192, 10)
	duck(-52, 222, 15, 60) -- three ducks in a row: the dry way west, to the bottle
	duck(-78, 200, 18, 40)
	duck(-104, 176, 22, 20)
	duck(-128, 146, 18, 0)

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
	W.trial("wall", cf(-52, K.Y + 18, 36), { V(-36, K.Y + 23, 36), V(0, K.Y + 32, 36), V(38, K.Y + 23, 36), V(72, K.Y + 23, 8), V(72, K.Y + 23, -20) }, 14, "Coconut")
	do -- the well in the yard: look down it. Somebody is doing laundry, or it is a geyser
		for i = 0, 9 do
			local a = i / 10 * 2 * PI
			put("I6_MiniBlock", cf(SHAFT.X + 10.6 * math.cos(a), K.Y - 0.4, SHAFT.Z + 10.6 * math.sin(a), -math.deg(a) + 90), { solo = true, scale = 1.5 })
		end
		W.geyser(SHAFT.X, LANDING.Y - 11, SHAFT.Z, 70, { period = 8, erupt = 5.4, scale = 1.1 })
	end

	---------------------------------------------------------------- west: the message in the bottle (2D, and you swim it)
	do
		local at = L(-184, 4 + 31, 60)
		local face = CFrame.lookAlong(at, V(1, 0, 0.36).Unit) -- out toward the player's camera; +x of the stage is the player's left
		put("I7_Bottle", face, { solo = true })
		local lip = (face * CFrame.new(-66, 0, 0)).Position - O -- its open neck
		on("I7_Cork", lip.X + 6, lip.Z + 16, 40)
		-- up to the neck: the parasol somebody planted by it
		parasol(lip.X + 13, lip.Z + 4, 13, 22)
		local out = (V(0, 0, -30) - V(-184, 0, 60)).Unit
		local stage = W.FK.stage2d({
			name = "Bottle", mode = "swim", cf = face, size = Vector2.new(86, 44), view = Vector2.new(60, 36), entry = Vector2.new(-40, 8), exit = Vector2.new(39, -14.5), banana = "bottle", mini = "Shrimp", door = "Hole",
			entryMouth = (face * CFrame.new(-63, 0, 0)).Position, exitMouth = (face * CFrame.new(40, 33, -4)).Position, exitFling = out * 26 + V(0, 40, 0),
			items = {
				{ x = -28, y = -13, w = 5.4, h = 18, kind = "solid" }, { x = -14, y = 14, w = 5.4, h = 18, kind = "solid" }, -- up, then down
				{ x = -2, y = -15.5, w = 20, h = 11, kind = "solid" }, -- the little wreck
				{ x = -3, y = 2, w = 4, h = 4, kind = "hazard", move = { dx = 0, dy = 13, period = 4.4, phase = 0 } }, -- a jelly on its way up and down
				{ x = 12, y = 15, w = 5.4, h = 16, kind = "solid" }, { x = 12, y = -17, w = 5.4, h = 14, kind = "solid" }, -- a gate of coral
				{ x = 12, y = 0, w = 2.4, h = 2.4, kind = "check" },
				{ x = 22, y = -17, w = 8, h = 34, kind = "push", px = 0, py = 60 }, -- the scallop's bubbles
				{ x = 19, y = 10, w = 4, h = 4, kind = "hazard" }, { x = 27, y = 15.5, w = 4, h = 4, kind = "hazard" }, -- urchins
				{ x = 33, y = -2, w = 14, h = 3.4, kind = "solid" }, -- a ledge over the plug
				{ x = 27, y = -11, w = 9, h = 6, kind = "hazard", move = { dx = 9, dy = 0, period = 5.4, phase = 0 } }, -- the angler minds it
				{ x = -20, y = -17.5, w = 2.6, h = 2.6, kind = "mini" }, { x = -8, y = -7.4, w = 2.6, h = 2.6, kind = "mini" }, { x = 37, y = 9, w = 2.6, h = 2.6, kind = "mini" },
				{ x = 26, y = 17.5, w = 2.4, h = 2.4, kind = "hazard", move = { dx = 10, dy = 0, period = 3.6, phase = 1 } }, -- small jelly
			},
		}, W.geo)
		local function in2(asset: string, x: number, y: number, z: number?, item: number?, o: { [string]: any }?)
			local t = o or {}
			t.ghost, t.solo, t.parent = true, true, if item then stage else nil
			local m = put(asset, face * CFrame.new(x, y, z or -3), t)
			if item then m.Name = "Item" .. item end
			return m
		end
		in2("I7_BtCoralUp", -28, -22) in2("I7_BtCoralDown", -14, 23)
		in2("I7_BtWreck", -2, -10, -2.4)
		in2("I7_BtJelly", -3, 2, nil, 4)
		in2("I7_BtCoralDown", 12, 23, nil, nil, { scale = 0.9 }) in2("I7_BtCoralUp", 12, -24.4, nil, nil, { scale = 0.8 })
		in2("I7_BtShell", 22, -22)
		for _, u in { { 19, 10 }, { 27, 15.5 } } do in2("I7_BtUrchin", u[1], u[2], nil, nil, { scale = 0.9 }) end
		for i = 0, 2 do in2("C5_Brain", 28.5 + i * 4.6, -2.6, nil, nil, { scale = 0.62 }) end
		in2("I7_BtAngler", 27, -11, nil, 12, { scale = 0.66 })
		in2("I7_BtPlug", 39, -19)
		in2("I7_BtJelly", 26, 17.5, nil, 16, { scale = 0.42 })
		for i, k in { { -37, 1 }, { -21, 0.7 }, { 6, 0.8 }, { 17, 0.6 }, { 33, 0.7 } } do in2("C5_Kelp", k[1], -22.5, -1 - i % 2 * 3.4, nil, { scale = k[2], tag = "Sway", attrs = { AngleDeg = 4, Period = 3.6 + i * 0.4, Rooted = true } }) end
		do -- the scallop's bubbles, and the air the whole bottle is full of
			local b = part("StageBubbles", face * CFrame.new(22, -19, -3), V(6, 1, 2), "FFFFFF", nil, { Transparency = 1, CanCollide = false, CanQuery = false })
			local e = Instance.new("ParticleEmitter")
			e.Texture, e.Rate, e.Lifetime, e.Speed, e.SpreadAngle, e.Size, e.Transparency, e.Parent = "rbxasset://textures/particles/sparkles_main.dds", 34, NumberRange.new(1, 1.25), NumberRange.new(15, 19), Vector2.new(5, 5), NumberSequence.new(0.7, 1.5), NumberSequence.new(0.15, 1), b
			W.FK.fish("Tang", 5, face * CFrame.new(0, 6, 2), V(70, 24, 3), W.deco, 0.5, 5)
		end
		for _, x in { -30, 0, 30 } do
			local l = Instance.new("SpotLight")
			l.Color, l.Range, l.Angle, l.Brightness, l.Face, l.Parent = hex("D9F8FF"), 48, 110, 1.5, Enum.NormalId.Front, part("StageLight", face * CFrame.new(x, 20, -14) * CFrame.Angles(math.rad(-30), PI, 0), V(1, 1, 1), "FFFFFF", nil, { Transparency = 1, CanCollide = false, CanQuery = false })
		end
		W.spot("Bottle", CFrame.lookAt(L(-136, ground(-136, 40) + 1, 40), L(lip.X, ground(-136, 40) + 1, lip.Z)))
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
		W.snap(W.trial("fast", cf(52, ground(52, 184) + 1, 184), out, 7.8, "Shrimp")) -- 6.4 s when a fish swam 44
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
	do
		local n = cf(0, 0, 0, 24):VectorToWorldSpace(V(0, 0, -12))
		W.geyser(WX + n.X, 10.4, WZ + n.Z, 40, { period = 6.4, erupt = 4.2, scale = 0.8, rim = false })
	end

	---------------------------------------------------------------- north-west: three geysers on one pipe. Knock the lids of two shut and the third goes to the sky
	local CT = 94
	W.geyser(-172, ground(-172, -34), -34, 30, { group = "pipe", gain = 1.12, lid = true, lidYaw = 20, period = 7.5, offset = 0 })
	W.geyser(-182, ground(-182, -56), -56, 30, { group = "pipe", gain = 1.12, lid = true, lidYaw = -70, period = 7.5, offset = 2.5 })
	W.geyser(-158, ground(-158, -57), -57, 30, { group = "pipe", gain = 1.12, period = 7.5, offset = 5 })
	on("I6_Palm_A", -186, -40, 120, { scale = 0.7 }, -1)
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
	do -- the rival architects' island: they left in a hurry. A way down to the trench for whoever has fins
		for i = 0, 4 do
			local a = i / 5 * 2 * PI + 0.4
			local x, z = -150 + 18 * math.cos(a), -156 + 18 * math.sin(a)
			local c = cf(x, ground(x, z) - 0.1, z, i * 40)
			local q = W.FK.smash("SandCastle" .. i, c, W.geo, { Light = true, Sound = "pot" })
			for k, d in { { -3.6, 0, -3.6 }, { 3.6, 0, -3.6 }, { -3.6, 0, 3.6 }, { 3.6, 0, 3.6 } } do put("I6_MiniTower", c * CFrame.new(d[1], 0, d[3]) * CFrame.Angles(0, k, 0), { solo = true, parent = q }) end
			for k = 0, 3 do put("I6_MiniBlock", c * CFrame.Angles(0, k * PI / 2, 0) * CFrame.new(0, 0, -3.6), { solo = true, parent = q }) end
			put("I6_MiniTower", c * CFrame.new(0, 2, 0), { solo = true, parent = q, scale = 1.4 })
		end
		fin(-150, -156)
		on("I6_Palm_A", -172, -172, 120, nil, -1)
	end

	---------------------------------------------------------------- under water
	local function glow(m: Model, color: string, range: number, k: number)
		local p = m:FindFirstChildWhichIsA("BasePart", true)
		if p then W.light(p, color, range, k) end
	end
	local busy = { { 52, 184 }, { 84, 184 }, { 64, 172 }, { 92, 160 }, { 118, 146 }, { 140, 168 }, { 134, 198 }, { 106, 214 }, { 78, 206 }, { 62, 190 }, { 58, 100 }, { 50, 84 } } -- what must stay clear: the race, the blowing hole
	local function scatter(x: number, z: number, n: number, r: number, kinds: { string }, lo: number, hi: number, deepest: number, shallowest: number, light: { any }?)
		for i = 1, n do
			local a, d = rng:NextNumber(0, 2 * PI), r * math.sqrt(rng:NextNumber())
			local px, pz = x + d * math.cos(a), z + d * math.sin(a)
			local g = ground(px, pz)
			local open = g < shallowest and g > deepest and math.abs(ground(px + 4, pz) - g) + math.abs(ground(px, pz + 4) - g) < 5
			for _, c in busy do if (px - c[1]) ^ 2 + (pz - c[2]) ^ 2 < 120 then open = false end end
			if open then
				local k = kinds[(i - 1) % #kinds + 1]
				local solid_ = k == "R7_Table" or k == "R7_Brain" or k == "C5_Brain" or string.sub(k, 1, 3) == "S5_" or k == "R7_Spire"
				local sway = k == "R7_Kelp" or k == "C5_Kelp"
				local m = put(k, cf(px, g - 0.6, pz, i * 67), { solo = true, ghost = not solid_, scale = rng:NextNumber(lo, hi), tag = if sway then "Sway" else nil, attrs = if sway then { AngleDeg = 2.4, Period = 4.4 + i % 4, Rooted = true } else nil })
				if light and i % light[4] == 0 then glow(m, light[1], light[2], light[3]) end
			end
		end
	end
	local REEF = { "R7_Garden", "R7_Table", "C5_Branch", "R7_Tubes", "C5_Anemone", "R7_Brain", "R7_Fan", "C5_Tube", "R7_Pillar", "C5_Fan", "R7_Garden", "S5_RockA" }
	for _, r in { { 40, 170, 20, 34 }, { -24, 152, 15, 30 }, { 118, 176, 18, 40 }, { 150, -150, 16, 40 }, { 206, 0, 12, 40 }, { 214, -110, 14, 44 }, { 60, 230, 12, 34 }, { 170, 150, 12, 36 }, { 24, 118, 9, 22 } } do
		scatter(r[1], r[2], r[3], r[4], REEF, 0.8, 1.35, -48, -10)
	end
	-- the reef's edge: pillars and fans lean out over the drop
	for i, e in { { -62, 178 }, { -66, 130 }, { -74, 206 }, { -96, 84 }, { -52, 246 } } do
		on(({ "R7_Fan", "R7_Pillar", "R7_Tubes" })[i % 3 + 1], e[1], e[2], i * 80, { ghost = true, scale = 1.2 }, -1)
	end
	-- the Blue: what the giant lost, and the kelp that grew up round it
	on("R7_Mask", -176, 206, 38, nil, -1)
	on("R7_Flipper", -238, 116, 200, nil, -3)
	on("R7_Duck", -120, -198, 60, nil, -1)
	on("R7_Anchor", -92, 226, 20, nil, -1)
	on("R7_Anchor", 84, -232, 130, nil, -1)
	for _, k in { { -206, 150, 9, 30 }, { -140, 240, 8, 34 }, { -110, 104, 5, 18 }, { -226, 20, 7, 30 }, { -90, -196, 6, 34 }, { 10, -230, 7, 40 } } do scatter(k[1], k[2], k[3], k[4], { "R7_Kelp", "R7_Kelp", "R7_Garden" }, 0.85, 1.25, -112, -60) end
	for _, k in { { -170, 170, 10, 60 }, { -220, -60, 8, 40 }, { -60, -220, 8, 50 }, { 120, -250, 6, 40 } } do scatter(k[1], k[2], k[3], k[4], { "R7_Garden", "R7_Tubes", "S5_RockB", "R7_Fan", "R7_GlowPod" }, 0.9, 1.6, -116, -60, { "7FE8FF", 22, 1.2, 5 }) end
	for i, q in { { -210, 250, 10 }, { -252, -10, 70 }, { -30, -240, 160 }, { 128, -268, 220 } } do on("R7_Spire", q[1], q[2], q[3], { scale = 0.9 + i * 0.06 }, -4) end
	-- he was here. Nobody knows how long ago
	for _, q in { { -86, 150, 250 }, { -146, 118, 60 }, { -232, -96, 110 }, { -24, -262, 170 } } do glow(on("R7_Statue", q[1], q[2], q[3], nil, -2), "9BE8FF", 26, 0.8) end
	-- the Crack: no daylight. Everything down there brings its own
	for i = 1, #crack - 1 do
		local a, b = crack[i], crack[i + 1]
		for k = 0, 5 do
			local p = a:Lerp(b, (k + 0.5) / 6)
			local s = if (i + k) % 2 == 0 then 1 else -1
			local d = (b - a).Unit
			local x, z = math.clamp(p.X - d.Z * 10 * s, -306, 306), math.clamp(p.Z + d.X * 10 * s, -306, 306)
			local kind = ({ "R7_GlowPod", "R7_GlowFern", "R7_Crystals" })[(i + k) % 3 + 1]
			glow(on(kind, x, z, i * 40 + k * 70, { ghost = true, scale = 1.1 + (k % 3) * 0.3 }, -0.8), ({ "5BE8FF", "FF6FD0", "9C8CFF" })[(i + k) % 3 + 1], 30, 2.2)
		end
	end

	---------------------------------------------------------------- the Sunken Hall
	local arch = CFrame.lookAt(L(MOUTH.X - 2, 0, MOUTH.Z + 2), L(MOUTH.X - 60, 0, MOUTH.Z + 60))
	put("R7_Arch", CFrame.new(V(0, O.Y * 0 + MOUTH.Y - 12.5, 0)) * arch, solo)
	for _, g in { { -100, -75, 128, "7FE8FF" }, { -60, -78, 84, "7FE8FF" }, { -30, -84, 32, "FF8FDc" }, { 40, -60, 56, "7FE8FF" }, { -12, -110, -104, "FF8FDC" }, { -40, -133, -196, "7FE8FF" }, { -60, -152, -244, "FF8FDC" } } do
		glow(put(if g[4] == "7FE8FF" then "R7_GlowPod" else "R7_GlowFern", cf(g[1], g[2], g[3], g[1]), { solo = true, ghost = true }), string.upper(g[4]), 28, 2)
	end
	do
		local s0 = part("HallWater", cf(16, POOL, -20), V(112, 0.3, 92), "39B8D8", Enum.Material.Glass, { Transparency = 0.45, CanCollide = false, CanQuery = false, CastShadow = false })
		skin(s0, 34, 44, 1.5, 0.75)
		W.light(part("HallSun", cf(10, POOL + 13, -20), V(1, 1, 1), "FFFFFF", nil, { Transparency = 1, CanCollide = false, CanQuery = false }), "9BF0FF", 60, 2.2)
		W.light(part("LandingSun", cf(LANDING.X - 6, LANDING.Y + 6, LANDING.Z + 8), V(1, 1, 1), "FFFFFF", nil, { Transparency = 1, CanCollide = false, CanQuery = false }), "FFE3B0", 46, 2)
		W.FK.shaft(L(SHAFT.X, 8, SHAFT.Z), L(SHAFT.X, LANDING.Y - 10, SHAFT.Z), 10, 20, W.deco) -- daylight down the well
		for i, t in { { -8, -38, -34, 1 }, { 18, -37, -40, 0.8 }, { 2, -37, 2, 0.7 }, { 28, -38, -4, 0.9 }, { -26, -44, -16, 0.7 } } do put("R7_Stalactite", cf(t[1], t[2] + 2, t[3], i * 70), { solo = true, scale = t[4] }) end
		local fy = LANDING.Y - 11.4
		put("R7_Statue", cf(LANDING.X + 12, fy - 1, LANDING.Z + 13, 40), { solo = true, scale = 0.62 })
		put("C5_Chest", cf(LANDING.X - 4, fy, LANDING.Z + 14, 200), { solo = true, scale = 1.2 })
		glow(put("R7_Crystals", cf(LANDING.X - 12, fy, LANDING.Z - 13, 20), { solo = true, scale = 0.9 }), "9C8CFF", 24, 1.8)
		W.peelway(cf(LANDING.X - 10, fy, LANDING.Z + 2, 90), { link = "hall", scale = 0.8, out = V(-18, 30, 0) }) -- back up to the start beach
	end
	W.peelway(cf(-30, ground(-30, 238) - 0.2, 238, -30), { link = "hall", scale = 0.8 })
	-- walled up long ago: the way on down to the trench. The fish that minds it has a temper
	W.boomWall("TrenchWall", cf(-13, -113, -112, 12), 3, 4, "THE WAY DOWN IS OPEN!", { wet = true, color = "8E88B4", view = V(0.2, 0.25, 1) })
	W.boomer("Puff", cf(-30, -84, 18, 40), { Fuse = 11, Range = 260 })
	W.boomer("Puff", cf(-120, -86, 170, 10), { Fuse = 9 })

	---------------------------------------------------------------- three pearls open the seal in the trench
	do
		local sealAt = CFrame.lookAt(L(-190, -160, -221), L(-230, -160, -253))
		local door = put("R7_Door", sealAt, { solo = true, scale = 1.12 })
		door.Name = "TrenchSeal"
		door:SetAttribute("Slide", sealAt.RightVector * 23)
		door:SetAttribute("View", V(-0.8, 0.15, -0.6))
		local function clam(x: number, z: number, yaw: number, off: number): Vector3
			local at = cf(x, ground(x, z) - 0.6, z, yaw)
			local m = W.group("Snapper", at)
			put("R7_ClamBase", at, { solo = true, parent = m })
			put("R7_ClamLid", at * CFrame.new(0, 5, 7), { solo = true, ghost = true, parent = m }).Name = "Lid"
			part("Mouth", at * CFrame.new(0, 6, -1), V(15, 7, 12), "FFFFFF", nil, { Transparency = 1, CanCollide = false, CanQuery = false }).Parent = m
			m:SetAttribute("Offset", off)
			CS:AddTag(m, "Snapper")
			return (at * CFrame.new(0, 5.4, 0)).Position
		end
		local spots = { clam(-150, 176, 200, 0), clam(34, -252, 20, 2.4), L(-294, -176, 30) }
		local keys = {}
		for _, p in spots do table.insert(keys, { cf = CFrame.new(p), size = V(8, 8, 8) }) end
		local m, parts = W.FK.puzzle("Pearls", cf(-190, -160, -221), { Kind = "All", Take = true, Door = "TrenchSeal", Done = "THE SEAL IS OPEN!", Card = "THREE PEARLS", Icon = "⚪", Near = 120 }, keys, W.geo)
		_ = m
		for i, k in parts do
			local q = put("R7_Pearl", CFrame.new(spots[i]), { solo = true, ghost = true, parent = k })
			glow(q, "FFE3F2", 20, 1.6)
		end
		-- the third lies in the open, at the bottom of the Crack. The eel's
		for i = 0, 6 do
			local e = put(if i == 0 then "F7_EelHead" else "F7_EelSeg", cf(-300 + i * 3.3, -172 - i * 1.5, 22 + math.sin(i) * 3, 90), { solo = true, ghost = true, tag = "Drift", attrs = { Offset = V(if i == 0 then 5 else 3.4 - i * 0.5, 1, 0), Period = 3.2 } })
			_ = e
		end
		glow(put("R7_Crystals", cf(-146, -172, -186, 30), { solo = true, ghost = true, scale = 1.6 }), "9C8CFF", 40, 3)
		for i, q in { { -158, -174 }, { -134, -198 }, { -132, -176 } } do glow(put("R7_GlowPod", cf(q[1], -172, q[2], i * 90), { solo = true, ghost = true, scale = 1.2 }), "5BE8FF", 26, 2) end
		put("C5_Chest", cf(-140, -172, -192, 130), { solo = true, scale = 1.8 })
	end

	---------------------------------------------------------------- who lives here
	local function swimmer(body: string, fin_: string, pts: { Vector3 }, o: { [string]: any })
		local at = CFrame.lookAt(L(pts[1].X, pts[1].Y, pts[1].Z), L(pts[2].X, pts[2].Y, pts[2].Z))
		local m = W.group("SeaRide", at)
		put(body, at, { solo = true, ghost = true, parent = m, scale = o.scale }).Name = "Body"
		for _, s in { -1, 1 } do
			local f = put(fin_ .. (if s < 0 then "L" else ""), at * CFrame.new(Vector3.new(s * o.x, o.y or 0, o.z or 0) * (o.scale or 1)), { solo = true, ghost = true, parent = m, scale = o.scale })
			f.Name = if s < 0 then "FinL" else "FinR"
		end
		local line = part("Line", at, V(1, 1, 1), "FFFFFF", nil, { Transparency = 1, CanCollide = false, CanQuery = false })
		line.Parent = m
		for i, p in pts do
			local a = Instance.new("Attachment")
			a.Name, a.Parent = "P" .. i, line
			a.WorldPosition = L(p.X, p.Y, p.Z)
		end
		for k, v in { Speed = o.speed, Ride = o.ride, Beat = o.beat, Flap = o.flap, Offset = o.offset } do m:SetAttribute(k, v) end
		CS:AddTag(m, "SeaRide")
	end
	-- the old turtle: from the beach along the reef's edge, through the giant's mask, down past the arch and round by the trench
	swimmer("F7_Turtle", "F7_TurtleFlip", { V(-72, -10, 214), V(-100, -30, 226), V(-136, -56, 226), V(-160, -70, 214), V(-192, -78, 196), V(-228, -70, 168), V(-252, -50, 142), V(-251, -24, 118), V(-222, -28, 138), V(-180, -36, 154), V(-140, -38, 160), V(-104, -26, 174), V(-80, -13, 192) }, { x = 3.4, y = -0.4, z = -2.4, speed = 13, ride = true, beat = 0.35, flap = 30, scale = 1.15 })
	for i = 0, 2 do swimmer("F7_Manta", "F7_MantaWing", { V(-120, -58, -60), V(-210, -70, -110), V(-240, -84, 0), V(-230, -66, 130), V(-160, -56, 160), V(-126, -62, 60) }, { x = 2.8, speed = 17, beat = 0.28, flap = 24, offset = i * 34, scale = 1.1 + i * 0.2 }) end
	for _, f in { { "Tang", 12, 60, -20, 178, 60 }, { "Angel", 8, -20, -20, 160, 50 }, { "Clown", 10, 110, -22, 170, 46 }, { "Tang", 10, 190, -20, -40, 60 }, { "Banana", 2, 40, -18, 190, 60 }, { "Puffer", 3, 30, -22, 230, 40 }, { "Angel", 8, -160, -66, 180, 70 }, { "Tang", 14, -200, -70, 90, 70 },
		{ "Jelly", 8, -226, -120, 60, 60 }, { "Jelly", 8, -150, -130, -230, 70 }, { "Jelly", 5, 10, -78, -20, 50 }, { "Clown", 6, 170, -20, -170, 50 } } do
		W.FK.fish(f[1], f[2], cf(f[3], f[4], f[5]), V(f[6], 18, f[6]), W.deco, if f[4] < -60 then 1.6 else 1.1, if f[1] == "Jelly" then 2 else 8)
	end
	for i = 0, 15 do -- sun through the water: on the reef, and long ones over the edge
		local a = i * 0.9
		local x, z = 64 * math.cos(a) + 30, 46 * math.sin(a) + 176
		W.FK.shaft(L(x, 0, z), L(x - 10, -36, z + 6), 6, 16, W.deco)
	end
	for i = 0, 9 do
		local x, z = -110 - (i % 4) * 30, 236 - i * 19
		W.FK.shaft(L(x, 0, z), L(x - 26, -96, z + 14), 8, 30, W.deco)
	end
	-- somebody's diving bell, left down with the light on
	for _, b in { { -214, 206 }, { -116, -150 } } do glow(on("R7_Bell", b[1], b[2], 30, nil, 5), "FFE3A0", 34, 2.2) end
	for _, b in { { -214, 206 }, { -116, -150 } } do
		local g = ground(b[1], b[2]) + 9
		local a = W.part("AirBell", cf(b[1], g, b[2]), V(4, 4, 4), "E6FCFF", Enum.Material.Glass, { Shape = Enum.PartType.Ball, Transparency = 0.6, CanCollide = false, CanQuery = false, CastShadow = false })
		a.Parent = sea
	end

	---------------------------------------------------------------- eighteen bunches
	W.bunch("palm", "Beach Day", "Bounce up the parasols to the tall palm", 33, 50, 256)
	W.bunch("fast", "Fast Food", "Stopwatch on the sea floor. Eat five shrimps before they float away", 84, -18, 184)
	W.bunch("wall", "Going Nuts", "Somebody left a stopwatch on the castle wall, under the coconuts", -71, K.Y + 39.6, 34)
	W.bunch("choir", "Great Hall Choir", "The castle has a hall, the hall has a choir", K.X, K.Y + 12, K.Z, { view = V(0.3, 0.5, 1) })
	W.bunch("king", "King of the Castle", "The top of the sandcastle", K.X, D3 + 6, K.Z)
	W.bunch("bottle", "Message in a Bottle", "Swim in by the neck of the bottle. Do not wake the angler", -134, ground(-134, 60) + 7, 60)
	W.bunch("crabs", "Crab Rave", "Three crabs own the east beach", 180, ground(180, 62) + 6, 62)
	W.bunch("hold", "Captain's Snacks", "Cargo is blocking the hole in the wreck. Dash", SX + 2, sg + 9, SZ - 6, { view = V(-1, 0.2, 0.1) })
	W.bunch("nest", "Crow's Nest", "Only a fish can jump as high as that mast", SX, sg + 4 + 62, SZ + 14)
	W.bunch("whale", "Bless You", "The whale has a cold. Stand on it when it sneezes, and jump", WX - 4.9, 72, WZ - 11)
	W.bunch("pressure", "Under Pressure", "Three geysers, one pipe. Knock two of the lids shut", -138, CT + 5, -76)
	W.bunch("sky", "Cloud Nine", "Follow the islets that float", -44, CT + 18, -150)
	W.bunch("mask", "See You Down There", "The giant dropped a diving mask past the edge of the reef", -176, ground(-176, 206) + 19, 206)
	W.bunch("hall", "The Sunken Hall", "There is a cave under the castle, and air in it", LANDING.X + 4, LANDING.Y - 5.5, LANDING.Z + 12, { view = V(-0.7, 0.2, -0.6) })
	W.bunch("turtle", "Shell Service", "The old turtle will take you. Let go when he passes the red fin", -238, ground(-238, 116) + 58, 116)
	W.bunch("boom", "Short Fuse", "The cave goes on behind a wall. The pufferfish is not calm", -42, -126, -186, { view = V(0.15, 0.1, 1) })
	W.bunch("abyss", "Rock Bottom", "The lowest place there is, where the crack bends north", -286, -174, 112)
	W.bunch("seal", "Pearl Jam", "Three pearls for the door in the trench", -146, -158, -186, { view = V(-0.7, 0.1, -0.7) })
	W.finish(K.X, D3 + 6, K.Z, V(12, 10, 12))
	_ = palm
	for i = 1, 18 do
		local a, r = i * 2.4, 420 + (i * 97) % 420
		put("H_Cloud_" .. ({ "A", "B", "C", "D" })[i % 4 + 1], cf(r * math.cos(a), 120 + (i * 37) % 90, r * math.sin(a), i * 50), { ghost = true, solo = true, scale = 1.2 + (i % 5) * 0.3, noShadow = true })
	end
	return W.done()
end
