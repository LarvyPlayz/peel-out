--!strict
-- Racing, on this screen (RaceService decides): the RACE panel (solo clock, or 1v1 with somebody in the server), the arch by every start,
-- invitations, the 3-2-1, the score of a duel and how it ended. Opened from the menu bar, the arch, or with G.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")) :: any
local Pop = require(script.Parent:WaitForChild("Pop")) :: any
local Sfx = require(script.Parent:WaitForChild("Sfx")) :: any
local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local remote = remotes:WaitForChild("Race") :: RemoteEvent
local new = Pop.new
local LEFT = Enum.TextXAlignment.Left

local open: { [string]: boolean } = { GiantRoom = true }
local pbs: { [string]: number } = {};
(remotes:WaitForChild("GoldenEvent") :: RemoteEvent).OnClientEvent:Connect(function(m: any)
	if type(m) == "table" and type(m.open) == "table" then
		table.clear(open)
		for _, id in m.open do open[id] = true end
	end
end);
(remotes:WaitForChild("MenuState") :: RemoteEvent).OnClientEvent:Connect(function(m: any)
	if type(m) ~= "table" or type(m.courses) ~= "table" then return end
	for _, c in m.courses do pbs[c.mapId] = c.pbMs end
end)
local function nameOf(id: string): string
	for _, w in Config.Worlds do if w.id == id then return w.name end end
	return id
end
local function fmt(ms: number?): string
	return if ms then ("%d:%02d.%02d"):format(ms // 60000, ms // 1000 % 60, ms // 10 % 100) else "no time yet"
end

---------------------------------------------------------------- the panel
local panel = Pop.panel("Race", "RACE", Vector2.new(860, 520))
local world = Config.Worlds[1].id
local left = new("Frame", { Size = UDim2.new(0.5, -8, 1, 0), BackgroundColor3 = Pop.CARD }, panel.body)
local right = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.5, -8, 1, 0), BackgroundColor3 = Pop.CARD }, panel.body)
for _, f in { left, right } do Pop.round(f, 16) Pop.edge(f) end
Pop.text(left, "WHERE", 20, { Position = UDim2.fromOffset(18, 10), Size = UDim2.new(1, -36, 0, 26), TextXAlignment = LEFT, TextColor3 = Pop.GOLD })
Pop.text(right, "AGAINST", 20, { Position = UDim2.fromOffset(18, 10), Size = UDim2.new(1, -36, 0, 26), TextXAlignment = LEFT, TextColor3 = Pop.GOLD })
local rows = {}
local paint: () -> ()
for i, w in Config.Worlds do
	if w.id == "BigPeel" then continue end -- you do not race a king
	local b = new("TextButton", { Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(12, 44 + (i - 1) * 66), Size = UDim2.new(1, -24, 0, 58), BackgroundColor3 = Pop.GLASS }, left)
	Pop.round(b, 14)
	local e = Pop.edge(b, Pop.EDGE, 2)
	local art = new("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = Config.WorldMap.Images[w.id] or "", ScaleType = Enum.ScaleType.Crop }, b)
	Pop.round(art, 14)
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.95), NumberSequenceKeypoint.new(0.45, 0.75), NumberSequenceKeypoint.new(1, 0.1) }) }, art)
	Pop.text(b, w.name, 21, { Position = UDim2.fromOffset(14, 5), Size = UDim2.new(1, -28, 0, 26), TextXAlignment = LEFT })
	local sub = Pop.text(b, "", 16, { Position = UDim2.fromOffset(14, 31), Size = UDim2.new(1, -28, 0, 20), TextXAlignment = LEFT, TextColor3 = Pop.SUB })
	rows[i] = { w = w, e = e, sub = sub, b = b }
	b.Activated:Connect(function()
		if not open[w.id] then Sfx.cue("nope") return end
		Sfx.cue("click")
		world = w.id
		paint()
	end)
end
Pop.button(left, { name = "Solo", text = "RACE THE CLOCK", size = UDim2.new(1, -24, 0, 56), textSize = 22, props = { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12) }, onClick = function()
	panel.close()
	remote:FireServer("solo", world)
end })
Pop.button(right, { name = "Quick", text = "FIND ME SOMEONE", style = "success", size = UDim2.new(1, -24, 0, 56), textSize = 22, props = { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12) }, onClick = function()
	panel.close()
	remote:FireServer("quick", world)
end })
local list = new("ScrollingFrame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 44), Size = UDim2.new(1, -24, 1, -124), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 6 }, right)
new("UIListLayout", { Padding = UDim.new(0, 8) }, list)
function paint()
	for _, r in rows do
		r.e.Color = if r.w.id == world then Pop.AQUA else Pop.EDGE
		r.sub.Text = if open[r.w.id] then "best: " .. fmt(pbs[r.w.id]) else "🔒 not open yet"
		r.b.BackgroundTransparency = if open[r.w.id] then 0 else 0.5
	end
	for _, c in list:GetChildren() do if not c:IsA("UIListLayout") then c:Destroy() end end
	local n = 0
	for _, p in Players:GetPlayers() do
		if p == player then continue end
		n += 1
		local f = new("Frame", { Size = UDim2.new(1, -8, 0, 56), BackgroundColor3 = Pop.GLASS }, list)
		Pop.round(f, 14)
		new("ImageLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(44, 44), Image = ("rbxthumb://type=AvatarHeadShot&id=%d&w=48&h=48"):format(p.UserId) }, f)
		Pop.text(f, p.DisplayName, 19, { Position = UDim2.fromOffset(60, 0), Size = UDim2.new(1, -170, 1, 0), TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd })
		Pop.button(f, { text = "1 v 1", size = UDim2.fromOffset(92, 42), textSize = 19, props = { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0) }, onClick = function()
			panel.close()
			remote:FireServer("challenge", p.UserId, world)
		end })
	end
	if n == 0 then Pop.text(list, "Nobody else is here yet.\nBring a friend, or find someone below.", 18, { Size = UDim2.new(1, 0, 0, 90), TextColor3 = Pop.SUB, TextWrapped = true }) end
end
function panel.onOpen()
	local here = player:GetAttribute("InCourse")
	if typeof(here) == "string" and open[here] then world = here end
	paint()
end
Players.PlayerAdded:Connect(function() if panel.isOpen then paint() end end)
local cmd = new("BindableEvent", { Name = "RaceCommand" }, script)
cmd.Event:Connect(panel.toggle)

local function addArch(p: Instance)
	new("ProximityPrompt", { ActionText = "Race", ObjectText = "Time attack / 1 v 1", RequiresLineOfSight = false, MaxActivationDistance = 13 }, p).Triggered:Connect(function() panel.open() end)
end
CollectionService:GetInstanceAddedSignal("RaceArch"):Connect(addArch)
for _, p in CollectionService:GetTagged("RaceArch") do addArch(p) end
UserInputService.InputBegan:Connect(function(i, gpe)
	if not gpe and i.KeyCode == Enum.KeyCode.G and not UserInputService:GetFocusedTextBox() and not player:GetAttribute("DuelFoe") and not player:GetAttribute("WorldMenuOpen") then panel.toggle() end
end)

---------------------------------------------------------------- while you race
local hud = Pop.screen("RaceHud", 14)
local quit = Pop.button(hud, { name = "Quit", text = "QUIT RACE", style = "secondary", size = UDim2.fromOffset(120, 38), textSize = 16, props = { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 66), Visible = false }, onClick = function() remote:FireServer("quit") end })
player:GetAttributeChangedSignal("Racing"):Connect(function() quit.Visible = player:GetAttribute("Racing") == true end)
local score = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 96), Size = UDim2.fromOffset(460, 58), Visible = false }, hud)
Pop.glass(score, 20, 0.15)
local sides = {}
for i, s in { { 0, Pop.AQUA }, { 1, Pop.CORAL } } do
	local f = new("Frame", { AnchorPoint = Vector2.new(s[1], 0), Position = UDim2.new(s[1], if i == 1 then 16 else -16, 0, 6), Size = UDim2.new(0.5, -44, 1, -12), BackgroundTransparency = 1 }, score)
	local n = Pop.text(f, "", 17, { Size = UDim2.new(1, 0, 0, 20), TextXAlignment = if i == 1 then LEFT else Enum.TextXAlignment.Right, TextColor3 = s[2], TextTruncate = Enum.TextTruncate.AtEnd })
	local pips = {}
	for k = 1, Config.Duel.Target do
		local p = new("Frame", { AnchorPoint = Vector2.new(s[1], 0), Position = UDim2.new(s[1], (if i == 1 then 1 else -1) * (k - 1) * 28, 0, 25), Size = UDim2.fromOffset(22, 14), BackgroundColor3 = Pop.EDGE }, f)
		Pop.round(p, 7)
		pips[k] = p
	end
	sides[i] = { name = n, pips = pips, color = s[2], n = 0 }
end
Pop.text(score, "VS", 20, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(40, 30), TextColor3 = Pop.GOLD })
local function setScore(i: number, n: number)
	local s = sides[i]
	for k, p in s.pips do
		p.BackgroundColor3 = if k <= n then s.color else Pop.EDGE
		if k == n and n > s.n then
			p.Size = UDim2.fromOffset(34, 24)
			Pop.tween(p, 0.3, { Size = UDim2.fromOffset(22, 14) })
		end
	end
	s.n = n
end
local function shout(text: string, size: number, color: Color3, y: number, life: number)
	local l = Pop.text(hud, text, size, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, y), Size = UDim2.fromOffset(1300, size + 12), TextColor3 = color }, true)
	Pop.tween(new("UIScale", { Scale = 2 }, l), 0.22, { Scale = 1 })
	task.delay(life, function() l:Destroy() end)
end

local function card(lines: { { any } }, buttons: { { any } }, life: number): () -> () -- a small card from the bottom, with something to press
	local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 190), Size = UDim2.fromOffset(440, 40 + #lines * 32 + 64) }, hud)
	Pop.glass(f, 20, 0.05)
	for i, l in lines do Pop.text(f, l[1], l[2], { Position = UDim2.fromOffset(16, 12 + (i - 1) * 34), Size = UDim2.new(1, -32, 0, 32), TextColor3 = l[3], TextTruncate = Enum.TextTruncate.AtEnd }) end
	local gone = false
	local function close()
		if gone then return end
		gone = true
		Pop.tween(f, 0.2, { Position = UDim2.new(0.5, 0, 1, 190) }, Enum.EasingStyle.Quad).Completed:Once(function() f:Destroy() end)
	end
	for i, b in buttons do
		Pop.button(f, { text = b[1], style = b[2], size = UDim2.new(1 / #buttons, -20, 0, 52), textSize = 20, props = { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new((i - 1) / #buttons, 10, 1, -12) }, onClick = function() close() b[3]() end })
	end
	Pop.tween(f, 0.35, { Position = UDim2.new(0.5, 0, 1, -24) })
	task.delay(life, close)
	return close
end

local act: { [string]: (any) -> () } = {}
function act.info(e) shout(e.text, 28, Pop.CREAM, 0.22, 2.2) end
function act.waiting() shout("Looking for someone... keep playing", 28, Pop.AQUA, 0.22, 3) end
function act.invite(e)
	Sfx.cue("open")
	card({ { e.name .. " wants a race!", 26, Pop.GOLD }, { ("%s, first to %d bunches"):format(nameOf(e.world), Config.Duel.Target), 18, Pop.CREAM } },
		{ { "BRING IT", "success", function() remote:FireServer("accept") end }, { "NAH", "secondary", function() remote:FireServer("decline") end } }, Config.Duel.InviteTime - 1)
end
function act.go(e)
	score.Visible = true
	sides[1].name.Text, sides[2].name.Text = player.DisplayName, e.foeName
	setScore(1, 0)
	setScore(2, 0)
	shout(("FIRST TO %d"):format(e.target), 54, Pop.GOLD, 0.3, 1.8)
	local root = player.Character and player.Character:WaitForChild("HumanoidRootPart", 3) :: BasePart?
	task.wait(0.3) -- the teleport has landed
	if root then root.Anchored = true end
	for n = 3, 1, -1 do
		while workspace:GetServerTimeNow() < e.at - n do task.wait() end
		shout(tostring(n), 150, Pop.CREAM, 0.42, 0.8)
		Sfx.cue("countdown")
	end
	while workspace:GetServerTimeNow() < e.at do task.wait() end
	if root then root.Anchored = false end
	shout("GO!", 170, Pop.MINT, 0.42, 0.8)
	Sfx.cue("go")
end
function act.score(e)
	if e.foe > sides[2].n then Sfx.cue("splitBehind") end
	setScore(1, e.me)
	setScore(2, e.foe)
end
function act.over(e)
	score.Visible = false
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then root.Anchored = false end
	if e.won then
		Sfx.cue("win")
		Pop.confetti(0.5, 0.35, 90)
		player:SetAttribute("Pose", player:GetAttribute("BunchPose") or "hold")
		task.delay(2.2, function() player:SetAttribute("Pose", nil) end)
	else
		Sfx.cue("nope")
	end
	shout(if e.won then "YOU WIN!" else "GOT COOKED", 110, if e.won then Pop.GOLD else Pop.CORAL, 0.32, 2.6)
	card({ { if e.won then ("%d wins so far"):format(e.wins) else e.foeName .. " got there first", 24, Pop.CREAM }, { "+" .. e.reward .. " bananas", 20, Pop.GOLD } },
		{ { "REMATCH", "primary", function() remote:FireServer("challenge", e.foe, e.world) end }, { "DONE", "secondary", function() end } }, 14)
end
remote.OnClientEvent:Connect(function(e: any)
	if type(e) == "table" and act[e.kind] then act[e.kind](e) end
end)
