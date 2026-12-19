-- BiomeDress: gives a set's rep maps their biome look in one run (docs/art-revamp2/biomes.md, biome-kit-notes.md).
-- Run in Studio Edit after the map is built (every rebuild recreates the map: build, then dress). Re-runnable.
--   return loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/tools/maps/BiomeDress.luau?t=" .. os.clock()))()
-- Argument: a map Instance or a map name (one map), or nothing = every workspace.Maps child named S<n>R<nn>.
-- Biome = map attribute Biome (a key of Biomes.luau), else Biomes.Order[Set attribute]. Sets attributes Biome + LightingPreset.
-- Rules kept here (same as KiteRunDress):
--   * collision never changes: parts keep CFrame / Size / CanCollide; only Material / MaterialVariant / Color / Transparency
--     change. A collision hash is taken before and after and must match (asserted).
--   * everything new goes into ONE folder <map>.Dress (destroyed and rebuilt each run): non-colliding, no query, no touch.
--   * the gameplay colour code is frozen: parts that carry it (teal / coral / gold / bounce / grab), tagged gameplay parts and
--     anything inside a tagged model, kick walls, Start / Finish, bananas, checkpoints are never restyled.
--   * kit meshes come from ReplicatedStorage.Assets; a missing one is skipped and named in the summary (never an error).
local arg = ...
local Http = game:GetService("HttpService")
local CS = game:GetService("CollectionService")
local Assets = game:GetService("ReplicatedStorage"):WaitForChild("Assets")
local BASE = "http://127.0.0.1:34873/"
local Biomes = (loadstring(Http:GetAsync(BASE .. "tools/maps/Biomes.luau?t=" .. os.clock()), "=Biomes") :: any)()
local krSource = Http:GetAsync(BASE .. "tools/maps/KiteRunDress.luau?t=" .. os.clock()) -- run with a root = dressFeatures only
local hex = Color3.fromHex
local Y = Vector3.yAxis
local SKYWATER_FLOW = "rbxassetid://87656556250953"

-- the frozen gameplay colours (KiteRunDress KEEP) + kick cream is protected by name, not colour (cream is also cloth)
local KEEP = { hex("2FB8A6"), hex("F2785C"), hex("FFC83D"), hex("FFD23F"), hex("2B6BE6"), hex("5BE7FF"), hex("3FE0FF") }
local function near(c: Color3, list: { Color3 }): boolean
	for _, k in list do
		if math.abs(c.R - k.R) + math.abs(c.G - k.G) + math.abs(c.B - k.B) < 0.25 then
			return true
		end
	end
	return false
end
local PROTECT_NAME = { WallJump = true, Band = true, FramePost = true, FrameRail = true, WallBase = true, WallCap = true, StickyWall = true,
	Start = true, Finish = true, Checkpoint = true }
local SKIP_FOLDER = { Bananas = true, GoldenBananas = true, Checkpoints = true, Link = true, Dress = true, Decor = true }

---------------------------------------------------------------- role inference (table in biome-kit-notes.md)
local function roleOf(p: BasePart): string
	local r = p:GetAttribute("Role")
	if typeof(r) == "string" then
		return r
	end
	local d = p:GetAttribute("Dress") -- CourseKit marks its decks and houses
	if d == "Deck" then
		return "Deck"
	elseif d == "House" then
		return "Block"
	end
	local n = p.Name
	if n == "RoofSlab" or n:find("Roof") then
		return "Roof"
	elseif n:find("Water") or n == "Basin" or p.Material == Enum.Material.Water then
		return "Water"
	elseif n == "Pier" or n:find("Post") or n:find("Beam") or n:find("Column") then
		return "Pier"
	elseif n == "Street" or n:find("Ground") or n:find("Floor") or n:find("Slab") then
		return "Ground"
	elseif n:find("Rock") or n:find("Cliff") or n:find("Boulder") then
		return "Rock"
	elseif n:find("Sail") or n:find("Cloth") or n:find("Awning") or n:find("Canvas") then
		return "Cloth"
	elseif n:find("Rim") or n:find("Kerb") or n:find("Edge") or n:find("Coping") then
		return "Rim"
	elseif n:find("Wall") then
		return "Wall"
	elseif n:match("^D%d") or n:find("Deck") or n:find("Plank") or n:find("Bridge") then
		return "Deck"
	end
	return "Block"
end

local function protected(p: BasePart, map: Instance): boolean
	if PROTECT_NAME[p.Name] or p:IsA("MeshPart") or p.Transparency >= 1 then
		return true
	end
	local a: Instance? = p
	while a and a ~= map do
		-- Layered courses mark their architecture NoWallJump too. Keep the tag and
		-- only trim opaque decks and bastions wide enough for the edge meshes.
		local tags = CS:GetTags(a)
		local structure = a == p and #tags == 1 and tags[1] == "NoWallJump"
			and p.Transparency == 0 and math.min(p.Size.X, p.Size.Z) >= 8
			and (p:GetAttribute("Role") == "Deck" or p.Name == "Bastion")
		if SKIP_FOLDER[a.Name] or PROTECT_NAME[a.Name] or (#tags > 0 and not structure) then
			return true
		end
		a = a.Parent
	end
	return false
end

---------------------------------------------------------------- collision hash (positions / sizes / CanCollide of every collider)
local function collisionHash(map: Instance): (number, number)
	local sum, n = 0, 0
	for _, d in map:GetDescendants() do
		if d:IsA("BasePart") and d.CanCollide then
			local p, s = d.Position, d.Size
			local row = string.format("%s|%d|%d|%d|%d|%d|%d", d.Name, math.round(p.X * 100), math.round(p.Y * 100), math.round(p.Z * 100),
				math.round(s.X * 100), math.round(s.Y * 100), math.round(s.Z * 100))
			local h = 0
			for i = 1, #row do
				h = (h * 131 + string.byte(row, i)) % 1000000007
			end
			sum = (sum + h) % 1000000007
			n += 1
		end
	end
	return sum, n
end

---------------------------------------------------------------- per-map dressing
local function dressMap(map: Model): string
	local key = map:GetAttribute("Biome")
	if typeof(key) ~= "string" or not (Biomes :: any)[key] then
		key = Biomes.Order[map:GetAttribute("Set") or 1] or "Peelhaven"
	end
	local B = (Biomes :: any)[key]
	local P = Biomes.Peelhaven
	map:SetAttribute("Biome", key)
	map:SetAttribute("LightingPreset", B.preset)
	local hash0, n0 = collisionHash(map)

	local old = map:FindFirstChild("Dress")
	if old then
		old:Destroy()
	end
	local Dress = Instance.new("Folder")
	Dress.Name = "Dress"
	local counts: { [string]: number } = {}
	local missing: { [string]: boolean } = {}
	local function count(k: string)
		counts[k] = (counts[k] or 0) + 1
	end
	local lights, LIGHT_MAX = 0, 24

	-- kit meshes are baked for Peelhaven: MeshPart.Color multiplies, so tint = biome colour / Peelhaven colour of the role
	local function tint(role: string): Color3
		local a, b = B.roles[role].color, P.roles[role].color
		return Color3.new(math.min(1, a.R / math.max(b.R, 0.05)), math.min(1, a.G / math.max(b.G, 0.05)), math.min(1, a.B / math.max(b.B, 0.05)))
	end
	local function put(name: string, cf: CFrame, s: number?, color: Color3?): Model?
		local src = Assets:FindFirstChild(name)
		if not (src and src:IsA("Model")) then
			missing[name] = true
			return nil
		end
		local m = src:Clone()
		if s and s ~= 1 then
			m:ScaleTo(m:GetScale() * s)
		end
		for _, q in m:GetDescendants() do
			if q:IsA("BasePart") then
				q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch = true, false, false, false
				if color and q.Material ~= Enum.Material.Neon then
					q.Color = color
				end
			end
		end
		m:PivotTo(cf)
		m.Parent = Dress
		count(name)
		return m
	end
	local function slab(name: string, cf: CFrame, size: Vector3, variant: string, base: Enum.Material, color: Color3, shape: Enum.PartType?): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		if shape then
			p.Shape = shape
		end
		p.Size, p.CFrame = size, cf
		p.Material, p.MaterialVariant, p.Color = base, variant, color
		p.Parent = Dress
		count("Part:" .. name)
		return p
	end
	local function roleSlab(name: string, cf: CFrame, size: Vector3, role: string, shape: Enum.PartType?): Part
		local st = B.roles[role]
		return slab(name, cf, size, st.variant, st.base, st.color, shape)
	end
	local function light(parent: Instance, color: Color3, range: number): boolean
		if lights >= LIGHT_MAX then
			return false
		end
		lights += 1
		local l = Instance.new("PointLight")
		l.Color, l.Brightness, l.Range, l.Shadows = color, 1.4, range, false
		l.Parent = parent
		return true
	end
	local function rod(name: string, a: Vector3, b: Vector3, w: number, role: string)
		roleSlab(name, CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0), Vector3.new((b - a).Magnitude, w, w), role, Enum.PartType.Cylinder)
	end

	-- Keep the covered halls readable, including the landing beneath the first arch.
	if map:GetAttribute("MapKind") == "SetMap" then
		local start = map:FindFirstChild("Start") :: BasePart
		local lamp = if key == "Stormkeep" then hex("FFBA78") elseif key == "Frostpeel" then hex("85FFE4") else hex("FFACEE")
		for floor = 0, 3 do
			for _, x in { -105, -42, -11, 11, 42, 105 } do
				local at = start.Position + Vector3.new(x, floor * 60 + 13, -17)
				local pod = put("L2_HangingPod", CFrame.new(at), 0.8)
				if pod then
					rod("LampChain", at, at + Y * 21, 0.21, "Pier")
					local glow = pod:FindFirstChild("L2_HangingPod__Glow")
					if glow and glow:IsA("BasePart") then
						glow.Color = lamp
						light(glow, lamp, 36)
					end
				end
			end
			task.wait()
		end
	end

	-- collidable geometry used to keep trims off other parts
	local ov = OverlapParams.new()
	ov.FilterType = Enum.RaycastFilterType.Exclude
	ov.FilterDescendantsInstances = { Dress }
	local function blocked(cf: CFrame, size: Vector3, self: Instance): boolean
		for _, q in workspace:GetPartBoundsInBox(cf, size, ov) do
			if q ~= self and q:IsDescendantOf(map) and q.CanCollide and q.Transparency < 0.5 then
				return true
			end
		end
		return false
	end

	-- the four top edges of a box part, walking with the part on the left (KiteRunDress walls(p, true)): local +Z = outward
	type Edge = { o: Vector3, dir: Vector3, out: Vector3, L: number }
	local function edges(p: BasePart): { Edge }
		local cf, sz = p.CFrame, p.Size
		local function c(sx: number, sz2: number): Vector3
			return cf * Vector3.new(sx * sz.X / 2, sz.Y / 2, sz2 * sz.Z / 2)
		end
		local R, Bk = cf.RightVector, -cf.LookVector
		return {
			{ o = c(-1, 1), dir = R, out = Bk, L = sz.X },
			{ o = c(1, 1), dir = -Bk, out = R, L = sz.Z },
			{ o = c(1, -1), dir = -R, out = -Bk, L = sz.X },
			{ o = c(-1, -1), dir = Bk, out = -R, L = sz.Z },
		}
	end
	local function EF(e: Edge, s: number, y: number): CFrame
		return CFrame.fromMatrix(e.o + e.dir * s + Vector3.new(0, y, 0), e.dir, Y)
	end
	local function top(p: BasePart): number
		return p.Position.Y + p.Size.Y / 2
	end

	-- 1. style collidable parts by role; collect them for the trims
	local byRole: { [string]: { BasePart } } = {}
	local NONE: { BasePart } = {}
	local function list(r: string): { BasePart }
		return byRole[r] or NONE
	end
	local styled: { [string]: number } = {}
	for _, d in map:GetDescendants() do
		if not (d:IsA("BasePart") and (d.CanCollide or d.Name == "RoofSlab")) then
			continue
		end
		local role = roleOf(d)
		if role == "Kick" then
			continue -- kick blocks are gameplay code: left exactly as built
		end
		if protected(d, map) or (role ~= "Water" and (d.Material == Enum.Material.Neon or near(d.Color, KEEP))) then
			continue
		end
		if role == "Water" then
			-- Kite Run skywater recipe tinted with the biome's water: Neon + the scrolling flow texture on a skin slab in Dress
			d.Material, d.MaterialVariant, d.Color = Enum.Material.Neon, "", B.water
			local skin = slab("WaterSkin", d.CFrame * CFrame.new(0, d.Size.Y / 2 + 0.03, 0), Vector3.new(d.Size.X, 0.05, d.Size.Z), "", Enum.Material.Neon, B.water)
			skin.Transparency = 0.2
			local t = Instance.new("Texture")
			t.Name, t.Face, t.Texture = "SkywaterFlow", Enum.NormalId.Top, SKYWATER_FLOW
			t.Color3, t.StudsPerTileU, t.StudsPerTileV = hex("BFFAF0"), 12, 12
			t.Parent = skin
			CS:AddTag(skin, "WaterFlow")
		else
			local st = B.roles[role] or B.roles.Block
			d.Material, d.MaterialVariant, d.Color = st.base, st.variant, st.color -- (ice Reflectance 0.15 of biomes.md: not a dresser property)
		end
		styled[role] = (styled[role] or 0) + 1
		byRole[role] = byRole[role] or {}
		table.insert(byRole[role], d)
	end
	local decks, blocks = byRole.Deck or NONE, {}
	for _, r in { "Block", "Wall" } do
		for _, p in list(r) do
			table.insert(blocks, p)
		end
	end
	local piers = byRole.Pier or NONE

	-- 2. trims: deck edge beams + scroll ends, pier capitals; coping (+ quoins) on block tops
	local weave = key == "Flickerweave"
	for _, p in decks do
		if weave then
			break -- the loom has no timber: woven patches get stitched borders instead (scatter below)
		end
		for wi, e in edges(p) do
			-- 12-stud beams spaced so neighbours overlap rather than gap (a short edge gets one beam, centred)
			local n = math.ceil(e.L / 12)
			local step = if n > 1 then (e.L - 12) / (n - 1) else 0
			for i = 0, n - 1 do
				local cf = EF(e, if n > 1 then i * step else (e.L - 12) / 2, 0)
				if not blocked(cf * CFrame.new(6, -1.2, 0.8), Vector3.new(11.6, 2, 1.2), p) then
					put("L2_KR_DeckEdge_12", cf, 1, tint("Deck"))
				end
			end
			if wi % 2 == 1 then
				put("L2_KR_DeckScroll", EF(e, e.L, 0), 1, tint("Deck"))
				put("L2_KR_DeckScroll", EF(e, 0, 0) * CFrame.new(0, 0, 1) * CFrame.Angles(0, math.pi, 0), 1, tint("Deck"))
			end
		end
	end
	for _, pr in piers do
		-- capital where the pier meets a deck underside (the deck whose box covers the pier top)
		local pt = top(pr)
		for _, dk in decks do
			local rel = dk.CFrame:PointToObjectSpace(pr.Position)
			if math.abs(rel.X) < dk.Size.X / 2 and math.abs(rel.Z) < dk.Size.Z / 2 and math.abs((dk.Position.Y - dk.Size.Y / 2) - pt) < 0.6 then
				local s = math.clamp(math.min(dk.Size.X, dk.Size.Z) / 11, 0.6, 1.4)
				put("L2_KR_PierCapital_5", CFrame.new(pr.Position.X, pt, pr.Position.Z) * dk.CFrame.Rotation, s, tint("Pier"))
				break
			end
		end
	end
	local quoins = key == "Peelhaven" or key == "Stormkeep" or key == "Dunewake"
	for _, p in blocks do
		if weave then
			break
		end
		local t = top(p) + (if p:FindFirstChild("RoofSlab") then 0.25 else 0.05)
		for _, e in edges(p) do
			local runL = e.L - 2.4
			if runL > 1 then
				local n = math.ceil(runL / 12)
				local step = if n > 1 then (runL - 12) / (n - 1) else 0
				for k = 0, n - 1 do
					local s = 1.2 + (if n > 1 then k * step else (runL - 12) / 2)
					put("L2_KR_Coping_12", EF(e, s, t - e.o.Y), 1, tint("Rim"))
					if key == "Stormkeep" then -- notched battlement: merlons on the coping every 3 studs
						for m = 1.5, math.min(12, e.L - s - 1.5), 3 do
							roleSlab("Merlon", EF(e, s + m, t - e.o.Y + 0.7) * CFrame.new(0, 0, 0.4), Vector3.new(1.4, 1.4, 1.2), "Rim")
						end
					end
				end
			end
			put("L2_KR_Coping_Corner", EF(e, e.L, t - e.o.Y), 1, tint("Rim"))
			if quoins and p.Size.Y >= 10 then
				local yb = t - 1.44 - 11.93
				local bot = p.Position.Y - p.Size.Y / 2
				while yb + 11.93 > bot + 0.5 do
					put("L2_KR_Quoin_12", EF(e, e.L, yb - e.o.Y), 1, tint("Block"))
					yb -= 12
				end
			end
		end
	end

	-- 3. biome scatter (one line per rule with its reason in biome-kit-notes.md)
	local tops: { BasePart } = {}
	for _, r in { "Block", "Wall", "Rock", "Ground", "Roof" } do
		for _, p in list(r) do
			if p.Name ~= "RoofSlab" then -- the house top under it gets the skin
				table.insert(tops, p)
			end
		end
	end
	local function topSkin(p: BasePart, name: string, variant: string, base: Enum.Material, color: Color3, inset: number, thick: number)
		slab(name, p.CFrame * CFrame.new(0, p.Size.Y / 2 + thick / 2 - 0.1, 0), Vector3.new(math.max(0.5, p.Size.X - inset), thick, math.max(0.5, p.Size.Z - inset)),
			variant, base, color)
	end
	-- rest decks: the safe islands (Dunewake shade, Frostpeel warm pods): decks at least 10 x 10, every other one in course order
	local start = map:FindFirstChild("Start", true)
	local origin = if start and start:IsA("BasePart") then start.Position else map:GetPivot().Position
	local order = table.clone(decks)
	table.sort(order, function(a, b)
		return (a.Position - origin).Magnitude < (b.Position - origin).Magnitude
	end)
	local rest = {}
	for i, p in order do
		if p.Size.X >= 10 and p.Size.Z >= 10 and i % 2 == 1 and #rest < 8 then
			table.insert(rest, p)
		end
	end
	local function corner(p: BasePart, sx: number, sz: number, inset: number): Vector3
		return p.CFrame * Vector3.new(sx * (p.Size.X / 2 - inset), p.Size.Y / 2, sz * (p.Size.Z / 2 - inset))
	end

	local function shadeSail(at: CFrame, w: number, d: number, h: number)
		-- cream cloth with an indigo stripe on two leaning poles, tilted toward the low side (biomes.md: L2_Peel cream + indigo)
		local cf = at * CFrame.new(0, h, 0) * CFrame.Angles(math.rad(10), 0, 0)
		slab("Sail", cf, Vector3.new(w, 0.25, d), "L2_Peel", Enum.Material.Plaster, hex("FFF4E0"))
		slab("SailStripe", cf * CFrame.new(0, 0.02, 0), Vector3.new(w * 0.22, 0.26, d), "L2_Peel", Enum.Material.Plaster, B.accent)
		for _, sx in { -1, 1 } do
			local tip = cf * Vector3.new(sx * (w / 2 - 0.3), 0, d / 2 - 0.3)
			local foot = (at * CFrame.new(sx * (w / 2 + 0.6), 0, d / 2 + 0.2)).Position
			rod("SailPole", foot, tip + Vector3.new(0, 0.6, 0), 0.45, "Pier")
		end
	end
	local function pennantLine(a: Vector3, b: Vector3)
		rod("PennantRope", a, b, 0.12, "Cloth")
		local n = math.max(2, math.floor((b - a).Magnitude / 3))
		for i = 1, n - 1 do
			local q = a:Lerp(b, i / n)
			local w = Instance.new("WedgePart")
			w.Name = "Pennant"
			w.Anchored, w.CanCollide, w.CanQuery, w.CanTouch = true, false, false, false
			w.Size = Vector3.new(0.08, 1.4, 1)
			w.CFrame = CFrame.lookAt(q, q + (b - a).Unit) * CFrame.new(0, -0.75, 0) * CFrame.Angles(math.pi, math.pi / 2, 0)
			w.Material, w.MaterialVariant = Enum.Material.Plaster, "L2_Peel"
			w.Color = if i % 2 == 0 then B.accent else hex("FFF4E0")
			w.Parent = Dress
			count("Part:Pennant")
		end
	end
	local function jar(at: Vector3)
		slab("Jar", CFrame.new(at + Vector3.new(0, 0.85, 0)), Vector3.new(1.7, 1.7, 1.7), "L2_Stucco", Enum.Material.Plaster, hex("C08C84"), Enum.PartType.Ball)
		slab("JarNeck", CFrame.new(at + Vector3.new(0, 1.85, 0)) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(0.6, 0.9, 0.9), "L2_Stucco",
			Enum.Material.Plaster, hex("D29C7C"), Enum.PartType.Cylinder)
	end
	local function vineCurtain(p: BasePart, maxN: number)
		local es = edges(p)
		table.sort(es, function(a, b)
			return a.L > b.L
		end)
		local placed = 0
		for i = 1, 2 do
			local e = es[i]
			for s = 4, e.L - 4, 9 do
				if placed >= maxN then
					return
				end
				-- VineDrape pivot = bottom centre of its back face, +Z out: hang it from the wall top
				put(if placed % 2 == 0 then "L2_VineDrape_A" else "L2_VineDrape_B", EF(e, s, -7.9), 1)
				placed += 1
			end
		end
	end
	local function lampOn(p: BasePart, color: Color3)
		local es = edges(p)
		table.sort(es, function(a, b)
			return a.L > b.L
		end)
		local e = es[1]
		if p.Size.Y < 8 or lights >= LIGHT_MAX then
			return
		end
		local cf = EF(e, e.L / 2, -4)
		local br = put("L2_KR_LampBracket", cf, 1)
		local pod = put("L2_HangingPod", cf * CFrame.new(0, -0.62, 1.95), 0.55)
		if br and pod then
			local glow = pod:FindFirstChild("L2_HangingPod__Glow", true) or pod:FindFirstChildWhichIsA("BasePart", true)
			if glow and glow:IsA("BasePart") then
				glow.Color = color
				light(glow, color, 16)
			end
			pod:SetAttribute("AngleDeg", 5)
			pod:SetAttribute("Period", 3.2)
			CS:AddTag(pod, "Sway")
			CS:AddTag(pod, "GlowBreathe")
		end
	end
	local function warmPost(at: Vector3, face: CFrame)
		local m = put("L2_LanternPost", CFrame.new(at) * face.Rotation, 0.7)
		if m then
			local glow = m:FindFirstChildWhichIsA("BasePart", true)
			for _, q in m:GetDescendants() do
				if q:IsA("BasePart") and q.Material == Enum.Material.Neon then
					q.Color, glow = hex("FFD2A0"), q
				end
			end
			if glow then
				light(glow, hex("FFD2A0"), 18)
			end
		end
	end

	if key == "Peelhaven" then -- KiteRunDress's recipe: lamp per workshop, vines on tall stucco
		for _, p in blocks do
			lampOn(p, hex("FFC79A"))
			if p.Size.Y > 10 then
				vineCurtain(p, 2)
			end
		end
	elseif key == "Vinewild" then
		for _, p in tops do -- moss on every top face: the canopy grows over the old ruins
			topSkin(p, "MossSlab", "L2_Moss", Enum.Material.Grass, hex("7DB85A"), 0.4, 0.3)
		end
		for _, p in blocks do -- vine curtains on walls taller than 8: everything hangs
			if p.Size.Y > 8 then
				vineCurtain(p, 4)
			end
		end
		for _, g in list("Ground") do -- fern / bush at ground edges; a palm where a deck meets ground
			for _, sx in { -1, 1 } do
				for _, sz in { -1, 1 } do
					put(if sx == sz then "L2_LeafPlant_A" else "L2_Bush_A", CFrame.new(corner(g, sx, sz, 1.5)) * CFrame.Angles(0, sx * 0.7 + sz, 0), 0.8)
				end
			end
			for _, dk in decks do
				local gap = (Vector3.new(dk.Position.X, 0, dk.Position.Z) - Vector3.new(g.Position.X, 0, g.Position.Z)).Magnitude
				if gap < (dk.Size.Magnitude + g.Size.Magnitude) / 2 and math.abs(top(dk) - top(g)) < 3 then
					put("L2_Palm_A", CFrame.new(corner(g, 1, 1, 2)), 0.9)
					break
				end
			end
		end
	elseif key == "Dunewake" then
		for _, p in rest do -- shade sail over each rest deck: shade is the safe island
			shadeSail(CFrame.new(p.Position.X, top(p), p.Position.Z) * p.CFrame.Rotation, p.Size.X * 0.8, p.Size.Z * 0.7, 9)
		end
		for i = 1, math.min(#order - 1, 10) do -- pennant line between neighbouring piers: the wind rhythm shows on every pennant
			local a, b = order[i], order[i + 1]
			local ya = math.min(a.Position.Y - a.Size.Y / 2, b.Position.Y - b.Size.Y / 2) - 1.5
			if (a.Position - b.Position).Magnitude < 45 then
				pennantLine(Vector3.new(a.Position.X, ya, a.Position.Z), Vector3.new(b.Position.X, ya, b.Position.Z))
			end
		end
		local nJar = 0
		for _, p in decks do -- clay jars at deck corners: the caravan's water stores
			if nJar >= 16 then
				break
			end
			jar(corner(p, 1, -1, 1.2))
			nJar += 1
		end
	elseif key == "Stormkeep" then
		for _, p in blocks do -- torch-pods as lamps (budget 24): the keep is lit only where you climb
			lampOn(p, hex("FFC79A"))
		end
		for _, p in blocks do -- wine banners on tall walls: the old lords' heraldry
			if p.Size.Y > 12 then
				local es = edges(p)
				table.sort(es, function(a, b)
					return a.L > b.L
				end)
				local e = es[1]
				local cf = EF(e, e.L * 0.3, -6) * CFrame.new(0, 0, 0.12)
				slab("Banner", cf, Vector3.new(3, 8, 0.15), "L2_Peel", Enum.Material.Plaster, B.accent)
				slab("BannerTrim", cf * CFrame.new(0, 3.6, 0.01), Vector3.new(3.3, 0.5, 0.16), "L2_Peel", Enum.Material.Plaster, hex("FFF4E0"))
			end
		end
	elseif key == "Frostpeel" then
		for _, p in tops do -- snow on every top face: the highest islands
			topSkin(p, "SnowSlab", "L2_Cloud", Enum.Material.Fabric, hex("E6ECFF"), 0.2, 0.4)
		end
		for _, p in decks do -- decks too, inset so the plank edges still read
			topSkin(p, "SnowSlab", "L2_Cloud", Enum.Material.Fabric, hex("E6ECFF"), 2, 0.3)
		end
		for _, p in rest do -- one warm pod per rest deck: the only grip, the only warm thing
			warmPost(corner(p, -1, -1, 1.2), p.CFrame)
		end
	elseif weave then
		local plats: { BasePart } = table.clone(tops)
		for _, p in decks do
			table.insert(plats, p)
		end
		for _, p in plats do -- cream stitched border strips round every platform top: the patch is sewn in
			local sx, sz, t = p.Size.X, p.Size.Z, p.Size.Y / 2 + 0.03
			for _, b in { { 0, sz / 2 - 0.5, sx - 0.7, 0.3 }, { 0, -sz / 2 + 0.5, sx - 0.7, 0.3 }, { sx / 2 - 0.5, 0, 0.3, sz - 0.7 }, { -sx / 2 + 0.5, 0, 0.3, sz - 0.7 } } do
				slab("Stitch", p.CFrame * CFrame.new(b[1], t, b[2]), Vector3.new(b[3], 0.06, b[4]), "L2_Peel", Enum.Material.Plaster, hex("FFF4E0"))
			end
		end
	end

	-- 4. hero props at Hero_<Prop> markers (invisible, non-colliding, placed by the course designers)
	local function sapling(at: CFrame, s: number, light1: Color3, light2: Color3)
		-- the biome's Heartroot sapling: a fat bark trunk and a crown of five peel petals curling out, glow core
		roleSlab("SaplingTrunk", at * CFrame.new(0, 4 * s, 0) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(8 * s, 2.2 * s, 2.2 * s), "Pier", Enum.PartType.Cylinder)
		for i = 0, 4 do
			local yaw = CFrame.Angles(0, i * math.pi * 2 / 5, 0)
			slab("Peel", at * CFrame.new(0, 8.4 * s, 0) * yaw * CFrame.new(0, 0.8 * s, -1.6 * s) * CFrame.Angles(math.rad(-38), 0, 0),
				Vector3.new(1.8 * s, 0.35 * s, 4.2 * s), "L2_Peel", Enum.Material.Plaster, if i % 2 == 0 then light1 else light2)
		end
		local core = slab("PeelCore", at * CFrame.new(0, 8.6 * s, 0), Vector3.new(1.4, 1.4, 1.4) * s, "", Enum.Material.Neon, hex("FFD2A0"), Enum.PartType.Ball)
		light(core, hex("FFD2A0"), 14)
	end
	local HERO: { [string]: (CFrame, number) -> () } = {
		Sapling = function(at, s)
			local crowns = { Vinewild = { "E8F2C0", "B7DB6A" }, Dunewake = { "FFF4E0", "F6C8C8" }, Stormkeep = { "E6DDF6", "C9B8E8" },
				Frostpeel = { "DDEBFF", "F0E8FF" }, Flickerweave = { "FFF4E0", "B9A8F0" }, Peelhaven = { "FFF4E0", "F7C8B8" } }
			local c = crowns[key]
			sapling(at, s, hex(c[1]), hex(c[2]))
		end,
		-- Vinewild
		Trunk = function(at, s) -- giant buttress trunk with a hollow; canopy pads of deep leaf
			roleSlab("Trunk", at * CFrame.new(0, 14 * s, 0) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(28 * s, 6 * s, 6 * s), "Pier", Enum.PartType.Cylinder)
			for i = 0, 3 do
				roleSlab("Buttress", at * CFrame.Angles(0, i * math.pi / 2 + 0.4, 0) * CFrame.new(0, 2.6 * s, -3.6 * s) * CFrame.Angles(math.rad(-25), 0, 0),
					Vector3.new(1.4 * s, 6 * s, 4 * s), "Pier")
			end
			slab("Hollow", at * CFrame.new(0, 3 * s, -2.9 * s), Vector3.new(2.4 * s, 3.6 * s, 0.4), "L2_Bark", Enum.Material.Wood, hex("553650"))
			for i = 0, 2 do
				slab("Canopy", at * CFrame.new(0, (26 + i * 2) * s, 0) * CFrame.Angles(0, i * 1.1, 0) * CFrame.new(3 * s, 0, 0),
					Vector3.new(14 * s, 3 * s, 11 * s), "L2_Leaf", Enum.Material.Grass, hex(if i == 1 then "27705C" else "4FA45E"), Enum.PartType.Ball)
			end
		end,
		HangingLeaf = function(at, s) -- a leaf pad on two vines: the trail of earlier pickers
			slab("LeafPad", at * CFrame.new(0, 0.3 * s, 0), Vector3.new(9 * s, 0.6 * s, 6 * s), "L2_Leaf", Enum.Material.Grass, hex("4FA45E"), Enum.PartType.Ball)
			for _, sx in { -1, 1 } do
				local a = (at * CFrame.new(sx * 3.5 * s, 0.4 * s, 0)).Position
				rod("Vine", a, a + Vector3.new(0, 16 * s, 0), 0.35 * s, "Cloth")
			end
		end,
		VineCurtain = function(at, s) -- six drapes in two rows
			for row = 0, 1 do
				for i = -1, 1 do
					put(if (i + row) % 2 == 0 then "L2_VineDrape_A" else "L2_VineDrape_B", at * CFrame.new(i * 6 * s, row * 7.4 * s, 0), s)
				end
			end
		end,
		RuinArch = function(at, s) -- mossy ruin arch: two stone pillars, a lintel, moss on top
			for _, sx in { -1, 1 } do
				roleSlab("ArchPillar", at * CFrame.new(sx * 5 * s, 5 * s, 0), Vector3.new(2.4 * s, 10 * s, 2.4 * s), "Rim")
			end
			roleSlab("ArchLintel", at * CFrame.new(0, 10.8 * s, 0), Vector3.new(13 * s, 1.8 * s, 2.8 * s), "Rim")
			slab("MossSlab", at * CFrame.new(0, 11.8 * s, 0), Vector3.new(13.2 * s, 0.4, 3 * s), "L2_Moss", Enum.Material.Grass, hex("7DB85A"))
		end,
		-- Dunewake
		ShadeSail = function(at, s)
			shadeSail(at, 14 * s, 10 * s, 9 * s)
		end,
		WellTower = function(at, s) -- sandstone well tower: block, coping band, quoins, dark well mouth
			local h = 14 * s
			roleSlab("Well", at * CFrame.new(0, h / 2, 0), Vector3.new(8 * s, h, 8 * s), "Block")
			for i = 0, 3 do
				local f = at * CFrame.Angles(0, i * math.pi / 2, 0)
				roleSlab("WellCoping", f * CFrame.new(0, h + 0.35, -4 * s), Vector3.new(8.6 * s, 0.7, 1.2), "Rim")
				roleSlab("WellQuoin", f * CFrame.new(4 * s, h / 2, -4 * s), Vector3.new(1.4, h, 1.4), "Rim")
			end
			slab("WellMouth", at * CFrame.new(0, h + 0.05, 0), Vector3.new(4.5 * s, 0.1, 4.5 * s), "L2_Stucco", Enum.Material.Plaster, B.shadow)
		end,
		KiteSled = function(at, s) -- caravan kite-sled: plank bed on runners, a kite tethered above
			roleSlab("SledBed", at * CFrame.new(0, 1.2 * s, 0), Vector3.new(4 * s, 0.6 * s, 8 * s), "Deck")
			for _, sx in { -1, 1 } do
				roleSlab("SledRunner", at * CFrame.new(sx * 1.8 * s, 0.4 * s, 0), Vector3.new(0.4 * s, 0.8 * s, 9 * s), "Pier")
			end
			local k = put("L2_Kite_A", at * CFrame.new(0, 12 * s, -6 * s) * CFrame.Angles(math.rad(-20), 0, 0), s)
			if k then
				rod("KiteLine", (at * CFrame.new(0, 1.6 * s, -3.8 * s)).Position, (at * CFrame.new(0, 12 * s, -6 * s)).Position, 0.08, "Cloth")
			end
		end,
		RockArch = function(at, s) -- wind-carved rock arch: two leaning rock stacks and a rock lintel
			for _, sx in { -1, 1 } do
				for j = 0, 2 do
					roleSlab("ArchRock", at * CFrame.new(sx * (5 - j * 0.6) * s, (2 + j * 3.6) * s, 0) * CFrame.Angles(0, j, sx * 0.1),
						Vector3.new((5 - j) * s, 4 * s, (5 - j * 0.5) * s), "Rock", Enum.PartType.Ball)
				end
			end
			roleSlab("ArchTop", at * CFrame.new(0, 12 * s, 0), Vector3.new(14 * s, 3 * s, 4 * s), "Rock", Enum.PartType.Ball)
		end,
		-- Stormkeep
		Tower = function(at, s) -- round tower, quoin ring, pyramid slate roof
			roleSlab("Tower", at * CFrame.new(0, 10 * s, 0) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(20 * s, 9 * s, 9 * s), "Block", Enum.PartType.Cylinder)
			roleSlab("TowerBand", at * CFrame.new(0, 20 * s, 0) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(1 * s, 10 * s, 10 * s), "Rim", Enum.PartType.Cylinder)
			for i = 0, 3 do
				local w = Instance.new("CornerWedgePart")
				w.Name = "TowerRoof"
				w.Anchored, w.CanCollide, w.CanQuery, w.CanTouch = true, false, false, false
				w.Size = Vector3.new(5.5 * s, 7 * s, 5.5 * s)
				w.CFrame = at * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(2.75 * s, 24 * s, 2.75 * s) * CFrame.Angles(0, math.pi, 0)
				local st = B.roles.Roof
				w.Material, w.MaterialVariant, w.Color = st.base, st.variant, st.color
				w.Parent = Dress
				count("Part:TowerRoof")
			end
		end,
		Drawbridge = function(at, s) -- plank span lowered on two chains
			roleSlab("BridgeSpan", at * CFrame.new(0, 0.4 * s, 0), Vector3.new(8 * s, 0.8 * s, 16 * s), "Deck")
			for _, sx in { -1, 1 } do
				rod("Chain", (at * CFrame.new(sx * 3.8 * s, 0.8 * s, 7.5 * s)).Position, (at * CFrame.new(sx * 3.8 * s, 12 * s, -8.5 * s)).Position, 0.3 * s, "Pier")
			end
		end,
		Portcullis = function(at, s)
			put("L2_GrandGate", at, 0.5 * s, tint("Block"))
			for i = -3, 3 do -- iron lattice in the gate mouth
				slab("Lattice", at * CFrame.new(i * 1.4 * s, 6 * s, 0), Vector3.new(0.3 * s, 12 * s, 0.3 * s), "L2_Bronze", Enum.Material.Metal, hex("6A5E62"))
			end
			for j = 1, 4 do
				slab("Lattice", at * CFrame.new(0, j * 2.6 * s, 0), Vector3.new(9.6 * s, 0.3 * s, 0.3 * s), "L2_Bronze", Enum.Material.Metal, hex("6A5E62"))
			end
		end,
		Chandelier = function(at, s) -- ring of lantern-pods (ride grab is the gameplay builder's; this is the look)
			roleSlab("ChandelierRing", at * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(0.5 * s, 9 * s, 9 * s), "Pier", Enum.PartType.Cylinder)
			for i = 0, 5 do
				local pod = put("L2_HangingPod", at * CFrame.Angles(0, i * math.pi / 3, 0) * CFrame.new(0, -0.2, -4.2 * s), 0.5 * s)
				if pod and i % 2 == 0 then
					local glow = pod:FindFirstChildWhichIsA("BasePart", true)
					if glow then
						light(glow, hex("FFC79A"), 14)
					end
				end
			end
			rod("ChandelierChain", at.Position, at.Position + Vector3.new(0, 10 * s, 0), 0.25 * s, "Pier")
		end,
	}
	-- The finale is open to the sky. All skyline geometry sits past the outer wall.
	if map:GetAttribute("MapKind") == "SetMap" then
		local summit = origin + Y * 240
		local storm, frost = key == "Stormkeep", key == "Frostpeel"
		local accent = if storm then hex("FFB686") elseif frost then hex("79EFDB") else hex("EE90E0")
		local other = if storm then hex("DB8C86") elseif frost then hex("F3AACA") else hex("9997FF")
		local function glow(cf: CFrame, size: Vector3, color: Color3, shape: Enum.PartType?)
			local p = slab("SummitLight", cf, size, "", Enum.Material.Neon, color, shape)
			p.CastShadow = false
			return p
		end
		for i = 0, 15 do
			local angle = i * math.pi / 8
			local radial = CFrame.new(summit) * CFrame.Angles(0, angle, 0)
			local base = radial * CFrame.new(0, -44 + 13 * (i % 4), -258 - 9 * (i % 3))
			if storm then
				put("L2_FarIsle_A", base * CFrame.new(0, -80, 0), 0.91, hex("AAA1D9"))
				put("L2_YardTower", base, 2.6 + (i % 3) * 0.5, hex("C6BFEA"))
				for _, side in { -1, 1 } do
					HERO.Tower(base * CFrame.new(29 * side, -6, 4), 2.3)
					put("L2_HangingPod", base * CFrame.new(29 * side, 34, 17), 1.75)
				end
			elseif frost then
				for j = -2, 2 do
					local h = 90 + 40 * math.cos(i * 2 + j) + 20 * (i % 2)
					local at = base * CFrame.new(j * 20, 0, 12 * math.sin(i + j)) * CFrame.Angles(0, j, j * -0.15)
					local spike = slab("Glacier", at, Vector3.new(24, h * 1.8, 25), "", Enum.Material.Ice, hex("75ABD8"))
					spike.Reflectance = 0.14
					glow(at * CFrame.new(0, h * 0.9, 0), Vector3.new(24.1, 0.65, 25.1), accent)
				end
			else
				put("L2_FloatRock", base, 3.8, hex("BA8ACF"))
				put("L2_SkyMast", base, 4 + i % 3, hex("CC9BCD"))
			end
			if not storm then
				for lane = 1, 3 do
					local function knot(u: number): Vector3
						local theta = angle + u * math.pi / 8
						local y = 98 + lane * 10 + 32 * math.sin(theta * 3 + lane * 0.45) + 12 * math.cos(theta * 5)
						local r = 256 - 9 * lane
						return summit + Vector3.new(-math.sin(theta) * r, y, -math.cos(theta) * r)
					end
					local color = if lane == 2 then other else accent
					for j = 1, 5 do
						local a, b = knot((j - 1) / 5), knot(j / 5)
						local ribbon = glow(CFrame.lookAt((a + b) / 2, b), Vector3.new(0.6, if frost then 14 else 0.65, (b-a).Magnitude + 0.24), color)
						ribbon.Transparency = if frost then 0.76 else 0.3
					end
					if not frost then glow(CFrame.new(knot(0)), Vector3.one * 3, color, Enum.PartType.Ball) end
				end
			end
			task.wait()
		end
		for _, p in map:GetDescendants() do
			if not p:IsA("BasePart") or not p.CanCollide or p.Position.Y < summit.Y + 7 then continue end
			if p.Name == "Dais" or p.Name:match("^V%d+$") or p.Name:match("^Petal%d+$") or p.Name:match("^Knot%d+$") then
				local bottom = p.CFrame * CFrame.new(0, -p.Size.Y / 2, 0)
				glow(bottom, Vector3.new(p.Size.X + 0.06, 0.26, p.Size.Z + 0.06), accent)
				if p.Position.Y > summit.Y + 22 then
					put("L2_FloatRock", bottom * CFrame.new(0, -0.3, 0), math.min(0.85, math.min(p.Size.X, p.Size.Z) / 17), tint("Rock"))
					put("L2_HangingPod", bottom * CFrame.new(0, -10, 0), 0.65)
				end
			end
		end
	end
	local heroes = 0
	for _, m in map:GetDescendants() do
		if m:IsA("BasePart") and m.Name:sub(1, 5) == "Hero_" then
			local fn = HERO[m.Name:sub(6)]
			m.Transparency, m.CanCollide, m.CanQuery, m.CanTouch = 1, false, false, false
			if fn then
				local sc = m:GetAttribute("Scale")
				fn(m.CFrame * CFrame.new(0, -m.Size.Y / 2, 0), if typeof(sc) == "number" then sc else 1)
				heroes += 1
			else
				missing[m.Name] = true
			end
		end
	end

	Dress.Parent = map
	-- 5. feature models follow feature-art.md (KiteRunDress's own function, run on this map only)
	local featureLine = (loadstring(krSource, "=KiteRunDress") :: any)(map)

	local hash1, n1 = collisionHash(map)
	assert(hash0 == hash1 and n0 == n1, ("%s: COLLISION CHANGED (%d/%d -> %d/%d)"):format(map.Name, hash0, n0, hash1, n1))
	local parts = {}
	for r, n in styled do
		table.insert(parts, r .. "=" .. n)
	end
	table.sort(parts)
	local props, nProps = {}, 0
	for k, n in counts do
		nProps += n
		table.insert(props, k:gsub("^L2_", "") .. "=" .. n)
	end
	table.sort(props)
	local miss = {}
	for k in missing do
		table.insert(miss, k)
	end
	table.sort(miss)
	return ("%s [%s/%s] styled %s | %d visuals (%s) | heroes %d | lights %d | %s | collision %d over %d unchanged%s"):format(map.Name, key,
		B.preset, table.concat(parts, " "), nProps, table.concat(props, " "), heroes, lights, featureLine, hash1, n1,
		if #miss > 0 then " | MISSING " .. table.concat(miss, " ") else "")
end

local targets = {}
local maps = workspace:WaitForChild("Maps")
if typeof(arg) == "Instance" then
	table.insert(targets, arg)
elseif typeof(arg) == "string" then
	table.insert(targets, maps:WaitForChild(arg))
else
	for _, m in maps:GetChildren() do
		if m.Name:match("^S%dR%d%d$") then
			table.insert(targets, m)
		end
	end
	table.sort(targets, function(a, b)
		return a.Name < b.Name
	end)
end
local out = {}
for _, m in targets do
	table.insert(out, dressMap(m :: Model))
	task.wait()
end
game:GetService("ChangeHistoryService"):SetWaypoint("BiomeDress")
return if #out > 0 then table.concat(out, "\n") else "BiomeDress: no S<n>R<nn> maps in workspace.Maps"
