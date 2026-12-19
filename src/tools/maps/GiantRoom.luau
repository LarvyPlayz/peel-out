-- The Giant Room: signature toy-scale enclosed sunlit bedroom sandbox.
-- Non-linear any-order collectathon (FinishLast = false): 14 bananas (B1..B14), 3 goldens (GR_1..GR_3).
-- Run in Edit mode after syncing scripts. Optional loader args allow offline Lune validation.
local fetch, _C = ...
local offline = fetch ~= nil
if not offline then
	assert(not game:GetService("RunService"):IsRunning(), "Build GiantRoom in Edit mode")
	fetch = function(path)
		local url = "http://127.0.0.1:34873/" .. path .. ".luau?t=" .. os.clock()
		return assert(loadstring(game:GetService("HttpService"):GetAsync(url), path))()
	end
end

local Kit = fetch("tools/maps/Kit")
local FK = fetch("tools/maps/FeatureKit")(Kit)
local CollectionService = game:GetService("CollectionService")
local part, prop = Kit.part, Kit.prop
local V, CF, hex = Vector3.new, CFrame.new, Color3.fromHex
local UP = CFrame.Angles(0, 0, math.rad(90))

local O = V(2400, 220, 6000)
local function L(x: number, y: number, z: number): Vector3
	return O + V(x, y, z)
end

-- Warm sunlit bedroom palette (cohesive single-artist craft)
local OAK = hex("8B5733")
local OAK_DARK = hex("5E371E")
local OAK_LIGHT = hex("B87C4C")
local FLOOR_OAK = hex("C58D56")
local WALL_CREAM = hex("F5E6CA")
local TRIM_CREAM = hex("FFF6E4")
local WAINSCOT = hex("E6D1B0")
local CEIL_WHITE = hex("FFF8EC")
local BRASS = hex("D4A045")
local RUG_CORAL = hex("DE7A5F")
local RUG_CREAM = hex("F9EBD0")
local RUG_TEAL = hex("3E9E94")
local QUILT_BLUE = hex("5B8FB9")
local QUILT_TRIM = hex("E8C36A")
local PILLOW_CREAM = hex("FFF1DA")
local PILLOW_CORAL = hex("F2846A")
local TEAL = hex("2FB8A6")

local WOOD = Enum.Material.WoodPlanks
local WOOD_PLAIN = Enum.Material.Wood
local PLASTER = Enum.Material.Plaster
local FABRIC = Enum.Material.Fabric
local METAL = Enum.Material.Metal
local SMOOTH = Enum.Material.SmoothPlastic
local NEON = Enum.Material.Neon
local GLASS = Enum.Material.Glass

local map, maps, M = Kit.newMap("GiantRoom")
map:SetAttribute("DisplayName", "The Giant Room")
map:SetAttribute("LightingPreset", "GIANTROOM")
map:SetAttribute("MapKind", "Course")
map:SetAttribute("FinishLast", false)
map:SetAttribute("BananaCount", 14)

local geo, deco = M.Geometry, M.Decor
local goldenFolder = Instance.new("Folder")
goldenFolder.Name = "GoldenBananas"
goldenFolder.Parent = map

local function variant(p: BasePart, name: string): BasePart
	p.MaterialVariant = name
	return p
end

local function solidBox(name: string, x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, color: Color3, mat: Enum.Material?, matVar: string?): BasePart
	local p = part({
		Name = name,
		Size = V(x1 - x0, y1 - y0, z1 - z0),
		CFrame = CF(L((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)),
		Color = color,
		Material = mat or WOOD,
		CanCollide = true,
	}, geo)
	if matVar then
		variant(p, matVar)
	end
	return p
end

local function decorBox(name: string, cf: CFrame, size: Vector3, color: Color3, mat: Enum.Material?, matVar: string?): BasePart
	local p = prop({
		Name = name,
		Size = size,
		CFrame = cf,
		Color = color,
		Material = mat or SMOOTH,
	}, deco)
	if matVar then
		variant(p, matVar)
	end
	return p
end

local function solidBook(name: string, x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, coverHex: string, spineFace: string)
	local p = solidBox(name, x0, x1, y0, y1, z0, z1, hex(coverHex), FABRIC)
	local sx, sy, sz = x1 - x0, y1 - y0, z1 - z0
	local c = L((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
	-- Cream page block recessed subtly inside cover edges (visual only)
	local px, pz = sx - 0.5, sz - 0.5
	decorBox("BookPages", CF(c), V(math.max(1, px), math.max(0.8, sy - 0.4), math.max(1, pz)), hex("F5ECD7"), SMOOTH)
	local bandOffset = if spineFace == "+Z" then CF(0, 0, sz / 2 + 0.06) else CF(0, 0, -sz / 2 - 0.06)
	decorBox("BookSpineBand", CF(c) * bandOffset, V(sx * 0.85, 0.35, 0.16), BRASS, METAL)
	return p
end

local function letterBlock(name: string, pos: Vector3, size: number, colorHex: string, letter: string)
	local b = part({
		Name = name,
		Size = V(size, size, size),
		CFrame = CF(pos + V(0, size / 2, 0)),
		Color = hex(colorHex),
		Material = WOOD_PLAIN,
		CanCollide = true,
	}, geo)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right } do
		local sg = Instance.new("SurfaceGui")
		sg.Face = face
		sg.CanvasSize = Vector2.new(128, 128)
		sg.LightInfluence = 0.25
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundColor3 = hex("FFF5E2")
		lbl.BackgroundTransparency = 0.12
		lbl.Font = Enum.Font.FredokaOne
		lbl.TextScaled = true
		lbl.Text = letter
		lbl.TextColor3 = hex("3B2820")
		local st = Instance.new("UIStroke")
		st.Color = hex(colorHex)
		st.Thickness = 6
		st.Parent = lbl
		lbl.Parent = sg
		sg.Parent = b
	end
	return b
end

local nB = 0
local function banana(x: number, y: number, z: number): BasePart
	nB += 1
	return Kit.banana(nB, L(x, y, z), M.Bananas)
end

local nG = 0
local function golden(x: number, y: number, z: number): BasePart
	nG += 1
	return FK.golden("GR_" .. nG, L(x, y, z), goldenFolder)
end

-- ============================================================================
-- ENCLOSED SUNLIT BEDROOM SHELL (300 x 240 x 145, ZERO void / ZERO cloud sea)
-- ============================================================================
solidBox("HardwoodFloor", -150, 150, -4, 0, -120, 120, FLOOR_OAK, WOOD, "L2_Planks")
solidBox("BedroomCeiling", -154, 154, 145, 151, -124, 124, CEIL_WHITE, PLASTER, "L2_Stucco")

-- Four warm sunlit painted walls with wainscoting, baseboards, and crown molding
local northWall = solidBox("Wall_North", -154, 154, -4, 151, -124, -120, WALL_CREAM, PLASTER, "L2_Stucco")
local southWall = solidBox("Wall_South", -154, 154, -4, 151, 120, 124, WALL_CREAM, PLASTER, "L2_Stucco")
local eastWall = solidBox("Wall_East", 150, 154, -4, 151, -124, 124, WALL_CREAM, PLASTER, "L2_Stucco")
local westWall = solidBox("Wall_West", -154, -150, -4, 151, -124, 124, WALL_CREAM, PLASTER, "L2_Stucco")
for _, w in { northWall, southWall, eastWall, westWall } do
	w.CastShadow = true
end

-- Baseboards, wainscoting panels, and crown molding (visual trim flush along walls)
for _, zSide in { -1, 1 } do
	local wz = zSide * 119.4
	decorBox("Baseboard_Z", CF(L(0, 2.5, wz)), V(300, 5, 1.2), TRIM_CREAM, WOOD_PLAIN)
	decorBox("Wainscot_Z", CF(L(0, 13, zSide * 119.65)), V(300, 16, 0.7), WAINSCOT, WOOD_PLAIN)
	decorBox("ChairRail_Z", CF(L(0, 21.5, wz)), V(300, 1.4, 1.4), TRIM_CREAM, WOOD_PLAIN)
	decorBox("CrownMold_Z", CF(L(0, 143, wz)), V(300, 4, 2.0), TRIM_CREAM, WOOD_PLAIN)
end
for _, xSide in { -1, 1 } do
	local wx = xSide * 149.4
	decorBox("Baseboard_X", CF(L(wx, 2.5, 0)), V(1.2, 5, 240), TRIM_CREAM, WOOD_PLAIN)
	decorBox("Wainscot_X", CF(L(xSide * 149.65, 13, 0)), V(0.7, 16, 240), WAINSCOT, WOOD_PLAIN)
	decorBox("ChairRail_X", CF(L(wx, 21.5, 0)), V(1.4, 1.4, 240), TRIM_CREAM, WOOD_PLAIN)
	decorBox("CrownMold_X", CF(L(wx, 143, 0)), V(2.0, 4, 240), TRIM_CREAM, WOOD_PLAIN)
end

-- Exposed warm oak ceiling rafters
for bx = -100, 100, 50 do
	decorBox("CeilingBeam", CF(L(bx, 142.5, 0)), V(4.2, 5, 240), OAK_DARK, WOOD_PLAIN)
end

-- Tall Sunlit Window on North-East Wall casting golden volumetric sunbeam shafts
local winCF = CF(L(98, 76, -119.2))
decorBox("WindowSky", winCF * CF(0, 0, -0.3), V(54, 62, 0.6), hex("CBEBFF"), NEON).CastShadow = false
decorBox("WindowGlass", winCF * CF(0, 0, 0.1), V(54, 62, 0.4), hex("FFF4C8"), GLASS).Transparency = 0.55
for _, mx in { -28, 0, 28 } do
	decorBox("WindowMullionV", winCF * CF(mx, 0, 0.6), V(if mx == 0 then 2.2 else 3.6, 66, 1.8), TRIM_CREAM, WOOD_PLAIN)
end
for _, my in { -32, -10, 12, 32 } do
	decorBox("WindowMullionH", winCF * CF(0, my, 0.6), V(59, if math.abs(my) == 32 then 3.8 else 2.0, 1.8), TRIM_CREAM, WOOD_PLAIN)
end
decorBox("WindowSill", winCF * CF(0, -33.5, 2.2), V(62, 3.2, 5.2), TRIM_CREAM, WOOD_PLAIN)

-- Angled golden volumetric sunbeam shafts pouring across the room from the NE window
for _, sb in {
	{ 84, 48, -68, 22, 130, 24 },
	{ 54, 44, -46, 20, 138, 22 },
	{ 106, 52, -48, 18, 118, 20 },
	{ 24, 38, -22, 18, 142, 18 },
} do
	local beam = decorBox("Sunbeam", CF(L(sb[1], sb[2], sb[3])) * CFrame.Angles(math.rad(-32), math.rad(16), math.rad(18)),
		V(sb[4], sb[5], sb[6] * 0.25), hex("FFEBA8"), SMOOTH)
	beam.Transparency = 0.90
	beam.CastShadow = false
end

-- ============================================================================
-- CENTRAL WOVEN RUG (Start + Portal_Lobby2 + Finish, 360 sightlines!)
-- ============================================================================
solidBox("CentralRug", -34, 34, 0, 0.35, -16, 46, RUG_CORAL, FABRIC)
decorBox("RugBorder", CF(L(0, 0.38, 15)), V(62, 0.08, 56), RUG_CREAM, FABRIC)
decorBox("RugCenter", CF(L(0, 0.42, 15)), V(50, 0.06, 44), RUG_TEAL, FABRIC)
decorBox("RugMedallion", CF(L(0, 0.46, 15)), V(18, 0.05, 18), RUG_CREAM, FABRIC)

Kit.start(L(0, 0.4, 15), map, V(0, 0, -1))

-- Return portal pad to Peelhaven beside the rug
local portalPad = prop({
	Name = "Portal_Lobby2",
	Size = V(8, 0.32, 8),
	CFrame = CF(L(24, 0.52, 34)),
	Color = TEAL,
	Material = NEON,
}, map)
portalPad.CanTouch = true
Kit.sign("PEELHAVEN", L(24, 0.35, 40).X, L(24, 0.35, 40).Y, L(24, 0.35, 40).Z, deco, V(0, 0, -1), 9)

-- Finish trigger pad on the opposite rug corner (any-order collectathon!)
local finishRing = decorBox("FinishMedallion", CF(L(-24, 0.5, 34)) * UP, V(0.3, 10, 10), BRASS, METAL)
finishRing.Shape = Enum.PartType.Cylinder
local finishInner = decorBox("FinishGlow", CF(L(-24, 0.55, 34)) * UP, V(0.32, 7.6, 7.6), hex("FFE070"), NEON)
finishInner.Shape = Enum.PartType.Cylinder
local finish = part({
	Name = "Finish",
	Size = V(10, 10, 10),
	CFrame = CF(L(-24, 5.4, 34)),
	Transparency = 1,
	CanCollide = false,
	CanQuery = false,
	CanTouch = true,
}, map)
finish:SetAttribute("MapId", "GiantRoom")

-- ============================================================================
-- DISTRICT 1 (NORTH WALL): TOWERING TRICK BOOKSHELF (B1..B4 + GR_1)
-- ============================================================================
-- Giant floor-to-ceiling oak bookcase along Z = -120..-88
for _, ux in { -58, -19, 19, 58 } do
	solidBox("BookcaseUpright", ux - 2, ux + 2, 0, 112, -120, -88, OAK_DARK, WOOD, "L2_Planks")
end
solidBox("BookcaseBack", -60, 60, 0, 114, -120, -116, OAK_DARK, WOOD, "L2_Planks")
solidBox("BookcaseCrown", -63, 63, 112, 117, -120, -85, OAK, WOOD, "L2_Planks")

-- Solid shelf tiers at Y = 18, 38, 60, 84
for _, ty in { 18, 38, 60, 84 } do
	solidBox("BookShelfTier_" .. ty, -56, 56, ty - 2, ty, -116, -89, OAK_LIGHT, WOOD, "L2_Planks")
end

-- Decorative standing hardcover rows inside recessed rear cubbies (solid blocks too -> 100% honest)
for i, row in {
	{ -54, -46, 18, 31, -115, -104, "A43832" },
	{ -45, -39, 18, 28, -115, -104, "2D5B84" },
	{ 38, 46, 38, 52, -115, -104, "3C7D50" },
	{ 47, 54, 38, 49, -115, -104, "815098" },
	{ -54, -44, 60, 74, -115, -104, "C97A32" },
	{ 40, 52, 84, 98, -115, -104, "2F6B66" },
} do
	solidBook("ShelfBook_" .. i, row[1], row[2], row[3], row[4], row[5], row[6], row[7], "+Z")
end

-- Staggered giant hardcover stair towers on west & east flanks (2+ routes up!)
for i, st in {
	{ -74, -58, 0, 6, -98, -80, "B8463B" },
	{ -70, -54, 6, 12, -96, -78, "346B96" },
	{ -66, -50, 12, 18, -94, -76, "44875A" },
	{ 58, 74, 0, 6, -98, -80, "8A549C" },
	{ 54, 70, 6, 12, -96, -78, "C97C36" },
	{ 50, 66, 12, 18, -94, -76, "367D78" },
	{ 58, 72, 18, 28, -96, -80, "B8463B" },
	{ 54, 68, 28, 38, -98, -82, "346B96" },
} do
	solidBook("BookStair_" .. i, st[1], st[2], st[3], st[4], st[5], st[6], st[7], "+Z")
end

-- 3 TrickShelf tilting/collapsing giant bookshelf planks (LookVector = +Z out into room!)
FK.trickShelf(CF(L(-24, 20, -83)), V(22, 2.2, 12), {
	name = "TrickShelf_1",
	tiltDeg = 36,
	warnTime = 0.50,
	tipTime = 0.36,
	holdTime = 1.2,
	resetTime = 1.6,
	launchBonus = 34,
	bookCount = 4,
}, geo)
-- Safe soft throw pillow cushion directly underneath TrickShelf_1
FK.pillowBounce(L(-24, 3.6, -75), V(16, 3.6, 14), 86, geo, PILLOW_CREAM)

FK.trickShelf(CF(L(24, 40, -83)), V(22, 2.2, 12), {
	name = "TrickShelf_2",
	tiltDeg = 40,
	warnTime = 0.45,
	tipTime = 0.34,
	holdTime = 1.1,
	resetTime = 1.5,
	launchBonus = 40,
	bookCount = 3,
}, geo)

FK.trickShelf(CF(L(0, 62, -83)), V(24, 2.2, 12), {
	name = "TrickShelf_3",
	tiltDeg = 42,
	warnTime = 0.42,
	tipTime = 0.32,
	holdTime = 1.1,
	resetTime = 1.5,
	launchBonus = 44,
	bookCount = 4,
}, geo)

-- Giant hardcover book-spine WallRunBoards bridging tiers
FK.wallRunBoard(CFrame.lookAlong(L(-36, 30, -87), V(0, 0, 1)), V(26, 12, 2), geo, V(1, 0, 0))
FK.wallRunBoard(CFrame.lookAlong(L(36, 51, -87), V(0, 0, 1)), V(26, 12, 2), geo, V(-1, 0, 0))

-- Clean TutorialSign right beside the lower bookshelf approach
FK.tutorialSign(
	CFrame.lookAt(L(-44, 0, -64), L(-44, 0, -20)),
	"TrickShelf",
	"Trick Bookshelves",
	"Listen for the brass creak! Jump as a shelf tips to launch straight to higher tiers!",
	"up",
	geo
)

banana(-38, 21.5, -96)   -- B1
banana(-24, 24.5, -83)   -- B2
banana(0, 41.5, -98)     -- B3
banana(32, 63.5, -98)    -- B4
golden(0, 120.5, -104)   -- GR_1 perched atop bookcase crown

-- ============================================================================
-- DISTRICT 2 (EAST SIDE): COZY GIANT BED & PILLOW FORT (B5..B7 + GR_2)
-- ============================================================================
-- Sturdy walnut bed legs, rails, and headboard
for _, lx in { 76, 140 } do
	for _, lz in { -44, 44 } do
		solidBox("BedLeg", lx - 3.5, lx + 3.5, 0, 18, lz - 3.5, lz + 3.5, OAK_DARK, WOOD, "L2_Planks")
	end
end
solidBox("BedFrame", 72, 146, 14, 22, -48, 48, OAK, WOOD, "L2_Planks")
solidBox("Mattress", 74, 142, 22, 30, -45, 45, hex("F7EFE0"), FABRIC)
-- Cozy folded blue duvet quilt draping across mattress
solidBox("BedQuilt", 74, 128, 30, 31.2, -45, 45, QUILT_BLUE, FABRIC)
decorBox("QuiltFold", CF(L(122, 31.5, 0)), V(14, 1.0, 90), QUILT_TRIM, FABRIC)

-- Wooden headboard rising against East wall
solidBox("BedHeadboard", 138, 146, 22, 82, -48, 48, OAK_DARK, WOOD, "L2_Planks")
decorBox("HeadboardPanel", CF(L(137.7, 56, 0)), V(0.8, 36, 80), OAK_LIGHT, WOOD)
decorBox("HeadboardCrown", CF(L(142, 83.2, 0)), V(10, 2.4, 98), OAK, WOOD)

-- Wooden headboard GrindRail running north-south along top edge
do
	local railPts = {
		L(137.5, 84.5, -42),
		L(137.5, 84.5, 0),
		L(137.5, 84.5, 42),
	}
	local railModel = Instance.new("Model")
	railModel.Name = "HeadboardGrindRail"
	railModel.Parent = geo
	local bar = prop({
		Name = "RailBar",
		Shape = Enum.PartType.Cylinder,
		Size = V(84, 0.9, 0.9),
		CFrame = CF(L(137.5, 84.1, 0)) * CFrame.Angles(0, math.rad(90), 0),
		Color = TEAL,
		Material = SMOOTH,
	}, railModel)
	CollectionService:AddTag(bar, "GrindRail")
	for i, pt in railPts do
		local att = Instance.new("Attachment")
		att.Name = "P" .. i
		att.Parent = bar
		att.WorldPosition = pt
	end
end

-- Sloped draped quilt slide-boost ramp from floor (X = 28) up to mattress (X = 74, Y = 30)
do
	local a = L(28, 0.4, -26)
	local b = L(74, 30.8, -26)
	local len = (b - a).Magnitude
	local rcf = CFrame.lookAt((a + b) / 2, b)
	local quiltRamp = part({
		Name = "QuiltSlideRamp",
		Size = V(22, 2.4, len),
		CFrame = rcf * CF(0, -1.2, 0),
		Color = QUILT_BLUE,
		Material = FABRIC,
		CanCollide = true,
	}, geo)
	CollectionService:AddTag(quiltRamp, "IceSurface")
	-- Subtle stitched gold trim along ramp edges
	for _, sx in { -1, 1 } do
		decorBox("QuiltEdge", rcf * CF(sx * 10.4, 0.15, 0), V(1.2, 0.4, len), QUILT_TRIM, FABRIC)
	end
end

-- Second route up: giant stacked plush throw pillows & floor toy blocks (South side)
FK.pillowBounce(L(58, 3.8, 18), V(14, 3.8, 14), 84, geo, PILLOW_CORAL)
FK.pillowBounce(L(96, 34.4, -24), V(15, 3.8, 15), 92, geo, PILLOW_CREAM)
FK.pillowBounce(L(96, 34.4, 24), V(15, 3.8, 15), 92, geo, PILLOW_CORAL)

-- Elevated cozy Pillow Fort corner nook atop mattress
solidBox("FortWall_A", 108, 134, 31, 43, -40, -12, PILLOW_CREAM, FABRIC)
solidBox("FortRoof", 112, 134, 43, 52, -36, -14, PILLOW_CORAL, FABRIC)

-- High brass wall-sconce shelf above headboard for GR_2
solidBox("EastSconceShelf", 132, 149, 95, 98, 14, 38, OAK, WOOD, "L2_Planks")
decorBox("EastSconceBracket", CF(L(141, 92, 26)), V(14, 6, 1.4), BRASS, METAL)

banana(82, 34.5, -26)    -- B5 top of quilt ramp
banana(122, 55.5, -24)   -- B6 atop pillow fort
banana(137.5, 88.0, 0)   -- B7 headboard grind rail midpoint
golden(140, 102.0, 26)   -- GR_2 high East sconce shelf

-- ============================================================================
-- DISTRICT 3 (SOUTH WALL): INVENTOR'S STUDY DESK & SWINGING LAMP (B8..B10)
-- ============================================================================
-- Towering oak desk (Y = 46)
for _, dx in { -50, 50 } do
	solidBox("DeskLeg_Side", dx - 3, dx + 3, 0, 44, 78, 118, OAK_DARK, WOOD, "L2_Planks")
end
solidBox("DeskTop", -56, 56, 42, 46, 76, 120, OAK, WOOD, "L2_Planks")
solidBox("DeskBackPanel", -52, 52, 0, 42, 116, 120, OAK_DARK, WOOD, "L2_Planks")

-- Open staggered desk drawers (solid climbable steps with brass pulls!)
for i, dr in {
	{ -42, -22, 0, 12, 54, 78 },
	{ -40, -20, 12, 24, 60, 78 },
	{ -38, -18, 24, 36, 66, 78 },
} do
	solidBox("DeskDrawer_" .. i, dr[1], dr[2], dr[3], dr[4], dr[5], dr[6], OAK_LIGHT, WOOD, "L2_Planks")
	decorBox("DrawerHandle", CF(L((dr[1] + dr[2]) / 2, (dr[3] + dr[4]) / 2, dr[5] - 0.6)), V(6, 1.2, 1.2), BRASS, METAL)
end

-- Giant desk chair (second route onto the study desk!)
solidBox("ChairSeat", -10, 16, 16, 20, 46, 68, OAK_LIGHT, WOOD, "L2_Planks")
for _, cx in { -8, 14 } do
	for _, cz in { 48, 66 } do
		solidBox("ChairLeg", cx - 1.5, cx + 1.5, 0, 16, cz - 1.5, cz + 1.5, OAK_DARK, WOOD_PLAIN)
	end
end
solidBox("ChairBack", -10, 16, 20, 42, 46, 50, OAK, WOOD, "L2_Planks")

-- Giant wooden pencil cup & rubber eraser step on the east desk flank
local cup = part({
	Name = "PencilCup",
	Shape = Enum.PartType.Cylinder,
	Size = V(22, 16, 16),
	CFrame = CF(L(62, 11, 86)) * UP,
	Color = hex("3E8E84"),
	Material = SMOOTH,
	CanCollide = true,
}, geo)
cup.CastShadow = true
solidBox("EraserStep", 52, 68, 30, 35, 78, 92, hex("E88B98"), SMOOTH)

-- Giant brass desk lamp base & shade top on east corner of the desk
solidBox("DeskLampBase", 28, 46, 46, 52, 92, 108, BRASS, METAL)
decorBox("DeskLampStem", CF(L(37, 68, 100)) * CFrame.Angles(math.rad(-14), 0, 0), V(2.4, 34, 2.4), BRASS, METAL)
decorBox("DeskLampShade", CF(L(37, 84, 92)) * UP, V(10, 22, 22), hex("2C786C"), METAL).Shape = Enum.PartType.Cylinder

-- Giant wooden ruler seesaw (FK.tilt) on the desk top
FK.tilt(CFrame.lookAlong(L(-8, 48, 96), V(0, 0, -1)), V(36, 1.6, 8), geo, "RulerSeesaw")

-- Swinging brass desk-lamp pull-chains arcing toward the bed & bookshelf
FK.movingGrapple(L(28, 86, 62), V(0, 0, -1), 16, 12, 38, 4.4, 0, geo)
FK.movingGrapple(L(-28, 86, 52), V(0, 0, -1), 16, 12, 38, 4.4, 2.2, geo)

banana(-28, 27.5, 68)   -- B8 mid open drawer
banana(-8, 52.0, 96)    -- B9 ruler seesaw center
banana(37, 55.5, 100)   -- B10 brass desk lamp base

-- ============================================================================
-- DISTRICT 4 (WEST WALL): FRAMED RETRO ADVENTURE POSTER (Pipe2D, B11..B12)
-- ============================================================================
-- Sturdy oak step-stool beside the EntryPipe (EntryPipe world Y = 8 -> easily reachable!)
solidBox("PosterStool", -148, -128, 0, 5, -40, -18, OAK_LIGHT, WOOD, "L2_Planks")
for _, sx in { -145, -131 } do
	decorBox("StoolTrim", CF(L(sx, 2.5, -29)), V(1.6, 5, 20), OAK_DARK, WOOD_PLAIN)
end

-- Massive solid wooden Dresser receiving ExitPipe cleanly at (+X) room center!
solidBox("DresserBody", -148, -114, 0, 44, 4, 48, OAK, WOOD, "L2_Planks")
solidBox("DresserTop", -149, -112, 42, 44.6, 3, 49, OAK_DARK, WOOD, "L2_Planks")
-- Staggered half-open dresser drawers (alternate climb route from the floor!)
for i, dr in {
	{ -114, -98, 2, 12, 12, 36 },
	{ -114, -104, 14, 24, 14, 38 },
	{ -114, -108, 26, 36, 16, 40 },
} do
	solidBox("DresserDrawer_" .. i, dr[1], dr[2], dr[3], dr[4], dr[5], dr[6], OAK_LIGHT, WOOD, "L2_Planks")
	decorBox("DresserHandle", CF(L(dr[2] + 0.6, (dr[3] + dr[4]) / 2, (dr[5] + dr[6]) / 2)), V(1.2, 1.2, 6), BRASS, METAL)
end

-- Framed sunlit retro comic poster mounted flush on the West bedroom wall facing +X
FK.pipe2D({
	name = "BedroomPoster",
	cf = CFrame.lookAt(L(-147.5, 28, -8), L(0, 28, -8)),
	wallSize = V(62, 42, 4),
	frameStyle = "Poster",
	wallColor = hex("DDEEF8"),
	entryXY = Vector2.new(-22, -20),  -- world (-145.9, 8, -30) right above PosterStool!
	exitXY = Vector2.new(22, 18),     -- world (-145.9, 46, 14) right above DresserTop!
	exitDir = V(1, 0, 0),             -- explicit +X inward into room center!
	exitPos = L(-126, 47, 14),        -- lands squarely over solid DresserTop!
	bananaName = "B11",
	platforms = {
		{ x = -22, y = -20, w = 9, h = 1.6, kind = "solid" },
		{ x = -10, y = -13, w = 9, h = 1.6, kind = "solid" },
		{ x = 0, y = -6, w = 8, h = 1.6, kind = "bounce" },
		{ x = 11, y = 7, w = 9, h = 1.6, kind = "solid" },
		{ x = 22, y = 15, w = 10, h = 1.6, kind = "solid" },
		{ x = -2, y = -16, w = 5, h = 1.4, kind = "hazard" },
		{ x = -10, y = -9, w = 2.4, h = 2.4, kind = "banana" },
		{ x = 11, y = 11, w = 2.4, h = 2.4, kind = "banana" },
	},
}, geo)

FK.tutorialSign(
	CFrame.lookAt(L(-120, 0, -28), L(-40, 0, -28)),
	"Pipe2D",
	"Comic Poster Warp",
	"Hop into the glowing bronze pipe on the west wall to jump through the retro poster onto the dresser!",
	"pipe",
	geo
)

banana(-126, 48.0, 14)   -- B11 real run banana right at ExitPipe landing on DresserTop!
banana(-126, 48.0, 38)   -- B12 south corner of DresserTop

-- ============================================================================
-- DISTRICT 5: CEILING PULL-STAR CONSTELLATION, CHANDELIER & TOY TRAIN (B13..B14 + GR_3)
-- ============================================================================
-- Giant Brass Chandelier hanging from the center ceiling
decorBox("ChandelierChain", CF(L(0, 138, 0)), V(1.0, 16, 1.0), BRASS, METAL)
solidBox("ChandelierRing", -14, 14, 126, 129, -14, 14, BRASS, METAL)
for k = 0, 5 do
	local a = k * math.pi / 3
	local gx, gz = math.cos(a) * 14, math.sin(a) * 14
	decorBox("ChandelierBulb", CF(L(gx, 130.5, gz)), V(3.0, 3.6, 3.0), hex("FFE9A8"), NEON).Shape = Enum.PartType.Ball
end

-- Glow-in-the-dark ceiling stars linking bookshelf -> chandelier -> headboard -> dresser
for idx, pt in {
	{ 0, 108, -74 },
	{ 0, 118, -28 },
	{ 44, 110, -10 },
	{ 98, 98, 0 },
} do
	FK.pullStar(L(pt[1], pt[2], pt[3]), {
		attractorRadius = 32,
		pullSpeed = 76,
		exitBoost = 1.15,
		chainId = "BedroomStars",
		index = idx,
		color = hex("9BE9FF"),
	}, geo)
end
-- West return star linking chandelier to dresser
for idx, pt in {
	{ -52, 98, 0 },
	{ -96, 76, 14 },
} do
	FK.pullStar(L(pt[1], pt[2], pt[3]), {
		attractorRadius = 32,
		pullSpeed = 76,
		exitBoost = 1.15,
		chainId = "BedroomStarsWest",
		index = idx,
		color = hex("FFE58A"),
	}, geo)
end

FK.tutorialSign(
	CFrame.lookAt(L(20, 117, -96), L(20, 117, -40)),
	"PullStar",
	"Ceiling Stars",
	"Leap toward the glow-in-the-dark stars to zip across the whole bedroom ceiling!",
	"star",
	geo
)

-- Giant Toy Wooden Locomotive & Under-Train Slide Cut on SW floor (X = -98..-56, Z = 26..44)
-- Two sturdy wheel chassis walls leave a 4.6-stud-high central slide tunnel right underneath!
solidBox("TrainWheels_N", -98, -56, 0, 5.2, 26, 30, OAK_DARK, WOOD_PLAIN)
solidBox("TrainWheels_S", -98, -56, 0, 5.2, 40, 44, OAK_DARK, WOOD_PLAIN)
solidBox("TrainBoiler", -96, -58, 4.8, 16, 26, 44, hex("C94A3E"), WOOD_PLAIN)
solidBox("TrainCab", -98, -80, 16, 28, 26, 44, hex("2E6F9E"), WOOD_PLAIN)
local stack = part({
	Name = "TrainStack",
	Shape = Enum.PartType.Cylinder,
	Size = V(9, 6.4, 6.4),
	CFrame = CF(L(-64, 20.5, 35)) * UP,
	Color = hex("3B3B40"),
	Material = METAL,
	CanCollide = true,
}, geo)
stack.CastShadow = true
decorBox("TrainBrassBand", CF(L(-70, 10.5, 35)), V(1.4, 11.4, 18.4), BRASS, METAL)

-- Giant painted ABC wooden letter blocks scattered warmly near the rug edges
letterBlock("Block_P", L(-50, 0, 10), 7, "DE6B56", "P")
letterBlock("Block_E", L(-44, 0, -2), 7, "449E8E", "E")
letterBlock("Block_A", L(48, 0, -4), 8, "E2B242", "A")
letterBlock("Block_B", L(46, 0, 38), 7, "5B8FB9", "B")

banana(0, 118.0, -28)    -- B13 right on the central Chandelier Pull-Star spline
banana(-78, 2.4, 35)     -- B14 tucked under the giant toy train slide cut!
golden(0, 132.5, 0)      -- GR_3 inside the central brass chandelier ring

-- ============================================================================
-- CONTRACTS CHECK
-- ============================================================================
assert(map:FindFirstChild("Start") and map:FindFirstChild("Finish"), "GiantRoom needs Start and Finish")
assert(map:GetAttribute("FinishLast") == false, "GiantRoom must be any-order (FinishLast = false)")
assert(nB == 14 and #M.Bananas:GetChildren() == 14, ("GiantRoom wants 14 bananas, got %d"):format(nB))
assert(nG == 3 and #goldenFolder:GetChildren() == 3, ("GiantRoom wants 3 goldens, got %d"):format(nG))

local old = maps:FindFirstChild("GiantRoom")
if old then
	old:Destroy()
end
map.Parent = maps
if not offline then
	game:GetService("ChangeHistoryService"):SetWaypoint("Build The Giant Room")
end
return ("GiantRoom built: %d parts, %d bananas, %d goldens, 3 TrickShelves, 1 Pipe2D poster"):format(Kit.count, nB, nG)
