-- Offline level check (Level tools): validates section TABLES against the LIVE Config before anything is built in Studio.
--   lune run tools/level/check.luau src/tools/maps/lanternrooftops
--   lune run tools/level/check.luau src/tools/maps/lanternrooftops/SectionA.luau
-- Runs Reach._selfTest first (known Kite Run hops), then Reach.validate on every file that returns a table. Exit code 1 on any FAIL.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local process = require("@lune/process")

local env = setmetatable({ BrickColor = roblox.BrickColor, Color3 = roblox.Color3, Vector3 = roblox.Vector3, CFrame = roblox.CFrame, Enum = roblox.Enum }, { __index = _G })
local function load(path: string): any
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local Config = load("src/ReplicatedStorage/Shared/Config.luau")
local Reach = load("src/ReplicatedStorage/Shared/Reach.luau")
print("[Reach] self-test: " .. Reach._selfTest(Config))

local files = {}
for _, arg in process.args do
	if fs.isDir(arg) then
		for _, f in fs.readDir(arg) do
			if string.sub(f, -5) == ".luau" then
				table.insert(files, arg .. "/" .. f)
			end
		end
	else
		table.insert(files, arg)
	end
end
table.sort(files)
local allOk = true
for _, f in files do
	local ok, data = pcall(load, f)
	if not ok then
		print("FAIL " .. f .. ": " .. tostring(data))
		allOk = false
	elseif type(data) ~= "table" then
		print("skip " .. f .. " (a script, not a section table)")
	elseif data.reps then -- a SET file: { set, reps = { rep tables } }
		for _, rep in data.reps do
			local pass, lines = Reach.validate(Config, rep)
			print(("== %s %s: %s, score %.1f"):format(tostring(rep.map), tostring(rep.name), if pass then "PASS" else "FAIL", Reach.score(Config, rep)))
			if not pass then
				for _, l in lines do
					if string.sub(l, 1, 4) == "FAIL" then
						print("   " .. l)
					end
				end
			end
			allOk = allOk and pass
		end
	else
		local pass, lines = Reach.validate(Config, data)
		print(table.concat(lines, "\n"))
		allOk = allOk and pass
	end
end
print(if allOk then "ALL PASS" else "SOME HOPS FAIL")
process.exit(if allOk then 0 else 1)
