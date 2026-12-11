--!strict
-- Music (Audio API): lobby track and in-run track, AudioPlayer -> Wire -> AudioDeviceOutput, crossfaded on SpeedrunEvent
-- started / finished / cancelled. Volume = LocalPlayer attribute SetMusicVolume (0..1, Config.Music.Volume when unset), live.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config") :: ModuleScript) :: any
local M: { Lobby: number, Run: number, Volume: number, Fade: number } = Config.Music
local player = Players.LocalPlayer
local speedrunEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SpeedrunEvent") :: RemoteEvent

local folder = Instance.new("Folder")
folder.Name = "PeelMusic"
folder.Parent = SoundService
local output = Instance.new("AudioDeviceOutput")
output.Parent = folder

local function track(id: number, name: string): AudioPlayer?
	if id <= 0 then
		return nil
	end
	local p = Instance.new("AudioPlayer")
	p.Name = name
	p.Asset = "rbxassetid://" .. id
	p.Looping = true
	p.Volume = 0
	p.Parent = folder
	local w = Instance.new("Wire")
	w.SourceInstance = p
	w.TargetInstance = output
	w.Parent = p
	return p
end
local lobby, run = track(M.Lobby, "Lobby"), track(M.Run, "Run")

local inRun = false
speedrunEvent.OnClientEvent:Connect(function(e: any)
	local kind = type(e) == "table" and e.kind
	if kind == "started" then
		if not inRun and run then
			run.TimePosition = 0 -- every run starts the track from the top
		end
		inRun = true
	elseif kind == "finished" or kind == "cancelled" then
		inRun = false
	end
end)

local function master(): number
	local v = player:GetAttribute("SetMusicVolume")
	return if type(v) == "number" and v == v then math.clamp(v, 0, 1) else M.Volume
end

local function fade(p: AudioPlayer?, on: boolean, vol: number, dt: number)
	if not p then
		return
	end
	local target = if on then vol else 0
	local step = dt * math.max(vol, 0.05) / math.max(M.Fade, 0.01)
	p.Volume = if p.Volume < target then math.min(p.Volume + step, target) else math.max(p.Volume - step, target)
	if p.Volume > 0 and not p.IsPlaying then
		p:Play()
	elseif target == 0 and p.Volume <= 0 and p.IsPlaying then
		p:Stop()
	end
end

RunService.Heartbeat:Connect(function(dt: number)
	local vol = master()
	fade(lobby, not inRun, vol, dt)
	fade(run, inRun, vol, dt)
end)
