--!strict
-- Progress: onboarding hint flags (HintState / HintSeen), badges, the player-list leaderboard score (lifetime XP in one
-- OrderedDataStore) and AnalyticsService events (Bananas economy, onboarding funnel, CourseFinished).
-- Config: Badges / Leaderboard / Hints (docs/ship/config-append-C.luau). Producer: require + Init(remotes) in Main.
local AnalyticsService = game:GetService("AnalyticsService")
local BadgeService = game:GetService("BadgeService")
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local SpeedrunService = require(script.Parent.SpeedrunService)
type Profile = DataService.Profile

type BadgeConfig = { Ids: { [string]: number }, AllCourses: { string }, StreakDays: number, Level: number }
type HintConfig = { HintSeenGap: number, List: { { id: string } } }
local C = Config :: any
local Badges: BadgeConfig = C.Badges
local Hints: HintConfig = C.Hints
local Board: { Store: string, Interval: number } = C.Leaderboard
assert(Badges and Hints and Board, "Config.Badges/Hints/Leaderboard missing: append docs/ship/config-append-C.luau")

local ProgressService = {}
local MEDAL_RANK: { [string]: number } = { Bronze = 1, Silver = 2, Gold = 3, Rainbow = 4 }
local F1 = Enum.AnalyticsCustomFieldKeys.CustomField01.Name
local F2 = Enum.AnalyticsCustomFieldKeys.CustomField02.Name
local F3 = Enum.AnalyticsCustomFieldKeys.CustomField03.Name

local hintIds: { [string]: boolean } = {}
for _, h in Hints.List do
	hintIds[h.id] = true
end
local lastHintAt: { [Player]: number } = {}
local awarding: { [Player]: { [string]: boolean } } = {}
local written: { [Player]: number } = {} -- last score stored on the board
local scores: { [Player]: number } = {} -- last score seen (leave fallback when the profile is already released)
local stateRemote: RemoteEvent? = nil

---------------------------------------------------------------- pure rules

local function validHint(id: any): boolean
	return type(id) == "string" and hintIds[id] == true
end

-- Lifetime XP: every completed level's cost + current xp. Mirrors DataService.grantXP (level L -> L+1 costs 100 + (L-1)*50).
local function lifetimeXp(level: number, xp: number): number
	local n = math.max(level - 1, 0)
	return math.floor(100 * n + 25 * n * (n - 1) + xp)
end

-- Badge keys this profile has earned (ids decide later whether a badge exists).
local function earned(p: Profile): { [string]: boolean }
	local best = 0
	for _, medal in p.medals do
		best = math.max(best, MEDAL_RANK[medal] or 0)
	end
	local all = #Badges.AllCourses > 0
	for _, mapId in Badges.AllCourses do
		all = all and (p.stats["fin:" .. mapId] or 0) > 0
	end
	return {
		Welcome = true,
		FirstFinish = (p.stats.finishes or 0) > 0,
		Bronze = best >= 1,
		Silver = best >= 2,
		Gold = best >= 3,
		Rainbow = best >= 4,
		AllCourses = all,
		Streak7 = p.streakDays >= Badges.StreakDays,
		Level10 = p.level >= Badges.Level,
	}
end

---------------------------------------------------------------- side effects

local function log(fn: () -> ...any)
	local ok, err = pcall(fn)
	if not ok then
		warn("[ProgressService] analytics:", err)
	end
end

-- One-time onboarding funnel: 1 Player Joined, 2 First Course Start, 3 First Finish, 4 First Medal (stats.ftue = step).
local FUNNEL = { "Player Joined", "First Course Start", "First Finish", "First Medal" }
local function funnel(player: Player, p: Profile, step: number)
	if (p.stats.ftue or 0) >= step then
		return
	end
	p.stats.ftue = step
	log(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step, FUNNEL[step])
	end)
end

local function checkBadges(player: Player, p: Profile)
	local busy = awarding[player]
	if not busy then
		return
	end
	for key, ok in earned(p) do
		local id = Badges.Ids[key]
		if ok and id and id > 0 and not p.badges[key] and not busy[key] then
			busy[key] = true
			task.spawn(function()
				local success, result = pcall(BadgeService.AwardBadgeAsync, BadgeService, player.UserId, id)
				if success then
					p.badges[key] = true -- recorded once the call went through, so it is never called again
					if result == false then
						warn(`[ProgressService] badge {key} ({id}) not awarded (disabled or not this game's?)`)
					end
				end
				busy[key] = nil -- an error (throttle / outage) retries on the next check
			end)
		end
	end
end

local store: OrderedDataStore? = nil
local function writeScore(player: Player)
	local score = scores[player]
	if game:GetService("RunService"):IsStudio() or not score or written[player] == score or not store then
		return
	end
	local s = store :: OrderedDataStore
	local ok, err = pcall(function()
		s:UpdateAsync(tostring(player.UserId), function()
			return score
		end)
	end)
	if ok then
		written[player] = score
	else
		warn("[ProgressService] board write failed:", err)
	end
end

local function refreshScore(player: Player)
	local p = DataService.Get(player)
	if p then
		scores[player] = lifetimeXp(p.level, p.xp)
	end
end

local function onJoin(player: Player)
	awarding[player] = {}
	local p = DataService.Load(player)
	if not p or player.Parent ~= Players then
		return
	end
	if p.stats.ftue == nil and (p.level > 1 or p.bananasEarned > 0) then
		p.stats.ftue = #FUNNEL -- played before onboarding existed: not a new player
	end
	funnel(player, p, 1)
	if stateRemote then
		stateRemote:FireClient(player, { seen = p.hints })
	end
	checkBadges(player, p)
	refreshScore(player)
	writeScore(player) -- default row on join, even at 0
end

local function onFinished(player: Player, mapId: string, ms: number, medal: string?, isPB: boolean, _newMedal: boolean)
	local p = DataService.Get(player)
	if not p then
		return
	end
	p.stats.finishes = (p.stats.finishes or 0) + 1
	p.stats["fin:" .. mapId] = (p.stats["fin:" .. mapId] or 0) + 1
	funnel(player, p, 3)
	if medal then
		funnel(player, p, 4)
	end
	log(function()
		AnalyticsService:LogCustomEvent(player, "CourseFinished", ms / 1000, {
			[F1] = "Map - " .. mapId,
			[F2] = "Medal - " .. (medal or "None"),
			[F3] = "PB - " .. (if isPB then "Yes" else "No"),
		})
	end)
	checkBadges(player, p)
	refreshScore(player)
end

-- EconomyService.Changed: amount > 0 = Grant(source), < 0 = Spend(reason); balance is after the change.
local SOURCE_TYPE: { [string]: string } = {
	purchase = Enum.AnalyticsEconomyTransactionType.IAP.Name,
	daily = Enum.AnalyticsEconomyTransactionType.TimedReward.Name,
}
local function onEconomy(player: Player, amount: number, why: string, balance: number)
	local gain = amount > 0
	log(function()
		AnalyticsService:LogEconomyEvent(
			player,
			if gain then Enum.AnalyticsEconomyFlowType.Source else Enum.AnalyticsEconomyFlowType.Sink,
			"Bananas",
			math.abs(amount),
			balance,
			if gain
				then SOURCE_TYPE[why] or Enum.AnalyticsEconomyTransactionType.Gameplay.Name
				else Enum.AnalyticsEconomyTransactionType.Shop.Name,
			why
		)
	end)
end

local function onHintSeen(player: Player, id: any, ...: any)
	local now = os.clock()
	if select("#", ...) ~= 0 or not validHint(id) or now - (lastHintAt[player] or -math.huge) < Hints.HintSeenGap then
		return
	end
	lastHintAt[player] = now
	local p = DataService.Get(player)
	if not p then
		return
	end
	p.hints[id] = true
	-- The reset hint is sent at a run start: server-checked gateway for funnel step 2.
	if id == "reset" and SpeedrunService.IsRunning(player) then
		funnel(player, p, 2)
	end
end

function ProgressService.Init(remotes: Folder)
	if stateRemote then
		return
	end
	local state = Instance.new("RemoteEvent")
	state.Name = "HintState"
	state.Parent = remotes
	local seen = Instance.new("RemoteEvent")
	seen.Name = "HintSeen"
	seen.Parent = remotes
	stateRemote = state
	local ok, result = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, Board.Store)
	if ok then
		store = result
	else
		warn("[ProgressService] no board store:", result)
	end

	seen.OnServerEvent:Connect(onHintSeen)
	SpeedrunService.Finished:Connect(onFinished)
	assert(EconomyService.Changed, "EconomyService.Changed missing")
	EconomyService.Changed:Connect(onEconomy)
	Players.PlayerAdded:Connect(onJoin)
	for _, player in Players:GetPlayers() do
		task.spawn(onJoin, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		refreshScore(player) -- the profile may already be released (Studio); then the last seen score is written
		writeScore(player)
		lastHintAt[player], awarding[player], written[player], scores[player] = nil, nil, nil, nil
	end)
	task.spawn(function()
		while true do
			task.wait(Board.Interval)
			for _, player in Players:GetPlayers() do
				refreshScore(player)
				local p = DataService.Get(player)
				if p then
					checkBadges(player, p) -- streak / level reached outside a finish
				end
				task.spawn(writeScore, player)
			end
		end
	end)
end

function ProgressService._selfTest()
	local seenIds: { [string]: boolean } = {}
	for _, h in Hints.List do
		assert(validHint(h.id) and not seenIds[h.id], "hint ids valid and unique: " .. h.id)
		seenIds[h.id] = true
	end
	assert(not validHint("nope") and not validHint(5) and not validHint(nil), "unknown hint ids rejected")

	local p = { medals = {}, stats = {}, level = 1, streakDays = 1 } :: any
	local e = earned(p)
	assert(e.Welcome and not e.FirstFinish and not e.Bronze and not e.Streak7 and not e.Level10 and not e.AllCourses, "fresh")
	p.medals.Course_1 = "Silver"
	p.stats.finishes = 1
	p.stats["fin:" .. Badges.AllCourses[1]] = 1
	p.level = Badges.Level - 1
	p.streakDays = Badges.StreakDays
	e = earned(p)
	assert(e.FirstFinish and e.Bronze and e.Silver and not e.Gold and not e.Rainbow, "medal ladder")
	assert(e.Streak7 and not e.Level10, "streak / level thresholds")
	assert(#Badges.AllCourses < 2 or not e.AllCourses, "all courses needs every course")
	for _, mapId in Badges.AllCourses do
		p.stats["fin:" .. mapId] = 1
		assert(Config.Medals[mapId], "AllCourses map has medals: " .. mapId)
	end
	p.level = Badges.Level
	p.medals.Hub = "Rainbow"
	e = earned(p)
	assert(e.AllCourses and e.Level10 and e.Rainbow, "all earned")
	for key in Badges.Ids do
		assert(e[key] ~= nil, "badge id without a rule: " .. key)
	end
	for key in e do
		assert(Badges.Ids[key] ~= nil, "badge rule without a Config id slot: " .. key)
	end

	-- lifetime XP matches stepping the level curve
	local total, level, cost = 0, 1, 100
	for _ = 1, 12 do
		total += cost
		level += 1
		cost += 50
	end
	assert(lifetimeXp(level, 37) == total + 37 and lifetimeXp(1, 0) == 0, "lifetime XP")
end

return ProgressService
