--!strict
local Players = game:GetService("Players")
local DataService = require(script.Parent.DataService)
type Profile = DataService.Profile
type Quest = DataService.Quest
type Meta = { [string]: any }
type Filter = { mapId: string?, medal: string?, mode: string? }
type Template = {
	id: string,
	description: string,
	event: string,
	target: number,
	reward: number,
	passXp: number,
	filter: Filter?,
}
type CalendarReward = { bananas: number, item: string? }

local EconomyService = {}
-- Fired after every Grant / Spend that moved bananas: (player, amount (+ grant, - spend), source or reason, balance after).
local changedEvent = Instance.new("BindableEvent")
EconomyService.Changed = changedEvent.Event
local daySeconds = 86400
local medalRank: { [string]: number } = { Bronze = 1, Silver = 2, Gold = 3, Rainbow = 4 }
local calendarRewards: { CalendarReward } = {
	{ bananas = 50 },
	{ bananas = 75 },
	{ bananas = 100 },
	{ bananas = 150 },
	{ bananas = 200 },
	{ bananas = 300 },
	{ bananas = 500, item = "hat_daystar" },
}
local stateRemote: RemoteEvent? = nil
local multiplierProvider: ((Player) -> number)? = nil
local templates: { [string]: Template } = {}
local carries: { [Player]: number } = {}

local function quest(
	id: string,
	description: string,
	event: string,
	target: number,
	reward: number,
	passXp: number,
	filter: Filter?
): Template
	local template: Template = {
		id = id,
		description = description,
		event = event,
		target = target,
		reward = reward,
		passXp = passXp,
		filter = filter,
	}
	templates[id] = template
	return template
end

local dailies = {
	quest("collect_20", "Collect 20 bananas", "banana_collected", 20, 40, 20),
	quest("collect_40", "Collect 40 bananas", "banana_collected", 40, 65, 30),
	quest("course_2_runs", "Finish 2 course runs", "course_finished", 2, 60, 30),
	quest("course_1", "Clear any world", "course_finished", 1, 60, 30),
	quest("course_silver", "Earn Silver or better in a world", "course_finished", 1, 80, 40, { medal = "Silver" }),
	quest("course_gold", "Earn Gold or better on a course", "course_finished", 1, 100, 50, { medal = "Gold" }),
	quest("golden_3", "Find 3 golden bananas", "golden_found", 3, 60, 30), -- GoldenService
	quest("rep_5", "Finish 5 reps", "rep_finished", 5, 60, 30), -- SetService
	quest("rep_gold", "Earn Gold or better on a rep", "rep_finished", 1, 90, 45, { medal = "Gold" }), -- SetService
	quest("spin_pops", "Pop 8 enemies with a tail spin", "spin_pop", 8, 60, 30), -- BunchService, like the next two
	quest("rang_stuns", "Hit 6 enemies with the Bananarang", "rang_stun", 6, 60, 30),
	quest("unhurt", "Clear a world without getting hit", "world_unhurt", 1, 110, 55),
	-- Egg quests return in Sprint 2 with hatching (nothing emits egg_hatched yet).
}
local weeklies = {
	quest("week_collect", "Collect 250 bananas", "banana_collected", 250, 300, 150),
	quest("week_course", "Finish 12 course runs", "course_finished", 12, 300, 150),
	quest(
		"week_silver",
		"Earn Silver or better on 5 course runs",
		"course_finished",
		5,
		300,
		150,
		{ medal = "Silver" }
	),
	quest("week_set", "Finish a whole set", "set_finished", 1, 300, 150), -- SetService: the last rep of any set
}

-- Partial shuffle: returns `count` quests and the templates that were not drawn.
local function draw(pool: { Template }, count: number, random: Random): ({ Quest }, { Template })
	local choices = table.clone(pool)
	local list: { Quest } = {}
	for i = 1, count do
		local pick = random:NextInteger(i, #choices)
		local t = choices[pick]
		choices[pick] = choices[i]
		choices[i] = t
		table.insert(list, {
			id = t.id,
			description = t.description,
			target = t.target,
			reward = t.reward,
			passXp = t.passXp,
			progress = 0,
			claimed = false,
			done = false,
		})
	end
	return list, { table.unpack(choices, count + 1) }
end

local function roll(pool: { Template }, count: number, seed: number): { Quest }
	return (draw(pool, count, Random.new(seed)))
end

-- Tag quests need other players; a solo server must still be able to finish at least 2 of 3 dailies.
local function isSolo(t: Template): boolean
	return string.sub(t.event, 1, 4) ~= "tag_"
end

local function rollDailies(seed: number): { Quest }
	local random = Random.new(seed)
	local solo, social = {}, {}
	for _, t in dailies do
		table.insert(if isSolo(t) then solo else social, t)
	end
	local list, leftover = draw(solo, 2, random)
	table.move(social, 1, #social, #leftover + 1, leftover)
	table.insert(list, (draw(leftover, 1, random))[1])
	return list
end

-- A stored list that mentions a removed template could never be finished: reroll it.
local function stale(list: { Quest }): boolean
	for _, entry in list do
		if not templates[entry.id] then
			return true
		end
	end
	return false
end

local function refreshQuests(profile: Profile, userId: number, day: number): boolean
	local changed = false
	if profile.quests.day ~= day or stale(profile.quests.list) then
		profile.quests = { day = day, list = rollDailies(userId + day) }
		changed = true
	end
	local week = math.floor(day / 7)
	if profile.weekly.week ~= week or stale(profile.weekly.list) then
		profile.weekly = { week = week, list = roll(weeklies, 1, userId + week) }
		changed = true
	end
	return changed
end

-- Index identifies today's reward, including after it has been claimed.
local function calendarDay(index: number, lastDay: number, day: number): (number, boolean)
	if lastDay >= day then
		return index, false
	end
	if lastDay == day - 1 then
		return index % #calendarRewards + 1, true
	end
	return 1, true
end

local function today(): number
	return math.floor(os.time() / daySeconds)
end

local function push(player: Player, profile: Profile, day: number)
	if not stateRemote then
		return
	end
	local index, canClaim = calendarDay(profile.calendar.streakIndex, profile.calendar.lastClaimDay, day)
	stateRemote:FireClient(player, {
		bananas = profile.bananas,
		bananasEarned = profile.bananasEarned,
		quests = profile.quests.list,
		weekly = profile.weekly.list,
		calendar = { index = index, canClaim = canClaim, rewards = calendarRewards },
	})
end

local function acceptsMultiplier(source: string): boolean
	return source ~= "purchase" and source ~= "quest" and source ~= "daily"
end

-- Pays the whole part of base × multiplier + carry and returns the fraction to keep (P1-14: 1 × 1.2 must not floor to 1 forever).
local function grantAmount(base: number, multiplier: number, carry: number): (number, number)
	local value = base * multiplier + carry
	if not (value > 0 and value < math.huge) then
		return 0, 0
	end
	local whole = math.floor(value + 1e-9) -- 1e-9 absorbs float drift (5 × 1.2 must pay 6)
	return whole, math.max(0, value - whole)
end

function EconomyService.SetMultiplierProvider(fn: (Player) -> number)
	assert(type(fn) == "function", "Expected a multiplier provider")
	multiplierProvider = fn
end

local function multiplierFor(player: Player, source: string): number
	local provider = multiplierProvider
	if not provider or not acceptsMultiplier(source) then
		return 1
	end
	-- A provider should only read cached state. Keep Grant synchronous even if one yields.
	local thread = coroutine.create(provider)
	local ok, value = coroutine.resume(thread, player)
	if coroutine.status(thread) ~= "dead" then
		task.cancel(thread)
		warn("[EconomyService] Multiplier provider yielded")
	elseif not ok then
		warn("[EconomyService] Multiplier provider failed", value)
	elseif type(value) == "number" and value >= 1 and value < math.huge then
		return value
	end
	return 1
end

function EconomyService.Grant(player: Player, base: number, source: string): number
	local profile = DataService.Get(player)
	if not profile or type(base) ~= "number" or not (base > 0 and base < math.huge) then
		return 0
	end
	local granted, carry = grantAmount(base, multiplierFor(player, source), carries[player] or 0)
	carries[player] = carry
	if granted > 0 then
		local day = today()
		refreshQuests(profile, player.UserId, day)
		DataService.AddBananas(player, granted)
		push(player, profile, day)
		changedEvent:Fire(player, granted, source, profile.bananas)
	end
	return granted
end

-- Bananas a confirmed purchase save already put in the profile: refresh the client and fire Changed (analytics).
function EconomyService.Announce(player: Player, amount: number, source: string)
	local profile = DataService.Get(player)
	if profile and amount > 0 then
		push(player, profile, today())
		changedEvent:Fire(player, amount, source, profile.bananas)
	end
end

function EconomyService.Spend(player: Player, cost: number, reason: string): boolean
	local profile = DataService.Get(player)
	if not profile or not DataService.SpendBananas(player, cost) then
		return false
	end
	local day = today()
	refreshQuests(profile, player.UserId, day)
	push(player, profile, day)
	changedEvent:Fire(player, -cost, reason, profile.bananas)
	return true
end

local function matches(filter: Filter?, meta: Meta?): boolean
	if not filter then
		return true
	end
	if not meta then
		return false
	end
	if filter.mode and meta.mode ~= filter.mode then
		return false
	end
	if filter.mapId and meta.mapId ~= filter.mapId then
		return false
	end
	return not filter.medal or (medalRank[meta.medal] or 0) >= medalRank[filter.medal]
end

local function advance(list: { Quest }, event: string, amount: number, meta: Meta?): boolean
	local changed = false
	for _, entry in list do
		local t = templates[entry.id]
		if not entry.done and t and event == t.event and matches(t.filter, meta) then
			local progress = math.min(entry.progress + amount, entry.target)
			if progress ~= entry.progress then
				entry.progress = progress
				entry.done = progress == entry.target
				changed = true
			end
		end
	end
	return changed
end

function EconomyService.Track(player: Player, event: string, amount: number?, meta: Meta?)
	local profile = DataService.Get(player)
	local n = if amount == nil then 1 else amount
	if not profile or type(n) ~= "number" or not (n > 0 and n < math.huge and n % 1 == 0) then
		return
	end
	local day = today()
	local rolled = refreshQuests(profile, player.UserId, day)
	local dailyChanged = advance(profile.quests.list, event, n, meta)
	local weeklyChanged = advance(profile.weekly.list, event, n, meta)
	if rolled or dailyChanged or weeklyChanged then
		push(player, profile, day)
	end
end

local function claimQuest(player: Player, index: any, weekly: any, ...: any)
	if select("#", ...) ~= 0 or type(weekly) ~= "boolean" or type(index) ~= "number" then
		return
	end
	local count = if weekly then 1 else 3
	if not (index >= 1 and index <= count and index % 1 == 0) then
		return
	end
	local profile = DataService.Get(player)
	if not profile then
		return
	end
	local day = today()
	local changed = refreshQuests(profile, player.UserId, day)
	local list = if weekly then profile.weekly.list else profile.quests.list
	local entry = list[index]
	if entry and entry.done and not entry.claimed then
		entry.claimed = true
		profile.pass.xp += entry.passXp
		DataService.AddBananas(player, entry.reward)
		changedEvent:Fire(player, entry.reward, "quest", profile.bananas)
		changed = true
	end
	if changed then
		push(player, profile, day)
	end
end

-- Today's calendar reward: which day it is (1..7) and what it paid, or nil if it was already taken. The client opens it as the crate.
function EconomyService.ClaimDaily(player: Player): (number?, number?)
	local profile = DataService.Get(player)
	if not profile then
		return nil, nil
	end
	local day = today()
	refreshQuests(profile, player.UserId, day)
	local calendar = profile.calendar
	local index, canClaim = calendarDay(calendar.streakIndex, calendar.lastClaimDay, day)
	if not canClaim then
		return nil, nil
	end
	local reward = calendarRewards[index]
	calendar.streakIndex = index
	calendar.lastClaimDay = day
	if reward.item then
		profile.hats[reward.item] = true
	end
	DataService.AddBananas(player, reward.bananas)
	push(player, profile, day)
	changedEvent:Fire(player, reward.bananas, "daily", profile.bananas)
	return index, reward.bananas
end
function EconomyService.Calendar(player: Player): (number, boolean)
	local profile = DataService.Get(player)
	if not profile then
		return 1, false
	end
	return calendarDay(profile.calendar.streakIndex, profile.calendar.lastClaimDay, today())
end
local function claimDaily(player: Player, ...: any)
	if select("#", ...) == 0 then
		EconomyService.ClaimDaily(player)
	end
end

local function onJoin(player: Player)
	if player.Parent ~= Players then
		return
	end
	local profile = DataService.Load(player)
	if not profile or player.Parent ~= Players then
		return
	end
	local day = today()
	refreshQuests(profile, player.UserId, day)
	push(player, profile, day)
end

local function waitForRemote(folder: Folder, name: string): RemoteEvent
	local remote = folder:WaitForChild(name)
	assert(remote:IsA("RemoteEvent"), name .. " must be a RemoteEvent")
	return remote
end

function EconomyService.Init(remotes: Folder)
	local state = waitForRemote(remotes, "EconomyState")
	local daily = waitForRemote(remotes, "ClaimDaily")
	local claim = waitForRemote(remotes, "ClaimQuest")
	if stateRemote then
		return
	end
	stateRemote = state
	daily.OnServerEvent:Connect(claimDaily)
	claim.OnServerEvent:Connect(claimQuest)
	Players.PlayerAdded:Connect(onJoin)
	Players.PlayerRemoving:Connect(function(player)
		carries[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		task.defer(onJoin, player)
	end
	task.spawn(function()
		while true do
			task.wait(daySeconds - os.time() % daySeconds)
			local day = today()
			for _, player in Players:GetPlayers() do
				local profile = DataService.Get(player)
				if profile and refreshQuests(profile, player.UserId, day) then
					push(player, profile, day)
				end
			end
		end
	end)
end

function EconomyService._selfTest()
	local a = roll(dailies, 3, 73512)
	local b = roll(dailies, 3, 73512)
	local seen: { [string]: boolean } = {}
	for i, entry in a do
		assert(entry.id == b[i].id and entry ~= b[i] and not seen[entry.id], "roll is deterministic and unique")
		seen[entry.id] = true
	end
	assert(#a == 3 and roll(weeklies, 1, 807)[1].id == roll(weeklies, 1, 807)[1].id, "weekly roll")
	local function checkDay(previous: number, lastDay: number, day: number, expected: number, eligible: boolean)
		local index, canClaim = calendarDay(previous, lastDay, day)
		assert(index == expected and canClaim == eligible, "calendar day")
	end
	checkDay(0, 0, 12, 1, true)
	checkDay(4, 12, 12, 4, false)
	checkDay(4, 12, 13, 5, true)
	checkDay(4, 12, 14, 1, true)
	checkDay(6, 12, 13, 7, true)
	checkDay(7, 12, 13, 1, true)
	assert(calendarRewards[7].bananas == 500 and calendarRewards[7].item == "hat_daystar", "calendar day 7")
	for _, source in { "purchase", "quest", "daily" } do
		assert(not acceptsMultiplier(source), source)
	end
	for _, source in { "banana", "finish", "medal", "tag_win", "tag_play" } do
		assert(acceptsMultiplier(source), source)
	end
	local whole, rest = grantAmount(5, 1.5, 0)
	assert(whole == 7 and math.abs(rest - 0.5) < 1e-9, "grant floors and keeps the half")
	assert(grantAmount(5, 1, 0) == 5, "plain grant")
	local total, carry = 0, 0
	for _ = 1, 5 do
		local paid
		paid, carry = grantAmount(1, 1.2, carry)
		total += paid
	end
	assert(total == 6 and carry < 1e-6, "1.2x on single bananas accumulates")
	for seed = 1, 200 do
		local solo = 0
		for _, entry in rollDailies(seed) do
			solo += if isSolo(templates[entry.id]) then 1 else 0
		end
		assert(solo >= 2, "dailies need 2 solo quests")
	end
	for _, t in templates do
		assert(t.event ~= "egg_hatched", "egg quests are disabled until Sprint 2")
	end
	assert(stale({ { id = "combo_5" } :: any }) and stale({ { id = "egg_1" } :: any }) and not stale(roll(weeklies, 1, 3)), "stale quest lists reroll")
	assert(matches({ mapId = "Course_1", medal = "Silver" }, { mapId = "Course_1", medal = "Rainbow" }), "filter match")
	assert(not matches({ medal = "Silver" }, { medal = "Bronze" }), "filter miss")
end

return EconomyService
