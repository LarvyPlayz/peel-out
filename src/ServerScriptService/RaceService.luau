--!strict
-- Racing a world: the clock, alone (time attack) or against somebody in the server (duel: first to Config.Duel.Target bunches).
-- Remote "Race" C->S: ("solo", worldId) | ("quit") | ("challenge", userId, worldId) | ("accept") | ("decline") | ("quick", worldId).
-- S->C { kind = "invite", from, name, world } | { kind = "waiting" } | { kind = "go", world, foe, foeName, at, target } |
-- { kind = "score", me, foe } | { kind = "over", won, foeName, reward, foe, world } | { kind = "info", text }.
-- Player attributes: Racing (bunches are back, nothing cuts away, the clock may run), DuelFoe (userId), RaceHold (server time of GO),
-- DuelStreak (wins in a row this visit; leaving ends it, so nobody saves one by pulling the plug). Titles.client shows it, RewardService pays it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config) :: any
local DataService = require(script.Parent.DataService) :: any
local EconomyService = require(script.Parent.EconomyService) :: any
local SpeedrunService = require(script.Parent.SpeedrunService) :: any
local C = Config.Duel

type Duel = { players: { Player }, world: string, score: { [Player]: number }, live: boolean, over: boolean }
local RaceService = {}
local remote: RemoteEvent
local duels: { [Player]: Duel } = {}
local invites: { [Player]: { from: Player, world: string, at: number } } = {}
local waiting: { player: Player, world: string }? = nil
local lastAsk: { [Player]: number } = {}

local function other(d: Duel, p: Player): Player return if d.players[1] == p then d.players[2] else d.players[1] end
local function busy(p: Player): boolean return duels[p] ~= nil or p:GetAttribute("InRound") == true or not (p.Character and p.Character:FindFirstChild("HumanoidRootPart")) end

local function clear(p: Player)
	p:SetAttribute("Racing", nil)
	p:SetAttribute("DuelFoe", nil)
	p:SetAttribute("RaceHold", nil)
end

local function over(d: Duel, winner: Player?)
	if d.over then return end
	d.over = true
	for _, p in d.players do
		duels[p] = nil
		if p.Parent then
			SpeedrunService.Cancel(p, "duel")
			clear(p)
			local won = p == winner
			local reward = EconomyService.Grant(p, if won then C.Win else C.Lose, "finish")
			local profile = DataService.Get(p)
			if profile and won then profile.stats.duelWins = (profile.stats.duelWins or 0) + 1 end
			if winner and d.live then p:SetAttribute("DuelStreak", if won then ((p:GetAttribute("DuelStreak") :: number?) or 0) + 1 else nil) end -- a tie, or one that never started, changes nothing
			local foe = other(d, p)
			remote:FireClient(p, { kind = "over", won = won, foe = foe.UserId, foeName = foe.DisplayName, reward = reward, world = d.world, wins = profile and profile.stats.duelWins or 0 })
		end
	end
end

local function start(a: Player, b: Player, world: string)
	if busy(a) or busy(b) then return end
	local pad = SpeedrunService.StartPart(world)
	if not pad then return end
	local d: Duel = { players = { a, b }, world = world, score = { [a] = 0, [b] = 0 }, live = false, over = false }
	local at = workspace:GetServerTimeNow() + C.Countdown
	local facing = pad:GetAttribute("Facing")
	local side = if typeof(facing) == "Vector3" then facing:Cross(Vector3.yAxis).Unit else Vector3.xAxis
	for i, p in d.players do
		duels[p], invites[p] = d, nil
		SpeedrunService.Cancel(p, "reset")
		p:SetAttribute("DuelFoe", other(d, p).UserId)
		p:SetAttribute("RaceHold", at)
		p:SetAttribute("Racing", true)
		p:SetAttribute("InCourse", world)
		SpeedrunService.Teleport(p, pad.Position + side * (if i == 1 then -4 else 4))
		remote:FireClient(p, { kind = "go", world = world, foe = other(d, p).UserId, foeName = other(d, p).DisplayName, at = at, target = C.Target })
	end
	task.delay(C.Countdown, function()
		if d.over then return end
		d.live = true
		for _, p in d.players do SpeedrunService.Begin(p, world) end
	end)
	task.delay(C.Countdown + C.TimeLimit, function() -- nobody got there: whoever has more
		if d.over then return end
		local sa, sb = d.score[a], d.score[b]
		over(d, if sa > sb then a elseif sb > sa then b else nil)
	end)
end

-- a world both may enter; the one that was asked for if possible
local function common(a: Player, b: Player, want: string): string
	if SpeedrunService.Destination(a, want) and SpeedrunService.Destination(b, want) then return want end
	return Config.Worlds[1].id
end

local act: { [string]: (Player, any, any) -> () } = {}
function act.solo(p, world)
	if busy(p) or type(world) ~= "string" then return end
	local pad = SpeedrunService.Destination(p, world)
	if not pad then return end
	SpeedrunService.Cancel(p, "reset")
	p:SetAttribute("Racing", true)
	p:SetAttribute("InCourse", world)
	SpeedrunService.Teleport(p, pad.Position)
end
function act.quit(p)
	local d = duels[p]
	if d then over(d, other(d, p)) return end
	if waiting and waiting.player == p then waiting = nil end
	SpeedrunService.Cancel(p, "reset")
	clear(p)
end
function act.challenge(p, userId, world)
	local foe = type(userId) == "number" and Players:GetPlayerByUserId(userId) or nil
	if not foe or foe == p or type(world) ~= "string" or busy(p) then return end
	if busy(foe) then
		remote:FireClient(p, { kind = "info", text = foe.DisplayName .. " is busy right now" })
		return
	end
	local mine = invites[p]
	if mine and mine.from == foe and os.clock() - mine.at < C.InviteTime then -- you both asked: that is a yes
		start(foe, p, common(foe, p, mine.world))
		return
	end
	local w = common(p, foe, world)
	invites[foe] = { from = p, world = w, at = os.clock() }
	remote:FireClient(foe, { kind = "invite", from = p.UserId, name = p.DisplayName, world = w })
	remote:FireClient(p, { kind = "info", text = "Challenge sent to " .. foe.DisplayName })
end
function act.accept(p)
	local i = invites[p]
	invites[p] = nil
	if i and os.clock() - i.at < C.InviteTime and i.from.Parent then start(i.from, p, i.world) end
end
function act.decline(p)
	local i = invites[p]
	invites[p] = nil
	if i and i.from.Parent then remote:FireClient(i.from, { kind = "info", text = p.DisplayName .. " said no. Scared." }) end
end
function act.quick(p, world)
	if busy(p) then return end
	local w = waiting
	if w and w.player ~= p and w.player.Parent and not busy(w.player) then
		waiting = nil
		start(w.player, p, common(w.player, p, w.world))
	else
		waiting = { player = p, world = if type(world) == "string" then world else Config.Worlds[1].id }
		remote:FireClient(p, { kind = "waiting" })
	end
end

function RaceService.Init(remotes: Folder)
	remote = Instance.new("RemoteEvent")
	remote.Name, remote.Parent = "Race", remotes
	remote.OnServerEvent:Connect(function(p, action: any, x: any, y: any)
		local f = if type(action) == "string" then act[action] else nil
		if not f or os.clock() - (lastAsk[p] or 0) < 0.25 then return end
		lastAsk[p] = os.clock()
		f(p, x, y)
	end)
	SpeedrunService.Collected:Connect(function(p: Player, _world: string, count: number)
		local d = duels[p]
		if not d or d.over then return end
		d.score[p] = count
		for _, q in d.players do remote:FireClient(q, { kind = "score", me = d.score[q], foe = d.score[other(d, q)] }) end
		if count >= C.Target then over(d, p) end
	end)
	Players.PlayerRemoving:Connect(function(p)
		local d = duels[p]
		if d then over(d, other(d, p)) end
		if waiting and waiting.player == p then waiting = nil end
		invites[p], lastAsk[p] = nil, nil
	end)
	local function watch(p: Player)
		p.CharacterAdded:Connect(function() -- died or reset: out of the race
			local d = duels[p]
			if d then over(d, other(d, p)) end
			clear(p)
		end)
		-- left for another world by a portal or the map
		p:GetAttributeChangedSignal("InCourse"):Connect(function()
			local d = duels[p]
			if d and p:GetAttribute("InCourse") ~= d.world then over(d, other(d, p)) end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do watch(p) end
end

return RaceService
