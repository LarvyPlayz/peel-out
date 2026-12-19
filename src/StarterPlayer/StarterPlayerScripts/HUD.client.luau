--!strict
-- HUD + client side of speedruns: pad arming, swept banana pickup + magnet, live splits, PB ghost, finish sequence,
-- live wallet, tag feedback (TagEvent, kill feed, countdown, bomb fuse, proximity heartbeat), rim callouts, HUB button.
-- Speed is sacred: during a run nothing covers the centre of the screen; feedback lives on the rims and in audio.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local WORLD: { [string]: boolean } = {}
for _, w in (Config :: any).Worlds do WORLD[w.id] = true end
local Juice = require(script.Parent:WaitForChild("Juice"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))
local Ghost = require(script.Parent:WaitForChild("Ghost"))

local YELLOW = Color3.fromRGB(255, 225, 40)
local PINK = Color3.fromRGB(255, 60, 170)
local CYAN = Color3.fromRGB(0, 230, 255)
local GREEN = Color3.fromRGB(110, 255, 130)
local RED = Color3.fromRGB(255, 70, 60)
local GOLD = Color3.fromRGB(255, 200, 40)
local WHITE = Color3.new(1, 1, 1)
local FONT = Enum.Font.FredokaOne

local COLLECT_R = 4 -- swept pickup radius: you have to actually reach the banana (server re-checks with 9). Was 6 + a magnet
local FLY_TIME = 0.01 -- no fly-to-player: bananas stay put, then vanish on pickup

local function remote(name: string): RemoteEvent?
	local r = remotes:FindFirstChild(name)
	return if r and r:IsA("RemoteEvent") then r else nil
end

-- new remotes (TagEvent, ReturnToHub) may land after this script: hook whenever they appear
local function onRemote(name: string, fn: (any) -> ())
	local r = remote(name)
	if r then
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

-- -- UI helpers -----------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "HUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local function label(name: string, pos: UDim2, size: UDim2, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = pos
	l.Size = size
	l.BackgroundTransparency = 1
	l.Font = FONT
	l.TextScaled = true
	l.TextColor3 = color
	l.Text = ""
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Color = Color3.fromRGB(40, 0, 60)
	s.Parent = l
	l.Parent = gui
	return l
end

local function pop(obj: GuiObject, scale: number?)
	local s = obj:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	s.Parent = obj
	s.Scale = scale or 1.5
	TweenService:Create(s, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

local function fadeOut(l: TextLabel, t: number)
	local stroke = l:FindFirstChildOfClass("UIStroke")
	TweenService:Create(l, TweenInfo.new(t), { TextTransparency = 1 }):Play()
	if stroke then
		TweenService:Create(stroke, TweenInfo.new(t), { Transparency = 1 }):Play()
	end
end

local function showLabel(l: TextLabel)
	l.TextTransparency = 0
	local stroke = l:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Transparency = 0
	end
end

-- top: round info / IT / speedrun timer, split popup, bananas, attempt counter (centre of the screen stays clear)
local roundLabel = label("Round", UDim2.fromScale(0.5, 0.06), UDim2.fromScale(0.5, 0.05), CYAN)
-- small pill under the round banner: which Tag arena the live round is in
local arenaChip = label("Arena", UDim2.fromScale(0.5, 0.093), UDim2.fromScale(0.18, 0.024), WHITE)
arenaChip.BackgroundColor3 = Color3.fromRGB(40, 0, 60)
arenaChip.BackgroundTransparency = 0.4
arenaChip.Visible = false
Instance.new("UICorner", arenaChip).CornerRadius = UDim.new(1, 0);
(arenaChip:FindFirstChildOfClass("UIStroke") :: UIStroke).Thickness = 1.5
local chipPad = Instance.new("UIPadding")
chipPad.PaddingLeft, chipPad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
chipPad.Parent = arenaChip
local itLabel = label("It", UDim2.fromScale(0.5, 0.13), UDim2.fromScale(0.5, 0.07), Color3.fromRGB(255, 80, 40))
local fuseLabel = label("Fuse", UDim2.fromScale(0.5, 0.19), UDim2.fromScale(0.2, 0.045), Color3.fromRGB(255, 150, 60))
local header = Instance.new("Frame")
header.Name, header.AnchorPoint = "RunHeader", Vector2.new(0.5, 0)
local function placeHeader()
	local inset = game:GetService("GuiService"):GetGuiInset()
	header.Position = UDim2.new(0.5, 0, 0, inset.Y + 5)
end
placeHeader()
game:GetService("GuiService"):GetPropertyChangedSignal("TopbarInset"):Connect(placeHeader)
header.Size = UDim2.fromScale(0.36, 0.074)
header.BackgroundColor3, header.BackgroundTransparency = Color3.fromHex("1E2028"), 0.28
header.BorderSizePixel, header.Visible, header.Parent = 0, false, gui
Instance.new("UICorner", header).CornerRadius = UDim.new(0.36, 0)
local rim = Instance.new("UIStroke")
rim.Color, rim.Thickness, rim.Transparency, rim.Parent = Color3.new(1, 1, 1), 1.5, 0.56, header
local sheen = Instance.new("UIGradient")
sheen.Rotation, sheen.Color, sheen.Parent = 90, ColorSequence.new(Color3.fromHex("464B58"), Color3.fromHex("16181F")), header
local timerLabel = label("Timer", UDim2.fromScale(0.35, 0.36), UDim2.fromScale(0.56, 0.54), WHITE)
local splitLabel = label("Split", UDim2.fromScale(0.35, 0.775), UDim2.fromScale(0.56, 0.29), GREEN)
local bananaLabel = label("Bananas", UDim2.fromScale(0.803, 0.37), UDim2.fromScale(0.31, 0.4), YELLOW)
local tryLabel = label("Try", UDim2.fromScale(0.803, 0.735), UDim2.fromScale(0.26, 0.23), WHITE)
for _, item in { timerLabel, splitLabel, bananaLabel, tryLabel } do
	item.Parent = header
	local stroke = item:FindFirstChildOfClass("UIStroke")
	if stroke then stroke.Thickness = 1 end
end
-- Live Pace Delta Pill tucked cleanly under the top-center timer (backing Frame owns UIGradient).
local MINT_PACE = Color3.fromHex("5EF2A8")
local CORAL_PACE = Color3.fromHex("FF7A70")
local OBSIDIAN = Color3.fromHex("1B1E28")
local CREAM_TXT = Color3.fromHex("FFF7E6")
local GOLD_TXT = Color3.fromHex("FFD43F")
local pacePill = Instance.new("Frame")
pacePill.Name = "PacePill"
pacePill.AnchorPoint = Vector2.new(0.5, 0)
pacePill.Position = UDim2.new(0.5, 0, 1, 6)
pacePill.Size = UDim2.fromOffset(0, 26)
pacePill.AutomaticSize = Enum.AutomaticSize.X
pacePill.BackgroundColor3 = OBSIDIAN
pacePill.BackgroundTransparency = 0.22
pacePill.BorderSizePixel = 0
pacePill.Visible = false
pacePill.ZIndex = 4
Instance.new("UICorner", pacePill).CornerRadius = UDim.new(1, 0)
do
	local st = Instance.new("UIStroke")
	st.Color, st.Thickness, st.Transparency = WHITE, 1.2, 0.62
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = pacePill
	local g = Instance.new("UIGradient")
	g.Rotation, g.Color = 90, ColorSequence.new(Color3.fromHex("3A3F50"), Color3.fromHex("14161E"))
	g.Parent = pacePill
	local p = Instance.new("UIPadding")
	p.PaddingLeft, p.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
	p.Parent = pacePill
end
local paceLabel = Instance.new("TextLabel")
paceLabel.Name = "Pace"
paceLabel.Size = UDim2.fromScale(0, 1)
paceLabel.AutomaticSize = Enum.AutomaticSize.X
paceLabel.BackgroundTransparency = 1
paceLabel.Font = FONT
paceLabel.TextSize = 14
paceLabel.TextColor3 = MINT_PACE
paceLabel.Text = ""
paceLabel.ZIndex = 5
paceLabel.Parent = pacePill
pacePill.Parent = header
timerLabel:GetPropertyChangedSignal("Text"):Connect(function()
	header.Visible = timerLabel.Text ~= ""
	roundLabel.Visible = not header.Visible
end)
tryLabel.TextTransparency = 0.22
local comboLabel = label("Combo", UDim2.fromScale(0.916, 0.45), UDim2.fromScale(0.14, 0.055), PINK)
comboLabel.Visible = false
comboLabel.BackgroundColor3, comboLabel.BackgroundTransparency = Color3.fromHex("392542"), 0.2
Instance.new("UICorner", comboLabel).CornerRadius = UDim.new(1, 0)
local inset = Instance.new("UIPadding")
inset.PaddingLeft, inset.PaddingRight, inset.Parent = UDim.new(0.08, 0), UDim.new(0.08, 0), comboLabel
local powerLabel = label("Power", UDim2.fromScale(0.09, 0.45), UDim2.fromScale(0.16, 0.05), CYAN)
-- centre: only between runs (finish banner, level up, round countdown)
local countdownLabel = label("Countdown", UDim2.fromScale(0.5, 0.36), UDim2.fromScale(0.3, 0.14), YELLOW)
local bigLabel = label("Big", UDim2.fromScale(0.5, 0.42), UDim2.fromScale(0.7, 0.12), YELLOW)
local subLabel = label("Sub", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.6, 0.045), WHITE)
local medalLabel = label("Medal", UDim2.fromScale(0.5, 0.56), UDim2.fromScale(0.5, 0.05), GOLD)
local rewardLabel = label("Reward", UDim2.fromScale(0.5, 0.62), UDim2.fromScale(0.5, 0.04), WHITE)
-- bottom rim: personal toast + two callout slots
local toast = label("Toast", UDim2.fromScale(0.5, 0.72), UDim2.fromScale(0.6, 0.045), WHITE)
local calloutSlots = {
	label("CalloutA", UDim2.fromScale(0.5, 0.8), UDim2.fromScale(0.36, 0.05), YELLOW),
	label("CalloutB", UDim2.fromScale(0.5, 0.865), UDim2.fromScale(0.36, 0.05), YELLOW),
}

-- XP bar: a cream chip (menu design system, UIStyle) with the XP bar riding its bottom edge
local UI = require(script.Parent:WaitForChild("UIStyle"))
local levelLabel = label("Level", UDim2.new(0.5, 0, 1, -16), UDim2.fromOffset(0, 30), UI.PLUM)
levelLabel.AnchorPoint = Vector2.new(0.5, 1)
levelLabel.AutomaticSize = Enum.AutomaticSize.X
levelLabel.TextScaled = false
levelLabel.TextSize = 16
levelLabel.BackgroundColor3 = UI.CREAM
levelLabel.BackgroundTransparency = 0
Instance.new("UICorner", levelLabel).CornerRadius = UDim.new(1, 0)
do
	local st = levelLabel:FindFirstChildOfClass("UIStroke") :: UIStroke
	st.ApplyStrokeMode, st.Color, st.Thickness = Enum.ApplyStrokeMode.Border, UI.LAVENDER, 2.5
	local p = Instance.new("UIPadding")
	p.PaddingLeft, p.PaddingRight, p.PaddingBottom = UDim.new(0, 16), UDim.new(0, 16), UDim.new(0, 3)
	p.Parent = levelLabel
end
local xpBack = Instance.new("Frame")
xpBack.AnchorPoint = Vector2.new(0.5, 0.5)
xpBack.Position = UDim2.new(0.5, 0, 1, 3)
xpBack.Size = UDim2.new(1, 0, 0, 7)
xpBack.BackgroundColor3 = UI.LAVENDER_SOFT
Instance.new("UICorner", xpBack).CornerRadius = UDim.new(1, 0)
do
	local st = Instance.new("UIStroke")
	st.Color, st.Thickness = UI.LAVENDER, 1.5
	st.Parent = xpBack
end
local xpFill = Instance.new("Frame")
xpFill.Size = UDim2.fromScale(0, 1)
xpFill.BackgroundColor3 = UI.WHITE
Instance.new("UICorner", xpFill).CornerRadius = UDim.new(1, 0)
do
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(Color3.fromHex("B98FE0"), UI.PLUM_SOFT)
	g.Parent = xpFill
end
xpFill.Parent = xpBack
xpBack.Parent = levelLabel

-- screen-edge flash (tag hit, heartbeat): four gradient frames, alpha decays every frame
local edges: { Frame } = {}
for _, e in
	{
		{ pos = UDim2.fromScale(0, 0), size = UDim2.fromScale(1, 0.16), angle = 90 },
		{ pos = UDim2.fromScale(0, 0.84), size = UDim2.fromScale(1, 0.16), angle = 270 },
		{ pos = UDim2.fromScale(0, 0), size = UDim2.fromScale(0.1, 1), angle = 0 },
		{ pos = UDim2.fromScale(0.9, 0), size = UDim2.fromScale(0.1, 1), angle = 180 },
	}
do
	local f = Instance.new("Frame")
	f.Position, f.Size = e.pos, e.size
	f.BorderSizePixel = 0
	f.BackgroundTransparency = 1
	f.ZIndex = 0
	local g = Instance.new("UIGradient")
	g.Rotation = e.angle
	g.Transparency = NumberSequence.new(0, 1)
	g.Parent = f
	f.Parent = gui
	table.insert(edges, f)
end
local edgeAlpha, edgeColor = 0, RED
local function flashEdge(color: Color3, alpha: number)
	edgeColor = color
	edgeAlpha = math.max(edgeAlpha, alpha)
end

-- top-right kill feed: 4 lines, each fades after 4.5 s
local feed = Instance.new("Frame")
feed.Name = "KillFeed"
feed.AnchorPoint = Vector2.new(1, 0)
feed.Size = UDim2.fromOffset(340, 4 * 24)
feed.BackgroundTransparency = 1
feed.Parent = gui
local feedLayout = Instance.new("UIListLayout")
feedLayout.SortOrder = Enum.SortOrder.LayoutOrder
feedLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
feedLayout.Padding = UDim.new(0, 2)
feedLayout.Parent = feed
local function placeFeed() -- touch has RESET/CAM buttons on the top-right
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	feed.Position = UDim2.new(1, if touch then -84 else -16, 0, 16)
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(placeFeed)
placeFeed()
local feedOrder = 0
local function addFeed(text: string, color: Color3?)
	feedOrder += 1
	local lines = {}
	for _, c in feed:GetChildren() do
		if c:IsA("TextLabel") then
			table.insert(lines, c)
		end
	end
	table.sort(lines, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	for i = 1, #lines - 3 do
		lines[i]:Destroy()
	end
	local l = Instance.new("TextLabel")
	l.LayoutOrder = feedOrder
	l.Size = UDim2.new(1, 0, 0, 22)
	l.BackgroundTransparency = 1
	l.Font = FONT
	l.TextSize = 18
	l.TextXAlignment = Enum.TextXAlignment.Right
	l.TextColor3 = color or WHITE
	l.Text = text
	local s = Instance.new("UIStroke")
	s.Thickness = 2
	s.Color = Color3.fromRGB(40, 0, 60)
	s.Parent = l
	l.Parent = feed
	task.delay(4.5, function()
		if l.Parent then
			fadeOut(l, 0.4)
			task.delay(0.45, function()
				l:Destroy()
			end)
		end
	end)
end

local function fmt(ms: number): string
	return string.format("%d:%02d.%03d", ms // 60000, (ms // 1000) % 60, ms % 1000)
end

local function fmtDelta(ms: number): string
	return string.format("%s%.2fs", if ms <= 0 then "-" else "+", math.abs(ms) / 1000)
end

local toastToken = 0
local function showToast(text: string, color: Color3?)
	toastToken += 1
	local my = toastToken
	toast.Text = text
	toast.TextColor3 = color or WHITE
	pop(toast, 1.3)
	task.delay(3, function()
		if toastToken == my then
			toast.Text = ""
		end
	end)
end

local calloutTokens = { 0, 0 }
local nextSlot = 1
local function showCallout(text: string, color: Color3)
	local i = nextSlot
	nextSlot = 3 - nextSlot
	local l = calloutSlots[i]
	calloutTokens[i] += 1
	local my = calloutTokens[i]
	showLabel(l)
	l.Text, l.TextColor3 = text, color
	pop(l, 1.7)
	task.delay(1.1, function()
		if calloutTokens[i] == my then
			fadeOut(l, 0.3)
		end
	end)
end

-- one token for everything in the centre banner, so a late LEVEL UP never gets wiped by an older finish timer
local bannerToken = 0
local function clearBanner()
	bannerToken += 1
	bigLabel.Text, subLabel.Text, medalLabel.Text, rewardLabel.Text = "", "", "", ""
end

local function showBig(text: string, sub: string, color: Color3)
	clearBanner()
	local my = bannerToken
	bigLabel.Text, bigLabel.TextColor3, subLabel.Text, subLabel.TextColor3 = text, color, sub, WHITE
	pop(bigLabel, 2)
	task.delay(4, function()
		if bannerToken == my then
			clearBanner()
		end
	end)
end

local function confetti()
	for _ = 1, 40 do
		local f = Instance.new("Frame")
		f.Size = UDim2.fromOffset(math.random(8, 16), math.random(8, 16))
		f.Position = UDim2.fromScale(0.5, 0.45)
		f.BackgroundColor3 = ({ YELLOW, PINK, CYAN, Color3.fromRGB(150, 255, 60), Color3.fromRGB(170, 90, 255) })[math.random(5)]
		f.Rotation = math.random(0, 360)
		f.BorderSizePixel = 0
		f.Parent = gui
		local t = TweenService:Create(f, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromScale(0.5 + (math.random() - 0.5) * 0.9, 0.45 + (math.random() - 0.3) * 0.7),
			Rotation = math.random(-720, 720),
			BackgroundTransparency = 1,
		})
		t:Play()
		t.Completed:Once(function()
			f:Destroy()
		end)
	end
end

-- -- Profile / XP / wallet ------------------------------------
local function xpForLevel(n: number): number
	return 100 + (n - 1) * 50 -- keep in sync with DataService
end

local level, streak, wallet, shownWallet, shownInt = 0, 0, 0, 0, -1
-- what the server just paid, flying into the wallet chip. It used to say +1 on every pickup, paid or not; in a world the purse by the
-- Finder says it instead (Rewards.client), because this chip is hidden there.
local function flyGain(n: number)
	if not levelLabel.Visible then return end
	local l = label("Gain", UDim2.fromScale(0.56, 0.33), UDim2.fromScale(0.1, 0.035), YELLOW)
	l.Text = ("+%d 🍌"):format(n)
	pop(l, 1.4)
	TweenService:Create(l, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = levelLabel.Position }):Play()
	task.delay(0.3, function()
		fadeOut(l, 0.3)
	end)
	task.delay(0.65, function()
		l:Destroy()
	end)
end

local function setWallet(n: any)
	if typeof(n) ~= "number" then
		return
	end
	if level == 0 then
		shownWallet = n -- first sync: no count-up from 0
	elseif n > wallet then
		flyGain(n - wallet)
	end
	wallet = n
end

remotes:WaitForChild("Profile").OnClientEvent:Connect(function(p: any)
	local was = level
	setWallet(p.bananas)
	level, streak = p.level, p.streakDays or 0
	shownInt = -1
	TweenService:Create(xpFill, TweenInfo.new(0.6, Enum.EasingStyle.Quint), { Size = UDim2.fromScale(math.clamp(p.xp / xpForLevel(p.level), 0, 1), 1) }):Play()
	if was > 0 and p.level > was then
		task.delay(2.6, function() -- after the <=2.5 s finish banner
			showBig("LEVEL UP!", "Level " .. p.level, Color3.fromRGB(180, 90, 255))
			confetti()
		end)
	end
end)

onRemote("EconomyState", function(e)
	setWallet(e.bananas) -- live wallet (P1-12)
end)

onRemote("Notify", function(n)
	if n.feed then
		addFeed(n.text, n.color)
	else
		showToast(n.text, n.color)
	end
end)

-- -- Combo / callouts -----------------------------------------
Juice.ComboChanged.Event:Connect(function(n: number)
	if n >= 2 then
		comboLabel.Visible = true
		comboLabel.Text = "x" .. n .. " COMBO"
		comboLabel.TextColor3 = Color3.fromHSV((n * 0.08) % 1, 0.8, 1)
		pop(comboLabel, 1.09)
	else
		comboLabel.Visible = false
		comboLabel.Text = ""
	end
end)
Juice.ComboEnded.Event:Connect(function(peak: number)
	local r = remote("ComboReport")
	if r then
		r:FireServer(peak) -- once per combo, the peak (advances combo quests only)
	end
end)
Juice.CalloutFired.Event:Connect(showCallout)

-- -- Power-ups ------------------------------------------------
local POWER_NAMES: { [string]: string } = { Speed = "⚡ SPEED", SuperJump = "🚀 SUPER JUMP" }
remotes:WaitForChild("Powerup").OnClientEvent:Connect(function(p)
	showToast((POWER_NAMES[p.kind] or p.kind) .. "!", CYAN)
	Sfx.cue("powerup")
end)

-- -- Round state / tag feedback -------------------------------
type Round = {
	phase: string,
	mode: string,
	map: string?,
	endsAt: number,
	taggers: { number },
	startsAt: number?,
	bombEndsAt: number?,
	participants: { number }?,
	eliminated: { number }?,
}
local round: Round = { phase = "intermission", mode = "", endsAt = 0, taggers = {} }
local IT_TEXT: { [string]: string } = { BananaBomb = "💣 YOU HAVE THE BOMB", Infection = "🧟 YOU'RE INFECTED" }
local VERBS: { [string]: string } = { BananaBomb = "passed the bomb to", Infection = "infected" }
local wasIt = false

local function amParticipant(): boolean
	local ps = round.participants
	if ps then
		return table.find(ps, player.UserId) ~= nil
	end
	return player:GetAttribute("InCourse") == nil
end

remotes:WaitForChild("RoundState").OnClientEvent:Connect(function(s)
	s.taggers = s.taggers or {}
	round = s
	local map = round.map
	arenaChip.Visible = round.phase == "playing" and map ~= nil
	if map then
		local maps = workspace:FindFirstChild("Maps")
		local m = maps and maps:FindFirstChild(map)
		local name = m and m:GetAttribute("DisplayName")
		arenaChip.Text = "📍 " .. (if typeof(name) == "string" then name else map)
	end
	local amIt = table.find(round.taggers, player.UserId) ~= nil and round.phase == "playing"
	itLabel.Text = if amIt then (IT_TEXT[round.mode] or "🔥 YOU'RE IT 🔥") else ""
	if amIt and not wasIt then
		pop(itLabel, 1.8)
	end
	wasIt = amIt
end)

local function nameOf(id: any): string
	local p = if typeof(id) == "number" then Players:GetPlayerByUserId(id) else nil
	return if p then p.DisplayName else "Someone"
end

onRemote("TagEvent", function(e)
	local me = player.UserId
	local pos: Vector3? = if typeof(e.pos) == "Vector3" then e.pos else nil
	if pos then
		Juice.burst("tag", pos)
	end
	if e.tagger == me then
		Juice.onTag("tagger")
		flashEdge(YELLOW, 0.25)
		showToast(if e.mode == "BananaBomb" then "BOMB PASSED!" else "TAGGED! +5 🍌", YELLOW)
	elseif e.target == me then
		Juice.onTag("target")
		flashEdge(RED, 0.65)
		itLabel.Text = IT_TEXT[e.mode] or "🔥 YOU'RE IT 🔥"
		pop(itLabel, 2.4)
		wasIt = true
	elseif pos then
		Sfx.cueAt("tagSlap", pos, 0.8)
	end
	addFeed(string.format("%s %s %s", nameOf(e.tagger), VERBS[e.mode] or "tagged", nameOf(e.target)), if e.target == me then RED else WHITE)
end)

-- -- Speedrun client ------------------------------------------
type RunState = {
	mapId: string,
	runId: any,
	startClock: number,
	count: number, -- local count: drives the HUD, pentatonic ladder and splits with zero lag
	total: number,
	got: { [string]: boolean },
	pbSplits: { number }?,
	splits: { number },
	delta: number?,
}
local run: RunState? = nil
local armedMap: string? = nil
local pendingMap: string? = nil -- SpeedrunStart fired, waiting for `started`
local pendingAt = 0
local attempts: { [string]: number } = {}
local bestSeg: { [string]: { [number]: number } } = {} -- session-best segment per banana index -> gold splits
local flying: { [BasePart]: number } = {} -- collected bananas flying into the player
local lastRootPos: Vector3? = nil
local pull = Juice.BananaPull

local function mapsFolder(): Instance?
	return workspace:FindFirstChild("Maps")
end

local function startOf(mapId: string): BasePart?
	local maps = mapsFolder()
	local m = maps and maps:FindFirstChild(mapId)
	local s = m and m:FindFirstChild("Start")
	return if s and s:IsA("BasePart") then s else nil
end

local function bananasOf(mapId: string): Instance?
	local maps = mapsFolder()
	local m = maps and maps:FindFirstChild(mapId)
	return m and m:FindFirstChild("Bananas")
end

-- A banana is an invisible hitbox (B#) with its mesh/glow inside; hide the whole thing locally.
local function setBananaHidden(b: Instance, hidden: boolean)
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

local function setBananasVisible(mapId: string, visible: boolean)
	local folder = bananasOf(mapId)
	if folder then
		for _, b in folder:GetChildren() do
			setBananaHidden(b, not visible)
		end
	end
end

local function elapsedMs(r: RunState): number
	return math.floor((os.clock() - r.startClock) * 1000)
end

-- distance from p to the segment a->b (swept pickup: never misses at 95 studs/s)
local function segDist(a: Vector3, b: Vector3, p: Vector3): number
	local ab = b - a
	local len2 = ab:Dot(ab)
	local t = if len2 > 1e-6 then math.clamp((p - a):Dot(ab) / len2, 0, 1) else 0
	return (a + ab * t - p).Magnitude
end
assert(math.abs(segDist(Vector3.zero, Vector3.new(10, 0, 0), Vector3.new(5, 3, 0)) - 3) < 1e-6, "segDist mid")
assert(math.abs(segDist(Vector3.zero, Vector3.new(10, 0, 0), Vector3.new(13, 4, 0)) - 5) < 1e-6, "segDist end")

local function clearRun()
	local r = run
	if r then
		setBananasVisible(r.mapId, true)
	end
	run, pendingMap = nil, nil
	table.clear(pull)
	table.clear(flying)
	Ghost.stop()
	timerLabel.Text, bananaLabel.Text, splitLabel.Text, tryLabel.Text = "", "", "", ""
	pacePill.Visible = false
	paceLabel.Text = ""
	timerLabel.TextColor3 = WHITE
end

local function arm(mapId: string)
	armedMap = mapId
	setBananasVisible(mapId, true)
	timerLabel.Text = "0:00.000"
	timerLabel.TextColor3 = WHITE
	bananaLabel.Text = "GO WHEN READY!"
	tryLabel.Text = string.format("TRY #%d", (attempts[mapId] or 0) + 1)
end

local splitToken = 0
local function showSplit(r: RunState, n: number)
	local nowMs = elapsedMs(r)
	r.splits[n] = nowMs
	local seg = nowMs - (r.splits[n - 1] or 0)
	local best = bestSeg[r.mapId]
	if not best then
		best = {}
		bestSeg[r.mapId] = best
	end
	local gold = best[n] ~= nil and seg < best[n]
	if best[n] == nil or seg < best[n] then
		best[n] = seg
	end
	local pbs = r.pbSplits
	local pb = pbs and pbs[n]
	if typeof(pb) ~= "number" then
		return
	end
	local delta = nowMs - pb
	r.delta = delta
	splitToken += 1
	local my = splitToken
	local paceCol = if gold then GOLD_TXT elseif delta <= 0 then MINT_PACE else CORAL_PACE
	showLabel(splitLabel)
	splitLabel.Text = if gold then fmtDelta(delta) .. "  BEST!" else fmtDelta(delta)
	splitLabel.TextColor3 = paceCol
	pop(splitLabel, 1.1)
	paceLabel.Text = if gold then fmtDelta(delta) .. "  NEW BEST SPLIT" else fmtDelta(delta) .. " vs PB"
	paceLabel.TextColor3 = paceCol
	pacePill.Visible = true
	pop(pacePill, 1.08)
	Sfx.cue(if gold then "splitGold" elseif delta <= 0 then "splitAhead" else "splitBehind")
	timerLabel.TextColor3 = WHITE:Lerp(if delta <= 0 then MINT_PACE else CORAL_PACE, 0.45)
	task.delay(1.8, function()
		if splitToken == my then
			fadeOut(splitLabel, 0.25)
		end
	end)
end

local function pickup(r: RunState, b: BasePart)
	r.got[b.Name] = true
	r.count += 1
	local n = r.count
	flying[b] = os.clock()
	Sfx.playBanana(n, r.total)
	Juice.onGrab()
	Juice.burst("banana", b.Position)
	bananaLabel.Text = string.format("🍌 %d/%d", n, r.total)
	pop(bananaLabel, 1.1)
	showSplit(r, n)
	local ev = remote("BananaTouched")
	if ev then
		ev:FireServer(r.mapId, b.Name)
	end
end

-- swept pickup over the active map's bananas + magnet pull (replaces 70 fragile .Touched hooks, P1-17)
local function sweep(r: RunState, from: Vector3, to: Vector3)
	local folder = bananasOf(r.mapId)
	if not folder then
		return
	end
	for _, b in folder:GetChildren() do
		if b:IsA("BasePart") and not r.got[b.Name] and not b:GetAttribute("Locked") and not (b:GetAttribute("RevealBy") and not b:GetAttribute("Revealed")) then
			local d = segDist(from, to, b.Position)
			if d <= (if Juice.wideReach then 11 else COLLECT_R) then
				pickup(r, b)
			end
		end
	end
end

local function updateFlying(pos: Vector3)
	local now = os.clock()
	for b, t0 in flying do
		local a = (now - t0) / FLY_TIME
		if a >= 1 then
			flying[b], pull[b] = nil, nil
			setBananaHidden(b, true)
		end
	end
end

local MEDAL_EMOJI: { [string]: string } = { Rainbow = "🌈", Gold = "🥇", Silver = "🥈", Bronze = "🥉" }
local MEDAL_COLORS: { [string]: Color3 } = {
	Rainbow = Color3.fromHex("84FFF1"),
	Gold = Color3.fromHex("FFD43F"),
	Silver = Color3.fromHex("D8E4F0"),
	Bronze = Color3.fromHex("EBA068"),
}

-- Persistent, non-blocking VHOLUME Finish Dock (bottom-center warm obsidian glass card).
local finishDock = Instance.new("Frame")
finishDock.Name = "FinishDock"
finishDock.AnchorPoint = Vector2.new(0.5, 1)
finishDock.Position = UDim2.new(0.5, 0, 1, -24)
finishDock.Size = UDim2.fromOffset(520, 152)
finishDock.BackgroundColor3 = OBSIDIAN
finishDock.BackgroundTransparency = 0.16
finishDock.BorderSizePixel = 0
finishDock.Visible = false
finishDock.ZIndex = 12
Instance.new("UICorner", finishDock).CornerRadius = UDim.new(0, 20)
do
	local st = Instance.new("UIStroke")
	st.Color, st.Thickness, st.Transparency = WHITE, 1.5, 0.52
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = finishDock
	local g = Instance.new("UIGradient")
	g.Rotation, g.Color = 90, ColorSequence.new(Color3.fromHex("323747"), Color3.fromHex("14161F"))
	g.Parent = finishDock
end
finishDock.Parent = gui
local dockScale = Instance.new("UIScale")
dockScale.Parent = finishDock

local function dockText(name: string, pos: UDim2, size: UDim2, fontSize: number, color: Color3, xAlign: Enum.TextXAlignment?): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.Position = pos
	l.Size = size
	l.BackgroundTransparency = 1
	l.Font = FONT
	l.TextSize = fontSize
	l.TextColor3 = color
	l.TextXAlignment = xAlign or Enum.TextXAlignment.Left
	l.Text = ""
	l.ZIndex = 13
	l.Parent = finishDock
	return l
end

local dockTime = dockText("Time", UDim2.fromOffset(22, 12), UDim2.fromOffset(250, 44), 38, CREAM_TXT)
local dockDelta = dockText("Delta", UDim2.fromOffset(24, 56), UDim2.fromOffset(260, 22), 15, MINT_PACE)
local dockReward = dockText("Reward", UDim2.fromOffset(24, 78), UDim2.fromOffset(300, 18), 13, Color3.fromHex("B8C0D4"))

local dockMedalBadge = Instance.new("Frame")
dockMedalBadge.Name = "MedalStamp"
dockMedalBadge.AnchorPoint = Vector2.new(1, 0)
dockMedalBadge.Position = UDim2.new(1, -22, 0, 18)
dockMedalBadge.Size = UDim2.fromOffset(0, 32)
dockMedalBadge.AutomaticSize = Enum.AutomaticSize.X
dockMedalBadge.BackgroundColor3 = GOLD_TXT
dockMedalBadge.BackgroundTransparency = 0.14
dockMedalBadge.BorderSizePixel = 0
dockMedalBadge.Visible = false
dockMedalBadge.ZIndex = 13
Instance.new("UICorner", dockMedalBadge).CornerRadius = UDim.new(1, 0)
do
	local p = Instance.new("UIPadding")
	p.PaddingLeft, p.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
	p.Parent = dockMedalBadge
end
local dockMedalText = Instance.new("TextLabel")
dockMedalText.Size = UDim2.fromScale(0, 1)
dockMedalText.AutomaticSize = Enum.AutomaticSize.X
dockMedalText.BackgroundTransparency = 1
dockMedalText.Font = FONT
dockMedalText.TextSize = 15
dockMedalText.TextColor3 = Color3.fromHex("161822")
dockMedalText.ZIndex = 14
dockMedalText.Parent = dockMedalBadge
dockMedalBadge.Parent = finishDock
local dockNextMedal = dockText("NextMedal", UDim2.new(1, -22, 0, 56), UDim2.fromOffset(210, 20), 13, CREAM_TXT, Enum.TextXAlignment.Right)
dockNextMedal.AnchorPoint = Vector2.new(1, 0)

local dockBtnRow = Instance.new("Frame")
dockBtnRow.Position = UDim2.fromOffset(20, 102)
dockBtnRow.Size = UDim2.new(1, -40, 0, 38)
dockBtnRow.BackgroundTransparency = 1
dockBtnRow.ZIndex = 13
dockBtnRow.Parent = finishDock
do
	local ll = Instance.new("UIListLayout")
	ll.FillDirection = Enum.FillDirection.Horizontal
	ll.Padding = UDim.new(0, 10)
	ll.HorizontalAlignment = Enum.HorizontalAlignment.Center
	ll.VerticalAlignment = Enum.VerticalAlignment.Center
	ll.Parent = dockBtnRow
end

local function makeDockButton(name: string, textStr: string, bg: Color3, fg: Color3, onClick: () -> ()): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Size = UDim2.fromOffset(152, 36)
	b.BackgroundColor3 = bg
	b.BorderSizePixel = 0
	b.AutoButtonColor = false
	b.Font = FONT
	b.TextSize = 14
	b.TextColor3 = fg
	b.Text = textStr
	b.ZIndex = 14
	Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
	local sc = Instance.new("UIScale")
	sc.Parent = b
	b.MouseEnter:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.05 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.14), { Scale = 1 }):Play()
	end)
	b.Activated:Connect(function()
		Sfx.cue("click")
		onClick()
	end)
	b.Parent = dockBtnRow
	return b
end

local finishOpen = false
local finishMapId: string? = nil
local finishSpaceArmed = false
local finishToken = 0

local function hideFinishDock()
	finishToken += 1
	finishOpen = false
	finishSpaceArmed = false
	finishDock.Visible = false
end

local function nextFlagshipId(currentId: string?): string
	local wm = (Config :: any).WorldMap
	local list = wm and wm.Flagships
	if type(list) == "table" and #list > 0 then
		for i, entry in list do
			if entry.id == currentId then
				local need = {}
				for _, w in Config.Worlds do need[w.id] = w.need end
				for step = 0, #list - 1 do -- the next one that lets you in
					local nxt = list[(i + step) % #list + 1].id
					if (need[nxt] or 0) <= (player:GetAttribute("BunchCount") or 0) then return nxt end
				end
			end
		end
		return list[1].id
	end
	return "Lobby2"
end

local function retryFromDock()
	local mapId = finishMapId
	hideFinishDock()
	if mapId then
		player:SetAttribute("RunMap", mapId)
	end
	Juice.ResetRequested:Fire()
end

local function nextFromDock()
	local target = nextFlagshipId(finishMapId)
	hideFinishDock()
	local go = remote("GoToCourse")
	if go then
		go:FireServer(target)
	end
end

local function worldsFromDock()
	hideFinishDock()
	local startScript = script.Parent:FindFirstChild("WorldMap")
	local cmd = startScript and startScript:FindFirstChild("WorldMapCommand")
	if cmd and cmd:IsA("BindableEvent") then
		cmd:Fire("open")
	end
end

makeDockButton("Retry", "[R] RETRY", Color3.fromHex("5BF2DA"), Color3.fromHex("10242A"), retryFromDock)
makeDockButton("Next", "[SPACE] NEXT", Color3.fromHex("FFD43F"), Color3.fromHex("2B1E08"), nextFromDock)
makeDockButton("Worlds", "[M] WORLDS", Color3.fromHex("2D3342"), CREAM_TXT, worldsFromDock)

local function showFinish(e: any)
	clearBanner()
	finishToken += 1
	local my = finishToken
	finishMapId = e.mapId
	finishOpen = true
	finishSpaceArmed = false
	local isPB = e.isPB == true
	dockTime.Text = fmt(e.timeMs)
	dockTime.TextColor3 = if isPB then GOLD_TXT else CREAM_TXT
	Sfx.cue(if isPB then "pb" else "finish")
	if isPB then
		confetti()
	end
	local prev = e.prevPbMs
	if typeof(prev) == "number" then
		local d = e.timeMs - prev
		if isPB then
			dockDelta.Text = fmtDelta(d) .. "  NEW PERSONAL BEST!"
			dockDelta.TextColor3 = MINT_PACE
		else
			dockDelta.Text = fmtDelta(d) .. " vs PB"
			dockDelta.TextColor3 = if d <= 0 then MINT_PACE else CORAL_PACE
		end
	else
		dockDelta.Text = if isPB then "NEW PERSONAL BEST!" else "RUN COMPLETE"
		dockDelta.TextColor3 = if isPB then MINT_PACE else CREAM_TXT
	end
	if typeof(e.medal) == "string" then
		dockMedalBadge.Visible = true
		dockMedalBadge.BackgroundColor3 = MEDAL_COLORS[e.medal] or GOLD_TXT
		dockMedalText.Text = (MEDAL_EMOJI[e.medal] or "") .. " " .. string.upper(e.medal) .. (if e.newMedal then " NEW!" else "")
		Sfx.cue("medal")
	else
		dockMedalBadge.Visible = false
	end
	local nm = e.nextMedal
	if typeof(nm) == "table" and typeof(nm.ms) == "number" then
		dockNextMedal.Text = string.format("%s in %.2fs", string.upper(tostring(nm.name)), math.max(0, e.timeMs - nm.ms) / 1000)
	elseif e.medal == "Rainbow" then
		dockNextMedal.Text = "TOP MEDAL!"
	else
		dockNextMedal.Text = ""
	end
	local earned = if typeof(e.bananas) == "number" then e.bananas else 0
	dockReward.Text = string.format("+%d bananas   •   +%d XP", earned, e.xp or 0)
	finishDock.Visible = true
	dockScale.Scale = 0.88
	TweenService:Create(dockScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	-- Only arm Space hotkey after the finishing jump key has been released (and a brief grace).
	task.delay(0.25, function()
		if finishToken ~= my or not finishOpen then
			return
		end
		local spaceDown = UserInputService:IsKeyDown(Enum.KeyCode.Space)
		local aDown = UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonA)
		if not spaceDown and not aDown then
			finishSpaceArmed = true
		end
	end)
end

UserInputService.InputEnded:Connect(function(input: InputObject)
	if finishOpen and (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA) then
		finishSpaceArmed = true
	end
end)

UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	if not finishOpen or UserInputService:GetFocusedTextBox() then
		return
	end
	if player:GetAttribute("WorldMenuOpen") == true then
		return
	end
	local k = input.KeyCode
	if k == Enum.KeyCode.Escape or k == Enum.KeyCode.ButtonB then
		hideFinishDock()
	elseif not processed and k == Enum.KeyCode.R then
		retryFromDock()
	elseif not processed and k == Enum.KeyCode.M then
		worldsFromDock()
	elseif not processed and finishSpaceArmed and (k == Enum.KeyCode.Space or k == Enum.KeyCode.ButtonA) then
		nextFromDock()
	end
end)

local CANCEL_TEXT: { [string]: string } = {
	in_round = "Can't start a run during a tag round!",
	too_fast = "Run voided: too fast to verify",
	sync = "Run voided: out of sync",
	start_speed = "Slow down slightly at the start pad",
	guard_speed = "Run reset (out-of-bounds jump)",
	perks = "A charm was on, so that time does not count",
}

remotes:WaitForChild("SpeedrunEvent").OnClientEvent:Connect(function(e)
	local r = run
	if e.kind == "started" then
		if pendingMap ~= e.mapId and not player:GetAttribute("DuelFoe") then
			return -- stale: we reset after firing start
		end
		pendingMap, armedMap = nil, nil
		hideFinishDock()
		attempts[e.mapId] = (attempts[e.mapId] or 0) + 1
		-- align to server clock so the live timer matches the official time
		local now = workspace:GetServerTimeNow()
		local startClock = os.clock() - math.max(0, now - (e.startAt or now))
		run = {
			mapId = e.mapId,
			runId = e.runId,
			startClock = startClock,
			count = 0,
			total = e.total,
			got = {},
			pbSplits = if typeof(e.pbSplits) == "table" then e.pbSplits else nil,
			splits = {},
			delta = nil,
		}
		bananaLabel.Text = string.format("🍌 0/%d", e.total)
		tryLabel.Text = string.format("TRY #%d", attempts[e.mapId])
		Sfx.cue("start")
		Ghost.startRecording(e.mapId, startClock)
		if Ghost.has(e.mapId) then
			Ghost.startPlayback(e.mapId, startClock)
		end
	elseif e.kind == "rejected" then
		if not r or e.runId ~= r.runId or not r.got[e.name] then
			return
		end
		r.got[e.name] = nil -- server said too far: let the player grab it again
		r.count -= 1
		bananaLabel.Text = string.format("🍌 %d/%d", r.count, r.total)
		local folder = bananasOf(r.mapId)
		local b = folder and folder:FindFirstChild(e.name)
		if b and b:IsA("BasePart") then
			flying[b], pull[b] = nil, nil
			setBananaHidden(b, false)
		end
	elseif e.kind == "finished" then
		if not r or e.runId ~= r.runId then
			return
		end
		local mapId = r.mapId
		run = nil
		Ghost.commitPB(mapId, e.timeMs, e.isPB == true)
		table.clear(pull)
		splitLabel.Text = ""
		timerLabel.TextColor3 = WHITE
		timerLabel.Text = fmt(e.timeMs)
		pop(timerLabel, 1.1)
		showFinish(e)
		task.delay(2, function()
			if not (run and run.mapId == mapId) then
				setBananasVisible(mapId, true)
			end
		end)
	elseif e.kind == "cancelled" then
		-- with a runId it must be ours; without one it's a rejected start (or a legacy server)
		local stale = if e.runId ~= nil then not (r and r.runId == e.runId) else not (pendingMap or r)
		if stale then
			return -- e.g. the server confirming a reset we already did locally
		end
		clearRun()
		armedMap = nil
		local text = CANCEL_TEXT[e.reason]
		if text then
			showToast(text, RED)
		end
	end
end)

-- Instant local reset (Movement already put us upright on the pad): wipe the run and re-arm this frame
Juice.ResetFired.Event:Connect(function(mapId: string)
	clearBanner()
	hideFinishDock()
	clearRun()
	lastRootPos = nil
	if not WORLD[mapId] or player:GetAttribute("Racing") then arm(mapId) end
end)

onRemote("GoToCourse", function()
	hideFinishDock()
end)

player.CharacterAdded:Connect(function()
	clearRun()
	armedMap, lastRootPos = nil, nil
end)

-- Level/streak chip lives in Lobby Free Roam only; hidden during courses and rounds so the 3P character stays unobstructed.
local function refreshLevelVisibility()
	local inCourse = player:GetAttribute("InCourse") ~= nil
	local inRound = player:GetAttribute("InRound") == true
	levelLabel.Visible = level > 0 and not inCourse and not inRound and run == nil and player:GetAttribute("WorldMenuOpen") ~= true
end
player:GetAttributeChangedSignal("InCourse"):Connect(refreshLevelVisibility)
player:GetAttributeChangedSignal("InRound"):Connect(refreshLevelVisibility)
refreshLevelVisibility()

-- Course exit now lives inside Menu.client.luau's unified top-left drawer (no duplicate standalone HUB button).

-- Pad arming: arm on the Start pad, start the run the moment you step off it.
local lastFallReset = 0
local function updatePad(hrp: BasePart)
	local now = os.clock()
	local inCourse = player:GetAttribute("InCourse")
	local inRound = player:GetAttribute("InRound") == true
	local r = run
	local mapId: string? = if typeof(inCourse) == "string" then inCourse else nil

	-- fell off the course (or the hunt): instant local retry instead of dying
	local exploring = mapId ~= nil and WORLD[mapId] and not player:GetAttribute("Racing")
	if exploring or player:GetAttribute("DuelFoe") then -- no clock, or not ours to stop: Bunches puts you back on your feet
		if exploring and (r or armedMap) then clearRun() armedMap = nil end
		return
	end
	local refMap = if r then r.mapId else mapId
	local refStart = refMap and startOf(refMap)
	if refStart and hrp.Position.Y < refStart.Position.Y - 70 and now - lastFallReset > 1 then
		lastFallReset = now
		Juice.requestReset()
		return
	end
	if r or pendingMap then
		return
	end
	if not mapId and not inRound then
		-- not in a course: arm on any nearby Start pad (Banana Hunt pads live on tag maps)
		local maps = mapsFolder()
		if maps then
			for _, m in maps:GetChildren() do
				local s = m:FindFirstChild("Start")
				if s and s:IsA("BasePart") and m:FindFirstChild("Bananas") and (s.Position - hrp.Position).Magnitude < 12 then
					mapId = m.Name
					break
				end
			end
		end
	end
	local start = if mapId and not inRound then startOf(mapId) else nil
	if not (mapId and start) then
		if armedMap then -- walked away, or a round started (P0-1: never armed while InRound)
			armedMap = nil
			timerLabel.Text, bananaLabel.Text, tryLabel.Text = "", "", ""
		end
		return
	end
	-- world-space check: start pads are often rotated cylinders, so the part's own axes aren't "up"
	local d = hrp.Position - start.Position
	local radius = math.max(start.Size.X, start.Size.Y, start.Size.Z) / 2 + 1
	local onPad = Vector3.new(d.X, 0, d.Z).Magnitude <= radius and d.Y > -1 and d.Y < 8
	if onPad then
		if armedMap ~= mapId then
			arm(mapId)
		end
	elseif armedMap == mapId then
		armedMap, pendingMap, pendingAt = nil, mapId, now
		Juice.markRunStart()
		local ev = remote("SpeedrunStart")
		if ev then
			ev:FireServer(mapId)
		end
	end
end

RunService.Heartbeat:Connect(function()
	local r = run
	if r then
		timerLabel.Text = fmt(elapsedMs(r))
	elseif pendingMap then
		if os.clock() - pendingAt > 4 then -- start never confirmed (lost / rejected silently): let them re-arm
			clearRun()
		else
			timerLabel.Text = fmt(math.floor((os.clock() - pendingAt) * 1000)) -- zero-lag clock until `started`
		end
	end
	-- Movement reads RunMap for instant R resets
	local runMap = if r then r.mapId else armedMap or pendingMap
	if player:GetAttribute("RunMap") ~= runMap then
		player:SetAttribute("RunMap", runMap)
	end

	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not (hrp and hrp:IsA("BasePart")) then
		lastRootPos = nil
		return
	end
	local pos = hrp.Position
	if r then
		local prev = lastRootPos
		sweep(r, if prev and (pos - prev).Magnitude < 60 then prev else pos, pos)
	end
	updateFlying(pos)
	lastRootPos = pos
	updatePad(hrp)
end)

-- Live speedometer at the right rim: players learn which moves gain speed by watching it (flow-study #5)
local dot = Instance.new("Frame")
dot.Name = "Crosshair"
dot.AnchorPoint = Vector2.new(0.5, 0.5)
dot.Position = UDim2.fromScale(0.5, 0.5)
dot.Size = UDim2.fromOffset(4, 4)
dot.BorderSizePixel = 0
dot.BackgroundColor3 = WHITE
Instance.new("UICorner", dot).CornerRadius = UDim.new(0.5, 0)
local outline = Instance.new("UIStroke")
outline.Thickness = 1.5
outline.Color = Color3.fromRGB(40, 0, 60)
outline.Parent = dot
dot.Parent = gui

local speedo = label("Speed", UDim2.fromScale(0.916, 0.511), UDim2.fromScale(0.08, 0.03), Color3.fromRGB(255, 225, 90))
speedo.TextTransparency = 0.15
speedo.Text = ""
speedo.Visible = false

local function updateCrosshair()
	dot.Visible = player:GetAttribute("FirstPerson") ~= false
end
player:GetAttributeChangedSignal("FirstPerson"):Connect(updateCrosshair)
updateCrosshair()

-- Per-frame: round timer, countdown, bomb fuse, proximity heartbeat, screen edges, wallet count-up, speedo
local MODE_NAMES: { [string]: string } = { Classic = "🏃 CLASSIC TAG", Infection = "🧟 INFECTION", BananaBomb = "💣 BANANA BOMB" }
local lastCount = 0
local goUntil = 0
local nextTick = 0
local nextBeat = 0
RunService.RenderStepped:Connect(function(dt: number)
	local clock = os.clock()
	local now = workspace:GetServerTimeNow()
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local root: BasePart? = if hrp and hrp:IsA("BasePart") then hrp else nil
	if root then
		local v = root.AssemblyLinearVelocity
		local sp = math.floor(Vector3.new(v.X, 0, v.Z).Magnitude + 0.5)
		local showSpeed = sp >= 12
		speedo.Visible = showSpeed
		speedo.Text = if showSpeed then tostring(sp) else ""
		speedo.TextColor3 = if sp > 32 then Color3.fromHSV(math.clamp(0.15 - (sp - 32) / 300, 0, 0.15), 0.7, 1) else WHITE
	else
		speedo.Visible = false
		speedo.Text = ""
	end
	local left = math.max(0, round.endsAt - now)
	local mode = MODE_NAMES[round.mode] or ""
	if not Config.TagEnabled then
		roundLabel.Text = ""
	elseif round.phase == "playing" then
		roundLabel.Text = string.format("%s  •  %d:%02d", mode, left // 60, left % 60)
	elseif round.phase == "results" then
		roundLabel.Text = "ROUND OVER"
	elseif #Players:GetPlayers() < 2 then
		roundLabel.Text = "Tag needs 2+ players  •  hop in a portal to speedrun 🍌"
	elseif left <= 0 then -- the server is picking the arena; never show "Next round in 0"
		roundLabel.Text = "Round starting…  •  hop in a portal to speedrun 🍌"
	else
		roundLabel.Text = string.format("Next round in %d  •  hop in a portal to speedrun 🍌", math.ceil(left))
	end
	local pu = player:GetAttribute("Powerup")
	local puEnd = player:GetAttribute("PowerupEndsAt")
	local hasPop = player:GetAttribute("PeelPop") ~= nil
	powerLabel.Text = if not hasPop and typeof(pu) == "string" and typeof(puEnd) == "number"
		then string.format("%s %.1fs", POWER_NAMES[pu] or "", math.max(0, puEnd - now))
		else ""

	local joined = amParticipant()
	local amIt = table.find(round.taggers, player.UserId) ~= nil
	local elim = round.eliminated
	local out = elim ~= nil and table.find(elim, player.UserId) ~= nil

	-- 3-2-1 before tags count
	local startsAt = round.startsAt
	if joined and startsAt and startsAt > now then
		local n = math.ceil(startsAt - now)
		if n ~= lastCount then
			lastCount = n
			countdownLabel.Text = tostring(n)
			countdownLabel.TextColor3 = YELLOW
			pop(countdownLabel, 2)
			Sfx.cue("countdown")
		end
	elseif lastCount > 0 then
		lastCount = 0
		countdownLabel.Text, countdownLabel.TextColor3 = "GO!", GREEN
		pop(countdownLabel, 2.4)
		Sfx.cue("go")
		goUntil = clock + 0.7
	elseif countdownLabel.Text ~= "" and clock > goUntil then
		countdownLabel.Text = ""
	end

	-- Banana Bomb fuse
	local bombEnds = round.bombEndsAt
	local fuse = if round.phase == "playing" and round.mode == "BananaBomb" and bombEnds then bombEnds - now else 0
	if fuse > 0 then
		fuseLabel.Text = string.format("💣 %.1f", fuse)
		fuseLabel.TextColor3 = Color3.fromRGB(255, 220, 80):Lerp(RED, math.clamp(1 - fuse / 10, 0, 1))
		if joined and not out and clock >= nextTick then
			nextTick = clock + (if fuse < 2 then 0.25 elseif fuse < 5 then 0.5 else 1)
			Sfx.cue("bombTick", if fuse < 5 then 1.15 else 1, if amIt then 1.4 else 0.7)
		end
	else
		fuseLabel.Text = ""
	end

	-- proximity heartbeat: a runner within 60 studs of IT
	if round.phase == "playing" and joined and not amIt and not out and root and not (startsAt and startsAt > now) then
		local nearest = math.huge
		for _, id in round.taggers do
			local p = Players:GetPlayerByUserId(id)
			local c = p and p.Character
			local tr = c and c:FindFirstChild("HumanoidRootPart")
			if tr and tr:IsA("BasePart") then
				nearest = math.min(nearest, (tr.Position - root.Position).Magnitude)
			end
		end
		if nearest < 60 and clock >= nextBeat then
			local k = 1 - nearest / 60
			nextBeat = clock + 0.85 - 0.5 * k
			Sfx.cue("heartbeat", 1, 0.5 + 0.8 * k)
			flashEdge(RED, 0.1 + 0.3 * k)
		end
	end

	-- screen edges
	edgeAlpha *= math.exp(-5 * dt)
	for _, f in edges do
		f.BackgroundColor3 = edgeColor
		f.BackgroundTransparency = 1 - edgeAlpha
	end

	-- wallet count-up
	shownWallet += (wallet - shownWallet) * (1 - math.exp(-8 * dt))
	if math.abs(wallet - shownWallet) < 0.5 then
		shownWallet = wallet
	end
	local w = math.floor(shownWallet + 0.5)
	if w ~= shownInt and level > 0 then
		shownInt = w
		levelLabel.Text = string.format("LVL %d   🍌 %d   🔥 %d day streak", level, w, streak)
	end
	refreshLevelVisibility()
end)
