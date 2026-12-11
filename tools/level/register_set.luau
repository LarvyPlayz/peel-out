-- Register a hand-authored (or any) SET file into Shared/Sets.luau so the game sees its reps (medals, MinRunMs, SETS browser):
--   lune run tools/level/register_set.luau 4        (reads src/tools/maps/sets/S4.luau)
-- Validates every rep first (refuses on any FAIL), scores it (Reach.score), estimates times from the path between its hop nodes
-- (path / 21 + 0.35 s per hop -> Gold; Rainbow 0.8x, Silver 1.4x, Bronze 2.4x; MinRunMs = path / 50 s) and writes the block
-- between "-- BEGIN SET <n> REPS" / "-- END SET <n> REPS" (added before `function Sets.repId` the first time). Sets 1-3 are written by
-- gen_sets.luau in its own block; do not register those here.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local env = setmetatable({ BrickColor = roblox.BrickColor, Color3 = roblox.Color3, Vector3 = roblox.Vector3, CFrame = roblox.CFrame, Enum = roblox.Enum }, { __index = _G })
local function load(path: string): any
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local C = load("src/ReplicatedStorage/Shared/Config.luau")
local Reach = load("src/ReplicatedStorage/Shared/Reach.luau")
local n = tonumber(process.args[1])
assert(n and n >= 4 and n <= 6, "usage: register_set.luau <4..6>")
local data = load(("src/tools/maps/sets/S%d.luau"):format(n))
local rows, bad = {}, 0
for i, rep in data.reps do
	local ok, lines = Reach.validate(C, rep)
	if not ok then
		bad += 1
		print(rep.map .. " FAILS:")
		for _, l in lines do
			if string.sub(l, 1, 4) == "FAIL" then
				print("   " .. l)
			end
		end
	end
	local sc = Reach.score(C, rep)
	local nodes = Reach.nodes(rep)
	local path, last = 0, nil
	for _, h in rep.hops do
		local b = nodes[h.to]
		if b then
			local p = Vector3.new((b[1] + b[2]) / 2, b[5], (b[3] + b[4]) / 2)
			if last then
				path += (p - last).Magnitude
			end
			last = p
		end
	end
	local est = path / 21 + #rep.hops * 0.35
	assert(rep.map == ("S%dR%02d"):format(n, i), "rep " .. i .. " must be named " .. ("S%dR%02d"):format(n, i))
	table.insert(rows, ("\t{ map = %q, name = %q, difficulty = %.1f, minRunMs = %d, medals = { Rainbow = %d, Gold = %d, Silver = %d, Bronze = %d }, features = {} },"):format(
		rep.map, rep.name or rep.map, sc, math.max(4000, math.floor(path / 50 * 1000)), math.floor(est * 800), math.floor(est * 1000), math.floor(est * 1400), math.floor(est * 2400)))
	print(("%s %s score %.1f gold %.1f s"):format(rep.map, rep.name or "", sc, est))
end
if bad > 0 then
	print(("refused: %d reps fail the reach check"):format(bad))
	process.exit(1)
end
local block = ("-- BEGIN SET %d REPS (tools/level/register_set.luau)\nSets.Sets[%d].reps = {\n%s\n}\n-- END SET %d REPS"):format(n, n, table.concat(rows, "\n"), n)
local src = fs.readFile("src/ReplicatedStorage/Shared/Sets.luau")
local i0 = string.find(src, ("-- BEGIN SET %d REPS"):format(n), 1, true)
if i0 then
	local _, i1 = string.find(src, ("-- END SET %d REPS"):format(n), 1, true)
	src = string.sub(src, 1, i0 - 1) .. block .. string.sub(src, (i1 :: number) + 1)
else
	local j = string.find(src, "\nfunction Sets.repId", 1, true)
	src = string.sub(src, 1, j) .. block .. "\n" .. string.sub(src, j + 1)
end
fs.writeFile("src/ReplicatedStorage/Shared/Sets.luau", src)
print(("registered Set %d: %d reps"):format(n, #data.reps))
