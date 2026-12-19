--!strict
-- Gravity that follows the ground (tag "GravityField"): little planets you run all the way round (Kind "Planet") and the inside of a
-- giant curve you run up, over and upside down (Kind "Loop"). There is no switch to hit: your own feet decide which way is down.
-- Kind "Spine": a long thing you run round anywhere along it, like a planet drawn out along a line (the banana planet). Children "S1".."Sn"
-- (attachments, down its middle), each with attribute R = how thick it is there.
-- Kind "Box": a block of air (Frame, Size) in which down is simply the other way (or any way): Frame's UpVector is up. Walk in and you fall up.
-- Attributes: Kind, Reach (how far above the surface it holds you), Radius;  Planet: Center;  Loop: Frame (CFrame: position = centre,
-- X = axis, surface point(angle) = centre + R (-Y cos + -Z sin)), HalfWidth, FromDeg, ToDeg.
-- Rides on RideBody like the other rides ("Ride" = "Gravity") but lets go at once when another ride wants you (RideBody.release).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")) :: any
local RideBody = require(script.Parent.Parent:WaitForChild("RideBody")) :: any
local Juice = require(script.Parent.Parent:WaitForChild("Juice")) :: any
local Sfx = require(script.Parent.Parent:WaitForChild("Sfx")) :: any

local player = Players.LocalPlayer
local C = Config.GravityField
local OWNER = "Gravity"
local LOOP_IN, LOOP_OUT = math.rad(14), math.rad(7) -- below this the loop is just floor: ordinary movement has it

type Field = { m: Model, planet: boolean, box: Vector3?, center: Vector3, frame: CFrame, radius: number, reach: number, half: number, from: number, to: number, spine: { { p: Vector3, r: number } }?, keepAlive: boolean, cooldown: number }
type Active = {
	f: Field, body: any, up: Vector3, camUp: Vector3, look: Vector3, pitch: number, vt: Vector3, vn: number, face: Vector3,
	coyote: number, jumpAt: number, grounded: boolean, camFrom: CFrame, camT: number, eyes: boolean?,
}
local active: Active? = nil
local leaving: { from: CFrame, t: number }? = nil
local jumpQueued = -math.huge
local touchLook = Vector2.zero
local ray = RaycastParams.new()
ray.FilterType, ray.RespectCanCollide = Enum.RaycastFilterType.Exclude, true

RideBody.onJump(function() jumpQueued = os.clock() end)
UserInputService.TouchMoved:Connect(function(touch: InputObject, gpe: boolean)
	if not gpe and active then touchLook += Vector2.new(touch.Delta.X, touch.Delta.Y) end
end)

-- the usual camera scripts are asleep while this one drives, so holding the right button has to lock the mouse here (that is "look around")
UserInputService.InputBegan:Connect(function(i: InputObject, gpe: boolean)
	if active and not gpe and i.UserInputType == Enum.UserInputType.MouseButton2 then UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition end
end)
local function letGo()
	if UserInputService.MouseBehavior == Enum.MouseBehavior.LockCurrentPosition then UserInputService.MouseBehavior = Enum.MouseBehavior.Default end
end
UserInputService.InputEnded:Connect(function(i: InputObject)
	if active and i.UserInputType == Enum.UserInputType.MouseButton2 then letGo() end
end)

-- up at p, height above the surface, and whether the field reaches p; angle = how far round a loop (0 = floor)
local function read(f: Field, p: Vector3): (Vector3, number, boolean, number)
	local sp = f.spine
	if sp then
		local best, at, r = math.huge, sp[1].p, sp[1].r
		for i = 1, #sp - 1 do
			local a, b = sp[i], sp[i + 1]
			local ab = b.p - a.p
			local u = math.clamp((p - a.p):Dot(ab) / ab:Dot(ab), 0, 1)
			local q = a.p + ab * u
			local rr = a.r + (b.r - a.r) * u
			local d = (p - q).Magnitude - rr
			if d < best then best, at, r = d, q, rr end
		end
		local d = p - at
		return if d.Magnitude > 0.01 then d.Unit else Vector3.yAxis, d.Magnitude - r, best < f.reach, 0
	end
	if f.planet then
		local d = p - f.center
		local alt = d.Magnitude - f.radius
		return d.Unit, alt, alt < f.reach, 0
	end
	local q = f.frame:PointToObjectSpace(p)
	local b = f.box
	if b then return f.frame.UpVector, q.Y + b.Y, math.abs(q.X) < b.X and math.abs(q.Y) < b.Y and math.abs(q.Z) < b.Z, 0 end
	local r = math.sqrt(q.Y * q.Y + q.Z * q.Z)
	local a = math.atan2(-q.Z, -q.Y)
	local up = f.frame:VectorToWorldSpace(Vector3.new(0, -q.Y, -q.Z)).Unit
	return up, f.radius - r, math.abs(q.X) < f.half and a > f.from and a < f.to and f.radius - r < f.reach, a
end
do -- the two formulas above, checked once
	local f = { planet = false, center = Vector3.zero, frame = CFrame.new(0, 100, 0), radius = 90, reach = 20, half = 10, from = -0.5, to = math.pi } :: any
	local up, alt, inside, a = read(f, Vector3.new(0, 13, 0))
	assert(up.Y > 0.99 and math.abs(alt - 3) < 1e-3 and inside and math.abs(a) < 1e-3, "loop floor")
	up, alt, inside, a = read(f, Vector3.new(0, 187, 0))
	assert(up.Y < -0.99 and math.abs(alt - 3) < 1e-3 and math.abs(math.abs(a) - math.pi) < 1e-3, "loop ceiling")
	local long = { spine = { { p = Vector3.zero, r = 5 }, { p = Vector3.new(0, 0, 40), r = 9 } }, reach = 12 } :: any
	up, alt, inside = read(long, Vector3.new(0, 10, 20))
	assert(up.Y > 0.99 and math.abs(alt - 3) < 1e-3 and inside, "half way along a spine")
	up, alt = read(long, Vector3.new(0, 0, 52))
	assert(up.Z > 0.99 and math.abs(alt - 3) < 1e-3, "round the end of it")
	up, alt, inside, a = read(f, Vector3.new(0, 100, -87))
	assert(up.Z > 0.99 and math.abs(a - math.pi / 2) < 1e-3, "loop wall is ahead")
end

local function flatten(v: Vector3, up: Vector3): Vector3?
	local p = v - up * v:Dot(up)
	return if p.Magnitude > 1e-3 then p.Unit else nil
end

local function stop(keepSpeed: boolean)
	local a = active
	if not a then return end
	active = nil
	RideBody.hold = nil
	a.f.keepAlive = false
	a.f.cooldown = os.clock() + 0.35
	letGo()
	Juice.gravityGrounded = false
	local cam = workspace.CurrentCamera
	leaving = { from = cam.CFrame, t = 0 }
	RideBody.stop(a.body, if keepSpeed then a.vt + a.up * a.vn else nil)
end
local function dropCamera()
	if leaving then
		leaving = nil
		Juice.setExternalCamera(nil)
		workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	end
end
local function drop()
	stop(false)
	dropCamera()
end
Juice.ResetFired.Event:Connect(drop)
player:GetAttributeChangedSignal("InCourse"):Connect(drop)

local function start(f: Field, hum: Humanoid, root: BasePart, up: Vector3)
	local v = root.AssemblyLinearVelocity
	local cam = workspace.CurrentCamera
	local look = flatten(cam.CFrame.LookVector, up) or flatten(root.CFrame.LookVector, up) or Vector3.zAxis
	local body = RideBody.start(hum, root, OWNER, look)
	body.maxStepDist = 120
	f.keepAlive = true
	leaving = nil
	local vn = v:Dot(up)
	active = { f = f, body = body, up = up, camUp = cam.CFrame.UpVector, look = look, pitch = -0.3, vt = v - up * vn, vn = math.min(vn, 20), face = look,
		coyote = 0, jumpAt = -math.huge, grounded = false, camFrom = cam.CFrame, camT = 0 }
	RideBody.hold = function() stop(false) end
	Juice.setExternalCamera(OWNER)
end

RunService:BindToRenderStep("PeelGravityCam", Enum.RenderPriority.Camera.Value + 2, function(dt: number)
	local cam = workspace.CurrentCamera
	local a = active
	if a then
		cam.CameraType = Enum.CameraType.Scriptable
		-- the camera's up eases after the body's, and its heading slides along with it: straight ahead stays straight ahead
		local k = 1 - math.exp(-C.CamFollow * dt)
		local up = (if a.camUp:Dot(a.up) < -0.98 then (a.camUp + a.look:Cross(a.camUp) * 0.35).Unit else a.camUp):Lerp(a.up, k)
		a.camUp = if up.Magnitude > 0.05 then up.Unit else (a.camUp + a.look:Cross(a.camUp) * 0.1).Unit -- exactly opposite: roll over sideways, so ahead stays ahead
		a.look = flatten(a.look, a.camUp) or a.look
		local turn = Vector2.zero
		if UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default then
			local d = UserInputService:GetMouseDelta()
			turn += Vector2.new(d.X, d.Y) * 0.0042
		end
		turn += touchLook * 0.006
		touchLook = Vector2.zero
		for _, i in UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1) do
			if i.KeyCode == Enum.KeyCode.Thumbstick2 and i.Position.Magnitude > 0.14 then
				turn += Vector2.new(i.Position.X, -i.Position.Y) * 2.6 * dt
			end
		end
		a.look = CFrame.fromAxisAngle(a.camUp, -turn.X):VectorToWorldSpace(a.look)
		a.pitch = math.clamp(a.pitch - turn.Y, -1.35, 0.9)
		local rot = CFrame.lookAlong(Vector3.zero, a.look, a.camUp) * CFrame.Angles(a.pitch, 0, 0)
		local eyes = Juice.isFirstPerson()
		local goal = if eyes then CFrame.new(a.body.root.Position + a.camUp * 1.7) * rot else CFrame.new(a.body.root.Position + a.camUp * 2.2) * rot * CFrame.new(0, 0, Config.Camera.ThirdPersonDist + 2)
		if eyes or eyes ~= a.eyes then -- the stock camera would hide (and bring back) your own body; it is asleep
			a.eyes = eyes
			for _, d in (a.body.root.Parent :: Instance):GetDescendants() do if d:IsA("BasePart") then d.LocalTransparencyModifier = if eyes then 1 else 0 end end
		end
		a.camT = math.min(1, a.camT + dt / 0.45)
		cam.CFrame = a.camFrom:Lerp(goal, a.camT * a.camT * (3 - 2 * a.camT))
		cam.Focus = CFrame.new(a.body.root.Position)
		return
	end
	local l = leaving
	if l then
		l.t += dt / 0.4
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") and l.t < 1 then
			local look = flatten(l.from.LookVector, Vector3.yAxis) or Vector3.zAxis
			local goal = CFrame.new(root.Position + Vector3.yAxis * 2.2) * CFrame.lookAlong(Vector3.zero, look) * CFrame.Angles(-0.25, 0, 0)
				* CFrame.new(0, 0, if Juice.isFirstPerson() then 0.5 else Config.Camera.ThirdPersonDist)
			cam.CFrame = l.from:Lerp(goal, l.t * l.t * (3 - 2 * l.t))
		else
			dropCamera()
		end
	end
end)

return {
	tags = { "GravityField" },
	attach = function(m: Instance, _tag: string, _F: any): any
		assert(m:IsA("Model"), "GravityField must be a Model")
		local function at(n: string, d: any): any
			local v = m:GetAttribute(n)
			return if v == nil then d else v
		end
		local planet = at("Kind", "Planet") == "Planet"
		local box = if at("Kind", "Planet") == "Box" then (at("Size", Vector3.one * 20) :: Vector3) / 2 else nil
		local spine: { { p: Vector3, r: number } }? = nil
		if at("Kind", "Planet") == "Spine" then
			local list = {}
			for i = 1, 60 do
				local a = m:FindFirstChild("S" .. i, true)
				if not a then break end
				list[i] = { p = (a :: Attachment).WorldPosition, r = a:GetAttribute("R") or 8 }
			end
			assert(#list > 1, "Spine needs S1..Sn")
			spine = list
		end
		return { m = m, planet = planet or spine ~= nil, spine = spine, box = box, center = at("Center", m:GetPivot().Position), frame = at("Frame", CFrame.identity), radius = at("Radius", 15), reach = at("Reach", 16),
			half = at("HalfWidth", 12) + 1, from = math.rad(at("FromDeg", -20)), to = math.rad(at("ToDeg", 180)), keepAlive = false, cooldown = 0 } :: Field
	end,
	step = function(f: Field, _now: number, dt: number, F: any)
		local hum, root = RideBody.live()
		local a = active
		if a and a.f == f then
			if not (hum and root) or RideBody.lost(a.body) then
				stop(false)
				return
			end
			local up, _, inside, angle = read(f, root.Position)
			if not inside or (not f.planet and not f.box and a.grounded and angle < LOOP_OUT) then
				stop(true)
				return
			end
			local now = os.clock()
			a.up = up
			-- steering is read off the camera, laid onto the ground under your feet
			local mv = F.getMoveInput() :: Vector2
			local f3 = flatten(a.look, up) or a.look
			local wish = f3 * mv.Y + f3:Cross(up) * mv.X
			if wish.Magnitude > 1 then wish = wish.Unit end
			local speed = a.vt.Magnitude
			a.vt = (flatten(a.vt, up) or Vector3.zero) * speed -- running round the curve costs no speed
			a.vt += (wish * C.RunSpeed - a.vt) * math.min(1, (if a.grounded then C.GroundAccel else C.AirAccel) * dt)
			ray.FilterDescendantsInstances = { root.Parent :: Instance }
			local stand = hum.HipHeight + root.Size.Y / 2
			local hit = workspace:Raycast(root.Position, -up * (stand + 1), ray)
			local grounded = hit ~= nil and a.vn <= 2
			a.coyote = if grounded then 0.1 else a.coyote - dt
			if now - jumpQueued < 0.13 and a.coyote > 0 and now - a.jumpAt > 0.25 then
				a.vn, a.coyote, a.jumpAt, jumpQueued, grounded = C.JumpSpeed, 0, now, -math.huge, false
				Juice.onJump()
			elseif grounded and hit then
				if not a.grounded and a.vn < -14 then
					Juice.land(-a.vn, speed)
					F.puff(hit.Position, nil, 6)
				end
				a.vn = math.clamp((stand - hit.Distance) * 18, -16, 16)
			else
				a.vn = math.max(-70, a.vn - (if a.vn > 0 then C.Rise else C.Fall) * dt)
			end
			for _, pad in CollectionService:GetTagged("FieldBounce") do -- gumdrops: straight off the planet, and it lets you go a long way up
				if a.vn <= 2 and (pad.Position - root.Position).Magnitude < 5 then
					a.vn, grounded, a.coyote, a.jumpAt = C.Bounce, false, 0, now
					Juice.addMove("bounce") -- not triggerBounce: that launch is Movement's, and it ends the planet's pull
					Sfx.cue("trampoline", 1.15)
				end
			end
			a.grounded = grounded
			Juice.gravityGrounded = grounded
			-- something solid in the way: slide along it
			if a.vt.Magnitude > 2 then
				local wall = workspace:Raycast(root.Position, a.vt.Unit * 2.2, ray)
				if wall and wall.Normal:Dot(up) < 0.6 then
					local n = flatten(wall.Normal, up)
					if n and a.vt:Dot(n) < 0 then a.vt -= n * a.vt:Dot(n) end
				end
				a.face = a.face:Lerp(a.vt.Unit, 1 - math.exp(-14 * dt))
			end
			a.face = flatten(a.face, up) or f3
			RideBody.driveCF(a.body, a.vt + up * a.vn, CFrame.lookAlong(Vector3.zero, a.face, up), dt, a.vt.Magnitude)
			return
		end
		if a or not (hum and root) or not RideBody.free() or os.clock() < f.cooldown then return end
		local up, alt, inside, angle = read(f, root.Position)
		if inside and (f.planet or f.box or (angle > LOOP_IN and alt < 9)) then start(f, hum, root, up) end
	end,
}
