-- The owner's list of 2026-12-19 and stage 3, done to maps that stand already (the builders of those maps have the same changes, so a rebuild keeps them).
-- What it takes out goes to ServerStorage._Trash, never away. Run:  Deploy("build", "Polish"). Safe to run twice.
return function(W, _fetch)
	local V, hex = Vector3.new, W.hex
	local CS = game:GetService("CollectionService")
	local SS = game:GetService("ServerStorage")
	local bin = Instance.new("Folder")
	bin.Name = "Polish_" .. os.time()
	local trash = SS:FindFirstChild("_Trash") or Instance.new("Folder")
	trash.Name, trash.Parent = "_Trash", SS
	bin.Parent = trash
	local out = {}
	local function away(x: Instance?) if x then x.Parent = bin end end
	local function near(list: { Instance }, name: string, p: Vector3, r: number): Instance?
		for _, d in list do
			if d.Name == name then
				local at = if d:IsA("Model") then d:GetPivot().Position elseif d:IsA("BasePart") then d.Position else nil
				if at and (at - p).Magnitude < r then return d end
			end
		end
		return nil
	end

	---------------------------------------------------------------- the bud becomes the gate, in every world and at every stop of the map
	local n = 0
	local function regate(m: Instance, at: CFrame, ghost: boolean)
		local base = m:FindFirstChild("Base")
		if not base then return end
		local k = (base :: Model):GetScale()
		away(base)
		for i = 1, 4 do away(m:FindFirstChild("Petal" .. i)) end
		W.gate(at, k, m, ghost)
		n += 1
	end
	for _, m in CS:GetTagged("Peelway") do
		if m:IsDescendantOf(workspace) then regate(m, (m :: Model):GetPivot(), false) end
	end
	local world = workspace.Maps.WorldMap
	for _, m in world:GetDescendants() do
		if m:IsA("Model") and string.sub(m.Name, 1, 5) == "Node_" and m:FindFirstChild("Base") then regate(m, (m.Base :: Model):GetPivot(), true) end
	end
	table.insert(out, n .. " gates")

	---------------------------------------------------------------- the Giant Room
	do
		local map = workspace.Maps.GiantRoom
		W.open("GiantRoom", V(2400, 220, 6000), map.Geometry)
		W.deco = map.Decor
		local L, cf = W.L, W.cf
		local all = map:GetDescendants()
		-- the height chart by the door measures the toys now
		for _, d in all do if d:IsA("Decal") and string.find(d.Texture, "122377449049288", 1, true) then d.Texture = "rbxassetid://82330467697043" table.insert(out, "height chart") end end
		for _, d in all do if d:IsA("BasePart") and d.Position.X < 2160 then d.CastShadow = false end end -- the garden: it stood between the sun and the window
		-- the marbles on the bed, where you can get them
		local trial = map.Geometry:FindFirstChild("Trial_pillow")
		for i, p in { V(122, 57.5, -84), V(152, 58.5, -108), V(197, 76, -74), V(197, 76, -142), V(146, 57.5, -138) } do
			local key = trial["Key" .. i]
			local by = L(p.X, p.Y, p.Z) - key.Position
			for _, d in key:GetDescendants() do if d:IsA("BasePart") then d.Position += by end end
			key.Position += by
		end
		trial:SetAttribute("Time", 26)
		-- the theatre's stage door
		local stage = map.Geometry:FindFirstChild("ToyTheatre")
		local stageCF = stage:GetAttribute("Frame") :: CFrame
		if near(all, "K7_CutPaper", L(-92, 0, 140), 6) then
			away(near(all, "K7_CutPaper", L(-92, 0, 140), 6))
			away(near(all, "G_Crayon", L(-84, 1.6, 132), 4))
			for _, name in { "CutSide", "CutSide", "CutGlow" } do away(near(map.Geometry:GetChildren(), name, L(-92, 6, 140), 9)) end
			local door = stageCF * CFrame.new(38, -36, -12.5)
			W.cut("Paper", door, "FF86B2", 0.9)
			stage:SetAttribute("EntryMouth", (door * CFrame.new(0, 3.1, -1.1)).Position)
			stage:SetAttribute("Entry", Vector2.new(38, -16.8))
			map.Spots.ToyTheatre.CFrame = door * CFrame.new(0, 2, -21) * CFrame.Angles(0, math.pi, 0)
			away(near(all, "A_Elbow", (stageCF * CFrame.new(38, -14.8, -3)).Position, 3))
			away(near(all, "A_Chimney", (stageCF * CFrame.new(-33, 18.4, -3)).Position, 3))
			for _, d in { { 38, -18.5 }, { -33, 12.95 } } do W.put("K7_CutPaper", stageCF * CFrame.new(d[1], d[2], -1.2), { solo = true, ghost = true, scale = 0.52 }) end
			local roof = near(all, "K7_CutPaper", L(-174, 72.4, 184), 8) :: Model
			roof:PivotTo(cf(-174, 72.4, 183, 0, 90))
			table.insert(out, "theatre doors")
		end
	end

	---------------------------------------------------------------- the Giant Room: raised panels on the white boards, knitted socks. Canopy: grass that moves
	do
		local map = workspace.Maps.GiantRoom
		W.open("GiantRoom", V(2400, 220, 6000), map.Geometry)
		W.deco = map.Decor
		if not map.Decor:FindFirstChild("N8_Panel") then
			for _, w in { { -112, -189.2, 236, 1.6 }, { 126, -189.2, 208, 1.6 }, { -98, 189.2, 264, 1.6 }, { 182, 189.2, 96, 1.6 }, { 229.2, 0, 1.6, 380 }, { -229.2, 0, 1.6, 380 } } do
				local along = math.max(w[3], w[4])
				local k = math.floor(along / 24)
				for i = 1, k - 1 do W.wallPanel(w, -along / 2 + i * along / k) end
			end
			table.insert(out, "wall panels")
		end
		for _, d in map:GetDescendants() do
			if d:IsA("Model") and d.Name == "R_Sock" and not d:GetAttribute("Knit") then
				local new = W.put("R_Sock", d:GetPivot(), { solo = true, ghost = d.Parent == map.Decor, scale = (d :: Model):GetScale(), parent = d.Parent, attrs = { Knit = true } })
				for _, p in new:GetDescendants() do if p:IsA("MeshPart") then p.DoubleSided, p.CollisionFidelity = true, Enum.CollisionFidelity.Hull end end
				away(d)
				table.insert(out, "sock")
			end
		end
		local grass = 0
		for _, d in workspace.Maps.VinewildCanopy:GetDescendants() do
			if d:IsA("Model") and (d.Name == "T_Grass" or d.Name == "T_Fern" or d.Name == "T_Flowers") and not d:HasTag("Brush") then
				d:AddTag("Brush")
				grass += 1
			end
		end
		table.insert(out, grass .. " tufts")
	end

	---------------------------------------------------------------- Starlight: the brass sheet stood on nothing
	do
		local map = workspace.Maps.StarlightPipeway
		local sheet = near(map.Decor:GetChildren(), "K7_CutBrass", V(2416, 260, 10998), 4) :: Model
		if sheet and not map.Geometry:FindFirstChild("CutFoot") then
			W.open("StarlightPipeway", V(2400, 260, 11000), map.Geometry)
			W.deco = map.Decor
			W.cutFoot(sheet:GetPivot())
			table.insert(out, "brass foot")
		end
	end

	---------------------------------------------------------------- the Big Peel: real clouds
	do
		local map = workspace.Maps.BigPeel
		local old = {}
		for _, d in map:GetDescendants() do if d.Name == "CloudTop" or d.Name == "CloudPuff" then table.insert(old, d) end end
		if #old > 0 then
			for _, d in old do d.Parent = bin end
			W.open("BigPeel", V(9000, 300, 11000), map.Geometry)
			W.deco = map.Decor
			W.cloudBed(0, -24, 172, 15, "CDBDF0")
			W.cloudBed(0, -17, 0, 44, "B9A9DE")
			for _, l in { { -100, -12, -34, 1 }, { 92, -16, -58, 1.15 }, { 18, -22, -128, 1.5 } } do W.cloudBed(l[1], l[2] + 1, l[3], 27 * l[4], "CDBDF0") end
			table.insert(out, ("clouds for %d balls"):format(#old))
		end
	end
	_ = hex
	if #bin:GetChildren() == 0 then bin:Destroy() end
	game:GetService("ChangeHistoryService"):SetWaypoint("Polish")
	return table.concat(out, ", ")
end
