--!strict
--[[
	PEEL OUT movement (client). Tunables live in ReplicatedStorage.Shared.Config.

	CONTROLS
	  Move            WASD / left stick / thumbstick       hold LeftShift to sprint (touch + gamepad always sprint)
	  Jump            Space / ButtonA / jump button        in air touching a wall (or within 6 ticks of it) = reference wall kick;
	                                                       a face can't be kicked again until you kick another (normal . last < 0.66)
	                                                       just after leaving a ledge = coyote jump; pressed just before landing = buffered
	                                                       while grappling = release with fling
	  Slide (hold)    C or LeftCtrl / ButtonB / SLIDE      while moving; lasts while held (drag 1/s); held/pressed in air = slides on landing
	                                                       body collides only up to the root top (fits 3.6-stud gaps); you
	                                                       stay low (camera, pose, collision) until there is headroom to stand
	  Grapple (hold)  E / ButtonX / GRAB                   swing on the GrapplePoint ringed on screen; release = fling
	  Restart run     R / DPadUp / RESET                   instant local reset to the pad, then fires Remotes.SpeedrunReset
  Camera          V / CAM                              toggle first / third person (Juice.toggleCameraMode)
	  Ladders         TrussParts, native climbing          jumping off counts toward the combo
	  Monkey bars     fly into a "MonkeyBar"-tagged part   instant reference hop (flat x0.9, up 24.4, + camera look)
	  Ice             "IceSurface" tag or Ice material     slippy: accel and drag x0.1, top speed x1.2

	  No mantles, vaults or wall climbing (owner): a fresh jump press kicking off a wall is the only upward wall action.

	  Ground, air, jump, slide, wall kick/slide, bars and pads follow the v6 port (docs/movement-v6-port.md) and
	  tick at a fixed Config.Ground.Tick. Swing-ring (grapple) releases and hoops fly on Config.LegacyArc.

	Touch buttons only show when UserInputService.PreferredInput == Touch.
	Power-ups read from Player attributes: Powerup ("Speed"|"SuperJump"), PowerupEndsAt (server time).
	Walls opt out of wall jump with CollectionService tag "NoWallJump" or attribute WallJump = false.
	Walls opt into same-wall repeats with tag "StickyWall" or attribute StickyWall = true.
	Bounce pads: WorldFX calls Juice.triggerBounce → Juice.BounceFired → this script syncs its air state.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local MoveMath = require(Shared:WaitForChild("MoveMath"))
local Charms = require(Shared:WaitForChild("Charms")) -- four of them live here; without the charm every hook leaves the numbers as they are
local Juice = require(script.Parent:WaitForChild("Juice"))

local Ground, Momentum, Air, Jump, LA = Config.Ground, Config.Momentum, Config.Air, Config.Jump, Config.LegacyArc
local Slide, WJ, G, P = Config.Slide, Config.WallJump, Config.Grapple, Config.Powerups
local Ice, MB, LH = Config.Ice, Config.MonkeyBar, Config.LaunchHoop
local ICE_GRIP = table.clone(WJ) -- Ice Grip: the same wall rules, a longer hang
ICE_GRIP.SlideTicks = math.round(WJ.SlideTicks * Charms.num("IceGrip"))
local SPRING_TIME = 0.6 -- s after a slide in which the jump still counts as the first one (Spring Heels)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local HState = Enum.HumanoidStateType
local UP = Vector3.yAxis

type Grapple = {
	point: BasePart,
	target: Attachment,
	rope: RopeConstraint,
	force: VectorForce,
	align: AlignOrientation,
	startedAt: number,
	targetLen: number,
}

type State = {
	char: Model,
	hum: Humanoid,
	root: BasePart,
	rootAtt: Attachment,
	conns: { RBXScriptConnection },
	baseJumpPower: number,
	baseJumpHeight: number,
	baseHipHeight: number,
	jumpMult: number,
	grounded: boolean,
	leftGroundAt: number,
	jumpedSinceGround: boolean,
	jumpPressedAt: number,
	lastJumpRequest: number,
	airVel: Vector3,
	lastAirVY: number,
	tick: number, -- fixed ticks since spawn (wall coyote / wall slide count ticks, not seconds)
	lastWallHit: { part: BasePart, normal: Vector3, raw: Vector3, tick: number }?, -- wall coyote: last wall touched while airborne (raw = contact normal)
	wallSlide: MoveMath.WallSlide, -- reference wall hang (MoveMath.wallSlideTick)
	barInside: { [BasePart]: boolean }, -- monkey-bar triggers the body is inside (a hop fires on entry)
	sliding: boolean,
	lowProfile: boolean, -- slide collision profile active (outlives the slide while there is no headroom)
	tall: { BasePart }, -- collidable body parts above the root top: no collision while lowProfile
	standBase: CFrame, -- root space: thin box just above the root top with the standing footprint...
	standFoot: Vector3,
	standHeight: number, -- ...swept up this far must be clear to stand (HeadArea)
	slideStartedAt: number,
	slideDir: Vector3,
	slideEntry: Vector3, -- flat travel direction the slide started on: steering bends around it (max 90 deg), never circles
	slideSpeed: number,
	grapple: Grapple?,
	lastRing: BasePart?, ringFree: number, -- the ring you just let go of, and when it may catch you again
	aimTimer: number,
	aimTarget: BasePart?,
	slideAirSince: number, -- when a slide went briefly airborne (crest/bump)
	slideTrack: AnimationTrack?,
	slidePressedAt: number, -- Slide pressed in the air: slide on landing if within Slide.BufferTime (or still held)
	lastSlideImpulse: number, -- slide start impulse has its own cooldown
	springUntil: number, -- Spring Heels: a jump before this is the first one after a slide
	slideN: Vector3, -- smoothed ground normal while sliding
	lastPos: Vector3?,
	legacyArc: boolean, -- authored launch in flight: air uses Config.LegacyArc until landing or a wall kick
	lastWallKick: number,
	lastWallNormal: Vector3?, -- normal of the last kick (cleared on landing)
	kickPressedAt: number, -- buffered wall kick
	wish: Vector3, -- this frame's move input, cached at the top of step() (MoveDirection is stale inside input handlers)
	stuck: number, -- consecutive air frames physics stopped us short of airVel
	heading: Vector3, -- low-passed ground travel direction for MoveMath.groundTick (zero = unseeded)
	moveDir: Vector3?, -- last tick's Humanoid:Move direction, re-applied every frame (nil = default controls steer)
	touchdown: boolean, -- Humanoid entered Landed since the last tick (high fps can land and re-jump between ticks)
	freshFrame: boolean, -- first tick of this frame: physics has moved since our last write, so position/velocity sensors are real
	hoopAt: { [BasePart]: number }, -- per-hoop cooldown
	hoopChain: number, -- hoops since last landing
}

local state: State? = nil

-- Player input, read straight from the control module every frame. Humanoid.MoveDirection can't be used: the default
-- controls only call Humanoid:Move when input CHANGES, and airStep points MoveDirection at our velocity every frame,
-- so MoveDirection read back our own velocity (air steering barely worked, and after a landing you kept running the
-- old way until you pressed a new key). Measured: W+D held in the air read (0.26, -0.96) instead of (0.71, -0.71).
-- Default player scripts now run on the Input Action System (no PlayerModule:GetControls()), so poll the
-- engine's own MoveAction (Direction2D: X = right, Y = forward) for keyboard, gamepad and touch alike.
local moveAction: InputAction? = nil
local forwardOnly = false -- this frame's move input is W / stick straight up only (reference slide break)
task.spawn(function()
	local pm = game:GetService("StarterPlayer"):WaitForChild("PlayerModule", 30)
	local ctx = pm and pm:WaitForChild("InputContexts", 10)
	local char = ctx and ctx:WaitForChild("CharacterContext", 10)
	moveAction = char and char:WaitForChild("MoveAction", 10) :: any
	if not moveAction then
		warn("[Movement] MoveAction not found; falling back to Humanoid.MoveDirection")
	end
end)
local function readWish(hum: Humanoid): Vector3
	if moveAction then
		local mv: Vector2 = moveAction:GetState()
		forwardOnly = mv.Y > 0.1 and math.abs(mv.X) < 0.05
		if mv.Magnitude < 0.01 then
			return Vector3.zero
		end
		-- yaw-only basis: rotating by the full camera CFrame shrinks forward by cos(pitch) but not strafe
		local look = workspace.CurrentCamera.CFrame.LookVector
		local f = Vector3.new(look.X, 0, look.Z)
		if f.Magnitude < 0.01 then
			return Vector3.zero
		end
		f = f.Unit
		local w = Vector3.new(-f.Z, 0, f.X) * mv.X + f * mv.Y
		return if w.Magnitude > 0.01 then w.Unit * math.min(mv.Magnitude, 1) else Vector3.zero
	end
	forwardOnly = false
	local md = hum.MoveDirection
	return Vector3.new(md.X, 0, md.Z)
end
local slideHeld = false

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = true -- ignore bananas, triggers, etc.

local overlapParams = OverlapParams.new()
overlapParams.FilterType = Enum.RaycastFilterType.Exclude
overlapParams.RespectCanCollide = true

---------------------------------------------------------------- helpers

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function capFlat(v: Vector3, max: number): Vector3
	return if v.Magnitude > max then v.Unit * max else v
end

local SKIN, SHRINK = 0.2, 0.1
local BODY_SIZE = Vector3.new(2, 3.5, 1) - Vector3.one * (SHRINK * 2) -- shrunk so resting contact is not "already overlapping"
local BODY_UP = Vector3.new(0, 0.45, 0) -- box spans root -1.2 … root +2.1 (legs excluded: the Humanoid steps those)
local LOW_SIZE = Vector3.new(2, 2.3, 1) - Vector3.one * (SHRINK * 2) -- slide profile: root -1.2 … root +0.9 (root top)
local LOW_UP = Vector3.new(0, -0.15, 0)

local function isCharacterPart(inst: Instance): boolean
	local model = inst:FindFirstAncestorOfClass("Model")
	return model ~= nil and model:FindFirstChildOfClass("Humanoid") ~= nil
end

-- the body collision box (slide profile while lowProfile): clampVelocity's sweep and findWall's contact casts
local function bodyBox(s: State): (CFrame, Vector3)
	local low = s.lowProfile
	return CFrame.new(s.root.Position + (if low then LOW_UP else BODY_UP)) * s.root.CFrame.Rotation, if low then LOW_SIZE else BODY_SIZE
end

-- Zero-clip primitive (v5 §2.1): returns v with any motion that would enter geometry this frame removed,
-- plus the first surface it was clamped against. Never adds speed; a wall or lip never adds lift.
local function clampVelocity(s: State, v: Vector3, dt: number): (Vector3, RaycastResult?)
	local cf, size = bodyBox(s)
	local first: RaycastResult? = nil
	for _ = 1, 2 do -- 2 passes: slide along one wall, then stop in the crease of a corner
		local speed = v.Magnitude
		if speed < 1 then
			break
		end
		local hit = workspace:Blockcast(cf, size, v * ((speed * dt + SKIN) / speed), rayParams)
		if not hit or isCharacterPart(hit.Instance) then
			break -- other players are never clamped against: tag needs real contact
		end
		local n = hit.Normal
		local isFloor = n.Y >= 0.7
		if math.abs(n.Y) < 0.7 then -- wall or ledge edge: act horizontally only, so a lip can never convert speed into lift
			local nf = flat(n)
			if nf.Magnitude < 0.05 then
				break
			end
			n = nf.Unit
		end
		local into = -v:Dot(n)
		if into <= 0 or (isFloor and into * dt <= 1) then
			break -- floors belong to the Humanoid; only step in when a fall would cross > 1 stud this frame
		end
		local allowed = math.max(hit.Distance - SKIN, 0) / dt * (into / speed) -- approach speed that lands exactly on the skin
		if allowed >= into then
			break
		end
		v += n * (into - allowed)
		first = first or hit
	end
	return v, first
end

local function powerupActive(kind: string): boolean
	if player:GetAttribute("Powerup") ~= kind then
		return false
	end
	local ends = player:GetAttribute("PowerupEndsAt")
	return typeof(ends) ~= "number" or workspace:GetServerTimeNow() < ends
end

local function speedMult(): number
	return (if powerupActive("Speed") then P.SpeedMult else 1) * (if player:GetAttribute("Soaked") then 0.72 else 1) -- Soaked: HydroWater
end

local function isWall(result: RaycastResult?): BasePart?
	if not result then
		return nil
	end
	local part = result.Instance
	if not part:IsA("BasePart") or math.abs(result.Normal.Y) > WJ.MaxNormalY then
		return nil
	end
	if CollectionService:HasTag(part, "NoWallJump") or part:GetAttribute("WallJump") == false then
		return nil
	end
	local model = part:FindFirstAncestorOfClass("Model")
	if model and model:FindFirstChildOfClass("Humanoid") then
		return nil -- other players aren't walls
	end
	return part
end

local WALL_DIRS: { Vector3 } = {}
for i = 0, 7 do
	local a = i * math.pi / 4
	table.insert(WALL_DIRS, Vector3.new(math.cos(a), 0, math.sin(a)))
end

-- reference same-face rule (strict): N . lastKickN < 0.66. StickyWall surfaces (ours) allow repeats.
local function canKickWall(s: State, part: BasePart, normal: Vector3): boolean
	return MoveMath.kickAllowed(normal, s.lastWallNormal, WJ)
		or CollectionService:HasTag(part, "StickyWall")
		or part:GetAttribute("StickyWall") == true
end

-- walls in contact (body box cast ContactReach in 8 directions): the wall of any kind and the kickable wall you push
-- into hardest (MoveMath.pickWall; nearest when not moving), plus every contact normal (for the wall slide)
local function findWall(s: State): (BasePart?, Vector3, BasePart?, Vector3, { Vector3 }, Vector3)
	-- yaw-free square footprint: the facing-rotated 2x1 body box left 0.4-0.9 studs of air to a wall the character
	-- was physically pressed against (root 1.8 from the face), so corner kicks were refused
	local cf0, size0 = bodyBox(s)
	local cf, size = CFrame.new(cf0.Position), Vector3.new(size0.Z, size0.Y, size0.Z) -- fits the body at any yaw (Blockcast skips parts it starts inside)
	local contacts: { MoveMath.Contact }, normals = {}, {}
	for _, d in WALL_DIRS do
		local r = workspace:Blockcast(cf, size, d * WJ.ContactReach, rayParams)
		local part = isWall(r)
		if part and r then
			local n = flat(r.Normal).Unit
			table.insert(contacts, { part = part, n = n, raw = r.Normal, dist = r.Distance, kickable = canKickWall(s, part, n) })
			table.insert(normals, n)
		end
	end
	local into = s.airVel + s.wish * Air.WishCap
	local a, k = MoveMath.pickWall(contacts, into, false), MoveMath.pickWall(contacts, into, true)
	return a and a.part, if a then a.n else Vector3.zero, k and k.part, if k then k.n else Vector3.zero, normals, if k then k.raw else Vector3.zero
end

local function applyJumpPower(s: State, now: number)
	local m = if powerupActive("SuperJump") then P.SuperJumpMult else 1
	if now < s.springUntil and Charms.has("SpringHeels") then
		m *= Charms.num("SpringHeels")
	end
	if m ~= s.jumpMult then
		s.jumpMult = m
		s.hum.JumpHeight = s.baseJumpHeight * m
		s.hum.JumpPower = s.baseJumpPower * math.sqrt(m) -- height scales with v^2
	end
end

local function isIce(part: BasePart?): boolean
	return part ~= nil and (part.Material == Enum.Material.Ice or CollectionService:HasTag(part, "IceSurface"))
end

local function groundRay(s: State): RaycastResult?
	return workspace:Raycast(s.root.Position, Vector3.new(0, -(s.baseHipHeight + 3), 0), rayParams)
end

local function onIce(s: State, ground: RaycastResult?): boolean
	return s.hum.FloorMaterial == Enum.Material.Ice or (ground ~= nil and isIce(ground.Instance))
end

local function resetWall(s: State)
	s.lastWallNormal, s.wallSlide.ticks = nil, 0
end

local function takeOff(s: State, now: number, airVel: Vector3, jumped: boolean)
	s.grounded = false
	s.leftGroundAt = now
	s.airVel = airVel
	s.jumpedSinceGround = jumped
	s.heading = Vector3.zero
	s.springUntil = math.min(s.springUntil, now + 0.1) -- one jump only; not at once, the Humanoid may still be about to read the height
end

---------------------------------------------------------------- slide collision profile

-- Reference slide capsule (1 u tall) + HeadArea clearance. HipHeight stays put (lowering it drops the Humanoid into
-- Freefall), so the low profile switches off collision on the body parts above the root top: what still collides is
-- root + LowerTorso, feet .. root top. Client-only on purpose: the owning client simulates its own character, and the
-- server decides tags by distance and bananas by swept position, so nothing server-side reads body collision.
-- Respawn needs no undo: a new character comes with fresh parts and a fresh State.
local function setLow(s: State, low: boolean)
	s.lowProfile = low
	for _, p in s.tall do
		p.CanCollide = not low
	end
end

-- HeadArea: sweep the standing footprint up from just above the root top; anything but another player blocks standing
local function headroomClear(s: State): boolean
	if s.standHeight <= 0 then
		return true
	end
	local cf = s.root.CFrame
	local hit = workspace:Blockcast(cf * s.standBase, s.standFoot, cf.UpVector * s.standHeight, rayParams)
	return hit == nil or isCharacterPart(hit.Instance)
end

-- stand up (collision, camera, pose) if there is headroom
local function tryStand(s: State): boolean
	if not headroomClear(s) then
		return false
	end
	setLow(s, false)
	Juice.setCrouch(false)
	if s.slideTrack then
		s.slideTrack:Stop(0.15)
	end
	return true
end

-- spawn pose: collidable parts reaching above the root top, and the footprint/height of the standing body over it
local function captureProfile(s: State)
	local root = s.root
	local top = root.Size.Y / 2
	local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, d in s.char:GetDescendants() do
		if d:IsA("BasePart") and d ~= root and d.CanCollide then
			local cf, h = root.CFrame:ToObjectSpace(d.CFrame), d.Size / 2
			local plo, phi = Vector3.one * math.huge, -Vector3.one * math.huge
			for _, c in { Vector3.new(1, 1, 1), Vector3.new(1, 1, -1), Vector3.new(1, -1, 1), Vector3.new(1, -1, -1) } do
				for _, sgn in { 1, -1 } do
					local p = cf * (h * c * sgn)
					plo, phi = plo:Min(p), phi:Max(p)
				end
			end
			if phi.Y > top + 0.05 then
				table.insert(s.tall, d)
				lo, hi = lo:Min(plo), hi:Max(phi)
			end
		end
	end
	if #s.tall == 0 then
		return
	end
	s.standBase = CFrame.new((lo.X + hi.X) / 2, top + 0.1, (lo.Z + hi.Z) / 2)
	s.standFoot = Vector3.new(math.max(hi.X - lo.X - 0.2, 0.5), 0.1, math.max(hi.Z - lo.Z - 0.2, 0.5))
	s.standHeight = hi.Y - (top + 0.15)
end

---------------------------------------------------------------- slide

local function endSlide(s: State, now: number, why: string?)
	if not s.sliding then
		return
	end
	player:SetAttribute("SlideEnd", string.format("%s after %.2fs at %.0f", why or "other", now - s.slideStartedAt, s.slideSpeed)) -- debug readout for tuning
	s.sliding = false
	s.heading = Vector3.zero
	tryStand(s) -- under a ceiling the low profile (collision, camera, pose) stays until step() finds headroom
end

local function trySlide(s: State, now: number, landing: boolean?)
	if s.sliding or s.grapple then
		return
	end
	local v = flat(s.root.AssemblyLinearVelocity)
	if landing and v.Magnitude < s.airVel.Magnitude then
		v = s.airVel -- the Humanoid can eat some speed on touchdown; the landing slide keeps what you flew in with
	end
	local speed = v.Magnitude
	if speed < (if landing then Slide.LandingMinSpeed else Slide.StartSpeed) then
		return
	end
	local g = groundRay(s)
	local dir = v.Unit
	if landing and g and g.Normal.Y < 1 - Slide.DownhillMinNormalDrop and g.Normal.Y >= 0.7 then
		-- reference landing on any slope: the full incoming velocity (fall included) projected onto the floor, x1.2
		local v3 = v + UP * math.min(s.lastAirVY, 0)
		local p = v3 - g.Normal * v3:Dot(g.Normal)
		if flat(p).Magnitude > 0.5 then
			dir, speed = flat(p).Unit, p.Magnitude * Slide.DownhillLandMult
		end
	end
	s.sliding = true
	s.slideStartedAt = now
	s.slideDir, s.slideEntry = dir, dir
	s.slideN = if g then g.Normal else UP
	if speed <= Slide.ImpulseMaxSpeed * speedMult() and now - s.lastSlideImpulse >= Slide.ImpulseCooldown then
		speed += Slide.Impulse
		s.lastSlideImpulse = now
	end
	s.slideSpeed = math.min(speed, Momentum.MaxSpeed)
	setLow(s, true)
	Juice.setCrouch(true)
	Juice.addMove("slide")
	if s.slideTrack then
		s.slideTrack:Play(0.08)
	end
	player:SetAttribute("SlideStart", math.floor(s.slideSpeed)) -- debug readout for tuning
end

local function updateSlide(s: State, dt: number, now: number)
	local hum, root = s.hum, s.root
	s.springUntil = now + SPRING_TIME
	local v = root.AssemblyLinearVelocity

	-- ground plane under us: slides follow it (downhill velocity points down the slope, so gravity never fights us)
	local ground = groundRay(s)
	s.slideN = s.slideN:Lerp(if ground then ground.Normal else UP, 1 - math.exp(-Slide.NormalSmooth * dt)).Unit
	local n = s.slideN -- low-passed: seams and lips no longer flip the slide direction in one frame
	local ice = onIce(s, ground)
	local along = s.slideDir - n * s.slideDir:Dot(n)
	along = if along.Magnitude > 0.01 then along.Unit else s.slideDir

	-- hit something: compare real 3D speed along the slide (flat speed under-reads on slopes)
	if now - s.slideStartedAt > 0.12 and v:Dot(along) < s.slideSpeed * 0.4 then
		endSlide(s, now, "blocked")
		return
	end

	-- reference SlideBreakThreshold: forward-only input pointing away from the entry line ends the slide
	if forwardOnly and s.wish:Dot(s.slideEntry) < Slide.BreakDot then
		endSlide(s, now, "break")
		return
	end

	local sinSlope = -along.Y -- >0 downhill, <0 uphill: one law both ways (uphill decelerates at DownhillAccel x sin)
	local drag = Slide.Resistance * (if ice then Ice.ResistanceMult else 1)
	s.slideSpeed = math.clamp((s.slideSpeed + sinSlope * Slide.DownhillAccel * dt) * math.exp(-drag * dt), 0, Momentum.MaxSpeed)
	s.slideDir = MoveMath.steer(s.slideDir, s.slideSpeed, s.wish, Slide.SteerAccel, dt, s.slideEntry)

	if s.slideSpeed < Slide.StopSpeed then
		endSlide(s, now, "slowed")
		return
	end

	local v2, hit = clampVelocity(s, along * s.slideSpeed, dt)
	if hit and v2:Dot(along) < s.slideSpeed * Slide.BlockFrac then
		endSlide(s, now, "blocked") -- stopped BEFORE the impact, not one frame after it
		root.AssemblyLinearVelocity = Vector3.new(v2.X, v.Y, v2.Z)
		return
	end
	-- drive the humanoid along the slide so its controller agrees with us
	hum.WalkSpeed = s.slideSpeed
	local slideMove = s.slideDir
	s.moveDir = slideMove
	hum:Move(slideMove, false)
	-- flat ground: leave Y to the Humanoid's hip spring
	root.AssemblyLinearVelocity = Vector3.new(v2.X, if math.abs(along.Y) < 0.03 then v.Y else v2.Y, v2.Z)
end

---------------------------------------------------------------- grapple

-- Grapple target cursor: a screen-space ring that glides toward the current target and
-- snaps on with a pop (Wii-pointer feel). One target at a time; parts tagged/attributed
-- "DoubleRing" get their own colour for future two-ring straight swings.
local AIM_COLOR = Color3.fromRGB(255, 230, 40)
local AIM_COLOR_DOUBLE = Color3.fromRGB(255, 90, 220)
local aimScreen = Instance.new("ScreenGui")
aimScreen.Name = "PeelGrappleAim"
aimScreen.IgnoreGuiInset = true
aimScreen.ResetOnSpawn = false
aimScreen.DisplayOrder = 5
aimScreen.Parent = playerGui
local aimRing = Instance.new("Frame")
aimRing.AnchorPoint = Vector2.new(0.5, 0.5)
aimRing.Size = UDim2.fromOffset(46, 46)
aimRing.BackgroundTransparency = 1
aimRing.Visible = false
aimRing.Parent = aimScreen
local aimStroke = Instance.new("UIStroke")
aimStroke.Thickness = 3
aimStroke.Color = AIM_COLOR
aimStroke.Parent = aimRing
do
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = aimRing
	local dot = Instance.new("Frame")
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromOffset(6, 6)
	dot.BackgroundColor3 = Color3.new(1, 1, 1)
	dot.BorderSizePixel = 0
	dot.Parent = aimRing
	local dc = Instance.new("UICorner")
	dc.CornerRadius = UDim.new(0.5, 0)
	dc.Parent = dot
end
local aimHL = Instance.new("Highlight")
aimHL.FillTransparency = 0.55
aimHL.OutlineTransparency = 0
aimHL.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
aimHL.Enabled = false
aimHL.Parent = playerGui

local aimCursor = { pos = nil :: Vector2?, target = nil :: BasePart?, pop = 0, alpha = 1, locked = false }

local function isDoubleRing(part: BasePart): boolean
	return CollectionService:HasTag(part, "DoubleRing") or part:GetAttribute("DoubleRing") == true
end

local function setAimTarget(target: BasePart?)
	if target == aimCursor.target then
		return
	end
	aimCursor.target = target
	aimHL.Adornee = target
	aimHL.Enabled = target ~= nil
	if target then
		local c = if isDoubleRing(target) then AIM_COLOR_DOUBLE else AIM_COLOR
		aimStroke.Color = c
		aimHL.OutlineColor = c
		aimHL.FillColor = c
	end
	aimCursor.locked = false
end

RunService.RenderStepped:Connect(function(dt)
	local cam = workspace.CurrentCamera
	local vp = cam.ViewportSize
	local target = aimCursor.target
	local goal: Vector2, onScreen = vp / 2, false
	if target and target.Parent then
		local sp, vis = cam:WorldToViewportPoint(target.Position)
		if vis and sp.Z > 0 then
			goal, onScreen = Vector2.new(sp.X, sp.Y), true
		end
	end
	local pos = aimCursor.pos or goal
	local d = goal - pos
	-- glide toward the target, then jump onto it inside the snap radius and stay glued (Wii-pointer magnet)
	if aimCursor.locked and onScreen then
		pos = goal
	elseif onScreen and d.Magnitude < 28 then
		pos = goal
		aimCursor.locked = true
		aimCursor.pop = 1 -- pop on arrival, not on acquire
	else
		pos += d * (1 - math.exp(-14 * dt))
	end
	aimCursor.pos = pos
	aimCursor.pop = math.max(0, aimCursor.pop - dt / 0.12)
	local wantAlpha = if onScreen then 0 else 1
	aimCursor.alpha += (wantAlpha - aimCursor.alpha) * (1 - math.exp(-20 * dt))
	aimRing.Visible = aimCursor.alpha < 0.98
	aimRing.Position = UDim2.fromOffset(pos.X, pos.Y)
	local size = 46 * (1 + 0.6 * aimCursor.pop * aimCursor.pop) * (1 + 0.4 * aimCursor.alpha)
	aimRing.Size = UDim2.fromOffset(size, size)
	aimStroke.Transparency = aimCursor.alpha
end)

local COS_VIEW = math.cos(math.rad(G.ViewAngle))

local function findGrapplePoint(s: State): BasePart?
	if player:GetAttribute("PullStarTarget") == true then
		return nil
	end
	local camCF = workspace.CurrentCamera.CFrame
	local origin = s.root.Position
	local best: BasePart?, bestScore = nil, -math.huge
	for _, inst in CollectionService:GetTagged("GrapplePoint") do
		if inst:IsA("BasePart") and inst:IsDescendantOf(workspace) then
			local offset = inst.Position - origin
			local dist = offset.Magnitude
			if dist <= G.Range and dist >= G.MinDistance and not (inst == s.lastRing and os.clock() < s.ringFree) then
				local look = camCF.LookVector:Dot((inst.Position - camCF.Position).Unit)
				if look >= COS_VIEW then
					local hit = workspace:Raycast(origin, offset, rayParams)
					local clear = not hit or hit.Instance == inst or hit.Instance:IsDescendantOf(inst)
					local score = look * 2 - dist / G.Range + (if inst == s.aimTarget then 0.08 else 0) -- sticky: no flicker between close rings
					if clear and score > bestScore then
						best, bestScore = inst, score
					end
				end
			end
		end
	end
	return best
end

local function releaseGrapple(s: State, fling: boolean)
	local g = s.grapple
	if not g then
		return
	end
	s.grapple = nil
	s.lastRing, s.ringFree = g.point, os.clock() + G.Regrab -- landing clears it (step)
	g.rope:Destroy()
	g.force:Destroy()
	g.align:Destroy()
	g.target:Destroy() -- lives on the map part, so must be cleaned explicitly
	Juice.setGrapple(nil, nil)
	if s.hum.Health <= 0 then
		return
	end
	s.hum:ChangeState(HState.Freefall) -- always: leaving the Humanoid in Physics soft-locks it (P0-2)
	if not fling then
		return
	end
	local v = s.root.AssemblyLinearVelocity * G.ReleaseBoost + Vector3.new(0, G.ReleaseUp, 0)
	local h = capFlat(flat(v), Momentum.MaxSpeed)
	s.root.AssemblyLinearVelocity = Vector3.new(h.X, v.Y, h.Z)
	takeOff(s, os.clock(), h, true)
	s.legacyArc = true -- the release arc players praised: pre-port air rules until landing
end

local function startGrapple(s: State, point: BasePart)
	endSlide(s, os.clock())
	resetWall(s)
	local root = s.root
	local target = Instance.new("Attachment")
	target.Name = "PeelGrappleTarget"
	target.Parent = point
	local dist = (point.Position - root.Position).Magnitude

	local rope = Instance.new("RopeConstraint")
	rope.Attachment0 = s.rootAtt
	rope.Attachment1 = target
	rope.Length = dist
	rope.Visible = false -- Juice draws it as a beam from the hand (1P) or root (3P)
	rope.Thickness = G.RopeThickness
	rope.Color = G.RopeColor
	rope.Parent = root

	local force = Instance.new("VectorForce")
	force.Attachment0 = s.rootAtt
	force.RelativeTo = Enum.ActuatorRelativeTo.World
	force.ApplyAtCenterOfMass = true
	force.Force = Vector3.zero
	force.Parent = root

	local align = Instance.new("AlignOrientation") -- keeps the body upright while the Humanoid is in Physics
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = s.rootAtt
	align.Responsiveness = 25
	align.MaxTorque = 1e6
	align.CFrame = CFrame.lookAlong(Vector3.zero, flat(root.CFrame.LookVector))
	align.Parent = root

	s.grapple = {
		point = point,
		target = target,
		rope = rope,
		force = force,
		align = align,
		startedAt = os.clock(),
		targetLen = math.max(G.MinLength, dist * G.ReelTo),
	}
	s.hum:ChangeState(HState.Physics) -- humanoid stops steering so the swing is pure physics
	-- one good swing: you leave at speed along the arc, the way you steer (or look)
	local n = (point.Position - root.Position).Unit
	local aim = if s.wish.Magnitude > 0.1 then s.wish else flat(workspace.CurrentCamera.CFrame.LookVector)
	local along = aim - n * aim:Dot(n)
	local v = root.AssemblyLinearVelocity
	if along.Magnitude > 0.1 then
		along = along.Unit
		v += along * math.max(0, G.KickSpeed - v:Dot(along))
	end
	root.AssemblyLinearVelocity = v + n * G.AttachBoost
	setAimTarget(nil)
	Juice.setGrapple(target, s.rootAtt)
	Juice.addMove("grapple")
end

local function updateGrapple(s: State, g: Grapple, dt: number, now: number)
	local root = s.root
	if not g.point:IsDescendantOf(workspace) or now - g.startedAt > G.MaxTime then
		releaseGrapple(s, true)
		return
	end
	g.rope.Length = math.max(g.targetLen, g.rope.Length - G.ReelSpeed * dt)

	-- pump: input pushes perpendicular to the rope
	local toPoint = g.point.Position - root.Position
	local wish = s.wish
	if toPoint.Magnitude > 0.1 and wish.Magnitude > 0.05 then
		local n = toPoint.Unit
		local push = wish - n * wish:Dot(n)
		local going = root.AssemblyLinearVelocity:Dot(push)
		g.force.Force = push * (if going > 0 and root.AssemblyLinearVelocity.Magnitude < G.DriveSpeed then G.DriveAccel else G.PumpAccel) * root.AssemblyMass
	else
		g.force.Force = Vector3.zero
	end
	g.force.Force += Vector3.new(0, workspace.Gravity * G.Lift * root.AssemblyMass, 0)
	local v = flat(root.AssemblyLinearVelocity)
	if v.Magnitude > 1 then
		g.align.CFrame = CFrame.lookAlong(Vector3.zero, v)
	end
end

---------------------------------------------------------------- momentum reset (R, teleports)

-- One place that zeroes every bit of carried movement state (P0-3): no "reset boost", no stale rope/bar/wall.
local function resetMomentum(s: State, now: number)
	releaseGrapple(s, false) -- also puts the Humanoid back in Freefall
	endSlide(s, now, "reset")
	resetWall(s)
	s.lastWallHit, s.wallSlide.used = nil, nil
	table.clear(s.barInside)
	s.airVel = Vector3.zero
	s.slidePressedAt = -math.huge
	s.jumpPressedAt, s.legacyArc, s.lastAirVY = -math.huge, false, 0
	s.kickPressedAt, s.stuck = -math.huge, 0
	s.heading, s.touchdown = Vector3.zero, false
	s.hoopChain = 0
	s.root.AssemblyLinearVelocity = Vector3.zero
	s.root.AssemblyAngularVelocity = Vector3.zero
	if s.hum.Health > 0 and s.hum:GetState() ~= HState.Freefall then
		s.hum:ChangeState(HState.Freefall) -- lands cleanly into Running next frame
	end
end

---------------------------------------------------------------- jump / wall jump

-- Reference wall kick (docs/movement-v6-port.md): needs a wall in contact now or within WallCoyoteTicks, and the face
-- must pass the strict same-face rule. No cooldown, mash lock, corner-steer rule, along-wall boost or control lock.
local lastDenied = 0
local function deniedTick(now: number) -- soft "nope" when a kick is refused; throttled, buffered kicks retry every frame
	if now - lastDenied > 0.35 then
		lastDenied = now
		Juice.denied()
	end
end

local function tryWallJump(s: State, now: number): boolean
	local anyPart, _, part, normal, _, raw = findWall(s)
	if not part then
		local hit = s.lastWallHit
		if hit and s.tick - hit.tick <= WJ.CoyoteTicks and hit.part:IsDescendantOf(workspace) and canKickWall(s, hit.part, hit.normal) then
			part, normal, raw = hit.part, hit.normal, hit.raw
		else
			if anyPart then
				deniedTick(now) -- touching only the face you just kicked
			end
			return false
		end
	end
	local v = MoveMath.wallKick(s.root.AssemblyLinearVelocity, raw, workspace.CurrentCamera.CFrame.ZVector, WJ)
	v += UP * (WJ.KickUp * (math.sqrt(s.jumpMult) - 1)) -- SuperJump power-up (ours)
	local h = capFlat(flat(v), Momentum.MaxSpeed)
	local v2 = clampVelocity(s, Vector3.new(h.X, v.Y, h.Z), Ground.Tick)
	s.root.AssemblyLinearVelocity = v2
	s.airVel = flat(v2)
	s.lastWallKick = now
	s.lastWallNormal, s.lastWallHit, s.wallSlide.ticks = normal, nil, 0
	s.legacyArc = false
	Juice.onWallKick(normal)
	Juice.addMove("walljump")
	return true
end

---------------------------------------------------------------- monkey bars

-- nearest point on a (box-shaped) bar to p, so long bars grab where you hit them
local function closestOnPart(part: BasePart, p: Vector3): Vector3
	local lp = part.CFrame:PointToObjectSpace(p)
	local h = part.Size / 2
	return part.CFrame:PointToWorldSpace(
		Vector3.new(math.clamp(lp.X, -h.X, h.X), math.clamp(lp.Y, -h.Y, h.Y), math.clamp(lp.Z, -h.Z, h.Z))
	)
end

-- body (root column, feet + 0.5 … head) inside a bar trigger
local function inBar(s: State, part: BasePart): boolean
	local p = s.root.Position
	local q = Vector3.new(p.X, math.clamp(part.Position.Y, p.Y - 2.5, p.Y + 1.5), p.Z)
	return (closestOnPart(part, q) - q).Magnitude <= MB.BodyRadius
end

-- Reference monkey bar: entering a bar trigger in the air hops off it at once (no hang). The bar runs along the trigger's
-- local X; only the first overlap is tested (a refused entry doesn't retry until you leave the trigger).
local function tryBar(s: State, now: number): boolean
	for _, inst in CollectionService:GetTagged("MonkeyBar") do
		if inst:IsA("BasePart") and inst:IsDescendantOf(workspace) then
			local inside = inBar(s, inst)
			local entered = inside and s.barInside[inst] ~= true
			if inside then
				s.barInside[inst] = true
			else
				s.barInside[inst] = nil
			end
			local v = if entered
				then MoveMath.barHop(s.root.AssemblyLinearVelocity, flat(inst.CFrame.LookVector).Unit, workspace.CurrentCamera.CFrame.LookVector, MB)
				else nil
			if v then
				endSlide(s, now, "monkeybar")
				local h = capFlat(flat(v), Momentum.MaxSpeed)
				s.hum:ChangeState(HState.Freefall)
				s.root.AssemblyLinearVelocity = (clampVelocity(s, Vector3.new(h.X, v.Y, h.Z), Ground.Tick))
				takeOff(s, now, h, true)
				s.legacyArc = false
				resetWall(s)
				Juice.onMonkeyBar(true)
				Juice.onMonkeyBar(false)
				Juice.addMove("monkeybar")
				return true
			end
		end
	end
	return false
end

---------------------------------------------------------------- launch hoops

-- attribute-only hoops (LaunchHoop = true) join the tag locally, so one GetTagged scan covers both
local function tagHoop(inst: Instance)
	if inst:IsA("BasePart") and inst:GetAttribute("LaunchHoop") == true then
		CollectionService:AddTag(inst, "LaunchHoop")
	end
end
for _, d in workspace:GetDescendants() do
	tagHoop(d)
end
workspace.DescendantAdded:Connect(tagHoop)

-- no input: crossing a hoop's disc this frame (last → pos) along its LookVector launches along that axis
local function tryHoop(s: State, last: Vector3, pos: Vector3, now: number): boolean
	for _, inst in CollectionService:GetTagged("LaunchHoop") do
		if inst:IsA("BasePart") and now - (s.hoopAt[inst] or -math.huge) >= LH.Cooldown then
			local axis, c = inst.CFrame.LookVector, inst.Position
			local d0, d1 = (last - c):Dot(axis), (pos - c):Dot(axis)
			local offV = if d0 < 0 and d1 >= 0 then last + (pos - last) * (-d0 / (d1 - d0)) - c else nil
			local off = if offV then offV.Magnitude else math.huge
			if offV and off <= LH.Radius then
				s.hoopAt[inst] = now
				s.hoopChain += 1
				endSlide(s, now, "hoop")
				-- A hoop with a Speed attribute always launches at exactly that speed, and every launch is aimed back
				-- onto the centre line over AimDist: entry error is erased (like bars), so placed chains always connect.
				local fixed = inst:GetAttribute("Speed")
				local speed = if typeof(fixed) == "number"
					then fixed
					else math.max(s.root.AssemblyLinearVelocity.Magnitude + LH.Boost, LH.MinSpeed)
						+ (if off <= LH.Bullseye then LH.BullseyeBonus else 0)
				local v = (axis * LH.AimDist - offV).Unit * speed
				local h = capFlat(flat(v), Momentum.MaxSpeed)
				s.hum:ChangeState(HState.Freefall)
				s.root.AssemblyLinearVelocity = (clampVelocity(s, Vector3.new(h.X, v.Y, h.Z), 1 / 60))
				takeOff(s, now, h, true) -- same air state as a bar fling
				s.legacyArc = true
				resetWall(s)
				if Juice.addMove then
					Juice.addMove("hoop", s.hoopChain)
				end
				return true
			end
		end
	end
	return false
end

local function onJumpPressed(s: State, now: number)
	if s.grapple then
		releaseGrapple(s, true)
		return
	end
	local st = s.hum:GetState()
	if st ~= HState.Freefall and st ~= HState.Jumping then
		return -- on the ground the Humanoid jumps on its own; ladders/seats/water aren't ours
	end
	-- s.grounded can still be true if we walked off a ledge since the last step
	if st == HState.Freefall and not s.jumpedSinceGround and (s.grounded or now - s.leftGroundAt <= Jump.CoyoteTime) then
		s.jumpedSinceGround = true
		s.jumpPressedAt, s.kickPressedAt = -math.huge, -math.huge -- one press, one action
		s.hum:ChangeState(HState.Jumping)
	elseif tryWallJump(s, now) then
		s.jumpPressedAt, s.kickPressedAt = -math.huge, -math.huge
	else
		if st == HState.Freefall and not s.grounded then
			Juice.AirAction:Fire()
		end
		s.jumpPressedAt, s.kickPressedAt = now, now -- JumpBufferTicks: kicks on contact within 6 ticks, else jumps on landing
	end
end

---------------------------------------------------------------- per-frame

-- the jump button is down (a touchscreen repeats JumpRequest while it is held)
local function jumpHeld(s: State): boolean
	return UserInputService:IsKeyDown(Enum.KeyCode.Space)
		or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonA)
		or os.clock() - s.lastJumpRequest < 0.16
end

local function airStep(s: State, dt: number, now: number)
	if now - s.kickPressedAt <= WJ.BufferTime and tryWallJump(s, now) then
		s.kickPressedAt, s.jumpPressedAt = -math.huge, -math.huge -- one press, one action: no second pop on the ledge
	end
	local hum, root = s.hum, s.root
	local _, _, kickPart, kickN, wallNs, kickRaw = findWall(s)
	local function touch(part: BasePart, n: Vector3, raw: Vector3) -- wall coyote: remember the last kickable contact
		s.lastWallHit = { part = part, normal = n, raw = raw, tick = s.tick }
	end
	if kickPart then
		touch(kickPart, kickN, kickRaw)
	end
	local vel = root.AssemblyLinearVelocity
	local actual = flat(vel)
	local av = s.airVel

	-- something pushed us faster (pads, explosions): take it
	if actual.Magnitude > av.Magnitude + 2 then
		av = actual
	end
	-- physics stopped us two frames running but the stored velocity kept pushing: believe physics
	-- (first tick of a frame only: later ticks read back our own write and would reset the count)
	if s.freshFrame then
		if av.Magnitude > 12 and actual.Magnitude < av.Magnitude * 0.5 then
			s.stuck += 1
			if s.stuck >= 2 then
				av = actual
			end
		else
			s.stuck = 0
		end
	end
	local wish = s.wish
	if wish.Magnitude > 0.05 then
		if s.legacyArc then -- pre-port air (authored launches): strafe up to StrafeSpeed, bend toward input, never stack
			wish = wish.Unit
			local speedBefore = av.Magnitude
			local add = LA.StrafeSpeed * speedMult() - av:Dot(wish)
			if add > 0 then
				av += wish * math.min(LA.Accel * dt, add)
			end
			local airCap = math.max(speedBefore, LA.StrafeSpeed * speedMult())
			if av.Magnitude > airCap then
				av = av.Unit * airCap
			end
			local speed = av.Magnitude
			if speed > 1 then
				local turned = av.Unit:Lerp(wish, math.min(LA.TurnRate * dt, 1))
				if turned.Magnitude > 0.01 then
					av = turned.Unit * speed
				end
			end
		else -- reference projection per camera axis under WishCap, then clamped: steers, never adds speed
			local look = workspace.CurrentCamera.CFrame.LookVector
			local fwd = Vector3.new(look.X, 0, look.Z)
			fwd = if fwd.Magnitude > 0.01 then fwd.Unit else wish.Unit -- looking straight down
			av = MoveMath.airAccel(av, wish, fwd, Air.WishCap * speedMult(), Air.Accel, dt)
		end
	end
	av = MoveMath.airDrag(capFlat(av, Momentum.MaxSpeed), Air.CruiseFloor, Air.OverspeedDecay, dt)

	-- gravity: the engine already applied workspace.Gravity over this tick; add the difference to ours
	local g0 = workspace.Gravity
	local vy = vel.Y
	if s.legacyArc then
		vy -= g0 * ((if vy < 0 then LA.FallGravityMult else LA.RiseGravityMult) - 1) * dt
		if math.abs(vy) < LA.ApexBand then
			vy += g0 * (1 - LA.ApexGravityMult) * dt
		end
	else
		vy -= ((if vy < 0 then Jump.FallGravity else Jump.Gravity) - g0) * dt
	end
	vy = math.max(vy, -Jump.MaxFall)
	if jumpHeld(s) and Charms.has("Parasol") then
		vy = math.max(vy, -Charms.num("Parasol"))
	end

	-- reference wall slide (hang): see MoveMath.wallSlideTick
	vy = MoveMath.wallSlideTick(s.wallSlide, wallNs, vy, wish, s.lastWallNormal, s.legacyArc, if Charms.has("IceGrip") then ICE_GRIP else WJ)

	-- clamp last, after air control, so input can never re-inject speed into a wall
	local v2, hit = clampVelocity(s, Vector3.new(av.X, vy, av.Z), dt)
	av = flat(v2)
	local hitPart = isWall(hit)
	if hitPart and hit then -- a real collision with a wall is contact too
		local n = flat(hit.Normal).Unit
		if canKickWall(s, hitPart, n) then
			touch(hitPart, n, hit.Normal)
		end
	end
	s.airVel = av
	s.lastAirVY = v2.Y
	-- point the humanoid's own air control at our velocity (now tangent to any wall) so it doesn't brake us or push in
	hum.WalkSpeed = math.max(av.Magnitude, 1)
	local airMove = if av.Magnitude > 0.1 then av.Unit else Vector3.zero
	s.moveDir = airMove
	hum:Move(airMove, false)
	root.AssemblyLinearVelocity = v2
end

-- touchOnly: a landing the Humanoid already left again between ticks (see s.touchdown): land, but no ground tick
local function groundStep(s: State, dt: number, now: number, touchOnly: boolean)
	local hum, root = s.hum, s.root
	local landed = not s.grounded
	local hop = false -- buffered jump: leaves at the end of this tick
	s.lastWallHit, s.jumpedSinceGround, s.wallSlide.used = nil, false, nil
	resetWall(s) -- ground is the only thing that re-arms a kicked face (other re-arms are not in the data)
	if landed then
		s.grounded = true
		s.hoopChain, s.legacyArc = 0, false
		table.clear(s.barInside)
		local landSpeed = math.min(s.airVel.Magnitude, Momentum.MaxSpeed)
		if s.sliding then -- slide survived a short hop: continue at whichever is faster
			s.slideSpeed = math.max(s.slideSpeed, landSpeed)
		end
		Juice.land(-s.lastAirVY, landSpeed)
		hop = now - s.jumpPressedAt <= Jump.BufferTime
		if hop then
			s.jumpPressedAt, s.kickPressedAt = -math.huge, -math.huge
		end
		-- a touch-only landing already re-jumped (held Space) or rolled off: no landing slide
		if not touchOnly and not s.sliding and (slideHeld or now - s.slidePressedAt <= Slide.BufferTime) then
			s.slidePressedAt = -math.huge
			trySlide(s, now, true)
		end
	end
	-- reference: the landing tick is a full grounded tick (ground accel + drag, or the landing slide's) and a buffered
	-- jump leaves after it (47 lands -> hops at 38.5). Held-Space re-jumps (touchOnly) get the same one tick.
	if s.sliding and not touchOnly then
		updateSlide(s, dt, now)
	end
	if s.sliding then
		if hop and hum:GetState() ~= HState.Jumping then
			hum:ChangeState(HState.Jumping)
		end
		return
	end

	-- one fixed tick of projection + exponential drag on the real velocity (so collisions and impulses count).
	-- Shift = sprint on keyboard; touch and gamepad have no spare hold button, so they always sprint.
	-- reference: Shift+A alone reads walk (6.55), so sprint only applies while moving forward
	local look = workspace.CurrentCamera.CFrame.LookVector
	local fl = Vector3.new(look.X, 0, look.Z)
	local forward = fl.Magnitude < 0.01 or s.wish:Dot(fl.Unit) > 0.1
	local sprinting = forward
		and (
			UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
			or UserInputService.PreferredInput ~= Enum.PreferredInput.KeyboardAndMouse
		)
		or Charms.has("JetPeel") -- always, sideways and backwards too
	local ice = onIce(s, groundRay(s))
	local mult = speedMult()
	local cap = (if sprinting then Ground.SprintCap else Ground.WalkCap) * mult * (if ice then Ice.TopSpeedMult else 1)
	local accel = Ground.Accel * (if sprinting then Ground.SprintAccelMult else 1) * mult * (if ice then Ice.AccelMult else 1)
	local drag = Ground.Resistance * (if ice then Ice.ResistanceMult else 1)
	local vel = root.AssemblyLinearVelocity
	local v
	v, s.heading = MoveMath.groundTick(flat(vel), s.wish, cap, accel, drag, dt, s.heading, Ground.HeadingTau)
	-- the Humanoid's controller targets exactly our velocity, so it neither brakes nor adds between ticks
	local speed = v.Magnitude
	hum.WalkSpeed = math.max(speed, 0.01)
	local groundMove = if speed > 0.05 then v.Unit else Vector3.zero
	s.moveDir = groundMove
	hum:Move(groundMove, false)
	root.AssemblyLinearVelocity = Vector3.new(v.X, vel.Y, v.Z)
	if hop and hum:GetState() ~= HState.Jumping then
		hum:ChangeState(HState.Jumping)
	end
end

-- now: this tick's time on the os.clock() base, spaced exactly dt apart within a frame (see the PreAnimation loop)
local function step(s: State, dt: number, now: number)
	s.tick += 1
	s.moveDir = nil -- set again only by a branch that steers; nil leaves the default controls (ladders, grapple) alone
	local hum = s.hum
	local touchdown = s.touchdown -- consumed by this tick whatever branch runs
	s.touchdown = false
	s.wish = readWish(hum) -- this frame's real input (see readWish)
	applyJumpPower(s, now)
	if s.lowProfile and (s.sliding or not tryStand(s)) then
		setLow(s, true) -- re-assert every tick in case anything switched body collision back on
	end

	-- Yield to Physics rides (Pull-Stars, 2D Pipes, Gravity Flip) BEFORE the teleport guard
	-- so high-speed ride motion never triggers a false momentum reset.
	if s.root.Anchored then -- held by a film or the map: no gravity to correct (it used to add up and fire you into the sky)
		s.lastPos = nil -- and it may put you down somewhere else, with a launch
		return
	end
	local pos = s.root.Position
	local last = s.lastPos
	local st = hum:GetState()
	local g = s.grapple
	if st == HState.Physics and not g then
		s.lastPos = nil -- a ride may let go far from where it took you, with a launch of its own
		s.aimTarget = nil
		setAimTarget(nil)
		return
	end

	-- teleported by the server (portal, void respawn, return to hub): drop all carried momentum, rope included
	local moved = last ~= nil and (pos - last).Magnitude > 60
	s.lastPos = pos
	if moved then
		resetMomentum(s, now)
		return
	end

	if g then
		updateGrapple(s, g, dt, now)
		return
	end
	if st == HState.Dead or st == HState.Seated or st == HState.Swimming or st == HState.Physics then
		return
	end
	if st == HState.Climbing then -- TrussPart ladders: native climbing, hands off
		endSlide(s, now)
		resetWall(s)
		s.grounded = true -- leaving the ladder captures momentum like a takeoff
		return
	end
	if last and tryHoop(s, last, pos, now) then
		return
	end
	local grounded = hum.FloorMaterial ~= Enum.Material.Air and st ~= HState.Jumping and st ~= HState.Freefall
	local touchOnly = not grounded and touchdown and not s.grounded
	if grounded or touchOnly then
		groundStep(s, dt, now, touchOnly)
	else
		if s.grounded then
			if s.sliding and st ~= HState.Jumping then
				s.slideAirSince = now -- hop off a crest/bump: keep the slide alive (this is what killed hill slides)
			else
				endSlide(s, now, "airborne:" .. st.Name)
			end
			takeOff(s, now, flat(s.root.AssemblyLinearVelocity), st == HState.Jumping)
		end
		if s.sliding and (st == HState.Jumping or now - s.slideAirSince > Slide.AirGrace) then
			endSlide(s, now, if st == HState.Jumping then "jumped" else "airborne")
		end
		if not tryBar(s, now) then
			airStep(s, dt, now)
		end
	end

	-- grapple target cursor, ~20 Hz scan; hidden while swinging
	s.aimTimer -= dt
	if s.aimTimer <= 0 then
		s.aimTimer = 0.05
		if s.hum.FloorMaterial ~= Enum.Material.Air then s.lastRing = nil end
		s.aimTarget = if s.grapple then nil else findGrapplePoint(s)
		setAimTarget(s.aimTarget)
	end
end

---------------------------------------------------------------- character lifecycle

local function cleanup(s: State)
	if state ~= s then
		return
	end
	state = nil
	for _, c in s.conns do
		c:Disconnect()
	end
	table.clear(s.conns)
	releaseGrapple(s, false)
	setAimTarget(nil)
	Juice.unbind()
end

local function onCharacter(char: Model)
	if state then
		cleanup(state)
	end
	local hum = char:WaitForChild("Humanoid") :: Humanoid
	local root = char:WaitForChild("HumanoidRootPart") :: BasePart
	if char.Parent == nil or hum.Health <= 0 then
		return
	end

	local rootAtt = Instance.new("Attachment")
	rootAtt.Name = "PeelMoveAttachment"
	rootAtt.Parent = root -- destroyed with the character

	local s: State = {
		char = char,
		hum = hum,
		root = root,
		rootAtt = rootAtt,
		conns = {},
		baseJumpPower = hum.JumpPower,
		baseJumpHeight = hum.JumpHeight,
		baseHipHeight = hum.HipHeight,
		jumpMult = 1,
		grounded = true,
		leftGroundAt = 0,
		jumpedSinceGround = false,
		jumpPressedAt = -math.huge,
		lastJumpRequest = 0,
		airVel = Vector3.zero,
		lastAirVY = 0,
		tick = 0,
		lastWallKick = -math.huge,
		lastWallHit = nil,
		wallSlide = { ticks = 0, n = Vector3.zero, used = nil },
		barInside = {},
		sliding = false,
		lowProfile = false,
		tall = {},
		standBase = CFrame.identity,
		standFoot = Vector3.one,
		standHeight = 0,
		slideStartedAt = 0,
		slideDir = Vector3.zAxis,
		slideEntry = Vector3.zAxis,
		slideSpeed = 0,
		grapple = nil,
		lastRing = nil,
		ringFree = 0,
		aimTimer = 0,
		aimTarget = nil,
		slideAirSince = 0,
		slideTrack = nil,
		slidePressedAt = -math.huge,
		lastSlideImpulse = -math.huge,
		springUntil = 0,
		slideN = UP,
		legacyArc = false,
		lastWallNormal = nil,
		kickPressedAt = -math.huge,
		wish = Vector3.zero,
		stuck = 0,
		heading = Vector3.zero,
		moveDir = nil,
		touchdown = false,
		freshFrame = false,
		hoopAt = {},
		hoopChain = 0,
	}
	state = s
	captureProfile(s)
	-- Frictionless body (weight 100 wins every contact): with mantles gone, holding W into a wall while jumping let
	-- friction eat the jump (rise 1.7-3.2 instead of 4.6, measured). Ground motion is ours/the Humanoid's, not friction.
	for _, d in char:GetDescendants() do
		if d:IsA("BasePart") then
			local pp = d.CurrentPhysicalProperties
			d.CustomPhysicalProperties = PhysicalProperties.new(pp.Density, 0, pp.Elasticity, 100, pp.ElasticityWeight)
		end
	end
	hum.UseJumpPower = false
	hum.MaxSlopeAngle = 45 -- floor_max_angle_degrees (matches WallJump.MaxNormalY: steeper = wall)
	-- the Humanoid launches at sqrt(2 * workspace.Gravity * JumpHeight); pick the height that gives Jump.Height under Jump.Gravity
	hum.JumpHeight = Jump.Height * Jump.Gravity / workspace.Gravity
	s.baseJumpHeight = hum.JumpHeight
	local animator = hum:FindFirstChildOfClass("Animator")
	if animator then
		local a = Instance.new("Animation")
		a.AnimationId = Config.Anims.Slide
		local ok, track = pcall(animator.LoadAnimation, animator, a)
		if ok then
			track.Looped = true
			track.Priority = Enum.AnimationPriority.Action
			s.slideTrack = track
		end
	end
	rayParams.FilterDescendantsInstances = { char }
	overlapParams.FilterDescendantsInstances = { char }
	Juice.bind(hum, root)

	-- fixed tick: the projection + drag model is tick-rate sensitive (raw dt would read ~33 at 144 fps, ~24 at 30 fps)
	local acc = Ground.Tick * 0.5 -- half a tick of phase so 60 fps frames don't jitter between 0 and 2 ticks
	-- PreAnimation, not PreSimulation: the Humanoid reads its walk direction before PreSimulation callbacks run, and the
	-- default controls re-Move it to the raw input every frame, so a Move from PreSimulation never steered (measured:
	-- the body snapped to the wish between ticks). PreAnimation runs after the controls and before that read.
	table.insert(
		s.conns,
		RunService.PreAnimation:Connect(function(dt: number)
			acc = math.min(acc + dt, Ground.Tick * Ground.MaxTicksPerFrame)
			s.freshFrame = true
			-- ticks in one frame get times one tick apart (ending at now), so time windows match tick counts at any fps
			local frameNow, n = os.clock(), math.floor(acc / Ground.Tick)
			for i = 1, n do
				if state ~= s then
					break
				end
				acc -= Ground.Tick
				step(s, Ground.Tick, frameNow - (n - i) * Ground.Tick)
				s.freshFrame = false
			end
			-- every frame, tick or not: the controls overwrote the direction again since our last tick
			if state == s and s.moveDir then
				s.hum:Move(s.moveDir, false)
			end
		end)
	)
	table.insert(
		s.conns,
		hum.StateChanged:Connect(function(old: Enum.HumanoidStateType, new: Enum.HumanoidStateType)
			if new == HState.Landed then
				s.touchdown = true
			end
			if new == HState.Jumping then
				Juice.onJump()
				s.jumpedSinceGround = true -- a slide jump is a plain jump that keeps the slide's velocity
			end
			if old == HState.Climbing and (new == HState.Jumping or new == HState.Freefall) then
				Juice.addMove("ladder")
			end
		end)
	)
	table.insert(
		s.conns,
		hum.Died:Connect(function()
			cleanup(s)
		end)
	)
end

player.CharacterAdded:Connect(onCharacter)
player.CharacterRemoving:Connect(function()
	if state then
		cleanup(state)
	end
end)
if player.Character then
	task.spawn(onCharacter, player.Character)
end

-- Bounce pads (WorldFX → Juice.triggerBounce): sync our air state so the launch isn't eaten or braked
Juice.BounceFired.Event:Connect(function(launchVel: Vector3)
	local s = state
	if not s or s.hum.Health <= 0 then
		return
	end
	local now = os.clock()
	releaseGrapple(s, false)
	endSlide(s, now, "bounce")
	s.jumpPressedAt, s.kickPressedAt = -math.huge, -math.huge -- the bounce consumes a buffered press (no wall kick off a wall-side pad)
	s.hum:ChangeState(HState.Freefall)
	local h = capFlat(flat(launchVel), Momentum.MaxSpeed)
	s.root.AssemblyLinearVelocity = Vector3.new(h.X, launchVel.Y, h.Z)
	takeOff(s, now, h, true)
	s.legacyArc = false -- reference pads fly on v6 air (WorldFX scales Power to keep each pad's authored height)
	resetWall(s)
end)

-- touch jump button only: keyboard and gamepad presses come from jumpAction (JumpRequest repeats while held, so a quick
-- re-press within PressGap of release was eaten). The Humanoid's own ground jump still runs off the default controls.
UserInputService.JumpRequest:Connect(function()
	local s = state
	if not s or UserInputService.PreferredInput ~= Enum.PreferredInput.Touch then
		return
	end
	local now = os.clock()
	local fresh = now - s.lastJumpRequest > Jump.PressGap -- JumpRequest repeats while held
	s.lastJumpRequest = now
	if fresh then
		onJumpPressed(s, now)
	end
end)

---------------------------------------------------------------- input (Input Action System + touch buttons)

local touchGui = Instance.new("ScreenGui")
touchGui.Name = "PeelMoveButtons"
touchGui.ResetOnSpawn = false
touchGui.Parent = playerGui

-- shortcut: positions assume the default jump button bottom-right; retune if the HUD moves things
local function touchButton(text: string, size: number, anchor: Vector2, pos: UDim2): TextButton
	local b = Instance.new("TextButton")
	b.Name = text
	b.Text = text
	b.AnchorPoint = anchor
	b.Position = pos
	b.Size = UDim2.fromOffset(size, size)
	b.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
	b.BackgroundTransparency = 0.35
	b.TextColor3 = Color3.new(1, 1, 1)
	b.TextScaled = true
	b.Font = Enum.Font.FredokaOne
	b.Parent = touchGui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = b
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0.15, 0), UDim.new(0.15, 0)
	pad.Parent = b
	return b
end

local slideBtn = touchButton("SLIDE", 78, Vector2.new(1, 1), UDim2.new(1, -190, 1, -24))
local grabBtn = touchButton("GRAB", 78, Vector2.new(1, 1), UDim2.new(1, -100, 1, -150))
local resetBtn = touchButton("RESET", 52, Vector2.new(1, 0), UDim2.new(1, -16, 0, 72))
local camBtn = touchButton("CAM", 52, Vector2.new(1, 0), UDim2.new(1, -16, 0, 132))

local function refreshTouch()
	touchGui.Enabled = UserInputService.PreferredInput == Enum.PreferredInput.Touch
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refreshTouch)
refreshTouch()

local context = Instance.new("InputContext")
context.Name = "PeelMovement"
context.Sink = false -- Space / ButtonA must still reach the default character controls (they do the ground jump)
context.Parent = script

local function action(name: string, keys: { Enum.KeyCode }, button: GuiButton?): InputAction
	local a = Instance.new("InputAction")
	a.Name = name
	a.Parent = context
	for _, k in keys do
		local b = Instance.new("InputBinding")
		b.KeyCode = k
		b.Parent = a
	end
	if button then
		local t = Instance.new("InputBinding") -- a binding with a KeyCode ignores UIButton, so touch gets its own
		t.UIButton = button
		t.Parent = a
	end
	return a
end

local slideAction = action("Slide", { Enum.KeyCode.C, Enum.KeyCode.LeftControl, Enum.KeyCode.ButtonB }, slideBtn)
local grappleAction = action("Grapple", { Enum.KeyCode.E, Enum.KeyCode.ButtonX }, grabBtn)
local resetAction = action("Reset", { Enum.KeyCode.R, Enum.KeyCode.DPadUp }, resetBtn)
local cameraAction = action("Camera", { Enum.KeyCode.V }, camBtn)
local jumpAction = action("Jump", { Enum.KeyCode.Space, Enum.KeyCode.ButtonA }) -- touch uses JumpRequest (default button)

local function typing(): boolean
	return UserInputService:GetFocusedTextBox() ~= nil or player:GetAttribute("WorldMenuOpen") == true -- the map has its own keys
end

slideAction.Pressed:Connect(function()
	local s = state
	if not s or typing() then
		return
	end
	slideHeld = true
	local now = os.clock()
	local _v = flat(s.root.AssemblyLinearVelocity)
	if s.grounded and s.hum:GetState() ~= HState.Jumping then
		trySlide(s, now)
	else -- Slide just after Jump no longer converts the jump into a long jump (that made the boost a free mash)
		s.slidePressedAt = now -- buffered: slides on landing if still held, or pressed within Slide.BufferTime
	end
end)

-- hold-to-slide: letting go ends the slide this tick
slideAction.Released:Connect(function()
	slideHeld = false
	local s = state
	if s and s.sliding then
		endSlide(s, os.clock(), "released") -- ground drag returns you to run speed in ~3 ticks; air/ice keep their speed
	end
end)
UserInputService.WindowFocusReleased:Connect(function()
	slideHeld = false -- alt-tab must not leave the slide latched
end)

grappleAction.Pressed:Connect(function()
	local s = state
	if not s or s.grapple or typing() or player:GetAttribute("PullStarTarget") == true then
		return
	end
	local point = findGrapplePoint(s) -- sticky toward s.aimTarget, so this is the ring the cursor shows
	if point then
		startGrapple(s, point)
	end
end)

grappleAction.Released:Connect(function()
	local s = state
	if s then
		releaseGrapple(s, true)
	end
end)

-- Instant client reset (P0-3): no server round trip. Target = the armed/running map (HUD sets RunMap) or the course
-- we're in. Upright on the pad, facing Start's Facing attribute (yaw degrees or a Vector3) or else banana B1.
local function startSpot(mapId: string): (Vector3?, Vector3)
	local maps = workspace:FindFirstChild("Maps")
	local m = maps and maps:FindFirstChild(mapId)
	local start = m and m:FindFirstChild("Start")
	if not (m and start and start:IsA("BasePart")) then
		return nil, Vector3.zero
	end
	local facing = Vector3.zero
	local f = start:GetAttribute("Facing")
	if typeof(f) == "number" then
		facing = CFrame.Angles(0, math.rad(f), 0).LookVector
	elseif typeof(f) == "Vector3" then
		facing = flat(f)
	else
		local bananas = m:FindFirstChild("Bananas")
		local b1 = bananas and bananas:FindFirstChild("B1")
		if b1 and b1:IsA("BasePart") then
			facing = flat(b1.Position - start.Position)
		end
	end
	if facing.Magnitude < 0.05 then
		facing = flat(workspace.CurrentCamera.CFrame.LookVector)
	end
	-- never start.CFrame: pads are cylinders rotated 90°, which would lay the character on its side
	return start.Position + Vector3.new(0, 3.8, 0), if facing.Magnitude > 0.05 then facing.Unit else -Vector3.zAxis
end

local lastReset = 0
local function instantReset()
	if player:GetAttribute("WorldMenuOpen") or player:GetAttribute("Cutscene") then return end -- up on the d-pad is a step on the map; a film ends first
	local now = os.clock()
	if now - lastReset < 0.15 then
		return
	end
	lastReset = now
	if player:GetAttribute("DuelFoe") then -- a duel has no second try, only a step back
		Juice.RescueRequested:Fire()
		return
	end
	local s = state
	local mapId = player:GetAttribute("RunMap") or player:GetAttribute("InCourse")
	if s and s.hum.Health > 0 and typeof(mapId) == "string" then
		local pos, facing = startSpot(mapId)
		if pos then
			resetMomentum(s, now)
			s.root.CFrame = CFrame.lookAlong(pos, facing)
			s.lastPos = pos
			-- aim the camera down the course too (the camera module rebuilds from our look vector next frame)
			local camera = workspace.CurrentCamera
			local head = pos + Vector3.new(0, 1.5, 0)
			local back = if Juice.isFirstPerson() then 0 else Config.Camera.ThirdPersonDist
			camera.CFrame = CFrame.lookAlong(head - facing * back + Vector3.new(0, back * 0.25, 0), facing - Vector3.new(0, 0.12, 0))
			Juice.onReset(mapId) -- FOV snap + whoosh; HUD clears and re-arms on Juice.ResetFired
		end
	end
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local remote = remotes and remotes:FindFirstChild("SpeedrunReset")
	if remote and remote:IsA("RemoteEvent") then
		remote:FireServer() -- server only cancels the run
	end
end

resetAction.Pressed:Connect(function()
	if not typing() then
		instantReset()
	end
end)
Juice.ResetRequested.Event:Connect(instantReset) -- HUD: fell off the course

-- air presses (coyote jump, wall kick, buffers); on the ground onJumpPressed leaves the jump to the Humanoid
jumpAction.Pressed:Connect(function()
	local s = state
	if s and not typing() then
		onJumpPressed(s, os.clock())
	end
end)

cameraAction.Pressed:Connect(function()
	if not typing() then
		Juice.toggleCameraMode()
	end
end)
