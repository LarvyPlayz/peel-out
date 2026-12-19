--!strict
-- Bootstrap: remotes, player lifecycle, wires services together.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
for _, name in
	{
		"SpeedrunStart",
		"BananaTouched",
		"SpeedrunReset",
		"SpeedrunEvent",
		"RoundState",
		"Powerup",
		"Notify",
		"Profile",
		"EconomyState",
		"ClaimDaily",
		"ClaimQuest",
		"ComboReport",
		"ReturnToHub",
		"TagEvent",
		"BodyMode",
	}
do
	local r = Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = remotes
end
remotes.Parent = ReplicatedStorage

local Config = require(ReplicatedStorage.Shared.Config)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local RunGuard = require(script.Parent.RunGuard)
local SpeedrunService = require(script.Parent.SpeedrunService)
local RoundService = require(script.Parent.RoundService)
local RewardService = require(script.Parent.RewardService)

if RunService:IsStudio() then
	local MoveMath = require(ReplicatedStorage.Shared.MoveMath)
	for name, test in
		{
			DataService = DataService._selfTest,
			EconomyService = EconomyService._selfTest,
			RunGuard = RunGuard._selfTest,
			RewardService = RewardService._selfTest,
			SpeedrunService = SpeedrunService._selfTest, -- before Init: no remotes yet
			Charms = require(ReplicatedStorage.Shared.Charms)._selfTest,
			MoveMath = function()
				return MoveMath.selfTest(Config) -- movement fairness: wiggle, air strafe, turns, ice, startup, carry
			end,
		}
	do
		local ok, err = pcall(test)
		if ok then
			print(`[SelfTest] {name} passed{if type(err) == "string" then ": " .. err else ""}`)
		else
			warn(`[SelfTest] {name} FAILED: {err}`)
		end
	end
end

-- Token bucket per player and remote: up to maxPerSec calls per second, bursts of maxPerSec (P1-19).
local buckets: { [Player]: { [string]: { n: number, t: number } } } = {}
local function allow(player: Player, key: string, maxPerSec: number): boolean
	local mine = buckets[player]
	if not mine then
		mine = {}
		buckets[player] = mine
	end
	local t = os.clock()
	local b = mine[key]
	if not b then
		b = { n = maxPerSec, t = t }
		mine[key] = b
	end
	b.n = math.min(maxPerSec, b.n + (t - b.t) * maxPerSec)
	b.t = t
	if b.n < 1 then
		return false
	end
	b.n -= 1
	return true
end

local function sendProfile(player: Player)
	local p = DataService.Get(player)
	if not p then
		return
	end
	(remotes.Profile :: RemoteEvent):FireClient(player, {
		xp = p.xp,
		level = p.level,
		bananas = p.bananas,
		pbs = p.pbs,
		streakDays = p.streakDays,
	})
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		((ls :: any).Level :: IntValue).Value = p.level;
		((ls :: any).Bananas :: IntValue).Value = p.bananasEarned -- lifetime = the flex stat
	end
end

local function hubSpawnPos(): Vector3?
	local spot = SpeedrunService.HubSpawn()
	return spot and spot.Position
end

local function onPlayerAdded(player: Player)
	player:SetAttribute("InRound", false)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	for _, n in { "Bunches", "Level", "Bananas" } do -- BunchService counts the bunches
		local v = Instance.new("IntValue")
		v.Name = n
		v.Parent = ls
	end
	ls.Parent = player
	player.CharacterAdded:Connect(function(char)
		player:SetAttribute("InCourse", nil)
		player:SetAttribute("Racing", nil)
		SpeedrunService.Cancel(player)
		-- A participant who dies or resets in an off-Hub round spawns at the Hub SpawnLocation: put them back in the arena.
		local function inOffHubRound(): boolean
			return player:GetAttribute("InArena") ~= nil and RoundService.CurrentArena() ~= "Hub"
		end
		if inOffHubRound() then
			task.spawn(function()
				char:WaitForChild("HumanoidRootPart", 5)
				task.wait() -- let Roblox finish placing the body on its SpawnLocation first
				if inOffHubRound() then
					SpeedrunService.Teleport(player, RoundService.SpawnPos(RoundService.CurrentArena()))
				end
			end)
		end
	end)
	if DataService.Load(player) then
		sendProfile(player)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in Players:GetPlayers() do
	task.spawn(onPlayerAdded, p)
end

EconomyService.Init(remotes)
SpeedrunService.Init(remotes, sendProfile, allow)
RoundService.Init(remotes, sendProfile)
RewardService.Init(remotes)
-- Back to the Hub from anywhere (course HUD button / course-end pad). Not an escape hatch from a live tag round.
local returnToHub = remotes.ReturnToHub :: RemoteEvent
returnToHub.OnServerEvent:Connect(function(player)
	if not allow(player, "ReturnToHub", 1) or player:GetAttribute("InRound") == true then
		return
	end
	SpeedrunService.Cancel(player, "reset")
	player:SetAttribute("Racing", nil)
	player:SetAttribute("InCourse", nil)
	local pos = hubSpawnPos()
	if pos then
		SpeedrunService.Teleport(player, pos)
	end
end)
-- What a player's body is doing right now (wall run, swing...), so every other client can pose it (PeelBody.client).
local BODY_MODES: { [string]: boolean } = { swing = true, hang = true, grind = true, wall = true, slide = true, fly = true, hold = true, bonk = true, ball = true, soak = true, swim = true, cheer = true, field = true, fieldair = true, fish = true, spin = true }
for _, pose in require(ReplicatedStorage.Shared.Poses).List do BODY_MODES[pose.id] = true end
local bodyMode = remotes.BodyMode :: RemoteEvent
bodyMode.OnServerEvent:Connect(function(player, mode: any, data: any)
	if not allow(player, "BodyMode", 20) then
		return
	end
	player:SetAttribute("BodyMode", if type(mode) == "string" and BODY_MODES[mode] then mode else nil)
	player:SetAttribute("BodyData", if typeof(data) == "Vector3" or (type(data) == "number" and data == data) then data else nil)
end)
-- Combo quests were removed (they trusted a client-reported count). HUD still fires ComboReport: drain it so the
-- server never queues unhandled events.
local comboReport = remotes.ComboReport :: RemoteEvent
comboReport.OnServerEvent:Connect(function() end)

-- Board moderation for Config.Admins: ";rmtime <userId> <mapId>", ";boardban <userId>", ";unban <userId>".
local admins: { [number]: boolean } = {}
for _, id in Config.Admins do
	admins[id] = true
end
local function onChatted(player: Player, msg: string)
	local cmd, a, b = string.match(msg, "^;(%a+)%s+(%d+)%s*(%S*)")
	local userId = tonumber(a)
	if not (admins[player.UserId] and cmd and userId) then
		return
	end
	local done = false
	if cmd == "rmtime" and b and b ~= "" then
		done = DataService.RemoveTime(userId, b)
	elseif cmd == "boardban" or cmd == "unban" then
		done = DataService.SetBoardBan(userId, cmd == "boardban")
	end
	(remotes.Notify :: RemoteEvent):FireClient(player, { text = `{cmd} {userId}: {if done then "done" else "failed"}` })
end
local function hookAdmin(player: Player)
	if admins[player.UserId] then
		player.Chatted:Connect(function(msg)
			onChatted(player, msg)
		end)
	end
end
Players.PlayerAdded:Connect(hookAdmin)
for _, p in Players:GetPlayers() do
	hookAdmin(p)
end

Players.PlayerRemoving:Connect(function(p)
	buckets[p] = nil
end)

-- 2 s highlight after a void respawn in tag, so falling off is never a silent escape (P1-3).
local function flashVoid(c: Model)
	local h = Instance.new("Highlight")
	h.Name = "VoidHighlight"
	h.FillColor = Color3.fromRGB(255, 255, 255)
	h.FillTransparency = 0.5
	h.Parent = c
	task.delay(2, function()
		h:Destroy()
	end)
end

-- Fell into the cloud sea outside a course (courses handle their own instant reset on the client).
task.spawn(function()
	while true do
		task.wait(0.25)
		for _, p in Players:GetPlayers() do
			local c = p.Character
			local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
			if r and r.Position.Y < -60 and p:GetAttribute("InCourse") == nil then
				local pos = hubSpawnPos()
				if SpeedrunService.IsRunning(p) then
					-- A Hub hunt fall is a reset (back to its Start), not a random warp with the timer still running.
					local mapId = SpeedrunService.Cancel(p, "reset")
					local start = mapId and SpeedrunService.StartPart(mapId)
					pos = if start then start.Position else pos
				elseif p:GetAttribute("InRound") == true then
					pos = RoundService.SpawnPos(RoundService.CurrentArena()) -- back into the live arena, not the Hub
					flashVoid(c :: Model)
				end
				if pos then
					-- No stream request: Hub hunts start in the Hub and tag falls land in the arena the player is already in.
					r.AssemblyLinearVelocity = Vector3.zero
					r.CFrame = CFrame.new(pos + Vector3.new(0, 4, 0))
				end
			end
		end
	end
end)

-- Ship run (2026-12-11): game systems. Each service creates its own remotes in `remotes` and hooks players itself.
local ShopService = require(script.Parent.ShopService)
local ProgressService = require(script.Parent.ProgressService)
local MenuService = require(script.Parent.MenuService)
if RunService:IsStudio() then
	for name, test in {
		ShopService = ShopService._selfTest,
		ProgressService = ProgressService._selfTest,
		MenuService = MenuService._selfTest,
		PetLook = require(ReplicatedStorage.Shared.PetLook)._selfTest,
	} do
		local ok, err = pcall(test)
		if ok then
			print(`[SelfTest] {name} passed{if type(err) == "string" then ": " .. err else ""}`)
		else
			warn(`[SelfTest] {name} FAILED: {err}`)
		end
	end
end
ShopService.Init(remotes)
ProgressService.Init(remotes)
MenuService.Init(remotes)

-- Gameplay Producer (2026-12-11): Feature Library maths (Shared/FeatureMath, docs/art-revamp2/feature-library.md).
if RunService:IsStudio() then
	local ok, err = pcall(require(ReplicatedStorage.Shared.FeatureMath)._selfTest)
	if ok then
		print(`[SelfTest] FeatureMath passed: {err}`)
	else
		warn(`[SelfTest] FeatureMath FAILED: {err}`)
	end
end

-- Banana bunches (BunchService) open worlds; racing them is RaceService.
local BunchService = require(script.Parent.BunchService)
if RunService:IsStudio() then
	local ok, err = pcall(BunchService._selfTest)
	if ok then
		print(`[SelfTest] BunchService passed: {err}`)
	else
		warn(`[SelfTest] BunchService FAILED: {err}`)
	end
end
BunchService.Init(remotes)
SpeedrunService.SetWorldCheck(BunchService.CanEnter, BunchService.Missing)
require(script.Parent.RaceService).Init(remotes)

-- Gameplay Producer (2026-12-11): Level tools reachability validator (Shared/Reach): known Kite Run hops keep their verdicts.
if RunService:IsStudio() then
	local ok, err = pcall(require(ReplicatedStorage.Shared.Reach)._selfTest, Config)
	if ok then
		print(`[SelfTest] Reach passed: {err}`)
	else
		warn(`[SelfTest] Reach FAILED: {err}`)
	end
end

-- Gameplay Producer (2026-12-11): Peel Pops, Feature Library family G (temporary power-ups from fixed village fruit stands).
local PeelPopService = require(script.Parent.PeelPopService)
if RunService:IsStudio() then
	local ok, err = pcall(PeelPopService._selfTest)
	if ok then
		print(`[SelfTest] PeelPopService passed: {err}`)
	else
		warn(`[SelfTest] PeelPopService FAILED: {err}`)
	end
end
PeelPopService.Init(remotes)

-- SETS and REPS progression (SetService: SetsState, GoToRep; docs/ship/builder-sets.md).
local SetService = require(script.Parent.SetService)
if RunService:IsStudio() then
	local ok, err = pcall(SetService._selfTest)
	if ok then
		print(`[SelfTest] SetService passed: {err}`)
	else
		warn(`[SelfTest] SetService FAILED: {err}`)
	end
end
SetService.Init(remotes)
