--!strict
--[[
	Shared rider hand-over for the air rides (Pinwheel.client, GlideKite.client), the same contract as Rides.client:
	catch -> Humanoid Physics (Movement steps aside) + LinearVelocity / AlignOrientation on the root + Hang pose + Player
	attribute "Ride"; exit -> Freefall + Juice.BounceFired(v) (Movement applies it and re-syncs its air state).
	One ride at a time: a module may only catch while RideBody.free() (no "Ride" attribute, set by every ride module).
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local AirRideMath = require(Shared:WaitForChild("AirRideMath"))
local Juice = require(script.Parent:WaitForChild("Juice"))

local RideBody = {}

local HState = Enum.HumanoidStateType
local UP = Vector3.yAxis
local POSE_FADE = 0.1
local player = Players.LocalPlayer

export type Body = {
	hum: Humanoid,
	root: BasePart,
	att: Attachment,
	lv: LinearVelocity,
	align: AlignOrientation,
	track: AnimationTrack?,
	face: Vector3?,
	caughtAt: number,
	lastPos: Vector3,
	maxStepDist: number?,
}

-- the Hang pose (Config.Rides.Anims.Hang), loaded once per character
local hang: AnimationTrack? = nil
local function loadPose(char: Model)
	hang = nil
	local hum = char:WaitForChild("Humanoid", 10)
	local animator = hum and hum:WaitForChild("Animator", 10)
	if not (animator and animator:IsA("Animator")) then
		return
	end
	local anim = Instance.new("Animation")
	anim.AnimationId = Config.Rides.Anims.Hang
	local ok, track = pcall(animator.LoadAnimation, animator, anim)
	if ok then
		track.Looped = true
		track.Priority = Enum.AnimationPriority.Action
		hang = track
	end
end
if player.Character then
	task.spawn(loadPose, player.Character)
end
player.CharacterAdded:Connect(loadPose)

function RideBody.free(): boolean
	return player:GetAttribute("Ride") == nil
end

-- A ride that sets hold (GravityField) can be taken over: open() is true for it too, and release() ends it so the next one can start.
RideBody.hold = nil :: (() -> ())?
function RideBody.open(): boolean
	return RideBody.free() or RideBody.hold ~= nil
end
function RideBody.release()
	if RideBody.hold then RideBody.hold() end
end

-- live character (grounded or airborne), else nil
function RideBody.live(): (Humanoid?, BasePart?)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if hum and root and root:IsA("BasePart") and hum.Health > 0 then
		return hum, root
	end
	return nil, nil
end

-- live, airborne character (the only state a ride catches from), else nil
function RideBody.airborne(): (Humanoid?, BasePart?)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if hum and root and root:IsA("BasePart") and hum.Health > 0 then
		local st = hum:GetState()
		if st == HState.Freefall or st == HState.Jumping then
			return hum, root
		end
	end
	return nil, nil
end

function RideBody.start(hum: Humanoid, root: BasePart, kind: string, face: Vector3): Body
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
	local align = Instance.new("AlignOrientation") -- upright; yaw is steered by RideBody.drive
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = att
	align.Responsiveness = 40
	align.MaxTorque = 1e7
	align.CFrame = CFrame.lookAlong(Vector3.zero, face)
	align.Parent = root
	local b: Body = {
		hum = hum,
		root = root,
		att = att,
		lv = lv,
		align = align,
		track = hang,
		face = nil,
		caughtAt = os.clock(),
		lastPos = root.Position,
	}
	if b.track then
		b.track:Play(POSE_FADE)
	end
	hum:ChangeState(HState.Physics) -- Movement's step steps aside while in Physics
	player:SetAttribute("Ride", kind)
	Juice.addMove(kind)
	return b
end

-- body velocity v; body upright facing `face` (flat), turning at the yaw rate that keeps up with it
function RideBody.drive(b: Body, v: Vector3, face: Vector3, dt: number, speed: number)
	player:SetAttribute("RideSpeed", speed) -- probe hook: the intended speed
	b.lv.VectorVelocity = v
	b.root.AssemblyLinearVelocity = v
	local f = Vector3.new(face.X, 0, face.Z)
	if f.Magnitude > 0.05 then
		f = f.Unit
		b.align.CFrame = CFrame.lookAlong(Vector3.zero, f)
		b.root.AssemblyAngularVelocity = UP * AirRideMath.yawRate(b.root.CFrame.LookVector, f, b.face or f, dt)
		b.face = f
	else
		b.root.AssemblyAngularVelocity = Vector3.zero
	end
end

-- body velocity v; arbitrary 3D orientation (inverted ceiling / 2D wall / star bank)
function RideBody.driveCF(b: Body, v: Vector3, orient: CFrame, _dt: number, speed: number)
	player:SetAttribute("RideSpeed", speed)
	b.lv.VectorVelocity = v
	b.root.AssemblyLinearVelocity = v
	b.align.CFrame = orient.Rotation
	b.root.AssemblyAngularVelocity = Vector3.zero
end

-- true if the ride must end quietly: death, removal, teleport, or something else took the Humanoid out of Physics
function RideBody.lost(b: Body): boolean
	local gone = b.hum.Health <= 0 or not b.root:IsDescendantOf(workspace)
	local limit = b.maxStepDist or 60
	local jumped = (b.root.Position - b.lastPos).Magnitude > limit
	b.lastPos = b.root.Position
	return gone or jumped or b.hum:GetState() ~= HState.Physics
end

-- fling = nil: end without a launch; otherwise launch with this velocity
function RideBody.stop(b: Body, fling: Vector3?)
	b.lv:Destroy()
	b.align:Destroy()
	b.att:Destroy()
	if b.track then
		b.track:Stop(POSE_FADE)
	end
	player:SetAttribute("Ride", nil)
	player:SetAttribute("RideSpeed", nil)
	if b.hum.Health <= 0 or not b.hum.Parent then
		return
	end
	if b.hum:GetState() == HState.Physics then
		b.hum:ChangeState(HState.Freefall) -- always: leaving the Humanoid in Physics soft-locks it
	end
	if fling then
		b.root.AssemblyLinearVelocity = fling
		b.root.AssemblyAngularVelocity = Vector3.zero
		Juice.BounceFired:Fire(fling)
	end
end

-- first person: the rider's own prop parts this close to the camera fade (as Rides.client does); on = false resets them
local FADE_NEAR = 2.2
function RideBody.fade(m: Model?, on: boolean)
	if not m then
		return
	end
	local cam: Vector3? = nil
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	if on and head and head:IsA("BasePart") then
		local c = workspace.CurrentCamera.CFrame.Position
		cam = if (c - head.Position).Magnitude < 2 then c else nil
	end
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = if cam and (p:GetClosestPointOnSurface(cam) - cam).Magnitude < FADE_NEAR then 1 else 0
		end
	end
end

---------------------------------------------------------------- fresh jump press (shared by the air rides)

local handlers: { () -> () } = {}
function RideBody.onJump(fn: () -> ())
	table.insert(handlers, fn)
end
local function fire()
	if UserInputService:GetFocusedTextBox() then
		return
	end
	for _, fn in handlers do
		fn()
	end
end

local context = Instance.new("InputContext")
context.Name = "PeelAirRides"
context.Sink = false -- Movement's Jump action and the default controls still see Space / ButtonA
context.Parent = script
local jumpAction = Instance.new("InputAction")
jumpAction.Name = "RideJump"
jumpAction.Parent = context
for _, k in { Enum.KeyCode.Space, Enum.KeyCode.ButtonA } do
	local bind = Instance.new("InputBinding")
	bind.KeyCode = k
	bind.Parent = jumpAction
end
jumpAction.Pressed:Connect(fire)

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
		fire()
	end
end)

return RideBody
