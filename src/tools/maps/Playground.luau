-- Peelhaven as a playground (Gameplay Producer, 2026-12-11). Builds two maps beside Lobby2 WITHOUT touching it:
--   workspace.Maps.Playground   : 24 golden bananas hidden round Peelhaven (tag "GoldenBanana", ids PH1..PH24; GoldenService
--                                 saves and pays them; never renumber: players keep what they found)
--   workspace.Maps.RooftopDash  : a timed mini-challenge on the course contract (Start + Bananas): from the lookout deck over
--                                 the monkey bars, the east roofs and the floating rocks to the Kite Pier rim. SpeedrunService
--                                 times it, the Play menu lists it, the board shows PBs.
-- Every spot was ray-checked against Lobby2's collision (2026-12-11); the asserts below re-check it on every build.
-- Run in Studio Edit: return loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/tools/maps/Playground.luau?t=" .. os.clock()))()
local Http = game:GetService("HttpService")
local Kit = loadstring(Http:GetAsync("http://127.0.0.1:34873/tools/maps/Kit.luau?t=" .. os.clock()))()
local FK = loadstring(Http:GetAsync("http://127.0.0.1:34873/tools/maps/FeatureKit.luau?t=" .. os.clock()))()(Kit)
local O = Vector3.new(6000, 200, 6000) -- Lobby2's origin; coordinates below are Lobby2-local (layout.md node numbers)
local function L(x: number, y: number, z: number): Vector3
	return O + Vector3.new(x, y, z)
end
local lobby = workspace.Maps:FindFirstChild("Lobby2")
assert(lobby, "Lobby2 must be built first")

-- { id, x, y, z, needsFloor (false = mid-air on a forced line), where }
local GOLDEN = {
	{ "PH1", 63.3, 48.5, -56, true, "sky islet 2, top of the Sky Loop (N54)" },
	{ "PH2", 126, 40.5, 12, true, "sky islet 1 after the hoops (N53)" },
	{ "PH3", 150, 24.5, -104, true, "W2 roof, east end (N49)" },
	{ "PH4", 143, 20.1, -96.5, true, "top ledge of the ledge course (N48)" },
	{ "PH5", 126, 4.5, -4, true, "end of the pier deck under the hoop line (N52)" },
	{ "PH6", -146.2, 11, 85.5, true, "Sprout Garden lookout planter, behind its kick blocks (N45)" },
	{ "PH7", -133.4, 12, 102.2, false, "above the garden trampoline: bounce for it (N43)" },
	{ "PH8", 43, 11.5, 44, true, "market stall roof (N65)" },
	{ "PH9", 34.5, 8.5, 53, true, "along the spawn balustrade coping (N66)" },
	{ "PH10", 56, 13.5, 13.2, true, "House B balcony (N67)" },
	{ "PH11", -65, 32.5, -10, true, "top of the TALL kick block: extra kicks in the chimney (N29)" },
	{ "PH12", -3.3, 28.5, 18.7, true, "lookout deck, south side (N12)" },
	{ "PH13", 0, 2.5, 0, true, "root hall, under the Heartroot (N4)" },
	{ "PH14", -154.9, 4.5, 118.6, true, "Sprout Garden far rim by the Practice gate (N37)" },
	{ "PH15", -154.7, 8.5, -82.7, true, "Lantern Wharf by the Shop gate (N35)" },
	{ "PH16", 159.4, 4.5, -92.3, true, "Kite Pier by the Tag gate (N21)" },
	{ "PH17", 126, 25, -25.2, false, "just past hoop A, on its flight line (N51)" },
	{ "PH18", 126, 32.6, -5.9, false, "just past hoop B, on its flight line (N51)" },
	{ "PH19", -61, 24.5, -44, true, "chute head annex roof (N32)" },
	{ "PH20", -130.9, 8.5, -70, true, "Lantern Wharf centre (N56)" },
	{ "PH21", 25.2, 4, 41.8, true, "lower east cascade slab (N38)" },
	{ "PH22", -14.6, 4, 41.8, true, "lower west cascade slab (N39)" },
	{ "PH23", -32.5, 16.9, 5, true, "root stair landing (N8)" },
	{ "PH24", 0, 8, -71, true, "Grand Gate threshold (N6)" },
}
-- Rooftop Dash: start on the deck's east tip, then the documented route N11 -> N13 -> N14 -> N15 -> N18 -> N19 -> N20 -> pier rim
local DASH_START = Vector3.new(14, 26, 0.5)
local DASH = {
	{ 39, 31, -1, false }, -- under monkey bar 3 (the hop passes through)
	{ 65, 26.5, -7, true }, -- E2 roof, north-east
	{ 48, 20.5, -19, true }, -- E1 roof
	{ 111, 12.5, -27, true }, -- floating rock 2
	{ 109, 8.5, -51, true }, -- floating rock 3
	{ 113, 4.5, -64, true }, -- the Kite Pier rim: finish
}

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { lobby }
local op = OverlapParams.new()
op.FilterType = Enum.RaycastFilterType.Include
op.FilterDescendantsInstances = { lobby }
local function check(name: string, w: Vector3, needsFloor: boolean)
	for _, q in workspace:GetPartBoundsInRadius(w, 1.2, op) do
		assert(not q.CanCollide, name .. " is inside Lobby2's " .. q.Name)
	end
	if needsFloor then
		local hit = workspace:Raycast(w, Vector3.new(0, -4, 0), params)
		assert(hit, name .. " has no Lobby2 floor within 4 studs")
	end
end

-- golden bananas
local maps = workspace.Maps
local old = maps:FindFirstChild("Playground")
if old then
	old:Destroy()
end
local pg = Instance.new("Model")
pg.Name = "Playground"
pg:SetAttribute("DisplayName", "Peelhaven Playground")
local folder = Instance.new("Folder")
folder.Name = "GoldenBananas"
folder.Parent = pg
local seen = {}
for _, g in GOLDEN do
	assert(not seen[g[1]], "duplicate id " .. g[1])
	seen[g[1]] = true
	local w = L(g[2], g[3], g[4])
	check(g[1], w, g[5])
	FK.golden(g[1], w, folder):SetAttribute("Where", g[6])
end
pg.Parent = maps

-- Rooftop Dash (course contract: Start + Bananas, all required; not in Config.CourseMaps, so it runs like a Banana Hunt)
local map, _, M = Kit.newMap("RooftopDash")
map:SetAttribute("DisplayName", "Rooftop Dash")
map:SetAttribute("LightingPreset", "LANTERN")
check("Dash start", L(DASH_START.X, DASH_START.Y + 2.5, DASH_START.Z), true)
Kit.start(L(DASH_START.X, DASH_START.Y, DASH_START.Z), map, Vector3.new(1, 0, 0))
Kit.sign("ROOFTOP DASH", L(DASH_START.X - 4, 0, 0).X, L(0, DASH_START.Y, 0).Y, L(0, 0, DASH_START.Z + 7).Z, M.Decor, Vector3.new(-1, 0, 0), 7)
for i, d in DASH do
	local w = L(d[1], d[2], d[3])
	check("Dash banana " .. i, w, d[4])
	Kit.banana(i, w, M.Bananas)
end
map.Parent = maps
game:GetService("ChangeHistoryService"):SetWaypoint("Build Peelhaven Playground")
return ("Playground: %d golden bananas; RooftopDash: start + %d bananas"):format(#folder:GetChildren(), #M.Bananas:GetChildren())
