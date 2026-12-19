--!strict
-- The first look at a stage, like stepping off the ship: a few short shots of the places worth going, where some of the bananas are, and
-- somebody showing you the thing you can smash or dive into; then the camera swoops in behind you and you are off.
-- The shots are data (Shared/StageIntros). The first visit of a session plays them all; after that only the title and the swoop.
-- Jump, Enter, A or SKIP cuts to the swoop. No timer runs while it plays: a run starts when you step off the pad.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Scripts = script.Parent
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("StageIntros")) :: any
local Config = require(Shared:WaitForChild("Config")) :: any
local Skins = require(Shared:WaitForChild("Skins"))
local Pop = require(Scripts:WaitForChild("Pop"))
local Sfx = require(Scripts:WaitForChild("Sfx")) :: any
local Juice = require(Scripts:WaitForChild("Juice")) :: any
local BodyPose = require(Scripts:WaitForChild("BodyPose"))
local Smash = require(Scripts:WaitForChild("FeatureLib"):WaitForChild("Smash")) :: any
local Cutaway = require(Scripts:WaitForChild("Cutaway")) :: any
local Peelway = require(Scripts:WaitForChild("FeatureLib"):WaitForChild("Peelway")) :: any

local player = Players.LocalPlayer
local OWNER = "StageIntro"
local SWOOP = 0.95
local seen: { [string]: boolean } = {}
local token = 0
local skipped = false
local covered: { [ScreenGui]: boolean } = {} -- everyone else's screen furniture, put away while it plays
local function uncover()
	for g in covered do if g.Parent then g.Enabled = true end end
	table.clear(covered)
end

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function root(): BasePart?
	local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

---------------------------------------------------------------- someone to show you how it is done
local ray = RaycastParams.new()
ray.FilterType, ray.RespectCanCollide = Enum.RaycastFilterType.Exclude, true
type Act = { kind: string, path: { Vector3 }, from: number, time: number, smash: string? }
local function actor(act: Act, map: Instance, origin: Vector3): ((number, number) -> (), () -> ())
	local rig = ReplicatedStorage.Assets.PeelRig:Clone() :: Model
	Skins.dress(rig, (player.Character and player.Character:GetAttribute("Skin") :: string?) or Skins.DEFAULT)
	rig:PivotTo(CFrame.new(0, -500, 0))
	rig.Parent = workspace
	local body = BodyPose.rig(rig) :: BodyPose.Rig
	local len, at = 0, { 0 }
	for i = 2, #act.path do
		len += (act.path[i] - act.path[i - 1]).Magnitude
		at[i] = len
	end
	local speed = len / act.time
	local clock, broke = 0, false
	local target = act.smash and map:FindFirstChild(act.smash, true)
	local function update(t: number, dt: number)
		clock += dt
		local u = math.clamp((t - act.from) / act.time, 0, 1)
		local d = u * len
		local i = 2
		while i < #at and at[i] < d do i += 1 end
		local a, b = act.path[i - 1], act.path[i]
		local p = a:Lerp(b, (d - at[i - 1]) / math.max(at[i] - at[i - 1], 1e-3))
		local dir = (b - a).Unit
		local moving = t >= act.from and u < 1
		if act.kind ~= "swim" then dir = Vector3.new(dir.X, 0, dir.Z).Unit end
		if act.kind ~= "swim" then -- feet on whatever is really there
			ray.FilterDescendantsInstances = { rig, target :: any, player.Character :: any }
			local hit = workspace:Raycast(origin + p + Vector3.yAxis * 9, Vector3.yAxis * -30, ray)
			if hit then p = Vector3.new(p.X, hit.Position.Y - origin.Y, p.Z) end
		end
		rig:PivotTo(CFrame.lookAlong(origin + p + Vector3.yAxis * 3, dir))
		BodyPose.apply(body, if not moving then "ground" else act.kind, { t = clock, phase = clock * 2 * math.pi * speed / BodyPose.stride(speed), speed = if moving then speed else 0, vy = 0 }, math.max(dt, 1e-3))
		if target and not broke and moving then
			local box, size = (target :: Model):GetBoundingBox()
			local q = box:PointToObjectSpace(origin + p + Vector3.yAxis * 2)
			if math.abs(q.X) < size.X / 2 + 2 and math.abs(q.Z) < size.Z / 2 + 2 and math.abs(q.Y) < size.Y / 2 + 3 then
				broke = true
				Smash.smash(target, origin + p, dir * speed)
				Sfx.cue("smash", 1, 0.7)
			end
		end
	end
	return update, function()
		rig:Destroy()
		if target then Smash.mend(target) end
	end
end

---------------------------------------------------------------- the show
local active = false
local function play(id: string)
	local data = Data[id]
	local maps = workspace:FindFirstChild("Maps")
	local map = maps and maps:FindFirstChild(id)
	local start = map and map:FindFirstChild("Start")
	if not (data and map and start) then return end
	token += 1
	local my = token
	while active do task.wait() end -- you went on to another world during the last one: it clears up first
	if token ~= my then return end
	active = true
	local full = not seen[id]
	seen[id] = true
	skipped = false
	local still = player:GetAttribute("SetReducedMotion") == true
	local origin: Vector3 = data.origin
	local shots: { any } = if full then data.shots else { data.shots[1] }

	local gui = Pop.screen("PopStageIntro", 24)
	local bars = {}
	for i, y in { 0, 1 } do
		bars[i] = Pop.new("Frame", { AnchorPoint = Vector2.new(0, y), Position = UDim2.fromScale(0, y), Size = UDim2.fromScale(1, 0.1), BackgroundColor3 = Pop.GLASS }, gui)
	end
	local hold = Pop.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
	local skip = Pop.button(gui, { name = "Skip", text = "SKIP", style = "secondary", props = { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -20, 1, -14) }, onClick = function() skipped = true end })
	local focus = Pop.new("DepthOfFieldEffect", { Name = "PeelStageFocus", FocusDistance = 60, InFocusRadius = 34, NearIntensity = 0.25, FarIntensity = 0.16 }, Lighting)

	-- the picture: one function, swapped at every cut
	local t, cut = 0, 1
	local running = false
	local act: any, strike: any = nil, nil
	local from: CFrame?, fromFov: number = nil, 60
	local function frame(shot: any, u: number): (CFrame, number, number)
		local k = if still then 0.5 elseif shot.ease == "lin" then u else smooth(u)
		local a, b = shot.at, shot.to or shot.at
		local la, lb = shot.look, shot.lookTo or shot.look
		local mid = shot.via
		local p = if mid then (a:Lerp(mid, k)):Lerp(mid:Lerp(b, k), k) else a:Lerp(b, k) -- `via` bends the path
		local l = la:Lerp(lb, k)
		return CFrame.lookAt(origin + p, origin + l), (shot.fov or 60) + ((shot.fovTo or shot.fov or 60) - (shot.fov or 60)) * k, (l - p).Magnitude
	end
	RunService:BindToRenderStep("PeelStageIntro", Enum.RenderPriority.Camera.Value + 26, function(dt: number)
		local cam = workspace.CurrentCamera
		if Juice.getExternalCamera() ~= OWNER then Juice.setExternalCamera(OWNER) end
		cam.CameraType = Enum.CameraType.Scriptable
		if running then t += dt end
		local shot = shots[cut]
		for _, d in if player.Character then player.Character:GetDescendants() else {} do -- one Kevin at a time: you wait off stage
			if d:IsA("BasePart") then d.LocalTransparencyModifier = if shot then 1 else 0 end
		end
		if shot then
			local cf, fov, far = frame(shot, t / shot.t)
			cam.CFrame, cam.FieldOfView, focus.FocusDistance = cf, fov, far
			if act then act(t, dt) end
			return
		end
		local r = root()
		if not (r and from) then return end
		local f = r.CFrame.LookVector
		f = Vector3.new(f.X, 0, f.Z).Unit
		local goal = CFrame.lookAt(r.Position - f * (if Juice.isFirstPerson() then 0.5 else Config.Camera.ThirdPersonDist) + Vector3.yAxis * 4, r.Position + f * 6)
		local u = if still then 1 else smooth(t / SWOOP)
		cam.CFrame, cam.FieldOfView = from:Lerp(goal, u), fromFov + (Juice.baseFov() - fromFov) * u
		focus.FarIntensity, focus.NearIntensity = 0.16 * (1 - u), 0.25 * (1 - u)
		cam.Focus = CFrame.new(r.Position)
	end)
	local function finish()
		active = false
		RunService:UnbindFromRenderStep("PeelStageIntro")
		if strike then strike() end
		focus:Destroy()
		gui:Destroy()
		for _, d in if player.Character then player.Character:GetDescendants() else {} do if d:IsA("BasePart") then d.LocalTransparencyModifier = 0 end end
		local r = root()
		if r then
			r.AssemblyLinearVelocity = Vector3.zero
			r.Anchored = false
		end
		local cam = workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Custom
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then cam.CameraSubject = hum end
		if Juice.getExternalCamera() == OWNER then Juice.setExternalCamera(nil) end
		player:SetAttribute("StageIntro", nil)
	end
	player:SetAttribute("StageIntro", true)

	-- wait behind whatever curtain brought us here
	local w0 = os.clock()
	while token == my and os.clock() - w0 < 8 and (player:GetAttribute("Intro") or player:GetAttribute("WorldMenuOpen") or not root()) do task.wait() end
	for _, g in (player :: any).PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g ~= gui and g.Enabled and g.Name ~= "Loading" and not string.match(g.Name, "^Pop") then covered[g], g.Enabled = true, false end
	end
	local here = root()
	local bud = Peelway.homeOf(map) -- you came by Peelway: you wait in it
	if here and token == my then
		here.Anchored = true
		if bud then here.CFrame = Peelway.inside(bud) end
	end

	local title = Pop.text(hold, string.upper(data.title), 92, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(1400, 110), TextColor3 = Pop.GOLD }, true)
	local sub = Pop.text(hold, data.line, 30, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.53), Size = UDim2.fromOffset(1200, 40) }, true)
	local k = math.clamp(workspace.CurrentCamera.ViewportSize.Y / 720, 0.5, 2)
	for _, l in { title, sub } do Pop.tween(Pop.new("UIScale", { Scale = k * 1.7 }, l), 0.3, { Scale = k }) end
	Sfx.cue("whoosh")

	running, t = true, 0
	for i, shot in shots do
		if token ~= my or skipped then break end
		cut, t = i, 0
		if strike then strike() act, strike = nil, nil end
		if i > 1 then
			hold:ClearAllChildren()
			Sfx.cue("click", 0.9 + i * 0.08)
			if shot.text then
				local l = Pop.text(hold, shot.text, 40, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.82), Size = UDim2.fromOffset(1200, 50) }, true)
				Pop.tween(Pop.new("UIScale", { Scale = k * 1.35 }, l), 0.2, { Scale = k })
			end
		end
		if shot.act then act, strike = actor(shot.act, map, origin) end
		while t < shot.t and token == my and not skipped do task.wait() end
	end
	hold:ClearAllChildren()
	skip.Visible = false
	for i, y in { 0, 1 } do Pop.tween(bars[i], SWOOP, { Position = UDim2.fromScale(0, if y == 0 then -0.1 else 1.1) }, Enum.EasingStyle.Quad) end
	-- the swoop starts near you, from a spot with a clear way in: a straight glide from the last shot went through whatever stood between
	local me = root()
	if me then
		local f = Vector3.new(me.CFrame.LookVector.X, 0, me.CFrame.LookVector.Z).Unit
		local off = Cutaway.vantage(me.Position + Vector3.yAxis * 2, 34, nil, { player.Character :: any }, -f + Vector3.yAxis * 0.4)
		Cutaway.forget()
		from, fromFov = CFrame.lookAt(me.Position + Vector3.yAxis * 2 + off, me.Position + Vector3.yAxis * 2), 58
	end
	cut, t = #shots + 1, if skipped then SWOOP * 0.45 else 0
	while t < SWOOP and token == my do task.wait() end
	uncover()
	finish()
	if bud then
		if token == my then Peelway.burst(bud) else bud.shut = false end
	end
	if token == my then Sfx.cue("go") end
end

UserInputService.InputBegan:Connect(function(i)
	if i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.Return or i.KeyCode == Enum.KeyCode.ButtonA then skipped = true end
end)
Juice.ResetFired.Event:Connect(function() skipped = true end)

local function arrive()
	local id = player:GetAttribute("InCourse")
	local spot = player:GetAttribute("ArriveAt") ~= nil -- straight to the door of a 2D stage: no fly-over
	player:SetAttribute("ArriveAt", nil)
	if typeof(id) == "string" and Data[id] and not spot and not player:GetAttribute("Racing") and player:GetAttribute("SkipStartMenu") ~= true then
		local ok, why = pcall(play, id)
		if not ok then
			warn("[StageIntro]", why)
			active = false
			local blur = Lighting:FindFirstChild("PeelStageFocus")
			if blur then blur:Destroy() end
			RunService:UnbindFromRenderStep("PeelStageIntro")
			uncover()
			local r = root()
			if r then r.Anchored = false end
			Juice.setExternalCamera(nil)
			workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
			player:SetAttribute("StageIntro", nil)
			local bud = Peelway.homeOf(workspace.Maps:FindFirstChild(id) or workspace)
			if bud then Peelway.burst(bud) end
		end
	else
		token += 1
	end
end
player:GetAttributeChangedSignal("InCourse"):Connect(arrive)
player:GetAttributeChangedSignal("Racing"):Connect(function() if player:GetAttribute("Racing") then token += 1 end end) -- a race does not wait for a film
if player:GetAttribute("InCourse") then task.spawn(arrive) end
