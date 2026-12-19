--!strict
-- Banana bunches: the one big collectible. A part tagged "Bunch" with a stable string attribute GoldenId (world prefix + name, "GR_cups")
-- counts once per player for life (profile.golden). Bunches open worlds (Config.Worlds[].need) and pay bananas for the shop.
-- Remote GoldenEvent: C->S ("hello") | ("touch", id) | the fighting, which only happens on the player's own machine: ("stomp") an enemy popped,
-- ("spinpop") one popped by a tail spin (send it instead of stomp, or as well: one enemy pays once), ("stun") the Bananarang reached one,
-- ("hurt", worldId) something hit you, in a race too. Claims, so they are paced and worth pocket money. S->C { found = { id },
-- total = n, open = { worldId }, got = id?, reward = n?, opened = worldId? }. Trust boundary: the id must exist and the server must see the player next to it. What guards a bunch (puzzles, 2D
-- stages) is checked on the player's own machine: it only gates his own collection, never a ranked time.
local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config) :: any
local Charms = require(ReplicatedStorage.Shared.Charms)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local SpeedrunService = require(script.Parent.SpeedrunService)

local BunchService = {}
local G = Config.Golden
local byId: { [string]: BasePart } = {}
local lastTouch: { [Player]: number } = {}
local claims: { [Player]: { at: { [string]: number }, paid: number } } = {}
local hurtAt: { [Player]: number } = {} -- os.clock of the last hit
local remote: RemoteEvent? = nil

local function register(inst: Instance)
	local id = inst:GetAttribute("GoldenId")
	if inst:IsA("BasePart") and typeof(id) == "string" then byId[id] = inst end
end

-- only bunches that exist today count: ids from older maps stay in the save and mean nothing
local function foundList(profile: any): { string }
	local out = {}
	for id in profile.golden or {} do
		if byId[id] then table.insert(out, id) end
	end
	return out
end

function BunchService.Count(profile: any): number return #foundList(profile) end

local function needOf(worldId: string): number
	for _, w in Config.Worlds do
		if w.id == worldId then return w.need end
	end
	return 0
end

-- may this player walk into that world? The creator of the place and Config.Testers always may.
function BunchService.CanEnter(player: Player, worldId: string): boolean
	local need = needOf(worldId)
	if need == 0 or player.UserId == game.CreatorId or table.find(Config.Testers, player.UserId) then return true end
	local profile = DataService.Get(player)
	return profile ~= nil and #foundList(profile) >= need
end
function BunchService.Missing(player: Player, worldId: string): number
	local profile = DataService.Get(player)
	return math.max(0, needOf(worldId) - (if profile then #foundList(profile) else 0))
end

-- How far people get, in the Creator Dashboard (Funnels > FirstBunches): where a step is steep, that stretch of the game loses them
local STEPS = { [1] = 1, [2] = 2, [3] = 3, [5] = 4, [8] = 5, [12] = 6, [20] = 7, [40] = 8 }
local function log(fn: () -> ...any)
	local ok, err = pcall(fn)
	if not ok then warn("[BunchService] analytics:", err) end
end
local function track(player: Player, n: number)
	local step = STEPS[n]
	if step then log(function() AnalyticsService:LogFunnelStepEvent(player, "FirstBunches", tostring(player.UserId), step, `{n} bunches`) end) end
end
-- a whole world done and not one hit: a quest, and the title (Config.Titles)
local function unhurt(player: Player, profile: any)
	profile.stats.unhurt = (profile.stats.unhurt or 0) + 1
	EconomyService.Track(player, "world_unhurt", 1)
end
-- pure: is every bunch of that world found?
local function allOf(golden: any, w: any): boolean
	local n = 0
	for id in golden do
		if string.sub(id, 1, #w.prefix) == w.prefix and byId[id] then n += 1 end
	end
	return n >= w.total
end

local function push(player: Player, extra: { [string]: any }?)
	local profile = DataService.Get(player)
	if not (remote and profile) then return end
	local total = 0
	for _ in byId do total += 1 end
	local open = {}
	for _, w in Config.Worlds do
		if BunchService.CanEnter(player, w.id) then table.insert(open, w.id) end
	end
	local ls = player:FindFirstChild("leaderstats") :: any
	if ls and ls:FindFirstChild("Bunches") then ls.Bunches.Value = #foundList(profile) end
	local msg: { [string]: any } = { found = foundList(profile), total = total, open = open }
	for k, v in extra or {} do msg[k] = v end
	remote:FireClient(player, msg)
end

-- pure: which world does the n-th bunch open?
function BunchService.OpenedBy(n: number): string?
	for _, w in Config.Worlds do
		if w.need > 0 and w.need == n then return w.id end
	end
	return nil
end

local function onTouch(player: Player, id: string)
	local now = os.clock()
	if now - (lastTouch[player] or 0) < 0.1 or player:GetAttribute("Racing") then return end
	lastTouch[player] = now
	local part, profile = byId[id], DataService.Get(player) :: any
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (part and part.Parent and profile and root and root:IsA("BasePart")) then return end
	local reach = math.max(G.PickupRadius + G.Slack, tonumber(part:GetAttribute("Roam")) or 0)
	if (root.Position - part.Position).Magnitude > reach then return end
	profile.golden = profile.golden or {}
	if profile.golden[id] then return end
	profile.golden[id] = true
	local n = #foundList(profile)
	track(player, n)
	local bonus = G.Milestones[n] or 0
	local paid = EconomyService.Grant(player, G.Reward + bonus, "golden")
	EconomyService.Track(player, "golden_found", 1)
	for _, w in Config.Worlds do
		if string.sub(id, 1, #w.prefix) == w.prefix and allOf(profile.golden, w) and not profile.stats["hurt:" .. w.id] then unhurt(player, profile) end
	end
	push(player, { got = id, reward = paid, bonus = bonus, opened = BunchService.OpenedBy(n) })
end

-- what a client says it did, at most one of a kind every ClaimGap seconds, so a script gains nothing worth having
local function claim(player: Player, kind: string): boolean
	local c = claims[player] or { at = {}, paid = 0 }
	claims[player] = c
	if os.clock() - (c.at[kind] or -math.huge) < Config.ClaimGap then return false end
	c.at[kind] = os.clock()
	return true
end
local function onPop(player: Player, kind: string)
	local profile = DataService.Get(player) :: any
	if not profile or not claim(player, kind) then return end
	if kind == "spinpop" then EconomyService.Track(player, "spin_pop", 1) end
	if not claim(player, "pay") then return end -- the same enemy, told twice
	profile.stats.pops = (profile.stats.pops or 0) + 1 -- the first one is worth a crate (RewardService)
	if profile.stats.pops == 1 then log(function() AnalyticsService:LogFunnelStepEvent(player, "Fighting", tostring(player.UserId), 1, "First enemy popped") end) end
	local c = claims[player]
	if c.paid >= G.StompCap then return end
	c.paid += 1
	EconomyService.Grant(player, G.StompPay * (if Charms.works(player, "LuckyStomp") then Charms.num("LuckyStomp") else 1), "banana")
end
local function onHurt(player: Player, worldId: any)
	if player:GetAttribute("InCourse") ~= worldId or not claim(player, "hurt") then return end
	for _, w in Config.Worlds do
		if w.id == worldId then
			hurtAt[player] = os.clock()
			local profile = DataService.Get(player) :: any
			if not profile or player:GetAttribute("Racing") then return end -- no hearts in a race
			profile.stats["hurt:" .. w.id] = (profile.stats["hurt:" .. w.id] or 0) + 1
			log(function() AnalyticsService:LogCustomEvent(player, "HeartLost", 1, { [Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = "World - " .. w.id }) end)
		end
	end
end

function BunchService.Init(remotes: Folder)
	local r = Instance.new("RemoteEvent")
	r.Name, r.Parent = "GoldenEvent", remotes
	remote = r
	CollectionService:GetInstanceAddedSignal("Bunch"):Connect(register)
	for _, p in CollectionService:GetTagged("Bunch") do register(p) end
	r.OnServerEvent:Connect(function(player, kind, id)
		if kind == "touch" and typeof(id) == "string" and #id <= 40 then
			onTouch(player, id)
		elseif kind == "stomp" or kind == "spinpop" then
			onPop(player, kind)
		elseif kind == "stun" then
			if claim(player, kind) then EconomyService.Track(player, "rang_stun", 1) end
		elseif kind == "hurt" then
			onHurt(player, id)
		elseif kind == "hello" then
			push(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(p) lastTouch[p], claims[p], hurtAt[p] = nil, nil, nil end)
	-- cleared on the clock: the way to do a world again that has no bunches left
	SpeedrunService.Finished:Connect(function(player: Player, mapId: string, ms: number)
		local profile = DataService.Get(player)
		for _, w in Config.Worlds do
			if w.id == mapId and profile and (hurtAt[player] or -math.huge) < os.clock() - ms / 1000 then unhurt(player, profile) end
		end
	end)
	-- the client's "hello" can arrive before the profile has loaded
	local function onJoin(p: Player)
		local deadline = os.clock() + 30
		while p.Parent == Players and not DataService.Get(p) and os.clock() < deadline do task.wait(0.3) end
		push(p)
	end
	Players.PlayerAdded:Connect(onJoin)
	for _, p in Players:GetPlayers() do task.spawn(onJoin, p) end
end

function BunchService._selfTest(): string
	assert(G.Reward > 0 and G.PickupRadius > 0 and G.Slack > 0, "Config.Golden")
	local last = -1
	for _, w in Config.Worlds do
		assert(w.need > last, "worlds open in order: " .. w.id)
		last = w.need
		if w.need > 0 then assert(BunchService.OpenedBy(w.need) == w.id, w.id .. " opens") end
	end
	assert(BunchService.OpenedBy(1) == nil, "the first bunch opens nothing")
	local final = Config.Worlds[#Config.Worlds].id
	assert(not BunchService.CanEnter({ UserId = -1 } :: any, final), "a stranger needs the bunches")
	local fake = {} :: any
	assert(claim(fake, "stun") and not claim(fake, "stun") and claim(fake, "stomp"), "the same claim twice at once counts once")
	claims[fake] = nil
	local w = Config.Worlds[1]
	assert(not allOf({}, w) and not allOf({ [w.prefix .. "nope"] = true }, w), "an unfinished world is not done")
	return ("%d worlds, last at %d"):format(#Config.Worlds, last)
end

return BunchService
