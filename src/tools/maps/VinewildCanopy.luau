-- Run in Edit after syncing Config. The optional loader is for disk validation.
local fetch, C = ...
local offline = fetch ~= nil
if not offline then
	assert(not game:GetService("RunService"):IsRunning(), "Build in Edit mode")
	fetch = function(path)
		local url = "http://127.0.0.1:34873/" .. path .. ".luau?t=" .. os.clock()
		return assert(loadstring(game:GetService("HttpService"):GetAsync(url), path))()
	end
	C = require(game:GetService("ReplicatedStorage").Shared.Config:Clone())
end
local V, CF, hex = Vector3.new, CFrame.new, Color3.fromHex
local spec = {
	id = "VinewildCanopy",
	folder = "vinewild",
	sections = 4,
	title = "Emerald Canopy",
	finishLast = false,
	prefix = "VW_",
	origin = V(6000, 200, 6750),
	biome = "Vinewild",
	preset = "JUNGLE",
	portal = V(-86, 79, 29),
}
function spec.dress(ctx, Kit, D)
	local L = ctx.L
	local FK = fetch("tools/maps/FeatureKit")(Kit)
	local function zone(tag, at, radius)
		local p = D.block(tag, CF(at), V(1, 1, 1), "FFFFFF")
		p.Transparency = 1
		p:SetAttribute("Radius", radius)
		p:AddTag(tag)
	end
	local function waterfallPlume(at, height, width)
		-- Soft misty waterfall particle plume (replaces flat neon cyan rectangles)
		local mistAnchor = D.block("WaterfallMist", CF(at), V(width, 0.5, 2), "E8FFFB")
		mistAnchor.Transparency = 1
		local attTop = Instance.new("Attachment")
		attTop.Position = V(0, height, 0)
		attTop.Parent = mistAnchor
		local fall = Instance.new("ParticleEmitter")
		fall.Texture = "rbxasset://textures/particles/smoke_main.dds"
		fall.Color = ColorSequence.new(hex("E6FFFB"), hex("8ADCE4"))
		fall.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 0.85) })
		fall.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, width * 0.45), NumberSequenceKeypoint.new(1, width * 0.7) })
		fall.Rate, fall.Lifetime, fall.Speed = 24, NumberRange.new(1.4, 2.2), NumberRange.new(height * 0.42, height * 0.58)
		fall.EmissionDirection = Enum.NormalId.Bottom
		fall.SpreadAngle = Vector2.new(8, 8)
		fall.Parent = attTop
		local attBase = Instance.new("Attachment")
		attBase.Parent = mistAnchor
		local spray = Instance.new("ParticleEmitter")
		spray.Texture = "rbxasset://textures/particles/smoke_main.dds"
		spray.Color = ColorSequence.new(hex("F2FFFD"), hex("BCEFF2"))
		spray.Transparency = NumberSequence.new(0.45, 1)
		spray.Size = NumberSequence.new(width * 0.35, width * 1.1)
		spray.Rate, spray.Lifetime, spray.Speed = 16, NumberRange.new(1.2, 2.0), NumberRange.new(3, 7)
		spray.EmissionDirection = Enum.NormalId.Top
		spray.SpreadAngle = Vector2.new(65, 65)
		spray.Parent = attBase
	end
	local function groundedAqueductArch(centerPos, span, height)
		-- ONE grounded, collidable ruined stone-and-timber aqueduct arch spanning two solid mossy banks.
		local half = span / 2
		local geo = ctx.geo
		for _, sx in { -1, 1 } do
			-- Solid mossy bank abutment reaching deeply into the riverbed
			local bank = Kit.part({
				Name = "AqueductBank",
				Size = V(24, 24, 22),
				CFrame = CF(centerPos + V(sx * (half + 10), 2, 0)),
				Color = hex("65A452"),
				Material = Enum.Material.Grass,
				Variant = "L2_Moss",
				CanCollide = true,
			}, geo)
			bank.CastShadow = true
			Kit.part({
				Name = "AqueductPier",
				Size = V(10, height + 10, 12),
				CFrame = CF(centerPos + V(sx * half, (height - 10) * 0.5, 0)),
				Color = hex("DEC69C"),
				Material = Enum.Material.Slate,
				Variant = "L2_StoneFace",
				CanCollide = true,
			}, geo)
			Kit.part({
				Name = "AqueductCap",
				Size = V(12, 3, 14),
				CFrame = CF(centerPos + V(sx * half, height + 1.5, 0)),
				Color = hex("B67E4A"),
				Material = Enum.Material.WoodPlanks,
				Variant = "L2_Planks",
				CanCollide = true,
			}, geo)
		end
		-- Collidable stone arch ring & timber deck spanning cleanly across the headwaters
		for k = -4, 4 do
			local a = k * math.pi / 10
			local acf = CF(centerPos + V(math.sin(a) * half, height - 4 + math.cos(a) * (half * 0.32), 0)) * CFrame.Angles(0, 0, -a)
			Kit.part({
				Name = "AqueductVoussoir",
				Size = V(12.5, 5.2, 10),
				CFrame = acf,
				Color = if k == 0 then hex("EBD2A4") else hex("DEC69C"),
				Material = Enum.Material.Slate,
				Variant = "L2_Flagstone",
				CanCollide = true,
			}, geo)
		end
		Kit.part({
			Name = "AqueductBridge",
			Size = V(span + 14, 3.2, 11),
			CFrame = CF(centerPos + V(0, height + half * 0.32, 0)),
			Color = hex("B57A48"),
			Material = Enum.Material.WoodPlanks,
			Variant = "L2_Planks",
			CanCollide = true,
		}, geo)
		D.block("ArchCrownMoss", CF(centerPos + V(0, height + half * 0.32 + 1.9, 0)), V(span + 8, 0.7, 9.6), "6DB85C", "L2_Moss", Enum.Material.Grass)
	end
	local function sunbeam(cf, len, width)
		local beam = D.block("Sunbeam", cf, V(width, len, width * 0.35), "FFE9A8")
		beam.Material = Enum.Material.SmoothPlastic
		beam.Transparency = 0.86
		beam.CastShadow = false
	end
	local function megaTreeGrove(pos, scale, yawDeg, tiltDeg)
		-- Ancient Ocarina-of-Time style mossy mega-tree grove (ZERO palms!)
		local base = CF(pos) * CFrame.Angles(0, math.rad(yawDeg), 0) * CFrame.Angles(math.rad(tiltDeg), 0, math.rad(tiltDeg * 0.6))
		local trunkH = 38 * scale
		local trunkR = 5.4 * scale
		local trunk = D.block("MegaTrunk", base * CF(0, trunkH * 0.45, 0), V(trunkH, trunkR * 2, trunkR * 2), "6C4932", "L2_Bark", Enum.Material.Wood)
		trunk.Shape = Enum.PartType.Cylinder
		trunk.CFrame = base * CF(0, trunkH * 0.45, 0) * CFrame.Angles(0, 0, math.rad(90))
		-- Steep decorative bark buttresses (clearly vertical framing, never fake flat walkable ramps)
		for k = 0, 4 do
			local a = k * math.pi * 2 / 5 + math.rad(yawDeg * 0.3)
			local rootLen = (11 + (k % 2) * 4) * scale
			local rcf = base * CFrame.Angles(0, a, 0) * CF(0, 6.5 * scale, trunkR + rootLen * 0.22) * CFrame.Angles(math.rad(66), 0, 0)
			D.block("MegaRoot", rcf, V(3.2 * scale, 4.0 * scale, rootLen), "5E402B", "L2_Bark", Enum.Material.Wood)
			D.block("RootMoss", rcf * CF(0, 1.9 * scale, 0), V(3.0 * scale, 0.9 * scale, rootLen * 0.8), "65A852", "L2_Moss", Enum.Material.Grass)
		end
		-- Billowing layered emerald canopy domes
		for _, dome in {
			{ 0, trunkH * 0.96, 0, 1.0, "3E8242" },
			{ -0.45, trunkH * 0.86, 0.35, 0.72, "4F994D" },
			{ 0.5, trunkH * 0.89, -0.25, 0.76, "5EAD54" },
			{ 0.1, trunkH * 1.12, 0.15, 0.65, "6DC05B" },
		} do
			local r = 13.5 * scale * dome[4]
			local fol = D.block("MegaCanopy", base * CF(dome[1] * r, dome[2], dome[3] * r), V(r * 2.1, r * 1.15, r * 2.0), dome[5], "L2_Moss", Enum.Material.Grass)
			Instance.new("SpecialMesh", fol).MeshType = Enum.MeshType.Sphere
		end
		-- Hanging jungle vines and firefly ambiance
		D.put(if math.floor(yawDeg) % 2 == 0 then "VineDrape_A" else "VineDrape_B", base * CF(trunkR * 0.9, trunkH * 0.78, 0), 1.4 + scale * 0.35)
		zone("FireflyZone", (base * CF(0, trunkH * 0.5, trunkR * 1.5)).Position, 12 + scale * 3)
	end

	-- Dress playable decks with mossy ledges, warm timber boardwalks, and lanterns
	local i = 0
	for _, p in ctx.geo:GetChildren() do
		if p.Name == "GaleBark" then
			p.Color, p.Material, p.MaterialVariant = hex("7A4E33"), Enum.Material.Wood, "L2_Bark"
		elseif p:GetAttribute("Dress") == "Deck" then
			i += 1
			local log = p.Name == "Spring" or p.Name == "PickerLog" or p.Name == "Rack" or p.Name == "Railhead"
			p.Material = if log then Enum.Material.WoodPlanks else Enum.Material.Grass
			p.MaterialVariant = if log then "L2_Planks" else "L2_Moss"
			p.Color = hex(if log then "B57A48" else "73B852")
			local size = p.Size
			local ledge = p.CFrame * CF(0, 1, 0)
			D.block("RootShelf", ledge * CF(0, -2.4, 0), V(size.X - 0.8, 1.8, size.Z - 0.8), "76543D", "L2_Bark", Enum.Material.Wood)
			for _, side in { -1, 1 } do
				local corner = ledge * CF(side * (size.X / 2 - 1.5), 0, size.Z / 2 - 1)
				D.put(({ "MossPatch_A", "MossPatch_B", "MossPatch_C" })[i % 3 + 1], corner, 0.74)
				D.put(if side == 1 then "LeafPlant_A" else "LeafPlant_B", corner, 0.58)
				D.put(if side == 1 then "VineDrape_A" else "VineDrape_B", corner * CF(0, -0.2, 1), 0.85)
			end
			if size.X >= 20 then
				local at = ledge * CF(-size.X / 2 + 2.2, 0, -size.Z / 2 + 2.2)
				D.lantern(at * CF(2, 6.5, 1))
				zone(if i % 2 == 0 then "FireflyZone" else "FlutterZone", at.Position + V(3, 4, 3), 10)
			end
		end
	end

	-- 7 asymmetric ancient OoT-style mossy mega-tree groves (scales 1.8x - 4.4x, varied yaw/tilt, ZERO palms!)
	local groves = {
		{ V(-145, -10, -155), 3.6, 22, 4 },
		{ V(15, -10, -225), 4.4, 118, -3 },
		{ V(172, -10, -135), 3.2, 205, 5 },
		{ V(188, -10, 28), 2.5, 290, -4 },
		{ V(132, -10, 152), 3.9, 54, 3 },
		{ V(-152, -10, 146), 4.1, 165, -5 },
		{ V(-175, -10, -8), 1.8, 330, 6 },
	}
	for _, g in groves do
		megaTreeGrove(L(g[1].X, g[1].Y, g[1].Z), g[2], g[3], g[4])
	end

	-- ONE grounded collidable stone-and-timber aqueduct arch connecting solid north mossy banks
	groundedAqueductArch(L(0, 0, -196), 96, 36)

	-- Enclosed mossy cliff rim walls & lush tiered forest banks (ZERO cloud sea, ZERO void edges!)
	do
		local geo = ctx.geo
		-- Solid riverbed floor under the unified HydroWater basin so players never fall into void
		Kit.part({
			Name = "ValleyRiverbed",
			Size = V(420, 4, 440),
			CFrame = CF(L(0, -6.5, -32)),
			Color = hex("4B6352"),
			Material = Enum.Material.Slate,
			Variant = "L2_StoneFace",
			CanCollide = true,
		}, geo)
		-- Four continuous mossy cliff rim walls enclosing X:-200..200, Z:-240..176
		for _, w in {
			{ "CliffWall_North", V(0, 56, -246), V(440, 128, 22) },
			{ "CliffWall_South", V(0, 52, 184), V(440, 120, 22) },
			{ "CliffWall_West", V(-208, 56, -32), V(22, 128, 456) },
			{ "CliffWall_East", V(208, 56, -32), V(22, 128, 456) },
		} do
			Kit.part({
				Name = w[1],
				Size = w[3],
				CFrame = CF(L(w[2].X, w[2].Y, w[2].Z)),
				Color = hex("786E5C"),
				Material = Enum.Material.Rock,
				Variant = "L2_StoneFace",
				CanCollide = true,
			}, geo)
			-- Mossy tiered forest bank rim capping each cliff wall
			Kit.part({
				Name = w[1] .. "_Bank",
				Size = V(w[3].X + 6, 12, w[3].Z + 6),
				CFrame = CF(L(w[2].X, w[2].Y + w[3].Y * 0.5 + 4, w[2].Z)),
				Color = hex("5CA34E"),
				Material = Enum.Material.Grass,
				Variant = "L2_Moss",
				CanCollide = true,
			}, geo)
		end
	end

	-- Soft misty waterfall plumes pouring down the enclosing cliff rim
	waterfallPlume(L(85, 0, -230), 72, 20)
	waterfallPlume(L(-120, 0, -230), 78, 24)
	waterfallPlume(L(190, 0, 88), 64, 18)

	-- Angled golden sunbeam shafts piercing the emerald canopy
	sunbeam(CF(L(30, 56, -45)) * CFrame.Angles(0, math.rad(15), math.rad(28)), 135, 16)
	sunbeam(CF(L(-48, 62, -60)) * CFrame.Angles(0, math.rad(-20), math.rad(26)), 145, 18)
	sunbeam(CF(L(78, 68, -105)) * CFrame.Angles(0, math.rad(8), math.rad(30)), 140, 15)
	sunbeam(CF(L(-86, 98, 2)) * CFrame.Angles(0, math.rad(12), math.rad(24)), 120, 20)

	-- Unified shimmering turquoise HydroWater surfaces (NO duplicate z-fighting RiverBasin, NO fake DecorLily pads!)
	for _, surface in ctx.map:GetDescendants() do
		if surface.Name == "Water" and surface:IsA("BasePart") then
			surface.Material = Enum.Material.Glass
			surface.Color = hex("2098A6")
			surface.Transparency = 0.28
			surface.Reflectance = 0.22
			local flowTex = surface:FindFirstChild("SkywaterFlow")
			if flowTex then
				flowTex.Transparency = 0.62
				flowTex.Color3 = hex("BDF8F2")
			end
		end
	end

	-- Kishotenketsu TutorialSign placements seated solidly on real decks
	FK.tutorialSign(CFrame.lookAt(L(12, 5, -9), L(6, 5, 0)), "WaterSkim", "Water Skim",
		"Keep sprinting over sparkling turquoise water to skip across! Or hop the real mossy lily pads.", "wave", D.root)
	FK.tutorialSign(CFrame.lookAt(L(-15, 10, -95), L(-5, 10, -86)), "WallRun", "Vine Swing & Wall-Run",
		"Grab moving vines on the center beat, then leap diagonally into timber walls to run & kick!", "wind", D.root)
	FK.tutorialSign(CFrame.lookAt(L(20, 21, 56), L(10, 21, 48)), "Stomp", "Bramble Stomp",
		"Leap onto teal-capped critters to bounce higher across the gorge!", "star", D.root)
	FK.tutorialSign(CFrame.lookAt(L(-78, 77, -64), L(-86, 77, -55)), "SlingRing", "Crown Ring Swing",
		"Grapple the hanging vine ring ahead to swing straight onto the sunlit Emerald Canopy summit!", "star", D.root)
end

local summary = fetch("tools/maps/BuildFlagship")(spec, fetch, C)
if not offline then game:GetService("ChangeHistoryService"):SetWaypoint("Build " .. spec.title) end
return summary
