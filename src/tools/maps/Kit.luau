-- Shared map-builder helpers + Sky Islands palette. Returns a table; builders load it in Studio with:
--   local Kit = loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/tools/maps/Kit.luau"))()
-- Each load is a fresh Kit (fresh Kit.count / island counter), so re-running a builder gives identical output.
-- Hub.luau still carries its own copy of most of these and only uses Kit for bananas + fireflies
-- (shortcut: migrate the rest of Hub onto Kit next time the Hub layout is rebuilt).
local CollectionService = game:GetService("CollectionService")
local MaterialService = game:GetService("MaterialService")
local RS = game:GetService("ReplicatedStorage")

local Kit = { count = 0 }

-- Saturated toy-box palette (docs/burg-maps.md sec. 3): each mechanic owns a colour family -
-- bounce = mushroomRed / backyard trampoline, wall kick = cream plaster + one matte amber band, sticky = stickyGreen, slide = ice, grab = gold.
local C = {
	cream = Color3.fromHex("FFF7E8"), mint = Color3.fromHex("7FE3A6"), lav = Color3.fromHex("B9A2FF"),
	lavDark = Color3.fromHex("8F72E8"), peach = Color3.fromHex("FFB98A"), cloud = Color3.fromHex("FFFFFF"),
	gold = Color3.fromHex("FFD23F"), cyan = Color3.fromHex("3FE0FF"), pink = Color3.fromHex("FF5FB8"),
	wall = Color3.fromHex("FF8C42"), wall2 = Color3.fromHex("FFD9A8"),
	grass = Color3.fromHex("48C76A"), brick = Color3.fromHex("E05A47"), brickDark = Color3.fromHex("B84336"),
	cobalt = Color3.fromHex("3B82F6"), mushroomRed = Color3.fromHex("FF3B4E"), trampLime = Color3.fromHex("52FF68"),
	ice = Color3.fromHex("88ECFF"), iceTrim = Color3.fromHex("F2FDFF"), stickyGreen = Color3.fromHex("3CE88A"),
	woodWarm = Color3.fromHex("E89D4F"), slate = Color3.fromHex("2E3440"),
	plaster = Color3.fromHex("FFF4E0"), amber = Color3.fromHex("FFB870"), stone = Color3.fromHex("F4E9D4"),
	charcoal = Color3.fromHex("2A2D34"), vinyl = Color3.fromHex("2B6BE6"), steel = Color3.fromHex("A7ADB4"),
	-- glow kit + Starlight dressing (Fable sec. 2.5 / sec. 2.8 B)
	timber = Color3.fromHex("4A3525"), iron = Color3.fromHex("3C3D42"), brass = Color3.fromHex("E5B94E"),
	lantern = Color3.fromHex("FFB45A"), bulb = Color3.fromHex("FFD080"), fungi = Color3.fromHex("45F0DF"),
	ivy = Color3.fromHex("2E9E56"), ivyLight = Color3.fromHex("48C76A"), ivyDeep = Color3.fromHex("23694A"),
	aquaTile = Color3.fromHex("35C6D9"), signWood = Color3.fromHex("6B4A2E"), medallion = Color3.fromHex("A99A84"),
}
local SMOOTH, NEON, WOOD, METAL = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Wood, Enum.Material.Metal
local UP = CFrame.Angles(0, 0, math.rad(90)) -- cylinder axis (X) -> vertical
Kit.C = C
local assets = RS:FindFirstChild("Assets")

function Kit.part(props: { [string]: any }, parent: Instance): BasePart
	local p = Instance.new(props.Class or "Part")
	props.Class = nil
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	local variant = props.Variant
	props.Variant = nil
	for k, v in props do
		(p :: any)[k] = v
	end
	if variant and MaterialService:FindFirstChild(variant, true) then
		p.MaterialVariant = variant
	end
	p.Parent = parent
	Kit.count += 1
	return p
end
local part = Kit.part

-- Visual-only part: never collides, touches or blocks raycasts (so wall-kick / ground rays only ever see the real body).
function Kit.prop(props: { [string]: any }, parent: Instance): BasePart
	props.CanCollide, props.CanTouch, props.CanQuery = false, false, false
	props.Material = props.Material or SMOOTH
	return part(props, parent)
end
local prop = Kit.prop

-- Squashed sphere: Ball parts are forced uniform, so a block + Sphere SpecialMesh fills any Size (and squash-tweens with it).
local function ellipsoid(props: { [string]: any }, parent: Instance): BasePart
	local p = prop(props, parent)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

function Kit.visual(name: string, cf: CFrame, scale: number?, parent: Instance): Instance?
	local src = assets and assets:FindFirstChild(name)
	if not src then
		return nil
	end
	local v = src:Clone()
	if v:IsA("Model") then
		v:PivotTo(cf)
		if scale then
			v:ScaleTo(v:GetScale() * scale)
		end
		for _, d in v:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CanQuery = false
				d.CanTouch = false
			end
		end
	elseif v:IsA("BasePart") then
		v.CFrame = cf
		if scale then
			v.Size *= scale
		end
		v.Anchored, v.CanCollide, v.CanQuery, v.CanTouch = true, false, false, false
	end
	v.Parent = parent
	return v
end
local visual = Kit.visual

-- Every BasePart in an imported visual (the Model itself when it is a MeshPart).
local function partsOf(v: Instance): { BasePart }
	local out = {}
	for _, d in v:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(out, d)
		end
	end
	if v:IsA("BasePart") then
		table.insert(out, v)
	end
	return out
end

-- Round prop from a to b (cylinder axis X laid along the segment): legs, braces, chains.
local function rod(name: string, a: Vector3, b: Vector3, thick: number, color: Color3, mat: Enum.Material, parent: Instance, square: boolean?): BasePart
	local d = b - a
	local cf = if math.abs(d.Unit.Y) > 0.999 then CFrame.new((a + b) / 2) * UP else CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0)
	return prop({ Name = name, Shape = if square then Enum.PartType.Block else Enum.PartType.Cylinder, Size = Vector3.new(d.Magnitude, thick, thick),
		CFrame = cf, Color = color, Material = mat }, parent)
end

local function glowLight(parent: Instance, color: Color3, brightness: number, range: number)
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range, l.Shadows = color, brightness, range, false
	l.Parent = parent
	return l
end

-- Decor (visual only, random yaw). Skipped silently when the asset is missing.
function Kit.dress(name: string, pos: Vector3, parent: Instance, scale: number?)
	return visual(name, CFrame.new(pos) * CFrame.Angles(0, math.random() * math.pi * 2, 0), scale, parent)
end

-- Floating island: grass disc top (walkable) at topY, rock rim, Blender underside if available.
local UNDERSIDES = { "IslandUnderside_A", "IslandUnderside_B", "IslandUnderside_C" }
local islandN = 0
function Kit.island(name: string, x: number, topY: number, z: number, radius: number, parent: Instance, topVariant: string?)
	islandN += 1
	local m = Instance.new("Model")
	m.Name = name
	local up = UP
	-- crisp toy grass by default; a caller-supplied variant opts back into the textured Grass material it was authored for
	part({ Name = "Top", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, radius * 2, radius * 2),
		CFrame = CFrame.new(x, topY - 1, z) * up, Color = C.grass, Material = if topVariant then Enum.Material.Grass else SMOOTH, Variant = topVariant }, m)
	part({ Name = "Rim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(7, radius * 2 + 2, radius * 2 + 2),
		CFrame = CFrame.new(x, topY - 5.4, z) * up, Color = C.lav, Material = SMOOTH }, m)
	local under = visual(UNDERSIDES[(islandN % 3) + 1], CFrame.new(x, topY - 9, z) * CFrame.Angles(0, islandN * 1.7, 0), radius / 20, m)
	if not under then -- fallback: stacked shrinking rock cylinders
		for i = 1, 3 do
			local r = radius * (1 - i * 0.25)
			part({ Name = "Under", Shape = Enum.PartType.Cylinder, Size = Vector3.new(8, r * 2, r * 2), CanCollide = false,
				CFrame = CFrame.new(x, topY - 9 - i * 7, z) * up, Color = if i % 2 == 0 then C.lavDark else C.lav,
				Material = SMOOTH }, m)
		end
	end
	m.Parent = parent
	return m
end

-- Deck is 2 thick (no collidable part thinner than 2 studs, spec sec. 2.8); its top runs along a->b.
function Kit.bridge(a: Vector3, b: Vector3, width: number, parent: Instance, name: string?)
	local len = (b - a).Magnitude
	local top = CFrame.lookAt((a + b) / 2, b)
	local deck = part({ Name = name or "Bridge", Size = Vector3.new(width, 2, len), CFrame = top * CFrame.new(0, -1, 0), Color = C.woodWarm,
		Material = Enum.Material.WoodPlanks, Variant = "Sky_PeachWood" }, parent)
	local rails = {}
	for _, side in { -1, 1 } do -- soft rope rails, non-colliding so they never snag movement
		table.insert(rails, prop({ Name = "Rail", Size = Vector3.new(0.4, 0.4, len), CFrame = top * CFrame.new(side * (width / 2 - 0.3), 1.8, 0),
			Color = C.cream }, parent))
	end
	return deck, rails[1], rails[2]
end

-- Downhill ramp + 6-stud 5 deg up-lip; returns the lip end and every part (decks, rails) for restyling.
local function ramp(a: Vector3, dir: Vector3, len: number, parent: Instance, name: string, width: number?, pitch: number?): (Vector3, { BasePart }, { BasePart })
	local p = math.rad(pitch or 15)
	local down = a + Vector3.new(0, -len * math.sin(p), 0) + dir * (len * math.cos(p))
	local d1, r1, r2 = Kit.bridge(a, down, width or 16, parent, name)
	local lipEnd = down + Vector3.new(0, 6 * math.sin(math.rad(5)), 0) + dir * (6 * math.cos(math.rad(5)))
	local d2, r3, r4 = Kit.bridge(down, lipEnd, width or 16, parent, name .. "Lip")
	return lipEnd, { d1, d2 }, { r1, r2, r3, r4 }
end

-- Downhill ramp of length len from top point `a` along flat unit `dir` at `pitch` deg (default 15), then a 6-stud 5 deg up-lip.
-- Returns the lip's end point (the take-off edge).
function Kit.rampWithLip(a: Vector3, dir: Vector3, len: number, parent: Instance, name: string, width: number?, pitch: number?): Vector3
	return (ramp(a, dir, len, parent, name, width, pitch))
end

-- Same shape as rampWithLip, but a glossy Ice water slide (decks tagged "IceSurface"): the rope rails drop to glazed aqua-tile
-- side fascias (0.3 outside the deck, lip 0.2 above its top) and each deck gets a 0.02 see-through water sheen ("WaterFlow"
-- ripples it). All props. Returns the lip end.
function Kit.iceRamp(a: Vector3, dir: Vector3, len: number, parent: Instance, name: string, width: number?, pitch: number?): Vector3
	local w = width or 16
	local lipEnd, decks, rails = ramp(a, dir, len, parent, name, w, pitch)
	for _, d in decks do
		d.Color, d.Material, d.MaterialVariant, d.Reflectance = C.ice, Enum.Material.Ice, "", 0.25
		CollectionService:AddTag(d, "IceSurface")
		local sheen = prop({ Name = "WaterSheen", Size = Vector3.new(w - 0.6, 0.02, d.Size.Z), CFrame = d.CFrame * CFrame.new(0, 1.02, 0),
			Color = Color3.fromHex("BFF7FF"), Material = Enum.Material.Glass, Transparency = 0.55, CastShadow = false }, parent)
		sheen:SetAttribute("Speed", 2.5)
		CollectionService:AddTag(sheen, "WaterFlow")
	end
	for i, r in rails do -- rails come in (-1, +1) side pairs; Kit.bridge put them at x +/-(w/2 - 0.3), 1.8 above the deck top
		local side = if i % 2 == 1 then -1 else 1
		r.Size = Vector3.new(0.6, 2.2, r.Size.Z)
		r.CFrame = r.CFrame * CFrame.new(side * 0.6, -2.7, 0) -- spans deck top -2 ... +0.2, outer face 0.6 past the deck side
		r.Color, r.Material, r.Reflectance = C.aquaTile, Enum.Material.CeramicTiles, 0.08
	end
	return lipEnd
end

function Kit.ladder(x: number, y0: number, y1: number, z: number, parent: Instance)
	return part({ Class = "TrussPart", Name = "Ladder", Size = Vector3.new(2, y1 - y0, 2), CFrame = CFrame.new(x, (y0 + y1) / 2, z),
		Color = C.peach, Material = Enum.Material.Wood }, parent)
end

-- Visual sleeve wrapped round a thin wall slab (both broad faces), `proud` past each. Face coords: `along` the long axis,
-- `y` up, extent w x h; `roll` turns it in the face plane (leaf diamonds). Props, so wall rays only ever see the body.
local function sleeve(cf: CFrame, size: Vector3, parent: Instance, name: string, along: number, y: number, w: number, h: number,
	proud: number, color: Color3, mat: Enum.Material?, roll: number?): BasePart
	local thinX = size.X <= size.Z
	local t = (if thinX then size.X else size.Z) + proud * 2
	local off = if thinX then CFrame.new(0, y, along) * CFrame.Angles(roll or 0, 0, 0) else CFrame.new(along, y, 0) * CFrame.Angles(0, 0, roll or 0)
	return prop({ Name = name, Size = if thinX then Vector3.new(t, h, w) else Vector3.new(w, h, t), CFrame = cf * off, Color = color,
		Material = mat or SMOOTH }, parent)
end

-- Wall-jumpable wall (2B canon): clean cream plaster body in a dark timber frame - end posts, cap + sill rails, a post every
-- ~15 studs on long walls - and one matte amber band, so cream kick walls are the lightest verticals in any scene.
-- Frame 0.15 proud, band 0.1 (<= 0.18 rule). Body CFrame / Size untouched. 6 parts + 1 per extra post.
-- `trim` (garden wall): the two timber rails become a 2-stud slate base course + a 1.2-stud tile coping, 0.18 proud, flush with
-- the wall's bottom / top. Same part count.
function Kit.wjWall(cf: CFrame, size: Vector3, parent: Instance, trim: { base: Color3, cap: Color3 }?)
	local w = part({ Name = "WallJump", Size = size, CFrame = cf, Color = C.plaster, Material = SMOOTH }, parent)
	local long = math.max(size.X, size.Z)
	sleeve(cf, size, parent, "Band", 0, 0, long - 1.6, 1.2, 0.1, C.amber)
	for _, s in { -1, 1 } do
		sleeve(cf, size, parent, "FramePost", s * (long / 2 - 0.5), 0, 1, size.Y, 0.15, C.timber, WOOD)
		if not trim then
			sleeve(cf, size, parent, "FrameRail", 0, s * (size.Y / 2 - 0.4), long, 0.8, 0.15, C.timber, WOOD)
		end
	end
	if trim then
		sleeve(cf, size, parent, "WallBase", 0, -size.Y / 2 + 1, long + 0.3, 2, 0.18, trim.base, Enum.Material.Slate)
		sleeve(cf, size, parent, "WallCap", 0, size.Y / 2 - 0.6, long + 0.3, 1.2, 0.18, trim.cap, Enum.Material.ClayRoofTiles)
	end
	local inner = math.max(0, math.floor(long / 15) - 1)
	for k = 1, inner do
		sleeve(cf, size, parent, "FramePost", -long / 2 + k * long / (inner + 1), 0, 0.8, size.Y, 0.15, C.timber, WOOD)
	end
	return w
end

-- Sticky wall: the ONE surface you may kick again and again (tag "StickyWall"). Deep-green body overgrown with matte garden ivy:
-- 4 vine strands tilted +/-4 deg (never parallel) + 12 staggered leaf clusters in 3 sizes and 2 greens (<= 0.15 proud, ZERO Neon) -
-- unmistakably not a cream kick wall. Leaves stay inside the face on a 10-wide wall. 17 parts.
local LEAVES = { -- x, y (fractions of the face), size, green (1 light / 2 mid)
	{ -0.3, -0.38, 1.4, 1 }, { 0.22, -0.3, 2.2, 2 }, { -0.12, -0.16, 3.0, 1 }, { 0.36, -0.06, 1.4, 2 }, { -0.33, 0.04, 2.2, 2 },
	{ 0.08, 0.1, 1.4, 1 }, { 0.26, 0.22, 3.0, 1 }, { -0.2, 0.3, 1.4, 2 }, { 0.05, 0.42, 2.2, 1 }, { -0.36, 0.4, 1.4, 1 },
	{ 0.32, 0.38, 2.2, 2 }, { 0, -0.44, 2.2, 1 },
}
function Kit.stickyWall(cf: CFrame, size: Vector3, parent: Instance)
	local w = part({ Name = "StickyWall", Size = size, CFrame = cf, Color = C.ivyDeep, Material = SMOOTH }, parent)
	CollectionService:AddTag(w, "StickyWall")
	local long = math.max(size.X, size.Z)
	for k = 0, 3 do
		sleeve(cf, size, parent, "Vine", (k / 3 - 0.5) * long * 0.64, 0, 0.7, size.Y, 0.1, C.ivy, SMOOTH, math.rad(if k % 2 == 0 then 4 else -4))
	end
	for i, l in LEAVES do -- proud 0.12 / 0.135 / 0.15 so overlapping clusters never z-fight
		sleeve(cf, size, parent, "Leaf", l[1] * long, l[2] * size.Y, l[3], l[3], 0.12 + (i % 3) * 0.015, if l[4] == 1 then C.ivyLight else C.ivy,
			SMOOTH, math.rad(20 + i * 17))
	end
	return w
end

-- Overhead grab bar along flat `dir`: gold bar + cobalt end knobs + invisible "MonkeyBar" trigger (width x 2.8 x 3.6). 4 parts.
-- Trigger is CanTouch only (no collide / query) so it never reads as a wall or floor to movement rays.
function Kit.monkeyBar(pos: Vector3, width: number, dir: Vector3, parent: Instance): BasePart
	local flat = Vector3.new(dir.X, 0, dir.Z).Unit
	local cf = CFrame.lookAt(pos, pos + flat) * CFrame.Angles(0, math.rad(90), 0) -- local X -> dir
	local trig = part({ Name = "MonkeyBar", Size = Vector3.new(width, 2.8, 3.6), CFrame = cf, Transparency = 1,
		CanCollide = false, CanTouch = true, CanQuery = false }, parent)
	CollectionService:AddTag(trig, "MonkeyBar")
	prop({ Name = "Bar", Shape = Enum.PartType.Cylinder, Size = Vector3.new(width, 0.8, 0.8), CFrame = cf, Color = C.gold }, trig)
	for _, side in { -1, 1 } do
		prop({ Name = "Knob", Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.4, 1.4), CFrame = cf * CFrame.new(side * width / 2, 0, 0),
			Color = C.cobalt }, trig)
	end
	return trig
end

-- `count` bars from `a` to `b` (bars lie across the travel line), tied into one ladder by two cobalt side rails. 4/count + 2 parts.
function Kit.monkeyBarRow(a: Vector3, b: Vector3, count: number, parent: Instance, width: number?)
	local w = width or 8
	local travel = b - a
	local across = Vector3.new(travel.X, 0, travel.Z).Unit:Cross(Vector3.yAxis)
	for i = 0, count - 1 do
		Kit.monkeyBar(a:Lerp(b, if count > 1 then i / (count - 1) else 0.5), w, across, parent)
	end
	for _, side in { -1, 1 } do
		local ra, rb = a + across * (side * w / 2), b + across * (side * w / 2)
		prop({ Name = "BarRail", Size = Vector3.new(0.6, 0.6, (rb - ra).Magnitude), CFrame = CFrame.lookAt((ra + rb) / 2, rb), Color = C.cobalt }, parent)
	end
end

-- Grapple: invisible "GrapplePoint" trigger (same 3-stud ball as ever) inside a chunky brass ring that hangs on an iron chain.
-- With `craneBase` (a point on a deck) a timber post rises from it, a jib runs over to the ring and a diagonal brace stiffens it;
-- without, a compact iron ceiling hook + chain. Everything but the trigger is a prop (rays to the trigger stay clear).
-- 1 + 8 ring + 1 chain + 3 crane (or 1 hook) parts; the ring is the GrappleRing mesh (brass-tinted) when imported.
local RING_R = 2.1
function Kit.grapple(pos: Vector3, parent: Instance, craneBase: Vector3?)
	local anchor = part({ Name = "GrapplePoint", Shape = Enum.PartType.Ball, Size = Vector3.new(3, 3, 3), CFrame = CFrame.new(pos),
		Color = C.brass, Material = SMOOTH, Transparency = 1, CanCollide = false }, parent)
	CollectionService:AddTag(anchor, "GrapplePoint")
	local mesh = visual("GrappleRing", CFrame.new(pos), 0.72, anchor)
	if mesh then
		for _, p in partsOf(mesh) do
			p.Color, p.Material = C.brass, METAL
		end
	else
		local a, side = RING_R * math.cos(math.pi / 8), 2 * RING_R * math.sin(math.pi / 8) + 0.12
		for k = 0, 7 do -- octagon in the XY plane, each segment tangent at angle theta
			local th = k * math.pi / 4
			prop({ Name = "Ring", Shape = Enum.PartType.Cylinder, Size = Vector3.new(side, 0.5, 0.5),
				CFrame = CFrame.new(pos + Vector3.new(math.cos(th) * a, math.sin(th) * a, 0)) * CFrame.Angles(0, 0, th + math.pi / 2),
				Color = C.brass, Material = METAL, Reflectance = 0.1 }, anchor)
		end
	end
	local ringTop = pos + Vector3.new(0, RING_R, 0)
	if craneBase then
		local armY = pos.Y + RING_R + 2.4
		local postTop = Vector3.new(craneBase.X, armY + 0.6, craneBase.Z)
		rod("CranePost", craneBase, postTop, 1.2, C.timber, WOOD, anchor, true)
		local root, tip = Vector3.new(craneBase.X, armY, craneBase.Z), Vector3.new(pos.X, armY, pos.Z)
		local flat = (tip - root).Unit
		rod("CraneJib", root - flat * 0.6, tip + flat * 0.8, 1, C.timber, WOOD, anchor, true)
		local drop = math.min(6, (armY - craneBase.Y) * 0.4)
		rod("CraneBrace", root - Vector3.new(0, drop, 0), root:Lerp(tip, 0.35), 0.7, C.timber, WOOD, anchor, true)
		rod("Chain", tip - Vector3.new(0, 0.5, 0), ringTop, 0.3, C.iron, METAL, anchor)
	else
		rod("Chain", ringTop + Vector3.new(0, 1.6, 0), ringTop, 0.3, C.iron, METAL, anchor)
		prop({ Name = "Hook", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 1.4, 1.4), CFrame = CFrame.new(ringTop + Vector3.new(0, 1.75, 0)) * UP,
			Color = C.iron, Material = METAL }, anchor)
	end
	return anchor
end

-- Rotation that tips a pad's UpVector `deg` deg toward flat direction `dir` (for angled bounce pads).
function Kit.tiltToward(dir: Vector3, deg: number): CFrame
	local flat = Vector3.new(dir.X, 0, dir.Z).Unit
	return CFrame.lookAt(Vector3.zero, flat) * CFrame.Angles(-math.rad(deg), 0, 0) -- lookAt forward is -Z; -angle about X tips +Y toward it
end

-- Invisible generous bounce hitbox (tag "BouncePad", attrs Power + BounceStyle); the visible prop rides inside it.
-- `tilt` rotates it (angled pads launch along UpVector x Power).
local function padHitbox(pos: Vector3, power: number, parent: Instance, tilt: CFrame?, size: Vector3, style: string): (BasePart, CFrame)
	local cf = CFrame.new(pos) * (tilt or CFrame.identity)
	local hit = part({ Name = "BouncePad", Size = size, CFrame = cf, Transparency = 1, CanCollide = true }, parent)
	hit:SetAttribute("Power", power)
	hit:SetAttribute("BounceStyle", style)
	CollectionService:AddTag(hit, "BouncePad")
	return hit, cf
end

-- Spotted red toadstool. Hitbox 10 x 1.8 x 10 centred on `pos` (top = pos + 0.9); the dome "Cap" crowns 0.3 above it
-- (feet sink in a touch = squish), cream gills + stem hang below (stem bottom pos - 6: floats fine over the void). 9 parts.
local DOTS = { { 0, 0 }, { 0, 1 }, { 1, 1 }, { 2, 1 }, { 3, 1 } } -- {angle step, ring}: top dot + 4 round the shoulder
function Kit.mushroom(pos: Vector3, power: number, parent: Instance, tilt: CFrame?): BasePart
	local hit, cf = padHitbox(pos, power, parent, tilt, Vector3.new(10, 1.8, 10), "Mushroom")
	prop({ Name = "Stem", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4.2, 4.2, 4.2), CFrame = cf * CFrame.new(0, -3.9, 0) * UP, Color = C.cream }, hit)
	prop({ Name = "Gills", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 9.4, 9.4), CFrame = cf * CFrame.new(0, -1.7, 0) * UP, Color = C.wall2 }, hit)
	ellipsoid({ Name = "Cap", Size = Vector3.new(10.5, 3.2, 10.5), CFrame = cf * CFrame.new(0, -0.4, 0), Color = C.mushroomRed }, hit)
	-- cap = ellipsoid centre -0.4, semi-axes 5.25 / 1.6: shoulder dots at r 3.3 sit at y -0.4 + 1.6/sqrt(1 - (3.3/5.25)^2) ~ 0.84, surface tilt ~ 14 deg
	for _, d in DOTS do
		local r = d[2] * 3.3
		ellipsoid({ Name = "Dot", Size = Vector3.new(2.3, 0.8, 2.3), Color = Color3.new(1, 1, 1),
			CFrame = cf * CFrame.Angles(0, d[1] * math.pi / 2 + 0.4, 0) * CFrame.new(0, if r > 0 then 0.74 else 1.05, -r) * CFrame.Angles(-math.rad(14 * d[2]), 0, 0) }, hit)
	end
	return hit
end

-- Backyard trampoline (Fable's seating ruling). Hitbox 10 x height x 10 centred on `pos` (height 1.4 default: Flow Lab / Kit.bounce
-- hitboxes stay byte-identical; C2/C3 pass 2.6 with pos = deck + 1.3). The bed top is ALWAYS flush with the hitbox top (+h/2):
-- Blender mesh at uniform 0.935 (10.4 wide x 2.57 tall) with its feet origin at top - 2.57 (on h 1.4 the bottom 1.17 of leg tucks
-- into the deck, ~1.07 of open air stays under the pad). Fallback: open 6-tube steel ring, 4 splayed legs down to the deck (no
-- under-disc), royal-blue vinyl pad, pale stitch ring, charcoal rubber "Mat" (WorldFX squashes it). No Neon. 13 parts.
function Kit.trampoline(pos: Vector3, power: number, parent: Instance, tilt: CFrame?, height: number?): BasePart
	local h = height or 1.4
	local hit, cf = padHitbox(pos, power, parent, tilt, Vector3.new(10, h, 10), "Trampoline")
	if visual("Trampoline", cf * CFrame.new(0, h / 2 - 2.57, 0), 0.935, hit) then
		return hit
	end
	local top, rubber = h / 2, Enum.Material.Rubber
	prop({ Name = "Pad", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 10.2, 10.2), CFrame = cf * CFrame.new(0, top - 0.15, 0) * UP,
		Color = C.vinyl }, hit)
	prop({ Name = "Stitch", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.33, 8.7, 8.7), CFrame = cf * CFrame.new(0, top - 0.155, 0) * UP,
		Color = Color3.fromHex("E8E2D2") }, hit)
	prop({ Name = "Mat", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.32, 8, 8), CFrame = cf * CFrame.new(0, top - 0.14, 0) * UP,
		Color = C.charcoal, Material = rubber }, hit)
	local ringY, R = top - 0.5, 5.15
	for k = 0, 5 do -- hexagon tube ring tucked under the pad edge
		local th = k * math.pi / 3
		local a = R * math.cos(math.pi / 6)
		prop({ Name = "Frame", Shape = Enum.PartType.Cylinder, Size = Vector3.new(R + 0.2, 0.4, 0.4),
			CFrame = cf * CFrame.Angles(0, th, 0) * CFrame.new(0, ringY, -a), Color = C.steel, Material = METAL }, hit)
	end
	for k = 0, 3 do -- legs splay from under the ring (r 4.5) out to the deck (r 5.3, y -h/2)
		local yaw = cf * CFrame.Angles(0, math.pi / 6 + k * math.pi / 2, 0)
		rod("Leg", yaw * Vector3.new(0, ringY - 0.1, -4.5), yaw * Vector3.new(0, -h / 2, -5.3), 0.4, C.steel, METAL, hit)
	end
	return hit
end

-- Back-compat bounce pad (Course0 etc.): mushroom by default, `style == "trampoline"` for the spring pad.
-- Note the hitbox top is now pos + 0.9 (mushroom) / pos + 0.7 (trampoline), was pos + 0.5.
function Kit.bounce(pos: Vector3, power: number, parent: Instance, tilt: CFrame?, style: string?): BasePart
	if style == "trampoline" then
		return Kit.trampoline(pos, power, parent, tilt)
	end
	return Kit.mushroom(pos, power, parent, tilt)
end

-- Stylised tree: Blender `asset` when named and present, else a warm trunk + a lumpy 6-lobe crown in 3 greens (7 parts, all props).
-- PuffyCloudTree is never used: its baked grey / candy TextureID ignores tinting (Fable C1 B2). Interim until the wave-2 tree mesh.
-- No `asset`: alternates the RoundTree_A / RoundTree_B meshes (art revamp, locked.md sec. 3), same fallback when they're missing.
local CROWN_LIGHT, CROWN_DEEP = Color3.fromHex("5ED47E"), Color3.fromHex("2FA352")
local treeN = 0
function Kit.tree(pos: Vector3, parent: Instance, scale: number?, asset: string?): Instance
	if not asset then
		treeN += 1
		asset = if treeN % 2 == 1 then "RoundTree_A" else "RoundTree_B"
	end
	if asset ~= "PuffyCloudTree" then
		local found = Kit.dress(asset :: string, pos, parent, scale)
		if found then
			return found
		end
	end
	local s = scale or 1
	local m = Instance.new("Model")
	m.Name = "Tree"
	prop({ Name = "Trunk", Shape = Enum.PartType.Cylinder, Size = Vector3.new(8, 1.8, 1.8) * s, CFrame = CFrame.new(pos + Vector3.new(0, 4 * s, 0)) * UP,
		Color = C.woodWarm }, m)
	for i, p in { { 0.2, 11.0, 0.1, 8.4, C.grass }, { -3.0, 8.6, 1.8, 6.6, CROWN_DEEP }, { 2.8, 9.0, -1.9, 6.8, CROWN_DEEP },
		{ 0.6, 8.2, -3.2, 6.0, C.grass }, { -1.2, 8.0, 3.2, 5.6, CROWN_DEEP }, { 0, 13.2, -0.6, 5.0, CROWN_LIGHT } } do
		ellipsoid({ Name = "Puff" .. i, Size = Vector3.new(p[4], p[4] * 0.7, p[4] * 0.92) * s, CFrame = CFrame.new(pos + Vector3.new(p[1], p[2], p[3]) * s),
			Color = p[5] }, m)
	end
	m.Parent = parent
	return m
end

-- Colourful pennant on a slate pole (2 parts, props, random yaw).
function Kit.banner(pos: Vector3, color: Color3, parent: Instance)
	local cf = CFrame.new(pos) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
	prop({ Name = "BannerPole", Shape = Enum.PartType.Cylinder, Size = Vector3.new(10, 0.5, 0.5), CFrame = cf * CFrame.new(0, 5, 0) * UP, Color = C.slate }, parent)
	prop({ Name = "Pennant", Size = Vector3.new(0.2, 2.8, 4.2), CFrame = cf * CFrame.new(0, 8.4, 2.3), Color = color }, parent)
end

-- Sculpted fallback banana (spec sec. 3.1 step 3): five overlapping golden segments on an arc + brown stem + dark tip. 7 parts.
local BANANA_DIA = { 0.5, 0.78, 0.9, 0.78, 0.5 }
local function sculptBanana(pose: CFrame, parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "Banana"
	local R = 1.5
	local function seg(theta: number, along: number): CFrame -- point on the arc, local X along the peel
		local c = Vector3.new(R * (0.85 - math.cos(theta)), R * math.sin(theta), 0)
		return pose * CFrame.new(c) * CFrame.Angles(0, 0, math.rad(90) - theta) * CFrame.new(along, 0, 0)
	end
	for k = -2, 2 do
		local d = BANANA_DIA[k + 3]
		ellipsoid({ Name = "Peel", Size = Vector3.new(1.0, d, d), CFrame = seg(math.rad(k * 24), 0), Color = Color3.fromHex("FFC83D"),
			Reflectance = 0.12 }, m)
	end
	prop({ Name = "Stem", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.55, 0.3, 0.3), CFrame = seg(math.rad(48), 0.6),
		Color = Color3.fromHex("8A5A1E") }, m)
	ellipsoid({ Name = "Tip", Size = Vector3.new(0.35, 0.25, 0.25), CFrame = seg(math.rad(-48), -0.5), Color = Color3.fromHex("3B2A14") }, m)
	m.Parent = parent
	return m
end

-- Invisible generous hitbox B# (tag "BananaSpin") carrying a real 3D banana: imported GoldenBanana mesh, else the sculpt.
-- No beam, no billboard: distance readability = Outline highlight (WorldFX enables the nearest 12) + light + sparkles.
function Kit.banana(i: number, pos: Vector3, folder: Instance)
	local hit = part({ Name = "B" .. i, Size = Vector3.new(3.5, 4.5, 3.5), CFrame = CFrame.new(pos), Transparency = 1,
		CanCollide = false, CanTouch = true, CanQuery = false }, folder)
	local pose = CFrame.new(pos) * CFrame.Angles(0, i * 0.7, math.rad(18))
	local model = visual("GoldenBanana", pose, 1.25, hit) or sculptBanana(pose, hit)
	local hl = Instance.new("Highlight")
	hl.Name, hl.Enabled = "Outline", false
	hl.FillTransparency, hl.OutlineTransparency = 1, 0.1
	hl.OutlineColor = Color3.fromHex("FFF3B0")
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = model
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = C.gold, 8, 0.9
	light.Parent = hit
	local att = Instance.new("Attachment")
	att.Parent = hit
	local sp = Instance.new("ParticleEmitter")
	sp.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sp.Color = ColorSequence.new(Color3.fromHex("FFE484"))
	sp.LightEmission, sp.Rate, sp.Lifetime = 1, 4, NumberRange.new(0.8, 1.4)
	sp.Speed, sp.SpreadAngle = NumberRange.new(0.6, 1.4), Vector2.new(180, 180)
	sp.Size = NumberSequence.new(0.22, 0)
	sp.Parent = att
	CollectionService:AddTag(hit, "BananaSpin")
	return hit
end

-- Grounded wooden signboard: timber board between two chunky posts standing on the deck at (x, topY, z), text on a SurfaceGui on
-- both faces (no floating text). `facing` = where the front looks (default +Z); board width follows the text unless `width`. 3 parts.
function Kit.sign(text: string, x: number, topY: number, z: number, parent: Instance, facing: Vector3?, width: number?)
	local f = facing or Vector3.zAxis
	local base = CFrame.lookAt(Vector3.new(x, topY, z), Vector3.new(x, topY, z) + Vector3.new(f.X, 0, f.Z))
	local w = width or math.clamp((utf8.len(text) or #text) * 0.3, 5, 9)
	local board = prop({ Name = "Sign", Size = Vector3.new(w, 2.6, 0.32), CFrame = base * CFrame.new(0, 3.9, 0),
		Color = Color3.fromHex("FFF1CF"), Material = Enum.Material.Plaster, Variant = "L2_Stucco" }, parent)
	for _, s in { -1, 1 } do
		local xPost = s * (w / 2 + 0.22)
		prop({ Name = "SignPost", Size = Vector3.new(0.48, 5.68, 0.52), CFrame = base * CFrame.new(xPost, 2.84, 0),
			Color = Color3.fromHex("B47142"), Material = Enum.Material.WoodPlanks, Variant = "L2_Planks" }, parent)
		prop({ Name = "Rail", Size = Vector3.new(w + 1.18, 0.28, 0.57), CFrame = base * CFrame.new(0, 3.9 + s * 1.4, 0),
			Color = Color3.fromHex("D59954"), Material = Enum.Material.WoodPlanks, Variant = "L2_Planks" }, parent)
		prop({ Name = "Binding", Size = Vector3.new(0.55, 0.25, 0.58), CFrame = base * CFrame.new(xPost, 2.2, 0), Color = Color3.fromHex("2FB8A6") }, parent)
	end
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g = Instance.new("SurfaceGui")
		g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = face, Enum.SurfaceGuiSizingMode.PixelsPerStud, 64, 0.12
		local t = Instance.new("TextLabel")
		t.Size, t.Position = UDim2.fromScale(0.92, 0.8), UDim2.fromScale(0.04, 0.1)
		t.BackgroundTransparency, t.Font, t.TextScaled = 1, Enum.Font.FredokaOne, true
		t.Text, t.TextColor3 = text, Color3.fromHex("392542")
		local st = Instance.new("UIStroke")
		st.Color, st.Thickness = Color3.fromHex("FFF9E5"), 1
		st.Parent = t
		t.Parent = g
		g.Parent = board
	end
	return board
end

-- Checkpoint CP#: flush matte stone floor medallion (top 0.05 above `top`, a point on the ground) with a brass inset disc.
-- No glow plate; never trips you (spec sec. 2.8). 2 parts.
function Kit.checkpoint(i: number, top: Vector3, parent: Instance)
	local cf = CFrame.new(top - Vector3.new(0, 0.1, 0)) * UP
	local cp = prop({ Name = "CP" .. i, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 8, 8), CFrame = cf, Color = C.medallion }, parent)
	cp:SetAttribute("Index", i)
	prop({ Name = "Inset", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.32, 3.2, 3.2), CFrame = cf, Color = C.brass, Material = METAL }, cp)
	return cp
end

-- Hanging lantern, origin = its top iron ring (the Sway hinge), body hangs 3.4 below. Mesh when imported (Glass -> amber Neon),
-- else iron hood + amber Neon glass + flared tassel. Warm PointLight; tagged "Sway" (WorldFX swings it, flickers the light).
-- `bracketDir` (wall -> lantern) adds a static timber wall arm + brace, outside the swinging Model. 3 (+2) parts.
function Kit.hangingLantern(pos: Vector3, parent: Instance, bracketDir: Vector3?): Instance
	local m = visual("HangingLantern", CFrame.new(pos), 1, parent)
	local glass: BasePart? = nil
	if m then
		for _, p in partsOf(m) do
			if p.Name == "Glass" or p.Name == "HangingLantern_Glass" then
				p.Material, p.Color = NEON, C.lantern
				glass = p
			end
		end
	else
		local model = Instance.new("Model")
		model.Name = "HangingLantern"
		local cf = CFrame.new(pos)
		prop({ Name = "Hood", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.7, 1.6, 1.6), CFrame = cf * CFrame.new(0, -0.35, 0) * UP, Color = C.iron,
			Material = METAL }, model)
		glass = prop({ Name = "Glass", Size = Vector3.new(1.05, 1.5, 1.05), CFrame = cf * CFrame.new(0, -1.45, 0), Color = C.lantern, Material = NEON }, model)
		ellipsoid({ Name = "Tassel", Size = Vector3.new(0.7, 1.3, 0.7), CFrame = cf * CFrame.new(0, -2.75, 0), Color = Color3.fromHex("C8A878") }, model)
		model.Parent = parent
		m = model
	end
	local lamp = m :: Instance
	glowLight(glass or lamp, C.lantern, 1.6, 22)
	lamp:SetAttribute("AngleDeg", 6)
	lamp:SetAttribute("Period", 3)
	CollectionService:AddTag(lamp, "Sway")
	if bracketDir then
		local flat = Vector3.new(bracketDir.X, 0, bracketDir.Z).Unit
		local wall = pos - flat * 2.6 + Vector3.new(0, 0.25, 0)
		rod("Bracket", wall, pos + flat * 0.4 + Vector3.new(0, 0.25, 0), 0.5, C.timber, WOOD, parent, true)
		rod("BracketBrace", wall - Vector3.new(0, 1.8, 0), wall + flat * 1.6, 0.35, C.timber, WOOD, parent, true)
	end
	return lamp
end

-- Bioluminescent fungi cluster at pos (ground point). Mesh FungiCluster_<variant> when imported (Caps -> teal Neon), else a mossy
-- mound + 3 cream stems + 3 teal Neon caps. Soft teal PointLight; tagged "GlowBreathe" (WorldFX breathes it, lights the 4
-- nearest). Keep clusters away from the red bounce toadstools. 7 parts.
local SHROOMS = { { 0.3, 0.2, 1.7, 1.5 }, { -0.7, 0.4, 1.2, 1.1 }, { 0.5, -0.8, 0.9, 0.85 } } -- x, z, stem h, cap dia
function Kit.fungi(pos: Vector3, parent: Instance, variant: string?, scale: number?): Instance
	local s = scale or 1
	local m = visual("FungiCluster_" .. (variant or "A"), CFrame.new(pos) * CFrame.Angles(0, math.random() * math.pi * 2, 0), s, parent)
	local cap: BasePart? = nil
	if m then
		for _, p in partsOf(m) do
			if p.Name == "Caps" or string.match(p.Name, "^FungiCluster_%w+_Caps$") then
				p.Material, p.Color = NEON, C.fungi
				cap = p
			end
		end
	else
		local model = Instance.new("Model")
		model.Name = "FungiCluster"
		ellipsoid({ Name = "Mound", Size = Vector3.new(3.6, 1.3, 3.1) * s, CFrame = CFrame.new(pos + Vector3.new(0, 0.2 * s, 0)), Color = Color3.fromHex("4C6B47") }, model)
		for _, f in SHROOMS do
			local base = pos + Vector3.new(f[1], 0, f[2]) * s
			prop({ Name = "Stem", Shape = Enum.PartType.Cylinder, Size = Vector3.new(f[3], 0.32, 0.32) * s, CFrame = CFrame.new(base + Vector3.new(0, f[3] / 2 * s, 0)) * UP,
				Color = Color3.fromHex("F3EBD8") }, model)
			cap = ellipsoid({ Name = "Caps", Size = Vector3.new(f[4], f[4] * 0.45, f[4]) * s, CFrame = CFrame.new(base + Vector3.new(0, f[3] * s, 0)),
				Color = C.fungi, Material = NEON }, model)
		end
		model.Parent = parent
		m = model
	end
	local cluster = m :: Instance
	glowLight(cap or cluster, C.fungi, 1.1, 14)
	cluster:SetAttribute("Period", 4)
	CollectionService:AddTag(cluster, "GlowBreathe")
	return cluster
end

-- Cliff skirt module. `cf` = top-centre of its flat back plane on a deck/outer face, +Z pointing OUT (away from the face).
-- CliffSkirt_<variant> mesh (20 x 18 x ~5.5 at scale 1, tileable ends) recoloured via its Rock / Grass objects; fallback = a
-- 0.15-proud grass lip over one tapered faceted rock wedge (overhang lip 1.2 down, tapering back to the face 18/scale down;
-- the variant skews its width / yaw so neighbours don't repeat). `width` (default 20/scale) stretches the module along its face only,
-- so one height can tile any run. Non-colliding / non-query. 2 parts.
function Kit.cliffSkirt(cf: CFrame, parent: Instance, variant: string?, rockColor: Color3?, grassColor: Color3?, scale: number?, width: number?): Instance?
	local s = scale or 1
	local w = width or 20 * s
	local rock, grass = rockColor or Color3.fromHex("B89572"), grassColor or Color3.fromHex("5EC468")
	local m = visual("CliffSkirt_" .. (variant or "A"), cf, s, parent)
	if m then
		local k = w / (20 * s)
		for _, p in partsOf(m) do
			if k ~= 1 then -- assumes each MeshPart's local X runs along the module: check on first import
				local rel = cf:ToObjectSpace(p.CFrame)
				p.Size = Vector3.new(p.Size.X * k, p.Size.Y, p.Size.Z)
				p.CFrame = cf * CFrame.new(rel.X * k, rel.Y, rel.Z) * rel.Rotation
			end
			if string.find(p.Name, "Rock") then
				p.Color = rock
			elseif string.find(p.Name, "Grass") then
				p.Color = grass
			end
		end
		return m
	end
	prop({ Name = "CliffGrass", Size = Vector3.new(w, 1.2, 0.6), CFrame = cf * CFrame.new(0, -0.6, -0.15), Color = grass }, parent)
	-- Rx(pi) flips a wedge so its right angle sits at (back, top): top face juts out `d`, the slope tapers back to the face below
	local yaw = if variant == "B" then 4 elseif variant == "C" then -4 else 0
	local d, h = 4.2 * s, 18 * s - 1.2
	prop({ Class = "WedgePart", Name = "CliffRock", Size = Vector3.new(if variant == "A" then w else w * 0.94, h, d),
		CFrame = cf * CFrame.new(0, -1.2 - h / 2, d / 2) * CFrame.Angles(0, math.rad(yaw), 0) * CFrame.Angles(math.pi, 0, 0), Color = rock }, parent)
	return nil
end

-- Festoon: dark cord sagging from a to b with `bulbCount` (6) warm Neon bulbs on tiny dark sockets. The cord is Beams between
-- the sockets (no parts); no PointLights. 2 + 2/n parts.
function Kit.stringLights(a: Vector3, b: Vector3, parent: Instance, bulbCount: number?)
	local n = bulbCount or 6
	local sag = math.max(1, (b - a).Magnitude * 0.07)
	local function at(t: number): Vector3
		return a:Lerp(b, t) - Vector3.new(0, 4 * sag * t * (1 - t), 0)
	end
	local cord = Color3.fromHex("2A2622")
	local prev: Attachment? = nil
	local function link(p: BasePart, off: Vector3)
		local att = Instance.new("Attachment")
		att.Position = off
		att.Parent = p
		if prev then
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = prev, att
			beam.Width0, beam.Width1, beam.FaceCamera, beam.Segments = 0.09, 0.09, true, 2
			beam.Color, beam.Transparency, beam.LightInfluence = ColorSequence.new(cord), NumberSequence.new(0), 1
			beam.CurveSize0, beam.CurveSize1 = 0, 0
			beam.Parent = p
		end
		prev = att
	end
	link(prop({ Name = "LightHook", Size = Vector3.new(0.3, 0.3, 0.3), CFrame = CFrame.new(a), Color = C.iron, Material = METAL }, parent), Vector3.zero)
	for i = 1, n do
		local p = at(i / (n + 1))
		local socket = prop({ Name = "Socket", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.26, 0.2, 0.2), CFrame = CFrame.new(p - Vector3.new(0, 0.13, 0)) * UP,
			Color = cord, CastShadow = false }, parent)
		link(socket, Vector3.new(0.13, 0, 0)) -- the socket's local +X is world up (UP turn): attach at its top
		prop({ Name = "Bulb", Shape = Enum.PartType.Ball, Size = Vector3.new(0.42, 0.42, 0.42), CFrame = CFrame.new(p - Vector3.new(0, 0.44, 0)), Color = C.bulb,
			Material = NEON, CastShadow = false }, parent)
	end
	link(prop({ Name = "LightHook", Size = Vector3.new(0.3, 0.3, 0.3), CFrame = CFrame.new(b), Color = C.iron, Material = METAL }, parent), Vector3.zero)
end

-- Waterfall-foot mist: invisible marker with a soft white ParticleEmitter, tagged "WaterFlow" (WorldFX only runs it up close). 1 part.
function Kit.waterfallMist(pos: Vector3, parent: Instance): BasePart
	local p = prop({ Name = "Mist", Size = Vector3.new(4, 1, 4), CFrame = CFrame.new(pos), Transparency = 1, CastShadow = false }, parent)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.new(1, 1, 1))
	e.LightEmission, e.Rate, e.Lifetime = 0.2, 6, NumberRange.new(2, 3)
	e.Speed, e.SpreadAngle = NumberRange.new(1, 2.5), Vector2.new(40, 40)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 5) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
	e.Parent = p
	CollectionService:AddTag(p, "WaterFlow")
	return p
end

-- Matte stone start medallion (contract: Model.Start; Name / Shape / Size / CFrame are checksum rows, never change them) with a brass
-- inset, framed by 4 matte strips of the same stone (Fable P2: no light frame, no fried egg), children of the disc. `facing` adds a timber start gate with bunting across the
-- run direction (posts 7.2 either side of the centre). 6 parts (+10 with the gate).
function Kit.start(top: Vector3, parent: Instance, facing: Vector3?)
	local disc = part({ Name = "Start", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 12, 12), CFrame = CFrame.new(top + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = C.medallion, Material = SMOOTH }, parent)
	prop({ Name = "Inset", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.62, 4.4, 4.4), CFrame = disc.CFrame, Color = C.brass, Material = METAL }, disc)
	for k = 0, 3 do
		prop({ Name = "Frame", Size = Vector3.new(12.6, 0.2, 0.3), CFrame = CFrame.new(top + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, k * math.pi / 2, 0) * CFrame.new(0, 0, 6.15),
			Color = C.medallion, Material = Enum.Material.Slate, CastShadow = false }, disc)
	end
	if facing then
		local base = CFrame.lookAt(top, top + Vector3.new(facing.X, 0, facing.Z))
		for _, s in { -1, 1 } do
			prop({ Name = "GatePost", Size = Vector3.new(0.9, 9, 0.9), CFrame = base * CFrame.new(s * 7.2, 4.5, 0), Color = C.timber, Material = WOOD }, disc)
		end
		prop({ Name = "GateBeam", Size = Vector3.new(15.6, 0.9, 0.9), CFrame = base * CFrame.new(0, 9.2, 0), Color = C.timber, Material = WOOD }, disc)
		for k = -3, 3 do
			prop({ Name = "Bunting", Size = Vector3.new(1.3, 1.5, 0.1), CFrame = base * CFrame.new(k * 2, 8, 0),
				Color = ({ C.lantern, C.aquaTile, C.plaster })[k % 3 + 1] }, disc)
		end
	end
	return disc
end

-- Soft far-below cloud puffs (visual). Smooth white reads as "cloud"; textured Snow read as grey boulders.
function Kit.cloudSea(center: Vector3, rMin: number, rMax: number, n: number, seed: number, parent: Instance, color: Color3?)
	local sea = Instance.new("Folder")
	sea.Name = "CloudSea"
	sea.Parent = parent
	local rng = Random.new(seed)
	for _ = 1, n do
		local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(rMin, rMax)
		local s = rng:NextNumber(70, 160)
		ellipsoid({ Name = "Cloud", Size = Vector3.new(s, s * 0.6, s), CFrame = CFrame.new(center + Vector3.new(math.cos(a) * r, -rng:NextNumber(0, 30), math.sin(a) * r)),
			Color = color or C.cloud, Transparency = 0.08, CastShadow = false }, sea)
	end
	return sea
end

-- -- Trim helpers. All props: no collide / touch / query. --

-- Matte light-stone trim line (was a neon glow line): ledge edges, start rings. 1 part.
function Kit.glow(cf: CFrame, size: Vector3, parent: Instance): BasePart
	return prop({ Name = "Glow", Size = size, CFrame = cf, Color = C.stone, CastShadow = false }, parent)
end

-- `count` matte stone floor chevrons (>>) from `from` along flat `dir`, 3 studs apart, sitting on the surface. 2 parts each.
function Kit.chevrons(from: Vector3, dir: Vector3, count: number, parent: Instance)
	local f = Vector3.new(dir.X, 0, dir.Z).Unit
	for k = 0, count - 1 do
		local base = CFrame.lookAt(from + f * (k * 3) + Vector3.new(0, 0.06, 0), from + f * (k * 3 + 1) + Vector3.new(0, 0.06, 0))
		for _, side in { -1, 1 } do
			Kit.glow(base * CFrame.new(side * 0.85, 0, 0) * CFrame.Angles(0, side * math.rad(35), 0), Vector3.new(0.5, 0.12, 2.4), parent).Name = "Chevron"
		end
	end
end

-- Firefly zone: invisible marker that WorldFX fills with drifting, twinkling gold fireflies within `radius`. 1 part.
function Kit.fireflies(pos: Vector3, radius: number, parent: Instance): BasePart
	local z = prop({ Name = "Fireflies", Size = Vector3.one, CFrame = CFrame.new(pos), Transparency = 1, CastShadow = false }, parent)
	z:SetAttribute("Radius", radius)
	CollectionService:AddTag(z, "FireflyZone")
	return z
end

-- Fresh Workspace.Maps.<name> model with Bananas / Checkpoints / Geometry / Decor folders (old copy destroyed).
-- Not parented yet: the builder parents it when done so half-built maps never replicate.
function Kit.newMap(name: string)
	local maps = workspace:FindFirstChild("Maps") or Instance.new("Folder")
	maps.Name = "Maps"
	maps.Parent = workspace
	local old = maps:FindFirstChild(name)
	local m = Instance.new("Model")
	m.Name = name
	if old then -- it goes when the new one stands: a build that fails half way must leave you what you had
		m.AncestryChanged:Once(function() old:Destroy() end)
	end
	local f = {}
	for _, n in { "Bananas", "Checkpoints", "Geometry", "Decor" } do
		f[n] = Instance.new("Folder")
		f[n].Name = n
		f[n].Parent = m
	end
	return m, maps, f
end

return Kit
