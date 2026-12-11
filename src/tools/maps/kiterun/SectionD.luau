-- Section D "The Long Drop / Skyline" - design: docs/art-revamp2/sections/D_skyline.md (GPT sol, accepted by the Oracle).
-- Loaded by tools/maps/KiteRun.luau: fn()(ctx). All numbers K-local; P(s, y, w) is the design's rotated frame.
-- Builds: Loft 1, Lift Tower + bridge, Loft 2, LO deck + catcher (sail, lintel, cheeks), loom screen, Kite Line Z, rails R1 / RL,
-- three wind hoops, the Lift recovery pad, CP4, 3 bananas; OPTIONAL: Thread Shelf, rails R2 / R3.
-- Deviations from the design: hoops get a fixed Speed (62 / 72 / 82) so the chain always connects (Movement: Speed attribute);
-- Loft 2 is flat at 68.7 (design 68.75 -> 68.60); 0.6-thick screens are 0.7 (thin-collider assert); no kerbs on the lofts.
return function(ctx)
	local OPTIONAL = true
	local L, part, prop, Kit, col = ctx.L, ctx.part, ctx.prop, ctx.Kit, ctx.colors
	local geo, deco = ctx.geo, ctx.deco
	local CollectionService = ctx.CollectionService
	local SMOOTH = Enum.Material.SmoothPlastic
	local n = 0

	local r10 = math.sqrt(10)
	local Ux, Uz = -3 / r10, -1 / r10 -- station axis U (18.4 deg north of west)
	local Vx, Vz = -1 / r10, 3 / r10 -- width axis V
	local function Pl(s, y, w) -- K-local point
		w = w or 0
		return 150 + s * Ux + w * Vx, y, 110 + 1 / 3 + s * Uz + w * Vz
	end
	local function P(s, y, w) -- WORLD point
		local x, yy, z = Pl(s, y, w)
		return L(x, yy, z)
	end
	local Uw = Vector3.new(Ux, 0, Uz)
	-- box in the rotated frame: stations s0..s1, widths w0..w1, heights y0..y1
	local function rbox(name, s0, s1, w0, w1, y0, y1, color, collide, transparency)
		local f = if collide then part else prop
		n += 1
		return f({ Name = name, Size = Vector3.new(s1 - s0, y1 - y0, w1 - w0),
			CFrame = CFrame.fromMatrix(P((s0 + s1) / 2, (y0 + y1) / 2, (w0 + w1) / 2), Uw, Vector3.yAxis),
			Color = color, Material = SMOOTH, Transparency = transparency or 0 }, geo)
	end
	local function abox(name, x0, x1, y0, y1, z0, z1, color, collide, transparency) -- axis-aligned K-local box
		local f = if collide then part else prop
		n += 1
		return f({ Name = name, Size = Vector3.new(x1 - x0, y1 - y0, z1 - z0),
			CFrame = CFrame.new(L((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)), Color = color, Material = SMOOTH,
			Transparency = transparency or 0 }, geo)
	end
	local function shaft(name, x, z, topY) -- visual support from the water
		n += 1
		prop({ Name = name, Size = Vector3.new(1.5, topY - ctx.BASIN, 1.5), CFrame = CFrame.new(L(x, (topY + ctx.BASIN) / 2, z)),
			Color = col.TIMBER, Material = Enum.Material.Wood }, deco)
	end

	-- nodes
	rbox("D_Loft1", 96, 109, -7, 7, 69.25, 70.75, col.STONE, true)
	abox("D_LiftTower", 51.5, 60.5, ctx.BASIN, 70.75, 85.5, 93.5, col.STONE_MID, true)
	rbox("D_LiftBridge", 97, 102, 5, 12, 69.25, 70.75, col.STONE, true)
	rbox("D_Loft2", 119.5, 131, -7, 7, 67.2, 68.7, col.STONE, true)
	shaft("D_Loft2Post", 26, 59, 67.2)
	ctx.deck("D_LO", -9, 19, 47, 77, 66, geo)
	shaft("D_LOPost1", 5, 62, 64)
	shaft("D_LOPost2", 12, 70, 64)
	-- LO catcher: sail square to U at s 164.7 (north end open = the walk-through gate to the finale), lintel, two cheeks
	rbox("D_SailFace", 164.7, 165.4, -4.55, 7, 66, 82, col.CREAM, true)
	rbox("D_SailSeam", 164.6, 164.7, -4.55, 7, 80, 82, col.CORAL, false)
	rbox("D_GateLintel", 164.7, 165.4, -7.5, -4.55, 72.25, 82, col.CREAM, true)
	rbox("D_CheekS", 138, 164.7, 5.5, 6.2, 66, 82, col.CREAM, true, 0.5)
	rbox("D_CheekN", 138, 161.8, -6.2, -5.5, 66, 82, col.CREAM, true, 0.5)
	rbox("D_CheekNLintel", 161.8, 164.7, -6.2, -5.5, 72.25, 82, col.CREAM, true, 0.5)
	abox("D_LoomScreen", 55, 68, 50, 80, 63.3, 64, col.CREAM, true)
	shaft("D_LoomMast", 62, 62, 50)

	-- rides
	ctx.zipLine("D_LongDrop", P(12, 113.5), P(64, 88.5), ctx.K.Y + 100, ctx.K.Y + ctx.BASIN, geo)
	ctx.grindRail("D_RidgeRail", { P(70, 80), P(92, 73.9) }, nil, geo)
	ctx.grindRail("D_EavesRail", { P(110, 69.5), P(119, 69.0) }, nil, geo)
	shaft("D_RidgePost", 75, 95, 78)
	if OPTIONAL then
		rbox("D_ThreadShelf", 53, 67.5, -6, 6, 73.5, 75, col.STONE, true)
		ctx.grindRail("D_RidgeSpan", { P(106, 74.5), P(119, 73.1) }, nil, geo)
		ctx.grindRail("D_CrownBatten", { P(120, 71.9), P(130, 70.9) }, nil, geo)
	end

	-- wind hoops (as Lobby2 builds them: invisible tagged disc + 12 coral ring props; axis = LookVector)
	local function hoop(name, s, y, pitch, speed)
		local fwd = Uw * math.sqrt(1 - pitch * pitch) + Vector3.new(0, pitch, 0)
		local pos = P(s, y)
		local cf = CFrame.lookAt(pos, pos + fwd)
		local h = part({ Name = "LaunchHoop", Size = Vector3.new(10, 10, 1), CFrame = cf, Transparency = 1, CanCollide = false,
			CanQuery = false, CanTouch = false }, geo)
		CollectionService:AddTag(h, "LaunchHoop")
		h:SetAttribute("Speed", speed)
		h:SetAttribute("HoopName", name)
		local R = 5.5
		for k = 0, 11 do
			local th = k * math.pi / 6
			prop({ Name = "Ring", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2 * R * math.sin(math.pi / 12) + 0.15, 1, 1),
				CFrame = cf * CFrame.new(math.cos(th) * R * math.cos(math.pi / 12), math.sin(th) * R * math.cos(math.pi / 12), 0)
					* CFrame.Angles(0, 0, th + math.pi / 2),
				Color = if k % 2 == 0 then col.CORAL else col.CREAM }, h)
		end
		n += 13
	end
	hoop("D_Hoop1", 134, 71.75, 0.130, 62)
	hoop("D_Hoop2", 143, 72.18, 0.120, 72)
	hoop("D_Hoop3", 151, 72.64, 0.095, 82)

	-- a fall from this layer lands in the east loop: the lift pad against the tower's east face returns you to Loft 1
	local lift = Kit.trampoline(L(66.5, -8.3, 89.5), 184, geo)
	lift.Name = "D_Lift"
	n += 1

	Kit.checkpoint(4, L(5, 66, 62), ctx.M.Checkpoints)
	-- Batch 2 main-line bananas only: 7 down the Long Drop from its top end (rider's root, past the exit lock), and Hoop 3's centre
	-- (low and high lines merge at H1; probe: 1.4 / 0.1 off the root path)
	local za, zb = P(12, 113.5), P(64, 88.5)
	local zb7 = za + (zb - za).Unit * 7 - Vector3.new(0, 4.5, 0) - ctx.K
	ctx.banana(zb7.X, zb7.Y, zb7.Z)
	ctx.banana(Pl(151, 72.64))
	print("Section D built: " .. n .. " parts (+ rides)")
end
