--!strict
-- Local soundscape: one-shot cues, a 3D one-shot, and three continuous loops (wind, slide scrape, footsteps).
-- Our own cues ("@name") live in one uploaded file, cut into regions (Shared/SfxMap, made by src/art/sfx.py). The rest are the 11
-- files that ship in Studio's content/sounds; they also stand in for an "@" cue until the file has an id.

local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local SfxMap = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("SfxMap"))

-- Every Sound here plays through this group; its Volume = LocalPlayer attribute SetSfxVolume (0..1, default 1), live.
local group = Instance.new("SoundGroup")
group.Name = "PeelSfx"
group.Parent = SoundService
local function readSfxVolume()
	local v = Players.LocalPlayer:GetAttribute("SetSfxVolume")
	group.Volume = if type(v) == "number" and v == v then math.clamp(v, 0, 1) else 1
end
Players.LocalPlayer:GetAttributeChangedSignal("SetSfxVolume"):Connect(readSfxVolume)
readSfxVolume()

local ID = {
	wind = "rbxasset://sounds/action_falling.ogg",
	step = "rbxasset://sounds/action_footsteps_plastic.mp3",
	getUp = "rbxasset://sounds/action_get_up.mp3",
	jump = "rbxasset://sounds/action_jump.mp3",
	land = "rbxasset://sounds/action_jump_land.mp3",
	swim = "rbxasset://sounds/action_swim.mp3",
	boom = "rbxasset://sounds/impact_explosion_03.mp3",
	splash = "rbxasset://sounds/impact_water.mp3",
	oof = "rbxasset://sounds/oof.ogg",
	ouch = "rbxasset://sounds/ouch.ogg",
	blip = "rbxasset://sounds/volume_slider.ogg",
}

-- a cue = layered one-shots: { key, volume, pitch, delay? }
type Layer = { any }
local CUES: { [string]: { Layer } } = {
	wallKick = { { "land", 0.7, 1.1 }, { "jump", 0.25, 1.5 } }, -- pitch multiplied per chain step
	slide = { { "getUp", 0.3, 1.9 } },
	mushroom = { { "@boing", 0.75, 0.9 } },
	trampoline = { { "@boing", 0.75, 1.15 } },
	barGrab = { { "land", 0.6, 1.8 } }, -- short wooden clack
	barFling = { { "getUp", 0.45, 1.5 }, { "jump", 0.3, 1.7 } },
	grappleZip = { { "@zip", 0.55, 1 } },
	grappleRelease = { { "@whoosh", 0.5, 1.3 } },
	splitAhead = { { "blip", 0.45, 2.0 } },
	splitBehind = { { "blip", 0.35, 0.85 } },
	splitGold = { { "blip", 0.45, 2.0 }, { "blip", 0.4, 3.0, 0.07 } },
	pb = { { "@win", 0.8, 1.06 }, { "@shower", 0.4, 1, 0.3 } },
	finish = { { "@win", 0.8, 1 }, { "@claps", 0.35, 1, 0.2 } },
	medal = { { "@boom", 0.5, 1.5 }, { "@grab", 0.6, 1, 0.05 } }, -- stamp
	comboTier = { { "blip", 0.4, 1.5 }, { "blip", 0.45, 2.0, 0.06 }, { "getUp", 0.25, 1.8 } },
	comboDrop = { { "blip", 0.25, 1.5 }, { "blip", 0.22, 1.26, 0.09 }, { "blip", 0.2, 1.0, 0.18 } }, -- soft descending sigh
	tagSlap = { { "land", 1.0, 1.6 }, { "boom", 0.35, 2.3 } },
	tagHit = { { "land", 0.9, 1.3 }, { "boom", 0.3, 1.9 }, { "ouch", 0.35, 1.0, 0.05 } },
	heartbeat = { { "land", 0.5, 0.5 }, { "land", 0.38, 0.45, 0.14 } }, -- lub-dub
	bombTick = { { "blip", 0.4, 2.6 } },
	reset = { { "getUp", 0.4, 1.7 }, { "swim", 0.2, 2.2 } }, -- reset whoosh
	click = { { "@click", 0.55, 1 } },
	hover = { { "@hover", 0.3, 1 } },
	open = { { "@open", 0.5, 1 } },
	close = { { "@close", 0.4, 1 } },
	nope = { { "@nope", 0.5, 1 } },
	tick = { { "@tick", 0.4, 1 } },
	splash = { { "@splash", 0.9, 1 } },
	slip = { { "@slip", 0.7, 1 } },
	fall = { { "@fall", 0.6, 1 } },
	aura = { { "@boom", 1, 1 } },
	whoosh = { { "@whoosh", 0.6, 1 } },
	rattle = { { "@rattle", 0.8, 1 } },
	burst = { { "@burst", 0.9, 1 }, { "@shower", 0.5, 1, 0.15 } },
	shower = { { "@shower", 0.6, 1 } },
	smash = { { "@smash", 0.95, 1 } },
	cups = { { "@cups", 0.9, 1 } },
	bricks = { { "@bricks", 0.9, 1 } },
	pot = { { "@bricks", 0.7, 1.35 }, { "@smash", 0.3, 1.6 } },
	unlock = { { "@unlock", 0.75, 1 } },
	chomp = { { "@chomp", 0.8, 1 } },
	bubble = { { "@bubble", 0.7, 1 } },
	dive = { { "@dive", 0.6, 1 } },
	key = { { "@key", 0.7, 1 } },
	win = { { "@win", 0.8, 1 } },
	claps = { { "@claps", 0.6, 1 } },
	mini = { { "@mini", 0.7, 1 } },
	start = { { "blip", 0.5, 1.0 } },
	countdown = { { "blip", 0.55, 1.2 } },
	go = { { "blip", 0.6, 2.0 }, { "jump", 0.3, 1.4 } },
	powerup = { { "@grab", 0.6, 1.2 } },
	jump = { { "jump", 0.28, 1.2 } }, -- soft take-off cue
	landClack = { { "land", 0.3, 1.9 } }, -- light heel clack: a fast landing keeps flowing
	hoop = { { "blip", 0.5, 2.0 }, { "blip", 0.3, 3.0, 0.05 } }, -- bright chime, pitch multiplied per chain step
	denied = { { "blip", 0.12, 0.7 } }, -- very soft tick
}

local Sfx = {}

local function shot(key: string, volume: number, pitch: number, delay: number?, parent: Instance?)
	local function go()
		local s = Instance.new("Sound")
		local region = if string.sub(key, 1, 1) == "@" then SfxMap.Regions[string.sub(key, 2)] else nil
		if region and SfxMap.Id ~= "" then
			s.SoundId, s.PlaybackRegionsEnabled, s.PlaybackRegion = SfxMap.Id, true, region
		else
			s.SoundId = (ID :: any)[if region then "blip" else key]
		end
		s.Volume = volume
		s.PlaybackSpeed = pitch
		s.SoundGroup = group
		s.Parent = parent or SoundService
		s:Play()
		s.Ended:Once(function()
			s:Destroy()
		end)
		Debris:AddItem(if parent and parent:IsA("Attachment") then parent else s, 8) -- safety net
	end
	if delay and delay > 0 then
		task.delay(delay, go)
	else
		go()
	end
end

-- play a named cue locally; pitch/volume multipliers shape it (chains, fall speed, distance)
function Sfx.cue(name: string, pitchMul: number?, volMul: number?)
	local cue = CUES[name]
	if not cue then
		return
	end
	for _, l in cue do
		shot(l[1], l[2] * (volMul or 1), l[3] * (pitchMul or 1), l[4])
	end
end

-- same cue as a 3D sound at a world position (what other players' tags sound like)
function Sfx.cueAt(name: string, pos: Vector3, volMul: number?)
	local cue = CUES[name]
	if not cue then
		return
	end
	local att = Instance.new("Attachment")
	att.WorldPosition = pos
	att.Parent = workspace.Terrain
	for _, l in cue do
		shot(l[1], l[2] * (volMul or 1), l[3], l[4], att)
	end
end

-- landing thump: heavier falls are louder and lower
function Sfx.land(fallSpeed: number)
	local t = math.clamp((fallSpeed - 20) / 110, 0, 1)
	if t <= 0 then
		return
	end
	shot("land", 0.35 + 0.6 * t, 1.15 - 0.35 * t)
	if t > 0.6 then
		shot("boom", 0.12 * t, 2.6)
	end
end

-- major pentatonic ladder spread over two octaves of the run, so every pickup climbs; the last one gets a chord
local PENTA = { 1, 9 / 8, 5 / 4, 3 / 2, 5 / 3 }
function Sfx.playBanana(n: number, total: number)
	if total > 0 and n >= total then
		shot("@burst", 0.9, 1)
		shot("@shower", 0.6, 1, 0.1)
		return
	end
	local step = math.floor((n - 1) / math.max(total - 1, 1) * 10 + 0.5)
	shot("@grab", 0.75, 0.8 * 2 ^ (step // 5 * 0.5) * PENTA[step % 5 + 1] ^ 0.7)
end

-- equal-temperament pentatonic musical scale (0, 2, 4, 7, 9, 12, 14, 16 semitones) + sparkle chord on every 8th step
local SCALE_SEMI = { 0, 2, 4, 7, 9, 12, 14, 16 }
function Sfx.playScale(stepIndex: number, volMul: number?)
	local v = volMul or 1
	local n = math.max(1, math.floor(stepIndex))
	local idx = ((n - 1) % #SCALE_SEMI) + 1
	local pitch = 2 ^ (SCALE_SEMI[idx] / 12)
	shot("@mini", 0.6 * v, pitch)
	if n % 8 == 0 then
		-- sparkle resolution chord on the 8th step
		for i, semi in { 12, 16, 19, 24 } do
			shot("@xylo", 0.4 * v, 2 ^ (semi / 12), i * 0.028)
		end
	end
end

-- one bar of the toy xylophone: note 1..8 = a C major scale, at its place in the world
local MAJOR = { 0, 2, 4, 5, 7, 9, 11, 12 }
function Sfx.xylo(note: number, pos: Vector3)
	local att = Instance.new("Attachment")
	att.WorldPosition = pos
	att.Parent = workspace.Terrain
	shot("@xylo", 1, 2 ^ ((MAJOR[note] - 5) / 12), 0, att)
end

---------------------------------------------------------------- loops

local function loop(key: string): Sound
	local s = Instance.new("Sound")
	s.Name = "PeelLoop_" .. key
	s.SoundId = (ID :: any)[key]
	s.Looped = true
	s.Volume = 0
	s.SoundGroup = group
	s.Parent = SoundService
	return s
end
local wind, scrape, steps = loop("wind"), loop("swim"), loop("step")
local wasSliding = false

local function approach(s: Sound, vol: number, rate: number, dt: number)
	s.Volume += (vol - s.Volume) * (1 - math.exp(-rate * dt))
	if s.Volume > 0.005 and not s.IsPlaying then
		s:Play()
	elseif vol == 0 and s.Volume < 0.005 and s.IsPlaying then
		s:Stop() -- fully faded: stop cleanly
		s.Volume = 0
	end
end

-- called every frame by Juice: speed = 3D studs/s, running = sprinting on the ground, sliding = slide on the ground
function Sfx.updateLoops(dt: number, speed: number, running: boolean, sliding: boolean)
	local w = math.clamp((speed - 32) / (95 - 32), 0, 1)
	wind.PlaybackSpeed = 0.8 + 0.5 * w
	approach(wind, 0.7 * w ^ 1.3, 4, dt)

	if sliding and not wasSliding then
		scrape.TimePosition = 0 -- crisp, rhythmic start on every slide
	end
	wasSliding = sliding
	scrape.PlaybackSpeed = 1.4 + math.clamp(speed / 200, 0, 0.4)
	approach(scrape, if sliding then 0.32 else 0, if sliding then 30 else 18, dt)

	steps.PlaybackSpeed = math.clamp(speed / 20, 0.9, 2.1) -- cadence follows speed
	approach(steps, if running and not sliding then 0.4 else 0, 25, dt)
end

function Sfx.stopLoops()
	for _, s in { wind, scrape, steps } do
		s:Stop()
		s.Volume = 0
	end
	wasSliding = false
end

return Sfx
