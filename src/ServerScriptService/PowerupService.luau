--!strict
-- Random power-up pickups during tag rounds. Movement script reads Player attributes Powerup / PowerupEndsAt.
local Players = game:GetService("Players")

local SpeedrunService = require(script.Parent.SpeedrunService)

local PowerupService = {}

local KINDS = {
	{ kind = "Speed", duration = 8, color = Color3.fromHex("35C6D9") },
	{ kind = "SuperJump", duration = 8, color = Color3.fromHex("B8E05A") },
}
local SPAWN_EVERY = 20
local IRON, BRASS, LANTERN_AMBER = Color3.fromHex("3C3D42"), Color3.fromHex("E5B94E"), Color3.fromHex("FFB45A")

local active = false
local pickups: { Instance } = {}
local token = 0

local function makePickup(at: BasePart, def: typeof(KINDS[1]), remote: RemoteEvent, eligible: (Player) -> boolean)
	local p = Instance.new("Part")
	p.Name = "Powerup_" .. def.kind
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.new(3, 3, 3)
	p.Material = Enum.Material.Neon
	p.Color = def.color:Lerp(Color3.new(), 0.25) -- darkened 25% (Fable T2) so the sphere keeps its shape instead of whiting out
	p.Anchored = true
	p.CanCollide = false
	p.CFrame = at.CFrame + Vector3.new(0, 3, 0)
	local light = Instance.new("PointLight")
	light.Color = def.color:Lerp(LANTERN_AMBER, 0.5)
	light.Range = 8
	light.Brightness = 0.8
	light.Parent = p
	-- Festival lantern on a pole (Fable C1 B3/T2): the glowing globe stands on an iron pole + brass foot, under an iron cap + equator band. Spots sit 3
	-- above their deck and the globe 3 above the spot, so the deck is 6 below the globe centre. Visual only; destroyed with `p`.
	for _, t in {
		{ name = "LanternPole", size = Vector3.new(4.5, 0.35, 0.35), y = -3.75, color = IRON, mat = Enum.Material.SmoothPlastic },
		{ name = "LanternFoot", size = Vector3.new(0.2, 1.6, 1.6), y = -5.9, color = BRASS, mat = Enum.Material.Metal },
		{ name = "LanternCap", size = Vector3.new(0.3, 1.3, 1.3), y = 1.5, color = IRON, mat = Enum.Material.SmoothPlastic },
		{ name = "LanternBand", size = Vector3.new(0.22, 3.08, 3.08), y = 0, color = IRON, mat = Enum.Material.SmoothPlastic },
	} do
		local d = Instance.new("Part")
		d.Name, d.Shape, d.Size = t.name, Enum.PartType.Cylinder, t.size
		d.CFrame = p.CFrame * CFrame.new(0, t.y, 0) * CFrame.Angles(0, 0, math.rad(90)) -- cylinder axis → vertical
		d.Color, d.Material = t.color, t.mat
		d.Anchored, d.CanCollide, d.CanTouch, d.CanQuery = true, false, false, false
		d.Parent = p
	end
	local taken = false
	p.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		-- Ranked runners never grab power-ups, even in the frames before the round drops them.
		if taken or not player or SpeedrunService.IsRunning(player) or not eligible(player) then
			return
		end
		taken = true
		p:Destroy()
		local endsAt = workspace:GetServerTimeNow() + def.duration
		player:SetAttribute("Powerup", def.kind)
		player:SetAttribute("PowerupEndsAt", endsAt)
		remote:FireClient(player, { kind = def.kind, duration = def.duration })
		task.delay(def.duration, function()
			if player:GetAttribute("PowerupEndsAt") == endsAt then
				player:SetAttribute("Powerup", nil)
				player:SetAttribute("PowerupEndsAt", nil)
			end
		end)
	end)
	p.Parent = (at.Parent :: Instance).Parent -- the arena map, not the spawn folder, so pickups never become spawn spots
	table.insert(pickups, p)
end

-- arenaId = RoundService.CurrentArena(), passed in (RoundService requires this module, so no require back). A map
-- without PowerupSpawns simply gets no pickups.
function PowerupService.Start(remote: RemoteEvent, eligible: (Player) -> boolean, arenaId: string?)
	local maps = workspace:FindFirstChild("Maps")
	local map = maps and maps:FindFirstChild(arenaId or "Hub")
	local spots = map and map:FindFirstChild("PowerupSpawns")
	if not spots then
		return
	end
	active = true
	token += 1
	local my = token
	task.spawn(function()
		while active and token == my do
			local list: { BasePart } = {}
			for _, s in spots:GetChildren() do
				if s:IsA("BasePart") then
					table.insert(list, s)
				end
			end
			local alive = 0
			for _, pk in pickups do
				alive += if pk.Parent then 1 else 0
			end
			if #list > 0 and alive < 4 then
				makePickup(list[math.random(#list)], KINDS[math.random(#KINDS)], remote, eligible)
			end
			task.wait(SPAWN_EVERY)
		end
	end)
end

function PowerupService.Stop()
	active = false
	for _, p in pickups do
		p:Destroy()
	end
	table.clear(pickups)
	for _, pl in Players:GetPlayers() do
		pl:SetAttribute("Powerup", nil)
		pl:SetAttribute("PowerupEndsAt", nil)
	end
end

return PowerupService
