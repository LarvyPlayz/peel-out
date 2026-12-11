--!strict
-- Peel Pops (Feature Library family G): the server half. A client reports a pickup ("take", kind); the server checks the kind,
-- that a stand of that kind (tag "PeelPop", attribute Kind) is within reach of the player's root and a rate limit, then sets the
-- replicated attributes PeelPop / PeelPopEndsAt (every client draws the look), and for Speed / SuperJump kinds also Powerup /
-- PowerupEndsAt, which Movement already reads. One Peel Pop at a time; it clears itself when it ends.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local PP = (Config :: any).PeelPops
local PeelPopService = {}
local last: { [Player]: number } = {}
local REACH = 12

local function clear(player: Player, token: number)
	if player:GetAttribute("PeelPopToken") ~= token then
		return -- a newer pop replaced it
	end
	local kind = player:GetAttribute("PeelPop")
	local def = typeof(kind) == "string" and PP.Kinds[kind]
	if def and def.powerup and player:GetAttribute("Powerup") == def.powerup then
		player:SetAttribute("Powerup", nil)
		player:SetAttribute("PowerupEndsAt", nil)
	end
	player:SetAttribute("PeelPop", nil)
	player:SetAttribute("PeelPopEndsAt", nil)
end

-- pure: may this player take `kind` from a stand at distance `dist`?
function PeelPopService.Allowed(kind: any, dist: number): boolean
	return typeof(kind) == "string" and PP.Kinds[kind] ~= nil and dist <= REACH
end

local function onTake(player: Player, kind: any)
	local now = os.clock()
	if now - (last[player] or 0) < 0.5 or typeof(kind) ~= "string" or not PP.Kinds[kind] then
		return
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return
	end
	local best = math.huge
	for _, s in CollectionService:GetTagged("PeelPop") do
		if s:GetAttribute("Kind") == kind and (s:IsA("BasePart") or s:IsA("Model")) then
			best = math.min(best, ((s :: any):GetPivot().Position - root.Position).Magnitude)
		end
	end
	if not PeelPopService.Allowed(kind, best) then
		return
	end
	last[player] = now
	local def = PP.Kinds[kind]
	local ends = workspace:GetServerTimeNow() + def.duration
	local token = (tonumber(player:GetAttribute("PeelPopToken")) or 0) + 1
	clear(player, (tonumber(player:GetAttribute("PeelPopToken")) or 0)) -- drop the previous one (and its Powerup)
	player:SetAttribute("PeelPopToken", token)
	player:SetAttribute("PeelPop", kind)
	player:SetAttribute("PeelPopEndsAt", ends)
	if def.powerup then
		player:SetAttribute("Powerup", def.powerup)
		player:SetAttribute("PowerupEndsAt", ends)
	end
	task.delay(def.duration, clear, player, token)
end

function PeelPopService.Init(remotes: Folder)
	local r = Instance.new("RemoteEvent")
	r.Name = "PeelPop"
	r.Parent = remotes
	r.OnServerEvent:Connect(function(player, action, kind)
		if action == "take" then
			onTake(player, kind)
		elseif action == "drop" then -- the client used up a one-shot pop (shield, rocket) or reset
			clear(player, tonumber(player:GetAttribute("PeelPopToken")) or 0)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		last[p] = nil
	end)
end

function PeelPopService._selfTest(): string
	local n = 0
	for k, d in PP.Kinds do
		assert(d.duration > 0 and d.name, "Peel Pop " .. k)
		assert(PeelPopService.Allowed(k, REACH) and not PeelPopService.Allowed(k, REACH + 0.1), "reach check " .. k)
		n += 1
	end
	assert(not PeelPopService.Allowed("Nope", 0), "unknown kind refused")
	return ("%d kinds"):format(n)
end

return PeelPopService
