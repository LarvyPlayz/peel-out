--!strict
-- PEEL OUT — Map Generator (Studio Command Bar / Edit Mode)
-- Paste into Roblox Studio's Command Bar to delete & rebuild Workspace.Maps
-- and configure candy-vibrant Lighting. Zero external asset IDs.

local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")

do
	-- =========================================================================
	-- PALETTE & CONSTANTS
	-- =========================================================================
	local PALETTE = {
		HotPink = Color3.fromRGB(255, 56, 152),
		Lime = Color3.fromRGB(132, 255, 58),
		Cyan = Color3.fromRGB(0, 232, 255),
		Banana = Color3.fromRGB(255, 224, 36),
		Purple = Color3.fromRGB(152, 68, 255),
		DeepPlum = Color3.fromRGB(46, 26, 74),
		SoftWhite = Color3.fromRGB(244, 242, 252),
		CoolSlate = Color3.fromRGB(64, 54, 92),
		SkyTint = Color3.fromRGB(185, 238, 255),
		Coral = Color3.fromRGB(255, 118, 92),
	}

	local SMOOTH = Enum.Material.SmoothPlastic
	local NEON = Enum.Material.Neon
	local GLASS = Enum.Material.Glass

	local partCount = 0

	-- =========================================================================
	-- CORE HELPERS
	-- =========================================================================
	local function part(
		size: Vector3,
		cframe: CFrame,
		color: Color3,
		material: Enum.Material?,
		parent: Instance,
		name: string?
	): Part
		local p = Instance.new("Part")
		p.Name = name or "Part"
		p.Size = size
		p.CFrame = cframe
		p.Color = color
		p.Material = material or SMOOTH
		p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = parent
		partCount += 1
		return p
	end

	-- Deck whose TOP surface sits at yTop, centered at (cx, cz).
	local function deck(
		cx: number,
		yTop: number,
		cz: number,
		sx: number,
		sz: number,
		thickness: number,
		color: Color3,
		trimColor: Color3?,
		parent: Instance,
		name: string?
	): Part
		local p = part(
			Vector3.new(sx, thickness, sz),
			CFrame.new(cx, yTop - thickness * 0.5, cz),
			color,
			SMOOTH,
			parent,
			name or "Deck"
		)
		if trimColor then
			-- Non-colliding neon perimeter rim flush with top edge
			local rimH = 0.45
			local rimT = 0.45
			local yRim = yTop - rimH * 0.5 + 0.05
			local tN = part(Vector3.new(sx + 0.2, rimH, rimT), CFrame.new(cx, yRim, cz - sz * 0.5), trimColor, NEON, parent, "Trim")
			local tS = part(Vector3.new(sx + 0.2, rimH, rimT), CFrame.new(cx, yRim, cz + sz * 0.5), trimColor, NEON, parent, "Trim")
			local tW = part(Vector3.new(rimT, rimH, sz + 0.2), CFrame.new(cx - sx * 0.5, yRim, cz), trimColor, NEON, parent, "Trim")
			local tE = part(Vector3.new(rimT, rimH, sz + 0.2), CFrame.new(cx + sx * 0.5, yRim, cz), trimColor, NEON, parent, "Trim")
			tN.CanCollide = false
			tS.CanCollide = false
			tW.CanCollide = false
			tE.CanCollide = false
		end
		return p
	end

	-- Exact ramp whose top surface connects pStart to pEnd smoothly.
	local function rampBetween(
		pStart: Vector3,
		pEnd: Vector3,
		width: number,
		thickness: number,
		color: Color3,
		trimColor: Color3?,
		parent: Instance,
		name: string?
	): Part
		local delta = pEnd - pStart
		local length = delta.Magnitude
		local mid = (pStart + pEnd) * 0.5
		local cf = CFrame.lookAt(mid, pEnd) * CFrame.new(0, -thickness * 0.5, 0)
		local r = part(Vector3.new(width, thickness, length), cf, color, SMOOTH, parent, name or "Ramp")
		if trimColor then
			local railOffsetX = width * 0.5 - 0.25
			for _, side in ipairs({ -1, 1 }) do
				local strip = part(
					Vector3.new(0.4, 0.35, length),
					CFrame.lookAt(mid, pEnd) * CFrame.new(side * railOffsetX, 0.12, 0),
					trimColor,
					NEON,
					parent,
					"RampStrip"
				)
				strip.CanCollide = false
			end
		end
		return r
	end

	-- TrussPart ladder (native Humanoid climbing).
	local function truss(
		cx: number,
		yBot: number,
		yTop: number,
		cz: number,
		color: Color3,
		parent: Instance,
		name: string?
	): TrussPart
		local height = math.max(4, yTop - yBot)
		local t = Instance.new("TrussPart")
		t.Name = name or "Ladder"
		t.Size = Vector3.new(2, height, 2)
		t.CFrame = CFrame.new(cx, yBot + height * 0.5, cz)
		t.Color = color
		t.Material = SMOOTH
		t.Anchored = true
		t.Parent = parent
		partCount += 1
		return t
	end

	-- GrapplePoint orb tagged via CollectionService + visual neon halo.
	local function grapplePoint(pos: Vector3, parent: Instance, name: string?): Part
		local orb = part(Vector3.new(4, 4, 4), CFrame.new(pos), PALETTE.Cyan, NEON, parent, name or "GrapplePoint")
		orb.Shape = Enum.PartType.Ball
		orb.CanCollide = false
		CollectionService:AddTag(orb, "GrapplePoint")

		-- Decorative candy halo ring (two crossed thin neon frames)
		local halo = part(Vector3.new(6.2, 0.5, 6.2), CFrame.new(pos) * CFrame.Angles(0, math.rad(45), 0), PALETTE.Banana, NEON, parent, "GrappleHalo")
		halo.CanCollide = false
		halo.Transparency = 0.25
		return orb
	end

	-- Speedrun Banana collectible (B1..Bn) per Map Contract.
	local function banana(index: number, pos: Vector3, parent: Instance): Part
		local b = part(
			Vector3.new(2, 3, 2),
			CFrame.new(pos) * CFrame.Angles(0, math.rad((index * 37) % 360), math.rad(14)),
			PALETTE.Banana,
			NEON,
			parent,
			"B" .. tostring(index)
		)
		b.CanCollide = false
		b.CanTouch = true
		return b
	end

	-- Decorative neon arch with optional SurfaceGui banner.
	local function neonArch(
		cx: number,
		yBase: number,
		cz: number,
		span: number,
		height: number,
		rotYDeg: number,
		color: Color3,
		labelText: string?,
		parent: Instance,
		name: string?
	)
		local rootCF = CFrame.new(cx, yBase, cz) * CFrame.Angles(0, math.rad(rotYDeg), 0)
		local pillarW = 1.6
		local left = part(Vector3.new(pillarW, height, pillarW), rootCF * CFrame.new(-span * 0.5, height * 0.5, 0), PALETTE.DeepPlum, SMOOTH, parent, (name or "Arch") .. "_L")
		local right = part(Vector3.new(pillarW, height, pillarW), rootCF * CFrame.new(span * 0.5, height * 0.5, 0), PALETTE.DeepPlum, SMOOTH, parent, (name or "Arch") .. "_R")
		local top = part(Vector3.new(span + pillarW, 2.2, 1.8), rootCF * CFrame.new(0, height + 0.8, 0), color, NEON, parent, (name or "Arch") .. "_Top")
		left.CanCollide = false
		right.CanCollide = false
		top.CanCollide = false

		if labelText then
			local signBoard = part(
				Vector3.new(span - 1.5, 3.2, 0.5),
				rootCF * CFrame.new(0, height + 3.4, 0),
				PALETTE.DeepPlum,
				SMOOTH,
				parent,
				(name or "Arch") .. "_Sign"
			)
			signBoard.CanCollide = false
			for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
				local sg = Instance.new("SurfaceGui")
				sg.Face = face
				sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
				sg.PixelsPerStud = 35
				sg.Parent = signBoard

				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.fromScale(1, 1)
				lbl.BackgroundTransparency = 1
				lbl.Text = labelText
				lbl.TextColor3 = Color3.new(1, 1, 1)
				lbl.TextStrokeTransparency = 0.2
				lbl.TextStrokeColor3 = color
				lbl.Font = Enum.Font.FredokaOne
				lbl.TextScaled = true
				lbl.Parent = sg
			end
		end
	end

	-- Glowing directional arrow chevron strip on a surface (non-collidable).
	local function chevron(pos: Vector3, dirZ: number, color: Color3, parent: Instance)
		local rotY = dirZ < 0 and 0 or 180
		local base = CFrame.new(pos) * CFrame.Angles(0, math.rad(rotY), 0)
		local l = part(Vector3.new(0.8, 0.15, 3.5), base * CFrame.new(-1.1, 0, 0) * CFrame.Angles(0, math.rad(-35), 0), color, NEON, parent, "Chevron")
		local r = part(Vector3.new(0.8, 0.15, 3.5), base * CFrame.new(1.1, 0, 0) * CFrame.Angles(0, math.rad(35), 0), color, NEON, parent, "Chevron")
		l.CanCollide = false
		r.CanCollide = false
	end

	-- Wall-jump panel with clean smooth face and top neon accent (no snagging strips on jump faces).
	local function wallPanel(
		size: Vector3,
		cframe: CFrame,
		color: Color3,
		accentColor: Color3,
		parent: Instance,
		name: string?
	): Part
		local w = part(size, cframe, color, SMOOTH, parent, name or "WallJumpPanel")
		local topCap = part(
			Vector3.new(size.X + 0.1, 0.6, size.Z + 0.1),
			cframe * CFrame.new(0, size.Y * 0.5 + 0.3, 0),
			accentColor,
			NEON,
			parent,
			"WallCap"
		)
		topCap.CanCollide = false
		return w
	end

	local function makeSection(name: string, parent: Instance): Model
		local m = Instance.new("Model")
		m.Name = name
		m.Parent = parent
		return m
	end

	-- =========================================================================
	-- LIGHTING (Saturated Candy Look — zero external assets)
	-- =========================================================================
	local function setupLighting()
		Lighting.ClockTime = 13.5
		Lighting.GeographicLatitude = 32
		Lighting.Brightness = 2.6
		Lighting.GlobalShadows = true
		Lighting.ShadowSoftness = 0.35
		Lighting.EnvironmentDiffuseScale = 0.85
		Lighting.EnvironmentSpecularScale = 0.7
		Lighting.Ambient = Color3.fromRGB(110, 96, 145)
		Lighting.OutdoorAmbient = Color3.fromRGB(145, 142, 185)
		Lighting.ColorShift_Top = Color3.fromRGB(255, 245, 225)
		Lighting.ColorShift_Bottom = Color3.fromRGB(150, 180, 255)

		-- Remove any prior PeelOut lighting effects so re-runs stay clean
		for _, child in ipairs(Lighting:GetChildren()) do
			if child.Name:sub(1, 8) == "PeelOut_" then
				child:Destroy()
			end
		end

		local cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "PeelOut_ColorCorrection"
		cc.Brightness = 0.04
		cc.Contrast = 0.12
		cc.Saturation = 0.32
		cc.TintColor = Color3.fromRGB(255, 252, 255)
		cc.Parent = Lighting

		local bloom = Instance.new("BloomEffect")
		bloom.Name = "PeelOut_Bloom"
		bloom.Intensity = 0.45
		bloom.Size = 20
		bloom.Threshold = 1.15
		bloom.Parent = Lighting

		local atmo = Instance.new("Atmosphere")
		atmo.Name = "PeelOut_Atmosphere"
		atmo.Density = 0.18
		atmo.Offset = 0.25
		atmo.Color = Color3.fromRGB(205, 242, 255)
		atmo.Decay = Color3.fromRGB(255, 188, 232)
		atmo.Glare = 0.2
		atmo.Haze = 0.8
		atmo.Parent = Lighting

		local sunRays = Instance.new("SunRaysEffect")
		sunRays.Name = "PeelOut_SunRays"
		sunRays.Intensity = 0.08
		sunRays.Spread = 0.65
		sunRays.Parent = Lighting
	end

	-- =========================================================================
	-- REBUILD WORKSPACE.MAPS
	-- =========================================================================
	local oldMaps = Workspace:FindFirstChild("Maps")
	if oldMaps then
		oldMaps:Destroy()
	end

	local mapsFolder = Instance.new("Folder")
	mapsFolder.Name = "Maps"
	mapsFolder.Parent = Workspace

	setupLighting()
	task.wait()

	-- =========================================================================
	-- MAP 1: WORKSPACE.MAPS.HUB (Tag Arena + Lobby, ~250x250 studs)
	-- =========================================================================
	local hub = Instance.new("Model")
	hub.Name = "Hub"
	hub.Parent = mapsFolder

	-- Section 1A: Arena Base Floor, Lane Markings & Perimeter Walls
	do
		local sec = makeSection("ArenaBase", hub)

		-- Main 250x250 floor (top at Y = 0)
		deck(0, 0, 0, 250, 250, 4, PALETTE.SoftWhite, PALETTE.Cyan, sec, "MainFloor")

		-- Vibrant quadrant ground inlays (flush visual color zones)
		local inlayY = 0.08
		local qSize = 96
		local inlays = {
			{ x = 62, z = -62, c = PALETTE.Cyan },     -- NE: Wall-Jump Canyon
			{ x = -62, z = -62, c = PALETTE.HotPink }, -- NW: Slide Bowl
			{ x = 62, z = 62, c = PALETTE.Lime },      -- SE: Canopy Tower
			{ x = -62, z = 62, c = PALETTE.Purple },   -- SW: Portal Plaza
		}
		for i, q in ipairs(inlays) do
			local tile = part(Vector3.new(qSize, 0.16, qSize), CFrame.new(q.x, inlayY, q.z), q.c, SMOOTH, sec, "ZoneTile_" .. i)
			tile.Transparency = 0.55
			tile.CanCollide = false
		end

		-- Cross-arena glowing speed lanes
		local laneNS = part(Vector3.new(8, 0.14, 240), CFrame.new(0, 0.07, 0), PALETTE.DeepPlum, SMOOTH, sec, "Lane_NS")
		local laneEW = part(Vector3.new(240, 0.14, 8), CFrame.new(0, 0.07, 0), PALETTE.DeepPlum, SMOOTH, sec, "Lane_EW")
		laneNS.CanCollide = false
		laneEW.CanCollide = false

		-- Perimeter arena walls (24 studs high, wall-jumpable!) + angled corner kick panels
		local wallH = 24
		wallPanel(Vector3.new(254, wallH, 4), CFrame.new(0, wallH * 0.5, -127), PALETTE.DeepPlum, PALETTE.Cyan, sec, "Wall_N")
		wallPanel(Vector3.new(254, wallH, 4), CFrame.new(0, wallH * 0.5, 127), PALETTE.DeepPlum, PALETTE.HotPink, sec, "Wall_S")
		wallPanel(Vector3.new(4, wallH, 250), CFrame.new(-127, wallH * 0.5, 0), PALETTE.DeepPlum, PALETTE.Purple, sec, "Wall_W")
		wallPanel(Vector3.new(4, wallH, 250), CFrame.new(127, wallH * 0.5, 0), PALETTE.DeepPlum, PALETTE.Lime, sec, "Wall_E")

		-- Glass upper windscreens on perimeter walls for bright open-sky feel
		local gH = 8
		part(Vector3.new(250, gH, 1), CFrame.new(0, wallH + gH * 0.5, -126), PALETTE.Cyan, GLASS, sec, "Glass_N").Transparency = 0.65
		part(Vector3.new(250, gH, 1), CFrame.new(0, wallH + gH * 0.5, 126), PALETTE.HotPink, GLASS, sec, "Glass_S").Transparency = 0.65
		part(Vector3.new(1, gH, 250), CFrame.new(-126, wallH + gH * 0.5, 0), PALETTE.Purple, GLASS, sec, "Glass_W").Transparency = 0.65
		part(Vector3.new(1, gH, 250), CFrame.new(126, wallH + gH * 0.5, 0), PALETTE.Lime, GLASS, sec, "Glass_E").Transparency = 0.65

		-- Diagonal corner wall-jump boosters (prevents corner traps in Tag)
		local cornerOffsets = {
			{ x = 115, z = -115, rot = 45, c = PALETTE.Cyan },
			{ x = -115, z = -115, rot = -45, c = PALETTE.HotPink },
			{ x = 115, z = 115, rot = -45, c = PALETTE.Lime },
			{ x = -115, z = 115, rot = 45, c = PALETTE.Purple },
		}
		for i, c in ipairs(cornerOffsets) do
			wallPanel(Vector3.new(26, 20, 3), CFrame.new(c.x, 10, c.z) * CFrame.Angles(0, math.rad(c.rot), 0), PALETTE.CoolSlate, c.c, sec, "CornerWall_" .. i)
		end
	end
	task.wait()

	-- Section 1B: Central "Peel Spire" Landmark (Multi-Tier + 4 Cardinal Slide Ramps)
	do
		local sec = makeSection("CenterSpire", hub)

		-- Mid-deck at Y = 14 (36x36) supported by 4 vibrant pillars (open underpass for tag jukes!)
		deck(0, 14, 0, 36, 36, 2.5, PALETTE.DeepPlum, PALETTE.Banana, sec, "CenterMidDeck")
		for _, sx in ipairs({ -14, 14 }) do
			for _, sz in ipairs({ -14, 14 }) do
				part(Vector3.new(4, 12, 4), CFrame.new(sx, 6, sz), PALETTE.Purple, SMOOTH, sec, "CenterPillar")
			end
		end

		-- 4 long cardinal slide ramps radiating out from Mid-Deck (Y=14 -> Y=0 over 42 studs = ~18 deg!)
		rampBetween(Vector3.new(0, 14, -18), Vector3.new(0, 0, -60), 14, 2, PALETTE.HotPink, PALETTE.Banana, sec, "CenterRamp_N")
		rampBetween(Vector3.new(0, 14, 18), Vector3.new(0, 0, 60), 14, 2, PALETTE.Cyan, PALETTE.Banana, sec, "CenterRamp_S")
		rampBetween(Vector3.new(-18, 14, 0), Vector3.new(-60, 0, 0), 14, 2, PALETTE.Lime, PALETTE.Banana, sec, "CenterRamp_W")
		rampBetween(Vector3.new(18, 14, 0), Vector3.new(60, 0, 0), 14, 2, PALETTE.Purple, PALETTE.Banana, sec, "CenterRamp_E")

		-- Upper Crown Deck at Y = 28 (20x20)
		deck(0, 28, 0, 20, 20, 2, PALETTE.SoftWhite, PALETTE.HotPink, sec, "CenterCrown")

		-- Two parallel wall-jump columns between Y=14 and Y=28 (12 studs apart) + 2 TrussPart ladders
		wallPanel(Vector3.new(2.5, 13.5, 10), CFrame.new(-7.25, 20.75, 0), PALETTE.Cyan, PALETTE.Banana, sec, "SpireWJ_W")
		wallPanel(Vector3.new(2.5, 13.5, 10), CFrame.new(7.25, 20.75, 0), PALETTE.HotPink, PALETTE.Banana, sec, "SpireWJ_E")
		truss(0, 14, 28, -11, PALETTE.Lime, sec, "SpireLadder_N")
		truss(0, 14, 28, 11, PALETTE.Lime, sec, "SpireLadder_S")

		-- Iconic glowing Banana Crown beacon above center (visual landmark)
		local beacon = part(Vector3.new(5, 8, 5), CFrame.new(0, 38, 0) * CFrame.Angles(0, math.rad(45), math.rad(15)), PALETTE.Banana, NEON, sec, "CenterBeacon")
		beacon.CanCollide = false
	end
	task.wait()

	-- Section 1C: NE Quadrant — Cyan Wall-Jump Canyon
	do
		local sec = makeSection("NE_WallJumpCanyon", hub)

		-- Parallel wall-jump corridor (12 studs clear gap: walls at X=50.5 and X=65.5, thickness 3 -> inner 52..64)
		wallPanel(Vector3.new(3, 22, 46), CFrame.new(50.5, 11, -72), PALETTE.DeepPlum, PALETTE.Cyan, sec, "NE_WJ_Left")
		wallPanel(Vector3.new(3, 22, 46), CFrame.new(65.5, 11, -72), PALETTE.DeepPlum, PALETTE.HotPink, sec, "NE_WJ_Right")

		-- Elevated deck at end of canyon (Y = 18)
		deck(82, 18, -82, 40, 36, 2.5, PALETTE.CoolSlate, PALETTE.Cyan, sec, "NE_UpperDeck")
		part(Vector3.new(4, 16, 4), CFrame.new(66, 8, -96), PALETTE.DeepPlum, SMOOTH, sec, "NE_Pillar1")
		part(Vector3.new(4, 16, 4), CFrame.new(98, 8, -96), PALETTE.DeepPlum, SMOOTH, sec, "NE_Pillar2")
		part(Vector3.new(4, 16, 4), CFrame.new(98, 8, -68), PALETTE.DeepPlum, SMOOTH, sec, "NE_Pillar3")

		-- High corner perch (Y = 30) reachable by Truss or wall-jump off perimeter
		deck(102, 30, -102, 22, 22, 2, PALETTE.SoftWhite, PALETTE.Lime, sec, "NE_HighPerch")
		truss(90, 18, 30, -96, PALETTE.Banana, sec, "NE_HighLadder")

		-- Downhill slide ramp shooting from NE Upper Deck toward East lane (Y=18 -> Y=0)
		rampBetween(Vector3.new(82, 18, -64), Vector3.new(82, 0, -16), 14, 2, PALETTE.Cyan, PALETTE.Lime, sec, "NE_SlideRamp")

		-- Stepping jump blocks on ground leading into canyon
		deck(58, 5, -36, 10, 10, 5, PALETTE.Cyan, PALETTE.SoftWhite, sec, "NE_Step1")
		deck(58, 10, -48, 10, 8, 10, PALETTE.Purple, PALETTE.Cyan, sec, "NE_Step2")
	end
	task.wait()

	-- Section 1D: NW Quadrant — Hot Pink Slide Bowl
	do
		local sec = makeSection("NW_SlideBowl", hub)

		-- Two-tier terrace decks (Y = 12 and Y = 22)
		deck(-82, 12, -52, 36, 30, 2.5, PALETTE.DeepPlum, PALETTE.HotPink, sec, "NW_MidDeck")
		deck(-90, 22, -94, 38, 32, 2.5, PALETTE.SoftWhite, PALETTE.HotPink, sec, "NW_TopDeck")

		-- Support pillars
		part(Vector3.new(4, 20, 4), CFrame.new(-106, 10, -106), PALETTE.Purple, SMOOTH, sec, "NW_Pillar1")
		part(Vector3.new(4, 20, 4), CFrame.new(-74, 10, -106), PALETTE.Purple, SMOOTH, sec, "NW_Pillar2")
		part(Vector3.new(4, 10, 4), CFrame.new(-96, 5, -40), PALETTE.Purple, SMOOTH, sec, "NW_Pillar3")

		-- Sweeping wide slide ramps (super fun for downhill slide-jumping!)
		rampBetween(Vector3.new(-90, 22, -78), Vector3.new(-82, 12, -52), 18, 2, PALETTE.HotPink, PALETTE.Banana, sec, "NW_UpperSlide")
		rampBetween(Vector3.new(-82, 12, -37), Vector3.new(-82, 0, -4), 18, 2, PALETTE.HotPink, PALETTE.Cyan, sec, "NW_LowerSlide")
		rampBetween(Vector3.new(-71, 22, -94), Vector3.new(-22, 0, -94), 14, 2, PALETTE.Coral, PALETTE.Banana, sec, "NW_EastMegaSlide")

		-- Wall-jump riser + Truss ladder on West side
		truss(-110, 0, 22, -94, PALETTE.Lime, sec, "NW_TowerLadder")
		wallPanel(Vector3.new(3, 18, 24), CFrame.new(-52, 9, -76), PALETTE.HotPink, PALETTE.Banana, sec, "NW_JukeWall")
		wallPanel(Vector3.new(3, 18, 24), CFrame.new(-38, 9, -76), PALETTE.Cyan, PALETTE.Banana, sec, "NW_JukeWall2")
	end
	task.wait()

	-- Section 1E: SE Quadrant — Lime Ladder & Canopy Tower
	do
		local sec = makeSection("SE_CanopyTower", hub)

		-- Layered floating-style parkour decks (Y=10, Y=20, Y=30)
		deck(74, 10, 62, 34, 34, 2.5, PALETTE.DeepPlum, PALETTE.Lime, sec, "SE_Deck1")
		deck(94, 20, 88, 32, 30, 2.5, PALETTE.CoolSlate, PALETTE.Banana, sec, "SE_Deck2")
		deck(68, 30, 98, 26, 24, 2.5, PALETTE.SoftWhite, PALETTE.Lime, sec, "SE_Deck3")

		-- Structural columns
		part(Vector3.new(4, 28, 4), CFrame.new(58, 14, 106), PALETTE.DeepPlum, SMOOTH, sec, "SE_Col1")
		part(Vector3.new(4, 18, 4), CFrame.new(106, 9, 100), PALETTE.DeepPlum, SMOOTH, sec, "SE_Col2")
		part(Vector3.new(4, 8, 4), CFrame.new(60, 4, 48), PALETTE.DeepPlum, SMOOTH, sec, "SE_Col3")

		-- TrussPart ladders connecting all 3 tiers cleanly
		truss(56, 0, 10, 62, PALETTE.Lime, sec, "SE_Ladder1")
		truss(92, 10, 20, 72, PALETTE.Cyan, sec, "SE_Ladder2")
		truss(82, 20, 30, 98, PALETTE.HotPink, sec, "SE_Ladder3")

		-- Downhill slide escape from Deck2 toward South-Center
		rampBetween(Vector3.new(78, 20, 88), Vector3.new(34, 0, 88), 12, 2, PALETTE.Lime, PALETTE.Banana, sec, "SE_SlideEscape")

		-- Stepping parkour blocks from East wall up to Deck2
		deck(108, 6, 44, 12, 12, 6, PALETTE.Lime, PALETTE.SoftWhite, sec, "SE_Block1")
		deck(108, 13, 62, 12, 12, 2.5, PALETTE.Cyan, PALETTE.SoftWhite, sec, "SE_Block2")
	end
	task.wait()

	-- Section 1F: SW Quadrant — Purple Skybridge, Course Portals & Grapple Network
	do
		local sec = makeSection("SW_PortalPlaza", hub)

		-- Raised Lobby Terrace (Y = 2) hosting Course Portals
		deck(-72, 2, 76, 66, 46, 2, PALETTE.DeepPlum, PALETTE.Purple, sec, "PortalTerrace")
		rampBetween(Vector3.new(-39, 2, 76), Vector3.new(-28, 0, 76), 22, 1, PALETTE.Purple, PALETTE.Cyan, sec, "PortalRamp_E")
		rampBetween(Vector3.new(-72, 2, 53), Vector3.new(-72, 0, 42), 22, 1, PALETTE.Purple, PALETTE.HotPink, sec, "PortalRamp_N")

		-- Course Portal Pads (parented directly under Hub per contract: Hub.Portal_Course_1, Hub.Portal_Course_2)
		local p1 = part(Vector3.new(14, 1, 14), CFrame.new(-86, 2.5, 78), PALETTE.Lime, NEON, hub, "Portal_Course_1")
		p1.CanCollide = true
		neonArch(-86, 2, 78, 16, 13, 0, PALETTE.Lime, "COURSE 1: SUNNY SLIDE (10 BANANAS)", sec, "Arch_Course_1")

		local p2 = part(Vector3.new(14, 1, 14), CFrame.new(-58, 2.5, 78), PALETTE.HotPink, NEON, hub, "Portal_Course_2")
		p2.CanCollide = true
		neonArch(-58, 2, 78, 16, 13, 0, PALETTE.HotPink, "COURSE 2: NEON SKYLINE (15 BANANAS)", sec, "Arch_Course_2")

		-- Elevated SW Overlook Deck (Y = 18) with skybridge + slide ramp
		deck(-98, 18, 26, 30, 30, 2.5, PALETTE.CoolSlate, PALETTE.Purple, sec, "SW_Overlook")
		part(Vector3.new(4, 16, 4), CFrame.new(-110, 8, 14), PALETTE.DeepPlum, SMOOTH, sec, "SW_Pillar1")
		part(Vector3.new(4, 16, 4), CFrame.new(-110, 8, 38), PALETTE.DeepPlum, SMOOTH, sec, "SW_Pillar2")
		truss(-114, 0, 18, 26, PALETTE.HotPink, sec, "SW_Ladder")
		rampBetween(Vector3.new(-83, 18, 26), Vector3.new(-42, 0, 26), 12, 2, PALETTE.Purple, PALETTE.Banana, sec, "SW_SlideRamp")

		-- Overhead Glass-Trimmed Skybridges connecting quadrants with intentional Grapple gaps!
		deck(0, 18, -90, 44, 10, 2, PALETTE.SoftWhite, PALETTE.Cyan, sec, "Bridge_North")
		deck(94, 18, 0, 10, 40, 2, PALETTE.SoftWhite, PALETTE.Lime, sec, "Bridge_East")

		-- 6 GrapplePoints placed over key Hub gaps & diagonal cross-swings
		grapplePoint(Vector3.new(42, 34, -42), sec, "Grapple_NE_Center")
		grapplePoint(Vector3.new(-42, 34, -42), sec, "Grapple_NW_Center")
		grapplePoint(Vector3.new(42, 34, 42), sec, "Grapple_SE_Center")
		grapplePoint(Vector3.new(-42, 34, 42), sec, "Grapple_SW_Center")
		grapplePoint(Vector3.new(0, 38, -68), sec, "Grapple_NorthGap")
		grapplePoint(Vector3.new(-88, 34, -14), sec, "Grapple_WestGap")
	end
	task.wait()

	-- Section 1G: Spawns (6 SpawnLocations) & PowerupSpawns (8 invisible anchored parts)
	do
		local spawnsFolder = Instance.new("Folder")
		spawnsFolder.Name = "Spawns"
		spawnsFolder.Parent = hub

		local spawnPositions = {
			Vector3.new(-72, 2.5, 58),  -- Lobby Terrace
			Vector3.new(0, 0.5, 86),    -- South Lane
			Vector3.new(0, 0.5, -86),   -- North Lane
			Vector3.new(86, 0.5, 0),    -- East Lane
			Vector3.new(-86, 0.5, 0),   -- West Lane
			Vector3.new(0, 14.5, 0),    -- Center Spire Mid-Deck
		}
		for i, pos in ipairs(spawnPositions) do
			local sp = Instance.new("SpawnLocation")
			sp.Name = "Spawn_" .. i
			sp.Size = Vector3.new(8, 1, 8)
			sp.CFrame = CFrame.new(pos)
			sp.Color = PALETTE.Cyan
			sp.Material = NEON
			sp.Anchored = true
			sp.Neutral = true
			sp.AllowTeamChangeOnTouch = false
			sp.Duration = 0
			sp.TopSurface = Enum.SurfaceType.Smooth
			sp.BottomSurface = Enum.SurfaceType.Smooth
			sp.Parent = spawnsFolder
			partCount += 1
		end

		local powerupFolder = Instance.new("Folder")
		powerupFolder.Name = "PowerupSpawns"
		powerupFolder.Parent = hub

		local powerupPositions = {
			Vector3.new(0, 31, 0),       -- Center Spire Crown
			Vector3.new(82, 21, -82),    -- NE Upper Deck
			Vector3.new(102, 33, -102),  -- NE High Perch
			Vector3.new(-90, 25, -94),   -- NW Top Deck
			Vector3.new(68, 33, 98),     -- SE Canopy Top
			Vector3.new(-98, 21, 26),    -- SW Overlook
			Vector3.new(0, 21, -90),     -- North Skybridge
			Vector3.new(94, 21, 0),      -- East Skybridge
		}
		for i, pos in ipairs(powerupPositions) do
			local pp = part(Vector3.new(3, 3, 3), CFrame.new(pos), PALETTE.Banana, SMOOTH, powerupFolder, "PowerupSpawn_" .. i)
			pp.Transparency = 1
			pp.CanCollide = false
		end
	end
	task.wait()

	-- =========================================================================
	-- MAP 2: WORKSPACE.MAPS.COURSE_1 — "SUNNY SLIDE" (Beginner, 10 Bananas)
	-- Origin: X = +600, Y = 0, Z = 0, progressing along -Z
	-- =========================================================================
	local c1 = Instance.new("Model")
	c1.Name = "Course_1"
	c1.Parent = mapsFolder

	local c1Bananas = Instance.new("Folder")
	c1Bananas.Name = "Bananas"
	c1Bananas.Parent = c1

	local c1Ladders = Instance.new("Folder")
	c1Ladders.Name = "Ladders"
	c1Ladders.Parent = c1

	local OX1 = 600

	-- Start Pad (directly inside Course_1 per contract)
	local c1Start = part(Vector3.new(14, 1, 14), CFrame.new(OX1, 0.5, 0), PALETTE.Lime, NEON, c1, "Start")
	c1Start.CanCollide = true

	-- Course 1 Section A: Start Plaza & Sprint Warmup (B1, B2)
	do
		local sec = makeSection("C1_SprintWarmup", c1)
		deck(OX1, 0, -14, 22, 42, 3, PALETTE.SoftWhite, PALETTE.Lime, sec, "StartPlatform")
		neonArch(OX1, 0, -10, 18, 13, 0, PALETTE.Lime, "COURSE 1 — SUNNY SLIDE", sec, "StartArch")
		chevron(Vector3.new(OX1, 0.12, -24), -1, PALETTE.Lime, sec)

		-- Gentle step-up runway (Y=0 -> Y=3)
		rampBetween(Vector3.new(OX1, 0, -35), Vector3.new(OX1, 3, -47), 16, 2.5, PALETTE.Cyan, PALETTE.Banana, sec, "WarmupRamp")
		deck(OX1, 3, -58, 16, 22, 2.5, PALETTE.SoftWhite, PALETTE.Cyan, sec, "Pad_B1")
		banana(1, Vector3.new(OX1, 6.5, -56), c1Bananas)

		-- Two crisp beginner sprint jumps (14-stud gaps, slight climb to Y=6)
		deck(OX1, 4.5, -83, 14, 14, 2.5, PALETTE.HotPink, PALETTE.Banana, sec, "JumpPad_1")
		deck(OX1, 6, -110, 16, 22, 2.5, PALETTE.SoftWhite, PALETTE.HotPink, sec, "JumpPad_2")
		banana(2, Vector3.new(OX1, 9.5, -104), c1Bananas)
	end
	task.wait()

	-- Course 1 Section B: Big Candy Slide Ramp & Momentum Jump (B3, B4)
	do
		local sec = makeSection("C1_BigSlide", c1)
		chevron(Vector3.new(OX1, 6.12, -116), -1, PALETTE.HotPink, sec)

		-- Long downhill slide ramp (Y=6 -> Y=-14 over 80 studs, ~14 deg)
		rampBetween(Vector3.new(OX1, 6, -121), Vector3.new(OX1, -14, -201), 16, 2.5, PALETTE.HotPink, PALETTE.Banana, sec, "MegaSlide")
		banana(3, Vector3.new(OX1, -0.5, -161), c1Bananas)

		-- 22-stud slide-jump gap to wide catch deck
		banana(4, Vector3.new(OX1, -8.5, -212), c1Bananas)
		deck(OX1, -14, -244, 22, 42, 3, PALETTE.DeepPlum, PALETTE.Cyan, sec, "CatchDeck")
	end
	task.wait()

	-- Course 1 Section C: Truss Climb & S-Curve Stepping Pads (B5, B6)
	do
		local sec = makeSection("C1_TrussAndCurve", c1)

		-- Vertical support tower + TrussPart ladder (Y=-14 -> Y=2)
		part(Vector3.new(16, 16, 6), CFrame.new(OX1, -6, -268), PALETTE.Purple, SMOOTH, sec, "LadderTower")
		truss(OX1, -14, 2, -264, PALETTE.Lime, c1Ladders, "C1_Ladder1")

		deck(OX1, 2, -278, 18, 20, 2.5, PALETTE.SoftWhite, PALETTE.Lime, sec, "TopOfLadder")
		banana(5, Vector3.new(OX1, 5.5, -276), c1Bananas)

		-- S-curve stepping islands shifting +X
		deck(OX1 + 14, 3, -300, 14, 14, 2.5, PALETTE.Cyan, PALETTE.Banana, sec, "CurvePad_1")
		deck(OX1 + 30, 4, -322, 16, 18, 2.5, PALETTE.SoftWhite, PALETTE.Purple, sec, "CurvePad_2")
		banana(6, Vector3.new(OX1 + 30, 7.5, -322), c1Bananas)
	end
	task.wait()

	-- Course 1 Section D: Friendly Wall-Jump Alley & Return Slide (B7, B8)
	do
		local sec = makeSection("C1_WallJumpAlley", c1)
		local cx = OX1 + 30

		-- Entry launch pad + safety floor below (Y=-4) so beginners can recover easily
		deck(cx, 4, -342, 14, 14, 2.5, PALETTE.DeepPlum, PALETTE.Cyan, sec, "WJ_Entry")
		deck(cx, -4, -366, 20, 44, 2, PALETTE.CoolSlate, nil, sec, "WJ_SafetyFloor")
		truss(cx, -4, 10, -384, PALETTE.Banana, c1Ladders, "C1_RecoveryLadder")

		-- Two opposing neon walls (12 studs clear gap: X = cx-7.5 and cx+7.5)
		wallPanel(Vector3.new(3, 18, 34), CFrame.new(cx - 7.5, 7, -366), PALETTE.Cyan, PALETTE.Banana, sec, "WJ_Left")
		wallPanel(Vector3.new(3, 18, 34), CFrame.new(cx + 7.5, 7, -366), PALETTE.HotPink, PALETTE.Banana, sec, "WJ_Right")
		banana(7, Vector3.new(cx, 10.5, -366), c1Bananas)

		-- Exit deck at Y=10 -> downhill slide back toward X=OX1
		deck(cx, 10, -395, 18, 20, 2.5, PALETTE.SoftWhite, PALETTE.HotPink, sec, "WJ_Exit")
		rampBetween(Vector3.new(cx, 10, -405), Vector3.new(OX1, 2, -455), 14, 2.5, PALETTE.Purple, PALETTE.Lime, sec, "ReturnSlide")
		banana(8, Vector3.new(OX1 + 6, 6.2, -445), c1Bananas)
	end
	task.wait()

	-- Course 1 Section E: Intro Grapple Swing & Finish Podium (B9, B10)
	do
		local sec = makeSection("C1_GrappleFinale", c1)

		deck(OX1, 2, -468, 20, 26, 2.5, PALETTE.DeepPlum, PALETTE.Cyan, sec, "GrappleLaunch")
		chevron(Vector3.new(OX1, 2.12, -474), -1, PALETTE.Cyan, sec)

		-- Big glowing GrapplePoint over a 38-stud gap (distance ~31 studs from edge)
		grapplePoint(Vector3.new(OX1, 24, -498), sec, "C1_Grapple1")
		banana(9, Vector3.new(OX1, 9, -500), c1Bananas)

		-- Forgiving landing deck + sprint ramp to Finish Podium
		deck(OX1, 0, -534, 26, 32, 3, PALETTE.SoftWhite, PALETTE.Lime, sec, "GrappleCatch")
		rampBetween(Vector3.new(OX1, 0, -550), Vector3.new(OX1, 6, -572), 18, 2.5, PALETTE.Lime, PALETTE.Banana, sec, "FinishRamp")
		deck(OX1, 6, -588, 26, 32, 3, PALETTE.DeepPlum, PALETTE.Banana, sec, "FinishPodium")

		banana(10, Vector3.new(OX1, 9.5, -584), c1Bananas)
		neonArch(OX1, 6, -584, 20, 15, 0, PALETTE.Banana, "FINISH!", sec, "FinishArch")
	end
	task.wait()

	-- =========================================================================
	-- MAP 3: WORKSPACE.MAPS.COURSE_2 — "NEON SKYLINE" (Harder, 15 Bananas)
	-- Origin: X = +1200, Y = 0, Z = 0, progressing along -Z
	-- Requires wall-jump chains (max 3 kicks per reset) + grapple swings
	-- =========================================================================
	local c2 = Instance.new("Model")
	c2.Name = "Course_2"
	c2.Parent = mapsFolder

	local c2Bananas = Instance.new("Folder")
	c2Bananas.Name = "Bananas"
	c2Bananas.Parent = c2

	local c2Ladders = Instance.new("Folder")
	c2Ladders.Name = "Ladders"
	c2Ladders.Parent = c2

	local OX2 = 1200

	-- Start Pad (directly inside Course_2 per contract)
	local c2Start = part(Vector3.new(14, 1, 14), CFrame.new(OX2, 0.5, 0), PALETTE.HotPink, NEON, c2, "Start")
	c2Start.CanCollide = true

	-- Course 2 Section A: Steep Slide Drop & Gap Launch (B1, B2)
	do
		local sec = makeSection("C2_SlideDrop", c2)
		deck(OX2, 0, -6, 20, 26, 3, PALETTE.DeepPlum, PALETTE.HotPink, sec, "StartDeck")
		neonArch(OX2, 0, -10, 18, 13, 0, PALETTE.HotPink, "COURSE 2 — NEON SKYLINE", sec, "StartArch")

		-- Steep fast slide (Y=0 -> Y=-22 over 68 studs, ~18 deg)
		rampBetween(Vector3.new(OX2, 0, -19), Vector3.new(OX2, -22, -87), 14, 2.5, PALETTE.HotPink, PALETTE.Cyan, sec, "SteepDrop")
		banana(1, Vector3.new(OX2, -8.5, -53), c2Bananas)

		-- 26-stud slide-jump gap to narrow catwalk
		banana(2, Vector3.new(OX2, -16.5, -100), c2Bananas)
		deck(OX2, -24, -124, 12, 22, 2.5, PALETTE.SoftWhite, PALETTE.Cyan, sec, "Catwalk_1")
	end
	task.wait()

	-- Course 2 Section B: Wall-Jump Canyon Chain (B3, B4, B5) — resets mid-way (max 3 kicks!)
	do
		local sec = makeSection("C2_WallJumpCanyon", c2)

		-- Segment 1 (2 kicks: Left -> Right -> Mid Pad)
		wallPanel(Vector3.new(3, 16, 18), CFrame.new(OX2 - 7.5, -18, -145), PALETTE.Cyan, PALETTE.Banana, sec, "WJ_S1_L")
		banana(3, Vector3.new(OX2, -18.5, -152), c2Bananas)
		wallPanel(Vector3.new(3, 16, 18), CFrame.new(OX2 + 7.5, -16, -160), PALETTE.HotPink, PALETTE.Banana, sec, "WJ_S1_R")

		-- Mid reset pad (Y = -16)
		deck(OX2, -16, -176, 12, 12, 2.5, PALETTE.DeepPlum, PALETTE.Lime, sec, "WJ_MidReset")

		-- Segment 2 (3 kicks: Right -> Left -> Right -> Upper Deck)
		wallPanel(Vector3.new(3, 16, 16), CFrame.new(OX2 + 7.5, -11, -192), PALETTE.Purple, PALETTE.Cyan, sec, "WJ_S2_R1")
		banana(4, Vector3.new(OX2, -10.5, -198), c2Bananas)
		wallPanel(Vector3.new(3, 16, 16), CFrame.new(OX2 - 7.5, -8, -206), PALETTE.Lime, PALETTE.HotPink, sec, "WJ_S2_L1")
		wallPanel(Vector3.new(3, 16, 16), CFrame.new(OX2 + 7.5, -5, -220), PALETTE.Cyan, PALETTE.Banana, sec, "WJ_S2_R2")

		-- Upper Catch Deck (Y = -6)
		deck(OX2, -6, -240, 18, 24, 2.5, PALETTE.SoftWhite, PALETTE.Purple, sec, "WJ_TopDeck")
		banana(5, Vector3.new(OX2, -2.5, -236), c2Bananas)
	end
	task.wait()

	-- Course 2 Section C: Double Grapple Pendulum Chasm (B6, B7, B8)
	do
		local sec = makeSection("C2_DoubleGrapple", c2)
		chevron(Vector3.new(OX2, -5.88, -246), -1, PALETTE.Cyan, sec)

		-- Grapple #1 (34 studs from launch edge at Z=-252)
		grapplePoint(Vector3.new(OX2, 18, -276), sec, "C2_Grapple1")
		banana(6, Vector3.new(OX2, 1.5, -278), c2Bananas)

		-- Mid-chasm Sky Island (Y = -4)
		deck(OX2, -4, -304, 16, 18, 2.5, PALETTE.DeepPlum, PALETTE.Banana, sec, "ChasmIsland")
		banana(7, Vector3.new(OX2, -0.5, -304), c2Bananas)

		-- Grapple #2 (35 studs from island edge at Z=-313)
		grapplePoint(Vector3.new(OX2, 22, -338), sec, "C2_Grapple2")
		banana(8, Vector3.new(OX2, 6, -340), c2Bananas)

		-- Chasm Exit Deck (Y = 2)
		deck(OX2, 2, -370, 20, 26, 3, PALETTE.SoftWhite, PALETTE.HotPink, sec, "ChasmExit")
	end
	task.wait()

	-- Course 2 Section D: Vertical Chimney + Truss Tower + Skyline Blocks (B9, B10, B11)
	do
		local sec = makeSection("C2_VerticalTower", c2)

		-- Wall-jump chimney (12 studs clear gap: X = OX2-7.5 and OX2+7.5), climbing Y=2 -> Y=16 (3 kicks max)
		wallPanel(Vector3.new(3, 18, 16), CFrame.new(OX2 - 7.5, 11, -388), PALETTE.HotPink, PALETTE.Banana, sec, "Chimney_L")
		wallPanel(Vector3.new(3, 18, 16), CFrame.new(OX2 + 7.5, 11, -388), PALETTE.Cyan, PALETTE.Banana, sec, "Chimney_R")
		banana(9, Vector3.new(OX2, 12, -388), c2Bananas)

		-- Mid-tower ledge (Y = 16) + TrussPart climb to Y = 34
		deck(OX2, 16, -404, 18, 16, 2.5, PALETTE.DeepPlum, PALETTE.Lime, sec, "TowerMid")
		part(Vector3.new(14, 18, 4), CFrame.new(OX2, 25, -412), PALETTE.Purple, SMOOTH, sec, "TowerSpine")
		truss(OX2, 16, 34, -409, PALETTE.Lime, c2Ladders, "C2_SkyLadder")

		-- High Skyline Platform (Y = 34) turning -X
		deck(OX2, 34, -420, 18, 18, 2.5, PALETTE.SoftWhite, PALETTE.Cyan, sec, "SkyDeck_1")
		banana(10, Vector3.new(OX2, 37.5, -420), c2Bananas)

		-- High-altitude sprint-jump blocks heading -X (16-stud gaps)
		deck(OX2 - 24, 34, -420, 12, 12, 2.5, PALETTE.HotPink, PALETTE.Banana, sec, "SkyBlock_1")
		banana(11, Vector3.new(OX2 - 38, 38.5, -420), c2Bananas)
		deck(OX2 - 52, 34, -420, 14, 14, 2.5, PALETTE.Cyan, PALETTE.Banana, sec, "SkyBlock_2")
		deck(OX2 - 74, 34, -424, 18, 22, 2.5, PALETTE.DeepPlum, PALETTE.HotPink, sec, "SkyTurnDeck")
	end
	task.wait()

	-- Course 2 Section E: Skyline Slide-into-Grapple & Grand Finale (B12, B13, B14, B15)
	do
		local sec = makeSection("C2_SkylineFinale", c2)
		local fx = OX2 - 74

		-- High-speed downhill sky-slide (Y=34 -> Y=10 over 72 studs)
		rampBetween(Vector3.new(fx, 34, -435), Vector3.new(fx, 10, -507), 14, 2.5, PALETTE.Purple, PALETTE.Cyan, sec, "SkySlide")
		banana(12, Vector3.new(fx, 25.5, -471), c2Bananas)

		-- Grapple #3 straight off the slide lip! (distance ~35 studs from Z=-507, Y=10)
		grapplePoint(Vector3.new(fx, 32, -534), sec, "C2_Grapple3")
		banana(13, Vector3.new(fx, 16, -535), c2Bananas)

		-- Catch pad (Y = 10) into final 2-kick wall-jump climb
		deck(fx, 10, -562, 16, 20, 2.5, PALETTE.SoftWhite, PALETTE.Lime, sec, "FinalWJ_Entry")
		wallPanel(Vector3.new(3, 16, 18), CFrame.new(fx - 7.5, 16, -582), PALETTE.Lime, PALETTE.Banana, sec, "FinalWJ_L")
		banana(14, Vector3.new(fx, 17, -588), c2Bananas)
		wallPanel(Vector3.new(3, 16, 18), CFrame.new(fx + 7.5, 19, -596), PALETTE.HotPink, PALETTE.Cyan, sec, "FinalWJ_R")

		-- Launch pad (Y = 18) -> Final Grapple #4 fling onto Grand Finish Crown!
		deck(fx, 18, -616, 16, 16, 2.5, PALETTE.DeepPlum, PALETTE.Cyan, sec, "FinalLaunch")
		grapplePoint(Vector3.new(fx, 40, -644), sec, "C2_Grapple4")

		-- Grand Finish Crown (Y = 20)
		deck(fx, 20, -678, 28, 34, 3, PALETTE.DeepPlum, PALETTE.Banana, sec, "GrandFinish")
		banana(15, Vector3.new(fx, 23.5, -676), c2Bananas)
		neonArch(fx, 20, -676, 22, 16, 0, PALETTE.Banana, "NEON SKYLINE COMPLETE!", sec, "FinishArch")
	end
	task.wait()

	print(string.format("[PEEL OUT] BuildMaps complete! Generated %d total parts across Hub, Course_1, and Course_2.", partCount))
end
