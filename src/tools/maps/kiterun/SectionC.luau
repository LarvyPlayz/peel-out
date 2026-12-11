-- Section C "Kite Tower" - design: docs/art-revamp2/sections/C_tower.md (GPT sol, accepted by the Oracle).
-- Loaded by tools/maps/KiteRun.luau: fn()(ctx). All numbers K-local (x east, y up, z south); heights are deck tops.
-- Climb T1 (24) -> G0 (25) -> wheel -> G1N (37) -> uphill spiral rail -> G2 (68) -> pad P1 -> G3 (85) -> pad P2 -> TT (100).
-- Builds: decks G0, G1N, G1E, G1S, W, G2, G3N, G3S, TT; containment sails / nets (collidable, tagged NoWallJump); the tower
-- wheel (R 12, MaxSpeed 34), the 15-point rail, pads P1 / P2, CP3 on TT, 3 bananas; OPTIONAL: the tilted pad Ps (skill line).
-- Deviations from the design: the sill wedge is replaced by G0's south strip running to T1's edge (a 1-stud step);
-- grated floors are plain slabs; boxes thinner than 0.7 are widened to 0.7 (thin-collider assert).
return function(ctx)
	-- Batch 2: the tilted pad Ps is PARKED (its one probe try landed back on G1N, not G2); OPTIONAL builds nothing else
	local OPTIONAL = false
	local L, part, prop, Kit, col = ctx.L, ctx.part, ctx.prop, ctx.Kit, ctx.colors
	local geo, deco = ctx.geo, ctx.deco
	local CollectionService = ctx.CollectionService
	local SMOOTH = Enum.Material.SmoothPlastic
	local n = 0

	local function box(name, x0, x1, y0, y1, z0, z1, color, transparency) -- collidable K-local box
		n += 1
		return part({ Name = name, Size = Vector3.new(x1 - x0, y1 - y0, z1 - z0),
			CFrame = CFrame.new(L((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)), Color = color, Material = SMOOTH,
			Transparency = transparency or 0 }, geo)
	end
	local function screen(name, x0, x1, y0, y1, z0, z1, net) -- sails (solid cream) and nets (see-through timber): no wall kicks
		local p = box(name, x0, x1, y0, y1, z0, z1, if net then col.TIMBER else col.CREAM, if net then 0.6 else 0)
		CollectionService:AddTag(p, "NoWallJump")
		return p
	end
	local function shaft(name, x, z, topY)
		n += 1
		prop({ Name = name, Size = Vector3.new(1.5, topY - ctx.BASIN, 1.5), CFrame = CFrame.new(L(x, (topY + ctx.BASIN) / 2, z)),
			Color = col.TIMBER, Material = Enum.Material.Wood }, deco)
	end

	-- decks (name, x0, x1, underside, top, z0, z1)
	box("C_G0", 138.6, 173.4, 24, 25, 92.6, 148.4, col.STONE)
	box("C_G0South", 138.6, 165, 24, 25, 148.4, 158.6, col.STONE) -- runs to T1's west edge (x 165): the tower entrance
	box("C_G1N", 138.6, 173.4, 35.5, 37, 92.6, 102, col.STONE)
	box("C_G1E", 149, 173.4, 35.5, 37, 102, 130, col.STONE)
	box("C_G1S", 149, 173.4, 40.25, 41.25, 130, 148.4, col.STONE)
	box("C_W", 149, 160, 53.3, 54.5, 110.8, 148.4, col.STONE)
	box("C_G2", 149, 173.4, 66.5, 68, 92.6, 110, col.STONE)
	box("C_G3N", 165.2, 173.4, 68, 85, 92.6, 110, col.STONE_MID)
	box("C_G3S", 159.8, 173.4, 83, 85, 110, 124, col.STONE)
	box("C_TT", 141, 159, 85.5, 100, 103, 121, col.STONE_MID)
	for _, q in { { 141, 95 }, { 171, 95 }, { 141, 146 }, { 171, 128 } } do
		shaft("C_Leg", q[1], q[2], 24)
	end

	-- containment (design table "Essential containment")
	screen("C_NorthSail", 138, 174, 24, 94, 91.9, 92.6, false)
	screen("C_EastNet", 173.3, 174, 24, 95, 92, 149, true)
	screen("C_EastNetHigh", 173.3, 174, 95, 108, 110, 124, true)
	-- Batch 2: net / baffle bottoms 29.8 -> 31.6: the avatar's head is 5.94 over its feet, so 4.8 over G0 (25) stopped every
	-- walker at the net (T1 -> G0) and the baffle (G0 -> wheel stripe). 31.6 leaves 0.66 of headroom.
	screen("C_SouthNet", 138, 174, 31.6, 88, 148.3, 149, true)
	screen("C_WestRail", 137.9, 138.6, 24, 58, 92, 132.5, true)
	screen("C_WestRailLow", 137.9, 138.6, 24, 27.7, 132.5, 145, true) -- low: Kite Line 3 passes above
	screen("C_WestRailS", 137.9, 138.6, 24, 31, 145, 159, true)
	screen("C_SouthRail", 138, 165, 24, 31, 158.3, 159, true)
	screen("C_WellNet", 148.3, 149, 49, 88, 92.6, 148.4, true)
	screen("C_BaffleW", 138.6, 149, 31.6, 56, 131.8, 132.5, false)
	screen("C_BaffleMid", 149, 160, 31.6, 53.3, 131.8, 132.5, false)
	screen("C_BaffleE", 160, 166, 31.6, 56, 131.8, 132.5, false)
	screen("C_P1Cheek", 154.2, 165.2, 68, 94, 102.65, 103.35, true)
	screen("C_P2CheekN", 159, 170.2, 85, 108, 110.3, 111, true)
	screen("C_P2CheekS", 159, 170.2, 85, 108, 121.2, 121.9, true)
	screen("C_PorchNet", 159.8, 174, 85, 108, 124, 124.7, true)
	screen("C_TTParapetN", 141, 159, 100, 107.8, 103, 103.7, false)
	screen("C_TTParapetS", 141, 159, 100, 107.8, 120.3, 121, false)
	for _, z in { 105.1, 119 } do -- two coral pennants mark TT from below
		n += 2
		prop({ Name = "C_PennantPole", Size = Vector3.new(0.6, 9, 0.6), CFrame = CFrame.new(L(157.5, 104.5, z)), Color = col.TIMBER,
			Material = Enum.Material.Wood }, deco)
		prop({ Name = "C_Pennant", Size = Vector3.new(0.2, 2.4, 3.6), CFrame = CFrame.new(L(157.5, 107.6, z + 1.9)), Color = col.CORAL,
			Material = Enum.Material.Fabric }, deco)
	end

	-- rides
	ctx.pinwheel("C_TowerWheel", L(146, 42.47, 118.2), Vector3.new(0, 0, -1), 12, 34, ctx.K.Y + 25, 1, geo)
	local pts = { L(170, 38.75, 106), L(170, 51, 131) }
	for k = 1, 12 do
		local a = math.rad(15 * k)
		table.insert(pts, L(161 + 9 * math.cos(a), 51 + 0.75 * k, 131 + 9 * math.sin(a)))
	end
	table.insert(pts, L(152, 72.5, 106))
	ctx.grindRail("C_SpiralRail", pts, nil, geo)
	local p1 = Kit.trampoline(L(159.2, 68.7, 97.7), 93, geo, nil, 1.4)
	p1.Name = "C_LoomBed"
	local p2 = Kit.trampoline(L(165, 85.7, 116.1), 88, geo, nil, 1.4)
	p2.Name = "C_DispatchBed"
	n += 2
	if OPTIONAL then -- skill line: sprint-jump south off G1N onto the tilted bed, rebound north onto G2
		local ps = Kit.trampoline(L(162.5, 38.4, 120), 117, geo, Kit.tiltToward(Vector3.new(0, 0, -1), 23), 1.4)
		ps.Name = "C_CrosswindBed"
		n += 1
	end

	Kit.checkpoint(3, L(150, 100, 112), ctx.M.Checkpoints)
	-- Batch 2 main-line bananas only (the three optional ones are gone): every climber rides the wheel and the rail (Ps is parked)
	ctx.banana(146, 42.47 - 12 * math.cos(math.rad(35)), 118.2 - 12 * math.sin(math.rad(35))) -- wheel, 35 deg past the bottom
	ctx.banana(170, 38.75 + 12.25 * 12 / 25 + 2.47, 118) -- rail east leg, rider's root at z 118
	print("Section C built: " .. n .. " parts (+ rides)")
end
