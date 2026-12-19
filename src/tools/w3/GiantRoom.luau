-- The Giant Room, rebuilt at true scale: 1 stud = 1 cm of a real 4.6 x 3.8 x 2.5 m child's bedroom. You are a toy.
-- Nothing here exists only to be jumped on: furniture stands along the walls where a family would put it, toys lie where a child
-- dropped them, and the one rule a player learns on the rug holds everywhere: soft things throw you up.
-- And you have to play with it: knock the cups down, spell with the letter blocks, play the xylophone, guess the laptop's password, dive
-- into the fish tank. Every puzzle is the toy doing what that toy is for.
-- Sixteen bunches, sixteen different things to do (docs/bunch-revamp.md); the first three (cups, letter blocks, train) are the tutorial.
return function(W, _fetch)
	local V, hex = Vector3.new, W.hex
	local put, cf, L, part = W.put, W.cf, W.L, W.part
	local CS = game:GetService("CollectionService")
	local PI = math.pi
	W.map("GiantRoom", V(2400, 220, 6000), { DisplayName = "The Giant Room", LightingPreset = "GIANTROOM", FinishLast = false,
		Goal = "Find all 18 bunches around the bedroom" })

	---------------------------------------------------------------- the room: 460 x 380 x 250
	local PL, SM = Enum.Material.Plaster, Enum.Material.SmoothPlastic
	local WALL = "B4D3D8"
	put("G_Floor", cf(0, 0, 0), { solo = true })
	part("SubFloor", cf(0, -5, 0), V(472, 4, 392), "8F5A33", Enum.Material.Wood)
	part("Ceiling", cf(0, 253, 0), V(472, 6, 392), "FBF6EC", PL)
	-- north wall with a mouse hole in it (x 8..20, 14 high)
	part("WallNorth", cf(-114, 125, -193), V(244, 250, 6), WALL, PL)
	part("WallNorth", cf(128, 125, -193), V(216, 250, 6), WALL, PL)
	part("WallNorth", cf(14, 132, -193), V(12, 236, 6), WALL, PL)
	part("WallEast", cf(233, 125, 0), V(6, 250, 380), WALL, PL)
	-- west wall round the window opening (z -95..55, y 94..206)
	part("WallWest", cf(-233, 47, 0), V(6, 94, 380), WALL, PL)
	part("WallWest", cf(-233, 228, 0), V(6, 44, 380), WALL, PL)
	part("WallWest", cf(-233, 150, -142.5), V(6, 112, 95), WALL, PL)
	part("WallWest", cf(-233, 150, 122.5), V(6, 112, 135), WALL, PL)
	-- south wall round the door opening (x 40..124, y 0..206)
	part("WallSouth", cf(-98, 125, 193), V(276, 250, 6), WALL, PL)
	part("WallSouth", cf(180, 125, 193), V(112, 250, 6), WALL, PL)
	part("WallSouth", cf(82, 228, 193), V(84, 44, 6), WALL, PL)
	-- the hallway behind the door
	part("Hall", cf(82, -2, 250), V(180, 4, 110), "B5814F", Enum.Material.Wood)
	part("Hall", cf(82, 110, 304), V(180, 224, 4), "EBCF9F", PL)
	for _, x in { -9, 173 } do part("Hall", cf(x, 110, 250), V(4, 224, 110), "EBCF9F", PL) end
	part("Hall", cf(82, 224, 250), V(180, 4, 110), "FBF6EC", PL)
	W.light(part("HallLamp", cf(82, 214, 250), V(16, 3, 16), "FFE9BC", Enum.Material.Neon), "FFD9A0", 60, 1.4)
	local trim = { solo = true, ghost = true }
	local function run(name, y, x0, x1, z0, z1, yaw) -- lay 100 stud trim pieces along a wall
		local a, b = V(x0, y, z0), V(x1, y, z1)
		local len = (b - a).Magnitude
		local n = math.max(1, math.round(len / 100))
		for i = 1, n do
			local p = a:Lerp(b, (i - 0.5) / n)
			local m = put(name, cf(p.X, p.Y, p.Z, yaw), trim)
			for _, q in m:GetChildren() do q.Size = V(len / n, q.Size.Y, q.Size.Z) end
		end
	end
	for _, t in { { "G_Skirting", 0 }, { "G_Crown", 250 } } do
		if t[2] > 0 then
			run(t[1], t[2], -230, 230, -190, -190, 0)
		else
			run(t[1], t[2], -230, 6, -190, -190, 0)
			run(t[1], t[2], 22, 230, -190, -190, 0)
		end
		run(t[1], t[2], 230, 230, -190, 190, -90)
		run(t[1], t[2], -230, -230, -190, 190, 90)
		if t[2] > 0 then
			run(t[1], t[2], -230, 230, 190, 190, 180)
		else
			run(t[1], t[2], -230, 30, 190, 190, 180)
			run(t[1], t[2], 134, 230, 190, 190, 180)
		end
	end
	-- star wallpaper (above furniture height, loose brick pattern)
	local star = { [0] = "E9F3F3", "F6DFA8", "E9F3F3" }
	local k = 0
	for row = 0, 3 do
		for i = 0, 11 do
			local u, y = -212 + i * 38 + (row % 2) * 19, 118 + row * 32
			if u < 214 then
				k += 1
				put("G_Star", cf(u, y, -189.9, 0, 0, k * 40), { ghost = true, solo = true, color = hex(star[k % 3]) })
				if math.abs(u) < 182 then put("G_Star", cf(229.9, y, u, -90, 0, k * 40), { ghost = true, solo = true, color = hex(star[k % 3]) }) end
				if u < 30 or u > 140 then
					if not (u < -84 and y < 130) then put("G_Star", cf(u, y, 189.9, 180, 0, k * 40), { ghost = true, solo = true, color = hex(star[k % 3]) }) end
				end
			end
		end
	end

	-- white panelling round the bottom of the room
	for _, w in { { -112, -189.2, 236, 1.6 }, { 126, -189.2, 208, 1.6 }, { -98, 189.2, 264, 1.6 }, { 182, 189.2, 96, 1.6 }, { 229.2, 0, 1.6, 380 }, { -229.2, 0, 1.6, 380 } } do
		part("Panel", cf(w[1], 26, w[2]), V(w[3], 52, w[4]), "F3ECE0", Enum.Material.SmoothPlastic)
		part("PanelRail", cf(w[1], 53, w[2]), V(w[3] + 0.8, 3, w[4] + 2), "FBF6EC", Enum.Material.SmoothPlastic)
		local along = math.max(w[3], w[4])
		for i = 1, math.floor(along / 24) do
			local o = -along / 2 + (i - 0.5) * along / math.floor(along / 24)
			if i > 1 then W.wallPanel(w, o - along / math.floor(along / 24) / 2) end
			part("PanelBatten", cf(w[1] + (if w[3] > 2 then o else 0), 32, w[2] + (if w[3] > 2 then 0 else o)), V(if w[3] > 2 then 3 else 2.8, 40, if w[3] > 2 then 2.8 else 3), "FBF6EC", Enum.Material.SmoothPlastic)
		end
	end

	---------------------------------------------------------------- the walls are somebody's: printed paper above, crayon below
	for _, w in W.geo:GetChildren() do
		if string.sub(w.Name, 1, 4) == "Wall" then
			w.Material, w.Color = SM, hex("FFFFFF")
			for _, f in { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right } do
				local t = Instance.new("Texture")
				t.Name, t.Face, t.Texture, t.StudsPerTileU, t.StudsPerTileV, t.Parent = "Wallpaper", f, "rbxassetid://135175839183952", 120, 120, w
			end
		end
	end
	local function drawing(id: string, at: CFrame, w: number, h: number)
		local p = part("Crayon", at, V(w, h, 0.1), "FFFFFF", SM, { Transparency = 1, CanCollide = false, CanQuery = false, CastShadow = false })
		local d = Instance.new("Decal")
		d.Face, d.Texture, d.Parent = Enum.NormalId.Front, "rbxassetid://" .. id, p
	end
	drawing("139466700842705", cf(-62, 25, 188.2), 62, 36.4)                  -- beside the dresser, where nobody would look
	drawing("82330467697043", cf(146, 27, 188.2), 35, 47)                      -- by the door: somebody measured the toys. KEVIN's line is at your head
	drawing("139466700842705", cf(60, 26, -188.2, 180), 58, 34)               -- behind the bed
	W.board(cf(-69, 10.6, 33, -45, 8), V(16, 20.6, 0.5), "FFF6DF", "4A3A2A", Enum.Material.Cardboard)
	part("BoardLeg", cf(-69, 6.3, 33, -45, -24) * CFrame.new(0, 0, 5.5), V(5, 18, 0.4), "E8D8B4", Enum.Material.Cardboard)

	---------------------------------------------------------------- window wall (west) and the garden outside
	put("G_Window", cf(-230, 150, -20, 90), { solo = true })
	part("Glass", cf(-232, 150, -20), V(0.6, 112, 150), "DFF4FF", Enum.Material.Glass, { Transparency = 0.82, CastShadow = false })
	put("G_Curtain", cf(-221, 219, -117, 90), { ghost = true, solo = true })
	put("G_Curtain", cf(-221, 219, 77, -90), { ghost = true, solo = true })
	W.ride("GrindRail", { L(-221, 221, 106), L(-221, 221, -20), L(-221, 221, -146) }, "C9973F", 2.2)
	part("Garden", cf(-640, -60, 0), V(800, 8, 1200), "7FB55C", Enum.Material.Grass, { CanCollide = false })
	for _, t in { { -380, -230, 4.2, "T_Tree_A" }, { -470, 10, 5, "T_Tree_B" }, { -360, 240, 3.8, "T_Tree_C" }, { -620, -140, 5.4, "T_Tree_C" }, { -600, 190, 5, "T_Tree_A" } } do
		put(t[4], cf(t[1], -62, t[2], t[2]), { scale = t[3], ghost = true, solo = true, noShadow = true }) -- no shadow: they stand between the sun and the window
	end

	---------------------------------------------------------------- big furniture
	local shelfTop = { 10, 40, 70, 100, 130, 160, 189 }
	put("G_Bookshelf", cf(-130, 0, -172))
	put("G_Desk", cf(-195, 0, -20, 90))
	put("G_Chair", cf(-133, 0, -20, -84))
	put("G_Bed", cf(122, 0, -108, -90))
	put("G_Duvet", cf(122, 0, -108, -90), { solo = true }) -- the quilt lies on this bed
	put("G_Nightstand", cf(207, 0, -2, -90))
	put("R_Wardrobe", cf(199, 0, 125, -90))
	-- the dresser's open drawers get hand-made colliders: an automatic hull bridges each drawer into a slope
	put("G_Dresser", cf(-34, 0, 165, 180), { ghost = true })
	for _, b in { { 54.5, 0, 80, -24, 22 }, { 55, 80, 84, -24, 26 }, { 51, 5, 29, 22, 67.8 }, { 51, 30, 54, 22, 51.8 }, { 51, 55, 78, 22, 37.8 } } do -- half width, y0, y1, z0, z1
		part("DresserSolid", cf(-34, (b[2] + b[3]) / 2, 165 - (b[4] + b[5]) / 2), V(b[1] * 2, b[3] - b[2], b[5] - b[4]), "B9794A", nil, { Transparency = 1, CastShadow = false })
	end
	-- the fish tank: no lid, so it is a swimming pool. A castle you can swim through, coral, and everybody who lives there
	put("R_FishTank", cf(-211, 0, 137, 90), { ghost = true })
	W.solid(cf(-211, 0, 137, 90), 1, { { -43, 0, -17, 43, 65, 18.8 }, { -42, 110, -16, 42, 112.4, -14.4 }, { -42, 110, 14.4, 42, 112.4, 16 } })
	for _, w in { { 0, 14.8, 82, 0.8 }, { 0, -14.8, 82, 0.8 }, { 40.8, 0, 0.8, 30 }, { -40.8, 0, 0.8, 30 } } do
		part("TankGlass", cf(-211, 0, 137, 90) * CFrame.new(w[1], 87.5, w[2]), V(w[3], 46, w[4]), "CFF2F7", Enum.Material.SmoothPlastic, { Transparency = 0.86, Reflectance = 0.08, CastShadow = false }) -- plastic: real Glass hides the water behind it
	end
	do
		local T = cf(-211, 64, 137, 90) -- tank space: x along it, y up from its floor
		local function at(x, y, z) return (T * CFrame.new(x, y, z)).Position end
		W.FK.diveBox(T * CFrame.new(0, 22.4, 0), V(80.8, 44.8, 28.8), W.geo, { at(-30, 9, 6), at(31, 8, -5) })
		put("C5_Castle", T * CFrame.new(13, 3.4, 1) * CFrame.Angles(0, math.rad(78), 0), { solo = true, scale = 1.05 })
		for _, c in { { "C5_Branch", -24, -8, 0.95, 20 }, { "C5_Fan", -35, 7, 0.9, 100 }, { "C5_Tube", 32, 6, 0.8, 0 }, { "C5_Brain", -13, 8, 0.75, 40 }, { "C5_Anemone", -4, -8, 0.9, 0 }, { "C5_Branch", 35, -8, 0.7, 200 } } do
			put(c[1], T * CFrame.new(c[2], 2.4, c[3]) * CFrame.Angles(0, math.rad(c[5]), 0), { solo = true, ghost = c[1] ~= "C5_Brain", scale = c[4] })
		end
		put("C5_Kelp", T * CFrame.new(-19, 2.4, 9), { ghost = true, solo = true, scale = 1.35, tag = "Sway", attrs = { AngleDeg = 3, Period = 5, Rooted = true } })
		put("C5_Kelp", T * CFrame.new(25, 2.4, -9), { ghost = true, solo = true, scale = 1.15, tag = "Sway", attrs = { AngleDeg = 3, Period = 4.4, Rooted = true } })
		W.FK.fish("Clown", 5, T * CFrame.new(-10, 18, 0), V(56, 18, 20), W.deco, 0.95, 6)
		W.FK.fish("Tang", 4, T * CFrame.new(8, 30, 0), V(58, 14, 20), W.deco, 0.95, 7)
		W.FK.fish("Puffer", 1, T * CFrame.new(-22, 24, 0), V(26, 12, 14), W.deco, 1.2, 3)
		W.FK.fish("Banana", 1, T * CFrame.new(0, 12, 0), V(68, 8, 22), W.deco, 1.1, 5)
		for i, x in { -28, -6, 18, 34 } do W.FK.shaft(at(x, 44, -6 + i * 2), at(x - 6, 4, i * 2 - 2), 4, 11, W.deco) end
		W.light(part("TankLight", T * CFrame.new(0, 58, 0), V(1, 1, 1), "CFF6FF", nil, { Transparency = 1, CanCollide = false, CanQuery = false }), "A8ECFF", 46, 0.5)
	end
	put("R_ToyChest", cf(-20, 0, -108, -90))
	part("OverMouse", cf(14, 33, -189.2), V(16, 38, 1.6), "F3ECE0", Enum.Material.SmoothPlastic)
	part("PanelRail", cf(14, 53, -189.2), V(17, 3, 3.6), "FBF6EC", Enum.Material.SmoothPlastic)
	put("A_House", cf(105, 0, -5), { scale = 0.9, ghost = true, solo = true })
	W.solid(cf(105, 0, -5), 0.9, {
		{ -49, 0, -22, 49, 2.8, 23 }, { 26, 32, 8.6, 40.6, 38, 17.4 }, -- lawn, bath tub
		{ -46, 0, -20, 46, 4, 20 }, { -46.2, 4, -19, -43.8, 86, 19 }, { 43.8, 4, -19, 46.2, 86, 19 }, { -44, 4, -19, 44, 86, -17 }, { -44, 86, -19, 44, 88, 19 }, -- shell
		{ -44, 30, -17, 20, 32, 19 }, { 20, 30, -3, 44, 32, 19 }, { -20, 58, -17, 44, 60, 19 }, { -44, 58, -3, -20, 60, 19 }, -- floors round the two stairwells
		{ 12.06, 16.35, -15, 48.86, 18.35, -4, 49.6 }, { -48.86, 44.35, -15, -12.06, 46.35, -4, -49.6 }, { 41, 30, -15, 44, 32, -4 }, { -44, 58, -15, -41, 60, -4 }, -- stairs run as ramps
		{ -3, 4, -17, -1, 30, 2 }, { 3, 32, -17, 5, 58, 2 }, { -37, 4, -2.5, -23, 12, 8.5 }, { -32, 32, -4, -12, 39, 8 }, { 19, 66.6, -3, 33, 68.4, 11 }, -- inner walls, sofa, bed, table
		{ -3.3, 97, -23, 55.7, 99.4, 23, -28.3 }, { -55.7, 97, -23, 3.3, 99.4, 23, 28.3 }, { 26.5, 89, -3.5, 33.5, 107, 3.5 }, -- roof, chimney
	})
	put("G_DoorFrame", cf(40, 0, 190), { solo = true })
	put("G_Door", cf(42, 0, 186, 25), { solo = true })

	---------------------------------------------------------------- the toy train: closed loop round the rug and under the bed
	local TRACK = { { -84, -20 }, { -58, -52 }, { -14, -46 }, { 16, -10 }, { 43, -20 }, { 50, -70 }, { 95, -126 }, { 148, -104 }, { 164, -44 }, { 163, 18 },
		{ 122, 42 }, { 56, 46 }, { -8, 54 }, { -60, 50 }, { -88, 20 } }
	put("G_Track", cf(0, 0, 0))
	local train = Instance.new("Model")
	train.Name = "ToyTrain"
	local pts = {}
	for _, p in TRACK do table.insert(pts, ("%g,%g"):format(W.O.X + p[1], W.O.Z + p[2])) end
	train:SetAttribute("Points", table.concat(pts, ";"))
	train:SetAttribute("Y", W.O.Y - 0.2)
	train:SetAttribute("Speed", 20)
	train.WorldPivot = cf(0, 0, 0)
	for i, a in { "G_Engine", "G_Wagon", "G_Wagon", "G_Wagon" } do
		local car = put(a, cf(0, 0, 0), { solo = true, parent = train })
		car.Name = "Car" .. i
		car:SetAttribute("Behind", ({ 0, 33, 62, 91 })[i])
		for _, p in car:GetDescendants() do if p:IsA("BasePart") then p.Name = "Body" .. p.Name end end
	end
	train:SetAttribute("Carry", "train") -- this bunch rides in the second wagon
	train:SetAttribute("CarryBehind", 62)
	CS:AddTag(train, "TrainLoop")
	train.Parent = W.geo
	put("G_BookFlat_B", cf(-112, 0, 22, 80)) -- the station platform beside the rails

	---------------------------------------------------------------- rug: start, the first things you see
	put("G_Rug", cf(-30, 0, 6), { scale = 0.46, solo = true })
	W.peelway(cf(-52, 0.6, 31), { home = true, scale = 0.8, out = V(5.5, 34, -19) })
	W.start(-46, 1.2, 10, V(0, 0, -1)) -- the first thing that can happen is straight ahead: cups, and a bunch behind them
	put("R_GameBoxes", cf(-2, 0, 22, 14), { scale = 0.86 })
	-- letter blocks in the order a child laid them down. Hop P, E, E again, L
	local LETTERS = { { "P", 26, 23, 8 }, { "E", 44, 18, -7 }, { "L", 62, 23, 12 } }
	local keys = {}
	for _, b in LETTERS do
		local at = cf(b[2], 0, b[3], b[4])
		put("G_Block_" .. b[1], at)
		table.insert(keys, { cf = at * CFrame.new(0, 14.15, 0), size = V(13.4, 0.35, 13.4), color = hex("FFE27A") })
	end
	W.FK.puzzle("SpellPeel", cf(44, 0, 20), { Kind = "Order", Sequence = "1,2,2,3", Letters = "PEEL", Banana = "peel", Done = "P-E-E-L!", Card = "SPELL IT" }, keys, W.geo)
	put("G_Block_A", cf(-26, 0, -22, 30))
	put("G_Block_B", cf(82, 0, 22, 12))
	-- party cups stacked up between you and your first banana: what else would you do with them
	local function cups(x: number, z: number, yaw: number, rows: number, name: string)
		local at = cf(x, 0, z, yaw)
		local m = W.FK.smash(name, at, W.geo, { Light = true, Sound = "cups" })
		for r = 0, rows - 1 do
			for i = 0, rows - r - 1 do
				put(if (i + r) % 2 == 0 then "S5_CupRed" else "S5_CupBlue", at * CFrame.new((i - (rows - r - 1) / 2) * 7.3, r * 8, 0), { solo = true, parent = m, scale = 1 })
			end
		end
		return m
	end
	cups(-46, -9, 0, 4, "CupPyramid")
	cups(-84, 74, -20, 3, "CupsByBeanbag")
	cups(150, 70, 60, 4, "CupsByBed")
	-- somebody's brick tower, in the corner between the bedside table and the wardrobe
	do
		local at = cf(192, 0, 46, 20)
		local m = W.FK.smash("BrickTower", at, W.geo, { Sound = "brick" })
		for i = 0, 6 do
			put("S5_Brick" .. ({ "Red", "Blue", "Yellow" })[i % 3 + 1], at * CFrame.new(0, i * 4, 0) * CFrame.Angles(0, math.rad(90 * (i % 2)), 0), { solo = true, parent = m })
		end
	end
	put("R_Car_A", cf(-98, 0, -54, 40))

	---------------------------------------------------------------- soft things (all of them bounce)
	local function soft(name, x, z, yaw, size, h, rise, scale)
		local m = put(name, cf(x, 0, z, yaw), { scale = scale })
		return W.bounce(m, cf(x, h / 2, z, yaw), V(size.X, h, size.Y), rise)
	end
	soft("G_Cushion", -64, -100, 12, Vector2.new(27, 27), 9.5, 48)                       -- -> toy chest
	W.bounceOn(cf(-20, 32.5, -108, -90), V(70, 3, 35), 54)                                 -- toy chest plush -> bed
	for _, z in { -142, -74 } do
		local p = put("G_Pillow", cf(197, 51.4, z, -90), { solo = true })
		W.bounce(p, cf(197, 56.5, z, -90), V(48, 12, 30), 52)
	end
	soft("R_Whale", -130, -121, 90, Vector2.new(26, 50), 22, 108)                        -- -> bookshelf, up to shelf 100
	soft("G_Beanbag", -130, 62, 0, Vector2.new(50, 50), 18, 92)                          -- -> desk
	soft("G_Cushion", -34, 80, -8, Vector2.new(27, 27), 9.5, 42)                         -- -> bottom drawer
	local teddy = put("G_Teddy", cf(143, 0, 138, -135), { scale = 0.8 })                    -- teddy's lap -> wardrobe
	W.bounce(teddy, cf(141, 13, 136, -135), V(30, 26, 34), 112)
	-- dresser drawers: jumpers in each open drawer
	for _, d in { { 15, 50, 58.4, 13, 40 }, { 40, 34, 43.4, 11, 40 }, { 64, 20, 30.5, 9, 30 } } do -- pile's foot, pile z, open part's z, its depth, rise
		put("G_Clothes", cf(-34, d[1], 165 - d[2], 180), { solo = true, ghost = true })
		W.bounceOn(cf(-34, d[1] + 15.8, 165 - d[3]), V(92, 2.6, d[4]), d[5])
	end
	put("R_Hamper", cf(-205, 0, 68))
	W.bounceOn(cf(-205, 42, 68), V(30, 4, 30), 84) -- -> over the rim of the fish tank

	---------------------------------------------------------------- bookshelf: books sorted by size are the stairs, a pothos trails down the side
	put("G_BookStairs_L", cf(-128, 10, -174))
	put("G_StackStairs_R", cf(-131, 40, -174))
	put("G_BookStairs_L", cf(-128, 70, -174))
	put("G_StackStairs_R", cf(-131, 100, -174))
	put("G_BookRow_C", cf(-165, 10.05, -174))
	put("G_BookRow_C", cf(-93, 40.05, -174))
	put("G_BookRow_C", cf(-165, 70.05, -174))
	put("G_BookRow_C", cf(-93, 100.05, -174))
	put("G_BookRow_A", cf(-106, 130.05, -174))
	put("R_Robot", cf(-140, 130.05, -172, 10), { scale = 0.65 })
	put("G_BookRow_A", cf(-150, 160.05, -174))
	put("G_BookRow_B", cf(-108, 160.05, -174))
	put("G_Rocket", cf(-118, 189, -172, 20))
	put("G_Globe", cf(-92, 189, -172, 40))
	put("G_Pothos", cf(-163, 189, -174))
	-- The plant has trailed down into the corner; its leaves wind round the stem five to a turn, a loose spiral from
	-- shelf 130 to the top board (one leaf to the next is an easy hop; the leaf above your head is a full turn up).
	for i = 0, 2 do put("G_Vine", cf(-198, 212 - i * 30, -164, i * 70), { ghost = true, solo = true }) end
	put("G_Vine", cf(-174, 207, -172, 20, 0, 78), { ghost = true, solo = true })
	for i = 0, 15 do
		local a = math.rad(48 + i * 72)
		local leaf = put("G_LeafPad", cf(-198 + math.cos(a) * 11.5, 133 + i * 3.6, -164 + math.sin(a) * 11.5, 90 - math.deg(a) + 180, i % 3 - 1), { solo = true, solid = true, scale = 1.05 })
		leaf.Name = "LeafPad"
	end
	-- one strand hangs over the shelf's front corner with the first leaf on it: the way out of shelf 130 and round to the stem
	for i = 0, 1 do put("G_Vine", cf(-180, 186 - i * 28, -152, i * 90), { ghost = true, solo = true }) end
	put("G_LeafPad", cf(-179, 130.6, -142, 180, 0), { solo = true, solid = true, scale = 1.05 }).Name = "LeafPad"

	---------------------------------------------------------------- desk top
	do -- Kevin's laptop, standing ON the desk: a real keyboard with keys as big as doormats, and a screen you can fall into
		local LP = cf(-193.5, 74, -34, 90) -- clear of the window sill, which sticks out over the back of the desk
		local m = W.group("KevinLaptop", LP)
		m:SetAttribute("Stage", "BananaOS")
		put("K_Laptop", LP, { ghost = true, solo = true, parent = m })
		local lid = LP * CFrame.new(0, 2.2, -14.6) * CFrame.Angles(math.rad(-13), 0, 0)
		local function bit(name, at, size, color, props) local p = part(name, at, size, color, SM, props) p.Parent = m return p end
		W.solid(LP, 1, { { -23, 0, -15.5, 23, 1.5, 15.5 }, { -23, 1.5, 4.2, 23, 2, 15.5 }, { -23, 1.5, -15.5, 23, 2, -10.6 } })
		bit("Lid", lid * CFrame.new(0, 15.6, -0.8), V(46, 31, 1.5), "8C93A3", { Transparency = 1, CastShadow = false })
		local screen = bit("Screen", lid * CFrame.new(0, 15.9, 0.32) * CFrame.Angles(0, PI, 0), V(42.8, 27.6, 0.2), "12131C", { CanCollide = false, CanQuery = false, CastShadow = false })
		for r, row in { "QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM" } do
			for i = 1, #row do
				local c = string.sub(row, i, i)
				local key = put("K_Key", LP * CFrame.new((i - (#row + 1) / 2) * 3.95 - (r - 2) * 0.6, 1.5, -12.35 + r * 3.65), { solo = true, parent = m })
				key.Name = "Key_" .. c
				for _, p in key:GetChildren() do p.Name, p.CollisionFidelity = "Body", Enum.CollisionFidelity.Box end
			end
		end
		local bar = put("K_KeyWide", LP * CFrame.new(0, 1.5, 2.25), { solo = true, parent = m })
		bar.Name = "Key_SPACE"
		for _, p in bar:GetChildren() do p.Name, p.CollisionFidelity = "Body", Enum.CollisionFidelity.Box end
		W.light(bit("ScreenLight", LP * CFrame.new(0, 14, 4), V(1, 1, 1), "FFFFFF", { Transparency = 1, CanCollide = false, CanQuery = false }), "B9A6FF", 22, 0.7)
		CS:AddTag(m, "Laptop")

		-- what is on it: a 2D stage where jump turns gravity over
		local face = screen.CFrame * CFrame.new(0, 0, 2.2)
		local items = {
			{ x = 13, y = -11.7, w = 15, h = 1.6, kind = "solid" }, { x = -6.5, y = -11.7, w = 7, h = 1.6, kind = "solid" }, { x = -17, y = -11.7, w = 6, h = 1.6, kind = "solid" },
			{ x = 15, y = 11.7, w = 11, h = 1.6, kind = "solid" }, { x = 0, y = 11.7, w = 10, h = 1.6, kind = "solid" }, { x = -15, y = 11.7, w = 11, h = 1.6, kind = "solid" },
			{ x = 4, y = 0, w = 9, h = 1.6, kind = "solid" }, { x = -9, y = 1, w = 7, h = 1.6, kind = "solid" },
			{ x = 0, y = -13.1, w = 44, h = 1, kind = "hazard" }, { x = 0, y = 13.1, w = 44, h = 1, kind = "hazard" },
			{ x = 1, y = 8.4, w = 2.4, h = 2.4, kind = "mini" }, { x = 6.6, y = -3.2, w = 2.4, h = 2.4, kind = "mini" }, { x = -9, y = -2.2, w = 2.4, h = 2.4, kind = "mini" },
		}
		local os = W.FK.stage2d({ name = "BananaOS", cf = face, size = Vector2.new(42, 27), entry = Vector2.new(17.5, -9), exit = Vector2.new(-17, -8.8), banana = "laptop",
			entryMouth = (lid * CFrame.new(0, 6, 3.4)).Position, exitMouth = (lid * CFrame.new(-13, 33, 0.5)).Position, exitFling = V(22, 26, 0), items = items }, W.geo)
		os:SetAttribute("Mode", "flip")
		os:SetAttribute("Speed", 0.74)
		local function pixel(x, y, w, h, color, z, glow)
			local p = part("Pixel", face * CFrame.new(x, y, z or -3), V(w, h, 0.5), color, if glow then Enum.Material.Neon else SM, { CanCollide = false, CanQuery = false, CastShadow = false })
			p.Parent = os
			return p
		end
		for i = -3, 3 do pixel(i * 6, 0, 0.12, 26, "2A2F52", -2.45) end
		for i = -2, 2 do pixel(0, i * 5, 42, 0.12, "2A2F52", -2.45) end
		for _, it in items do
			if it.kind == "solid" then
				pixel(it.x, it.y, it.w, it.h, "3A4BB8")
				pixel(it.x, it.y + (if it.y > 5 then -1 else 1) * (it.h / 2 - 0.15), it.w, 0.3, "5BF2DA", -3.06, true)
			elseif it.kind == "hazard" then
				for k = -14, 14 do
					local spike = pixel(k * 1.5, it.y + (if it.y > 0 then -0.5 else 0.5), 1.05, 1.05, "FF4F7B", -3, true)
					spike.CFrame *= CFrame.Angles(0, 0, math.rad(45))
				end
			end
		end
		for _, e in { { 17.5, "8EDB4A" }, { -17, "FFD43F" } } do -- in, and out
			pixel(e[1], -9.6, 3.6, 2.6, e[2], -2.9)
			pixel(e[1], -8.1, 4.6, 1, e[2], -2.85)
		end
	end
	put("G_DeskLamp", cf(-208, 74, -74, 50))
	put("G_PencilCup", cf(-182, 74, -74))
	put("G_BookStairs_L", cf(-213, 74, 22, 90)) -- up to the window sill
	put("G_Mug", cf(-176, 74, 34, 200))
	put("G_Notebook", cf(-176, 74, 6, 82), { scale = 0.75 })

	---------------------------------------------------------------- other surfaces
	put("G_TableLamp", cf(212, 54, 6))
	do -- its pull cord: lights out
		local at = L(203.5, 63, 14)
		local m = Instance.new("Model")
		m.Name, m.WorldPivot = "LampCord", CFrame.new(at + V(0, 18, 0))
		local bead = part("Bead", CFrame.new(at), V(3, 3, 3), "E8745A", SM, { Shape = Enum.PartType.Ball, CanCollide = false, CanQuery = false })
		local cord = part("Cord", CFrame.new(at + V(0, 10.5, 0)), V(0.35, 18, 0.35), "F3E4C8", Enum.Material.Fabric, { CanCollide = false, CanQuery = false })
		bead.Parent, cord.Parent, m.Parent = m, m, W.geo
		CS:AddTag(m, "LampCord")
	end
	put("G_Clock", cf(201, 54, -14, -78))
	W.light(part("LampGlow", cf(212, 92, 6), V(1, 1, 1), "FFE7A8", SM, { Transparency = 1, CanCollide = false }), "FFD9A0", 55, 1)
	put("R_WallShelf", cf(-28, 132, -190), { solo = false })
	put("R_WallShelf", cf(66, 137, -190))
	put("R_Trophy", cf(-48, 132, -180))
	put("R_Car_B", cf(-20, 132, -180, 90))
	put("R_Trophy", cf(94, 137, -180), { scale = 0.8 })
	put("G_BookRow_C", cf(42, 137, -181))
	put("R_WallClock", cf(150, 196, -190), { ghost = true })
	put("R_Frame_A", cf(10, 196, -190), { ghost = true })
	put("R_Frame_B", cf(230, 172, -108, -90), { ghost = true })
	put("R_Frame_A", cf(-34, 152, 190, 180), { ghost = true })
	put("R_Trophy", cf(8, 84, 168))
	put("R_Robot", cf(-76, 84, 170, 170), { scale = 0.8 })
	put("R_Dino", cf(-34, 84, 176, 90), { scale = 0.7 })
	put("G_Shoebox", cf(214, 198, 160, -80))
	put("R_GameBoxes", cf(206, 198, 88, 96), { scale = 0.9 })

	---------------------------------------------------------------- floor clutter: where a child leaves things
	put("G_Backpack", cf(-134, 0, -76, 130))
	put("R_Guitar", cf(-62, 0, -171, 0, -8))
	put("R_Bin", cf(-213, 0, -112))
	put("G_Sneaker", cf(44, 0, 120, 20))
	put("G_Sneaker", cf(58, 0, 126, -14))
	put("G_Ball", cf(64, 0, 92))
	put("G_Skateboard", cf(108, 0, 78, 64))
	put("R_Xylophone", cf(-140, 0, 116))
	do -- eight bars, eight notes: run up it and it plays the scale
		local xy = Instance.new("Model")
		xy.Name, xy.WorldPivot = "Xylophone", cf(-140, 0, 116)
		for i = 0, 7 do
			local x = -34 + i * 9.7
			local b = W.Kit.part({ Name = "Body", Size = V(8.6, 0.5, 36 - i * 1.7), CFrame = cf(-140 + x, 9 + x * math.tan(math.rad(14)) + 3.2, 116), Color = hex(({ "FF5A4B", "FF9A3D", "FFD23D", "8EDB4A", "2FD3B4", "3F9BFF", "7F6BFF", "E85FC0" })[i + 1]),
				Material = Enum.Material.Neon, Transparency = 1, CastShadow = false }, xy)
			b:SetAttribute("Note", i + 1)
		end
		xy.Parent = W.geo
		CS:AddTag(xy, "Xylophone")
		local notes = {} -- and its banana wants to hear all eight
		for _, b in xy:GetChildren() do table.insert(notes, { cf = b.CFrame * CFrame.new(0, 0.14, 0), size = b.Size, color = b.Color, n = b:GetAttribute("Note") }) end
		W.FK.puzzle("PlayTheScale", cf(-140, 0, 116), { Kind = "All", Window = 12, Banana = "xylo", Done = "ENCORE!", Card = "PLAY ALL 8 NOTES", Icon = "♪", Near = 44 }, notes, W.geo)
	end
	-- A sock is a tube with nothing inside and a flat underside. Looked into, it had no inside (owner, 2026-12-19: "a texture that does not
	-- load"), it flickered against the floor, and its hull let you half way in and no further. Both sides drawn, a hair off the floor, solid.
	local function sock(at: CFrame, o: { [string]: any }?)
		for _, p in put("R_Sock", at, o):GetDescendants() do
			if p:IsA("MeshPart") then p.DoubleSided, p.CollisionFidelity = true, Enum.CollisionFidelity.Hull end
		end
	end
	sock(cf(20, 0.08, 92, 130))
	sock(cf(94, 0.08, 150, 30))
	put("G_Notebook", cf(-60, 0, 116, 30))
	for i, c in { { 14, 70, 60, "D9574B" }, { -8, 100, 15, "E9B44C" }, { -80, 96, 100, "4C86C8" }, { -6, -40, 35, "5FAE6C" } } do
		if i ~= 4 then
			local m = put("G_Crayon", cf(c[1], 2.2, c[2], c[3], 90))
			for _, p in m:GetChildren() do p.Color = hex(c[4]) end
		end
	end
	put("R_Brick_D", cf(-100, 0, -82, 10))
	put("R_Brick_B", cf(88, 0, 116, 33))

	---------------------------------------------------------------- ceiling: planets on strings (pull from one to the next), lamp, glider
	for i, p in { { -84, 212, -112, "A" }, { -24, 217, -52, "B" }, { 40, 212, 2, "C" }, { 98, 216, 52, "D" }, { 150, 212, 98, "E" } } do
		local s = W.FK.pullStar(L(p[1], p[2], p[3]), { attractorRadius = 96, pullSpeed = 78, exitBoost = 1.1, chainId = "Planets", index = i, color = hex("9BE9FF") }, W.geo)
		for _, d in s:GetChildren() do
			if d:IsA("BasePart") and d.Name ~= "HaloRing" then d.Transparency = 1 end
		end
		local pl = put("G_Planet_" .. p[4], cf(p[1], p[2], p[3]), { ghost = true, solo = true, scale = 0.8, tag = "Spin", attrs = { Axis = "Y", SpeedDeg = 14 + i * 3 } })
		pl.Name = "Planet"
		part("String", cf(p[1], (p[2] + 7 + 250) / 2, p[3]), V(0.25, 250 - p[2] - 7, 0.25), "F3E4C8", SM, { CanCollide = false, CanQuery = false })
	end
	local lamp = put("R_Pendant", cf(0, 250, 70), { ghost = true, tag = "Sway", attrs = { AngleDeg = 1.5, Period = 6 } })
	W.light(lamp:FindFirstChildWhichIsA("BasePart") :: BasePart, "FFE3B0", 60, 0.8)
	put("G_Plane", cf(76, 176, -58, -40, 4, 8), { solo = true, tag = "Sway", attrs = { AngleDeg = 3, Period = 7 } })
	for _, s in { { -130, -188, 0 }, { -30, -188, 0 }, { 70, -188, 0 }, { 170, -188, 0 } } do
		put("R_FairyLights", cf(s[1], 238, s[2], s[3]), { ghost = true, solo = true })
	end
	for _, z in { -130, -30, 70 } do put("R_FairyLights", cf(228, 238, z, 90), { ghost = true, solo = true }) end

	---------------------------------------------------------------- the toy theatre (2D stage): the xylophone is its orchestra, and its last note leads to the tube
	local T0 = V(-141, 36, 178)
	local function THEATRE_DOOR(stage: CFrame): CFrame return stage * CFrame.new(38, -36, -12.5) end
	local stageCF = CFrame.lookAt(L(T0.X, T0.Y, T0.Z), L(T0.X, T0.Y, 0)) -- out toward the audience
	put("A_Theatre", stageCF, { ghost = true, solo = true })
	W.solid(stageCF, 1, { { -54, 27, -11, 54, 36, 10 }, { -52, -36, -11, 52, -25, 10 }, { -52, -25, 7, 52, 27, 10 }, { -52, -25, -10, -43, 27, 7 }, { 43, -25, -10, 52, 27, 7 } })
	put("A_Sign", stageCF * CFrame.new(6, 36, 5), { ghost = true, solo = true, glow = 0.5 })
	local stage = W.FK.stage2d({
		name = "ToyTheatre", cf = stageCF, size = Vector2.new(84, 50), entry = Vector2.new(38, -16.8), exit = Vector2.new(-33, 16.5), banana = "theatre",
		door = "Hole", entryMouth = (THEATRE_DOOR(stageCF) * CFrame.new(0, 3.1, -1.1)).Position, exitMouth = L(T0.X - 33, 77, 178), exitFling = V(15, 34, -2),
		items = {
			{ x = 33.5, y = -21.5, w = 17, h = 6, kind = "solid" }, -- dock
			{ x = 8, y = -18.4, w = 14, h = 2.4, kind = "solid", move = { dx = 10, dy = 0, period = 5, phase = 0 } }, -- steamer
			{ x = 13, y = -9.5, w = 2.6, h = 2.6, kind = "mini" },
			{ x = -12, y = -19.2, w = 10, h = 10, kind = "solid" }, -- island
			{ x = -25.5, y = -17, w = 7, h = 3, kind = "bounce" }, -- drum
			{ x = -35, y = -3.5, w = 11, h = 1.6, kind = "oneway" }, { x = -21, y = 2, w = 8, h = 1.6, kind = "oneway" }, -- clouds on strings
			{ x = -21, y = 7.6, w = 2.6, h = 2.6, kind = "mini" },
			{ x = -6, y = 2.5, w = 8, h = 2.8, kind = "oneway", move = { dx = 0, dy = 6, period = 4.6, phase = 0 } }, -- the moon goes up and down
			{ x = 10, y = 10, w = 11, h = 1.6, kind = "oneway" }, { x = 24, y = 6.5, w = 8, h = 1.6, kind = "oneway" },
			{ x = 24, y = 12.2, w = 2.6, h = 2.6, kind = "mini" },
			{ x = -4, y = 15.6, w = 16, h = 1.5, kind = "oneway" }, { x = -29, y = 12.2, w = 16, h = 1.5, kind = "solid" },
			{ x = -8.5, y = -23.5, w = 67, h = 3, kind = "hazard" },
		},
	}, W.geo)
	local function on(asset: string, x: number, y: number, z: number?, item: number?)
		local m = put(asset, stageCF * CFrame.new(x, y, z or -3), { ghost = true, solo = true, parent = if item then stage else nil })
		if item then m.Name = "Item" .. item end
		return m
	end
	on("A_Dock", 33.5, -21.5)
	on("A_Boat", 8, -18.4, nil, 2)
	on("A_Rock", -12, -19.2)
	on("A_Drum", -25.5, -17)
	on("A_CloudA", -35, -4.6)
	on("A_CloudB", -21, 1.1)
	on("A_Moon", -6, 2.5, nil, 9)
	on("A_CloudC", 10, 8.9)
	on("A_CloudD", 24, 5.6)
	on("A_Plank", -4, 15.6)
	on("A_Plank", -29, 12.2)
	for i, w in { { "A_WaveB", -1.2, -21.6, 2.6 }, { "A_WaveA", -3.6, -22.2, -2.2 }, { "A_WaveB", -6.2, -23.4, 1.8 } } do
		local m = on(w[1], 0, w[3], w[2])
		m:SetAttribute("Offset", V(w[4], 0, 0))
		m:SetAttribute("Period", 2.6 + i * 0.4)
		CS:AddTag(m, "Drift")
	end
	local fin = on("A_Shark", -4, -21.8, -2.4)
	fin:SetAttribute("Offset", V(15, 0, 0))
	fin:SetAttribute("Period", 9)
	CS:AddTag(fin, "Drift")
	for _, x in { -26, 0, 26 } do -- stage lights
		local l = Instance.new("SpotLight")
		l.Color, l.Range, l.Angle, l.Brightness, l.Face, l.Parent = hex("FFF6E0"), 45, 110, 1.6, Enum.NormalId.Front, part("StageLight", stageCF * CFrame.new(x, 20, -14) * CFrame.Angles(math.rad(-30), PI, 0), V(1, 1, 1), "FFFFFF", nil, { Transparency = 1, CanCollide = false, CanQuery = false })
	end
	-- the way in: the theatre's stage door. Somebody cut Kevin out of a sheet of paper and taped it to the front of the stage, right under the spot
	-- where you come on. Walk into the hole and you are paper too. On stage you step out of the same sheet, and leave through the next one.
	_ = W.cut("Paper", THEATRE_DOOR(stageCF), "FF86B2", 0.9)
	W.spot("ToyTheatre", THEATRE_DOOR(stageCF) * CFrame.new(0, 2, -21) * CFrame.Angles(0, PI, 0))
	for _, d in { { 38, -18.5 }, { -33, 12.95 } } do put("K7_CutPaper", stageCF * CFrame.new(d[1], d[2], -1.2), { solo = true, ghost = true, scale = 0.52 }) end -- he walks on through one and off through the other
	put("K7_CutPaper", cf(T0.X - 33, 72.4, 183, 0, 90), { solo = true, ghost = true, scale = 0.9 }) -- it comes out flat on the roof, clear of the wall

	---------------------------------------------------------------- behind the skirting board: the mouse is out
	put("A_MouseArch", cf(14, 0, -189.4), { ghost = true, solo = true })
	local home = cf(14, 0, -196)
	put("A_MouseHome", home, { ghost = true, solo = true })
	W.solid(home, 1, { { -23, -3, -25, 23, 0, 4 }, { -23, 0, -26, 23, 21, -24 }, { -24, 0, -25, -22, 21, 0 }, { 22, 0, -25, 24, 21, 0 }, { -23, 20, -25, 23, 22, 0 }, { -23, 0, -1, -6, 20, 0 }, { 6, 0, -1, 23, 20, 0 },
		{ -20, 0, -22, -6, 5, -14 }, { 4.6, 0, -16.4, 11.4, 6.2, -9.6 } })
	do -- toy bricks walled up the mouse hole. They did not cement them
		local at = cf(14, 0, -183.6)
		local m = W.FK.smash("BrickWall", at, W.geo, { Sound = "brick", Boom = true, Opens = "THE MOUSE IS OUT!", View = V(0.3, 0.35, 1) })
		for r = 0, 2 do
			for i = 0, 1 do
				put("S5_Brick" .. ({ "Red", "Yellow", "Blue", "Yellow", "Blue", "Red" })[r * 2 + i + 1], at * CFrame.new((i - 0.5) * 9.2, r * 4, 0), { solo = true, parent = m })
			end
		end
		put("S5_BrickGreen", at * CFrame.new(-2.4, 12, 0), { solo = true, parent = m })
		put("K7_StencilBoom", at * CFrame.new(0, 6, 2.4) * CFrame.Angles(0, PI, 0), { solo = true, ghost = true, parent = m, scale = 1.5 })
		W.boomer("Alarm", cf(62, 0, -128, 200), { Fuse = 9 }) -- set for school. It is the holidays and it has had enough
	end
	W.light(part("MouseLamp", home * CFrame.new(0, 15, -12), V(1, 1, 1), "FFE0A0", nil, { Transparency = 1, CanCollide = false, CanQuery = false }), "FFC877", 40, 2)

	---------------------------------------------------------------- upstairs bathroom of the doll's house: whoever wired it got gravity backwards
	W.flip(cf(127, 40.6, 3, 0, 0, 180), V(33, 21, 17), cf(108, 29.2, 8, -90))
	sock(cf(134, 52, 4, 20, 180), { solo = true, ghost = true, scale = 0.6 })

	---------------------------------------------------------------- wind-up teeth loose by the door, guarding one
	for _, t in { { 112, 108 }, { 72, 152 }, { 118, 154 } } do W.baddie("Teeth", t[1], 0, t[2], 26, "teeth") end
	-- a trial on the bed. Three lie on the quilt within a jump (feet to fingertips is 13 studs up there); the two over the pillows need the pillows.
	-- They used to hang 14 and 20 up with nothing under them that bounces: nobody could get them
	W.snap(W.trial("pillow", cf(88, 51.6, -108, 90), { V(122, 57.5, -84), V(152, 58.5, -108), V(197, 76, -74), V(197, 76, -142), V(146, 57.5, -138) }, 26, "Marble"))
	W.sign(34, 0, -176, 160)
	W.raceArch(-38, 0, 44, 180)

	---------------------------------------------------------------- the sixteen bunches. The first three are the tutorial, in order
	W.bunch("cups", "Cup Check", "Run through the party cups", -46, 4.6, -27)
	W.bunch("peel", "Spelling Bee", "Hop on the letter blocks: P, E, E, L", 44, 23, 18)
	W.bunch("train", "Kevin Express", "Catch the toy train", 38, 10.5, -36, { roam = 140 }) -- TrainLoop carries it; the server allows for that
	W.bunch("teeth", "Dentist Appointment", "Three sets of teeth by the bedroom door have it coming", 98, 5, 132)
	W.bunch("xylo", "One Hit Wonder", "The xylophone wants to hear all eight notes", -104, 26, 116)
	W.bunch("theatre", "Standing Ovation", "Somebody cut a Kevin out of the wrapping paper. Walk in", T0.X + 2, 76, 172)
	W.bunch("tank", "Something Fishy", "Bounce off the laundry, over the rim, down you go", -210, 73.5, 124)
	W.bunch("flip", "Wrong Way Up", "In the doll's house bathroom, down is up", 137, 47.6, 6)
	W.bunch("pillow", "Lost Marbles", "Stomp the stopwatch on the bed. They are bouncing", 166, 60, -108)
	W.bunch("drawer", "Top Drawer", "Every open drawer is full of jumpers", -34, 89.4, 160)
	W.bunch("laptop", "Totally Hacked", "Kevin wrote his password on a sticky note", -171, 82, -62)
	W.bunch("shelf", "Well Read", "A whale, some books, a plant that needs watering", -140, 193.4, -160)
	W.bunch("planets", "Space Monkey", "Pull yourself from planet to planet", 8, 214, -26)
	W.bunch("glider", "Frequent Flyer", "Something is parked on the paper plane", 76, 186.4, -58)
	W.bunch("mouse", "Mouse Savings Bank", "Somebody bricked up the mouse. The alarm clock could help", 27, 4.4, -216, { view = V(-0.6, 0.35, 1) })
	W.bunch("night", "Sleep Tight", "Teddy only shows it with the lights out", 143, 66.4, 138, { revealBy = "Dark" })
	W.finish(-30, 4, 14, V(8, 8, 8))
	W.portal("Lobby2", cf(82, 20, 214), V(84, 40, 6)) -- out through the bedroom door
	W.zone("FlutterZone", L(-190, 120, -20), 22)
	-- real grain sizes: one board of this room is wider than you are tall, so its figure has to be too
	local WOOD = { G_Desk = "Walnut", G_Chair = "Walnut", G_Bookshelf = "Walnut", G_Bed = "Oak", G_Nightstand = "Oak", G_Floor = "Oak", G_Dresser = "Oak", R_Wardrobe = "Painted", G_Door = "Painted", G_DoorFrame = "Painted", G_Window = "Painted",
		R_ToyChest = "Painted", G_Skirting = "Painted", G_Crown = "Painted", A_House = "Pine", G_Track = "Pine", G_Wagon = "Pine", G_Engine = "Painted", R_WallShelf = "Pine", R_Xylophone = "Pine", R_Guitar = "Pine" }
	for _, d in W.model:GetDescendants() do
		if d:IsA("BasePart") and (d.Material == Enum.Material.Wood or d.Material == Enum.Material.WoodPlanks) then
			local a = d:FindFirstAncestorWhichIsA("Model")
			local kind = a and WOOD[a.Name]
			if not kind then kind = if string.find(a and a.Name or "", "Block") or string.find(a and a.Name or "", "Car%d") then "Painted" else "Pine" end
			d.Material, d.MaterialVariant = Enum.Material.Wood, "Big_" .. kind
		end
	end
	return W.done()
end
