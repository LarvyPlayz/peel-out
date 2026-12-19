--!strict
-- 2D stage (tag "Stage2D"): go in and you are a flat little cut-out on one plane, moving in hand-drawn steps (12 poses a second). Collect its
-- 3 minis and the stage's bunch wakes up; reach the way out and you are back in the world. Walk back into the way in and it lets you out there.
-- Every world's stage has its own rule of movement (attribute Mode):
--   "run"   run and jump (the toy theatre, the boiler, the old tree)        "flip"  jump turns gravity over (Kevin's laptop)
--   "swim"  all four ways, jump is a stroke up, slide is a dash (the bottle) "orbit" every disc pulls you to itself (the star chart)
-- and Wrap (a radius) bends the plane round a trunk: Frame stands on the axis, the picture turns with you as you run round it.
-- The map builds every prop for real (FeatureKit.stage2d lists the pieces); this only adds the runner and the minis, moves the moving
-- pieces and does the physics. Attributes: Items (JSON), Frame (CFrame, LookVector = toward the camera), Size, Entry, Exit (Vector2,
-- stage units), EntryMouth, ExitMouth, ExitFling (world), Banana (key in the map's Bananas folder), Speed (x of everything, 1),
-- View (Vector2: how much of a big stage is in the picture), Fov, Mini (an asset in ReplicatedStorage.Assets), Door ("Pipe": hop in from
-- above, "Hole": walk into a Kevin-shaped hole), Closed (nobody gets in while it is set: the laptop's password).
-- Item kinds: solid, oneway, bounce, hazard, mini, check (come back here), push (w x h of current, px / py), disc (r: ground all round).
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
local Pop = require(Scripts:WaitForChild("Pop")) :: any

local player = Players.LocalPlayer
local C = Config.Stage2D
local W, H = 2.1, 3.2 -- the runner's box
local SCALE = 0.82 -- of a real body: drawn a head taller than its hit box, so it reads from this far away
local DEPTH = -3 -- the play plane, in front of the frame
local COYOTE, BUFFER = 0.11, 0.14
local HOP = 0.26 -- s: out of the pipe you carry on by yourself this long, clear of the pipe standing in front of you
local ZOOM = 1.5 -- after a look at the whole picture the frame closes in and slides along with the runner
local MINIS = 3

type Item = { x: number, y: number, w: number, h: number, r: number, px: number, py: number, kind: string, move: { number }?, i: number, dx: number, dy: number, vx: number, vy: number, model: Model?, base: CFrame?, got: boolean?, mini: Model?, miniBase: CFrame? }
type Stage = {
	m: Model, mode: string, frame: CFrame, wrap: number?, size: Vector2, view: Vector2, fov: number, entry: Vector2, exit: Vector2, entryMouth: Vector3, exitMouth: Vector3, exitFling: Vector3, bananaName: string?, items: { Item },
	speed: number, hole: boolean, got: number, cooldown: number, keepAlive: boolean, map: Instance?, back: Vector3?, -- back = where the last player to enter was standing
}
type Run = {
	s: Stage, phase: string, t: number, body: any, x: number, y: number, vx: number, vy: number, face: number, grounded: boolean, bounced: boolean, coyote: number, buffer: number,
	on: Item?, rig: BodyPose.Rig, runner: Model, stride: number, land: number, jump: number, hurt: number, beat: number,
	from: Vector3, zoom: number, look: Vector2, hop: number, up: Vector2, away: boolean, hidden: { [BasePart]: number }, solid: { [BasePart]: boolean }, shown: boolean, inside: boolean,
	home: Vector2, dash: number, dashDir: Vector2, spin: number, held: boolean, cull: number, room: number?, fov: number?,
}
local run: Run? = nil
local leaving = false
local jumpHeld, jumpAt, dashAt, touchHold = false, -math.huge, -math.huge, -math.huge

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
-- the stage's own frame at x: the plane, or the tangent plane of the trunk it goes round
local function frameAt(s: Stage, x: number): CFrame
	if s.wrap then return s.frame * CFrame.Angles(0, -x / s.wrap, 0) * CFrame.new(0, 0, -s.wrap) end
	return s.frame * CFrame.new(x, 0, 0)
end
local function plane(s: Stage, x: number, y: number, z: number): Vector3 return (frameAt(s, x) * CFrame.new(0, y, z)).Position end
do -- once round the trunk and you are back where you were
	local s = { frame = CFrame.new(5, 6, 7), wrap = 10 } :: any
	assert((plane(s, 0, 2, -3) - plane(s, 20 * math.pi, 2, -3)).Magnitude < 1e-3 and math.abs((plane(s, 4, 0, -3) - Vector3.new(5, 6, 7)).Magnitude - 13) < 1e-3, "wrap")
	assert((frameAt(s, 1).Position - frameAt(s, 0).Position).Unit:Dot(s.frame.RightVector) > 0.9, "x grows along RightVector")
end

---------------------------------------------------------------- input
local JUMP = { [Enum.KeyCode.Space] = true, [Enum.KeyCode.ButtonA] = true, [Enum.KeyCode.W] = true, [Enum.KeyCode.Up] = true }
UserInputService.InputBegan:Connect(function(i: InputObject, gpe: boolean)
	if gpe or not JUMP[i.KeyCode] or run and run.s.mode == "orbit" and (i.KeyCode == Enum.KeyCode.W or i.KeyCode == Enum.KeyCode.Up) then return end -- round a disc, up is a way to run
	jumpHeld, jumpAt = true, os.clock()
end)
UserInputService.InputEnded:Connect(function(i: InputObject) if JUMP[i.KeyCode] then jumpHeld = false end end)
UserInputService.WindowFocusReleased:Connect(function() jumpHeld = false end)
UserInputService.JumpRequest:Connect(function() -- a touchscreen repeats this while the button is held
	if run and UserInputService.PreferredInput == Enum.PreferredInput.Touch then
		local now = os.clock()
		if now - touchHold > -0.06 then jumpAt = now end -- 0.1 s without one: a new press
		touchHold = now + 0.16
	end
end)
Juice.SlideChanged.Event:Connect(function(on: boolean) if on then dashAt = os.clock() end end)
local function key(a: Enum.KeyCode, b: Enum.KeyCode): number return if UserInputService:IsKeyDown(a) or UserInputService:IsKeyDown(b) then 1 else 0 end
local function stick(F: any): Vector2 -- x to the right of the screen, y up
	local x = key(Enum.KeyCode.D, Enum.KeyCode.Right) - key(Enum.KeyCode.A, Enum.KeyCode.Left)
	local y = key(Enum.KeyCode.W, Enum.KeyCode.Up) - key(Enum.KeyCode.S, Enum.KeyCode.Down)
	if x ~= 0 or y ~= 0 then return Vector2.new(x, y) end
	local mv = F.getMoveInput() :: Vector2
	return Vector2.new(math.clamp(mv.X, -1, 1), math.clamp(mv.Y, -1, 1))
end

---------------------------------------------------------------- the stage's real banana sleeps until its minis are found
local function lock(s: Stage, on: boolean) Lock.set(Lock.find(s.m, s.bananaName), on) end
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
	local t = math.tan(math.rad(s.fov) / 2)
	return math.max(s.view.Y * 0.56 / t, s.view.X * 0.53 / (t * v.X / math.max(v.Y, 1)))
end
local hillRay = RaycastParams.new()
hillRay.FilterType, hillRay.IgnoreWater = Enum.RaycastFilterType.Include, true
-- dead straight on, always: the frame may slide and close in, it never tilts, so it stays a picture and not a place
local function stageView(r: Run, dt: number): CFrame
	local s = r.s
	local far = viewDistance(s)
	local whole = s.view == s.size
	r.zoom += ((if whole and r.phase == "play" and r.t > C.InTime + 1.3 then ZOOM else 1) - r.zoom) * (1 - math.exp(-3 * dt))
	local v = workspace.CurrentCamera.ViewportSize
	local hh = math.tan(math.rad(s.fov) / 2) * far / r.zoom
	local lx, ly = math.max(0, s.size.X * 0.53 - hh * v.X / math.max(v.Y, 1)), math.max(0, s.size.Y * 0.56 - hh)
	local goal = Vector2.new(math.clamp(r.x - r.face * 5, -lx, lx), math.clamp(r.y + 3, -ly, ly * 1.35)) -- a little over the top: the timer sits there
	if s.wrap then goal = Vector2.new(r.x - r.face * 3, goal.Y) end
	if whole and r.zoom < 1.02 then goal = Vector2.zero end
	r.look += (goal - r.look) * (1 - math.exp(-4.5 * dt))
	local rise = if r.phase == "out" and not s.hole then smooth(r.t / C.OutTime) * 8 else 0 -- follows you up the exit pipe
	local f = frameAt(s, r.look.X)
	local at = (f * CFrame.new(0, r.look.Y + rise, DEPTH)).Position
	local back = far / r.zoom
	if s.wrap then -- round a tree there may be a cliff where the camera would stand: it comes closer and opens wider, the picture stays as big
		hillRay.FilterDescendantsInstances = { workspace.Terrain }
		local hill = workspace:Raycast(at + f.LookVector * 5, f.LookVector * back, hillRay)
		local room = if hill then math.clamp(hill.Distance + 2, 13, back) else back
		r.room = if r.room then r.room + (room - r.room) * (1 - math.exp(-(if room < r.room then 9 else 2) * dt)) else room
		r.fov = math.deg(2 * math.atan(math.tan(math.rad(s.fov) / 2) * back / r.room))
		back = r.room
	end
	return CFrame.lookAt(at + f.LookVector * back, at, f.UpVector)
end

-- whatever stands between that far-away camera and the picture is hidden while you are in it
local blockers: { [BasePart]: number } = {}
local scenery: { BasePart } = {}
local function clearView(s: Stage?, f: CFrame?)
	if not s or not f then
		for p, t in blockers do if p.Parent then p.LocalTransparencyModifier = t end end
		table.clear(blockers)
		table.clear(scenery)
		return
	end
	local near, far = if s.wrap then 9 else 14, viewDistance(s) + 6
	local hw, hh = s.view.X / 2 + 6, s.view.Y / 2 + 4
	if #scenery == 0 then
		-- by hand: an overlap query skips everything built with CanQuery off, and that is most of the scenery
		for _, p in (s.map or workspace):GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 1 and p.Size.Magnitude < 260 and not p:IsDescendantOf(s.m) and (p.Position - s.frame.Position).Magnitude < far + p.Size.Magnitude + s.size.Magnitude then table.insert(scenery, p) end
		end
	end
	for _, p in scenery do
		local cf = f:ToObjectSpace(p.CFrame)
		local r, u, b, z = cf.RightVector, cf.UpVector, cf.LookVector, p.Size / 2
		local ex, ey, ez = math.abs(r.X) * z.X + math.abs(u.X) * z.Y + math.abs(b.X) * z.Z, math.abs(r.Y) * z.X + math.abs(u.Y) * z.Y + math.abs(b.Y) * z.Z, math.abs(r.Z) * z.X + math.abs(u.Z) * z.Y + math.abs(b.Z) * z.Z
		local hit = math.abs(cf.X) - ex < hw and math.abs(cf.Y) - ey < hh and -cf.Z - ez > near - 2 and -cf.Z - ez < far
		if hit and not blockers[p] then
			blockers[p] = p.LocalTransparencyModifier
			p.LocalTransparencyModifier = 1
		elseif not hit and blockers[p] then
			p.LocalTransparencyModifier = blockers[p]
			blockers[p] = nil
		end
	end
end
local function lookFrame(r: Run): CFrame return if r.s.wrap then frameAt(r.s, r.look.X) * CFrame.new(0, r.look.Y, 0) else r.s.frame end

local function showBody(r: Run, on: boolean)
	if r.shown == on then return end
	r.shown = on
	for p, t in r.hidden do if p.Parent then p.LocalTransparencyModifier = if on then t else 1 end end
end
local function runnerAt(r: Run): Vector3 return plane(r.s, r.x, r.y, DEPTH) end

-- puts everything back; the body is wherever it is
local function close(r: Run)
	run = nil
	clearView(nil)
	r.s.keepAlive = false
	r.s.cooldown = os.clock() + 1.2
	r.runner:Destroy()
	showBody(r, true)
	for p, c in r.solid do if p.Parent then p.CanCollide = c end end
	Juice.setViewmodelHidden("Stage2D", false)
	player:SetAttribute("StageMinis", nil)
	player:SetAttribute("StageMode", nil)
	local cam = workspace.CurrentCamera
	cam.CameraType, cam.FieldOfView = Enum.CameraType.Custom, Juice.baseFov()
	Juice.setExternalCamera(nil)
end
local function abort(r: Run)
	RideBody.stop(r.body, nil)
	close(r)
end
local function leave(r: Run, F: any, back: boolean)
	if leaving then return end
	leaving = true
	local s = r.s
	local mouth, fling = s.exitMouth, s.exitFling
	if back then -- out of the way in again, thrown clear of it so it does not swallow you twice
		mouth = s.entryMouth
		local d = (s.back or mouth + s.frame.LookVector * 10) - mouth
		d = Vector3.new(d.X, 0, d.Z)
		fling = (if d.Magnitude > 0.5 then d.Unit else s.frame.LookVector) * 17 + Vector3.yAxis * (if s.hole then 16 else 30)
	end
	task.spawn(Pop.iris, function() return runnerAt(r) end, function()
		leaving = false
		if run ~= r then return nil end
		local root = r.body.root :: BasePart
		local ahead = Vector3.new(fling.X, 0, fling.Z)
		root.CFrame = CFrame.lookAlong(mouth, if ahead.Magnitude > 1 then ahead.Unit else root.CFrame.LookVector)
		RideBody.stop(r.body, fling)
		close(r)
		if not back and F.shared.openLid then F.shared.openLid(mouth) end
		F.sound("jump", mouth, 1.35, 0.8)
		F.puff(mouth, Color3.fromHex("FFF1C9"), 18)
		Juice.bump(0.25)
		return function() return root.Position end
	end)
end

Juice.ResetFired.Event:Connect(function() if run then abort(run) end end)
-- travel (the world map, a portal) ends the stage first, or it would hold you back
task.spawn(function()
	local go = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("GoToCourse") :: RemoteEvent
	go.OnClientEvent:Connect(function() if run then abort(run) end end)
end)
player:GetAttributeChangedSignal("Racing"):Connect(function() if run and player:GetAttribute("Racing") then abort(run) end end) -- a duel found you in here

RunService:BindToRenderStep("PeelStageCam", Enum.RenderPriority.Camera.Value + 2, function(dt: number)
	local r = run
	if not r or not r.inside then return end
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = stageView(r, dt)
	cam.FieldOfView = r.fov or r.s.fov
	cam.Focus = CFrame.new(runnerAt(r))
	if r.s.wrap then
		r.cull += dt
		if r.cull > 0.12 then
			r.cull = 0
			clearView(r.s, lookFrame(r))
		end
	end
end)

---------------------------------------------------------------- enter
local function enter(s: Stage, hum: Humanoid, root: BasePart, F: any)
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
	if s.m:GetAttribute("Flat") then
		-- A stage ON a screen (Kevin's laptop, FeatureLib/Laptop). The camera never closes in: you watch the monitor, with the game on it
		-- (owner, 2026-12-19). Kevin stays Kevin; the minis are one flat gold, like the blocks drawn on the glass.
		s.view = s.size * C.FlatView
		for _, it in s.items do
			if it.mini and not it.mini:FindFirstChildOfClass("Highlight") then
				local h = Instance.new("Highlight")
				h.FillColor, h.FillTransparency, h.OutlineColor, h.DepthMode, h.Parent = Color3.fromHex("FFD43F"), 0, Color3.fromHex("FFF7E6"), Enum.HighlightDepthMode.Occluded, it.mini
			end
		end
	end
	runner.Parent = s.m
	local hidden, solid = {}, {}
	for _, d in (root.Parent :: Instance):GetDescendants() do
		if d:IsA("BasePart") then
			hidden[d] = d.LocalTransparencyModifier
			solid[d] = d.CanCollide
		end
	end
	local ahead = if s.entry.X > 0 then 1 else -1
	local r: Run = { s = s, phase = "in", t = 0, body = body, x = s.entry.X, y = s.entry.Y - (if s.hole then 0 else 4), vx = 0, vy = 0, face = ahead, grounded = false, bounced = true, coyote = 0, buffer = 0,
		on = nil, rig = BodyPose.rig(runner) :: any, runner = runner, stride = 0, land = 0, jump = 0, hurt = 0, beat = 0, from = root.Position, zoom = 1,
		look = if s.view == s.size or s.m:GetAttribute("Flat") then Vector2.zero else Vector2.new(s.entry.X, s.entry.Y + 3), hop = HOP, up = Vector2.new(0, 1), away = false,
		hidden = hidden, solid = solid, shown = true, inside = false, home = s.entry, dash = -1, dashDir = Vector2.new(-ahead, 0), spin = 1, held = false, cull = 0 }
	run = r
	showMinis(s)
	player:SetAttribute("StageMode", s.mode)
	player:SetAttribute("StageMini", s.m:GetAttribute("Mini"))
	F.sound(if s.hole then "getUp" else "swim", s.entryMouth, if s.hole then 1.8 else 1.25, 0.8)
	F.puff(s.entryMouth, Color3.fromHex("FFF1C9"), 12)
	task.delay(0.2, function()
		Pop.iris(function() return s.entryMouth end, function()
			if run ~= r then return nil end
			r.inside = true
			showBody(r, false)
			clearView(s, lookFrame(r))
			return function() return runnerAt(r) end
		end)
	end)
end

---------------------------------------------------------------- physics
local function gap(s: Stage, dx: number): number -- sideways distance, the short way round a trunk
	if not s.wrap then return dx end
	local c = 2 * math.pi * s.wrap
	return (dx + c / 2) % c - c / 2
end
local function overlap(s: Stage, x: number, y: number, h: number, it: Item): boolean
	return math.abs(gap(s, x - it.x - it.dx)) < (W + it.w) / 2 and math.abs(y - it.y - it.dy) < (h + it.h) / 2
end

local function draw(r: Run, dt: number)
	local s = r.s
	local f = frameAt(s, r.x)
	local up = (f.RightVector * r.up.X + f.UpVector * r.up.Y).Unit
	-- the way he faces: "right of the screen" laid along his own floor; on a ceiling that is still the right of the screen
	local right = f.LookVector:Cross(up).Unit * (if r.s.mode == "orbit" or r.up.Y >= 0 then -1 else 1)
	local look = right * r.face
	local pos = plane(s, r.x, r.y, DEPTH)
	local swim = s.mode == "swim" and r.phase == "play"
	local vel = Vector2.new(r.vx, r.vy)
	if swim then
		local lean = if vel.Magnitude > 3 then math.clamp(r.vy / 30, -0.8, 0.8) else 0
		r.runner:PivotTo(CFrame.lookAlong(pos, (look + f.LookVector * 0.35 + up * lean * 0.6).Unit, up))
	else
		r.runner:PivotTo(CFrame.lookAlong(pos + up * (3 * SCALE - H / 2 - 0.05), (look + f.LookVector * 0.4).Unit, up))
	end
	r.land *= math.exp(-9 * dt)
	r.jump *= math.exp(-4 * dt)
	local rise = vel:Dot(r.up)
	local speed = (if swim then vel.Magnitude elseif s.mode == "orbit" then math.abs(vel:Dot(Vector2.new(r.up.Y, -r.up.X))) else math.abs(r.vx)) / SCALE
	r.stride = (r.stride + 2 * math.pi * speed * dt / BodyPose.stride(speed)) % (2 * math.pi)
	local mode = if r.phase ~= "play" then "ball" elseif r.hurt > 0 then "soak" elseif swim then "swim" elseif r.grounded then "ground" else "air"
	r.beat += dt
	if r.beat < 1 / 12 and r.rig.mode == mode then return end
	local held = r.beat
	r.beat = 0
	BodyPose.apply(r.rig, mode, { phase = r.stride, speed = speed, vy = rise, t = os.clock(), land = r.land, jump = r.jump, fall = math.clamp(-rise / 60, 0, 0.8), tuck = if r.bounced and rise > 0 then 0.7 else 0 }, math.min(held, 0.05), Vector2.new(0, -rise * 0.03))
end

local function hurt(r: Run, F: any)
	F.puff(runnerAt(r), Color3.fromHex("FFB3A8"), 10)
	r.x, r.y, r.vx, r.vy, r.up = r.home.X, r.home.Y, 0, if r.s.mode == "orbit" or r.s.mode == "swim" then 0 else 14, Vector2.new(0, 1)
	r.grounded, r.on, r.hurt, r.dash = false, nil, 0.35, -1
	r.hop, r.away = if r.home == r.s.entry then HOP else 0, r.home ~= r.s.entry
	F.sound("splash", runnerAt(r), 0.8, 0.8)
	Juice.bump(0.3)
end
-- the things every way of moving shares. true = it hurt, start over from here
local function touch(r: Run, it: Item, F: any): boolean
	local s = r.s
	if it.kind == "hazard" then
		hurt(r, F)
		return true
	elseif it.kind == "mini" and not it.got then
		it.got = true
		s.got += 1
		if it.mini then it.mini.Parent = nil end
		Juice.playMusicalStep(s.got * 2)
		Juice.addMove("banana2d")
		Juice.burst("banana", plane(s, it.x, it.y, DEPTH))
		showMinis(s)
		if s.got == MINIS then Lock.free(Lock.find(s.m, s.bananaName), "THE BUNCH IS AWAKE!") end
	elseif it.kind == "check" and (r.home.X ~= it.x or r.home.Y ~= it.y) then
		r.home = Vector2.new(it.x, it.y)
		Juice.playMusicalStep(5)
		F.puff(plane(s, it.x, it.y, DEPTH), Color3.fromHex("8CF5C8"), 10)
	end
	return false
end
local function doors(r: Run, F: any)
	local s = r.s
	local dx, dy = gap(s, r.x - s.entry.X), r.y - s.entry.Y
	r.away = r.away or math.abs(dx) > 5 or math.abs(dy) > 6
	if r.away and s.mode ~= "orbit" and math.abs(dx) < 2.2 and math.abs(dy) < 5 then
		r.phase, r.t, r.x, r.vx, r.vy = "back", 0, s.entry.X, 0, 0
		F.sound("swim", runnerAt(r), 1.1, 0.8)
		leave(r, F, true)
	elseif math.abs(gap(s, r.x - s.exit.X)) < 3.1 and math.abs(r.y - s.exit.Y) < 3.6 then
		r.phase, r.t, r.x, r.vx, r.vy = "out", 0, s.exit.X, 0, 0
		F.sound("swim", runnerAt(r), 1.4, 0.8)
		leave(r, F, false)
	end
end

-- run, and flip
local function play(r: Run, d: number, F: any)
	local s = r.s
	local flip = s.mode == "flip"
	local go = stick(F).X
	if r.hop > 0 then
		r.hop -= d
		go = if s.entry.X > 0 then 1 else -1 -- away from the edge you came in by
	end
	if math.abs(go) > 0.08 then r.face = if go > 0 then 1 else -1 end
	r.vx += (-go * C.MoveSpeed - r.vx) * math.min(1, (if r.grounded then 18 else 11) * d)

	local now = os.clock()
	r.buffer = if now - jumpAt < BUFFER then BUFFER else math.max(0, r.buffer - d)
	r.coyote = if r.grounded then COYOTE else math.max(0, r.coyote - d)
	if r.buffer > 0 and r.coyote > 0 then
		if flip then
			r.up = -r.up
			r.vy = -r.up.Y * 16
			r.grounded, r.coyote, r.buffer, jumpAt, r.on = false, 0, 0, -math.huge, nil
		else
			r.vy, r.grounded, r.coyote, r.buffer, jumpAt, r.jump, r.on = C.JumpSpeed, false, 0, 0, -math.huge, 1, nil
		end
		F.sound("jump", runnerAt(r), 1.15, 0.5)
	end
	if flip then
		r.vy = math.clamp(r.vy - r.up.Y * C.Fall * d, -58, 58)
	else
		if r.vy > 8 and not r.bounced and not (jumpHeld or now < touchHold) then r.vy -= C.Rise * 1.1 * d end -- short hop
		r.vy = math.max(-68, r.vy - (if r.vy >= 0 then C.Rise else C.Fall) * d)
	end

	local nx = r.x + r.vx * d
	if not s.wrap or s.size.X < 2 * math.pi * s.wrap then nx = math.clamp(nx, -s.size.X / 2 + W / 2, s.size.X / 2 - W / 2) end
	for _, it in s.items do
		-- a hair shorter than the runner: standing exactly on top must not read as running into the side
		if it.kind == "solid" and overlap(s, nx, r.y, H - 0.2, it) then
			local side = if gap(s, r.x - it.x - it.dx) < 0 then -1 else 1
			nx += side * (it.w + W) / 2 - gap(s, nx - it.x - it.dx)
			r.vx = 0
		end
	end
	r.x = nx
	local feet = r.y - H / 2
	local ny = math.min(r.y + r.vy * d, s.size.Y / 2 + H + 1)
	local landed: Item? = nil
	for _, it in s.items do
		if not overlap(s, r.x, ny, H, it) then continue end
		local top, under = it.y + it.dy + it.h / 2, it.y + it.dy - it.h / 2
		if it.kind == "solid" or it.kind == "oneway" then
			if r.up.Y < 0 then -- walking on the underside of things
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
				F.sound("jump", runnerAt(r), 1.55, 0.7)
				F.puff(plane(s, it.x, top, DEPTH), Color3.fromHex("FFFFFF"), 8)
			end
		elseif touch(r, it, F) then
			return
		end
	end
	if ny < -s.size.Y / 2 - H or flip and ny > s.size.Y / 2 + H then
		hurt(r, F)
		return
	end
	if landed then
		if not r.grounded then r.land = math.clamp(math.abs(r.vy) / 60, 0.2, 0.8) end
		r.vy, r.bounced = 0, false
	end
	r.grounded, r.on, r.y = landed ~= nil, landed, ny
	doors(r, F)
end

-- swim: left alone you sink a little, every jump is a stroke up, slide is a dash
local function swim(r: Run, d: number, F: any)
	local s = r.s
	local go = stick(F)
	if r.hop > 0 then
		r.hop -= d
		go = Vector2.new(if s.exit.X < s.entry.X then 1 else -1, 0)
	end
	if math.abs(go.X) > 0.08 then r.face = if go.X > 0 then 1 else -1 end
	local now = os.clock()
	local wish = Vector2.new(-go.X, if jumpHeld or now < touchHold then 1 else go.Y)
	if wish.Magnitude > 1 then wish = wish.Unit end
	local v = Vector2.new(r.vx, r.vy)
	if now - jumpAt < BUFFER then
		jumpAt = -math.huge
		v = Vector2.new(v.X, math.max(v.Y, 17))
		F.sound("swim", runnerAt(r), 1.5 + math.random() * 0.2, 0.35)
	end
	r.dash -= d
	if now - dashAt < BUFFER and r.dash < -0.35 then
		dashAt = -math.huge
		r.dash, r.dashDir = 0.26, if wish.Magnitude > 0.2 then wish.Unit else Vector2.new(-r.face, 0)
		F.sound("swim", runnerAt(r), 1.1, 0.8)
		F.puff(runnerAt(r), Color3.fromHex("E6FCFF"), 8)
	end
	local goal = wish * C.SwimSpeed - Vector2.new(0, if wish.Y == 0 then 4 else 0)
	v += (goal - v) * math.min(1, (if wish.Magnitude > 0.1 then 5.5 else 2.4) * d)
	if r.dash > 0 then v = r.dashDir * C.SwimSpeed * 2.1 end
	for _, it in s.items do
		if it.kind == "push" and overlap(s, r.x, r.y, H, it) then v += Vector2.new(it.px, it.py) * d end
	end
	local nx = math.clamp(r.x + v.X * d, -s.size.X / 2 + W / 2, s.size.X / 2 - W / 2)
	local ny = math.clamp(r.y + v.Y * d, -s.size.Y / 2 + H / 2, s.size.Y / 2 - H / 2)
	for _, it in s.items do
		if it.kind ~= "solid" then continue end
		if overlap(s, nx, r.y, H - 0.3, it) then nx, v = it.x + it.dx + (if r.x < it.x + it.dx then -1 else 1) * (it.w + W) / 2, Vector2.new(0, v.Y) end
		if overlap(s, nx, ny, H - 0.1, it) then ny, v = it.y + it.dy + (if r.y < it.y + it.dy then -1 else 1) * (it.h + H) / 2, Vector2.new(v.X, 0) end
	end
	r.x, r.y, r.vx, r.vy = nx, ny, v.X, v.Y
	for _, it in s.items do
		if it.kind ~= "solid" and it.kind ~= "push" and overlap(s, r.x, r.y, H - (if it.kind == "hazard" then 0.9 else 0), it) and touch(r, it, F) then return end
	end
	doors(r, F)
end

-- orbit: down is the middle of whichever disc is nearest
local function orbit(r: Run, d: number, F: any)
	local s = r.s
	local p, v = Vector2.new(r.x, r.y), Vector2.new(r.vx, r.vy)
	local disc: Item?, alt = nil, math.huge
	for _, it in s.items do
		if it.kind == "disc" then
			local a = (p - Vector2.new(it.x + it.dx, it.y + it.dy)).Magnitude - it.r
			if a < alt then disc, alt = it, a end
		end
	end
	if not disc or alt > 30 then hurt(r, F) return end
	local c = Vector2.new(disc.x + disc.dx, disc.y + disc.dy)
	local up = (p - c).Unit
	local turned = if r.grounded then up else r.up:Lerp(up, 1 - math.exp(-9 * d))
	r.up = if turned.Magnitude > 0.05 then turned.Unit else up
	local tan = Vector2.new(up.Y, -up.X) -- on top of a disc: +x, the left of the screen
	local go = stick(F)
	local push = go.Magnitude > 0.25
	-- hold a way and you keep going round that way, right round the underside; it is read afresh when you let go and push again
	if push and not r.held then r.spin = if Vector2.new(-go.X, go.Y):Dot(tan) >= 0 then 1 else -1 end
	r.held = push
	if push then r.face = -r.spin end
	local along, out = v:Dot(tan), v:Dot(up)
	along += ((if push then r.spin * C.MoveSpeed * 0.86 else 0) - along) * math.min(1, (if r.grounded then 14 else 2.6) * d)
	local now = os.clock()
	r.buffer = if now - jumpAt < BUFFER then BUFFER else math.max(0, r.buffer - d)
	r.coyote = if r.grounded then COYOTE else math.max(0, r.coyote - d)
	if r.buffer > 0 and r.coyote > 0 then
		out, r.grounded, r.coyote, r.buffer, jumpAt, r.jump = C.OrbitJump, false, 0, 0, -math.huge, 1
		F.sound("jump", runnerAt(r), 1.15, 0.5)
	elseif r.grounded then
		out = 0
	else
		out = math.max(-60, out - (if out > 0 then C.Rise else C.Fall) * 0.62 * d)
	end
	v = tan * along + up * out
	p += v * d
	if r.grounded then p += Vector2.new(disc.vx, disc.vy) * d end
	local reach, from = disc.r + H / 2, p - c
	if from.Magnitude < reach + (if r.grounded then 0.6 else 0) then
		p = c + from.Unit * (reach - 0.02)
		if out <= 0 then
			if not r.grounded then r.land = math.clamp(-out / 60, 0.2, 0.8) end
			r.grounded, v = true, tan * along
		end
	else
		r.grounded = false
	end
	r.x, r.y, r.vx, r.vy = p.X, p.Y, v.X, v.Y
	for _, it in s.items do
		if it.kind ~= "disc" and overlap(s, r.x, r.y, H - (if it.kind == "hazard" then 0.8 else 0), it) and touch(r, it, F) then return end
	end
	doors(r, F)
end
local MOVES: { [string]: (Run, number, any) -> () } = { run = play, flip = play, swim = swim, orbit = orbit }

local function step(r: Run, d: number, F: any)
	local s, root = r.s, r.body.root
	d *= s.speed
	r.t += d
	r.hurt = math.max(0, r.hurt - d)
	for p in r.solid do if p.CanCollide then p.CanCollide = false end end
	local here = plane(s, r.x, r.y, -9) -- the unseen body waits in front of the stage, so the run's server checks see you there
	if r.phase == "in" then
		local u = r.t / C.InTime
		if r.inside then
			r.phase, r.t, r.y, r.vy = "play", C.InTime, s.entry.Y, if s.hole or s.mode == "swim" then 0 else 26
			F.puff(runnerAt(r), Color3.fromHex("FFF1C9"), 10)
		else -- your own body: over the rim and into the mouth, or straight through the hole in the paper
			here = if s.hole then r.from:Lerp(s.entryMouth, math.min(1, u * 1.6)) else s.entryMouth + Vector3.yAxis * (3 + 5 * u - 14 * math.min(u, 1.1) ^ 2)
			if u > 0.8 then showBody(r, false) end
			if u > 4 then r.inside = true end -- another iris was running: go in without one
		end
	elseif r.phase == "play" then
		MOVES[s.mode](r, d, F)
	elseif r.phase == "back" then -- the way you came in
		if not s.hole then r.y -= 22 * d end
		here = s.entryMouth - Vector3.yAxis * (if s.hole then 0 else 3)
	else -- the way out: the figure shoots off the stage, then you pop out
		if not s.hole then r.y += 46 * d end
		here = s.exitMouth - Vector3.yAxis * 4
	end
	if run ~= r then return end
	draw(r, d)
	if (here - root.Position).Magnitude > 40 then root.CFrame = CFrame.new(here) * root.CFrame.Rotation end -- the stage is far from its door: at 26 x that distance a slow frame shot you past it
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
		local s: Stage = { m = m, mode = tostring(m:GetAttribute("Mode") or "run"), frame = at("Frame"), wrap = m:GetAttribute("Wrap") :: number?, size = at("Size"), view = (m:GetAttribute("View") or at("Size")) :: Vector2,
			fov = (m:GetAttribute("Fov") or C.CamFov) :: number, entry = at("Entry"), exit = at("Exit"), entryMouth = at("EntryMouth"), exitMouth = at("ExitMouth"), exitFling = at("ExitFling"), bananaName = m:GetAttribute("Banana") :: string?, items = {},
			speed = (m:GetAttribute("Speed") or 1) :: number, hole = m:GetAttribute("Door") == "Hole", got = 0, cooldown = 0, keepAlive = false, map = map }
		assert(MOVES[s.mode], "Stage2D Mode " .. s.mode)
		local art = ReplicatedStorage.Assets
		local mini = art:FindFirstChild(tostring(m:GetAttribute("Mini") or "LooseBanana")) or art.LooseBanana
		for i, e in HttpService:JSONDecode(at("Items")) do
			local r = e.r or 0
			local it: Item = { x = e.x, y = e.y, w = e.w or r * 2, h = e.h or r * 2, r = r, px = e.px or 0, py = e.py or 0, kind = e.kind, move = e.move, i = i, dx = 0, dy = 0, vx = 0, vy = 0, model = m:FindFirstChild("Item" .. i) :: any }
			if it.model then it.base = it.model:GetPivot() end
			if it.kind == "mini" then
				local b = mini:Clone() :: Model
				b:ScaleTo(b:GetScale() * C.MiniSize / math.max(b:GetExtentsSize().Y, 0.1))
				for _, d in b:GetDescendants() do if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false end end
				local light = Instance.new("PointLight")
				light.Color, light.Range, light.Brightness, light.Parent = Color3.fromHex("FFD86B"), 7, 1.4, b:FindFirstChildWhichIsA("BasePart", true)
				it.mini, it.miniBase = b, frameAt(s, it.x) * CFrame.new(0, it.y, DEPTH)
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
				if run and run.on == it and run.grounded then -- carried by whatever you stand on, also if it went on while you looked at the map
					run.x += mv[1] * k - it.dx
					run.y += mv[2] * k - it.dy
				end
				it.dx, it.dy, it.vx, it.vy = mv[1] * k, mv[2] * k, mv[1] * v, mv[2] * v
				if it.model and it.base then it.model:PivotTo(frameAt(s, it.x + it.dx) * CFrame.new(0, it.dy, 0) * frameAt(s, it.x):ToObjectSpace(it.base)) end
			end
		end
		for _, it in s.items do -- flat minis: they bob, they never turn
			if it.mini and it.miniBase and not it.got then it.mini:PivotTo(it.miniBase * CFrame.new(0, math.sin(now * 3 + it.i) * 0.3, 0) * CFrame.Angles(0, 0, 0.25 * math.sin(now * 2 + it.i))) end
		end
		local r = run
		if r and r.s == s then
			if RideBody.lost(r.body) then abort(r) else step(r, math.min(dt, 0.05), F) end
			return
		end
		if r or leaving or s.m:GetAttribute("Closed") or os.clock() < s.cooldown or not RideBody.open() then return end
		local hum, root = RideBody.live()
		if hum and root then
			local d = root.Position - s.entryMouth
			if Vector3.new(d.X, 0, d.Z).Magnitude < (if s.mode == "swim" then 7 elseif s.hole then 3.6 else 4.6) and d.Y > (if s.mode == "swim" then -7 else -4) and d.Y < 6 then enter(s, hum, root, F) end
		end
	end,
}
