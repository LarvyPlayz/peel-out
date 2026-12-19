--!strict
--[[
	PEEL OUT Rides (client): Kite Line (tag ZipLine), Peel Rail (tag GrindRail), Ribbon Post (tag SwingPole).
	Spec + numbers: docs/art-revamp2/parkour-features.md, Config.Rides, maths in Shared/RideMath.

	Hand-over with Movement (unchanged): on a catch the Humanoid goes to Physics (Movement's step steps aside, as for the swing
	rings); this script drives the root along the path each PreSimulation (LinearVelocity = tangent x speed + error x Follow,
	AlignOrientation keeps the body upright). On exit it sets Freefall and fires Juice.BounceFired(exitVelocity), which makes
	Movement apply the velocity and re-sync its air state (exit flight is normal v6 air).

	Map data: the tagged BasePart; zip / rail path = its child Attachments P1..Pn (world positions, zip P1 = top). Pole: the
	part's position is the axis, attributes Radius, RingY (world height of the ring), RestAngle (radians, 0 = +X, + turns to +Z).
	Moving visuals: child Model "Trolley" (zip) / "Arm" (pole), anchored non-colliding parts moved here and returned to rest.
	shortcut: prop motion is local to each client (others see the rider move, the prop at rest); replicate it if players notice.
	Grapple mid-ride: RideGuard.client sinks Movement's Grapple keys while the "Ride" attribute is set (one ride at a time:
no catch while any ride module has set it).
Facing: the body's yaw follows the travel direction (AirRideMath.yawRate), it is not zeroed each step.
	Probe hooks: Player attributes "Ride" = "zip" / "rail" / "pole" while riding (nil otherwise), "RideSpeed" = intended speed.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: ModuleScript)
local RideMath = require(Shared:WaitForChild("RideMath") :: ModuleScript)
local AirRideMath = require(Shared:WaitForChild("AirRideMath") :: ModuleScript)
local Juice = require(script.Parent:WaitForChild("Juice") :: ModuleScript)

print(RideMath.selfTest(Config))

local R = Config.Rides
local Z, RL, PO = R.Zip, R.Rail, R.Pole
local HState = Enum.HumanoidStateType
local UP = Vector3.yAxis
local flat = RideMath.flat
local ARM_RETURN = 1.0 -- s: ribbon arm swings back to rest (visual only)
local FADE_NEAR = 2.2 -- first person: own prop parts this close to the camera fade (ring + ribbon sat in the eye; the zip wheels, 2.4 up, stay)

local player = Players.LocalPlayer

type Kind = "zip" | "rail" | "pole"
type Ride = {
	kind: Kind,
	part: BasePart,
	pts: { Vector3 }?,
	len: number,
	prop: Model?, -- Trolley / Arm
	rest: CFrame?, -- prop pivot at rest
	propPos: number, -- zip: distance along the line; pole: arm angle
	returnFrom: number?, -- zip distance / pole angle the prop glides back from
	returnAt: number,
	lastExit: number,
}
type Active = {
	ride: Ride,
	hum: Humanoid,
	root: BasePart,
	att: Attachment,
	lv: LinearVelocity,
	align: AlignOrientation,
	caughtAt: number,
	d: number, -- zip / rail: distance along; pole: angle
	dir: number, -- rail: +1 / -1 along the points; pole: spin sign
	speed: number,
	swept: number, -- pole: radians swept
	feet: number, -- rail: root height above the feet
	lastPos: Vector3,
	track: AnimationTrack?, -- hang / grind pose
	face: Vector3?, -- last facing target (yaw feed-forward)
}

local rides: { [BasePart]: Ride } = {}
local active: Active? = nil

-- riding poses (Config.Rides.Anims), loaded per character on its Animator
local POSE_FADE = 0.1
local poseKey: { [Kind]: string } = { zip = "Hang", pole = "Hang", rail = "Grind" }
local tracks: { [string]: AnimationTrack } = {}
local function loadPoses(char: Model)
	local loaded: { [string]: AnimationTrack } = {}
	tracks = loaded
	local hum = char:WaitForChild("Humanoid", 10)
	local animator = hum and hum:WaitForChild("Animator", 10)
	if not (animator and animator:IsA("Animator")) then
		return
	end
	for key, id in R.Anims do
		local anim = Instance.new("Animation")
		anim.AnimationId = id
		local ok, track = pcall(animator.LoadAnimation, animator, anim)
		if ok then
			track.Looped = true
			track.Priority = Enum.AnimationPriority.Action
			loaded[key] = track
		end
	end
end
if player.Character then
	task.spawn(loadPoses, player.Character)
end
player.CharacterAdded:Connect(loadPoses)

---------------------------------------------------------------- registry

local function pointsOf(r: Ride): { Vector3 }?
	if r.pts then
		return r.pts
	end
	local pts = {}
	for i = 1, 64 do
		local a = r.part:FindFirstChild("P" .. i)
		if not (a and a:IsA("Attachment")) then
			break
		end
		pts[i] = a.WorldPosition
	end
	if #pts < 2 then
		return nil -- children not streamed / replicated yet: try again next frame
	end
	r.pts, r.len = pts, RideMath.length(pts)
	return pts
end

local function register(inst: Instance, kind: Kind)
	if not inst:IsA("BasePart") or rides[inst] then
		return
	end
	local propName = if kind == "zip" then "Trolley" elseif kind == "pole" then "Arm" else nil
	local m = if propName then inst:FindFirstChild(propName) else nil
	local r: Ride = {
		kind = kind,
		part = inst,
		pts = nil,
		len = 0,
		prop = if m and m:IsA("Model") then m else nil,
		rest = if m and m:IsA("Model") then m:GetPivot() else nil,
		propPos = if kind == "pole" then (inst:GetAttribute("RestAngle") or 0) :: number else 0,
		returnFrom = nil,
		returnAt = 0,
		lastExit = -math.huge,
	}
	rides[inst] = r
end

---------------------------------------------------------------- prop motion

local function placeProp(r: Ride, at: number)
	r.propPos = at
	local m, rest = r.prop, r.rest
	if not (m and rest and m.Parent) then
		return
	end
	if r.kind == "zip" then
		local pts = pointsOf(r)
		if pts then
			m:PivotTo(rest + (RideMath.at(pts, at) - pts[1]))
		end
	else
		local restAngle = (r.part:GetAttribute("RestAngle") or 0) :: number
		m:PivotTo(CFrame.new(rest.Position) * CFrame.Angles(0, -(at - restAngle), 0) * rest.Rotation)
	end
end

local function wrapPi(a: number): number
	return (a + math.pi) % (2 * math.pi) - math.pi
end

local function stepReturns(now: number)
	for _, r in rides do
		local from = r.returnFrom
		if from and not (active and active.ride == r) then
			if r.kind == "zip" then
				local t = math.min((now - r.returnAt) / Z.ReturnTime, 1)
				placeProp(r, from * (1 - (t * t * (3 - 2 * t))))
			else
				local restAngle = (r.part:GetAttribute("RestAngle") or 0) :: number
				local t = math.min((now - r.returnAt) / ARM_RETURN, 1)
				placeProp(r, from + wrapPi(restAngle - from) * (t * t * (3 - 2 * t)))
			end
			if now - r.returnAt >= (if r.kind == "zip" then Z.ReturnTime else ARM_RETURN) then
				r.returnFrom = nil
			end
		end
	end
end

-- cam = camera position while in first person (nil: show every part)
local function fadeProp(r: Ride, cam: Vector3?)
	local m = r.prop
	if not m then
		return
	end
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = if cam and (p:GetClosestPointOnSurface(cam) - cam).Magnitude < FADE_NEAR then 1 else 0
		end
	end
end

---------------------------------------------------------------- ride lifecycle

local function cleanup(a: Active)
	a.lv:Destroy()
	a.align:Destroy()
	a.att:Destroy()
	if a.track then
		a.track:Stop(POSE_FADE)
	end
	local r = a.ride
	fadeProp(r, nil)
	r.lastExit = os.clock()
	if r.prop then
		r.returnFrom, r.returnAt = r.propPos, os.clock()
	end
	player:SetAttribute("Ride", nil)
	player:SetAttribute("RideSpeed", nil)
end

-- fling = nil: end without a launch (death, teleport, state stolen); otherwise launch with this velocity
local function endRide(fling: Vector3?)
	local a = active
	if not a then
		return
	end
	active = nil
	cleanup(a)
	if a.hum.Health <= 0 or not a.hum.Parent then
		return
	end
	if a.hum:GetState() == HState.Physics then
		a.hum:ChangeState(HState.Freefall) -- always: leaving the Humanoid in Physics soft-locks it
	end
	if fling then
		a.root.AssemblyLinearVelocity = fling
		a.root.AssemblyAngularVelocity = Vector3.zero
		Juice.BounceFired:Fire(fling) -- Movement: Freefall, apply (capped), re-sync air state
	end
end

local function startRide(r: Ride, hum: Humanoid, root: BasePart, d: number, dir: number, speed: number, feet: number)
	local att = Instance.new("Attachment")
	att.Name = "PeelRideAtt"
	att.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.MaxForce = math.huge
	lv.VectorVelocity = root.AssemblyLinearVelocity
	lv.Parent = root
	local align = Instance.new("AlignOrientation") -- upright, facing the travel direction
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = att
	align.Responsiveness = 40
	align.MaxTorque = 1e7
	align.CFrame = CFrame.lookAlong(Vector3.zero, flat(root.CFrame.LookVector))
	align.Parent = root
	local a: Active = {
		ride = r,
		hum = hum,
		root = root,
		att = att,
		lv = lv,
		align = align,
		caughtAt = os.clock(),
		d = d,
		dir = dir,
		speed = speed,
		swept = 0,
		feet = feet,
		lastPos = root.Position,
		track = tracks[poseKey[r.kind]],
		face = nil,
	}
	active = a
	if a.track then
		a.track:Play(POSE_FADE)
	end
	r.returnFrom = nil
	hum:ChangeState(HState.Physics) -- Movement's step steps aside while in Physics
	player:SetAttribute("Ride", r.kind)
	Juice.addMove(r.kind)
end

local TAGS: { [string]: Kind } = { ZipLine = "zip" :: Kind, GrindRail = "rail" :: Kind, SwingPole = "pole" :: Kind }
for tag, k in TAGS do
	for _, inst in CollectionService:GetTagged(tag) do
		register(inst, k :: Kind)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(function(inst)
		register(inst, k :: Kind)
	end)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(inst)
		local r = rides[inst :: BasePart]
		if r and active and active.ride == r then
			endRide(nil)
		end
		rides[inst :: BasePart] = nil
	end)
end

---------------------------------------------------------------- catch tests

local function feetOffset(hum: Humanoid, root: BasePart): number
	return hum.HipHeight + root.Size.Y / 2
end

local function tryCatch(hum: Humanoid, root: BasePart, now: number): boolean
	local pos, vel = root.Position, root.AssemblyLinearVelocity
	for _, r in rides do
		if not r.part:IsDescendantOf(workspace) then
			continue
		end
		if r.kind == "zip" then
			local pts = pointsOf(r)
			-- the trolley waits at the top: catch only when it is home
			if pts and not r.returnFrom and (pos - (pts[1] - UP * Z.HangDrop)).Magnitude <= Z.CatchRadius then
				local _, t = RideMath.at(pts, 0)
				startRide(r, hum, root, 0, 1, math.max(vel:Dot(t), Z.MinSpeed), 0)
				return true
			end
		elseif r.kind == "rail" then
			local pts = pointsOf(r)
			if pts and vel.Y <= RL.MaxRise and now - r.lastExit >= RL.Recatch then
				local feet = feetOffset(hum, root)
				local along, dist = RideMath.closest(pts, pos - UP * feet)
				if dist <= RL.CatchRadius and along > 0.5 and along < r.len - 0.5 then
					local _, t = RideMath.at(pts, along)
					local va = vel:Dot(t)
					if math.abs(va) >= RL.MinEntry and (va > 0 or not r.part:GetAttribute("OneWay")) then -- a chute: you cannot ride back up it
						startRide(r, hum, root, along, if va >= 0 then 1 else -1, math.max(math.abs(va), RL.MinSpeed), feet)
						return true
					end
				end
			end
		else
			local radius = (r.part:GetAttribute("Radius") or PO.Radius) :: number
			local ringY = (r.part:GetAttribute("RingY") or r.part.Position.Y) :: number
			local fv = flat(vel)
			if not r.returnFrom and fv.Magnitude >= PO.MinEntry then
				local axis = r.part.Position
				local radial = flat(pos - axis).Magnitude
				local dy = pos.Y - (ringY - PO.HangDrop)
				if math.sqrt((radial - radius) ^ 2 + dy * dy) <= PO.CatchRadius then
					local ang = RideMath.angleOf(axis, pos)
					startRide(r, hum, root, ang, RideMath.spinDir(axis, pos, fv), math.max(fv.Magnitude, PO.MinSpeed) + PO.Boost, 0)
					return true
				end
			end
		end
	end
	return false
end

---------------------------------------------------------------- per-frame drive

local function moveInput(): Vector2
	local pm = game:GetService("StarterPlayer"):FindFirstChild("PlayerModule")
	local ctx = pm and pm:FindFirstChild("InputContexts")
	local char = ctx and ctx:FindFirstChild("CharacterContext")
	local ma = char and char:FindFirstChild("MoveAction")
	if ma and ma:IsA("InputAction") then
		local v = ma:GetState()
		if typeof(v) == "Vector2" then
			return v
		end
	end
	return Vector2.zero
end

local function exitVelocity(a: Active, jumped: boolean): Vector3
	local r = a.ride
	if r.kind == "zip" then
		local _, t = RideMath.at(r.pts :: { Vector3 }, a.d)
		return RideMath.exitVelocity(t, a.speed, if jumped then Z.JumpUp else Z.EndUp)
	elseif r.kind == "rail" then
		local _, t = RideMath.at(r.pts :: { Vector3 }, a.d)
		local travel = t * a.dir
		if not jumped then
			return travel * a.speed
		end
		local side: Vector3? = nil
		local mv = moveInput()
		if math.abs(mv.X) > 0.3 then
			local right = flat(workspace.CurrentCamera.CFrame.RightVector) * math.sign(mv.X)
			local ft = flat(travel)
			local perp = if ft.Magnitude > 0.01 then right - ft.Unit * right:Dot(ft.Unit) else right
			side = if perp.Magnitude > 0.05 then perp else nil
		end
		return RideMath.exitVelocity(travel, a.speed, RideMath.jumpSpeed(Config.Jump), side, RL.SideHop)
	else
		local _, t = RideMath.orbit(r.part.Position, 1, a.d, 0)
		return RideMath.exitVelocity(t * a.dir, a.speed, if jumped then PO.ReleaseUp else 0)
	end
end

-- Progress comes from projecting the body onto the path every frame (not from integrating frame dt: physics steps don't match
-- PreSimulation dt, and the along-path catch-up rubber-banded 10-15 %). So the follow term only ever corrects sideways / height.
local function drive(a: Active, dt: number)
	local r, root = a.ride, a.root
	local pos = root.Position
	local target: Vector3, tangent: Vector3
	if r.kind == "zip" then
		local pts = r.pts :: { Vector3 }
		a.d = math.max(a.d, (RideMath.closest(pts, pos + UP * Z.HangDrop))) -- the trolley only rolls downhill
		if a.d >= r.len - 0.05 then
			endRide(exitVelocity(a, false))
			return
		end
		local p, t = RideMath.at(pts, a.d)
		a.speed = RideMath.slopeSpeed(a.speed, t, Z.SlopeAccel, dt, Z.MinSpeed, Z.MaxSpeed)
		target, tangent = p - UP * Z.HangDrop, t
		placeProp(r, a.d)
	elseif r.kind == "rail" then
		local pts = r.pts :: { Vector3 }
		a.d = (RideMath.closest(pts, pos - UP * a.feet))
		if a.d <= 0.05 or a.d >= r.len - 0.05 then
			endRide(exitVelocity(a, false))
			return
		end
		local p, t = RideMath.at(pts, a.d)
		tangent = t * a.dir
		a.speed = RideMath.slopeSpeed(a.speed, tangent, RL.SlopeAccel, dt, RL.FloorSpeed, RL.MaxSpeed)
		target = p + UP * a.feet
	else
		local axis = r.part.Position
		local radius = (r.part:GetAttribute("Radius") or PO.Radius) :: number
		local ringY = (r.part:GetAttribute("RingY") or axis.Y) :: number
		local ang = RideMath.angleOf(axis, pos)
		a.swept += math.max(wrapPi(ang - a.d) * a.dir, 0)
		a.d = ang
		if a.swept >= math.rad(PO.MaxAngle) then
			endRide(exitVelocity(a, false))
			return
		end
		target = RideMath.orbit(axis, radius, ang, ringY - PO.HangDrop)
		local _, tMid = RideMath.orbit(axis, radius, ang + a.dir * a.speed / radius * dt / 2, 0) -- chord: no outward drift
		tangent = tMid * a.dir
		placeProp(r, ang)
	end
	player:SetAttribute("RideSpeed", a.speed) -- probe hook: the intended path speed
	local v = RideMath.drive(root.Position, target, tangent, a.speed, R.Follow)
	a.lv.VectorVelocity = v
	root.AssemblyLinearVelocity = v
	local f = flat(tangent)
	if f.Magnitude > 0.05 then
		f = f.Unit
		a.align.CFrame = CFrame.lookAlong(Vector3.zero, f)
		-- yaw follows the travel direction (zeroing the spin here left post riders 65-83 deg off the travel line)
		root.AssemblyAngularVelocity = UP * AirRideMath.yawRate(root.CFrame.LookVector, f, a.face or f, dt)
		a.face = f
	else
		root.AssemblyAngularVelocity = Vector3.zero
	end
end

RunService.PreSimulation:Connect(function(dt: number)
	local now = os.clock()
	local a = active
	if a then
		local hum, root = a.hum, a.root
		local gone = hum.Health <= 0 or not root:IsDescendantOf(workspace) or not a.ride.part:IsDescendantOf(workspace)
		if gone or hum:GetState() ~= HState.Physics or (root.Position - a.lastPos).Magnitude > 60 then
			endRide(nil) -- death, removal, teleport or something else took the Humanoid: end quietly
		else
			a.lastPos = root.Position
			drive(a, dt)
		end
	elseif player:GetAttribute("Ride") == nil then -- one ride at a time: another ride module holds the body
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if hum and root and root:IsA("BasePart") and hum.Health > 0 then
			local st = hum:GetState()
			if st == HState.Freefall or st == HState.Jumping then
				tryCatch(hum, root, now)
			end
		end
	end
	stepReturns(now)
end)

player.CharacterRemoving:Connect(function()
	endRide(nil)
end)

-- the grip follows the body as rendered: PreSimulation places it one physics step behind (≈ 0.65 studs at ride speed)
RunService.PreRender:Connect(function()
	local a = active
	if not (a and a.ride.prop) then
		return
	end
	local r, pos = a.ride, a.root.Position
	if r.kind == "zip" then
		placeProp(r, math.max(a.d, (RideMath.closest(r.pts :: { Vector3 }, pos + UP * Z.HangDrop))))
	else
		placeProp(r, RideMath.angleOf(r.part.Position, pos))
	end
	local cam = workspace.CurrentCamera.CFrame.Position
	local head = a.root.Parent and a.root.Parent:FindFirstChild("Head")
	local firstPerson = head and head:IsA("BasePart") and (cam - head.Position).Magnitude < 2
	fadeProp(r, if firstPerson then cam else nil)
end)

---------------------------------------------------------------- exit input (fresh press only)

local function onJumpPress()
	local a = active
	if not a or UserInputService:GetFocusedTextBox() or os.clock() - a.caughtAt < R.ExitLock then
		return
	end
	endRide(exitVelocity(a, true))
end

local context = Instance.new("InputContext")
context.Name = "PeelRides"
context.Sink = false -- Movement's own Jump action and the default controls still see Space / ButtonA
context.Parent = script
local jumpAction = Instance.new("InputAction")
jumpAction.Name = "RideJump"
jumpAction.Parent = context
for _, k in { Enum.KeyCode.Space, Enum.KeyCode.ButtonA } do
	local b = Instance.new("InputBinding")
	b.KeyCode = k
	b.Parent = jumpAction
end
jumpAction.Pressed:Connect(onJumpPress)

-- touch: the default jump button raises JumpRequest, which repeats while held; a gap of Jump.PressGap counts as a new press
local lastJumpRequest = -math.huge
UserInputService.JumpRequest:Connect(function()
	if UserInputService.PreferredInput ~= Enum.PreferredInput.Touch then
		return
	end
	local now = os.clock()
	local fresh = now - lastJumpRequest > Config.Jump.PressGap
	lastJumpRequest = now
	if fresh then
		onJumpPress()
	end
end)
