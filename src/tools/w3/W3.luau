-- Shared builder for the reworked worlds: places Blender assets (ServerStorage.W3Assets), gameplay triggers inside them, and checks
-- that no two placed assets run through each other.
return function(fetch)
	local CS = game:GetService("CollectionService")
	local Kit = fetch("tools/maps/Kit")
	local FK = fetch("tools/maps/FeatureKit")(Kit)
	local lib = game:GetService("ServerStorage").W3Assets
	local W = { Kit = Kit, FK = FK, hex = Color3.fromHex }
	local hex = Color3.fromHex

	-- Fresh map; L turns local studs into world studs.
	function W.map(id: string, origin: Vector3, attrs: { [string]: any })
		local map, maps, M = Kit.newMap(id)
		for k, v in attrs do map:SetAttribute(k, v) end
		W.M, W.model, W.maps, W.O = M, map, maps, origin
		W.geo, W.deco = M.Geometry, M.Decor
		W.placed, W.nB, W.snaps = {}, 0, {}
		for _, w in require(game:GetService("ReplicatedStorage").Shared.Config:Clone()).Worlds do if w.id == id then W.prefix, W.total = w.prefix, w.total - (w.foes or 0) end end -- Foes brings the rest
		map:SetAttribute("MapKind", "Course")
		return map
	end
	-- A map that stands already: work on it without building it again. Everything you put goes into `folder` (a child of the map), and only there.
	function W.open(id: string, origin: Vector3, folder: Instance)
		local map = workspace.Maps:FindFirstChild(id)
		assert(map, "no map " .. id)
		W.model, W.maps, W.O = map, workspace.Maps, origin
		W.geo, W.deco = folder, folder
		W.placed, W.snaps = {}, {}
		for _, w in require(game:GetService("ReplicatedStorage").Shared.Config:Clone()).Worlds do if w.id == id then W.prefix = w.prefix end end
		return map
	end
	function W.settle() -- things that stand on whatever is really there (W.snap)
		local down = RaycastParams.new()
		down.FilterType, down.RespectCanCollide = Enum.RaycastFilterType.Exclude, true
		for _, s in W.snaps do
			down.FilterDescendantsInstances = { s.m }
			local at = s.m:GetPivot()
			local hit = workspace:Raycast(at.Position + Vector3.yAxis * s.up, Vector3.yAxis * -(s.up + 45), down)
			assert(hit, "nothing under " .. s.m.Name)
			s.m:PivotTo(at + Vector3.yAxis * (hit.Position.Y - at.Y))
		end
		W.snaps = {}
	end
	function W.snap(m: Model, up: number?): Model -- settle it onto the ground under its pivot once the map stands
		table.insert(W.snaps, { m = m, up = up or 12 })
		return m
	end
	function W.L(x: number, y: number, z: number): Vector3 return W.O + Vector3.new(x, y, z) end
	function W.cf(x: number, y: number, z: number, yaw: number?, pitch: number?, roll: number?): CFrame
		return CFrame.new(W.L(x, y, z)) * CFrame.Angles(0, math.rad(yaw or 0), 0) * CFrame.Angles(math.rad(pitch or 0), 0, math.rad(roll or 0))
	end

	W.GLOW = 0.62 -- neon at full strength blooms into a white blob: every Glow piece is turned down to this (opts.glow overrides)
	-- opts: scale, color (tints the whole asset), tint = {Material = Color3}, ghost (no collision), solo (skip the overlap check), tag, attrs, parent
	function W.put(name: string, cf: CFrame, opts: { [string]: any }?): Model
		local o = opts or {}
		local m = assert(lib:FindFirstChild(name), "no asset " .. name):Clone() :: Model
		if o.scale then m:ScaleTo(o.scale) end
		m:PivotTo(cf)
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				if p.Name == "Glow" then p.Color = Color3.new(1, 1, 1):Lerp(Color3.new(), 1 - (o.glow or W.GLOW)) end
				if o.color then p.Color = o.color end
				if o.tint and o.tint[p.Name] then p.Color = o.tint[p.Name] end
				if o.ghost or p.Name == "Leaf" and not o.solid then
					p.CanCollide, p.CanQuery = false, false
				end
				if o.noShadow then p.CastShadow = false end
			end
		end
		if o.tag then CS:AddTag(m, o.tag) end
		for k, v in o.attrs or {} do m:SetAttribute(k, v) end
		m.Parent = o.parent or (if o.ghost then W.deco else W.geo)
		if not o.solo then table.insert(W.placed, m) end
		return m
	end

	function W.part(name: string, cf: CFrame, size: Vector3, color: string, mat: Enum.Material?, props: { [string]: any }?): BasePart
		local t = { Name = name, CFrame = cf, Size = size, Color = hex(color), Material = mat or Enum.Material.SmoothPlastic } :: { [string]: any }
		for k, v in props or {} do t[k] = v end
		return Kit.part(t, W.geo)
	end

	-- Hand-made colliders for hollow furniture (put the asset itself with `ghost`): an automatic hull bridges open drawers and rooms
	-- into slopes. Each box is { x0, y0, z0, x1, y1, z1 } in the asset's own studs; a 7th number rolls it about z, in degrees.
	function W.solid(cf: CFrame, scale: number, boxes: { { number } })
		for _, b in boxes do
			local lo, hi = Vector3.new(b[1], b[2], b[3]) * scale, Vector3.new(b[4], b[5], b[6]) * scale
			Kit.part({ Name = "Solid", Size = hi - lo, CFrame = cf * CFrame.new((lo + hi) / 2) * CFrame.Angles(0, 0, math.rad(b[7] or 0)), Transparency = 1, CastShadow = false,
				Color = hex("B9794A"), Material = Enum.Material.Wood }, W.geo)
		end
	end

	-- Something soft: touching it anywhere throws you up. `rise` = studs gained. The asset stays visible but the trigger box does the colliding.
	function W.bounce(asset: Model, box: CFrame, size: Vector3, rise: number)
		for _, p in asset:GetDescendants() do
			if p:IsA("BasePart") then p.CanCollide, p.CanQuery = false, false end
		end
		-- no collision: hitting the side of a solid pad killed the run-up, and every bounce went straight up
		local hit = Kit.part({ Name = "BouncePad", Size = size, CFrame = box, Transparency = 1, CanCollide = false, CanQuery = false }, W.geo)
		hit:SetAttribute("Power", math.sqrt(122.14 * rise) / 0.558)
		hit:SetAttribute("BounceStyle", "Trampoline")
		CS:AddTag(hit, "BouncePad")
		return hit
	end
	-- Bounce zone lying on top of a solid asset (a toy chest's plush, a drawer of jumpers).
	function W.bounceOn(box: CFrame, size: Vector3, rise: number)
		local hit = Kit.part({ Name = "BouncePad", Size = size, CFrame = box, Transparency = 1 }, W.geo)
		hit:SetAttribute("Power", math.sqrt(122.14 * rise) / 0.558)
		hit:SetAttribute("BounceStyle", "Trampoline")
		CS:AddTag(hit, "BouncePad")
		return hit
	end

	function W.start(x: number, y: number, z: number, look: Vector3)
		local s = Kit.part({ Name = "Start", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 13, 13), Transparency = 1, CanCollide = false,
			CFrame = CFrame.new(W.L(x, y + 0.2, z)) * CFrame.Angles(0, 0, math.rad(90)) }, W.model)
		s:SetAttribute("Facing", look.Unit)
		return s
	end
	function W.finish(x: number, y: number, z: number, size: Vector3)
		local f = Kit.part({ Name = "Finish", Size = size, CFrame = CFrame.new(W.L(x, y, z)), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = true }, W.model)
		f:SetAttribute("MapId", W.model.Name)
		return f
	end
	-- Touch trigger that sends you to another map.
	function W.portal(mapId: string, cf: CFrame, size: Vector3): BasePart
		return Kit.part({ Name = "Portal_" .. mapId, CFrame = cf, Size = size, Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = true }, W.model)
	end
	-- A rideable line: "ZipLine" (first point high) or "GrindRail".
	function W.ride(tag: string, pts: { Vector3 }, color: string, thick: number): BasePart
		local a, b = pts[1], pts[2]
		local bar = Kit.prop({ Name = tag, Shape = Enum.PartType.Cylinder, Size = Vector3.new((b - a).Magnitude, thick, thick),
			CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0), Color = hex(color), Material = Enum.Material.Metal }, W.geo)
		for i, p in pts do
			local at = Instance.new("Attachment")
			at.Name, at.Parent = "P" .. i, bar
			at.WorldPosition = p
			if i > 2 then
				local q = pts[i - 1]
				Kit.prop({ Name = "Seg", Shape = Enum.PartType.Cylinder, Size = Vector3.new((p - q).Magnitude, thick, thick),
					CFrame = CFrame.lookAt((p + q) / 2, p) * CFrame.Angles(0, math.rad(90), 0), Color = hex(color), Material = Enum.Material.Metal }, bar)
			end
		end
		CS:AddTag(bar, tag)
		return bar
	end
	-- The stage's leaderboard (SpeedrunService fills in "Text"): cf = centre, front face = the side you read. Paper and ink, not a floating plank.
	function W.board(cf: CFrame, size: Vector3, paper: string, ink: string, mat: Enum.Material): BasePart
		local b = Kit.part({ Name = "Leaderboard", Size = size, CFrame = cf, Color = hex(paper), Material = mat }, W.model)
		local g, l = Instance.new("SurfaceGui"), Instance.new("TextLabel")
		g.Face, g.CanvasSize, g.LightInfluence, g.Parent = Enum.NormalId.Front, Vector2.new(420, 540), 1, b
		l.Name, l.AnchorPoint, l.Position, l.Size, l.BackgroundTransparency = "Text", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.88, 0.9), 1
		l.Font, l.TextScaled, l.TextColor3, l.TextYAlignment, l.Parent = Enum.Font.FredokaOne, true, hex(ink), Enum.TextYAlignment.Top, g
		return b
	end
	function W.light(parent: Instance, color: string, range: number, brightness: number)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = hex(color), range, brightness, false, parent
		return l
	end
	function W.zone(tag: string, at: Vector3, radius: number)
		local z = Kit.part({ Name = tag, Size = Vector3.one, CFrame = CFrame.new(at), Transparency = 1, CanCollide = false, CanQuery = false }, W.deco)
		z:SetAttribute("Radius", radius)
		CS:AddTag(z, tag)
	end

	-- Publishes the map, then reports every pair of placed assets whose meshes really intersect (deeper than a resting contact).
	function W.done(contract: { [string]: any }?): string
		local map, maps = W.model, W.maps
		if not (contract and contract.lobby) then -- the lobby has no Start: nothing there is a timed run
			map:SetAttribute("BananaCount", W.nB)
			assert(W.nB == W.total, ("%d bunches, Config.Worlds says %d"):format(W.nB, W.total))
			assert(map:FindFirstChild("Start") and map:FindFirstChild("Finish"))
		end
		map.Parent = maps
		task.wait(0.5)
		W.settle()
		local owner: { [Instance]: Model } = {}
		for _, m in W.placed do
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") then owner[p] = m end
			end
		end
		-- The smaller asset of a pair is the probe: shrunk a little and lifted off its support, so resting on or against something is
		-- fine and only real interpenetration is reported.
		local seen, out = {}, {}
		local vol = {}
		for _, m in W.placed do
			local _, sz = m:GetBoundingBox()
			vol[m] = sz.X * sz.Y * sz.Z
		end
		for _, m in W.placed do
			for _, p in m:GetDescendants() do
				if p:IsA("MeshPart") and p.CanCollide then
					local probe = p:Clone()
					local pv = m:GetBoundingBox()
					probe.Size *= 0.95
					probe.CFrame = pv * CFrame.new(pv:PointToObjectSpace(p.Position) * 0.95) * (pv.Rotation:Inverse() * p.CFrame.Rotation) + Vector3.new(0, 0.12, 0)
					for _, q in workspace:GetPartsInPart(probe) do
						local n = owner[q]
						if n and n ~= m and q.CanCollide and vol[n] >= vol[m] then
							local key = m.Name .. " in " .. n.Name
							local d = m:GetPivot().Position - W.O
							key = ("%s @ %d,%d,%d"):format(key, d.X, d.Y, d.Z)
							if not seen[key] then
								seen[key] = true
								table.insert(out, key)
							end
						end
					end
					probe:Destroy()
				end
			end
		end
		game:GetService("ChangeHistoryService"):SetWaypoint("Build " .. map.Name)
		local n = 0
		for _, d in map:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
		return ("%s built: %d parts, %d bunches\noverlaps (%d):\n%s"):format(map.Name, n, W.nB, #out, table.concat(out, "\n"))
	end
	fetch("tools/w3/Extras")(W)
	return W
end
