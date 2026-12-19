--!strict
-- Everything you can open, collect and wear: skins, free gifts, the daily crate (in the lobby and on screen) and the Banana Finder.
-- Opened from the menu bar (Menu.client, PanelCommand), from the lobby's stands and crate, or with F in a world.
-- State comes from RewardService; nothing here decides anything, it only shows it.
local AdService = game:GetService("AdService")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")) :: any
local Skins = require(ReplicatedStorage.Shared:WaitForChild("Skins"))
local Poses = require(ReplicatedStorage.Shared:WaitForChild("Poses"))
local Cutaway = require(script.Parent:WaitForChild("Cutaway")) :: any
local Pop = require(script.Parent:WaitForChild("Pop"))
local Sfx = require(script.Parent:WaitForChild("Sfx")) :: any
local UI = require(script.Parent:WaitForChild("UIStyle"))
local BodyPose = require(script.Parent:WaitForChild("BodyPose"))
local new, C = Pop.new, Config.Rewards
local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local buyRemote = remotes:WaitForChild("ShopBuy") :: RemoteEvent
local send, recv = remotes:WaitForChild("Rewards") :: RemoteEvent, remotes:WaitForChild("RewardState") :: RemoteEvent

local S: any = nil -- last state
local function now(): number return workspace:GetServerTimeNow() end
local function clock(s: number): string
	s = math.max(0, math.ceil(s))
	return ("%d:%02d"):format(s // 60, s % 60)
end
local function commas(n: number): string
	local s = tostring(math.floor(n))
	return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end
-- how far into this gift round, and which gifts can be taken
local function giftTime(): (number, (number) -> boolean)
	if not S then return 0, function() return false end end
	local t = now() - S.gifts.start
	local fresh = t // C.GiftRound ~= S.gifts.round
	t %= C.GiftRound
	return t, function(i) return not fresh and S.gifts.claimed[i] == true end
end
local function giftsReady(): number
	local t, taken = giftTime()
	local n = 0
	for i, g in C.Gifts do if t >= g.at and not taken(i) then n += 1 end end
	return n
end

local hud = Pop.screen("PopRun", 12)
local function glassCard(o: GuiObject, r: number)
	o.BackgroundColor3 = Pop.CARD
	Pop.round(o, r)
	return Pop.edge(o)
end

---------------------------------------------------------------- reward pop-up: what you just got, big, once
local prize = Pop.screen("PopPrize", 50)
prize.Enabled = false
local dark = new("TextButton", { Text = "", AutoButtonColor = false, Modal = true, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("2E2450"), BackgroundTransparency = 0.3 }, prize)
local rays = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.44), Size = UDim2.fromOffset(10, 10) }, prize)
for i = 1, 12 do
	local r = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(90, 2400), Rotation = i * 15, BackgroundColor3 = Pop.GOLD, BackgroundTransparency = 0.86 }, rays)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }, r)
end
RunService.RenderStepped:Connect(function(dt: number) if prize.Enabled then rays.Rotation += dt * 14 end end)
local stage = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, prize)
local queue: { () -> () } = {}
local showing = false
local function runQueue()
	if showing then return end
	showing = true
	while #queue > 0 do
		prize.Enabled = true
		local ok, err = pcall(table.remove(queue, 1) :: () -> ()) -- a broken show must not leave the screen dark
		if not ok then warn("[Rewards]", err) end
		stage:ClearAllChildren()
		prize.Enabled = false
	end
	showing = false
end
local function waitClick(t: number) -- a tap moves on, or it moves on by itself
	local done = false
	local c = dark.Activated:Connect(function() done = true end)
	local t0 = os.clock()
	while not done and os.clock() - t0 < t do task.wait() end
	c:Disconnect()
end
local function card(icon: string, text: string, x: number)
	local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, x, 0.45, 0), Size = UDim2.fromOffset(196, 236), Rotation = -14 }, stage)
	Pop.glass(f, 22, 0.05)
	local sc = new("UIScale", { Scale = 0 }, f)
	Pop.icon(f, icon, UDim2.fromOffset(150, 150), { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14) })
	Pop.text(f, text, 34, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.new(1, 0, 0, 40), TextColor3 = Pop.GOLD })
	Pop.tween(sc, 0.45, { Scale = 1 })
	Pop.tween(f, 0.6, { Rotation = 0 }, Enum.EasingStyle.Elastic)
end
local function title(text: string, y: number, size: number, color: Color3)
	local l = Pop.text(stage, text, size, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, y), Size = UDim2.new(1, 0, 0, size + 10), TextColor3 = color }, true)
	local sc = new("UIScale", { Scale = 2.2 }, l)
	Pop.tween(sc, 0.3, { Scale = 1 })
end
local function got(e: any)
	local n = (if e.bananas then 1 else 0) + (if e.finders then 1 else 0)
	local x = if n == 2 then -112 else 0
	if e.bananas then card("Banana", "+" .. commas(e.bananas), x) end
	if e.finders then card("Finder", "+" .. e.finders, if n == 2 then 112 else 0) end
end
local function crateShow(e: any)
	local box = Pop.icon(stage, "Crate", UDim2.fromOffset(300, 300), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, -0.3) })
	Pop.tween(box, 0.5, { Position = UDim2.fromScale(0.5, 0.45) }, Enum.EasingStyle.Bounce)
	title("DAILY CRATE", 0.13, 58, Pop.GOLD)
	task.wait(0.6)
	for k = 1, 3 do -- three knocks from inside, each bigger
		Sfx.cue("rattle", 0.8 + k * 0.15)
		for _, r in { 5, -5, 4, -4, 0 } do
			Pop.tween(box, 0.05, { Rotation = r * k, Size = UDim2.fromOffset(300 + 16 * k, 300 + 16 * k) }, Enum.EasingStyle.Sine)
			task.wait(0.05)
		end
		task.wait(0.28 - k * 0.06)
	end
	Sfx.cue("burst")
	local flash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Pop.WHITE, ZIndex = 9 }, stage)
	box:Destroy()
	Pop.tween(flash, 0.5, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
	Pop.confetti(0.5, 0.45, 70)
	got(e)
	title(if e.day == 7 then "DAY 7! BIG ONE!" else ("DAY %d"):format(e.day), 0.8, 46, Pop.WHITE)
	Pop.text(stage, "Come back tomorrow for a bigger crate", 22, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.88) })
	waitClick(4.5)
end
local function skinShow(e: any)
	local s = Skins.ById[e.id]
	if not s then return end
	Sfx.cue("win")
	title("NEW CHARACTER!", 0.12, 60, Pop.GOLD)
	local f = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.47), Size = UDim2.fromOffset(420, 470) }, stage)
	Pop.figure(f, e.id, 70)
	Pop.confetti(0.5, 0.4, 80)
	title(s.name, 0.83, 52, Pop.RARITY[s.rarity])
	Pop.text(stage, s.line, 24, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.91) })
	waitClick(6)
end

---------------------------------------------------------------- skins
local skinPanel = Pop.panel("Skins", "SKINS", Vector2.new(860, 540))
local chosen = Skins.DEFAULT
local left = new("Frame", { Size = UDim2.new(0, 300, 1, 0) }, skinPanel.body)
glassCard(left, 14)
local rarityText = Pop.text(left, "", 16, { Position = UDim2.fromOffset(0, 10), ZIndex = 3 })
local holder = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 1, -186) }, left)
local nameText = Pop.text(left, "", 28, { Position = UDim2.new(0, 0, 1, -158) })
local lineText = Pop.text(left, "", 16, { Position = UDim2.new(0, 14, 1, -120), Size = UDim2.new(1, -28, 0, 44), TextWrapped = true, TextColor3 = Pop.SUB })
local buy = Pop.button(left, { name = "Buy", text = " ", size = UDim2.new(1, -28, 0, 52), textSize = 22, props = { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14) }, onClick = function()
	send:FireServer("skin", chosen)
end })
-- some skins also come with a pass: Robux on the right, bananas on the left
local passOf: { [string]: any } = {}
for _, p in Config.Shop.Passes do if p.id > 0 then passOf[p.key] = p end end
local robuxBuy = Pop.button(left, { name = "BuyRobux", text = " ", size = UDim2.new(0.5, -18, 0, 52), textSize = 20, props = { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -14), Visible = false }, onClick = function()
	local s = Skins.ById[chosen]
	if s.pass then buyRemote:FireServer("pass", s.pass) end
end })
local grid = new("ScrollingFrame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(316, 0), Size = UDim2.new(1, -316, 1, 0), ScrollBarThickness = 6, ScrollBarImageColor3 = Pop.EDGE, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, skinPanel.body)
new("UIGridLayout", { CellSize = UDim2.fromOffset(154, 190), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6) }, grid)
local cards: { [string]: any } = {}
local function showSkin(id: string)
	local s = Skins.ById[id]
	if not s or not S then return end
	if chosen ~= id or #holder:GetChildren() == 0 then
		holder:ClearAllChildren()
		Pop.figure(holder, id, 40)
	end
	chosen = id
	local mine = S.skins[id]
	rarityText.TextColor3, rarityText.Text = Pop.RARITY[s.rarity], string.upper(s.rarity)
	nameText.Text = s.name
	lineText.Text = if mine or not s.earnText then s.line else s.earnText .. (if s.cost then ", or buy" else "")
	if S.skin == id or (S.skin == "" and id == Skins.DEFAULT) then
		buy.Text = "WEARING"
		Pop.paint(buy, "secondary")
	elseif mine then
		buy.Text = "WEAR IT"
		Pop.paint(buy, "primary")
	else
		buy.Text = "🍌 " .. commas(s.cost or 0)
		Pop.paint(buy, if S.bananas >= (s.cost or 0) then "success" else "secondary")
	end
	local pass = if mine or not s.pass then nil else passOf[s.pass]
	robuxBuy.Visible = pass ~= nil
	buy.Size = if pass then UDim2.new(0.5, -18, 0, 52) else UDim2.new(1, -28, 0, 52)
	buy.AnchorPoint, buy.Position = if pass then Vector2.new(0, 1) else Vector2.new(0.5, 1), if pass then UDim2.new(0, 14, 1, -14) else UDim2.new(0.5, 0, 1, -14)
	if pass then robuxBuy.Text = "R$ " .. pass.robux end
	for k, c in cards do c.stroke.Color, c.stroke.Thickness = if k == id then Pop.AQUA else Pop.EDGE, if k == id then 3 else 1.5 end
end
for i, s in Skins.List do
	local b = new("TextButton", { Name = s.id, Text = "", AutoButtonColor = false, LayoutOrder = i }, grid)
	local stroke = glassCard(b, 14)
	local f = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -34), Position = UDim2.fromOffset(0, 6) }, b)
	Pop.figure(f, s.id)
	Pop.text(b, s.name, 17, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -7), TextColor3 = Pop.RARITY[s.rarity] })
	local lock = Pop.icon(b, "Lock", UDim2.fromOffset(40, 40), { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -5, 0, 5), ZIndex = 3 })
	cards[s.id] = { lock = lock, stroke = stroke }
	UI.feel(b)
	b.Activated:Connect(function()
		Sfx.cue("click")
		showSkin(s.id)
	end)
end
skinPanel.onOpen = function() if S then showSkin(if S.skin ~= "" then S.skin else Skins.DEFAULT) end end
local function openSkin(id: string)
	skinPanel.open()
	showSkin(id)
end

---------------------------------------------------------------- poses: what you do when you get a bunch. TRY shows it on you, right here
local posePanel = Pop.panel("Poses", "BUNCH POSES", Vector2.new(860, 520))
local poseCards: { [string]: any } = {}
do
	local g = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, posePanel.body)
	new("UIGridLayout", { CellSize = UDim2.fromOffset(264, 204), CellPadding = UDim2.fromOffset(14, 14), SortOrder = Enum.SortOrder.LayoutOrder }, g)
	local function try(id: string)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root or Cutaway.busy() or player:GetAttribute("Ride") then Sfx.cue("nope") return end
		posePanel.close()
		Cutaway.play(function(setView)
			player:SetAttribute("Pose", id)
			local f, p = root.CFrame.LookVector, root.Position
			f = Vector3.new(f.X, 0, f.Z).Unit
			setView(function(t) return CFrame.lookAt(p + CFrame.Angles(0, 0.5 - t * 0.25, 0) * f * 10 + Vector3.yAxis * 1.4, p + Vector3.yAxis * 0.8), 48 end)
			Cutaway.wait(2.8)
			player:SetAttribute("Pose", nil)
		end)
		posePanel.open()
	end
	for i, p in Poses.List do
		local f = new("Frame", { LayoutOrder = i }, g)
		local edge = glassCard(f, 16)
		local pic = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(4, 6), Size = UDim2.fromOffset(116, 136) }, f)
		Pop.figure(pic, Skins.DEFAULT, nil, p.id)
		local words = { TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true }
		local function say(text: string, size: number, y: number, h: number, color: Color3?): TextLabel
			local l = Pop.text(f, text, size, { Position = UDim2.fromOffset(122, y), Size = UDim2.new(1, -130, 0, h) })
			for k, v in words do (l :: any)[k] = v end
			if color then l.TextColor3 = color end
			return l
		end
		say(string.upper(p.rarity), 13, 14, 16, Pop.RARITY[p.rarity])
		say(p.name, 22, 32, 48)
		local sub = say(p.line, 15, 82, 56, Pop.SUB)
		Pop.button(f, { name = "Try", text = "TRY", style = "secondary", size = UDim2.fromOffset(84, 46), props = { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -12) }, onClick = function() task.spawn(try, p.id) end })
		local b = Pop.button(f, { name = "Get", text = " ", size = UDim2.new(1, -116, 0, 46), props = { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -12) }, onClick = function() send:FireServer("pose", p.id) end })
		poseCards[p.id] = { edge = edge, b = b, sub = sub, p = p }
	end
end
local function paintPoses()
	if not (S and S.poses) then return end
	for id, c in poseCards do
		local mine, on = S.poses[id] == true, S.pose == id
		c.edge.Color, c.edge.Thickness = if on then Pop.AQUA else Pop.EDGE, if on then 3 else 1.5
		c.b.Text = if on then "USING" elseif mine then "USE IT" else "🍌 " .. commas(c.p.cost or 0)
		Pop.paint(c.b, if on then "secondary" elseif mine then "primary" elseif S.bananas >= (c.p.cost or 0) then "success" else "secondary")
		c.sub.Text = if mine or not c.p.earnText then c.p.line else c.p.earnText .. ", or buy"
	end
end
posePanel.onOpen = paintPoses

---------------------------------------------------------------- free stuff: crate strip + timed gifts
local freePanel = Pop.panel("Free", "FREE STUFF", Vector2.new(820, 520))
local strip = new("Frame", { Size = UDim2.new(1, 0, 0, 186) }, freePanel.body)
glassCard(strip, 14)
Pop.icon(strip, "Crate", UDim2.fromOffset(146, 146), { Position = UDim2.fromOffset(10, 20), Rotation = -6 })
Pop.text(strip, "DAILY CRATE", 22, { Position = UDim2.fromOffset(168, 14), Size = UDim2.fromOffset(300, 28), TextXAlignment = Enum.TextXAlignment.Left })
local days = {}
for i = 1, 7 do
	local f = new("Frame", { Position = UDim2.fromOffset(168 + (i - 1) * 60, 52), Size = UDim2.fromOffset(54, 62), BackgroundColor3 = Color3.fromHex("2E3444") }, strip)
	Pop.round(f, 12)
	local e = Pop.edge(f)
	local pic = Pop.icon(f, if i == 7 then "Crate" else "Banana", UDim2.fromOffset(40, 36), { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4) })
	Pop.text(f, "DAY " .. i, 12, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -2), TextColor3 = Pop.SUB })
	days[i] = { f = f, e = e, pic = pic }
end
local crateNote = Pop.text(strip, "", 16, { Position = UDim2.fromOffset(168, 126), Size = UDim2.fromOffset(420, 44), TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, TextColor3 = Pop.SUB })
local openCrate = Pop.button(strip, { name = "OpenCrate", text = "OPEN", size = UDim2.fromOffset(150, 60), textSize = 24, props = { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16) }, onClick = function()
	if S and S.crate.ready then
		freePanel.close()
		send:FireServer("crate")
	else
		Sfx.cue("nope")
	end
end })
Pop.text(freePanel.body, "Gifts for hanging out", 17, { Position = UDim2.fromOffset(4, 198), Size = UDim2.new(1, 0, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Pop.SUB })
local giftRow = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 230), Size = UDim2.new(1, 0, 0, 186) }, freePanel.body)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center }, giftRow)
local giftCards = {}
for i, g in C.Gifts do
	local f = new("Frame", { Size = UDim2.fromOffset(118, 184), LayoutOrder = i }, giftRow)
	glassCard(f, 14)
	local icon = Pop.icon(f, "Gift", UDim2.fromOffset(84, 84), { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8) })
	local what = if g.bananas and g.finders then ("%d + finder"):format(g.bananas) elseif g.bananas then ("🍌 %d"):format(g.bananas) else ("%d finder"):format(g.finders)
	Pop.text(f, what, 15, { Position = UDim2.fromOffset(0, 98), TextColor3 = Pop.GOLD })
	local b = Pop.button(f, { name = "Claim" .. i, text = "0:00", style = "secondary", size = UDim2.new(1, -16, 0, 44), textSize = 17, props = { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8) }, onClick = function()
		local t, taken = giftTime()
		if t >= g.at and not taken(i) then send:FireServer("gift", i) else Sfx.cue("nope") end
	end })
	giftCards[i] = { b = b, icon = icon }
	Pop.nag(f, function()
		local t, taken = giftTime()
		return freePanel.isOpen and S ~= nil and t >= g.at and not taken(i)
	end)
end

---------------------------------------------------------------- Banana Finder
local finderUntil = 0
local tags: { [BasePart]: Frame } = {} -- on the screen, not in the world: they must show through everything
local function clearTags()
	for _, g in tags do g:Destroy() end
	table.clear(tags)
end
local function bananas(): { BasePart }
	local id = player:GetAttribute("InCourse")
	local maps = workspace:FindFirstChild("Maps")
	local map = maps and typeof(id) == "string" and maps:FindFirstChild(id)
	local out = {}
	local f = map and map:FindFirstChild("Bananas")
	for _, b in (if f then f:GetChildren() else {}) :: { Instance } do
		if b:IsA("BasePart") and not b:GetAttribute("Ghost") then table.insert(out, b) end
	end
	return out
end
local shop = Pop.panel("Finder", "BANANA FINDER", Vector2.new(560, 390))
local finderBtn = new("TextButton", { Name = "Finder", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 118), Size = UDim2.fromOffset(104, 38), Visible = false }, hud)
Pop.glass(finderBtn, 19, 0.24)
UI.feel(finderBtn)
local finderText = Pop.text(finderBtn, "", 18, { Size = UDim2.fromScale(1, 1) })
-- The purse, beside it: what you have to spend, and every payout as it lands. The lobby's level chip is hidden in a world, so nobody saw
-- bananas arrive (owner, 2026-12-19: "nobody can tell how you get them").
local purse = new("Frame", { Name = "Purse", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -126, 0, 118), Size = UDim2.fromOffset(0, 38), AutomaticSize = Enum.AutomaticSize.X, Visible = false }, hud)
Pop.glass(purse, 19, 0.24)
new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 14) }, purse)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, purse)
Pop.icon(purse, "Banana", UDim2.fromOffset(28, 28), { LayoutOrder = 1 })
local purseText = Pop.text(purse, "", 18, { Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, TextColor3 = Pop.GOLD, LayoutOrder = 2 })
local purseScale = new("UIScale", {}, purse)
local function gain(n: number)
	if not purse.Visible then return end
	local l = Pop.text(hud, "+" .. commas(n), 24, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -134, 0, 184), Size = UDim2.fromOffset(160, 30), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Pop.GOLD }, true)
	Pop.tween(l, 0.75, { Position = UDim2.new(1, -134, 0, 158) }, Enum.EasingStyle.Quad).Completed:Once(function() l:Destroy() end)
	purseScale.Scale = 1.25
	Pop.tween(purseScale, 0.35, { Scale = 1 })
end
local function useFinder()
	if not S or os.clock() < finderUntil then return end
	if S.finders > 0 then send:FireServer("finder") else shop.toggle() end
end
finderBtn.Activated:Connect(useFinder)
Pop.icon(shop.body, "Finder", UDim2.fromOffset(150, 150), { Position = UDim2.fromOffset(4, 4), Rotation = -8 })
Pop.text(shop.body, "Can't find one? See every bunch you are missing in this world, right through the walls, for 90 seconds.", 19, { Position = UDim2.fromOffset(170, 14), Size = UDim2.new(1, -176, 0, 120), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left })
Pop.button(shop.body, { name = "BuyFinder", text = "🍌 " .. C.FinderCost, size = UDim2.new(0.48, 0, 0, 56), textSize = 22, props = { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1) }, onClick = function() send:FireServer("buyFinder") end })
for _, p in Config.Shop.Products do
	if p.finders and p.id > 0 then
		Pop.button(shop.body, { name = "BuyFinderRobux", text = "R$ " .. p.robux, size = UDim2.new(0.48, 0, 0, 56), textSize = 22, props = { AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1) }, onClick = function() buyRemote:FireServer("product", p.key) end })
	end
end
local adBtn = Pop.button(shop.body, { name = "Ad", text = "WATCH AD: 1 FINDER", style = "success", size = UDim2.new(1, 0, 0, 52), textSize = 18, props = { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -66), Visible = false }, onClick = function()
	shop.close()
	send:FireServer("ad")
end })
shop.onOpen = function() -- ask only now: an ad that is fetched and not offered is wasted
	adBtn.Visible = false
	if not (S and S.finderProduct) then return end
	task.spawn(function()
		local ok, r = pcall(function() return (AdService :: any):GetAdAvailabilityNowAsync((Enum :: any).AdFormat.RewardedVideo) end)
		if ok and r and r.AdAvailabilityResult == (Enum :: any).AdAvailabilityResult.IsAvailable and shop.isOpen then adBtn.Visible = true end
	end)
end

local command = new("BindableEvent", { Name = "PanelCommand" }, script)
command.Event:Connect(function(name) if name == "Skins" then skinPanel.toggle() elseif name == "Free" then freePanel.toggle() elseif name == "Poses" then posePanel.toggle() end end)

local function finderLabel() finderText.Text = "🔍 " .. (if os.clock() < finderUntil then clock(finderUntil - os.clock()) elseif S then "x" .. S.finders else "") end
local function paint()
	if not S then return end
	for _, p in { skinPanel, freePanel, posePanel, shop } do p.wallet.Text = "🍌 " .. commas(S.bananas) end
	purseText.Text = commas(S.bananas)
	local afford = false
	for _, s in Skins.List do
		cards[s.id].lock.Visible = not S.skins[s.id]
		if not S.skins[s.id] and s.cost and S.bananas >= s.cost then afford = true end
	end
	player:SetAttribute("SkinReady", afford or nil) -- the menu bar's red dots
	if skinPanel.isOpen then showSkin(chosen) end
	for i, d in days do
		local done, today = i < S.crate.index or (i == S.crate.index and not S.crate.ready), i == S.crate.index and S.crate.ready
		d.e.Color, d.e.Thickness = if today then Pop.GOLD elseif done then Pop.MINT else Pop.EDGE, if today then 3 else 1.5
		d.pic.ImageTransparency = if done then 0.6 else 0
	end
	crateNote.Text = if S.crate.ready then "Today's crate is here. Open it!" else ("Opened. The next one lands in %dh %02dm."):format((86400 - os.time() % 86400) // 3600, (86400 - os.time() % 86400) % 3600 // 60)
	Pop.paint(openCrate, if S.crate.ready then "primary" else "secondary")
	openCrate.Text = if S.crate.ready then "OPEN" else "DONE"
	finderLabel()
end
recv.OnClientEvent:Connect(function(s: any)
	local had = if S then S.finders else s.finders
	local purseWas = if S then S.bananas else s.bananas
	S = s
	paint()
	paintPoses()
	local e = s.event
	if not e and s.bananas > purseWas then gain(s.bananas - purseWas) end -- gifts and crates have their own big show
	if not e then
		if s.finders > had and shop.isOpen then -- one bought with Robux (or an ad) just landed
			shop.close()
			Sfx.cue("shower")
		end
		return
	end
	if e.kind == "poor" then
		Sfx.cue("nope")
		local l = Pop.text(hud, ("You need %s bananas"):format(commas(e.need or 0)), 30, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.2), TextColor3 = Pop.CORAL }, true)
		hud.DisplayOrder = 40
		Pop.tween(l, 1.6, { Position = UDim2.fromScale(0.5, 0.15), TextTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Once(function()
			l:Destroy()
			hud.DisplayOrder = 12
		end)
	elseif e.kind == "finder" then
		finderUntil = os.clock() + C.FinderTime
		Sfx.cue("powerup")
	elseif e.kind == "got" then
		shop.close()
		Sfx.cue("shower")
	else
		if skinPanel.isOpen and e.kind == "skin" then skinPanel.close() end
		if e.kind == "pose" then
			local p = Poses.ById[e.id]
			Sfx.cue("win")
			local l = Pop.text(hud, "NEW POSE: " .. string.upper(p.name), 40, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.24), TextColor3 = Pop.RARITY[p.rarity] }, true)
			Pop.confetti(0.5, 0.24, 30)
			task.delay(2.6, function() l:Destroy() end)
			return
		end
		table.insert(queue, function()
			if e.kind == "crate" then
				crateShow(e)
			elseif e.kind == "skin" then
				skinShow(e)
			else
				Sfx.cue("burst")
				title("FREE GIFT!", 0.16, 58, Pop.GOLD)
				Pop.confetti(0.5, 0.45, 40)
				got(e)
				waitClick(2.4)
			end
		end)
		task.spawn(runQueue)
	end
end)
send:FireServer("hello")

-- once a tenth of a second: timers, what may be seen, the finder's tags
task.spawn(function()
	while true do
		local busy = player:GetAttribute("WorldMenuOpen") or player:GetAttribute("TitleOrbit") or player:GetAttribute("Intro") or player:GetAttribute("StageIntro") or player:GetAttribute("PopOpen") or player:GetAttribute("MenuOpen")
		local run = not busy and player:GetAttribute("InCourse") ~= nil and not player:GetAttribute("Racing") and not player:GetAttribute("Cutscene")
		finderBtn.Visible = run and S ~= nil
		purse.Visible = finderBtn.Visible
		if S then
			local t, taken = giftTime()
			for i, g in C.Gifts do
				local c = giftCards[i]
				local ready, done = t >= g.at and not taken(i), taken(i)
				local text = if done then "GOT IT" elseif ready then "CLAIM" else clock(g.at - t)
				if c.b.Text ~= text then
					c.b.Text = text
					Pop.paint(c.b, if ready then "primary" else "secondary")
					c.icon.ImageTransparency = if done then 0.6 else 0
				end
			end
			player:SetAttribute("FreeReady", if S.crate.ready or giftsReady() > 0 then true else nil)
			finderLabel()
		end
		if os.clock() < finderUntil and run then
			local seen: { [BasePart]: boolean } = {}
			local eye = workspace.CurrentCamera.CFrame.Position
			for _, b in bananas() do
				seen[b] = true
				local g = tags[b]
				if not g then
					g = new("Frame", { Name = "FinderTag", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(52, 70), Visible = false, ZIndex = 0 }, hud) :: Frame
					Pop.icon(g, "Bunch", UDim2.fromOffset(52, 50))
					Pop.text(g, "", 16, { Name = "D", Position = UDim2.fromOffset(0, 48) }, true)
					tags[b] = g
				end
				(g :: any).D.Text = ("%d m"):format((b.Position - eye).Magnitude / 4)
			end
			for b, g in tags do
				if not seen[b] then
					g:Destroy()
					tags[b] = nil
				end
			end
		elseif next(tags) then
			clearTags()
		end
		task.wait(0.1)
	end
end)

RunService.RenderStepped:Connect(function()
	if not next(tags) then return end
	local cam = workspace.CurrentCamera
	for b, g in tags do
		local p, on = cam:WorldToViewportPoint(b.Position)
		g.Visible, g.Position = on, UDim2.fromOffset(p.X, p.Y + 3 * math.sin(os.clock() * 4 + b.Position.X))
	end
end)

---------------------------------------------------------------- the lobby: skins stand about being themselves, the crate sits on its plinth
type Stand = { rig: BodyPose.Rig, model: Model, mode: string, t: number }
local stands: { Stand } = {}
local POSES = { "ground", "point", "cheer" }
local function prompt(parent: Instance, text: string, what: string, go: () -> ())
	local p = Instance.new("ProximityPrompt")
	p.ActionText, p.ObjectText, p.RequiresLineOfSight, p.MaxActivationDistance, p.HoldDuration, p.Parent = text, what, false, 12, 0, parent
	p.Triggered:Connect(function() go() end)
	return p
end
local function addStand(pad: Instance)
	local i = pad:GetAttribute("Index") :: number
	local at = pad:GetAttribute("Stand") :: CFrame
	local s = Skins.List[i]
	if not s or not at then return end
	local rig = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("PeelRig"):Clone() :: Model
	rig.Name = "Stand_" .. s.id
	rig:PivotTo(at * CFrame.new(0, 3, 0))
	Skins.dress(rig, s.id)
	rig.Parent = pad
	local r = BodyPose.rig(rig)
	if r then table.insert(stands, { rig = r, model = rig, mode = POSES[(i - 1) % 3 + 1], t = i * 1.7 }) end
	local g = new("BillboardGui", { Adornee = pad, StudsOffsetWorldSpace = (pad :: BasePart).CFrame:VectorToObjectSpace(Vector3.new(0, 8.4, 0)), Size = UDim2.fromScale(9, 2.6), MaxDistance = 120, LightInfluence = 0 }, pad)
	local n = Pop.text(g, s.name, 20, { Size = UDim2.fromScale(1, 0.6), TextScaled = true }, true)
	n.TextColor3 = Pop.RARITY[s.rarity]
	Pop.text(g, s.rarity, 14, { Position = UDim2.fromScale(0, 0.6), Size = UDim2.fromScale(1, 0.36), TextScaled = true })
	prompt(pad, "Look", s.name, function() openSkin(s.id) end)
end
CollectionService:GetInstanceAddedSignal("SkinStand"):Connect(function(p) task.defer(addStand, p) end)
for _, p in CollectionService:GetTagged("SkinStand") do task.spawn(addStand, p) end
RunService.PreSimulation:Connect(function(dt: number)
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, s in stands do
		if (s.model:GetPivot().Position - eye).Magnitude < 130 then
			BodyPose.apply(s.rig, s.mode, { t = os.clock() + s.t, still = (os.clock() + s.t * 3) % 13 }, math.min(dt, 0.05))
		end
	end
end)

local function addCrate(m: Instance)
	local box, lid = m:WaitForChild("Box", 10) :: Model?, m:WaitForChild("Lid", 10) :: Model?
	if not box or not lid then return end
	local anchor = box:FindFirstChildWhichIsA("BasePart") :: BasePart
	local p = prompt(anchor, "Open", "Daily Crate", function()
		if S and S.crate.ready then send:FireServer("crate") else freePanel.open() end
	end)
	p.MaxActivationDistance = 16
	local light = new("PointLight", { Color = Pop.GOLD, Range = 26, Brightness = 2 }, anchor)
	local b0, l0 = box:GetPivot(), lid:GetPivot()
	local open = 0
	RunService.RenderStepped:Connect(function(dt: number)
		if (b0.Position - workspace.CurrentCamera.CFrame.Position).Magnitude > 220 then return end
		local ready = S ~= nil and S.crate.ready
		open += ((if ready then 0 else 1) - open) * math.min(1, dt * 5)
		local t = os.clock() % 2.4 -- rattles while there is something in it
		local shake = if ready and t < 0.5 then math.sin(t * 50) * 0.05 * (0.5 - t) * 2 else 0
		local hop = if ready and t < 0.5 then math.abs(math.sin(t * 12)) * 0.5 else 0
		local k = CFrame.new(0, hop, 0) * CFrame.Angles(0, 0, shake)
		box:PivotTo(b0 * k)
		lid:PivotTo(b0 * k * b0:ToObjectSpace(l0) * CFrame.Angles(1.9 * open + (if ready then math.abs(shake) * 3 else 0), 0, 0))
		light.Enabled = ready
	end)
end
CollectionService:GetInstanceAddedSignal("DailyCrate"):Connect(function(m) task.defer(addCrate, m) end)
for _, m in CollectionService:GetTagged("DailyCrate") do task.spawn(addCrate, m) end

UserInputService.InputBegan:Connect(function(i, gpe)
	if not gpe and i.KeyCode == Enum.KeyCode.F and finderBtn.Visible then useFinder() end
end)
