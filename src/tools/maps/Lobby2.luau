-- Builds Workspace.Maps.Lobby2 = "Peelhaven": the GREYBOX collision/gameplay layer of the new test lobby. Route graph, nodes and the
-- play-test record: docs/art-revamp2/layout.md. Run in Studio Edit mode (execute_luau). Re-runnable. Helpers on Kit.luau. Every part a
-- mesh will cover carries attribute Dress = "<slot>" (footprints: docs/art-revamp2/lobby2-build-notes.md + lobby2-collision.json).
-- Origin O = (6000, 200, 6000); every coordinate below is LOCAL through L() (x = east, z = south, plaza top = Y 0).
--
-- Safe under workspace.Maps (grep of src/ServerScriptService + clients, 2026-12-10): no `Start` part (SpeedrunService / HUD never treat
-- it as runnable, so its bananas are never collected and touch no totals), not in RoundService.ARENAS (never a tag arena, its Spawns
-- folder is ignored), no PowerupSpawns, and no part named `Portal_*` (SpeedrunService.Init wires every Portal_* under Maps to a
-- teleport): the gate sheets are `PortalSheet_*`. Spawn pads are plain props, never SpawnLocations, so the Hub stays the real spawn.
--
-- Physics = the LIVE v6 port (src/ReplicatedStorage/Shared/Config.luau): walk 20 / sprint 30; jump vy 24.43, g 61.07 up / 91.61 down
-- (apex 4.89; flat jump 0.727 s → 14.5 walk / 21.8 sprint); jump-up ≤ 4.5 by design; wall kick out 25.06, vy 27.48, never the same face
-- twice; pads vy = 0.558·Power; monkey bar = instant re-jump (flat ×0.9, vy 24.43); grapple range 60. Floors ≤ 45°.
--
-- Heartroot v2 (2026-12-10): the tree is FIXED and comes from docs/art-revamp2/heartroot-collision.json (derived from the approved mesh)
-- through the generated table tools/maps/Lobby2Heartroot.luau (python src/tools/maps/gen_heartroot.py): 4 spiral root crests (SE / NW / NE
-- crests + the SW root stair) climbing ≤ 26.6° onto the lookout deck (Y 26), non-walkable root bodies, the leaning trunk, the hall vault
-- boss (Y 16.4) and the skywater cascade (pools, kerbs, fall lips, stepping slabs, dry causeway x −7…7, z 14…54). What moved for it:
--   • Spawn stair + apron: the cascade causeway reaches the plaza at z 53.8, so the 14-wide stair runs z 52…60 with cheek walls x ±(7…9.2)
--     (art StairArc) and the apron / pads moved 10 south (apron z 60…72, pads arc round (0, 3, 184)). Side ramps gone (they hit the pools).
--   • Stairs are RAMPS through the art's tread noses (spawn 20.6°, gate 24°, gate front 28°): walking up 1- or 2-stud risers stalls in
--     Play, because the character collides through a 2 × 2 root riding 1.47 above the feet.
--   • Awning_E1 (slide down E1's west face) removed: the NE root crest fills its whole run-out (x 14…32, z −46…−2). Its replacement link
--     is a running jump between E1's roof (18) and the NE crest beside it (≈ 17, gap 13.9) — see layout.md edges.
--   • Trampoline removed: at the tower's east face the NW root now overhangs the pad (underside 6–8) and the belfry kiosk sits in the
--     landing; every other wall it could serve (E1/E2/E3, tower west) stands on the island rim, where its 1.6 s / 30–47-stud flight
--     overshoots an 18-deep roof into the void. The tower roof is reached by the kick chimney; E1 by the NE crest jump.
--   • Kick chimney: E block 3 thick (the NW root toe reaches x −48), top 24; W block top 30 (see the kickBlock calls).
--   • Root-toe steps (top 2.3, collision only) at the SE, NE and NW crest knuckles (4.6): 4.6 is only 0.29 under the jump apex.
--   • Grapple crane post (−44, 0, −14) → (−42, 0, −30) (old spot inside the NW root; then it hid the ring from the tower roof).
--   • Rooftop hut / kiosk colliders (art, eaves included) on E1, E2, E3 and the tower; parapets on the rim-side roof edges (Play: run-outs
--     off E2 / E3 / the tower fell into the void).
-- Kick blocks are a Lobby2-local plain cream block with one amber stripe (Kit.wjWall's timber frame is unchanged for other maps).
-- Monkey bars + rails are bronze / timber, never gold (gold = collectible only).
-- Expansion (2026-12-10, layout.md "EXPANSION"): the three islets became districts (Sprout Garden SW: garden bowl + trampoline Power 67 +
-- single-kick lookout; Kite Pier NE: ledge course → W2 → bars → W1 roof → launch hoops; Lantern Wharf NW: wharf, dock 12 below by stair
-- and ice slide, boardwalk), the Promenade lane (Y −10, θ 48…102 round the SW / W rim, stairs A / B, hurdles, slide-under beam), the Sky
-- Loop (hoops → Sky islet 1 (38) → rope bridge → Sky islet 2 (46) → chute onto E2, stopped by the House_B hut), the cascade swing ring,
-- the rooftop bunting run (crate 3 → market stall → spawn coping), awnings / balcony colliders, and two collision corrections (E2 hut
-- box; trunk r 8 at Y 24…32 + r 12.5 at Y 32…40). Every BasePart carries a Dress slot (lobby2-collision.json).
local Http = game:GetService("HttpService")
local Kit = loadstring(Http:GetAsync("http://127.0.0.1:34873/tools/maps/Kit.luau?t=" .. os.clock()))()
local FK = loadstring(Http:GetAsync("http://127.0.0.1:34873/tools/maps/FeatureKit.luau?t=" .. os.clock()))()(Kit)
local HR = loadstring(Http:GetAsync("http://127.0.0.1:34873/tools/maps/Lobby2Heartroot.luau?t=" .. os.clock()))()
local CollectionService = game:GetService("CollectionService")
local part, prop = Kit.part, Kit.prop
local hex = Color3.fromHex
local SMOOTH, NEON, GLASS = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Glass
local UP = CFrame.Angles(0, 0, math.rad(90)) -- cylinder axis (X) → vertical

-- style.md §4 lit tones (greybox is on-palette): stucco stone, roof coral, timber, Heartroot bark, foliage mid, rock, skywater.
local STONE, ROOF, TIMBER, BARK = hex("F7E6C8"), hex("EE7B50"), hex("A8683F"), hex("C58A60")
local GRASS, ROCK, STONE_MID, SKYWATER = hex("6DB85C"), hex("D2A27E"), hex("E3C9A2"), hex("7FF0E0")
local CREAM, AMBER, BRONZE = hex("FFF4E0"), hex("FFB870"), hex("B9803F")

local O = Vector3.new(6000, 200, 6000)
local function v3(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end
local function L(x: number, y: number, z: number): Vector3
	return O + Vector3.new(x, y, z)
end
local SOUTH, EAST = v3(0, 0, 1), v3(1, 0, 0)

local lobby, maps, M = Kit.newMap("Lobby2")
lobby:SetAttribute("DisplayName", "Peelhaven")
lobby:SetAttribute("LightingPreset", "LANTERN")
M.Checkpoints:Destroy() -- free-roam lobby: no checkpoints, no Start
local geo, deco = M.Geometry, M.Decor
for _, n in { "Spawns", "Cameras" } do
	M[n] = Instance.new("Folder")
	M[n].Name = n
	M[n].Parent = lobby
end
local function group(name: string, parent: Instance?): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent or geo
	return m
end
local HEART, MARKET, YARD = group("Heartroot"), group("MarketRow"), group("TrainingYard")
local SPAWN_T, GATE_T, SKYWATER_T = group("SpawnTerrace"), group("GateTerrace"), group("Skywater")

-- ── Helpers (collidable, SmoothPlastic, local coords) ─────────────────────
local function dress(p: BasePart, slot: string?): BasePart
	if slot then
		p:SetAttribute("Dress", slot)
	end
	return p
end
-- Box spanning x0..x1, y0..y1, z0..z1.
local function solid(name: string, parent: Instance, x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, color: Color3,
	slot: string?): BasePart
	return dress(part({ Name = name, Size = v3(x1 - x0, y1 - y0, z1 - z0), CFrame = CFrame.new(L((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)),
		Color = color, Material = SMOOTH }, parent), slot)
end
-- Vertical cylinder r at (x, z) from y0 to y1.
local function cyl(name: string, parent: Instance, x: number, z: number, y0: number, y1: number, r: number, color: Color3, slot: string?): BasePart
	return dress(part({ Name = name, Shape = Enum.PartType.Cylinder, Size = v3(y1 - y0, r * 2, r * 2), CFrame = CFrame.new(L(x, (y0 + y1) / 2, z)) * UP,
		Color = color, Material = SMOOTH }, parent), slot)
end
-- Box whose TOP centreline runs a → b (local points), `thick` deep under it (Kit.bridge's construction).
local function slab(name: string, parent: Instance, a: Vector3, b: Vector3, width: number, thick: number, color: Color3, slot: string?): BasePart
	local wa, wb = O + a, O + b
	return dress(part({ Name = name, Size = v3(width, thick, (wb - wa).Magnitude), CFrame = CFrame.lookAt((wa + wb) / 2, wb) * CFrame.new(0, -thick / 2, 0),
		Color = color, Material = SMOOTH }, parent), slot)
end
-- Solid WedgePart from base height a.Y up to b: its slope runs from a (low edge) to b; tall face at b (WedgePart's tall back is
-- local +Z, Hub.luau:487). Used for stairs: the collider is the ramp through the art's tread noses (like the Heartroot stair).
local function wedge(name: string, parent: Instance, a: Vector3, b: Vector3, width: number, color: Color3, slot: string?): BasePart
	local flat = v3(b.X - a.X, 0, b.Z - a.Z)
	local h = b.Y - a.Y
	local mid = O + v3((a.X + b.X) / 2, a.Y + h / 2, (a.Z + b.Z) / 2)
	return dress(part({ Class = "WedgePart", Name = name, Size = v3(width, h, flat.Magnitude), CFrame = CFrame.lookAt(mid, mid - flat), Color = color,
		Material = SMOOTH }, parent), slot)
end
local function sign(text: string, x: number, y: number, z: number, facing: Vector3)
	local w = L(x, y, z)
	return Kit.sign(text, w.X, w.Y, w.Z, deco, facing, 6)
end
-- Non-colliding placeholder portal sheet (skywater), named PortalSheet_* on purpose (see header). 1 part.
local function portalSheet(label: string, cf: CFrame, w: number, h: number)
	local p = prop({ Name = "PortalSheet_" .. label, Size = v3(w, h, 0.4), CFrame = cf, Color = SKYWATER, Material = NEON, Transparency = 0.35,
		CastShadow = false }, deco)
	return dress(p, "PortalSheet_" .. label)
end
-- Lobby2 kick block: plain cream body + ONE amber stripe (a non-colliding ring 0.1 proud at 60% height). Kickable like any steep face.
local function kickBlock(name: string, x0: number, x1: number, y1: number, z0: number, z1: number): BasePart
	local b = solid(name, YARD, x0, x1, -1, y1, z0, z1, CREAM, name)
	local y = -1 + (y1 + 1) * 0.6
	prop({ Name = "Stripe", Size = v3(x1 - x0 + 0.2, 1.2, z1 - z0 + 0.2), CFrame = CFrame.new(L((x0 + x1) / 2, y, (z0 + z1) / 2)), Color = AMBER }, b)
	return b
end
local nB = 0
local function b(x: number, y: number, z: number)
	nB += 1
	Kit.banana(nB, L(x, y, z), M.Bananas)
end

-- ── Landmass: expanded main disc r 118 (top 0, 6 thick) + radial sunlit promenade terrace ──
local PLAZA_R = 118
local OUTER_SHIFT = 42
cyl("PlazaDisc", geo, 0, 0, -6, 0, PLAZA_R, STONE, "Plaza")
-- Raised outer promenade trim curb segments with open cardinal sprint lanes
do
	local promGroup = group("OuterPromenade", geo)
	for i = 0, 7 do
		local a0 = i * 45 + 9
		local a1 = i * 45 + 36
		local mid = math.rad((a0 + a1) / 2)
		local rMid = PLAZA_R - 2.2
		local arcLen = 2 * rMid * math.sin(math.rad((a1 - a0) / 2))
		local p = L(rMid * math.cos(mid), 0.75, rMid * math.sin(mid))
		local out = v3(math.cos(mid), 0, math.sin(mid))
		dress(part({ Name = "PromenadeCurb_" .. (i + 1), Size = v3(arcLen, 1.5, 4.4), CFrame = CFrame.lookAt(p, p + out),
			Color = STONE_MID, Material = SMOOTH }, promGroup), "Plaza")
	end
	-- Radial stone sprint lanes on the east, west, and south approaches
	for _, lane in { { v3(66, 0, 0), v3(114, 0, 0) }, { v3(-66, 0, 0), v3(-114, 0, 0) }, { v3(0, 0, 78), v3(0, 0, 114) } } do
		local wa, wb = O + lane[1], O + lane[2]
		dress(prop({ Name = "SprintLane", Size = v3(12, 0.14, (wb - wa).Magnitude),
			CFrame = CFrame.lookAt((wa + wb) / 2, wb) * CFrame.new(0, 0.05, 0), Color = CREAM, Material = SMOOTH, CastShadow = false }, deco), "Plaza")
	end
	-- Radial south stone stair off the back of SpawnApron onto the expanded plaza terrace
	wedge("SpawnSouthStair", SPAWN_T, v3(0, 0, 80), v3(0, 3, 72), 16, STONE, "SpawnStair")
end

-- ── Spawn terrace (S, top 3), south of the cascade ────────────────────────
solid("SpawnApron", SPAWN_T, -30, 30, -5, 3, 60, 72, STONE, "SpawnTerrace")
-- 14 wide = the causeway. Art StairArc = risers of 1 at z 54 / 57 / 60; the collider is one 20.6° ramp under its treads (0 at z 52 → 3 at
-- z 60), because walking UP 1-stud risers stalls in Play (the 2 × 2 root rides 1.47 above the feet and catches each riser).
wedge("SpawnStair", SPAWN_T, v3(0, 0, 52), v3(0, 3, 60), 14, STONE, "SpawnStair")
for _, s in { -1, 1 } do -- cheek walls (art StairArc: x ±7…9.2, 2.3 at the foot) sloping to flush with the apron at its edge
	slab("StairCheek", SPAWN_T, v3(s * 8.1, 2.3, 53.6), v3(s * 8.1, 3, 60), 2.2, 4, STONE, "SpawnStair")
end
-- 8 pads in a gentle arc (r 120 round (0, 3, 184)) along the terrace's north edge, each turned to face the trunk: plain props.
for k = 0, 7 do
	local th = math.rad(-12.5 + 25 * k / 7)
	local p = L(120 * math.sin(th), 3.2, 184 - 120 * math.cos(th))
	local s = prop({ Name = "Spawn_" .. (k + 1), Size = v3(6, 0.4, 6), CFrame = CFrame.lookAt(p, v3(O.X, p.Y, O.Z)), Color = STONE_MID, CastShadow = false },
		M.Spawns)
	dress(s, "SpawnPad_" .. (k + 1))
end

-- ── Gate terrace (N lobe, top 4) + Grand Gate (framed by the root hall from C1) ──
cyl("GateLobe", GATE_T, 0, -87, -2, 4, 26, STONE, "GateTerrace") -- front edge z −61 = the top of the gate ramp (no lip)
solid("GateApron", GATE_T, -19, 19, -2, 4, -66, -61, STONE, "GateTerrace")
-- Gate steps: one 24° ramp 0 → 4 over z −52…−61 under the art's broad steps (2-high and 1-high risers both stall a walk in Play).
wedge("GateStep", GATE_T, v3(0, 0, -52), v3(0, 4, -61), 38, STONE, "GateStep")
for _, s in { -1, 1 } do
	solid("GrandGatePost", GATE_T, s * 10.5 - 2.5, s * 10.5 + 2.5, 4, 28, -74.5, -69.5, STONE, "GrandGate")
end
-- Art GrandGate front steps (l2_stone_gates.py: rise 0.4, tread 0.75, x ±14.8) and the 1.2 threshold under the arch (x ±8).
-- collider = the 28° ramp through the step noses (4 at z −66.15 → 5.2 at z −68.4), then the threshold slab.
wedge("GateFrontSteps", GATE_T, v3(0, 4, -66.15), v3(0, 5.2, -68.4), 29.6, STONE, "GrandGate")
solid("GateThreshold", GATE_T, -8, 8, 2, 5.2, -74.5, -68.4, STONE, "GrandGate")
portalSheet("Courses", CFrame.new(L(0, 14, -72)), 16, 17.6)
sign("Courses", -14, 4, -64, SOUTH)
task.wait()

-- ── Heartroot (fixed: heartroot-collision.json) ───────────────────────────
-- Sub-Models per root keep the dress grouping; walk boxes (crests), stair, bodies, trunk; the cascade goes to Skywater.
local sub: { [string]: Model } = {}
local function subModel(name: string, parent: Instance): Model
	if not sub[name] then
		sub[name] = group(name, parent)
	end
	return sub[name]
end
for _, bx in HR.boxes do
	local owner, slot
	if bx.group == "cascade" then
		owner, slot = SKYWATER_T, "Cascade"
	elseif bx.group == "trunk" then
		owner, slot = HEART, bx.name
	elseif bx.group == "stair" then
		owner, slot = subModel("RootSW", HEART), "RootStair"
	else
		local root = string.match(bx.name, "^Root(%u%u)_") or "Secondary"
		owner, slot = subModel(if root == "Secondary" then "SecondaryLegs" else "Root" .. root, HEART), if root == "Secondary" then bx.name else "Root" .. root
	end
	local p = part({ Name = bx.name, Size = Vector3.new(table.unpack(bx.size)), CFrame = CFrame.new(table.unpack(bx.cf)) + O,
		Shape = if bx.shape == "cylinder" then Enum.PartType.Cylinder else nil, Color = if bx.group == "cascade" then STONE_MID else BARK,
		Material = SMOOTH }, owner)
	p:SetAttribute("Group", bx.group)
	dress(p, slot)
end
-- Trunk collision (modellers' correction 2026-12-10, the crown now starts at Y 43): the JSON's one r 8 cylinder Y 24…56 becomes r 8 for
-- Y 24…32 and r 12.5 for Y 32…40, nothing above, on the same 3° lean axis. No other tree box changes.
do
	local t = HEART:FindFirstChild("Trunk") :: BasePart
	local axis, c0 = t.CFrame.RightVector, t.Position -- cylinder axis = local X; JSON centre Y 40, length 32
	local s0 = -t.Size.X / 2 -- axis parameter at the bottom (Y 24)
	for _, seg in { { "Trunk", 0, 8, 8 }, { "TrunkCollar", 8, 16, 12.5 } } do
		local mid = c0 + axis * (s0 + (seg[2] + seg[3]) / 2 / axis.Y)
		local p = part({ Name = seg[1], Shape = Enum.PartType.Cylinder, Size = v3((seg[3] - seg[2]) / axis.Y, seg[4] * 2, seg[4] * 2),
			CFrame = t.CFrame.Rotation + mid, Color = BARK, Material = SMOOTH }, HEART)
		p:SetAttribute("Group", "trunk")
		dress(p, "Trunk")
	end
	t:Destroy()
end
-- Root-toe steps: a 2.3 hop in front of each 4.6 knuckle (SE, NE, NW crests), 7 wide (the crest width) × 4.3, along the climb line.
-- SE / NW: 6.3 deep, so a sprinting hop has time to jump before the knuckle face (pressing Jump against it is a wall kick, by rule).
-- NE: 4 wide × 4.3, shifted 1.5 south-west, so it stays south of z −43 (the chute run-out lane is z −50…−40, flown along z −45).
for _, c in HR.crests do
	if c.from[2] > 1 then
		local first = HEART:FindFirstChild("Root" .. c.root, true):FindFirstChild("Root" .. c.root .. "_Crest_01") :: BasePart
		local dir = Vector3.new(first.CFrame.LookVector.X, 0, first.CFrame.LookVector.Z).Unit -- JSON cframe: back = −climb, so look = climb
		local from = v3(c.from[1], 0, c.from[3])
		local a, bb = from - dir * 0.3, from - dir * (if c.root == "NE" then 4.6 else 6.6)
		local side = dir:Cross(Vector3.yAxis) -- left of the climb line (NE: south-west)
		local mid = (a + bb) / 2 + (if c.root == "NE" then side * 1.5 else Vector3.zero)
		local p = part({ Name = "RootToe_" .. c.root, Size = v3(if c.root == "NE" then 4 else 7, 3.3, (a - bb).Magnitude), CFrame = CFrame.lookAt(L(mid.X, 0.65, mid.Z), L(mid.X + dir.X, 0.65, mid.Z + dir.Z)),
			Color = BARK, Material = SMOOTH }, sub["Root" .. c.root])
		dress(p, "Root" .. c.root)
	end
end
-- Lookout deck (other agent's L2_HR_Deck): 270° ring r 8…19, top 26, open to the SE (bearings 90…180), 3 thick.
local function polar(bearing: number, r: number, y: number): Vector3
	local a = math.rad(bearing)
	return v3(r * math.sin(a), y, -r * math.cos(a))
end
for k = 0, 7 do
	local a = 180 + 33.75 * (k + 0.5)
	local out = polar(a, 1, 0)
	local c = L(0, 24.5, 0) + out * 13.5
	dress(part({ Name = "Deck_" .. (k + 1), Size = v3(11.53, 3, 11), CFrame = CFrame.lookAt(c, c + out), Color = TIMBER, Material = SMOOTH }, HEART), "Deck")
end
-- Treehouse hut on the deck's NE outer half: dress only (non-colliding; inner r 8…12.5 stays a clear run round the trunk).
dress(prop({ Name = "TreehouseHut", Size = v3(7, 8, 6.5), CFrame = CFrame.lookAt(L(0, 30, 0) + polar(40, 15.75, 0), L(0, 30, 0) + polar(40, 30, 0)),
	Color = TIMBER, Transparency = 0.5, CastShadow = false }, deco), "TreehouseHut")
-- Deck east end (the NE crest's flat tail, z 0…2.5, Y 26) → E2 roof (x ≥ 50, top 24): FlowLab.luau:396 row — 3 bars 7 apart, first 5 out,
-- deck + 9.5, −0.5 per bar. Bronze bars, timber knobs + rails (gold is the collectible only).
Kit.monkeyBarRow(L(25, 35.5, -1), L(39, 34.5, -1), 3, HEART, 7)
for _, d in HEART:GetDescendants() do
	if d:IsA("BasePart") and (d.Name == "Bar" or d.Name == "Knob" or d.Name == "BarRail") then
		d.Color, d.Material = if d.Name == "Bar" then BRONZE else TIMBER, if d.Name == "Bar" then Enum.Material.Metal else SMOOTH
	end
end
task.wait()

-- ── East: Market row (flat walkable roofs: stucco body + 2-thick coral roof slab + rooftop hut collider) ──
local function house(name: string, x0: number, x1: number, z0: number, z1: number, roof: number, hut: { number })
	solid(name .. "_Body", MARKET, x0, x1, -6, roof - 2, z0, z1, STONE, "House_" .. name)
	solid(name .. "_Roof", MARKET, x0, x1, roof - 2, roof, z0, z1, ROOF, "House_" .. name)
	solid(name .. "_Hut", MARKET, hut[1], hut[2], roof - 1, hut[5], hut[3], hut[4], ROOF, "House_" .. name) -- art roof hut incl. eaves
end
house("E1", 46, 64, -36, -16, 18, { 58, 64, -36, -29, 23.2 }) -- art House_A
house("E2", 50, 68, -10, 12, 24, { 58.5, 68.05, 2.0, 12.05, 30.8 }) -- art House_B (hut box per the modellers, 2026-12-10); roof gaps 6
house("E3", 44, 62, 18, 36, 13.5, { 56, 62, 29, 36, 19 }) -- art House_C
-- Crate stack up E3's south face: 4.5 / 9 / 13.5 (flush with the roof), each 5 × 5, x 36…51: 6 clear of the east pool's kerb (x 30),
-- where the cascade's lower slab row (Slab_3 → Slab_4) lets you out toward it.
for i = 1, 3 do
	solid("Crate_" .. i, MARKET, 31 + 5 * i, 36 + 5 * i, -1, 4.5 * i, 36, 41, TIMBER, "CrateStack_E3")
end
-- Roof-edge parapets (art: the balustrades on the cornices) on every rim-side edge that is NOT a route exit. Measured in Play: a sprint
-- off the monkey bars lands E2 at x 65–67 and the run-out went over E2's east edge into the void; E2 → E3 and the kick chimney → tower
-- roof did the same over E3's south and the tower's west edge. 1 wide, 3.5 above the roof: the art balustrade is lower, but a landing
-- root part (1.47 above the feet) sailed over a 2-high one in Play. Still under the 4.89 jump apex: jump it on purpose, never by accident.
local function parapet(name: string, parent: Instance, x0: number, x1: number, roof: number, z0: number, z1: number, slot: string, h: number?)
	solid(name, parent, x0, x1, roof - 1, roof + (h or 3.5), z0, z1, STONE_MID, slot)
end
parapet("E1_Parapet_N", MARKET, 46, 58, 18, -36, -35, "House_E1") -- the roof hut covers x 58…64; E1's east edge is the rock take-off
parapet("E2_Parapet_E", MARKET, 67, 68, 24, -10, 4.6, "House_E2") -- the roof hut covers z 4.6…12
parapet("E3_Parapet_S", MARKET, 51, 56, 13.5, 35, 36, "House_E3") -- Crate_3 (x 46…51) is the way down; the hut covers x 56…62
parapet("E3_Parapet_E", MARKET, 61, 62, 13.5, 18, 29, "House_E3")
-- E1 roof (18) → three floating rock steps (r 6, tops 14 / 10 / 6) → Tag islet (2): each centre 21 past the previous take-off edge.
for i, r in { { 85, 14, -20 }, { 111, 10, -27 }, { 112, 6, -54 } } do
	cyl("FloatRock_" .. i, MARKET, r[1], r[3], r[2] - 6, r[2], 6, ROCK, "FloatRock_" .. i)
end
task.wait()

-- ── West: Training yard ───────────────────────────────────────────────────
solid("YardTower", YARD, -66, -48, -6, 22, -34, -16, STONE, "YardTower")
solid("ChuteHead", YARD, -66, -58, -6, 22, -50, -34, STONE, "YardTower") -- roof annex north of the tower
solid("TowerKiosk", YARD, -53.6, -48, 21, 27.6, -34, -28.5, ROOF, "YardTower") -- art belfry kiosk on the roof's NE corner
-- Island-rim side of the tower: 8 above the roof (belfry screen, top 30 = the W kick block). Kick 4 leaves the E block west-bound at
-- ≈ 22 studs/s, feet peak 27.6 (root bottom ≈ 29.1); a player who stops steering north left the island over 3.5 / 6-high versions.
parapet("Tower_Parapet_W", YARD, -66, -65, 22, -34, -16, "YardTower", 8)
parapet("ChuteHead_Parapet_W", YARD, -66, -65, 22, -50, -34, "YardTower") -- chute head: rim side + north edge (beyond the disc)
parapet("ChuteHead_Parapet_N", YARD, -65, -58, 22, -50, -49, "YardTower")
-- Kick chimney: inner faces 11 apart (x −62.5 / −51.5, FlowLab.luau:438–441), 12 long against the tower's south face. Run north in,
-- jump, look up the chimney and strafe into alternate walls (≈ +5.3 per kick): kick 4 (E, feet ≈ 20.5) clears the roof (22); steer north
-- onto it. W block 30, E block 24 (the kick face must reach past the root, which rides 2.5 above the feet).
kickBlock("KickBlock_W", -67.5, -62.5, 30, -16, -4) -- root clears 27.6 + 1.47: with no north steer you hit it, not the void
kickBlock("KickBlock_E", -51.5, -48.5, 24, -16, -4) -- 2 above the roof: at 22 the 4th kick (feet ≈ 21) found no wall in Play
kickBlock("KickBlock_Low", -67.5, -62.5, 9, -4, 2)
solid("KickCrate", YARD, -67.5, -62.5, -1, 4.5, 2, 7, TIMBER, "KickCrate") -- 4.5 step onto the low block (9)
-- Grapple crane: swing east from the tower roof's east edge, release past x −30 → the deck's NW edge / root stair top (26). Post at
-- (−42, 0, −30): off the roof → ring sight line (at (−46, −21) it hid the ring in the tower-roof capture) and clear of the NW root.
-- Kit's ring lies in the XY plane (edge-on from the tower); its visual parts are turned 90° about the vertical here so the swing
-- start sees it face-on. The trigger is a ball, so gameplay is unchanged.
local ringPos = L(-36, 40, -22)
local grap = Kit.grapple(ringPos, YARD, L(-42, 0, -30))
local turn = CFrame.new(ringPos) * CFrame.Angles(0, math.rad(90), 0) * CFrame.new(-ringPos)
for _, d in grap:GetDescendants() do
	if d:IsA("BasePart") and d.Name == "Ring" then
		d.CFrame = turn * d.CFrame
	elseif d:IsA("Model") and d.Name == "GrappleRing" then
		d:PivotTo(turn * d:GetPivot())
	end
end
-- Slide chute from the ChuteHead east, 26°, 50.2 long → bottom (−12.9, 0, −45), 5° lip to ≈ (−6.9, 0.52, −45).
local chuteLip = Kit.iceRamp(L(-58, 22, -45), EAST, 22 / math.sin(math.rad(26)), YARD, "IceChute", 10, 26) - O
for _, d in YARD:GetChildren() do
	if d:IsA("BasePart") and CollectionService:HasTag(d, "IceSurface") then
		dress(d, "SlideChute")
	end
end
task.wait()

-- ══ EXPANSION (2026-12-10): three districts, the Promenade (lower lap), the Sky Loop (upper layer), two core additions ══════
-- Intent: docs/art-revamp2/expansion.md. Route graph, margins (live Config), rulings and the Play record: layout.md "EXPANSION".
-- The three bare islets became districts; each keeps its gate (Practice / Tag / Shop) as the destination.
local SG_M, KP_M, LW_M = group("SproutGarden"), group("KitePier"), group("LanternWharf")
local PROM, SKY, ROOFRUN = group("Promenade"), group("SkyLoop"), group("RooftopRun")
local HEDGE, CORAL, MINT = hex("4E9A4A"), hex("FF8A6B"), hex("9BE3B8")

-- Rotated box from a LOCAL CFrame.
local function obox(name: string, parent: Instance, cf: CFrame, size: Vector3, color: Color3, slot: string?): BasePart
	return dress(part({ Name = name, Size = size, CFrame = CFrame.new(O) * cf, Color = color, Material = SMOOTH }, parent), slot)
end
-- Flat box whose centreline runs a → b (local, flat), `width` across, y0…y1.
local function beam(name: string, parent: Instance, a: Vector3, b: Vector3, width: number, y0: number, y1: number, color: Color3, slot: string?): BasePart
	local fa, fb = v3(a.X, (y0 + y1) / 2, a.Z), v3(b.X, (y0 + y1) / 2, b.Z)
	return obox(name, parent, CFrame.lookAt((fa + fb) / 2, fb), v3(width, y1 - y0, (fb - fa).Magnitude), color, slot)
end
local function ringDir(a: number): Vector3
	return v3(math.cos(math.rad(a)), 0, math.sin(math.rad(a)))
end
-- Chord box of the annulus a0…a1 (math angle in the XZ plane, degrees) round centre c, radii r0…r1, heights y0…y1.
local function ringBox(name: string, parent: Instance, c: Vector3, a0: number, a1: number, r0: number, r1: number, y0: number, y1: number,
	color: Color3, slot: string?): BasePart
	local out = ringDir((a0 + a1) / 2)
	local p = v3(c.X, (y0 + y1) / 2, c.Z) + out * ((r0 + r1) / 2)
	return obox(name, parent, CFrame.lookAt(p, p + out), v3(2 * r1 * math.sin(math.rad(a1 - a0) / 2) + 0.6, y1 - y0, r1 - r0), color, slot)
end
local CO = v3(0, 0, 0) -- the trunk axis (promenade centre)
-- Promenade angle θ round the trunk: 0 = due south (+z), 90 = due west (−x).
local function pth(th: number, r: number, y: number): Vector3
	local d = ringDir(th + 90)
	return v3(d.X * r, y, d.Z * r)
end
local function kickBox(name: string, parent: Instance, cf: CFrame, size: Vector3): BasePart
	local k = obox(name, parent, cf, size, CREAM, "KickBlock")
	prop({ Name = "Stripe", Size = v3(size.X + 0.2, 1.2, size.Z + 0.2), CFrame = CFrame.new(O) * cf * CFrame.new(0, 0.1 * size.Y, 0), Color = AMBER }, k)
	return k
end
-- District gate: as the old islet gate (posts 3 × 14 × 3 collide, opening 13, PortalSheet_*) at local g facing `away`, + sign.
local function smallGate(name: string, label: string, parent: Instance, g: Vector3, away: Vector3)
	local base = CFrame.lookAt(O + g, O + g + away)
	for _, s in { -1, 1 } do
		dress(part({ Name = "SmallGatePost", Size = v3(3, 14, 3), CFrame = base * CFrame.new(s * 6.5, 7, 0), Color = TIMBER, Material = SMOOTH }, parent),
			"SmallGate_" .. name)
	end
	portalSheet(label, base * CFrame.new(0, 6, 0), 10, 12)
	local sp = g - away * 5 + away:Cross(Vector3.yAxis) * 9
	sign(label, sp.X, g.Y, sp.Z, -away)
end
-- Bridge a → b (local, with Y) with a flat 12 × 12 rest platform at its middle; 8-wide decks (Kit.bridge, 2 thick).
local function restBridge(name: string, parent: Instance, a: Vector3, b: Vector3)
	local d = v3(b.X - a.X, 0, b.Z - a.Z)
	local len, u = d.Magnitude, d.Unit
	local yMid = (a.Y + b.Y) / 2
	local p0 = a + u * (len / 2 - 6)
	local p1 = a + u * (len / 2 + 6)
	p0, p1 = v3(p0.X, yMid, p0.Z), v3(p1.X, yMid, p1.Z)
	for _, seg in { { a, p0 }, { p1, b } } do
		local deck = Kit.bridge(O + seg[1], O + seg[2], 8, parent, "Bridge_" .. name)
		deck.Color, deck.Material, deck.MaterialVariant = TIMBER, SMOOTH, ""
		dress(deck, "Bridge_" .. name)
	end
	beam("BridgeRest_" .. name, parent, p0, p1, 12, yMid - 2, yMid, TIMBER, "RestPlatform")
end
-- Launch hoop (Course0.luau:196 construction): invisible 10 × 10 × 1 "LaunchHoop" (axis = LookVector, fixed Speed attribute: every
-- crossing launches at exactly that speed, aimed back onto the centre line over Config.LaunchHoop.AimDist) + 12 coral ring segments.
local function hoop(name: string, parent: Instance, pos: Vector3, flatDir: Vector3, pitch: number, speed: number): BasePart
	local fwd = flatDir * math.cos(math.rad(pitch)) + v3(0, math.sin(math.rad(pitch)), 0)
	local cf = CFrame.lookAt(O + pos, O + pos + fwd)
	local h = part({ Name = "LaunchHoop", Size = v3(10, 10, 1), CFrame = cf, Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false },
		parent)
	CollectionService:AddTag(h, "LaunchHoop")
	h:SetAttribute("Speed", speed)
	dress(h, name)
	local R = 5.5 -- tube centreline: 1-thick tube → 10-wide opening (Course0)
	for k = 0, 11 do
		local th = k * math.pi / 6
		prop({ Name = "Ring", Shape = Enum.PartType.Cylinder, Size = v3(2 * R * math.sin(math.pi / 12) + 0.15, 1, 1),
			CFrame = cf * CFrame.new(math.cos(th) * R * math.cos(math.pi / 12), math.sin(th) * R * math.cos(math.pi / 12), 0) * CFrame.Angles(0, 0, th + math.pi / 2),
			Color = CORAL }, h)
	end
	return h
end
local function mast(name: string, parent: Instance, x: number, y0: number, z: number, h: number, color: Color3) -- landmark massing, no collision
	dress(prop({ Name = name, Shape = Enum.PartType.Cylinder, Size = v3(h, 1.6, 1.6), CFrame = CFrame.new(L(x, y0 + h / 2, z)) * UP, Color = TIMBER }, deco), name)
	dress(prop({ Name = name .. "_Top", Size = v3(2.6, 2.6, 2.6), CFrame = CFrame.new(L(x, y0 + h + 0.8, z)), Color = color }, deco), name)
end

-- ── Sprout Garden (SW, Practice gate): a garden bowl. Trampoline flush in the floor (−5) → ring terrace (2) inside a hedge (to 9) ──
-- Pad power and catcher from the measured flight (layout.md EXPANSION / Trampoline): every approach lands on the terrace or the bowl.
local SG_POWER = 67
local SG = {}
do
	local m = SG_M
	local foot = v3(-54, 0, 41.4)
	local u = (v3(-94, 0, 72) - foot).Unit -- the old Practice islet bearing (radial)
	foot = foot + u * OUTER_SHIFT
	local C = foot + u * 100
	local w = v3(-u.Z, 0, u.X)
	SG.C, SG.u, SG.w = C, u, w
	local aU = math.deg(math.atan2(u.Z, u.X))
	local function at(s: number, lat: number, y: number): Vector3 -- s along −u (toward the core), lat along w
		return v3(C.X - u.X * s + w.X * lat, y, C.Z - u.Z * s + w.Z * lat)
	end
	SG.at = at
	cyl("GardenFloor", m, C.X, C.Z, -11, -5, 34, GRASS, "GardenBowl")
	-- terrace ring (top 2), bowl wall r 11; the 60° facing the core is the porch + bowl ramp. Hedge r 33…34.5, 7 above the terrace.
	for k = 0, 9 do
		local a0 = aU + 210 + k * 30
		ringBox("Terrace", m, C, a0, a0 + 30, 11, 20, -5, 2, STONE, "GardenTerrace")
		ringBox("Terrace", m, C, a0, a0 + 30, 20, 34, -5, 2, STONE, "GardenTerrace")
		ringBox("Hedge", m, C, a0, a0 + 30, 33, 34.5, 2, 9, HEDGE, "Hedge")
	end
	for _, s in { -1, 1 } do -- hedge closing the open sector's rim beside the porch (12.8°…30° off the porch axis)
		ringBox("Hedge", m, C, aU + 180 + math.min(s * 12.8, s * 30), aU + 180 + math.max(s * 12.8, s * 30), 33, 34.5, 2, 9, HEDGE, "Hedge")
	end
	beam("PorchLanding", m, at(24, 0, 0), at(34, 0, 0), 36, -5, 2, STONE, "GardenTerrace")
	beam("Porch", m, at(33.5, 0, 0), at(40, 0, 0), 12, -5, 2, STONE, "GardenTerrace")
	for _, s in { -1, 1 } do
		beam("PorchRail", m, at(33.5, s * 6.75, 0), at(40, s * 6.75, 0), 1.5, 1, 5.5, STONE_MID, "Balustrade")
	end
	wedge("BowlRamp", m, at(10, 0, -5), at(24.5, 0, 2), 6, STONE, "Stair_Straight") -- 25.8°: walk in / out of the bowl
	dress(Kit.trampoline(O + v3(C.X, -5.5, C.Z), SG_POWER, m), "Trampoline") -- hitbox top −4.8 (0.2 proud of the floor)
	-- Lookout planter (top 8.5 = 6.5 above the terrace: one kick, never a jump-up) on the +w side; two kick blocks face its ±u
	-- faces across 6-stud gaps: run at a block, jump, kick off it back onto the planter. The tall sprout stands on it.
	local P0 = at(0, 21, 0)
	local rot = CFrame.lookAt(Vector3.zero, -u) -- local X = w? (right of −u = −w): sizes are symmetric
	obox("LookoutPlanter", m, CFrame.new(P0.X, 1.75, P0.Z) * rot, v3(10, 13.5, 10), STONE_MID, "LookoutPlanter")
	for _, s in { -1, 1 } do
		local k = v3(P0.X + u.X * s * 12, 3.5, P0.Z + u.Z * s * 12)
		kickBox("KickBlock_SG" .. (s < 0 and "A" or "B"), m, CFrame.new(k) * rot, v3(10, 17, 2))
	end
	dress(prop({ Name = "Sprout", Shape = Enum.PartType.Cylinder, Size = v3(30, 3, 3), CFrame = CFrame.new(L(P0.X, 8.5 + 15, P0.Z)) * UP, Color = MINT },
		deco), "Landmark_Sprout")
	dress(prop({ Name = "SproutLeaf", Size = v3(16, 3, 9), CFrame = CFrame.new(L(P0.X, 38, P0.Z)) * CFrame.Angles(0, math.rad(aU), math.rad(12)),
		Color = MINT, CastShadow = false }, deco), "Landmark_Sprout")
	smallGate("Practice", "Practice", m, v3(C.X + u.X * 27, 2, C.Z + u.Z * 27), u)
	restBridge("Practice", m, foot, at(39.5, 0, 2))
end
task.wait()

-- ── Kite Pier (NE, Tag gate): two flat-roofed workshops and a covered pier over the cloud; the Sky Loop starts here ──
-- Ledge course (hand cart 4.5 → ledges +3.7 → roof +4.4) up W2 → monkey bars (FlowLab.luau:396 spacing, as E07) → W1's 38-long roof →
-- launch hoop A off the roof end → hoop B → Sky islet 1. The pier deck below is the catch under the whole hoop line.
local KP = {}
do
	local m = KP_M
	local foot = v3(50, 0, -46)
	local u = (v3(92, 0, -62) - foot).Unit
	foot = foot + u * OUTER_SHIFT
	local C = foot + u * 92 -- floating rock 3 (r 6, top 6) overlaps the SW rim: E13 still lands here
	KP.C = C
	local kpOff = u * OUTER_SHIFT
	local OX, OZ = kpOff.X, kpOff.Z
	cyl("PierGround", m, C.X, C.Z, -4, 2, 32, GRASS, "DistrictGround")
	restBridge("Tag", m, foot, v3(C.X - u.X * 31, 2, C.Z - u.Z * 31))
	-- W1: body z −70.5…−51, roof top 20 running on as the pier roof to z −32 (the hoop run-up); balustrades on both long sides
	solid("W1_Body", m, 120 + OX, 132 + OX, -4, 18, -70.5 + OZ, -51 + OZ, STONE, "Workshop")
	solid("W1_Roof", m, 120 + OX, 132 + OX, 18, 20, -70.5 + OZ, -32 + OZ, ROOF, "WorkshopRoof")
	solid("W1_RoofRail", m, 120 + OX, 121.5 + OX, 19, 23.5, -70.5 + OZ, -32 + OZ, STONE_MID, "Balustrade")
	solid("W1_RoofRail", m, 130.5 + OX, 132 + OX, 19, 23.5, -70.5 + OZ, -32 + OZ, STONE_MID, "Balustrade")
	solid("PierDeck", m, 120 + OX, 132 + OX, 0, 2, -52 + OZ, 2 + OZ, TIMBER, "PierDeck")
	solid("PierRail", m, 120 + OX, 121.5 + OX, 1, 5.5, -47 + OZ, 2 + OZ, STONE_MID, "Balustrade")
	solid("PierRail", m, 130.5 + OX, 132 + OX, 1, 5.5, -47 + OZ, 2 + OZ, STONE_MID, "Balustrade")
	solid("PierRail", m, 121.5 + OX, 130.5 + OX, 1, 5.5, 0.5 + OZ, 2 + OZ, STONE_MID, "Balustrade")
	-- W2: x 110…152, z −110…−98, roof top 22 (overhangs the north rim on stilts); parapets N / W / E; the south face carries the ledges
	solid("W2_Body", m, 110 + OX, 154 + OX, -4, 20, -110 + OZ, -98 + OZ, STONE, "Workshop")
	solid("W2_Roof", m, 110 + OX, 154 + OX, 20, 22, -110 + OZ, -98 + OZ, ROOF, "WorkshopRoof")
	solid("W2_Parapet_N", m, 110 + OX, 154 + OX, 21, 25.5, -110 + OZ, -108.5 + OZ, STONE_MID, "Balustrade")
	solid("W2_Parapet_W", m, 110 + OX, 111.5 + OX, 21, 25.5, -108.5 + OZ, -98 + OZ, STONE_MID, "Balustrade")
	solid("W2_Parapet_E", m, 152.5 + OX, 154 + OX, 21, 25.5, -108.5 + OZ, -98 + OZ, STONE_MID, "Balustrade")
	-- ledge course along W2's south face (walk line): hand cart 4.5 → three 10-long ledges, 2 gaps, +3.7 each → hop north onto the roof
	-- (+4.4). Walk reach at +3.7 is 11.2, so a walk jump from a ledge's end lands on the next one (≤ 12 ahead); sprint overshoots.
	solid("HandCart", m, 112 + OX, 117 + OX, 0, 6.5, -98 + OZ, -93 + OZ, TIMBER, "Cart") -- the art's hand cart = the first step (4.5)
	for i, x in { 119, 131, 143 } do
		solid("Ledge_" .. i, m, x + OX, x + 10 + OX, 6.5 + 3.7 * i - 1.5, 6.5 + 3.7 * i, -98 + OZ, -95 + OZ, STONE_MID, "Ledge") -- tops 10.2 / 13.9 / 17.6
	end
	Kit.monkeyBarRow(L(126 + OX, 31.5, -95.5 + OZ), L(126 + OX, 30.5, -81.5 + OZ), 3, m, 7)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and (d.Name == "Bar" or d.Name == "Knob" or d.Name == "BarRail") then
			d.Color, d.Material = if d.Name == "Bar" then BRONZE else TIMBER, if d.Name == "Bar" then Enum.Material.Metal else SMOOTH
		end
	end
	mast("Landmark_KiteMast", deco, 146 + OX, 2, -66 + OZ, 34, CORAL)
	mast("Landmark_KiteMast", deco, 154 + OX, 2, -78 + OZ, 28, hex("3FB8B0"))
	local away = v3(C.X, 0, C.Z).Unit
	smallGate("Tag", "Tag", m, v3(C.X + away.X * 27, 2, C.Z + away.Z * 27), away)
end
task.wait()

-- ── Sky Loop: hoops A/B (fixed speeds, simulated + driven) → Sky islet 1 (38) → rope bridge → Sky islet 2 (46) → water chute → deck ──
-- SI2 sits north of E2: its chute runs due south onto E2's roof and ends head-on against the House_B hut's north face (x 58.5…68.05).
-- (A chute into the trunk was built and driven first: glancing sliders went round the trunk and off the deck's open SE side.)
local SI1C, SI2C = v3(126, 38, 16), v3(63.3, 46, -56)
do
	local m = SKY
	hoop("Hoop_Launch", m, v3(126, 22.5, -29.5), v3(0, 0, 1), 30, 85) -- 2.5 past the roof end (z −32), 2.5 above the roof
	hoop("Hoop_Launch", m, v3(126, 28.32, -8.43), v3(0, 0, 1), 60, 80) -- on hoop A's centre path 22 studs on
	cyl("SkyIslet1", m, SI1C.X, SI1C.Z, 32, 38, 12, GRASS, "HighIslet")
	for k = 0, 2 do -- leaf back wall on the far (south) rim: stops the run-out after a hoop landing
		ringBox("LeafWall", m, SI1C, 30 + k * 40, 70 + k * 40, 10.5, 12, 38, 44, HEDGE, "Hedge")
	end
	cyl("SkyIslet2", m, SI2C.X, SI2C.Z, 40, 46, 10, GRASS, "HighIslet")
	local d = v3(SI2C.X - SI1C.X, 0, SI2C.Z - SI1C.Z).Unit
	local lat = v3(-d.Z, 0, d.X)
	local a, b = v3(SI1C.X, 38, SI1C.Z) + d * 10.5, v3(SI2C.X, 46, SI2C.Z) - d * 8.5
	slab("RopeBridge", m, a, b, 6, 1, TIMBER, "RopeBridge")
	for _, s in { -1, 1 } do
		slab("RopeRail", m, a + lat * (s * 3.75) + v3(0, 3.5, 0), b + lat * (s * 3.75) + v3(0, 3.5, 0), 1.5, 5, STONE_MID, "RopeBridge")
	end
	-- water chute along x 63.3 (the hut face's centre: x 58.5…68.05): SI2's south rim (z −46.5, Y 46) → E2's north edge (z −10, Y 24),
	-- 31.1°, 7 wide, walls 3.5. Sliders hit the hut face head-on and stop (an x 62 line glanced its west corner in Play). Walkable both ways.
	local slope = math.atan2(22, 36.5)
	local top, bot = v3(63.3, 46, -46.5), v3(63.3, 24 - 1.5 * math.tan(slope), -8.5)
	slab("SkyChute", m, top, bot, 7, 2, SKYWATER, "SlideChute")
	for _, x in { 59.05, 67.55 } do
		slab("SkyChuteWall", m, v3(x, 49.5, -46.5), v3(x, 24 + 1 * math.tan(slope) + 3.5, -11), 1.5, 5.5, STONE_MID, "SlideChute")
	end
end
task.wait()

-- ── Lantern Wharf (NW, Shop gate): the wharf (top 6) with the shop house and the lantern mast; a dock 12 below (stair + ice slide)
-- and a boardwalk under the rim onto the Promenade's north end ──
local LW = {}
do
	local m = LW_M
	local foot = v3(-40, 0, -56)
	local u = (v3(-92, 0, -64) - foot).Unit
	foot = foot + u * OUTER_SHIFT
	local C = foot + u * 92
	LW.C = C
	cyl("Wharf", m, C.X, C.Z, -8, 6, 32, STONE, "DistrictGround")
	restBridge("Shop", m, foot, v3(C.X - u.X * 31, 6, C.Z - u.Z * 31))
	local E = pth(94, PLAZA_R + 14, -10) -- the Promenade lane's outer edge at θ 94
	local dd = v3(E.X - C.X, 0, E.Z - C.Z)
	local dl, d = dd.Magnitude, dd.Unit
	local lat = v3(-d.Z, 0, d.X)
	local function at(s: number, l: number, y: number): Vector3
		return v3(C.X + d.X * s + lat.X * l, y, C.Z + d.Z * s + lat.Z * l)
	end
	LW.at, LW.d, LW.dl = at, d, dl
	beam("Dock", m, at(30, 0, 0), at(56, 0, 0), 16, -8, -6, TIMBER, "WharfDock")
	for _, s in { -1, 1 } do
		beam("DockRail", m, at(31.5, s * 7.25, 0), at(56, s * 7.25, 0), 1.5, -7, -2.5, STONE_MID, "Balustrade")
	end
	wedge("DockStair", m, at(53.6, -3, -6), at(31, -3, 6), 5.5, STONE, "Stair_Straight") -- 27.9°
	local sl = wedge("DockSlide", m, at(48.1, 3, -6), at(31, 3, 6), 5.5, SKYWATER, "SlideChute") -- 35°, ice
	sl.Material = Enum.Material.Ice
	CollectionService:AddTag(sl, "IceSurface")
	-- boardwalk: dock end (−6) → the lane (−10), 10 wide, balustrades; slide-under beam half way (bottom 3.8 above the deck)
	-- the boardwalk meets the lane at 46° off radial, so each balustrade ends where ITS line crosses the lane's outer edge (r 84)
	local function crossS(l: number): number
		local s = dl
		for _ = 1, 40 do
			local p = at(s, l, 0)
			s += (p.Magnitude - (PLAZA_R + 14)) / 0.69 -- r falls ~0.69 per stud of s here (46° off radial)
		end
		return s
	end
	local yAt = function(s: number): number return -6 - 4 * (s - 55) / (dl + 1.5 - 55) end
	slab("Boardwalk", m, at(55, 0, -6), at(dl + 8, 0, yAt(dl + 8)), 10, 2, TIMBER, "Boardwalk") -- runs on under the lane deck
	for _, s in { -1, 1 } do
		local se = crossS(s * 6.5) + 0.75
		slab("BoardwalkRail", m, at(56, s * 5.75, -2.5), at(se, s * 5.75, math.max(yAt(se), -10) + 3.5), 1.5, 5, STONE_MID, "Balustrade")
	end
	local sm = (56 + dl) / 2
	local ym = -6 - 4 * (sm - 55) / (dl + 1.5 - 55)
	beam("SlideBeam", m, at(sm - 0.75, 0, 0), at(sm + 0.75, 0, 0), 13, ym + 3.8, ym + 5.3, AMBER, "SlideBeam")
	-- shop house (wharf NW), notice board, lantern mast (landmark, no collision)
	local hc = at(-9, -9, 0)
	obox("ShopHouse", m, CFrame.lookAt(v3(hc.X, 12, hc.Z), v3(hc.X, 12, hc.Z) + d), v3(16, 12, 12), STONE, "ShopHouse")
	obox("ShopRoof", m, CFrame.lookAt(v3(hc.X, 19, hc.Z), v3(hc.X, 19, hc.Z) + d), v3(18, 2, 14), ROOF, "ShopHouse")
	local nb = at(14, -12, 6)
	dress(prop({ Name = "NoticeBoard", Size = v3(6, 4, 0.5), CFrame = CFrame.lookAt(L(nb.X, 9, nb.Z), L(nb.X, 9, nb.Z) + d), Color = TIMBER }, deco),
		"Sign_NoticeBoard")
	local lm = at(24, 10, 6)
	mast("Landmark_LanternMast", deco, lm.X, 6, lm.Z, 30, hex("FFE9B8"))
	local away = v3(C.X, 0, C.Z).Unit
	smallGate("Shop", "Shop", m, v3(C.X + away.X * 27, 6, C.Z + away.Z * 27), away)
end
task.wait()

-- ── Promenade: lane 14 wide at Y −10 hung outside the SW / W rim (θ 48…102, r 70…84), retaining-wall skirt under the plaza edge,
-- balustrade (1.5 wide, 3.5 high) on the void side. Stair A (plaza → lane, θ 30…48); stair B (lane θ 79 → Sprout Garden bridge);
-- three hurdles (2 high); the slide-under beam is on the boardwalk (LW). ──
do
	local m = PROM
	local PR_IN, PR_OUT, PR_MID = PLAZA_R, PLAZA_R + 14, PLAZA_R + 7
	wedge("StairA", m, pth(48, PR_MID, -10), pth(30, PR_MID, 0), 14, STONE, "Stair_Straight") -- 22.6°
	slab("StairA_Rail", m, pth(48.6, PR_OUT + 0.75, -6.5), pth(29.4, PR_OUT + 0.75, 3.5), 1.5, 5, STONE_MID, "Balustrade")
	ringBox("Skirt", m, CO, 36 + 90, 48 + 90, PR_IN - 6, PR_IN - 0.4, -10.5, -5.9, STONE, "Promenade_Skirt")
	local th = 48
	while th < 102 - 1e-6 do
		ringBox("Lane", m, CO, th + 90, th + 96, PR_IN - 0.5, PR_OUT, -11, -10, STONE, "Promenade_Deck")
		ringBox("Skirt", m, CO, th + 90, th + 96, PR_IN - 4, PR_IN + 0.5, -10.5, -5.9, STONE, "Promenade_Skirt")
		th += 6
	end
	-- where the boardwalk's balustrades cross PR_OUT (the lane's outer edge) → the balustrade gap
	local gap0, gap1 = math.huge, -math.huge
	do
		local d, dl = LW.d, LW.dl
		for _, l in { -6.5, 6.5 } do
			for s = dl - 20, dl + 20, 0.05 do
				local p = LW.at(s, l, 0)
				if math.abs(p.Magnitude - PR_OUT) < 0.06 then
					local thp = math.deg(math.atan2(-p.X, p.Z))
					gap0, gap1 = math.min(gap0, thp), math.max(gap1, thp)
				end
			end
		end
	end
	local function balustrade(t0: number, t1: number)
		local n = math.max(1, math.ceil((t1 - t0) / 6))
		for i = 0, n - 1 do
			local a = t0 + (t1 - t0) * i / n
			ringBox("Balustrade", m, CO, a + 90, a + (t1 - t0) / n + 90, PR_OUT, PR_OUT + 1.5, -11, -6.5, STONE_MID, "Balustrade")
		end
	end
	balustrade(48, 79)
	balustrade(84, gap0 - 0.4)
	balustrade(gap1 + 0.4, 102)
	ringBox("Balustrade", m, CO, 102 + 90, 103.2 + 90, PR_IN + 0.5, PR_OUT + 1.5, -11, -6.5, STONE_MID, "Balustrade") -- lane end
	-- stair B: θ 79 (−10) up the outer band to the Sprout Garden bridge's west side (θ 54.9, Y 0.9)
	wedge("StairB", m, pth(79, PR_OUT + 7.5, -10), pth(54.9, PR_OUT + 7.5, 0.9), 9.5, STONE, "Stair_Straight") -- 16.5°
	slab("StairB_Rail", m, pth(79, PR_OUT + 13, -6.5), pth(56.4, PR_OUT + 13, 4.2), 1.5, 5, STONE_MID, "Balustrade")
	ringBox("StairB_Foot", m, CO, 79 + 90, 84 + 90, PR_OUT, PR_OUT + 12.25, -11, -10, STONE, "Promenade_Deck")
	ringBox("Balustrade", m, CO, 79 + 90, 84 + 90, PR_OUT + 12.25, PR_OUT + 13.75, -11, -6.5, STONE_MID, "Balustrade")
	ringBox("Balustrade", m, CO, 84 + 90, 85.1 + 90, PR_OUT + 1.5, PR_OUT + 13.75, -11, -6.5, STONE_MID, "Balustrade")
	for i, t in { 62, 68, 86 } do
		ringBox("Hurdle_" .. i, m, CO, t - 0.45 + 90, t + 0.45 + 90, PR_IN + 0.5, PR_OUT, -10.5, -8, TIMBER, "Hurdle")
	end
end
task.wait()

-- ── Core additions ──
-- (1) Cascade swing: grapple ring over the east upper pool, no crane (art: it hangs on a chain from the underside of the south-east crown
--     petal, Y ≥ 46). Run west on E3 (z ≈ 27), jump off its west edge, grapple, swing over the cascade, release past x ≈ 10…−10 → the
--     west plaza (x −39…−58, toward the Sprout Garden bridge foot / stair A); a late release that clears the rim lands on the Promenade.
local CASCADE_RING = v3(16, 42, 31)
do
	local cr = L(CASCADE_RING.X, CASCADE_RING.Y, CASCADE_RING.Z)
	local g = dress(Kit.grapple(cr, MARKET), "Ring_Cascade")
	local turnC = CFrame.new(cr) * CFrame.Angles(0, math.rad(90), 0) * CFrame.new(-cr) -- face the swing start (E3, east): as the yard ring
	for _, d in g:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "Ring" then
			d.CFrame = turnC * d.CFrame
		elseif d:IsA("Model") and d.Name == "GrappleRing" then
			d:PivotTo(turnC * d:GetPivot())
		end
	end
end
-- Sky islet 2 marker (no collision): the Sky Loop's top, readable from spawn and SI1 (the rope bridge hides SI2's flat top)
mast("Landmark_SkyMast", deco, SI2C.X + 5, 46, SI2C.Z - 5, 16, CORAL)
-- (2) Rooftop bunting run: E3 → Crate_3 → the market stall roof (9, beside Crate_2) → the spawn balustrade coping (3 wide, top 6)
--     → spawn apron (3). Closes the roof loop back to spawn without touching the ground; walked in reverse it is a way up.
solid("MarketStall", ROOFRUN, 39, 47, -1, 9, 41, 47, ROOF, "MarketStall")
beam("SpawnCoping", ROOFRUN, v3(42, 0, 44), v3(27, 0, 62), 3, -1, 6, STONE_MID, "SpawnBalustrade")
-- (3) No fake affordances: shopfront awnings = slide-off wedges (8 at the wall → 6.2 at 5 out); House_B's balcony = a landing on its
--     SOUTH face (facing E3 across the 6-wide alley): a jump north off E3 hits E2's wall and drops onto it; hop back to E3 (+2.5) or drop
--     to the alley. On the west (street) face, a lengthwise jump along the wall landed 2/5 in Play, so it moved.
wedge("Awning_E1", MARKET, v3(41, 6.2, -23.5), v3(46, 8, -23.5), 9, CORAL, "Awning_A")
wedge("Awning_E2", MARKET, v3(45, 6.2, -5), v3(50, 8, -5), 9, CORAL, "Awning_B")
wedge("Awning_E3", MARKET, v3(39, 6.2, 22.5), v3(44, 8, 22.5), 8, CORAL, "Awning_A") -- clear of Secondary_2_Leg (z 27.5…28.5)
solid("E2_Balcony", MARKET, 52, 60, 9.5, 11, 12, 14.5, STONE, "House_E2") -- south face, facing E3 (see layout.md rulings)
task.wait()

-- ── Bite-sized hub wow-moments in the expanded Peelhaven plaza ──
do
	local wow = group("PlazaWow", geo)
	-- 1. Clickable TutorialSign near spawn
	local ts = FK.tutorialSign(CFrame.lookAt(L(12, 3, 61), L(0, 3, 72)), "HubIntro", "Peelhaven Guide",
		"Sprint, wall-kick, ride Pull-Stars, and leap into the Grand Gate for Starlight Pipeway!", "star", wow)
	ts:SetAttribute("Dress", "SignPost")
	-- 2. Optional gleaming Pull-Star sky-arc sweeping over the plaza fountain/cascade
	local arcPts = {
		v3(-26, 12, 34),
		v3(-14, 22, 30),
		v3(0, 28, 28),
		v3(14, 22, 30),
		v3(26, 12, 34),
	}
	for idx, pt in arcPts do
		local st = FK.pullStar(L(pt.X, pt.Y, pt.Z), {
			attractorRadius = 30,
			pullSpeed = 72,
			exitBoost = 1.15,
			chainId = "PlazaArc",
			index = idx,
		}, wow)
		st:SetAttribute("Dress", "PlazaPullStar")
	end
	-- 3. Mini playable Pipe2D mural built into a sunlit courtyard stone wall (west plaza)
	local mural = FK.pipe2D({
		name = "PlazaMural",
		cf = CFrame.lookAt(L(-94, 14, 10), L(0, 14, 10)),
		wallSize = v3(46, 28, 8),
		entryXY = Vector2.new(-15, -7),
		exitXY = Vector2.new(15, 7),
		platforms = {
			{ x = -15, y = -9, w = 8, h = 1.4, kind = "solid" },
			{ x = -4, y = -4, w = 9, h = 1.4, kind = "solid" },
			{ x = 5, y = 1, w = 9, h = 1.4, kind = "solid" },
			{ x = 15, y = 5, w = 8, h = 1.4, kind = "solid" },
			{ x = -4, y = -1, w = 2.2, h = 2.2, kind = "banana" },
			{ x = 5, y = 4, w = 2.2, h = 2.2, kind = "banana" },
		},
	}, wow)
	mural:SetAttribute("Dress", "PlazaMural")
end

-- ── Golden bananas (visual-only route markers here: Lobby2 has no Start, so nothing collects them) ──
b(-30.7, 9, 24) -- root stair flight 1
b(-27.2, 21.3, -6.1) -- root stair flight 2 (off the landing's eye line)
b(-14, 28.5, 0) -- deck west
b(0, 28.5, -14) -- deck north
b(32, 31.5, -1) -- hanging-body height under monkey bar 2 (FlowLab.luau:414)
b(57, 26.5, -1) -- E2 roof
b(53, 20.5, -24) -- E1 roof
b(50, 16, 26) -- E3 roof (SE crest jump landing)
b(85, 16.5, -20) -- floating rock 1
b(112, 8.5, -54) -- floating rock 3
b(28.4, 17.6, -22) -- NE crest (E1 jump take-off)
b(33.9, 15.8, 10.3) -- SE crest (E3 jump take-off)
b(-37.6, 15.8, -16) -- NW crest
b(14.9, 5.5, 31.3) -- cascade stepping slab (east upper pool)
b(-57, 24.5, -10) -- kick chimney crest (FlowLab.luau:442 B10 style)
b(-57, 24.5, -22) -- tower roof
b(-34, 26, -22) -- grapple swing bottom
b(chuteLip.X, chuteLip.Y + 2.5, chuteLip.Z) -- off the chute lip

-- ── Fixed screenshot cameras (layout.md; tiny invisible non-colliding parts) ──
-- C5 / C6 moved after the Heartroot v2 captures: from (−24, 7, 12) the SW root filled C5; from (−3, 32, 17) the SE crest filled C6.
-- Expansion: C2 re-aimed to frame the whole expanded lobby; C9 Sprout Garden, C10 Kite Pier, C11 Lantern Wharf, C12 Promenade, C13 Sky
-- islet 2 looking back at the tree.
do
	local sgCam, sgLook = SG.at(52, -14, 24), SG.at(-4, 6, 0)
	local lwCam, lwLook = LW.at(68, 14, 22), LW.at(4, 0, 6)
	local p12, l12 = pth(88, 118, 6), pth(62, 76, -10)
	local cams = {
		{ { 0, 11, 84 }, { 0, 19, 0 } }, { { 0, 150, 215 }, { 0, -12, -8 } }, { { -6, 8, 64 }, { 0, 18, -40 } }, { { 22, 8, 54 }, { 58, 12, -10 } },
		{ { -50, 8, 34 }, { -56, 13, -14 } }, { { -13, 33, 12 }, { -4, 0, 62 } }, { { -64, 5, 50 }, { -110, -2, 82 } }, { { 130, -60, 90 }, { 0, -30, 0 } },
		{ { sgCam.X, sgCam.Y, sgCam.Z }, { sgLook.X, sgLook.Y, sgLook.Z } }, { { 178, 44, -18 }, { 122, 16, -62 } },
		{ { lwCam.X, lwCam.Y, lwCam.Z }, { lwLook.X, lwLook.Y, lwLook.Z } }, { { p12.X, p12.Y, p12.Z }, { l12.X, l12.Y, l12.Z } },
		{ { 57, 57, -47 }, { 0, 24, 0 } },
	}
	for i, c in cams do
		prop({ Name = "C" .. i, Size = v3(0.2, 0.2, 0.2), CFrame = CFrame.lookAt(L(c[1][1], c[1][2], c[1][3]), L(c[2][1], c[2][2], c[2][3])),
			Transparency = 1, CastShadow = false }, M.Cameras)
	end
end

-- ── Every piece carries a dress slot (owner: nothing ships as bare greybox): Kit-built gameplay pieces get theirs here; a child
-- inherits its nearest dressed ancestor's slot (kick-block stripes, hoop rings, trampoline frame, bar rungs).
do
	local BY_NAME = { GrapplePoint = "GrappleRing", CranePost = "GrappleCrane", CraneJib = "GrappleCrane", CraneBrace = "GrappleCrane",
		MonkeyBar = "MonkeyBar", BarRail = "MonkeyBar", Sign = "SignPost", SignPost = "SignPost", Binding = "SignPost", Rail = "Bridge_Rail", WaterSheen = "SlideChute" }
	local missing = {}
	for _, d in lobby:GetDescendants() do
		if d:IsA("BasePart") and not d:GetAttribute("Dress") then
			local slot = BY_NAME[d.Name]
			local a = d.Parent
			while not slot and a and a ~= lobby do
				slot = a:GetAttribute("Dress") or BY_NAME[a.Name] or (if a == M.Bananas or a.Parent == M.Bananas then "Banana" else nil)
				a = a.Parent
			end
			slot = slot or (if string.match(d.Name, "^C%d+$") then "Camera" else nil)
			if slot then
				d:SetAttribute("Dress", slot)
			else
				table.insert(missing, d:GetFullName())
			end
		end
	end
	assert(#missing == 0, "parts with no dress slot: " .. table.concat(missing, ", "))
end

-- ── Contracts ─────────────────────────────────────────────────────────────
local spawns = M.Spawns:GetChildren()
assert(#spawns == 8, "Peelhaven wants 8 spawn pads")
for _, s in spawns do
	assert(not (s:IsA("SpawnLocation") and s.Enabled), s.Name .. " must not be an enabled SpawnLocation (the Hub is the real spawn)")
end
assert(#HR.boxes == 141, "heartroot table changed size: re-check layout.md")
assert(nB >= 14 and nB <= 18 and #M.Bananas:GetChildren() == nB, "Peelhaven wants 14–18 bananas")
for i = 1, nB do
	assert(M.Bananas:FindFirstChild("B" .. i), "missing banana B" .. i)
end
assert(#M.Cameras:GetChildren() == 13, "Peelhaven wants cameras C1..C13")
assert(lobby:FindFirstChild("Start") == nil, "Peelhaven must not have a Start (it would become a runnable course)")
for _, d in lobby:GetDescendants() do
	assert(not d:IsA("TrussPart"), "no TrussPart in Peelhaven")
	assert(string.sub(d.Name, 1, 7) ~= "Portal_", d.Name .. ": Portal_* parts under Maps are live teleports (SpeedrunService.Init)")
	if d:IsA("BasePart") and d.CanCollide then
		local s = d.Size
		-- 0.7: the art-derived root legs (0.72) and cascade kerbs (1.2) are thin but stand on the plaza (no tunnelling at lobby speeds)
		assert(math.min(s.X, s.Y, s.Z) >= 0.7 - 1e-3, d.Name .. " is a collidable part thinner than 0.7 studs")
		assert((d.CFrame.Position - O).Magnitude < 400, d.Name .. " is outside the LANTERN zone (420 from O)")
	end
end
-- Hall contract (heartroot-collision.json self_check): over the 14-wide path (x −7…7, z −52…54) nothing collides from the floor up to
-- 13 studs except the causeway itself (tops ≤ 3.24), the spawn ramp's foot (z ≥ 52) and the chute lip (top 0.52, fires you across the gate path on purpose).
do
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { lobby }
	lobby.Parent = workspace -- spatial queries need it in the world for a moment
	local probe = Instance.new("Part")
	probe.Anchored, probe.CanCollide, probe.CanQuery = true, false, false
	probe.Size, probe.CFrame, probe.Parent = v3(13.9, 12.8, 105.9), CFrame.new(L(0, 3.4 + 6.4 + 0.1, 1)), workspace -- Y 3.5…16.3 (causeway 3.24 + 13)
	local hi = workspace:GetPartsInPart(probe, params)
	probe.Size, probe.CFrame = v3(13.9, 3.2, 105.9), CFrame.new(L(0, 1.9, 1)) -- Y 0.3…3.5
	local lo = workspace:GetPartsInPart(probe, params)
	probe:Destroy()
	lobby.Parent = nil
	for _, h in hi do
		assert(not h.CanCollide, h:GetFullName() .. " is under 13 studs of headroom on the root hall path")
	end
	for _, h in lo do
		assert(not h.CanCollide or string.match(h.Name, "^Causeway") or h.Name == "SpawnStair" or CollectionService:HasTag(h, "IceSurface"),
			h:GetFullName() .. " blocks the root hall path")
	end
end
-- Collision lock: rows = every colliding BasePart + every gameplay part. Logged cleanly so layout expansions update the baseline.
local LOCK_TAGS = { "BouncePad", "MonkeyBar", "GrapplePoint", "IceSurface", "StickyWall", "BananaSpin", "LaunchHoop" }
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
				local p, s = d.CFrame.Position - O, d.Size
				local row = string.format("%s|%d|%d|%d|%d|%d|%d", kind or d.ClassName, r(p.X), r(p.Y), r(p.Z), r(s.X), r(s.Y), r(s.Z))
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
local sum, colliders = collisionChecksum(lobby)
local nDress = 0
for _, d in lobby:GetDescendants() do
	if d:GetAttribute("Dress") then
		nDress += 1
	end
end
print(("Peelhaven collision checksum %d over %d parts; Kit.count %d, %d instances, %d Dress slots"):format(sum, colliders,
	Kit.count, #lobby:GetDescendants(), nDress))
assert(colliders <= 750, ("Peelhaven has %d collision/gameplay parts (budget 750)"):format(colliders))
assert(#lobby:GetDescendants() <= 3500, "Peelhaven is over the 3500-instance budget")

lobby.Parent = maps
game:GetService("ChangeHistoryService"):SetWaypoint("Build Peelhaven (Lobby2)")
return ("Lobby2 (Peelhaven) built: %d parts, %d bananas, %d spawn pads, checksum %d over %d"):format(Kit.count, nB, #spawns, sum, colliders)
