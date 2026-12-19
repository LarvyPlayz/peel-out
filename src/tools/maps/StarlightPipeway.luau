-- Starlight Pipeway: Flagship Nintendo/Steam Showcase Course
-- Run in Edit mode after syncing scripts. Optional loader args allow offline Lune validation.
-- Layout (origin 2400, 260, 8200), forward = -Z:
--   Beat 1 (Ki):    Sunlit sky-temple terrace -> safe 3-star Pull-Star arc over wide catch deck
--   Beat 2 (Sho):   5-star Pull-Star chain threading coral-gold plasma beams -> 3-enemy stomp arena
--   Beat 3 (Ten):   Odyssey 3D->2D carved sandstone cliff mural (EntryPipe -> 2D mural -> ExitPipe)
--   Beat 4 (Ketsu): Anti-Gravity Crystal Flip ceiling runway -> Return Gate -> 3-star finale summit
local fetch, _C = ...
local offline = fetch ~= nil
if not offline then
	assert(not game:GetService("RunService"):IsRunning(), "Build StarlightPipeway in Edit mode")
	fetch = function(path)
		local url = "http://127.0.0.1:34873/" .. path .. ".luau?t=" .. os.clock()
		return assert(loadstring(game:GetService("HttpService"):GetAsync(url), path))()
	end
end

local Kit = fetch("tools/maps/Kit")
local FK = fetch("tools/maps/FeatureKit")(Kit)
local part, prop = Kit.part, Kit.prop
local V, CF, hex = Vector3.new, CFrame.new, Color3.fromHex

local O = V(2400, 260, 8200)
local function L(x, y, z)
	return O + V(x, y, z)
end

local STONE = hex("E8CFA0")
local STONE_DARK = hex("C9A674")
local CREAM = hex("FFF3D6")
local TEAL = hex("2FB8A6")
local AQUA = hex("5BE7FF")
local GOLD = hex("FFD45C")
local AMETHYST = hex("A474EC")
local GRASS = hex("78BA5B")
local SLATE, SMOOTH, NEON, GLASS = Enum.Material.Slate, Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Glass

local map, maps, M = Kit.newMap("StarlightPipeway")
map:SetAttribute("DisplayName", "Starlight Pipeway")
map:SetAttribute("LightingPreset", "STARLIGHT")
map:SetAttribute("MapKind", "Course")
map:SetAttribute("BananaCount", 15)

local geo, deco = M.Geometry, M.Decor
local goldenFolder = Instance.new("Folder")
goldenFolder.Name = "Goldens"
goldenFolder.Parent = map

local function variant(p, name)
	p.MaterialVariant = name
	return p
end

local function templeDeck(name, x0, x1, z0, z1, top, color, thick)
	local h = thick or 6
	local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
	local sx, sz = x1 - x0, z1 - z0
	local p = variant(part({
		Name = name,
		Size = V(sx, h, sz),
		CFrame = CF(L(cx, top - h / 2, cz)),
		Color = color or STONE,
		Material = SLATE,
	}, geo), "L2_Flagstone")
	-- Subtle sandstone trim cornice
	variant(prop({
		Name = name .. "_Trim",
		Size = V(sx + 1.4, 1.0, sz + 1.4),
		CFrame = CF(L(cx, top - 0.6, cz)),
		Color = STONE_DARK,
		Material = SLATE,
	}, deco), "L2_StoneFace")
	-- Underside rock keel for floating sky-island silhouette
	variant(prop({
		Name = name .. "_Keel",
		Size = V(sx * 0.72, h * 1.4, sz * 0.72),
		CFrame = CF(L(cx, top - h - h * 0.7, cz)),
		Color = hex("B39368"),
		Material = SLATE,
	}, deco), "L2_StoneFace")
	return p
end

local function templeColumn(x, yBase, z, height)
	local h = height or 14
	variant(prop({
		Name = "ColumnPlinth",
		Size = V(3.4, 1.6, 3.4),
		CFrame = CF(L(x, yBase + 0.8, z)),
		Color = STONE_DARK,
		Material = SLATE,
	}, deco), "L2_StoneFace")
	variant(prop({
		Name = "ColumnShaft",
		Shape = Enum.PartType.Cylinder,
		Size = V(h, 2.2, 2.2),
		CFrame = CF(L(x, yBase + 1.6 + h / 2, z)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = CREAM,
		Material = SLATE,
	}, deco), "L2_Flagstone")
	variant(prop({
		Name = "ColumnCap",
		Size = V(3.2, 1.4, 3.2),
		CFrame = CF(L(x, yBase + 1.6 + h + 0.7, z)),
		Color = STONE_DARK,
		Material = SLATE,
	}, deco), "L2_StoneFace")
	prop({
		Name = "ColumnGlow",
		Size = V(1.6, 0.25, 1.6),
		CFrame = CF(L(x, yBase + 1.6 + h + 1.5, z)),
		Color = AQUA,
		Material = NEON,
	}, deco)
end

local function skyArch(x, yBase, z, span, height, accent)
	local half = span / 2
	for _, sx in { -1, 1 } do
		templeColumn(x + sx * half, yBase, z, height)
	end
	variant(prop({
		Name = "ArchLintel",
		Size = V(span + 5.6, 2.6, 4.0),
		CFrame = CF(L(x, yBase + height + 3.8, z)),
		Color = STONE,
		Material = SLATE,
	}, deco), "L2_Flagstone")
	prop({
		Name = "ArchInlay",
		Size = V(span + 3.2, 0.45, 4.2),
		CFrame = CF(L(x, yBase + height + 3.8, z)),
		Color = accent or AQUA,
		Material = NEON,
	}, deco)
end

local function skyWaterfall(x, yTop, z, height, width)
	local anchor = prop({
		Name = "SkyWaterfall",
		Size = V(width, height, 0.8),
		CFrame = CF(L(x, yTop - height / 2, z)),
		Color = hex("90ECF2"),
		Material = GLASS,
		Transparency = 0.52,
	}, deco)
	local att = Instance.new("Attachment")
	att.Position = V(0, height * 0.45, 0)
	att.Parent = anchor
	local sp = Instance.new("ParticleEmitter")
	sp.Texture = "rbxasset://textures/particles/smoke_main.dds"
	sp.Color = ColorSequence.new(hex("E6FFFD"), hex("9FEFF5"))
	sp.Transparency = NumberSequence.new(0.45, 1)
	sp.Size = NumberSequence.new(width * 0.45, width * 0.9)
	sp.Rate, sp.Lifetime, sp.Speed = 14, NumberRange.new(1.0, 1.8), NumberRange.new(12, 22)
	sp.EmissionDirection = Enum.NormalId.Top -- skyward mist illusion beside anti-gravity flip
	sp.Parent = att
end

local nB = 0
local function banana(x, y, z)
	nB += 1
	return Kit.banana(nB, L(x, y, z), M.Bananas)
end

local nG = 0
local function golden(x, y, z)
	nG += 1
	return FK.golden("SP_" .. nG, L(x, y, z), goldenFolder)
end

local function checkpoint(i, x, y, z)
	Kit.checkpoint(i, L(x, y, z), M.Checkpoints)
end

-- ============================================================================
-- BEAT 1 (KI): PULL-STAR MEADOW (safe 3-star arc over wide forgiving catch deck)
-- ============================================================================
templeDeck("Ki_StartTerrace", -22, 22, -32, 16, 0, STONE, 6)
templeDeck("Ki_Lawn", -18, 18, -28, 12, 0.25, GRASS, 0.5)
Kit.start(L(0, 0.25, 0), map, V(0, 0, -1))
for _, sx in { -14, 14 } do
	templeColumn(sx, 0, -24, 12)
end
FK.tutorialSign(
	CFrame.lookAt(L(-10, 0.25, -14), L(0, 0.25, 0)),
	"PullStar",
	"Pull-Star Arc",
	"Leap toward glowing stars or tap when close to zip gracefully across the sky!",
	"star",
	geo
)
banana(0, 3.0, -14)

-- Wide forgiving catch deck right under the introductory 3-star arc
templeDeck("Ki_CatchDeck", -24, 24, -104, -32, -8, STONE_DARK, 5)
local kiStars = {
	{ 0, 12, -44 },
	{ 0, 19, -68 },
	{ 0, 14, -92 },
}
for idx, pt in kiStars do
	FK.pullStar(L(pt[1], pt[2], pt[3]), {
		attractorRadius = 30,
		pullSpeed = 72,
		exitBoost = 1.15,
		chainId = "SP_Meadow",
		index = idx,
	}, geo)
end
banana(0, 19.0, -68)

-- CP1 landing meadow
templeDeck("Ki_Landing", -22, 22, -138, -104, 4, STONE, 6)
skyArch(0, 4, -108, 26, 16, AQUA)
banana(0, 6.8, -118)
checkpoint(1, 0, 4, -126)

-- ============================================================================
-- BEAT 2 (SHO): MAGMA-BEAM STAR CORRIDOR & 3-ENEMY STOMP ARENA
-- ============================================================================
-- 5-star Pull-Star chain threading between coral-gold plasma hazard beams
local shoStars = {
	{ -4, 13, -156 },
	{ 6, 18, -180 },
	{ -6, 14, -204 },
	{ 5, 19, -228 },
	{ 0, 15, -252 },
}
for idx, pt in shoStars do
	FK.pullStar(L(pt[1], pt[2], pt[3]), {
		attractorRadius = 30,
		pullSpeed = 72,
		exitBoost = 1.15,
		chainId = "SP_Corridor",
		index = idx,
	}, geo)
end
-- Glowing upper & lower coral-gold plasma beams framed cleanly around the star spline
FK.pullStarHazard(L(-22, 23.5, -168), L(22, 23.5, -168), L(-4, 13, -156), geo)
FK.pullStarHazard(L(-22, 8.5, -192), L(22, 8.5, -192), L(6, 18, -180), geo)
FK.pullStarHazard(L(-22, 24.5, -216), L(22, 24.5, -216), L(-6, 14, -204), geo)
FK.pullStarHazard(L(-22, 9.5, -240), L(22, 9.5, -240), L(5, 19, -228), geo)

banana(6, 18.0, -180)
banana(-6, 14.0, -204)

-- Sun-temple arena plaza with a curated 3-enemy aerial/ground stomp encounter
templeDeck("Sho_Arena", -26, 26, -312, -264, 6, STONE, 7)
for _, p in { { -20, -270 }, { 20, -270 }, { -20, -304 }, { 20, -304 } } do
	templeColumn(p[1], 6, p[2], 14)
end
FK.brambleHopper(L(-12, 8.2, -286), L(12, 8.2, -286), 9, 0, geo)
FK.puffDrone(L(-10, 14, -296), 2.0, 5, 1.6, 0, geo)
FK.puffDrone(L(10, 14, -296), 2.0, 5, 1.6, 1.5, geo)
banana(0, 8.8, -284)
golden(0, 21.5, -296) -- SP_1 high above the stomp arena
banana(0, 8.8, -304)
checkpoint(2, 0, 6, -308)

-- ============================================================================
-- BEAT 3 (TEN): SEAMLESS ODYSSEY 3D->2D WALL MURAL
-- ============================================================================
templeDeck("Ten_Approach", -24, 24, -346, -312, 6, STONE, 6)
FK.tutorialSign(
	CFrame.lookAt(L(-12, 6, -324), L(0, 6, -312)),
	"Pipe2D",
	"2D Wall Mural",
	"Step into the glowing bronze pipe to leap across the carved sandstone mural in 2D!",
	"pipe",
	geo
)
banana(-10, 8.8, -334)

-- Massive sunlit carved sandstone cliff face facing +Z toward the runner
FK.pipe2D({
	name = "StarlightMural",
	cf = CFrame.lookAt(L(0, 24, -348), L(0, 24, -300)),
	wallSize = V(60, 36, 10),
	entryXY = Vector2.new(-19, -14.5), -- world Y = 9.5 right above Ten_Approach (Y = 6)
	exitXY = Vector2.new(19, 10),
	exitDir = V(0, 0, -1),            -- explicit exit forward onto Ten_ExitLedge
	exitPos = L(19, 33, -362),        -- lands squarely on Ten_ExitLedge (Z = -390..-356, Y = 30)
	platforms = {
		{ x = -19, y = -16.5, w = 10, h = 1.6, kind = "solid" },
		{ x = -8, y = -11, w = 9, h = 1.6, kind = "solid" },
		{ x = 3, y = -5, w = 9, h = 1.6, kind = "solid" },
		{ x = 13, y = 2, w = 8, h = 1.6, kind = "solid" },
		{ x = 19, y = 8, w = 10, h = 1.6, kind = "solid" },
		{ x = -2, y = -8, w = 4, h = 1.2, kind = "hazard" },
		{ x = -8, y = -8, w = 2.4, h = 2.4, kind = "banana" },
		{ x = 3, y = -2, w = 2.4, h = 2.4, kind = "banana" },
		{ x = 13, y = 5, w = 2.4, h = 2.4, kind = "banana" },
	},
}, geo)

-- Upper ledge behind/above the ExitPipe returning seamlessly to 3D
templeDeck("Ten_ExitLedge", -16, 30, -390, -356, 30, STONE, 6)
golden(20, 44.5, -352) -- SP_2 atop the sunlit mural cliff cornice
banana(19, 33.0, -366)
banana(0, 33.0, -372)
banana(-8, 33.0, -378)
checkpoint(3, 0, 30, -382)

-- ============================================================================
-- BEAT 4 (KETSU): ANTI-GRAVITY CRYSTAL FLIP & STARLIT SUMMIT
-- ============================================================================
templeDeck("Ketsu_EntryDeck", -18, 18, -418, -390, 30, STONE, 6)
FK.tutorialSign(
	CFrame.lookAt(L(-12, 30, -402), L(0, 30, -390)),
	"GravityFlip",
	"Crystal Gravity Flip",
	"Step through the purple-aqua crystal arch to run upside down along the ceiling track!",
	"flip",
	geo
)

-- Anti-Gravity Crystal Flip archway, sleek crystal ceiling runway, ReturnGate, and skyward waterfalls
FK.gravityFlip({
	name = "StarlightCrystalFlip",
	cf = CFrame.lookAt(L(0, 30, -414), L(0, 30, -514)),
	length = 96,
	height = 24,
	width = 18,
}, geo)
skyWaterfall(-18, 56, -442, 46, 5)
skyWaterfall(18, 56, -468, 46, 5)
skyWaterfall(-18, 56, -492, 46, 5)
banana(0, 50.0, -442)
banana(0, 50.0, -472)

-- Deck receiving player right out of the ReturnGate
templeDeck("Ketsu_LaunchDeck", -18, 18, -536, -504, 41, STONE, 6)
skyArch(0, 41, -510, 22, 14, AMETHYST)

-- Celebratory 3-star finale launch onto the golden Starlit Summit Temple
for idx, pt in {
	{ 0, 53, -552 },
	{ 0, 62, -578 },
	{ 0, 58, -604 },
} do
	FK.pullStar(L(pt[1], pt[2], pt[3]), {
		attractorRadius = 30,
		pullSpeed = 76,
		exitBoost = 1.2,
		chainId = "SP_Finale",
		index = idx,
	}, geo)
end
banana(0, 62.0, -578)

-- Golden Starlit Summit Temple
templeDeck("Ketsu_Summit", -28, 28, -674, -618, 50, STONE, 8)
templeDeck("Ketsu_Sanctum", -18, 18, -664, -628, 51, CREAM, 2)
skyArch(0, 51, -646, 26, 20, GOLD)
for _, p in { { -22, -626 }, { 22, -626 }, { -22, -666 }, { 22, -666 } } do
	templeColumn(p[1], 50, p[2], 16)
end
banana(0, 54.0, -646)
golden(0, 76.5, -646) -- SP_3 perched above the golden summit arch

local finish = part({
	Name = "Finish",
	Size = V(20, 12, 10),
	CFrame = CF(L(0, 57, -646)),
	Transparency = 1,
	CanCollide = false,
	CanQuery = false,
	CanTouch = true,
}, map)
finish:SetAttribute("MapId", "StarlightPipeway")

-- Return portal pad to Peelhaven
local portalPad = prop({
	Name = "Portal_Lobby2",
	Size = V(8, 0.3, 8),
	CFrame = CF(L(0, 51.15, -664)),
	Color = TEAL,
	Material = NEON,
}, map)
portalPad.CanTouch = true
Kit.sign("PEELHAVEN", L(0, 51, -668).X, L(0, 51, -668).Y, L(0, 51, -668).Z, deco, V(0, 0, 1), 9)

-- Far-below cloud sea (zero clouds anywhere near walkable sightlines)
Kit.cloudSea(L(0, -135, -330), 28, 420, 26, 77, deco)

-- Contracts check
assert(map:FindFirstChild("Start") and map:FindFirstChild("Finish"), "StarlightPipeway needs Start and Finish")
assert(nB == 15 and #M.Bananas:GetChildren() == 15, ("StarlightPipeway wants 15 bananas, got %d"):format(nB))
assert(nG == 3 and #goldenFolder:GetChildren() == 3, ("StarlightPipeway wants 3 goldens, got %d"):format(nG))
assert(#M.Checkpoints:GetChildren() == 3, "StarlightPipeway wants 3 checkpoints")

local old = maps:FindFirstChild("StarlightPipeway")
if old then
	old:Destroy()
end
map.Parent = maps
if not offline then
	game:GetService("ChangeHistoryService"):SetWaypoint("Build Starlight Pipeway")
end
return ("StarlightPipeway built: %d parts, %d bananas, %d goldens, %d checkpoints"):format(Kit.count, nB, nG, #M.Checkpoints:GetChildren())
