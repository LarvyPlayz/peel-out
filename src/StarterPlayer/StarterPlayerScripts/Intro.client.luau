--!strict
-- How it all began, fifteen seconds, once per player (hint id "intro"): Kevin hauls every banana in the world across the plaza in a cart, meets
-- a peel and loses 1000 aura; the cart goes up like a firework and you watch the bunches come down in every world you are about to visit.
-- Then you are dropped straight into the Giant Room to get them back: no menu, no text wall. Any key or the SKIP button cuts to that drop.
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

-- on phones Roblox may play its own ad while the game loads (it pays, and costs the player nothing): the film waits for them to be really here
t0 = os.clock()
while (player :: any).Presence == (Enum :: any).PlayerPresence.Loading and os.clock() - t0 < 90 do task.wait(0.1) end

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
-- where the bunches land: camera, what it looks at, where they fall (world studs), the light, the name
local WORLDS = {
	{ at = Vector3.new(2400, 220, 6000), cam = Vector3.new(-92, 13, 34), look = Vector3.new(-50, 7, -8), drop = Vector3.new(-52, 3, -2), light = "GIANTROOM", name = "THE GIANT ROOM" },
	{ at = Vector3.new(9000, 200, 6000), cam = Vector3.new(-24, 14, 152), look = Vector3.new(2, 7, 104), drop = Vector3.new(-5, 4, 112), light = "JUNGLE", name = "EMERALD CANOPY" },
	{ at = Vector3.new(12000, 200, 6000), cam = Vector3.new(-34, 13, 288), look = Vector3.new(4, 9, 226), drop = Vector3.new(0, 6, 238), light = "ISLES", name = "TIDEPEEL ISLES" },
	{ at = Vector3.new(2400, 260, 11000), cam = Vector3.new(14, 12, 22.2), look = Vector3.new(0, 6, -2), drop = Vector3.new(0, 3, -4), light = "STARLIGHT", name = "STARLIGHT PIPEWAY" },
}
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
local function prop(name: string): Model
	local m = (Assets:WaitForChild(name) :: Model):Clone()
	for _, d in m:GetDescendants() do if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false end end
	m.Parent = set
	return m
end
local cart, pile, wheels = prop("IntroCart"), prop("IntroPile"), { prop("IntroWheel"), prop("IntroWheel") }
local bananas: { { m: Model, p: Vector3, v: Vector3, w: Vector3 } } = {}
for i = 1, 40 do -- out of sight until the cart goes up
	local m = prop("Bunch")
	m:ScaleTo(0.75)
	m.Parent = nil
	bananas[i] = { m = m, p = Vector3.zero, v = Vector3.zero, w = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 14 }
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
local haul, haulV, tip, roll = 160.5, 8.5, 0, 0 -- the cart: where it is, how fast, how far it has tipped, its wheels
local rain: any = nil -- a world whose bunches are coming down right now
local flying = false
local cam: (number) -> (Vector3, Vector3, number, Vector3?) = function() return Vector3.zero, Vector3.zAxis, 60 end
local shake = 0
local shotAt = 0
local floorRay = RaycastParams.new()
floorRay.FilterDescendantsInstances = { set }
local function floorY(z: number): number -- the canal bridge on his way has a hump
	local hit = workspace:Raycast(O + Vector3.new(0, 14, z), Vector3.new(0, -20, 0), floorRay)
	return if hit then math.max(PATH_Y, hit.Position.Y - O.Y) else PATH_Y
end
RunService:BindToRenderStep("PeelIntro", Enum.RenderPriority.Camera.Value + 25, function(dt: number)
	dt = math.min(dt, 0.05)
	local step = dt * pace
	clock += step
	if mode == "ground" and speed > 0 then
		pos -= Vector3.new(0, 0, speed * step)
		phase += speed * step / BodyPose.stride(speed) * math.pi * 2
	end
	-- he faces -z, the way he walks
	local feet = CFrame.new(O + pos + Vector3.new(0, floorY(pos.Z), 0))
	local body = feet * CFrame.new(0, 3 + lift, 0) * CFrame.Angles(pitch, 0, 0)
	kevin:PivotTo(body)
	BodyPose.apply(rig, mode, { t = clock, phase = phase, speed = speed, vy = if mode == "air" then -20 else 0, still = 0, slouch = 1 }, math.max(step, 1e-4))
	haul -= haulV * step
	roll += haulV * step / 1.9
	local bed = CFrame.new(O + Vector3.new(0, floorY(haul), haul)) * CFrame.new(0, 1.9, 0) * CFrame.Angles(tip, 0, 0) * CFrame.new(0, -1.9 + 0.08 * math.sin(clock * 21), 0)
	cart:PivotTo(bed)
	pile:PivotTo(bed * CFrame.new(0, 2.8, 0) * CFrame.Angles(0, 0, 0.03 * math.sin(clock * 9)))
	for i, w in wheels do w:PivotTo(bed * CFrame.new(if i == 1 then -4.75 else 4.75, 1.9, 0) * CFrame.Angles(-roll, 0, 0)) end
	if flying then
		for i, b in bananas do
			local home = rain
			b.v -= Vector3.new(0, (if home then 150 else 44) * step, 0)
			b.p += b.v * step
			if home and b.p.Y < home.at.Y + home.drop.Y and b.v.Y < 0 then -- one fat bounce each
				if b.v.Y < -30 then Sfx.cue("mini", 0.8 + i % 7 * 0.08, 0.7) end
				b.p = Vector3.new(b.p.X, home.at.Y + home.drop.Y, b.p.Z)
				b.v = Vector3.new(b.v.X * 0.5, -b.v.Y * 0.36, b.v.Z * 0.5)
				b.w *= 0.5
			end
			b.m:PivotTo(CFrame.new(b.p) * CFrame.Angles(b.w.X * clock, b.w.Y * clock, b.w.Z * clock))
		end
	end
	local at, look, fov, up = cam(os.clock() - shotAt)
	shake *= math.exp(-7 * dt)
	local jolt = Vector3.new(math.noise(os.clock() * 30, 1), math.noise(os.clock() * 30, 2), 0) * shake
	local c = workspace.CurrentCamera
	c.CameraType, c.FieldOfView, c.CFrame = Enum.CameraType.Scriptable, fov, CFrame.lookAt((if rain then rain.at else O) + at + jolt, (if rain then rain.at else O) + look + jolt, up or Vector3.yAxis)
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
	local function ahead(t: number) return pos + Vector3.new(-11 + t * 1.1, 3.4, -13 + t * 0.6), pos + Vector3.new(1.4, 6, 4), 58 end
	shot(ahead)
	local w0 = os.clock()
	speed, haulV = 0, 0
	while not player:GetAttribute("Loaded") and os.clock() - w0 < 30 do task.wait() end
	for _, w in WORLDS do task.spawn(function() pcall(function() player:RequestStreamAroundAsync(w.at + w.look, 8) end) end) end
	speed, haulV = 8.5, 8.5
	-- 1: the haul
	beat(0.5)
	big("KEVIN", 0.2, 0.36, 96, Pop.GOLD, -3)
	Sfx.cue("click")
	beat(0.55)
	big("has every banana in the world", 0.5, 0.84, 44, Pop.CREAM)
	Sfx.cue("click", 1.2)
	beat(1.5)
	-- 2: the peel
	clear()
	shot(function(t) return Vector3.new(6.5 - t * 1.5, 1.6, SLIP_Z - 4.5 + t), Vector3.new(0, 1.1, SLIP_Z), 46 end)
	pos, haul = Vector3.new(0, 0, SLIP_Z + 5), SLIP_Z + 13.5
	while pos.Z > SLIP_Z + 0.4 do beat(0.01) end
	-- 3: the slip, and the second he realises
	Sfx.cue("slip")
	mode, speed = "air", 0
	shot(function(t) return pos + Vector3.new(10 - t * 2, 3.5, -4), pos + Vector3.new(0, 4.2 + lift * 0.4, 1), 54 end)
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
	beat(1.35)
	-- 4: the cart does not stop for him. Up they go
	clear()
	grey.Enabled, pace = false, 1
	shot(function(t) return Vector3.new(-26, 9 + t * 10, SLIP_Z - 24 - t * 16), Vector3.new(0, 8 + t * 34, SLIP_Z), 64 end)
	haulV = 26
	local d0 = os.clock()
	while os.clock() - d0 < 0.22 do
		local u = (os.clock() - d0) / 0.22
		pitch, lift = 1.25 + u * 0.32, 2.6 * (1 - u * u) - 2.2 * u
		beat(0)
		task.wait()
	end
	pitch, lift, mode, haulV = math.pi / 2, -2.2, "ground", 0
	Sfx.cue("smash")
	Sfx.cue("burst")
	shake = 1.6
	pile.Parent = nil
	for i, b in bananas do
		local a = i * 2.39996
		b.p = O + Vector3.new(math.cos(a) * 2.5, 6 + i % 5, haul + math.sin(a) * 3)
		b.v = Vector3.new(math.cos(a) * (16 + i % 6 * 7), 66 + i % 9 * 7, math.sin(a) * (16 + i % 5 * 7))
		b.m.Parent = set
	end
	flying = true
	local t1 = os.clock()
	while os.clock() - t1 < 1.5 do
		tip = -0.9 * math.min(1, (os.clock() - t1) / 0.3)
		beat(0)
		task.wait()
	end
	-- 5: and down they come, in every world there is
	player:SetAttribute("PreviewSnap", true)
	for k, w in WORLDS do
		clear()
		rain = w
		player:SetAttribute("PreviewLighting", w.light)
		for i, b in bananas do
			local a = i * 2.39996
			b.p = w.at + w.drop + Vector3.new(math.cos(a) * (2 + i % 10 * 2.1), 26 + i * 2.4, math.sin(a) * (2 + i % 9 * 2.1))
			b.v = Vector3.new(0, -60, 0)
		end
		shot(function(t) return w.cam + (w.look - w.cam).Unit * t * 5, w.look, 62 end)
		Sfx.cue("whoosh", 0.9 + k * 0.08)
		big(w.name, 0.5, 0.84, 62, Pop.GOLD, if k % 2 == 0 then 2 else -2)
		beat(1.15)
	end
	player:SetAttribute("PreviewLighting", nil)
	rain, flying = nil, false
	for _, b in bananas do b.m.Parent = nil end
	-- 6: flat on his back. The cart has rolled on: it used to stand between him and the camera
	clear()
	haul, tip = SLIP_Z - 46, 0
	shot(function(t) return pos + Vector3.new(0, 9.5 - t * 0.8, 1.7), pos + Vector3.new(0, 0.9, 1.71), 46, Vector3.zAxis end) -- straight down at him
	beat(0.7)
	big("bro.", 0.5, 0.8, 80, Pop.CREAM)
	Sfx.cue("nope")
	beat(1.15)
	-- 7: title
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
	beat(1.6)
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
	player:SetAttribute("PreviewLighting", nil)
	player:SetAttribute("PreviewSnap", nil)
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
