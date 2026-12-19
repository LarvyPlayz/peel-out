--!strict
-- Gives every player's character its body language (BodyPose) from how it really moves. The local player knows its own moves
-- (wall run, swing, slide, ride); they are sent to the server once per change (remote BodyMode -> Player attributes BodyMode /
-- BodyData) so everyone else's client can draw them too.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Juice = require(script.Parent:WaitForChild("Juice")) :: any
local BodyPose = require(script.Parent:WaitForChild("BodyPose"))

local me = Players.LocalPlayer
local RANGE = 260
local SPIN_TIME: number = (require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")) :: any).Combat.SpinTime
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BodyMode") :: RemoteEvent

type Body = {
	player: Player, char: Model, hum: Humanoid, root: BasePart, rig: BodyPose.Rig,
	phase: number, air: number, vy: number, yaw: number, lean: number, bank: number, land: number, jump: number, fall: number,
	flip: number?, flipTime: number, flipSide: number, still: number, drag: Vector2, lastV: Vector3, spin: number?,
}
local bodies: { [Model]: Body } = {}
local kicked = 0

local function watch(p: Player)
	local function go(char: Model)
		local hum, root = char:WaitForChild("Humanoid", 10) :: Humanoid?, char:WaitForChild("HumanoidRootPart", 10) :: BasePart?
		char:WaitForChild("Flap4B", 10) -- the last joint to arrive
		task.wait()
		local rig = BodyPose.rig(char)
		if hum and root and rig then
			bodies[char] = { player = p, char = char, hum = hum, root = root, rig = rig, phase = 0, air = 0, vy = 0, yaw = 0, lean = 0, bank = 0, land = 0, jump = 0, fall = 0,
				flip = nil, flipTime = 0.6, flipSide = 0, still = 0, drag = Vector2.zero, lastV = Vector3.zero }
		end
	end
	p.CharacterAdded:Connect(go)
	p.CharacterRemoving:Connect(function(char) bodies[char] = nil end)
	if p.Character then task.spawn(go, p.Character) end
end
Players.PlayerAdded:Connect(watch)
for _, p in Players:GetPlayers() do watch(p) end

local kickHook = Juice.onWallKick
Juice.onWallKick = function(n: Vector3)
	kickHook(n)
	local char = me.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then kicked = if root.CFrame.RightVector:Dot(n) > 0 then 1 else -1 end
end

-- ride attribute -> pose
local RIDES: { [string]: string } = { wallrun = "wall", PullStar = "fly", Pipe = "ball", Tube = "ball", Cart = "grind", rail = "grind", zip = "hang", pole = "hang", glide = "hang",
	wheel = "hang", peg = "hang", sling = "hang", Stage2D = "ball", Cannon = "ball", Soak = "soak", Dive = "swim", Cheer = "cheer" }

local sentMode: string?, sentData: any = nil, nil
local function localMode(): (string?, any)
	local pose = me:GetAttribute("Pose") :: string? -- holding up a bunch, or just walked into a crate
	if pose then return pose, nil end
	if me:GetAttribute("Form") == "Fish" then return "fish", nil end -- FeatureLib/FinFruit draws it, for everybody
	if os.clock() < ((me:GetAttribute("SpinUntil") :: number?) or 0) then return "spin", nil end -- Combat.client
	local point = Juice.getGrapplePoint()
	if point then return "swing", point end
	local ride = me:GetAttribute("Ride") :: string?
	if ride == "Gravity" then return if Juice.gravityGrounded then "field" else "fieldair", nil end
	if ride and RIDES[ride] then return RIDES[ride], if ride == "wallrun" then Juice.wallSide else nil end
	if Juice.isCrouching() then return "slide", nil end
	return nil, nil
end

local function ease(x: number, goal: number, rate: number, dt: number): number
	return goal + (x - goal) * math.exp(-rate * dt)
end

local function step(b: Body, dt: number)
	local root, hum = b.root, b.hum
	local mine = b.player == me
	local mode, data
	if mine then
		mode, data = localMode()
		if mode ~= sentMode or (mode == "wall" and data ~= sentData) then
			sentMode, sentData = mode, data
			remote:FireServer(mode, data)
		end
	else
		mode, data = b.player:GetAttribute("BodyMode") :: string?, b.player:GetAttribute("BodyData")
	end
	if mode == "fish" then mode = "swim" end -- the body is hidden under the fish: it may as well swim
	local twirl: number? = nil
	if mode == "spin" then -- a tail spin is one turn of the body, laid over whatever it was doing
		local turned = (b.spin or 0) + dt / SPIN_TIME
		b.spin, twirl, mode = turned, math.min(turned, 1), nil
	else
		b.spin = nil
	end
	local now = workspace:GetServerTimeNow() % 3600
	local cf, v3 = root.CFrame, root.AssemblyLinearVelocity
	local field = mode == "field" or mode == "fieldair"
	local lv = cf:VectorToObjectSpace(v3) -- the body's own axes: on a ceiling, up is down
	local vy = if field then lv.Y else v3.Y
	local flat = if field then Vector2.new(lv.X, lv.Z) else Vector2.new(v3.X, v3.Z)
	local speed = flat.Magnitude
	local grounded = if field then mode == "field" else hum.FloorMaterial ~= Enum.Material.Air

	if mode == nil or field then
		if vy - b.vy > 14 and vy > 17 then
			b.jump = 1
			if mine and kicked ~= 0 then
				b.flip, b.flipTime, b.flipSide = 0, 0.5, kicked
			elseif vy > 42 then
				b.flip, b.flipTime, b.flipSide = 0, math.clamp(vy / 90, 0.55, 0.95), 0
			end
			kicked = 0
		end
		if grounded and b.air > 0.12 then
			b.land = math.clamp(-b.vy / 60, 0.12, 1)
			b.flip = nil
		end
	else
		b.flip = nil
	end
	b.air = if grounded then 0 else b.air + dt
	b.vy = vy
	b.phase = (b.phase + 2 * math.pi * (if mode == "wall" then v3.Magnitude else speed) * dt / BodyPose.stride(speed)) % (2 * math.pi)
	b.still = if speed < 1.5 and grounded then b.still + dt else 0
	local yaw = math.atan2(cf.LookVector.X, cf.LookVector.Z)
	local turn = (yaw - b.yaw + math.pi) % (2 * math.pi) - math.pi
	b.yaw = yaw
	local run = math.clamp((speed - 8) / 26, 0, 1.25)
	b.lean = ease(b.lean, run * 0.3, 9, dt)
	b.bank = ease(b.bank, if grounded then math.clamp(turn / math.max(dt, 1 / 240) * 0.06 * run, -0.36, 0.36) else 0, 8, dt)
	b.land, b.jump = ease(b.land, 0, 8.5, dt), ease(b.jump, 0, 3.4, dt)
	b.fall = ease(b.fall, if not grounded and vy < -14 then math.clamp(-vy / 60, 0.3, 1) else 0, 7, dt)
	-- the tail trails behind turns, launches and stops
	local acc = cf:VectorToObjectSpace(v3 - b.lastV) / math.max(dt, 1 / 240)
	b.lastV = v3
	b.drag = b.drag:Lerp(Vector2.new(math.clamp(turn / math.max(dt, 1 / 240) * -0.35, -2.5, 2.5), math.clamp(-vy * 0.03 - acc.Z * 0.004, -2, 2)), 1 - math.exp(-12 * dt))

	local P: BodyPose.Params = { phase = b.phase, speed = speed, vy = vy, t = now, land = b.land, jump = b.jump, fall = b.fall, lean = b.lean, bank = b.bank, still = b.still, twirl = twirl }
	local pose = mode
	if mode == nil or field then
		pose = if grounded then "ground" else "air"
		if b.flip then
			local t = b.flip + dt / b.flipTime
			if t >= 1 then
				b.flip = nil
			else
				b.flip = t
				local k = t * t * (3 - 2 * t)
				P.tuck = math.sin(math.pi * t)
				if b.flipSide == 0 then P.spin = -k * 2 * math.pi else P.roll = -b.flipSide * k * 2 * math.pi end
			end
		end
	elseif mode == "wall" then
		P.side, P.speed = if data == -1 then -1 else 1, 30
	elseif mode == "swing" and typeof(data) == "Vector3" then
		local rope = data - root.Position
		if rope.Magnitude > 1 then
			local u = cf:VectorToObjectSpace(rope.Unit)
			P.up = u
			P.swing = math.clamp(u.Z * 1.7, -1, 1) -- the point is behind you (+z) = you are past it, going up
		end
	elseif mode == "hang" then
		local tilt = math.clamp(speed / 120, 0, 0.45)
		P.up = Vector3.new(0, 1, -tilt)
	end
	BodyPose.apply(b.rig, pose :: string, P, dt, b.drag)
end

-- PreSimulation: after Roblox's Animator, before the body is assembled
RunService.PreSimulation:Connect(function(dt: number)
	local cam = workspace.CurrentCamera
	for char, b in bodies do
		if not char.Parent then
			bodies[char] = nil
		elseif cam and (b.root.Position - cam.CFrame.Position).Magnitude < RANGE then
			step(b, math.min(dt, 0.05))
		end
	end
end)
