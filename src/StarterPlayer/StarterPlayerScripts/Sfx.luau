--!strict
-- Local soundscape: one-shot cues, a 3D one-shot, and three continuous loops (wind, slide scrape, footsteps).
-- Only the 11 files that actually ship in Studio's content/sounds are used (checked against the install on
-- 2026-12-09). swoosh.wav, electronicpingshort.wav, uuhhh.mp3 and button.wav are NOT shipped and fail to load.
-- shortcut: everything is pitch-shaped from those 11 clips with legacy Sound; move to uploaded audio on the
-- Audio API (AudioPlayer) once the game has its own SFX (roadmap §2.1 #6, Sprint 4).

local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")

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
	mushroom = { { "jump", 0.8, 1.2 }, { "blip", 0.35, 2.4, 0.04 } }, -- low round boing + sparkle ping
	trampoline = { { "jump", 0.8, 1.6 }, { "blip", 0.4, 3.0, 0.03 } }, -- brighter twang
	barGrab = { { "land", 0.6, 1.8 } }, -- short wooden clack
	barFling = { { "getUp", 0.45, 1.5 }, { "jump", 0.3, 1.7 } },
	grappleZip = { { "getUp", 0.45, 2.1 }, { "blip", 0.25, 2.8 } },
	grappleRelease = { { "jump", 0.45, 1.6 }, { "getUp", 0.3, 1.4 } },
	splitAhead = { { "blip", 0.45, 2.0 } },
	splitBehind = { { "blip", 0.35, 0.85 } },
	splitGold = { { "blip", 0.45, 2.0 }, { "blip", 0.4, 3.0, 0.07 } },
	pb = { { "blip", 0.6, 1.0 }, { "blip", 0.6, 1.26, 0.08 }, { "blip", 0.6, 1.5, 0.16 }, { "blip", 0.7, 2.0, 0.26 }, { "boom", 0.18, 2.2, 0.26 } },
	finish = { { "blip", 0.55, 1.5 }, { "blip", 0.55, 2.0, 0.09 } },
	medal = { { "land", 0.9, 0.6 }, { "boom", 0.22, 1.8 } }, -- stamp
	comboTier = { { "blip", 0.4, 1.5 }, { "blip", 0.45, 2.0, 0.06 }, { "getUp", 0.25, 1.8 } },
	comboDrop = { { "blip", 0.25, 1.5 }, { "blip", 0.22, 1.26, 0.09 }, { "blip", 0.2, 1.0, 0.18 } }, -- soft descending sigh
	tagSlap = { { "land", 1.0, 1.6 }, { "boom", 0.35, 2.3 } },
	tagHit = { { "land", 0.9, 1.3 }, { "boom", 0.3, 1.9 }, { "ouch", 0.35, 1.0, 0.05 } },
	heartbeat = { { "land", 0.5, 0.5 }, { "land", 0.38, 0.45, 0.14 } }, -- lub-dub
	bombTick = { { "blip", 0.4, 2.6 } },
	reset = { { "getUp", 0.4, 1.7 }, { "swim", 0.2, 2.2 } }, -- reset whoosh
	click = { { "blip", 0.5, 1.4 } },
	start = { { "blip", 0.5, 1.0 } },
	countdown = { { "blip", 0.55, 1.2 } },
	go = { { "blip", 0.6, 2.0 }, { "jump", 0.3, 1.4 } },
	powerup = { { "blip", 0.5, 1.6 }, { "blip", 0.4, 2.4, 0.07 } },
	jump = { { "jump", 0.28, 1.2 } }, -- soft take-off cue
	landClack = { { "land", 0.3, 1.9 } }, -- light heel clack: a fast landing keeps flowing
	hoop = { { "blip", 0.5, 2.0 }, { "blip", 0.3, 3.0, 0.05 } }, -- bright chime, pitch multiplied per chain step
	denied = { { "blip", 0.12, 0.7 } }, -- very soft tick
}

local Sfx = {}

local function shot(key: string, volume: number, pitch: number, delay: number?, parent: Instance?)
	local function go()
		local s = Instance.new("Sound")
		s.SoundId = (ID :: any)[key]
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
		for i, r in { 2, 2.5, 3, 4 } do
			shot("blip", 0.55, r * 0.9, (i - 1) * 0.035)
		end
		shot("boom", 0.16, 2.6, 0.03)
		return
	end
	local step = math.floor((n - 1) / math.max(total - 1, 1) * 10 + 0.5)
	local pitch = 0.9 * 2 ^ (step // 5) * PENTA[step % 5 + 1]
	shot("blip", 0.65, pitch)
	shot("blip", 0.2, pitch * 2, 0.02) -- octave shimmer
end

-- equal-temperament pentatonic musical scale (0, 2, 4, 7, 9, 12, 14, 16 semitones) + sparkle chord on every 8th step
local SCALE_SEMI = { 0, 2, 4, 7, 9, 12, 14, 16 }
function Sfx.playScale(stepIndex: number, volMul: number?)
	local v = volMul or 1
	local n = math.max(1, math.floor(stepIndex))
	local idx = ((n - 1) % #SCALE_SEMI) + 1
	local pitch = 2 ^ (SCALE_SEMI[idx] / 12)
	shot("blip", 0.55 * v, pitch)
	shot("blip", 0.18 * v, pitch * 2, 0.018) -- light bell shimmer
	if n % 8 == 0 then
		-- sparkle resolution chord on the 8th step
		for i, semi in { 12, 16, 19, 24 } do
			shot("blip", 0.34 * v, 2 ^ (semi / 12), i * 0.028)
		end
	end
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
