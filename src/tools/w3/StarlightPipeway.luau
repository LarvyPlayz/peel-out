-- Starlight Pipeway: the Star Works. A sleeping crescent moon, 244 tall, with brass plumbing threaded through it; its plumbers melt
-- fallen stars and pump the light up to the great star. Every pipe mouth takes you somewhere.
-- Route: dock -> telescope -> star pulls -> garden, sweet and ringed planets -> yard on the lower horn -> glass pipe round the outside
-- -> balcony -> the boiler (2D) -> grind the overflow pipe down -> run up the inside of the moon and over the ceiling -> lamplighters'
-- gondola -> swing from star to star -> light the great star. Off the route: the Drop, a ball of sea water the plumbers keep their fish in.
-- Work for idle hands: supply crates in the way on the jetty, fallen star chips to pick up all round the garden planet.
-- Menu camera (world): camPos = V(2346, 296, 11074), camLook = V(2410, 318, 10785).
return function(W, _fetch)
	local V, hex = Vector3.new, W.hex
	local put, cf, L, part = W.put, W.cf, W.L, W.part
	local CS = game:GetService("CollectionService")
	W.map("StarlightPipeway", V(2400, 260, 11000), { DisplayName = "Starlight Pipeway", LightingPreset = "STARLIGHT", Goal = "Climb the sleeping moon and light the great star" })
	local SMOOTH = Enum.Material.SmoothPlastic
	local solo, ghost = { solo = true }, { solo = true, ghost = true }
	local O = W.O

	-- smooth line through local control points, as world points about `step` apart
	local function curve(ctrl: { Vector3 }, step: number): { Vector3 }
		local out = {}
		for i = 1, #ctrl - 1 do
			local b, c = ctrl[i], ctrl[i + 1]
			local a, d = ctrl[i - 1] or b * 2 - c, ctrl[i + 2] or c * 2 - b
			local n = math.max(1, math.round((c - b).Magnitude / step))
			for k = 0, n - 1 do
				local u = k / n
				local p = 0.5 * ((2 * b) + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u ^ 2 + (3 * b - a - 3 * c + d) * u ^ 3)
				table.insert(out, L(p.X, p.Y, p.Z))
			end
		end
		local e = ctrl[#ctrl]
		table.insert(out, L(e.X, e.Y, e.Z))
		return out
	end
	-- glass warp tube with brass couplings between its two mouths
	local function warp(ctrl: { Vector3 }, exit: Vector3, speed: number): { Vector3 }
		local pts = curve(ctrl, 9)
		W.FK.tube(pts, W.geo, { speed = speed, exit = exit })
		for i = 3, #pts - 2, 3 do put("S_PipeRing", CFrame.lookAt(pts[i], pts[i + 1]), ghost) end
		W.inlet(L(ctrl[1].X, ctrl[1].Y - 1.4, ctrl[1].Z), 4.6)
		return pts
	end
	-- chain from a down to b (local points)
	local function link(a: Vector3, b: Vector3)
		local len = (b - a).Magnitude
		local n = math.max(1, math.round(len / 12))
		local at = CFrame.lookAt(L(a.X, a.Y, a.Z), L(b.X, b.Y, b.Z), Vector3.zAxis) * CFrame.Angles(math.pi / 2, 0, 0) -- the asset hangs along -Y
		for i = 0, n - 1 do put("M_Chain", at * CFrame.new(0, -len * i / n, 0), { ghost = true, solo = true, scale = len / n / 12 }) end
	end

	---------------------------------------------------------------- the dock
	put("M_DockIsle", cf(0, 0, 8), solo)
	put("M_Jetty", cf(0, -0.8, -26), solo)
	W.board(cf(19, 7.6, 12, 62), V(9, 11.6, 0.6), "3A2A55", "FFF1C9", SMOOTH)
	for _, s in { -3.8, 3.8 } do part("BoardPost", cf(19, 4.6, 12, 62) * CFrame.new(s, 0, 0.7), V(0.8, 9.6, 0.8), "CF983F", Enum.Material.Metal) end
	W.raceArch(-13, 0, 24, 150)
	W.peelway(cf(0, 0, 33), { home = true, out = V(0, 34, -19) })
	put("M_Telescope", cf(0, 0.2, -44, 25), ghost) -- points at the first star: walk up it and jump
	W.solid(cf(0, 0.2, -44, 25, 20), 1, { { -3, -8, -41.6, 3, 0, 0 } })
	local CAB = cf(-28, 0, 13, 90)
	put("M_Cabin", CAB, ghost)
	W.solid(CAB, 1, {
		{ -10, 0, -8, 10, 10, -7 }, { -10, 0, 7, 10, 10, 8 }, { -10, 0, -7, -9, 10, 7 }, { 9, 0, -7, 10, 10, 7 }, { -9, -1, -7, 9, 0.4, 7 }, -- walls, floor
		{ -11.4, 10, -9.4, 1, 11.2, 9.4 }, { 7, 10, -9.4, 11.4, 11.2, 9.4 }, { 1, 10, -9.4, 7, 11.2, -1 }, { 1, 10, 5, 7, 11.2, 9.4 }, -- roof round the hatch
		{ -8.8, 0, -6.8, -2.4, 3.1, -2 }, -- bunk
	})
	local function crate(at: CFrame) put("M_Crate", at, solo) end
	crate(CAB * CFrame.new(5, 0.4, 3.2)) -- under the hatch: the way in and, with its neighbour, the way out
	crate(CAB * CFrame.new(5, 4.8, 3.2))
	crate(CAB * CFrame.new(5, 0.4, -1.4))
	crate(CAB * CFrame.new(13.4, 0, -5)) -- outside: crates to the roof
	crate(CAB * CFrame.new(13.6, 0, 0.2) * CFrame.Angles(0, 0.2, 0))
	crate(CAB * CFrame.new(13.6, 4.4, 0.2) * CFrame.Angles(0, -0.1, 0))
	put("M_NetRack", cf(29, 0, 17, -75))
	do -- this week's supplies, dumped in the middle of the jetty
		local at = cf(0, 0, -15.5, 4)
		local m = W.FK.smash("SupplyCrates", at, W.geo, { Sound = "wood" })
		for i, c in { { -4.6, 0 }, { 0, 0 }, { 4.6, 0 }, { -2.3, 4.4 }, { 2.4, 4.4 }, { 0, 8.8 } } do put("M_Crate", at * CFrame.new(c[1], c[2], 0) * CFrame.Angles(0, (i % 3 - 1) * 0.12, 0), { solo = true, parent = m }) end
		for _, c in { { -4.6, 2.2 }, { 0, 2.2 }, { 4.6, 2.2 } } do W.stencil(at * CFrame.new(c[1], c[2], 2.9) * CFrame.Angles(0, math.pi, 0), m, 0.86) end
		W.sign(-9.5, 0, -3.5, 180, 0.9)
	end
	for i, b in { { -12, -13 }, { -15.5, -11 }, { -13, -8.6 }, { 19, 24 } } do put("M_Barrel", cf(b[1], 0, b[2], i * 40)) end
	put("S_Tree_A", cf(-17, 0, 36, 70), { scale = 0.8 })
	put("S_Tree_B", cf(31, 0, 5, 10), { scale = 0.55 })
	put("S_Tree_B", cf(20, 0, 33, 200), { scale = 0.75 })
	for i, l in { { -9, 8 }, { -8, -8 }, { 8, -20 } } do
		local m = put("S_Lamp", cf(l[1], 0, l[2], i * 20), { scale = 0.85 })
		W.light(m:FindFirstChild("Glow") :: BasePart, "FFE59A", 18, 1)
	end

	---------------------------------------------------------------- pull-stars
	local function star(p: Vector3, from: Vector3, chain: string, i: number, boost: number)
		local at = L(p.X, p.Y, p.Z)
		local s = W.FK.pullStar(at, { attractorRadius = 46, pullSpeed = 74, exitBoost = boost, chainId = chain, index = i, color = hex("FFE59A") }, W.geo)
		for _, d in s:GetChildren() do
			if d:IsA("BasePart") then d.Transparency = 1 end
		end
		put("S_Star", CFrame.lookAt(at, L(from.X, p.Y, from.Z)), { ghost = true, solo = true, parent = s, tag = "Spin", attrs = { Axis = "Y", SpeedDeg = 40 } })
	end
	star(V(-28, 26, -88), V(-16, 0, -79), "SP_Dock", 1, 0.5)
	star(V(-43, 37, -97), V(-28, 0, -88), "SP_Dock", 2, 0.45)
	star(V(-86, 18, -126), V(-50, 0, -98), "SP_Garden", 1, 0.6)
	star(V(-98, 22, -194), V(-116, 0, -150), "SP_Sweet", 1, 0.8)
	star(V(-30, 29, -230), V(-72, 0, -234), "SP_Ring", 1, 0.5)
	star(V(-8, 24, -212), V(-36, 0, -230), "SP_Ring", 2, 0.35)
	star(V(-146, 56, -190), V(-116, 0, -150), "SP_Drop", 1, 0.5) -- from the sweet planet, over the Drop: let go and fall in
	star(V(-126, 38, -234), V(-160, 0, -226), "SP_Back", 1, 0.5) -- and from the Drop back to the ring
	star(V(-146, 58, -126), V(-116, 0, -150), "SP_Fruit", 1, 0.55) -- up to the fruit: the apple...
	star(V(-196, 112, -78), V(-186, 0, -112), "SP_Fruit2", 1, 0.5) -- ...and the banana
	star(V(-108, 116, -18), V(-150, 0, -30), "SP_Home", 1, 0.4) -- and back down to the garden

	---------------------------------------------------------------- three planets you can run right round
	local function stand(c: Vector3, r: number, dir: Vector3, yaw: number): CFrame -- feet on a planet, head away from its centre
		local up = dir.Unit
		local right = up:Cross(if math.abs(up.Y) < 0.9 then Vector3.yAxis else Vector3.xAxis).Unit
		local p = c + up * r
		return CFrame.fromMatrix(L(p.X, p.Y, p.Z), right, up) * CFrame.Angles(0, math.rad(yaw), 0)
	end
	local GA, SW, RI = V(-50, 4, -98), V(-116, 28, -150), V(-80, 8, -234)
	local R_GA, R_SW, R_RI = 23, 20, 18 -- half as big again as they were: room for something to do on each
	local DROP = V(-172, 20, -228) -- the ball of water
	for _, p in { { "M_PlanetGarden", GA, R_GA, 16, 20, 15 }, { "M_PlanetCandy", SW, R_SW, 24, 0, 13 }, { "M_PlanetRing", RI, R_RI, 14, 130, 12 } } do
		W.FK.planet(L(p[2].X, p[2].Y, p[2].Z), p[3], p[4], W.geo)
		put(p[1], cf(p[2].X, p[2].Y, p[2].Z, p[5], if p[1] == "M_PlanetRing" then 0 else 8), { solo = true, ghost = true, scale = p[3] / p[6] })
	end
	put("M_TinyHouse", stand(GA, R_GA - 0.1, V(0.62, 0.62, 0.5), 160), { solo = true, scale = 1.25 })
	for i, d in { V(0.95, 0.1, 0.5), V(0.2, 0.75, 0.75), V(-0.5, -0.2, 0.9), V(0.7, -0.6, -0.2), V(-0.8, -0.6, 0.2), V(0.1, 0.5, -1) } do
		put("M_TinyTree", stand(GA, R_GA - 0.2, d, i * 60), { solo = true, scale = 1 + (i % 3) * 0.25 })
	end
	for i, d in { V(0.9, 0.3, 0.5), V(0.6, 0.2, 0.9), V(-0.9, 0.4, 0.3), V(0.5, -0.8, 0.5), V(-0.2, -0.5, -1), V(0.9, -0.3, -0.5), V(-0.7, -0.7, -0.4) } do
		put("M_CandyCane", stand(SW, R_SW - 0.1, d, i * 70), { solo = true, scale = 1 + (i % 2) * 0.45 })
	end
	do -- five star chips fell on the garden planet. Run round and pick them all up
		local keys = {}
		local where = { V(0.9, 0.55, -0.1), V(-0.4, 0.95, -0.35), V(-0.95, 0.1, -0.45), V(-0.35, -0.75, 0.65), V(0.75, -0.45, 0.6) }
		for _, d in where do
			local p = GA + d.Unit * (R_GA + 3.2)
			table.insert(keys, { cf = CFrame.new(L(p.X, p.Y, p.Z)), size = V(6.5, 6.5, 6.5) })
		end
		local _, parts = W.FK.puzzle("StarChips", cf(GA.X, GA.Y, GA.Z), { Kind = "All", Take = true, Banana = "chips", Done = "ALL FIVE CHIPS!", Card = "STAR CHIPS", Near = 54 }, keys, W.geo)
		for i, k in parts do
			local c = put("S_Star", stand(GA, R_GA + 3.2, where[i], i * 50), { ghost = true, solo = true, parent = k, scale = 0.42, tag = "Spin", attrs = { Axis = "Y", SpeedDeg = 90 } })
			c.Name = "Chip"
		end
	end

	do -- the sweet planet is a bouncy castle: gumdrops fling you clear over it
		for i, d in { V(0.2, 1, 0.1), V(-0.9, 0.1, 0.5), V(0.3, -0.9, 0.4), V(0.2, 0.2, -1), V(0.9, 0.1, 0.1) } do
			local at = stand(SW, R_SW, d, i * 50)
			put("F_ToadCap", at * CFrame.new(0, 2.4, 0), { solo = true, ghost = true, scale = 0.5, color = hex(({ "FF8FC2", "7FD8FF", "9BE38A", "FFB27F", "C9A6FF" })[i]) })
			local pad = part("Gumdrop", at * CFrame.new(0, 1.6, 0), V(7, 3, 7), "FFFFFF", nil, { Transparency = 1, CanCollide = false, CanQuery = false })
			CS:AddTag(pad, "FieldBounce")
		end
	end

	---------------------------------------------------------------- the fruit: an apple with a worm in it, and the biggest banana there is
	do
		local AP = V(-190, 78, -118)
		W.FK.planet(L(AP.X, AP.Y, AP.Z), 21, 15, W.geo)
		local apple = cf(AP.X, AP.Y, AP.Z, 35, 0, 0)
		put("M7_Apple", apple, ghost)
		-- the worm hole. He is very proud of it
		local a, b = apple * CFrame.new(23.5, 0, 0), apple * CFrame.new(-23.5, 0, 0)
		local pts = {}
		for i = 0, 8 do pts[i + 1] = a.Position:Lerp(b.Position, i / 8) end
		W.FK.tube(pts, W.geo, { speed = 46, exit = apple:VectorToWorldSpace(V(-12, 7, 0)) })
		local worm = put("M7_Worm", apple * CFrame.new(-20, 7, 5) * CFrame.Angles(0, 0, math.rad(62)), { solo = true, ghost = true, tag = "Sway", attrs = { AngleDeg = 10, Period = 2.6, Rooted = true } })
		_ = worm
	end
	local BN = V(-158, 108, -30) -- the banana's own origin (its back, half way along)
	local bananaCF = cf(BN.X, BN.Y, BN.Z, -24, 0, 12)
	do
		put("M7_Banana", bananaCF, ghost)
		local m = W.group("BananaPlanet", bananaCF)
		local line = part("Spine", bananaCF, V(1, 1, 1), "FFFFFF", nil, { Transparency = 1, CanCollide = false, CanQuery = false })
		line.Parent = m
		for i, q in W.BANANA do
			local t = math.rad(q[1])
			local at = Instance.new("Attachment")
			at.Name, at.Parent = "S" .. i, line
			at.WorldPosition = (bananaCF * CFrame.new(52 * math.sin(t), 52 * math.cos(t) - 52, 0)).Position
			at:SetAttribute("R", q[2])
		end
		for k, v in { Kind = "Spine", Reach = 15, Center = bananaCF.Position } do m:SetAttribute(k, v) end
		CS:AddTag(m, "GravityField")
		-- solid to stand on: balls along the spine, as thick as it is
		for i = 1, #W.BANANA - 1 do
			local p, q = W.BANANA[i], W.BANANA[i + 1]
			for k = 0, 2 do
				local t, r = math.rad(p[1] + (q[1] - p[1]) * k / 3), p[2] + (q[2] - p[2]) * k / 3
				part("BananaCore", bananaCF * CFrame.new(52 * math.sin(t), 52 * math.cos(t) - 52, 0), V(2, 2, 2) * (r - 0.1), "FFD21F", nil, { Shape = Enum.PartType.Ball, Transparency = 1, CastShadow = false })
			end
		end
	end

	---------------------------------------------------------------- the star chart: what you see if you look into the telescope from the wrong end
	do
		local at = L(168, 84, -66)
		local face = CFrame.lookAt(at, V(O.X, at.Y, O.Z + 12))
		put("S7_Chart", face, { solo = true, ghost = true, noShadow = true })
		local out = cf(16, 0, -2, 141) -- its way in stands on the dock
		local mouth = W.cut("Brass", out, "A5B8FF")
		W.cutFoot(out)
		W.spot("StarChart", out * CFrame.new(0, 1, -14) * CFrame.Angles(0, math.pi, 0))
		local discs = { { 36, -14, 8, "Sun" }, { 17, -6, 6, "Moon" }, { 24, 14, 5, "Eye" }, { -3, 4, 8, "Rose" }, { -8, -17, 5.5, "Eye" }, { -25, -6, 6.5, "Sun" }, { -34, 14, 5, "Moon" } }
		local items = {}
		for _, d in discs do table.insert(items, { x = d[1], y = d[2], r = d[3], w = d[3] * 2, h = d[3] * 2, kind = "disc" }) end
		for _, h in { { -3, 13.2 }, { -25, 1.6 }, { 10.6, -3.4 } } do table.insert(items, { x = h[1], y = h[2], w = 2.8, h = 2.8, kind = "hazard" }) end
		table.insert(items, { x = 8, y = 15, w = 4, h = 3, kind = "hazard", move = { dx = 0, dy = -30, period = 4.2, phase = 0 } }) -- 11: a comet that cannot make up its mind
		table.insert(items, { x = -16, y = 17, w = 4, h = 3, kind = "hazard", move = { dx = 0, dy = -34, period = 3.6, phase = 1.5 } }) -- 12
		for _, q in { { 24, 22 }, { -8, -25 }, { -25, -15.6 } } do table.insert(items, { x = q[1], y = q[2], w = 2.6, h = 2.6, kind = "mini" }) end
		local stage = W.FK.stage2d({ name = "StarChart", mode = "orbit", cf = face, size = Vector2.new(94, 58), entry = Vector2.new(36, -3.6), exit = Vector2.new(-41.6, 16), banana = "chart", mini = "StarBit", door = "Hole",
			entryMouth = mouth, exitMouth = (out * CFrame.new(0, 14, -3)).Position, exitFling = out.LookVector * 15 + V(0, 26, 0), items = items }, W.geo)
		for i, d in discs do
			put("S7_Disc" .. d[4], face * CFrame.new(d[1], d[2], -3), { solo = true, ghost = true, scale = d[3] / 5 })
			if i == #discs then -- the way out is a door in the last one
				local g = part("ChartExit", face * CFrame.new(-41.6, 16, -2.6), V(4.2, 5.6, 0.1), "FFF1C9", Enum.Material.Neon, { Transparency = 0.1, CanCollide = false, CanQuery = false, CastShadow = false })
				put("K7_CutBrass", face * CFrame.new(-41.6, 12.8, -2.9), { solo = true, ghost = true, scale = 0.56 })
				W.light(g, "FFF1C9", 16, 1.6)
				CS:AddTag(g, "GlowBreathe")
			end
		end
		for _, h in { { -3, 13.2 }, { -25, 1.6 }, { 10.6, -3.4 } } do put("S7_Spike", face * CFrame.new(h[1], h[2], -3), { solo = true, ghost = true, scale = 0.72 }) end
		for i, h in { { 8, 15 }, { -16, 17 } } do put("S7_Comet", face * CFrame.new(h[1], h[2], -3) * CFrame.Angles(0, 0, -math.pi / 2), { solo = true, ghost = true, scale = 0.6, parent = stage }).Name = "Item" .. (10 + i) end
	end

	---------------------------------------------------------------- the Drop: swim in one side, leap out of the other
	do
		local R = 27
		local c = L(DROP.X, DROP.Y, DROP.Z)
		W.FK.diveBall(c, R, W.geo, { c + V(13, -4, 6), c + V(-12, 6, -8), c + V(2, 12, 13) })
		for i, r in { { 0, -3, 0, "A", 2.1 }, { 5, -8, 4, "B", 1.7 }, { -6, -7, -3, "C", 2 }, { -3, 3, 5, "C", 1.3 } } do
			put("S5_Rock" .. r[4], CFrame.new(c + V(r[1], r[2], r[3])) * CFrame.Angles(i, i * 2, i), { solo = true, scale = r[5] * 0.8, color = hex("B9A9DA") })
		end
		local function grow(asset: string, at: Vector3, up: Vector3, s: number, extra: { [string]: any }?)
			local o = extra or {}
			o.solo, o.ghost, o.scale = true, true, s
			local u = up.Unit
			local right = u:Cross(if math.abs(u.Y) < 0.9 then Vector3.yAxis else Vector3.xAxis).Unit
			put(asset, CFrame.fromMatrix(c + at, right, u), o)
		end
		for _, g in { { "C5_Branch", V(2, 2, 0), V(0.3, 1, 0), 1 }, { "C5_Fan", V(8, -5, 4), V(1, 0.4, 0.3), 0.95 }, { "C5_Tube", V(-8, -4, -4), V(-1, 0.3, -0.2), 0.9 }, { "C5_Anemone", V(1, -13, 2), V(0, -1, 0.1), 1.1 },
			{ "C5_Branch", V(-5, -12, -4), V(-0.5, -1, -0.4), 0.8 }, { "C5_Brain", V(6, -11, 6), V(0.6, -0.8, 0.6), 0.7 }, { "C5_Fan", V(-3, 4, 8), V(0, 0.4, 1), 0.8 }, { "C5_Kelp", V(-2, 2, -3), V(-0.3, 1, -0.3), 0.75 } } do
			grow(g[1], g[2], g[3], g[4])
		end
		W.FK.fish("Tang", 8, CFrame.new(c + V(0, 6, 0)), V(38, 18, 38), W.deco, 1, 9)
		W.FK.fish("Angel", 5, CFrame.new(c - V(0, 8, 0)), V(36, 16, 36), W.deco, 1, 6)
		W.FK.fish("Jelly", 4, CFrame.new(c + V(0, 12, 0)), V(26, 10, 26), W.deco, 0.8, 1.5)
		W.FK.fish("Puffer", 2, CFrame.new(c - V(0, 2, 0)), V(32, 14, 32), W.deco, 1.2, 4)
		W.light(part("DropLight", CFrame.new(c + V(0, 10, 0)), V(1, 1, 1), "BFF6FF", nil, { Transparency = 1, CanCollide = false, CanQuery = false }), "8FE4FF", 40, 1.6)
	end

	-- the ring is a runway: land on its west side, run round the back (one gap, two drifting pieces) or hop in to the planet
	local ringCF = cf(RI.X, RI.Y, RI.Z, 0, 0, 8)
	for k = 0, 23 do
		local yaw = k * 15
		if yaw == 45 or yaw == 345 or yaw == 150 or yaw == 225 then continue end
		local m = put("M_RingSeg", ringCF * CFrame.Angles(0, math.rad(yaw), 0), { solo = true, scale = 1.45 })
		if yaw == 15 or yaw == 0 then
			for _, p in m:GetDescendants() do if p:IsA("BasePart") then p.Name = "Body" .. p.Name end end
			m:SetAttribute("Offset", V(0, if yaw == 0 then 4 else -4, 0))
			m:SetAttribute("Period", 4.5)
			CS:AddTag(m, "Drift")
		end
	end

	---------------------------------------------------------------- the moon
	local MC = V(40, 62, -215) -- centre of the crescent's inner circle (radius 80)
	local moon = cf(MC.X, MC.Y, MC.Z)
	-- You can stand on all of it. Only the running track's own sheet stays out of it (the loop has real ground of its own there).
	for _, n in { "M_LoopPipes", "M_MoonPipes" } do put(n, moon, solo) end
	put("M_MoonFace", moon, ghost)
	for _, p in put("M_Moon", moon, solo):GetDescendants() do
		if p:IsA("MeshPart") then
			if math.abs(moon:PointToObjectSpace(p.Position).Z) < 4 then p.CanCollide, p.CanQuery = false, false end
			-- moon dust: cream that stays cream in full sun (as plain white plastic it burned out into one glowing shape)
			p.Material, p.MaterialVariant, p.Color = Enum.Material.Sand, "L2_Sand", hex("D2CBDD")
		end
	end
	for deg = 4, 176, 6 do -- the two halves of the shell meet along the outer edge: close the seam, or you drop through it
		local a = math.rad(deg)
		local rim = moon * CFrame.new(48 + 119 * math.sin(a), -119 * math.cos(a), 0) * CFrame.Angles(0, 0, a)
		part("MoonSeam", rim, V(13, 4, 10), "D2CBDD", nil, { Transparency = 1, CastShadow = false })
	end
	local frame = CFrame.lookAt(L(MC.X, MC.Y, MC.Z), L(MC.X + 1, MC.Y, MC.Z))
	local function onTrack(deg: number, h: number, z: number): CFrame -- deg up the track, h off it, z across; -Z = the way you run
		return frame * CFrame.Angles(math.rad(deg), 0, 0) * CFrame.new(z, h - 80, 0)
	end
	W.FK.gravityLoop(frame, 80, 16, 5, 196, 16, W.geo)
	for deg = -34, 2, 8 do W.solid(onTrack(deg, 0, 0), 1, { { -16, -2, -6, 16, 0, 6 } }) end -- the level floor before the loop takes over
	for deg = -8, 200, 8 do -- kerbs
		for s = -1, 1, 2 do W.solid(onTrack(deg, 0, s * 17.6), 1, { { -2.1, -0.5, -6, 2.1, if deg < 14 then 3.6 else 5, 6 } }) end
	end

	---------------------------------------------------------------- the yard on the lower horn
	local Y = -6
	put("M_YardDeck", cf(11, Y, -215), ghost)
	W.solid(cf(11, Y, -215), 1, { -- planks, with holes under the two pipe mouths
		{ -17, -1, -24, 17, 0, 23 }, { -17, -1, -34, -12, 0, -24 }, { -2, -1, -34, 17, 0, -24 }, { -17, -1, -36, 17, 0, -34 },
		{ -17, -1, 23, 4, 0, 33 }, { 14, -1, 23, 17, 0, 33 }, { -17, -1, 33, 17, 0, 36 },
		{ -17, 0, 34.8, 17, 4, 35.8 }, { -17, 0, -35.8, 17, 4, -34.8 },
	})
	put("M_Ramp", cf(28, Y, -215, -90), solo)
	put("M_Furnace", cf(4, Y, -229), solo)
	W.light(part("FireLight", cf(4, Y + 6, -218), V(1, 1, 1), "FFC24A", nil, { Transparency = 1, CanCollide = false, CanQuery = false }), "FFB347", 26, 2)
	for _, c in { { 20.4, 0, -226 }, { 15.6, 0, -229.6 }, { 15.6, 4.4, -229.6 } } do crate(cf(c[1], Y + c[2], c[3], c[1] * 7)) end
	put("M_Workshop", cf(3, Y, -186.5, 180), solo)
	for i, b in { { 24.5, -243 }, { 20.5, -245.5 }, { 25, -238.8 }, { 25.5, -201 } } do put("M_Barrel", cf(b[1], Y, b[2], i * 50), solo) end
	local lamp = put("S_Lamp", cf(25.5, Y, -221, 90), { solo = true, scale = 0.9 })
	W.light(lamp:FindFirstChild("Glow") :: BasePart, "FFE59A", 20, 1)
	-- the works' warp pipe: down through the deck, under the moon's belly, up its far side
	put("M_Mouth", cf(20, Y + 3.6, -187), solo)
	local round = warp({ V(20, -2.4, -187), V(20, -16, -187), V(22, -33, -190), V(32, -51, -200), V(54, -64, -211), V(88, -69, -215), V(122, -64.5, -215), V(153.5, -51.4, -215),
		V(181, -33, -212), V(203, -33, -202), V(215, -25, -190), V(217, -12, -185), V(217, 1.6, -185) }, V(-7, 36, 8), 75)

	---------------------------------------------------------------- balcony at the boiler's end
	local B = V(209, -2, -178)
	put("M_Balcony", cf(B.X, B.Y, B.Z), ghost)
	W.solid(cf(B.X, B.Y, B.Z), 1, { { -15, -2, -15, 15, 0, 15 }, { 13.8, 0, -15, 15, 5, 15 }, { -3, 0, 13.8, 15, 5, 15 } })
	put("M_Mouth", cf(217, B.Y + 3.6, -185, 30), solo)
	W.lid(L(217, B.Y + 3.8, -185), 0)
	W.inlet(L(201.5, B.Y + 3, -177), 4.6)
	put("M_Mouth", cf(201.5, B.Y + 3.6, -177, 60), solo)
	crate(cf(210.5, B.Y, -166.6, 8))
	put("M_Valve", cf(218, B.Y, -167.6), solo)

	---------------------------------------------------------------- the boiler (2D section)
	local at = L(150, 14, -180)
	local face = CFrame.lookAt(at, at + V(0, 0, 1)) -- out toward the player's camera; +x of the stage is the player's left
	put("M_Stage", face, ghost)
	W.solid(face, 1, { { -44, 26.6, -10, 52, 29.45, 13 }, { -44, -29, 9, 44, 29, 13 }, { -45, 29.45, 12.6, 52, 48, 14 } }) -- roof walk, back, the moon behind it
	local stage = W.FK.stage2d({
		name = "TheWorks", cf = face, size = Vector2.new(76, 46), entry = Vector2.new(-33, -15), exit = Vector2.new(32, 11.5), banana = "boiler",
		entryMouth = L(201.5, B.Y + 3.6, -177), exitMouth = L(118, 47.05, -177), exitFling = V(-9, 34, 0),
		items = {
			{ x = -31, y = -19, w = 14, h = 3, kind = "solid" },
			{ x = -17, y = -16, w = 8, h = 2, kind = "solid", move = { dx = 0, dy = 6, period = 3.4, phase = 0 } }, -- piston
			{ x = -5, y = -9, w = 8, h = 2, kind = "solid" }, -- gear
			{ x = 6, y = -14, w = 7, h = 2, kind = "bounce" }, -- steam vent
			{ x = 18, y = -6, w = 9, h = 2, kind = "solid" },
			{ x = 27, y = 0.7, w = 7, h = 1.6, kind = "oneway", move = { dx = -12, dy = 0, period = 4.4, phase = 0 } }, -- maintenance cradle
			{ x = 31, y = 7, w = 14, h = 2, kind = "solid" },
			{ x = 2, y = 5, w = 8, h = 2, kind = "solid" }, -- gear
			{ x = -10, y = 9, w = 7, h = 1.6, kind = "oneway" },
			{ x = 7, y = -21.5, w = 62, h = 4, kind = "hazard" },
			{ x = -11, y = -1.5, w = 2.4, h = 2.4, kind = "mini" }, { x = 6, y = 3.5, w = 2.4, h = 2.4, kind = "mini" }, { x = -10, y = 14, w = 2.4, h = 2.4, kind = "mini" },
		},
	}, W.geo)
	put("M_StPiston", face * CFrame.new(-17, -16, -3), { ghost = true, solo = true, parent = stage }).Name = "Item2"
	put("M_StTrolley", face * CFrame.new(27, 0.7, -3), { ghost = true, solo = true, parent = stage }).Name = "Item6"
	local melt = put("M_StMolten", face * CFrame.new(0, -20.4, 0), { ghost = true, solo = true, tag = "Drift", attrs = { Offset = V(5, 0, 0), Period = 5 } })
	W.light(melt:FindFirstChild("Glow") :: BasePart, "FFB347", 40, 2)
	for i, g in { { -20, 3, 1.15 }, { -4, 2, 0.8 }, { 22, 14, 0.9 }, { 20, -9, 0.75 }, { -33, 13, 0.7 } } do -- clockwork behind it all
		put("S_Gear", face * CFrame.new(g[1], g[2], 10.4), { ghost = true, solo = true, scale = g[3], color = hex("A58CC4"), tag = "Spin", attrs = { Axis = "Z", SpeedDeg = (if i % 2 == 0 then -1 else 1) * 26 } })
	end
	put("M_Mouth", cf(118, 47.05, -177), solo) -- and out through the roof
	W.lid(L(118, 47.25, -177), 90)
	-- the overflow pipe: grind it down to the foot of the loop, already facing up the moon
	W.ride("GrindRail", curve({ V(100.5, 43.6, -172), V(88, 34, -166), V(74, 22, -165), V(61, 8, -171), V(53, -3, -185), V(51, -10, -199), V(55.5, -13, -211), V(67, -11.8, -216) }, 4.5), "CF983F", 1.5):SetAttribute("OneWay", true) -- nobody gets up to a shut lid

	---------------------------------------------------------------- up the inside of the moon: hop the pipes, dodge the moon's clockwork
	for _, deg in { 36, 84, 118, 162 } do put("M_Hurdle", onTrack(deg, 0, 0), solo) end
	for i, g in { { 52, -8 }, { 52, 8 }, { 68, 0 }, { 101, -11 }, { 101, 0 }, { 101, 11 }, { 134, -5 }, { 147, 5 }, { 176, -8 }, { 176, 8 } } do
		put("M_GearSlot", onTrack(g[1], 0, g[2]), ghost)
		put("M_TrackGear", onTrack(g[1], -3, g[2]), { solo = true, tag = "Spin", attrs = { Axis = "X", SpeedDeg = (if i % 2 == 0 then -1 else 1) * 50 } })
	end

	---------------------------------------------------------------- lamplighters' gondola under the upper horn: where the ceiling lets go of you
	local GY = 100
	put("M_Gondola", cf(-1, GY, -215), ghost)
	W.solid(cf(-1, GY, -215), 1, { { -25.4, -1.8, -13.2, 25.4, 0, 13.2 }, { -20, 0, 11.9, 20, 4.4, 12.9 }, { -20, 0, -12.9, 20, 4.4, -11.9 } })
	for s = -1, 1, 2 do
		link(V(-6, 127, -215 + s * 7), V(-20, GY + 3, -215 + s * 12.4))
		link(V(24, 140.5, -215 + s * 12), V(18, GY + 3, -215 + s * 12.4))
	end
	put("M_Barrel", cf(19, GY, -223.5), solo)
	put("M_Barrel", cf(20.5, GY, -206), solo)

	---------------------------------------------------------------- the jib and its stars, out to the great star
	put("M_Jib", cf(0, 160, -215), solo)
	local function hangStar(x: number, z: number, top: number, y: number)
		link(V(x, top, z), V(x, y + 6.2, z))
		put("M_HangStar", cf(x, y, z), { ghost = true, solo = true, tag = "GlowBreathe" })
	end
	local function swing(x: number, z: number, top: number, y: number) -- y = the ring you grab; its star hangs just above it
		W.Kit.grapple(L(x, y, z), W.geo)
		hangStar(x, z, top, y + 9)
	end
	swing(-52, -214, 165, 124)
	swing(-94, -212.5, 168, 127)
	swing(-158, -209, 168, 127)
	hangStar(-134, -191, 167, 138) -- balances the basket on the cross spar
	hangStar(-24, -215, 160, 140)
	link(V(-134, 167, -235), V(-134, 118.6, -235))
	put("M_Basket", cf(-134, 104.5, -235), ghost)
	W.solid(cf(-134, 104.5, -235), 1, { { -6.6, -1.6, -3.4, 6.6, 0, 3.4 }, { -3.4, -1.6, -6.6, 3.4, 0, 6.6 }, { -5, -1.6, -5, 5, 0, 5 } })
	local C = V(-200, 98, -205)
	put("M_StarCage", cf(C.X, C.Y, C.Z), ghost)
	part("CageFloor", cf(C.X, C.Y - 1, C.Z) * CFrame.Angles(0, 0, math.pi / 2), V(2, 36, 36), "CF983F", nil, { Shape = Enum.PartType.Cylinder, Transparency = 1, CastShadow = false })
	local great = put("M_GreatStar", cf(C.X, C.Y + 26, C.Z, 45), { ghost = true, solo = true, tag = "GlowBreathe" })
	W.light(great:FindFirstChild("Glow") :: BasePart, "FFE887", 60, 3)

	---------------------------------------------------------------- the dark side: a rusty pipe behind the furnace goes there, an old main brings you back
	put("M_Drips", cf(14.5, Y, -224.5, 12), ghost)
	put("M_MouthRusty", cf(4, Y + 3.6, -244), solo)
	local N = V(122, 0, -252)
	warp({ V(4, -2.4, -244), V(4, -16, -244), V(10, -29, -250), V(32, -38, -258), V(66, -37, -264), V(100, -30, -264), V(121, -22, -262), V(129, -10, -257), V(129, 3.6, -256) }, V(-10, 32, 0), 70)
	put("M_Nook", cf(N.X, N.Y, N.Z), ghost)
	W.solid(cf(N.X, N.Y, N.Z), 1, { { -14, -1, -9.5, 14, 0, 3.5 }, { -14, 0, 3.5, 14, 12, 5 } })
	put("M_MouthRusty", cf(129, N.Y + 3.6, -256, 40), solo)
	W.lid(L(129, N.Y + 3.8, -256), 90, 1, "B5713F")
	local glow = put("S_Lamp", cf(N.X - 12, 0, N.Z - 1, 180), { solo = true, scale = 0.8 })
	W.light(glow:FindFirstChild("Glow") :: BasePart, "FFE59A", 24, 1.4)
	-- the pipe down there was shut for a reason. A baby comet was not told
	W.boomWall("RustyPlug", cf(4, Y, -243, 180), 2, 2, "THE DARK SIDE IS OPEN!", { color = "8E7BB0", view = V(0.5, 0.5, -1) })
	W.boomer("Comet", cf(10, Y, -203, 120), { Fuse = 8 })
	W.ride("GrindRail", curve({ V(108.6, 0.4, -257), V(80, -4, -259), V(50, -5, -254), V(32, -4.4, -248), V(22, -3.6, -240) }, 9), "8A5238", 1.5):SetAttribute("OneWay", true)

	---------------------------------------------------------------- distant clouds, well below and well away
	for i = 1, 16 do
		local a, r = i * 2.4, 360 + (i * 97) % 420
		put("H_Cloud_" .. ({ "A", "B", "C", "D" })[i % 4 + 1], cf(20 + r * math.cos(a), -190 - (i * 37) % 70, -120 + r * math.sin(a), i * 50), { ghost = true, solo = true, scale = 1.1 + (i % 5) * 0.22, noShadow = true })
	end

	for k, d in { V(0, 0, -5000), V(3600, 0, -8400), V(6600, 0, -5000), V(9600, 0, -5000) } do -- cloud banks where the other worlds would show on the horizon
		local u = d.Unit
		for i = -1, 1 do
			local p = u * 900 + V(-u.Z, 0, u.X) * i * 190
			put("H_Cloud_" .. ({ "A", "C" })[(k + i) % 2 + 1], cf(p.X, -50 - 14 * math.abs(i), p.Z, math.deg(math.atan2(-u.X, -u.Z)) + i * 9), { ghost = true, solo = true, scale = 1.6, noShadow = true })
		end
	end

	---------------------------------------------------------------- start, checkpoints, bananas
	W.start(0, 0.7, 18, V(0, 0, -1))
	W.Kit.checkpoint(1, L(-105, 4, -222), W.M.Checkpoints)
	W.Kit.checkpoint(2, L(209.5, B.Y + 0.1, -174), W.M.Checkpoints)
	W.Kit.checkpoint(3, L(-6, GY + 0.1, -215), W.M.Checkpoints)
	---------------------------------------------------------------- the Topsy Turvy: a plumbers' gallery whose gravity was put in by two different crews
	do
		local X0, Z, H, LEN, WIDE = 40, 2, 15, 31, 15
		local y0 = 0
		local function deck(x0: number, x1: number, y: number, up: number, c: string)
			local w = x1 - x0
			part("Gallery", cf((x0 + x1) / 2, y - up * 0.8, Z), V(w, 1.6, WIDE), c, Enum.Material.WoodPlanks, { MaterialVariant = "L2_Planks" })
			for _, s in { -1, 1 } do part("GalleryRim", cf((x0 + x1) / 2, y - up * 0.4, Z + s * (WIDE / 2 + 0.3)), V(w + 0.6, 2.6, 0.9), "CF983F", Enum.Material.Metal) end
		end
		part("Gangway", cf(37, -0.7, Z), V(12, 1.6, 9), "8E6BBF", Enum.Material.WoodPlanks, { MaterialVariant = "L2_Planks" })
		-- cells: normal, flipped, normal, flipped. Each has only the floor its own gravity needs
		for i = 0, 3 do
			local a0, a1 = X0 + i * LEN, X0 + (i + 1) * LEN
			local flipped = i % 2 == 1
			if flipped then
				deck(a0 + 7, a1 + 9, y0 + H, -1, "6E8FD6")
				W.flip(cf((a0 + a1) / 2, y0 + H / 2, Z, 0, 0, 180), V(LEN, H + 1.6, WIDE + 4), cf(a0 - 5, y0 + 0.1, Z, -90))
			else
				deck(a0 - 0.5, a1 - (if i == 0 then 2 else 1), y0, 1, "8E6BBF")
			end
			for _, s in { -1, 1 } do -- brass hoops hold it all together
				part("Hoop", cf(a0, y0 + H / 2, Z + s * (WIDE / 2 + 1)), V(1.2, H + 5, 1.2), "CF983F", Enum.Material.Metal)
				part("Hoop", cf(a0, y0 + H / 2 + s * (H / 2 + 2), Z), V(1.2, 1.2, WIDE + 3), "CF983F", Enum.Material.Metal)
			end
		end
		local e = X0 + 4 * LEN
		deck(e + 1, e + 24, y0, 1, "8E6BBF")
		put("M_Mouth", cf(e + 15, y0 + 3.6, Z), solo)
		local back = warp({ V(e + 15, y0 + 4.2, Z), V(e + 15, y0 - 12, Z), V(e + 8, -26, Z + 8), V(140, -32, 24), V(90, -30, 34), V(46, -22, 36), V(27, -12, 30), V(26, 4.4, 27) }, V(-14, 34, -8), 80)
		_ = back
		put("M_Mouth", cf(26, 3.6, 27), solo)
		W.lid(L(26, 3.8, 27), -60)
	end
	for _, b in { { 6, -200 }, { 14, -240 }, { -8, -212 } } do W.baddie("Blob", b[1], Y, b[2], 20, "blobs") end
	W.trial("shift", cf(22, Y, -212), { V(24, Y + 4, -232), V(15.6, Y + 13, -229.6), V(4, Y + 30.5, -229), V(-10, Y + 5, -216), V(4, Y + 16.4, -187) }, 24, "StarBit")

	---------------------------------------------------------------- the sixteen bunches
	W.bunch("crates", "Special Delivery", "Slide through the crates on the jetty", 0, 4.4, -27)
	W.bunch("topsy", "Topsy Turvy", "Two crews built the gallery by the dock. They disagreed about up", 156, 10.4, 2, { view = V(-0.6, -0.25, 1) })
	W.bunch("telescope", "Shooting Star", "Walk up the telescope and leap at the star", -15, 18, -76.2)
	do
		local function round_(key, title, hint, c: Vector3, r: number, dir: Vector3)
			local p = c + dir.Unit * (r + 4)
			W.bunch(key, title, hint, p.X, p.Y, p.Z)
		end
		round_("chips", "Chip Off the Old Star", "Five star chips round the garden planet", GA, R_GA, V(0.15, 1, -0.25))
		round_("sweet", "Sugar Rush", "Bounce off the sweet planet, higher than anybody should", SW, R_SW + 13, V(-0.65, -0.5, 0.6))
		local in_ = (cf(-190, 78, -118, 35)).Position - W.O
		W.bunch("apple", "The Worm Hole", "Something has eaten a hole right through the apple", in_.X, in_.Y, in_.Z, { view = V(0.2, 0.5, 1) })
		local under = (bananaCF * CFrame.new(0, -26, 0)).Position - W.O
		W.bunch("banana", "The Big One", "Run round the underside of the biggest banana there is", under.X, under.Y, under.Z, { view = V(0.3, -0.5, 1) })
		W.bunch("chart", "Star Chart", "Look into the telescope from the wrong end. Every star pulls its own way", 20, 8.4, -13)
	end
	W.bunch("blobs", "Blob Mob", "Three blobs run the yard. Not for long", 10, Y + 5.4, -214)
	W.bunch("shift", "Overtime", "Clock in: stomp the stopwatch in the yard", -6, Y + 5.4, -240)
	W.bunch("valve", "Release Valve", "Up the valve on the far balcony", 218, B.Y + 13.4, -167.6)
	W.bunch("boiler", "Boiling Point", "Get cooked in the boiler", 109, 48, -177)
	do
		local p = onTrack(154, 4, -12).Position - W.O
		W.bunch("moon", "Over the Moon", "Run up the inside of the moon and keep running", p.X, p.Y, p.Z, { view = V(-0.5, -0.3, 1) })
	end
	W.bunch("stars", "Star Swinger", "Swing from the first star and let go high", -73, 119, -213)
	W.bunch("basket", "Basket Case", "The lamplighter left his basket out", -134, 109, -235)
	W.bunch("great", "Wake the Moon", "Light the great star", C.X, C.Y + 4.4, C.Z)
	W.bunch("drop", "The Deep End", "Swim in the ball of water that hangs in the sky", DROP.X - 12, DROP.Y - 12, DROP.Z + 6)
	do
		local g = (CAB * CFrame.new(-5.4, 6, -3.6)).Position - W.O
		W.bunch("cabin", "Plumber's Secret", "The plumber's cabin has a hatch in its roof", g.X, g.Y, g.Z, { view = V(0.5, 0.8, 0.4) })
	end
	W.bunch("dark", "Dark Side", "The pipe behind the furnace is blocked. Bring the comet", N.X - 8.5, N.Y + 4.4, N.Z - 5)
	W.finish(C.X, C.Y + 6, C.Z, V(16, 12, 16))
	return W.done()
end
