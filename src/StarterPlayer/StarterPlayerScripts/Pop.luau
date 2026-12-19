--!strict
-- Shared pieces for the newer screens (skins, free stuff, finder, intro): the menus' own look (dark glass, cream Fredoka, gold for
-- bananas, UIStyle buttons) plus the motion: cards bounce in, numbers roll, things that want you give a little shake.
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Icons = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Icons"))
local Sfx = require(script.Parent:WaitForChild("Sfx")) :: any
local UI = require(script.Parent:WaitForChild("UIStyle"))

local hex = Color3.fromHex
local Pop = {
	GLASS = hex("1B1E28"), CARD = hex("252A36"), EDGE = hex("3C4356"), WHITE = Color3.new(1, 1, 1), CREAM = hex("FFF7E6"), SUB = hex("B8C0D4"), GOLD = hex("FFD43F"), AQUA = hex("5BF2DA"),
	MINT = hex("5EF2A8"), CORAL = hex("FF7A70"), PINK = hex("FF86B2"), VIOLET = hex("A5B8FF"), FONT = Enum.Font.FredokaOne, Icons = Icons,
}
Pop.RARITY = { Common = hex("B8C0D4"), Rare = hex("6FB8FF"), Epic = hex("C79BFF"), Legendary = hex("FFD43F"), Mythic = hex("FF86B2") } :: { [string]: Color3 }
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

function Pop.new(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class) :: any
	if o:IsA("GuiObject") then o.BorderSizePixel = 0 end
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local new = Pop.new

function Pop.round(o: Instance, r: number?): any return new("UICorner", { CornerRadius = UDim.new(0, r or 14) }, o) end
function Pop.edge(o: Instance, color: Color3?, w: number?, alpha: number?): any
	return new("UIStroke", { Thickness = w or 1.5, Color = color or Pop.EDGE, Transparency = alpha or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end
-- the frosted dark glass every menu panel is cut from
function Pop.glass(o: GuiObject, r: number, alpha: number?)
	o.BackgroundColor3, o.BackgroundTransparency = Pop.GLASS, alpha or 0.14
	Pop.round(o, r)
	Pop.edge(o, Pop.WHITE, 1.4, 0.56)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(hex("3A3F50"), hex("14161E")) }, o)
end
function Pop.tween(o: Instance, t: number, goal: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Back, dir or Enum.EasingDirection.Out), goal)
	tw:Play()
	return tw
end

function Pop.screen(name: string, order: number): ScreenGui
	return new("ScreenGui", { Name = name, ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = order, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
end
function Pop.icon(parent: Instance, name: string, size: UDim2, props: { [string]: any }?): ImageLabel
	local i = new("ImageLabel", { Name = name, BackgroundTransparency = 1, Image = Icons[name] or "", Size = size, ScaleType = Enum.ScaleType.Fit }, parent)
	if props then for k, v in props do i[k] = v end end
	return i
end
-- loud = the dark rim that lets type stand on the open world
function Pop.text(parent: Instance, str: string, size: number, props: { [string]: any }?, loud: boolean?): TextLabel
	local l = new("TextLabel", { BackgroundTransparency = 1, Text = str, TextSize = size, Font = Pop.FONT, TextColor3 = Pop.CREAM, Size = UDim2.new(1, 0, 0, size + 6) }, parent)
	if props then for k, v in props do l[k] = v end end
	if loud then new("UIStroke", { Color = hex("101218"), Thickness = math.clamp(size / 16, 1.4, 5), Transparency = 0.2, LineJoinMode = Enum.LineJoinMode.Round }, l) end
	return l
end

-- The menus' chunky button (UIStyle). o: text, icon, style ("primary" | "secondary" | "success"), size (UDim2), textSize, onClick, props.
function Pop.button(parent: Instance, o: { [string]: any }): TextButton
	local b = new("TextButton", { Name = o.name or o.text or "Button", Text = o.text or "", TextSize = o.textSize or 18, AutoButtonColor = false, Size = o.size or UDim2.fromOffset(160, 44) }, parent)
	if o.props then for k, v in o.props do b[k] = v end end
	Pop.round(b, 12)
	UI.paint(b, o.style or "primary")
	UI.feel(b)
	b.MouseEnter:Connect(function() Sfx.cue("hover") end)
	b.Activated:Connect(function()
		Sfx.cue("click")
		if o.onClick then o.onClick() end
	end)
	return b
end
Pop.paint = UI.paint

-- red counter in the corner of something; n <= 0 hides it
function Pop.badge(parent: GuiObject): (string?) -> ()
	local f = new("Frame", { Name = "Badge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -6, 0, 6), Size = UDim2.fromOffset(24, 24), BackgroundColor3 = UI.DOT, Visible = false, ZIndex = 5 }, parent)
	Pop.round(f, 12)
	Pop.edge(f, Pop.WHITE, 1.5)
	local l = Pop.text(f, "!", 16, { Size = UDim2.fromScale(1, 1), ZIndex = 6 })
	return function(s: string?)
		f.Visible = s ~= nil
		if s then l.Text = s end
	end
end

-- keeps tugging at your eye while `on()` is true: a little shake every couple of seconds
function Pop.nag(o: GuiObject, on: () -> boolean)
	task.spawn(function()
		while o.Parent do
			task.wait(2.2)
			if on() and o.Visible then
				for _, r in { 9, -8, 6, -4, 0 } do
					Pop.tween(o, 0.07, { Rotation = r }, Enum.EasingStyle.Sine)
					task.wait(0.07)
				end
			end
		end
	end)
end

-- Centred glass panel with a title, a wallet chip and an X. Returns { gui, body, wallet, open, close, toggle, isOpen, onOpen }.
local openPanel: any = nil
function Pop.panel(name: string, title: string, size: Vector2): any
	local gui = Pop.screen("Pop" .. name, 30)
	gui.Enabled = false
	local scrim = new("TextButton", { Name = "Scrim", Text = "", AutoButtonColor = false, Selectable = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("2E2450"), BackgroundTransparency = 1, Modal = true }, gui)
	local card = new("Frame", { Name = "Card", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 14), Size = UDim2.fromOffset(size.X, size.Y), Active = true }, gui)
	Pop.glass(card, 20)
	Pop.text(card, title, 24, { Position = UDim2.fromOffset(20, 8), Size = UDim2.new(1, -260, 0, 44), TextXAlignment = Enum.TextXAlignment.Left })
	new("Frame", { Name = "Divider", Position = UDim2.fromOffset(16, 58), Size = UDim2.new(1, -32, 0, 1.5), BackgroundColor3 = Pop.EDGE }, card)
	local chip = new("Frame", { Name = "Wallet", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -66, 0, 12), Size = UDim2.fromOffset(0, 36), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Pop.CARD }, card)
	Pop.round(chip, 18)
	Pop.edge(chip)
	new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, chip)
	local wallet = Pop.text(chip, "🍌 0", 18, { Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X, TextColor3 = Pop.GOLD })
	local body = new("Frame", { Name = "Body", BackgroundTransparency = 1, Position = UDim2.fromOffset(18, 70), Size = UDim2.new(1, -36, 1, -88) }, card)
	chip.Visible = false -- until somebody fills it
	wallet:GetPropertyChangedSignal("Text"):Once(function() chip.Visible = true end)
	local scale = new("UIScale", {}, card)
	local p = { gui = gui, body = body, wallet = wallet, isOpen = false, onOpen = nil :: (() -> ())? }
	local function fit(): number
		local v = workspace.CurrentCamera.ViewportSize
		return math.min(1.2, (v.X - 40) / size.X, (v.Y - 70) / size.Y)
	end
	function p.close()
		if not p.isOpen then return end
		p.isOpen = false
		if openPanel == p then openPanel = nil end
		Players.LocalPlayer:SetAttribute("PopOpen", nil)
		Sfx.cue("close")
		Pop.tween(scrim, 0.16, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
		Pop.tween(scale, 0.16, { Scale = fit() * 0.85 }, Enum.EasingStyle.Back, Enum.EasingDirection.In).Completed:Once(function() if not p.isOpen then gui.Enabled = false end end)
	end
	function p.open()
		if p.isOpen then return end
		if openPanel then openPanel.close() end
		openPanel, p.isOpen, gui.Enabled = p, true, true
		Players.LocalPlayer:SetAttribute("PopOpen", name)
		Sfx.cue("open")
		scale.Scale = fit() * 0.7
		Pop.tween(scrim, 0.2, { BackgroundTransparency = 0.5 }, Enum.EasingStyle.Quad)
		Pop.tween(scale, 0.32, { Scale = fit() })
		if p.onOpen then p.onOpen() end
	end
	function p.toggle() if p.isOpen then p.close() else p.open() end end
	Pop.button(card, { name = "Close", text = "X", style = "secondary", size = UDim2.fromOffset(44, 44), textSize = 22, onClick = p.close, props = { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8) } })
	scrim.Activated:Connect(p.close)
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function() if p.isOpen then scale.Scale = fit() end end)
	return p
end

-- confetti from a point on the screen (scale coordinates)
local party = Pop.screen("PopParty", 60)
function Pop.confetti(x: number, y: number, n: number)
	local colors = { Pop.GOLD, Pop.PINK, Pop.AQUA, Pop.MINT, Pop.VIOLET, Pop.CORAL }
	for i = 1, n do
		local s = math.random(8, 17)
		local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromOffset(s, s * 0.6), BackgroundColor3 = colors[i % #colors + 1], Rotation = math.random(0, 360) }, party)
		local a, v = math.random() * math.pi * 2, 0.16 + math.random() * 0.34
		local t = 0.9 + math.random() * 0.7
		Pop.tween(f, t * 0.4, { Position = UDim2.fromScale(x + math.cos(a) * v * 0.7, y + math.sin(a) * v - 0.1) }, Enum.EasingStyle.Quad)
		task.delay(t * 0.4, function()
			local q = f.Position
			Pop.tween(f, t * 0.8, { Position = UDim2.fromScale(q.X.Scale + (math.random() - 0.5) * 0.06, q.Y.Scale + 0.75), Rotation = f.Rotation + 400, BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Once(function() f:Destroy() end)
		end)
	end
end

-- Screen wipe: the start menu's cream circle closes over everything, `mid` runs while it is shut, it opens again.
local wipeGui = Pop.screen("PopWipe", 90)
wipeGui.Enabled = false
local disc = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Pop.CREAM }, wipeGui)
Pop.round(disc, 10000)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(hex("DEFAFF"), hex("FFF3E3")) }, disc)
function Pop.wipe(mid: () -> ())
	local r = workspace.CurrentCamera.ViewportSize.Magnitude * 1.12
	wipeGui.Enabled, disc.Size = true, UDim2.fromOffset(1, 1)
	Sfx.cue("whoosh")
	Pop.tween(disc, 0.36, { Size = UDim2.fromOffset(r, r) }, Enum.EasingStyle.Quart)
	task.wait(0.38)
	mid()
	task.wait(0.3)
	Pop.tween(disc, 0.4, { Size = UDim2.fromOffset(1, 1) }, Enum.EasingStyle.Quart)
	task.wait(0.42)
	wipeGui.Enabled = false
end

-- Iris: the picture closes to a circle round a spot (a world position you give), `mid` runs in the dark, it opens on the next one.
local irisGui = Pop.screen("PopIris", 88)
irisGui.Enabled = false
local hole = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1 }, irisGui)
Pop.round(hole, 10000)
local rim = new("UIStroke", { Color = hex("12141C"), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, hole)
local irising = false
function Pop.iris(from: () -> Vector3, mid: () -> (() -> Vector3)?, quick: number?)
	if irising then mid() return end
	irising = true
	local k = quick or 1
	local function run(spot: () -> Vector3, t: number, shut: boolean)
		local t0 = os.clock()
		while true do
			local u = math.clamp((os.clock() - t0) / t, 0, 1)
			local v = workspace.CurrentCamera.ViewportSize
			local q = workspace.CurrentCamera:WorldToViewportPoint(spot())
			local at = if q.Z > 0 then Vector2.new(math.clamp(q.X, 0, v.X), math.clamp(q.Y, 0, v.Y)) else v / 2
			local open = if shut then 1 - u * u else u * u * (3 - 2 * u)
			rim.Thickness = v.Magnitude * 1.2
			hole.Position, hole.Size = UDim2.fromOffset(at.X, at.Y), UDim2.fromOffset(v.Magnitude * 1.5 * open, v.Magnitude * 1.5 * open)
			irisGui.Enabled = true
			if u >= 1 then return end
			RunService.RenderStepped:Wait()
		end
	end
	run(from, 0.3 * k, true)
	local ok, to = pcall(mid)
	if not ok then warn("[Pop.iris]", to) end
	task.wait(0.06)
	run(if ok and to then to :: any else from, 0.36 * k, false)
	irisGui.Enabled, irising = false, false
end

-- a character in a frame (shop, unlocks). spin = degrees a second.
-- mode = a BodyPose mode: he does it, live, with a bunch over his head
function Pop.figure(parent: GuiObject, skinId: string, spin: number?, mode: string?): ViewportFrame
	local Skins = require(game:GetService("ReplicatedStorage").Shared.Skins)
	local v = new("ViewportFrame", { Name = "Figure", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Ambient = Color3.fromRGB(190, 185, 215), LightColor = Color3.fromRGB(255, 246, 228), LightDirection = Vector3.new(-0.5, -0.8, 0.7) }, parent)
	local rig = game:GetService("ReplicatedStorage"):WaitForChild("Assets"):WaitForChild("PeelRig"):Clone() :: Model
	rig:PivotTo(CFrame.new(0, 3, 0))
	Skins.dress(rig, skinId)
	for _, d in rig:GetDescendants() do
		if d:IsA("ParticleEmitter") or not mode and (d:IsA("Motor6D") or d:IsA("Weld")) then d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = not mode or d.Name == "HumanoidRootPart"
			if d.Name == "Lids" then d.Transparency = 1 end
		end
	end
	rig.Parent = if mode then new("WorldModel", {}, v) else v
	local body, prize: Model? = nil :: any, nil
	if mode then
		body = require(script.Parent:WaitForChild("BodyPose") :: ModuleScript) :: any
		body = { f = body, rig = body.rig(rig) }
		local p = game:GetService("ReplicatedStorage").Assets:WaitForChild("Bunch"):Clone() :: Model
		p:ScaleTo(p:GetScale() * 0.5)
		for _, d in p:GetDescendants() do if d:IsA("BasePart") then d.Anchored = true end end
		p.Parent, prize = v, p
	end
	local cam = new("Camera", { FieldOfView = 26 }, v)
	v.CurrentCamera = cam
	local t0 = math.random() * 6
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function(dt: number)
		if not v:IsDescendantOf(game) then
			conn:Disconnect()
			return
		end
		if body and body.rig then
			local host = v:FindFirstAncestorOfClass("ScreenGui")
			if host and not host.Enabled then return end
			body.f.apply(body.rig, mode, { t = os.clock() + t0, still = 1 }, math.min(dt, 0.05));
			(prize :: Model):PivotTo(CFrame.new(0, 6.9, 0) * CFrame.Angles(0, os.clock() * 2 + t0, 0))
			cam.CFrame = CFrame.lookAt(Vector3.new(3.4, 4.4, -18.5), Vector3.new(0, 3.9, 0))
			return
		end
		local a = if spin then math.rad((os.clock() + t0) * spin) else 0.42 * math.sin(os.clock() * 0.8 + t0)
		cam.CFrame = CFrame.lookAt(Vector3.new(math.sin(a) * 14.2, 3.4, -math.cos(a) * 14.2), Vector3.new(0, 2.9, 0))
	end)
	return v
end

return Pop
