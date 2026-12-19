--!strict
-- Movement feel: FOV by speed, speed lines, landing camera dip, honest combo + heat tiers, rim callouts,
-- 1P/3P camera mode, wall-kick camera roll, acting first-person pill hands, grapple rope beam, local SFX (via Sfx).
-- Movement.client calls bind/unbind/addMove/land/onJump/denied/setCrouch/onWallKick/onMonkeyBar/setGrapple/onReset/toggleCameraMode
-- and listens to BounceFired(launchVel) and ResetRequested().
-- WorldFX calls triggerBounce on pad touch and listens to BurstFired(kind: "banana" | "tag", pos).
-- HUD calls onGrab/onTag/markRunStart/requestReset/burst and listens to ComboChanged(combo), ComboEnded(peak),
-- CalloutFired(text, color), HeatChanged(tier), ResetFired(mapId).
-- Player attribute FirstPerson mirrors the camera mode.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Skins = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Skins"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))
local Cam = Config.Camera
local ComboCfg = Config.Combo

local Juice = {
	FlareHits = Instance.new("BindableEvent"),
	RefreshAirAction = Instance.new("BindableEvent"),
	SlideChanged = Instance.new("BindableEvent"),
	slideHeld = false,
	wallSide = 1, -- WallRun: 1 = the wall is on the body's right
	gravityGrounded = false, -- GravityField: feet on the surface
	Combo = 0,
	Heat = 0, -- 0..4: combo tiers at 5 / 10 / 15 / 20
	ComboChanged = Instance.new("BindableEvent"),
	ComboEnded = Instance.new("BindableEvent"), -- (peak: number) once per combo, when it resets
	CalloutFired = Instance.new("BindableEvent"), -- (text: string, color: Color3) rim-of-screen callouts
	HeatChanged = Instance.new("BindableEvent"), -- (tier: number)
	BounceFired = Instance.new("BindableEvent"),
	BurstFired = Instance.new("BindableEvent"), -- (kind: string, pos: Vector3) -> WorldFX
	AirAction = Instance.new("BindableEvent"), -- fresh jump after grapple, coyote and wall checks
	ResetFired = Instance.new("BindableEvent"), -- (mapId: string) Movement did an instant reset -> HUD re-arms
	ResetRequested = Instance.new("BindableEvent"), -- HUD (fell off) -> Movement performs the reset
	RescueRequested = Instance.new("BindableEvent"), -- back to the last solid ground, race still on (Bunches)
	wideReach = false, -- swinging, or flying off a swing: bunches reach further for you (Bunches)
	BananaPull = {} :: { [Instance]: Vector3 }, -- HUD writes magnet offsets per banana hitbox, WorldFX applies them
}

local hum: Humanoid? = nil
local root: BasePart? = nil
local crouching = false
local crouchOffset = 0
local dip = 0
local dipTarget = 0 -- dip chases this (no one-frame onset)
local eyeY = 0 -- smoothed vertical eye position
local eyeLag = 0
local fovKick = 0
local fovSnapUntil = 0
local groundTime = 0
local stillTime = 0
local player = Players.LocalPlayer

local vmParams = RaycastParams.new() -- hands pull in when the nose is against a wall
vmParams.FilterType = Enum.RaycastFilterType.Exclude
vmParams.RespectCanCollide = true

---------------------------------------------------------------- camera mode (V toggles)

local firstPerson = Cam.DefaultFirstPerson
local externalCameraOwner: string? = nil
local viewmodelHiddenBy: { [string]: boolean } = {}
local lastBananaStepAt = -math.huge
local bananaStep = 0

local function isViewmodelHidden(): boolean
	for _, hidden in viewmodelHiddenBy do
		if hidden then
			return true
		end
	end
	return false
end

local ARM_NAMES: { [string]: boolean } = {
	LeftUpperArm = true,
	LeftLowerArm = true,
	LeftHand = true,
	RightUpperArm = true,
	RightLowerArm = true,
	RightHand = true,
	["Left Arm"] = true,
	["Right Arm"] = true,
}

local function setAvatarArmsHidden(hide: boolean)
	local char = player.Character
	if not char then
		return
	end
	for _, d in char:GetDescendants() do
		if d:IsA("BasePart") and d.Parent and (ARM_NAMES[d.Name] or ARM_NAMES[d.Parent.Name]) then
			d.LocalTransparencyModifier = if hide then 1 else 0
		end
	end
end

function Juice.setExternalCamera(owner: string?)
	externalCameraOwner = owner
	if firstPerson then setAvatarArmsHidden(owner == nil or owner == "Gravity") end -- those cameras look at the body from outside; Gravity can look out of its eyes
end

function Juice.getExternalCamera(): string?
	return externalCameraOwner
end

function Juice.setViewmodelHidden(owner: string, hidden: boolean)
	if hidden then
		viewmodelHiddenBy[owner] = true
	else
		viewmodelHiddenBy[owner] = nil
	end
end

function Juice.playMusicalStep(stepIndex: number)
	Sfx.playScale(stepIndex)
end

-- Selective glistening sparkle aura for collectibles and hero items.
function Juice.addGlint(part: BasePart, color: Color3?): ParticleEmitter
	local existing = part:FindFirstChild("PeelGlint")
	if existing and existing:IsA("ParticleEmitter") then
		return existing
	end
	local c = color or Color3.fromRGB(255, 240, 168)
	local e = Instance.new("ParticleEmitter")
	e.Name = "PeelGlint"
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.45, c),
		ColorSequenceKeypoint.new(1, c),
	})
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.35, 0.48),
		NumberSequenceKeypoint.new(1, 0),
	})
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0.12),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Lifetime = NumberRange.new(0.65, 1.15)
	e.Rate = 3.5
	e.Speed = NumberRange.new(0.35, 1.0)
	e.SpreadAngle = Vector2.new(180, 180)
	e.RotSpeed = NumberRange.new(-120, 120)
	e.LightEmission = 0.85
	e.LightInfluence = 0.1
	e.LockedToPart = true
	e.Parent = part
	return e
end

local function applyCameraMode()
	player.CameraMode = Enum.CameraMode.Classic
	-- order matters: never let Min exceed Max mid-change
	if firstPerson then
		player.CameraMinZoomDistance = 0.5
		player.CameraMaxZoomDistance = 0.5
	else
		player.CameraMaxZoomDistance = Cam.ThirdPersonDist + 2
		player.CameraMinZoomDistance = Cam.ThirdPersonDist - 2
	end
	setAvatarArmsHidden(firstPerson)
	player:SetAttribute("FirstPerson", firstPerson)
end

function Juice.toggleCameraMode()
	firstPerson = not firstPerson
	applyCameraMode()
end

function Juice.baseFov(): number
	return if firstPerson then Cam.BaseFOV else Cam.BaseFOV * Cam.ThirdPersonFOV
end

function Juice.isFirstPerson(): boolean
	return firstPerson
end

---------------------------------------------------------------- callouts

local lastCallout: { [string]: number } = {}
local function callout(text: string, color: Color3, cooldown: number?)
	local now = os.clock()
	if cooldown and now - (lastCallout[text] or -math.huge) < cooldown then
		return
	end
	lastCallout[text] = now
	Juice.CalloutFired:Fire(text, color)
end

---------------------------------------------------------------- combo: honest + heat tiers

local HEAT_COLORS: { [number]: Color3 } = {
	[0] = Color3.fromHex("69CDB9"),
	[1] = Color3.fromHex("FFBE93"),
	[2] = Color3.fromHex("F47D67"),
	[3] = Color3.fromHex("65DFF2"),
	[4] = Color3.fromHex("A09CF5"),
}
local HEAT_CALLOUTS = { "NICE!", "SPICY!", "ON FIRE!", "BANANAS!!" }
-- chaining these IS the skill, so repeats still count
local CHAIN_MOVES: { [string]: boolean } = { walljump = true, monkeybar = true, bounce = true }
local lastMoveKind: string? = nil

local function setHeat(tier: number)
	if tier == Juice.Heat then
		return
	end
	local up = tier > Juice.Heat
	Juice.Heat = tier
	Juice.HeatChanged:Fire(tier)
	if up and tier > 0 then
		callout(HEAT_CALLOUTS[tier], HEAT_COLORS[tier])
		Sfx.cue("comboTier", 1 + tier * 0.08)
	end
end

local function setCombo(n: number)
	if Juice.Combo == n then
		return
	end
	local peak = Juice.Combo
	Juice.Combo = n
	Juice.ComboChanged:Fire(n)
	if n == 0 then
		lastMoveKind = nil
		if peak >= 2 then
			Juice.ComboEnded:Fire(peak)
		end
	end
	setHeat(math.min(n // 5, 4))
end

local function dropCombo(silent: boolean)
	if Juice.Combo >= 10 and not silent then
		Sfx.cue("comboDrop")
	end
	setCombo(0)
end

function Juice.unbindCombo() -- something ended the streak (fell in the water)
	dropCombo(false)
end

---------------------------------------------------------------- wall-kick roll + hand pulses

local roll = 0 -- radians, chases rollTarget
local rollTarget = 0 -- set by a wall kick, decays to 0
local shake = 0
local bank = 0
function Juice.setCameraTilt(deg: number)
	bank = math.rad(deg)
end

function Juice.bump(amount: number)
	shake = math.max(shake, amount)
end

function Juice.setMeteorSlam(on: boolean)
	player:SetAttribute("MeteorSlam", if on then true else nil)
end

-- Observe Movement's action, including its touch button and menu input priority.
task.spawn(function()
	local movement = script.Parent:WaitForChild("Movement")
	local slide = movement:WaitForChild("PeelMovement"):WaitForChild("Slide") :: InputAction
	local function changed(on: boolean)
		Juice.slideHeld = on
		Juice.SlideChanged:Fire(on)
	end
	slide.Pressed:Connect(function() changed(true) end)
	slide.Released:Connect(function() changed(false) end)
	UserInputService.WindowFocusReleased:Connect(function()
		if Juice.slideHeld then changed(false) end
	end)
end)

function Juice.windRibbon(part: BasePart, x: number): () -> ()
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position = Vector3.new(x, 0.23, 0), Vector3.new(x, -0.23, 0)
	a.Parent, b.Parent = part, part
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a, b
	trail.Color = ColorSequence.new(Color3.fromHex("48E5C2"), Color3.fromHex("5BE7FF"))
	trail.LightEmission, trail.Lifetime = 0.45, 0.25
	trail.WidthScale, trail.Transparency = NumberSequence.new(1, 0), NumberSequence.new(0.22, 1)
	trail.FaceCamera, trail.Parent = true, part
	return function()
		trail:Destroy()
		a:Destroy()
		b:Destroy()
	end
end
local kickSide = 1 -- +1 = wall on the right hand side, -1 = left
local kickPulse = 0
local kickChain = 0
local lastKickAt = -math.huge
local bouncePulse = 0
local grabPulse = 0
local slapPulse = 0
local landPulse = 0
local barHolding = false
local barLift = 0
local grip = 0
local prevVy = 0
local fastTime = 0
local runStartAt = -math.huge
local lastSlideAt = -math.huge

function Juice.onWallKick(wallNormal: Vector3)
	local d = workspace.CurrentCamera.CFrame.RightVector:Dot(wallNormal) -- <0: wall on the right (normal points left)
	rollTarget = -math.clamp(d, -1, 1) * math.rad(Cam.WallRollDeg) -- +roll tilts CCW: away from a right-hand wall
	kickSide = if d < 0 then 1 else -1
	kickPulse = 1
	local now = os.clock()
	kickChain = if now - lastKickAt < 0.8 then math.min(kickChain + 1, 6) else 0
	lastKickAt = now
	Sfx.cue("wallKick", 1 + kickChain * 0.065) -- rising pitch across a chain
end

-- forward-declared: addMove is defined below
local addMove: (kind: string, chain: number?) -> ()

function Juice.meteorRebound(vel: Vector3): Vector3
	if not player:GetAttribute("MeteorSlam") then return vel end
	Juice.setMeteorSlam(false)
	Juice.bump(0.72)
	if root then Juice.BurstFired:Fire("rebound", root.Position - Vector3.yAxis * 2) end
	return Vector3.new(vel.X, vel.Y * 1.45, vel.Z)
end

function Juice.triggerBounce(vel: Vector3, style: string?)
	-- SoftBounce enters here through F.launch. WorldFX consumes the slam on pads.
	if style == "Mushroom" then
		vel = Juice.meteorRebound(vel)
		if root then root.AssemblyLinearVelocity = vel end
	end
	-- bigger launches sing higher; trampolines get a brighter twang than mushrooms
	Sfx.cue(if style == "Trampoline" then "trampoline" else "mushroom", 1 + math.clamp(vel.Y / 300, 0, 0.25) + math.random() * 0.04)
	bouncePulse = 1
	addMove("bounce")
	Juice.BounceFired:Fire(vel)
end

function Juice.onMonkeyBar(holding: boolean)
	if holding == barHolding then
		return
	end
	barHolding = holding
	Sfx.cue(if holding then "barGrab" else "barFling", 1 + math.random() * 0.06)
end

-- rope: the physics RopeConstraint is invisible; this beam draws it from the right hand (1P) or the root (3P)
local ropeBeam = Instance.new("Beam")
ropeBeam.Name = "PeelRope"
ropeBeam.Color = ColorSequence.new(Color3.fromHex("7F9A3F"), Color3.fromHex("8A6A3C")) -- a vine, not a laser
ropeBeam.Transparency, ropeBeam.LightInfluence = NumberSequence.new(0), 1
ropeBeam.Width0, ropeBeam.Width1 = Config.Grapple.RopeThickness, Config.Grapple.RopeThickness
ropeBeam.FaceCamera = true
ropeBeam.Segments = 1
ropeBeam.LightEmission = 0
ropeBeam.Enabled = false
local ropeTarget: Attachment? = nil
local ropeRoot: Attachment? = nil

-- Movement: target = the attachment on the grapple point (nil = released), rootAtt = 3P fallback origin
function Juice.setGrapple(target: Attachment?, rootAtt: Attachment?)
	if target and not ropeTarget then
		Sfx.cue("grappleZip")
	elseif not target and ropeTarget then
		Sfx.cue("grappleRelease")
	end
	local fist = root and root.Parent and root.Parent:FindFirstChild("RightHand")
	ropeTarget, ropeRoot = target, (fist and fist:FindFirstChild("Grip") :: Attachment?) or rootAtt
	ropeBeam.Attachment1 = target
	ropeBeam.Enabled = target ~= nil
end

-- where the swing hangs from, nil when not swinging (PeelBody poses the body along the rope)
function Juice.getGrapplePoint(): Vector3?
	return if ropeTarget then ropeTarget.WorldPosition else nil
end

function Juice.bind(h: Humanoid, r: BasePart)
	hum, root = h, r
	local char = r.Parent :: Model
	task.defer(Juice.cutArms)
	char:GetAttributeChangedSignal("Skin"):Connect(function() task.delay(0.2, Juice.cutArms) end) -- after the new pieces arrive
	crouching, crouchOffset, dip, dipTarget = false, 0, 0, 0
	eyeY = r.Position.Y
	vmParams.FilterDescendantsInstances = { r.Parent :: Instance }
	applyCameraMode() -- respawn keeps the chosen mode
	-- Sfx owns our own footsteps / jump / landing / wind: mute the default character sounds for the local character only
	local function mute(c: Instance)
		if c:IsA("Sound") and (c.Name == "Running" or c.Name == "Landing" or c.Name == "FreeFalling" or c.Name == "Jumping") then
			c.Volume = 0
		end
	end
	for _, c in r:GetChildren() do
		mute(c)
	end
	r.ChildAdded:Connect(mute) -- dies with the character
end

-- arriving somewhere (world travel, restart): look where the body looks, from behind it
local function lookAhead()
	task.wait(0.12)
	local r, cam = root, workspace.CurrentCamera
	if r and externalCameraOwner == nil and cam.CameraType == Enum.CameraType.Custom then
		local f = r.CFrame.LookVector
		cam.CFrame = CFrame.lookAt(r.Position - f * 13 + Vector3.yAxis * 4, r.Position + f * 6)
	end
end
player:GetAttributeChangedSignal("InCourse"):Connect(function() task.spawn(lookAhead) end)
Juice.ResetFired.Event:Connect(function() task.spawn(lookAhead) end)

function Juice.unbind()
	hum, root = nil, nil
	barHolding = false
	Juice.setGrapple(nil, nil)
	Sfx.stopLoops()
	dropCombo(true)
end

-- chain: optional streak count (hoop chime climbs with it)
addMove = function(kind: string, chain: number?)
	local now = os.clock()
	groundTime, stillTime = 0, 0
	fovKick = math.max(fovKick, Cam.MoveKickFOV)
	if kind == "slide" then
		Sfx.cue("slide", 1 + math.random() * 0.08)
		lastSlideAt = now
		if now - runStartAt < 0.25 then
			callout("PERFECT START!", Color3.fromRGB(120, 255, 140), 2)
		end
	elseif kind == "hoop" then
		Sfx.cue("hoop", 1 + math.min(chain or 0, 8) * 0.06)
		bouncePulse = math.max(bouncePulse, 0.5)
	elseif (kind == "walljump" or kind == "grapple") and prevVy < -85 then
		callout("CLUTCH SAVE!", Color3.fromRGB(0, 230, 255), 5)
	end
	-- honest combo: the same move twice in a row only refreshes the timer (chains of kicks / bars / bounces still count)
	local repeated = kind == lastMoveKind and not CHAIN_MOVES[kind]
	lastMoveKind = kind
	if not repeated then
		setCombo(Juice.Combo + 1)
	end
end
Juice.addMove = addMove

local FLOW_LAND_SPEED = 36 -- flat studs/s: faster landings clack instead of dipping

-- flatSpeed (optional): horizontal speed at touchdown
function Juice.land(fallSpeed: number, flatSpeed: number?)
	if flatSpeed and flatSpeed > FLOW_LAND_SPEED then
		if fallSpeed > 20 then -- same floor as Sfx.land: no clack on step-downs
			Sfx.cue("landClack", 1 + math.random() * 0.08)
		end
		return
	end
	local t = math.clamp((fallSpeed - Cam.LandDipMinFall) / (Cam.LandDipMaxFall - Cam.LandDipMinFall), 0, 1)
	if t > 0 then
		dipTarget = -Cam.LandDipMax * (0.3 + 0.7 * t)
		landPulse = math.max(landPulse, 0.4 + 0.6 * t)
	end
	Sfx.land(fallSpeed)
end

-- jump take-off: soft cue + <=1 FOV nudge (not a combo move)
function Juice.onJump()
	Sfx.cue("jump", 1 + math.random() * 0.06)
	fovKick = math.max(fovKick, 1)
end

-- a refused wall kick
function Juice.denied()
	Sfx.cue("denied")
end

function Juice.setCrouch(on: boolean)
	crouching = on
end
function Juice.isCrouching(): boolean
	return crouching
end

-- HUD: the run clock just started (stepping off the pad); a slide within 0.25 s either side = PERFECT START
function Juice.markRunStart()
	local now = os.clock()
	runStartAt = now
	if now - lastSlideAt < 0.25 then
		callout("PERFECT START!", Color3.fromRGB(120, 255, 140), 2)
	end
end

function Juice.onGrab()
	grabPulse = 1
end

function Juice.onTag(role: string)
	if role == "tagger" then
		slapPulse = 1
		fovKick = math.max(fovKick, 9)
		shake = math.max(shake, 0.35)
		Sfx.cue("tagSlap")
	else
		shake = math.max(shake, 0.8)
		fovKick = -5
		Sfx.cue("tagHit")
	end
end

function Juice.burst(kind: string, pos: Vector3)
	if kind == "banana" then
		local now = os.clock()
		if now - lastBananaStepAt <= 1.5 then
			bananaStep = (bananaStep % 8) + 1
		else
			bananaStep = 1
		end
		lastBananaStepAt = now
		Sfx.playScale(bananaStep, 0.45)
	end
	Juice.BurstFired:Fire(kind, pos)
end

function Juice.requestReset()
	Juice.ResetRequested:Fire()
end

-- Movement just teleported us back to the pad: crisp 80 ms FOV snap + whoosh, wipe every pulse, tell HUD
function Juice.onReset(mapId: string)
	bank = 0
	Juice.setMeteorSlam(false)
	fovSnapUntil = os.clock() + 0.08
	workspace.CurrentCamera.FieldOfView = Juice.baseFov() - 10
	fovKick, roll, rollTarget, dip, dipTarget, shake = 0, 0, 0, 0, 0, 0
	kickPulse, bouncePulse, landPulse, kickChain = 0, 0, 0, 0
	Sfx.cue("reset")
	dropCombo(true)
	Juice.ResetFired:Fire(mapId)
end

---------------------------------------------------------------- speed lines

local gui = Instance.new("ScreenGui")
gui.Name = "PeelSpeedLines"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = -1
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

type Line = { frame: Frame, angle: number, r: number, rate: number }
local lines: { Line } = {}
local function resetLine(l: Line, r: number)
	l.angle = math.random() * math.pi * 2
	l.r = r
	l.rate = 0.7 + math.random() * 0.6
	l.frame.Rotation = math.deg(l.angle)
end
for _ = 1, Cam.SpeedLineCount do
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.BorderSizePixel = 0
	f.Parent = gui
	local l: Line = { frame = f, angle = 0, r = 0, rate = 1 }
	resetLine(l, 0.45 + math.random() * 0.5)
	table.insert(lines, l)
end

RunService.RenderStepped:Connect(function(dt: number)
	local camera = workspace.CurrentCamera
	local speed = 0
	local h, r = hum, root
	if h and r and h.Parent and h.Health > 0 then
		local v = r.AssemblyLinearVelocity
		speed = Vector3.new(v.X, 0, v.Z).Magnitude
		prevVy = v.Y
		local grounded = h.FloorMaterial ~= Enum.Material.Air

		-- combo reset: on the ground (not sliding) too long, or stopped
		if Juice.Combo > 0 then
			groundTime = if grounded and not crouching then groundTime + dt else 0
			stillTime = if speed < ComboCfg.StopSpeed then stillTime + dt else 0
			if groundTime > ComboCfg.GroundGrace or stillTime > ComboCfg.StopGrace then
				dropCombo(false)
			end
		end

		-- SPEED DEMON: 80+ studs/s held for a full second
		fastTime = if speed >= 80 then fastTime + dt else 0
		if fastTime >= 1 then
			fastTime = 0
			callout("SPEED DEMON!", Color3.fromRGB(255, 225, 40), 8)
		end

		Sfx.updateLoops(dt, v.Magnitude, grounded and not crouching and speed > 6, grounded and crouching)

		-- camera offset: slide crouch + landing dip (Juice is the only writer of CameraOffset)
		local k = 1 - math.exp(-14 * dt)
		crouchOffset += ((if crouching then -Cam.SlideCameraDrop else 0) - crouchOffset) * k
		dipTarget *= math.exp(-Cam.DipRecover * dt)
		dip += (dipTarget - dip) * (1 - math.exp(-Cam.DipFollow * dt))
		-- smoothed eye: step-ups, seams, hip bounce and kick onsets ease in instead of hitting the screen raw
		local y = r.Position.Y
		if math.abs(y - eyeY) > Cam.EyeSnap then
			eyeY = y -- teleport or respawn
		end
		-- ground only: in the air it pinned the eye at a clamp and swung a full stud around every jump apex
		if grounded then
			eyeY += (y - eyeY) * (1 - math.exp(-Cam.EyeFollowGround * dt))
			eyeLag = math.clamp(eyeY - y, -Cam.EyeLagDown, Cam.EyeLagUp)
		else
			eyeLag *= math.exp(-Cam.EyeFollowAir * dt)
		end
		local lag = eyeLag
		eyeY = y + lag
		if externalCameraOwner == nil then
			h.CameraOffset = Vector3.new(0, crouchOffset + dip + lag, 0)
		else
			h.CameraOffset = Vector3.zero
		end
	else
		Sfx.updateLoops(dt, 0, false, false)
	end

	-- FOV (held low for 80 ms after a reset, then springs back; yielded to external cameras)
	fovKick *= math.exp(-6 * dt)
	if externalCameraOwner == nil and os.clock() >= fovSnapUntil then
		local t = math.clamp((speed - Cam.FOVSpeedMin) / (Cam.FOVSpeedMax - Cam.FOVSpeedMin), 0, 1)
		local rush = if Cam.MaxFOVBoost > 0 then math.clamp((speed - Cam.FOVSpeedMax) / (Cam.RushSpeed - Cam.FOVSpeedMax), 0, 1) else 0
		local target = Juice.baseFov() + Cam.MaxFOVBoost * t * t * (3 - 2 * t) + Cam.RushFOV * rush + fovKick
		camera.FieldOfView += (target - camera.FieldOfView) * (1 - math.exp(-Cam.FOVLerp * dt))
	end

	-- speed lines, tinted by combo heat
	local intensity = math.clamp((speed - Cam.SpeedLinesMin) / (Cam.SpeedLinesFull - Cam.SpeedLinesMin), 0, 1)
	gui.Enabled = intensity > 0
	if intensity <= 0 then
		return
	end
	local lineColor = if Juice.Heat > 0 then Color3.new(1, 1, 1):Lerp(HEAT_COLORS[Juice.Heat], 0.7) else Color3.new(1, 1, 1)
	local size = gui.AbsoluteSize
	local half = size.Magnitude * 0.5
	local center = size * 0.5
	for _, l in lines do
		l.r += dt * (1.2 + 2 * intensity) * l.rate
		if l.r > 1 then
			resetLine(l, 0.45 + math.random() * 0.1)
		end
		local dir = Vector2.new(math.cos(l.angle), math.sin(l.angle))
		local p = center + dir * (l.r * half)
		l.frame.Position = UDim2.fromOffset(p.X, p.Y)
		l.frame.Size = UDim2.fromOffset(30 + 90 * intensity, 2)
		l.frame.BackgroundColor3 = lineColor
		-- fade in from the inner edge, out at the screen edge
		local edgeFade = math.clamp((1 - l.r) * 4, 0, 1) * math.clamp((l.r - 0.45) * 6, 0, 1)
		l.frame.BackgroundTransparency = 1 - intensity * 0.6 * edgeFade
	end
end)

---------------------------------------------------------------- first-person arms + rope beam + camera roll

-- The arms you see: a forearm and one of three hands (ReplicatedStorage.Assets.Hands, art/blender/w3/hands6.py), in the colours of the skin
-- you wear. A hand's origin is the wrist, fingers along -Z, back up, thumb to the middle.
local HAND_SIZE = 0.62 -- those models against the life-size body
local ARM_SIZE = 0.84 -- of life size, at full distance
local vmScale = Cam.ViewmodelScale -- arms are drawn this fraction of size AND distance: same pixels, cannot reach walls

local hands = Instance.new("Model")
hands.Name = "PeelHands"
type Arm = { name: string, parts: { { p: BasePart, size: Vector3, rel: CFrame, kind: string? } } }
local function makeArm(side: string): Arm
	local anchor = Instance.new("Part") -- carries the heat trail and the rope's end; also the arm's pose
	anchor.Name = side
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch, anchor.CastShadow = true, false, false, false, false
	anchor.Transparency, anchor.Size = 1, Vector3.one * 0.05
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Name, a1.Name = "Tip", "Wrist"
	a0.Position, a1.Position = Vector3.new(0, 0, -0.1), Vector3.new(0, 0, 0.1)
	a0.Parent, a1.Parent = anchor, anchor
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime, trail.LightEmission = 0.14, 0.35
	trail.Transparency = NumberSequence.new(0.72, 1)
	trail.Enabled = false
	trail.Parent = anchor
	anchor.Parent = hands
	local arm: Arm = { name = side, parts = {} }
	return arm
end
-- (re)cut the arms from the skin being worn
local function fillArm(arm: Arm, char: Model)
	for _, a in arm.parts do a.p:Destroy() end
	arm.parts = {}
	local lib = game:GetService("ReplicatedStorage"):WaitForChild("Assets"):WaitForChild("Hands")
	local side = string.sub(arm.name, 1, 1)
	local function art(n: string): { BasePart } -- what the skin hangs on that part of the body, biggest first
		local part, list = char:FindFirstChild(arm.name .. n), {}
		for _, p in (if part then part:GetChildren() else {}) do if p:IsA("BasePart") and p.Name == "Art" then table.insert(list, p) end end
		table.sort(list, function(x, y) return x.Size.Magnitude > y.Size.Magnitude end)
		return list
	end
	local function add(src: BasePart, like: BasePart, size: Vector3, rel: CFrame, kind: string?, light: number?)
		local c = src:Clone()
		for _, d in c:GetChildren() do d:Destroy() end
		c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow, c.LocalTransparencyModifier, c.Transparency = true, false, false, false, false, 0, 0
		c.Color, c.Material, c.Reflectance = like.Color:Lerp(Color3.new(), 0.1):Lerp(Color3.new(1, 1, 1), light or 0), like.Material, like.Reflectance
		c.Parent = hands
		table.insert(arm.parts, { p = c, size = size, rel = rel, kind = kind })
	end
	local lower, palm = art("LowerArm"), art("Hand")
	if #lower == 0 or #palm == 0 then return end
	local function model(name: string, like: BasePart, at: CFrame, kind: string?)
		for _, p in (lib:WaitForChild(name) :: Model):GetChildren() do
			if p:IsA("BasePart") then
				local rel = at * p.CFrame
				add(p, like, p.Size * HAND_SIZE, CFrame.new(rel.Position * HAND_SIZE) * rel.Rotation, kind, if p.Name == "Pad" then 0.4 else 0)
			end
		end
	end
	if char:GetAttribute("Slouch") then model("H_Arm" .. side, lower[1], CFrame.new(0, 0, 2.5)) -- a monkey: the furry one
	else add(lower[1], lower[1], lower[1].Size * 1.55, CFrame.new(0, 0, 0.72) * CFrame.Angles(math.rad(90), 0, 0)) end
	for i = 2, #lower do add(lower[i], lower[i], lower[i].Size * Vector3.new(1.5, 1.3, 1.5), CFrame.new(0, 0, 0.16) * CFrame.Angles(math.rad(90), 0, 0)) end -- wristbands
	for _, k in { "Open", "Fist", "Flat" } do model("H_" .. k .. side, palm[1], CFrame.identity, k) end
end
local leftArm, rightArm = makeArm("Left"), makeArm("Right")
local function cutArms()
	local char = player.Character
	if char then
		fillArm(leftArm, char)
		fillArm(rightArm, char)
	end
end
local leftHand, rightHand = hands:FindFirstChild("Left") :: BasePart, hands:FindFirstChild("Right") :: BasePart
local outline = Instance.new("Highlight")
outline.FillTransparency = 1
outline.OutlineColor = Color3.fromRGB(40, 30, 35)
outline.DepthMode = Enum.HighlightDepthMode.Occluded
outline.Parent = hands

Juice.HeatChanged.Event:Connect(function(tier: number)
	for _, hand in { leftHand, rightHand } do
		local trail = hand:FindFirstChildOfClass("Trail")
		if trail then
			trail.Enabled = tier >= 2
			trail.Color = ColorSequence.new(HEAT_COLORS[tier])
		end
	end
	outline.OutlineColor = if tier > 0 then HEAT_COLORS[tier]:Lerp(Color3.new(0, 0, 0), 0.6) else Color3.fromRGB(40, 30, 35)
end)

local handTip = rightHand:FindFirstChild("Tip") :: Attachment

local bobPhase, runAmt, lean, heading = 0, 0, 0, 0
type Hand = { pos: Vector3, rot: Vector3 }
local eased: { [number]: Hand } = { [-1] = { pos = Vector3.new(-0.6, -1.6, -1), rot = Vector3.zero }, [1] = { pos = Vector3.new(0.6, -1.6, -1), rot = Vector3.zero } }

-- Where a hand wants to be, in camera space at full size (x right, y up, -z ahead), and its pitch / yaw / roll in degrees. One body, one
-- set of ideas: pump when you run, fly up when you jump, flail when you fall, trail when you slide, sweep when you swim, reach for a wall.
local function wantHand(side: number, v: Vector3, up: number, speed: number, grounded: boolean): (Vector3, Vector3, string)
	local ride = player:GetAttribute("Ride")
	local t = os.clock()
	if ride == "Dive" then
		local w = math.clamp(v.Magnitude / 20, 0.25, 1)
		local k = 0.5 + 0.5 * math.sin(t * (2.6 + 3.4 * w)) -- 0 = stretched out ahead, 1 = swept back
		return Vector3.new(side * (0.22 + 0.72 * k), -0.5 - 0.22 * k, -1.62 + 0.62 * k), Vector3.new(6, side * (4 - 44 * k), side * -20 * k), "Flat"
	elseif ride == "wallrun" and side == Juice.wallSide then
		return Vector3.new(side * 0.95, -0.28 + 0.05 * math.sin(bobPhase * 2), -1.2), Vector3.new(58, side * -8, side * 78), "Flat"
	elseif crouching then
		return if side > 0 then Vector3.new(0.5, -0.66, -1.5) else Vector3.new(-0.86, -0.82, -1.02), if side > 0 then Vector3.new(24, 14, -12) else Vector3.new(-12, 24, 34), if side > 0 then "Open" else "Flat"
	elseif not grounded then
		if up > 2 then return Vector3.new(side * 0.74, -0.62 + math.min(up, 60) * 0.004, -1.28), Vector3.new(38, side * -8, side * -24), "Open" end
		local f = math.clamp(-up / 60, 0, 1)
		return Vector3.new(side * (0.72 + 0.3 * f), -0.8 + 0.42 * f + 0.05 * f * math.sin(t * 17 + side), -1.22), Vector3.new(26 + 34 * f + 8 * f * math.sin(t * 15 + side * 2), side * -14 * f, side * (-20 - 44 * f)), if f > 0.2 then "Flat" else "Open"
	end
	local breath = 0.015 * math.sin(t * 2.1 + side)
	local idle, idleRot = Vector3.new(side * 0.66, -1.06 + breath, -1.14), Vector3.new(14, side * 14, side * -8)
	local q = math.sin(bobPhase + (if side > 0 then 0 else math.pi))
	local fwd = math.max(q, 0)
	local run = Vector3.new(side * (0.6 - 0.2 * fwd), -0.98 + 0.36 * fwd - 0.12 * math.max(-q, 0), -1.06 - 0.4 * q)
	local runRot = Vector3.new(30 + 34 * q, side * (10 + 22 * fwd), side * -58)
	return idle:Lerp(run, runAmt), idleRot:Lerp(runRot, runAmt), "Open"
end

-- after the gravity camera (Camera + 2), so the hands sit in the view you really get
RunService:BindToRenderStep("PeelCameraRoll", Enum.RenderPriority.Camera.Value + 3, function(dt: number)
	local camera = workspace.CurrentCamera
	local h, r = hum, root
	local v = if r then r.AssemblyLinearVelocity else Vector3.zero
	local speed = Vector3.new(v.X, 0, v.Z).Magnitude
	-- roll about the look axis only: LookVector is unchanged, so the default camera's yaw/pitch never fights it
	local dir = if speed > 6 then math.atan2(v.X, v.Z) else heading
	local turn = (dir - heading + math.pi) % (2 * math.pi) - math.pi
	heading = dir
	local into = math.clamp(turn / math.max(dt, 1 / 240) / 3, -1, 1) * math.clamp(speed / 30, 0, 1)
	lean += (into * math.rad(Cam.TurnRoll) - lean) * (1 - math.exp(-5 * dt))
	rollTarget *= math.exp(-Cam.WallRollDecay * dt)
	roll += (bank + rollTarget - roll) * (1 - math.exp(-Cam.RollFollow * dt))
	shake *= math.exp(-10 * dt)
	if externalCameraOwner == nil then
		local jitter = if shake > 0.01 then (math.random() - 0.5) * shake * 0.12 else 0
		if math.abs(roll + lean) > 1e-4 or jitter ~= 0 then
			camera.CFrame *= CFrame.Angles(0, 0, roll + lean + jitter)
		end
		if shake > 0.01 then -- positional shake only: the camera rebuilds its position every frame, so nothing drifts
			camera.CFrame += (camera.CFrame.RightVector * (math.random() - 0.5) + camera.CFrame.UpVector * (math.random() - 0.5)) * shake * 0.25
		end
	end

	local eyes = externalCameraOwner == nil or externalCameraOwner == "Gravity"
	local hideVM = isViewmodelHidden() or not eyes or player:GetAttribute("Cutscene") == true
	if firstPerson and not hideVM then
		setAvatarArmsHidden(true)
	end
	local showHands = firstPerson and not hideVM and not player:GetAttribute("WorldMenuOpen") and h ~= nil and r ~= nil and h.Parent ~= nil and h.Health > 0
	if ropeBeam.Parent ~= camera then
		ropeBeam.Parent = camera
	end
	local a0 = if showHands then handTip else ropeRoot
	if ropeBeam.Attachment0 ~= a0 then
		ropeBeam.Attachment0 = a0
	end
	if not (showHands and h and r) then
		hands.Parent = nil
		return
	end
	hands.Parent = camera

	local field = player:GetAttribute("Ride") == "Gravity"
	local upV = if field then r.CFrame.UpVector else Vector3.yAxis
	local rise = v:Dot(upV)
	speed = (v - upV * rise).Magnitude
	local grounded = if field then Juice.gravityGrounded else h.FloorMaterial ~= Enum.Material.Air
	runAmt += ((if grounded then math.clamp((speed - 5) / 16, 0, 1) else 0) - runAmt) * (1 - math.exp(-11 * dt))
	bobPhase += dt * math.clamp(speed, 0, 46) * 0.42
	kickPulse *= math.exp(-9 * dt)
	bouncePulse *= math.exp(-6 * dt)
	grabPulse *= math.exp(-11 * dt)
	slapPulse *= math.exp(-9 * dt)
	landPulse *= math.exp(-8 * dt)
	barLift += ((if barHolding then 1 else 0) - barLift) * (1 - math.exp(-18 * dt))
	grip += ((if ropeTarget then 1 else 0) - grip) * (1 - math.exp(-16 * dt))
	local bp, lift, gp, sp, lp = bouncePulse, barLift, grabPulse, slapPulse, landPulse

	local cf = camera.CFrame
	local nearMin = (math.abs(camera.NearPlaneZ) + 0.12) / 1.4 -- never behind the near clip plane
	local vm = math.max(Cam.ViewmodelScale, nearMin)
	local wallHit = workspace:Raycast(cf.Position, cf.LookVector * 1.2, vmParams)
	if wallHit then
		vm = math.max(math.min(vm, wallHit.Distance / 2.2), nearMin) -- nose against a wall: pull the hands in further
	end
	vmScale += (vm - vmScale) * (1 - math.exp(-30 * dt))
	-- where the rope goes, in camera space (clamped in front so the gripping hand never leaves the view)
	local ropeDir = Vector3.new(0.35, 0.55, -1).Unit
	local target = ropeTarget
	if target then
		local d = cf:VectorToObjectSpace(target.WorldPosition - cf.Position)
		if d.Magnitude > 0.1 then
			d = d.Unit
			ropeDir = Vector3.new(math.clamp(d.X, -0.6, 0.7), math.clamp(d.Y, -0.2, 0.8), math.min(d.Z, -0.5)).Unit
		end
	end
	for side = -1, 1, 2 do
		local hand = if side < 0 then leftHand else rightHand
		local kick = if side == kickSide then kickPulse else 0
		local right = if side > 0 then 1 else 0
		local pos, rot, kind = wantHand(side, v, rise, speed, grounded)
		-- lift: both hands overhead on a monkey bar; bp: hands fling out on a bounce; gp: right hand swipes in (pickup);
		-- sp: right hand slaps forward (tag); lp: both hands brace down on a hard landing
		pos += Vector3.new(side * (0.12 * kick + 0.2 * bp - 0.3 * lift + 0.1 * lp) - right * (0.4 * gp + 0.3 * sp), 0.3 * kick + 0.2 * bp + 1.7 * lift - 0.28 * lp + right * (0.35 * gp + 0.26 * sp), -0.3 * kick + 0.3 * lift - right * (0.3 * gp + 0.7 * sp))
		rot += Vector3.new(25 * kick + 12 * bp + 60 * lift - 22 * lp, right * 34 * gp, side * -22 * bp)
		local e = eased[side]
		local k = 1 - math.exp(-20 * dt)
		e.pos, e.rot = e.pos:Lerp(pos, k), e.rot:Lerp(rot, k)
		local handCF = cf * CFrame.new(e.pos * vmScale) * CFrame.Angles(math.rad(e.rot.X), math.rad(e.rot.Y), math.rad(e.rot.Z))
		if grip > 0.01 then -- both hands reach up the rope, right hand leading, pointing along it
			local reach = (ropeDir * (if side > 0 then 1.6 else 1.25) + Vector3.new(side * 0.14, -0.66, 0)) * vmScale
			local gripCF = cf * CFrame.lookAt(reach, reach + ropeDir + Vector3.new(side * -0.75, 0.75, 0)) * CFrame.Angles(0, 0, side * math.rad(-76)) -- elbows low and out to the sides, the middle of the view stays free
			handCF = handCF:Lerp(gripCF, grip)
		end
		hand.CFrame = handCF
		local k2 = vmScale * ARM_SIZE
		if grip > 0.5 or lift > 0.5 then kind = "Fist" elseif lp > 0.3 then kind = "Flat" end
		for _, a in (if side < 0 then leftArm else rightArm).parts do
			a.p.Size = a.size * k2
			a.p.CFrame = handCF * CFrame.new(0, 0, 0.16 * vmScale) * CFrame.new(a.rel.Position * k2) * a.rel.Rotation
			if a.kind then a.p.Transparency = if a.kind == kind then 0 else 1 end
		end
	end
end)

applyCameraMode()
Juice.cutArms = cutArms

return Juice
