--!strict
-- How it all began, twelve seconds, once per player (hint id "intro"): Kevin struts across the plaza with every banana in the world
-- stacked on his head, meets a peel, loses 1000 aura, and the bananas fly off through the three gates. Then you are dropped straight into
-- the Giant Room to get them back: no menu, no text wall. Any key or the SKIP button cuts to that drop.
-- Sets BootDone to "menu" (seen it: show the start menu) or "play" (already in a world), and Intro while it runs.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remotes = ReplicatedStorage:WaitForChild("Remotes")

-- Onboarding.client hears HintState and leaves the answer here
local t0 = os.clock()
while player:GetAttribute("IntroSeen") == nil and os.clock() - t0 < 10 do task.wait(0.05) end
if player:GetAttribute("IntroSeen") ~= false or player:GetAttribute("SkipStartMenu") == true then
	player:SetAttribute("BootDone", "menu")
	return
end

local Pop = require(script.Parent:WaitForChild("Pop"))
local Sfx = require(script.Parent:WaitForChild("Sfx")) :: any
local BodyPose = require(script.Parent:WaitForChild("BodyPose"))
local Juice = require(script.Parent:WaitForChild("Juice")) :: any
local Skins = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Skins"))
local Logo = require(game:GetService("ReplicatedFirst"):WaitForChild("Logo") :: ModuleScript) :: any
local Assets = ReplicatedStorage:WaitForChild("Assets")
local new = Pop.new

local O = Vector3.new(6000, 200, 2600) -- Peelhaven's middle (tools/w3/Peelhaven.luau); Kevin walks up the south avenue
local PATH_Y = 0.75
local GATES = { Vector3.new(236, 22, 0), Vector3.new(0, 20, -236), Vector3.new(-238, 24, 0) }
local SLIP_Z = 118
player:SetAttribute("Intro", true)
Juice.setExternalCamera("Intro")

---------------------------------------------------------------- the cast
local set = Instance.new("Folder")
set.Name = "Intro"
set.Parent = workspace
local kevin = (Assets:WaitForChild("PeelRig") :: Model):Clone()
Skins.dress(kevin, Skins.DEFAULT)
kevin.Parent = set
local rig = BodyPose.rig(kevin) :: BodyPose.Rig
local bananas: { { m: Model, gate: Vector3, from: Vector3, t: number } } = {}
for i = 1, 36 do -- twelve in the tower; the rest only show once it bursts
	local m = (Assets:WaitForChild("GoldenBanana") :: Model):Clone()
	for _, d in m:GetDescendants() do if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false end end
	m.Parent = if i <= 12 then set else nil
	bananas[i] = { m = m, gate = GATES[(i - 1) % 3 + 1], from = Vector3.zero, t = 0 }
end
local peel = (Assets:WaitForChild("PeelSkin") :: Model):Clone()
peel:PivotTo(CFrame.new(O + Vector3.new(0.5, PATH_Y, SLIP_Z - 0.6)))
peel.Parent = set

local grey = new("ColorCorrectionEffect", { Enabled = false, Saturation = -1, Contrast = 0.35 }, Lighting)
local gui = Pop.screen("IntroFilm", 25)
local bars = {}
for i, y in { 0, 1 } do
	bars[i] = new("Frame", { AnchorPoint = Vector2.new(0, y), Position = UDim2.fromScale(0, y), Size = UDim2.fromScale(1, 0.1), BackgroundColor3 = Pop.GLASS }, gui)
end
local hold = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
local function big(text: string, x: number, y: number, size: number, color: Color3, tilt: number?)
	local k = math.clamp(workspace.CurrentCamera.ViewportSize.Y / 720, 0.5, 2)
	local l = Pop.text(hold, text, size, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromOffset(900, size + 12), TextColor3 = color, Rotation = tilt or 0 }, true)
	Pop.tween(new("UIScale", { Scale = 2.6 * k }, l), 0.22, { Scale = k })
end

-- everyone else's screen furniture waits outside
local covered: { [ScreenGui]: boolean } = {}
local function cover(g: Instance)
	if g:IsA("ScreenGui") and g ~= gui and g.Enabled and g.Name ~= "Loading" and not string.match(g.Name, "^Pop") then covered[g], g.Enabled = true, false end
end
for _, g in playerGui:GetChildren() do cover(g) end
local coverConn = playerGui.ChildAdded:Connect(function(g) task.defer(cover, g) end)
pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false) end)

---------------------------------------------------------------- acting: these few numbers are the whole performance
local pace = 1 -- time itself
local clock, phase = 0, 0
local mode, speed = "ground", 8.5
local pos, pitch, lift = Vector3.new(0, 0, 152), 0, 0
local flying = false
local cam: (number) -> (Vector3, Vector3, number, Vector3?) = function() return Vector3.zero, Vector3.zAxis, 60 end
local shake = 0
local function stack(i: number): CFrame -- a swaying tower on top of his hair
	local h, sway = (i - 1) * 1.15, math.sin(clock * 5) * 0.035 * i
	return CFrame.new(math.sin(clock * 5) * 0.06 * i * i * 0.2, 6.5 + h, 0) * CFrame.Angles(0, math.sin(i * 2.4) * 0.5, math.pi / 2 * (if i % 2 == 0 then 1 else -1) + sway) -- faces forward
end
local shotAt = 0
RunService:BindToRenderStep("PeelIntro", Enum.RenderPriority.Camera.Value + 25, function(dt: number)
	dt = math.min(dt, 0.05)
	local step = dt * pace
	clock += step
	if mode == "ground" and speed > 0 then
		pos -= Vector3.new(0, 0, speed * step)
		phase += speed * step / BodyPose.stride(speed) * math.pi * 2
	end
	-- he faces -z, the way he walks
	local feet = CFrame.new(O + pos + Vector3.new(0, PATH_Y, 0))
	local body = feet * CFrame.new(0, 3 + lift, 0) * CFrame.Angles(pitch, 0, 0)
	kevin:PivotTo(body)
	BodyPose.apply(rig, mode, { t = clock, phase = phase, speed = speed, vy = if mode == "air" then -20 else 0, still = 0, slouch = 1 }, math.max(step, 1e-4))
	for i, b in bananas do
		if flying then
			b.t += step / 1.5
			local u = b.t - i * 0.014
			if u >= 1 then
				if b.m.Parent then
					b.m.Parent = nil
					if i % 3 == 0 then Sfx.cue("mini", 0.9 + i * 0.02) end
				end
			else
				u = math.max(u, 0)
				local to = O + b.gate
				local p = b.from:Lerp(to, u * u * (3 - 2 * u)) + Vector3.new(0, math.sin(u * math.pi) * (40 + i % 7 * 9), 0) + Vector3.new(math.sin(i * 5) * 16, 0, math.cos(i * 3) * 16) * math.sin(u * math.pi)
				b.m:PivotTo(CFrame.new(p) * CFrame.Angles(clock * 9 + i, clock * 5, i))
			end
		elseif i <= 12 then
			b.m:PivotTo(body * CFrame.new(0, -3, 0) * stack(i))
		end
	end
	local at, look, fov, up = cam(os.clock() - shotAt)
	shake *= math.exp(-7 * dt)
	local jolt = Vector3.new(math.noise(os.clock() * 30, 1), math.noise(os.clock() * 30, 2), 0) * shake
	local c = workspace.CurrentCamera
	c.CameraType, c.FieldOfView, c.CFrame = Enum.CameraType.Scriptable, fov, CFrame.lookAt(O + at + jolt, O + look + jolt, up or Vector3.yAxis)
end)
local function shot(f: (number) -> (Vector3, Vector3, number, Vector3?)) cam, shotAt = f, os.clock() end

---------------------------------------------------------------- the cut
local skipped = false
local skip = Pop.button(gui, { name = "Skip", text = "SKIP", style = "secondary", props = { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -20, 1, -18) }, onClick = function() skipped = true end })
local keys = UserInputService.InputBegan:Connect(function(i)
	if i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.Return or i.KeyCode == Enum.KeyCode.ButtonA then skipped = true end
end)
local function beat(t: number) -- real seconds; an error unwinds the whole film when it is skipped
	local t1 = os.clock() + t
	while os.clock() < t1 do
		if skipped then error("skipped", 0) end
		task.wait()
	end
end
local function clear() hold:ClearAllChildren() end

local ok, why = pcall(function()
	-- behind the loading curtain until it lifts
	shot(function(t) return pos + Vector3.new(-10, 3.2, -14 + t * 0.6), pos + Vector3.new(3.6, 9, 0), 56 end)
	local w0 = os.clock()
	speed = 0
	while not player:GetAttribute("Loaded") and os.clock() - w0 < 30 do task.wait() end
	speed = 8.5
	-- 1: the strut
	beat(0.5)
	big("KEVIN", 0.27, 0.42, 96, Pop.GOLD, -3)
	Sfx.cue("click")
	beat(0.55)
	big("owns every banana on Earth", 0.27, 0.56, 30, Pop.CREAM)
	Sfx.cue("click", 1.2)
	beat(1.5)
	-- 2: the peel
	clear()
	shot(function(t) return Vector3.new(6.5 - t * 1.5, 1.6, SLIP_Z - 4.5 + t), Vector3.new(0, 1.1, SLIP_Z), 46 end)
	pos = Vector3.new(0, 0, SLIP_Z + 5)
	while pos.Z > SLIP_Z + 0.4 do beat(0.01) end
	-- 3: the slip, and the second he realises
	Sfx.cue("slip")
	mode, speed = "air", 0
	shot(function(t) return pos + Vector3.new(9 - t * 2, 3.5, -5), pos + Vector3.new(0, 4.2 + lift * 0.4, 0), 50 end)
	local s0 = os.clock()
	while os.clock() - s0 < 0.34 do
		local u = (os.clock() - s0) / 0.34
		pitch, lift = u * 1.25, math.sin(u * math.pi * 0.5) * 2.6
		beat(0)
		task.wait()
	end
	pace, grey.Enabled, shake = 0.02, true, 1.2
	Sfx.cue("aura")
	local face = kevin:FindFirstChild("Head") :: BasePart
	shot(function(t)
		local h = face.Position - O
		return h + Vector3.new(2.6, 2.2, -4.2) * (1.15 - t * 0.12), h, 44
	end)
	big("-1000 AURA", 0.5, 0.78, 110, Pop.CORAL, -5)
	beat(1.45)
	-- 4: down he goes, up they go
	clear()
	grey.Enabled, pace = false, 1
	for i, b in bananas do
		b.from = bananas[(i - 1) % 12 + 1].m:GetPivot().Position
		b.m.Parent = set
	end
	flying = true
	Sfx.cue("burst")
	shot(function(t) return Vector3.new(0, 30 + t * 26, SLIP_Z + 52 + t * 62), Vector3.new(0, 16 + t * 6, 20), 62 end)
	local d0 = os.clock()
	while os.clock() - d0 < 0.25 do
		local u = (os.clock() - d0) / 0.25
		pitch, lift = 1.25 + u * 0.32, 2.6 * (1 - u * u) - 2.2 * u
		beat(0)
		task.wait()
	end
	pitch, lift, mode = math.pi / 2, -2.2, "ground"
	Sfx.cue("land")
	big("THE BANANAS!", 0.5, 0.2, 84, Pop.GOLD, 3)
	beat(2.5)
	-- 5: flat on his back
	clear()
	shot(function(t) return pos + Vector3.new(0, 9.5 - t * 0.8, 1.7), pos + Vector3.new(0, 0.9, 1.71), 46, Vector3.zAxis end) -- straight down at him
	beat(0.6)
	big("bro.", 0.5, 0.8, 80, Pop.CREAM)
	Sfx.cue("nope")
	beat(1.15)
	-- 6: title
	clear()
	shake = 0.8
	shot(function(t) return pos + Vector3.new(0, 15 + t * 1.2, 5.6), pos + Vector3.new(0, 0.9, 5.61), 46, Vector3.zAxis end)
	local logo = Logo(hold, workspace.CurrentCamera.ViewportSize.Y * 0.2)
	logo.Position = UDim2.fromScale(0.5, 0.36)
	local fit = logo.Fit.Scale
	logo.Fit.Scale = fit * 3
	Pop.tween(logo.Fit, 0.28, { Scale = fit })
	Sfx.cue("win")
	Pop.confetti(0.5, 0.45, 70)
	beat(0.5)
	big("GO GET THEM BACK", 0.5, 0.84, 56, Pop.AQUA)
	beat(1.7)
end)
if not ok and why ~= "skipped" then warn("[Intro]", why) end
keys:Disconnect()
skip.Visible = false;
(remotes:WaitForChild("HintSeen") :: RemoteEvent):FireServer("intro")

---------------------------------------------------------------- straight into the Giant Room
local go = remotes:WaitForChild("GoToCourse") :: RemoteEvent
local arrived = false
local conn = go.OnClientEvent:Connect(function() arrived = true end)
Pop.wipe(function()
	go:FireServer("GiantRoom")
	local w = os.clock()
	while not arrived and os.clock() - w < 5 do task.wait() end
	conn:Disconnect()
	RunService:UnbindFromRenderStep("PeelIntro")
	grey:Destroy()
	set:Destroy()
	gui:Destroy()
	coverConn:Disconnect()
	for g in covered do if g.Parent then g.Enabled = true end end
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, true) end)
	Juice.setExternalCamera(nil)
	local c = workspace.CurrentCamera
	c.CameraType = Enum.CameraType.Custom
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then c.CameraSubject = hum end
	player:SetAttribute("Intro", nil)
	player:SetAttribute("BootDone", if arrived then "play" else "menu")
end)
