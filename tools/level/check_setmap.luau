-- Run the shared Reach checks and build the three connected districts on disk.
local harness = require("./MapHarness")
local load, C, Reach = harness.load, harness.C, harness.Reach
local sets = {
	load("tools/maps/sets/S4"),
	require("../../src/tools/maps/sets/S5"),
	require("../../src/tools/maps/sets/S6"),
}
local failures = 0
for _, data in sets do
	local rooms, ideas, hops = {}, {}, 0
	local scores = { 0, 0, 0, 0 }
	for _, s in { data.shell, table.unpack(data.reps) } do
		local ok, lines = Reach.validate(C, s)
		for _, line in lines do
			if line:sub(1, 4) == "FAIL" then print(line) end
		end
		if not ok then
			failures += 1
		end
		local score, m = Reach.score(C, s)
		print(
			("%s %.1f margin %.1f%% chain %d tech %d timed %d hops %d"):format(
				s.name,
				score,
				m.minFrac * 100,
				m.chain,
				m.techs,
				m.timed,
				m.hops
			)
		)
		hops += m.hops
		for _, e in s.entries do
			assert(e.why and #e.why >= 8, s.name)
		end
		if s.layer then
			assert(not ideas[s.idea] and not rooms[s.map])
			ideas[s.idea], rooms[s.map] = true, s
			scores[s.layer] += score / 5
		end
	end
	local ok, lines = Reach.validate(C, data.finale)
	for _, line in lines do
		if line:sub(1, 4) == "FAIL" then print(line) end
	end
	if not ok then
		failures += 1
	end
	local crown, m = Reach.score(C, data.finale)
	hops += m.hops
	print(
		("S%d: %.1f %.1f %.1f %.1f roof %.1f (%.1f%%, chain %d, %d techniques), %d hops"):format(
			data.set,
			scores[1],
			scores[2],
			scores[3],
			scores[4],
			crown,
			m.minFrac * 100,
			m.chain,
			m.techs,
			hops
		)
	)
end
assert(failures == 0)
for _, data in sets do
	local result = load("tools/maps/SetBuilder", data.set)
	local map = harness.world.Maps[data.map]
	assert(C.CourseMaps[data.map] and map:GetAttribute("MapKind") == "SetMap")
	assert(map.Start and map.Finish and #map.Bananas:GetChildren() == 21)
	for layer = 1, 4 do
		assert(map["LayerGate_" .. layer]:GetAttribute("Need") == 3)
		local n = 0
		for _, b in map.Bananas:GetChildren() do
			if b:GetAttribute("Layer") == layer then
				n += 1
			end
		end
		assert(n == 5)
	end
	print(result)
end
-- Use real finale metadata and service progression with an in-memory PB lookup.
local env = table.clone(harness.env)
local catalog = load("ReplicatedStorage/Shared/Sets")
local pbs = {}
local modules = {
	Config = C,
	Sets = catalog,
	EconomyService = {},
	DataService = {
		Get = function() return { medals = {} } end,
		GetPB = function(_, id) return pbs[id] end,
	},
	SpeedrunService = { StartPart = function(id) return harness.world.Maps[id].Start end },
}
env.game = { GetService = function(_, service) return if service == "ReplicatedStorage" then { Shared = modules } else {} end }
env.require = function(mod) return mod end
env.script = { Parent = modules }
local service =
	require("@lune/luau").load(require("@lune/fs").readFile("src/ServerScriptService/SetService.luau"), { environment = env })()
service._selfTest()
local runner = {}
for i = 4, 6 do
	local id = catalog.Sets[i].finale
	assert(not service.CanRun(runner, id))
	pbs[catalog.Sets[i - 1].finale] = 60000
	assert(service.CanRun(runner, id))
	local state = service.State(runner).sets[i]
	assert(state.unlocked and state.setMap == id and not state.finaleDone)
end
print("S4, S5, S6: ALL PASS")
