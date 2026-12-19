--!strict
-- Water you can dive into (tag "DiveWater"), unlike HydroWater, which only ever spits you out. Swim where you look, jump to rise, slide to
-- dolphin-dash (as a fish, after a Fin Fruit: nearly twice as fast, no breath to hold, leaps far higher); burst through the surface at speed and you leap out of it. Your breath is the row of bubbles beside you: the bubbles
-- rising from the floor (children "Air*") fill it up, and so does the surface.
-- Attributes: Kind "Box" (Frame, Size: the top face is the surface) or "Ball" (Center, Radius: a drop of water hanging in the sky).
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Scripts = script.Parent.Parent
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")) :: any
local C, FISH = Config.Dive, Config.Fish
local RideBody = require(Scripts:WaitForChild("RideBody")) :: any
local Juice = require(Scripts:WaitForChild("Juice")) :: any
local Sfx = require(Scripts:WaitForChild("Sfx")) :: any

local player = Players.LocalPlayer
local UP = Vector3.yAxis

type Air = { part: BasePart, back: number }
type Pool = { m: Instance, ball: boolean, frame: CFrame, half: Vector3, radius: number, air: { Air }, keepAlive: boolean, cooldown: number }
type Swim = { p: Pool, body: any, v: Vector3, face: Vector3, breath: number, dashAt: number, dash: Vector3, t: number, stroke: number, warned: number }
local pools: { Pool } = {}
local swim: Swim? = nil
local jumpAt, dashAt, touchHold = -math.huge, -math.huge, -math.huge
local safe: Vector3? = nil
local ray = RaycastParams.new()
ray.FilterType, ray.RespectCanCollide = Enum.RaycastFilterType.Exclude, true

RideBody.onJump(function() jumpAt = os.clock() end)
UserInputService.JumpRequest:Connect(function() touchHold = os.clock() + 0.16 end) -- a touchscreen repeats this while the button is held
Juice.SlideChanged.Event:Connect(function(on: boolean) if on then dashAt = os.clock() end end)

-- how far below the surface p is (negative = outside) and which way is out
local function depthAt(p: Pool, at: Vector3): (number, Vector3)
	if p.ball then
		local d = at - p.frame.Position
		return p.radius - d.Magnitude, if d.Magnitude > 0.01 then d.Unit else UP
	end
	local q = p.frame:PointToObjectSpace(at)
	if math.abs(q.X) > p.half.X or math.abs(q.Z) > p.half.Z or q.Y < -p.half.Y - 2 then return -math.huge, UP end
	return p.half.Y - q.Y, UP
end
do -- checked once: a box's surface is its top face, a ball's is all round
	local box = { ball = false, frame = CFrame.new(0, 10, 0), half = Vector3.new(5, 10, 5), radius = 0 } :: any
	assert(math.abs(depthAt(box, Vector3.new(0, 18, 0)) - 2) < 1e-4 and depthAt(box, Vector3.new(9, 18, 0)) < -1e6, "box depth")
	local d, out = depthAt({ ball = true, frame = CFrame.new(), half = Vector3.zero, radius = 20 } :: any, Vector3.new(15, 0, 0))
	assert(math.abs(d - 5) < 1e-4 and out.X > 0.99, "ball depth")
end

---------------------------------------------------------------- the breath bubbles, floating at your shoulder
local N = 8
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder, gui.Enabled = "PeelBreath", false, true, 5, false
gui.Parent = player:WaitForChild("PlayerGui")
local column = Instance.new("Frame")
column.Size, column.AnchorPoint, column.BackgroundTransparency, column.Parent = UDim2.fromOffset(34, 176), Vector2.new(0, 0.5), 1, gui
local dots: { Frame } = {}
for i = 1, N do
	local f = Instance.new("Frame")
	f.AnchorPoint, f.Position, f.Size = Vector2.new(0.5, 0.5), UDim2.new(0.5, 8 * math.sin(i / N * math.pi) - 4, 1 - (i - 0.5) / N, 0), UDim2.fromOffset(18, 18)
	f.BackgroundColor3, f.BackgroundTransparency = Color3.fromHex("CFF6FF"), 0.15
	local c, st, shine = Instance.new("UICorner"), Instance.new("UIStroke"), Instance.new("Frame")
	c.CornerRadius, c.Parent = UDim.new(1, 0), f
	st.Color, st.Thickness, st.Parent = Color3.fromHex("2A86B8"), 2, f
	shine.Size, shine.Position, shine.BackgroundColor3, shine.BorderSizePixel = UDim2.fromScale(0.3, 0.3), UDim2.fromScale(0.2, 0.16), Color3.new(1, 1, 1), 0
	local c2 = Instance.new("UICorner")
	c2.CornerRadius, c2.Parent, shine.Parent = UDim.new(1, 0), shine, f
	f.Parent = column
	dots[i] = f
end
local function showBreath(s: Swim)
	local cam = workspace.CurrentCamera
	local at = cam:WorldToViewportPoint((s.body.root :: BasePart).Position + cam.CFrame.RightVector * 2.6 + cam.CFrame.UpVector * 0.6)
	column.Position = UDim2.fromOffset(at.X, at.Y)
	local full = s.breath / C.Breath * N
	for i, f in dots do
		local k = math.clamp(full - (i - 1), 0, 1)
		f.Size = UDim2.fromOffset(18 * k, 18 * k)
		f.BackgroundColor3 = if s.breath < C.Warn then Color3.fromHex("FF9A8A") else Color3.fromHex("CFF6FF")
	end
end

---------------------------------------------------------------- what the world looks and sounds like from under there
local tint = Instance.new("ColorCorrectionEffect")
tint.Name, tint.Parent = "PeelUnderwater", Lighting
local haze = Instance.new("DepthOfFieldEffect")
haze.Name, haze.FocusDistance, haze.InFocusRadius, haze.NearIntensity, haze.FarIntensity, haze.Enabled, haze.Parent = "PeelUnderwaterHaze", 16, 34, 0, 0.42, false, Lighting
local motes = Instance.new("Part")
motes.Name, motes.Anchored, motes.CanCollide, motes.CanQuery, motes.CanTouch, motes.Transparency, motes.Size = "PeelMotes", true, false, false, false, 1, Vector3.new(26, 16, 26)
local dust = Instance.new("ParticleEmitter")
dust.Texture, dust.Rate, dust.Lifetime, dust.Speed, dust.SpreadAngle = "rbxasset://textures/particles/sparkles_main.dds", 0, NumberRange.new(2.5, 4), NumberRange.new(0.2, 0.8), Vector2.new(180, 180)
dust.Size, dust.Transparency, dust.LightEmission = NumberSequence.new(0.09, 0.14), NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.5), NumberSequenceKeypoint.new(1, 1) }), 0.4
dust.Shape, dust.ShapeStyle, dust.Parent = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume, motes
motes.Parent = workspace
local under = false
local eq: EqualizerSoundEffect? = nil
local function setUnder(on: boolean)
	if on == under then return end
	under = on
	player:SetAttribute("Underwater", on or nil) -- Music.client bends the stage's own track, beat and all
	TweenService:Create(tint, TweenInfo.new(0.35), { TintColor = if on then Color3.fromHex("C6E9FF") else Color3.new(1, 1, 1), Saturation = if on then 0.12 else 0, Brightness = if on then 0.015 else 0 }):Play()
	haze.Enabled, dust.Rate = on, if on then 26 else 0
	local group = SoundService:FindFirstChild("PeelSfx")
	if group and not eq then
		eq = Instance.new("EqualizerSoundEffect")
		eq.LowGain, eq.MidGain, eq.HighGain, eq.Enabled, eq.Parent = 2, -5, -24, false, group
	end
	if eq then eq.Enabled = on end
end
RunService:BindToRenderStep("PeelUnderwater", Enum.RenderPriority.Camera.Value + 30, function()
	local cam = workspace.CurrentCamera
	local at = cam.CFrame.Position
	local inside = false
	for _, p in pools do
		if depthAt(p, at) > 0.2 and (p.ball or (at - p.frame.Position).Magnitude < p.half.Magnitude + 1) then inside = true break end
	end
	setUnder(inside)
	if inside then motes.CFrame = CFrame.new(at + cam.CFrame.LookVector * 12) end
end)

---------------------------------------------------------------- getting out
local function stop(fling: Vector3?)
	local s = swim
	if not s then return end
	swim = nil
	RideBody.hold = nil
	s.p.keepAlive = false
	s.p.cooldown = os.clock() + 0.3
	gui.Enabled = false
	RideBody.stop(s.body, fling)
end
Juice.ResetFired.Event:Connect(function() stop(nil) end)

local function startPad(): BasePart?
	local maps, id = workspace:FindFirstChild("Maps"), player:GetAttribute("InCourse")
	local map = maps and typeof(id) == "string" and maps:FindFirstChild(id)
	local st = map and map:FindFirstChild("Start")
	return if st and st:IsA("BasePart") then st else nil
end

local function splash(F: any, at: Vector3, k: number)
	Sfx.cueAt("splash", at, k)
	F.puff(at, Color3.fromHex("D9FBFF"), math.floor(22 * k))
end

local function enter(p: Pool, hum: Humanoid, root: BasePart, F: any)
	RideBody.release()
	local v = root.AssemblyLinearVelocity
	local flat = Vector3.new(v.X, 0, v.Z)
	local body = RideBody.start(hum, root, "Dive", if flat.Magnitude > 2 then flat.Unit else root.CFrame.LookVector)
	body.maxStepDist = 120
	if body.track then body.track:Stop(0) end
	p.keepAlive = true
	swim = { p = p, body = body, v = v * 0.8, face = if v.Magnitude > 4 then v.Unit else root.CFrame.LookVector, breath = C.Breath, dashAt = -math.huge, dash = Vector3.zero, t = 0, stroke = 0, warned = 0 }
	RideBody.hold = function() stop(nil) end
	gui.Enabled = true
	splash(F, root.Position, math.clamp(v.Magnitude / 50, 0.5, 1.2))
	Juice.bump(math.clamp(v.Magnitude / 120, 0.1, 0.6))
end

local function step(s: Swim, now: number, dt: number, F: any)
	local root: BasePart = s.body.root
	local p = s.p
	s.t += dt
	local depth, out = depthAt(p, root.Position)
	for _, q in pools do -- waters that meet (a standing column in the sea): you are in whichever is deepest here
		local other = if q ~= p and q.m.Parent then depthAt(q, root.Position) else -1
		if other > math.max(depth, 0) + 1 then
			p.keepAlive, q.keepAlive, s.p = false, true, q
			p = q
			depth, out = depthAt(p, root.Position)
		end
	end
	local clock = os.clock()

	-- steering: where the camera looks, all three axes
	local cam = workspace.CurrentCamera.CFrame
	local mv = F.getMoveInput() :: Vector2
	local wish = cam.LookVector * mv.Y + cam.RightVector * mv.X
	local up = UserInputService:IsKeyDown(Enum.KeyCode.Space) or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonA) or clock < touchHold
	if up then wish += (if p.ball then out else UP) * 0.9 end
	if wish.Magnitude > 1 then wish = wish.Unit end
	local fish = player:GetAttribute("Form") == "Fish"
	local top, dash = if fish then FISH.Speed else C.Speed, if fish then FISH.Dash else C.DashSpeed
	s.v += (wish * top - s.v) * math.min(1, (if wish.Magnitude > 0.1 then C.Accel else C.Drag) * dt)
	if clock - dashAt < 0.15 and clock - s.dashAt > C.DashGap then
		dashAt, s.dashAt = -math.huge, clock
		s.dash = if wish.Magnitude > 0.1 then wish.Unit else s.face
		s.v = s.dash * dash
		s.stroke = 0
		Sfx.cue("dive", 1.2)
		F.puff(root.Position - s.dash * 2, Color3.fromHex("E6FCFF"), 12)
		Juice.addMove("dash")
	end
	local dashing = clock - s.dashAt < C.DashTime
	F.shared.dashing = dashing
	if dashing then s.v = s.dash * dash end

	-- the surface
	if not p.ball and depth < 2.2 then
		if clock - jumpAt < 0.15 or s.v.Y > C.LeapSpeed then
			jumpAt = -math.huge
			local flat = Vector3.new(s.v.X, 0, s.v.Z)
			splash(F, root.Position, 0.9)
			stop(flat * 1.1 + UP * (if fish then math.clamp(s.v.Y * 1.2, C.HopOut, FISH.Leap) else math.max(C.HopOut, s.v.Y * 1.05)))
			return
		end
		if s.v.Y > 0 then s.v = Vector3.new(s.v.X, math.min(s.v.Y, math.max(0, (depth - 0.9) * 8)), s.v.Z) end -- bob just under it
	elseif p.ball and depth < 1.4 then
		local vn = s.v:Dot(out)
		if vn > C.Speed * 0.8 or clock - jumpAt < 0.15 and vn > -6 then
			jumpAt = -math.huge
			splash(F, root.Position, 1)
			p.cooldown = clock + 0.6
			stop(s.v - out * vn + out * math.max(C.BallLeap, vn * 1.2))
			return
		elseif vn > 0 then
			s.v -= out * vn
		end
	end
	if depth < -3 then stop(s.v) return end -- carried out somehow: just let go

	-- walls and coral: slide along whatever is in the way
	ray.FilterDescendantsInstances = { root.Parent :: Instance }
	for _ = 1, 2 do
		if s.v.Magnitude < 1 then break end
		local hit = workspace:Spherecast(root.Position - s.v.Unit * 0.4, 1.1, s.v.Unit * (s.v.Magnitude * dt + 1.1), ray)
		if not hit then break end
		local into = s.v:Dot(hit.Normal)
		if into >= 0 then break end
		s.v -= hit.Normal * into
		if dashing then s.dash = if s.v.Magnitude > 1 then s.v.Unit else s.dash end
	end

	-- breath
	for _, a in p.air do
		if clock > a.back and (a.part.Position - root.Position).Magnitude < C.AirReach then
			a.back = clock + C.AirBack
			s.breath = math.min(C.Breath, s.breath + C.AirGives)
			Sfx.cue("bubble", 1 + math.random() * 0.2)
			F.puff(a.part.Position, Color3.fromHex("E6FCFF"), 8)
		end
		a.part.LocalTransparencyModifier = if clock > a.back then 0 else 1
	end
	if fish then
		s.breath = C.Breath
	elseif depth < 2.4 and not p.ball then
		s.breath = math.min(C.Breath, s.breath + 30 * dt)
	else
		s.breath -= dt
		if s.breath < C.Warn and clock - s.warned > 1 then
			s.warned = clock
			Sfx.cue("heartbeat", 1.2)
			if s.breath > C.Warn - 1.1 then F.callout("NEED AIR!", Color3.fromHex("FF9A8A")) end
		end
		if s.breath <= 0 then
			local start = startPad()
			local back = safe or (start and start.Position + UP * 5) or root.Position
			stop(nil)
			root.CFrame = CFrame.new(back + UP * 2) * CFrame.Angles(0, math.atan2(-root.CFrame.LookVector.X, -root.CFrame.LookVector.Z), 0)
			root.AssemblyLinearVelocity = UP * 18
			Juice.BounceFired:Fire(UP * 18)
			Juice.unbindCombo()
			Sfx.cue("splash", 1.2)
			F.callout("GLUB GLUB...", Color3.fromHex("7FD8FF"))
			return
		end
	end
	gui.Enabled = not fish
	if not fish then showBreath(s) end

	-- the body points the way it swims, upright when it just hangs there
	local speed = s.v.Magnitude
	s.stroke += dt
	if speed > 3 then s.face = s.face:Lerp(s.v.Unit, 1 - math.exp(-9 * dt)) end
	local f = s.face
	if math.abs(f.Y) > 0.94 then f = (Vector3.new(f.X, 0.94 * math.sign(f.Y), f.Z) + Vector3.new(cam.LookVector.X, 0, cam.LookVector.Z) * 0.2).Unit end
	local flat = Vector3.new(f.X, 0, f.Z)
	local idle = CFrame.lookAlong(Vector3.zero, if flat.Magnitude > 0.05 then flat.Unit else Vector3.zAxis)
	local look = idle:Lerp(CFrame.lookAlong(Vector3.zero, f), math.clamp(speed / 12, 0, 1))
	local bob = if speed < 4 then UP * math.sin(now * 2.2) * 0.9 else Vector3.zero
	RideBody.driveCF(s.body, s.v + bob, look, dt, speed)
end

return {
	tags = { "DiveWater" },
	attach = function(m: Instance, _tag: string, F: any): any
		local ball = m:GetAttribute("Kind") == "Ball"
		local p: Pool = { m = m, ball = ball, frame = if ball then CFrame.new(m:GetAttribute("Center") :: Vector3) else m:GetAttribute("Frame") :: CFrame, half = if ball then Vector3.zero else (m:GetAttribute("Size") :: Vector3) / 2,
			radius = m:GetAttribute("Radius") :: number? or 0, air = {}, keepAlive = false, cooldown = 0 }
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") and string.sub(d.Name, 1, 3) == "Air" then table.insert(p.air, { part = d, back = 0 }) end
		end
		table.insert(pools, p)
		F.shared.dive = function(at: Vector3): boolean -- HydroWater leaves these places alone
			for _, q in pools do if not q.ball and math.abs(q.frame:PointToObjectSpace(at).X) < q.half.X and math.abs(q.frame:PointToObjectSpace(at).Z) < q.half.Z then return true end end
			return false
		end
		return p
	end,
	step = function(p: Pool, now: number, dt: number, F: any)
		for i, a in p.air do -- the bubbles breathe
			a.part.CFrame = CFrame.new(a.part.Position) * CFrame.Angles(0, now * 0.6 + i, 0)
		end
		local s = swim
		if s and s.p == p then
			if RideBody.lost(s.body) then stop(nil) else step(s, now, math.min(dt, 0.05), F) end
			return
		end
		if s then return end
		F.shared.dashing = false
		local hum, root = RideBody.live()
		if not (hum and root) then return end
		if F.floor and F.floor.Anchored and not (F.floor.Parent and F.floor.Parent:HasTag("Sink")) then safe = root.Position end
		if os.clock() < p.cooldown or not RideBody.open() or Juice.getExternalCamera() == "StageIntro" then return end
		local depth = depthAt(p, root.Position)
		if depth > (if p.ball then 1.2 else 0.6) then enter(p, hum, root, F) end
	end,
}
