--!strict
-- Everything you can open, collect and wear: skins and their charms, Peel Crates, free gifts, the daily crate (in the lobby and on screen)
-- and the Banana Finder. Opened from the menu bar (Menu.client, PanelCommand), from the lobby's stands and crate, or with F in a world.
-- State comes from RewardService and ShopService; nothing here decides anything, it only shows it. A reel knows where it stops before it starts.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")) :: any
local Charms = require(ReplicatedStorage.Shared:WaitForChild("Charms"))
local PetLook = require(ReplicatedStorage.Shared:WaitForChild("PetLook")) :: any
local Skins = require(ReplicatedStorage.Shared:WaitForChild("Skins"))
local Poses = require(ReplicatedStorage.Shared:WaitForChild("Poses"))
local AdOffer = require(script.Parent:WaitForChild("AdOffer"))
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
local shopS: any = nil -- ShopService's last state: crates, trails, pets
local function restricted(): boolean return shopS == nil or shopS.paidRandomRestricted == true end -- crates you pay for are not for this player (or nobody knows yet)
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
local function shine(color: Color3) for _, r in rays:GetChildren() do (r :: Frame).BackgroundColor3 = color end end
local queue: { () -> () } = {}
local showing = false
local function runQueue()
	if showing then return end
	showing = true
	while #queue > 0 do
		prize.Enabled = true
		shine(Pop.GOLD)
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
	local charm = Charms.BySkin[e.id]
	if charm and not charm.earn then
		Pop.text(stage, ("Charm: %s. %s"):format(charm.name, charm.line), 22, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.89), Size = UDim2.new(1, -32, 0, 54), TextWrapped = true, TextColor3 = Pop.AQUA })
	else
		Pop.text(stage, s.line, 24, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.91) })
	end
	waitClick(6)
end

---------------------------------------------------------------- Peel Crates: the reel
-- One thing out of a crate, small and still. Heads and pets are cut out once, each to its own size, and copied from then on.
type Odd = { kind: string, name: string, rarity: string, type: string, pct: number }
local cuts: { [string]: ViewportFrame } = {}
local function cut(id: string, pet: boolean): ViewportFrame
	if cuts[id] then return cuts[id] end
	local v = new("ViewportFrame", { Name = "Cut", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Ambient = Color3.fromRGB(190, 185, 215), LightColor = Color3.fromRGB(255, 246, 228), LightDirection = Vector3.new(-0.5, -0.8, 0.7) })
	local from: Model
	if pet then
		from = PetLook.build(id)
	else
		from = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("PeelRig"):Clone() :: Model
		from:PivotTo(CFrame.new(0, 3, 0))
		Skins.dress(from, id)
	end
	local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, d in from:GetDescendants() do
		if d:IsA("BasePart") and (pet or d.Name == "Art" and d.Parent and d.Parent.Name == "Head") then
			local cf, h = d.CFrame, d.Size / 2
			local reach = cf.RightVector:Abs() * h.X + cf.UpVector:Abs() * h.Y + cf.LookVector:Abs() * h.Z
			lo, hi = lo:Min(cf.Position - reach), hi:Max(cf.Position + reach)
			local p = d:Clone()
			for _, w in p:GetChildren() do if w:IsA("JointInstance") or w:IsA("WeldConstraint") then w:Destroy() end end
			p.Anchored, p.Parent = true, v
		end
	end
	from:Destroy()
	local mid = (lo + hi) / 2
	local cam = new("Camera", { FieldOfView = 30 }, v)
	cam.CFrame = CFrame.lookAt(mid + Vector3.new(0.4, 0.12, -1).Unit * ((hi - lo).Magnitude / 2 / math.sin(math.rad(15))), mid)
	cuts[id] = v
	return v
end
local function picture(parent: GuiObject, o: Odd)
	if o.type == "skin" or o.type == "pet" then
		local v = cut(o.kind, o.type == "pet"):Clone()
		v.CurrentCamera = v:FindFirstChildOfClass("Camera") :: Camera
		v.Parent = parent
	elseif o.type == "trail" then
		for _, t in Config.Shop.Trails do
			if t.id == o.kind then
				local streak = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.95, 0.2), Rotation = -24, BackgroundColor3 = t.color }, parent)
				Pop.round(streak, 100)
				new("UIGradient", { Transparency = NumberSequence.new(1, 0) }, streak)
			end
		end
	else
		Pop.icon(parent, "Bunch", UDim2.fromScale(1, 1))
	end
end
local function cell(parent: GuiObject, o: Odd, w: number): Frame
	local f = new("Frame", { Size = UDim2.fromOffset(w, w), BackgroundColor3 = Pop.WHITE }, parent)
	Pop.round(f, 14)
	Pop.edge(f, Pop.RARITY[o.rarity], 2, 0.3)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("2B3040"), Pop.RARITY[o.rarity]:Lerp(Color3.fromHex("14161E"), 0.45)) }, f)
	picture(new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 1, -54) }, f), o)
	Pop.text(f, string.upper(o.type), 12, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -28), TextTransparency = 0.3 })
	Pop.text(f, o.name, 16, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -7), Size = UDim2.new(1, -12, 0, 22), TextTruncate = Enum.TextTruncate.AtEnd })
	return f
end
-- what slides past is drawn by the real odds, so it never shows more good things than there are
local function anyOf(odds: { Odd }): Odd
	local roll = math.random() * 100
	for _, o in odds do
		roll -= o.pct
		if roll < 0 then return o end
	end
	return odds[1]
end
local LOUD = { Common = 0, Rare = 1, Epic = 2, Legendary = 3, Mythic = 4 } :: { [string]: number }
local WHERE = { skin = "Wear it in SKINS", pet = "Bring it along: SHOP", trail = "Put it on in the SHOP", pose = "Use it in POSES" } :: { [string]: string }
local function reelShow(e: any)
	local won: Odd = { kind = e.id, name = e.item, rarity = e.rarity, type = e.type, pct = 0 }
	local W, STOP, N = 150, 30, 34 -- cell, where it stops, cells on the strip
	title(string.upper(e.name), 0.14, 50, Pop.GOLD)
	local window = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.47), Size = UDim2.new(1, 0, 0, W + 24), BackgroundColor3 = Pop.GLASS, BackgroundTransparency = 0.15, ClipsDescendants = true }, stage)
	local strip = new("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0.5, 0, 0, 16), Size = UDim2.fromOffset(N * W, W) }, window)
	local last: Frame
	for i = 1, N do
		local f = cell(strip, if i == STOP then won else anyOf(e.odds), W - 8)
		f.AnchorPoint, f.Position = Vector2.new(0.5, 0.5), UDim2.fromOffset((i - 0.5) * W, (W - 8) / 2)
		if i == STOP then last = f end
	end
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0, 4, 1, 0), BackgroundColor3 = Pop.GOLD, ZIndex = 5 }, window)
	Pop.text(stage, "tap to skip", 18, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.82), TextColor3 = Pop.SUB })
	local skip = false
	local tap = dark.Activated:Connect(function() skip = true end)
	-- it comes to rest somewhere on the right cell, not always in its middle; the last few cells crawl past
	local rest = (STOP - 0.5 + (math.random() - 0.5) * 0.7) * W
	local time_ = if player:GetAttribute("SetReducedMotion") then 1.2 else Config.Crates.ReelTime
	local t0, at = os.clock(), -1
	while not skip do
		local u = math.min(1, (os.clock() - t0) / time_)
		local x = rest * (1 - (1 - u) ^ 2.6)
		strip.Position = UDim2.new(0.5, -x, 0, 16)
		if x // W ~= at then
			at = x // W
			Sfx.cue("tick", 1 + 0.5 * u)
		end
		if u >= 1 then break end
		RunService.RenderStepped:Wait()
	end
	tap:Disconnect()
	if not skip then
		Pop.tween(strip, 0.22, { Position = UDim2.new(0.5, -(STOP - 0.5) * W, 0, 16) }, Enum.EasingStyle.Quad)
		Pop.tween(new("UIScale", {}, last), 0.22, { Scale = 1.08 })
		Sfx.cue("heartbeat", 1.2)
		task.wait(0.5)
	end

	-- what it is, big
	stage:ClearAllChildren()
	local loud, color = LOUD[e.rarity], Pop.RARITY[e.rarity]
	shine(color)
	Sfx.cue(if loud >= 3 then "burst" elseif loud >= 1 then "win" else "unlock")
	if loud >= 4 then Sfx.cue("aura") end
	if loud >= 2 and not player:GetAttribute("SetReducedMotion") then
		Pop.tween(new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, ZIndex = 9 }, stage), 0.5, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
	end
	title(string.upper(e.rarity), 0.12, 40 + 7 * loud, color)
	local f = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromScale(0.6, 0.56), SizeConstraint = Enum.SizeConstraint.RelativeYY }, stage)
	if e.type == "skin" then
		Pop.figure(f, e.id, 70)
	elseif e.type == "pose" then
		Pop.figure(f, if S and S.skin ~= "" then S.skin else Skins.DEFAULT, nil, e.id)
	else
		picture(f, won)
	end
	Pop.tween(new("UIScale", { Scale = 0.4 }, f), 0.4, { Scale = 1 })
	if loud > 0 then Pop.confetti(0.5, 0.42, 25 * loud) end
	title(e.item, 0.81, 48, color)
	Pop.text(stage, if e.refund > 0 then ("You have this one. It turned into %s bananas"):format(commas(e.refund)) else WHERE[e.type], 22, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.9), TextColor3 = if e.refund > 0 then Pop.GOLD else Pop.CREAM }, true)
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
local openCrates: () -> ()
local buy = Pop.button(left, { name = "Buy", text = " ", size = UDim2.new(1, -28, 0, 52), textSize = 22, props = { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14) }, onClick = function()
	if S and Skins.ById[chosen].crate and not S.skins[chosen] and not restricted() then openCrates() else send:FireServer("skin", chosen) end
end })
-- some skins also come with a pass: Robux on the right, bananas on the left
local passOf: { [string]: any } = {}
for _, p in Config.Shop.Passes do if p.id > 0 then passOf[p.key] = p end end
local robuxBuy = Pop.button(left, { name = "BuyRobux", text = " ", size = UDim2.new(0.5, -18, 0, 52), textSize = 20, props = { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -14), Visible = false }, onClick = function()
	local s = Skins.ById[chosen]
	if s.pass then buyRemote:FireServer("pass", s.pass) end
end })
local grid = new("ScrollingFrame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(316, 0), Size = UDim2.new(1, -316, 1, -88), ScrollBarThickness = 6, ScrollBarImageColor3 = Pop.EDGE, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, skinPanel.body)
new("UIGridLayout", { CellSize = UDim2.fromOffset(154, 190), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6) }, grid)
-- the charm of the skin you are looking at, under the cards: the whole strip is the button
local charmBar = new("TextButton", { Name = "Charm", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 322, 1, 0), Size = UDim2.new(1, -322, 0, 78) }, skinPanel.body)
local charmEdge = glassCard(charmBar, 14)
UI.feel(charmBar)
local charmName = Pop.text(charmBar, "", 20, { Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -170, 0, 26), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Pop.AQUA })
local charmLine = Pop.text(charmBar, "", 16, { Position = UDim2.fromOffset(16, 35), Size = UDim2.new(1, -170, 0, 36), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, TextColor3 = Pop.SUB })
local charmState = Pop.text(charmBar, "", 18, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(134, 54) })
Pop.round(charmState, 12)
local shownCharm: Charms.Charm? = nil
local function paintCharm()
	local c = Charms.BySkin[chosen] or Charms.ById[S.charm]
	shownCharm = c
	local mine, on = c ~= nil and S.charms[c.id] == true, c ~= nil and S.charm == c.id
	charmName.Text = if c then "CHARM: " .. c.name else "CHARMS"
	charmLine.Text = if not c then "Some skins bring one. Wear it with any skin you like." elseif on then c.line .. " Off when a time counts." else c.line
	charmEdge.Color, charmEdge.Thickness = if on then Pop.AQUA else Pop.EDGE, if on then 3 else 1.5
	charmState.Visible = c ~= nil
	charmState.Text = if on then "TAKE OFF" elseif mine then "WEAR IT" elseif c and c.earn then "ALL BUNCHES" else "GET THE SKIN"
	charmState.TextSize = if mine then 18 else 15
	Pop.paint(charmState, if mine and not on then "primary" else "secondary")
end
charmBar.Activated:Connect(function()
	local c = shownCharm
	if S and c and S.charms[c.id] then
		Sfx.cue("click")
		send:FireServer("charm", if S.charm == c.id then "" else c.id)
	else
		Sfx.cue("nope")
	end
end)
local cards: { [string]: any } = {}
local function showSkin(id: string)
	local s = Skins.ById[id]
	if not s or not S then return end
	if chosen ~= id or #holder:GetChildren() == 0 then
		holder:ClearAllChildren()
		Pop.figure(holder, id, 40)
	end
	chosen = id
	paintCharm()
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
	elseif s.crate and not restricted() then
		buy.Text = "IN CRATES"
		Pop.paint(buy, "primary")
	else
		buy.Text = "🍌 " .. commas(s.cost or 0)
		Pop.paint(buy, if S.bananas >= (s.cost or 0) then "success" else "secondary")
	end
	local pass = if mine or not s.pass then nil else passOf[s.pass]
	robuxBuy.Visible = pass ~= nil
	buy.Size = if pass then UDim2.new(0.5, -18, 0, 52) else UDim2.new(1, -28, 0, 52)
	buy.AnchorPoint, buy.Position = if pass then Vector2.new(0, 1) else Vector2.new(0.5, 1), if pass then UDim2.new(0, 14, 1, -14) else UDim2.new(0.5, 0, 1, -14)
	if pass then UI.price(robuxBuy, pass.id, true) end
	for k, c in cards do
		c.stroke.Color, c.stroke.Thickness = if k == id then Pop.AQUA else Pop.EDGE, if k == id then 3 else 1.5
		local charm = Charms.BySkin[k]
		c.charm.Text = if not charm then "" elseif S.charm == charm.id then "✨ ON" else "✨"
	end
end
local later: { () -> () } = {} -- the crate skins' bodies: built when somebody first looks, not while the game is loading
for i, s in Skins.List do
	local b = new("TextButton", { Name = s.id, Text = "", AutoButtonColor = false, LayoutOrder = i }, grid)
	local stroke = glassCard(b, 14)
	local f = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -34), Position = UDim2.fromOffset(0, 6) }, b)
	if s.crate then table.insert(later, function() Pop.figure(f, s.id) end) else Pop.figure(f, s.id) end
	local charm = Pop.text(b, "", 14, { Position = UDim2.fromOffset(9, 8), Size = UDim2.fromOffset(70, 20), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Pop.AQUA, ZIndex = 3 })
	Pop.text(b, s.name, 17, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -7), TextColor3 = Pop.RARITY[s.rarity] })
	local lock = Pop.icon(b, "Lock", UDim2.fromOffset(40, 40), { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -5, 0, 5), ZIndex = 3 })
	cards[s.id] = { lock = lock, stroke = stroke, charm = charm }
	UI.feel(b)
	b.Activated:Connect(function()
		Sfx.cue("click")
		showSkin(s.id)
	end)
end
skinPanel.onOpen = function()
	if S then showSkin(if S.skin ~= "" then S.skin else Skins.DEFAULT) end
	task.spawn(function()
		while #later > 0 do
			(table.remove(later, 1) :: () -> ())()
			task.wait()
		end
	end)
end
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

---------------------------------------------------------------- Peel Crates: the shelf, and what is in each one
local cratePanel = Pop.panel("Crates", "PEEL CRATES", Vector2.new(760, 400))
local TINT = { crate_heavy = "9ED2FF", crate_nice = "D9B0FF", crate_royal = "FFB9A8" } :: { [string]: string }
local details: string? = nil -- the crate whose list is open
local poor: (need: number) -> () -- further down, with the rest of the HUD
local function mine(o: Odd): boolean
	if o.type == "skin" then return S.skins[o.kind] == true elseif o.type == "pose" then return S.poses[o.kind] == true end
	for _, x in (if o.type == "trail" then shopS.trails else shopS.pets) do
		if o.type == "trail" and x.id == o.kind and x.owned or x.kind == o.kind then return true end
	end
	return false
end
local function shelf(): Frame -- cards side by side; more of them than fit scroll
	local f = new("ScrollingFrame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 6, ScrollBarImageColor3 = Pop.EDGE }, cratePanel.body)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }, f)
	new("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingTop = UDim.new(0, 2) }, f)
	return f
end
local paintCrates: () -> ()
local function crateCard(parent: Instance, c: any, w: number)
	local f = new("Frame", { Size = UDim2.fromOffset(w, 306) }, parent)
	glassCard(f, 16)
	Pop.icon(f, "Crate", UDim2.fromOffset(100, 100), { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), ImageColor3 = Color3.fromHex(TINT[c.id] or "FFFFFF") })
	Pop.text(f, c.name, 21, { Position = UDim2.fromOffset(0, 108) })
	Pop.text(f, c.line, 15, { Position = UDim2.fromOffset(10, 136), Size = UDim2.new(1, -20, 0, 36), TextWrapped = true, TextColor3 = Pop.SUB })
	local function look()
		details = c.id
		paintCrates()
	end
	Pop.button(f, { name = "Details", text = "DETAILS", style = "secondary", size = UDim2.new(1, -20, 0, 56), props = { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -72) }, onClick = look })
	local free = c.id == shopS.freeCrate and shopS.freeCrates or 0
	local pays = c.currency == "Bananas"
	local b = Pop.button(f, { name = "Open", text = " ", style = "success", size = UDim2.new(1, -20, 0, 56), textSize = 20, props = { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10) }, onClick = function()
		if free == 0 and restricted() then return look() end
		if free == 0 and pays and S.bananas < c.cost then return poor(c.cost) end
		cratePanel.close() -- one press, one crate
		buyRemote:FireServer(if free > 0 then "freeCrate" else "crate", c.id)
	end })
	if free > 0 then
		b.Text = ("OPEN, FREE (%d)"):format(free)
	elseif restricted() then
		b.Text = "EARN ONE"
		Pop.paint(b, "secondary")
	elseif pays then
		b.Text = "🍌 " .. commas(c.cost)
		Pop.paint(b, if S.bananas >= c.cost then "success" else "secondary")
	else
		UI.price(b, c.productId)
	end
end
local function oddsList(c: any) -- every single thing and its chance, before you pay: Roblox's rule, and fair
	Pop.button(cratePanel.body, { name = "Back", text = "BACK", style = "secondary", size = UDim2.fromOffset(120, 56), onClick = function()
		details = nil
		paintCrates()
	end })
	Pop.text(cratePanel.body, c.name .. ": one of these. The numbers add up to 100%." .. (if c.id == shopS.freeCrate then " Free ones: your first popped enemy, every boss, day 7, every 5 levels, 3 duel wins in a row." else ""), 16,
		{ Position = UDim2.fromOffset(134, 0), Size = UDim2.new(1, -134, 0, 56), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Pop.SUB })
	local list = new("ScrollingFrame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 66), Size = UDim2.new(1, 0, 1, -66), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 6, ScrollBarImageColor3 = Pop.EDGE }, cratePanel.body)
	new("UIGridLayout", { CellSize = UDim2.new(0.5, -10, 0, 42), CellPadding = UDim2.fromOffset(8, 6), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	for i, o: Odd in c.odds do
		local f = new("Frame", { BackgroundColor3 = Pop.CARD, LayoutOrder = i }, list)
		Pop.round(f, 10)
		Pop.round(new("Frame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(0, 6, 1, -16), BackgroundColor3 = Pop.RARITY[o.rarity] }, f), 3)
		Pop.text(f, ("%s (%s)"):format(o.name, o.type), 16, { Position = UDim2.fromOffset(24, 0), Size = UDim2.new(1, -166, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
		if mine(o) then Pop.text(f, "got it: 🍌 " .. Config.Crates.Refund[o.rarity], 13, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -66, 0, 0), Size = UDim2.new(0, 96, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Pop.GOLD }) end
		Pop.text(f, ("%g%%"):format(o.pct), 16, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.new(0, 56, 1, 0), TextXAlignment = Enum.TextXAlignment.Right })
	end
end
function paintCrates()
	if not (S and shopS and shopS.crates and cratePanel.isOpen) then return end
	cratePanel.body:ClearAllChildren()
	for _, c in shopS.crates do
		if c.id == details then return oddsList(c) end
	end
	details = nil
	local row = shelf()
	if not restricted() then
		local n = #shopS.crates
		for _, c in shopS.crates do crateCard(row, c, math.min(230, (718 - 12 * (n - 1)) // n)) end
		return
	end
	-- no paid crates for this player: the one you earn, and every crate skin with a plain price on it
	for _, c in shopS.crates do crateCard(row, c, 190) end
	Pop.text(row, "Crates you pay for are off for you. So pick the exact one you want:", 18, { Size = UDim2.fromOffset(130, 306), TextWrapped = true, TextColor3 = Pop.SUB })
	for _, s in Skins.List do
		if not s.crate then continue end
		local f = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(170, 306) }, row)
		cell(f, { kind = s.id, name = s.name, rarity = s.rarity, type = "skin", pct = 0 }, 170)
		Pop.text(f, s.line, 15, { Position = UDim2.fromOffset(4, 178), Size = UDim2.new(1, -8, 0, 54), TextWrapped = true, TextColor3 = Pop.SUB })
		local got, cost = S.skins[s.id] == true, s.cost or 0
		Pop.button(f, { name = "Pick", text = if got then "YOURS" else "🍌 " .. commas(cost), style = if got or S.bananas < cost then "secondary" else "success", size = UDim2.new(1, 0, 0, 60), textSize = 20, props = { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1) }, onClick = function()
			if got then
				Sfx.cue("nope")
			else
				cratePanel.close()
				send:FireServer("skin", s.id)
			end
		end })
	end
end
cratePanel.onOpen = function()
	details = nil
	paintCrates()
end
openCrates = cratePanel.open
task.spawn(function() -- ShopService makes its remote after this script has started
	(remotes:WaitForChild("ShopState") :: RemoteEvent).OnClientEvent:Connect(function(s: any)
		if type(s) ~= "table" then return end
		shopS = s
		player:SetAttribute("CrateReady", if (s.freeCrates or 0) > 0 then true else nil) -- the menu bar's red dot
		paintCrates()
	end)
	buyRemote:FireServer("hello", "") -- buys nothing; every ShopBuy is answered with the state, and the first one went to Menu.client
end)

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
		UI.price(Pop.button(shop.body, { name = "BuyFinderRobux", text = " ", size = UDim2.new(0.48, 0, 0, 56), textSize = 22, props = { AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1) }, onClick = function() buyRemote:FireServer("product", p.key) end }), p.id)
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
		if AdOffer.ready() and shop.isOpen then adBtn.Visible = true end
	end)
end
task.spawn(function() -- a duel has ended: a Finder for a video, if they like
	(remotes:WaitForChild("Race") :: RemoteEvent).OnClientEvent:Connect(function(e: any)
		if type(e) == "table" and e.kind == "over" then task.delay(1.5, AdOffer.duel) end
	end)
end)

local command = new("BindableEvent", { Name = "PanelCommand" }, script)
command.Event:Connect(function(name) if name == "Skins" then skinPanel.toggle() elseif name == "Free" then freePanel.toggle() elseif name == "Poses" then posePanel.toggle() elseif name == "Crates" then cratePanel.toggle() end end)

local function finderLabel() finderText.Text = "🔍 " .. (if os.clock() < finderUntil then clock(finderUntil - os.clock()) elseif S then "x" .. S.finders else "") end
local function paint()
	if not S then return end
	paintCrates()
	for _, p in { skinPanel, freePanel, posePanel, shop, cratePanel } do p.wallet.Text = "🍌 " .. commas(S.bananas) end
	purseText.Text = commas(S.bananas)
	local afford = false
	for _, s in Skins.List do
		cards[s.id].lock.Visible = not S.skins[s.id]
		if not S.skins[s.id] and s.cost and not s.crate and S.bananas >= s.cost then afford = true end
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
function poor(need: number)
	Sfx.cue("nope")
	local l = Pop.text(hud, ("You need %s bananas"):format(commas(need)), 30, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.2), TextColor3 = Pop.CORAL }, true)
	hud.DisplayOrder = 40
	Pop.tween(l, 1.6, { Position = UDim2.fromScale(0.5, 0.15), TextTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Once(function()
		l:Destroy()
		hud.DisplayOrder = 12
	end)
end
-- NEW POSE, NEW CHARM: said over the game, not instead of it
local function announce(text: string, sub: string?, color: Color3)
	Sfx.cue("win")
	local l = Pop.text(hud, text, 40, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.24), TextColor3 = color }, true)
	if sub then Pop.text(l, sub, 20, { Position = UDim2.new(0, 0, 1, 2) }, true) end
	Pop.confetti(0.5, 0.24, 30)
	task.delay(if sub then 4.5 else 2.6, function() l:Destroy() end)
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
		poor(e.need or 0)
	elseif e.kind == "noAd" then
		return -- AdOffer's business
	elseif e.kind == "charm" then
		local c = Charms.ById[e.id]
		announce("NEW CHARM: " .. string.upper(c.name), c.line .. " It is in SKINS", Pop.AQUA)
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
			announce("NEW POSE: " .. string.upper(p.name), nil, Pop.RARITY[p.rarity])
			return
		end
		table.insert(queue, function()
			if e.kind == "crate" then
				crateShow(e)
			elseif e.kind == "skin" then
				skinShow(e)
			elseif e.kind == "reel" then
				reelShow(e)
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
