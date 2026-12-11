-- Peelhaven (Workspace.Maps.Lobby2) is the real spawn. The old Hub and the Ship services stay as they are: this script
-- moves a fresh character from the Hub SpawnLocation onto a Lobby2 pad, points "back to the Hub" at Lobby2, and catches
-- falls off the island early. Delete this script and the Hub is the spawn again.
-- shortcut: wraps SpeedrunService.HubSpawn from outside (Main.server reads it for ReturnToHub and void falls); fold it into
-- SpeedrunService (e.g. Config.LobbyMap) the next time the Ship Producer edits that file.
local Players = game:GetService("Players")
local SpeedrunService = require(script.Parent:WaitForChild("SpeedrunService"))

local O = Vector3.new(6000, 200, 6000) -- Lobby2 origin (docs/art-revamp2/HANDOFF.md)
local FALL_Y = O.Y - 70 -- below the island's keel: nobody is standing on anything here
local LOBBY_R = 420 -- same radius WorldFX uses for the LANTERN preset

local function pads(): { BasePart }
	local maps = workspace:FindFirstChild("Maps")
	local lobby = maps and maps:FindFirstChild("Lobby2")
	local folder = lobby and lobby:FindFirstChild("Spawns")
	local out: { BasePart } = {}
	for _, s in (if folder then folder:GetChildren() else {}) do
		if s:IsA("BasePart") then
			table.insert(out, s)
		end
	end
	return out
end

local function pad(): BasePart?
	local p = pads()
	return if #p > 0 then p[math.random(#p)] else nil
end

local hubSpawn = SpeedrunService.HubSpawn
SpeedrunService.HubSpawn = function(): BasePart?
	return pad() or hubSpawn()
end

-- Upright, facing the Heartroot (the pads sit south of it).
local function place(player: Player, char: Model)
	local spot = pad()
	if not spot then
		return
	end
	local pos = spot.Position + Vector3.new(0, 4, 0)
	pcall(function()
		player:RequestStreamAroundAsync(pos)
	end)
	local r = char:FindFirstChild("HumanoidRootPart")
	if r and r:IsA("BasePart") and char.Parent then
		r.AssemblyLinearVelocity = Vector3.zero
		r.CFrame = CFrame.lookAt(pos, Vector3.new(O.X, pos.Y, O.Z))
	end
end

local function onCharacter(player: Player, char: Model)
	char:WaitForChild("HumanoidRootPart", 5)
	task.wait() -- let Roblox finish placing the body on the Hub SpawnLocation first
	-- A tag-round participant belongs in the arena (Main.server puts them back): leave them alone.
	if player:GetAttribute("InArena") == nil and player:GetAttribute("InRound") ~= true then
		place(player, char)
	end
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function(char)
		onCharacter(player, char)
	end)
	if player.Character then
		task.spawn(onCharacter, player, player.Character)
	end
end
Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do
	onPlayer(p)
end

-- Main.server only catches falls at y < -60; Peelhaven floats at y 200, so catch its falls sooner.
task.spawn(function()
	while true do
		task.wait(0.25)
		for _, p in Players:GetPlayers() do
			local c = p.Character
			local r = c and c:FindFirstChild("HumanoidRootPart")
			if c and r and r:IsA("BasePart") and p:GetAttribute("InCourse") == nil and p:GetAttribute("InRound") ~= true then
				local d = r.Position - O
				if r.Position.Y < FALL_Y and Vector3.new(d.X, 0, d.Z).Magnitude < LOBBY_R then
					place(p, c)
				end
			end
		end
	end
end)
