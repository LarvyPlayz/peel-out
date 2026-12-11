-- Builds Workspace.Maps.Course_3 = "Starlight Courtyard" (was "Flow Lab"): Flow Arena v2 (docs/movement-v4-plan.md §3,
-- docs/burg-maps.md §3–5) re-skinned per docs/big-revamp-master-plan.md §C1 + Fable §2.8 B (refs 2A / 2B) — ZERO collision changes.
-- Run in Studio Edit mode (execute_luau). Re-runnable. Bananas collect in any order: one continuous 3D loop for Time Trial + Tag.
-- Origin (0, 0, 900); coordinates below are local (x east, z south) through L(). Footprint x −82…84, z −82…82, open sky except 2 arches.
-- Layers: L0 Y 0 (courtyard / canyon floor / chimney yard), L1 Y 18 (west terraces, SE deck, central roof), L2 Y 36 (Summit, East Ridge,
-- SW Tower), L3 Y 52 (central spire). Falling below Start.Y − 70 (= −34) resets to Start (HUD), so no kill bricks.
--
-- Two layers (Fable §2.1). COLLISION SKELETON: every collidable / gameplay part below is byte-identical to the pre-reskin Flow Lab —
-- collisionChecksum() hashes them and the build asserts the old value (PBs and medals stay valid, no MapVersion bump).
-- VISUAL SHELL: props only (no collide / touch / query), ≤ 0.2 proud of anything a player can touch:
--   three lilac-plaster L2 buildings on slate base courses with lit inset windows and paved roofs (Summit = tall townhouse, East Ridge =
--   arched gallery, SW Tower = squat watchtower); slate garden terraces with coping, lawns, planters, cypresses; a paved L0 piazza with a
--   mosaic compass and a glowing reflecting pool; the central block as a gatehouse with two voussoir arches and lanterns; the spire as a
--   lantern clock tower (teal cap, clocks, ivy sticky wall) carrying the grapple crane; cream timber-framed kick walls; an aqua-tile
--   water slide; a timber pergola over the monkey bars; twilight-slate cliff skirts + rock undersides so the square block vanishes;
--   rock shelves under every floating toadstool; string lights, hanging lanterns (Sway), fungi (GlowBreathe), fireflies (FireflyZone).
--
-- Physics: g 196.2; run 30; jump vy 58 (apex 8.57, heavy fall ×1.45 only after normal jumps); slide start min(max(v+14, 45), 50) unless
-- already faster (kept); long jump h = max(slide,30)·1.03+3 capped at BoostCap 55 (faster slides kept), vy 52 (apex 6.9, floaty);
-- 18° / 50 chute → slide 65…74. Wall kick: tangent max(v+6, 44) ≤ 50, out 13, vy 56. Wall rays reach 3 from the
-- root. Regular walls can't be kicked twice in a row → height comes from corners / chimneys / staggered canyons (alternate 2 walls).
-- Flat pad: vy = Power (rise Power²/392.4, h kept). Pad launch (WorldFX): v_new = (v − n(v·n)) + n·Power. 35° pad, entry speed s:
--   h = 0.574·P + 0.671·s, vy = 0.819·P − 0.470·s; air h capped at Momentum.MaxSpeed (90) and decays e^(−0.3t) above 30.
-- Pad tops: trampolines 1.4 above their deck; deck mushrooms are raised toadstools with tops 5.4 up (≤ 5.5, so you can mantle or just
-- run into the side — the hitbox side touch launches too). Every rise below is measured from the pad top (or from the deck for a side touch).
--
-- Part budget (Kit.count, worst case = no Blender assets in ReplicatedStorage.Assets): 937 after Fable's C1 gate fixes B1–B14,
-- asserted ≤ 960 at the end. Fallbacks inside that: bananas 96, trampolines 65, cliff skirts 50, lanterns 36 (+16 brackets),
-- fungi 28 → ≈ 680 once the 9 GLBs import.
local Kit = loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/tools/maps/Kit.luau?t=" .. os.clock()))()
local CollectionService = game:GetService("CollectionService")
local C, part, prop = Kit.C, Kit.part, Kit.prop
local SMOOTH, PLASTER, PAVE_M, SLATE_M = Enum.Material.SmoothPlastic, Enum.Material.Plaster, Enum.Material.Pavement, Enum.Material.Slate
local WOOD, SAND_M = Enum.Material.Wood, Enum.Material.Sandstone
local UP = CFrame.Angles(0, 0, math.rad(90)) -- cylinder axis (X) → vertical
local hex = Color3.fromHex
-- Starlight palette (Fable §2.8 B): lilac-grey plaster on dark slate, pale sandstone roofs + coping, deep-teal tile, dark garden green.
local PLAST, PLAST_SPIRE, STONE, GATE = hex("8E86B5"), hex("A39BC8"), hex("4B4A72"), hex("6B6790")
local ROOF, COPING, PAVE, LAWN = hex("D8D0C5"), hex("CFC7BE"), hex("A59D9A"), hex("2F7D5B")
local FRAME, TEAL, ROCK, MOSS = hex("2B2238"), hex("1F6F78"), hex("3E3C63"), hex("2F7D5B")
local GREEN, GREEN_DEEP, TRUNK, VOUSSOIR = hex("2F7D5B"), hex("246347"), hex("5A3E28"), hex("9A93B0")

local OZ = 6000
local function L(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z + OZ)
end

local course, maps, M = Kit.newMap("Course_3")
course:SetAttribute("DisplayName", "Starlight Courtyard")
course:SetAttribute("LightingPreset", "NEON_DUSK")
local geo, deco = M.Geometry, M.Decor
for _, n in { "Spawns", "PowerupSpawns" } do
	M[n] = Instance.new("Folder")
	M[n].Name = n
	M[n].Parent = course
end

-- ── Shell helpers (all props) ─────────────────────────────────────────────
-- Box prop spanning x0..x1, y0..y1, z0..z1 grown by `proud` on the four sides (sleeves, bands, caps).
local function box(name: string, x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, proud: number, color: Color3, mat: Enum.Material?)
	return prop({ Name = name, Size = Vector3.new(x1 - x0 + proud * 2, y1 - y0, z1 - z0 + proud * 2),
		CFrame = CFrame.new(L((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)), Color = color, Material = mat or SMOOTH }, deco)
end
-- Cap over a walkable top: 1.2-tall slab 0.18 past every face (the coping band on the walls, the paving on top), its top 0.1 above
-- the real floor. A prop: the body block underneath is the floor and the wall face. 1 part.
local function cap(name: string, x0: number, x1: number, z0: number, z1: number, top: number, color: Color3, mat: Enum.Material?)
	return box(name .. "Cap", x0, x1, top - 1.1, top + 0.1, z0, z1, 0.18, color, mat)
end
-- Ellipsoid prop (block + Sphere mesh fills any Size).
local function blob(name: string, pos: Vector3, size: Vector3, color: Color3, mat: Enum.Material?, parent: Instance?): BasePart
	local p = prop({ Name = name, Size = size, CFrame = CFrame.new(pos), Color = color, Material = mat or SMOOTH }, parent or deco)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end
-- Vertical cylinder prop, base at `base`.
local function column(name: string, base: Vector3, h: number, dia: number, color: Color3, mat: Enum.Material?, parent: Instance?): BasePart
	return prop({ Name = name, Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, dia, dia), CFrame = CFrame.new(base + Vector3.new(0, h / 2, 0)) * UP,
		Color = color, Material = mat or SMOOTH }, parent or deco)
end
-- Corner quoin column at a building corner (cx, cz), outward signs (sx, sz): 1.2 square, 0.15 proud on both faces. 1 part.
local function quoin(cx: number, cz: number, sx: number, sz: number, y0: number, y1: number, color: Color3, mat: Enum.Material?)
	local xa, xb, za, zb = cx - sx * 1.05, cx + sx * 0.15, cz - sz * 1.05, cz + sz * 0.15
	return box("Quoin", math.min(xa, xb), math.max(xa, xb), y0, y1, math.min(za, zb), math.max(za, zb), 0, color, mat)
end
-- Inset warm window on a face point (x, y, z) with outward normal (nx, nz): dark frame plate 0.06 proud + Neon pane 0.1 proud.
-- `hero` windows also breathe (GlowBreathe) and carry a small PointLight (WorldFX keeps only the 4 nearest lit). 2 parts.
local function window(x: number, y: number, z: number, nx: number, nz: number, w: number, h: number, hero: boolean?, warm: boolean?)
	local at = L(x, y, z)
	local cf = CFrame.lookAt(at, at + Vector3.new(nx, 0, nz)) -- front (−Z) faces out
	prop({ Name = "WindowFrame", Size = Vector3.new(w + 0.7, h + 0.7, 0.06), CFrame = cf * CFrame.new(0, 0, -0.03), Color = FRAME }, deco)
	local pane = prop({ Name = "Window", Size = Vector3.new(w, h, 0.04), CFrame = cf * CFrame.new(0, 0, -0.08), Color = if warm then C.bulb else C.lantern,
		Material = Enum.Material.Neon, CastShadow = false }, deco)
	if hero then
		local l = Instance.new("PointLight")
		l.Color, l.Brightness, l.Range, l.Shadows = C.lantern, 1.2, 16, false
		l.Parent = pane
		pane:SetAttribute("Period", 5)
		CollectionService:AddTag(pane, "GlowBreathe")
	end
	return pane
end
-- Round-headed (gallery) window: Neon pane + Neon disc head, `hero` breathes. 2 parts.
local function archWindow(x: number, y: number, z: number, nx: number, nz: number, w: number, h: number, hero: boolean?)
	local pane = window(x, y, z, nx, nz, w, h, hero)
	local at = L(x, y + h / 2, z)
	local cf = CFrame.lookAt(at, at + Vector3.new(nx, 0, nz)) * CFrame.Angles(0, math.rad(90), 0) -- cylinder axis X → out
	prop({ Name = "WindowHead", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.04, w, w), CFrame = cf * CFrame.new(0.08, 0, 0), Color = C.lantern,
		Material = Enum.Material.Neon, CastShadow = false }, pane)
end
-- Cliff skirt run along an outer face from (x0, z0) to (x1, z1), its back plane on the face, `out` = outward normal, top at `topY`.
-- One module size round the whole island (SKIRT_S: every module 28.8 tall), stretched along the face only to tile the run exactly;
-- variants cycle A/B/C. 2 parts per module (fallback).
local SKIRT_S = 1.6
local skirtN = 0
local function skirt(x0: number, z0: number, x1: number, z1: number, out: Vector3, topY: number)
	local a, b = L(x0, topY, z0), L(x1, topY, z1)
	local len = (b - a).Magnitude
	local n = math.max(1, math.floor(len / (20 * SKIRT_S) + 0.5))
	for i = 1, n do
		skirtN += 1
		local c = a:Lerp(b, (i - 0.5) / n)
		Kit.cliffSkirt(CFrame.lookAt(c, c - out), deco, ({ "A", "B", "C" })[skirtN % 3 + 1], ROCK, MOSS, SKIRT_S, len / n)
	end
end
-- Rock underside under a deck footprint: a broad flattened ellipsoid whose top half hides inside the decks above (top = yRef + B/2,
-- keep it under the deck top) + (big ones) a deeper narrower keel lobe. No flat underside survives. 1–2 parts.
local function underside(x: number, z: number, A: number, B: number, yRef: number, keel: boolean?)
	blob("Underside", L(x, yRef - B / 2, z), Vector3.new(A * 2, B * 2, A * 1.9), ROCK)
	if keel ~= false then
		blob("Underside", L(x + A * 0.12, yRef - 0.6 * B - 18, z - A * 0.08), Vector3.new(A * 1.1, 40, A), hex("34325A"))
	end
end
-- Stone planter box (1 part) in a dead corner, w square, 1.6 tall.
local function planter(x: number, y: number, z: number, w: number)
	box("Planter", x - w / 2, x + w / 2, y, y + 1.6, z - w / 2, z + w / 2, 0, STONE, SLATE_M)
end
-- Slim cypress: trunk + two stacked spindles (multi-tier, never a single ball). 3 parts.
local function cypress(x: number, y: number, z: number, h: number)
	local m = Instance.new("Model")
	m.Name = "Cypress"
	column("Trunk", L(x, y, z), h * 0.25, 0.9, TRUNK, WOOD, m)
	blob("Spire", L(x, y + h * 0.5, z), Vector3.new(h * 0.3, h * 0.72, h * 0.3), GREEN_DEEP, SMOOTH, m)
	blob("Tip", L(x, y + h * 0.82, z), Vector3.new(h * 0.18, h * 0.4, h * 0.18), GREEN, SMOOTH, m)
	m.Parent = deco
end
-- Canopy tree: trunk + a chunky 6-lobe flattened dark-green crown that reads as one lumpy mass (interim until the wave-2 tree mesh;
-- PuffyCloudTree is never used here, its baked texture ignores tinting). 7 parts.
local function canopyTree(x: number, y: number, z: number, s: number)
	local m = Instance.new("Model")
	m.Name = "CanopyTree"
	column("Trunk", L(x, y, z), 8 * s, 1.6 * s, TRUNK, WOOD, m)
	for i, c in { { 0.2, 11.0, 0.1, 8.4, GREEN }, { -3.0, 8.6, 1.8, 6.6, GREEN_DEEP }, { 2.8, 9.0, -1.9, 6.8, GREEN_DEEP },
		{ 0.6, 8.2, -3.2, 6.0, GREEN }, { -1.2, 8.0, 3.2, 5.6, GREEN_DEEP }, { 0, 13.2, -0.6, 5.0, GREEN } } do
		blob("Leaves" .. i, L(x + c[1] * s, y + c[2] * s, z + c[3] * s), Vector3.new(c[4], c[4] * 0.7, c[4] * 0.92) * s, c[5], SMOOTH, m)
	end
	m.Parent = deco
end
-- Flush mosaic arrow inlay on a floor top `y` pointing along flat `dir`: stem + diamond head, matte stone 15% lighter, +0.03. 2 parts.
local function arrows(x: number, y: number, z: number, dir: Vector3)
	local base = CFrame.lookAt(L(x, y + 0.13, z), L(x, y + 0.13, z) + dir)
	local tone = hex("C4BCB6")
	prop({ Name = "MosaicArrow", Size = Vector3.new(0.9, 0.06, 3), CFrame = base * CFrame.new(0, 0, 0.6), Color = tone, Material = PAVE_M, CastShadow = false }, deco)
	prop({ Name = "MosaicArrow", Size = Vector3.new(2, 0.06, 2), CFrame = base * CFrame.new(0, 0, -1.2) * CFrame.Angles(0, math.rad(45), 0), Color = tone,
		Material = PAVE_M, CastShadow = false }, deco)
end

-- ── Gameplay helpers (collision skeleton: geometry identical to the pre-reskin builder) ──
-- Solid terrace block spanning x0..x1, z0..z1, top at `top`, `depth` deep, under a cap (`capColor`). 2 parts.
local function deck(name: string, x0: number, x1: number, z0: number, z1: number, top: number, depth: number, body: Color3, bodyMat: Enum.Material,
	capColor: Color3, capMat: Enum.Material?)
	part({ Name = name, Size = Vector3.new(x1 - x0, depth, z1 - z0), CFrame = CFrame.new(L((x0 + x1) / 2, top - depth / 2, (z0 + z1) / 2)),
		Color = body, Material = bodyMat }, geo)
	cap(name, x0, x1, z0, z1, top, capColor, capMat)
end
-- Mantle-height stone block (instead of stairs) under a sandstone cap. 2 parts.
local function step(name: string, x0: number, x1: number, z0: number, z1: number, y0: number, top: number)
	part({ Name = name, Size = Vector3.new(x1 - x0, top - y0, z1 - z0), CFrame = CFrame.new(L((x0 + x1) / 2, (y0 + top) / 2, (z0 + z1) / 2)),
		Color = GATE, Material = SLATE_M }, geo)
	cap(name, x0, x1, z0, z1, top, ROOF, SAND_M)
end
-- Matte box (central block + spire).
local function brick(name: string, x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, color: Color3, mat: Enum.Material)
	part({ Name = name, Size = Vector3.new(x1 - x0, y1 - y0, z1 - z0), CFrame = CFrame.new(L((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)),
		Color = color, Material = mat }, geo)
end
-- Wall-jump face spanning a box (x0..x1, y0..y1, z0..z1).
local function wj(x0: number, x1: number, y0: number, y1: number, z0: number, z1: number)
	Kit.wjWall(CFrame.new(L((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)), Vector3.new(x1 - x0, y1 - y0, z1 - z0), geo, { base = STONE, cap = TEAL })
end
-- Mushroom whose hitbox TOP is at `top` (hitbox centre top − 0.9).
local function mush(x: number, top: number, z: number, power: number)
	Kit.mushroom(L(x, top - 0.9, z), power, geo)
end
-- Trampoline standing on a deck: top 1.4 above it (Kit default height, so the hitbox is unchanged).
local function tramp(x: number, deckTop: number, z: number, power: number)
	Kit.trampoline(L(x, deckTop + 0.7, z), power, geo)
end
local nB, cpN = 0, 0
local function b(x: number, y: number, z: number)
	nB += 1
	Kit.banana(nB, L(x, y, z), M.Bananas)
end
local function cp(x: number, y: number, z: number)
	cpN += 1
	Kit.checkpoint(cpN, L(x, y, z), M.Checkpoints)
end
local function sign(text: string, x: number, y: number, z: number, facing: Vector3, width: number?)
	Kit.sign(text, x, y, z + OZ, deco, facing, width)
end
local EAST, WEST = Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0)
local NORTH, SOUTH = Vector3.new(0, 0, -1), Vector3.new(0, 0, 1)

-- ── Decks (corners + west terraces + courtyard) ───────────────────────────
-- L2 = plaster buildings under sandstone paved roofs; L1 = slate garden terraces under pale coping; L0 = slate under warm paving.
deck("Summit", -82, -50, -82, -50, 36, 40, PLAST, PLASTER, ROOF, PAVE_M) -- L2 NW: Start
deck("WestTerraceN", -82, -50, -50, -14, 18, 18, STONE, SLATE_M, COPING, SAND_M) -- L1, solid to L0
deck("GapPit", -82, -50, -14, -4, 0, 6, STONE, SLATE_M, PAVE, PAVE_M) -- L0 floor under the WT gap, opens east into the courtyard (no trap)
deck("WestTerraceS", -82, -50, -4, 40, 22.5, 22.5, STONE, SLATE_M, COPING, SAND_M) -- L1 sub-terrace (+4.5)
deck("SouthWestTower", -82, -50, 40, 82, 36, 36, PLAST, PLASTER, ROOF, PAVE_M) -- L2 SW: chimney top
deck("EastRidge", 46, 82, -82, -12, 36, 36, PLAST, PLASTER, ROOF, PAVE_M) -- L2 NE: catapult + canyon landing
deck("SouthEastDeck", 46, 82, 30, 82, 18, 18, STONE, SLATE_M, COPING, SAND_M) -- L1 SE: canyon run-up
deck("Courtyard", -50, 46, -40, 46, 0, 6, STONE, SLATE_M, PAVE, PAVE_M) -- L0 ring around the central block
deck("CanyonFloor", 46, 80, -12, 30, 0, 6, STONE, SLATE_M, PAVE, PAVE_M) -- L0 under the canyon, opens west into the courtyard
deck("ChimneyYard", -50, -30, 46, 72, 0, 6, STONE, SLATE_M, PAVE, PAVE_M) -- L0 chimney mouth
-- Garden lawns inset 1.6 inside each L1 coping (+0.03 over it).
for _, t in { { -82, -50, -50, -14, 18 }, { -82, -50, -4, 40, 22.5 }, { 46, 82, 30, 82, 18 } } do
	box("Lawn", t[1] + 1.6, t[2] - 1.6, t[5] + 0.06, t[5] + 0.13, t[3] + 1.6, t[4] - 1.6, 0, LAWN)
end
-- Two-tone roof paving, flush (+0.03): both roofs are landing zones, so nothing stands proud on them.
box("RoofInlay", 49, 79, 36.1, 36.13, -79, -15, 0, hex("BDB4AE"), PAVE_M) -- East Ridge
box("RoofInlay", -79, -53, 36.1, 36.13, 43, 79, 0, hex("BDB4AE"), PAVE_M) -- SW Tower
task.wait()

-- ── Start ──
-- SpeedrunService makes the Leaderboard at Start.Position + (0, 10, 16) in WORLD space = (−58, 46.3, −58): 14 × 18 × 1, x −65…−51,
-- y 37.3…55.3, z −58.5…−57.5 (collidable, never moved). Timber start gate across the run east: posts at z −81.2 / −66.8; the south
-- post sits ≈ 5.1 off the straight run line to the chute mouth (x −50, z −71…−61).
Kit.start(L(-58, 36, -74), course, EAST)
-- Ground the board: two timber posts, a slate sill filling the 1.3 gap under it, a teal tile cap.
for _, x in { -65.5, -50.5 } do
	box("BoardPost", x - 0.5, x + 0.5, 36.1, 56, -58.6, -57.4, 0, C.timber, WOOD)
end
box("BoardSill", -66, -50, 36.1, 37.3, -58.7, -57.3, 0, STONE, SLATE_M)
box("BoardCap", -66.4, -49.6, 55.3, 56.2, -58.9, -57.1, 0, TEAL, Enum.Material.ClayRoofTiles)
-- Sign on the Summit's east edge facing the start (west), 5 wide, south of the board: north post face z −57.1 clears the sill (−57.3).
-- (Fable's z −54.6 put the north post 0.4 into the board's east end.)
sign("ICE SLIDE → MUSHROOM → FLY!", -51.4, 36, -53.8, WEST, 5)
arrows(-63, 36, -65.5, EAST) -- Summit → chute mouth (x −50); z −65.5 keeps clear of the start ring (z ≤ −67.7)

-- ── Signature 4: 18° glossy ICE chute → 35° angled mushroom catapult → East Ridge ──
-- 50 long at 18°: drops 15.45 over 47.55 → bottom (−2.45, 20.55); 5° lip → lip end (3.53, 21.07). Slide reaches 65…74 (more on ice).
local lip = Kit.iceRamp(L(-50, 36, -66), EAST, 50, geo, "IceChute", 10, 18)
-- Mushroom leans 35° east with its top's lower edge at the lip end, so the slide runs straight into it:
-- top centre = lip + 5 (half-length) up the tilt, hitbox centre 0.9 below that → ≈ (7.1, 23.2, −66).
local tilt = Kit.tiltToward(EAST, 35)
local padC = lip + EAST * (5 * math.cos(math.rad(35))) + Vector3.new(0, 5 * math.sin(math.rad(35)), 0) - tilt.UpVector * 0.9
Kit.mushroom(padC, 145, geo, tilt).CanCollide = false -- allow entry through the uphill face while the touch launches the player
-- Power 145 (not 105: from L1-ish height a fast slide flattens the arc too much to reach L2). Feet start ≈ 23.9, ridge top 36 (+12.1):
--   s 74 → (h 133→90, vy 84.0): apex +18.0, t = (84 + √(84² − 2·196.2·12.1))/196.2 ≈ 0.66 s → 54 out (x ≈ 62)
--   s 70 → (h 90, vy 85.9): apex +18.8, t 0.69 s → 56 (x ≈ 64)      s 60 → (h 90, vy 90.6): apex +20.9, t 0.75 s → 61 (x ≈ 68)
--   walk-in s 30 → (h 90, vy 104.7): t 0.93 s → 73 (x ≈ 80); uncapped/v3 drag lands ≤ x 87 → the backstop wall drops you on the ridge
-- Ridge spans x 46…82, so every case lands with ≥ 14 margin before the edge. Faster ice entries only flatten h further (capped 90).
-- Apex (slide cases): t = vy/g 0.43…0.46 s → 36…39 out, feet +18.0…+20.9 (≈ 42…45) → B1 centre 37.5 out, y 44 catches all.
b(padC.X + 37.5, 44, -66) -- B1 ≈ (44.6, 44, −66)
wj(82, 84, 36, 50, -82, -38) -- ridge backstop for over-shooters (also a kick face)
cp(60, 36, -44)

-- ── Signature 1: staggered zig-zag wall-jump canyon (SE deck L1 → East Ridge L2), alternate east ⇄ west ──
-- East wall face x 80 (z −35…40); west wall face x 69 (z −10…20) — 11 across like the chimney: after a kick (out 13) you reach the
-- next wall's 3-stud ray zone in ≈ 5.5 / 13 = 0.42 s, rising 56·0.42 − 98.1·0.42² ≈ +6.2 per kick (14 across would lose height).
wj(80, 82, 0, 54, -35, 40)
wj(67, 69, 0, 50, -10, 20)
-- Run north at x ≈ 77.5, jump off z 30 (feet 18):
--   kick 1 east wall ≈ z 22, feet 26.4 (tangent 44, out west) → kick 2 west wall ≈ z 3.5, feet 32.6 (tangent 50, out east)
--   → crosses the ridge edge z −12 at t 0.31 s with feet ≈ 40.6 > 36 → lands ≈ z −17, x ≈ 77. Optional kick 3 on the east wall (z ≥ −35).
-- Kick-2 leg midpoint (t 0.21): z ≈ −7, x ≈ 73.5, feet ≈ 40.1.
b(73.5, 42.5, -7) -- B2: hitbox y 40.25…44.75 on the kick-2 leg
-- Board west of the x ≈ 77.5 run-up lane, facing arrivals from the bridge / deck steps.
sign("ZIG-ZAG: KICK LEFT, RIGHT, LEFT!", 66, 18, 36, WEST)
-- Miss → canyon floor (L0). Recovery toadstool against the SE deck's north face (west of the west wall): top 5.4, Power 100 → rise 25.5
-- → feet ≥ 25.5 even from a side touch (> 18), drift south onto the deck.
mush(58, 5.4, 24, 100)
arrows(58, 0, 6, SOUTH) -- canyon floor → recovery toadstool (cap edge z ≈ 18.75)
-- Bonus: the east wall + the ridge's south face make a natural 90° corner at (80, −12): L0 → L2 alternating 2 parts (8.57 + 5·7 > 36).
cp(62, 18, 66)
task.wait()

-- ── Signature 3: central terraced block (L1 roof) with two 1-second open archways (L0) = the GATEHOUSE ──
-- Block x −26…26, z −11…11. Arches x −19…−5 and 5…19: 14 wide × 11 tall × 22 long → 0.73 s at run speed, daylight both ends.
brick("PillarW", -26, -19, 0, 11, -11, 11, GATE, SLATE_M)
brick("PillarM", -5, 5, 0, 11, -11, 11, GATE, SLATE_M)
brick("PillarE", 19, 26, 0, 11, -11, 11, GATE, SLATE_M)
brick("RoofSlab", -26, 26, 11, 18, -11, 11, PLAST, PLASTER)
cap("Roof", -26, 26, -11, 11, 18, ROOF, PAVE_M)
-- Round voussoir arches on both faces: 9 tight stones on a radius 7…10 ring springing at y 4 (crown intrados = the 11 opening top),
-- darker than the kick walls, at the face plane z ±11; thickness alternates 0.36 / 0.32 so the overlaps never z-fight.
-- A Sway lantern hangs from each crown just inside the face. 9 + 3 parts per arch face.
for _, ax in { -12, 12 } do
	for _, side in { -1, 1 } do
		for k = 0, 8 do
			local th = (k + 0.5) * math.pi / 9
			local key = k == 4
			local r = if key then 8.8 else 8.5
			prop({ Name = if key then "Keystone" else "Voussoir",
				Size = Vector3.new(if key then 3.6 else 3.5, if key then 3.8 else 3, if k % 2 == 0 then 0.36 else 0.32),
				CFrame = CFrame.new(L(ax + math.cos(th) * r, 4 + math.sin(th) * r, side * 11)) * CFrame.Angles(0, 0, th - math.pi / 2),
				Color = if key then COPING else VOUSSOIR, Material = SAND_M }, geo)
		end
		Kit.hangingLantern(L(ax, 11, side * 10.6), deco)
	end
end
for _, px in { { -26, -19 }, { -5, 5 }, { 19, 26 } } do -- 2-stud slate base course on each gatehouse pillar
	box("GateBase", px[1], px[2], 0, 2, -11, 11, 0.15, STONE, SLATE_M)
end
b(-12, 2.5, 0) -- B3: west arch dead-centre (body 0…5)
b(12, 2.5, 0) -- B4: east arch dead-centre
-- Courtyard → roof: trampolines at the middle pillar's faces (frame clear of the face). Power 95 → rise 23 → feet 24.4 > 18; touching at
-- the far half (≥ 9 from the face) clears the 18 edge; nearer touches ride up the face and pop over at the apex.
tramp(0, 0, -16.4, 95)
tramp(0, 0, 16.4, 95)
arrows(0, 0, -32, SOUTH)
arrows(0, 0, 32, NORTH)
-- Courtyard → East Ridge: trampoline against the ridge's west face. Power 122 → rise 37.9 → feet 39.3 > 36.
tramp(40, 0, -30, 122)
arrows(24, 0, -30, EAST)
cp(-20, 18, -6)

-- ── Central spire (L3) = LANTERN CLOCK TOWER: slate base course, sandstone quoins, clocks E/S/W, glowing lantern-room band, open
-- lantern room on posts (52…66, above the walkable top + jump apex) under a deep-teal cross-gabled tile cap; ivy sticky wall on N ──
brick("Spire", -6, 6, 18, 52, -6, 6, PLAST_SPIRE, PLASTER)
cap("Spire", -6, 6, -6, 6, 52, ROOF, SAND_M)
box("SpireBase", -6, 6, 18, 21, -6, 6, 0.15, STONE, SLATE_M)
for _, q in { { -6, -6, -1, -1 }, { 6, -6, 1, -1 }, { -6, 6, -1, 1 }, { 6, 6, 1, 1 } } do
	quoin(q[1], q[2], q[3], q[4], 21, 50.9, ROOF, SAND_M)
end
for _, f in { { 6, 0, 1, 0 }, { 0, 6, 0, 1 }, { -6, 0, -1, 0 } } do -- clocks E / S (N is ivy, W faces the bridge: window only)
	window(f[1], 47.5, f[2], f[3], f[4], 3.2, 3.6, f[4] == 1, true) -- lit lantern-room band
	if f[1] == -6 then
		continue
	end
	local at = L(f[1], 41, f[2])
	local cf = CFrame.lookAt(at, at + Vector3.new(f[3], 0, f[4])) * CFrame.Angles(0, math.rad(90), 0) -- cylinder axis → out
	prop({ Name = "ClockFace", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 6.2, 6.2), CFrame = cf * CFrame.new(0.06, 0, 0), Color = hex("F4ECDD") }, deco)
	prop({ Name = "ClockHand", Size = Vector3.new(0.06, 2.6, 0.35), CFrame = cf * CFrame.new(0.15, 1.1, 0), Color = FRAME }, deco)
	prop({ Name = "ClockHand", Size = Vector3.new(0.06, 0.35, 1.9), CFrame = cf * CFrame.new(0.15, 0, 0.8), Color = FRAME }, deco)
end
-- Lantern room: 3 timber posts (the 4th, NE, is the grapple crane post) + teal cap: 4 wedges (each slope faces out, high edge at the
-- centre) = a 14-wide cross-gabled helm, eaves 66, ridge 73, brass finial, a warm lamp under it.
for _, q in { { -5.4, -5.4 }, { -5.4, 5.4 }, { 5.4, 5.4 } } do
	box("LanternPost", q[1] - 0.45, q[1] + 0.45, 52.1, 66, q[2] - 0.45, q[2] + 0.45, 0, C.timber, WOOD)
end
for _, o in { EAST, WEST, NORTH, SOUTH } do
	local c = L(0, 69.5, 0) + o * 3.5
	prop({ Class = "WedgePart", Name = "TowerCap", Size = Vector3.new(14, 7, 7), CFrame = CFrame.lookAt(c, c + o), Color = TEAL,
		Material = Enum.Material.ClayRoofTiles }, deco)
end
column("Finial", L(0, 72.5, 0), 4, 0.5, C.brass, Enum.Material.Metal)
local lamp = prop({ Name = "LanternCore", Size = Vector3.new(1.8, 1.4, 1.8), CFrame = CFrame.new(L(0, 65.2, 0)), Color = C.lantern, Material = Enum.Material.Neon,
	CastShadow = false }, deco)
local lampLight = Instance.new("PointLight")
lampLight.Color, lampLight.Brightness, lampLight.Range, lampLight.Shadows = C.lantern, 2, 28, false
lampLight.Parent = lamp
CollectionService:AddTag(lamp, "GlowBreathe")
-- Roof → spire: trampoline at each side face. Power 118 → feet ≈ 54.9 clears the 52 top (no mantle any more: 110 peaked 1.8 short).
tramp(11.4, 18, 0, 118)
tramp(-11.4, 18, 0, 118)
arrows(24, 18, 0, WEST)
arrows(-24, 18, 0, EAST)
b(7.5, 40, 0) -- B5: in the east trampoline's rising column, hugging the spire face (body passes 37.75…42.25 at x ≈ 7)
b(0, 54.5, 0) -- B6: spire peak
-- Bonus STICKY wall on the spire's north face (the one surface you may kick repeatedly): roof 18 → jump 26.6 → 3 same-wall kicks
-- (steer back in after each 13-out push) ≈ 34.6 / 42.6 / 50.6 → mantle the 52 top. Bottom flush with the roof, top 2 under the peak.
-- Kit.stickyWall dresses it as matte garden ivy.
Kit.stickyWall(CFrame.new(L(0, 34, -6.5)), Vector3.new(10, 32, 1), geo)
sign("STICKY WALL: MULTI-KICK!", -10.5, 18, -8.6, NORTH) -- posts at x −14.5 / −6.5, clear of the x −5…5 run-up
-- Optional grapple: East Ridge ↔ spire. Ring (26, 64, −4): 34.8 from the ridge edge (47, 39, −16), 23.7 from the spire top (range 60).
-- Brass ring on a chain from a timber hoist jib that leaves the clock tower's lantern room (post on the spire top's NE corner).
Kit.grapple(L(26, 64, -4), geo, L(5.4, 52.1, -5.4))
task.wait()

-- ── Over: L1 bridges into the roof (the courtyard below is the "around", the arches the "under") ──
for _, br in {
	{ Kit.bridge(L(-52, 22.5, 0), L(-24, 18, 0), 10, geo, "WestBridge") }, -- 28 long, gentle 9° downhill (deck z −5…5)
	{ Kit.bridge(L(48, 18, 34), L(22, 18, 8), 10, geo, "SouthEastBridge") }, -- 36.8 long = 1.2 s
} do
	br[1].Color = hex("76604F") -- deck: greyer walnut (Fable T3) so lanterns outshine the soffit; material / friction unchanged
	br[2].Color, br[3].Color = C.timber, C.timber -- rails: dark timber
end

-- ── Monkey-bar swing chain: West Terrace S (22.5) → central roof (18), alongside the bridge ──
-- 3 gold bars across z 5…12 (rails at the ends; just north edge of the roof is z 11), x −45 / −38 / −31, gently descending 32 → 31.
-- Running jump off the terrace edge x −50: at x −45 (t 0.17 s) feet ≈ 29.6 → body 29.6…34.6 overlaps bar-1's trigger 30.6…33.4.
-- Bridge walkers stay under the triggers (head ≤ 27.2 at x −45). Swing/release bar 3 → land on the roof (x ≥ −26) or drop to L0.
Kit.monkeyBarRow(L(-45, 32, 8.5), L(-31, 31, 8.5), 3, geo, 7)
for _, d in geo:GetDescendants() do -- timber side rails + brass knobs to match the pergola
	if d:IsA("BasePart") and (d.Name == "BarRail" or d.Name == "Knob") then
		d.Color = if d.Name == "BarRail" then C.timber else C.brass
	end
end
-- Timber pergola over the bars: posts on the WT-S deck (z 13.5) / gap pit floor (z −6) and the roof (z −6) / courtyard (z 13.5),
-- clear of the bridge lane (z −5…5) and the bar lane (z 5…12); beams at 37.5…38.3 and rafters above = 6 over the bars. 13 parts.
for _, pst in { { -50.6, 22.5, 13.5 }, { -50.6, 0, -6 }, { -25.4, 18, -6 }, { -25.4, 0, 13.5 } } do
	box("PergolaPost", pst[1] - 0.5, pst[1] + 0.5, pst[2], 38.3, pst[3] - 0.5, pst[3] + 0.5, 0, C.timber, WOOD)
end
for _, z in { -6, 13.5 } do
	box("PergolaBeam", -52, -24, 37.5, 38.3, z - 0.4, z + 0.4, 0, C.timber, WOOD)
end
for k = 0, 6 do
	local x = -50 + k * 4
	box("PergolaRafter", x - 0.3, x + 0.3, 38.3, 38.9, -7, 14.5, 0, C.timber, WOOD)
end
b(-38, 28, 8.5) -- B9: hanging-body height under bar 2 (root ≈ bar − 3.5); also a sideways hop off the bridge reaches it (apex feet 28.6)
sign("MONKEY BARS: SWING!", -57, 22.5, 16.5, WEST)

-- ── Signature 2a: 90° inside corner L0 → L1 (courtyard → West Terrace N), alternates 2 walls ──
-- Face A on the terrace's east face (top flush 18), face B perpendicular; corner at (−49, −34), opens into the courtyard.
wj(-50, -49, 0, 18, -34, -22)
wj(-49, -37, 0, 24, -36, -34)
-- jump 8.57 → kick A 16.5 → mantle the 18 top (1.5 above feet) or kick B to 24.5.
b(-47, 19.5, -32) -- B7: corner top (root sits ~1.5 off each face)

-- ── Signature 2b: 90° inside corner L1 → L2 (West Terrace N → Summit), alternates 2 walls ──
wj(-64, -52, 18, 36, -50, -49) -- face A on the Summit's south face, top flush 36
wj(-52, -50, 18, 42, -49, -37) -- face B; corner at (−52, −49)
-- 18 + 8.57 + 2 kicks (A, B) = 42.5 → mantle anywhere from feet 30.5.
b(-54.5, 37.5, -46.5) -- B8: pops through as you crest the Summit
-- Safe route up: 4.5 stone mantle steps (22.5 / 27 / 31.5, then the 36 top), 6 deep = 0.2 s each.
for k = 1, 3 do
	step("SummitStep" .. k, -82, -76, -32 - 6 * k, -26 - 6 * k, 18, 18 + 4.5 * k)
end
cp(-70, 18, -24)
-- WT gap (z −14…−4): running jump from 18 onto 22.5 — apex 8.57 at 8.9 out, so the 10 gap clears with 4 to spare.
task.wait()

-- ── Signature 2c: 11-wide chimney L0 → L2 (chimney yard → SW Tower), alternate the two facing side walls ──
-- Back face on the tower's east face (top flush 36) + two side walls 12 long; inner faces z 54.5 / 65.5 = 11 wide.
wj(-50, -49, 0, 36, 54.5, 65.5)
wj(-49, -37, 0, 40, 52.5, 54.5)
wj(-49, -37, 0, 40, 65.5, 67.5)
-- jump 8.57, kicks every ~0.3 s N ⇄ S: 16.6 / 24.5 / 32.5 (mantle OK) / 40.5 → 4–5 kicks blast through the top banana.
b(-46, 38.5, 60) -- B10: shaft top centre (hitbox 36.25…40.75)
-- Board in the yard's NE corner, angled to the courtyard (the old billboard clipped behind the chimney: "KICK SID…").
sign("KICK SIDE TO SIDE UP THE CHIMNEY!", -34, 0, 49, Vector3.new(1, 0, -1))
-- West Terrace S → SW Tower: toadstool (top 27.9) against the tower's north face, Power 95 → rise 23: top bounce feet 50.9,
-- side-touch from the deck feet 45.5 — both > 36.
mush(-66, 27.9, 34.6, 95) -- cap clear of the tower face (z 40)
arrows(-66, 22.5, 14, SOUTH) -- West Terrace S → tower toadstool (cap edge z ≈ 29.3)
b(-66, 40, 37.5) -- B11: in the rising column just before the face (body 37.75…42.25 at z ≈ 37 for a southbound runner)
cp(-68, 36, 62)
task.wait()

-- ── Signature 5: void bouncy-mushroom chain (SW Tower L2 ⇄ SE deck L1 over open sky, z 78) ──
-- Toadstools over the void (miss = reset), tops 10.5; their stems now run down to mossy rock shelves (below).
--   East: run off the tower edge x −50 → fall 25.5 in 0.51 s → 15.3 out → m1 (x −33, Power 105: 1.07 s → 32) → m2 (x −4, Power 95:
--   0.968 s → 29) → m3 (x 25) → +7.5 onto the deck: t 0.882 s → 26.5 → x 51.5 (deck from 46).
--   West: jump off the deck edge x 46 → 0.632 s → 19 → m3 → m2 → m1 (lands ≈ −31) → Power 105 → crosses x −50 at feet 37.7 > 36.
mush(-33, 10.5, 78, 105)
mush(-4, 10.5, 78, 95)
mush(25, 10.5, 78, 95)
b(10.5, 36, 78) -- B12: apex between m2 and m3 in both directions (feet 33.5)

-- ── Courtyard breakers (2-second rule): 4.5 stone hop blocks + mantle steps courtyard → SE deck ──
step("HopNW", -34, -26, -28, -20, 0, 4.5)
step("HopSW", -34, -26, 22, 30, 0, 4.5)
step("HopS", 8, 16, 28, 36, 0, 4.5)
for k = 1, 3 do -- 4.5 / 9 / 13.5 then the 18 deck
	step("DeckStep" .. k, 22 + 6 * k, 28 + 6 * k, 34, 42, 0, 4.5 * k)
end
cp(-14, 0, 38)
task.wait()

-- ══ VISUAL SHELL (props only; beside / below / above the routes, never on them) ══════════════════════════

-- ── L2 buildings: slate base course, lilac plaster body, paved roof cap (above), lit inset windows ──
-- Summit = tall townhouse: timber corner quoins, a timber floor belt, three storeys of windows on its outer faces.
box("SummitBase", -82, -50, 0, 3, -82, -50, 0.15, STONE, SLATE_M)
box("SummitBelt", -82, -50, 23.5, 24.4, -82, -50, 0.12, C.timber, WOOD)
for _, q in { { -82, -82, -1, -1 }, { -50, -82, 1, -1 }, { -82, -50, -1, 1 } } do
	quoin(q[1], q[2], q[3], q[4], 3, 34.9, C.timber, WOOD)
end
for _, y in { 19.5, 29.5 } do
	for _, z in { -74, -58 } do
		window(-82, y, z, -1, 0, 3, 4, y == 19.5 and z == -58)
	end
end
window(-74, 29.5, -82, 0, -1, 3, 4)
window(-58, 29.5, -82, 0, -1, 3, 4)
-- East Ridge = long arched gallery: sandstone pilasters between five round-headed windows on the north face, plus side windows.
box("RidgeBase", 46, 82, 0, 3, -82, -12, 0.15, STONE, SLATE_M)
for i = 1, 4 do -- between the five windows (the corners are the skirt / wall ends)
	local x = 46 + i * 36 / 5
	box("Pilaster", x - 0.6, x + 0.6, 3, 34.9, -82.2, -81.9, 0, ROOF, SAND_M)
end
for i = 1, 5 do
	archWindow(46 + (i - 0.5) * 36 / 5, 20, -82, 0, -1, 3.4, 8, i == 3)
end
window(82, 20, -66, 1, 0, 3, 4)
window(82, 20, -46, 1, 0, 3, 4)
for _, z in { -38.5, -17 } do -- courtyard side, clear of the trampoline's rising column (z −35…−25)
	window(46, 24, z, -1, 0, 3, 4, z == -17)
end
-- SW Tower = squat watchtower: sandstone quoins, a corbel band under the roof, tall arrow-slit windows.
box("TowerBase", -82, -50, 0, 3, 40, 82, 0.15, STONE, SLATE_M)
box("TowerCorbel", -82, -50, 31, 33, 40, 82, 0.2, ROOF, SAND_M)
for _, z in { 52, 70 } do
	window(-82, 20, z, -1, 0, 1.4, 5, z == 70)
end
window(-66, 20, 82, 0, 1, 1.4, 5)
window(-78, 26, 40, 0, -1, 1.4, 5) -- north face, clear of the toadstool column (x −71…−61)
window(-54, 26, 40, 0, -1, 1.4, 5)
task.wait()

-- ── Cliff skirts (twilight slate + garden green) round every outer / void face, so the square block vanishes ──
-- L1/L2 faces: top at the island's ground line Y 0 (buildings stand on the cliff). L0 walkable edges: top at −1.5 (a slate kerb shows).
skirt(-82, 82, -82, -82, WEST, 0) -- west, the whole length
skirt(-82, -82, -50, -82, NORTH, 0) -- Summit north
skirt(46, -82, 82, -82, NORTH, 0) -- East Ridge north
skirt(-50, -40, 46, -40, NORTH, -1.5) -- courtyard north edge (void under the chute)
skirt(-50, -82, -50, -40, EAST, 0) -- Summit + WT-N east (void side)
skirt(46, -40, 46, -82, WEST, 0) -- East Ridge west (void side)
skirt(82, -82, 82, 82, EAST, 0) -- east: ridge, canyon wall, SE deck
skirt(46, 82, 82, 82, SOUTH, 0) -- SE deck south
skirt(-82, 82, -50, 82, SOUTH, 0) -- SW Tower south
skirt(-50, 72, -30, 72, SOUTH, -1.5) -- chimney yard south edge
skirt(-30, 46, 46, 46, SOUTH, -1.5) -- courtyard south edge (void chain side)
skirt(-50, 72, -50, 82, EAST, 0) -- SW Tower east, south of the yard
skirt(-30, 46, -30, 72, EAST, -1.5) -- chimney yard east edge
skirt(46, 82, 46, 46, WEST, 0) -- SE deck west (void side)
-- Convex corners: pulled 3 studs inward along each outward normal, slimmer & matte sandstone (Fable T1).
for _, c in {
	{ -82, -82, 0, -1, -1 }, { -50, -82, 0, 1, -1 }, { 46, -82, 0, -1, -1 }, { 82, -82, 0, 1, -1 },
	{ 82, 82, 0, 1, 1 }, { 46, 82, 0, -1, 1 }, { -30, 72, -1.5, 1, 1 }, { -50, 82, 0, 1, 1 }, { -82, 82, 0, -1, 1 },
} do
	blob("CliffCorner", L(c[1] - c[4] * 3, c[3] - 14, c[2] - c[5] * 3), Vector3.new(15, 28, 15), ROCK, SAND_M)
end
-- Three-tier matte keel tapering continuously below the hem (tops at or below −34 fall-reset plane, Fable T1).
blob("Keel", L(0, -43, 0), Vector3.new(178, 18, 178), hex("34325A"), SAND_M)
blob("Keel", L(4, -60, -3), Vector3.new(132, 52, 126), hex("302E54"), SAND_M)
blob("Keel", L(9, -84, -7), Vector3.new(74, 66, 68), hex("2C2A4E"), SAND_M)
-- Rock undersides (tops hidden inside the decks above; L0 decks are only 6 deep, so their lobes stay flat).
underside(-66, -45, 18, 20, 0) -- Summit / WT-N
underside(-66, 15, 18, 20, 0) -- WT-S (at the gap pit, z −4, its surface is still under the pit floor)
underside(-66, 62, 18, 20, 0) -- SW Tower
underside(64, -47, 18, 20, 0) -- East Ridge
underside(64, 56, 18, 20, 0) -- SE deck
underside(-2, 3, 40, 10, -6) -- courtyard
underside(63, 9, 15, 10, -6, false) -- canyon floor
underside(-40, 59, 10, 10, -6, false) -- chimney yard
-- Rock tongue north of the courtyard under the chute end: carries the chute trestle and the catapult toadstool's stem.
blob("RockTongue", L(0, -4, -57), Vector3.new(36, 10, 34), ROCK)
blob("RockTongue", L(2, -14, -56), Vector3.new(20, 18, 18), hex("34325A"))
local stemFoot = padC - tilt.UpVector * 6
column("ToadstoolStem", Vector3.new(stemFoot.X, -0.5, stemFoot.Z), stemFoot.Y + 0.5, 3, C.cream)
-- Aqua-tile water slide trestle at x −8 (deck bottom ≈ 20.2), posts just inside the chute's edges, down onto the tongue.
for _, z in { -70.4, -61.6 } do
	box("Trestle", -8.6, -7.4, -1, 20.2, z - 0.6, z + 0.6, 0, C.timber, WOOD)
end
box("TrestleBeam", -8.5, -7.5, 17, 17.8, -71, -61, 0, C.timber, WOOD)
-- Rock tongue under the void chain: the three toadstools grow from mossy boulders ~16 below their tops (off-route, visual).
blob("RockTongue", L(-4, -13, 64), Vector3.new(88, 12, 40), ROCK)
blob("RockTongue", L(-4, -22, 70), Vector3.new(52, 18, 24), hex("34325A"))
for _, x in { -33, -4, 25 } do
	blob("Boulder", L(x, -10, 78), Vector3.new(14, 8, 12), ROCK)
	blob("MossShelf", L(x, -6.3, 78), Vector3.new(13, 2.4, 11), MOSS)
	column("ToadstoolStem", L(x, -6, 78), 9.7, 3, C.cream) -- up into the toadstool's own stem (bottom 3.6)
end
task.wait()

-- ── L0 piazza dressing: mosaic compass, glowing reflecting pool, planted cypresses ──
-- Compass inlay (flush, matte, +0.03 over the paving) in the open north band.
do
	-- layers 0.02 apart (tops +0.04 / +0.06 / +0.08 / +0.1 over the paving) so nothing z-fights
	local function at(top: number, h: number): CFrame
		return CFrame.new(L(-14, 0.1 + top - h / 2, -27))
	end
	prop({ Name = "Compass", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 9, 9), CFrame = at(0.04, 0.1) * UP, Color = hex("C9C0B0"), Material = PAVE_M }, deco)
	prop({ Name = "Compass", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 7.4, 7.4), CFrame = at(0.06, 0.1) * UP, Color = hex("6E6890"), Material = PAVE_M }, deco)
	for _, a in { 45, -45 } do
		prop({ Name = "CompassStar", Size = Vector3.new(1, 0.1, 8.4), CFrame = at(0.08, 0.1) * CFrame.Angles(0, math.rad(a), 0), Color = hex("E6DFD4") }, deco)
	end
	prop({ Name = "CompassStar", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 1.6, 1.6), CFrame = at(0.1, 0.1) * UP, Color = C.brass,
		Material = Enum.Material.Metal }, deco)
end
-- Reflecting pool x 14…28, z 19…27 (clear of the south trampoline, HopS, spawns and the deck steps): sandstone rim, cyan Neon
-- underlay (GlowBreathe + light) under a see-through aqua water skin (WaterFlow ripples it). Top +0.2 over the floor. 3 parts.
box("PoolRim", 12.6, 29.4, 0.04, 0.16, 17.6, 28, 0, ROOF, SAND_M) -- wide kerb, stops at HopS (z 28)
local glow = box("PoolGlow", 14, 28, 0.13, 0.17, 19, 27, 0, hex("1A8F9C"), Enum.Material.Neon)
local poolLight = Instance.new("PointLight")
poolLight.Color, poolLight.Brightness, poolLight.Range, poolLight.Shadows = C.fungi, 0.7, 14, false
poolLight.Parent = glow
glow:SetAttribute("Period", 6)
CollectionService:AddTag(glow, "GlowBreathe")
box("PoolDeep", 16, 26, 0.165, 0.175, 20.6, 25.4, 0, hex("12566B")) -- matte dark centre fakes depth
local water = box("PoolWater", 14, 28, 0.17, 0.2, 19, 27, 0, hex("2FA9B8"), Enum.Material.Glass)
water.Transparency, water.Reflectance, water.CastShadow = 0.3, 0.4, false
water:SetAttribute("Speed", 0.8)
CollectionService:AddTag(water, "WaterFlow")

-- ── Trees (10–12, dark garden green, never single balls) in dead corners / planters, firefly zones round the canopies ──
canopyTree(-78, 36, -78, 1) -- Summit NW
canopyTree(52, 36, -78, 1) -- East Ridge NW
canopyTree(58, 18, 54, 0.9) -- SE deck
canopyTree(-78, 36, 78, 1) -- SW Tower
cypress(-78, 22.5, 20, 15) -- WT-S west edge
for _, pt in { { -79.5, 18, -18, 13 }, { -79, 22.5, 37, 14 }, { 79, 18, 79, 15 }, { 79.5, 36, -79.5, 13 }, { -79.5, 36, 43, 13 } } do -- lawns + roofs, dead corners
	cypress(pt[1], pt[2], pt[3], pt[4])
end
for _, pt in { { -46, 0, 6, 14 }, { 43.5, 0, -16, 14 }, { -32.5, 0, 70, 12 }, { -46, 0, 40, 13 } } do -- piazza planters
	planter(pt[1], pt[2], pt[3], 3.4)
	cypress(pt[1], pt[2] + 1.6, pt[3], pt[4])
end
for _, f in { L(-78, 44, -78), L(52, 44, -78), L(58, 25, 54), L(-78, 44, 78), L(-46, 9, 6), L(-32.5, 8, 70) } do
	Kit.fireflies(f, 10, deco)
end
for _, side in { -1, 1 } do -- in front of both arch faces (block faces z ±11), clear of the solid pillars
	Kit.fireflies(L(0, 6, side * 17), 12, deco)
end
-- Iron lamp posts at the four courtyard corners of the gatehouse, each carrying a Sway lantern on a bracket (toward the gatehouse).
for _, p in { { -30, -14, 1 }, { 30, 14, -1 }, { -30, 14, 1 }, { 30, -14, -1 } } do
	column("LampPost", L(p[1], 0, p[2]), 10.4, 0.55, C.iron, Enum.Material.Metal)
	Kit.hangingLantern(L(p[1] + p[3] * 2.6, 9.6, p[2]), deco, Vector3.new(p[3], 0, 0))
end
task.wait()

-- ── Warm glow kit: bracket lanterns beside key kick walls / garden walls, fungi at shaded wall feet (never near the toadstools) ──
Kit.hangingLantern(L(80.4, 47.5, -60), deco, WEST) -- ridge backstop
Kit.hangingLantern(L(65.4, 15, 4), deco, WEST) -- canyon west wall, outer face
Kit.hangingLantern(L(-43, 14, 69.1), deco, SOUTH) -- chimney, outside the south wall
Kit.hangingLantern(L(49, 13, 28.4), deco, NORTH) -- SE deck retaining wall over the canyon floor
Kit.fungi(L(-24, 0.1, -12.6), deco, "A") -- gatehouse NW pillar foot
Kit.fungi(L(-44, 0.1, 69.6), deco, "B", 0.9) -- chimney, under its lantern
Kit.fungi(L(65.4, 0.1, -8), deco, "C") -- canyon west wall foot
Kit.fungi(L(11.5, 0.1, 17), deco, "B", 0.9) -- reflecting pool corner
-- Festoon string lights between the rooftops (timber poles on the roof corners; the clock tower's lantern room).
local function pole(x: number, y: number, z: number): Vector3
	box("LightPole", x - 0.35, x + 0.35, y, y + 8, z - 0.35, z + 0.35, 0, C.timber, WOOD)
	return L(x, y + 7.8, z)
end
Kit.stringLights(pole(-50.8, 36, -81.2), pole(46.8, 36, -81.2), deco, 7) -- Summit ⇄ East Ridge, along the north skyline
Kit.stringLights(L(-5.4, 60, 5.4), pole(-51, 36, 41), deco, 5) -- clock tower ⇄ SW Tower
Kit.stringLights(L(5.4, 60, 5.4), pole(47.4, 36, -38), deco, 5) -- clock tower ⇄ East Ridge
task.wait()

-- ── Sky: clustered dusk cloud puffs far below + two distant silhouette islands with lit windows (away from the Hub, local −z) ──
do
	local rng = Random.new(3)
	for _, cl in { { 260, -190, 120 }, { -300, -210, 260 }, { 120, -230, 420 } } do
		for k = 1, 6 do -- 6 puffs, wide size range, ±8 height jitter: a cluster never reads as one ellipsoid
			local s = rng:NextNumber(16, 56)
			blob("Cloud", L(cl[1] + rng:NextNumber(-40, 40), cl[2] + rng:NextNumber(-8, 8), cl[3] + rng:NextNumber(-30, 30)), Vector3.new(s * 1.6, s * 0.45, s),
				if k == 1 then hex("F6D6E8") else hex("FFFFFF"))
		end
	end
	for _, isl in { { 560, 110, 420, 1 }, { -520, 70, 640, 0.8 } } do
		local s = isl[4]
		local top = L(isl[1], isl[2], isl[3])
		blob("FarIsland", top - Vector3.new(0, 14 * s, 0), Vector3.new(60, 36, 52) * s, ROCK)
		blob("FarIsland", top, Vector3.new(58, 6, 50) * s, MOSS)
		prop({ Name = "FarHouse", Size = Vector3.new(14, 10, 10) * s, CFrame = CFrame.new(top + Vector3.new(0, 7 * s, 0)), Color = PLAST }, deco)
		prop({ Name = "FarWindow", Size = Vector3.new(3, 3, 0.2) * s, CFrame = CFrame.new(top + Vector3.new(0, 7 * s, -5.1 * s)), Color = C.lantern,
			Material = Enum.Material.Neon }, deco)
	end
end

-- ── Tag arena contracts (Opus §3.1): 14 spawns + 6 power-up spots, plain invisible non-colliding Parts (never SpawnLocation) ──
-- Spawns sit on the floor (RoundService teleports the root to Position + 4, like the Hub pads). PowerupSpawns are pickup points 3 up.
for i, s in {
	{ -66, 36, -66 }, { -66, 18, -30 }, { -66, 22.5, 20 }, { -66, 36, 60 }, { 60, 36, -60 }, { 64, 36, -24 }, { 64, 18, 50 },
	{ -30, 0, -30 }, { 30, 0, -30 }, { -30, 0, 30 }, { 30, 0, 30 }, { -18, 18, 6 }, { -40, 0, 60 }, { 62, 0, 8 },
} do
	prop({ Name = "Spawn_" .. i, Size = Vector3.new(4, 0.4, 4), CFrame = CFrame.new(L(s[1], s[2] + 0.2, s[3])), Transparency = 1 }, M.Spawns)
end
-- Opus listed (0, 21, 0), which is inside the spire (x/z ±6, y 18…52); moved 8.5 south onto the open roof.
for i, s in { { 0, 3, -30 }, { 0, 21, 8.5 }, { -66, 25.5, 0 }, { 64, 39, -40 }, { 64, 21, 60 }, { -40, 3, 60 } } do
	prop({ Name = "PowerupSpawn_" .. i, Size = Vector3.new(2, 2, 2), CFrame = CFrame.new(L(s[1], s[2], s[3])), Transparency = 1 }, M.PowerupSpawns)
end

-- ── Collision lock: C1 is a re-skin, so the skeleton must hash to the pre-reskin value ──
-- Rows = every BasePart with CanCollide plus every gameplay part (BouncePad, MonkeyBar, GrapplePoint, IceSurface, StickyWall,
-- BananaSpin, Start): "kind|x|y|z|sx|sy|sz" in 0.01-stud units (local to L(0, 0, 0)); checksum = Σ row hashes mod 1e9+7 (order-free).
-- EXPECTED = the pre-reskin builder's 67 rows (computed offline from the old FlowLab.luau: Python float32 replay and a Lune run agree).
local EXPECTED_CHECKSUM, EXPECTED_COLLIDERS = 646949750, 67
local LOCK_TAGS = { "BouncePad", "MonkeyBar", "GrapplePoint", "IceSurface", "StickyWall", "BananaSpin" }
local function collisionChecksum(model: Instance): (number, number)
	local h, n = 0, 0
	local function r(v: number): number
		return math.floor(v * 100 + 0.5)
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local kind = if d.Name == "Start" then "Start" else nil
			for _, t in LOCK_TAGS do
				if CollectionService:HasTag(d, t) then
					kind = t
				end
			end
			if kind or d.CanCollide then
				local p, s = d.CFrame.Position, d.Size
				local row = string.format("%s|%d|%d|%d|%d|%d|%d", kind or d.ClassName, r(p.X), r(p.Y), r(p.Z - OZ), r(s.X), r(s.Y), r(s.Z))
				local rh = 0
				for i = 1, #row do
					rh = (rh * 131 + string.byte(row, i)) % 1000000007
				end
				h = (h + rh) % 1000000007
				n += 1
			end
		end
	end
	return h, n
end

local spawnN, powerN = #M.Spawns:GetChildren(), #M.PowerupSpawns:GetChildren()
for _, s in M.Spawns:GetChildren() do
	assert(not s:IsA("SpawnLocation"), "Starlight Courtyard Spawns must be plain Parts, never SpawnLocation")
end
local sum, colliders = collisionChecksum(course)
print(("Starlight Courtyard collision checksum %d over %d parts (expected %d over %d); %d parts total"):format(sum, colliders, EXPECTED_CHECKSUM,
	EXPECTED_COLLIDERS, Kit.count))
assert(spawnN >= 12, "Starlight Courtyard wants 12+ Spawns")
assert(powerN >= 6, "Starlight Courtyard wants 6+ PowerupSpawns")
assert(nB == 12 and #M.Bananas:GetChildren() == 12 and cpN == 6, "Starlight Courtyard wants 12 bananas and 6 checkpoints")
assert(course:FindFirstChild("Start") ~= nil, "Starlight Courtyard lost its Start")
assert(sum == EXPECTED_CHECKSUM and colliders == EXPECTED_COLLIDERS, "Starlight Courtyard changed the collision skeleton (re-skin only!)")
-- fallback worst case (no GLBs); ≈ 680 once the 9 Blender assets import
assert(Kit.count <= 960, ("Starlight Courtyard is over the 960-part budget (%d)"):format(Kit.count))
course.Parent = maps
game:GetService("ChangeHistoryService"):SetWaypoint("Build Starlight Courtyard (Course_3)")
return ("Course_3 (Starlight Courtyard) built: %d parts, %d bananas, %d checkpoints, %d spawns, %d power-up spots, checksum %d"):format(
	Kit.count, nB, cpN, spawnN, powerN, sum)
