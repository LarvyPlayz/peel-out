--!strict
-- 2D stage (tag "Stage2D"): drop into the pipe and you are a flat little cut-out, running and jumping left and right on one plane, seen
-- dead straight through a lens so long that nothing has depth; the cut-out moves in hand-drawn steps (12 poses a second). Collect its 3 loose bananas and the stage's bunch wakes up; reach the other pipe and you shoot out of its top mouth. Walk back into the first pipe and it lets you out where you came in.
-- The map builds every prop for real (FeatureKit.stage2d lists the pieces); this only adds the runner and the minis, moves the moving
-- pieces and does the physics. Attributes: Items (JSON), Frame (CFrame, LookVector = toward the camera), Size, Entry, Exit (Vector2,
-- stage units), EntryMouth, ExitMouth, ExitFling (world), Banana (key in the map's Bananas folder), Speed (x of everything, 1),
-- Flip (jump turns gravity over instead), Closed (nobody gets in while it is set: the laptop's password).
-- x runs along Frame.RightVector, so it grows toward the LEFT of the screen.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")) :: any
local Scripts = script.Parent.Parent
local RideBody = require(Scripts:WaitForChild("RideBody")) :: any
local Juice = require(Scripts:WaitForChild("Juice")) :: any
local BodyPose = require(Scripts:WaitForChild("BodyPose"))
local Skins = require(ReplicatedStorage.Shared:WaitForChild("Skins"))
local Lock = require(Scripts:WaitForChild("BananaLock")) :: any

local player = Players.LocalPlayer
local C = Config.Stage2D
local W, H = 2.1, 3.2 -- the runner's box
local SCALE = 0.82 -- of a real body: drawn a head taller than its hit box, so it reads from this far away
local DEPTH = -3 -- the play plane, in front of the frame
local COYOTE, BUFFER, DOLLY = 0.11, 0.14, 0.75
local HOP = 0.26 -- s: out of the pipe you carry on by yourself this long, clear of the pipe standing in front of you
local ZOOM = 1.5 -- after a look at the whole picture the frame closes in and slides along with the runner
local MINIS = 3

type Item = { x: number, y: number, w: number, h: number, kind: string, move: { number }?, i: number, dx: number, dy: number, vx: number, vy: number, model: Model?, base: CFrame?, got: boolean?, mini: Model?, miniBase: CFrame? }
type Stage = {
	m: Model, frame: CFrame, size: Vector2, entry: Vector2, exit: Vector2, entryMouth: Vector3, exitMouth: Vector3, exitFling: Vector3, bananaName: string?, items: { Item },
	speed: number, flip: boolean, got: number, cooldown: number, keepAlive: boolean, map: Instance?, back: Vector3?, -- back = where the last player to enter was standing
}
type Run = {
	s: Stage, phase: string, t: number, body: any, x: number, y: number, vx: number, vy: number, face: number, grounded: boolean, bounced: boolean, coyote: number, buffer: number,
	on: Item?, rig: BodyPose.Rig, runner: Model, stride: number, land: number, jump: number, squash: number, hurt: number, beat: number,
	camFrom: CFrame, fovFrom: number, cam: number, zoom: number, look: Vector2, hop: number, down: number, away: boolean, hidden: { [BasePart]: number }, solid: { [BasePart]: boolean }, shown: boolean,
}
local run: Run? = nil
local swoop: { from: CFrame, fov: number, t: number, side: Vector3 }? = nil
local jumpHeld, jumpAt, touchHold = false, -math.huge, -math.huge
Scripts:SetAttribute("StageMinis", nil)

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function plane(s: Stage, x: number, y: number, z: number): Vector3
	return (s.frame * CFrame.new(x, y, z)).Position
end

---------------------------------------------------------------- input
UserInputService.InputBegan:Connect(function(i: InputObject, gpe: boolean)
	if not gpe and (i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.ButtonA or i.KeyCode == Enum.KeyCode.W or i.KeyCode == Enum.KeyCode.Up) then
		jumpHeld, jumpAt = true, os.clock()
	end
end)
UserInputService.InputEnded:Connect(function(i: InputObject)
	if i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.ButtonA or i.KeyCode == Enum.KeyCode.W or i.KeyCode == Enum.KeyCode.Up then jumpHeld = false end
end)
UserInputService.WindowFocusReleased:Connect(function() jumpHeld = false end)
UserInputService.JumpRequest:Connect(function() -- a touchscreen repeats this while the button is held
	if run and UserInputService.PreferredInput == Enum.PreferredInput.Touch then
		local now = os.clock()
		if now - touchHold > 0.1 then jumpAt = now end
		touchHold = now + 0.16
	end
end)

---------------------------------------------------------------- the stage's real banana sleeps until its minis are found
local function lock(s: Stage, on: boolean)
	Lock.set(Lock.find(s.m, s.bananaName), on)
end
local function showMinis(s: Stage)
	player:SetAttribute("StageMinis", if run and run.s == s then s.got else nil) -- HUD counter
end
local function resetMinis(s: Stage)
	s.got = 0
	for _, it in s.items do
		if it.kind == "mini" then
			it.got = false
			if it.mini then it.mini.Parent = s.m end
		end
	end
	lock(s, true)
end

---------------------------------------------------------------- camera
local function viewDistance(s: Stage): number
	local v = workspace.CurrentCamera.ViewportSize
	local t = math.tan(math.rad(C.CamFov) / 2)
	return math.max(s.size.Y * 0.56 / t, s.size.X * 0.53 / (t * v.X / math.max(v.Y, 1)))
end
-- dead straight on, always: the frame may slide and close in, it never turns, so it stays a picture and not a place
local function stageView(r: Run, dt: number): CFrame
	local s = r.s
	local far = viewDistance(s)
	r.zoom += ((if r.phase == "play" and r.t > C.InTime + 1.3 then ZOOM else 1) - r.zoom) * (1 - math.exp(-3 * dt))
	local v = workspace.CurrentCamera.ViewportSize
	local hh = math.tan(math.rad(C.CamFov) / 2) * far / r.zoom
	local lx, ly = math.max(0, s.size.X * 0.53 - hh * v.X / math.max(v.Y, 1)), math.max(0, s.size.Y * 0.56 - hh)
	local goal = Vector2.new(math.clamp(r.x - r.face * 5, -lx, lx), math.clamp(r.y + 3, -ly, ly * 1.35)) -- a little over the top: the timer sits there
	if r.zoom < 1.02 then goal = Vector2.zero end
	r.look += (goal - r.look) * (1 - math.exp(-4.5 * dt))
	local rise = if r.phase == "out" then smooth(r.t / C.OutTime) * s.size.Y * 0.5 else 0 -- follows you up the exit pipe
	local at = plane(s, r.look.X, r.look.Y + rise, DEPTH)
	return CFrame.lookAt(at + s.frame.LookVector * (far / r.zoom), at, s.frame.UpVector)
end

-- whatever stands between that far-away camera and the picture is hidden while you are in it
local blockers: { [BasePart]: number } = {}
local function clearView(s: Stage?)
	for p, t in blockers do if p.Parent then p.LocalTransparencyModifier = t end end
	table.clear(blockers)
	if not s then return end
	-- by hand: an overlap query skips everything built with CanQuery off, and that is most of the scenery
	local near, far = 14, viewDistance(s) + 6
	local hw, hh = s.size.X / 2 + 6, s.size.Y / 2 + 4
	for _, p in (s.map or workspace):GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 and p.Size.Magnitude < 190 and not p:IsDescendantOf(s.m) then
			local cf = s.frame:ToObjectSpace(p.CFrame)
			local r, u, b, z = cf.RightVector, cf.UpVector, cf.LookVector, p.Size / 2
			local ex, ey, ez = math.abs(r.X) * z.X + math.abs(u.X) * z.Y + math.abs(b.X) * z.Z, math.abs(r.Y) * z.X + math.abs(u.Y) * z.Y + math.abs(b.Y) * z.Z, math.abs(r.Z) * z.X + math.abs(u.Z) * z.Y + math.abs(b.Z) * z.Z
			if math.abs(cf.X) - ex < hw and math.abs(cf.Y) - ey < hh and -cf.Z - ez > near - 2 and -cf.Z - ez < far then
				blockers[p] = p.LocalTransparencyModifier
				p.LocalTransparencyModifier = 1
			end
		end
	end
end

local function showBody(r: Run, on: boolean)
	if r.shown == on then return end
	r.shown = on
	for p, t in r.hidden do if p.Parent then p.LocalTransparencyModifier = if on then t else 1 end end
end

local function finish(r: Run, aborted: boolean, F: any?, back: boolean?)
	run = nil
	clearView(nil)
	r.s.keepAlive = false
	r.s.cooldown = os.clock() + 1.2
	r.runner:Destroy()
	showBody(r, true)
	for p, c in r.solid do if p.Parent then p.CanCollide = c end end
	Juice.setViewmodelHidden("Stage2D", false)
	player:SetAttribute("StageMinis", nil)
	player:SetAttribute("StageFlip", nil)
	local cam = workspace.CurrentCamera
	if aborted then
		RideBody.stop(r.body, nil)
		cam.CameraType, cam.FieldOfView = Enum.CameraType.Custom, r.fovFrom
		Juice.setExternalCamera(nil)
		return
	end
	local mouth, fling = r.s.exitMouth, r.s.exitFling
	if back then -- out of the first pipe again, thrown clear of it so it does not swallow you twice
		mouth = r.s.entryMouth
		local d = (r.s.back or mouth + r.s.frame.LookVector * 10) - mouth
		d = Vector3.new(d.X, 0, d.Z)
		fling = (if d.Magnitude > 0.5 then d.Unit else r.s.frame.LookVector) * 17 + Vector3.yAxis * 30
	end
	RideBody.stop(r.body, fling)
	if F then
		if not back and F.shared.openLid then F.shared.openLid(mouth) end
		F.sound("jump", mouth, 1.35, 0.8)
		F.puff(mouth, Color3.fromHex("FFF1C9"), 18)
	end
	Juice.bump(0.25)
	swoop = { from = cam.CFrame, fov = cam.FieldOfView, t = 0, side = r.s.frame.LookVector }
end

Juice.ResetFired.Event:Connect(function()
	if run then finish(run, true, nil) end
	if swoop then
		swoop = nil
		workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
		Juice.setExternalCamera(nil)
	end
end)

-- travel (the world map, a portal) ends the stage first, or it would hold you back
task.spawn(function()
	local go = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("GoToCourse") :: RemoteEvent
	go.OnClientEvent:Connect(function()
		if run then finish(run, true, nil) end
	end)
end)

RunService:BindToRenderStep("PeelStageCam", Enum.RenderPriority.Camera.Value + 2, function(dt: number)
	local cam = workspace.CurrentCamera
	local r = run
	if r then
		cam.CameraType = Enum.CameraType.Scriptable
		r.cam = math.min(1, r.cam + dt / DOLLY)
		local u = smooth(r.cam)
		cam.CFrame = r.camFrom:Lerp(stageView(r, dt), u)
		cam.FieldOfView = r.fovFrom + (C.CamFov - r.fovFrom) * u
		cam.Focus = CFrame.new(plane(r.s, r.x, r.y, DEPTH))
		return
	end
	local w = swoop
	if w then
		w.t += dt / 0.8
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") and w.t < 1 then
			-- stays on the audience's side: behind you is the pipe you just left
			local back = if Juice.isFirstPerson() then 0.5 else Config.Camera.ThirdPersonDist
			local goal = CFrame.lookAt(root.Position + w.side * back + Vector3.yAxis * (2.2 + back * 0.25), root.Position + Vector3.yAxis * 1.5)
			local u = smooth(w.t)
			cam.CFrame, cam.FieldOfView = w.from:Lerp(goal, u), w.fov + (Juice.baseFov() - w.fov) * u
			cam.Focus = CFrame.new(root.Position)
		else
			swoop = nil
			cam.CameraType = Enum.CameraType.Custom
			Juice.setExternalCamera(nil)
		end
	end
end)

---------------------------------------------------------------- enter
local function enter(s: Stage, hum: Humanoid, root: BasePart, F: any)
	local cam = workspace.CurrentCamera
	local face = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	s.back = root.Position - root.AssemblyLinearVelocity * 0.4
	RideBody.release()
	local body = RideBody.start(hum, root, "Stage2D", if face.Magnitude > 0.1 then face.Unit else Vector3.zAxis)
	body.maxStepDist = 400
	s.keepAlive = true
	Juice.setExternalCamera("Stage2D")
	Juice.setViewmodelHidden("Stage2D", true)
	local runner = ReplicatedStorage.Assets.PeelRig:Clone() :: Model
	runner.Name = "Runner"
	Skins.dress(runner, (root.Parent :: Instance):GetAttribute("Skin") or Skins.DEFAULT)
	runner:ScaleTo(SCALE)
	runner:PivotTo(CFrame.new(0, -500, 0))
	local glow = Instance.new("Highlight") -- cut-out edge, so the runner never gets lost in the scenery
	glow.FillTransparency, glow.OutlineColor, glow.OutlineTransparency, glow.DepthMode = 1, Color3.fromHex("FFF8E6"), 0, Enum.HighlightDepthMode.Occluded
	glow.Parent = runner
	runner.Parent = s.m
	local hidden, solid = {}, {}
	clearView(s)
	for _, d in (root.Parent :: Instance):GetDescendants() do
		if d:IsA("BasePart") then
			hidden[d] = d.LocalTransparencyModifier
			solid[d] = d.CanCollide
		end
	end
	run = { s = s, phase = "in", t = 0, body = body, x = s.entry.X, y = s.entry.Y - 4, vx = 0, vy = 0, face = if s.exit.X < s.entry.X then 1 else -1, grounded = false, bounced = true, coyote = 0, buffer = 0,
		on = nil, rig = BodyPose.rig(runner) :: any, runner = runner, stride = 0, land = 0, jump = 0, squash = 0, hurt = 0, beat = 0, camFrom = cam.CFrame, fovFrom = cam.FieldOfView, cam = 0, zoom = 1, look = Vector2.zero, hop = HOP, down = 1, away = false,
		hidden = hidden, solid = solid, shown = true }
	showMinis(s)
	player:SetAttribute("StageFlip", if s.flip then true else nil)
	F.sound("swim", s.entryMouth, 1.25, 0.8)
	F.puff(s.entryMouth, Color3.fromHex("FFF1C9"), 12)
end

---------------------------------------------------------------- physics
local function overlap(x: number, y: number, h: number, it: Item): boolean
	return math.abs(x - it.x - it.dx) < (W + it.w) / 2 and math.abs(y - it.y - it.dy) < (h + it.h) / 2
end

local function draw(r: Run, dt: number)
	local s = r.s
	local right = r.face > 0 -- toward the right of the screen = -RightVector
	local look = -s.frame.RightVector * (if right then 1 else -1)
	local toCam = s.frame.LookVector
	r.squash *= math.exp(-9 * dt)
	local up = s.frame.UpVector * r.down
	local pos = plane(s, r.x, r.y, DEPTH) + up * (3 * SCALE - H / 2 - 0.05)
	r.runner:PivotTo(CFrame.lookAlong(pos, (look + toCam * 0.4).Unit, up))
	r.land *= math.exp(-9 * dt)
	r.jump *= math.exp(-4 * dt)
	local speed = math.abs(r.vx) / SCALE
	r.stride = (r.stride + 2 * math.pi * speed * dt / BodyPose.stride(speed)) % (2 * math.pi)
	local mode = if r.phase ~= "play" then "ball" elseif r.hurt > 0 then "soak" elseif r.grounded then "ground" else "air"
	r.beat += dt
	if r.beat < 1 / 12 and r.rig.mode == mode then return end
	local held = r.beat
	r.beat = 0
	BodyPose.apply(r.rig, mode, { phase = r.stride, speed = speed, vy = r.vy, t = os.clock(), land = r.land, jump = r.jump, fall = math.clamp(-r.vy * r.down / 60, 0, 0.8), tuck = if r.bounced and r.vy > 0 then 0.7 else 0 }, math.min(held, 0.05), Vector2.new(0, -r.vy * 0.03))
end

local function hurt(r: Run, F: any)
	r.x, r.y, r.vx, r.vy, r.down = r.s.entry.X, r.s.entry.Y, 0, 14, 1
	r.grounded, r.on, r.hurt, r.hop, r.away = false, nil, 0.35, HOP, false
	F.sound("splash", plane(r.s, r.x, r.y, DEPTH), 0.8, 0.8)
	Juice.bump(0.3)
end

local function play(r: Run, d: number, F: any)
	local s = r.s
	local go = 0
	if UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.Left) then go -= 1 end
	if UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right) then go += 1 end
	if go == 0 then go = math.clamp((F.getMoveInput() :: Vector2).X, -1, 1) end
	if r.hop > 0 then
		r.hop -= d
		go = if s.exit.X < s.entry.X then 1 else -1
	end
	if math.abs(go) > 0.08 then r.face = if go > 0 then 1 else -1 end
	r.vx += (-go * C.MoveSpeed - r.vx) * math.min(1, (if r.grounded then 18 else 11) * d)
	r.hurt = math.max(0, r.hurt - d)

	local now = os.clock()
	r.buffer = if now - jumpAt < BUFFER then BUFFER else math.max(0, r.buffer - d)
	r.coyote = if r.grounded then COYOTE else math.max(0, r.coyote - d)
	if r.buffer > 0 and r.coyote > 0 then
		if s.flip then
			r.down = -r.down
			r.vy = -r.down * 16
			r.grounded, r.coyote, r.buffer, jumpAt, r.on = false, 0, 0, -math.huge, nil
			r.squash = 1
		else
			r.vy, r.grounded, r.coyote, r.buffer, jumpAt, r.jump, r.on = C.JumpSpeed, false, 0, 0, -math.huge, 1, nil
		end
		F.sound("jump", plane(s, r.x, r.y, DEPTH), 1.15, 0.5)
	end
	if s.flip then
		r.vy = math.clamp(r.vy - r.down * C.Fall * d, -58, 58)
	else
		if r.vy > 8 and not r.bounced and not (jumpHeld or now < touchHold) then r.vy -= C.Rise * 1.1 * d end -- short hop
		r.vy = math.max(-68, r.vy - (if r.vy >= 0 then C.Rise else C.Fall) * d)
	end

	local on = r.on
	if on and r.grounded then -- carried by whatever you stand on
		r.x += on.vx * d
		r.y += on.vy * d
	end
	local nx = math.clamp(r.x + r.vx * d, -s.size.X / 2 + W / 2, s.size.X / 2 - W / 2)
	for _, it in s.items do
		-- a hair shorter than the runner: standing exactly on top must not read as running into the side
		if it.kind == "solid" and overlap(nx, r.y, H - 0.2, it) then
			nx = it.x + it.dx + (if r.x < it.x + it.dx then -1 else 1) * (it.w + W) / 2
			r.vx = 0
		end
	end
	r.x = nx
	local feet = r.y - H / 2
	local ny = math.min(r.y + r.vy * d, s.size.Y / 2 + H + 1)
	local landed: Item? = nil
	for _, it in s.items do
		if not overlap(r.x, ny, H, it) then continue end
		local top, under = it.y + it.dy + it.h / 2, it.y + it.dy - it.h / 2
		if it.kind == "solid" or it.kind == "oneway" then
			if r.down < 0 then -- walking on the underside of things
				if r.vy >= 0 and r.y + H / 2 <= under + 1.2 then ny, landed = under - H / 2 + 0.01, it elseif it.kind == "solid" and r.vy < 0 then ny, r.vy = top + H / 2, 0 end
			elseif r.vy <= 0 and feet >= top - 1.2 then
				ny, landed = top + H / 2 - 0.01, it
			elseif it.kind == "solid" and r.vy > 0 then
				ny, r.vy = under - H / 2, 0
			end
		elseif it.kind == "bounce" then
			if r.vy <= 0 then
				ny = top + H / 2 + 0.05
				r.vy, r.bounced, r.coyote, r.grounded, r.jump = C.JumpSpeed * 1.32, true, 0, false, 1
				F.sound("jump", plane(s, r.x, r.y, DEPTH), 1.55, 0.7)
				F.puff(plane(s, it.x, top, DEPTH), Color3.fromHex("FFFFFF"), 8)
			end
		elseif it.kind == "hazard" then
			hurt(r, F)
			return
		elseif it.kind == "mini" and not it.got then
			it.got = true
			s.got += 1
			if it.mini then it.mini.Parent = nil end
			Juice.playMusicalStep(s.got * 2)
			Juice.addMove("banana2d")
			Juice.burst("banana", plane(s, it.x, it.y, DEPTH))
			showMinis(s)
			if s.got == MINIS then
				Lock.free(Lock.find(s.m, s.bananaName), "THE BUNCH IS AWAKE!")
			end
		end
	end
	if ny < -s.size.Y / 2 - H or s.flip and ny > s.size.Y / 2 + H then
		hurt(r, F)
		return
	end
	if landed then
		if not r.grounded then r.land = math.clamp(math.abs(r.vy) / 60, 0.2, 0.8) end
		r.vy, r.bounced = 0, false
	end
	r.grounded, r.on, r.y = landed ~= nil, landed, ny
	local home = Vector2.new(r.x - s.entry.X, r.y - s.entry.Y)
	r.away = r.away or home.Magnitude > 5
	if r.away and math.abs(home.X) < 2.2 and math.abs(home.Y) < 5 then
		r.phase, r.t, r.x, r.vx, r.vy = "back", 0, s.entry.X, 0, 0
		F.sound("swim", plane(s, r.x, r.y, DEPTH), 1.1, 0.8)
		return
	end
	if math.abs(r.x - s.exit.X) < 3.1 and math.abs(r.y - s.exit.Y) < 3.6 then
		r.phase, r.t, r.x, r.vx, r.vy = "out", 0, s.exit.X, 0, 0
		F.sound("swim", plane(s, r.x, r.y, DEPTH), 1.4, 0.8)
	end
end

local function step(r: Run, d: number, F: any)
	local s, root = r.s, r.body.root
	d *= s.speed
	r.t += d
	for p in r.solid do if p.CanCollide then p.CanCollide = false end end
	local here = plane(s, r.x, r.y, -9) -- the unseen body waits in front of the stage, so the run's server checks see you there
	if r.phase == "in" then
		local u = r.t / C.InTime
		if u < 1 then -- your own body hops over the rim and sinks into the mouth
			here = s.entryMouth + Vector3.yAxis * (3 + 5 * u - 14 * u * u)
			if u > 0.8 then showBody(r, false) end
		else
			showBody(r, false)
			r.phase, r.y, r.vy = "play", s.entry.Y, 26
			F.puff(plane(s, r.x, r.y, DEPTH), Color3.fromHex("FFF1C9"), 10)
		end
	elseif r.phase == "play" then
		play(r, d, F)
	elseif r.phase == "back" then -- down the pipe you came in by
		r.y -= 22 * d
		here = s.entryMouth - Vector3.yAxis * 3
		if r.t >= 0.4 then
			root.CFrame = CFrame.new(s.entryMouth + Vector3.yAxis * 2) * root.CFrame.Rotation
			finish(r, false, F, true)
			return
		end
	else -- up the exit pipe: the figure shoots off the stage, then you pop out of the mouth on top
		r.vy = 46
		r.y += r.vy * d
		here = s.exitMouth - Vector3.yAxis * 4
		if r.t >= C.OutTime then
			root.CFrame = CFrame.new(s.exitMouth) * root.CFrame.Rotation
			finish(r, false, F)
			return
		end
	end
	draw(r, d)
	local v = (here - root.Position) * math.min(26, 1 / math.max(d, 0.001))
	local look = Vector3.new(s.exitFling.X, 0, s.exitFling.Z)
	RideBody.driveCF(r.body, v, CFrame.lookAlong(Vector3.zero, if look.Magnitude > 1 then look.Unit else s.frame.LookVector), d, math.abs(r.vx))
end

return {
	tags = { "Stage2D" },
	attach = function(m: Instance, _tag: string, _F: any): any
		assert(m:IsA("Model"), "Stage2D must be a Model")
		local function at(n: string): any
			local v = m:GetAttribute(n)
			assert(v ~= nil, "Stage2D needs " .. n)
			return v
		end
		local map: Instance? = m
		while map and map.Parent and map.Parent.Name ~= "Maps" do map = map.Parent end
		local s: Stage = { m = m, frame = at("Frame"), size = at("Size"), entry = at("Entry"), exit = at("Exit"), entryMouth = at("EntryMouth"), exitMouth = at("ExitMouth"), exitFling = at("ExitFling"),
			bananaName = m:GetAttribute("Banana") :: string?, items = {}, speed = m:GetAttribute("Speed") or 1, flip = m:GetAttribute("Flip") == true, got = 0, cooldown = 0, keepAlive = false, map = map }
		for i, e in HttpService:JSONDecode(at("Items")) do
			local it: Item = { x = e.x, y = e.y, w = e.w, h = e.h, kind = e.kind, move = e.move, i = i, dx = 0, dy = 0, vx = 0, vy = 0, model = m:FindFirstChild("Item" .. i) :: any }
			if it.model then it.base = it.model:GetPivot() end
			if it.kind == "mini" then
				local b = ReplicatedStorage.Assets.LooseBanana:Clone() :: Model
				b:ScaleTo(b:GetScale() * C.MiniSize / math.max(b:GetExtentsSize().Y, 0.1))
				for _, d in b:GetDescendants() do if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false end end
				local light = Instance.new("PointLight")
				light.Color, light.Range, light.Brightness, light.Parent = Color3.fromHex("FFD86B"), 7, 1.4, b:FindFirstChildWhichIsA("BasePart", true)
				it.mini, it.miniBase = b, s.frame * CFrame.new(it.x, it.y, DEPTH) * CFrame.Angles(0, 0, 0)
				b:PivotTo(it.miniBase)
				b.Parent = m
			end
			table.insert(s.items, it)
		end
		lock(s, true)
		player:GetAttributeChangedSignal("InCourse"):Connect(function() if s.got > 0 then resetMinis(s) end end)
		Juice.ResetFired.Event:Connect(function() resetMinis(s) end)
		return s
	end,
	step = function(s: Stage, now: number, dt: number, F: any)
		for _, it in s.items do -- gears, lifts, waves
			local mv = it.move
			if mv then
				local a = 2 * math.pi * now / mv[3] + (mv[4] or 0)
				local k, v = (1 - math.cos(a)) / 2, math.sin(a) * math.pi / mv[3]
				it.dx, it.dy, it.vx, it.vy = mv[1] * k, mv[2] * k, mv[1] * v, mv[2] * v
				if it.model and it.base then it.model:PivotTo(s.frame * CFrame.new(it.dx, it.dy, 0) * s.frame:ToObjectSpace(it.base)) end
			end
		end
		for _, it in s.items do -- flat minis: they bob, they never turn
			if it.mini and it.miniBase and not it.got then it.mini:PivotTo(it.miniBase * CFrame.new(0, math.sin(now * 3 + it.i) * 0.3, 0) * CFrame.Angles(0, 0, 0.25 * math.sin(now * 2 + it.i))) end
		end
		local r = run
		if r and r.s == s then
			if RideBody.lost(r.body) then
				finish(r, true, F)
			else
				step(r, math.min(dt, 0.05), F)
			end
			return
		end
		if r or swoop or s.m:GetAttribute("Closed") or os.clock() < s.cooldown or not RideBody.open() then return end
		local hum, root = RideBody.live()
		if hum and root then
			local d = root.Position - s.entryMouth
			if Vector3.new(d.X, 0, d.Z).Magnitude < 4.6 and d.Y > -4 and d.Y < 6 then enter(s, hum, root, F) end
		end
	end,
}
