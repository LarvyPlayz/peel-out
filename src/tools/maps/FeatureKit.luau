-- PEEL OUT Feature Library: build-side constructors (docs/art-revamp2/feature-library.md). Every feature is ONE tagged Model:
-- collidable parts are named "Body*", trigger volumes "Zone*" (invisible, no collide / query), the rest are visual props; the
-- client runtime (StarterPlayerScripts/Features.client + FeatureLib/*) does the behaviour. Load after Kit:
--   local FK = loadstring(Http:GetAsync("http://127.0.0.1:34873/tools/maps/FeatureKit.luau?t=" .. os.clock()))()(Kit)
-- Visual language (one hand, soft world / loud gameplay; gold = bananas only):
--   teal   = a thing you use (boost strip, plate inset, tilt edge, timed plank stripe, cannon band)
--   coral  = it will move or drop (crumble cracks, pendulum bands, the timed stripe in its tell, gate bars)
--   cream cloth streamers + drifting lines = wind (updraft, gust)   aqua = water (lily pads, geyser)
--   lilac  = soft bounce (mushroom)   royal blue = the fixed Spring Pad (Kit.trampoline)   glossy pale = slick peel
-- Materials use the L2 MaterialVariants (studio/materials.luau) where they exist, so it reads as the same hand.
return function(Kit)
	local CollectionService = game:GetService("CollectionService")
	local part, prop = Kit.part, Kit.prop
	local hex = Color3.fromHex
	local TEAL, CORAL, CREAM, TIMBER, BRONZE = hex("2FB8A6"), hex("F2785C"), hex("FFF4E0"), hex("A8683F"), hex("B9803F")
	local PALEWOOD, AQUA, LILAC, LILY, STONE = hex("D9C09A"), hex("7FF0E0"), hex("C9A7E8"), hex("6FBF8E"), hex("E3C9A2")
	local SMOOTH, WOOD = Enum.Material.SmoothPlastic, Enum.Material.WoodPlanks
	local UP = CFrame.Angles(0, 0, math.rad(90)) -- cylinder axis X -> vertical
	local FK = {}

	local function model(name: string, tag: string, pivot: CFrame, parent: Instance): Model
		local m = Instance.new("Model")
		m.Name = name
		m.WorldPivot = pivot
		CollectionService:AddTag(m, tag)
		m.Parent = parent
		return m
	end
	local function variant(p: BasePart, v: string): BasePart
		p.MaterialVariant = v
		return p
	end
	local function rod(name: string, a: Vector3, b: Vector3, d: number, color: Color3, parent: Instance, mat: Enum.Material?): BasePart
		return prop({ Name = name, Shape = Enum.PartType.Cylinder, Size = Vector3.new((b - a).Magnitude, d, d),
			CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0), Color = color, Material = mat or SMOOTH }, parent)
	end
	local function zone(cf: CFrame, size: Vector3, parent: Instance): BasePart
		return part({ Name = "Zone", Size = size, CFrame = cf, Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false }, parent)
	end
	local function streamers(base: CFrame, n: number, len: number, spread: number, parent: Instance)
		local rng = Random.new(n * 7 + math.floor(base.Position.X))
		for k = 1, n do
			local off = Vector3.new(rng:NextNumber(-spread, spread), 0, rng:NextNumber(-spread, spread))
			prop({ Name = "Streamer", Size = Vector3.new(0.15, len, 0.6), CFrame = base * CFrame.new(off + Vector3.new(0, len / 2, 0)),
				Color = if k % 3 == 0 then CORAL else CREAM, Material = Enum.Material.Fabric, Transparency = 0.15 }, parent)
		end
	end
	local function windLines(p: BasePart, dir: Vector3, speed: number)
		local att = Instance.new("Attachment")
		att.Parent = p
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(CREAM)
		e.LightEmission, e.Rate, e.Lifetime = 0.3, 10, NumberRange.new(1, 1.6)
		e.Speed, e.SpreadAngle = NumberRange.new(speed * 0.8, speed), Vector2.new(8, 8)
		e.EmissionDirection = Enum.NormalId.Top
		e.Size = NumberSequence.new(0.3, 0)
		e.Transparency = NumberSequence.new(0.3, 1)
		e.Shape, e.ShapeInOut = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeInOut.Outward
		att.WorldCFrame = CFrame.lookAt(p.Position, p.Position + dir) * CFrame.Angles(-math.rad(90), 0, 0)
		e.Parent = att
	end

	-- Crumble Plank: pale weathered planks with coral crack lines. cf = plank centre (top = cf.Y + size.Y / 2).
	function FK.crumble(cf: CFrame, size: Vector3, parent: Instance, chainId: string?, index: number?): Model
		local m = model("Crumble", "Crumble", cf, parent)
		variant(part({ Name = "Body", Size = size, CFrame = cf, Color = PALEWOOD, Material = WOOD }, m), "L2_Planks")
		for k = -1, 1, 2 do
			prop({ Name = "Crack", Size = Vector3.new(size.X * 0.55, 0.06, 0.18), CFrame = cf * CFrame.new(k * size.X * 0.12, size.Y / 2 + 0.02, k * size.Z * 0.18)
				* CFrame.Angles(0, k * 0.5, 0), Color = CORAL }, m)
		end
		if chainId then
			m:SetAttribute("ChainId", chainId)
			m:SetAttribute("Index", index or 1)
		end
		return m
	end
	-- Collapsing bridge: n crumble planks from a to b (deck centres), width w, falling in order once stepped on (a chase).
	function FK.bridge(a: Vector3, b: Vector3, n: number, w: number, parent: Instance, chainId: string): { Model }
		local out = {}
		local len = (b - a).Magnitude / n
		for i = 1, n do
			local c = a:Lerp(b, (i - 0.5) / n)
			table.insert(out, FK.crumble(CFrame.lookAt(c, c + (b - a)), Vector3.new(w, 1, len - 0.3), parent, chainId, i))
		end
		return out
	end

	-- Tilt Raft / Seesaw: hinge at `hinge` (raft centre underside), raft size; tips about the hinge's Z (cf LookVector) axis.
	-- Seesaw = a long thin raft. Teal edge bands mark the two long edges; a bronze fulcrum below (prop).
	function FK.tilt(hinge: CFrame, size: Vector3, parent: Instance, name: string?): Model
		local m = model(name or "TiltRaft", "Tilt", hinge, parent)
		local body = hinge * CFrame.new(0, size.Y / 2, 0)
		variant(part({ Name = "Body", Size = size, CFrame = body, Color = TIMBER, Material = WOOD }, m), "L2_Planks")
		for _, s in { -1, 1 } do
			prop({ Name = "EdgeBand", Size = Vector3.new(0.4, 0.15, size.Z), CFrame = body * CFrame.new(s * (size.X / 2 - 0.2), size.Y / 2 + 0.05, 0), Color = TEAL }, m)
		end
		prop({ Name = "Fulcrum", Shape = Enum.PartType.Cylinder, Size = Vector3.new(size.Z * 0.8, 1.4, 1.4), CFrame = hinge * CFrame.new(0, -0.6, 0)
			* CFrame.Angles(0, math.rad(90), 0), Color = BRONZE, Material = Enum.Material.Metal }, parent) -- outside the model: it stays put
		return m
	end

	-- Sinking Lily Pad: green-teal disc (radius r) with a coral bloom; floats on water at `top` (its top surface).
	function FK.lily(top: Vector3, r: number, parent: Instance): Model
		local cf = CFrame.new(top - Vector3.new(0, 0.5, 0))
		local m = model("LilyPad", "Sink", cf, parent)
		part({ Name = "Body", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, r * 2, r * 2), CFrame = cf * UP, Color = LILY, Material = Enum.Material.Grass }, m)
		prop({ Name = "Notch", Size = Vector3.new(r * 0.9, 1.05, 0.5), CFrame = cf * CFrame.new(r * 0.55, 0, 0), Color = AQUA }, m)
		prop({ Name = "Bloom", Shape = Enum.PartType.Ball, Size = Vector3.new(1.3, 1.3, 1.3), CFrame = cf * CFrame.new(-r * 0.45, 0.9, r * 0.3), Color = CORAL }, m)
		return m
	end

	-- Bounce Mushroom (soft): lilac dome with cream spots on a cream stem; Body = the cap collider (top = pos.Y). Width 9.
	function FK.mushroom(top: Vector3, parent: Instance): Model
		local cf = CFrame.new(top - Vector3.new(0, 0.75, 0))
		local m = model("BounceMushroom", "SoftBounce", cf, parent)
		part({ Name = "Body", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.5, 9, 9), CFrame = cf * UP, Transparency = 1 }, m)
		local cap = Instance.new("Part")
		cap.Name, cap.Anchored, cap.CanCollide, cap.CanQuery, cap.CanTouch = "Cap", true, false, false, false
		cap.Size, cap.CFrame, cap.Color, cap.Material = Vector3.new(10, 3.4, 10), cf * CFrame.new(0, 0.6, 0), LILAC, SMOOTH
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = cap
		cap.Parent = m
		for k = 0, 4 do
			local a = k * math.pi * 2 / 5
			prop({ Name = "Spot", Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.4, 1.4), CFrame = cf * CFrame.new(math.cos(a) * 2.8, 1.6, math.sin(a) * 2.8), Color = CREAM }, m)
		end
		prop({ Name = "Stem", Shape = Enum.PartType.Cylinder, Size = Vector3.new(5, 3.4, 3.4), CFrame = cf * CFrame.new(0, -2.6, 0) * UP, Color = CREAM }, m)
		return m
	end

	-- Wind Updraft: bronze vent grate on the floor at `base` (floor top), a rising column `height` tall, radius ~r.
	function FK.updraft(base: Vector3, height: number, r: number, parent: Instance): Model
		local cf = CFrame.new(base)
		local m = model("Updraft", "Updraft", cf, parent)
		local z = zone(cf * CFrame.new(0, height / 2, 0), Vector3.new(r * 2, height, r * 2), m)
		variant(prop({ Name = "Vent", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, r * 2, r * 2), CFrame = cf * CFrame.new(0, 0.12, 0) * UP, Color = BRONZE,
			Material = Enum.Material.Metal }, m), "L2_Bronze")
		for k = -2, 2 do
			prop({ Name = "Grate", Size = Vector3.new(r * 1.8, 0.1, 0.3), CFrame = cf * CFrame.new(0, 0.3, k * r * 0.35), Color = hex("5A4632") }, m)
		end
		streamers(cf * CFrame.new(0, 0.3, 0), 6, math.min(8, height * 0.3), r * 0.6, m)
		windLines(z, Vector3.yAxis, 30)
		return m
	end

	-- Side Gust: a box of wind (cf centre, LookVector = blow direction) with streamers on a frame post and drifting lines.
	function FK.gust(cf: CFrame, size: Vector3, parent: Instance): Model
		local m = model("Gust", "Gust", cf, parent)
		local z = zone(cf, size, m)
		local back = cf * CFrame.new(0, -size.Y / 2, size.Z / 2)
		prop({ Name = "GustPost", Size = Vector3.new(0.8, size.Y, 0.8), CFrame = back * CFrame.new(0, size.Y / 2, 0), Color = TIMBER, Material = Enum.Material.Wood }, m)
		for k = 1, 4 do
			prop({ Name = "Streamer", Size = Vector3.new(0.12, 0.6, 5), CFrame = back * CFrame.new(0, size.Y * k / 5, -2.6), Color = if k % 2 == 0 then CORAL else CREAM,
				Material = Enum.Material.Fabric }, m)
		end
		windLines(z, cf.LookVector, 25)
		return m
	end

	-- Peel Boost Strip: teal strip with cream chevrons pointing along cf.LookVector; cf = strip centre ON the deck top.
	function FK.boost(cf: CFrame, size: Vector3, parent: Instance): Model
		local m = model("BoostStrip", "Boost", cf, parent)
		local body = cf * CFrame.new(0, -0.35 + 0.05, 0)
		part({ Name = "Body", Size = Vector3.new(size.X, 0.7, size.Z), CFrame = body, Color = TEAL, Material = SMOOTH }, m)
		for k = -1, 1 do
			for _, s in { -1, 1 } do
				prop({ Name = "Chevron", Size = Vector3.new(0.5, 0.1, size.X * 0.45), CFrame = cf * CFrame.new(s * size.X * 0.18, 0.1, -k * size.Z * 0.28)
					* CFrame.Angles(0, s * math.rad(55), 0), Color = CREAM }, m)
			end
		end
		return m
	end

	-- Conveyor Vine: a woven-vine walkway (cf = centre of its top surface, LookVector = flow), scrolling plank texture.
	function FK.conveyor(cf: CFrame, size: Vector3, speed: number?, parent: Instance): Model
		local m = model("ConveyorVine", "Conveyor", cf, parent)
		if speed then
			m:SetAttribute("Speed", speed)
		end
		local body = part({ Name = "Body", Size = Vector3.new(size.X, 1, size.Z), CFrame = cf * CFrame.new(0, -0.5, 0), Color = hex("7FA65A"), Material = Enum.Material.Grass }, m)
		local t = Instance.new("Texture")
		t.Texture = "rbxassetid://121447418548024" -- L2 Planks detail map
		t.Face, t.StudsPerTileU, t.StudsPerTileV, t.Transparency = Enum.NormalId.Top, 4, 4, 0.35
		t.Color3 = hex("4F7A3A")
		t.Parent = body
		for _, s in { -1, 1 } do
			rod("VineRail", cf * Vector3.new(s * size.X / 2, 0.4, size.Z / 2), cf * Vector3.new(s * size.X / 2, 0.4, -size.Z / 2), 0.6, hex("5E8C46"), m, Enum.Material.Grass)
		end
		return m
	end

	-- Pendulum: hinge at `hinge` (its Z axis = swing axis), body hanging `len` below on two ropes. knock = a coral-banded log
	-- that shoves (dodge it); otherwise a plank platform you ride.
	function FK.pendulum(hinge: CFrame, len: number, bodySize: Vector3, knock: boolean, parent: Instance, offset: number?, ampDeg: number?, period: number?): Model
		local m = model(if knock then "PendulumLog" else "SwingPlatform", "Pendulum", hinge, parent)
		m:SetAttribute("Knock", knock)
		if offset then
			m:SetAttribute("Offset", offset)
		end
		if ampDeg then
			m:SetAttribute("AmpDeg", ampDeg)
		end
		if period then
			m:SetAttribute("Period", period)
		end
		local bcf = hinge * CFrame.new(0, -len, 0)
		if knock then
			part({ Name = "Body", Shape = Enum.PartType.Cylinder, Size = Vector3.new(bodySize.X, bodySize.Y, bodySize.Y), CFrame = bcf, Color = TIMBER, Material = Enum.Material.Wood }, m)
			for _, s in { -0.3, 0.3 } do
				prop({ Name = "Band", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, bodySize.Y + 0.15, bodySize.Y + 0.15), CFrame = bcf * CFrame.new(s * bodySize.X, 0, 0),
					Color = CORAL }, m)
			end
		else
			variant(part({ Name = "Body", Size = bodySize, CFrame = bcf, Color = TIMBER, Material = WOOD }, m), "L2_Planks")
			prop({ Name = "EdgeBand", Size = Vector3.new(bodySize.X, 0.15, 0.4), CFrame = bcf * CFrame.new(0, bodySize.Y / 2 + 0.05, -bodySize.Z / 2 + 0.2), Color = TEAL }, m)
		end
		for _, s in { -1, 1 } do
			local x = s * bodySize.X * 0.4
			rod("Rope", hinge * Vector3.new(x, 0, 0), bcf * Vector3.new(x, bodySize.Y / 2, 0), 0.3, CREAM, m, Enum.Material.Fabric)
		end
		prop({ Name = "Beam", Shape = Enum.PartType.Cylinder, Size = Vector3.new(bodySize.X + 4, 1.2, 1.2), CFrame = hinge, Color = TIMBER, Material = Enum.Material.Wood }, parent)
		return m
	end

	-- Timed Plank: built at its OUT position (cf = plank centre, LookVector = the way it sticks out of its wall); a teal stripe
	-- along its tip turns coral before it pulls in. A stone slot frame marks the wall it retracts into (prop, outside the model).
	function FK.timed(cf: CFrame, size: Vector3, parent: Instance, offset: number?): Model
		local m = model("TimedPlank", "Timed", cf, parent)
		if offset then
			m:SetAttribute("Offset", offset)
		end
		variant(part({ Name = "Body", Size = size, CFrame = cf, Color = TIMBER, Material = WOOD }, m), "L2_Planks")
		prop({ Name = "Tell", Size = Vector3.new(size.X, 0.12, 0.8), CFrame = cf * CFrame.new(0, size.Y / 2 + 0.05, -size.Z / 2 + 0.4), Color = TEAL }, m)
		prop({ Name = "Slot", Size = Vector3.new(size.X + 1, size.Y + 1, 0.4), CFrame = cf * CFrame.new(0, 0, size.Z / 2 + 0.1), Color = STONE }, parent)
		return m
	end

	-- Log Roller: cylinder log (length along cf.RightVector, radius r) whose top pulls you along cf.LookVector.
	function FK.roller(cf: CFrame, length: number, r: number, parent: Instance, surfaceSpeed: number?): Model
		local m = model("LogRoller", "Roller", cf, parent)
		m:SetAttribute("Radius", r)
		if surfaceSpeed then
			m:SetAttribute("SurfaceSpeed", surfaceSpeed)
		end
		part({ Name = "Body", Shape = Enum.PartType.Cylinder, Size = Vector3.new(length, r * 2, r * 2), CFrame = cf, Color = TIMBER, Material = Enum.Material.Wood }, m)
		local spin = Instance.new("Model")
		spin.Name = "Spin"
		for k = 0, 3 do
			local a = k * math.pi / 2
			prop({ Name = "Stripe", Size = Vector3.new(length + 0.1, 0.2, 1.2), CFrame = cf * CFrame.Angles(a, 0, 0) * CFrame.new(0, r + 0.02, 0), Color = if k % 2 == 0 then CORAL else CREAM }, spin)
		end
		spin.WorldPivot = cf
		spin.Parent = m
		for _, s in { -1, 1 } do
			prop({ Name = "Axle", Size = Vector3.new(1, r * 2 + 3, 1.4), CFrame = cf * CFrame.new(s * (length / 2 + 0.6), -1.5, 0), Color = BRONZE, Material = Enum.Material.Metal }, parent)
		end
		return m
	end

	-- Banana Cannon: a bronze barrel with a teal band on a stone plinth at `base` (deck top), aimed at `target` (world). Walk into
	-- its breech (the zone at the back, deck level) to load.
	function FK.cannon(base: Vector3, target: Vector3, parent: Instance, apex: number?): Model
		local flat = Vector3.new(target.X - base.X, 0, target.Z - base.Z).Unit
		local cf = CFrame.lookAt(base, base + flat)
		local m = model("BananaCannon", "Cannon", cf, parent)
		m:SetAttribute("Target", target)
		if apex then
			m:SetAttribute("Apex", apex)
		end
		local mouth = cf * Vector3.new(0, 6, -2.5)
		part({ Name = "Body", Size = Vector3.new(6, 2, 5), CFrame = cf * CFrame.new(0, 1, 1.5), Color = STONE, Material = Enum.Material.Slate }, m)
		part({ Name = "Mouth", Size = Vector3.one, CFrame = CFrame.new(mouth), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false }, m)
		local tail = cf * Vector3.new(0, 3, 2.5)
		rod("Barrel", tail, mouth, 4, BRONZE, m, Enum.Material.Metal)
		rod("Band", tail:Lerp(mouth, 0.7), tail:Lerp(mouth, 0.78), 4.3, TEAL, m)
		zone(cf * CFrame.new(0, 3.5, 6), Vector3.new(6, 6, 4), m)
		Kit.chevrons(cf * Vector3.new(0, 0, 9), flat, 2, m) -- floor arrows into the breech
		return m
	end

	-- Geyser: stone rim round a vent at `base` (floor top); erupts a column `height` tall (zone) on the shared rhythm.
	function FK.geyser(base: Vector3, height: number, parent: Instance, offset: number?): Model
		local cf = CFrame.new(base)
		local m = model("Geyser", "Geyser", cf, parent)
		if offset then
			m:SetAttribute("Offset", offset)
		end
		zone(cf * CFrame.new(0, 3, 0), Vector3.new(7, 6, 7), m)
		local jet = prop({ Name = "Jet", Shape = Enum.PartType.Cylinder, Size = Vector3.new(height, 5, 5), CFrame = cf * CFrame.new(0, height / 2, 0) * UP, Color = AQUA,
			Material = Enum.Material.Glass, Transparency = 0.45 }, m)
		jet.LocalTransparencyModifier = 1
		for k = 0, 7 do
			local a = k * math.pi / 4
			prop({ Name = "Rim", Size = Vector3.new(2.2, 1, 1.4), CFrame = cf * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.5, 4), Color = STONE, Material = Enum.Material.Slate }, m)
		end
		prop({ Name = "Pool", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 7, 7), CFrame = cf * CFrame.new(0, 0.1, 0) * UP, Color = AQUA, Material = SMOOTH }, m)
		local att = Instance.new("Attachment")
		att.Parent = jet
		att.WorldPosition = base + Vector3.new(0, 0.5, 0)
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(hex("E8FFFB"))
		e.Rate, e.Lifetime, e.Speed = 30, NumberRange.new(0.4, 0.8), NumberRange.new(4, 8)
		e.Size = NumberSequence.new(0.5, 0)
		e.SpreadAngle = Vector2.new(25, 25)
		e.Enabled = false
		e.Parent = att
		return m
	end

	-- Slick Ice Peel: glossy pale slab (cf = top-surface centre); Body also tagged IceSurface (Movement's ice rules).
	function FK.slick(cf: CFrame, size: Vector3, parent: Instance): Model
		local m = model("SlickPeel", "SlickPeel", cf, parent)
		local body = part({ Name = "Body", Size = Vector3.new(size.X, 1, size.Z), CFrame = cf * CFrame.new(0, -0.5, 0), Color = hex("EAF6F3"), Material = SMOOTH,
			Reflectance = 0.25 }, m)
		CollectionService:AddTag(body, "IceSurface")
		for _, s in { -1, 1 } do
			prop({ Name = "Sheen", Size = Vector3.new(0.5, 0.06, size.Z * 0.8), CFrame = cf * CFrame.new(s * size.X * 0.25, 0.03, 0), Color = Color3.new(1, 1, 1), Transparency = 0.3 }, m)
		end
		return m
	end

	-- Pressure Plate: bronze disc with a teal inset at `top` (deck top), opens every Gate with the same id.
	function FK.plate(top: Vector3, gateId: string, parent: Instance): Model
		local cf = CFrame.new(top - Vector3.new(0, 0.3, 0))
		local m = model("PressurePlate", "Plate", cf, parent)
		m:SetAttribute("GateId", gateId)
		variant(part({ Name = "Body", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 6, 6), CFrame = cf * UP, Color = BRONZE, Material = Enum.Material.Metal }, m), "L2_Bronze")
		prop({ Name = "Inset", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.85, 3.4, 3.4), CFrame = cf * UP, Color = TEAL }, m)
		return m
	end
	-- Gate: a timber portcullis (cf = centre, size) with coral bars; rises out of the way while its plate's timer runs.
	function FK.gate(cf: CFrame, size: Vector3, gateId: string, parent: Instance): Model
		local m = model("Gate", "Gate", cf, parent)
		m:SetAttribute("GateId", gateId)
		part({ Name = "Body", Size = size, CFrame = cf, Color = TIMBER, Material = Enum.Material.Wood }, m)
		local n = math.max(2, math.floor(size.X / 3))
		for k = 1, n - 1 do
			prop({ Name = "Bar", Size = Vector3.new(0.4, size.Y, size.Z + 0.2), CFrame = cf * CFrame.new(-size.X / 2 + k * size.X / n, 0, 0), Color = CORAL }, m)
		end
		return m
	end

	-- Golden banana (skill reward / hidden collectible, GoldenService): Kit's banana at 1.5x with a brighter light, tagged
	-- "GoldenBanana" with a stable GoldenId (never reuse an id: players keep what they found). Not part of any course's Bananas.
	function FK.golden(id: string, pos: Vector3, parent: Instance): BasePart
		local h = Kit.banana(1, pos, parent)
		h.Name = "G_" .. id
		h.Size = Vector3.new(5, 6, 5)
		for _, d in h:GetChildren() do
			if d:IsA("Model") then
				d:ScaleTo(1.5)
			elseif d:IsA("PointLight") then
				d.Range, d.Brightness = 12, 1.4
			end
		end
		CollectionService:AddTag(h, "GoldenBanana")
		h:SetAttribute("GoldenId", id)
		return h
	end

	---------------------------------------------------------------- wave 2 (surfaces, platforms, air, hazards)
	local HONEY, MUD, LAV, LEAF, WHITE = hex("C9893A"), hex("6B4A32"), hex("C9B8E8"), hex("7FB06A"), Color3.new(1, 1, 1)
	local function slabModel(name: string, tag: string, cf: CFrame, size: Vector3, color: Color3, parent: Instance, mat: Enum.Material?, extra: { [string]: any }?): (Model, BasePart)
		local m = model(name, tag, cf, parent)
		local props = { Name = "Body", Size = size, CFrame = cf, Color = color, Material = mat or SMOOTH }
		if extra then
			for k, v in pairs(extra) do
				props[k] = v
			end
		end
		return m, part(props, m)
	end
	-- Sticky Honey / Mud: a surface slab (cf = top-surface centre). Honey: glossy amber with drips; Mud: matte brown with lumps.
	function FK.honey(cf: CFrame, size: Vector3, parent: Instance): Model
		local m = slabModel("Honey", "Honey", cf * CFrame.new(0, -0.45, 0), Vector3.new(size.X, 1, size.Z), HONEY, parent, SMOOTH, { Reflectance = 0.2 })
		for k = 1, 5 do
			prop({ Name = "Drip", Shape = Enum.PartType.Ball, Size = Vector3.new(1.2, 1.2, 1.2), CFrame = cf * CFrame.new((k - 3) * size.X / 6, 0.1, (k % 2 - 0.5) * size.Z * 0.5),
				Color = HONEY, Reflectance = 0.2 }, m)
		end
		return m
	end
	function FK.mud(cf: CFrame, size: Vector3, parent: Instance): Model
		local m = slabModel("Mud", "Mud", cf * CFrame.new(0, -0.45, 0), Vector3.new(size.X, 1, size.Z), MUD, parent, Enum.Material.Mud)
		for k = 1, 6 do
			prop({ Name = "Lump", Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 0.8, 1.6), CFrame = cf * CFrame.new(((k * 37) % 10 - 5) * size.X / 12, 0.15, ((k * 53) % 10 - 5) * size.Z / 12),
				Color = hex("5A3D29"), Material = Enum.Material.Mud }, m)
		end
		return m
	end
	-- Rubber Wall: coral padded wall with cream stripes (cf = centre, LookVector = one face normal); Zone 1.6 proud both sides.
	function FK.rubberWall(cf: CFrame, size: Vector3, parent: Instance): Model
		local m, body = slabModel("RubberWall", "RubberWall", cf, size, CORAL, parent, Enum.Material.Rubber)
		CollectionService:AddTag(body, "NoWallJump") -- it rebounds you instead of a kick
		zone(cf, size + Vector3.new(0, 0, 3.2), m)
		for k = -1, 1 do
			prop({ Name = "Stripe", Size = Vector3.new(size.X * 0.9, 0.6, size.Z + 0.1), CFrame = cf * CFrame.new(0, k * size.Y / 4, 0), Color = CREAM }, m)
		end
		return m
	end
	-- Pinball Bumper: coral post with a cream ring (base on the floor), radial rebound.
	function FK.bumper(base: Vector3, parent: Instance, h: number?, r: number?): Model
		local hh, rr = h or 5, r or 2.5
		local cf = CFrame.new(base + Vector3.new(0, hh / 2, 0))
		local m = model("Bumper", "Bumper", cf, parent)
		local body = part({ Name = "Body", Shape = Enum.PartType.Cylinder, Size = Vector3.new(hh, rr * 2, rr * 2), CFrame = cf * UP, Color = CORAL, Material = Enum.Material.Rubber }, m)
		CollectionService:AddTag(body, "NoWallJump")
		zone(cf, Vector3.new(rr * 2 + 3, hh, rr * 2 + 3), m)
		prop({ Name = "Ring", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, rr * 2 + 0.6, rr * 2 + 0.6), CFrame = cf * CFrame.new(0, hh * 0.2, 0) * UP, Color = CREAM }, m)
		prop({ Name = "Cap", Shape = Enum.PartType.Ball, Size = Vector3.new(rr * 1.4, rr * 1.4, rr * 1.4), CFrame = cf * CFrame.new(0, hh / 2, 0), Color = CREAM }, m)
		return m
	end
	-- Water Skim: a calm water surface (cf = top centre) you stay on only while fast; sparkles mark it.
	function FK.skim(cf: CFrame, size: Vector3, parent: Instance): Model
		local m = slabModel("SkimWater", "Skim", cf * CFrame.new(0, -0.5, 0), Vector3.new(size.X, 1, size.Z), AQUA, parent, Enum.Material.Glass, { Transparency = 0.35 })
		prop({ Name = "Sheen", Size = Vector3.new(size.X * 0.9, 0.05, size.Z * 0.9), CFrame = cf * CFrame.new(0, 0.03, 0), Color = WHITE, Transparency = 0.7 }, m)
		return m
	end
	-- Fading Cloud: a puffy white pad (top at `top`), fades under you. Bubble: a soap bubble platform that pops with a hop.
	function FK.cloud(top: Vector3, w: number, parent: Instance): Model
		local cf = CFrame.new(top - Vector3.new(0, 0.5, 0))
		local m = slabModel("FadeCloud", "FadeCloud", cf, Vector3.new(w, 1, w), WHITE, parent, SMOOTH, { Transparency = 0.15 })
		for k = 0, 4 do
			local a = k * math.pi * 2 / 5
			local puff = Instance.new("Part")
			puff.Name, puff.Anchored, puff.CanCollide, puff.CanQuery, puff.CanTouch = "Puff", true, false, false, false
			puff.Size, puff.Color, puff.Transparency = Vector3.new(w * 0.5, w * 0.3, w * 0.5), WHITE, 0.1
			puff.CFrame = cf * CFrame.new(math.cos(a) * w * 0.3, 0.2, math.sin(a) * w * 0.3)
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = puff
			puff.Parent = m
		end
		return m
	end
	function FK.bubble(top: Vector3, r: number, parent: Instance): Model
		local cf = CFrame.new(top - Vector3.new(0, 0.5, 0))
		local m = slabModel("Bubble", "Bubble", cf, Vector3.new(r * 1.6, 1, r * 1.6), hex("DDF7FF"), parent, SMOOTH, { Transparency = 1 })
		prop({ Name = "Shell", Shape = Enum.PartType.Ball, Size = Vector3.new(r * 2, r * 2, r * 2), CFrame = cf * CFrame.new(0, -r + 0.6, 0), Color = hex("DDF7FF"),
			Material = Enum.Material.Glass, Transparency = 0.55, Reflectance = 0.3 }, m)
		return m
	end
	-- Rhythm Phase Block (phase 0 / 1) and Colour-Switch Block (set "A" / "B"): lavender blocks with a band that shows solid
	-- (teal) / about to go or ghost (coral). cf = top centre.
	function FK.phase(cf: CFrame, size: Vector3, phase: number, parent: Instance): Model
		local m = slabModel("PhaseBlock", "Phase", cf * CFrame.new(0, -size.Y / 2, 0), size, LAV, parent)
		m:SetAttribute("Phase", phase)
		prop({ Name = "Band", Size = Vector3.new(size.X + 0.1, 0.3, size.Z + 0.1), CFrame = cf * CFrame.new(0, -0.35, 0), Color = TEAL }, m)
		return m
	end
	function FK.switch(cf: CFrame, size: Vector3, set: string, parent: Instance): Model
		local m = slabModel("SwitchBlock", "Switch", cf * CFrame.new(0, -size.Y / 2, 0), size, if set == "A" then hex("BFE8C8") else hex("F7C6B8"), parent)
		m:SetAttribute("Set", set)
		prop({ Name = "Band", Size = Vector3.new(size.X + 0.1, 0.3, size.Z + 0.1), CFrame = cf * CFrame.new(0, -0.35, 0), Color = TEAL }, m)
		return m
	end
	-- Lift: timber platform (cf = top centre) that rises by `rise` and back (bronze guide posts stay put, outside the model).
	function FK.lift(cf: CFrame, size: Vector3, rise: number, parent: Instance, period: number?, phase: number?): Model
		local m = slabModel("Lift", "Lift", cf * CFrame.new(0, -0.5, 0), Vector3.new(size.X, 1, size.Z), TIMBER, parent, WOOD)
		m:SetAttribute("Offset", Vector3.new(0, rise, 0))
		if period then
			m:SetAttribute("Period", period)
		end
		if phase then
			m:SetAttribute("Phase", phase)
		end
		prop({ Name = "EdgeBand", Size = Vector3.new(size.X, 0.15, 0.4), CFrame = cf * CFrame.new(0, 0.05, -size.Z / 2 + 0.2), Color = TEAL }, m)
		for _, sx in { -1, 1 } do
			prop({ Name = "Guide", Size = Vector3.new(0.8, rise + 6, 0.8), CFrame = cf * CFrame.new(sx * (size.X / 2 + 0.6), rise / 2 + 2, 0), Color = BRONZE,
				Material = Enum.Material.Metal }, parent)
		end
		return m
	end
	-- Drifting Leaf (default) / Airship Deck (airship = true): travels by `offset` and back, carrying you.
	function FK.drift(cf: CFrame, size: Vector3, offset: Vector3, parent: Instance, period: number?, airship: boolean?, phase: number?): Model
		local m = slabModel(if airship then "AirshipDeck" else "DriftLeaf", "Drift", cf * CFrame.new(0, -0.5, 0), Vector3.new(size.X, 1, size.Z),
			if airship then TIMBER else LEAF, parent, if airship then WOOD else Enum.Material.Grass)
		m:SetAttribute("Offset", offset)
		if period then
			m:SetAttribute("Period", period)
		end
		if phase then
			m:SetAttribute("Phase", phase)
		end
		if airship then
			local env = Instance.new("Part")
			env.Name, env.Anchored, env.CanCollide, env.CanQuery, env.CanTouch = "Envelope", true, false, false, false
			env.Size, env.Color, env.CFrame = Vector3.new(size.X * 0.8, size.X * 0.5, size.Z * 1.1), CREAM, cf * CFrame.new(0, 12, 0)
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = env
			env.Parent = m
			for _, sx in { -1, 1 } do
				rod("Rope", cf * Vector3.new(sx * size.X * 0.4, 0, 0), cf * Vector3.new(sx * size.X * 0.3, 9, 0), 0.25, TIMBER, m, Enum.Material.Fabric)
			end
		else
			prop({ Name = "Vein", Size = Vector3.new(0.3, 0.1, size.Z * 0.9), CFrame = cf * CFrame.new(0, 0.05, 0), Color = hex("5E8C46") }, m)
		end
		return m
	end
	-- Water Current (zone over a channel, flows along cf.LookVector), Waterfall (sheet; cf.LookVector = out of the fall),
	-- Low-Gravity zone (lavender bubble box).
	function FK.current(cf: CFrame, size: Vector3, parent: Instance): Model
		local m = model("Current", "Current", cf, parent)
		zone(cf, size, m)
		prop({ Name = "Water", Size = Vector3.new(size.X, 0.2, size.Z), CFrame = cf * CFrame.new(0, -size.Y / 2 + 0.1, 0), Color = AQUA, Material = Enum.Material.Glass, Transparency = 0.4 }, m)
		Kit.chevrons(cf * Vector3.new(0, -size.Y / 2 + 0.25, size.Z * 0.4), cf.LookVector, math.max(2, math.floor(size.Z / 6)), m)
		return m
	end
	function FK.waterfall(cf: CFrame, size: Vector3, parent: Instance): Model
		local m = model("Waterfall", "Waterfall", cf, parent)
		zone(cf, size, m)
		prop({ Name = "Sheet", Size = size * Vector3.new(1, 1, 0.3), CFrame = cf, Color = hex("BFF5EC"), Material = Enum.Material.Glass, Transparency = 0.5 }, m)
		Kit.waterfallMist(cf * Vector3.new(0, -size.Y / 2, 0), m)
		return m
	end
	function FK.lowgrav(cf: CFrame, size: Vector3, parent: Instance): Model
		local m = model("LowGravity", "LowGrav", cf, parent)
		local z = zone(cf, size, m)
		prop({ Name = "Glow", Size = size, CFrame = cf, Color = LAV, Material = Enum.Material.Glass, Transparency = 0.85 }, m)
		windLines(z, Vector3.yAxis, 4)
		return m
	end
	-- Banana-Peel Slip Patch: pale peels (NOT gold) on a thin slab (cf = top centre).
	function FK.slip(cf: CFrame, size: Vector3, parent: Instance): Model
		local m = slabModel("SlipPatch", "Slip", cf * CFrame.new(0, -0.45, 0), Vector3.new(size.X, 1, size.Z), hex("F2E6C8"), parent)
		for k = 1, 3 do
			prop({ Name = "Peel", Size = Vector3.new(1.6, 0.15, 0.7), CFrame = cf * CFrame.new((k - 2) * size.X / 4, 0.1, (k % 2 - 0.5) * size.Z / 3) * CFrame.Angles(0, k, 0),
				Color = hex("EFE2B0") }, m)
		end
		return m
	end
	-- Pole Vault: tall timber pole with a teal grip, zone at its foot (run into it fast). base = floor point, facing = run direction.
	function FK.vault(base: Vector3, facing: Vector3, parent: Instance, height: number?): Model
		local h = height or 14
		local cf = CFrame.lookAlong(base, Vector3.new(facing.X, 0, facing.Z).Unit)
		local m = model("PoleVault", "Vault", cf, parent)
		zone(cf * CFrame.new(0, 3, 0), Vector3.new(6, 6, 4), m)
		local pole = prop({ Name = "Pole", Size = Vector3.new(0.5, h, 0.5), CFrame = cf * CFrame.new(0, h / 2, 0), Color = TIMBER, Material = Enum.Material.Wood }, m)
		prop({ Name = "Grip", Size = Vector3.new(0.6, 1.4, 0.6), CFrame = cf * CFrame.new(0, 5, 0), Color = TEAL }, pole)
		return m
	end
	-- Balloon Cluster: three balloons (coral / cream / teal) on strings above `at`; touch the zone to grab.
	function FK.balloon(at: Vector3, parent: Instance): Model
		local cf = CFrame.new(at)
		local m = model("Balloons", "Balloon", cf, parent)
		zone(cf, Vector3.new(5, 7, 5), m)
		for k, c in { CORAL, CREAM, TEAL } do
			local p = cf * Vector3.new((k - 2) * 1.6, 7 + (k % 2), 0)
			prop({ Name = "Balloon", Shape = Enum.PartType.Ball, Size = Vector3.new(3, 3, 3), CFrame = CFrame.new(p), Color = c }, m)
			rod("String", p - Vector3.new(0, 1.5, 0), at + Vector3.new(0, 1, 0), 0.1, CREAM, m, Enum.Material.Fabric)
		end
		prop({ Name = "Grip", Size = Vector3.new(1.4, 0.4, 0.4), CFrame = cf * CFrame.new(0, 1, 0), Color = TEAL }, m)
		return m
	end

	---------------------------------------------------------------- wave 3 (moving set pieces, ride tracks, doors, secrets)
	-- Flip Panel: timber panel, coral underside (cf = top centre, its X axis = the flip axis); attribute Offset staggers.
	function FK.flip(cf: CFrame, size: Vector3, parent: Instance, offset: number?): Model
		local body = cf * CFrame.new(0, -size.Y / 2, 0)
		local m = model("FlipPanel", "Flip", body, parent)
		if offset then
			m:SetAttribute("Offset", offset)
		end
		variant(part({ Name = "Body", Size = size, CFrame = body, Color = TIMBER, Material = WOOD }, m), "L2_Planks")
		prop({ Name = "Underside", Size = Vector3.new(size.X, 0.12, size.Z), CFrame = body * CFrame.new(0, -size.Y / 2 - 0.05, 0), Color = CORAL }, m)
		prop({ Name = "Axle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(size.X + 2, 0.6, 0.6), CFrame = body, Color = BRONZE, Material = Enum.Material.Metal }, parent)
		return m
	end
	-- Ferris Wheel: hub at `hub` (cf; its Z axis = the wheel axle), n gondolas (deck w x w) on radius r.
	function FK.ferris(hub: CFrame, r: number, n: number, w: number, parent: Instance, period: number?): Model
		local m = model("FerrisWheel", "Ferris", hub, parent)
		m:SetAttribute("Radius", r)
		if period then
			m:SetAttribute("Period", period)
		end
		local spokes = Instance.new("Model")
		spokes.Name = "Spokes"
		for i = 1, n do
			local a = (i - 1) * 2 * math.pi / n
			rod("Spoke", hub.Position, hub:PointToWorldSpace(Vector3.new(math.cos(a) * r, math.sin(a) * r, 0)), 0.5, BRONZE, spokes, Enum.Material.Metal)
			local g = Instance.new("Model")
			g.Name = ("Gondola%02d"):format(i)
			local gp = hub:PointToWorldSpace(Vector3.new(math.cos(a) * r, math.sin(a) * r, 0))
			local gcf = CFrame.new(gp) * hub.Rotation
			variant(part({ Name = "Body", Size = Vector3.new(w, 1, w), CFrame = gcf * CFrame.new(0, -3, 0), Color = TIMBER, Material = WOOD }, g), "L2_Planks")
			prop({ Name = "Canopy", Size = Vector3.new(w, 0.3, w), CFrame = gcf * CFrame.new(0, 4, 0), Color = if i % 2 == 0 then CORAL else CREAM, Material = Enum.Material.Fabric }, g)
			prop({ Name = "Hanger", Size = Vector3.new(0.3, 7, 0.3), CFrame = gcf * CFrame.new(0, 0.5, 0), Color = BRONZE }, g)
			g.WorldPivot = gcf
			g.Parent = m
		end
		prop({ Name = "Hub", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, 3, 3), CFrame = hub * CFrame.Angles(0, math.rad(90), 0), Color = BRONZE, Material = Enum.Material.Metal }, spokes)
		spokes.WorldPivot = hub
		spokes.Parent = m
		return m
	end
	-- Swaying Rope Bridge: n plank Models from a to b (deck-top points), width w, cream rope rails (props, static).
	function FK.ropeBridge(a: Vector3, b: Vector3, n: number, w: number, parent: Instance): { Model }
		local out = {}
		local dir = (b - a)
		local len = dir.Magnitude / n
		for i = 1, n do
			local c = a:Lerp(b, (i - 0.5) / n) - Vector3.new(0, 0.5, 0)
			local cf = CFrame.lookAt(c, c + dir)
			local m = model("BridgePlank", "RopeBridge", cf * CFrame.Angles(0, math.rad(90), 0), parent)
			m:SetAttribute("Index", i)
			m:SetAttribute("Count", n)
			variant(part({ Name = "Body", Size = Vector3.new(w, 1, len - 0.4), CFrame = cf, Color = TIMBER, Material = WOOD }, m), "L2_Planks")
			table.insert(out, m)
		end
		for _, sx in { -1, 1 } do
			local side = CFrame.lookAt(a, b).RightVector * (sx * (w / 2 + 0.2))
			rod("Rope", a + side + Vector3.new(0, 3, 0), b + side + Vector3.new(0, 3, 0), 0.3, CREAM, parent, Enum.Material.Fabric)
		end
		return out
	end
	-- Cart / Leaf-Boat ride (cart = true) or Portal Pipe: path points (world, the rider's feet line), zone at the start.
	local function track(name: string, tag: string, pts: { Vector3 }, parent: Instance, speed: number?): Model
		local m = model(name, tag, CFrame.new(pts[1]), parent)
		if speed then
			m:SetAttribute("Speed", speed)
		end
		local line = part({ Name = "TrackLine", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(pts[1]), Transparency = 1, CanCollide = false, CanQuery = false,
			CanTouch = false }, m)
		for i, p in pts do
			local at = Instance.new("Attachment")
			at.Name = "P" .. i
			at.Parent = line
			at.WorldPosition = p
		end
		zone(CFrame.new(pts[1] + Vector3.new(0, 3, 0)), Vector3.new(6, 6, 6), m)
		return m
	end
	function FK.cart(pts: { Vector3 }, parent: Instance, boat: boolean?, speed: number?): Model
		local m = track(if boat then "LeafBoatRide" else "CartRide", "Cart", pts, parent, speed)
		for i = 2, #pts do -- the rails / stream bed (props)
			rod(if boat then "Stream" else "Rail", pts[i - 1] - Vector3.new(0, 0.3, 0), pts[i] - Vector3.new(0, 0.3, 0), if boat then 3 else 0.5, if boat then AQUA else BRONZE, m,
				if boat then Enum.Material.Glass else Enum.Material.Metal)
		end
		local car = Instance.new("Model")
		car.Name = "Car"
		local dir = (pts[2] - pts[1]).Unit
		local base = CFrame.lookAlong(pts[1], Vector3.new(dir.X, 0, dir.Z).Unit)
		prop({ Name = "Tub", Size = Vector3.new(4, 1.6, 5), CFrame = base * CFrame.new(0, 0.6, 0), Color = if boat then LEAF else TIMBER, Material = if boat then Enum.Material.Grass else WOOD }, car)
		prop({ Name = "Bar", Size = Vector3.new(3.2, 0.45, 0.45), CFrame = base * CFrame.new(0, 3.2, -1.6), Color = TEAL }, car)
		car.WorldPivot = base
		car.Parent = m
		return m
	end
	function FK.pipe(pts: { Vector3 }, parent: Instance, speed: number?): Model
		local m = track("PortalPipe", "Pipe", pts, parent, speed)
		for i = 2, #pts do
			rod("Tube", pts[i - 1] + Vector3.new(0, 2.5, 0), pts[i] + Vector3.new(0, 2.5, 0), 6, hex("8FCDC4"), m, Enum.Material.Glass).Transparency = 0.6
		end
		for _, p in { pts[1], pts[#pts] } do
			prop({ Name = "Mouth", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 7.5, 7.5), CFrame = CFrame.new(p + Vector3.new(0, 2.5, 0)) * UP, Color = TEAL }, m)
		end
		return m
	end
	-- Rolling Boulder: coconut ball radius r at `top` of its lane, rolling by `offset` (world vector) on the shared clock.
	function FK.boulder(start: Vector3, r: number, offset: Vector3, parent: Instance, phase: number?): Model
		local m = model("Boulder", "Boulder", CFrame.new(start), parent)
		m:SetAttribute("Offset", offset)
		if phase then
			m:SetAttribute("Phase", phase)
		end
		prop({ Name = "Body", Shape = Enum.PartType.Ball, Size = Vector3.new(r * 2, r * 2, r * 2), CFrame = CFrame.new(start), Color = hex("8A5A3B"), Material = Enum.Material.Wood }, m)
		for k = 0, 2 do
			prop({ Name = "Husk", Shape = Enum.PartType.Ball, Size = Vector3.new(r * 0.5, r * 0.5, r * 0.5), CFrame = CFrame.new(start) * CFrame.Angles(k * 2.1, k, 0) * CFrame.new(0, r * 0.8, 0),
				Color = hex("5A3D29") }, m)
		end
		return m
	end
	-- Slingshot / Catapult: the cannon with another body (Style attribute; same arc maths).
	function FK.slingshot(base: Vector3, target: Vector3, parent: Instance, apex: number?): Model
		local m = FK.cannon(base, target, parent, apex)
		m.Name = "Slingshot"
		m:SetAttribute("Style", "Slingshot")
		local barrel = m:FindFirstChild("Barrel")
		if barrel and barrel:IsA("BasePart") then
			barrel.Transparency = 1
		end
		local cf = m:GetPivot()
		for _, sx in { -1, 1 } do
			rod("Fork", cf * Vector3.new(sx * 0.5, 2, 0), cf * Vector3.new(sx * 3, 8, -1), 0.9, TIMBER, m, Enum.Material.Wood)
			rod("Band", cf * Vector3.new(sx * 3, 8, -1), cf * Vector3.new(0, 6, -2.5), 0.3, CORAL, m, Enum.Material.Rubber)
		end
		return m
	end
	function FK.catapult(base: Vector3, target: Vector3, parent: Instance, apex: number?): Model
		local m = FK.cannon(base, target, parent, apex)
		m.Name = "Catapult"
		m:SetAttribute("Style", "Catapult")
		local barrel = m:FindFirstChild("Barrel")
		if barrel and barrel:IsA("BasePart") then
			barrel.Transparency = 1
		end
		local cf = m:GetPivot()
		local arm = Instance.new("Model")
		arm.Name = "Arm"
		local hinge = cf * CFrame.new(0, 3, 1)
		prop({ Name = "Beam", Size = Vector3.new(1, 1, 8), CFrame = hinge * CFrame.new(0, 0, -3.5), Color = TIMBER, Material = Enum.Material.Wood }, arm)
		prop({ Name = "Cup", Size = Vector3.new(3, 1, 3), CFrame = hinge * CFrame.new(0, 0.5, -7), Color = TEAL }, arm)
		arm.WorldPivot = hinge
		arm.Parent = m
		return m
	end
	-- Timed Door: a gate that opens for OpenTime at the start of every `period` s. Key + Secret Door: a bronze key (KeyId) and
	-- a gate that opens for good once you have it.
	function FK.timedDoor(cf: CFrame, size: Vector3, period: number, parent: Instance): Model
		local m = FK.gate(cf, size, "timed", parent)
		m.Name = "TimedDoor"
		m:SetAttribute("Period", period)
		return m
	end
	function FK.key(at: Vector3, keyId: string, parent: Instance): Model
		local m = model("Key", "Key", CFrame.new(at), parent)
		m:SetAttribute("KeyId", keyId)
		prop({ Name = "Bow", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 1.8, 1.8), CFrame = CFrame.new(at + Vector3.new(0, 1, 0)), Color = TEAL }, m)
		prop({ Name = "Shaft", Size = Vector3.new(0.4, 0.4, 2.4), CFrame = CFrame.new(at + Vector3.new(0, 1, -1.8)), Color = BRONZE, Material = Enum.Material.Metal }, m)
		return m
	end
	function FK.keyDoor(cf: CFrame, size: Vector3, keyId: string, parent: Instance): Model
		local m = FK.gate(cf, size, "key_" .. keyId, parent)
		m.Name = "KeyDoor"
		m:SetAttribute("KeyId", keyId)
		prop({ Name = "Lock", Size = Vector3.new(1.4, 1.8, size.Z + 0.3), CFrame = cf, Color = TEAL }, m)
		return m
	end
	-- Ring Run gate: a teal ring (zone inside) for a timed ring challenge (ChallengeId, Index of Count, TimeLimit s).
	function FK.ringGate(cf: CFrame, id: string, index: number, count: number, limit: number, parent: Instance): Model
		local m = model("RingGate", "RingGate", cf, parent)
		m:SetAttribute("ChallengeId", id)
		m:SetAttribute("Index", index)
		m:SetAttribute("Count", count)
		m:SetAttribute("TimeLimit", limit)
		zone(cf, Vector3.new(7, 7, 2), m)
		for k = 0, 11 do
			local th = k * math.pi / 6
			prop({ Name = "Ring", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.2, 0.7, 0.7), CFrame = cf * CFrame.new(math.cos(th) * 4.2, math.sin(th) * 4.2, 0)
				* CFrame.Angles(0, 0, th + math.pi / 2), Color = if index == 1 then CORAL else TEAL }, m)
		end
		return m
	end
	-- Secret Wall (hidden route): looks like a stucco wall but you can walk through it (no collision); faint cracks give it away.
	function FK.secretWall(cf: CFrame, size: Vector3, parent: Instance): Model
		local m = model("SecretWall", "SecretWall", cf, parent)
		variant(prop({ Name = "Wall", Size = size, CFrame = cf, Color = hex("F3D2C1"), Material = Enum.Material.Plaster }, m), "L2_Stucco")
		for k = -1, 1, 2 do
			prop({ Name = "Crack", Size = Vector3.new(0.12, size.Y * 0.4, size.Z + 0.06), CFrame = cf * CFrame.new(k * size.X * 0.15, 0, 0) * CFrame.Angles(0, 0, k * 0.3), Color = hex("D9B4A2") }, m)
		end
		return m
	end
	-- Quarter Pipe: a curved run-up ramp (wedge-like steps, 0..maxDeg) at cf (base front edge, LookVector = the way up).
	function FK.quarterPipe(cf: CFrame, width: number, radius: number, parent: Instance, maxDeg: number?): Model
		local m = model("QuarterPipe", "QuarterPipe", cf, parent)
		local steps, mx = 6, math.rad(maxDeg or 42)
		local p = cf
		for k = 1, steps do
			local a = mx * (k - 0.5) / steps
			local len = radius * mx / steps
			local seg = p * CFrame.Angles(a, 0, 0) * CFrame.new(0, -0.5, -len / 2)
			part({ Name = "Body", Size = Vector3.new(width, 1, len + 0.05), CFrame = seg, Color = hex("E3C9A2"), Material = SMOOTH }, m)
			p = p * CFrame.new(0, math.sin(a) * len, -math.cos(a) * len)
		end
		return m
	end
	-- Slide Tunnel: a downhill chute from a to b (deck tops) with a roof `clear` above it (3.6..4.5 = slide only).
	function FK.slideTunnel(a: Vector3, b: Vector3, width: number, clear: number, parent: Instance): Model
		local m = model("SlideTunnel", "SlideTunnel", CFrame.lookAt(a, b), parent)
		local len = (b - a).Magnitude
		local cf = CFrame.lookAt((a + b) / 2, b)
		part({ Name = "Body", Size = Vector3.new(width, 1, len), CFrame = cf * CFrame.new(0, -0.5, 0), Color = hex("E3C9A2"), Material = SMOOTH }, m)
		part({ Name = "Roof", Size = Vector3.new(width + 2, 1, len - 2), CFrame = cf * CFrame.new(0, clear + 0.5, 0), Color = hex("F3D2C1"), Material = Enum.Material.Plaster }, m)
		for _, sx in { -1, 1 } do
			part({ Name = "Side", Size = Vector3.new(1, clear + 1, len - 2), CFrame = cf * CFrame.new(sx * (width / 2 + 0.5), clear / 2, 0), Color = hex("F3D2C1"), Material = Enum.Material.Plaster }, m)
		end
		return m
	end
	-- Hamster Drum: a big rolling drum (the Log Roller at radius 7+): keep running on top.
	function FK.drum(cf: CFrame, length: number, parent: Instance, r: number?, speed: number?): Model
		local m = FK.roller(cf, length, r or 7, parent, speed or 9)
		m.Name = "HamsterDrum"
		return m
	end

	---------------------------------------------------------------- family G: Peel Pops (power-up fruit stands) + what they open
	-- Sculpted toy-icon pedestal stand at `at` (deck top); tag "PeelPop", attribute Kind.
	-- Uses cohesive beveled stylized multi-part icons (no blobby AI meshes).
	local POP_SHAPES: { [string]: { Vector3 } } = { -- legacy fruit lobes for non-hero pops
		ZestRush = { Vector3.new(1.6, 1.3, 1.3) }, SpringSeed = { Vector3.new(1.1, 1.8, 1.1) }, FeatherPeel = { Vector3.new(2.2, 0.5, 1) },
		GlideLeaf = { Vector3.new(2.4, 0.3, 1.4) }, BubbleShield = { Vector3.new(1.8, 1.8, 1.8) }, BananaMagnet = { Vector3.new(1.2, 1.2, 1.2), Vector3.new(0.9, 0.9, 0.9) },
		MiniZippit = { Vector3.new(0.8, 0.8, 0.8) }, BigZippit = { Vector3.new(2.2, 2, 2.2) }, PhaseFruit = { Vector3.new(1.4, 1.4, 1.4) }, RocketPop = { Vector3.new(0.9, 2, 0.9) },
	}
	local POP_LABELS: { [string]: string } = {
		GaleStride = "GALE STRIDE",
		FlareCitrus = "FLARE CITRUS",
		BloomPod = "BLOOM POD",
		AnchorLash = "ANCHOR LASH",
		ZestRush = "ZEST RUSH",
		SpringSeed = "SPRING SEED",
		FeatherPeel = "FEATHER PEEL",
		GlideLeaf = "GLIDE LEAF",
		BubbleShield = "BUBBLE SHIELD",
		BananaMagnet = "BANANA MAGNET",
		MiniZippit = "MINI ZIPPIT",
		BigZippit = "BIG ZIPPIT",
		PhaseFruit = "PHASE FRUIT",
		RocketPop = "ROCKET POP",
	}
	local function addSignLabel(parent: Instance, text: string, accent: Color3, offset: Vector3, maxDist: number)
		local bb = Instance.new("BillboardGui")
		bb.Name = "PopLabel"
		bb.Size = UDim2.fromOffset(148, 30)
		bb.StudsOffset = offset
		bb.MaxDistance = maxDist
		bb.AlwaysOnTop = false
		local pill = Instance.new("TextLabel")
		pill.Name = "Label"
		pill.Size = UDim2.fromScale(1, 1)
		pill.BackgroundColor3 = hex("2A2034")
		pill.BackgroundTransparency = 0.2
		pill.TextColor3 = CREAM
		pill.Font = Enum.Font.FredokaOne
		pill.TextSize = 14
		pill.Text = text
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = pill
		local stroke = Instance.new("UIStroke")
		stroke.Color = accent
		stroke.Thickness = 2
		stroke.Parent = pill
		pill.Parent = bb
		bb.Parent = parent
	end
	local function buildSculptedPopIcon(kind: string, cf: CFrame, tint: Color3, fruit: Model)
		local center = cf * CFrame.new(0, 3.6, 0)
		if kind == "GaleStride" then
			prop({ Name = "Hub", Shape = Enum.PartType.Ball, Size = Vector3.new(1.0, 1.0, 1.0), CFrame = center, Color = hex("E8C060"), Material = Enum.Material.Metal }, fruit)
			prop({ Name = "HubGem", Shape = Enum.PartType.Ball, Size = Vector3.new(0.55, 0.55, 0.8), CFrame = center * CFrame.new(0, 0, -0.32), Color = AQUA, Material = Enum.Material.Neon }, fruit)
			for i = 0, 3 do
				local a = i * math.pi / 2 + math.pi / 4
				local bladeCF = center * CFrame.Angles(0, 0, a) * CFrame.new(0.9, 0.25, 0) * CFrame.Angles(0, 0, 0.35)
				prop({ Name = "Blade", Size = Vector3.new(1.5, 0.85, 0.25), CFrame = bladeCF, Color = if i % 2 == 0 then hex("48E5C2") else hex("2FB8A6"), Material = SMOOTH }, fruit)
				prop({ Name = "BladeTrim", Size = Vector3.new(1.58, 0.16, 0.3), CFrame = bladeCF * CFrame.new(0, 0.38, 0), Color = hex("E8C060"), Material = Enum.Material.Metal }, fruit)
			end
			for _, sx in { -1, 1 } do
				for j = 0, 2 do
					local wcf = center * CFrame.new(sx * (1.7 + j * 0.45), 0.35 + j * 0.32, 0.25) * CFrame.Angles(0, 0, sx * (0.35 + j * 0.18))
					prop({ Name = "Wing", Size = Vector3.new(1.2 - j * 0.15, 0.48, 0.2), CFrame = wcf, Color = CREAM, Material = SMOOTH }, fruit)
				end
			end
		elseif kind == "FlareCitrus" then
			local core = prop({ Name = "CitrusCore", Shape = Enum.PartType.Ball, Size = Vector3.new(2.2, 2.1, 2.2), CFrame = center, Color = hex("FF7A28"), Material = Enum.Material.Glass, Reflectance = 0.25 }, fruit)
			prop({ Name = "CitrusInner", Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 1.6, 1.6), CFrame = center, Color = hex("FFB84D"), Material = Enum.Material.Neon }, core)
			prop({ Name = "Stem", Size = Vector3.new(0.24, 0.7, 0.24), CFrame = center * CFrame.new(0, 1.25, 0), Color = hex("5E8C46") }, fruit)
			prop({ Name = "Leaf", Size = Vector3.new(1.15, 0.2, 0.58), CFrame = center * CFrame.new(0.55, 1.38, 0) * CFrame.Angles(0, 0, 0.32), Color = hex("5EC45A") }, fruit)
			for i = 0, 2 do
				local a = i * math.pi * 2 / 3
				local fp = center * CFrame.new(math.cos(a) * 1.65, -0.15 + math.sin(a * 2) * 0.45, math.sin(a) * 1.65)
				prop({ Name = "Flame", Shape = Enum.PartType.Ball, Size = Vector3.new(0.62, 0.95, 0.62), CFrame = fp, Color = hex("FF5526"), Material = Enum.Material.Neon }, fruit)
				prop({ Name = "FlameTip", Shape = Enum.PartType.Ball, Size = Vector3.new(0.36, 0.55, 0.36), CFrame = fp * CFrame.new(0, 0.35, 0), Color = hex("FFD45C"), Material = Enum.Material.Neon }, fruit)
			end
		elseif kind == "BloomPod" then
			for k = 0, 3 do
				prop({ Name = "Coil", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.22, 1.35, 1.35), CFrame = cf * CFrame.new(0, 0.95 + k * 0.46, 0) * UP, Color = hex("D8A94E"), Material = Enum.Material.Metal }, fruit)
			end
			local blossom = cf * CFrame.new(0, 3.1, 0)
			prop({ Name = "Bud", Shape = Enum.PartType.Ball, Size = Vector3.new(1.2, 1.0, 1.2), CFrame = blossom * CFrame.new(0, 0.2, 0), Color = hex("FFD25E"), Material = Enum.Material.Neon }, fruit)
			for i = 0, 5 do
				local a = i * math.pi / 3
				local pcf = blossom * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.2, -1.15) * CFrame.Angles(0.55, 0, 0)
				prop({ Name = "Petal", Size = Vector3.new(0.95, 0.28, 1.65), CFrame = pcf, Color = hex("F484AE"), Material = SMOOTH }, fruit)
				local innerCF = blossom * CFrame.Angles(0, a + math.pi / 6, 0) * CFrame.new(0, 0.45, -0.78) * CFrame.Angles(0.9, 0, 0)
				prop({ Name = "InnerPetal", Size = Vector3.new(0.75, 0.24, 1.25), CFrame = innerCF, Color = hex("FFB0CC"), Material = SMOOTH }, fruit)
			end
		elseif kind == "AnchorLash" then
			local tilt = center * CFrame.Angles(0, 0, 0.22)
			prop({ Name = "Shank", Size = Vector3.new(0.45, 2.7, 0.45), CFrame = tilt, Color = hex("49CFE0"), Material = SMOOTH }, fruit)
			prop({ Name = "Crossbar", Size = Vector3.new(1.9, 0.36, 0.36), CFrame = tilt * CFrame.new(0, 0.72, 0), Color = hex("E8C060"), Material = Enum.Material.Metal }, fruit)
			prop({ Name = "Ring", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.28, 0.9, 0.9), CFrame = tilt * CFrame.new(0, 1.62, 0) * CFrame.Angles(0, math.rad(90), 0), Color = hex("E8C060"), Material = Enum.Material.Metal }, fruit)
			for _, sx in { -1, 1 } do
				local arm = tilt * CFrame.new(sx * 0.75, -0.95, 0) * CFrame.Angles(0, 0, sx * 0.65)
				prop({ Name = "FlukeArm", Size = Vector3.new(1.45, 0.42, 0.42), CFrame = arm, Color = hex("49CFE0"), Material = SMOOTH }, fruit)
				prop({ Name = "FlukeTip", Size = Vector3.new(0.55, 0.55, 0.36), CFrame = arm * CFrame.new(sx * 0.68, 0.2, 0) * CFrame.Angles(0, 0, math.pi / 4), Color = hex("E8C060"), Material = Enum.Material.Metal }, fruit)
			end
			prop({ Name = "RopeWrap", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.32, 0.85, 0.85), CFrame = tilt * CFrame.new(0, 0.25, 0) * UP, Color = hex("E2B455"), Material = Enum.Material.Fabric }, fruit)
			prop({ Name = "RopeTail", Size = Vector3.new(0.22, 1.6, 0.22), CFrame = tilt * CFrame.new(0.75, -0.1, 0.3) * CFrame.Angles(0, 0, -0.55), Color = hex("E2B455"), Material = Enum.Material.Fabric }, fruit)
		else
			local lobes: { Vector3 } = POP_SHAPES[kind] or { Vector3.new(1.6, 1.6, 1.6) }
			for k, sz in lobes do
				local f = Instance.new("Part")
				f.Name, f.Anchored, f.CanCollide, f.CanQuery, f.CanTouch = "Lobe", true, false, false, false
				f.Size, f.Color, f.Material = sz, tint, SMOOTH
				f.CFrame = cf * CFrame.new((k - 1) * 0.9, 2.8 + sz.Y / 2, 0)
				local mesh = Instance.new("SpecialMesh")
				mesh.MeshType = Enum.MeshType.Sphere
				mesh.Parent = f
				f.Parent = fruit
			end
			prop({ Name = "Stem", Size = Vector3.new(0.22, 0.65, 0.22), CFrame = cf * CFrame.new(0, 4.4, 0), Color = hex("5E8C46") }, fruit)
		end
	end
	function FK.peelPop(at: Vector3, kind: string, parent: Instance, color: Color3?): Model
		local cf = CFrame.new(at)
		local m = model("PeelPop_" .. kind, "PeelPop", cf, parent)
		m:SetAttribute("Kind", kind)
		local c = color or (if kind == "GaleStride" then hex("48E5C2") elseif kind == "FlareCitrus" then hex("FF7A28") elseif kind == "BloomPod" then hex("F484AE") elseif kind == "AnchorLash" then hex("49CFE0") else CREAM)
		local base = variant(prop({ Name = "Pedestal", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.7, 5.4, 5.4), CFrame = cf * CFrame.new(0, 0.35, 0) * UP, Color = STONE, Material = Enum.Material.Slate }, m), "L2_StoneFace")
		prop({ Name = "RuneRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.78, 4.2, 4.2), CFrame = cf * CFrame.new(0, 0.37, 0) * UP, Color = hex("5BE7FF"), Material = Enum.Material.Neon }, m)
		prop({ Name = "RuneInner", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.82, 3.6, 3.6), CFrame = cf * CFrame.new(0, 0.38, 0) * UP, Color = hex("E8DCC7"), Material = Enum.Material.Slate }, m)
		prop({ Name = "RuneGlow", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.86, 2.0, 2.0), CFrame = cf * CFrame.new(0, 0.39, 0) * UP, Color = c, Material = Enum.Material.Neon, Transparency = 0.25 }, m)
		local fruit = Instance.new("Model")
		fruit.Name = "Fruit"
		buildSculptedPopIcon(kind, cf, c, fruit)
		fruit.WorldPivot = cf * CFrame.new(0, 3.2, 0)
		fruit.Parent = m
		local att = Instance.new("Attachment")
		att.Position = Vector3.new(0, 2.8, 0)
		att.Parent = base
		local sp = Instance.new("ParticleEmitter")
		sp.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sp.Color = ColorSequence.new(c)
		sp.LightEmission, sp.Rate, sp.Lifetime = 0.75, 5, NumberRange.new(0.7, 1.2)
		sp.Speed, sp.Size = NumberRange.new(0.6, 1.4), NumberSequence.new(0.28, 0)
		sp.Parent = att
		addSignLabel(base, POP_LABELS[kind] or string.upper(kind), c, Vector3.new(0, 5.6, 0), 36)
		return m
	end
	-- Ghost Block: a lavender see-through block (solid for everyone, Phase Fruit carriers pass through). cf = centre.
	function FK.ghostBlock(cf: CFrame, size: Vector3, parent: Instance): Model
		local m = model("GhostBlock", "GhostBlock", cf, parent)
		part({ Name = "Body", Size = size, CFrame = cf, Color = hex("B9AEEA"), Material = Enum.Material.Glass, Transparency = 0.35 }, m)
		return m
	end
	-- Cracked Crate wall: stacked old crates with coral cracks (solid; Big Zippit smashes through). cf = centre.
	function FK.breakWall(cf: CFrame, size: Vector3, parent: Instance): Model
		local m = model("CrackedCrates", "BreakWall", cf, parent)
		variant(part({ Name = "Body", Size = size, CFrame = cf, Color = PALEWOOD, Material = WOOD }, m), "L2_Planks")
		for k = -1, 1, 2 do
			prop({ Name = "Crack", Size = Vector3.new(size.X * 0.7, 0.2, size.Z + 0.1), CFrame = cf * CFrame.new(0, k * size.Y * 0.2, 0) * CFrame.Angles(0, 0, k * 0.4), Color = CORAL }, m)
		end
		return m
	end

	-- The static dress never owns collision or input. Keep animated handles separate.
	local NEON = Enum.Material.Neon
	local function trim(m, name, cf, size, color, material)
		return prop({ Name = name, CFrame = cf, Size = size, Color = color, Material = material or SMOOTH }, m)
	end
	local function timber(m, cf, size)
		return variant(trim(m, "Timber", cf, size, hex("BE8047"), WOOD), "L2_Planks")
	end
	local function origin(m, cf)
		local anchor = trim(m, "Pivot", cf, Vector3.one * 0.2, TIMBER)
		anchor.Transparency, m.PrimaryPart = 1, anchor
		return anchor
	end
	local function eyePair(m, cf, width)
		for _, side in { -1, 1 } do
			trim(m, "Eye", cf * CFrame.new(side * width * 0.18, 0, 0) * CFrame.Angles(0, 0, side * 0.13),
				Vector3.new(width * 0.09, width * 0.15, 0.22), hex("482C42"))
		end
	end
	local function handle(m, cf, radius)
		local ring = trim(m, "Ring", cf, Vector3.one * 0.25, TEAL)
		ring.Transparency = 1
		for i = 1, 16 do
			local a = i * math.pi / 8
			local b = a + math.pi / 8
			local function point(t)
				return Vector3.new(math.cos(t), math.sin(t), 0) * radius
			end
			local p = rod("Grip", cf * point(a), cf * point(b), 0.36, if i % 4 == 0 then AQUA else TEAL, ring, NEON)
			-- Attachments carry the sling arcs as Beams. A moving crane pivots its whole model.
			p:SetAttribute("GripLocal", cf:ToObjectSpace(p.CFrame))
		end
		return ring
	end

	function FK.wallRunBoard(cf, size, parent, runDir)
		if type(size) == "table" then size = Vector3.new(size[1], size[2], size[3]) end
		local m = model("WallRunBoard", "WallRun", cf, parent)
		local body = variant(part({ Name = "Body", CFrame = cf, Size = size, Color = hex("CA9057"), Material = WOOD }, m), "L2_Planks")
		m.PrimaryPart = body
		local dirSign = if runDir and runDir:Dot(cf.RightVector) < 0 then -1 else 1
		if runDir then
			m:SetAttribute("RunDir", runDir)
		end
		local dress = Kit.visual("L2_WallRunBoard", if dirSign < 0 then cf * CFrame.Angles(0, math.pi, 0) else cf, nil, m)
		if dress then body.Transparency = 1 else
			for _, sign in { -1, 1 } do
				timber(m, cf * CFrame.new(0, sign * (size.Y / 2 - 0.35), 0), Vector3.new(size.X, 0.7, size.Z + 0.22))
				for _, face in { -1, 1 } do
					trim(m, "RunBand", cf * CFrame.new(0, sign * size.Y * 0.18, face * (size.Z / 2)), Vector3.new(size.X, 0.2, 0.16), TEAL, NEON)
				end
			end
			for x = -size.X/2 + 2, size.X/2 - 1, 5 do
				for _, face in { -1, 1 } do
					for _, sign in { -1, 1 } do
						trim(m, "Chevron", cf * CFrame.new(x, sign * 0.5, face * (size.Z / 2 + 0.04)) * CFrame.Angles(0, 0, -sign * 0.75 * dirSign),
							Vector3.new(1.64, 0.38, 0.15), AQUA, NEON)
					end
				end
			end
		end
		return m
	end

	function FK.slingRing(cf, power, lift, parent)
		local m = model("SlingRing", "SlingRing", cf, parent)
		origin(m, cf)
		m:SetAttribute("AimDir", cf.LookVector)
		m:SetAttribute("Power", power or 92)
		m:SetAttribute("Lift", lift or 38)
		m:SetAttribute("ChargeTime", 0.75)
		local dress = Kit.visual("L2_SlingRing", cf, nil, m)
		local center = cf * CFrame.new(0, 3.5, 0)
		local ring = handle(m, center, 1.45)
		zone(center, Vector3.one * 9, m)
		for _, side in { -1, 1 } do
			local post = timber(m, cf * CFrame.new(side * 5, 2.65, 0), Vector3.new(0.9, 5.3, 1.1))
			post.Name = if side < 0 then "BodyL" else "BodyR"
			if dress then post.Transparency = 1 else
				trim(m, "Socket", post.CFrame * CFrame.new(0, 1.3, 0), Vector3.new(1.1, 1.2, 1.25), BRONZE, Enum.Material.Metal)
			end
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.Position, a0.Parent = Vector3.new(0, 1.3, 0), post
			a1.Position, a1.Parent = Vector3.new(side * 1.45, 0, 0), ring
			local beam = Instance.new("Beam")
			beam.Name, beam.Attachment0, beam.Attachment1 = if side < 0 then "CordL" else "CordR", a0, a1
			beam.FaceCamera, beam.Width0, beam.Width1 = true, 0.34, 0.23
			beam.Color, beam.LightEmission, beam.Parent = ColorSequence.new(CORAL), 0.35, m
		end
		return m
	end

	function FK.catchPeg(cf, rungs, spacing, parent)
		local m = model("CatchPeg", "CatchPeg", cf, parent)
		origin(m, cf)
		local count, gap = rungs or 4, spacing or 6.5
		local height = (count - 1) * gap + 5.5
		local dress = Kit.visual("L2_CatchPeg", cf, nil, m)
		if not dress then
			for _, side in { -1, 1 } do
				timber(m, cf * CFrame.new(side * 3.5, height/2, 0), Vector3.new(0.75, height, 1.2))
			end
		end
		for i = 1, count do
			local rung = cf * CFrame.new(0, 4 + (i - 1) * gap, 0)
			prop({ Name = "Rung" .. i, Shape = Enum.PartType.Cylinder, Size = Vector3.new(7.6, 0.45, 0.45), CFrame = rung,
				Color = TEAL, Material = NEON }, m)
			for _, side in { -1, 1 } do
				trim(m, "Notch", rung * CFrame.new(side * 3.45, 0, 0), Vector3.new(0.92, 0.78, 1.3), BRONZE)
			end
		end
		return m
	end

	function FK.movingGrapple(pivot, look, armLen, ropeLen, ampDeg, period, offset, parent)
		local cf = CFrame.lookAlong(pivot, look)
		local m = model("MovingGrapple", "MovingGrapple", cf, parent)
		local arm, drop = armLen or 14, ropeLen or 10
		local mast = origin(m, cf)
		mast.Size, mast.Transparency, mast.Material = Vector3.new(1.5, 3.5, 1.5), 0, WOOD
		m:SetAttribute("AmpDeg", ampDeg or 38)
		m:SetAttribute("Period", period or 5)
		m:SetAttribute("Offset", offset or 0)
		m:SetAttribute("Mode", "sweep")
		local boom = timber(m, cf * CFrame.new(0, 0, -arm/2), Vector3.new(1.15, 1, arm))
		boom.Name = "Boom"
		if Kit.visual("L2_MovingGrapple", cf, nil, m) or Kit.visual("L2_CraneArm", cf, nil, m) then
			boom.Transparency = 1
		else
			rod("Brace", pivot - Vector3.yAxis * 1.6, cf * Vector3.new(0, 0, -arm * 0.6), 0.45, BRONZE, m)
			trim(m, "Tip", cf * CFrame.new(0, 0, -arm), Vector3.new(1.45, 1.3, 1.3), CORAL)
		end
		trim(m, "Rope", cf * CFrame.new(0, -drop/2, -arm), Vector3.new(0.19, drop, 0.19), PALEWOOD)
		local ring = handle(m, cf * CFrame.new(0, -drop, -arm), 1.6)
		ring:AddTag("GrapplePoint")
		ring:SetAttribute("SwingVel", Vector3.zero)
		return m
	end

	function FK.hydroWater(cf, size, parent)
		local m = model("HydroWater", "HydroWater", cf, parent)
		local water = trim(m, "Water", cf, size, AQUA, NEON)
		water.Transparency, m.PrimaryPart = 0.36, water
		local t = Instance.new("Texture")
		t.Name, t.Face, t.Texture = "SkywaterFlow", Enum.NormalId.Top, "rbxassetid://87656556250953"
		t.Color3, t.StudsPerTileU, t.StudsPerTileV, t.Parent = hex("BFFAF0"), 12, 12, water
		water:AddTag("WaterFlow")
		Kit.visual("L2_HydroWater", cf, nil, m)
		return m
	end

	local function cushion(name, pos, color, size, parent)
		local cf = CFrame.new(pos)
		local m = model(name, name, cf, parent)
		local body = trim(m, "Body", cf, size, color)
		m.PrimaryPart = body
		Instance.new("SpecialMesh", body).MeshType = Enum.MeshType.Sphere
		if Kit.visual("L2_" .. name, cf, nil, m) then
			body.Transparency = 1
		else
			eyePair(m, cf * CFrame.new(0, -0.1, -size.Z * 0.45), size.X)
			prop({ Name = "Cushion", Shape = Enum.PartType.Cylinder, CFrame = cf * CFrame.new(0, size.Y * 0.44, 0) * UP,
				Size = Vector3.new(0.42, size.X * 0.78, size.X * 0.78), Color = TEAL, Material = NEON }, m)
			prop({ Name = "CushionRim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.28, size.X * 0.88, size.X * 0.88),
				CFrame = cf * CFrame.new(0, size.Y * 0.34, 0) * UP, Color = BRONZE, Material = Enum.Material.Metal }, m)
			if name == "PuffDrone" then
				for k = 0, 3 do
					local a = k * math.pi / 2 + math.pi / 4
					local puff = trim(m, "PuffLobe", cf * CFrame.new(math.cos(a) * size.X * 0.3, -0.2, math.sin(a) * size.Z * 0.3),
						Vector3.new(2.0, 1.4, 2.0), CREAM)
					Instance.new("SpecialMesh", puff).MeshType = Enum.MeshType.Sphere
				end
				for _, sign in { -1, 1 } do
					local fin = trim(m, "Fin", cf * CFrame.new(sign * size.X * 0.56, 0.2, 0) * CFrame.Angles(0, 0, sign * 0.45),
						Vector3.new(1.9, 0.42, 1.0), AQUA, Enum.Material.SmoothPlastic)
					Instance.new("SpecialMesh", fin).MeshType = Enum.MeshType.Sphere
				end
			else
				for _, sign in { -1, 1 } do
					local leg = trim(m, "LeafLeg", cf * CFrame.new(sign * size.X * 0.45, -size.Y * 0.28, 0) * CFrame.Angles(0, 0, -sign * 0.55),
						Vector3.new(1.4, 0.55, 0.9), hex("5E9C4A"))
					Instance.new("SpecialMesh", leg).MeshType = Enum.MeshType.Sphere
					trim(m, "Brow", cf * CFrame.new(sign * size.X * 0.19, 0.35, -size.Z * 0.43) * CFrame.Angles(0, 0, sign * 0.28),
						Vector3.new(0.82, 0.22, 0.2), hex("482C42"))
				end
				prop({ Name = "Crest", Size = Vector3.new(0.65, 0.9, 1.8), CFrame = cf * CFrame.new(0, size.Y * 0.38, 0.4) * CFrame.Angles(-0.35, 0, 0),
					Color = hex("6DB85C"), Material = Enum.Material.Grass }, m)
			end
		end
		return m
	end
	function FK.brambleHopper(a, b, speed, offset, parent)
		local m = cushion("BrambleHopper", a, CORAL, Vector3.new(3.8, 2.8, 3.5), parent)
		m:SetAttribute("PointA", a)
		m:SetAttribute("PointB", b)
		m:SetAttribute("Speed", speed or 7)
		m:SetAttribute("Offset", offset or 0)
		return m
	end
	function FK.puffDrone(pos, bobAmp, span, speed, offset, parent)
		local m = cushion("PuffDrone", pos, CREAM, Vector3.new(4.6, 2.6, 4.2), parent)
		m:SetAttribute("BobAmp", bobAmp or 1.5)
		m:SetAttribute("Span", span or 4)
		m:SetAttribute("Speed", speed or 1.6)
		m:SetAttribute("Offset", offset or 0)
		return m
	end
	function FK.slamTotem(base, rise, size, period, offset, parent)
		local cf = CFrame.new(base)
		local m = model("SlamTotem", "SlamTotem", cf, parent)
		origin(m, cf)
		m:SetAttribute("Rise", rise or 12)
		m:SetAttribute("Period", period or 5)
		m:SetAttribute("Offset", offset or 0)
		local body = part({ Name = "Body", CFrame = cf * CFrame.new(0, size.Y/2, 0), Size = size, Color = STONE,
			Material = Enum.Material.Slate, Variant = "L2_Flagstone" }, m)
		if Kit.visual("L2_SlamTotem", cf, nil, m) then body.Transparency = 1 else
			for _, y in { 0.45, size.Y - 0.65 } do
				timber(m, cf * CFrame.new(0, y, 0), Vector3.new(size.X + 0.18, 0.65, size.Z + 0.18))
			end
		end
		eyePair(m, body.CFrame * CFrame.new(0, 0, -size.Z/2), size.X)
		trim(m, "Crown", cf * CFrame.new(0, size.Y - 0.11, 0), Vector3.new(size.X + 0.28, 0.27, size.Z + 0.28), TEAL, NEON)
		return m
	end
	function FK.flareSwitch(pos, id, parent)
		local cf = CFrame.new(pos)
		local m = model("FlareSwitch", "FlareSwitch", cf, parent)
		m:SetAttribute("GateId", id)
		local bell = trim(m, "Body", cf, Vector3.new(3, 3.5, 3), BRONZE, Enum.Material.Metal)
		m.PrimaryPart = bell
		Instance.new("SpecialMesh", bell).MeshType = Enum.MeshType.Sphere
		if Kit.visual("L2_FlareSwitch", cf, nil, m) then bell.Transparency = 1 else
			trim(m, "Lanyard", cf * CFrame.new(0, 2.6, 0), Vector3.new(0.28, 2.3, 0.28), TIMBER)
			prop({ Name = "Lip", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 3.65, 3.65),
				CFrame = cf * CFrame.new(0, -1.15, 0) * UP, Color = BRONZE, Material = Enum.Material.Metal }, m)
			trim(m, "Clapper", cf * CFrame.new(0, -1.74, 0), Vector3.one * 0.78, CORAL, NEON)
		end
		trim(m, "Sun", cf * CFrame.new(0, 0, -1.51) * CFrame.Angles(0, 0, math.pi/4), Vector3.new(1.15, 1.15, 0.2), CORAL, NEON)
		return m
	end

	---------------------------------------------------------------- wave 4: Nintendo/Steam showcase mechanics
	local function encodeJson(value: any): string
		local HttpService = game:GetService("HttpService")
		local ok, encoded = pcall(function()
			return HttpService:JSONEncode(value)
		end)
		if ok and type(encoded) == "string" then
			return encoded
		end
		local items = {}
		for _, entry in value do
			table.insert(items, string.format('{"x":%g,"y":%g,"w":%g,"h":%g,"kind":"%s"}',
				entry.x or 0, entry.y or 0, entry.w or 4, entry.h or 1, tostring(entry.kind or "solid")))
		end
		return "[" .. table.concat(items, ",") .. "]"
	end

	-- Pull-Star: radiant magnetic star-chain anchor matching Lane A runtime contract.
	function FK.pullStar(pos: Vector3, opts: { [string]: any }?, parent: Instance): Model
		local o = opts or {}
		local cf = CFrame.new(pos)
		local m = model("PullStar", "PullStar", cf, parent)
		local radius = o.attractorRadius or 30
		local speed = o.pullSpeed or 72
		local exitBoost = o.exitBoost or 1.15
		m:SetAttribute("AttractorRadius", radius)
		m:SetAttribute("PullSpeed", speed)
		m:SetAttribute("ExitBoost", exitBoost)
		if o.chainId ~= nil then
			m:SetAttribute("ChainId", o.chainId)
		end
		if o.index ~= nil then
			m:SetAttribute("Index", o.index)
		end
		local tint = o.color or hex("5BE7FF")
		local gold = hex("FFD45C")
		local core = prop({ Name = "Core", Shape = Enum.PartType.Ball, Size = Vector3.new(2.6, 2.6, 2.6), CFrame = cf,
			Color = tint, Material = NEON, Transparency = 0.15 }, m)
		m.PrimaryPart = core
		prop({ Name = "Crystal", Size = Vector3.new(2.2, 2.2, 2.2), CFrame = cf * CFrame.Angles(0.65, 0.78, 0.65),
			Color = AQUA, Material = Enum.Material.Glass, Reflectance = 0.3 }, m)
		for i = 0, 4 do
			local a = i * math.pi * 2 / 5
			local tip = cf * CFrame.Angles(0, 0, a) * CFrame.new(0, 1.9, 0)
			prop({ Name = "StarTip", Size = Vector3.new(0.85, 2.0, 0.72), CFrame = tip, Color = gold, Material = Enum.Material.Metal }, m)
			prop({ Name = "StarFacet", Size = Vector3.new(0.55, 1.35, 0.85), CFrame = tip, Color = AQUA, Material = NEON, Transparency = 0.18 }, m)
		end
		prop({ Name = "HaloRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.22, 5.4, 5.4),
			CFrame = cf * CFrame.Angles(0, math.rad(90), 0), Color = hex("8BF4FF"), Material = NEON, Transparency = 0.45 }, m)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = tint, 18, 1.5, false
		light.Parent = core
		local att = Instance.new("Attachment")
		att.Parent = core
		local sp = Instance.new("ParticleEmitter")
		sp.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sp.Color = ColorSequence.new(gold, tint)
		sp.LightEmission, sp.Rate, sp.Lifetime = 0.9, 10, NumberRange.new(0.45, 0.9)
		sp.Speed, sp.SpreadAngle = NumberRange.new(1.5, 4.5), Vector2.new(180, 180)
		sp.Size = NumberSequence.new(0.45, 0)
		sp.Parent = att
		return m
	end

	-- Pull-Star Hazard: glowing coral-gold plasma beam between a and b, returning runner to returnPos on touch.
	function FK.pullStarHazard(a: Vector3, b: Vector3, returnPos: Vector3, parent: Instance): Model
		local mid = (a + b) / 2
		local len = (b - a).Magnitude
		local cf = CFrame.lookAt(mid, b)
		local m = model("PullStarHazard", "PullStarHazard", cf, parent)
		m:SetAttribute("ReturnPos", returnPos)
		local beam = part({ Name = "Beam", Shape = Enum.PartType.Cylinder, Size = Vector3.new(len, 1.3, 1.3),
			CFrame = cf * CFrame.Angles(0, math.rad(90), 0), Color = hex("FF763A"), Material = NEON,
			CanCollide = false, CanQuery = false, CanTouch = true }, m)
		beam:SetAttribute("ReturnPos", returnPos)
		m.PrimaryPart = beam
		prop({ Name = "PlasmaSheath", Shape = Enum.PartType.Cylinder, Size = Vector3.new(len, 2.3, 2.3),
			CFrame = cf * CFrame.Angles(0, math.rad(90), 0), Color = hex("FFD05E"), Material = NEON, Transparency = 0.58 }, m)
		for _, p in { a, b } do
			local pcf = CFrame.lookAt(p, mid)
			variant(prop({ Name = "Emitter", Size = Vector3.new(4.2, 4.2, 3.2), CFrame = pcf * CFrame.new(0, 0, 1.4),
				Color = STONE, Material = Enum.Material.Slate }, m), "L2_StoneFace")
			prop({ Name = "Nozzle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.4, 2.8, 2.8),
				CFrame = pcf * CFrame.new(0, 0, -0.3) * CFrame.Angles(0, math.rad(90), 0), Color = BRONZE, Material = Enum.Material.Metal }, m)
			prop({ Name = "NozzleGlow", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 2.2, 2.2),
				CFrame = pcf * CFrame.new(0, 0, -1.0) * CFrame.Angles(0, math.rad(90), 0), Color = hex("FF9240"), Material = NEON }, m)
		end
		return m
	end

	-- Interactive Tutorial Signpost matching v2_04 visual language and TutorialSign.luau runtime contract.
	-- Floating prompt/modal is owned solely by TutorialSign.luau (no duplicate PopLabel BillboardGui).
	function FK.tutorialSign(cf: CFrame, topic: string, title: string, caption: string, icon: string, parent: Instance): Model
		local m = model("TutorialSign_" .. topic, "TutorialSign", cf, parent)
		m:SetAttribute("Topic", topic)
		m:SetAttribute("Title", title)
		m:SetAttribute("Caption", caption)
		m:SetAttribute("Icon", icon)
		local anchor = part({ Name = "Body", Size = Vector3.new(4.2, 6.2, 1.4), CFrame = cf * CFrame.new(0, 3.1, 0),
			Transparency = 1, CanCollide = false, CanQuery = true, CanTouch = true }, m)
		m.PrimaryPart = anchor
		variant(prop({ Name = "StoneBase", Size = Vector3.new(3.0, 0.85, 2.2), CFrame = cf * CFrame.new(0, 0.425, 0),
			Color = STONE, Material = Enum.Material.Slate }, m), "L2_StoneFace")
		variant(prop({ Name = "Post", Size = Vector3.new(0.85, 4.9, 0.85), CFrame = cf * CFrame.new(0, 2.6, 0),
			Color = hex("8C5630"), Material = WOOD }, m), "L2_Planks")
		variant(prop({ Name = "Board", Size = Vector3.new(4.6, 2.45, 0.55), CFrame = cf * CFrame.new(0, 3.85, 0),
			Color = hex("AD6B3B"), Material = WOOD }, m), "L2_Planks")
		prop({ Name = "Crest", Size = Vector3.new(1.5, 1.4, 0.25), CFrame = cf * CFrame.new(0, 3.85, -0.35),
			Color = hex("D8A94E"), Material = Enum.Material.Metal }, m)
		prop({ Name = "Crystal", Size = Vector3.new(0.75, 0.95, 0.75), CFrame = cf * CFrame.new(0, 5.75, 0) * CFrame.Angles(0.55, 0.78, 0.55),
			Color = hex("5BE7FF"), Material = NEON }, m)
		prop({ Name = "HaloRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.14, 2.3, 2.3),
			CFrame = cf * CFrame.new(0, 6.25, 0) * UP, Color = AQUA, Material = NEON, Transparency = 0.35 }, m)
		return m
	end

	-- Tilting giant bookshelf plank (tag "TrickShelf") matching Lane 2 TrickShelf.luau runtime contract.
	-- cf = plank centre with LookVector pointing outward into the room from the bookcase wall.
	function FK.trickShelf(cf: CFrame, size: Vector3, opts: { [string]: any }?, parent: Instance): Model
		local o = opts or {}
		local m = model(o.name or "TrickShelf", "TrickShelf", cf, parent)
		m:SetAttribute("TiltDeg", o.tiltDeg or 38)
		m:SetAttribute("WarnTime", o.warnTime or 0.45)
		m:SetAttribute("TipTime", o.tipTime or 0.35)
		m:SetAttribute("HoldTime", o.holdTime or 1.2)
		m:SetAttribute("ResetTime", o.resetTime or 1.6)
		m:SetAttribute("LaunchBonus", o.launchBonus or 34)

		local board = variant(part({
			Name = "Board",
			Size = size,
			CFrame = cf,
			Color = o.color or hex("7A4528"),
			Material = WOOD,
			CanCollide = true,
		}, m), "L2_Planks")
		m.PrimaryPart = board

		-- Brass edge trim and subtle coral tell stripe along the front lip
		prop({ Name = "BrassTrim", Size = Vector3.new(size.X + 0.16, 0.36, 0.32),
			CFrame = cf * CFrame.new(0, -size.Y * 0.18, -size.Z / 2 - 0.08),
			Color = hex("C99342"), Material = Enum.Material.Metal }, m)
		prop({ Name = "TipTell", Size = Vector3.new(size.X - 0.4, 0.14, 0.55),
			CFrame = cf * CFrame.new(0, size.Y / 2 + 0.05, -size.Z / 2 + 0.42),
			Color = CORAL, Material = SMOOTH }, m)

		-- Crooked brass wall brackets mounted beneath the plank
		for _, sx in { -1, 1 } do
			local bx = sx * (size.X * 0.34)
			local tilt = sx * math.rad(if sx < 0 then 9 else -13)
			local bcf = cf * CFrame.new(bx, -size.Y / 2 - 1.1, size.Z * 0.18) * CFrame.Angles(0, 0, tilt)
			variant(prop({ Name = "BracketPlate", Size = Vector3.new(0.75, 2.4, 0.4),
				CFrame = cf * CFrame.new(bx, -size.Y / 2 - 1.2, size.Z / 2 - 0.15),
				Color = BRONZE, Material = Enum.Material.Metal }, m), "L2_Bronze")
			variant(prop({ Name = "BracketArm", Size = Vector3.new(0.6, 0.55, size.Z * 0.72),
				CFrame = bcf * CFrame.new(0, 0.7, -size.Z * 0.14),
				Color = hex("B9803F"), Material = Enum.Material.Metal }, m), "L2_Bronze")
			variant(prop({ Name = "BracketStrut", Size = Vector3.new(0.45, 2.2, 0.45),
				CFrame = bcf * CFrame.Angles(math.rad(-42), 0, 0),
				Color = hex("9C6830"), Material = Enum.Material.Metal }, m), "L2_Bronze")
		end

		-- 3-4 colorful angled giant hardcover SlideBook props resting atop the plank
		local bookPalette = {
			{ cover = "C94A3E", spine = "9E3228", band = "E8C060" },
			{ cover = "2E6F9E", spine = "1E4E72", band = "F4E6CC" },
			{ cover = "3D8E5A", spine = "29633E", band = "E8C060" },
			{ cover = "8E56A8", spine = "64397A", band = "FFD88A" },
		}
		local bookCount = o.bookCount or 4
		for i = 1, bookCount do
			local pal = bookPalette[(i - 1) % #bookPalette + 1]
			local frac = if bookCount > 1 then (i - 1) / (bookCount - 1) - 0.5 else 0
			local bx = frac * (size.X * 0.72)
			local bh = 2.6 + (i % 3) * 0.9
			local bw = 1.4 + (i % 2) * 0.45
			local bd = size.Z * 0.62
			local lean = math.rad((i % 2 == 0 and 1 or -1) * (10 + i * 3))
			local yaw = math.rad((i % 3 - 1) * 8)
			local bkCF = cf * CFrame.new(bx, size.Y / 2 + bh / 2 - 0.1, size.Z * 0.12) * CFrame.Angles(0, yaw, lean)
			local bk = prop({ Name = "SlideBook", Size = Vector3.new(bw, bh, bd), CFrame = bkCF,
				Color = hex(pal.cover), Material = Enum.Material.Fabric }, m)
			prop({ Name = "BookSpine", Size = Vector3.new(bw + 0.08, bh + 0.08, 0.35),
				CFrame = bkCF * CFrame.new(0, 0, -bd / 2 + 0.06), Color = hex(pal.spine), Material = Enum.Material.Fabric }, bk)
			prop({ Name = "BookPages", Size = Vector3.new(bw - 0.28, bh - 0.28, bd - 0.34),
				CFrame = bkCF * CFrame.new(0, 0, 0.12), Color = hex("F5ECD7"), Material = SMOOTH }, bk)
			prop({ Name = "BookBand", Size = Vector3.new(bw + 0.12, 0.24, 0.38),
				CFrame = bkCF * CFrame.new(0, bh * 0.26, -bd / 2 + 0.06), Color = hex(pal.band), Material = Enum.Material.Metal }, bk)
		end

		return m
	end

	-- Diegetic plush throw pillow bounce (tag "BouncePad") for cozy toy-scale beds/floors.
	function FK.pillowBounce(top: Vector3, size: Vector3, power: number, parent: Instance, color: Color3?): BasePart
		local h = math.max(2, size.Y)
		local cf = CFrame.new(top - Vector3.new(0, h / 2, 0))
		local hit = part({
			Name = "BouncePad",
			Size = Vector3.new(size.X, h, size.Z),
			CFrame = cf,
			Transparency = 1,
			CanCollide = true,
		}, parent)
		hit:SetAttribute("Power", power)
		hit:SetAttribute("BounceStyle", "Trampoline")
		CollectionService:AddTag(hit, "BouncePad")
		local body = prop({
			Name = "PlushPillow",
			Size = Vector3.new(size.X * 1.06, h * 1.15, size.Z * 1.06),
			CFrame = cf,
			Color = color or hex("FFF0D8"),
			Material = Enum.Material.Fabric,
		}, hit)
		Instance.new("SpecialMesh", body).MeshType = Enum.MeshType.Sphere
		local piping = prop({
			Name = "Piping",
			Size = Vector3.new(size.X * 0.94, h * 0.32, size.Z * 0.94),
			CFrame = cf * CFrame.new(0, 0.05, 0),
			Color = CORAL,
			Material = Enum.Material.Fabric,
		}, hit)
		Instance.new("SpecialMesh", piping).MeshType = Enum.MeshType.Sphere
		prop({
			Name = "ButtonTuft",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.45, 1.4, 1.4),
			CFrame = cf * CFrame.new(0, h * 0.42, 0) * UP,
			Color = TEAL,
			Material = SMOOTH,
		}, hit)
		return hit
	end

	-- Little planet you can run all the way round. The map places the mesh; this is its gravity and its solid ball.
	function FK.planet(center: Vector3, radius: number, reach: number, parent: Instance): Model
		local m = model("Planet", "GravityField", CFrame.new(center), parent)
		for k, v in { Kind = "Planet", Center = center, Radius = radius, Reach = reach } do m:SetAttribute(k, v) end
		part({ Name = "Body", Shape = Enum.PartType.Ball, Size = Vector3.one * radius * 2, CFrame = CFrame.new(center), Transparency = 1, CastShadow = false }, m)
		return m
	end

	-- The inside of a giant curve: run up it, over, and upside down. See FeatureLib/GravityField for the angle convention.
	function FK.gravityLoop(frame: CFrame, radius: number, halfWidth: number, fromDeg: number, toDeg: number, reach: number, parent: Instance): Model
		local m = model("GravityLoop", "GravityField", frame, parent)
		for k, v in { Kind = "Loop", Frame = frame, Radius = radius, HalfWidth = halfWidth, FromDeg = fromDeg, ToDeg = toDeg, Reach = reach } do m:SetAttribute(k, v) end
		local n = math.ceil((toDeg - fromDeg) / 5)
		local st = math.rad(toDeg - fromDeg) / n
		local chord = 2 * radius * math.tan(st / 2) + 0.15
		for i = 1, n do
			local a = math.rad(fromDeg) + (i - 0.5) * st
			part({ Name = "Body", Size = Vector3.new(halfWidth * 2, 3, chord), CFrame = frame * CFrame.Angles(a, 0, 0) * CFrame.new(0, -radius - 1.5, 0), Transparency = 1, CastShadow = false }, m)
		end
		return m
	end

	-- One-way glass warp tube along pts (first point = the mouth you drop into). opts: speed, exit (launch velocity), color.
	function FK.tube(pts: { Vector3 }, parent: Instance, opts: { [string]: any }?): Model
		local o = opts or {}
		local m = model("Tube", "Tube", CFrame.new(pts[1]), parent)
		m:SetAttribute("Speed", o.speed or 60)
		m:SetAttribute("Exit", o.exit or Vector3.new(0, 40, 0))
		local line = part({ Name = "TrackLine", Size = Vector3.one, CFrame = CFrame.new(pts[1]), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false }, m)
		for i, p in pts do
			local a = Instance.new("Attachment")
			a.Name, a.Parent = "P" .. i, line
			a.WorldPosition = p
			if i > 1 then
				local q = pts[i - 1]
				part({ Name = "Wall", Shape = Enum.PartType.Cylinder, Size = Vector3.new((p - q).Magnitude + 0.5, 9.2, 9.2), CFrame = CFrame.lookAt((p + q) / 2, p) * CFrame.Angles(0, math.rad(90), 0),
					Color = o.color or hex("BDF3FF"), Material = Enum.Material.Glass, Transparency = 0.72, CastShadow = false }, m)
			end
		end
		return m
	end

	-- 2D stage: writes what FeatureLib/Stage2D needs. The map builds every visible piece itself, in the plane frame * CFrame.new(x, y, -3).
	function FK.stage2d(spec: { [string]: any }, parent: Instance): Model
		local m = model(spec.name, "Stage2D", spec.cf, parent)
		for _, e in spec.items do
			if e.move then e.move = { e.move.dx or 0, e.move.dy or 0, e.move.period, e.move.phase or 0 } end
		end
		for k, v in { Frame = spec.cf, Size = spec.size, Entry = spec.entry, Exit = spec.exit, EntryMouth = spec.entryMouth, ExitMouth = spec.exitMouth, ExitFling = spec.exitFling, Banana = spec.banana,
			Mode = spec.mode, Wrap = spec.wrap, View = spec.view, Fov = spec.fov, Mini = spec.mini, Door = spec.door,
			Items = game:GetService("HttpService"):JSONEncode(spec.items) } do m:SetAttribute(k, v) end
		return m
	end

	---------------------------------------------------------------- things to do (2026-12-18): break it, solve it, dive into it
	-- Something breakable: hang the pieces on the returned model, then FK.smashReady(m). opts: light, sound ("wood" | "cups" | "brick" | "pot"), wet
	function FK.smash(name: string, cf: CFrame, parent: Instance, opts: { [string]: any }?): Model
		local m = model(name, "Smash", cf, parent)
		for k, v in opts or {} do m:SetAttribute(k, v) end
		return m
	end
	-- Puzzle guarding a banana. attrs: see FeatureLib/Puzzle. keys = { { cf, size, n?, color? } }; returns the model and its key parts.
	function FK.puzzle(name: string, cf: CFrame, attrs: { [string]: any }, keys: { { [string]: any } }, parent: Instance): (Model, { BasePart })
		local m = model(name, "Puzzle", cf, parent)
		for k, v in attrs do m:SetAttribute(k, v) end
		local out = {}
		for i, k in keys do
			local p = part({ Name = "Key" .. i, CFrame = k.cf, Size = k.size, Color = k.color or hex("FFE27A"), Material = Enum.Material.SmoothPlastic, Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }, m)
			p:SetAttribute("N", k.n or i)
			table.insert(out, p)
		end
		return m, out
	end
	local function airBubbles(m: Model, air: { Vector3 })
		for i, p in air do
			local b = part({ Name = "Air" .. i, Shape = Enum.PartType.Ball, Size = Vector3.one * 3.4, CFrame = CFrame.new(p), Color = hex("E6FCFF"), Material = Enum.Material.Glass, Transparency = 0.45, Reflectance = 0.15, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }, m)
			local e = Instance.new("ParticleEmitter") -- a string of small ones gives the spot away
			e.Texture, e.Rate, e.Lifetime, e.Speed, e.SpreadAngle = "rbxasset://textures/particles/sparkles_main.dds", 5, NumberRange.new(1.4, 2.2), NumberRange.new(3, 5), Vector2.new(8, 8)
			e.Size, e.Color, e.Transparency, e.Parent = NumberSequence.new(0.35, 0.7), ColorSequence.new(hex("E6FCFF")), NumberSequence.new(0.3, 1), b
		end
	end
	-- Water to dive into: cf = centre of the box, its top face the surface. look = false: the map draws the water itself.
	function FK.diveBox(cf: CFrame, size: Vector3, parent: Instance, air: { Vector3 }, look: boolean?): Model
		local m = model("DiveWater", "DiveWater", cf, parent)
		for k, v in { Kind = "Box", Frame = cf, Size = size } do m:SetAttribute(k, v) end
		if look ~= false then part({ Name = "Water", Size = size, CFrame = cf, Color = hex("5FD3EC"), Material = Enum.Material.Glass, Transparency = 0.6, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }, m) end
		airBubbles(m, air)
		return m
	end
	function FK.diveBall(center: Vector3, radius: number, parent: Instance, air: { Vector3 }): Model
		local m = model("DiveDrop", "DiveWater", CFrame.new(center), parent)
		for k, v in { Kind = "Ball", Center = center, Radius = radius } do m:SetAttribute(k, v) end
		part({ Name = "Water", Shape = Enum.PartType.Ball, Size = Vector3.one * radius * 2, CFrame = CFrame.new(center), Color = hex("3FC4FF"), Material = Enum.Material.Glass, Transparency = 0.5, Reflectance = 0.04, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }, m)
		airBubbles(m, air)
		return m
	end
	-- kind = a fish in ReplicatedStorage.Assets.Fish; cf / size = where they live
	function FK.fish(kind: string, count: number, cf: CFrame, size: Vector3, parent: Instance, scale: number?, speed: number?): BasePart
		local z = part({ Name = "FishSchool", CFrame = cf, Size = size, Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }, parent)
		for k, v in { Fish = kind, Count = count, Scale = scale or 1, Speed = speed or 5 } do z:SetAttribute(k, v) end
		game:GetService("CollectionService"):AddTag(z, "FishSchool")
		return z
	end
	function FK.chomper(a: Vector3, b: Vector3, height: number, period: number, phase: number, parent: Instance): Model
		local m = model("Chomper", "Chomper", CFrame.new((a + b) / 2), parent)
		for k, v in { A = a, B = b, Height = height, Period = period, Phase = phase } do m:SetAttribute(k, v) end
		part({ Name = "Pivot", Size = Vector3.one, CFrame = CFrame.new((a + b) / 2), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }, m)
		return m
	end
	-- sunlight coming down through water from a (surface) to b (floor)
	function FK.shaft(a: Vector3, b: Vector3, w0: number, w1: number, parent: Instance)
		local p = part({ Name = "Shaft", Size = Vector3.one, CFrame = CFrame.new(a), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }, parent)
		local a0, a1, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		a0.Parent, a1.Parent = p, p
		a1.WorldPosition = b
		beam.Attachment0, beam.Attachment1, beam.Width0, beam.Width1, beam.FaceCamera = a0, a1, w0, w1, true
		beam.Texture, beam.TextureMode = "rbxassetid://121259258441609", Enum.TextureMode.Stretch -- soft at both sides (src/art/doodles.py)
		beam.Color, beam.LightEmission, beam.LightInfluence, beam.Transparency = ColorSequence.new(hex("DFFBFF")), 0.6, 0, NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(0.6, 0.75), NumberSequenceKeypoint.new(1, 1) })
		beam.Segments, beam.Parent = 4, p
	end

	return FK
end
