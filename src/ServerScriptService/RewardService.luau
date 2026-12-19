--!strict
-- Reasons to come back, and what they buy: skins (Shared/Skins) and the charm each one brings (Shared/Charms), bunch poses (Shared/Poses), the
-- daily crate, timed gifts, Banana Finders, the Peel Crates you earn (ShopService opens them) and the title over your head (Config.Titles).
-- Remote "Rewards" C->S (action, argument); "RewardState" S->C (full state, or an event: { event = "crate" | "gift" | "skin" | "finder" | "reel"... }).
-- Every clock and every price is checked here; the client only draws. Nothing sold touches a time. Rewarded ads grant a developer product
-- (a Finder, or a Heart Refill) through ShopService's ProcessReceipt, so an ad and a purchase take the same, saved path. Never anything random.
local AdService = game:GetService("AdService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config) :: any
local Charms = require(ReplicatedStorage.Shared.Charms)
local Skins = require(ReplicatedStorage.Shared.Skins)
local Poses = require(ReplicatedStorage.Shared.Poses)
local DataService = require(script.Parent.DataService) :: any
local EconomyService = require(script.Parent.EconomyService) :: any
local BunchService = require(script.Parent.BunchService) :: any
local ShopService = require(script.Parent.ShopService) :: any

local C, K = Config.Rewards, Config.Crates
local JET = Color3.fromHex("FF8A3D") -- what Jet Peel leaves behind

local RewardService = {}
local state: RemoteEvent
local session: { [Player]: { start: number, claimed: { [number]: boolean }, round: number, busy: boolean, met: boolean } } = {} -- met: the goals have been looked at once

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

-- charms: yours once the skin is (or the goal is met), and then for good. Says which ones are new.
local function unlockCharms(p: any): { string }
	local new = {}
	for _, c in Charms.List do
		if not p.charms[c.id] and (if c.earn then met(p, c.earn) else owned(p, Skins.ById[c.skin])) then
			p.charms[c.id] = true
			table.insert(new, c.id)
		end
	end
	return new
end
local function canWear(p: any, id: any): boolean
	return id == "" or (type(id) == "string" and Charms.ById[id] ~= nil and p.charms[id] == true)
end
local function wearCharm(player: Player, p: any, id: string?)
	if id then p.equippedCharm = id end
	local on = if p.equippedCharm ~= "" and canWear(p, p.equippedCharm) then p.equippedCharm else nil
	player:SetAttribute("Charm", on)
	ShopService.Streak(player, "JetTrail", if on == "JetPeel" then JET else nil, -0.4, -2.4)
end
-- the first charm goes on by itself: something you earned has to change something, right now
local function charmsNow(player: Player, p: any): { string }
	local new = unlockCharms(p)
	if #new > 0 and p.equippedCharm == "" then wearCharm(player, p, new[1]) end
	return new
end

-- Peel Crates this profile has earned and not been given: how many, and it is written down that they were.
local function crateGifts(p: any, streak: number, day: number): number
	local n, st = 0, p.stats
	local function once(key: string, mark: number)
		if st[key] ~= mark then
			st[key] = mark
			n += 1
		end
	end
	if (st.pops or 0) > 0 then once("crate:pop", 1) end
	for _, id in K.Bosses do if p.golden[id] then once("crate:" .. id, 1) end end
	if p.calendar.streakIndex == 7 then once("crate:week", p.calendar.lastClaimDay) end
	if streak >= K.DuelWins then once("crate:duel", day) end -- once a day: two friends can lose on purpose all evening
	local steps, had = p.level // K.LevelStep, st["crate:level"] or 0
	if steps > had then
		st["crate:level"] = steps
		n += steps - had
	end
	return n
end

local function titleOf(p: any): string?
	for _, t in Config.Titles do
		if t.bunch and p.golden[t.bunch] or t.stat and (p.stats[t.stat] or 0) > 0 then return t.id end
	end
	return nil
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
	state:FireClient(player, { bananas = p.bananas, earned = p.bananasEarned, skins = list, skin = p.equippedSkin, charms = p.charms, charm = p.equippedCharm, poses = poses, pose = p.pose, finders = p.finders, crate = { index = index, ready = canClaim },
		gifts = { start = s.start, round = s.round, claimed = s.claimed }, finderProduct = adId > 0, event = event })
end

-- goals reached since last time: hand the skin over with a fanfare
local function checkGoals(player: Player)
	local p = DataService.Get(player)
	if not p then return end
	local s = session[player]
	if s and not s.met then -- what they already had when they came in: said once, but nothing is put on for them
		s.met = true
		local new = unlockCharms(p)
		if #new > 0 then push(player, { kind = "charm", id = new[1] }) end
	end
	for _, skin in Skins.List do
		if skin.earn and not owned(p, skin) and met(p, skin.earn) then
			p.skins[skin.id] = true
			charmsNow(player, p)
			push(player, { kind = "skin", id = skin.id })
		end
	end
	for _, id in charmsNow(player, p) do push(player, { kind = "charm", id = id }) end -- one that came without a skin
	ShopService.GiveCrates(player, crateGifts(p, (player:GetAttribute("DuelStreak") :: number?) or 0, os.time() // 86400))
	player:SetAttribute("Title", titleOf(p))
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
		if skin.crate and not ShopService.Restricted(player) then return end -- out of a crate, unless crates are not for this player: then the price is the price
		if not skin.cost or not EconomyService.Spend(player, skin.cost, "skin") then
			push(player, { kind = "poor", need = skin.cost })
			return
		end
		p.skins[id] = true
		p.equippedSkin = id
		dress(player)
		charmsNow(player, p)
		push(player, { kind = "skin", id = id })
		return
	end
	p.equippedSkin = id
	dress(player)
	push(player)
end
function act.charm(player, p, id) -- "" takes it off
	if not canWear(p, id) then return end
	wearCharm(player, p, id)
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
-- "Watch an ad for a Banana Finder" (what = nil) or for all your hearts ("hearts"): the player pressed the button that says so. Roblox shows
-- the ad and, if it is watched to the end, sends the product's receipt.
function act.ad(player, _p, what)
	for _, pr in Config.Shop.Products do
		if pr.id > 0 and (if what == "hearts" then pr.hearts else pr.finders) then
			local ok, result = pcall(function()
				local reward = (AdService :: any):CreateAdRewardFromDevProductId(pr.id)
				return (AdService :: any):ShowRewardedVideoAdAsync(player, reward)
			end)
			if not ok then warn("[RewardService] ad failed", result) end
			if not ok or result ~= (Enum :: any).ShowAdResult.ShowCompleted then push(player, { kind = "noAd" }) end -- AdOffer is waiting to hear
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
		session[player] = { start = workspace:GetServerTimeNow(), claimed = {}, round = 0, busy = false, met = false }
		player.CharacterAdded:Connect(function(char)
			char:WaitForChild("Flap4B", 10)
			dress(player)
			local p = DataService.Get(player)
			if p then wearCharm(player, p) end
		end)
		task.spawn(function()
			while player.Parent and not DataService.Get(player) do task.wait(0.3) end
			if not player.Parent then return end
			dress(player)
			local p = DataService.Get(player)
			if p then wearCharm(player, p) end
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
	ShopService.Opened:Connect(push) -- what was in the crate, as an event for the reel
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
						charmsNow(player, p)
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
	-- charms: the skin brings it, Jet Peel only comes from its goal, anything else is refused
	local w = { skins = { peel = true, aura = true }, gamepasses = { Drip = true }, charms = {}, bananasEarned = 0, streakDays = 0, golden = {}, level = 1, stats = {}, calendar = { streakIndex = 0, lastClaimDay = 0 } } :: any
	unlockCharms(w)
	assert(w.charms.SpringHeels and w.charms.Magnet and not w.charms.JetPeel and not w.charms.IceGrip, "charms follow skins; the Aura skin alone is not Jet Peel")
	assert(#unlockCharms(w) == 0, "a charm unlocks once")
	assert(canWear(w, "SpringHeels") and canWear(w, "") and not canWear(w, "IceGrip"), "wear what you own, or nothing")
	assert(not canWear(w, "Nope") and not canWear(w, 5) and not canWear(w, nil) and not canWear(w, {}), "unknown charm ids are refused")
	-- earned crates: once each, the level ones once per step, the duel one once a day
	assert(crateGifts(w, 0, 1) == 0, "nothing done, no crate")
	w.stats.pops, w.level = 1, K.LevelStep * 2 + 1
	assert(crateGifts(w, 0, 1) == 3 and crateGifts(w, 0, 1) == 0, "first pop + two level steps, once")
	assert(crateGifts(w, K.DuelWins, 1) == 1 and crateGifts(w, K.DuelWins + 1, 1) == 0 and crateGifts(w, K.DuelWins, 2) == 1, "duel streak: one a day")
	w.calendar = { streakIndex = 7, lastClaimDay = 9 }
	assert(crateGifts(w, 0, 2) == 1 and crateGifts(w, 0, 2) == 0, "day 7, once a week")
	assert(titleOf(w) == nil, "no title yet")
	w.golden.BP_king = true
	assert(titleOf(w) == "king" and crateGifts(w, 0, 2) == 1, "the King: a title and a crate")
	w.golden.BP_clean = true
	assert(titleOf(w) == "clean", "the better title wins")
	return "skins, gifts, goals, charms, earned crates, titles"
end

return RewardService
