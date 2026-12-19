--!strict
-- Reasons to come back, and what they buy: skins (Shared/Skins), bunch poses (Shared/Poses), the daily crate, timed gifts and Banana Finders.
-- Remote "Rewards" C->S (action, argument); "RewardState" S->C (full state, or an event: { event = "crate" | "gift" | "skin" | "finder" }).
-- Every clock and every price is checked here; the client only draws. Nothing sold touches speed, jumps or times. Rewarded ads grant the
-- Finder developer product through ShopService's ProcessReceipt, so an ad and a purchase take the same, saved path.
local AdService = game:GetService("AdService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config) :: any
local Skins = require(ReplicatedStorage.Shared.Skins)
local Poses = require(ReplicatedStorage.Shared.Poses)
local DataService = require(script.Parent.DataService) :: any
local EconomyService = require(script.Parent.EconomyService) :: any
local BunchService = require(script.Parent.BunchService) :: any

local C = Config.Rewards

local RewardService = {}
local state: RemoteEvent
local session: { [Player]: { start: number, claimed: { [number]: boolean }, round: number, busy: boolean } } = {}

-- which gift round a player is in and how far into it: gifts start over every C.GiftRound seconds
local function gift(start: number, now: number): (number, number)
	local t = math.max(0, now - start)
	return t // C.GiftRound, t % C.GiftRound
end

local function ownsPose(profile: any, pose: Poses.Pose): boolean
	return pose.cost == 0 or profile.poses[pose.id] == true or (pose.pass ~= nil and profile.gamepasses[pose.pass] == true)
end

local function owned(profile: any, skin: Skins.Skin): boolean
	return skin.cost == 0 or profile.skins[skin.id] == true or (skin.pass ~= nil and profile.gamepasses[skin.pass] == true)
end

local function met(profile: any, goal: string?): boolean
	if goal == "Collect" then
		return profile.bananasEarned >= C.CollectGoal
	elseif goal == "Streak7" then
		return profile.streakDays >= 7
	elseif goal == "AllWorlds" then
		local n = 0
		for _, w in Config.Worlds do n += w.total end
		return BunchService.Count(profile) >= n
	end
	local n = tonumber(string.match(goal or "", "^B:(%d+)$")) -- "B:5" = five bunches
	return n ~= nil and BunchService.Count(profile) >= n
end

local function push(player: Player, event: { [string]: any }?)
	local p, s = DataService.Get(player), session[player]
	if not p or not s then return end
	local list = {}
	for _, skin in Skins.List do list[skin.id] = owned(p, skin) end
	local poses = {}
	for _, pose in Poses.List do poses[pose.id] = ownsPose(p, pose) end
	player:SetAttribute("BunchPose", if Poses.ById[p.pose] and poses[p.pose] then p.pose else Poses.DEFAULT)
	local index, canClaim = EconomyService.Calendar(player)
	local product = Config.Shop.Products
	local adId = 0
	for _, pr in product do if pr.finders then adId = pr.id end end
	state:FireClient(player, { bananas = p.bananas, earned = p.bananasEarned, skins = list, skin = p.equippedSkin, poses = poses, pose = p.pose, finders = p.finders, crate = { index = index, ready = canClaim },
		gifts = { start = s.start, round = s.round, claimed = s.claimed }, finderProduct = adId > 0, event = event })
end

-- goals reached since last time: hand the skin over with a fanfare
local function checkGoals(player: Player)
	local p = DataService.Get(player)
	if not p then return end
	for _, skin in Skins.List do
		if skin.earn and not owned(p, skin) and met(p, skin.earn) then
			p.skins[skin.id] = true
			push(player, { kind = "skin", id = skin.id })
		end
	end
	for _, pose in Poses.List do
		if pose.earn and not ownsPose(p, pose) and met(p, pose.earn) then
			p.poses[pose.id] = true
			push(player, { kind = "pose", id = pose.id })
		end
	end
end

local function dress(player: Player)
	local p, char = DataService.Get(player), player.Character
	if not char or not char:FindFirstChild("Flap4B") then return end
	local skin = Skins.ById[p and p.equippedSkin or ""]
	local id = if skin and owned(p, skin) then skin.id else Skins.DEFAULT
	if char:GetAttribute("Skin") ~= id then Skins.dress(char, id) end
end

local act: { [string]: (Player, any, any) -> () } = {}
function act.hello(player) push(player) end
function act.skin(player, p, id)
	local skin = Skins.ById[id]
	if not skin then return end
	if not owned(p, skin) then
		if not skin.cost or not EconomyService.Spend(player, skin.cost, "skin") then
			push(player, { kind = "poor", need = skin.cost })
			return
		end
		p.skins[id] = true
		p.equippedSkin = id
		dress(player)
		push(player, { kind = "skin", id = id })
		return
	end
	p.equippedSkin = id
	dress(player)
	push(player)
end
function act.pose(player, p, id)
	local pose = Poses.ById[id]
	if not pose then return end
	local new = not ownsPose(p, pose)
	if new then
		if not pose.cost or not EconomyService.Spend(player, pose.cost, "pose") then
			push(player, { kind = "poor", need = pose.cost })
			return
		end
		p.poses[id] = true
	end
	p.pose = id
	push(player, if new then { kind = "pose", id = id } else nil)
end
function act.crate(player, p)
	local index, bananas = EconomyService.ClaimDaily(player)
	if not index then return end
	p.finders += C.CrateFinders
	checkGoals(player)
	push(player, { kind = "crate", day = index, bananas = bananas, finders = C.CrateFinders })
end
function act.gift(player, p, i)
	local s, g = session[player], C.Gifts[i]
	if type(i) ~= "number" or not g then return end
	local round, t = gift(s.start, workspace:GetServerTimeNow())
	if round ~= s.round then s.round, s.claimed = round, {} end
	if s.claimed[i] or t < g.at then return end
	s.claimed[i] = true
	if g.finders then p.finders += g.finders end
	if g.bananas then EconomyService.Grant(player, g.bananas, "daily") end -- "daily": passes do not multiply it
	push(player, { kind = "gift", bananas = g.bananas, finders = g.finders })
end
function act.finder(player, p)
	if p.finders < 1 then return end
	p.finders -= 1
	push(player, { kind = "finder" })
end
function act.buyFinder(player, p)
	if EconomyService.Spend(player, C.FinderCost, "finder") then
		p.finders += 1
		push(player, { kind = "got", finders = 1 })
	else
		push(player, { kind = "poor", need = C.FinderCost })
	end
end
-- "Watch an ad for a Banana Finder". Roblox shows the ad and, if it is watched to the end, sends the product's receipt.
function act.ad(player)
	for _, pr in Config.Shop.Products do
		if pr.finders and pr.id > 0 then
			local ok, result = pcall(function()
				local reward = (AdService :: any):CreateAdRewardFromDevProductId(pr.id)
				return (AdService :: any):ShowRewardedVideoAdAsync(player, reward)
			end)
			if not ok then warn("[RewardService] ad failed", result) end
			return
		end
	end
end

function RewardService.Init(remotes: Folder)
	local rewards = Instance.new("RemoteEvent")
	rewards.Name, rewards.Parent = "Rewards", remotes
	state = Instance.new("RemoteEvent")
	state.Name, state.Parent = "RewardState", remotes
	rewards.OnServerEvent:Connect(function(player, action: any, arg: any)
		local s, p = session[player], DataService.Get(player)
		local f = if type(action) == "string" then act[action] else nil
		if not s or not p or not f or s.busy then return end
		s.busy = true -- one at a time: a double click must not spend twice
		local ok, err = pcall(f, player, p, arg)
		s.busy = false
		if not ok then warn("[RewardService]", action, err) end
	end)
	local function onPlayer(player: Player)
		session[player] = { start = workspace:GetServerTimeNow(), claimed = {}, round = 0, busy = false }
		player.CharacterAdded:Connect(function(char)
			char:WaitForChild("Flap4B", 10)
			dress(player)
		end)
		task.spawn(function()
			while player.Parent and not DataService.Get(player) do task.wait(0.3) end
			if not player.Parent then return end
			dress(player)
			push(player)
			while player.Parent do -- goals are met all over the place; a slow look is enough
				checkGoals(player)
				task.wait(4)
			end
		end)
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in Players:GetPlayers() do onPlayer(p) end
	Players.PlayerRemoving:Connect(function(p) session[p] = nil end)
	EconomyService.Changed:Connect(function(player: Player) task.defer(push, player) end)
	-- a pass that brings a skin: put it on at once (deferred, so ShopService has written the pass down first)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, bought: boolean)
		for _, pass in if bought then Config.Shop.Passes else {} do
			for _, skin in Skins.List do
				if pass.id == passId and skin.pass == pass.key then
					task.defer(function()
						local p = DataService.Get(player)
						if not p or not owned(p, skin) then return end
						p.equippedSkin = skin.id
						dress(player)
						push(player, { kind = "skin", id = skin.id })
					end)
				end
			end
		end
	end)
end

function RewardService._selfTest(): string
	local round, t = gift(100, 100 + C.GiftRound * 2 + 5)
	assert(round == 2 and t == 5, "gift rounds restart")
	local p = { skins = { drip = true }, gamepasses = {}, bananasEarned = C.CollectGoal, streakDays = 6 }
	assert(owned(p, Skins.ById.kevin) and owned(p, Skins.ById.drip) and not owned(p, Skins.ById.peel))
	assert(met(p, "Collect") and not met(p, "Streak7") and not met(p, nil))
	local last = 0
	for _, g in C.Gifts do
		assert(g.at > last and g.at <= C.GiftRound and (g.bananas or g.finders), "gifts in order, inside the round")
		last = g.at
	end
	local seen = {}
	for _, s in Skins.List do
		assert(not seen[s.id] and (s.cost or s.earn), s.id .. " must be gettable")
		seen[s.id] = true
	end
	return "skins, gifts, goals"
end

return RewardService
