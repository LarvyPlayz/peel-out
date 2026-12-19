--!strict
-- Kevin fights back (owner, 2026-12-19: "there's no way for you to really attack them"). Two things, both his own:
--   the tail spin (Q, left click, R1, SPIN): one quick turn that pops whatever is in reach. FeatureLib/Baddies reads the player attribute
--     SpinUntil (os.clock); PeelBody draws the turn, for everybody. It never touches your velocity: spin at a full run, mid-jump, mid-slide.
--   the Bananarang (X, middle click, L1, THROW): flies to the enemy or switch you are looking at and comes back. An enemy it reaches sees
--     stars for Config.Combat.StunTime (attribute StunUntil, server time); a part tagged "RangSwitch" gets RangHit (server time). You get it
--     from the thing under the bed (player attribute HasRang, set by Bunches from the bunch Config.Combat.RangBunch).
-- An InputContext of its own, switched off wherever fighting makes no sense (menus, films, the map, the flat stages). Movement is not touched.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")) :: any
local Juice = require(script.Parent:WaitForChild("Juice")) :: any
local Sfx = require(script.Parent:WaitForChild("Sfx")) :: any
local C = Config.Combat
local me = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("GoldenEvent") :: RemoteEvent
local function hasRang(): boolean return C.RangFromStart or me:GetAttribute("HasRang") == true end

---------------------------------------------------------------- input
local touchGui = Instance.new("ScreenGui")
touchGui.Name, touchGui.ResetOnSpawn, touchGui.Enabled = "CombatTouch", false, false
touchGui.Parent = me:WaitForChild("PlayerGui")
local function touchButton(text: string, size: number, pos: UDim2): TextButton -- the same button Movement makes
	local b = Instance.new("TextButton")
	b.Name, b.Text, b.AnchorPoint, b.Position, b.Size = text, text, Vector2.new(1, 1), pos, UDim2.fromOffset(size, size)
	b.BackgroundColor3, b.BackgroundTransparency, b.TextColor3, b.TextScaled, b.Font = Color3.fromRGB(30, 30, 40), 0.35, Color3.new(1, 1, 1), true, Enum.Font.FredokaOne
	local corner = Instance.new("UICorner")
	corner.CornerRadius, corner.Parent = UDim.new(0.5, 0), b
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight, pad.Parent = UDim.new(0.15, 0), UDim.new(0.15, 0), b
	b.Parent = touchGui
	return b
end

local context = Instance.new("InputContext")
context.Name, context.Sink, context.Enabled = "PeelCombat", false, false
context.Parent = script
local function action(name: string, keys: { Enum.KeyCode }, button: GuiButton?): InputAction
	local a = Instance.new("InputAction")
	a.Name, a.Parent = name, context
	for _, k in keys do
		local b = Instance.new("InputBinding")
		b.KeyCode, b.Parent = k, a
	end
	if button then
		local t = Instance.new("InputBinding") -- a binding with a KeyCode ignores UIButton, so touch gets its own
		t.UIButton, t.Parent = button, a
	end
	return a
end
local spinAction = action("Spin", { Enum.KeyCode.Q, Enum.KeyCode.ButtonR1 }, touchButton("SPIN", 78, UDim2.new(1, -278, 1, -24)))
local throwButton = touchButton("THROW", 66, UDim2.new(1, -284, 1, -112))
local clickAction = action("SpinClick", { Enum.KeyCode.MouseLeftButton }) -- on its own: a finger on a touchscreen must not count as a click
local throwAction = action("Throw", { Enum.KeyCode.X, Enum.KeyCode.MouseMiddleButton, Enum.KeyCode.ButtonL1 }, throwButton)

local OFF_RIDES = { Stage2D = true, PullStar = true, Tube = true, Pipe = true, Cannon = true }
local function fighting(): boolean
	local char = me.Character
	if not (char and char:FindFirstChild("HumanoidRootPart")) or UserInputService:GetFocusedTextBox() then return false end
	for _, a in { "WorldMenuOpen", "Cutscene", "StageIntro", "Intro", "TitleOrbit", "PopOpen", "MenuOpen" } do
		if me:GetAttribute(a) then return false end
	end
	local ride = me:GetAttribute("Ride")
	return not (typeof(ride) == "string" and OFF_RIDES[ride])
end

---------------------------------------------------------------- the tail spin
local spinAt = -math.huge
local function spin()
	local now = os.clock()
	if now - spinAt < C.SpinGap then return end
	spinAt = now
	me:SetAttribute("SpinUntil", now + C.SpinTime)
	Sfx.cue("whoosh", 1.5, 0.6)
end
spinAction.Pressed:Connect(spin)
clickAction.Pressed:Connect(function() if UserInputService.PreferredInput ~= Enum.PreferredInput.Touch then spin() end end)

---------------------------------------------------------------- the Bananarang
type Rang = { m: Model, p: Vector3, target: Instance?, aim: Vector3, back: boolean, t: number }
local rang: Rang? = nil

-- where a tagged thing is right now (a popped enemy is hidden, and is nowhere)
local function whereIs(m: Instance): Vector3?
	if m:HasTag("Chomper") then -- only while it is in the air: it waits at the bottom of the world
		local fish = m:FindFirstChildWhichIsA("Model")
		return if fish and fish:GetPivot().Y > -500 then fish:GetPivot().Position else nil
	end
	local p = if m:IsA("BasePart") then m else m:FindFirstChildWhichIsA("BasePart", true)
	return if p and p.LocalTransparencyModifier < 1 then p.Position else nil
end
-- the enemy or switch nearest the middle of the picture, if one is close enough to it
local function pick(from: Vector3): Instance?
	local look = workspace.CurrentCamera.CFrame.LookVector
	local best, score = nil, math.cos(math.rad(C.RangAngle))
	for _, tag in { "Baddie", "RangSwitch", "Chomper" } do
		for _, m in CollectionService:GetTagged(tag) do
			local at = whereIs(m)
			local d = at and at - from
			if d and d.Magnitude < C.RangRange and d.Magnitude > 0.5 and d.Unit:Dot(look) > score then best, score = m, d.Unit:Dot(look) end
		end
	end
	return best
end
do -- checked once: 35 degrees off the middle is out, 10 is in
	local edge = math.cos(math.rad(C.RangAngle))
	assert(Vector3.new(math.sin(math.rad(10)), 0, -math.cos(math.rad(10))):Dot(-Vector3.zAxis) > edge and Vector3.new(math.sin(math.rad(50)), 0, -math.cos(math.rad(50))):Dot(-Vector3.zAxis) < edge, "RangAngle")
end

local function throw()
	local char = me.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local src = ReplicatedStorage.Assets:FindFirstChild("Bananarang")
	if rang or not root or not src then return end
	if not hasRang() then
		Sfx.cue("nope")
		Juice.CalloutFired:Fire("THROW WHAT? LOOK UNDER THE BED", Color3.fromHex("FFD43F"))
		return
	end
	local m = src:Clone() :: Model
	for _, d in m:GetDescendants() do if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false end end
	m.Name, m.Parent = "Bananarang", workspace
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment") -- a gold line behind it: you can follow it with your eyes
	a0.Position, a1.Position = Vector3.new(0, 0, 2.4), Vector3.new(0, 0, 0.6)
	local skin = m:FindFirstChildWhichIsA("BasePart", true) :: BasePart
	a0.Parent, a1.Parent = skin, skin
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Range, lamp.Brightness, lamp.Shadows, lamp.Parent = Color3.fromHex("FFD86B"), 12, 1.6, false, skin
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1, trail.Lifetime, trail.LightEmission = a0, a1, 0.22, 0.6
	trail.Color, trail.Transparency, trail.Parent = ColorSequence.new(Color3.fromHex("FFE27A")), NumberSequence.new(0.35, 1), skin
	local from = root.Position + Vector3.yAxis * 1.5
	local look = workspace.CurrentCamera.CFrame.LookVector
	rang = { m = m, p = from, target = pick(from), aim = from + look * C.RangThrow, back = false, t = 0 }
	Sfx.cue("jump", 1.65)
end
throwAction.Pressed:Connect(throw)

local function land(target: Instance, at: Vector3)
	if not target:HasTag("RangSwitch") then
		target:SetAttribute("StunUntil", workspace:GetServerTimeNow() + C.StunTime)
		remote:FireServer("stun")
		Sfx.cueAt("pot", at, 1.5)
		Juice.CalloutFired:Fire("DIZZY!", Color3.fromHex("FFD43F"))
	else
		target:SetAttribute("RangHit", workspace:GetServerTimeNow())
		Sfx.cueAt("key", at, 1.2)
	end
end

RunService.PreRender:Connect(function(dt: number)
	local on = fighting()
	if context.Enabled ~= on then context.Enabled = on end
	throwButton.Visible = hasRang()
	touchGui.Enabled = on and UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local r = rang
	if not r then return end
	local char = me.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	r.t += dt
	if not root or r.t > 4 then -- you are gone, or it is lost: no Bananarang hangs in the sky
		r.m:Destroy()
		rang = nil
		return
	end
	local goal = r.aim
	if r.back then
		goal = root.Position + Vector3.yAxis
	elseif r.target then
		local at = whereIs(r.target)
		if at then goal = at else r.target, r.back = nil, true end -- it popped on the way there
	end
	local d = goal - r.p
	local step = C.RangSpeed * dt
	if d.Magnitude <= step + 1.6 then
		if r.back then
			r.m:Destroy()
			rang = nil
			Sfx.cue("mini", 1.2, 0.7)
			return
		end
		if r.target then land(r.target, goal) end
		r.back = true
	else
		r.p += d.Unit * step
	end
	r.m:PivotTo(CFrame.new(r.p) * CFrame.Angles(math.rad(14), 0, math.rad(10)) * CFrame.Angles(0, r.t * 26, 0)) -- flat, like a thrown plate
end)
