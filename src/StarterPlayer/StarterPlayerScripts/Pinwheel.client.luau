--!strict
--[[
	PEEL OUT Pinwheel (client): vertical swing wheel, tag "SwingWheel" (docs/art-revamp2/kiterun2-spec.md s1, s6, s7).
	Map data: the tagged part = hub = centre of the circle the ROOT travels; flat LookVector = the wheel's forward (plane =
	forward x up). Attributes Radius / MaxSpeed override Config.Pinwheel. Child Model "Wheel" = the visual, pivot HandReach
	(0.28) above the hub, built with grab bar 1 at the bottom; spun here (idle, meets the hands at a catch, follows, eases back).
	Catch in the air with no button, one way (in-plane velocity along forward >= MinEntry); the root is placed on the circle
	each step (project, don't integrate); exit on a fresh jump (tangent + ReleaseUp) or after MaxAngle (tangent).
	No self-recatch: the same wheel re-arms after Recatch AND a ground touch. Body upright, facing the wheel's forward.
	shortcut: the wheel's motion is local to each client (others see it idle); replicate it if players notice.
	shortcut: the bar meets the hands 0.19 off (the Hang pose holds the hands 0.19 behind the root; the wheel pivot is only
	raised 0.28); shift the pivot back along forward if it shows in the dressed model.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: ModuleScript)
local RideMath = require(Shared:WaitForChild("RideMath") :: ModuleScript)
local AirRideMath = require(Shared:WaitForChild("AirRideMath") :: ModuleScript)
local RideBody = require(script.Parent:WaitForChild("RideBody"))

print(AirRideMath.selfTest(Config))

local P, R = Config.Pinwheel, Config.Rides
local HState = Enum.HumanoidStateType
local flat = RideMath.flat
local wrapPi = AirRideMath.wrapPi
local QUARTER = math.pi / 2
local MEET = 40 -- 1/s: at a catch the nearest bar closes on the hands (about 0.1 s)
local SETTLE = 1.5 -- 1/s: after a release the wheel's spin eases back to idle

local player = Players.LocalPlayer

type Wheel = {
	part: BasePart,
	model: Model?,
	rest: CFrame?,
	angle: number, -- visual wheel angle (bar 1 at the bottom = 0)
	omega: number, -- visual spin, rad/s
	releasedAt: number,
}
type Active = {
	w: Wheel,
	body: RideBody.Body,
	t: number,
	spin: number,
	speed: number,
	swept: number,
	meet: number, -- visual: bar angle minus rider angle, closed at MEET
}

local wheels: { [BasePart]: Wheel } = {}
local active: Active? = nil
local groundedAt = -math.huge

local function register(inst: Instance)
	if not inst:IsA("BasePart") or wheels[inst] then
		return
	end
	local m = inst:FindFirstChild("Wheel")
	wheels[inst] = {
		part = inst,
		model = if m and m:IsA("Model") then m else nil,
		rest = if m and m:IsA("Model") then m:GetPivot() else nil,
		angle = 0,
		omega = math.rad(P.IdleDeg),
		releasedAt = -math.huge,
	}
end
for _, inst in CollectionService:GetTagged("SwingWheel") do
	register(inst)
end
CollectionService:GetInstanceAddedSignal("SwingWheel"):Connect(register)
CollectionService:GetInstanceRemovedSignal("SwingWheel"):Connect(function(inst)
	wheels[inst :: BasePart] = nil
end)

-- hub, forward, radius, speed cap of a wheel
local function frame(w: Wheel): (Vector3, Vector3, number, number)
	local f = flat(w.part.CFrame.LookVector)
	return w.part.Position, (if f.Magnitude > 1e-3 then f.Unit else Vector3.zAxis),
		(w.part:GetAttribute("Radius") or P.Radius) :: number, (w.part:GetAttribute("MaxSpeed") or P.MaxSpeed) :: number
end

local function finish(a: Active, fling: Vector3?)
	active = nil
	local w = a.w
	w.releasedAt = os.clock()
	local _, _, r = frame(w)
	w.omega = a.spin * a.speed / r
	RideBody.fade(w.model, false)
	RideBody.stop(a.body, fling)
end

local function release(a: Active, jumped: boolean)
	local _, F = frame(a.w)
	finish(a, AirRideMath.wheelRelease(F, a.t, a.spin, a.speed, if jumped then P.ReleaseUp else 0))
end

local function tryCatch(hum: Humanoid, root: BasePart, now: number)
	local pos, vel = root.Position, root.AssemblyLinearVelocity
	for _, w in wheels do
		if not w.part:IsDescendantOf(workspace) or not AirRideMath.rearmed(now, w.releasedAt, groundedAt, P.Recatch) then
			continue
		end
		local c, F, r, maxSpeed = frame(w)
		local vp = AirRideMath.inPlane(F, vel)
		if vp:Dot(F) >= P.MinEntry and AirRideMath.wheelDist(c, F, r, pos) <= P.CatchRadius then
			local t = AirRideMath.wheelAngle(c, F, pos)
			-- the bar nearest the rider's angle meets the hands: keep the wheel's offset within +-45 deg
			local meet = (w.angle - t + QUARTER / 2) % QUARTER - QUARTER / 2
			active = {
				w = w,
				body = RideBody.start(hum, root, "wheel", F),
				t = t,
				spin = AirRideMath.wheelSpin(c, F, pos, vp),
				speed = AirRideMath.wheelSpeed(vp.Magnitude, P, maxSpeed),
				swept = 0,
				meet = meet,
			}
			return
		end
	end
end

local function drive(a: Active, dt: number)
	local c, F, r = frame(a.w)
	local pos = a.body.root.Position
	local t = AirRideMath.wheelAngle(c, F, pos)
	a.swept += math.max(wrapPi(t - a.t) * a.spin, 0)
	a.t = t
	if a.swept >= math.rad(P.MaxAngle) then
		release(a, false)
		return
	end
	local target = AirRideMath.wheelPoint(c, F, r, t)
	local _, tMid = AirRideMath.wheelPoint(c, F, r, t + a.spin * a.speed / r * dt / 2) -- chord: no outward drift
	RideBody.drive(a.body, RideMath.drive(pos, target, tMid * a.spin, a.speed, R.Follow), F, dt, a.speed)
end

RunService.PreSimulation:Connect(function(dt: number)
	local now = os.clock()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.FloorMaterial ~= Enum.Material.Air and hum:GetState() ~= HState.Physics then
		groundedAt = now
	end
	local a = active
	if a then
		if RideBody.lost(a.body) or not a.w.part:IsDescendantOf(workspace) then
			finish(a, nil) -- death, removal, teleport or something else took the Humanoid: end quietly
		else
			drive(a, dt)
		end
	elseif RideBody.free() then
		local h, root = RideBody.airborne()
		if h and root then
			tryCatch(h, root, now)
		end
	end
end)

player.CharacterRemoving:Connect(function()
	local a = active
	if a then
		finish(a, nil)
	end
end)

RideBody.onJump(function()
	local a = active
	if a and os.clock() - a.body.caughtAt >= R.ExitLock then
		release(a, true)
	end
end)

-- visual wheels, placed right before render (follows the body as rendered)
RunService.PreRender:Connect(function(dt: number)
	local a = active
	for _, w in wheels do
		local m, rest = w.model, w.rest
		if not (m and rest and m.Parent) then
			continue
		end
		local c, F, r = frame(w)
		if a and a.w == w then
			a.meet *= math.exp(-MEET * dt)
			w.angle = AirRideMath.wheelAngle(c, F, a.body.root.Position) + a.meet
			w.omega = a.spin * a.speed / r
			RideBody.fade(m, true)
		else
			w.omega += (math.rad(P.IdleDeg) - w.omega) * (1 - math.exp(-SETTLE * dt))
			w.angle = (w.angle + w.omega * dt) % (2 * math.pi)
		end
		m:PivotTo(CFrame.new(rest.Position) * CFrame.fromAxisAngle(AirRideMath.axle(F), w.angle) * rest.Rotation)
	end
end)
