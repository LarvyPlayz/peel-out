-- Use one set of constructors and the same section files in Edit and Lune.
return function(spec, fetch, C)
	local Kit = fetch("tools/maps/Kit")
	local FK = fetch("tools/maps/FeatureKit")(Kit)
	local Reach = fetch("ReplicatedStorage/Shared/Reach")
	local build = fetch("tools/maps/LevelBuilder")
	local sections = {}
	for i = 1, spec.sections do
		local section = fetch("tools/maps/" .. spec.folder .. "/Section" .. i)
		local ok, lines = Reach.validate(C, section)
		assert(ok, table.concat(lines, "\n"))
		table.insert(sections, section)
	end
	local ctx = fetch("tools/maps/CourseKit")(Kit, C, FK, {
		name = spec.id .. "_Building",
		origin = spec.origin,
		display = spec.title,
		attrs = { Biome = spec.biome, LightingPreset = spec.preset, FinishLast = if spec.finishLast ~= nil then spec.finishLast else true },
	})
	local n = 0
	ctx.golden = function(x, y, z)
		n += 1
		return FK.golden(spec.prefix .. n, ctx.L(x, y, z), ctx.Golden)
	end
	-- High canopy decks cross lower lanes. Suspend them without centre piers.
	ctx.deckP = function(name, x0, x1, z0, z1, y, color)
		local p = ctx.deck(name, x0, x1, z0, z1, y, ctx.geo, color)
		p:SetAttribute("Dress", "Deck")
		return p
	end
	for _, section in sections do
		local _, problems = build(ctx, section)
		assert(#problems == 0, table.concat(problems, "\n"))
	end
	local map = ctx.map
	map:SetAttribute("BananaCount", spec.sections * 3)
	assert(map:FindFirstChild("Start") and map:FindFirstChild("Finish"))
	assert(#ctx.M.Bananas:GetChildren() == spec.sections * 3 and n == spec.sections)
	assert(#ctx.M.Checkpoints:GetChildren() == spec.sections - 1)
	map.Finish:SetAttribute("MapId", spec.id)
	local D = fetch("tools/maps/LanternDress")(Kit, map, { left = 16 })
	spec.dress(ctx, Kit, D)
	for _, item in D.root:GetDescendants() do
		if item:IsA("BasePart") then
			item.CanCollide, item.CanTouch, item.CanQuery = false, false, false
			-- Collision honesty: Dress must never carry fake lily pads or flat walkable-looking grass/wood ramps.
			assert(item.Name ~= "DecorLily", "Collision honesty violation: non-colliding DecorLily in Dress")
			if (item.Material == Enum.Material.Grass or item.Material == Enum.Material.Wood or item.Material == Enum.Material.WoodPlanks)
				and item.Size.Y <= 2.5 and item.Size.X >= 4 and item.Size.Z >= 4
				and math.abs(item.CFrame.UpVector.Y) >= 0.7
				and item.Name ~= "RootShelf"
				and item.Name ~= "ArchCrownMoss"
				and item.Name ~= "CliffTopGrass"
				and item.Name ~= "MegaCanopy"
				and not item.Name:find("MossPatch") then
				error(("Collision honesty violation: flat walkable-looking non-colliding %s in Dress"):format(item.Name))
			end
		end
	end
	local pos = spec.origin + spec.portal
	local pad = Kit.prop({
		Name = "Portal_Lobby2",
		CFrame = CFrame.new(pos + Vector3.yAxis * 0.14),
		Size = Vector3.new(8, 0.28, 8),
		Material = Enum.Material.Neon,
		Color = Color3.fromHex("2FB8A6"),
	}, map)
	pad.CanTouch = true
	Kit.sign("PEELHAVEN", pos.X, pos.Y, pos.Z + 4.5, ctx.deco, -Vector3.zAxis, 9)
	local old = ctx.maps:FindFirstChild(spec.id)
	if old then old:Destroy() end
	map.Name, map.Parent = spec.id, ctx.maps
	return ("%s: %d bananas, %d goldens, %d checkpoints"):format(spec.id, spec.sections * 3, n, n - 1)
end
