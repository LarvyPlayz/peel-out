--!strict
-- PEEL OUT menus (docs/ship/contracts.md): a compact top-left bar (PLAY / QUESTS / SHOP / SETTINGS), one panel at a
-- time. The bar hides during a timed run (speed is sacred). Settings apply live: Config.Camera (Juice reads it every
-- frame) and LocalPlayer attributes SetMusicVolume / SetSfxVolume / SetReducedMotion / SetGhost.
-- Servers: MenuService (MenuState, GoToCourse, SaveSettings), EconomyService (EconomyState, ClaimDaily, ClaimQuest),
-- ShopService (ShopState, ShopBuy, ShopEquip). Remotes may appear after this script starts, so hooks wait for them.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local Config = require(ReplicatedStorage.Shared.Config)
local Juice = require(script.Parent:WaitForChild("Juice")) :: any
local Sfx = require(script.Parent:WaitForChild("Sfx"))

local Menu = (Config :: any).Menu
assert(Menu, "Config.Menu missing: append docs/ship/config-append-A.luau to Config.luau")
local Cam = Config.Camera :: any
local S: { [string]: { Min: number, Max: number, Step: number, Default: number? } } = Menu.Settings

local UI = require(script.Parent:WaitForChild("UIStyle"))
local PetLook = require(ReplicatedStorage.Shared:WaitForChild("PetLook")) :: any
local PET_REACH: { [string]: number } = (Config :: any).PetReach

local MINT = UI.MINT
local LAVENDER = UI.LAVENDER
local DOT = UI.DOT -- "something to claim" badge
local WHITE = UI.WHITE
local FONT = UI.FONT
-- button styles (UIStyle): one teal for every primary action
local PRIMARY, SECONDARY, SUCCESS = "primary", "secondary", "success"
local OPEN_TWEEN = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local CLOSE_TWEEN = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local ICONS: { [string]: string } = { play = "🏁", sets = "🗺️", quests = "📜", shop = "🛍️", settings = "⚙️" }
local PASS_ICON: { [string]: string } = { VIP = "💎", DoubleBananas = "🍌", PetSlots = "🐾", Drip = "😎", King = "👑", PartySmash = "🎉", Radio = "📻" }
local RADIO = { "GiantRoom", "VinewildCanopy", "TidepeelIsles", "StarlightPipeway", "BigPeel" } -- stages with a track of their own
local MEDALS = { "Bronze", "Silver", "Gold", "Rainbow" }
local MEDAL_ICON: { [string]: string } = { Bronze = "🥉", Silver = "🥈", Gold = "🥇", Rainbow = "🌈" }

---------------------------------------------------------------- remotes

local function onRemote(name: string, fn: (any) -> ())
	local r = remotes:FindFirstChild(name)
	if r and r:IsA("RemoteEvent") then
		r.OnClientEvent:Connect(fn)
		return
	end
	local conn: RBXScriptConnection? = nil
	conn = remotes.ChildAdded:Connect(function(c)
		if c.Name == name and c:IsA("RemoteEvent") then
			if conn then
				conn:Disconnect()
			end
			c.OnClientEvent:Connect(fn)
		end
	end)
end

local function fire(name: string, ...: any)
	local r = remotes:FindFirstChild(name)
	if r and r:IsA("RemoteEvent") then
		r:FireServer(...)
	end
end

---------------------------------------------------------------- UI helpers

local order = 0 -- every GuiObject gets the next LayoutOrder, so UIListLayouts keep creation order
local function new(class: string, props: { [string]: any }, parent: Instance?): any
	local o: any = Instance.new(class :: any)
	if o:IsA("GuiObject") then
		order += 1
		o.LayoutOrder = order
	end
	for k, v in props do
		o[k] = v
	end
	if parent then
		o.Parent = parent
	end
	return o
end

local function round(o: Instance, radius: number?)
	UI.corner(o, radius)
end

local GLASS_DARK = Color3.fromHex("1B1E28")
local GLASS_CARD = Color3.fromHex("252A36")
local GLASS_BORDER = Color3.fromHex("3C4356")
local GLASS_TOP = Color3.fromHex("3A3F50")
local GLASS_BOT = Color3.fromHex("14161E")
local GLASS_TEXT = Color3.fromHex("FFF7E6")
local GLASS_SUB = Color3.fromHex("B8C0D4")
local GLASS_GOLD = Color3.fromHex("FFD43F")
local GLASS_AQUA = Color3.fromHex("5BF2DA")

local function outline(o: Instance)
	UI.stroke(o, GLASS_BORDER, 1.5)
end

local function text(parent: Instance, str: string, size: number, props: { [string]: any }?): TextLabel
	local l = new("TextLabel", {
		BackgroundTransparency = 1,
		Font = FONT,
		Text = str,
		TextSize = size,
		TextColor3 = GLASS_TEXT,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, 0, 0, size + 8),
	}, parent)
	for k, v in (props or {}) :: { [string]: any } do
		(l :: any)[k] = v
	end
	return l
end

-- Banana amount: warm gold with a subtle dark outline so it pops on obsidian glass.
local function bananas(parent: Instance, n: number, size: number, props: { [string]: any }?): TextLabel
	local l = text(parent, "🍌 " .. tostring(n), size, props)
	l.TextColor3 = GLASS_GOLD
	new("UIStroke", { Color = Color3.fromHex("101218"), Thickness = 1.4, Transparency = 0.25 }, l)
	return l
end

-- A button with no onClick is a status tag (not selectable, no lip). Height 44 = minimum touch target.
-- style: PRIMARY (teal) / SECONDARY (lavender) / SUCCESS (mint).
local function button(parent: Instance, label: string, style: string, width: number, onClick: (() -> ())?): TextButton
	local b = new("TextButton", {
		Text = label,
		Font = FONT,
		TextSize = 18,
		Size = UDim2.fromOffset(width, 44),
		AutoButtonColor = false,
		Selectable = onClick ~= nil,
		Active = onClick ~= nil,
	}, parent)
	round(b)
	UI.paint(b, style)
	if onClick then
		UI.feel(b)
		b.Activated:Connect(function()
			Sfx.cue("click")
			onClick()
		end)
	else
		local g = b:FindFirstChildOfClass("UIGradient")
		if g then
			g:Destroy() -- flat face = clearly not pressable
		end
		b.BackgroundColor3 = if style == SUCCESS then MINT else UI.LAVENDER_SOFT
		local p = b:FindFirstChildOfClass("UIPadding")
		if p then
			p.PaddingBottom = UDim.new()
		end
	end
	return b
end

local function rightButton(f: Instance, label: string, style: string, onClick: (() -> ())?): TextButton
	local b = button(f, label, style, 112, onClick)
	b.AnchorPoint = Vector2.new(1, 0.5)
	b.Position = UDim2.new(1, -10, 0.5, 0)
	return b
end

local function card(parent: Instance, height: number): Frame
	local f = new("Frame", { BackgroundColor3 = GLASS_CARD, Size = UDim2.new(1, -8, 0, height) }, parent)
	round(f, 14)
	outline(f)
	return f
end

-- 52 px preview tile on a card's left edge; fill(tile) draws the item.
local ICON = 52
local function tile(f: Instance, color: Color3?): Frame
	local t = new("Frame", {
		Name = "Preview",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 8, 0.5, 0),
		Size = UDim2.fromOffset(ICON, ICON),
		BackgroundColor3 = color or Color3.fromHex("2E3444"),
		ClipsDescendants = true,
	}, f)
	round(t, 12)
	outline(t)
	return t
end

local function emojiTile(f: Instance, emoji: string): Frame
	local t = tile(f)
	text(t, emoji, 28, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center })
	return t
end

-- Trail preview: the trail colour as a fading streak across a lantern-hour sky tile.
local function trailTile(f: Instance, color: Color3): Frame
	local t = tile(f, WHITE)
	new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.fromHex("6A5AB8"), Color3.fromHex("3F4FC0")),
	}, t)
	local streak = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.45, 0.55),
		Size = UDim2.new(1.1, 0, 0, 12),
		Rotation = -24,
		BackgroundColor3 = color,
	}, t)
	round(streak, 6)
	new("UIGradient", { Transparency = NumberSequence.new(1, 0) }, streak)
	local head = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.78, 0.34),
		Size = UDim2.fromOffset(14, 14),
		BackgroundColor3 = color,
	}, t)
	round(head, 7)
	new("UIStroke", { Color = WHITE, Thickness = 1.5, Transparency = 0.3 }, head)
	return t
end

-- Pet preview: the real pet model (PetLook) in a small viewport, facing the camera like the hatch reveal.
local function petTile(f: Instance, kind: string, rarity: string?): Frame
	local t = tile(f)
	local vp = new("ViewportFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(200, 190, 210),
		LightColor = WHITE,
		LightDirection = Vector3.new(-1, -1, 1),
	}, t)
	local cam = new("Camera", { FieldOfView = 40, CFrame = CFrame.lookAt(Vector3.new(0, 0.9, -4.2), Vector3.new(0, 0.45, 0)) }, vp)
	vp.CurrentCamera = cam
	local ok, model = pcall(PetLook.build, kind, rarity)
	if ok and model then
		model:PivotTo(CFrame.Angles(0, -0.45, 0))
		model.Parent = vp
	end
	return t
end

-- Card with a title + optional sub line on the left; room for a right-side button. icon(card) adds a preview tile.
local function row(parent: Instance, title: string, sub: string?, height: number?, icon: ((Frame) -> ())?): Frame
	local f = card(parent, height or 68)
	local x = if icon then ICON + 18 else 12
	if icon then
		icon(f)
	end
	text(f, title, 19, { Position = UDim2.fromOffset(x, 8), Size = UDim2.new(1, -(x + 132), 0, 24) })
	if sub then
		text(f, sub, 14, {
			Position = UDim2.fromOffset(x, 34),
			Size = UDim2.new(1, -(x + 132), 0, 28),
			TextColor3 = GLASS_SUB,
		})
	end
	return f
end

local function section(parent: Instance, title: string)
	text(parent, title, 17, {
		Size = UDim2.new(1, 0, 0, 30),
		TextYAlignment = Enum.TextYAlignment.Bottom,
		TextColor3 = GLASS_SUB,
	})
end

local function fmt(ms: number): string
	return string.format("%d:%02d.%03d", ms // 60000, (ms // 1000) % 60, ms % 1000)
end

local function typing(): boolean
	return UserInputService:GetFocusedTextBox() ~= nil
end

local function gamepad(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
end

---------------------------------------------------------------- settings (applied live, saved debounced)

local original: { [string]: number } = {}
for k in Menu.ReducedMotion do
	original[k] = Cam[k]
end
local settings: { [string]: number } = {}
for k, r in S do
	settings[k] = r.Default or 0
end
settings.fov = Cam.BaseFOV
settings.firstPerson = if Cam.DefaultFirstPerson then 1 else 0
local loaded = false -- true once MenuState brought the saved settings (nothing is saved before that)

local function snap(key: string, v: number): number
	local r = S[key]
	v = math.clamp(v, r.Min, r.Max)
	return math.clamp(math.floor((v - r.Min) / r.Step + 0.5) * r.Step + r.Min, r.Min, r.Max)
end

local function apply()
	Cam.BaseFOV = settings.fov
	local reduced = settings.reducedMotion == 1
	for k, v in Menu.ReducedMotion do
		Cam[k] = if reduced then v else original[k]
	end
	player:SetAttribute("SetMusicVolume", settings.music)
	player:SetAttribute("SetSfxVolume", settings.sfx)
	player:SetAttribute("SetReducedMotion", reduced)
	player:SetAttribute("SetGhost", settings.ghost == 1)
	-- Juice owns the camera mode (V / CAM toggle); flip it only when it differs from the preference
	if (settings.firstPerson == 1) ~= Juice.isFirstPerson() then
		Juice.toggleCameraMode()
	end
end

local saveToken = 0
local function scheduleSave()
	if not loaded then
		return
	end
	saveToken += 1
	local mine = saveToken
	task.delay(Menu.SaveDebounce, function()
		if mine == saveToken then
			fire("SaveSettings", settings)
		end
	end)
end

local function setSetting(key: string, v: number)
	v = snap(key, v)
	if settings[key] ~= v then
		settings[key] = v
		apply()
		scheduleSave()
	end
end

apply()

---------------------------------------------------------------- screen: bar + panel

local playerGui = player:WaitForChild("PlayerGui")

-- Menu bar lives in Roblox's top-bar row (TopbarSafeInsets).
-- Lobby Free Roam: compact frosted-glass pill bar (WORLD MAP | SHOP | QUESTS | gear).
-- During courses / runs: full bar hides and collapses into ONE sleek compact top-left hamburger pill + drawer.
local function styleGlassPill(f: GuiObject, radius: number)
	f.BackgroundColor3 = GLASS_DARK
	f.BackgroundTransparency = 0.24
	f.BorderSizePixel = 0
	round(f, radius)
	local st = f:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Color = WHITE
	st.Thickness = 1.4
	st.Transparency = 0.56
	st.Parent = f
	local g = f:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(GLASS_TOP, GLASS_BOT)
	g.Parent = f
end

local barGui = new("ScreenGui", {
	Name = "PeelMenuBar",
	ResetOnSpawn = false,
	ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets,
	ZIndexBehavior = Enum.ZIndexBehavior.Global,
	DisplayOrder = 8,
}, playerGui)
local bar = new("Frame", {
	Name = "Bar",
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 4, 0.5, 0),
	Size = UDim2.fromOffset(0, 38),
	AutomaticSize = Enum.AutomaticSize.X,
}, barGui)
styleGlassPill(bar, 19)
local barRow = new("Frame", {
	BackgroundTransparency = 1,
	Size = UDim2.fromScale(0, 1),
	AutomaticSize = Enum.AutomaticSize.X,
}, bar)
new("UIPadding", {
	PaddingLeft = UDim.new(0, 6),
	PaddingRight = UDim.new(0, 6),
	PaddingTop = UDim.new(0, 3),
	PaddingBottom = UDim.new(0, 3),
}, barRow)
new("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	Padding = UDim.new(0, 2),
	SortOrder = Enum.SortOrder.LayoutOrder,
	VerticalAlignment = Enum.VerticalAlignment.Center,
}, barRow)
do -- a small phone: the whole row shrinks a little before it runs under Roblox's own buttons
	local barScale = new("UIScale", {}, bar)
	local function fit()
		local wide = barRow.AbsoluteSize.X / barScale.Scale
		local s = if wide > 0 then math.clamp((barGui.AbsoluteSize.X - 8) / wide, 0.7, 1) else 1
		if math.abs(s - barScale.Scale) > 0.01 then
			barScale.Scale = s
		end
	end
	barGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	barRow:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
end

-- Unified in-course compact hamburger pill + slide-down drawer (replaces full nav bar + duplicate HUB button).
local drawerGui = new("ScreenGui", {
	Name = "PeelCourseDrawer",
	ResetOnSpawn = false,
	ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets,
	ZIndexBehavior = Enum.ZIndexBehavior.Global,
	DisplayOrder = 8,
	Enabled = false,
}, playerGui)
local drawerCatch = new("TextButton", {
	Name = "Catch",
	Size = UDim2.fromScale(4, 20),
	Position = UDim2.fromOffset(-60, -60),
	BackgroundTransparency = 1,
	Text = "",
	Selectable = false,
	Visible = false,
	ZIndex = 1,
}, drawerGui)
local hamburger = new("TextButton", {
	Name = "MenuToggle",
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 4, 0.5, 0),
	Size = UDim2.fromOffset(42, 38),
	Text = "",
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	AutoButtonColor = false,
	ZIndex = 5,
}, drawerGui)
local hamburgerBack = new("Frame", {
	Name = "Backing",
	Size = UDim2.fromScale(1, 1),
	ZIndex = 5,
}, hamburger)
styleGlassPill(hamburgerBack, 19)
for i, dy in { -5.5, 0, 5.5 } do
	local barLine = new("Frame", {
		Name = "Bar" .. i,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, dy),
		Size = UDim2.fromOffset(18, 2.5),
		BackgroundColor3 = GLASS_TEXT,
		BorderSizePixel = 0,
		ZIndex = 6,
	}, hamburger)
	round(barLine, 2)
end
local hamburgerDot = new("Frame", {
	Name = "Badge",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(1, -5, 0, 5),
	Size = UDim2.fromOffset(10, 10),
	BackgroundColor3 = DOT,
	Visible = false,
	ZIndex = 7,
}, hamburger)
round(hamburgerDot, 5)
new("UIStroke", { Color = WHITE, Thickness = 1.5 }, hamburgerDot)
local drawer = new("Frame", {
	Name = "Drawer",
	Position = UDim2.new(0, 4, 1, 6),
	Size = UDim2.fromOffset(204, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	Visible = false,
	ZIndex = 5,
}, drawerGui)
styleGlassPill(drawer, 16)
new("UIPadding", {
	PaddingLeft = UDim.new(0, 8),
	PaddingRight = UDim.new(0, 8),
	PaddingTop = UDim.new(0, 8),
	PaddingBottom = UDim.new(0, 8),
}, drawer)
new("UIListLayout", {
	FillDirection = Enum.FillDirection.Vertical,
	Padding = UDim.new(0, 4),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, drawer)

-- Full-screen dim behind an open panel (ScreenInsets None = covers the notch and top bar too); tap it to close.
local scrimGui = new("ScreenGui", {
	Name = "PeelMenuScrim",
	ResetOnSpawn = false,
	ScreenInsets = Enum.ScreenInsets.None,
	DisplayOrder = 6,
	Enabled = false,
}, playerGui)
local scrim = new("TextButton", {
	Name = "Scrim",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromHex("2E2450"),
	BackgroundTransparency = 1,
	AutoButtonColor = false,
	Selectable = false,
	Modal = true, -- frees the first-person LockCenter mouse while a panel is open, so PC players can click it
	Text = "",
}, scrimGui)

-- Panels stay inside the device + core-UI safe area; UIScale grows them on big screens.
local gui = new("ScreenGui", {
	Name = "PeelMenu",
	ResetOnSpawn = false,
	ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	ZIndexBehavior = Enum.ZIndexBehavior.Global,
	DisplayOrder = 7,
}, playerGui)

local panel = new("Frame", {
	Name = "Panel",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(0.94, 0, 0.94, -6),
	Visible = false,
}, gui)
styleGlassPill(panel, 20)
panel.BackgroundTransparency = 0.14
new("UISizeConstraint", { MaxSize = Vector2.new(720, 520) }, panel)
local panelScale = new("UIScale", {}, panel)
local function fitScale(): number
	local s = gui.AbsoluteSize
	return math.clamp(math.min(s.X / 820, s.Y / 580), 1, 1.35)
end
local title = text(panel, "", 24, {
	Position = UDim2.fromOffset(18, 8),
	Size = UDim2.new(1, -220, 0, 44),
	TextYAlignment = Enum.TextYAlignment.Center,
	TextColor3 = GLASS_TEXT,
})
-- wallet chip in the header (the HUD is hidden while a panel is open)
local walletChip = new("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -62, 0, 12),
	Size = UDim2.fromOffset(0, 36),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundColor3 = GLASS_CARD,
}, panel)
round(walletChip, 18)
outline(walletChip)
new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, walletChip)
local walletLabel = text(walletChip, "🍌 0", 18, {
	Size = UDim2.fromScale(0, 1),
	AutomaticSize = Enum.AutomaticSize.X,
	TextWrapped = false,
	TextColor3 = GLASS_GOLD,
})
new("UIStroke", { Color = Color3.fromHex("101218"), Thickness = 1.4, Transparency = 0.25 }, walletLabel)
new("Frame", {
	Name = "Divider",
	Position = UDim2.fromOffset(16, 58),
	Size = UDim2.new(1, -32, 0, 1.5),
	BackgroundColor3 = GLASS_BORDER,
	BorderSizePixel = 0,
}, panel)
local body = new("ScrollingFrame", {
	Position = UDim2.fromOffset(12, 66),
	Size = UDim2.new(1, -24, 1, -76),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollingDirection = Enum.ScrollingDirection.Y,
	ScrollBarThickness = 6,
	ScrollBarImageColor3 = GLASS_BORDER,
	Selectable = false,
}, panel)

local current: string? = nil
local lastPanel = "play"
local renderers: { [string]: (Instance) -> () } = {}
local TITLES: { [string]: string } = { play = "PLAY", sets = "SETS", quests = "QUESTS", shop = "SHOP", settings = "SETTINGS" }
local tabs: { [string]: TextButton } = {}

local function paintTabs()
	for key, b in tabs do
		if key == current then
			b.BackgroundTransparency = 0.2
			b.BackgroundColor3 = GLASS_AQUA
			b.TextColor3 = Color3.fromHex("10242A")
		else
			b.BackgroundTransparency = 1
			b.TextColor3 = GLASS_TEXT
		end
	end
end

local function selectables(): { GuiObject }
	local out = {}
	for _, d in body:GetDescendants() do
		if d:IsA("GuiButton") and d.Selectable then
			table.insert(out, d)
		end
	end
	return out
end

local close: () -> ()
local closeBtn = button(panel, "X", SECONDARY, 44, function() -- Fredoka One has no x glyph (rendered 7 px wide)
	close()
end)
closeBtn.TextSize = 22
closeBtn.AnchorPoint = Vector2.new(1, 0)
closeBtn.Position = UDim2.new(1, -10, 0, 8)
scrim.Activated:Connect(function()
	close()
end)

local function render()
	local name = current
	if not name then
		return
	end
	-- keep gamepad selection on the same slot across a re-render (claims re-send state)
	local sel = GuiService.SelectedObject
	local slot = sel and table.find(selectables(), sel)
	for _, c in body:GetChildren() do
		c:Destroy()
	end
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, body)
	new("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 4) }, body)
	renderers[name](body)
	if slot then
		local list = selectables()
		GuiService.SelectedObject = list[math.min(slot, #list)] or closeBtn
	end
end

-- While a panel is open: ButtonB closes, and the gamepad keys Movement binds (B slide, X grab, D-pad up reset,
-- A jump) are sunk so menu navigation never moves the character. GUI selection itself is not an InputAction.
local openContext = new("InputContext", { Name = "PeelMenuOpen", Priority = 10000, Sink = true, Enabled = false }, script)
local closeAction = new("InputAction", { Name = "CloseMenu" }, openContext)
new("InputBinding", { KeyCode = Enum.KeyCode.ButtonB }, closeAction)
local blockAction = new("InputAction", { Name = "Blocked" }, openContext)
for _, k in { Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonX, Enum.KeyCode.DPadUp } do
	new("InputBinding", { KeyCode = k }, blockAction)
end

-- The HUD (timer, wallet, XP) hides while a panel is open so nothing shows through; the header carries the wallet.
local function setHud(on: boolean)
	local hud = playerGui:FindFirstChild("HUD")
	if hud and hud:IsA("ScreenGui") then
		hud.Enabled = on
	end
end

local visualToken = 0
local function open(name: string)
	local wasOpen = current ~= nil
	current = name
	lastPanel = name
	player:SetAttribute("MenuOpen", true)
	title.Text = ICONS[name] .. "  " .. TITLES[name]
	paintTabs()
	visualToken += 1
	panel.Visible = true
	scrimGui.Enabled = true
	setHud(false)
	openContext.Enabled = true
	local s = fitScale()
	if not wasOpen then
		panelScale.Scale = s * 0.9
		TweenService:Create(panelScale, OPEN_TWEEN, { Scale = s }):Play()
		TweenService:Create(scrim, OPEN_TWEEN, { BackgroundTransparency = 0.5 }):Play()
	else
		panelScale.Scale = s
	end
	render()
	if gamepad() then
		GuiService.SelectedObject = selectables()[1] or closeBtn
	end
end

close = function()
	local wasOpen = current ~= nil
	current = nil
	player:SetAttribute("MenuOpen", nil)
	paintTabs()
	openContext.Enabled = false
	setHud(true)
	local sel = GuiService.SelectedObject
	if sel and sel:IsDescendantOf(gui) then
		GuiService.SelectedObject = nil
	end
	if not wasOpen then
		return
	end
	visualToken += 1
	local mine = visualToken
	TweenService:Create(panelScale, CLOSE_TWEEN, { Scale = panelScale.Scale * 0.9 }):Play()
	TweenService:Create(scrim, CLOSE_TWEEN, { BackgroundTransparency = 1 }):Play()
	task.delay(CLOSE_TWEEN.Time, function()
		if mine == visualToken then -- a reopen during the tween keeps the panel
			panel.Visible = false
			scrimGui.Enabled = false
		end
	end)
end
closeAction.Pressed:Connect(close)

local drawerOpen = false
local function setDrawer(on: boolean)
	drawerOpen = on
	drawer.Visible = on
	drawerCatch.Visible = on
end
drawerCatch.Activated:Connect(function()
	setDrawer(false)
end)
hamburger.Activated:Connect(function()
	Sfx.cue("click")
	setDrawer(not drawerOpen)
end)

local runLive = false
local function refreshChrome()
	local worldOpen = player:GetAttribute("WorldMenuOpen") == true
	local inCourse = player:GetAttribute("InCourse") ~= nil
	local compact = inCourse or runLive
	if worldOpen or compact then
		setDrawer(false)
	end
	barGui.Enabled = not worldOpen and not compact
	bar.Visible = not worldOpen and not compact
	drawerGui.Enabled = not worldOpen and compact
end
player:GetAttributeChangedSignal("InCourse"):Connect(refreshChrome)
player:GetAttributeChangedSignal("WorldMenuOpen"):Connect(refreshChrome)

local function openWorldMap()
	setDrawer(false)
	close()
	local startScript = script.Parent:FindFirstChild("WorldMap")
	local cmd = startScript and startScript:FindFirstChild("WorldMapCommand")
	if cmd and cmd:IsA("BindableEvent") then
		cmd:Fire("open")
	end
end

local function popPanel(name: string) -- skins, free stuff: Rewards.client's own panels
	setDrawer(false)
	close()
	local r = script.Parent:FindFirstChild("Rewards")
	local cmd = r and r:FindFirstChild("PanelCommand")
	if cmd and cmd:IsA("BindableEvent") then
		cmd:Fire(name)
	end
end

local function openRace()
	setDrawer(false)
	close()
	local r = script.Parent:FindFirstChild("Race")
	local cmd = r and r:FindFirstChild("RaceCommand")
	if cmd and cmd:IsA("BindableEvent") then cmd:Fire() end
end

local function toggle(name: string?)
	if player:GetAttribute("WorldMenuOpen") then return end
	setDrawer(false)
	local target = name or lastPanel
	if current == target or (name == nil and current) then
		close()
	elseif not runLive then
		open(target)
	end
end

local function makeGlassNavButton(parent: Instance, name: string, labelText: string, width: number, onClick: () -> ()): TextButton
	local b = new("TextButton", {
		Name = name,
		Text = labelText,
		Font = FONT,
		TextSize = 14,
		TextColor3 = GLASS_TEXT,
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Size = UDim2.new(0, width, 1, 0),
		AutomaticSize = if width == 0 then Enum.AutomaticSize.X else Enum.AutomaticSize.None,
		ZIndex = 6,
	}, parent)
	round(b, 14)
	new("UIPadding", { PaddingLeft = UDim.new(0, 11), PaddingRight = UDim.new(0, 11) }, b)
	b.MouseEnter:Connect(function()
		if b.TextColor3 ~= Color3.fromHex("10242A") then
			b.BackgroundColor3 = WHITE
			b.BackgroundTransparency = 0.84
		end
	end)
	b.MouseLeave:Connect(function()
		if b.TextColor3 ~= Color3.fromHex("10242A") then
			b.BackgroundTransparency = 1
		end
	end)
	b.Activated:Connect(function()
		Sfx.cue("click")
		onClick()
	end)
	return b
end

local dot: Frame
local drawerDot: Frame
do
	-- Lobby Free Roam: clean 4-item frosted pill bar (WORLD MAP | SHOP | QUESTS | gear).
	local lobbyItems: { { key: string, label: string, fn: () -> () } } = {
		{ key = "world", label = "WORLD MAP", fn = openWorldMap },
		{ key = "shop", label = "SHOP", fn = function() toggle("shop") end },
		{ key = "quests", label = "QUESTS", fn = function() toggle("quests") end },
		{ key = "race", label = "RACE", fn = openRace },
		{ key = "skins", label = "SKINS", fn = function() popPanel("Skins") end },
		{ key = "poses", label = "POSES", fn = function() popPanel("Poses") end },
		{ key = "crates", label = "CRATES", fn = function() popPanel("Crates") end },
		{ key = "free", label = "FREE", fn = function() popPanel("Free") end },
		{ key = "settings", label = "\u{2699}", fn = function() toggle("settings") end },
	}
	for _, item in lobbyItems do
		local btn = makeGlassNavButton(barRow, item.key, item.label, 0, item.fn)
		if item.key == "settings" then
			btn.TextSize = 18
		end
		if item.key == "world" then
			btn.TextColor3 = GLASS_AQUA
		end
		tabs[item.key] = btn
		if item.key == "quests" or item.key == "skins" or item.key == "free" or item.key == "crates" then
			local d = new("Frame", {
				Name = "Badge",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(1, -3, 0, 5),
				Size = UDim2.fromOffset(10, 10),
				BackgroundColor3 = DOT,
				Visible = false,
				ZIndex = 7,
			}, btn)
			round(d, 5)
			new("UIStroke", { Color = WHITE, Thickness = 1.5 }, d)
			if item.key == "quests" then
				dot = d
			else -- Rewards.client says when there is something to take
				local attr = if item.key == "skins" then "SkinReady" elseif item.key == "crates" then "CrateReady" else "FreeReady"
				local function show()
					local on = player:GetAttribute(attr) == true
					if on and not d.Visible then -- a hop, so you look
						btn.Position = UDim2.fromOffset(0, 0)
						btn.Rotation = -8
						TweenService:Create(btn, TweenInfo.new(0.6, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Rotation = 0 }):Play()
					end
					d.Visible = on
				end
				player:GetAttributeChangedSignal(attr):Connect(show)
				show()
			end
		end
	end

	-- In-Course Drawer items (accessible via compact hamburger pill).
	local function addDrawerItem(name: string, labelText: string, accent: Color3?, onClick: () -> ()): TextButton
		local b = makeGlassNavButton(drawer, name, labelText, 188, function()
			setDrawer(false)
			onClick()
		end)
		b.Size = UDim2.new(1, 0, 0, 36)
		b.TextXAlignment = Enum.TextXAlignment.Left
		if accent then
			b.TextColor3 = accent
		end
		return b
	end
	addDrawerItem("WorldMap", "WORLD MAP", GLASS_AQUA, openWorldMap)
	addDrawerItem("ReturnPlaza", "RETURN TO PLAZA", Color3.fromHex("FFD89B"), function()
		fire("ReturnToHub")
	end)
	local dQuests = addDrawerItem("Quests", "QUESTS", nil, function() toggle("quests") end)
	drawerDot = new("Frame", {
		Name = "Badge",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(10, 10),
		BackgroundColor3 = DOT,
		Visible = false,
		ZIndex = 7,
	}, dQuests)
	round(drawerDot, 5)
	new("UIStroke", { Color = WHITE, Thickness = 1.5 }, drawerDot)
	addDrawerItem("Shop", "SHOP", nil, function() toggle("shop") end)
	addDrawerItem("Race", "RACE", nil, openRace)
	addDrawerItem("Skins", "SKINS", nil, function() popPanel("Skins") end)
	addDrawerItem("Poses", "POSES", nil, function() popPanel("Poses") end)
	addDrawerItem("Free", "FREE STUFF", nil, function() popPanel("Free") end)
	addDrawerItem("Settings", "SETTINGS", nil, function() toggle("settings") end)
end
paintTabs()
refreshChrome()

-- N (keyboard) / Select (gamepad) toggles the last panel. Escape is left to Roblox. Sink false: nothing else uses them.
-- AutoSelectGuiEnabled off: Select would otherwise also toggle Roblox's own UI-navigation mode on the same press.
GuiService.AutoSelectGuiEnabled = false
local toggleContext = new("InputContext", { Name = "PeelMenu" }, script)
local toggleAction = new("InputAction", { Name = "ToggleMenu" }, toggleContext)
for _, k in { Enum.KeyCode.N, Enum.KeyCode.ButtonSelect } do
	new("InputBinding", { KeyCode = k }, toggleAction)
end
toggleAction.Pressed:Connect(function()
	if not typing() then
		toggle(nil)
	end
end)

---------------------------------------------------------------- state from the server

local menuState: any = nil
local econ: any = nil
local shop: any = nil
local streak = 0

local function claimable(): boolean
	if not econ then
		return false
	end
	if econ.calendar and econ.calendar.canClaim then
		return true
	end
	for _, list in { econ.quests or {}, econ.weekly or {} } do
		for _, q in list do
			if q.done and not q.claimed then
				return true
			end
		end
	end
	return false
end

local function refresh(name: string)
	if current == name then
		render()
	end
end

-- SETS tab: SetsMenu.client draws its body through RenderSets (OnInvoke + attribute Ready) and sends SetsCommand
-- "refresh" (new state / drill-in) or "close" (after GoToRep).
local renderSets = new("BindableFunction", { Name = "RenderSets" }, script)
local setsCommand = new("BindableEvent", { Name = "SetsCommand" }, script)
renderers.sets = function(root)
	if renderSets:GetAttribute("Ready") == true then
		renderSets:Invoke(root)
	else
		text(root, "Loading sets...", 18)
	end
end
local menuCommand = new("BindableEvent", { Name = "MenuCommand" }, script)
menuCommand.Event:Connect(function(cmd, tab)
	if cmd == "close" then
		setDrawer(false)
		close()
	elseif cmd == "open" and type(tab) == "string" and renderers[tab] then
		setDrawer(false)
		open(tab)
	end
end)

setsCommand.Event:Connect(function(cmd)
	if cmd == "close" then
		close()
	elseif cmd == "open" then
		open("sets")
	else
		refresh("sets")
	end
end)

onRemote("MenuState", function(m)
	if type(m) ~= "table" then
		return
	end
	menuState = m
	if not loaded then
		-- saved settings win once, on join; later MenuStates (after finishes) never undo a local change
		for k, v in (if type(m.settings) == "table" then m.settings else {}) do
			if S[k] and type(v) == "number" and v == v then
				settings[k] = snap(k, v)
			end
		end
		loaded = true
		apply()
		refresh("settings")
	end
	refresh("play")
end)

onRemote("EconomyState", function(e)
	if type(e) ~= "table" then
		return
	end
	econ = e
	if type(e.bananas) == "number" then
		walletLabel.Text = "🍌 " .. tostring(e.bananas)
	end
	local hasClaim = claimable()
	dot.Visible = hasClaim
	hamburgerDot.Visible = hasClaim
	drawerDot.Visible = hasClaim
	refresh("quests")
end)

onRemote("Profile", function(p)
	if type(p) == "table" and type(p.bananas) == "number" then
		walletLabel.Text = "🍌 " .. tostring(p.bananas)
	end
	if type(p) == "table" and type(p.streakDays) == "number" then
		streak = p.streakDays
		refresh("quests")
	end
end)

onRemote("ShopState", function(s)
	if type(s) == "table" then
		shop = s
		refresh("shop")
	end
end)

-- Speed is sacred: no bar and no panel while a timed run is live.
onRemote("SpeedrunEvent", function(e)
	if type(e) ~= "table" then
		return
	end
	if e.kind == "started" then
		runLive = true
		setDrawer(false)
		close()
	elseif e.kind == "finished" or e.kind == "cancelled" then
		runLive = false
	else
		return
	end
	refreshChrome()
end)

-- V / CAM changes the camera mode outside the menu: keep the saved preference in step.
player:GetAttributeChangedSignal("FirstPerson"):Connect(function()
	local v = if player:GetAttribute("FirstPerson") == false then 0 else 1
	if v ~= settings.firstPerson then
		settings.firstPerson = v
		scheduleSave()
		refresh("settings")
	end
end)

UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
	refresh("play") -- restart hint follows the device
end)

---------------------------------------------------------------- PLAY

local function nextMedal(medal: string?, medals: { [string]: number }): (string?, number?)
	for i = (if medal then table.find(MEDALS, medal) or 0 else 0) + 1, #MEDALS do
		local ms = medals[MEDALS[i]]
		if ms then
			return MEDALS[i], ms
		end
	end
	return nil, nil
end

local function restartHint(): string
	local p = UserInputService.PreferredInput
	return if p == Enum.PreferredInput.Touch
		then "Restart: RESET button"
		elseif p == Enum.PreferredInput.Gamepad then "Restart: D-pad up"
		else "Restart: R"
end

renderers.play = function(root)
	if not menuState then
		text(root, "Loading courses...", 18)
		return
	end
	if #menuState.courses == 0 then
		text(root, "No courses open yet.", 18)
	end
	for _, c in menuState.courses do
		local f = card(root, 104)
		emojiTile(f, if type(c.medal) == "string" and MEDAL_ICON[c.medal] then MEDAL_ICON[c.medal] else "🏁")
		local x = ICON + 18
		text(f, c.name, 22, { Position = UDim2.fromOffset(x, 6), Size = UDim2.new(1, -(x + 124), 0, 28) })
		local pb = if type(c.pbMs) == "number" then "PB " .. fmt(c.pbMs) else "No time yet"
		local medal = if type(c.medal) == "string" then "   " .. (MEDAL_ICON[c.medal] or "") .. " " .. c.medal else ""
		text(f, pb .. medal, 16, { Position = UDim2.fromOffset(x, 36), Size = UDim2.new(1, -(x + 124), 0, 20) })
		local nextName, nextMs = nextMedal(c.medal, c.medals or {})
		local goal = if nextName and nextMs
			then "Next: " .. MEDAL_ICON[nextName] .. " " .. nextName .. " in " .. fmt(nextMs)
			else "Every medal won!"
		text(f, goal, 16, {
			Position = UDim2.fromOffset(x, 58),
			Size = UDim2.new(1, -(x + 124), 0, 20),
			TextColor3 = GLASS_SUB,
		})
		text(f, restartHint(), 13, {
			Position = UDim2.fromOffset(x, 80),
			Size = UDim2.new(1, -(x + 124), 0, 16),
			TextColor3 = GLASS_SUB,
			TextTransparency = 0.2,
		})
		local inTag = player:GetAttribute("InRound") == true
		rightButton(f, if inTag then "IN TAG" else "GO", if inTag then SECONDARY else PRIMARY, if inTag
			then nil
			else function()
				fire("GoToCourse", c.mapId)
				close()
			end)
	end
end

---------------------------------------------------------------- QUESTS

local function questRow(root: Instance, q: any, index: number, weekly: boolean)
	local f = card(root, 78)
	text(f, tostring(q.description), 16, { Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -210, 0, 36) })
	local target = math.max(1, tonumber(q.target) or 1)
	local progress = math.clamp(tonumber(q.progress) or 0, 0, target)
	local track = new("Frame", {
		Position = UDim2.fromOffset(12, 50),
		Size = UDim2.new(1, -250, 0, 14),
		BackgroundColor3 = LAVENDER,
	}, f)
	round(track, 7)
	local fill = new("Frame", { Size = UDim2.fromScale(progress / target, 1), BackgroundColor3 = MINT }, track)
	round(fill, 7)
	text(f, `{progress}/{target}`, 14, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -170, 0, 46),
		Size = UDim2.fromOffset(60, 20),
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	bananas(f, tonumber(q.reward) or 0, 16, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -128, 0, 8),
		Size = UDim2.fromOffset(70, 24),
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	if q.claimed then
		rightButton(f, "✓ DONE", SUCCESS, nil)
	elseif q.done then
		rightButton(f, "CLAIM", PRIMARY, function()
			fire("ClaimQuest", index, weekly)
		end)
	end
end

renderers.quests = function(root)
	if not econ then
		text(root, "Loading quests...", 18)
		return
	end
	text(root, `🔥 Streak: {streak} day{if streak == 1 then "" else "s"}`, 20)
	local cal = econ.calendar or {}
	local rewards = cal.rewards or {}
	local index = tonumber(cal.index) or 1
	local strip = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -8, 0, 76) }, root)
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, strip)
	for i, r in rewards do
		local claimed = i < index or (i == index and not cal.canClaim)
		local tile = new("Frame", {
			Size = UDim2.new(1 / #rewards, -6, 1, 0),
			BackgroundColor3 = if claimed then Color3.fromHex("274C45") else GLASS_CARD,
		}, strip)
		round(tile, 10)
		new("UIStroke", {
			Color = if i == index then GLASS_AQUA else GLASS_BORDER,
			Thickness = if i == index then 2.5 else 1.5,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, tile)
		text(tile, (if claimed then "✓ " else "") .. "Day " .. i, 14, {
			Position = UDim2.fromOffset(0, 4),
			Size = UDim2.new(1, 0, 0, 18),
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		local amount = bananas(tile, tonumber(r.bananas) or 0, 15, {
			Position = UDim2.fromOffset(0, 26),
			Size = UDim2.new(1, 0, 0, 20),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextScaled = true,
		})
		new("UITextSizeConstraint", { MaxTextSize = 15 }, amount)
		if r.item then
			text(tile, "🎁 bonus", 12, {
				Position = UDim2.fromOffset(0, 50),
				Size = UDim2.new(1, 0, 0, 18),
				TextXAlignment = Enum.TextXAlignment.Center,
			})
		end
	end
	if cal.canClaim then
		button(root, "CLAIM DAY " .. index, PRIMARY, 180, function()
			fire("ClaimDaily")
		end)
	else
		text(root, "Daily reward claimed. Come back tomorrow!", 15, { TextTransparency = 0.2 })
	end
	section(root, "DAILY QUESTS")
	for i, q in econ.quests or {} do
		questRow(root, q, i, false)
	end
	section(root, "WEEKLY QUEST")
	for i, q in econ.weekly or {} do
		questRow(root, q, i, true)
	end
end

---------------------------------------------------------------- SHOP

renderers.shop = function(root)
	if not shop then
		text(root, "Shop opens soon", 22)
		return
	end
	local free = tonumber(shop.freeCrates) or 0
	rightButton(row(root, "Peel Crates", if free > 0 then `You earned {free}. Nobody knows what is in there` else "One thing in each: a skin, a pet, a trail or a pose", nil, function(c)
		emojiTile(c, "📦")
	end), if free > 0 then "OPEN" else "LOOK", PRIMARY, function()
		popPanel("Crates")
	end)
	if #(shop.passes or {}) > 0 then
		section(root, "PASSES")
	end
	for _, p in shop.passes or {} do
		local f = row(root, p.name, p.desc, nil, function(c)
			emojiTile(c, PASS_ICON[p.key] or "✨")
		end)
		local b = rightButton(f, "✓ OWNED", if p.owned then SUCCESS else PRIMARY, if p.owned
			then nil
			else function()
				fire("ShopBuy", "pass", p.key)
			end)
		if not p.owned then
			UI.price(b, p.id, true)
		end
	end
	if #(shop.products or {}) > 0 then
		section(root, "EXTRAS")
	end
	for _, p in shop.products or {} do
		local f = row(root, p.name, if p.finders then p.desc else nil, nil, function(c) -- a bundle's banana amount is its description
			emojiTile(c, if p.finders then "🔍" else "🍌")
		end)
		if not p.finders then
			bananas(f, tonumber(p.bananas) or 0, 18, { Position = UDim2.fromOffset(ICON + 18, 36), Size = UDim2.fromOffset(140, 22) })
		end
		UI.price(rightButton(f, "", PRIMARY, function()
			fire("ShopBuy", "product", p.key)
		end), p.id)
	end
	if #(shop.trails or {}) > 0 then
		section(root, "TRAILS")
	end
	for _, t in shop.trails or {} do
		local f = row(root, tostring(t.name), nil, nil, function(c)
			trailTile(c, if typeof(t.color) == "Color3" then t.color else WHITE)
		end)
		if not t.owned and not t.viaPass then
			bananas(f, tonumber(t.cost) or 0, 16, { Position = UDim2.fromOffset(ICON + 18, 36), Size = UDim2.fromOffset(120, 22) })
		end
		local equipped = shop.equippedTrail == t.id
		if equipped then
			rightButton(f, "UNEQUIP", SECONDARY, function()
				fire("ShopEquip", "trail", t.id, false)
			end)
		elseif t.owned then
			rightButton(f, "EQUIP", PRIMARY, function()
				fire("ShopEquip", "trail", t.id, true)
			end)
		elseif t.viaPass then
			rightButton(f, "VIA PASS", SECONDARY, nil)
		else
			rightButton(f, "BUY", PRIMARY, function()
				fire("ShopBuy", "trail", t.id)
			end)
		end
	end
	if not shop.petsEnabled then
		return
	end
	local restricted = shop.paidRandomRestricted == true
	if not restricted and #(shop.eggs or {}) > 0 then
		section(root, "SKY EGGS")
	end
	for _, egg in shop.eggs or {} do
		if restricted then
			break -- ShopService already sends no eggs then; never show one even if it did
		end
		local odds = egg.odds or {}
		local f = card(root, 40 + 20 * #odds + 56)
		local eggTile = emojiTile(f, "🥚")
		eggTile.AnchorPoint, eggTile.Position = Vector2.new(0, 0), UDim2.fromOffset(8, 8)
		text(f, tostring(egg.name), 19, { Position = UDim2.fromOffset(ICON + 18, 8), Size = UDim2.new(1, -(ICON + 150), 0, 24) })
		if egg.currency == "Robux" then
			UI.price(text(f, "", 18, {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -12, 0, 6),
				Size = UDim2.fromOffset(120, 24),
				TextXAlignment = Enum.TextXAlignment.Right,
			}), egg.productId)
		else
			bananas(f, tonumber(egg.cost) or 0, 18, {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -12, 0, 6),
				Size = UDim2.fromOffset(120, 24),
				TextXAlignment = Enum.TextXAlignment.Right,
			})
		end
		-- every pet's own odds, always shown in full above the Buy button (Roblox paid-random-item rule)
		for i, o in odds do
			text(f, `{o.name or "?"} ({o.rarity})   {o.pct}%`, 15, {
				Position = UDim2.fromOffset(ICON + 18, 18 + 20 * i),
				Size = UDim2.new(1, -(ICON + 40), 0, 20),
				TextColor3 = GLASS_SUB,
			})
		end
		local b = button(f, "BUY EGG", PRIMARY, 140, function()
			fire("ShopBuy", "egg", egg.id)
		end)
		b.AnchorPoint = Vector2.new(1, 1)
		b.Position = UDim2.new(1, -10, 1, -8)
	end
	-- PetDirect: a fixed pet at a fixed banana price (no randomness), the compliant alternative to eggs
	if #(shop.petDirect or {}) > 0 then
		section(root, "PICK A PET")
		if restricted then
			text(root, "Mystery eggs aren't available for you. Choose the exact pet instead:", 15)
		end
	end
	for _, d in shop.petDirect or {} do
		local f = row(root, tostring(d.name), nil, nil, function(c)
			petTile(c, tostring(d.kind), d.rarity)
		end)
		text(f, tostring(d.rarity), 14, {
			Position = UDim2.fromOffset(ICON + 18, 38),
			Size = UDim2.fromOffset(84, 20),
			TextColor3 = GLASS_SUB,
		})
		bananas(f, tonumber(d.cost) or 0, 16, { Position = UDim2.fromOffset(ICON + 104, 36), Size = UDim2.fromOffset(90, 22) })
		rightButton(f, "BUY", PRIMARY, function()
			fire("ShopBuy", "petDirect", d.id)
		end)
	end
	local equipped = shop.equippedPets or {}
	local limit = tonumber(shop.petLimit) or 0
	if #(shop.pets or {}) > 0 then
		local cap = math.floor((tonumber(shop.petBonusCap) or 0) * 100 + 0.5)
		section(root, `YOUR PETS  ({#equipped}/{limit} equipped, bonus up to +{cap}%)`)
	end
	for _, pet in shop.pets or {} do
		local on = table.find(equipped, pet.uid) ~= nil
		local bonus = math.floor((tonumber(pet.bonus) or 0) * 100 + 0.5)
		local f = row(root, tostring(pet.name), `{pet.rarity}  +{bonus}% bananas, fetches drops from {PET_REACH[pet.rarity] or 0} studs`, nil, function(c)
			petTile(c, tostring(pet.kind), pet.rarity)
		end)
		if on then
			rightButton(f, "UNEQUIP", SECONDARY, function()
				fire("ShopEquip", "pet", pet.uid, false)
			end)
		elseif #equipped < limit then
			rightButton(f, "EQUIP", PRIMARY, function()
				fire("ShopEquip", "pet", pet.uid, true)
			end)
		else
			rightButton(f, "SLOTS FULL", SECONDARY, nil)
		end
	end
end

---------------------------------------------------------------- SETTINGS

local drag: ((x: number) -> ())? = nil
UserInputService.InputChanged:Connect(function(input)
	local t = input.UserInputType
	if drag and (t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch) then
		drag(input.Position.X)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	local t = input.UserInputType
	if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
		drag = nil
	end
end)

-- [-] track [+]: drag or tap the track (mouse / touch), -/+ for gamepad (and fine steps everywhere).
local function slider(root: Instance, key: string, label: string, show: (number) -> string, nudge: number)
	local r = S[key]
	local f = card(root, 84)
	local caption = text(f, "", 18, { Position = UDim2.fromOffset(12, 4), Size = UDim2.new(1, -24, 0, 24) })
	local hit = new("Frame", {
		Position = UDim2.new(0, 64, 0, 32),
		Size = UDim2.new(1, -128, 0, 44),
		BackgroundTransparency = 1,
		Active = true,
	}, f)
	local track = new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(1, 0, 0, 12),
		BackgroundColor3 = LAVENDER,
	}, hit)
	round(track, 6)
	local fill = new("Frame", { BackgroundColor3 = UI.TEAL }, track)
	round(fill, 6)
	local knob = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(24, 24),
		BackgroundColor3 = WHITE,
	}, track)
	round(knob, 12)
	outline(knob)
	local function sync()
		local a = (settings[key] - r.Min) / (r.Max - r.Min)
		fill.Size = UDim2.fromScale(a, 1)
		knob.Position = UDim2.fromScale(a, 0.5)
		caption.Text = label .. "   " .. show(settings[key])
	end
	local function set(v: number)
		setSetting(key, v)
		sync()
	end
	local function fromX(x: number)
		local a = math.clamp((x - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
		set(r.Min + a * (r.Max - r.Min))
	end
	hit.InputBegan:Connect(function(input: InputObject)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			drag = fromX
			fromX(input.Position.X)
		end
	end)
	local minus = button(f, "-", SECONDARY, 44, function()
		set(settings[key] - nudge)
	end)
	minus.Position = UDim2.fromOffset(12, 32)
	local plus = button(f, "+", SECONDARY, 44, function()
		set(settings[key] + nudge)
	end)
	plus.AnchorPoint = Vector2.new(1, 0)
	plus.Position = UDim2.new(1, -12, 0, 32)
	sync()
end

local function toggleRow(root: Instance, key: string, label: string, onText: string, offText: string)
	local on = settings[key] == 1
	local f = row(root, label, nil, 56)
	rightButton(f, if on then onText else offText, if on then PRIMARY else SECONDARY, function()
		setSetting(key, if on then 0 else 1)
		render()
	end)
end

local function pct(v: number): string
	return tostring(math.floor(v * 100 + 0.5)) .. "%"
end

renderers.settings = function(root)
	slider(root, "fov", "Field of view", function(v)
		return tostring(v)
	end, 5)
	slider(root, "music", "Music", pct, 0.1)
	slider(root, "sfx", "Sound effects", pct, 0.1)
	toggleRow(root, "reducedMotion", "Reduced motion", "ON", "OFF")
	toggleRow(root, "firstPerson", "Camera", "1ST PERSON", "3RD PERSON")
	toggleRow(root, "ghost", "Show my best ghost", "ON", "OFF")
	if player:GetAttribute("RadioPass") then -- Banana Radio: this visit's pick, Music.client reads it
		local on = player:GetAttribute("SetRadio")
		local at = table.find(RADIO, on) or 0
		rightButton(row(root, "Banana Radio", nil, 56), if on then string.upper(Config.Menu.Names[on] or "Emerald Canopy") else "THIS STAGE", if on then PRIMARY else SECONDARY, function()
			player:SetAttribute("SetRadio", RADIO[at + 1])
			render()
		end)
	end
	if not loaded then
		text(root, "Saving starts once your profile loads.", 14, { TextTransparency = 0.3 })
	end
end
