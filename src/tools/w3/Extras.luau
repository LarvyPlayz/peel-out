-- Builders for the bunch revamp (docs/bunch-revamp.md), mixed into W by W3.luau: bunches, pipe ends, stencils, trials, totems, clams, baddies,
-- upside-down rooms, the race arch. Local studs like the rest of W.
return function(W)
	local CS = game:GetService("CollectionService")
	local hex, V = Color3.fromHex, Vector3.new
	local Kit, FK = W.Kit, W.FK
	local lib = game:GetService("ServerStorage").W3Assets
	local quiet = { solo = true, ghost = true }

	local function model(name: string, cf: CFrame, parent: Instance?): Model
		local m = Instance.new("Model")
		m.Name, m.WorldPivot, m.Parent = name, cf, parent or W.geo
		return m
	end
	W.group = model
	W.BANANA = { { -62, 5.5 }, { -51, 7.6 }, { -40, 9.4 }, { -20, 10.8 }, { 0, 11 }, { 20, 10.8 }, { 40, 9.4 }, { 51, 7.6 }, { 62, 5.5 } } -- M7_Banana (two7.py): degrees along its arc of radius 52, thickness there
	local function sub(asset: string, name: string, cf: CFrame, parent: Instance, opts: { [string]: any }?): Model
		local o = table.clone(opts or {})
		o.solo, o.parent = true, parent
		local m = W.put(asset, cf, o)
		m.Name = name
		return m
	end

	-- The collectible. key = its name in code and in the save (never rename one); title = what the screen says when you get it; hint = the clue.
	-- opts: view = Vector3 offset the unlock shot looks from, roam = studs it may travel on the client.
	function W.bunch(key: string, title: string, hint: string, x: number, y: number, z: number, opts: { [string]: any }?): BasePart
		local o = opts or {}
		W.nB += 1
		local at = W.L(x, y, z)
		local hit = Kit.part({ Name = (W.mark or "B") .. W.nB, Size = V(5, 5.4, 5), CFrame = CFrame.new(at), Transparency = 1, CanCollide = false, CanTouch = true, CanQuery = false }, W.M.Bananas)
		local look = lib.K_Bunch:Clone()
		look.Name = "Look"
		look:PivotTo(CFrame.new(at) * CFrame.Angles(0, W.nB * 0.7, 0))
		for _, p in look:GetDescendants() do if p:IsA("BasePart") then p.CanCollide, p.CanQuery, p.CollisionFidelity = false, false, Enum.CollisionFidelity.Box end end
		look.Parent = hit
		local hl = Instance.new("Highlight")
		hl.Name, hl.Enabled, hl.FillTransparency, hl.OutlineTransparency, hl.OutlineColor, hl.DepthMode, hl.Parent = "Outline", false, 1, 0.1, hex("FFF3B0"), Enum.HighlightDepthMode.Occluded, look
		W.light(hit, "FFD43F", 13, 1.3)
		for k, v in { GoldenId = W.prefix .. key, Key = key, Title = title, Hint = hint, View = o.view, Roam = o.roam, RevealBy = o.revealBy, Gives = o.gives } do hit:SetAttribute(k, v) end
		CS:AddTag(hit, "BananaSpin")
		CS:AddTag(hit, "Bunch")
		return hit
	end

	-- the lid on a pipe that only lets you out. mouth = centre of the rim; yaw = which way it falls open (away from where you are thrown)
	function W.lid(mouth: Vector3, yaw: number, scale: number?, color: string?)
		local k = scale or 1
		local at = CFrame.new(mouth) * CFrame.Angles(0, math.rad(yaw), 0) * CFrame.new(0, 0.1, 5.2 * k)
		local m = sub("K_Lid", "Lid", at, W.geo, { scale = k, tint = if color then { Bronze = hex(color) } else nil })
		CS:AddTag(m, "PipeLid")
		sub("K_LidHinge", "LidHinge", at, W.geo, { scale = k, ghost = true })
	end
	-- the two pieces of a gate, at any size: used here, on the world map, and by Polish to change the old buds. Only the stone round and two unseen
	-- posts are solid: a hull round the leaning bananas would close the mouth.
	function W.gate(at: CFrame, k: number, parent: Instance, ghost: boolean?)
		local g = sub("N8_Gate", "Gate", at, parent, { scale = k, ghost = ghost })
		for _, d in g:GetDescendants() do if d:IsA("BasePart") and d.Name ~= "Rock" then d.CanCollide, d.CanQuery = false, false end end
		sub("N8_Swirl", "Swirl", at * CFrame.new(0, 7.3 * k, 0), parent, { scale = k, ghost = true, noShadow = true })
		for _, s in if ghost then {} else { -1, 1 } do
			Kit.part({ Name = "Post", Size = V(2.2, 11, 2.2) * k, CFrame = at * CFrame.new(6.1 * k * s, 6 * k, 0), Transparency = 1, CastShadow = false }, parent)
		end
		return g
	end
	-- THE PEELWAY (FeatureLib/Peelway): our warp pipe. Same shape, colour and sound everywhere. o: home (opens the world map), link (its twin has the same
	-- word), out (how it throws you), scale. Looks (and throws) along -Z of at.
	function W.peelway(at: CFrame, o: { [string]: any }): Model
		local k = o.scale or 1
		local m = model("Peelway", at)
		W.gate(at, k, m)
		W.light(W.part("PeelGlow", at * CFrame.new(0, 7.3 * k, -2 * k), V(1, 1, 1), "5BF2DA", nil, { Transparency = 1, CanCollide = false, CanQuery = false }), "7FF6E2", 18 * k, 1.8)
		for a, v in { Home = o.home, Link = o.link, Out = o.out } do m:SetAttribute(a, v) end
		CS:AddTag(m, "Peelway")
		return m
	end
	-- where the world map drops you for a 2D stage: look = the way you face
	function W.spot(name: string, at: CFrame)
		local f = W.model:FindFirstChild("Spots") or Instance.new("Folder")
		f.Name, f.Parent = "Spots", W.model
		Kit.part({ Name = name, Size = V(2, 1, 2), CFrame = at, Transparency = 1, CanCollide = false, CanQuery = false }, f)
	end
	-- a sheet that leans on nothing needs something to stand in: a brass foot and two struts behind it
	function W.cutFoot(at: CFrame)
		W.part("CutFoot", at * CFrame.new(0, 0.5, 0.3), V(11.6, 1.5, 3.4), "8A5A3C", Enum.Material.Metal, { MaterialVariant = "L2_Bronze" })
		for _, s in { -1, 1 } do
			W.part("CutStrut", at * CFrame.new(s * 4.2, 4.2, 2.6) * CFrame.Angles(math.rad(24), 0, 0), V(0.8, 9, 0.8), "B9744A", Enum.Material.Metal, { MaterialVariant = "L2_Bronze" })
			W.part("CutShoe", at * CFrame.new(s * 4.2, 0.35, 4.5), V(1.8, 0.7, 2), "8A5A3C", Enum.Material.Metal, { MaterialVariant = "L2_Bronze" })
		end
	end
	-- the way into a flat place: a sheet of what this place is made of with Kevin's outline cut out of it. kind = "Paper" | "Bark" | "Brass". Returns
	-- the entry mouth; you come at it from -Z of at
	function W.cut(kind: string, at: CFrame, glow: string, scale: number?): Vector3
		local k = scale or 1
		W.put("K7_Cut" .. kind, at, { solo = true, ghost = true, scale = k })
		for _, s in { -1, 1 } do W.part("CutSide", at * CFrame.new(s * 4.4 * k, 6 * k, 0), V(1.6 * k, 12 * k, 1 * k), "FFFFFF", nil, { Transparency = 1, CastShadow = false }) end
		local g = W.part("CutGlow", at * CFrame.new(0, 5 * k, 0.35 * k), V(7 * k, 9.6 * k, 0.1), glow, Enum.Material.Neon, { Transparency = 0.25, CanCollide = false, CanQuery = false, CastShadow = false })
		W.light(g, glow, 18, 1.4)
		CS:AddTag(g, "GlowBreathe")
		local e = Instance.new("ParticleEmitter") -- it draws you in
		e.Texture, e.Color, e.LightEmission, e.Rate, e.Lifetime, e.Speed = "rbxasset://textures/particles/sparkles_main.dds", ColorSequence.new(hex(glow)), 0.9, 14, NumberRange.new(0.8), NumberRange.new(6)
		e.Size, e.Shape, e.ShapeInOut, e.EmissionDirection, e.Parent = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.5), NumberSequenceKeypoint.new(1, 0.1) }), Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeInOut.Inward, Enum.NormalId.Front, g
		return (at * CFrame.new(0, 3.4 * k, -1.2 * k)).Position
	end
	-- a geyser you ride (FeatureLib/Geyser). o: offset, period, erupt (0 = never stops), group, gain, lid (true: it has one you can knock shut), lidYaw, scale, rim (false: no stones)
	function W.geyser(x: number, y: number, z: number, height: number, o: { [string]: any }?): Model
		local t = o or {}
		local k = t.scale or 1
		local at = W.cf(x, y, z, t.lidYaw or 0)
		local m = model("Geyser", at)
		for a, v in { Height = height, Offset = t.offset, Period = t.period, Erupt = t.erupt, Group = t.group, Gain = t.gain } do m:SetAttribute(a, v) end
		if t.rim ~= false then sub("K7_GeyserRim", "Rim", at, m, { scale = k }) end
		local look = { solo = true, ghost = true, scale = k, noShadow = true }
		local c = sub("K7_GeyserColumn", "Column", at, m, look)
		for _, p in c:GetDescendants() do if p:IsA("BasePart") then p.Transparency = 0.18 end end
		sub("K7_GeyserCrown", "Crown", at * CFrame.new(0, -14, 0), m, look)
		sub("K7_GeyserSplash", "Splash", at * CFrame.new(0, -14, 0), m, look)
		local deck = Kit.part({ Name = "Deck", Shape = Enum.PartType.Cylinder, Size = V(3, 13.4 * k, 13.4 * k), CFrame = at * CFrame.new(0, -14, 0), Transparency = 1, CanCollide = false, CanQuery = true }, m)
		local mist = Kit.part({ Name = "Mist", Size = V(7 * k, 1, 7 * k), CFrame = at * CFrame.new(0, 2.4 * k, 0), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false }, m)
		for i, p in { { "rbxasset://textures/particles/smoke_main.dds", 14, 5, 2.4, 0.62 }, { "rbxasset://textures/particles/sparkles_main.dds", 26, 16, 0.4, 0.1 } } do
			local e = Instance.new("ParticleEmitter")
			e.Texture, e.Rate, e.Speed, e.Lifetime, e.SpreadAngle = p[1], p[2], NumberRange.new(p[3] * 0.6, p[3]), NumberRange.new(0.7, 1.2), Vector2.new(38, 38)
			e.Size, e.Transparency, e.Color, e.Acceleration = NumberSequence.new(p[4] * 0.6, p[4]), NumberSequence.new(p[5], 1), ColorSequence.new(hex("F2FFFE")), V(0, if i == 1 then 0 else -30, 0)
			e.Enabled, e.Parent = false, mist
		end
		if t.lid then sub("K_Lid", "Lid", at * CFrame.new(0, 2.5 * k, 5.2 * k), m, { scale = k, ghost = true, tint = { Bronze = hex("FF7A5C") } }) end
		_ = deck
		CS:AddTag(m, "Geyser")
		return m
	end
	-- a Boomer (FeatureLib/Boomer). kind = "Alarm" | "Chestnut" | "Puff" | "Comet"; the fish swims, the others walk
	function W.boomer(kind: string, at: CFrame, o: { [string]: any }?): Model
		local m = model("Boomer", at)
		local swim = kind == "Puff"
		for a, v in o or {} do m:SetAttribute(a, v) end
		m:SetAttribute("Kind", if swim then "swim" else "walk")
		local calm = sub("E7_" .. kind, "Calm", at, m, { ghost = true })
		if swim then sub("E7_PuffBig", "Lit", at, m, { ghost = true }) end
		W.light(calm:FindFirstChildWhichIsA("BasePart", true), "FF8A5C", 14, 0.6)
		CS:AddTag(m, "Boomer")
		return if swim then m else W.snap(m)
	end
	-- a wall only a Boomer opens. w x h in boulders of about 7 studs; at = middle of its foot, front toward -Z. opens = what the shot says
	function W.boomWall(name: string, at: CFrame, w: number, h: number, opens: string, o: { [string]: any }?): Model
		local t = o or {}
		local m = FK.smash(name, at, W.geo, { Sound = "brick", Boom = true, Opens = opens, Wet = t.wet, View = t.view })
		local n = 0
		for r = 0, h - 1 do
			for i = 0, w - 1 do
				n += 1
				sub("K7_Chunk" .. ({ "A", "B", "C" })[n % 3 + 1], "Chunk" .. n, at * CFrame.new((i - (w - 1) / 2) * 7.4 + (r % 2) * 1.2, 3 + r * 6.2, (n % 2) * 0.7) * CFrame.Angles(0, n * 0.35, (n % 3 - 1) * 0.12), m, { color = if t.color then hex(t.color) else nil })
			end
		end
		sub("K7_StencilBoom", "Sign", at * CFrame.new(0, 3 + (h - 1) * 3.1, -3.4), m, { ghost = true, scale = math.clamp(math.min(w, h) * 0.9, 1, 2.2) })
		return m
	end
	-- an open pipe: light down in it and sparks being drawn in, so nobody asks which end is which
	function W.inlet(mouth: Vector3, r: number?)
		local k = r or 4
		local p = W.part("Inlet", CFrame.new(mouth - V(0, 1.6, 0)) * CFrame.Angles(0, 0, math.pi / 2), V(0.3, k * 2, k * 2), "5BF2DA", Enum.Material.Neon, { Shape = Enum.PartType.Cylinder, Transparency = 0.35, CanCollide = false, CanQuery = false, CastShadow = false })
		W.light(p, "5BF2DA", 16, 1.6)
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Color, e.LightEmission = "rbxasset://textures/particles/sparkles_main.dds", ColorSequence.new(hex("A8FFF0")), 0.9
		e.Rate, e.Lifetime, e.Speed, e.Size = 16, NumberRange.new(0.7), NumberRange.new(7), NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.6), NumberSequenceKeypoint.new(1, 0.1) })
		e.Shape, e.ShapeStyle, e.ShapeInOut, e.EmissionDirection, e.Parent = Enum.ParticleEmitterShape.Cylinder, Enum.ParticleEmitterShapeStyle.Surface, Enum.ParticleEmitterShapeInOut.Inward, Enum.NormalId.Left, p
	end
	-- heavy things wear it: "slide into this"
	function W.stencil(cf: CFrame, parent: Instance, scale: number?) sub("K_Stencil", "Stencil", cf, parent, { ghost = true, scale = scale }) end

	-- stomp the stopwatch, things pop up at `points` (local studs), get them all in `time`. loot = what this place has lying about (FeatureLib/Trial)
	local LOOT = { Banana = { "K_Banana", "FFD43F" }, Marble = { "T7_Marble", "7FE3D8" }, Shrimp = { "T7_Shrimp", "FFB0C0" }, Coconut = { "T7_Coconut", "FFD9A0" }, StarBit = { "T7_StarBit", "C9B0FF" } }
	function W.trial(key: string, at: CFrame, points: { Vector3 }, time: number, loot: string?)
		local what = LOOT[loot or "Banana"]
		local m = model("Trial_" .. key, at)
		m:SetAttribute("Banana", key)
		m:SetAttribute("Time", time)
		m:SetAttribute("Loot", loot)
		sub("K_ClockBase", "Base", at, m)
		sub("K_ClockTop", "Button", at * CFrame.new(0, 1.6, 0), m)
		for i, p in points do
			local key_ = Kit.part({ Name = "Key" .. i, Size = V(3, 3, 3), CFrame = CFrame.new(W.L(p.X, p.Y, p.Z)), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false }, m)
			local it = sub(what[1], "Loose", key_.CFrame, key_, { ghost = true, scale = if loot then 1.35 else 1 })
			if loot == "Shrimp" then W.part("Bubble", key_.CFrame, V(5, 5, 5), "D9F6FF", Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Ball, Transparency = 0.62, Reflectance = 0.2, CanCollide = false, CanQuery = false, CastShadow = false }).Parent = it end
			W.light(key_, what[2], 10, 1.2)
		end
		CS:AddTag(m, "Trial")
		return m
	end

	-- three turning drums and the door they mind. at = middle of the row, looking along -Z; want = face per drum (banana, star, leaf, skull)
	function W.totems(key: string, at: CFrame, want: { number }, gap: number, door: CFrame)
		local m = model("Totems_" .. key, at)
		m:SetAttribute("Banana", key)
		m:SetAttribute("Want", table.concat(want, ","))
		for i in want do
			local base = at * CFrame.new((i - (#want + 1) / 2) * gap, 0, 0)
			sub("K_TotemDrum", "Drum" .. i, base, m)
			sub("K_TotemCap", "Cap" .. i, base * CFrame.new(0, 7.3, 0), m)
			W.part("TotemStep", base * CFrame.new(7, 1.2, 0.6) * CFrame.Angles(0, i, 0), V(5, 6, 5), "A79F9A", Enum.Material.Rock, { MaterialVariant = "L2_Rock" })
		end
		sub("K_TotemDoor", "Door", door, m)
		for i, f in want do -- the answer, carved over the three sockets
			local p = Kit.part({ Name = "Sign", Size = V(3.6, 3.6, 0.2), CFrame = door * CFrame.new(({ -4, 0, 4 })[i], if i == 2 then 11.2 else 8.6, -1.32), Transparency = 1, CanCollide = false, CanQuery = false }, m.Door)
			local g, l = Instance.new("SurfaceGui"), Instance.new("TextLabel")
			g.Face, g.CanvasSize, g.LightInfluence, g.Parent = Enum.NormalId.Front, Vector2.new(100, 100), 0.7, p
			l.Size, l.BackgroundTransparency, l.TextScaled, l.Text, l.Parent = UDim2.fromScale(1, 1), 1, true, ({ "🍌", "⭐", "🍃", "💀" })[f], g
		end
		CS:AddTag(m, "Totems")
	end

	-- four singing clams round `at`, `r` apart from the middle
	function W.clams(key: string, at: CFrame, r: number, rounds: string)
		local m = model("Clams_" .. key, at)
		m:SetAttribute("Banana", key)
		m:SetAttribute("Rounds", rounds)
		for i, c in { "FF8FC2", "7FD8FF", "FFD86B", "9BE38A" } do
			local a = math.rad(i * 90 - 45)
			local cf = at * CFrame.new(math.cos(a) * r, 0, math.sin(a) * r)
			cf = CFrame.lookAt(cf.Position, V(at.X, cf.Y, at.Z))
			local clam = model("Clam" .. i, cf, m)
			clam:SetAttribute("Tint", hex(c))
			sub("K_ClamBase", "Base", cf, clam, { color = hex(c), ghost = true })
			sub("K_ClamLid", "Lid", cf * CFrame.new(0, 2.4, 3.6), clam, { color = hex(c), ghost = true })
			Kit.part({ Name = "Pad", Shape = Enum.PartType.Cylinder, Size = V(2.5, 8.6, 8.6), CFrame = cf * CFrame.new(0, 1.25, -0.2) * CFrame.Angles(0, 0, math.pi / 2), Transparency = 1 }, clam)
		end
		CS:AddTag(m, "Clams")
	end

	-- an enemy standing at local (x, y, z). guard = key of the bunch its gang minds
	local BODY = {
		Teeth = { { "E_TeethLow", "Low", CFrame.identity }, { "E_TeethTop", "Top", CFrame.new(0, 2.1, 2) }, { "E_TeethKey", "Key", CFrame.new(2.5, 1.1, 0.9) } },
		Acorn = { { "E_AcornBody", "Body", CFrame.new(0, 0.8, 0) }, { "E_AcornFoot", "FootL", CFrame.new(-1, 0.8, 0), -1 }, { "E_AcornFoot", "FootR", CFrame.new(1, 0.8, 0), 1 } },
		Crab = { { "E_CrabBody", "Body", CFrame.identity }, { "E_CrabClaw", "ClawL", CFrame.new(-3, 2.2, -1.4) * CFrame.Angles(0, 0.35, 0), -1 }, { "E_CrabClaw", "ClawR", CFrame.new(3, 2.2, -1.4) * CFrame.Angles(0, -0.35, 0), 1 },
			{ "E_CrabLeg", "Leg1", CFrame.new(2.6, 1.6, -0.6), 1 }, { "E_CrabLeg", "Leg2", CFrame.new(2.8, 1.6, 0.4), 2 }, { "E_CrabLeg", "Leg3", CFrame.new(2.5, 1.6, 1.4), 3 },
			{ "E_CrabLeg", "Leg4", CFrame.new(-2.6, 1.6, -0.6) * CFrame.Angles(0, math.pi, 0), 1 }, { "E_CrabLeg", "Leg5", CFrame.new(-2.8, 1.6, 0.4) * CFrame.Angles(0, math.pi, 0), 2 }, { "E_CrabLeg", "Leg6", CFrame.new(-2.5, 1.6, 1.4) * CFrame.Angles(0, math.pi, 0), 3 } },
		Blob = { { "E_Blob", "Body", CFrame.identity } },
		Robot = { { "E8_RobotBody", "Body", CFrame.identity }, { "E8_RobotLeg", "LegL", CFrame.new(-0.95, 1.55, 0), -1 }, { "E8_RobotLeg", "LegR", CFrame.new(0.95, 1.55, 0), 1 }, { "E8_RobotShield", "Shield", CFrame.new(0, 4, 0) },
			{ "E_TeethKey", "Key", CFrame.new(0, 3.7, 1.5) * CFrame.Angles(0, -math.pi / 2, 0) } },
	}
	W.BODY = BODY
	function W.baddie(kind: string, x: number, y: number, z: number, range: number?, guard: string?, drop: number?) -- drop = studs up in a tree it waits
		local at = W.cf(x, y, z)
		local m = model("Baddie" .. kind, at)
		for _, b in BODY[kind] do
			local p = sub(b[1], b[2], at * b[3], m, { ghost = true })
			if b[4] then p:SetAttribute("Side", b[4]) end
		end
		for k, v in { Kind = kind, Range = range or 18, Guard = guard, Drop = drop } do m:SetAttribute(k, v) end
		CS:AddTag(m, "Baddie")
		return W.snap(m)
	end

	-- one raised panel between two battens of the Giant Room's white boards. w = the board { x, z, size x, size z }, o = how far along it. Not where
	-- a child has drawn on the wall.
	function W.wallPanel(w: { number }, o: number)
		local alongX = w[3] > 2
		local x, z = w[1] + (if alongX then o else 0), w[2] + (if alongX then 0 else o)
		if alongX and (z > 0 and (math.abs(x + 62) < 41 or math.abs(x - 146) < 28) or z < 0 and math.abs(x - 60) < 40) then return end
		local yaw = if alongX then (if z > 0 then 0 else 180) else (if x > 0 then 90 else -90)
		local face = if alongX then V(x, 32, z - math.sign(z) * 0.8) else V(x - math.sign(x) * 0.8, 32, z)
		W.put("N8_Panel", W.cf(face.X, face.Y, face.Z, yaw), { solo = true, ghost = true, noShadow = true })
	end
	-- a jack-in-the-box (FeatureLib/JackBox); he looks along -Z of yaw
	function W.jack(x: number, y: number, z: number, yaw: number): Model
		local at = W.cf(x, y, z, yaw)
		local m = model("JackBox", at)
		sub("E8_JackBox", "Box", at, m, { ghost = true })
		Kit.part({ Name = "Body", Size = V(7.2, 6.5, 7.2), CFrame = at * CFrame.new(0, 3.25, 0), Transparency = 1, CastShadow = false }, m)
		for n, c in { Lid = CFrame.new(0, 6.6, 3.6), Crank = CFrame.new(3.6, 3.4, 0), Spring = CFrame.new(0, 0.8, 0), Head = CFrame.new(0, 1.4, 0) } do sub("E8_Jack" .. n, n, at * c, m, { ghost = true }) end
		CS:AddTag(m, "JackBox")
		return W.snap(m)
	end
	-- crystals for the Bananarang (FeatureLib/RangSwitch): light all of `points` (local studs) within `time` s of each other
	function W.crystals(key: string, name: string, middle: Vector3, points: { Vector3 }, time: number): Model
		local m = model("Crystals_" .. key, CFrame.new(W.L(middle.X, middle.Y, middle.Z)))
		for k, v in { Banana = key, Name = name, Time = time } do m:SetAttribute(k, v) end
		for i, p in points do
			local at = W.cf(p.X, p.Y, p.Z, i * 50)
			local c = model("Crystal" .. i, at, m)
			sub("N8_SwitchBase", "Base", at, c, { ghost = true })
			Kit.part({ Name = "Foot", Shape = Enum.PartType.Cylinder, Size = V(1.1, 3.6, 3.6), CFrame = at * CFrame.new(0, 0.55, 0) * CFrame.Angles(0, 0, math.pi / 2), Transparency = 1, CastShadow = false }, c)
			local gem = sub("N8_SwitchGem", "Gem", at * CFrame.new(0, 3.6, 0), c, { ghost = true, glow = 1 })
			local part = gem:FindFirstChildWhichIsA("BasePart") :: BasePart
			W.light(part, "FF6B5C", 14, 0.8)
			CS:AddTag(part, "RangSwitch")
			W.snap(c, 4)
		end
		CS:AddTag(m, "RangGroup")
		return m
	end
	-- Big Chatter (FeatureLib/BigChatter): three times the teeth by the door, with eyes on springs. radius = how far from here it ever goes
	function W.chatter(key: string, x: number, y: number, z: number, yaw: number, radius: number): Model
		local k = 3
		local at = W.cf(x, y, z, yaw)
		local m = model("BigChatter", at)
		for _, b in { { "E_TeethLow", "Low", V(0, 0, 0) }, { "E8_ChatterTop", "Top", V(0, 2.1, 2) }, { "E8_ChatterEyes", "Eyes", V(0, 2.1, 2) }, { "E_TeethKey", "Key", V(2.5, 1.1, 0.9) } } do sub(b[1], b[2], at * CFrame.new(b[3] * k), m, { ghost = true, scale = k }) end
		m:SetAttribute("Banana", key)
		m:SetAttribute("Radius", radius)
		CS:AddTag(m, "BigChatter")
		return m
	end
	-- a bed of real clouds under something round: r = its radius, top = y of what stands on it
	function W.cloudBed(x: number, top: number, z: number, r: number, tint: string)
		local names = { "C", "A", "B", "D" }
		local n = math.max(5, math.floor(r / 7))
		for i = 1, n do
			local a, q = i / n * 2 * math.pi + r, 0.62 + 0.3 * ((i * 7) % 5) / 4
			local name = "H_Cloud_" .. names[i % 4 + 1]
			local size = select(2, (lib:FindFirstChild(name) :: Model):GetBoundingBox())
			local k = r * 1.5 / size.X * (0.85 + 0.3 * ((i * 3) % 4) / 3)
			W.put(name, W.cf(x + r * q * math.cos(a), top - size.Y * k * (0.72 + 0.18 * (i % 3)), z + r * q * math.sin(a), math.deg(-a) + 90), { solo = true, ghost = true, scale = k, color = hex(tint), noShadow = true })
		end
	end

	-- a block of air where `up` is the other way. cf = its middle (cf.UpVector = the way your head points in there), arrows on the floor you leave
	function W.flip(cf: CFrame, size: Vector3, arrows: CFrame?)
		local m = model("FlipRoom", cf)
		for k, v in { Kind = "Box", Frame = cf, Size = size, Center = cf.Position, Reach = size.Y } do m:SetAttribute(k, v) end
		Kit.part({ Name = "Air", Size = size, CFrame = cf, Color = hex("B9A5FF"), Material = Enum.Material.SmoothPlastic, Transparency = 0.93, CanCollide = false, CanQuery = false, CastShadow = false }, m)
		local p = Kit.part({ Name = "Rise", Size = V(size.X, 1, size.Z), CFrame = cf * CFrame.new(0, size.Y / 2 - 0.5, 0), Transparency = 1, CanCollide = false, CanQuery = false }, m)
		local e = Instance.new("ParticleEmitter") -- dust that falls the wrong way
		e.Texture, e.Color, e.LightEmission, e.Rate = "rbxasset://textures/particles/sparkles_main.dds", ColorSequence.new(hex("CDBBFF")), 0.7, math.clamp(size.X * size.Z / 40, 6, 40)
		e.Speed, e.Lifetime, e.EmissionDirection, e.SpreadAngle = NumberRange.new(size.Y / 2.4), NumberRange.new(2.2), Enum.NormalId.Bottom, Vector2.new(0, 0)
		e.Size, e.Shape, e.ShapeStyle, e.Parent = NumberSequence.new(0.35), Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume, p
		CS:AddTag(m, "GravityField")
		if arrows then for i = -1, 1 do W.put("K_FlipArrow", arrows * CFrame.new(0, 0, i * 4.4), { solo = true, ghost = true }) end end
		return m
	end

	-- the way into a race: a chequered arch beside the start with a prompt on it (Race.client)
	function W.raceArch(x: number, y: number, z: number, yaw: number)
		local m = W.put("K_RaceArch", W.cf(x, y, z, yaw), { solo = true })
		m.Name = "RaceArch"
		local p = Kit.part({ Name = "Ask", Size = V(12, 10, 3), CFrame = W.cf(x, y + 6, z, yaw), Transparency = 1, CanCollide = false, CanQuery = false }, m)
		CS:AddTag(p, "RaceArch")
	end
	function W.sign(x: number, y: number, z: number, yaw: number, scale: number?) W.put("K_SignSlide", W.cf(x, y, z, yaw), { solo = true, scale = scale }) end
end
