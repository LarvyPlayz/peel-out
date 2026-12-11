-- SETS & REPS generator (Level tools; docs/art-revamp2/sets.md). Offline, on the LIVE Config + Shared/Reach physics:
--   lune run tools/level/gen_sets.luau            (all sets that have a segment kit)
-- Writes src/tools/maps/sets/S<n>.luau (rep data tables for LevelBuilder + validator hops), the generated rep list inside
-- src/ReplicatedStorage/Shared/Sets.luau, and docs/art-revamp2/sets.md (difficulty curve). Deterministic (seeded per rep).
-- Difficulty: global level L = (set - 1) + 0.6 x (rep - 1) / 19  (0 .. 5.6), d = L / 5.6. Between sets L jumps 0.4, inside a set it
-- rises 0.03 per rep: the big steps are BETWEEN sets, never between reps. Margins (share of the max reach left over) go from 40 %
-- (d 0) to 7 % (d 1); landing depth, deck width, segment count, mechanic mix and chain length all follow d.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local env = setmetatable({ BrickColor = roblox.BrickColor, Color3 = roblox.Color3, Vector3 = roblox.Vector3, CFrame = roblox.CFrame, Enum = roblox.Enum }, { __index = _G })
local function load(path: string): any
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local C = load("src/ReplicatedStorage/Shared/Config.luau")
local Reach = load("src/ReplicatedStorage/Shared/Reach.luau")
local WALK, SPRINT = Reach.speeds(C)
local VY = Reach.jumpVy(C)
local ROOT = 2.47

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end
local function clamp(v: number, a: number, b: number): number
	return math.max(a, math.min(b, v))
end
local function rng(seed: number)
	local x = seed % 2147483647
	if x <= 0 then
		x += 2147483646
	end
	return function(a: number?, b: number?): number
		x = (x * 48271) % 2147483647
		local u = x / 2147483647
		return if a and b then a + (b - a) * u else u
	end
end
local function r1(v: number): number
	return math.floor(v * 10 + 0.5) / 10
end

---------------------------------------------------------------- districts (what each set's place gives the route)
local DISTRICTS = {
	[1] = { deck = "C9A06A", alt = "A8683F", decor = "tree",
		names = { "First Steps", "Picker's Path", "Basket Hop", "Low Branches", "Under the Racks", "Shed Chimney", "Garden Bounce", "Belt Walk",
			"Laundry Line", "Rotten Boards", "Orchard Run", "Terrace Drop", "High Pickings", "Press House", "Harvest Rush", "The Long Rows",
			"Windfall", "Ladder-less", "Top Terrace", "Picker's Gauntlet" } },
	-- Sets 2-3: one biome each (docs/art-revamp2/biomes.md, src/tools/maps/Biomes.luau): deck = the biome's Deck role colour, alt =
	-- its Block / Pier colour; `biome` goes into every rep's data table (SetBuilder reads it). Set 1 (Peelhaven) has none: unchanged.
	[2] = { biome = "Vinewild", deck = "8F6247", alt = "9DA88A", decor = "tree",
		names = { "Root Descent", "Canopy Steps", "Hanging Trail", "Green Hollow", "Under the Leaves", "Old Pickers' Way", "Vine Line", "Buttress Run",
			"Orchid Swing", "Firefly Path", "Moss Ruins", "Raft Crossing", "Fern Beds", "Hibiscus Bend", "Waterfall Ledge", "Rope and Plank",
			"Monkey Roots", "Deep Canopy", "River Below", "Wild Banana Grove" } },
	[3] = { biome = "Dunewake", deck = "A8805F", alt = "D29C7C", decor = "banner",
		names = { "Caravan Gate", "Dry Shelf", "Rose Sands", "Shade to Shade", "Pennant Line", "Kite Tracks", "Wellhead", "Mesa Hop",
			"Clay Jars", "Dry Wells", "Tent Rows", "Windsock Ridge", "Shade Sails", "Half-Buried Gate", "Date Palm Run", "Rose Dunes",
			"Mirage Mile", "Indigo Market", "Well Tower", "The Oasis" } },
}
-- one-line WHY per mechanic per district (route + story)
local WHY = {
	[1] = { zip = "the picking line strung between two fruit sheds: rides you over the rows", pad = "a garden trampoline left out by the pickers: bounces you up a terrace",
		conveyor = "a goods vine belt rolling fruit baskets back to the press: run against it", crumble = "rotten old boards of the picking walkway: keep moving",
		slide = "a drying-rack beam across the walkway: slide under it", kick = "a chimney between two drying sheds: kick up to the next terrace" },
	[2] = { -- Vinewild: the Heartroot's roots hang into a wild canopy; everything hangs
		zip = "a hanging vine line between two buttress trunks: ride it down the canopy", conveyor = "a creeping conveyor vine dragging leaf litter back up the trunk: run against it",
		tilt = "an old pickers' raft hung on two vines: cross on its centre line", slide = "a fallen root across the trail: slide under it",
		kick = "two root columns close together: kick up to the next platform", ropebridge = "an old pickers' rope-and-plank bridge between trunks: it sways, keep your line",
		drift = "a fallen Heartroot leaf floating on the canopy breeze: ride it across the gap", lily = "giant lily pads on the root pool: they sink, keep hopping",
		puffcap = "a lilac puffcap mushroom below the trail: drop onto it and it bounces you up to the high pad",
		mud = "a mudbank where the river splashed: wade through it, then sprint the clean bark before the gap",
		current = "a jungle stream channel between two trunks: it carries you downstream to the next platform" },
	[3] = { -- Dunewake: the ground gives way and the wind decides
		kick = "two sandstone walls of a dry well: kick up to the rim", slide = "a low caravan pole across the path: slide under it",
		boost = "a slick sun-baked peel runner at the dune lip: hit it at speed", timed = "well-lock planks sliding out of the sandstone on the bell",
		lily = "sinking sand patches between the shade sails: stand still and you go under, keep hopping",
		sandstone = "wind-worn sandstone ledges over the dry shelf: they crumble under you, keep moving",
		gust = "a caravan wind gusting through the pennant line: jump into it and it carries you over the gap",
		duneslide = "a dune slide polished smooth by the wind: no grip, carry the speed into the jump",
		caravan = "a kite caravan deck sailing between the wells: ride it across the dry gap",
		vault = "a caravan tent pole left planted at the edge: run into it and vault up to the well tower",
		cannon = "a caravan catapult that lobs supplies between wells: step in and it throws you across" },
}
-- which mechanics each set unlocks (Set 1: the pool; Sets 2-3: the biome's own families)
local INTRO = {
	[1] = { "gap", "up", "pad", "conveyor", "zip", "kick", "slide", "crumble" },
	[2] = { "ropebridge", "drift", "lily", "puffcap", "mud", "current" },
	[3] = { "sink", "sandstone", "gust", "duneslide", "caravan", "vault", "cannon" },
}
-- each biome's mix besides INTRO: basics + earlier features that fit it, re-voiced in WHY (a biome does not inherit every
-- earlier set's features). Set 1 has none: its pool is INTRO[1].
local KEEP = {
	[2] = { "gap", "up", "zip", "conveyor", "tilt", "slide", "kick" },
	[3] = { "gap", "up", "kick", "slide", "boost", "timed" },
}

---------------------------------------------------------------- rep builder
type St = { [string]: any }
local function newRep(s: number, r: number, c: number): St
	local L = (s - 1) + 0.6 * (r - 1) / 19
	local d = L / 5.6
	-- teach reps (a set's first reps, one new mechanic each) use the margin of the set's hardest level: a new set starts tight, so the
	-- big difficulty steps land BETWEEN sets (the new mechanic itself stays alone and simple)
	local mL = if s > 1 and r <= #INTRO[s] then (s - 1) + 0.6 else L
	local st: St = { s = s, r = r, L = L, d = d, m = lerp(0.40, 0.07, mL / 5.6), x = 0, y = 30, z = -14, entries = {}, hops = {}, n = 0,
		last = "D0", path = 14, rnd = rng(s * 7919 + r * 104729 + c * 1299709), techs = {}, timed = 0, rests = {}, bananas = 0, dist = DISTRICTS[s] }
	local w = lerp(14, 8, d)
	table.insert(st.entries, { kind = "deck", name = "D0", box = { -w / 2, w / 2, -14, 0 }, top = 30, color = st.dist.deck })
	table.insert(st.entries, { kind = "start", at = { 0, 30, -6 }, facing = { 0, 0, -1 } })
	table.insert(st.entries, { kind = "sign", text = ("%d-%d %s"):format(s, r, st.dist.names[r] or ("Rep " .. r)), at = { -w / 2 + 2, 30, -1 }, facing = { 0, 0, 1 } })
	return st
end
local function why(st: St, k: string): string
	return (WHY[st.s] and WHY[st.s][k]) or WHY[1][k] or ("a village " .. k)
end
-- a deck north of the cursor: `gap` past the current north edge, top raised by dy, sideways dx; returns its name
local function deck(st: St, gap: number, dy: number, depth: number, w: number?, dx: number?, kind: string?): string
	local width = w or lerp(12, 6, st.d)
	local x = st.x + (dx or 0)
	local z1 = st.z - gap
	local z0 = z1 - depth
	st.n += 1
	local nm = "D" .. st.n
	table.insert(st.entries, { kind = kind or "deck", name = nm, box = { r1(x - width / 2), r1(x + width / 2), r1(z0), r1(z1) }, top = r1(st.y + dy),
		color = if st.n % 3 == 0 then st.dist.alt else st.dist.deck })
	st.path += math.sqrt(gap * gap + (dx or 0) ^ 2) + depth
	st.x, st.y, st.z, st.last = x, st.y + dy, z0, nm
	table.insert(st.rests, depth >= 10)
	return nm
end
local function node(st: St, name: string, x0: number, x1: number, z0: number, z1: number, top: number)
	table.insert(st.entries, { kind = "node", name = name, box = { r1(x0), r1(x1), r1(z0), r1(z1) }, top = r1(top) })
end
local function hop(st: St, h: { [string]: any })
	table.insert(st.hops, h)
end
local function depthFor(st: St, reach: number): number
	return math.max(lerp(12, 5, st.d), reach * st.m + 1.5)
end

local SEG: { [string]: (St) -> () } = {}
function SEG.gap(st)
	local dh = r1(st.rnd(-2.5, lerp(0.5, 2.5, st.d)))
	local reach = Reach.flight(C, SPRINT, VY, dh) :: number
	local gap = r1(reach * (1 - st.m))
	local prev = st.last
	local nm = deck(st, gap, dh, depthFor(st, reach), nil, r1(st.rnd(-1, 1) * 2 * st.d))
	hop(st, { from = prev, to = nm, move = "jump" })
end
function SEG.up(st)
	local dh = r1(lerp(2.0, 3.9, st.d))
	local reach = Reach.flight(C, SPRINT, VY, dh) :: number
	local gap = r1(math.max(2, reach * (1 - st.m)))
	local prev = st.last
	local nm = deck(st, gap, dh, depthFor(st, reach))
	hop(st, { from = prev, to = nm, move = "jump" })
end
function SEG.slide(st)
	local clear = r1(lerp(4.8, 3.75, st.d))
	local prev = st.last
	local nm = deck(st, 0, 0, 18, nil, 0)
	local zm = st.z + 9
	table.insert(st.entries, { kind = "part", name = "SlideBeam", center = { st.x, st.y + clear + 0.6, zm }, size = { lerp(12, 6, st.d) + 2, 1.2, 1.2 }, color = "TIMBER",
		noKick = true, why = why(st, "slide") })
	hop(st, { from = prev, to = nm, move = "jump" })
	hop(st, { from = nm, to = nm, move = "slide", clear = clear })
	st.techs.slide = true
end
function SEG.kick(st)
	local dh = r1(lerp(7, 13, st.d))
	local wallH = dh + 6
	local prev = st.last
	local zc = st.z + 4
	for _, sx in { -1, 1 } do
		table.insert(st.entries, { kind = "wall", center = { r1(st.x + sx * 7), r1(st.y + wallH / 2), r1(zc) }, size = { 3, wallH, 8 }, why = why(st, "kick") })
	end
	local nm = deck(st, 0, dh, lerp(12, 7, st.d), 14, 0, "house")
	hop(st, { from = prev, to = nm, move = "kick", gap = 11, wallTop = r1(st.y + 6) })
	st.techs.kick = true
end
function SEG.pad(st)
	local dh = r1(lerp(8, 16, st.d))
	local clearance = lerp(6, 2.2, st.d)
	local vy = math.sqrt(2 * C.Jump.Gravity * (dh - 1.4 + clearance))
	local power = math.ceil(vy / C.Pad.SpeedPerPower)
	table.insert(st.entries, { kind = "pad", name = "Pad", at = { st.x, st.y, r1(st.z + 4) }, power = power, why = why(st, "pad") })
	local prev = st.last
	local nm = deck(st, r1(lerp(4, 9, st.d)), dh, lerp(14, 8, st.d))
	hop(st, { from = prev, to = nm, move = "pad", power = power })
	st.techs.pad = true
end
function SEG.conveyor(st)
	local len = r1(lerp(14, 28, st.d))
	local speed = r1(lerp(8, 15, st.d))
	local w = lerp(10, 6, st.d)
	local prev = st.last
	local z1 = st.z - 1
	local z0 = z1 - len
	local nmC = "Belt" .. st.n
	node(st, nmC, st.x - w / 2, st.x + w / 2, z0, z1, st.y)
	table.insert(st.entries, { kind = "conveyor", center = { st.x, st.y, r1((z0 + z1) / 2) }, look = { 0, 0, 1 }, size = { r1(w), 1, len }, speed = speed, why = why(st, "conveyor") })
	hop(st, { from = prev, to = nmC, move = "jump" })
	st.z, st.last = z0, nmC
	st.path += len + 1
	local reach = Reach.flight(C, SPRINT - speed, VY, 0) :: number
	local nm = deck(st, r1(reach * (1 - st.m)), 0, depthFor(st, Reach.flight(C, SPRINT, VY, 0) :: number))
	hop(st, { from = nmC, to = nm, move = "jump", speed = SPRINT - speed })
	st.timed += 0
end
function SEG.zip(st)
	local Lz = r1(lerp(40, 70, st.d))
	local drop = r1(Lz * 0.25)
	local ax, ay, az = st.x, st.y + ROOT + 7 + C.Rides.Zip.HangDrop, st.z + 3
	local bx, by, bz = st.x, ay - drop, az - Lz
	local feetEnd = by - C.Rides.Zip.HangDrop - ROOT
	local landTop = r1(feetEnd - 2)
	table.insert(st.entries, { kind = "zip", name = "KiteLine", a = { ax, r1(ay), r1(az) }, b = { bx, r1(by), r1(bz) }, mastFloor = st.y, stopFloor = landTop, why = why(st, "zip") })
	local prev = st.last
	hop(st, { from = prev, to = prev, move = "catch", ride = "zip", hangY = r1(ay - C.Rides.Zip.HangDrop) })
	local endName = "ZipEnd" .. st.n
	node(st, endName, bx - 1, bx + 1, bz - 0.1, bz + 0.1, feetEnd)
	st.z, st.y, st.last = bz, feetEnd, endName
	st.path += Lz
	local nm = deck(st, 2, landTop - feetEnd, 34, 12, 0)
	hop(st, { from = endName, to = nm, move = "launch", flat = 50, vy = 0 })
	st.techs.ride = true
end
function SEG.crumble(st)
	local len = r1(lerp(12, 24, st.d))
	local n = math.max(3, math.floor(len / 4))
	local prev = st.last
	local nmB = "Boards" .. st.n
	local z1, z0 = st.z - 0.5, st.z - 0.5 - len
	node(st, nmB, st.x - 3, st.x + 3, z0, z1, st.y)
	table.insert(st.entries, { kind = "bridge", a = { st.x, st.y - 0.5, r1(z1) }, b = { st.x, st.y - 0.5, r1(z0) }, n = n, width = 6, chain = ("C%d_%d"):format(st.r, st.n),
		why = why(st, "crumble") })
	hop(st, { from = prev, to = nmB, move = "jump" })
	st.z, st.last = z0, nmB
	st.path += len
	local nm = deck(st, 0.5, 0, lerp(12, 7, st.d))
	hop(st, { from = nmB, to = nm, move = "jump" })
	st.timed += 1
end
function SEG.rail(st)
	local Lr = r1(lerp(24, 48, st.d))
	local drop = r1(lerp(1, 4, st.d))
	local y0 = st.y + 1.2
	local z0 = st.z - 1
	local z1 = z0 - Lr
	table.insert(st.entries, { kind = "rail", name = "PeelRail", pts = { { st.x, r1(y0), r1(z0) }, { st.x, r1(y0 - drop), r1(z1) } }, postFloor = st.y - 30, why = why(st, "rail") })
	local prev = st.last
	hop(st, { from = prev, to = prev, move = "catch", ride = "rail", hangY = r1(y0 + ROOT), walkCatch = true })
	local endName = "RailEnd" .. st.n
	node(st, endName, st.x - 0.5, st.x + 0.5, z1 - 0.1, z1 + 0.1, y0 - drop)
	st.z, st.y, st.last = z1, y0 - drop, endName
	st.path += Lr
	local nm = deck(st, 3, -3, 16)
	hop(st, { from = endName, to = nm, move = "launch", flat = 34, vy = 0 })
	st.techs.ride = true
end
function SEG.boost(st)
	local reach = Reach.flight(C, C.Features.Boost.Speed, 12.7, -1.8) :: number
	local gap = r1(reach * (1 - st.m))
	table.insert(st.entries, { kind = "boost", center = { st.x, st.y, r1(st.z + 2.5) }, look = { 0, 0, -1 }, size = { 6, 1, 4 }, why = why(st, "boost") })
	local prev = st.last
	local nm = deck(st, gap, 0, math.max(lerp(14, 8, st.d), reach * st.m + 3))
	hop(st, { from = prev, to = nm, move = "launch", flat = C.Features.Boost.Speed, vy = 12.7, h0 = 1.8 })
end
function SEG.lily(st)
	local prev = st.last
	for k = 1, 3 do
		local gap = r1(lerp(3, 7, st.d))
		local z1 = st.z - gap
		local nmL = ("Lily%d_%d"):format(st.n, k)
		node(st, nmL, st.x - 3, st.x + 3, z1 - 6, z1, st.y)
		table.insert(st.entries, { kind = "lily", top = { st.x, st.y, r1(z1 - 3) }, r = 3, why = why(st, "lily") })
		hop(st, { from = prev, to = nmL, move = "jump" })
		prev, st.z = nmL, z1 - 6
		st.path += gap + 6
	end
	st.timed += 1
	st.last = prev
	local nm = deck(st, r1(lerp(3, 7, st.d)), 0, lerp(12, 7, st.d))
	hop(st, { from = prev, to = nm, move = "jump" })
end
function SEG.tilt(st)
	local prev = st.last
	local nmT = "Barge" .. st.n
	local z1, z0 = st.z - 2, st.z - 16
	node(st, nmT, st.x - 1.5, st.x + 1.5, z0, z1, st.y) -- the safe centre line
	table.insert(st.entries, { kind = "tilt", name = "Barge", hinge = { st.x, st.y - 1, r1((z0 + z1) / 2) }, look = { 0, 0, -1 }, size = { 8, 1, 14 }, why = why(st, "tilt") })
	hop(st, { from = prev, to = nmT, move = "jump" })
	st.z, st.last = z0, nmT
	st.path += 16
	local nm = deck(st, 2, 0, lerp(12, 7, st.d))
	hop(st, { from = nmT, to = nm, move = "jump" })
	st.timed += 1
end
function SEG.zest(st)
	table.insert(st.entries, { kind = "peelPop", at = { r1(st.x + 3), st.y, r1(st.z + 4) }, pop = "ZestRush", why = why(st, "zest") })
	local reach = Reach.flight(C, SPRINT * C.Powerups.SpeedMult, VY, 0) :: number
	local plain = Reach.flight(C, SPRINT, VY, 0) :: number
	local gap = r1(math.max(plain + 2, reach * (1 - st.m * 0.7)))
	local prev = st.last
	local nm = deck(st, gap, 0, math.max(10, reach - gap + 2))
	hop(st, { from = prev, to = nm, move = "jump", pop = "ZestRush" })
	st.techs.pop = true
end
function SEG.phase(st)
	local prev = st.last
	for k = 1, 4 do
		local gap = r1(lerp(2.5, 5, st.d))
		local z1 = st.z - gap
		local nmP = ("Lantern%d_%d"):format(st.n, k)
		node(st, nmP, st.x - 2.5, st.x + 2.5, z1 - 4.5, z1, st.y)
		table.insert(st.entries, { kind = "phase", center = { st.x, st.y, r1(z1 - 2.25) }, size = { 5, 2, 4.5 }, phase = k % 2, why = why(st, "phase") })
		hop(st, { from = prev, to = nmP, move = "jump" })
		prev, st.z = nmP, z1 - 4.5
		st.path += gap + 4.5
	end
	st.last = prev
	st.timed += 1
	local nm = deck(st, 3, 0, lerp(12, 7, st.d))
	hop(st, { from = prev, to = nm, move = "jump" })
	st.techs.rhythm = true
end
function SEG.flip(st)
	local prev = st.last
	for k = 1, 3 do
		local gap = r1(lerp(2, 4.5, st.d))
		local z1 = st.z - gap
		local nmF = ("Shutter%d_%d"):format(st.n, k)
		node(st, nmF, st.x - 3.5, st.x + 3.5, z1 - 6, z1, st.y)
		table.insert(st.entries, { kind = "flip", center = { st.x, st.y, r1(z1 - 3) }, look = { 0, 0, -1 }, size = { 7, 1, 6 }, offset = k * 0.5, why = why(st, "flip") })
		hop(st, { from = prev, to = nmF, move = "jump" })
		prev, st.z = nmF, z1 - 6
		st.path += gap + 6
	end
	st.last = prev
	st.timed += 1
	local nm = deck(st, 2.5, 0, lerp(12, 7, st.d))
	hop(st, { from = prev, to = nm, move = "jump" })
	st.techs.rhythm = true
end
function SEG.spring(st)
	table.insert(st.entries, { kind = "peelPop", at = { r1(st.x + 3), st.y, r1(st.z + 4) }, pop = "SpringSeed", why = why(st, "spring") })
	local prev = st.last
	local nm = deck(st, 2, 7, lerp(12, 8, st.d), nil, 0, "house")
	hop(st, { from = prev, to = nm, move = "jump", pop = "SpringSeed" })
	st.techs.pop = true
end
function SEG.timed(st)
	local prev = st.last
	for k = 1, 3 do
		local gap = r1(lerp(3, 5, st.d))
		local z1 = st.z - gap
		local sx = if k % 2 == 1 then -1 else 1
		local nmT = ("Plank%d_%d"):format(st.n, k)
		node(st, nmT, st.x + sx * 6 - 3, st.x + sx * 6 + 3, z1 - 5, z1, st.y)
		table.insert(st.entries, { kind = "timed", center = { r1(st.x + sx * 6), st.y - 0.5, r1(z1 - 2.5) }, look = { -sx, 0, 0 }, size = { 5, 1, 6 }, offset = k * 0.7,
			why = why(st, "timed") })
		hop(st, { from = prev, to = nmT, move = "jump" })
		prev, st.z = nmT, z1 - 5
		st.path += gap + 5
	end
	st.last = prev
	st.timed += 1
	local nm = deck(st, 3, 0, lerp(12, 7, st.d))
	hop(st, { from = prev, to = nm, move = "jump" })
end

---------------------------------------------------------------- biome kits (Sets 2-3)
local FX = C.Features
local AIR = C.Air.WishCap * 0.8 -- flat speed you steer to from a standstill in the air (vertical launchers: conservative)
local GUST = 34 -- measured: a gust adds ~34 along its LookVector
SEG.sink = SEG.lily -- sinking sand: the lily pad re-voiced (WHY key "lily")
function SEG.ropebridge(st)
	local len = r1(lerp(16, 30, st.d))
	local w = r1(lerp(6, 4, st.d))
	local prev = st.last
	local z1, z0 = st.z - 0.5, st.z - 0.5 - len
	local nmB = "Rope" .. st.n
	node(st, nmB, st.x - w / 2, st.x + w / 2, z0, z1, st.y)
	table.insert(st.entries, { kind = "ropeBridge", a = { st.x, st.y, r1(z1) }, b = { st.x, st.y, r1(z0) }, n = math.floor(len / 3), width = w, why = why(st, "ropebridge") })
	hop(st, { from = prev, to = nmB, move = "drop" })
	st.z, st.last = z0, nmB
	st.path += len + 0.5
	local nm = deck(st, 0.5, 0, lerp(12, 7, st.d))
	hop(st, { from = nmB, to = nm, move = "drop" })
	st.techs.balance = true
end
-- a platform carried by `travel` across the gap and back (drifting leaf / caravan deck): board it near, leave it far
local function driftSeg(st: St, key: string, airship: boolean)
	local S = r1(if airship then lerp(12, 9, st.d) else lerp(9, 6, st.d))
	local travel = r1(lerp(14, 26, st.d))
	local g1 = r1(lerp(3, 6, st.d))
	local prev = st.last
	local zA1 = st.z - g1
	local zA0 = zA1 - S
	local nmA, nmB = ("Board%d"):format(st.n), ("Leave%d"):format(st.n)
	node(st, nmA, st.x - S / 2, st.x + S / 2, zA0, zA1, st.y)
	node(st, nmB, st.x - S / 2, st.x + S / 2, zA0 - travel, zA1 - travel, st.y)
	table.insert(st.entries, { kind = "drift", center = { st.x, st.y, r1((zA0 + zA1) / 2) }, size = { S, 1, S }, offset = { 0, 0, -travel }, period = r1(lerp(7, 5, st.d)),
		airship = if airship then true else nil, why = why(st, key) })
	hop(st, { from = prev, to = nmA, move = "jump" })
	st.z, st.last = zA0 - travel, nmB
	st.path += g1 + S + travel
	local nm = deck(st, r1(lerp(3, 6, st.d)), 0, if airship then 11 else lerp(12, 7, st.d)) -- a caravan unloads at the next well's shade island
	hop(st, { from = nmB, to = nm, move = "jump" })
	st.timed += 1
	st.techs.mover = true
end
function SEG.drift(st)
	driftSeg(st, "drift", false)
end
function SEG.caravan(st)
	driftSeg(st, "caravan", true)
end
function SEG.puffcap(st)
	local D = r1(lerp(3, 5, st.d))
	local up = r1(lerp(5, 7, st.d)) -- the high pad above the cap; the cap's floor rebound (Soft.MinUp) lifts ~9.5
	local prev = st.last
	local zc = st.z - 2 - 4.5
	local top = r1(st.y - D)
	local nmP = "Puff" .. st.n
	node(st, nmP, st.x - 4.5, st.x + 4.5, zc - 4.5, zc + 4.5, top)
	table.insert(st.entries, { kind = "mushroom", top = { st.x, top, r1(zc) }, why = why(st, "puffcap") })
	hop(st, { from = prev, to = nmP, move = "jump" })
	st.z, st.y, st.last = zc - 4.5, top, nmP
	st.path += 11
	local nm = deck(st, 1.5, up, lerp(12, 8, st.d))
	hop(st, { from = nmP, to = nm, move = "launch", flat = r1(AIR), vy = FX.Soft.MinUp })
	st.techs.bounce = true
end
function SEG.mud(st)
	local dh = r1(st.rnd(-1.5, 1))
	local reach = Reach.flight(C, SPRINT, VY, dh) :: number
	local prev = st.last
	local len = r1(lerp(14, 20, st.d))
	local w = lerp(12, 6, st.d)
	local nm = deck(st, r1(reach * (1 - st.m)), dh, len)
	hop(st, { from = prev, to = nm, move = "jump" })
	local mudLen = r1(len - lerp(8, 6, st.d)) -- the strip before the next gap stays clean (Ground.Accel regains a sprint in ~0.1 s)
	table.insert(st.entries, { kind = "mud", center = { st.x, r1(st.y), r1(st.z + len - mudLen / 2) }, look = { 0, 0, -1 }, size = { r1(w), 1, mudLen }, why = why(st, "mud") })
	st.techs.terrain = true
end
function SEG.current(st)
	local len = r1(lerp(20, 36, st.d))
	local w = r1(lerp(8, 6, st.d))
	local prev = st.last
	local nmC = deck(st, r1(lerp(2, 4, st.d)), r1(-lerp(1, 2, st.d)), len, w) -- the channel bed, a step down
	hop(st, { from = prev, to = nmC, move = "jump" })
	table.insert(st.entries, { kind = "current", center = { st.x, r1(st.y + 2), r1(st.z + len / 2) }, look = { 0, 0, -1 }, size = { w, 4, len }, why = why(st, "current") })
	-- the gap is sized for a plain sprint; the landing is deep enough for the current's extra speed
	local reach = Reach.flight(C, SPRINT, VY, 0) :: number
	local fast = Reach.flight(C, SPRINT + FX.Flow.CurrentSpeed, VY, 0) :: number
	local nm = deck(st, r1(reach * (1 - st.m)), 0, math.max(depthFor(st, reach), fast - reach * (1 - st.m) + 1))
	hop(st, { from = nmC, to = nm, move = "jump" })
	st.techs.water = true
end
function SEG.sandstone(st)
	local prev = st.last
	for k = 1, 3 do
		local gap = r1(lerp(3, 6, st.d))
		local top = r1(st.y + r1(st.rnd(-1, 1.5)))
		local z1 = st.z - gap
		local nmS = ("Ledge%d_%d"):format(st.n, k)
		node(st, nmS, st.x - 3, st.x + 3, z1 - 6, z1, top)
		table.insert(st.entries, { kind = "crumble", center = { st.x, top - 1, r1(z1 - 3) }, size = { 6, 2, 6 }, why = why(st, "sandstone") })
		hop(st, { from = prev, to = nmS, move = "jump" })
		prev, st.z, st.y = nmS, z1 - 6, top
		st.path += gap + 6
	end
	st.last = prev
	st.timed += 1
	local nm = deck(st, r1(lerp(3, 6, st.d)), 0, 10.5) -- a shade-sail island: the safe ground of the dunes
	hop(st, { from = prev, to = nm, move = "jump" })
end
function SEG.gust(st)
	local dh = r1(st.rnd(-2, 1))
	local flat = SPRINT + GUST
	local reach = Reach.flight(C, flat, VY, dh) :: number
	table.insert(st.entries, { kind = "gust", center = { st.x, r1(st.y + 4), r1(st.z - 4) }, look = { 0, 0, -1 }, size = { r1(lerp(10, 7, st.d)), 8, 8 }, why = why(st, "gust") })
	local prev = st.last
	local nm = deck(st, r1(reach * (1 - st.m)), dh, math.max(lerp(14, 8, st.d), reach * st.m + 3))
	hop(st, { from = prev, to = nm, move = "launch", flat = flat, vy = r1(VY) })
	st.techs.air = true
end
-- dune slide: a slick slab with no grip, so the jump off it is a sprint you cannot shorten
function SEG.duneslide(st)
	local len = r1(lerp(16, 28, st.d))
	local w = r1(lerp(10, 6, st.d))
	local g = r1(lerp(2, 4, st.d))
	local top = r1(st.y - lerp(1, 3, st.d))
	local prev = st.last
	local z1 = st.z - g
	local z0 = z1 - len
	local nmS = "Slick" .. st.n
	node(st, nmS, st.x - w / 2, st.x + w / 2, z0, z1, top)
	table.insert(st.entries, { kind = "slick", center = { st.x, top, r1((z0 + z1) / 2) }, size = { w, 1, len }, why = why(st, "duneslide") })
	hop(st, { from = prev, to = nmS, move = "jump" })
	st.z, st.y, st.last = z0, top, nmS
	st.path += g + len
	local reach = Reach.flight(C, SPRINT, VY, 0) :: number
	local nm = deck(st, r1(reach * (1 - st.m)), 0, depthFor(st, reach))
	hop(st, { from = nmS, to = nm, move = "jump", speed = SPRINT })
	st.techs.slick = true
end
function SEG.vault(st)
	local flat, vy = r1(SPRINT * FX.Vault.Keep), r1(SPRINT * FX.Vault.Lift) -- vy = Lift x run-up speed (~11.5 up)
	local dh = r1(lerp(5, 9, st.d))
	local reach = Reach.flight(C, flat, vy, dh) :: number
	local nmV = "Vault" .. st.n
	node(st, nmV, st.x - 3, st.x + 3, st.z + 1.5, st.z + 2.5, st.y) -- the take-off is the pole, 2 back from the edge
	table.insert(st.entries, { kind = "vault", base = { st.x, st.y, r1(st.z + 2) }, look = { 0, 0, -1 }, why = why(st, "vault") })
	local nm = deck(st, r1(reach * (1 - st.m) - 1.5), dh, math.max(lerp(12, 7, st.d), reach * st.m + 3), nil, 0, "house") -- the validator measures from the pole
	hop(st, { from = nmV, to = nm, move = "launch", flat = flat, vy = vy })
	st.techs.vault = true
end
function SEG.cannon(st)
	local prev = st.last
	local base = { st.x, st.y, r1(st.z + 3) }
	local nm = deck(st, r1(lerp(26, 44, st.d)), r1(st.rnd(-4, 6)), lerp(14, 9, st.d))
	local b = st.entries[#st.entries].box
	local target = { st.x, r1(st.y + ROOT), r1((b[3] + b[4]) / 2) }
	table.insert(st.entries, { kind = "catapult", base = base, target = target, why = why(st, "cannon") })
	hop(st, { from = prev, to = nm, move = "cannon", target = target })
	st.techs.launch = true
end
---------------------------------------------------------------- one rep
local function pool(s: number): { string }
	if KEEP[s] then
		local out = table.clone(KEEP[s])
		table.move(INTRO[s], 1, #INTRO[s], #out + 1, out)
		return out
	end
	local out = {}
	for k = 1, s do
		for _, m in INTRO[k] do
			table.insert(out, m)
		end
	end
	return out
end
local function buildRep(s: number, r: number, c: number): St
	local st = newRep(s, r, c)
	local intro, all = INTRO[s], pool(s)
	local nseg = math.max(9, math.floor(lerp(11, 24, st.d) + 0.5) + (c % 5) - 2) -- candidates vary in length too (reps ~20-60 s)
	-- teach: the first reps of a set each feature ONE new mechanic (twice), with only basic gaps around it
	local plan = {}
	if r <= #intro then -- a teach rep: its ONE new mechanic twice, the rest from earlier sets (or plain gaps in set 1)
		local m = intro[r]
		local old = KEEP[s] or (if s > 1 then pool(s - 1) else { "gap", "up" })
		for k = 1, nseg do
			plan[k] = if k == 2 or k == nseg - 1 then m else old[math.floor(st.rnd(1, #old + 0.999))]
			if plan[k] == plan[k - 1] and k ~= 2 and k ~= nseg - 1 then
				plan[k] = "gap"
			end
		end
	else
		for k = 1, nseg do
			local pick: string
			if st.rnd() < 0.45 then
				pick = intro[math.floor(st.rnd(1, #intro + 0.999))]
			else
				pick = all[math.floor(st.rnd(1, #all + 0.999))]
			end
			if pick == plan[k - 1] then
				pick = "gap"
			end
			plan[k] = pick
		end
	end
	for k, m in plan do
		SEG[m](st)
		if k % 3 == 0 then
			local e = st.entries
			-- banana on the deck just reached (all required: a run ends when every one is collected)
			for i = #e, 1, -1 do
				if e[i].kind == "deck" or e[i].kind == "house" then
					local b = e[i].box
					table.insert(e, { kind = "banana", at = { r1((b[1] + b[2]) / 2), r1(e[i].top + 2.5), r1((b[3] + b[4]) / 2) } })
					st.bananas += 1
					break
				end
			end
		end
		-- district dressing on rest decks (decor, not gameplay)
		if st.rests[#st.rests] and k % 2 == 1 then
			local deco = st.dist.decor
			local e = st.entries
			for i = #e, 1, -1 do
				if e[i].kind == "deck" then
					local b = e[i].box
					if deco == "tree" then
						table.insert(e, { kind = "tree", at = { r1(b[1] + 1.5), e[i].top, r1(b[4] - 1.5) } })
					elseif deco == "banner" then
						table.insert(e, { kind = "banner", at = { r1(b[2] - 1), e[i].top, r1(b[4] - 1) }, color = "CORAL" })
					else
						table.insert(e, { kind = "lantern", at = { r1(b[1] + 1), e[i].top + 7, r1(b[3] + 1) } })
					end
					break
				end
			end
		end
	end
	-- finish deck + last banana
	local prev = st.last
	local nm = deck(st, r1(Reach.flight(C, SPRINT, VY, 0) * (1 - st.m) * 0.6), 0, 14, 14, 0)
	hop(st, { from = prev, to = nm, move = "jump" })
	local b = st.entries[#st.entries].box
	table.insert(st.entries, { kind = "banana", at = { r1((b[1] + b[2]) / 2), st.y + 2.5, r1((b[3] + b[4]) / 2) } })
	table.insert(st.entries, { kind = "banner", at = { r1(b[1] + 1), st.y, r1(b[4] - 1) }, color = "TEAL" })
	table.insert(st.entries, { kind = "banner", at = { r1(b[2] - 1), st.y, r1(b[4] - 1) }, color = "TEAL" })
	st.bananas += 1
	st.plan = plan
	-- controlled hops: where a full sprint would overshoot a small landing (stepping stones, lanterns, shutters, a gap-0 walk-on),
	-- the hop records the run-up speed that lands mid-platform - a precision hop, not a sprint (plain gaps keep needing the sprint)
	local nodes = Reach.nodes({ entries = st.entries })
	for _, h in st.hops do
		if h.move == "jump" and not h.speed then
			local res = Reach.hop(C, h, nodes, "none")
			if res.long and res.long < 0 then
				local a, b2 = nodes[h.from], nodes[h.to]
				local gapLen = math.max(0, res.reach and (res.reach - (res.margin or 0) + 0.5) or 0)
				local depth = math.max(b2[2] - b2[1], b2[4] - b2[3])
				if math.abs((b2[1] + b2[2]) / 2 - (a[1] + a[2]) / 2) < math.abs((b2[3] + b2[4]) / 2 - (a[3] + a[4]) / 2) then
					depth = b2[4] - b2[3]
				else
					depth = b2[2] - b2[1]
				end
				local want = gapLen + depth * 0.5
				local lo, hi = 4, SPRINT
				for _ = 1, 30 do
					local mid = (lo + hi) / 2
					local rr = Reach.flight(C, mid, VY * (if h.pop == "SpringSeed" then math.sqrt(C.Powerups.SuperJumpMult) else 1), b2[5] - a[5]) or 0
					if rr < want then
						lo = mid
					else
						hi = mid
					end
				end
				h.speed = math.floor(hi * 10 + 0.5) / 10
				st.techs.precision = true
			end
		end
	end
	return st
end

---------------------------------------------------------------- score
local function score(st: St, results: { any }): (number, { [string]: any })
	local minFrac, chain, best = 1, 0, 0
	for i, res in results do
		if res.margin and res.reach and res.reach > 0 and not st.hops[i].pop then -- a power-up gap measures the pickup, not precision
			minFrac = math.min(minFrac, res.margin / res.reach)
		end
	end
	for _, rest in st.rests do
		if rest then
			chain = 0
		else
			chain += 1
			best = math.max(best, chain)
		end
	end
	local techs = 0
	for _ in st.techs do
		techs += 1
	end
	local tight = 1 - clamp(minFrac / 0.45, 0, 1)
	local sc = 42 * tight + 3 * math.min(best, 8) + 3 * math.min(techs, 5) + 1.5 * math.min(st.timed, 6) + 0.4 * math.min(#st.hops, 25)
	return math.floor(clamp(sc, 0, 100) * 10 + 0.5) / 10, { minFrac = minFrac, chain = best, techs = techs, timed = st.timed, hops = #st.hops }
end

---------------------------------------------------------------- run
local SETS = { 1, 2, 3 }
fs.writeDir("src/tools/maps/sets")
local meta: { [number]: { any } } = {}
local md = { "# SETS and REPS - difficulty curve (generated by tools/level/gen_sets.luau)", "",
	"Score 0..100 = 42 x tightness (1 - min margin share / 0.45) + 3 x longest chain without a rest deck (max 8) + 3 x techniques (max 5)",
	"+ 1.5 x timed features (max 6) + 0.4 x hops (max 25). Margin = share of the max sprint reach left over on the tightest jump (Reach).",
	"Global level L = (set - 1) + 0.6 x (rep - 1) / 19; the steps between sets (0.4) are the big ones, reps rise 0.03 each.",
	"Each rep is the best of 32 generated layouts for its target score T = 5 + 15 x L (never below the previous rep's score).", "",
	"| Rep | Name | L | Score | Min margin | Chain | Tech | Timed | Hops | Bananas | Path | Gold s | Plan |", "|---|---|---|---|---|---|---|---|---|---|---|---|---|" }
local curve = {}
local fails = 0
local prevScore = 0
-- pass 1: every valid candidate of every rep
local cands: { { any } } = {}
local order: { { number } } = {}
for _, s in SETS do
	for r = 1, 20 do
		local list = {}
		for c = 1, 32 do
			local cst = buildRep(s, r, c)
			local cdata = { name = cst.dist.names[r], map = ("S%dR%02d"):format(s, r), set = s, rep = r, floor = "none", entries = cst.entries, hops = cst.hops, biome = cst.dist.biome,
				origin = { 12000 + (r - 1) * 300, 200, 12000 + (s - 1) * 900 } }
			if Reach.validate(C, cdata) then
				local nodes = Reach.nodes(cdata)
				local results = {}
				for _, h in cst.hops do
					table.insert(results, Reach.hop(C, h, nodes, "none"))
				end
				local csc, cinfo = score(cst, results)
				table.insert(list, { st = cst, data = cdata, sc = csc, info = cinfo })
			end
		end
		if #list == 0 then
			fails += 1
			print(("S%dR%02d: no valid candidate"):format(s, r))
		end
		table.insert(cands, list)
		table.insert(order, { s, r })
	end
end
-- pass 2: pick one candidate per rep so the scores never fall (each set starting at least 2 above the last), closest to the
-- target curve T = 5 + 15 x L (dynamic programming over the 16 candidates of each rep)
local INF = math.huge
local cost: { { number } }, back: { { number } } = {}, {}
local HARD = true
local function solve()
for i, list in cands do
	cost[i], back[i] = {}, {}
	local s, r = order[i][1], order[i][2]
	local T = 5 + 15 * ((s - 1) + 0.6 * (r - 1) / 19)
	for j, cand in list do
		local own = math.abs(cand.sc - T)
		if i == 1 then
			cost[i][j], back[i][j] = own, 0
		else
			local need = if r == 1 then 2 else 0
			local best, arg = INF, 0
			for k, prevC in cands[i - 1] do
				local pc = cost[i - 1][k]
				if pc < INF then
					local dip = (prevC.sc + need) - cand.sc
					local rise = if r == 1 then 0 else cand.sc - prevC.sc -- inside a set: no step bigger than the gap between sets
					local bad = dip > 1.5 or rise > 4
					local total = if bad then (if HARD then INF else pc + own + math.max(dip - 1.5, rise - 4) * 30) else pc + own
					if total < best then
						best, arg = total, k
					end
				end
			end
			cost[i][j], back[i][j] = best, arg
		end
	end
end
end
solve()
local feasible = false
for _, c in cost[#cands] do
	if c < INF then
		feasible = true
	end
end
if not feasible then
	print("no dip-free selection: falling back to the soft rule")
	HARD = false
	solve()
end
local pick: { number } = {}
do
	local n = #cands
	local best, arg = INF, 1
	for j, c in cost[n] do
		if c < best then
			best, arg = c, j
		end
	end
	for i = n, 1, -1 do
		pick[i] = arg
		arg = back[i][arg] or 1
	end
end
-- pass 3: order each set by score (teach reps first, among themselves; then the mixed reps), renumber, output
local idx = 0
for _, s in SETS do
	local reps = {}
	meta[s] = {}
	local teach, mixed = {}, {}
	for r = 1, 20 do
		idx += 1
		table.insert(if r <= #INTRO[s] then teach else mixed, cands[idx][pick[idx]])
	end
	table.sort(teach, function(a, b)
		return a.sc < b.sc
	end)
	table.sort(mixed, function(a, b)
		return a.sc < b.sc
	end)
	local ordered = {}
	table.move(teach, 1, #teach, 1, ordered)
	table.move(mixed, 1, #mixed, #ordered + 1, ordered)
	for r = 1, 20 do
		local chosen = ordered[r]
		local st, data, sc, info = chosen.st, chosen.data, chosen.sc, chosen.info
		-- renumber to its new place in the set
		st.r, st.L = r, (s - 1) + 0.6 * (r - 1) / 19
		data.rep, data.map, data.name = r, ("S%dR%02d"):format(s, r), DISTRICTS[s].names[r]
		data.origin = { 12000 + (r - 1) * 300, 200, 12000 + (s - 1) * 900 }
		for _, e in data.entries do
			if e.kind == "sign" and e.text and string.match(e.text, "^%d+%-%d+ ") then
				e.text = ("%d-%d %s"):format(s, r, data.name)
			end
		end
		local est = st.path / 21 + #st.hops * 0.35
		local gold = math.floor(est * 10 + 0.5) / 10
		local medals = { Rainbow = math.floor(est * 0.8 * 1000), Gold = math.floor(est * 1000), Silver = math.floor(est * 1.4 * 1000), Bronze = math.floor(est * 2.4 * 1000) }
		local features = {}
		local seen = {}
		for _, m in st.plan do
			if not seen[m] then
				seen[m] = true
				table.insert(features, m)
			end
		end
		data.difficulty = sc
		table.insert(reps, data)
		table.insert(meta[s], { map = data.map, name = data.name, difficulty = sc, medals = medals, minRunMs = math.max(4000, math.floor(st.path / 50 * 1000)), features = features })
		table.insert(md, ("| %d-%d | %s | %.2f | %.1f | %d%% | %d | %d | %d | %d | %d | %d | %.1f | %s |"):format(s, r, data.name, st.L, sc, math.floor(info.minFrac * 100 + 0.5), info.chain,
			info.techs, info.timed, info.hops, st.bananas, math.floor(st.path), gold, table.concat(st.plan, " ")))
		table.insert(curve, { s = s, r = r, sc = sc })
	end
	-- write the set's data file
	local function ser(v: any, ind: string): string
		local t = type(v)
		if t == "number" then
			return if v == math.floor(v) then tostring(v) else string.format("%.4g", v)
		elseif t == "string" then
			return string.format("%q", v)
		elseif t == "boolean" then
			return tostring(v)
		elseif t == "table" then
			if #v > 0 or next(v) == nil then
				local parts = {}
				local flat = true
				for _, x in v do
					if type(x) == "table" then
						flat = false
					end
					table.insert(parts, ser(x, ind .. "\t"))
				end
				if flat then
					return "{ " .. table.concat(parts, ", ") .. " }"
				end
				return "{\n" .. ind .. "\t" .. table.concat(parts, ",\n" .. ind .. "\t") .. ",\n" .. ind .. "}"
			end
			local keys = {}
			for k in v do
				table.insert(keys, k)
			end
			table.sort(keys)
			local parts = {}
			for _, k in keys do
				table.insert(parts, k .. " = " .. ser(v[k], ind .. "\t"))
			end
			return "{ " .. table.concat(parts, ", ") .. " }"
		end
		return "nil"
	end
	local body = "-- GENERATED by tools/level/gen_sets.luau - do not edit by hand. Set " .. s .. " (" .. DISTRICTS[s].names[1] .. " ...): 20 rep data tables\n"
		.. "-- for LevelBuilder (built by src/tools/maps/SetBuilder.luau) and Shared/Reach (hops).\nreturn " .. ser({ set = s, reps = reps }, "") .. "\n"
	fs.writeFile(("src/tools/maps/sets/S%d.luau"):format(s), body)
end

-- curve as text
table.insert(md, "")
table.insert(md, "## Curve (score per rep; one row per set)")
table.insert(md, "```")
for _, s in SETS do
	local row = {}
	for _, c in curve do
		if c.s == s then
			table.insert(row, string.format("%3d", math.floor(c.sc + 0.5)))
		end
	end
	table.insert(md, ("Set %d: %s"):format(s, table.concat(row, " ")))
end
table.insert(md, "```")
fs.writeFile("docs/art-revamp2/sets-curve.md", table.concat(md, "\n") .. "\n")

-- Sets.luau generated block
local setsSrc = fs.readFile("src/ReplicatedStorage/Shared/Sets.luau")
local block = { "-- BEGIN GENERATED REPS (tools/level/gen_sets.luau)" }
for _, s in SETS do
	local parts = {}
	for _, m in meta[s] do
		table.insert(parts, ("\t{ map = %q, name = %q, difficulty = %.1f, minRunMs = %d, medals = { Rainbow = %d, Gold = %d, Silver = %d, Bronze = %d }, features = { %s } },"):format(
			m.map, m.name, m.difficulty, m.minRunMs, m.medals.Rainbow, m.medals.Gold, m.medals.Silver, m.medals.Bronze,
			table.concat((function()
				local q = {}
				for _, f in m.features do
					table.insert(q, string.format("%q", f))
				end
				return q
			end)(), ", ")))
	end
	table.insert(block, ("Sets.Sets[%d].reps = {\n%s\n}"):format(s, table.concat(parts, "\n")))
end
table.insert(block, "-- END GENERATED REPS")
local gen = table.concat(block, "\n")
local i0 = string.find(setsSrc, "-- BEGIN GENERATED REPS", 1, true)
if i0 then
	local _, i1 = string.find(setsSrc, "-- END GENERATED REPS", 1, true)
	setsSrc = string.sub(setsSrc, 1, i0 - 1) .. gen .. string.sub(setsSrc, (i1 :: number) + 1)
else
	setsSrc = string.gsub(setsSrc, "\nfunction Sets%.repId", "\n" .. gen .. "\n\nfunction Sets.repId", 1)
end
fs.writeFile("src/ReplicatedStorage/Shared/Sets.luau", setsSrc)
print(("generated %d sets, %d reps, %d failing validation"):format(#SETS, #SETS * 20, fails))
