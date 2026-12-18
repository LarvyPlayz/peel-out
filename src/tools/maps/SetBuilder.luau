-- Builds the REP maps of one SET from its generated data (src/tools/maps/sets/S<n>.luau, made by tools/level/gen_sets.luau):
-- each rep = its own course map "S<n>R<rr>" (Start + Bananas: SpeedrunService times it, PBs / medals / boards per rep) built by
-- LevelBuilder on a CourseKit context, validated again by Shared/Reach. Run in Studio Edit, re-runnable, one set per call:
--   return loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/tools/maps/SetBuilder.luau?t=" .. os.clock()))(1)
-- Reps float in the sky in rows (rep r of set s at world (12000 + 300 (r - 1), 200, 12000 + 900 (s - 1)), running north); a fall
-- resets the rep (HUD: below Start - 70), like a real hard stage. A soft cloud sea far below each row is decor.
local setNo = ... or 1
local Http = game:GetService("HttpService")
local base = "http://127.0.0.1:34873/"
local function fetch(path: string): any
	return assert(loadstring(Http:GetAsync(base .. path .. "?t=" .. os.clock()), "=" .. path))()
end
local Kit = fetch("tools/maps/Kit.luau")
local FK = fetch("tools/maps/FeatureKit.luau")(Kit)
local CourseKit = fetch("tools/maps/CourseKit.luau")
local LevelBuilder = fetch("tools/maps/LevelBuilder.luau")
local Reach = fetch("ReplicatedStorage/Shared/Reach.luau")
local Config = require(game:GetService("ReplicatedStorage").Shared.Config:Clone())
local Biomes = fetch("tools/maps/Biomes.luau") -- Fable's biome bible twin (docs/art-revamp2/biomes.md): palettes + presets per set
local data = fetch(("tools/maps/sets/S%d.luau"):format(setNo))
if setNo >= 4 and setNo <= 6 then
	assert(data.set == setNo and data.map)
	if setNo == 5 then data.name = "Aurora Rift" end
	local summary = fetch("tools/maps/" .. data.map .. ".luau")(data, Kit, FK, CourseKit, LevelBuilder, Reach, Config, Biomes)
	game:GetService("ChangeHistoryService"):SetWaypoint("Build " .. data.map)
	return summary
end

local out, totalParts, fails = {}, 0, 0
for _, rep in data.reps do
	local o = rep.origin
	local before = Kit.count
	local biomeKey = rep.biome or Biomes.Order[rep.set] or "Peelhaven"
	local biome = Biomes[biomeKey]
	local ctx = CourseKit(Kit, Config, FK, { name = rep.map, display = ("%d-%d %s"):format(rep.set, rep.rep, rep.name), origin = Vector3.new(o[1], o[2], o[3]),
		pierDepth = 30, attrs = { SetRep = true, Set = rep.set, Rep = rep.rep, Difficulty = rep.difficulty, Biome = biomeKey } })
	ctx.map:SetAttribute("LightingPreset", biome.preset) -- WorldFX applies it in the rep (InCourse); unknown presets fall back until Fable adds them
	local ok, lines = Reach.validate(Config, rep)
	if not ok then
		fails += 1
		for _, l in lines do
			if string.sub(l, 1, 4) == "FAIL" then
				warn(rep.map .. " " .. l)
			end
		end
	end
	local made, problems = LevelBuilder(ctx, rep)
	for _, p in problems do
		warn(rep.map .. ": " .. p)
	end
	-- the biome's palette on the structure until the biome dresser lands (features keep the frozen gameplay colour code)
	for _, d in ctx.map:GetDescendants() do
		if d:IsA("BasePart") then
			local role = if d:GetAttribute("Dress") == "Deck" then "Deck" elseif d:GetAttribute("Dress") == "House" then "Block"
				elseif d.Name == "Pier" then "Pier" else nil
			local st = role and biome.roles[role]
			if st then
				d.Material, d.MaterialVariant, d.Color = st.base, st.variant, st.color
				d:SetAttribute("Role", role)
			end
		end
	end
	assert(ctx.map:FindFirstChild("Start"), rep.map .. " has no Start")
	assert(#ctx.M.Bananas:GetChildren() > 0, rep.map .. " has no bananas")
	ctx.map.Parent = ctx.maps
	totalParts += Kit.count - before
	table.insert(out, ("%s %d entries"):format(rep.map, made))
	task.wait()
end
-- the district's cloud sea under the row (decor)
local maps = workspace:FindFirstChild("Maps") :: Instance
local seaName = ("SetSky%d"):format(setNo)
local old = maps:FindFirstChild(seaName)
if old then
	old:Destroy()
end
local sky = Instance.new("Model")
sky.Name = seaName
Kit.cloudSea(Vector3.new(12000 + 9.5 * 300, 120, 12000 + (setNo - 1) * 900 - 250), 40, 1700, 70, setNo * 31, sky)
sky.Parent = maps
game:GetService("ChangeHistoryService"):SetWaypoint(("Build Set %d"):format(setNo))
return ("Set %d: %d reps built, %d parts, %d failing the reach check\n%s"):format(setNo, #data.reps, totalParts, fails, table.concat(out, ", "))
