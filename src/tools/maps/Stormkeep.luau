-- SetBuilder(4) adapter. Validate before replacing a previous build. A single
-- CourseKit owns Start, Bananas and the timing run, one folder per court for edits.
return function(data, Kit, FK, CourseKit, LevelBuilder, Reach, Config, Biomes)
	local biome = Biomes[data.biome]
	local sections = {data.shell, table.unpack(data.reps)}
	table.insert(sections, data.finale)
	for _,section in sections do
		local ok,lines = Reach.validate(Config,section)
		assert(ok,table.concat(lines,"\n"))
	end
	local ctx = CourseKit(Kit,Config,FK,{
		name = data.map .. "_Building", display = data.name, origin = Vector3.new(table.unpack(data.origin)),
		attrs = {Set = data.set, Biome = data.biome, LightingPreset = biome.preset, MapKind = "SetMap", SetRep = true},
	})
	local count = 0
	for _,section in sections do
		local group = Instance.new("Folder")
		group.Name = section.map or section.name
		group:SetAttribute("DisplayName",section.name)
		group:SetAttribute("Layer",section.layer)
		group:SetAttribute("Room",section.room)
		group:SetAttribute("Idea",section.idea)
		group:SetAttribute("Why",section.why)
		group.Parent = ctx.M.Geometry
		ctx.geo = group
		-- CourseKit defaults to B1... and LR1... . Keep the castle ids stable
		-- when rooms change order, and separate from Lantern Rooftops saves.
		local parts, rewards = {}, {}
		for _,e in section.entries do
			if e.kind == "part" then
				parts[e.name] = e
			elseif e.kind=="banana" or e.kind=="golden" then
				table.insert(rewards,e)
			end
		end
		local reward = 0
		local function pickup(x,h,z)
			reward += 1
			local e = rewards[reward]
			local b = if e.kind=="golden" then FK.golden(e.id,ctx.L(x,h,z),ctx.Golden)
				else Kit.banana(section.rep or 21,ctx.L(x,h,z),ctx.M.Bananas)
			if e.kind=="banana" then b.Name = e.id end
			b:SetAttribute("Layer",section.layer or 5)
			b:SetAttribute("Room",section.room)
			b:SetAttribute("Why",e.why)
			return b
		end
		ctx.banana,ctx.golden = pickup,pickup
		local made,problems = LevelBuilder(ctx,section)
		assert(#problems==0,section.name.."\n"..table.concat(problems,"\n"))
		assert(reward==#rewards)
		count += made
		for _,p in group:GetChildren() do
			local e = parts[p.Name]
			if e and p:IsA("BasePart") then
				local style = biome.roles[e.role]
				p.Color,p.Material,p.MaterialVariant = style.color,style.base,style.variant
				p:SetAttribute("Role",e.role)
				if e.need then
					p:SetAttribute("Layer",e.layer)
					p:SetAttribute("Need",e.need)
					p:SetAttribute("Total",5)
					p.Transparency = 0.25
					p.Parent = ctx.map
					local at = ctx.L(table.unpack(e.legend))
					local board = Kit.sign("0 OF 5  /  NEED 3 TO CLIMB",at.X,at.Y,at.Z,p,Vector3.new(0,0,-1),16)
					board.Name = "Quota"
					board:SetAttribute("Why","Show this runner's room count at the stair.")
				end
			end
		end
	end
	assert(ctx.map:FindFirstChild("Start") and #ctx.M.Bananas:GetChildren()==21 and #ctx.Golden:GetChildren()==3)
	local old = ctx.maps:FindFirstChild(data.map)
	if old then old:Destroy() end
	ctx.map.Name = data.map
	ctx.map.Parent = ctx.maps

	-- A separate marker at Lobby2.GateThreshold. Leave an existing SetsHub alone.
	if ctx.maps:FindFirstChild("Lobby2") and not ctx.maps:FindFirstChild("SetsHub") then
		local hub = Instance.new("Model")
		hub.Name = "SetsHub"
		local gate = Kit.part({Name="SetsGate",Size=Vector3.new(15,10,5),CFrame=CFrame.new(6000,210.2,5928),
			Transparency=1,CanCollide=false,CanQuery=false,CanTouch=true},hub)
		gate:SetAttribute("Why","Open the district list as a runner crosses the Grand Gate threshold.")
		for i,key in Biomes.Order do
			local x = if i<=3 then -15 else 15
			local board = Kit.sign("SET "..i.." "..string.upper(Biomes[key].name),6000+x,204,5921-9*((i-1)%3),hub,
				Vector3.new(-math.sign(x),0,0),8)
			board.Name = "SetSign_"..i
			board:SetAttribute("Why","The gatehouse directory names the six districts without narrowing the arch.")
		end
		hub.Parent = ctx.maps
	end
	return ("Stormkeep: 20 rooms + roof, %d placements, %d parts"):format(count,Kit.count)
end
