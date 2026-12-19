--!strict
-- Music (Audio API). Every stage has its own track (Config.Music.Maps); anywhere else it is the lobby track, or the run track while a run is
-- on. Under water (LocalPlayer attribute Underwater, set by FeatureLib/Dive) the SAME track keeps playing, on the beat, through a chain that
-- takes the top off it and lets it swim: AudioPlayer -> equalizer -> chorus -> reverb -> output.
-- Volume = LocalPlayer attribute SetMusicVolume (0..1, Config.Music.Volume when unset), live. SetRadio (a map id) overrides the track.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config") :: ModuleScript) :: any
local M: { Lobby: number, Run: number, Maps: { [string]: number }, Volume: number, Fade: number } = Config.Music
local player = Players.LocalPlayer
local speedrunEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SpeedrunEvent") :: RemoteEvent

local folder = Instance.new("Folder")
folder.Name = "PeelMusic"
folder.Parent = SoundService
local function node(class: string, into: Instance?): any
	local n = Instance.new(class)
	n.Parent = folder
	if into then
		local w = Instance.new("Wire")
		w.SourceInstance, w.TargetInstance, w.Parent = n, into, n
	end
	return n
end
local output = node("AudioDeviceOutput")
local reverb = node("AudioReverb", output)
local chorus = node("AudioChorus", reverb)
local eq = node("AudioEqualizer", chorus)
reverb.DecayTime, reverb.WetLevel, reverb.DryLevel = 2.2, -80, 0
chorus.Mix, chorus.Depth, chorus.Rate = 0, 0.35, 0.35

local tracks: { [number]: AudioPlayer } = {}
local function track(id: number): AudioPlayer
	local p = tracks[id]
	if not p then
		p = node("AudioPlayer", eq)
		p.Name, p.Asset, p.Looping, p.Volume = "Track" .. id, "rbxassetid://" .. id, true, 0
		tracks[id] = p
	end
	return p
end

local inRun = false
speedrunEvent.OnClientEvent:Connect(function(e: any)
	local kind = type(e) == "table" and e.kind
	if kind == "started" then
		inRun = true
	elseif kind == "finished" or kind == "cancelled" then
		inRun = false
	end
end)

local function wanted(): number
	local radio, id = player:GetAttribute("SetRadio"), player:GetAttribute("InCourse")
	return M.Maps[radio :: any] or M.Maps[id :: any] or (if inRun then M.Run else M.Lobby)
end
local function master(): number
	local v = player:GetAttribute("SetMusicVolume")
	return if type(v) == "number" and v == v then math.clamp(v, 0, 1) else M.Volume
end

local wet = 0
RunService.Heartbeat:Connect(function(dt: number)
	local vol, now = master(), wanted()
	if now > 0 then track(now) end
	for id, p in tracks do
		local target = if id == now then vol else 0
		local step = dt * math.max(vol, p.Volume, 0.05) / math.max(M.Fade, 0.01) -- from the louder of where it is and where it goes: a step from the new volume alone took 18 s to reach 0%
		p.Volume = if vol <= 0 then 0 elseif p.Volume < target then math.min(p.Volume + step, target) else math.max(p.Volume - step, target) -- 0% is silence now, not a fade
		if p.Volume > 0 and not p.IsPlaying then
			p:Play()
		elseif target == 0 and p.Volume <= 0 and p.IsPlaying then
			p:Stop()
			p.TimePosition = 0
		end
	end
	local goal = if player:GetAttribute("Underwater") then 1 else 0
	if wet ~= goal then
		wet = if math.abs(goal - wet) < 0.01 then goal else wet + (goal - wet) * (1 - math.exp(-7 * dt))
		eq.LowGain, eq.MidGain, eq.HighGain = 4 * wet, -7 * wet, -30 * wet
		chorus.Mix = 0.45 * wet
		reverb.WetLevel = if wet > 0 then -24 + 16 * wet else -80
	end
end)
