--!strict
-- Gravity-Flip Corridor (tag "GravityFlip").
-- Model contains Zone (corridor bounds) and gate BasePart(s) with numeric TargetGravity = -1 | 1 (e.g. FlipGate & ReturnGate).
-- Smooth 0.42s 180-deg barrel-roll around the forward axis onto the crystal ceiling track,
-- ceiling-local intuitive mouse + gamepad right-stick camera, inverted floor raycast & downward jump away from ceiling,
-- and automatic smooth return to +1 upright gravity on exiting Zone, hitting a +1 gate, or Juice.ResetFired.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local RideBody = require(script.Parent.Parent:WaitForChild("RideBody"))
local Juice = require(script.Parent.Parent:WaitForChild("Juice"))

local player = Players.LocalPlayer
local CFG = Config.GravityFlip

type Gate = { part: BasePart, targetGravity: number }

type FlipState = {
	m: Model,
	zone: BasePart,
	gates: { Gate },
	gateCooldown: number,
	keepAlive: boolean,
}

type ActiveFlip = {
	state: FlipState,
	body: RideBody.Body,
	grav: number, -- -1 (ceiling) or +1 (returning upright)
	roll: number, -- radians around look axis (0 = upright, pi = inverted)
	rollFrom: number,
	rollTo: number,
	rollT: number,
	yaw: number,
	pitch: number,
	vy: number, -- world Y velocity while inverted (negative = jumping down away from ceiling)
	grounded: boolean,
	coyote: number,
	jumpBuffer: number,
	prevCamType: Enum.CameraType,
	gen: number,
	returning: boolean,
}

local active: ActiveFlip? = nil
local exitCam: { fromCF: CFrame, t: number, dur: number, prevCamType: Enum.CameraType }? = nil
local resetGen = 0
local jumpQueuedAt = -math.huge
local stickLook = Vector2.zero

local STICK_DEADZONE = 0.14
local STICK_SENS = 2.6

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = true

local function smoothstep(t: number): number
	local c = math.clamp(t, 0, 1)
	return c * c * (3 - 2 * c)
end

local function yawPitchOf(v: Vector3): (number, number)
	local d = if v.Magnitude > 1e-4 then v.Unit else Vector3.new(0, 0, -1)
	local yaw = math.atan2(-d.X, -d.Z)
	local pitch = math.asin(math.clamp(d.Y, -0.92, 0.92))
	return yaw, pitch
end

local function stopFlip(aborted: boolean, F: any?)
	local a = active
	if not a then
		return
	end
	active = nil
	a.state.keepAlive = false
	a.state.gateCooldown = os.clock() + 0.65

	local cam = workspace.CurrentCamera
	if aborted or not cam then
		if cam then
			cam.CameraType = a.prevCamType
		end
		exitCam = nil
		Juice.setExternalCamera(nil)
		RideBody.stop(a.body, nil)
		return
	end

	local root = a.body.root
	local keepVel = root.AssemblyLinearVelocity
	RideBody.stop(a.body, Vector3.new(keepVel.X, math.max(-24, keepVel.Y), keepVel.Z))
	if F then
		F.sound("getUp", root.Position, 1.35, 0.65)
		F.puff(root.Position, Color3.fromHex("7FF5FF"), 12)
	end
	exitCam = {
		fromCF = cam.CFrame,
		t = 0,
		dur = CFG.FlipTime * 0.85,
		prevCamType = a.prevCamType,
	}
end

Juice.ResetFired.Event:Connect(function()
	resetGen += 1
	stickLook = Vector2.zero
	if active then
		stopFlip(true, nil)
	end
	if exitCam then
		local cam = workspace.CurrentCamera
		if cam then
			cam.CameraType = exitCam.prevCamType
		end
		exitCam = nil
		Juice.setExternalCamera(nil)
	end
end)

RideBody.onJump(function()
	jumpQueuedAt = os.clock()
end)

UserInputService.InputChanged:Connect(function(input: InputObject)
	if input.KeyCode == Enum.KeyCode.Thumbstick2 then
		stickLook = Vector2.new(input.Position.X, input.Position.Y)
	end
end)

UserInputService.InputEnded:Connect(function(input: InputObject)
	if input.KeyCode == Enum.KeyCode.Thumbstick2 then
		stickLook = Vector2.zero
	end
end)

UserInputService.WindowFocusReleased:Connect(function()
	stickLook = Vector2.zero
end)

-- Smooth ceiling-local camera with 180-deg barrel roll around player forward axis.
RunService:BindToRenderStep("PeelGravityFlipCam", Enum.RenderPriority.Camera.Value + 2, function(dt: number)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local a = active
	if a then
		cam.CameraType = Enum.CameraType.Scriptable
		-- Keep turning intuitive whether upright or upside-down on the ceiling.
		local yawSign = if math.cos(a.roll) < 0 then -1 else 1
		local sens = 0.0045
		local md = UserInputService:GetMouseDelta()
		if UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
			a.yaw -= md.X * sens * yawSign
			a.pitch = math.clamp(a.pitch - md.Y * sens * yawSign, math.rad(-55), math.rad(55))
		end

		-- Gamepad right-stick turning (Thumbstick2).
		if stickLook.Magnitude > STICK_DEADZONE then
			a.yaw -= stickLook.X * STICK_SENS * dt * yawSign
			a.pitch = math.clamp(a.pitch + stickLook.Y * (STICK_SENS * 0.7) * dt * yawSign, math.rad(-55), math.rad(55))
		end

		a.rollT = math.min(1, a.rollT + dt / math.max(0.08, CFG.FlipTime))
		local u = smoothstep(a.rollT)
		a.roll = a.rollFrom + (a.rollTo - a.rollFrom) * u

		local baseRot = CFrame.fromOrientation(a.pitch, a.yaw, 0)
		local rollRot = CFrame.Angles(0, 0, a.roll)
		local camRot = baseRot * rollRot
		local dist = Config.Camera.ThirdPersonDist
		local focus = a.body.root.Position + camRot.UpVector * 1.4
		local camPos = focus - camRot.LookVector * dist + camRot.UpVector * 2.1
		cam.CFrame = CFrame.lookAt(camPos, focus + camRot.LookVector * 6, camRot.UpVector)

		if a.returning and a.rollT >= 1 then
			stopFlip(false, nil)
		end
		return
	end

	local ex = exitCam
	if ex then
		ex.t += dt
		local u = smoothstep(ex.t / ex.dur)
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local back = if Juice.isFirstPerson() then 0.5 else Config.Camera.ThirdPersonDist
			local look = root.CFrame.LookVector
			local flatLook = Vector3.new(look.X, 0, look.Z)
			local f = if flatLook.Magnitude > 0.05 then flatLook.Unit else -Vector3.zAxis
			local goalPos = root.Position + Vector3.new(0, 2.2 + back * 0.25, 0) - f * back
			local goalCF = CFrame.lookAt(goalPos, root.Position + Vector3.new(0, 1.5, 0) + f * 4)
			cam.CFrame = ex.fromCF:Lerp(goalCF, u)
		end
		if ex.t >= ex.dur then
			cam.CameraType = ex.prevCamType
			exitCam = nil
			Juice.setExternalCamera(nil)
		end
	end
end)

local function beginInvert(s: FlipState, hum: Humanoid, root: BasePart, F: any)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local look = cam.CFrame.LookVector
	local yaw, pitch = yawPitchOf(look)
	local fwd = Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
	local body = RideBody.start(hum, root, "GravityFlip", fwd)
	body.maxStepDist = 120
	s.keepAlive = true
	s.gateCooldown = os.clock() + 0.65
	Juice.setExternalCamera("GravityFlip")
	local prevCam = cam.CameraType
	active = {
		state = s,
		body = body,
		grav = -1,
		roll = 0,
		rollFrom = 0,
		rollTo = math.pi,
		rollT = 0,
		yaw = yaw,
		pitch = math.clamp(pitch, -0.35, 0.35),
		vy = 18, -- gentle launch upward onto the ceiling track
		grounded = false,
		coyote = 0,
		jumpBuffer = 0,
		prevCamType = prevCam,
		gen = resetGen,
		returning = false,
	}
	Juice.playMusicalStep(5)
	Juice.bump(0.18)
	F.sound("swim", root.Position, 1.4, 0.7)
	F.puff(root.Position, Color3.fromHex("A09CF5"), 14)
end

local function beginReturn(a: ActiveFlip, F: any?)
	if a.returning then
		return
	end
	a.returning = true
	a.grav = 1
	a.rollFrom = a.roll
	a.rollTo = 0
	a.rollT = 0
	if F then
		F.sound("getUp", a.body.root.Position, 1.25, 0.6)
		F.puff(a.body.root.Position, Color3.fromHex("7FF5FF"), 12)
	end
end

-- Scan ALL BasePart descendants with a numeric TargetGravity attribute (catches both FlipGate and ReturnGate).
local function collectGates(m: Instance): { Gate }
	local out: { Gate } = {}
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			local tg = d:GetAttribute("TargetGravity")
			if typeof(tg) == "number" then
				local g = if tg < 0 then -1 else 1
				table.insert(out, { part = d, targetGravity = g })
			end
		end
	end
	return out
end

return {
	tags = { "GravityFlip" },
	attach = function(m: Instance, _tag: string, F: any): any
		if not m:IsA("Model") then
			return nil
		end
		local zone = F.zone(m)
		local gates = collectGates(m)
		if not zone or #gates == 0 then
			warn("[GravityFlip] requires Zone and gate part(s) with TargetGravity: " .. m:GetFullName())
			return nil
		end
		local s: FlipState = {
			m = m,
			zone = zone,
			gates = gates,
			gateCooldown = 0,
			keepAlive = false,
		}
		return s
	end,
	step = function(s: FlipState, _now: number, dt: number, F: any)
		local hum, root = RideBody.live()
		if not (hum and root) then
			if active and active.state == s then
				stopFlip(true, F)
			end
			return
		end

		local a = active
		if a and a.state == s then
			if a.gen ~= resetGen or RideBody.lost(a.body) or not s.zone:IsDescendantOf(workspace) then
				stopFlip(true, F)
				return
			end

			local d = math.min(dt, 0.05)
			local char = player.Character
			if char then
				rayParams.FilterDescendantsInstances = { char, s.zone }
			end

			-- Check return gates or exiting Zone.
			if not a.returning and os.clock() >= s.gateCooldown then
				if not F.inside(s.zone, root.Position, 1.5) then
					beginReturn(a, F)
				else
					for _, g in s.gates do
						if g.targetGravity > 0 and F.inside(g.part, root.Position, 2.2) then
							s.gateCooldown = os.clock() + 0.65
							beginReturn(a, F)
							break
						end
					end
				end
			end

			-- Camera-local movement projected onto horizontal world plane so controls stay intuitive.
			local cam = workspace.CurrentCamera
			local moveInput = F.getMoveInput() :: Vector2
			local wish = Vector3.zero
			if cam and moveInput.Magnitude > 0.05 then
				local look = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
				local f = if look.Magnitude > 0.05 then look.Unit else Vector3.new(-math.sin(a.yaw), 0, -math.cos(a.yaw))
				local right = Vector3.new(-f.Z, 0, f.X)
				local dirSign = if math.cos(a.roll) < 0 then -1 else 1
				wish = (right * (moveInput.X * dirSign) + f * moveInput.Y)
				if wish.Magnitude > 0.05 then
					wish = wish.Unit * math.min(moveInput.Magnitude, 1)
				end
			end

			local horiz = wish * CFG.RunSpeed
			-- Inverted floor raycast (+Y direction detects ceiling track above head/feet).
			local castDist = hum.HipHeight + root.Size.Y * 0.5 + 0.9
			local hit = if a.grav < 0
				then workspace:Raycast(root.Position, Vector3.yAxis * castDist, rayParams)
				else workspace:Raycast(root.Position, -Vector3.yAxis * castDist, rayParams)

			local grounded = hit ~= nil and (if a.grav < 0 then a.vy >= -1 else a.vy <= 1)
			local now = os.clock()
			if now - jumpQueuedAt <= 0.12 then
				a.jumpBuffer = 0.12
			else
				a.jumpBuffer = math.max(0, a.jumpBuffer - d)
			end
			if grounded then
				a.coyote = 0.11
			else
				a.coyote = math.max(0, a.coyote - d)
			end

			if a.grav < 0 then
				-- Gravity pulls UP toward the ceiling; Jump pushes DOWN away from the ceiling.
				if a.jumpBuffer > 0 and a.coyote > 0 then
					a.vy = -CFG.JumpSpeed
					grounded = false
					a.coyote = 0
					a.jumpBuffer = 0
					jumpQueuedAt = -math.huge
					F.sound("jump", root.Position, 1.25, 0.65)
				elseif grounded and hit then
					local desiredY = hit.Position.Y - (hum.HipHeight + root.Size.Y * 0.5)
					a.vy = math.clamp((desiredY - root.Position.Y) * 20, -12, 12)
				else
					local g = if a.vy < 0 then CFG.RiseGravity else CFG.FallGravity
					a.vy = math.min(68, a.vy + g * d)
				end
			else
				-- Smoothly settling back toward normal gravity while un-rolling.
				a.vy = math.max(-60, a.vy - CFG.RiseGravity * d)
			end
			a.grounded = grounded

			local vel = Vector3.new(horiz.X, a.vy, horiz.Z)
			local fwd = if horiz.Magnitude > 1
				then horiz.Unit
				else Vector3.new(-math.sin(a.yaw), 0, -math.cos(a.yaw))
			local orient = CFrame.lookAlong(Vector3.zero, fwd, Vector3.yAxis) * CFrame.Angles(0, 0, a.roll)
			RideBody.driveCF(a.body, vel, orient, d, horiz.Magnitude)
			return
		end

		-- Idle: check entry into any gate with TargetGravity < 0 inside Zone.
		if not active and not exitCam and os.clock() >= s.gateCooldown and RideBody.free() then
			if F.inside(s.zone, root.Position, 2.0) then
				for _, g in s.gates do
					if g.targetGravity < 0 and F.inside(g.part, root.Position, 2.2) then
						beginInvert(s, hum, root, F)
						break
					end
				end
			end
		end
	end,
}
