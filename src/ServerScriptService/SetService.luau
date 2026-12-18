--!strict
-- SETS and REPS backend (docs/ship/builder-sets.md, contract: Shared/Sets.luau).
-- SetsState S->C: { sets = { [setIndex] = { unlocked, beaten, totalMs?, finaleDone, finaleName?, reps = { [repIndex] =
--   { unlocked, pbMs?, medal? } } } } } in Sets.Sets order (static data - names, colours, blurbs - the client reads from Sets).
-- GoToRep C->S (repId): same travel as MenuService's GoToCourse, after the unlock rules pass.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Sets = require(ReplicatedStorage.Shared.Sets)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local SpeedrunService = require(script.Parent.SpeedrunService)

type Lookup = (mapId: string) -> (number?, string?) -- PB ms, best medal

local MEDAL_RANK: { [string]: number } = { Bronze = 1, Silver = 2, Gold = 3, Rainbow = 4 }
local GO_COOLDOWN = 0.5 -- s between GoToRep calls per player

local SetService = {}
local stateRemote: RemoteEvent? = nil
local lastGo: { [Player]: number } = {}
local index = Sets.index()

-- Pure unlock rules (Sets.luau contract). Returns per set: unlocked, beaten count, finale done, rep unlocks.
function SetService.Compute(sets: { Sets.Set }, lookup: Lookup): { { unlocked: boolean, beaten: number, finaleDone: boolean, reps: { boolean } } }
	local out = {}
	for i, s in sets do
		local finaleDone = false
		if s.finale then
			local pb, medal = lookup(s.finale)
			finaleDone = pb ~= nil and (MEDAL_RANK[medal or ""] or 0) >= (MEDAL_RANK[s.finaleMedal or ""] or 0)
		end
		local beaten = 0
		for _, r in s.reps do
			beaten += if lookup(r.map) ~= nil then 1 else 0
		end
		out[i] = { beaten = beaten, finaleDone = finaleDone, unlocked = false, reps = {} }
	end
	for i, s in sets do
		local prev = out[i - 1]
		local prevSet = sets[i - 1]
		-- min(): a set generated with fewer reps than unlockReps can still be cleared by beating all of them
		out[i].unlocked = i == 1
			or prev.finaleDone
			or (#prevSet.reps > 0 and prev.beaten >= math.min(prevSet.unlockReps, #prevSet.reps))
		for j, r in s.reps do
			out[i].reps[j] = out[i].unlocked and (j == 1 or lookup(s.reps[j - 1].map) ~= nil)
		end
	end
	return out
end

local function lookupFor(player: Player): Lookup
	local profile = DataService.Get(player)
	return function(mapId: string)
		return DataService.GetPB(player, mapId), profile and profile.medals[mapId]
	end
end

local function displayName(mapId: string): string
	local names = ((Config :: any).Menu or {}).Names or {}
	local maps = workspace:FindFirstChild("Maps")
	local m = maps and maps:FindFirstChild(mapId)
	local attr = m and m:GetAttribute("DisplayName")
	return names[mapId] or (if type(attr) == "string" then attr else (string.gsub(mapId, "_", " ")))
end

function SetService.State(player: Player): any
	local lookup = lookupFor(player)
	local computed = SetService.Compute(Sets.Sets, lookup)
	local out = {}
	for i, s in Sets.Sets do
		local c = computed[i]
		-- A connected set has one course PB. Leave its card pending until the
		-- map has actually been built, including after a source-only sync.
		local connected = #s.reps == 0 and s.finale and SpeedrunService.StartPart(s.finale) ~= nil
		local reps, total = {}, 0
		for j, r in s.reps do
			local pb, medal = lookup(r.map)
			total += pb or 0
			reps[j] = { unlocked = c.reps[j], pbMs = pb, medal = medal }
		end
		out[i] = {
			setMap = if connected then s.finale else nil,
			mapPB = if connected then DataService.GetPB(player, s.finale :: string) else nil,
			unlocked = c.unlocked,
			beaten = c.beaten,
			totalMs = if #s.reps > 0 and c.beaten == #s.reps then total else nil,
			finaleDone = c.finaleDone,
			finaleName = if s.finale then displayName(s.finale) else nil,
			reps = reps,
		}
	end
	return { sets = out }
end

function SetService.Refresh(player: Player)
	if stateRemote and DataService.Get(player) then
		stateRemote:FireClient(player, SetService.State(player))
	end
end

-- True if the player may run this rep now (known rep, set + rep unlocked).
function SetService.CanRun(player: Player, repId: string): boolean
	for i, set in Sets.Sets do
		if #set.reps == 0 and set.finale == repId then
			return SetService.Compute(Sets.Sets, lookupFor(player))[i].unlocked
		end
	end
	local at = index[repId]
	if not at then
		return false
	end
	local c = SetService.Compute(Sets.Sets, lookupFor(player))
	return c[at.set].reps[at.rep] == true
end

local function onJoin(player: Player)
	local deadline = os.clock() + (((Config :: any).Menu or {}).JoinTimeout or 30)
	while player.Parent == Players and not DataService.Get(player) and os.clock() < deadline do
		task.wait(0.25)
	end
	if player.Parent == Players then
		SetService.Refresh(player)
	end
end

function SetService.Init(remotes: Folder)
	SpeedrunService.SetAccessCheck(SetService.CanRun)
	local state = Instance.new("RemoteEvent")
	state.Name = "SetsState"
	state.Parent = remotes
	stateRemote = state
	local lastRefresh: {[Player]: number} = {}
	state.OnServerEvent:Connect(function(player)
		local now = os.clock()
		if now - (lastRefresh[player] or -math.huge) < 1 then return end
		lastRefresh[player] = now
		SetService.Refresh(player)
	end)
	local go = Instance.new("RemoteEvent")
	go.Name = "GoToRep"
	go.Parent = remotes

	go.OnServerEvent:Connect(function(player, repId)
		local t = os.clock()
		if typeof(repId) ~= "string" or t - (lastGo[player] or -math.huge) < GO_COOLDOWN then
			return
		end
		lastGo[player] = t
		-- InRound: a chased Tag player cannot escape the round through the menu (same as GoToCourse)
		local start = SpeedrunService.StartPart(repId)
		if not (start and player.Character) or player:GetAttribute("InRound") == true or not SetService.CanRun(player, repId) then
			return
		end
		SpeedrunService.Cancel(player, "reset")
		player:SetAttribute("InCourse", repId) -- reps are courses (Config merges them into CourseMaps)
		SpeedrunService.Teleport(player, start.Position)
		go:FireClient(player, repId)
	end)

	SpeedrunService.Finished:Connect(function(player: Player, mapId: string, _ms: number, medal: string?)
		local at = index[mapId]
		if at then
			EconomyService.Track(player, "rep_finished", 1, { mapId = mapId, medal = medal })
			if at.rep == #Sets.Sets[at.set].reps then
				EconomyService.Track(player, "set_finished", 1) -- the last rep only unlocks after every rep before it
			end
		end
		SetService.Refresh(player)
	end)
	Players.PlayerAdded:Connect(onJoin)
	for _, p in Players:GetPlayers() do
		task.spawn(onJoin, p)
	end
	Players.PlayerRemoving:Connect(function(p)
		lastGo[p], lastRefresh[p] = nil, nil
	end)
end

function SetService._selfTest()
	local function rep(map: string): Sets.Rep
		return { map = map, name = map, difficulty = 1, medals = {}, minRunMs = 1000, features = {} }
	end
	local function set(id: number, n: number, finale: string?, finaleMedal: string?): Sets.Set
		local reps = {}
		for r = 1, n do
			table.insert(reps, rep(Sets.repId(id, r)))
		end
		return { id = id, name = "", district = "", biome = "", blurb = "", color = "FFFFFF", unlockReps = 3, finale = finale,
			finaleMedal = finaleMedal, introduces = {}, reps = reps }
	end
	local sets = { set(1, 4, "F1"), set(2, 4, "F2", "Silver"), set(3, 2), set(4, 2) }
	local function with(pbs: { [string]: string | boolean }): Lookup
		return function(mapId: string)
			local v = pbs[mapId]
			return if v then 1000 else nil, if type(v) == "string" then v else nil
		end
	end
	local c = SetService.Compute(sets, with({}))
	assert(c[1].unlocked and not c[2].unlocked and c[1].reps[1] and not c[1].reps[2], "fresh: only S1 rep 1")
	c = SetService.Compute(sets, with({ S1R01 = true, S1R02 = true }))
	assert(c[1].reps[3] and not c[1].reps[4] and c[1].beaten == 2 and not c[2].unlocked, "chain: rep r needs a PB on r-1")
	c = SetService.Compute(sets, with({ S1R01 = true, S1R02 = true, S1R03 = true }))
	assert(c[2].unlocked and c[2].reps[1] and not c[2].reps[2], "unlockReps of the previous set opens the next")
	c = SetService.Compute(sets, with({ F1 = true }))
	assert(c[2].unlocked and c[1].finaleDone, "any finale finish opens the next set")
	c = SetService.Compute(sets, with({ F2 = "Bronze" }))
	assert(not c[3].unlocked and not c[2].finaleDone, "finaleMedal: Bronze is below Silver")
	c = SetService.Compute(sets, with({ F2 = "Gold" }))
	assert(c[3].unlocked and c[3].reps[1], "finaleMedal: Gold meets Silver")
	c = SetService.Compute(sets, with({ S3R01 = true, S3R02 = true }))
	assert(not c[3].unlocked and not c[3].reps[2] and c[4].unlocked, "locked set: no rep unlocks; a short set clears with all its reps")
	assert(not SetService.Compute({ set(1, 0), set(2, 1) }, with({}))[2].unlocked, "an empty set never opens the next by reps")
	return "unlock rules"
end

return SetService
