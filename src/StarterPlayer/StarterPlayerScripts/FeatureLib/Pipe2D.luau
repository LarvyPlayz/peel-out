--!strict
-- 2D Wall-Mural Pipe section (tag "Pipe2D").
-- ZERO-CUT seamless camera dolly to telephoto FOV 30 perpendicular to WallPlane, single crisp illustrated mural
-- layer with cute stylized 2D bear adventurer sprite, snappy Mario 2D AABB physics with coyote/jump-buffer +
-- real course banana collection, safe ExitDir/ExitPos launching, and smooth swoop back to 3D.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local RideBody = require(script.Parent.Parent:WaitForChild("RideBody"))
local Juice = require(script.Parent.Parent:WaitForChild("Juice"))

local player = Players.LocalPlayer
local CFG = Config.Pipe2D

type MuralItem = {
	x: number,
	y: number,
	w: number,
	h: number,
	kind: string,
	bananaName: string?,
	got: boolean?,
	ui: Frame?,
}

type PipeState = {
	m: Model,
	wall: BasePart,
	entry: BasePart,
	exit: BasePart,
	items: { MuralItem },
	wallW: number,
	wallH: number,
	gui: SurfaceGui,
	canvas: Frame,
	sprite: Frame,
	spriteHead: Frame,
	spriteSnout: Frame,
	spriteEyeL: Frame,
	spriteEyeR: Frame,
	spriteLegL: Frame,
	spriteLegR: Frame,
	spriteScarf: Frame,
	cooldown: number,
	keepAlive: boolean,
}

type ActivePipe = {
	state: PipeState,
	body: RideBody.Body,
	px: number, -- local wall X = (p - wall.Position):Dot(wall.CFrame.RightVector)
	py: number, -- local wall Y = (p - wall.Position):Dot(wall.CFrame.UpVector)
	vx: number,
	vy: number,
	facing: number, -- +1 = facing screen RIGHT (-wall.CFrame.RightVector), -1 = facing screen LEFT
	grounded: boolean,
	coyote: number,
	jumpBuffer: number,
	runPhase: number,
	squash: number,
	bananasGot: number,
	spawnX: number,
	spawnY: number,
	exitX: number,
	exitY: number,
	startCamCF: CFrame,
	startCamFov: number,
	camBlend: number,
	prevCamType: Enum.CameraType,
	hiddenParts: { [Instance]: number },
	gen: number,
	hazardFlash: number,
}

local active: ActivePipe? = nil
local exitingCam: { fromCF: CFrame, fromFov: number, t: number, dur: number, prevCamType: Enum.CameraType }? = nil
local resetGen = 0
local jumpHeld = false
local touchJumpHoldUntil = -math.huge
local jumpQueuedAt = -math.huge

local RUNNER_W = 2.1
local RUNNER_H = 3.2
local PPU = 20 -- SurfaceGui pixels per stud
local COYOTE_TIME = 0.11
local BUFFER_TIME = 0.14
local DOLLY_TIME = 0.55

local function smoothstep(t: number): number
	local c = math.clamp(t, 0, 1)
	return c * c * (3 - 2 * c)
end

local function worldToWall2D(wall: BasePart, p: Vector3): Vector2
	local d = p - wall.Position
	return Vector2.new(d:Dot(wall.CFrame.RightVector), d:Dot(wall.CFrame.UpVector))
end

local function wall2DToWorld(wall: BasePart, x: number, y: number, depth: number): Vector3
	return wall.Position + wall.CFrame.RightVector * x + wall.CFrame.UpVector * y + wall.CFrame.LookVector * depth
end

-- Exact 1:1 coordinate mapping for SurfaceGui.Face = Enum.NormalId.Front viewed from +LookVector:
-- screen-right is -WallPlane.CFrame.RightVector, so guiX = (0.5 - u / wallW) * (wallW * PPU).
local function wallToGuiPx(wallW: number, wallH: number, u: number, v: number): (number, number)
	local px = (0.5 - u / wallW) * (wallW * PPU)
	local py = (0.5 - v / wallH) * (wallH * PPU)
	return px, py
end

local function restoreAvatar(hiddenParts: { [Instance]: number })
	for inst, prev in hiddenParts do
		if inst.Parent then
			if inst:IsA("BasePart") then
				inst.LocalTransparencyModifier = prev
			elseif inst:IsA("Decal") then
				inst.Transparency = prev
			elseif inst:IsA("Texture") then
				inst.Transparency = prev
			end
		end
	end
end

local function hideAvatar(): { [Instance]: number }
	local saved: { [Instance]: number } = {}
	local char = player.Character
	if not char then
		return saved
	end
	for _, d in char:GetDescendants() do
		if d:IsA("BasePart") then
			saved[d] = d.LocalTransparencyModifier
			d.LocalTransparencyModifier = 1
		elseif d:IsA("Decal") then
			saved[d] = d.Transparency
			d.Transparency = 1
		elseif d:IsA("Texture") then
			saved[d] = d.Transparency
			d.Transparency = 1
		end
	end
	return saved
end

local function setBananaHiddenLocal(b: Instance, hidden: boolean)
	local m = if hidden then 1 else 0
	if b:IsA("BasePart") then
		b.LocalTransparencyModifier = m
	end
	for _, d in b:GetDescendants() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = m
		elseif d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("BillboardGui") or d:IsA("Highlight") then
			(d :: any).Enabled = not hidden
		end
	end
end

local function findActiveMapAndBanana(s: PipeState, bananaName: string): (string?, BasePart?)
	local maps = workspace:FindFirstChild("Maps")
	if not maps then
		return nil, nil
	end
	local attrMap = player:GetAttribute("RunMap") or player:GetAttribute("InCourse")
	if typeof(attrMap) == "string" and attrMap ~= "" then
		local m = maps:FindFirstChild(attrMap)
		local folder = m and m:FindFirstChild("Bananas")
		local b = folder and folder:FindFirstChild(bananaName)
		if b and b:IsA("BasePart") then
			return attrMap, b
		end
	end
	for _, m in maps:GetChildren() do
		if s.m:IsDescendantOf(m) then
			local folder = m:FindFirstChild("Bananas")
			local b = folder and folder:FindFirstChild(bananaName)
			if b and b:IsA("BasePart") then
				return m.Name, b
			end
		end
	end
	return nil, nil
end

local function triggerRealBanana(s: PipeState, item: MuralItem)
	local bName = item.bananaName
	if not bName then
		return
	end
	local mapId, b = findActiveMapAndBanana(s, bName)
	if not (mapId and b) then
		return
	end
	setBananaHiddenLocal(b, true)
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local touched = remotes and remotes:FindFirstChild("BananaTouched")
	if touched and touched:IsA("RemoteEvent") then
		touched:FireServer(mapId, b.Name)
	end
end

local function resetBananas(s: PipeState)
	for _, item in s.items do
		if item.kind == "banana" then
			item.got = false
			if item.ui then
				item.ui.Visible = true
			end
		end
	end
end

local function resolveExitPose(s: PipeState): (Vector3, Vector3)
	local rawDir = s.exit:GetAttribute("ExitDir")
	if typeof(rawDir) ~= "Vector3" then
		rawDir = s.m:GetAttribute("ExitDir")
	end
	local exitDir: Vector3
	if typeof(rawDir) == "Vector3" and rawDir.Magnitude > 0.05 then
		exitDir = rawDir.Unit
	else
		-- Prefer forward over the wall if unobstructed so we never fling back toward the approach.
		local fwd = -s.wall.CFrame.LookVector
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.RespectCanCollide = true
		local exclude: { Instance } = { s.exit }
		local char = player.Character
		if char then
			table.insert(exclude, char)
		end
		params.FilterDescendantsInstances = exclude
		local blocked = workspace:Raycast(s.exit.Position, fwd * 7, params)
		exitDir = if blocked then s.wall.CFrame.LookVector else fwd
	end

	local rawPos = s.exit:GetAttribute("ExitPos")
	if typeof(rawPos) ~= "Vector3" then
		rawPos = s.m:GetAttribute("ExitPos")
	end
	local exitPos = if typeof(rawPos) == "Vector3"
		then rawPos
		else s.exit.Position + exitDir * 4
	return exitPos, exitDir
end

local function finishPipe(aborted: boolean, F: any?)
	local a = active
	if not a then
		return
	end
	active = nil
	a.state.keepAlive = false
	a.state.sprite.Visible = false
	a.state.cooldown = os.clock() + 1.0
	restoreAvatar(a.hiddenParts)
	Juice.setViewmodelHidden("Pipe2D", false)

	local cam = workspace.CurrentCamera
	if aborted or not cam then
		if cam then
			cam.CameraType = a.prevCamType
			cam.FieldOfView = a.startCamFov
		end
		exitingCam = nil
		Juice.setExternalCamera(nil)
		RideBody.stop(a.body, nil)
		return
	end

	local exitPos, exitDir = resolveExitPose(a.state)
	local flatLook = Vector3.new(exitDir.X, 0, exitDir.Z)
	local faceDir = if flatLook.Magnitude > 0.05 then flatLook.Unit else a.state.wall.CFrame.LookVector
	a.body.root.CFrame = CFrame.lookAlong(exitPos, faceDir)
	local fling = exitDir * 24 + Vector3.yAxis * 20
	RideBody.stop(a.body, fling)
	if F then
		F.sound("jump", exitPos, 1.35, 0.7)
		F.puff(exitPos, Color3.fromHex("7FF5FF"), 14)
	end

	exitingCam = {
		fromCF = cam.CFrame,
		fromFov = cam.FieldOfView,
		t = 0,
		dur = DOLLY_TIME,
		prevCamType = a.prevCamType,
	}
end

Juice.ResetFired.Event:Connect(function()
	resetGen += 1
	if active then
		finishPipe(true, nil)
	end
	if exitingCam then
		local cam = workspace.CurrentCamera
		if cam then
			cam.CameraType = exitingCam.prevCamType
		end
		exitingCam = nil
		Juice.setExternalCamera(nil)
	end
end)

UserInputService.InputBegan:Connect(function(input: InputObject, gpe: boolean)
	if gpe then
		return
	end
	if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
		jumpHeld = true
		jumpQueuedAt = os.clock()
	end
end)

UserInputService.InputEnded:Connect(function(input: InputObject)
	if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
		jumpHeld = false
	end
end)

UserInputService.WindowFocusReleased:Connect(function()
	jumpHeld = false
	touchJumpHoldUntil = -math.huge
end)

-- Touchscreens repeat JumpRequest while the jump button is held.
UserInputService.JumpRequest:Connect(function()
	if active and UserInputService.PreferredInput == Enum.PreferredInput.Touch then
		local now = os.clock()
		touchJumpHoldUntil = now + 0.16
		if now - jumpQueuedAt > BUFFER_TIME * 0.65 then
			jumpQueuedAt = now
		end
	end
end)

RideBody.onJump(function()
	jumpQueuedAt = os.clock()
end)

local function addBevel(parent: Frame, isTop: boolean, color: Color3, transparency: number, heightPx: number)
	local strip = Instance.new("Frame")
	strip.BorderSizePixel = 0
	strip.BackgroundColor3 = color
	strip.BackgroundTransparency = transparency
	strip.Size = UDim2.new(1, -6, 0, heightPx)
	strip.Position = if isTop then UDim2.fromOffset(3, 2) else UDim2.new(0, 3, 1, -(heightPx + 2))
	strip.Parent = parent
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = strip
end

local function buildMuralGui(s: PipeState)
	-- Disable any pre-baked duplicate MuralGui so only one crisp illustrated layer renders.
	local oldGui = s.wall:FindFirstChild("MuralGui")
	if oldGui and oldGui:IsA("SurfaceGui") then
		oldGui.Enabled = false
	end

	s.gui.Name = "PeelPipe2DMural"
	s.gui.Face = Enum.NormalId.Front
	s.gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	s.gui.PixelsPerStud = PPU
	s.gui.LightInfluence = 0.2
	s.gui.AlwaysOnTop = false
	s.gui.Adornee = s.wall
	s.gui.ResetOnSpawn = false
	s.gui.Parent = player:WaitForChild("PlayerGui")

	local canvas = s.canvas
	canvas.Size = UDim2.fromScale(1, 1)
	-- Semi-transparent warm chalkboard/parchment tint so carved 3D cliff texture shows through.
	canvas.BackgroundColor3 = Color3.fromHex("2A2520")
	canvas.BackgroundTransparency = 0.22
	canvas.BorderSizePixel = 0
	canvas.ClipsDescendants = true
	canvas.Parent = s.gui

	-- Subtle inner border frame.
	local outerStroke = Instance.new("UIStroke")
	outerStroke.Color = Color3.fromHex("2FB8A6")
	outerStroke.Thickness = 6
	outerStroke.Transparency = 0.18
	outerStroke.Parent = canvas

	local innerFrame = Instance.new("Frame")
	innerFrame.Name = "MuralInnerFrame"
	innerFrame.Size = UDim2.new(1, -24, 1, -24)
	innerFrame.Position = UDim2.fromOffset(12, 12)
	innerFrame.BackgroundTransparency = 1
	innerFrame.BorderSizePixel = 0
	innerFrame.ZIndex = 1
	innerFrame.Parent = canvas
	local innerCorner = Instance.new("UICorner")
	innerCorner.CornerRadius = UDim.new(0, 14)
	innerCorner.Parent = innerFrame
	local innerStroke = Instance.new("UIStroke")
	innerStroke.Color = Color3.fromHex("F2DFB6")
	innerStroke.Thickness = 3
	innerStroke.Transparency = 0.35
	innerStroke.Parent = innerFrame

	local function toRect(x: number, y: number, w: number, h: number): (UDim2, UDim2)
		local gx, gy = wallToGuiPx(s.wallW, s.wallH, x, y)
		return UDim2.fromOffset(gx, gy), UDim2.fromOffset(w * PPU, h * PPU)
	end

	for _, item in s.items do
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		local pos, sz = toRect(item.x, item.y, item.w, item.h)
		f.Position = pos
		f.Size = sz
		f.BorderSizePixel = 0
		f.ZIndex = 3

		if item.kind == "solid" then
			f.BackgroundColor3 = Color3.fromHex("346670")
			f.BackgroundTransparency = 0.04
			local st = Instance.new("UIStroke")
			st.Color = Color3.fromHex("F0E2C4")
			st.Thickness = 3
			st.Parent = f
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, 8)
			c.Parent = f
			addBevel(f, true, Color3.fromHex("FFD45C"), 0.25, 5)
			addBevel(f, false, Color3.fromHex("1A363D"), 0.25, 5)
		elseif item.kind == "oneway" then
			f.BackgroundColor3 = Color3.fromHex("3FA59C")
			f.BackgroundTransparency = 0.06
			local st = Instance.new("UIStroke")
			st.Color = Color3.fromHex("E6FFF9")
			st.Thickness = 2.5
			st.Parent = f
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, 8)
			c.Parent = f
			addBevel(f, true, Color3.fromHex("B8FFF1"), 0.2, 5)
		elseif item.kind == "bounce" then
			f.BackgroundColor3 = Color3.fromHex("48E5C2")
			local st = Instance.new("UIStroke")
			st.Color = Color3.fromHex("FAF5E8")
			st.Thickness = 3.5
			st.Parent = f
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0.45, 0)
			c.Parent = f
			addBevel(f, true, Color3.new(1, 1, 1), 0.35, 5)
		elseif item.kind == "hazard" then
			f.BackgroundColor3 = Color3.fromHex("E85D4A")
			local st = Instance.new("UIStroke")
			st.Color = Color3.fromHex("FFD9B3")
			st.Thickness = 3
			st.Parent = f
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0.28, 0)
			c.Parent = f
			addBevel(f, true, Color3.fromHex("FFAA88"), 0.25, 4)
		elseif item.kind == "banana" then
			f.BackgroundColor3 = Color3.fromHex("FFD43F")
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0.5, 0)
			c.Parent = f
			local st = Instance.new("UIStroke")
			st.Color = Color3.fromHex("FFF8D6")
			st.Thickness = 3
			st.Parent = f
			local shine = Instance.new("Frame")
			shine.Size = UDim2.fromScale(0.34, 0.34)
			shine.Position = UDim2.fromScale(0.2, 0.18)
			shine.BackgroundColor3 = Color3.new(1, 1, 1)
			shine.BackgroundTransparency = 0.25
			shine.BorderSizePixel = 0
			shine.Parent = f
			local sc = Instance.new("UICorner")
			sc.CornerRadius = UDim.new(0.5, 0)
			sc.Parent = shine
		end
		f.Parent = canvas
		item.ui = f
	end

	-- Cute stylized 2D bear adventurer sprite matching the 3D avatar.
	local sprite = s.sprite
	sprite.Name = "Runner2D"
	sprite.AnchorPoint = Vector2.new(0.5, 0.5)
	sprite.Size = UDim2.fromOffset(RUNNER_W * PPU, RUNNER_H * PPU)
	sprite.BackgroundTransparency = 1
	sprite.Visible = false
	sprite.ZIndex = 10
	sprite.Parent = canvas

	-- Cozy sweater torso.
	local torso = Instance.new("Frame")
	torso.AnchorPoint = Vector2.new(0.5, 0.5)
	torso.Position = UDim2.fromScale(0.5, 0.58)
	torso.Size = UDim2.fromScale(0.66, 0.40)
	torso.BackgroundColor3 = Color3.fromHex("2B4B59")
	torso.BorderSizePixel = 0
	torso.ZIndex = 11
	torso.Parent = sprite
	local tc = Instance.new("UICorner")
	tc.CornerRadius = UDim.new(0.36, 0)
	tc.Parent = torso
	local ts = Instance.new("UIStroke")
	ts.Color = Color3.fromHex("FAF5E8")
	ts.Thickness = 2.5
	ts.Parent = torso

	local stripe = Instance.new("Frame")
	stripe.AnchorPoint = Vector2.new(0.5, 0.5)
	stripe.Position = UDim2.fromScale(0.5, 0.62)
	stripe.Size = UDim2.fromScale(0.88, 0.22)
	stripe.BackgroundColor3 = Color3.fromHex("FFD45C")
	stripe.BorderSizePixel = 0
	stripe.ZIndex = 12
	stripe.Parent = torso
	local strc = Instance.new("UICorner")
	strc.CornerRadius = UDim.new(0.5, 0)
	strc.Parent = stripe

	-- Flowing aqua adventurer scarf.
	local scarf = s.spriteScarf
	scarf.AnchorPoint = Vector2.new(0.5, 0.5)
	scarf.Position = UDim2.fromScale(0.22, 0.43)
	scarf.Size = UDim2.fromScale(0.62, 0.14)
	scarf.BackgroundColor3 = Color3.fromHex("48E5C2")
	scarf.BorderSizePixel = 0
	scarf.ZIndex = 12
	scarf.Parent = sprite
	local sc = Instance.new("UICorner")
	sc.CornerRadius = UDim.new(0.5, 0)
	sc.Parent = scarf
	local sst = Instance.new("UIStroke")
	sst.Color = Color3.fromHex("1E5E59")
	sst.Thickness = 1.5
	sst.Parent = scarf

	-- Rounded bear head with ears, snout, and expressive eyes.
	local head = s.spriteHead
	head.AnchorPoint = Vector2.new(0.5, 0.5)
	head.Position = UDim2.fromScale(0.5, 0.26)
	head.Size = UDim2.fromScale(0.76, 0.36)
	head.BackgroundColor3 = Color3.fromHex("C88A55")
	head.BorderSizePixel = 0
	head.ZIndex = 13
	head.Parent = sprite
	local hc = Instance.new("UICorner")
	hc.CornerRadius = UDim.new(0.5, 0)
	hc.Parent = head
	local hs = Instance.new("UIStroke")
	hs.Color = Color3.fromHex("3A2416")
	hs.Thickness = 2.5
	hs.Parent = head

	for _, ex in { 0.16, 0.84 } do
		local ear = Instance.new("Frame")
		ear.AnchorPoint = Vector2.new(0.5, 0.5)
		ear.Position = UDim2.fromScale(ex, 0.10)
		ear.Size = UDim2.fromScale(0.36, 0.42)
		ear.BackgroundColor3 = Color3.fromHex("C88A55")
		ear.BorderSizePixel = 0
		ear.ZIndex = 12
		ear.Parent = head
		local ec = Instance.new("UICorner")
		ec.CornerRadius = UDim.new(0.5, 0)
		ec.Parent = ear
		local es = Instance.new("UIStroke")
		es.Color = Color3.fromHex("3A2416")
		es.Thickness = 2
		es.Parent = ear

		local innerEar = Instance.new("Frame")
		innerEar.AnchorPoint = Vector2.new(0.5, 0.5)
		innerEar.Position = UDim2.fromScale(0.5, 0.55)
		innerEar.Size = UDim2.fromScale(0.52, 0.52)
		innerEar.BackgroundColor3 = Color3.fromHex("F2D5B3")
		innerEar.BorderSizePixel = 0
		innerEar.ZIndex = 12
		innerEar.Parent = ear
		local iec = Instance.new("UICorner")
		iec.CornerRadius = UDim.new(0.5, 0)
		iec.Parent = innerEar
	end

	local snout = s.spriteSnout
	snout.AnchorPoint = Vector2.new(0.5, 0.5)
	snout.Position = UDim2.fromScale(0.62, 0.64)
	snout.Size = UDim2.fromScale(0.42, 0.36)
	snout.BackgroundColor3 = Color3.fromHex("FFE8C5")
	snout.BorderSizePixel = 0
	snout.ZIndex = 14
	snout.Parent = head
	local snc = Instance.new("UICorner")
	snc.CornerRadius = UDim.new(0.5, 0)
	snc.Parent = snout

	local nose = Instance.new("Frame")
	nose.AnchorPoint = Vector2.new(0.5, 0.5)
	nose.Position = UDim2.fromScale(0.55, 0.36)
	nose.Size = UDim2.fromScale(0.36, 0.34)
	nose.BackgroundColor3 = Color3.fromHex("3A2416")
	nose.BorderSizePixel = 0
	nose.ZIndex = 15
	nose.Parent = snout
	local nc = Instance.new("UICorner")
	nc.CornerRadius = UDim.new(0.5, 0)
	nc.Parent = nose

	for _, eye in { s.spriteEyeL, s.spriteEyeR } do
		eye.AnchorPoint = Vector2.new(0.5, 0.5)
		eye.Size = UDim2.fromScale(0.14, 0.22)
		eye.BackgroundColor3 = Color3.fromHex("1E1410")
		eye.BorderSizePixel = 0
		eye.ZIndex = 14
		eye.Parent = head
		local ec = Instance.new("UICorner")
		ec.CornerRadius = UDim.new(0.5, 0)
		ec.Parent = eye
	end
	s.spriteEyeL.Position = UDim2.fromScale(0.45, 0.44)
	s.spriteEyeR.Position = UDim2.fromScale(0.75, 0.44)

	-- Rounded legs.
	for _, leg in { s.spriteLegL, s.spriteLegR } do
		leg.AnchorPoint = Vector2.new(0.5, 0)
		leg.Size = UDim2.fromScale(0.24, 0.26)
		leg.BackgroundColor3 = Color3.fromHex("A86E3F")
		leg.BorderSizePixel = 0
		leg.ZIndex = 10
		leg.Parent = sprite
		local lc = Instance.new("UICorner")
		lc.CornerRadius = UDim.new(0.45, 0)
		lc.Parent = leg
		local ls = Instance.new("UIStroke")
		ls.Color = Color3.fromHex("3A2416")
		ls.Thickness = 2
		ls.Parent = leg
	end
	s.spriteLegL.Position = UDim2.fromScale(0.36, 0.74)
	s.spriteLegR.Position = UDim2.fromScale(0.64, 0.74)
end

local function parseMural(raw: any): { MuralItem }
	if typeof(raw) ~= "string" or raw == "" then
		return {}
	end
	local ok, decoded = pcall(HttpService.JSONDecode, HttpService, raw)
	if not ok or typeof(decoded) ~= "table" then
		return {}
	end
	local out: { MuralItem } = {}
	for _, entry in decoded do
		if typeof(entry) == "table" and typeof(entry.x) == "number" and typeof(entry.y) == "number"
			and typeof(entry.w) == "number" and typeof(entry.h) == "number" and typeof(entry.kind) == "string" then
			local bName: string? = if typeof(entry.bananaName) == "string" and entry.bananaName ~= ""
				then entry.bananaName
				else nil
			table.insert(out, {
				x = entry.x,
				y = entry.y,
				w = entry.w,
				h = entry.h,
				kind = entry.kind,
				bananaName = bName,
			})
		end
	end
	return out
end

local function desiredCameraCF(s: PipeState, px: number, py: number): CFrame
	local fovRad = math.rad(CFG.CamFov)
	local dist = math.max(38, (s.wallH * 0.55) / math.tan(fovRad * 0.5))
	local focusX = math.clamp(px, -s.wallW * 0.28, s.wallW * 0.28)
	local focusY = math.clamp(py, -s.wallH * 0.22, s.wallH * 0.22)
	local target = wall2DToWorld(s.wall, focusX, focusY, 0.5)
	local camPos = target + s.wall.CFrame.LookVector * dist
	return CFrame.lookAt(camPos, target, s.wall.CFrame.UpVector)
end

-- Update camera on RenderStepped for zero-cut buttery 60fps+ dolly.
RunService:BindToRenderStep("PeelPipe2DCam", Enum.RenderPriority.Camera.Value + 2, function(dt: number)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local a = active
	if a then
		cam.CameraType = Enum.CameraType.Scriptable
		a.camBlend = math.min(1, a.camBlend + dt / DOLLY_TIME)
		local u = smoothstep(a.camBlend)
		local goal = desiredCameraCF(a.state, a.px, a.py)
		cam.CFrame = a.startCamCF:Lerp(goal, u)
		cam.FieldOfView = a.startCamFov + (CFG.CamFov - a.startCamFov) * u
		return
	end
	local ex = exitingCam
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
			cam.FieldOfView = ex.fromFov + (Config.Camera.BaseFOV - ex.fromFov) * u
		end
		if ex.t >= ex.dur then
			cam.CameraType = ex.prevCamType
			exitingCam = nil
			Juice.setExternalCamera(nil)
		end
	end
end)

local function updateSprite(s: PipeState, a: ActivePipe, d: number)
	a.squash *= math.exp(-14 * d)
	a.runPhase += math.abs(a.vx) * d * 0.55
	local sx = 1 - a.squash * 0.45
	local sy = 1 + a.squash * 0.45
	local gx, gy = wallToGuiPx(s.wallW, s.wallH, a.px, a.py)
	s.sprite.Position = UDim2.fromOffset(gx, gy)
	s.sprite.Size = UDim2.fromOffset(RUNNER_W * PPU * sx, RUNNER_H * PPU * sy)
	local swing = if a.grounded and math.abs(a.vx) > 2 then math.sin(a.runPhase) * 0.14 else 0.08
	s.spriteLegL.Position = UDim2.fromScale(0.36 + swing, 0.74)
	s.spriteLegR.Position = UDim2.fromScale(0.64 - swing, 0.74)
	s.spriteScarf.Position = UDim2.fromScale(if a.facing > 0 then 0.2 else 0.8, 0.43)
	local snoutX = if a.facing > 0 then 0.62 else 0.38
	s.spriteSnout.Position = UDim2.fromScale(snoutX, 0.64)
	s.spriteEyeL.Position = UDim2.fromScale(if a.facing > 0 then 0.44 else 0.26, 0.44)
	s.spriteEyeR.Position = UDim2.fromScale(if a.facing > 0 then 0.74 else 0.56, 0.44)
	s.spriteHead.BackgroundColor3 = if a.hazardFlash > 0 then Color3.fromHex("FF8A7A") else Color3.fromHex("C88A55")
	a.hazardFlash = math.max(0, a.hazardFlash - d)
end

local function enterPipe(s: PipeState, hum: Humanoid, root: BasePart, F: any)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local e2 = worldToWall2D(s.wall, s.entry.Position)
	local x2 = worldToWall2D(s.wall, s.exit.Position)
	local startPos = wall2DToWorld(s.wall, e2.X, e2.Y, 1.0)
	local body = RideBody.start(hum, root, "Pipe2D", -s.wall.CFrame.LookVector)
	body.maxStepDist = 140
	s.keepAlive = true
	resetBananas(s)
	Juice.setExternalCamera("Pipe2D")
	Juice.setViewmodelHidden("Pipe2D", true)
	local hidden = hideAvatar()
	s.sprite.Visible = true
	active = {
		state = s,
		body = body,
		px = e2.X,
		py = e2.Y,
		vx = 0,
		vy = 0,
		-- Lower u is farther RIGHT on screen when viewing Front face from +LookVector.
		facing = if x2.X <= e2.X then 1 else -1,
		grounded = false,
		coyote = 0,
		jumpBuffer = 0,
		runPhase = 0,
		squash = 0.35,
		bananasGot = 0,
		spawnX = e2.X,
		spawnY = e2.Y,
		exitX = x2.X,
		exitY = x2.Y,
		startCamCF = cam.CFrame,
		startCamFov = cam.FieldOfView,
		camBlend = 0,
		prevCamType = cam.CameraType,
		hiddenParts = hidden,
		gen = resetGen,
		hazardFlash = 0,
	}
	updateSprite(s, active :: ActivePipe, 0.016)
	root.CFrame = CFrame.lookAlong(startPos, -s.wall.CFrame.LookVector)
	F.sound("swim", s.entry.Position, 1.25, 0.7)
	F.puff(s.entry.Position, Color3.fromHex("6BD3C4"), 12)
end

local function aabbOverlap(ax: number, ay: number, aw: number, ah: number, bx: number, by: number, bw: number, bh: number): boolean
	return math.abs(ax - bx) < (aw + bw) * 0.5 and math.abs(ay - by) < (ah + bh) * 0.5
end

return {
	tags = { "Pipe2D" },
	attach = function(m: Instance, _tag: string, _F: any): any
		if not m:IsA("Model") then
			return nil
		end
		local wall = m:FindFirstChild("WallPlane", true)
		local entry = m:FindFirstChild("EntryPipe", true)
		local exit = m:FindFirstChild("ExitPipe", true)
		if not (wall and wall:IsA("BasePart") and entry and entry:IsA("BasePart") and exit and exit:IsA("BasePart")) then
			warn("[Pipe2D] requires WallPlane, EntryPipe, ExitPipe: " .. m:GetFullName())
			return nil
		end
		local raw = m:GetAttribute("MuralData") or wall:GetAttribute("MuralData")
		local s: PipeState = {
			m = m,
			wall = wall,
			entry = entry,
			exit = exit,
			items = parseMural(raw),
			wallW = wall.Size.X,
			wallH = wall.Size.Y,
			gui = Instance.new("SurfaceGui"),
			canvas = Instance.new("Frame"),
			sprite = Instance.new("Frame"),
			spriteHead = Instance.new("Frame"),
			spriteSnout = Instance.new("Frame"),
			spriteEyeL = Instance.new("Frame"),
			spriteEyeR = Instance.new("Frame"),
			spriteLegL = Instance.new("Frame"),
			spriteLegR = Instance.new("Frame"),
			spriteScarf = Instance.new("Frame"),
			cooldown = 0,
			keepAlive = false,
		}
		buildMuralGui(s)
		return s
	end,
	step = function(s: PipeState, _now: number, dt: number, F: any)
		local hum, root = RideBody.live()
		if not (hum and root) then
			if active and active.state == s then
				finishPipe(true, F)
			end
			return
		end

		local a = active
		if a and a.state == s then
			if a.gen ~= resetGen or RideBody.lost(a.body) or not s.wall:IsDescendantOf(workspace) then
				finishPipe(true, F)
				return
			end

			local d = math.min(dt, 0.05)
			local screenRight = -s.wall.CFrame.RightVector

			local moveScreenRight = 0
			if UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.Left) then
				moveScreenRight -= 1
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right) then
				moveScreenRight += 1
			end
			if moveScreenRight == 0 then
				local wish = F.getWish() :: Vector3
				moveScreenRight = math.clamp(wish:Dot(screenRight), -1, 1)
			end
			if math.abs(moveScreenRight) > 0.08 then
				a.facing = if moveScreenRight > 0 then 1 else -1
			end

			-- u increases along +RightVector (screen LEFT), so screen-right movement negates into moveU.
			local targetVx = -moveScreenRight * CFG.MoveSpeed
			local accel = if a.grounded then 18 else 11
			a.vx += (targetVx - a.vx) * math.min(1, accel * d)

			local now = os.clock()
			if now - jumpQueuedAt <= BUFFER_TIME then
				a.jumpBuffer = BUFFER_TIME
			else
				a.jumpBuffer = math.max(0, a.jumpBuffer - d)
			end

			if a.grounded then
				a.coyote = COYOTE_TIME
			else
				a.coyote = math.max(0, a.coyote - d)
			end

			if a.jumpBuffer > 0 and a.coyote > 0 then
				a.vy = CFG.JumpSpeed
				a.grounded = false
				a.coyote = 0
				a.jumpBuffer = 0
				jumpQueuedAt = -math.huge
				a.squash = 0.28
				F.sound("jump", s.wall.Position, 1.15, 0.55)
			end

			-- Variable jump height cut when releasing jump early (supports keyboard, gamepad, and touch hold).
			local holdingJump = jumpHeld or now <= touchJumpHoldUntil
			if a.vy > 8 and not holdingJump then
				a.vy -= CFG.RiseGravity * 1.1 * d
			end

			local grav = if a.vy >= 0 then CFG.RiseGravity else CFG.FallGravity
			a.vy = math.max(-68, a.vy - grav * d)

			-- Horizontal move + solid AABB resolve.
			local nx = a.px + a.vx * d
			local halfW = s.wallW * 0.5 - RUNNER_W * 0.5
			nx = math.clamp(nx, -halfW, halfW)
			for _, item in s.items do
				if item.kind == "solid" and aabbOverlap(nx, a.py, RUNNER_W, RUNNER_H, item.x, item.y, item.w, item.h) then
					if a.vx > 0 then
						nx = item.x - (item.w + RUNNER_W) * 0.5
					elseif a.vx < 0 then
						nx = item.x + (item.w + RUNNER_W) * 0.5
					end
					a.vx = 0
				end
			end
			a.px = nx

			-- Vertical move + solid / oneway / bounce / hazard / banana resolve.
			local prevBottom = a.py - RUNNER_H * 0.5
			local ny = a.py + a.vy * d
			local halfH = s.wallH * 0.5 - RUNNER_H * 0.5
			local landed = false
			if ny <= -halfH then
				ny = -halfH
				a.vy = 0
				landed = true
			elseif ny >= halfH then
				ny = halfH
				a.vy = math.min(0, a.vy)
			end

			for _, item in s.items do
				if aabbOverlap(a.px, ny, RUNNER_W, RUNNER_H, item.x, item.y, item.w, item.h) then
					local top = item.y + item.h * 0.5
					local bottom = item.y - item.h * 0.5
					if item.kind == "solid" then
						if a.vy <= 0 and prevBottom >= top - 1.2 then
							ny = top + RUNNER_H * 0.5
							a.vy = 0
							landed = true
						elseif a.vy > 0 then
							ny = bottom - RUNNER_H * 0.5
							a.vy = 0
						end
					elseif item.kind == "oneway" then
						if a.vy <= 0 and prevBottom >= top - 1.0 then
							ny = top + RUNNER_H * 0.5
							a.vy = 0
							landed = true
						end
					elseif item.kind == "bounce" then
						ny = top + RUNNER_H * 0.5 + 0.05
						a.vy = CFG.JumpSpeed * 1.32
						a.grounded = false
						a.squash = 0.45
						F.sound("jump", s.wall.Position, 1.55, 0.75)
					elseif item.kind == "hazard" then
						a.px, a.py = a.spawnX, a.spawnY
						a.vx, a.vy = 0, 0
						a.grounded = false
						a.hazardFlash = 0.35
						F.sound("blip", s.wall.Position, 0.65, 0.7)
						Juice.bump(0.18)
						updateSprite(s, a, d)
						local respawnTarget = wall2DToWorld(s.wall, a.px, a.py, 1.0)
						local rVel = (respawnTarget - root.Position) * math.min(28, 1 / math.max(d, 0.001))
						RideBody.driveCF(a.body, rVel, CFrame.lookAlong(Vector3.zero, screenRight * a.facing, s.wall.CFrame.UpVector), d, 0)
						return
					elseif item.kind == "banana" and not item.got then
						item.got = true
						if item.ui then
							item.ui.Visible = false
						end
						a.bananasGot += 1
						Juice.playMusicalStep(a.bananasGot)
						Juice.addMove("banana2d")
						F.puff(wall2DToWorld(s.wall, item.x, item.y, 1.0), Color3.fromHex("FFE896"), 8)
						triggerRealBanana(s, item)
					end
				end
			end

			if landed and not a.grounded then
				a.squash = -0.22
			end
			a.grounded = landed
			a.py = ny

			updateSprite(s, a, d)

			-- Keep 3D invisible body synced in front of the wall so pickups/triggers align cleanly.
			local worldTarget = wall2DToWorld(s.wall, a.px, a.py, 1.0)
			local vel = (worldTarget - root.Position) * math.min(28, 1 / math.max(d, 0.001))
			RideBody.driveCF(a.body, vel, CFrame.lookAlong(Vector3.zero, screenRight * a.facing, s.wall.CFrame.UpVector), d, math.abs(a.vx))

			-- ExitPipe check.
			if math.abs(a.px - a.exitX) <= 3.2 and math.abs(a.py - a.exitY) <= 3.8 then
				finishPipe(false, F)
			end
			return
		end

		-- Idle: check EntryPipe trigger (widened 7.5 stud radius, +-5 stud vertical tolerance).
		if not active and not exitingCam and os.clock() >= s.cooldown and RideBody.free() then
			local delta = root.Position - s.entry.Position
			local flatDist = Vector3.new(delta.X, 0, delta.Z).Magnitude
			if flatDist <= 7.5 and math.abs(delta.Y) <= 5.0 then
				enterPipe(s, hum, root, F)
			end
		end
	end,
}
