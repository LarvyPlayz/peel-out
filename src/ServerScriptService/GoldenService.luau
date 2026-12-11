--!strict
-- Golden bananas (Gameplay Producer, 2026-12-11): hidden collectibles in Peelhaven and on course skill lines. A part tagged
-- "GoldenBanana" with a stable string attribute GoldenId (e.g. "PH7", "LR3") counts once per player for life: saved in
-- profile.golden, paid through EconomyService (Config.Golden.Reward, milestone bonuses), tracked for quests ("golden_found").
-- Remote GoldenEvent: client -> server ("touch", id); server -> client { found = { id }, total = n, got = id?, reward = n?, bonus = n? }.
-- Trust boundary: the server checks the id exists and the player's root is within PickupRadius of that banana.

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)

local GoldenService = {}
local G = (Config :: any).Golden
local byId: { [string]: BasePart } = {}
local lastTouch: { [Player]: number } = {}
local remote: RemoteEvent? = nil

local function register(inst: Instance)
	local id = inst:GetAttribute("GoldenId")
	if inst:IsA("BasePart") and typeof(id) == "string" then
		byId[id] = inst
	end
end

local function total(): number
	local n = 0
	for _, p in byId do
		if p.Parent then
			n += 1
		end
	end
	return n
end

local function foundList(profile: any): { string }
	local out = {}
	for id in profile.golden or {} do
		table.insert(out, id)
	end
	return out
end

local function push(player: Player, extra: { [string]: any }?)
	local profile = DataService.Get(player)
	if not (remote and profile) then
		return
	end
	local msg: { [string]: any } = { found = foundList(profile), total = total() }
	if extra then
		for k, v in pairs(extra) do
			msg[k] = v
		end
	end
	remote:FireClient(player, msg)
end

-- pure: reward for the n-th golden banana (base + milestone bonus)
function GoldenService.RewardFor(n: number): (number, number)
	return G.Reward, G.Milestones[n] or 0
end

local function onTouch(player: Player, id: string)
	local now = os.clock()
	if now - (lastTouch[player] or 0) < 0.1 then
		return
	end
	lastTouch[player] = now
	local part = byId[id]
	local profile = DataService.Get(player) :: any
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (part and part.Parent and profile and root and root:IsA("BasePart")) then
		return
	end
	if (root.Position - part.Position).Magnitude > G.PickupRadius + 4 then -- +4: latency slack
		return
	end
	profile.golden = profile.golden or {}
	if profile.golden[id] then
		return
	end
	profile.golden[id] = true
	local n = #foundList(profile)
	local base, bonus = GoldenService.RewardFor(n)
	local paid = EconomyService.Grant(player, base + bonus, "golden")
	EconomyService.Track(player, "golden_found", 1)
	push(player, { got = id, reward = paid, bonus = bonus })
end

function GoldenService.Init(remotes: Folder)
	local r = Instance.new("RemoteEvent")
	r.Name = "GoldenEvent"
	r.Parent = remotes
	remote = r
	CollectionService:GetInstanceAddedSignal("GoldenBanana"):Connect(register)
	for _, p in CollectionService:GetTagged("GoldenBanana") do
		register(p)
	end
	r.OnServerEvent:Connect(function(player, kind, id)
		if kind == "touch" and typeof(id) == "string" and #id <= 24 then
			onTouch(player, id)
		elseif kind == "hello" then
			push(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		lastTouch[p] = nil
	end)
	-- push the state once the profile has loaded (the client's "hello" can arrive before it; probe: the chip stayed blank)
	local function onJoin(p: Player)
		local deadline = os.clock() + 30
		while p.Parent == Players and not DataService.Get(p) and os.clock() < deadline do
			task.wait(0.5)
		end
		push(p)
	end
	Players.PlayerAdded:Connect(onJoin)
	for _, p in Players:GetPlayers() do
		task.spawn(onJoin, p)
	end
end

function GoldenService._selfTest(): string
	assert(G and G.Reward > 0 and G.PickupRadius > 0, "Config.Golden")
	local base, bonus = GoldenService.RewardFor(1)
	assert(base == G.Reward and bonus == (G.Milestones[1] or 0), "reward for the first")
	local count = 0
	for n, b in G.Milestones do
		local _, got = GoldenService.RewardFor(n)
		assert(got == b and b > 0, "milestone " .. n)
		count += 1
	end
	return ("reward %d, %d milestones"):format(G.Reward, count)
end

return GoldenService
