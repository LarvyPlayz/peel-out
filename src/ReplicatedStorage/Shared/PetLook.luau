--!strict
-- PetLook: builds each pet kind as a small original critter Model from parts (client-side cosmetic only).
-- A pet must read as a little creature, never a glowing ball: rounded body + big head, big eyes, muzzle,
-- ears / wings / tail / antlers. Rarity is a restrained accent on a neck collar:
--   Common none, Rare cyan collar, Epic lavender collar + soft sparkle,
--   Legendary pink glowing collar + sparkle + small light, Mythic slow pastel-rainbow collar (PetLook.shimmer).
-- Gold (#FFC83D) is for bananas only: no part of a pet is gold (asserted in _selfTest).
-- Add a kind: one row in LOOKS keyed by the Config.Pets.Kinds kind id (see docs/ship/builder-D.md).
local HttpService = game:GetService("HttpService")

local Config = require(script.Parent.Config)

local PetLook = {}

local V = Vector3.new
local function hex(h: string): Color3
	return Color3.fromHex(h)
end

type Look = {
	body: Color3,
	muzzle: Color3,
	ears: string, -- pointy | round | long | floppy | tuft | big | none
	tail: string, -- puff | long | fluffy | thin | fluke | none
	wings: string, -- feather | bat | fin | flipper | none
	top: string, -- antlers | horns | mane | none
	accent: Color3?, -- antlers / horns / mane / bat-wing colour (body colour when nil)
}

-- stylua: ignore
local LOOKS: { [string]: Look } = {
	puffling = { body = hex("F7F9FF"), muzzle = hex("FFE3EC"), ears = "none", tail = "puff", wings = "feather", top = "none" },
	pebble_pup = { body = hex("D8D3E0"), muzzle = hex("F7F3FA"), ears = "floppy", tail = "puff", wings = "none", top = "none" },
	kitefin = { body = hex("A6E3DA"), muzzle = hex("E2F7F3"), ears = "none", tail = "fluke", wings = "fin", top = "none" },
	prism_frog = { body = hex("BFE8C8"), muzzle = hex("EAF8EC"), ears = "none", tail = "none", wings = "flipper", top = "none" },
	breezy_fox = { body = hex("F4A98C"), muzzle = hex("FFF4E0"), ears = "pointy", tail = "fluffy", wings = "none", top = "none" },
	geode_bat = { body = hex("9C86B8"), muzzle = hex("D9CCEB"), ears = "big", tail = "none", wings = "bat", top = "none", accent = hex("7A6496") },
	storm_owl = { body = hex("B9B3D6"), muzzle = hex("E8E4F4"), ears = "tuft", tail = "none", wings = "feather", top = "none" },
	crystal_stag = { body = hex("F2E2D0"), muzzle = hex("FFF8F0"), ears = "pointy", tail = "puff", wings = "none", top = "antlers", accent = hex("A8E6F0") },
	comet_cat = { body = hex("E89AB0"), muzzle = hex("FFE3EC"), ears = "pointy", tail = "long", wings = "none", top = "none" },
	aurora_drake = { body = hex("B8D4EC"), muzzle = hex("EAF3FB"), ears = "none", tail = "long", wings = "bat", top = "horns", accent = hex("C9B8E8") },
}
local FALLBACK: Look = { body = hex("E6E0EE"), muzzle = hex("F7F3FA"), ears = "round", tail = "puff", wings = "none", top = "none" }

local EYE = hex("2B2033")
local SHINE = Color3.new(1, 1, 1)

-- label / accent colour per rarity (Mythic shimmers at runtime; this is its resting tint)
PetLook.RarityColor = {
	Common = hex("9FD8AE"),
	Rare = hex("5BE7FF"),
	Epic = hex("B79BE8"),
	Legendary = hex("FF7AC8"),
	Mythic = hex("C98BDB"),
} :: { [string]: Color3 }

PetLook.MaxParts = 16
PetLook.SlotRadius = 3.5 -- studs from the owner
PetLook.SlotArc = 0.6 -- radians between neighbouring pets

-- one-sided feature tables (mirrored for s = +1 / -1); roll tilts the top outward
-- stylua: ignore
local EARS: { [string]: { size: Vector3, pos: Vector3, roll: number } } = {
	pointy = { size = V(0.26, 0.5, 0.14), pos = V(0.3, 1.12, -0.25), roll = 0.3 },
	round = { size = V(0.38, 0.38, 0.12), pos = V(0.42, 1.05, -0.2), roll = 0.5 },
	long = { size = V(0.22, 0.85, 0.14), pos = V(0.2, 1.38, -0.15), roll = 0.12 },
	floppy = { size = V(0.24, 0.55, 0.14), pos = V(0.58, 0.55, -0.25), roll = -0.35 },
	tuft = { size = V(0.16, 0.34, 0.1), pos = V(0.33, 1.08, -0.3), roll = 0.55 },
	big = { size = V(0.46, 0.62, 0.1), pos = V(0.45, 1.2, -0.2), roll = 0.45 },
}
-- stylua: ignore
local WINGS: { [string]: { size: Vector3, pos: Vector3, roll: number } } = {
	feather = { size = V(0.16, 0.6, 0.85), pos = V(0.52, 0.05, 0.1), roll = 0.25 },
	bat = { size = V(0.95, 0.08, 0.6), pos = V(0.8, 0.25, 0.1), roll = 0.35 },
	fin = { size = V(1.3, 0.1, 0.85), pos = V(0.85, 0, 0.1), roll = 0.15 },
	flipper = { size = V(0.5, 0.1, 0.28), pos = V(0.48, -0.28, -0.1), roll = -0.4 },
}
-- stylua: ignore
local TAILS: { [string]: { size: Vector3, cf: CFrame } } = {
	puff = { size = V(0.42, 0.42, 0.42), cf = CFrame.new(0, 0.05, 0.55) },
	long = { size = V(0.14, 0.14, 1.0), cf = CFrame.new(0, 0.3, 0.85) * CFrame.Angles(-0.5, 0, 0) },
	fluffy = { size = V(0.42, 0.42, 0.95), cf = CFrame.new(0, 0.4, 0.8) * CFrame.Angles(-0.7, 0, 0) },
	thin = { size = V(0.07, 0.07, 1.0), cf = CFrame.new(0, 0.1, 0.95) * CFrame.Angles(-0.25, 0, 0) },
	fluke = { size = V(1.0, 0.12, 0.38), cf = CFrame.new(0, 0.12, 0.72) },
}

local function part(model: Model, name: string, size: Vector3, cf: CFrame, color: Color3, round: boolean?): BasePart
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	if round ~= false then
		local mesh = Instance.new("SpecialMesh") -- sphere mesh stretched to Size = an ellipsoid
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	else
		p.Shape = Enum.PartType.Cylinder
	end
	p.Parent = model
	return p
end

local function pair(model: Model, name: string, f: { size: Vector3, pos: Vector3, roll: number }, color: Color3)
	for _, s in { 1, -1 } do
		part(model, name, f.size, CFrame.new(f.pos.X * s, f.pos.Y, f.pos.Z) * CFrame.Angles(0, 0, -f.roll * s), color)
	end
end

function PetLook.lookFor(kindId: string): Look
	return LOOKS[kindId] or FALLBACK
end

-- display name, rarity and +% banana bonus from Config.Pets.Kinds (Builder B); unknown ids get a readable fallback
function PetLook.info(kindId: string): (string, string, number)
	local pets = (Config :: any).Pets
	local kind = pets and pets.Kinds and pets.Kinds[kindId]
	if typeof(kind) == "table" then
		return tostring(kind.name or kindId), tostring(kind.rarity or "Common"), math.round((tonumber(kind.bonus) or 0) * 100)
	end
	return (string.gsub(kindId, "_", " ")), "Common", 0
end

-- Mythic collar tint: slow pastel rainbow that skips the gold hue band (gold = bananas only)
function PetLook.shimmer(t: number): Color3
	return Color3.fromHSV((0.17 + (t * 0.06 % 1) * 0.92) % 1, 0.4, 1)
end

function PetLook.isGold(c: Color3): boolean
	local h, s, v = c:ToHSV()
	return h >= 0.09 and h <= 0.17 and s >= 0.45 and v >= 0.6
end

-- follow slot i of n in the owner's flat local space (+Z = behind the owner): a small arc behind/beside
function PetLook.slot(i: number, n: number): Vector3
	local a = (i - (n + 1) / 2) * PetLook.SlotArc
	return Vector3.new(math.sin(a) * PetLook.SlotRadius, 0, math.cos(a) * PetLook.SlotRadius)
end

-- "EquippedPets" attribute (JSON array of kind ids) -> at most `max` kind ids; anything malformed is dropped
function PetLook.parseEquipped(raw: any, max: number): { string }
	local out: { string } = {}
	if typeof(raw) ~= "string" then
		return out
	end
	local ok, list = pcall(HttpService.JSONDecode, HttpService, raw)
	if ok and typeof(list) == "table" then
		for _, k in list :: { any } do
			if typeof(k) == "string" and #k <= 64 and #out < max then
				table.insert(out, k)
			end
		end
	end
	return out
end

-- Builds the critter facing -Z with its Body at the origin (PrimaryPart). Not parented.
function PetLook.build(kindId: string, rarity: string?): Model
	local look = PetLook.lookFor(kindId)
	local r = rarity or select(2, PetLook.info(kindId))
	local m = Instance.new("Model")
	m.Name = kindId
	m:SetAttribute("Rarity", r)
	local accent = look.accent or look.body

	local body = part(m, "Body", V(0.95, 0.8, 1.0), CFrame.identity, look.body)
	m.PrimaryPart = body
	part(m, "Head", V(1.1, 1.0, 1.0), CFrame.new(0, 0.6, -0.25), look.body)
	part(m, "Muzzle", V(0.5, 0.3, 0.22), CFrame.new(0, 0.45, -0.67), look.muzzle)
	for _, s in { 1, -1 } do
		part(m, "Eye", V(0.24, 0.32, 0.12), CFrame.new(0.24 * s, 0.66, -0.7), EYE)
		part(m, "Shine", V(0.09, 0.09, 0.05), CFrame.new(0.2 * s, 0.74, -0.76), SHINE)
	end
	if EARS[look.ears] then
		pair(m, "Ear", EARS[look.ears], look.body)
	end
	if WINGS[look.wings] then
		pair(m, "Wing", WINGS[look.wings], if look.wings == "bat" then accent else look.body)
	end
	local tail = TAILS[look.tail]
	if tail then
		part(m, "Tail", tail.size, tail.cf, look.body)
	end
	if look.top == "antlers" then
		for _, s in { 1, -1 } do
			part(m, "Antler", V(0.7, 0.09, 0.09), CFrame.new(0.28 * s, 1.35, -0.2) * CFrame.Angles(0, 0, s * (math.pi / 2 - 0.45)), accent, false)
		end
	elseif look.top == "horns" then
		for _, s in { 1, -1 } do
			part(m, "Horn", V(0.14, 0.4, 0.14), CFrame.new(0.25 * s, 1.2, -0.1) * CFrame.Angles(0.4, 0, -0.3 * s), accent)
		end
	elseif look.top == "mane" then
		part(m, "Mane", V(1.55, 1.45, 0.55), CFrame.new(0, 0.6, 0.05), accent)
	end

	if r ~= "Common" then
		local tint = PetLook.RarityColor[r] or PetLook.RarityColor.Rare
		local collar = part(m, "Collar", V(1.02, 0.18, 1.0), CFrame.new(0, 0.22, -0.15), tint)
		if r == "Legendary" or r == "Mythic" then
			collar.Material = Enum.Material.Neon
			local light = Instance.new("PointLight")
			light.Color = tint
			light.Range = 5
			light.Brightness = 0.8
			light.Shadows = false
			light.Parent = collar
		end
		if r == "Mythic" then
			collar:SetAttribute("Shimmer", true)
		end
		if r ~= "Rare" then
			local att = Instance.new("Attachment")
			att.Position = V(0, 0.4, 0)
			att.Parent = body
			local fx = Instance.new("ParticleEmitter")
			fx.Color = ColorSequence.new(if r == "Mythic" then Color3.new(1, 1, 1) else tint)
			fx.Rate = 3
			fx.Lifetime = NumberRange.new(0.8, 1.4)
			fx.Speed = NumberRange.new(0.3, 0.6)
			fx.SpreadAngle = Vector2.new(180, 180)
			fx.Size = NumberSequence.new(0.14, 0)
			fx.LightEmission = 0.6
			fx.Parent = att
		end
	end
	return m
end

function PetLook._selfTest()
	assert(PetLook.isGold(hex("FFC83D")), "gold detector sees banana gold")
	local ids: { string } = { "__unknown_kind__" }
	for id in LOOKS do
		table.insert(ids, id)
	end
	local pets = (Config :: any).Pets
	if pets and pets.Kinds then
		for id, kind in pets.Kinds do
			assert(LOOKS[id], "pet kind has a designed look: " .. tostring(id))
			assert(PetLook.RarityColor[kind.rarity], "rarity has a colour: " .. tostring(kind.rarity))
		end
	end
	for _, id in ids do
		for rarity in PetLook.RarityColor do
			local m = PetLook.build(id, rarity)
			local n = 0
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") then
					n += 1
					assert(d.Anchored and not d.CanCollide and not d.CanQuery and not d.CanTouch and d.Massless, "pet parts are inert")
					assert(not d.CastShadow, "pet parts cast no shadow")
					assert(not PetLook.isGold(d.Color), "no gold on pet " .. id .. "." .. d.Name)
				end
			end
			assert(n >= 6 and n <= PetLook.MaxParts, "part budget for " .. id)
			assert(m.PrimaryPart and m.PrimaryPart.CFrame == CFrame.identity, "body at the origin")
			m:Destroy()
		end
	end
	for t = 0, 40, 0.25 do
		assert(not PetLook.isGold(PetLook.shimmer(t)), "mythic shimmer skips gold")
	end
	for n = 1, 5 do
		local sumX = 0
		for i = 1, n do
			local a = PetLook.slot(i, n)
			sumX += a.X
			assert(a.Z > 0, "slots sit behind the owner")
			for j = i + 1, n do
				assert((a - PetLook.slot(j, n)).Magnitude > 1.5, "slots do not overlap")
			end
		end
		assert(math.abs(sumX) < 1e-6, "slots are symmetric")
	end
	assert(#PetLook.parseEquipped('["a","b",3,"c","d","e","f"]', 5) == 5, "parse caps and drops non-strings")
	assert(#PetLook.parseEquipped("not json", 5) == 0 and #PetLook.parseEquipped(nil, 5) == 0, "parse survives junk")
	print("[SelfTest] PetLook passed")
end

return PetLook
