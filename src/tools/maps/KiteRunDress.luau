-- Dresses Workspace.Maps.KiteRun with the L2 art kit (Batch 3: docs/art-revamp2/batch3-brief.md, kiterun-art-plan.md).
-- Run in Studio Edit AFTER tools/maps/KiteRun.luau (every rebuild recreates the map: build, then dress). Re-runnable.
--   return loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/tools/maps/KiteRunDress.luau?t=" .. os.clock()))()
-- Pass a map root Instance to the chunk to run ONLY the feature restyle (dressFeatures) on it, e.g. the Feature Gym.
-- Rules kept here:
--   * collision never changes: greybox Parts keep CFrame / Size / CanCollide; only Material / MaterialVariant / Color /
--     Transparency change. The collision checksum (same formula as the builder) is printed before and after and must match.
--   * everything new goes into map.Dress (rebuilt each run), except the moving meshes, which go INSIDE the ride Models the
--     ride scripts move by pivot (Trolley / Arm / Wheel / Kite) as children named "DressMesh".
--   * every mesh: Anchored, no collide / query / touch (the import normalize already set it).
-- Mesh axes after import (new-assets-kr-kitB.md): wall stick-ons OUT of the wall = local +Z, along = +X, up = +Y.
local root = ...
local CollectionService = game:GetService("CollectionService")
local Assets = game:GetService("ReplicatedStorage"):WaitForChild("Assets")
local hex = Color3.fromHex
local Y = Vector3.yAxis

---------------------------------------------------------------- feature restyle (feature-art.md table)
local KEEP = { hex("2FB8A6"), hex("F2785C"), hex("FFC83D"), hex("FFD23F"), hex("2B6BE6"), hex("5BE7FF") } -- use / tell / banana / bounce / grab
local FEATURE: { [string]: { string } } = { -- tag -> { variant, base material, colour }
	Boost = { "PeelInner", "Plaster", "F4D6CB" }, Cannon = { "Bark", "Wood", "864F36" }, Conveyor = { "Planks", "WoodPlanks", "A8683F" },
	Crumble = { "Planks", "WoodPlanks", "A99AAE" }, Geyser = { "StoneFace", "Slate", "E3AEA4" }, Gust = { "Bark", "Wood", "864F36" },
	Pendulum = { "Planks", "WoodPlanks", "A8683F" }, Plate = { "Bronze", "Metal", "B9803F" }, Gate = { "Planks", "WoodPlanks", "A8683F" },
	Roller = { "Bark", "Wood", "A8683F" }, Sink = { "Leaf", "Grass", "6DB85C" }, SlickPeel = { "PeelInner", "Plaster", "F6CFC4" },
	SoftBounce = { "PeelInner", "Plaster", "F2A7B4" }, Tilt = { "Planks", "WoodPlanks", "A8683F" }, Timed = { "Planks", "WoodPlanks", "A8683F" },
	Updraft = { "StoneFace", "Slate", "E3AEA4" },
}
-- Batch 4: per-part looks inside a family (feature-art.md): the cannon's cradle is pink stone, its barrel timber, the floor arrows
-- into its breech teal; the boost strip's chevrons are coral stitches. force = override the KEEP colours too.
local PART_LOOK: { [string]: { [string]: { string } } } = {
	Cannon = { Body = { "StoneFace", "Slate", "E3AEA4" }, Barrel = { "Bark", "Wood", "864F36" }, Chevron = { "Peel", "Plaster", "2FB8A6" } },
	Boost = { Chevron = { "Peel", "Plaster", "F2785C" } },
}
local function near(c: Color3, list: { Color3 }): boolean
	for _, k in list do
		if math.abs(c.R - k.R) + math.abs(c.G - k.G) + math.abs(c.B - k.B) < 0.25 then
			return true
		end
	end
	return false
end
local function dressFeatures(mapRoot: Instance): number
	local n = 0
	for tag, spec in FEATURE do
		for _, inst in CollectionService:GetTagged(tag) do
			if inst:IsDescendantOf(mapRoot) then
				local parts = inst:GetDescendants()
				table.insert(parts, inst)
				for _, p in parts do
					if p:IsA("BasePart") and p.Material ~= Enum.Material.Neon and p.Transparency < 1 and not p:IsA("MeshPart") then
						p.Material = (Enum.Material :: any)[spec[2]]
						p.MaterialVariant = "L2_" .. spec[1]
						if not near(p.Color, KEEP) then -- teal / coral / gold carry meaning: keep the colour, change the surface
							p.Color = hex(spec[3])
						end
						local look = PART_LOOK[tag] and PART_LOOK[tag][p.Name]
						if look then
							p.Material = (Enum.Material :: any)[look[2]]
							p.MaterialVariant = "L2_" .. look[1]
							p.Color = hex(look[3])
						end
						n += 1
					end
				end
			end
		end
	end
	-- the stone wall slots the timed planks slide into (FeatureKit puts them beside the Model: they stay put)
	for _, p in mapRoot:GetDescendants() do
		if p:IsA("BasePart") and p.Name == "Slot" and math.abs(p.Size.Z - 0.4) < 1e-3 and not p:IsA("MeshPart") then
			p.Material, p.MaterialVariant, p.Color = Enum.Material.Slate, "L2_StoneFace", hex("E3AEA4")
			n += 1
		end
	end
	return n
end
if typeof(root) == "Instance" then
	return ("dressFeatures(%s): %d parts restyled"):format(root:GetFullName(), dressFeatures(root))
end

---------------------------------------------------------------- setup
local map = workspace:WaitForChild("Maps"):WaitForChild("KiteRun")
local geo, deco = map:WaitForChild("Geometry"), map:WaitForChild("Decor")
local K = Vector3.new(6000, 200, 6200)
local WATER = K.Y - 9 -- basin top
local old = map:FindFirstChild("Dress")
if old then
	old:Destroy()
end
for _, d in map:GetDescendants() do -- moving meshes from an earlier run
	if d.Name == "DressMesh" then
		d:Destroy()
	end
end

-- palette (style.md s4; judged in Studio under LANTERN)
-- TIMBER: Batch 4 look fix (a): A8683F lifted 15 % toward KR1's honey E0BC8C (deck planks + timber posts read darker / redder than KR1)
local STUCCO, ROOF, TIMBER, BARK = hex("E3A79C"), hex("E7BBAE"), hex("B0754B"), hex("864F36")
local PINKSTONE, CANVAS, CORAL, BRONZE = hex("E3AEA4"), hex("FFF4E0"), hex("F2785C"), hex("B9803F")
local WATERC, POD_LIGHT, GLOW = hex("56CFC8"), hex("FFC79A"), hex("EE8C6C") -- glow amber-peach (judged under LANTERN): saturated yellow is for bananas only

local function style(p: BasePart, variant: string, base: Enum.Material, color: Color3?)
	p.Material = base
	p.MaterialVariant = variant
	if color then
		p.Color = color
	end
end
local function hide(p: Instance?)
	if p and p:IsA("BasePart") then
		p.Transparency = 1
		for _, d in p:GetDescendants() do
			if d:IsA("Decal") or d:IsA("Texture") then
				d.Transparency = 1
			end
		end
	end
end

---------------------------------------------------------------- collision checksum (verbatim formula of KiteRun.luau)
local LOCK_TAGS = { "BouncePad", "MonkeyBar", "GrapplePoint", "IceSurface", "StickyWall", "BananaSpin", "LaunchHoop", "ZipLine", "GrindRail", "SwingPole",
	"SwingWheel", "GlideKite" }
local function checksum(): (number, number)
	local sum, colliders = 0, 0
	for _, d in map:GetDescendants() do
		if d:IsA("BasePart") then
			local kind = nil
			for _, t in LOCK_TAGS do
				if CollectionService:HasTag(d, t) then
					kind = t
				end
			end
			if kind or d.CanCollide then
				local function r(v: number): number
					return math.floor(v * 100 + 0.5)
				end
				local p, s = d.CFrame.Position - K, d.Size
				local row = string.format("%s|%d|%d|%d|%d|%d|%d", kind or d.ClassName, r(p.X), r(p.Y), r(p.Z), r(s.X), r(s.Y), r(s.Z))
				if kind == "SwingWheel" or kind == "GlideKite" then
					local lv = d.CFrame.LookVector
					row ..= string.format("|%d|%d|%d|%d", r(d:GetAttribute("Radius") or 0), r(d:GetAttribute("MaxSpeed") or 0), r(lv.X), r(lv.Z))
				end
				local rh = 0
				for i = 1, #row do
					rh = (rh * 131 + string.byte(row, i)) % 1000000007
				end
				sum = (sum + rh) % 1000000007
				colliders += 1
			end
		end
	end
	return sum, colliders
end
local sum0, n0 = checksum()

---------------------------------------------------------------- placement helpers
local Dress = Instance.new("Folder")
Dress.Name = "Dress"
local counts: { [string]: number } = {}
local groups: { [string]: Folder } = {}
local function group(name: string): Folder
	local g = groups[name]
	if not g then
		g = Instance.new("Folder")
		g.Name = name
		g.Parent = Dress
		groups[name] = g
	end
	return g
end

-- clone an asset, optional uniform scale `s` and per-axis stretch `st` (model frame), pivot to `cf`
local function put(name: string, cf: CFrame, parent: Instance, s: number?, st: Vector3?, shadow: boolean?): Model
	local src = Assets:FindFirstChild(name)
	assert(src and src:IsA("Model"), "missing asset " .. name)
	local m = src:Clone()
	if s and s ~= 1 then
		m:ScaleTo(m:GetScale() * s)
	end
	if st and st ~= Vector3.one then
		local pv = m:GetPivot()
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				local rel = pv:ToObjectSpace(p.CFrame)
				local function f(axis: Vector3): number
					return (rel:VectorToWorldSpace(axis) * st).Magnitude
				end
				p.Size = Vector3.new(p.Size.X * f(Vector3.xAxis), p.Size.Y * f(Vector3.yAxis), p.Size.Z * f(Vector3.zAxis))
				p.CFrame = pv * (CFrame.new(rel.Position * st) * rel.Rotation)
			end
		end
	end
	if shadow == false then
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.CastShadow = false
			end
		end
	end
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and p.Material == Enum.Material.Neon and p.Name:sub(-6) == "__Glow" then
			p.Color = GLOW
		end
	end
	m:PivotTo(cf)
	m.Parent = parent
	counts[name] = (counts[name] or 0) + 1
	return m
end

-- plain visual Part (slabs, columns, frames)
local function slab(name: string, cf: CFrame, size: Vector3, variant: string, base: Enum.Material, color: Color3, parent: Instance, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Size, p.CFrame = size, cf
	style(p, variant, base, color)
	p.Parent = parent
	counts["Part:" .. variant] = (counts["Part:" .. variant] or 0) + 1
	return p
end

-- occupied? (collidable visible geometry or a bounce pad, other than `self`)
local ovP = OverlapParams.new()
ovP.FilterType = Enum.RaycastFilterType.Include
ovP.FilterDescendantsInstances = { geo }
local SKIP_OCC = { Pier = true, Basin = true }
local function blocked(cf: CFrame, size: Vector3, self: Instance?): boolean
	for _, p in workspace:GetPartBoundsInBox(cf, size, ovP) do
		if p ~= self and not SKIP_OCC[p.Name] and ((p.CanCollide and p.Transparency < 0.5) or CollectionService:HasTag(p, "BouncePad")) then
			return true
		end
	end
	return false
end

-- first collidable surface straight below `from` (skipping `ignore`), or nil
local rayP = RaycastParams.new()
rayP.FilterType = Enum.RaycastFilterType.Include
rayP.FilterDescendantsInstances = { geo }
rayP.RespectCanCollide = true
local function below(from: Vector3, dist: number, ignore: Instance?): RaycastResult?
	local o = from
	for _ = 1, 8 do
		local hit = workspace:Raycast(o, Vector3.new(0, -dist, 0), rayP)
		if not hit then
			return nil
		end
		if hit.Instance ~= ignore and (hit.Instance :: BasePart).Transparency < 0.5 then
			return hit
		end
		dist -= (o.Y - hit.Position.Y) + 0.05
		o = hit.Position - Vector3.new(0, 0.05, 0)
		if dist <= 0 then
			return nil
		end
	end
	return nil
end

-- lantern pod on a wall bracket: bracket frame `cf` (local +Z out of the wall), pod = own instance (Sway + GlowBreathe), 1 light
local pods = 0
local POD_MAX = 24
local function lamp(cf: CFrame, parent: Instance): boolean
	if pods >= POD_MAX then
		return false
	end
	pods += 1
	put("L2_KR_LampBracket", cf, parent, 1, nil, false)
	local pod = put("L2_HangingPod", cf * CFrame.new(0, -0.62, 1.95), parent, 0.55, nil, false)
	local glow = pod:FindFirstChild("L2_HangingPod__Glow", true) or pod:FindFirstChildWhichIsA("BasePart")
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Shadows = POD_LIGHT, 1.4, 16, false
	light.Parent = glow
	pod:SetAttribute("AngleDeg", 5)
	pod:SetAttribute("Period", 3.2)
	CollectionService:AddTag(pod, "Sway")
	CollectionService:AddTag(pod, "GlowBreathe")
	return true
end
-- bracket frame on a vertical post: at `at`, arm pointing along flat `out`
local function postFrame(at: Vector3, out: Vector3): CFrame
	local o = Vector3.new(out.X, 0, out.Z).Unit
	return CFrame.fromMatrix(at, Y:Cross(o), Y)
end

-- support under a mesh foot at `at` that does not reach the surface below: stone plinth (short) or bark column + stone foot
local function support(at: Vector3, width: number, parent: Instance, ignore: Instance?)
	if blocked(CFrame.new(at - Vector3.new(0, 0.3, 0)), Vector3.new(0.5, 0.5, 0.5), ignore) then
		return -- the foot already stands in / on geometry
	end
	local hit = below(at + Vector3.new(0, -0.05, 0), 200, ignore)
	if not hit then
		return
	end
	local gap = at.Y - hit.Position.Y
	if gap < 0.3 then
		return
	end
	if gap <= 4 then
		slab("Plinth", CFrame.new(at.X, hit.Position.Y + gap / 2, at.Z), Vector3.new(width + 1.2, gap, width + 1.2), "L2_StoneFace", Enum.Material.Slate,
			PINKSTONE, parent)
	else
		slab("Column", CFrame.new(at.X, hit.Position.Y + gap / 2, at.Z) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(gap, width, width), "L2_Bark",
			Enum.Material.Wood, BARK, parent, Enum.PartType.Cylinder)
		if hit.Instance.Name == "Basin" then
			put("L2_KR_PierFoot_5", CFrame.new(hit.Position), parent, math.max(0.35, width / 5), nil, false)
		end
	end
end

-- pier stack (pass 22 rule): foot at the waterline, 12-stud posts, capital at the deck underside; scale `s`, yaw from `rot`
local function pierStack(x: number, z: number, botY: number, undersideY: number, s: number, rot: CFrame, parent: Instance)
	local foot, cap, mod = 2.6 * s, 3.0 * s, 12 * s
	local T = (undersideY - botY) - foot - cap
	local base = CFrame.new(x, 0, z) * rot.Rotation
	if T > 0 then
		local n = math.max(1, math.ceil(T / mod - 1e-6))
		local sink = math.max(0, n * mod - T - 2.2 * s) -- clip the bottom into the water rather than stretching
		put("L2_KR_PierFoot_5", base + Vector3.new(0, botY - sink, 0), parent, s)
		for i = 0, n - 1 do
			put("L2_KR_PierPost_12", base + Vector3.new(0, botY - sink + foot + i * mod, 0), parent, s)
		end
	end
	put("L2_KR_PierCapital_5", base + Vector3.new(0, undersideY, 0), parent, s)
end

---------------------------------------------------------------- walls of a box part (walk with the building on the left)
type Wall = { o: Vector3, dir: Vector3, out: Vector3, L: number, H: number, rects: { { number } } }
local function walls(p: BasePart, atTop: boolean?): { Wall }
	local cf, sz = p.CFrame, p.Size
	local hx, hy, hz = sz.X / 2, sz.Y / 2, sz.Z / 2
	local yy = if atTop then hy else -hy
	local function c(sx: number, sz2: number): Vector3
		return cf * Vector3.new(sx * hx, yy, sz2 * hz)
	end
	local R, B = cf.RightVector, -cf.LookVector -- local +X, local +Z
	return {
		{ o = c(-1, 1), dir = R, out = B, L = sz.X, H = sz.Y, rects = {} },
		{ o = c(1, 1), dir = -B, out = R, L = sz.Z, H = sz.Y, rects = {} },
		{ o = c(1, -1), dir = -R, out = -B, L = sz.X, H = sz.Y, rects = {} },
		{ o = c(-1, -1), dir = B, out = -R, L = sz.Z, H = sz.Y, rects = {} },
	}
end
local function F(w: Wall, s: number, y: number): CFrame
	return CFrame.fromMatrix(w.o + w.dir * s + Vector3.new(0, y, 0), w.dir, Y)
end
local function free(w: Wall, s0: number, s1: number, y0: number, y1: number): boolean
	for _, r in w.rects do
		if s0 < r[2] and s1 > r[1] and y0 < r[4] and y1 > r[3] then
			return false
		end
	end
	return true
end
local function claim(w: Wall, s0: number, s1: number, y0: number, y1: number)
	table.insert(w.rects, { s0, s1, y0, y1 })
end
-- face clear in front of the wall over [s0, s1] x [y0, y1] (wall frame), `depth` out
local function faceClear(w: Wall, s0: number, s1: number, y0: number, y1: number, depth: number, self: Instance): boolean
	local cf = F(w, (s0 + s1) / 2, (y0 + y1) / 2) * CFrame.new(0, 0, 0.1 + depth / 2)
	return not blocked(cf, Vector3.new(s1 - s0, y1 - y0, depth), self)
end
-- deck / water surface just outside the wall at s (height relative to the wall bottom), or nil
local function groundAt(w: Wall, s: number, self: Instance): (number?, string?)
	local top = w.o + w.dir * s + w.out * 0.9 + Vector3.new(0, w.H - 0.2, 0)
	local hit = below(top, w.H + 1, self)
	if not hit then
		return nil
	end
	return hit.Position.Y - w.o.Y, hit.Instance.Name
end

---------------------------------------------------------------- stucco workshop (solid block)
type BlockOpt = { windows: boolean?, quoins: boolean?, door: boolean?, vines: boolean?, foot: boolean?, piers: boolean? }
local doors = 0
local function dressBlock(p: BasePart, opt: BlockOpt, g: Instance)
	style(p, "L2_Stucco", Enum.Material.Plaster, STUCCO)
	local sz = p.Size
	slab("Roof", p.CFrame * CFrame.new(0, sz.Y / 2 - 0.05, 0), Vector3.new(sz.X, 0.2, sz.Z), "L2_Flagstone", Enum.Material.Slate, ROOF, g)
	local ws = walls(p)
	local tall = sz.Y > 20
	local wscale = if tall then 1.3 else 1
	-- door (one per block) where a deck meets a wall
	if opt.door then
		local placed = false
		for _, w in ws do
			if placed or w.L < 12 then
				continue
			end
			for s = 6, w.L - 6, 3 do
				local yh, what = groundAt(w, s, p)
				if yh and what ~= "Basin" and yh > 0.5 and yh < w.H - 11.5 and faceClear(w, s - 4, s + 4, yh + 0.1, yh + 10.4, 1.3, p) then
					put("L2_KR_Door", F(w, s, yh), g, 1, nil, false)
					claim(w, s - 4.3, s + 4.3, yh, yh + 10.8)
					doors += 1
					local bs = if s + 6.5 < w.L - 3.5 then s + 6.5 else s - 6.5
					if faceClear(w, bs - 0.6, bs + 0.6, yh + 6.5, yh + 10.5, 2.4, p) and lamp(F(w, bs, yh + 9.6), g) then
						claim(w, bs - 2, bs + 2, yh + 5, yh + 10.8)
					end
					placed = true
					break
				end
			end
		end
	end
	-- vines + blossoms on the two largest tall faces
	local vineWalls = {}
	if opt.vines then
		local order = table.clone(ws)
		table.sort(order, function(a, b)
			return a.L > b.L
		end)
		for i = 1, math.min(2, #order) do
			if order[i].H > 10 and order[i].L >= 14 then
				vineWalls[order[i]] = true
			end
		end
	end
	for wi, w in ws do
		local H, L = w.H, w.L
		-- coping band (corner piece in this wall's frame at its end) + flat roof edge
		if faceClear(w, L - 1.2, L + 0.4, H - 1.4, H - 0.1, 1.2, p) then
			put("L2_KR_Coping_Corner", F(w, L, H + 0.05), g, 1, nil, false)
		end
		if L >= 3.6 then
			local n = math.max(1, math.floor((L - 2.4) / 12 + 0.5))
			local sx = (L - 2.4) / (12 * n)
			for i = 0, n - 1 do
				local s = 1.2 + i * 12 * sx
				if faceClear(w, s, s + 12 * sx, H - 1.4, H - 0.1, 1.2, p) then
					put("L2_KR_Coping_12", F(w, s, H + 0.05), g, 1, Vector3.new(sx, 1, 1), false)
				end
			end
		end
		-- quoins up the outside corner at the wall's end (top strip under the coping)
		if opt.quoins and H >= 10 then
			local yb = H + 0.05 - 1.44 - 11.93
			while yb + 11.93 > 0.5 do
				local cf = F(w, L, yb)
				if not blocked(cf * CFrame.new(-1.25, 6, -1.25), Vector3.new(3.4, 11.6, 3.4), p) then
					put("L2_KR_Quoin_12", cf, g, 1, nil, false)
				end
				yb -= 12
			end
			claim(w, L - 3.2, L, -1e3, 1e3)
			claim(w, 0, 3.2, -1e3, 1e3) -- previous wall's quoin wraps onto this face
		end
		-- foot skirt where the wall meets the water or a deck
		if opt.foot then
			local n = math.max(1, math.floor(L / 12 + 0.5))
			local seg = L / n
			for i = 0, n - 1 do
				local s = (i + 0.5) * seg
				local yh, what = groundAt(w, s, p)
				if yh and yh > -0.6 and yh < H - 2 and (what == "Basin" or yh > 0.5) then
					if faceClear(w, s - seg / 2 + 0.2, s + seg / 2 - 0.2, yh + 0.1, yh + 1.9, 1.7, p) then
						put("L2_FootSkirt_A", F(w, s, yh), g, 1, Vector3.new(seg / 12, 1, 1), false)
					end
				end
			end
		end
		if not opt.windows or H <= 8 or L < 12 then
			continue
		end
		-- vines first (hang from under the coping, beside the corner)
		if vineWalls[w] then
			local vs = if wi % 2 == 0 then L - 6.6 else 6.6
			local vy = H - 1.4 - 7.87
			if free(w, vs - 3.3, vs + 3.3, vy, H) and faceClear(w, vs - 3.2, vs + 3.2, vy, H - 1.5, 1.2, p) then
				put(if wi % 2 == 0 then "L2_VineDrape_B" else "L2_VineDrape_A", F(w, vs, vy), g, 1, nil, false)
				claim(w, vs - 3.4, vs + 3.4, vy, H)
			end
		end
		-- window rows every 12 of height, columns ~16 apart
		local hw = 4.4 * wscale
		local m = 3.6 + hw -- clear of the quoins at both corners
		local ncol = if L < 2 * m then 0 else math.floor((L - 2 * m) / 16) + 1
		local yRow = H - 6
		local rowIndex = 0
		while yRow - 3.1 * wscale > 1.5 do
			for j = 1, ncol do
				local s = if ncol == 1 then L / 2 else m + (L - 2 * m) * (j - 1) / (ncol - 1)
				local y0, y1 = yRow - 3.2 * wscale, yRow + 3 * wscale
				local yh = groundAt(w, s, p)
				local aboveGround = (yh == nil) or (y0 > yh + 2)
				if aboveGround and free(w, s - hw, s + hw, y0, y1) and faceClear(w, s - hw, s + hw, y0, y1, 1.0, p) then
					put("L2_KR_Window", F(w, s, yRow), g, wscale, nil, false)
					claim(w, s - hw, s + hw, y0, y1)
					if vineWalls[w] and rowIndex == 0 and faceClear(w, s - 2, s + 2, y0 - 1.6, y0, 2.5, p) then
						put("L2_Blossom", F(w, s, y0 - 1.55) * CFrame.new(0, 0, 1.2), g, 1, nil, false)
					end
				end
			end
			-- string course under the row
			local cy = yRow - 6
			if cy > 1.5 then
				local n = math.max(1, math.floor(L / 12 + 0.5))
				local seg = L / n
				for i = 0, n - 1 do
					local s = (i + 0.5) * seg
					if free(w, s - seg / 2, s + seg / 2, cy, cy + 1) and faceClear(w, s - seg / 2 + 0.1, s + seg / 2 - 0.1, cy + 0.05, cy + 0.95, 0.6, p) then
						put("L2_TrimCourse", F(w, s, cy), g, 1, Vector3.new(seg / 12, 1, 1), false)
					end
				end
			end
			yRow -= 12
			rowIndex += 1
		end
	end
end

---------------------------------------------------------------- plank pier deck
local function dressDeck(p: BasePart, supports: { BasePart }, g: Instance)
	style(p, "L2_Planks", Enum.Material.WoodPlanks, TIMBER)
	local ws = walls(p, true)
	for wi, w in ws do
		local L = w.L
		local n = math.max(1, math.floor(L / 12 + 0.5))
		local sx = L / (12 * n)
		local depth = math.min(2.32, p.Size.Y + 0.6)
		for i = 0, n - 1 do
			local s = i * 12 * sx
			if faceClear(w, s + 0.2, s + 12 * sx - 0.2, -depth, -0.1, 1.3, p) then
				put("L2_KR_DeckEdge_12", F(w, s, 0), g, 1, Vector3.new(sx, depth / 2.32, 1), false)
			end
		end
		if wi % 2 == 1 then -- volutes at both ends of the two local-X sides
			if faceClear(w, L, L + 3, -3, -0.1, 1.0, p) then
				put("L2_KR_DeckScroll", F(w, L, 0), g)
			end
			if faceClear(w, -3, 0, -3, -0.1, 1.0, p) then
				put("L2_KR_DeckScroll", F(w, 0, 0) * CFrame.new(0, 0, 1) * CFrame.Angles(0, math.pi, 0), g)
			end
		end
	end
	-- piers: one under each greybox support; big decks get a grid
	local under = p.Position.Y - p.Size.Y / 2
	-- KR1's post is fat and squat: scale with the deck (up to 1.4 = 7 wide), then shrink until the stack is clear of
	-- everything but its own deck (ramps, rides, pads); a shaft with no room keeps its greybox timber look
	local s0 = math.clamp(math.min(p.Size.X, p.Size.Z) / 11, 0.6, 1.4)
	for _, sp in supports do
		local bot = math.max(sp.Position.Y - sp.Size.Y / 2, WATER)
		local h = under - bot
		local fit = nil
		local s = s0
		while s >= 0.35 do
			local capW, postW = 8 * s, 5.6 * s
			if not blocked(CFrame.new(sp.Position.X, bot + (h - 3 * s) / 2, sp.Position.Z), Vector3.new(postW, math.max(0.5, h - 3 * s - 0.4), postW), p)
				and not blocked(CFrame.new(sp.Position.X, under - 1.6 * s, sp.Position.Z), Vector3.new(capW, 3 * s - 0.2, capW), p) then
				fit = s
				break
			end
			s -= 0.1
		end
		if fit then
			hide(sp)
			pierStack(sp.Position.X, sp.Position.Z, bot, under, fit, p.CFrame, g)
		else
			style(sp, "L2_Bark", Enum.Material.Wood, BARK)
			sp.Transparency = 0 -- an earlier run may have hidden it
		end
	end
	local s = s0
	if #supports > 0 and (p.Size.X > 26 or p.Size.Z > 26) then
		local nx, nz = math.max(1, math.floor(p.Size.X / 22)), math.max(1, math.floor(p.Size.Z / 22))
		for i = 1, nx do
			for j = 1, nz do
				local lx = (i - 0.5) / nx * p.Size.X - p.Size.X / 2
				local lz = (j - 0.5) / nz * p.Size.Z - p.Size.Z / 2
				local wp = p.CFrame * Vector3.new(lx, 0, lz)
				local nearOld = false
				for _, sp in supports do
					if (Vector3.new(sp.Position.X - wp.X, 0, sp.Position.Z - wp.Z)).Magnitude < 8 then
						nearOld = true
					end
				end
				local h = under - WATER
				if not nearOld and not blocked(CFrame.new(wp.X, WATER + h / 2, wp.Z), Vector3.new(8 * s, h - 0.4, 8 * s), p) then
					pierStack(wp.X, wp.Z, WATER, under, s, p.CFrame, g)
				end
			end
		end
	end
end

---------------------------------------------------------------- the map's pieces by name
local function each(names: { string }, fn: (BasePart) -> ())
	local set = {}
	for _, n in names do
		set[n] = true
	end
	for _, d in geo:GetChildren() do
		if d:IsA("BasePart") and set[d.Name] then
			fn(d)
		end
	end
end

local BLOCKS = { "C", "M", "MLow", "G", "Apron", "W", "Q", "Lane", "T1", "C_G3N", "C_TT", "D_LiftTower" }
local DECKS = { "S", "A", "B", "D", "E", "F", "H", "N", "Perch", "KitePier", "K1", "CrowsNest", "C_G0", "C_G0South", "C_G1N", "C_G1E", "C_G1S", "C_W",
	"C_G2", "C_G3S", "D_Loft1", "D_LiftBridge", "D_Loft2", "D_LO", "D_ThreadShelf", "E_BellLoft", "F_4_Jetty",
	"F_4_JettyWest" }
local SHAFTS = { C_Leg = true, D_Loft2Post = true, D_LOPost1 = true, D_LOPost2 = true, E_LoftPost = true }

-- Stage 1: structure ---------------------------------------------------------------------------------------------------
local gS = group("Structure")
each(BLOCKS, function(p)
	dressBlock(p, { windows = true, quoins = true, door = true, vines = true, foot = true }, gS)
	if p.Name == "C" then -- the only floating workshop: two piers under it
		for _, lx in { -9, 9 } do
			local wp = p.CFrame * Vector3.new(lx, 0, 0)
			pierStack(wp.X, wp.Z, WATER, p.Position.Y - p.Size.Y / 2, 1, p.CFrame, gS)
		end
	end
end)
task.wait()
each({ "Parapet", "MWall" }, function(p)
	dressBlock(p, { foot = true }, gS)
end)
each({ "Rim" }, function(p)
	dressBlock(p, { foot = true }, gS)
	style(p, "L2_StoneFace", Enum.Material.Slate, PINKSTONE)
end)
each({ "T1Step" }, function(p)
	style(p, "L2_Stucco", Enum.Material.Plaster, STUCCO)
end)
task.wait()
local supportsOf: { [BasePart]: { BasePart } } = {}
local deckList: { BasePart } = {}
each(DECKS, function(p)
	supportsOf[p] = {}
	table.insert(deckList, p)
end)
local function attachSupport(sp: BasePart)
	local top = sp.Position.Y + sp.Size.Y / 2
	for _, d in deckList do
		local lp = d.CFrame:PointToObjectSpace(Vector3.new(sp.Position.X, d.Position.Y, sp.Position.Z))
		if math.abs(lp.X) < d.Size.X / 2 and math.abs(lp.Z) < d.Size.Z / 2 and math.abs(top - (d.Position.Y - d.Size.Y / 2)) < 0.6 then
			table.insert(supportsOf[d], sp)
			return
		end
	end
end
for _, d in geo:GetChildren() do
	if d:IsA("BasePart") and d.Name == "Pier" then
		attachSupport(d)
	end
end
for _, d in deco:GetChildren() do
	if d:IsA("BasePart") and SHAFTS[d.Name] then
		attachSupport(d)
	end
end
for _, d in deckList do
	dressDeck(d, supportsOf[d], gS)
end
task.wait()

-- water: calm skywater + caustics
each({ "Basin" }, function(p)
	p.Material, p.MaterialVariant, p.Color = Enum.Material.SmoothPlastic, "", WATERC
	for _, t in p:GetChildren() do
		if t:IsA("Texture") then
			t:Destroy()
		end
	end
	local t = Instance.new("Texture")
	t.Name, t.Face, t.Texture = "Caustic", Enum.NormalId.Top, "rbxassetid://111437136282749"
	t.StudsPerTileU, t.StudsPerTileV, t.Transparency, t.Color3 = 16, 16, 0.25, Color3.new(1, 1, 1)
	t.Parent = p
	p:SetAttribute("Speed", 0.4)
	CollectionService:AddTag(p, "WaterFlow")
end)

-- bark frame round a see-through screen (edges of its two long axes)
local gN = group("Screens")
local function screenFrame(d: BasePart)
	local sz = d.Size
	local thin = math.min(sz.X, sz.Y, sz.Z)
	local ax = if sz.X == thin then "X" elseif sz.Y == thin then "Y" else "Z"
	local t = thin + 0.3
	local function bar(off: Vector3, size: Vector3)
		slab("ScreenFrame", d.CFrame * CFrame.new(off), size, "L2_Bark", Enum.Material.Wood, BARK, gN)
	end
	if ax == "X" then
		bar(Vector3.new(0, sz.Y / 2 - 0.45, 0), Vector3.new(t, 0.9, sz.Z))
		bar(Vector3.new(0, -sz.Y / 2 + 0.45, 0), Vector3.new(t, 0.9, sz.Z))
		bar(Vector3.new(0, 0, sz.Z / 2 - 0.45), Vector3.new(t, sz.Y, 0.9))
		bar(Vector3.new(0, 0, -sz.Z / 2 + 0.45), Vector3.new(t, sz.Y, 0.9))
	elseif ax == "Z" then
		bar(Vector3.new(0, sz.Y / 2 - 0.45, 0), Vector3.new(sz.X, 0.9, t))
		bar(Vector3.new(0, -sz.Y / 2 + 0.45, 0), Vector3.new(sz.X, 0.9, t))
		bar(Vector3.new(sz.X / 2 - 0.45, 0, 0), Vector3.new(0.9, sz.Y, t))
		bar(Vector3.new(-sz.X / 2 + 0.45, 0, 0), Vector3.new(0.9, sz.Y, t))
	end
end
-- cloth: sails cream, nets see-through timber lattice, seams coral
for _, d in geo:GetDescendants() do
	if d:IsA("BasePart") then
		local n = d.Name
		if n:sub(-4) == "Seam" then
			style(d, "L2_Peel", Enum.Material.Plaster, CORAL)
		elseif CollectionService:HasTag(d, "NoWallJump") or n == "D_SailFace" or n == "D_GateLintel" or n == "D_LoomScreen" or n:match("^D_Cheek")
			or n == "E_LOWestSail" or n == "E_LoftSail" or n == "E_FinishSail" or n:match("^F_%d_%a+Sail$") then
			if d.Transparency > 0.55 then -- lattice net: fainter timber screen in a bark frame (a flat 0.6 slab read as tinted glass)
				style(d, "L2_Planks", Enum.Material.WoodPlanks, BARK)
				d.Transparency = 0.7
				screenFrame(d)
			else
				style(d, "L2_Peel", Enum.Material.Plaster, CANVAS)
				if d.Transparency > 0.2 then
					screenFrame(d)
				end
			end
		elseif n == "WallJump" then
			style(d, "L2_Peel", Enum.Material.Plaster) -- Kit's flat cream + amber band stay
		elseif n == "FramePost" or n == "FrameRail" then -- kick-wall frame: kit timber, not Kit's near-black
			style(d, "L2_Planks", Enum.Material.WoodPlanks, TIMBER)
		elseif n == "Kerb" or n == "WheelFooting" then
			style(d, "L2_StoneFace", Enum.Material.Slate, PINKSTONE)
		elseif n == "SlideRamp" then
			style(d, "L2_Planks", Enum.Material.WoodPlanks, TIMBER)
		elseif n == "Rail" and d.Parent == geo then -- slide-ramp rope rails
			style(d, "L2_Peel", Enum.Material.Plaster, CANVAS)
		end
	end
end
for _, d in deco:GetDescendants() do
	if d:IsA("BasePart") then
		local n = d.Name
		if n:sub(-4) == "Seam" or n == "C_Pennant" then
			style(d, "L2_Peel", Enum.Material.Plaster, CORAL)
		elseif n == "C_PennantPole" or n == "D_RidgePost" or n == "D_LoomMast" or n == "SignPost" or n == "D_Loft2Post" then
			style(d, "L2_Bark", Enum.Material.Wood, BARK)
		elseif n == "Sign" then
			style(d, "L2_Planks", Enum.Material.WoodPlanks)
		end
	end
end

-- edge fences -> windbreak sails (collision Part invisible, sails just outside its inner face)
local gF = group("Sails")
local INWARD = { FenceE = Vector3.new(-1, 0, 0), FenceS = Vector3.new(0, 0, -1), FenceW = Vector3.new(1, 0, 0), SailWall = Vector3.new(-1, 0, 0) }
for name, inward in INWARD do
	local p = geo:FindFirstChild(name) :: BasePart?
	if p then
		local along = Vector3.new(math.abs(inward.Z), 0, math.abs(inward.X))
		local L = math.abs(p.Size:Dot(along))
		local thick = math.abs(p.Size:Dot(inward))
		local n = math.max(1, math.floor(L / 30 + 0.5))
		local seg = L / n
		local bot = p.Position.Y - p.Size.Y / 2
		local inner = p.Position + inward * (thick / 2)
		for i = 0, n - 1 do
			local c = inner + along * (-L / 2 + (i + 0.5) * seg) - inward * 2.15
			put("L2_SailWall_26", CFrame.lookAlong(Vector3.new(c.X, bot, c.Z), -inward), gF, 1, Vector3.new(seg / 30.09, p.Size.Y / 57.95, 1))
		end
		hide(p)
	end
end
task.wait()
Dress.Parent = map

-- Stage 2: rides -------------------------------------------------------------------------------------------------------
local gR = group("Rides")
local function meshInto(model: Instance, name: string, cf: CFrame, st: Vector3?): Model
	local m = put(name, cf, model, 1, st)
	m.Name = "DressMesh"
	return m
end

-- Kite Lines
for _, rope in CollectionService:GetTagged("ZipLine") do
	if not rope:IsDescendantOf(map) or not rope:IsA("BasePart") then
		continue
	end
	local line = rope.Parent :: Instance
	local p1, p2 = rope:FindFirstChild("P1") :: Attachment, rope:FindFirstChild("P2") :: Attachment
	local a, b = p1.WorldPosition, p2.WorldPosition
	local dir = Vector3.new(b.X - a.X, 0, b.Z - a.Z).Unit
	local d = b - a
	local u, len = d.Unit, d.Magnitude
	hide(rope)
	local nseg = math.ceil(len / 8 - 1e-6)
	for i = 0, nseg - 1 do
		local segLen = math.min(8, len - 8 * i)
		local at = a + u * (8 * i)
		put("L2_ZipRope_8", CFrame.lookAt(at, at + u) * CFrame.Angles(0, math.pi, 0), gR, 1, if segLen < 8 then Vector3.new(1, 1, segLen / 8) else nil, false)
	end
	-- frames: gantry at the mast, stop gantry at the end (eye heights 14 / 11)
	local function frame(prefix: string, at: Vector3, eye: number, asset: string, look: Vector3, lampSide: number?)
		local posts, bar, pad = {}, line:FindFirstChild(prefix .. "Bar"), line:FindFirstChild("ZipStopPad")
		for _, c in line:GetChildren() do
			if c.Name == prefix and c:IsA("BasePart") then
				table.insert(posts, c)
			end
		end
		if #posts == 0 then
			return
		end
		local floorY = posts[1].Position.Y - posts[1].Size.Y / 2
		local need = at.Y - floorY
		local st, baseY = 1, at.Y - eye
		if need > eye then
			st = math.min(need / eye, 1.08)
			baseY = at.Y - eye * st
		end
		if baseY - floorY > 0.6 then -- too tall for the kit gantry: keep the greybox frame, restyled
			for _, q in posts do
				style(q, "L2_Bark", Enum.Material.Wood, BARK)
			end
			if bar then
				style(bar :: BasePart, "L2_Planks", Enum.Material.WoodPlanks, TIMBER)
			end
			if pad and prefix == "ZipStop" then
				style(pad :: BasePart, "L2_Peel", Enum.Material.Plaster, CORAL)
			end
			return
		end
		local cf = CFrame.lookAlong(Vector3.new(at.X, baseY, at.Z), look)
		put(asset, cf, gR, 1, if st ~= 1 then Vector3.new(1, st, 1) else nil)
		for _, q in posts do
			hide(q)
		end
		hide(bar)
		if prefix == "ZipStop" then
			hide(pad)
		end
		if lampSide then
			local side = cf.RightVector * lampSide
			lamp(postFrame(Vector3.new(at.X, baseY + 10.5 * st, at.Z) + side * 5.05, side), gR)
		end
	end
	frame("ZipMast", a - dir * 1.5, 14, "L2_ZipGantry_16", dir, 1)
	frame("ZipStop", b + dir * 1.5, 11, "L2_ZipGantryStop_13", -dir, nil)
	-- trolley mesh inside the moving Trolley Model (bar at the greybox handle: HAND_BACK 0.19 behind the wheel block)
	local tr = rope:FindFirstChild("Trolley")
	if tr then
		for _, c in tr:GetDescendants() do
			hide(c)
		end
		meshInto(tr, "L2_ZipTrolley", CFrame.lookAlong(a - dir * 0.19, dir))
	end
end
task.wait()

-- Peel Rails
local gRail = group("Rails")
for _, t in CollectionService:GetTagged("GrindRail") do
	if not t:IsDescendantOf(map) then
		continue
	end
	local m = t.Parent :: Instance
	local pts = {}
	local i = 1
	while t:FindFirstChild("P" .. i) do
		table.insert(pts, (t:FindFirstChild("P" .. i) :: Attachment).WorldPosition)
		i += 1
	end
	if #pts < 2 then
		continue
	end
	for k = 2, #pts do
		local a, b = pts[k - 1], pts[k]
		local u, L = (b - a).Unit, (b - a).Magnitude
		local n = math.max(1, math.floor(L / 12 + 0.5))
		local seg = L / n
		for j = 0, n - 1 do
			local at = a + u * (seg * j)
			put("L2_Rail_12", CFrame.lookAt(at, at + u) * CFrame.Angles(0, math.pi, 0), gRail, 1, Vector3.new(1, 1, seg / 12), false)
		end
	end
	local u1 = (pts[2] - pts[1]).Unit
	local un = (pts[#pts] - pts[#pts - 1]).Unit
	put("L2_RailEnd", CFrame.lookAt(pts[#pts], pts[#pts] + un) * CFrame.Angles(0, math.pi, 0), gRail, 1, nil, false)
	put("L2_RailEnd", CFrame.lookAt(pts[1], pts[1] - u1) * CFrame.Angles(0, math.pi, 0), gRail, 1, nil, false)
	for _, c in m:GetChildren() do
		if c:IsA("BasePart") then
			if c.Name == "RailPost" then
				local topY = c.Position.Y + c.Size.Y / 2 + 0.7 - 0.96 -- rail underside
				local at = Vector3.new(c.Position.X, topY, c.Position.Z)
				put("L2_RailPost_6", CFrame.new(at), gRail)
				support(at - Vector3.new(0, 6, 0), 1.2, gRail)
			end
			hide(c)
		end
	end
end
task.wait()

-- Ribbon Posts
for _, post in CollectionService:GetTagged("SwingPole") do
	if not post:IsDescendantOf(map) or not post:IsA("BasePart") then
		continue
	end
	local m = post.Parent :: Instance
	local arm = post:FindFirstChild("Arm") :: Model?
	if not arm then
		continue
	end
	local pv = arm:GetPivot().Position
	local ra = (post:GetAttribute("RestAngle") or 0) :: number
	local R = (post:GetAttribute("Radius") or 7) :: number
	local out = Vector3.new(math.cos(ra), 0, math.sin(ra))
	local ground = Vector3.new(pv.X, pv.Y - 10.5, pv.Z)
	put("L2_RibbonPost", CFrame.lookAlong(ground, -out), gR)
	support(ground, 3.2, gR, post)
	for _, c in arm:GetDescendants() do
		hide(c)
	end
	meshInto(arm, "L2_RibbonArm", CFrame.lookAlong(pv, -out), if math.abs(R - 7) > 0.05 then Vector3.new(1, 1, R / 7) else nil)
	hide(post)
	hide(m:FindFirstChild("Finial"))
	lamp(postFrame(ground + Vector3.new(0, 7, 0) - out * 1.0, -out), gR)
end

-- Pinwheels
for _, hub in CollectionService:GetTagged("SwingWheel") do
	if not hub:IsDescendantOf(map) or not hub:IsA("BasePart") then
		continue
	end
	local m = hub.Parent :: Instance
	local wheel = hub:FindFirstChild("Wheel") :: Model?
	local wpost = m:FindFirstChild("WheelPost") :: BasePart?
	if not (wheel and wpost) then
		continue
	end
	local pivot = wheel:GetPivot().Position
	local Fw = Vector3.new(hub.CFrame.LookVector.X, 0, hub.CFrame.LookVector.Z).Unit
	local A = Fw:Cross(Y)
	local side = if (wpost.Position - hub.Position):Dot(A) > 0 then 1 else -1
	local X = -A * side -- from the post toward the hub; the swirl sits on +X (away from the post)
	local R = (hub:GetAttribute("Radius") or 9) :: number
	for _, c in wheel:GetDescendants() do
		hide(c)
	end
	meshInto(wheel, if R > 10 then "L2_PinwheelWheel_12" else "L2_PinwheelWheel_9", CFrame.fromMatrix(pivot, X, Y))
	local postCF = CFrame.fromMatrix(pivot - X * 6 - Vector3.new(0, 17.3, 0), X, Y)
	put("L2_PinwheelPost", postCF, gR)
	support(postCF.Position, 2.4, gR, wpost)
	hide(wpost)
	lamp(postFrame(postCF.Position + Vector3.new(0, 9, 0) - X * 1.1, -X), gR)
end

-- Glide Kite + perch on the pier end
for _, t in CollectionService:GetTagged("GlideKite") do
	if not t:IsDescendantOf(map) then
		continue
	end
	local kite = t:FindFirstChild("Kite") :: Model?
	if kite then
		for _, c in kite:GetDescendants() do
			hide(c)
		end
		meshInto(kite, "L2_GlideKite", kite:GetPivot())
	end
end
-- perch: on W's roof beside the pier start (the 6-wide pier itself is the run-up lane), ring toward the pier
local wBlock = geo:FindFirstChild("W") :: BasePart?
if wBlock then
	local topY = wBlock.Position.Y + wBlock.Size.Y / 2
	local perch = put("L2_KitePerch", CFrame.new(K + Vector3.new(46.5, 0, 77)) * CFrame.Angles(0, math.rad(90), 0) + Vector3.new(0, topY - K.Y, 0), gR)
	lamp(postFrame(perch:GetPivot().Position + Vector3.new(0, 5.2, 0) + Vector3.new(0, 0, 0.85), Vector3.new(0, 0, 1)), gR)
end

-- duck beam: kit rack centred so its east post stays on the ramp's west half; west post on a column to the water
local db = geo:FindFirstChild("DuckBeam") :: BasePart?
if db then
	local under = db.Position.Y - db.Size.Y / 2 - 3.8
	local c = Vector3.new(db.Position.X + db.Size.X / 2 - 4.4 - 0.1, under, db.Position.Z)
	put("L2_DuckBeam_6", CFrame.new(c), gR)
	support(c - Vector3.new(4.3, 0, 0), 1.2, gR)
	hide(db)
	hide(geo:FindFirstChild("DuckPost"))
end
task.wait()

-- finish arch (bell arch of KR1): pier-post pillars, timber beam, coral banner, bronze bell (own instance, Sway)
local gE = group("Finish")
local arch = deco:FindFirstChild("FinishArch")
if arch then
	for _, c in arch:GetChildren() do
		if c:IsA("BasePart") then
			if c.Name == "FinishPost" then
				local topY = c.Position.Y + c.Size.Y / 2
				local hit = below(Vector3.new(c.Position.X, c.Position.Y - c.Size.Y / 2 + 0.2, c.Position.Z), 200)
				local botY = if hit then hit.Position.Y else c.Position.Y - c.Size.Y / 2
				put("L2_KR_PierFoot_5", CFrame.new(c.Position.X, botY, c.Position.Z), gE, 0.5)
				local h = topY - (botY + 1.3)
				local n = math.max(1, math.floor(h / 12 + 0.5))
				for i = 0, n - 1 do
					put("L2_KR_PierPost_12", CFrame.new(c.Position.X, botY + 1.3 + i * h / n, c.Position.Z), gE, 1, Vector3.new(0.5, h / n / 12, 0.5))
				end
				hide(c)
			elseif c.Name == "FinishBeam" then
				style(c, "L2_Planks", Enum.Material.WoodPlanks, TIMBER)
			elseif c.Name == "FinishBanner" then
				style(c, "L2_Peel", Enum.Material.Plaster, CORAL)
				for _, g in c:GetChildren() do
					if g:IsA("SurfaceGui") then
						local tl = g:FindFirstChildWhichIsA("TextLabel")
						if tl then
							tl.TextColor3 = CANVAS
						end
					end
				end
			elseif c.Name == "E_Bell" then
				style(c, "L2_Bronze", Enum.Material.Metal, BRONZE)
				c:SetAttribute("AngleDeg", 9)
				c:SetAttribute("Period", 2.6)
				CollectionService:AddTag(c, "Sway")
			end
		end
	end
end
-- leaderboard: timber frame
local lb = map:FindFirstChild("Leaderboard") :: BasePart?
if lb then
	local w, h = lb.Size.X, lb.Size.Y
	for _, e in { { 0, h / 2 + 0.4, w + 1.6, 0.8 }, { 0, -h / 2 - 0.4, w + 1.6, 0.8 }, { w / 2 + 0.4, 0, 0.8, h }, { -w / 2 - 0.4, 0, 0.8, h } } do
		slab("BoardFrame", lb.CFrame * CFrame.new(e[1], e[2], 0), Vector3.new(e[3], e[4], 1.4), "L2_Planks", Enum.Material.WoodPlanks, TIMBER, gE)
	end
end
-- start gate + medallions: kit timber / bronze (brass reads gold), bunting in coral / teal / canvas only
local start = map:FindFirstChild("Start")
if start then
	for _, c in start:GetDescendants() do
		if c:IsA("BasePart") then
			if c.Name == "GatePost" then
				style(c, "L2_Bark", Enum.Material.Wood, BARK)
			elseif c.Name == "GateBeam" then
				style(c, "L2_Planks", Enum.Material.WoodPlanks, TIMBER)
			elseif c.Name == "Inset" then
				style(c, "L2_Bronze", Enum.Material.Metal, BRONZE)
			elseif c.Name == "Bunting" then
				if near(c.Color, { hex("FFB45A") }) then
					c.Color = CORAL
				end
				style(c, "L2_Peel", Enum.Material.Plaster)
			end
		end
	end
end
for _, d in map:WaitForChild("Checkpoints"):GetDescendants() do
	if d:IsA("BasePart") and d.Name == "Inset" then
		style(d, "L2_Bronze", Enum.Material.Metal, BRONZE)
	end
end
task.wait()

-- Stage 3: backdrop + life (K-local positions) ---------------------------------------------------------------------------
local gB = group("Backdrop")
local function at(x: number, y: number, z: number, yaw: number?): CFrame
	return CFrame.new(K + Vector3.new(x, y, z)) * CFrame.Angles(0, math.rad(yaw or 0), 0)
end
put("L2_CloudFloor", at(62, -80, 92), gB, 1.8, nil, false)
put("L2_Cloud_C", at(-40, -15, -100, 8), gB, 2.6, nil, false) -- north banks: hide the greybox lobby from the course
-- Batch 4 look fix (b): the second north bank (150, -20, -95) sat 63 from the kite pier and read as a solid pink sculpture (D3):
-- dropped (pushed twice as far north it would sit inside Lobby2)
put("L2_Cloud_A", at(320, -40, 110, -20), gB, 1.6, nil, false) -- east
put("L2_Cloud_B", at(70, -50, 320, 15), gB, 1.8, nil, false) -- south
put("L2_Cloud_A", at(-250, -30, 150, 40), gB, 1.4, nil, false) -- west
-- far isles cut (Stage 5): 133 unique meshes vs the 120 budget; far scenery goes first, they also read too close / saturated
put("L2_Kite_A", at(270, 120, -30, 20), gB, 2, nil, false)
put("L2_Kite_B", at(-170, 135, 270, -35), gB, 2, nil, false)
put("L2_Kite_A", at(140, 150, 340, 60), gB, 2.4, nil, false)
if Assets:FindFirstChild("L2_KiteMast") then -- kite masts on three basin corners: the kite town flies kites (and shows the wind)
	for _, c in { { -73.5, 183.5, 45 }, { 198.5, 21, -135 }, { 198.5, 163.5, 135 } } do
		local cf = at(c[1], -3, c[2], c[3])
		put("L2_KiteMast", cf, gB)
		local sw = put("L2_KiteMast_Sway", cf, gB)
		CollectionService:AddTag(sw, "Sway")
		sw:SetAttribute("AngleDeg", 3)
		sw:SetAttribute("Period", 4.5)
	end
end
local gL = group("Life")
local function zone(tag: string, pos: Vector3, radius: number)
	local z = slab(tag, CFrame.new(pos), Vector3.one, "", Enum.Material.SmoothPlastic, Color3.new(1, 1, 1), gL)
	z.Transparency, z.CastShadow = 1, false
	z:SetAttribute("Radius", radius)
	CollectionService:AddTag(z, tag)
end
for _, name in { "F", "Q" } do -- the two rest decks
	local p = geo:FindFirstChild(name) :: BasePart?
	if p then
		zone("FlutterZone", p.Position + Vector3.new(0, p.Size.Y / 2 + 4, 0), 14)
	end
end
for _, d in geo:GetChildren() do -- fireflies low over the water mark every way back up
	if d:IsA("BasePart") and CollectionService:HasTag(d, "BouncePad") and d.Position.Y < WATER + 3 then
		zone("FireflyZone", d.Position + Vector3.new(0, 3, 0), 8)
	end
end

-- features by tag (none on Kite Run yet: must find zero)
local nFeat = dressFeatures(map)

---------------------------------------------------------------- report
local sum1, n1 = checksum()
assert(sum1 == sum0 and n1 == n0, ("collision checksum changed by the dresser: %d/%d -> %d/%d"):format(sum0, n0, sum1, n1))
local lines, meshParts = {}, 0
for k, v in counts do
	table.insert(lines, k .. " " .. v)
end
table.sort(lines)
for _, d in map:GetDescendants() do
	if d:IsA("MeshPart") then
		meshParts += 1
	end
end
game:GetService("ChangeHistoryService"):SetWaypoint("Dress Kite Run")
local msg = ("KiteRun dressed: checksum %d over %d (unchanged), %d pods, %d doors, %d feature parts, %d MeshParts in map\n%s"):format(sum1, n1, pods, doors,
	nFeat, meshParts, table.concat(lines, ", "))
print(msg)
return msg
