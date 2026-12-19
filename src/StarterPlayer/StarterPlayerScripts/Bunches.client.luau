--!strict
-- Banana bunches on this screen (BunchService keeps the books): picks them up while you explore, plays the moment you get one, opens the
-- next world on camera, keeps the count in the corner and the list behind it (B). Where you found one an empty peel is left. In a race
-- (attribute Racing) all of them are back and the HUD's run code collects instead.
-- It also puts you back on your feet: fall out of a world while exploring (or in a duel) and you are set down where you last stood.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")) :: any
local Scripts = script.Parent
local Juice = require(Scripts:WaitForChild("Juice")) :: any
local Sfx = require(Scripts:WaitForChild("Sfx")) :: any
local Pop = require(Scripts:WaitForChild("Pop")) :: any
local UI = require(Scripts:WaitForChild("UIStyle"))
local Cutaway = require(Scripts:WaitForChild("Cutaway")) :: any
local Lock = require(Scripts:WaitForChild("BananaLock")) :: any
local KevinCam = require(Scripts:WaitForChild("KevinCam")) :: any

local player = Players.LocalPlayer
local G = Config.Golden
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("GoldenEvent") :: RemoteEvent
local found: { [string]: boolean } = {}
local open: { [string]: boolean } = {}
local count, ready = 0, false
local CREAM = Color3.fromHex("FFF7E6")

local worlds: { [string]: any } = {}
for _, w in Config.Worlds do worlds[w.id] = w end
local function here(): any
	local id = player:GetAttribute("InCourse")
	return if typeof(id) == "string" then worlds[id] else nil
end
local function bunchesOf(id: string): { Instance }
	local maps = workspace:FindFirstChild("Maps")
	local m = maps and maps:FindFirstChild(id)
	return if m then Lock.bunches(m) else {}
end
local function idOf(b: Instance): string? return b:GetAttribute("GoldenId") :: string? end

---------------------------------------------------------------- how a bunch looks: gold, or the peel of one you have
-- The peel lies on the floor under it. One that travels (the train's) or has no floor near leaves none.
local peels: { [Instance]: Model } = {}
local down = RaycastParams.new()
down.FilterType, down.RespectCanCollide = Enum.RaycastFilterType.Exclude, true
local function leavePeel(b: BasePart, on: boolean)
	local p = peels[b]
	if p and not (on and p.Parent) then
		peels[b] = nil
		p:Destroy()
		p = nil
	end
	if not on or p or b:GetAttribute("Roam") then return end
	local src = ReplicatedStorage:WaitForChild("Assets"):FindFirstChild("PeelSkin")
	down.FilterDescendantsInstances = { b, player.Character :: any }
	local hit = workspace:Raycast(b.Position, Vector3.yAxis * -26, down)
	if not (src and hit) then return end
	local m = src:Clone() :: Model
	m:ScaleTo(m:GetScale() * 1.5)
	m:PivotTo(CFrame.new(hit.Position) * CFrame.fromAxisAngle(Vector3.yAxis, b.Position.X % 6))
	m.Name, m.Parent = "LeftPeel", b
	peels[b] = m
end
local function paint(b: Instance)
	local id = idOf(b)
	if not id or not b:IsA("BasePart") then return end
	local ghost = found[id] == true and not Cutaway.racing()
	b:SetAttribute("Ghost", ghost or nil)
	if ghost and b:GetAttribute("Locked") then Lock.set(b, false) end
	leavePeel(b, false)
	for _, d in b:GetDescendants() do
		if d:IsA("BasePart") then
			if d.Name == "Bubble" or d:FindFirstAncestor("Padlock") then continue end
			d.Transparency = if ghost then 1 else 0
			d.CastShadow = not ghost
		elseif d:IsA("ParticleEmitter") or d:IsA("Light") then
			(d :: any).Enabled = not ghost and not b:GetAttribute("Locked")
		end
	end
	leavePeel(b, ghost)
end
local function paintAll() for _, b in CollectionService:GetTagged("Bunch") do paint(b) end end
CollectionService:GetInstanceAddedSignal("Bunch"):Connect(function(b) task.defer(paint, b) end)
player:GetAttributeChangedSignal("Racing"):Connect(function() task.defer(paintAll) end)
Juice.ResetFired.Event:Connect(function() task.delay(0.1, paintAll) end) -- puzzles lock again on a reset; ghosts stay ghosts

---------------------------------------------------------------- the corner: how many of this world's bunches you have
local gui = Pop.screen("BunchCounter", 6)
local chip = Pop.new("TextButton", { Name = "Bunches", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 66), Size = UDim2.fromOffset(0, 46), AutomaticSize = Enum.AutomaticSize.X, Visible = false }, gui)
Pop.glass(chip, 23, 0.2)
UI.feel(chip)
Pop.new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 16) }, chip)
Pop.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6) }, chip)
Pop.icon(chip, "Bunch", UDim2.fromOffset(38, 38), { LayoutOrder = 1 })
local chipText = Pop.text(chip, "", 24, { Size = UDim2.fromOffset(0, 40), AutomaticSize = Enum.AutomaticSize.X, TextColor3 = Pop.GOLD, LayoutOrder = 2 })
local function inWorld(prefix: string): number
	local n = 0
	for id in found do if string.sub(id, 1, #prefix) == prefix then n += 1 end end
	return n
end
local function refresh()
	local w = here()
	chip.Visible = ready and not Cutaway.racing() and not player:GetAttribute("WorldMenuOpen") and not player:GetAttribute("StageIntro")
	chipText.Text = if w then ("%d / %d"):format(inWorld(w.prefix), w.total) else tostring(count)
end
for _, a in { "InCourse", "Racing", "WorldMenuOpen", "StageIntro" } do player:GetAttributeChangedSignal(a):Connect(refresh) end
local function nextWorld(n: number): any
	for _, w in Config.Worlds do if w.need > n then return w end end
	return nil
end

-- over every gate in the plaza: how far you are in there, or how many more it wants
local function signs()
	for _, b in CollectionService:GetTagged("GateTitle") do
		local w = worlds[b:GetAttribute("World") :: any]
		if not w then continue end
		for _, t in b:GetDescendants() do
			if t:IsA("TextLabel") and t.Name == "State" then t.Text = if open[w.id] then ("%d / %d bunches"):format(inWorld(w.prefix), w.total) else ("🔒 %d more bunches"):format(math.max(1, w.need - count)) end
		end
	end
end
CollectionService:GetInstanceAddedSignal("GateTitle"):Connect(function() task.defer(signs) end)

---------------------------------------------------------------- the list: every bunch of this world, by name once you have it
local list = Pop.panel("Bunches", "BUNCHES", Vector2.new(760, 540))
local scroll = Pop.new("ScrollingFrame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -54), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 6, ScrollBarImageColor3 = Pop.EDGE }, list.body)
Pop.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
local foot = Pop.text(list.body, "", 20, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 40), TextColor3 = Pop.AQUA })
function list.onOpen()
	for _, c in scroll:GetChildren() do if c:IsA("Frame") then c:Destroy() end end
	local w = here() or Config.Worlds[1]
	local bs = bunchesOf(w.id)
	local function rank(b: Instance): number return (tonumber(string.sub(b.Name, 2)) or 0) + (if string.sub(b.Name, 1, 1) == "F" then 100 else 0) end -- F = minded by an enemy or a crystal (Foes)
	table.sort(bs, function(a, b) return rank(a) < rank(b) end)
	local hints = 3 -- the next few get a clue, the rest stay a mystery
	for i, b in bs do
		local got = found[idOf(b) or ""] == true
		local clue = not got and hints > 0
		if clue then hints -= 1 end
		local r = Pop.new("Frame", { Size = UDim2.new(1, -10, 0, 58), BackgroundColor3 = Pop.CARD, LayoutOrder = i, BackgroundTransparency = if got or clue then 0 else 0.4 }, scroll)
		Pop.round(r, 14)
		Pop.icon(r, "Bunch", UDim2.fromOffset(46, 46), { Position = UDim2.fromOffset(8, 6), ImageColor3 = if got then Pop.WHITE else Color3.new(0, 0, 0), ImageTransparency = if got then 0 else 0.55 })
		Pop.text(r, if got then tostring(b:GetAttribute("Title")) else "? ? ?", 21, { Position = UDim2.fromOffset(66, if got or not clue then 14 else 6), Size = UDim2.new(1, -76, 0, 26), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = if got then Pop.GOLD else Pop.SUB })
		if clue then Pop.text(r, tostring(b:GetAttribute("Hint") or ""), 17, { Position = UDim2.fromOffset(66, 30), Size = UDim2.new(1, -76, 0, 22), TextXAlignment = Enum.TextXAlignment.Left }) end
	end
	local n = nextWorld(count)
	foot.Text = if n then ("%d more bunches open %s"):format(n.need - count, n.name) else ("%d bunches. Every world is open."):format(count)
end
chip.Activated:Connect(list.toggle)
UserInputService.InputBegan:Connect(function(i, gpe)
	if not gpe and i.KeyCode == Enum.KeyCode.B and chip.Visible and not UserInputService:GetFocusedTextBox() then list.toggle() end
end)

---------------------------------------------------------------- the moment
local paid: { [string]: number } = {} -- bunch id -> bananas the server paid for it (shown in the moment: nobody knew a bunch pays)
local dim = Pop.new("ColorCorrectionEffect", { Name = "PeelBunchDim", Enabled = false }, Lighting)
local focus = Pop.new("DepthOfFieldEffect", { Name = "PeelBunchFocus", Enabled = false, FarIntensity = 0.4, NearIntensity = 0.2, InFocusRadius = 7, FocusDistance = 10 }, Lighting)

local LAND = 0.55 -- s: how long it circles him before it is his

-- light behind the prize, turning: nine soft shafts round one point
local function halo(at: Vector3): (BasePart, (CFrame, number) -> ())
	local p = Pop.new("Part", { Name = "BunchHalo", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one, CFrame = CFrame.new(at) }, workspace)
	local hub = Pop.new("Attachment", {}, p)
	local rays = {}
	for i = 1, 9 do
		local tip = Pop.new("Attachment", {}, p)
		local beam = Pop.new("Beam", { Attachment0 = hub, Attachment1 = tip, Width0 = 0.2, Width1 = if i % 2 == 0 then 2.2 else 3.4, FaceCamera = true, Segments = 1, Texture = "rbxassetid://121259258441609", TextureMode = Enum.TextureMode.Stretch,
			LightEmission = 1, LightInfluence = 0, Color = ColorSequence.new(Color3.fromHex("FFE9A0")), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.5, 0.7), NumberSequenceKeypoint.new(1, 1) }) }, p)
		rays[i] = { tip = tip, beam = beam }
	end
	return p, function(cf: CFrame, t: number) -- cf faces whoever looks; t = seconds since it landed
		p.CFrame = cf
		local open = 1 - math.exp(-t * 9)
		for i, r in rays do
			local a = i / 9 * 2 * math.pi + t * 0.5
			r.tip.Position = Vector3.new(math.cos(a), math.sin(a), 0) * (if i % 2 == 0 then 7 else 5.4) * open * (1 + 0.06 * math.sin(t * 4 + i * 2))
		end
	end
end

local function moment(b: BasePart, n: number, opened: any)
	local char = player.Character :: Model
	local root, head = char:FindFirstChild("HumanoidRootPart") :: BasePart, char:FindFirstChild("Head") :: BasePart
	local up = if player:GetAttribute("Ride") == "Gravity" then root.CFrame.UpVector else Vector3.yAxis
	local cam = workspace.CurrentCamera
	local src = b:FindFirstChildWhichIsA("Model")
	local prize = if src then src:Clone() else nil
	local away = cam.CFrame.Position - root.Position
	away -= up * away:Dot(up)
	local off = if up.Y > 0.9 then Cutaway.vantage(root.Position + up, 11.5, nil, { char, b }, if away.Magnitude > 4 then away else -root.CFrame.LookVector) else (if away.Magnitude > 4 then away.Unit else -root.CFrame.LookVector) * 11
	local face = off - up * off:Dot(up)
	local old = root.CFrame
	local dropped = math.huge
	local glow: BasePart? = nil
	Cutaway.play(function(setView, g)
		for _, d in b:GetDescendants() do if d:IsA("BasePart") then d.LocalTransparencyModifier = 1 end end -- it is in his hands now
		root.CFrame = CFrame.lookAt(old.Position, old.Position + face, up)
		player:SetAttribute("Pose", player:GetAttribute("BunchPose") or "hold")
		dim.Enabled, dim.Brightness, dim.Saturation, focus.Enabled = true, -0.05, 0.08, true
		local from, fov0, t0 = cam.CFrame, cam.FieldOfView, os.clock()
		local base = old.Position
		setView(function(t)
			-- round him from below while it circles, and a jolt when it lands
			local k = Cutaway.ease(t / (LAND + 0.1))
			local round = CFrame.fromAxisAngle(up, math.rad(9) * (2 * Cutaway.ease(t / 2.6) - 1))
			local jolt = if t > LAND then 9 * math.exp(-(t - LAND) * 8) else 0
			local goal = CFrame.lookAt(base + round * off * (1 - 0.05 * math.min(t, 3)) + up * (1.2 - 1.1 * (1 - k)), base + up * (2.2 - 0.1 * k), up)
			return from:Lerp(goal, k), fov0 + (52 - fov0) * k - jolt
		end)
		if prize then
			prize:ScaleTo(prize:GetScale() * 0.55)
			for _, d in prize:GetDescendants() do if d:IsA("BasePart") then d.Color, d.Transparency, d.LocalTransparencyModifier, d.CastShadow = Color3.new(1, 1, 1), 0, 0, false end end
			prize.Parent = workspace
			local size0 = prize:GetScale()
			local ray: ((CFrame, number) -> ())? = nil
			task.spawn(function() -- twice round him and up, into his hands, then it shows itself off
				while prize.Parent do
					local t = os.clock() - t0
					local k = Cutaway.ease(t / LAND)
					local down = if dropped == math.huge then 0 else os.clock() - dropped -- the gag: it lands on his head, hops off and is gone
					local fall = if down <= 0 then 0 elseif down < 0.2 then -1.9 * (down / 0.2) ^ 2 else -1.9 + 5 * (down - 0.2) - 13 * (down - 0.2) ^ 2
					local p = b.Position:Lerp(head.Position + up * (3 + 0.12 * math.sin(t * 5) + fall) + root.CFrame.RightVector * math.max(0, down - 0.2) * 7, k)
					if t < LAND then p += CFrame.fromAxisAngle(up, t / LAND * 4 * math.pi) * face.Unit * 4.5 * math.sin(math.pi * math.min(1, t / LAND)) end
					local hit = t - LAND
					prize:ScaleTo(size0 * (if hit < 0 then 0.8 elseif hit < 0.22 then 1 + 0.6 * math.sin(hit / 0.22 * math.pi) else 1))
					prize:PivotTo(CFrame.fromMatrix(p, up:Cross(face.Unit), up) * CFrame.Angles(0, if hit < 0 then t * 22 else LAND * 22 + hit * 2.4, 0))
					if hit >= 0 and not ray then glow, ray = halo(p) end
					if ray then ray(CFrame.lookAlong(p - face.Unit * 1.6, face.Unit, up), math.max(0, hit)) end
					task.wait()
				end
			end)
		end
		for i = 1, 3 do
			Sfx.playScale(i * 2)
			Cutaway.wait(LAND / 3)
		end
		Sfx.playBanana(math.min(n, 8), 8)
		Sfx.cue("win", 1.12)
		Juice.bump(0.5)
		Juice.burst("banana", head.Position + up * 3)
		Pop.confetti(0.5, 0.3, 36)
		local top = Pop.text(g, "BANANA BUNCH!", 78, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.1), Size = UDim2.fromOffset(1400, 90), TextColor3 = Pop.GOLD }, true)
		Pop.tween(Pop.new("UIScale", { Scale = 2.2 }, top), 0.3, { Scale = 1 })
		local tag = Pop.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.82), Size = UDim2.fromOffset(0, 58), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = CREAM }, g)
		Pop.round(tag, 16)
		Pop.new("UIPadding", { PaddingLeft = UDim.new(0, 26), PaddingRight = UDim.new(0, 26) }, tag)
		Pop.text(tag, tostring(b:GetAttribute("Title") or "A Bunch"), 34, { Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X, TextColor3 = Pop.GLASS })
		Pop.tween(Pop.new("UIScale", { Scale = 0 }, tag), 0.35, { Scale = 1 })
		Cutaway.wait(0.5)
		local w = nextWorld(n)
		local id = idOf(b)
		local pay = (id and paid[id]) or (G.Reward + (G.Milestones[n] or 0)) -- what the server said it paid; its answer is nearly always here by now
		local line = Pop.text(g, ("+%d 🍌   ·   "):format(pay) .. (if opened then ("THAT OPENS %s!"):format(string.upper(opened.name)) elseif w then ("%d bunches  ·  %d more open %s"):format(n, w.need - n, w.name) else ("%d bunches"):format(n)), 26,
			{ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.91), Size = UDim2.fromOffset(1200, 34), TextColor3 = if opened then Pop.AQUA else CREAM }, true)
		Pop.tween(Pop.new("UIScale", { Scale = 1.6 }, line), 0.22, { Scale = 1 })
		Sfx.cue("tick")
		Cutaway.wait(1.15)
		if n > 1 and n % 3 == 0 and prize and not Cutaway.skipped() then -- every third one gets its own back
			dropped = os.clock()
			Cutaway.wait(0.2)
			player:SetAttribute("Pose", "bonk")
			Sfx.cue("cups", 0.8)
			Sfx.cue("rattle", 1.4)
			Cutaway.wait(0.75)
		else
			Cutaway.wait(0.35)
		end
		if b:GetAttribute("Gives") == "Bananarang" and not Cutaway.racing() then -- there was something else under there
			for _, l in { top, tag, line } do l:Destroy() end
			if prize then prize:Destroy() end
			if glow then glow:Destroy() end
			local src2 = ReplicatedStorage.Assets:FindFirstChild("Bananarang")
			local tool = if src2 then src2:Clone() :: Model else nil
			if tool then
				tool.Parent = workspace
				local t1, ray = os.clock(), nil :: any
				glow, ray = halo(head.Position + up * 3)
				local held = glow :: BasePart
				task.spawn(function()
					while held.Parent do
						local t = os.clock() - t1
						local p = head.Position + up * (2.7 + 0.12 * math.sin(t * 4) - 2 * math.exp(-t * 12))
						tool:PivotTo(CFrame.fromMatrix(p, up:Cross(face.Unit), up) * CFrame.Angles(math.rad(70), 0, 0) * CFrame.Angles(0, t * 3, 0))
						ray(CFrame.lookAlong(p - face.Unit * 1.4, face.Unit, up), t)
						task.wait()
					end
					tool:Destroy()
				end)
			end
			Sfx.cue("unlock")
			Juice.bump(0.6)
			local big = Pop.text(g, "YOU GOT THE BANANARANG!", 66, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.08), Size = UDim2.fromOffset(1500, 80), TextColor3 = Pop.GOLD }, true)
			Pop.tween(Pop.new("UIScale", { Scale = 2.2 }, big), 0.3, { Scale = 1 })
			local keys = if UserInputService.PreferredInput == Enum.PreferredInput.Touch then "Tap THROW" elseif UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then "Press L1" else "Press X"
			Pop.text(g, keys .. ". It makes enemies dizzy and lights crystals. It comes back. Most bananas do not", 26, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.86), Size = UDim2.fromOffset(1300, 40), TextColor3 = CREAM }, true)
			Cutaway.wait(3)
		end
		player:SetAttribute("Pose", nil)
		if not Cutaway.racing() then root.CFrame = old end -- a duel took you somewhere else meanwhile
		if prize then prize:Destroy() end
		if glow then glow:Destroy() end
		dim.Enabled, focus.Enabled = false, false
	end)
end

-- the story, in one picture: you beat the thing under the bed, and far away somebody turned over in his sleep (tools/w3/BigPeel). The shot is the
-- last one of that world's fly-over, which is known to touch nothing
local function meanwhile()
	local sky = Vector3.new(9000, 300, 11000)
	Pop.wipe(function()
		task.spawn(Cutaway.play, function(setView, g)
			player:SetAttribute("PreviewSnap", true)
			player:SetAttribute("PreviewLighting", "KING")
			setView(function(t)
				local u = Cutaway.ease(t / 3.4)
				return CFrame.lookAt(sky + Vector3.new(14, 40, 66):Lerp(Vector3.new(9, 43, 56), u), sky + Vector3.new(0, 46, 0)), 50
			end)
			Cutaway.bars(g)
			Cutaway.wait(0.7)
			Pop.text(g, "somewhere, a very large banana felt that", 40, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.82), Size = UDim2.fromOffset(1300, 50), TextColor3 = CREAM }, true)
			Sfx.cue("bricks", 0.6)
			Cutaway.wait(2.6)
			player:SetAttribute("PreviewLighting", nil)
			player:SetAttribute("PreviewSnap", nil)
		end)
	end)
end

-- a world just opened: go and look at it, right now
local function unveil(w: any)
	local f: any = nil
	for _, x in Config.WorldMap.Flagships do if x.id == w.id then f = x end end
	if not f then return end
	Pop.wipe(function()
		task.spawn(Cutaway.play, function(setView, g)
			player:SetAttribute("PreviewLighting", f.lighting)
			local r = f.camPos - f.camLook
			setView(function(t) return CFrame.lookAt(f.camLook + CFrame.Angles(0, -0.16 + t * 0.07, 0) * (r * (1.12 - 0.04 * t)), f.camLook), 60 end)
			task.wait(0.35)
			Sfx.cue("win")
			Pop.confetti(0.5, 0.4, 70)
			local a = Pop.text(g, "NEW WORLD", 40, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.68), Size = UDim2.fromOffset(1200, 50), TextColor3 = Pop.AQUA }, true)
			local l = Pop.text(g, string.upper(w.name), 92, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.79), Size = UDim2.fromOffset(1500, 104), TextColor3 = Pop.GOLD }, true)
			Pop.tween(Pop.new("UIScale", { Scale = 2 }, l), 0.35, { Scale = 1 })
			Pop.tween(Pop.new("UIScale", { Scale = 0 }, a), 0.35, { Scale = 1 })
			KevinCam.show(g, "look")
			Cutaway.wait(1)
			KevinCam.say("world")
			Cutaway.wait(2.1)
			player:SetAttribute("PreviewLighting", nil)
		end)
	end)
end

-- "Tell me when there is something new": Roblox's own prompt, once, after a few bunches, never before you know what the game is. Roblox decides who
-- may see it (13+, not asked in the last 30 days).
local ASK_AT = 6 -- no world opens at this count, so it never covers the unveiling
local function askOptIn()
	local service = game:GetService("ExperienceNotificationService")
	local ok, can = pcall(function() return service:CanPromptOptInAsync() end)
	if ok and can then pcall(function() service:PromptOptIn() end) end
end

local taking = false
local acked: { [string]: boolean } = {}
local function get(b: BasePart)
	local id = idOf(b)
	if not id or found[id] or taking then return end
	taking = true
	found[id] = true
	count += 1
	player:SetAttribute("BunchCount", count)
	if id == Config.Combat.RangBunch then player:SetAttribute("HasRang", true) end
	acked[id] = false
	task.spawn(function() -- the server sees you a moment later than you do: say it again until it agrees
		for _ = 1, 5 do
			remote:FireServer("touch", id)
			task.wait(0.5)
			if acked[id] then return end
		end
	end)
	local opened: any = nil
	for _, w in Config.Worlds do if w.need > 0 and w.need == count then opened = w end end
	if opened then
		for _, f in Config.WorldMap.Flagships do
			if f.id == opened.id then task.spawn(function() pcall(function() player:RequestStreamAroundAsync(f.camLook, 8) end) end) end
		end
	end
	task.spawn(function()
		local ok, err = pcall(moment, b, count, opened)
		if not ok then warn("[Bunches]", err) player:SetAttribute("Pose", nil) end
		for _, d in b:GetDescendants() do if d:IsA("BasePart") then d.LocalTransparencyModifier = 0 end end
		paint(b)
		refresh()
		if b:GetAttribute("Gives") and not opened and not Cutaway.racing() then meanwhile() end
		if opened then
			open[opened.id] = true
			if not Cutaway.racing() then unveil(opened) end
		end
		taking = false
		if count == ASK_AT and not Cutaway.racing() then askOptIn() end
	end)
end

remote.OnClientEvent:Connect(function(msg: any)
	if typeof(msg) ~= "table" then return end
	if msg.got then
		acked[msg.got] = true
		if typeof(msg.reward) == "number" then paid[msg.got] = msg.reward end
	end
	if not taking then -- mid-moment the local count is already ahead
		table.clear(found)
		count = 0
		for _, id in msg.found or {} do
			found[id] = true
			count += 1
		end
	end
	table.clear(open)
	for _, id in msg.open or {} do open[id] = true end
	ready = true
	player:SetAttribute("BunchCount", count)
	player:SetAttribute("HasRang", found[Config.Combat.RangBunch] == true)
	paintAll()
	refresh()
	signs()
end)
remote:FireServer("hello")

---------------------------------------------------------------- touching one, and falling off the world
local safe: Vector3? = nil
local lastPos: Vector3? = nil
local standing, rescuing = 0, false
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude
local fade = Pop.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Pop.GLASS, BackgroundTransparency = 1 }, Pop.screen("PopFade", 80))

local function rescue()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or rescuing then return end
	rescuing = true
	Sfx.cue("fall")
	Pop.tween(fade, 0.14, { BackgroundTransparency = 0 }, Enum.EasingStyle.Quad).Completed:Wait()
	local w = here()
	local map = w and workspace.Maps:FindFirstChild(w.id)
	local start = map and map:FindFirstChild("Start")
	local to = safe or (if start then start.Position + Vector3.yAxis * 3 else root.Position)
	root.AssemblyLinearVelocity = Vector3.zero
	root.CFrame = CFrame.new(to + Vector3.yAxis * 1.5) * root.CFrame.Rotation
	Juice.BounceFired:Fire(Vector3.zero) -- Movement drops what it was carrying
	task.wait(0.12)
	Pop.tween(fade, 0.25, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
	rescuing = false
end
Juice.RescueRequested.Event:Connect(rescue)

local function segment(a: Vector3, b: Vector3, p: Vector3): number
	local ab = b - a
	local l = ab:Dot(ab)
	return (a + ab * (if l > 1e-6 then math.clamp((p - a):Dot(ab) / l, 0, 1) else 0) - p).Magnitude
end
assert(math.abs(segment(Vector3.zero, Vector3.new(10, 0, 0), Vector3.new(5, 3, 0)) - 3) < 1e-6, "segment")

local tick = 0
RunService.Heartbeat:Connect(function(dt: number)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (char and root and hum) then lastPos = nil return end
	local pos = root.Position
	local grounded = hum.FloorMaterial ~= Enum.Material.Air
	if Juice.getGrapplePoint() then Juice.wideReach = true elseif grounded then Juice.wideReach = false end
	local w = here()
	if lastPos and (pos - lastPos).Magnitude > 60 then safe, standing = nil, 0 end -- you were taken somewhere else: the old spot is no good
	if w and not Cutaway.busy() and not taking then
		local from = if lastPos and (pos - lastPos).Magnitude < 60 then lastPos else pos
		if not Cutaway.racing() and ready then
			local reach = if Juice.wideReach then G.SwingRadius else G.PickupRadius
			for _, b in bunchesOf(w.id) do
				local hidden = b:GetAttribute("RevealBy") and not b:GetAttribute("Revealed")
				if b:IsA("BasePart") and not hidden and not b:GetAttribute("Locked") and not b:GetAttribute("Ghost") and segment(from, pos, b.Position) <= reach then
					get(b)
					break
				end
			end
		end
		-- solid, still ground you have stood on for a moment is where you come back to
		tick += dt
		if tick > 0.2 then
			tick = 0
			ray.FilterDescendantsInstances = { char }
			local hit = if grounded and player:GetAttribute("Ride") == nil then workspace:Raycast(pos, Vector3.yAxis * -6, ray) else nil
			local m = hit and hit.Instance:FindFirstAncestorWhichIsA("Model")
			local ok = hit and hit.Normal.Y > 0.85 and (hit.Instance :: BasePart).Anchored and not (m and #CollectionService:GetTags(m) > 0 and not m:HasTag("Laptop"))
			standing = if ok then standing + 1 else 0
			if standing >= 2 then safe = pos end
		end
		local map = workspace.Maps:FindFirstChild(w.id)
		local start = map and map:FindFirstChild("Start") :: BasePart?
		if start and pos.Y < start.Position.Y - (map:GetAttribute("FallDepth") or 72) and player:GetAttribute("Ride") ~= "Tube" and (not Cutaway.racing() or player:GetAttribute("DuelFoe")) then task.spawn(rescue) end
	end
	lastPos = pos
end)
player:GetAttributeChangedSignal("InCourse"):Connect(function() safe, lastPos = nil, nil end)
