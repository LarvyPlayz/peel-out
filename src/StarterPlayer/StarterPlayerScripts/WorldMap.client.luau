--!strict
-- The world map: not a menu but a little place (workspace.Maps.WorldMap, built by tools/w3/WorldMap) that you walk about on. On a path you can only
-- follow it; in the yard, the woods, the beaches and up on the cloud you are free to roam. Every level is a small Peelway you hop into. Stone
-- Kevins stand on the paths and want feeding before they let you by: that is how bunches open worlds, where you can see it.
-- It is the front door of the game (BootDone = "menu"), the M key, and where the Peelway at the start of every world takes you.
-- Nothing here touches your real body: it waits, held, where you left it.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Input = game:GetService("UserInputService")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local remotes = RS:WaitForChild("Remotes")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config")) :: any
local Land = require(Shared:WaitForChild("MapLand")) :: any
local MapMath = require(Shared:WaitForChild("MapMath"))
local Skins = require(Shared:WaitForChild("Skins"))
local Scripts = script.Parent
local Pop = require(Scripts:WaitForChild("Pop")) :: any
local Sfx = require(Scripts:WaitForChild("Sfx")) :: any
local Juice = require(Scripts:WaitForChild("Juice")) :: any
local BodyPose = require(Scripts:WaitForChild("BodyPose"))
local KevinCam = require(Scripts:WaitForChild("KevinCam")) :: any
local RideBody = require(Scripts:WaitForChild("RideBody")) :: any
local Peelway = require(script.Parent:WaitForChild("FeatureLib"):WaitForChild("Peelway")) :: any
local Logo = require(game:GetService("ReplicatedFirst"):WaitForChild("Logo") :: ModuleScript) :: any

local V3, UP = Vector3.new, Vector3.yAxis
local O: Vector3 = Config.WorldMap.Origin
local WALK, RUN, SIZE = 28, 42, 1.3
local OPEN = math.rad(-98)
local BUD = V3(0, 0, -8.5) -- a level's little Peelway stands behind its pad, so the path runs on past it
local REGION: { [string]: any } = {
	yard = { name = "KEVIN'S YARD", light = "SKY" }, room = { name = "BEDTIME HILL", light = "SKY" }, woods = { name = "EMERALD WOODS", light = "JUNGLE" }, beach = { name = "FLIP-FLOP BEACH", light = "ISLES" },
	isle = { name = "CASTLE ISLE", light = "ISLES" }, cloud = { name = "STARLIGHT STEPS", light = "STARLIGHT" }, peel = { name = "THE BIG PEEL", light = "STARLIGHT" },
}
local worlds: { [string]: any } = {}
for _, w in Config.Worlds do worlds[w.id] = w end
local cards: { [string]: any } = {}
for _, f in Config.WorldMap.Flagships do cards[f.id] = f end

---------------------------------------------------------------- what the server has told us
local found: { [string]: boolean } = {}
local count, total = 0, 0
local opened: { [string]: boolean } = { GiantRoom = true }
local pbs: { [string]: number } = {}
local heard = false
local function inWorld(prefix: string): number
	local n = 0
	for id in found do if string.sub(id, 1, #prefix) == prefix then n += 1 end end
	return n
end

---------------------------------------------------------------- the place
type Node = { id: string, def: any, p: Vector3, bud: Vector3, m: Model?, petals: { Model }, hinges: { CFrame }, k: number, v: number, pad: { BasePart }, flag: Model? }
local nodes: { [string]: Node } = {}
local lines: { any } = {}
local gates: { [string]: any } = {}
local solid: { [string]: { { number } } } = {} -- field -> obstacles, measured off what the builder tagged
local ready = false
local map: Instance? = nil
local critters: { any } = {}

local function setUp()
	if ready then return end
	local m = workspace:WaitForChild("Maps"):WaitForChild("WorldMap", 20)
	assert(m, "no WorldMap in workspace.Maps")
	map = m
	for id, def in Land.nodes do
		local y = if def.field then Land.fields[def.field].y else def.at[3]
		local n: Node = { id = id, def = def, p = V3(def.at[1], y, def.at[2]), bud = V3(def.at[1], y, def.at[2]) + BUD, m = m:FindFirstChild("Node_" .. id, true) :: Model?, petals = {}, hinges = {}, k = 0, v = 0, pad = {}, flag = nil }
		if n.m then
			for i = 1, 4 do
				local q = n.m:FindFirstChild("Petal" .. i) :: Model?
				if q then n.petals[i], n.hinges[i] = q, q:GetPivot() end
			end
			n.flag = n.m:FindFirstChild("Flag") :: Model?
			local pad = n.m:FindFirstChild("Pad")
			for _, d in if pad then pad:GetDescendants() else {} do if d:IsA("BasePart") and d.Name == "Plain" then table.insert(n.pad, d) end end
		end
		nodes[id] = n
	end
	for _, def in Land.paths do
		local l = MapMath.line(def)
		table.insert(lines, l)
		if def.gate then
			local g = m:FindFirstChild("Gate_" .. def.gate, true) :: Model?
			gates[def.gate] = { m = g, line = l, s = MapMath.near(l, def.gate_at[1], def.gate_at[2]), teeth = g and g:FindFirstChild("Teeth"), label = g and g:FindFirstChildWhichIsA("TextLabel", true), world = def.gate, down = 0, nod = 0 }
			local t = gates[def.gate].teeth
			if t then gates[def.gate].shut = (t :: Model):GetPivot() end
		end
	end
	for f in Land.fields do solid[f] = {} end
	for _, d in m:GetDescendants() do
		local f = d:GetAttribute("Blocks")
		if f and d:IsA("Model") then
			local at = (d:GetAttribute("BlockAt") or d:GetPivot().Position) - O
			table.insert(solid[f], { at.X, at.Z, (d:GetAttribute("BlockR") or 4) + 1.4 })
		end
	end
	-- a few locals with nothing better to do
	for _, c in m:GetDescendants() do
		if c:IsA("Model") and c:GetAttribute("Critter") then
			local at = c:GetPivot()
			local parts = {}
			for _, d in c:GetDescendants() do if d:IsA("BasePart") then table.insert(parts, d) end end
			table.insert(critters, { m = c, home = at.Position, p = at.Position, goal = at.Position, yaw = math.random() * 6, t = math.random() * 3, gone = 0, parts = parts })
		end
	end
	ready = true
end

---------------------------------------------------------------- Kevin, at map size
local rigModel: Model? = nil
local rig: BodyPose.Rig? = nil
local function dress()
	local skin = (player.Character and player.Character:GetAttribute("Skin") :: string?) or Skins.DEFAULT
	if rigModel and rigModel:GetAttribute("MapSkin") == skin then return end
	if rigModel then rigModel:Destroy() end
	local r = RS:WaitForChild("Assets"):WaitForChild("PeelRig"):Clone() :: Model
	r:SetAttribute("MapSkin", skin)
	Skins.dress(r, skin)
	r:ScaleTo(SIZE)
	rigModel, rig = r, BodyPose.rig(r)
end

---------------------------------------------------------------- where you are
local pos, vel, yaw = V3(0, 0, 8), Vector3.zero, math.pi
local field: string? = "yard"
local line: any, along = nil, 0
local hop, hopV = 0, 0
local phase = 0
local at: Node? = nil -- the stop you are standing at
local region = ""
local open, busy, inGame = false, false, false
local lookAt, zoom = pos, 1
local acting: ((number) -> (Vector3?, number?, string?, any?))? = nil -- a little scene has Kevin
local camScene: (() -> (CFrame, number))? = nil

local function ease(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function unlocked(n: Node): boolean
	local d = n.def
	return d.world == nil or opened[d.world] == true
end
local function gateOpen(g: any): boolean return g.down >= 0.99 end
local function placeAt(id: string)
	local n = nodes[id] or nodes.lobby
	field, line, along = n.def.field, nil, 0
	if not field then
		for _, l in lines do
			if l.a == id then line, along = l, 0 break elseif l.b == id then line, along = l, l.len break end
		end
	end
	pos = n.p + (if field then V3(0, 0, 8) else Vector3.zero)
	if field then pos = MapMath.keepIn(Land.fields[field].circles, pos, solid[field]) end
	vel, hop, hopV, at = Vector3.zero, 0, 0, nil
	lookAt = pos
end

---------------------------------------------------------------- the screen: one card at your feet, the count, a few round buttons
local gui = Pop.screen("PopWorldMap", 28)
gui.Enabled = false
local root = Pop.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1280, 720), BackgroundTransparency = 1 }, gui)
local fit = Pop.new("UIScale", {}, root)
local function layout()
	local s = workspace.CurrentCamera.ViewportSize
	fit.Scale = math.clamp(math.min(s.X / 1280, s.Y / 720), 0.5, 1.8)
	root.Size = UDim2.fromOffset(s.X / fit.Scale, s.Y / fit.Scale) -- always the whole screen, in our own units
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
layout()
local logo = Logo(root, 92)
logo.AnchorPoint, logo.Position = Vector2.new(0, 0), UDim2.fromOffset(26, 18)

local tally = Pop.new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24, 0, 22), Size = UDim2.fromOffset(0, 56), AutomaticSize = Enum.AutomaticSize.X }, root)
Pop.glass(tally, 28, 0.16)
Pop.new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 20) }, tally)
Pop.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8) }, tally)
Pop.icon(tally, "Bunch", UDim2.fromOffset(44, 44))
local tallyText = Pop.text(tally, "0", 30, { Size = UDim2.fromOffset(0, 40), AutomaticSize = Enum.AutomaticSize.X, TextColor3 = Pop.GOLD })

local side = Pop.new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24, 0, 92), Size = UDim2.fromOffset(64, 400), BackgroundTransparency = 1 }, root)
Pop.new("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Right }, side)
local function panel(scriptName: string, cmd: string, ...: any)
	local s = Scripts:FindFirstChild(scriptName)
	local c = s and s:FindFirstChild(cmd)
	if c and c:IsA("BindableEvent") then c:Fire(...) end
end
local function round(name: string, icon: string, go: () -> ()): TextButton
	local b = Pop.button(side, { name = name, text = "", style = "secondary", size = UDim2.fromOffset(60, 60), onClick = go, props = { LayoutOrder = #side:GetChildren() } })
	b:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
	Pop.icon(b, icon, UDim2.fromOffset(38, 38), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	return b
end
round("Skins", "Skins", function() panel("Rewards", "PanelCommand", "skins") end)
round("Free", "Gift", function() panel("Rewards", "PanelCommand", "free") end)
local shut: () -> ()
local function menu(tab: string) -- they live in the game's own menu, which the map covers: off the map first, also before the first trip
	inGame = true
	shut()
	panel("Menu", "MenuCommand", "open", tab)
end
round("Shop", "Shop", function() menu("shop") end)
round("Settings", "Settings", function() menu("settings") end)
local backBtn = Pop.button(root, { name = "Back", text = "BACK TO IT", style = "secondary", size = UDim2.fromOffset(150, 46), onClick = function() shut() end, props = { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 26, 1, -24) } })
local keysText = Pop.text(root, "", 20, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 28, 1, -82), Size = UDim2.fromOffset(420, 26), TextXAlignment = Enum.TextXAlignment.Left, TextTransparency = 0.1 }, true)

local title = Pop.text(root, "", 54, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.2), Size = UDim2.fromOffset(1000, 64), TextTransparency = 1 }, true)
local titleStroke = title:FindFirstChildOfClass("UIStroke")
titleStroke.Transparency = 1

local card = Pop.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 260), Size = UDim2.fromOffset(640, 176) }, root)
Pop.glass(card, 28, 0.08)
local name_ = Pop.text(card, "", 34, { Position = UDim2.fromOffset(26, 14), Size = UDim2.new(1, -230, 0, 40), TextXAlignment = Enum.TextXAlignment.Left, TextScaled = false })
local line_ = Pop.text(card, "", 19, { Position = UDim2.fromOffset(26, 54), Size = UDim2.new(1, -230, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Pop.SUB })
local pips = Pop.new("Frame", { Position = UDim2.fromOffset(26, 84), Size = UDim2.fromOffset(200, 26), BackgroundTransparency = 1 }, card)
Pop.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), VerticalAlignment = Enum.VerticalAlignment.Center }, pips)
local slots = Pop.new("Frame", { Position = UDim2.fromOffset(24, 118), Size = UDim2.new(1, -220, 0, 44), BackgroundTransparency = 1 }, card)
Pop.new("UIGridLayout", { CellSize = UDim2.fromOffset(21, 21), CellPadding = UDim2.fromOffset(2, 1), SortOrder = Enum.SortOrder.LayoutOrder }, slots)
local best = Pop.text(card, "", 18, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -26, 0, 22), Size = UDim2.fromOffset(170, 24), TextColor3 = Pop.AQUA })
local goBtn
goBtn = Pop.button(card, { name = "Go", text = "GO", style = "success", size = UDim2.fromOffset(170, 74), textSize = 34, props = { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -24) } })
local cardUp = false

local function showCard(n: Node?)
	local d = n and n.def
	local info = d and (if d.kind == "world" then cards[d.world] elseif d.kind == "flat" then Config.WorldMap.Flat[d.spot] else Config.WorldMap.Stops[d.kind])
	if not n or not info then
		if cardUp then
			cardUp = false
			Pop.tween(card, 0.22, { Position = UDim2.new(0.5, 0, 1, 260) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
		return
	end
	for _, c in pips:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
	for _, c in slots:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
	name_.Text, line_.Text = info.title, info.subtitle
	if info.stars then
		for i = 1, 5 do Pop.text(pips, "★", 26, { Size = UDim2.fromOffset(26, 26), LayoutOrder = i, TextColor3 = if i <= info.stars then Pop.GOLD else Pop.EDGE }) end
	end
	local w = if d.kind == "world" then worlds[d.world] else nil
	if w then -- one little bunch for each of its bunches
		local have = inWorld(w.prefix)
		for i = 1, w.total do Pop.icon(slots, "Bunch", UDim2.fromOffset(21, 21), { LayoutOrder = i, ImageColor3 = if i <= have then Pop.WHITE else Pop.EDGE }) end
	elseif info.bunch then
		Pop.icon(slots, "Bunch", UDim2.fromOffset(21, 21), { ImageColor3 = if found[info.bunch] then Pop.WHITE else Pop.EDGE })
	end
	local pb = d.kind == "world" and pbs[d.world]
	best.Text = if pb then ("BEST %d:%02d.%02d"):format(pb // 60000, pb // 1000 % 60, pb // 10 % 100) else ""
	local ok = unlocked(n)
	goBtn.Text = if ok then (info.go or "GO!") else "🔒"
	Pop.paint(goBtn, if ok then "success" else "secondary")
	if not cardUp then Pop.tween(card, 0.34, { Position = UDim2.new(0.5, 0, 1, -22) }) end
	cardUp = true
	Sfx.cue("hover", 1.2)
end

local function splash(text: string)
	title.Text = text
	title.TextTransparency, titleStroke.Transparency = 0, 0.2
	local s = title:FindFirstChildOfClass("UIScale") or Pop.new("UIScale", {}, title)
	s.Scale = 1.5
	Pop.tween(s, 0.35, { Scale = 1 })
	task.delay(1.6, function()
		if title.Text ~= text then return end
		Pop.tween(title, 0.5, { TextTransparency = 1 }, Enum.EasingStyle.Quad)
		Pop.tween(titleStroke, 0.5, { Transparency = 1 }, Enum.EasingStyle.Quad)
	end)
end

---------------------------------------------------------------- how the place looks for what you have
local function refresh()
	if not ready then return end
	tallyText.Text = if total > 0 then ("%d / %d"):format(count, total) else tostring(count)
	for _, n in nodes do
		local d = n.def
		local ok = unlocked(n)
		local w = d.world and worlds[d.world]
		local done = if d.kind == "flat" then found[(Config.WorldMap.Flat[d.spot] or {}).bunch or ""] == true elseif w then inWorld(w.prefix) >= w.total else false
		local started = if w and d.kind == "world" then inWorld(w.prefix) > 0 else done
		for _, p in n.pad do p.Color = if not ok then Color3.fromHex("8C93A8") elseif done then Color3.fromHex("FFD43F") elseif d.kind == "flat" then Color3.fromHex("FF86B2") elseif d.kind == "world" then Color3.fromHex("5BF2DA") else Color3.fromHex("A5B8FF") end
		if n.flag then -- the flag goes up with your first bunch there, and turns gold with the last
			for _, p in n.flag:GetDescendants() do
				if p:IsA("BasePart") then
					p.LocalTransparencyModifier = if started then 0 else 1
					if p.Name == "Plain" then p.Color = if done then Color3.fromHex("FFD43F") else Color3.fromHex("FF5A6E") end
				end
			end
		end
	end
	for id, g in gates do
		local w = worlds[id]
		if g.label then g.label.Text = if not w then "SOON" elseif opened[id] and player:GetAttribute("Seen_gate_" .. id) then "" else tostring(w.need) end
		if opened[id] and player:GetAttribute("Seen_gate_" .. id) then g.down = 1 end
		if g.teeth then (g.teeth :: Model):PivotTo(g.shut - UP * 12 * g.down) end
	end
	if at then showCard(at) end
end

---------------------------------------------------------------- feeding a stone Kevin
local seenRemote = remotes:WaitForChild("HintSeen") :: RemoteEvent
local say = Pop.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromOffset(0, 58), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Pop.CREAM, Visible = false }, root)
Pop.round(say, 20)
Pop.new("UIPadding", { PaddingLeft = UDim.new(0, 22), PaddingRight = UDim.new(0, 22) }, say)
local sayText = Pop.text(say, "", 26, { Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X, TextColor3 = Pop.GLASS })
local sayAt = 0
local function speak(g: any, text: string, t: number)
	sayText.Text, say.Visible, sayAt = text, true, os.clock() + t
	g.saying = true
	Sfx.cue("boing", 0.5, 0.5)
end

local function feed(g: any)
	local w = worlds[g.world]
	if not w or not g.m then return end
	busy = true
	showCard(nil)
	local mouth = (g.m :: Model):GetPivot() * CFrame.new(0, 6.5, -4)
	local start = os.clock()
	camScene = function()
		local t = os.clock() - start
		local p = mouth.Position
		return CFrame.lookAt(p + V3(-14 + 3 * ease(t / 4), 12, 44 - 9 * ease(t / 1.5)), p + V3(0, 4, 0)), 38
	end
	acting = function(dt: number) return pos, nil, if os.clock() - start < 0.5 then nil else "point" end
	local bars = Pop.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
	KevinCam.show(bars, "look")
	task.wait(0.5)
	local src = RS.Assets:FindFirstChild("Bunch") :: Model
	local n = math.min(w.need, 12)
	for i = 1, n do -- one after another, faster and faster, off the top of your head into its mouth
		task.spawn(function()
			local b = src:Clone()
			b:ScaleTo(0.75)
			for _, d in b:GetDescendants() do if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanQuery = true, false, false end end
			b.Parent = workspace
			local t0, from = os.clock(), O + pos + UP * 9
			while os.clock() - t0 < 0.42 do
				local u = (os.clock() - t0) / 0.42
				b:PivotTo(CFrame.new(from:Lerp(mouth.Position, u) + UP * math.sin(u * math.pi) * 9) * CFrame.Angles(u * 9, u * 7, 0))
				RunService.RenderStepped:Wait()
			end
			b:Destroy()
			g.nod = os.clock()
			Sfx.cue("chomp", 0.9 + i * 0.04, 0.8)
			if g.label then g.label.Text = tostring(math.max(0, w.need - math.ceil(i / n * w.need))) end
		end)
		task.wait(math.max(0.08, 0.26 - i * 0.02))
	end
	task.wait(0.55)
	if g.label then g.label.Text = "" end
	speak(g, "*burp*", 1.1)
	Sfx.cue("slip", 0.5)
	KevinCam.say("gate")
	local t0 = os.clock()
	while os.clock() - t0 < 0.7 do -- the teeth sink into the ground
		g.down = ease((os.clock() - t0) / 0.7)
		if g.teeth then (g.teeth :: Model):PivotTo((g.shut - UP * 12 * g.down) * CFrame.new(math.sin(os.clock() * 60) * 0.15, 0, 0)) end
		RunService.RenderStepped:Wait()
	end
	g.down = 1
	Sfx.cue("bricks", 0.8)
	Sfx.cue("win", 1.1)
	seenRemote:FireServer("gate_" .. g.world)
	player:SetAttribute("Seen_gate_" .. g.world, true)
	-- and the way on lights up, stone by stone
	local stones = {}
	local folder = (map :: Instance):FindFirstChild("Path_" .. g.line.id, true)
	for _, s in if folder then folder:GetChildren() else {} do if s:IsA("Model") and (s:GetAttribute("S") or 0) > g.s then table.insert(stones, s) end end
	table.sort(stones, function(a, b) return a:GetAttribute("S") < b:GetAttribute("S") end)
	local runs = os.clock()
	local l, s0, s1 = g.line, g.s, g.line.len
	camScene = function()
		local u = ease((os.clock() - runs) / math.max(1, #stones * 0.06))
		local p = O + MapMath.along(l, s0 + (s1 - s0) * u)
		return CFrame.lookAt(p + V3(0, 40, 66), p + V3(0, 2, 0)), 34
	end
	for i, s in stones do
		for _, d in s:GetDescendants() do
			if d:IsA("BasePart") then
				d.Color = Color3.fromHex("FFE27A")
				Pop.tween(d, 1.2, { Color = Color3.new(1, 1, 1) }, Enum.EasingStyle.Quad)
			end
		end
		local home = s:GetPivot()
		task.spawn(function()
			local t1 = os.clock()
			while os.clock() - t1 < 0.3 do
				s:PivotTo(home + UP * 2.2 * math.sin((os.clock() - t1) / 0.3 * math.pi))
				RunService.RenderStepped:Wait()
			end
			s:PivotTo(home)
		end)
		Sfx.playScale(i % 8 + 1, 0.6)
		task.wait(0.06)
	end
	task.wait(0.7)
	KevinCam.hide()
	bars:Destroy()
	acting, camScene, busy = nil, nil, false
	refresh()
end

---------------------------------------------------------------- going somewhere
local arrived: string? = nil
local covered: { [ScreenGui]: boolean } = {} -- the game's own screen furniture, put away while you are here
local function cover(g: Instance)
	if open and g:IsA("ScreenGui") and g.Enabled and g.Name ~= "Loading" and string.sub(g.Name, 1, 3) ~= "Pop" and g.Name ~= "TouchGui" then covered[g], g.Enabled = true, false end
end
pg.ChildAdded:Connect(function(g) task.defer(cover, g) end)
local camOwner: string? = nil -- who had the camera before the map took it: a 2D stage or a planet gets it back
local function leaveMap()
	open = false
	gui.Enabled = false
	for g in covered do if g.Parent then g.Enabled = true end end
	table.clear(covered)
	player:SetAttribute("WorldMenuOpen", false)
	player:SetAttribute("PreviewLighting", nil)
	player:SetAttribute("TitleOrbit", nil)
	local blur = Lighting:FindFirstChild("PeelMapFocus")
	if blur then blur:Destroy() end
	if rigModel then rigModel.Parent = nil end
	local char = player.Character
	local body = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if body then
		body.AssemblyLinearVelocity = Vector3.zero
		body.Anchored = false
	end
	local cam = workspace.CurrentCamera
	cam.CameraType, cam.FieldOfView = Enum.CameraType.Custom, Juice.baseFov()
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then cam.CameraSubject = hum end
	if Juice.getExternalCamera() == "WorldMap" then Juice.setExternalCamera(camOwner) end
end
local function travel(id: string, spot: string?): boolean
	arrived = nil
	player:SetAttribute("ArriveAt", if player:GetAttribute("InCourse") ~= id then spot else nil); -- StageIntro takes it when the world changes
	(remotes:WaitForChild("GoToCourse") :: RemoteEvent):FireServer(id, spot)
	local t = os.clock() + 5
	while arrived ~= id and os.clock() < t do task.wait() end
	return arrived == id
end
shut = function()
	if not open or busy or not inGame then return end
	busy = true
	Pop.iris(function() return O + pos + UP * 4 end, function()
		leaveMap()
		busy = false
		local body = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local id = player:GetAttribute("InCourse")
		local world = if typeof(id) == "string" then workspace.Maps:FindFirstChild(id) else nil
		local bud = world and Peelway.homeOf(world)
		if body and bud and (body.Position - bud.cf.Position).Magnitude < 12 then Peelway.burst(bud) end -- you left by it and changed your mind: out again, not back in
		return if body then function() return body.Position end else nil
	end)
end

local function hopInto(n: Node)
	local d = n.def
	if busy then return end
	if not unlocked(n) then
		Sfx.cue("nope")
		return
	end
	if d.kind == "shop" then menu("shop") return end
	if d.kind == "gifts" then panel("Rewards", "PanelCommand", "free") return end
	busy = true
	RideBody.release() -- a planet or the sea lets go of you now, not over there
	showCard(nil)
	Sfx.cue("jump")
	local from, t0 = pos, os.clock()
	acting = function()
		local u = math.clamp((os.clock() - t0) / 0.42, 0, 1)
		return from:Lerp(n.bud, u) + UP * (math.sin(u * math.pi) * 7 - 2 * u * u), u * 8, "ball"
	end
	local c0 = workspace.CurrentCamera.CFrame
	camScene = function()
		local u = ease((os.clock() - t0) / 0.8)
		local p = O + n.bud + UP * 3
		return c0:Lerp(CFrame.lookAt(p + V3(0, 17, 30), p), u * 0.75), 34
	end
	task.wait(0.4)
	n.shut = true :: any
	Sfx.cue("close", 0.9)
	Sfx.cue("mini", 0.7)
	if rigModel then rigModel.Parent = nil end
	task.wait(0.12)
	Pop.iris(function() return O + n.bud + UP * 4 end, function()
		local ok = open and travel(if d.kind == "lobby" then "Lobby2" else d.world, if d.kind == "flat" then d.spot else nil)
		n.shut, acting, camScene, busy = nil :: any, nil, nil, false
		if ok then
			inGame, camOwner = true, nil -- whoever had it stayed behind
			leaveMap()
			return nil
		end
		if not open then return nil end -- a duel took you off the map meanwhile
		pos = n.p + V3(0, 0, 7)
		if rigModel then rigModel.Parent = workspace end
		return nil
	end)
end
goBtn.Activated:Connect(function() if at then hopInto(at) end end)

---------------------------------------------------------------- steering
local moveAction: InputAction? = nil
task.spawn(function()
	local pm = game:GetService("StarterPlayer"):WaitForChild("PlayerModule", 30)
	local ctx = pm and pm:WaitForChild("InputContexts", 10)
	local char = ctx and ctx:WaitForChild("CharacterContext", 10)
	moveAction = char and char:WaitForChild("MoveAction", 10) :: any
end)
local pointer: Vector2?, finger: InputObject? = nil, nil -- press on the ground and he comes to you
Input.InputBegan:Connect(function(i, gpe)
	if open and not gpe and not pointer and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then pointer, finger = Vector2.new(i.Position.X, i.Position.Y), i end
end)
Input.InputChanged:Connect(function(i)
	if pointer and (i.UserInputType == Enum.UserInputType.MouseMovement or i == finger) then pointer = Vector2.new(i.Position.X, i.Position.Y) end
end)
Input.InputEnded:Connect(function(i)
	if i == finger then pointer, finger = nil, nil end
end)
Input.WindowFocusReleased:Connect(function() pointer, finger = nil, nil end)
local function wish(): Vector3 -- x right, z toward you
	if player:GetAttribute("PopOpen") then return Vector3.zero end -- a panel is up
	local function k(a: Enum.KeyCode, b: Enum.KeyCode, c: Enum.KeyCode): number return if Input:IsKeyDown(a) or Input:IsKeyDown(b) or Input:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, c) then 1 else 0 end
	local x = k(Enum.KeyCode.D, Enum.KeyCode.Right, Enum.KeyCode.DPadRight) - k(Enum.KeyCode.A, Enum.KeyCode.Left, Enum.KeyCode.DPadLeft)
	local z = k(Enum.KeyCode.S, Enum.KeyCode.Down, Enum.KeyCode.DPadDown) - k(Enum.KeyCode.W, Enum.KeyCode.Up, Enum.KeyCode.DPadUp)
	if x ~= 0 or z ~= 0 then return V3(x, 0, z).Unit end
	local mv = if moveAction then moveAction:GetState() :: Vector2 else Vector2.zero
	if mv.Magnitude > 0.15 then return V3(mv.X, 0, -mv.Y) end
	if pointer then
		local here = workspace.CurrentCamera:WorldToScreenPoint(O + pos + UP * 2)
		local d = pointer - Vector2.new(here.X, here.Y)
		if d.Magnitude > 34 then return V3(d.X, 0, d.Y * 1.35).Unit end
	end
	return Vector3.zero
end

local function nearestStop(): Node?
	local bestN: Node?, bestD = nil, 6.4
	for _, n in nodes do
		local d = (V3(n.p.X, 0, n.p.Z) - V3(pos.X, 0, pos.Z)).Magnitude
		if d < bestD then bestN, bestD = n, d end
	end
	return bestN
end
local function regionNow(): string
	if field then return field end
	if line then
		local there = if along < line.len / 2 then line.a else line.b
		return if Land.fields[there] then there elseif there == "theatre" then "room" else there
	end
	return region
end

local blockedAt = 0
local function walk(dt: number)
	local w = wish()
	local fast = Input:IsKeyDown(Enum.KeyCode.LeftShift) or Input:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonX) or w.Magnitude > 0.95 and Input.PreferredInput == Enum.PreferredInput.Touch
	local top = if fast then RUN else WALK
	if field then
		vel += (w * top - vel) * (1 - math.exp(-11 * dt))
		local to = pos + vel * dt
		local f = Land.fields[field]
		-- off the edge where a path leaves: from here on you follow it
		for _, l in lines do
			local here = if l.a == field then 0 elseif l.b == field then l.len else nil
			if here and w.Magnitude > 0.3 then
				local p, d = MapMath.along(l, here)
				local out = if here == 0 then d else -d
				if (V3(p.X, 0, p.Z) - V3(pos.X, 0, pos.Z)).Magnitude < 4.5 and V3(out.X, 0, out.Z).Unit:Dot(w.Unit) > 0.45 then
					line, along, field = l, here + (if here == 0 then 0.1 else -0.1), nil
					vel = V3(vel:Dot(V3(d.X, 0, d.Z).Unit), 0, 0) -- on a path vel.X is the speed along it
					return
				end
			end
		end
		pos = MapMath.keepIn(f.circles, V3(to.X, f.y, to.Z), solid[field])
		return
	end
	local l = line
	if not l then return end
	local _, d = MapMath.along(l, along)
	local flat = V3(d.X, 0, d.Z).Unit
	local push = w:Dot(flat)
	-- standing at a stop, the way you push picks the path
	if along < 0.6 or along > l.len - 0.6 then
		local stop = if along < 0.6 then l.a else l.b
		if not Land.fields[stop] and w.Magnitude > 0.3 then
			local bestL, bestS, bestDot = l, along, -1
			for _, o in lines do
				local s = if o.a == stop then 0 elseif o.b == stop then o.len else nil
				if s then
					local _, t = MapMath.along(o, math.abs(s - 2))
					t = if s == 0 then t else -t
					local dot = V3(t.X, 0, t.Z).Unit:Dot(w.Unit)
					if dot > bestDot then bestL, bestS, bestDot = o, s, dot end
				end
			end
			if bestDot > 0.35 then
				if bestL ~= l then line, along, l = bestL, bestS, bestL end -- never put him back on the spot he is walking off
				push = if bestS == 0 then math.max(bestDot, 0.4) else -math.max(bestDot, 0.4)
			end
		end
	end
	if math.abs(push) < 0.2 then push = 0 else push = math.sign(push) * w.Magnitude end
	local v = vel.X + (push * top - vel.X) * (1 - math.exp(-11 * dt)) -- along a path only the speed along it counts; kept in vel.X
	local s = along + v * dt
	if l.def.gate then
		local g = gates[l.def.gate]
		if not gateOpen(g) and s > g.s - 7 and s < g.s + 7 then
			s = if along <= g.s then g.s - 7 else g.s + 7
			v = 0
			if push < -0.3 and along > g.s then -- you came into that world another way (a door in Peelhaven): he lets you out from behind
				g.down = 1
				seenRemote:FireServer("gate_" .. g.world)
				player:SetAttribute("Seen_gate_" .. g.world, true)
				refresh()
			end
			if push > 0.3 and along <= g.s and os.clock() - blockedAt > 2.6 then
				blockedAt = os.clock()
				local need = worlds[l.def.gate]
				if need and opened[l.def.gate] then
					task.spawn(feed, g)
				else
					g.nod = os.clock()
					speak(g, if not need then "come back later. still chewing." else ("%d more bunches. i am hungry."):format(math.max(1, need.need - count)), 2.4)
				end
			end
		end
	end
	if s <= 0 or s >= l.len then
		local there = if s <= 0 then l.a else l.b
		s = math.clamp(s, 0, l.len)
		if Land.fields[there] then
			local p = MapMath.along(l, s)
			field, line, pos = there, nil, p
			vel = flat * v
			return
		end
		if not (push ~= 0 and math.sign(push) == (if s <= 0 then -1 else 1)) then v *= 0.5 end
	end
	along = s
	pos = MapMath.along(l, s)
	vel = V3(v, 0, 0)
end

---------------------------------------------------------------- every frame
local raft: Model? = nil
local function frame(dt: number)
	dt = math.min(dt, 0.05)
	local now = os.clock()
	local before = pos
	local pose, spin: number? = nil :: string?, nil
	if acting then
		local p, s, m = acting(dt)
		pos, spin, pose = p or pos, s, m
	elseif not busy then
		walk(dt)
		hopV -= 95 * dt
		hop = math.max(0, hop + hopV * dt)
		if hop <= 0 then hopV = 0 end
	end
	local moved = pos - before
	local speed = V3(moved.X, 0, moved.Z).Magnitude / math.max(dt, 1e-3)
	if speed > 2 and not spin then
		local goal = math.atan2(-moved.X, -moved.Z)
		yaw += ((goal - yaw + math.pi) % (2 * math.pi) - math.pi) * (1 - math.exp(-14 * dt))
	elseif not spin and not line and speed < 1 then
		yaw += ((math.pi - yaw + math.pi) % (2 * math.pi) - math.pi) * (1 - math.exp(-2.5 * dt)) -- left alone he turns to look at you
	end
	local onRaft = line and line.def.raft and along > 6 and along < line.len - 6
	raft = raft or map and map:FindFirstChild("MapRaft", true) :: Model?
	if raft then
		local l = nil
		for _, q in lines do if q.def.raft then l = q end end
		if l then
			local s = if line == l then math.clamp(along, 8, l.len - 8) elseif region == "isle" or region == "cloud" or region == "peel" then l.len - 8 else 8
			local p, d = MapMath.along(l, s)
			raft:PivotTo(raft:GetPivot():Lerp(CFrame.lookAlong(O + V3(p.X, Land.sea + 0.6 + 0.3 * math.sin(now * 1.7), p.Z), V3(d.X, 0.03 * math.sin(now * 2), d.Z)), 1 - math.exp(-7 * dt)))
			if onRaft then pos = V3(pos.X, Land.sea + 2, pos.Z) end
		end
	end
	if rigModel and rig and rigModel.Parent then
		phase = (phase + 2 * math.pi * speed * dt / (BodyPose.stride(speed) * SIZE)) % (2 * math.pi)
		local feet = O + pos + UP * hop
		rigModel:PivotTo(CFrame.new(feet + UP * 3 * SIZE) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(if spin then -spin else 0, 0, 0))
		local mode = pose or (if hop > 0.1 then "air" else "ground")
		BodyPose.apply(rig, mode, { t = now, phase = phase, speed = if onRaft then 0 else speed, vy = hopV, still = 1, jump = if hopV > 0 then 1 else 0 }, dt)
	end

	-- stops
	if not busy then
		local n = nearestStop()
		if n ~= at then
			at = n
			showCard(n)
		end
	end
	local r = regionNow()
	if r ~= region then
		region = r
		local info = REGION[r]
		if info then
			player:SetAttribute("PreviewLighting", info.light)
			splash(info.name)
		end
	end
	for _, n in nodes do
		local want = if (n :: any).shut then 0 elseif unlocked(n) and (n == at or (n.bud - pos).Magnitude < 15) then 1 else 0
		n.v += ((want - n.k) * (if (n :: any).shut then 420 else 150) - n.v * 13) * math.min(dt, 0.03)
		n.k = math.max(0, n.k + n.v * math.min(dt, 0.03))
		local beat = (now * 0.4 + n.p.X) % 2.4
		local shiver = if want == 0 and unlocked(n) and beat < 0.35 then 0.04 * math.abs(math.sin(beat / 0.35 * math.pi * 3)) else 0
		for i, q in n.petals do q:PivotTo(n.hinges[i] * CFrame.Angles(OPEN * (n.k + shiver), 0, 0)) end
	end
	for _, g in gates do -- they chew, they shake their heads
		local since = now - g.nod
		if g.m and not g.base then g.base = (g.m :: Model):GetPivot() end
		if g.m and since < 0.6 and g.face == nil then g.face = g.m:FindFirstChild("Face") g.faceAt = g.face and (g.face :: Model):GetPivot() end
		if g.face then (g.face :: Model):PivotTo(g.faceAt * CFrame.Angles(0.05 * math.exp(-5 * since) * math.sin(since * 40), 0.04 * math.exp(-4 * since) * math.sin(since * 26), 0)) end
	end
	if say.Visible then
		if now > sayAt then
			say.Visible = false
			for _, g in gates do g.saying = nil end
		end
		for _, g in gates do
			if g.saying and g.m then
				local q = workspace.CurrentCamera:WorldToViewportPoint((g.m :: Model):GetPivot().Position + UP * 25)
				say.Position = UDim2.fromOffset(q.X / fit.Scale, q.Y / fit.Scale)
			end
		end
	end
	for _, c in critters do -- wander, get bumped, go pop, come back
		c.t -= dt
		if c.gone > 0 then
			c.gone -= dt
			if c.gone <= 0 then
				c.p = c.home
				for _, p in c.parts do p.LocalTransparencyModifier = 0 end
			end
			continue
		end
		if c.t <= 0 then
			c.t = 1.5 + math.random() * 3
			local a = math.random() * math.pi * 2
			c.goal = c.home + V3(math.cos(a), 0, math.sin(a)) * math.random() * 8
		end
		local d = c.goal - c.p
		local run = if d.Magnitude > 0.4 then 1 else 0
		if run == 1 then
			c.p += d.Unit * math.min(5 * dt, d.Magnitude)
			c.yaw = math.atan2(-d.X, -d.Z)
		end
		c.m:PivotTo(CFrame.new(c.p + UP * math.abs(math.sin(now * 8 + c.home.X)) * 0.8 * run) * CFrame.Angles(0, c.yaw, 0))
		if (c.p - O - pos).Magnitude < 4 and not busy then
			c.gone = 14
			for _, p in c.parts do p.LocalTransparencyModifier = 1 end
			Sfx.cue("pot")
			Sfx.cue("mushroom", 1.2)
			Juice.burst("banana", c.p + UP * 2);
			(remotes:WaitForChild("GoldenEvent") :: RemoteEvent):FireServer("stomp")
			hopV = 26
			hop = 0.1
		end
	end

	-- the camera: from the front, a long lens, a little ahead of where you are going. A diorama, not a world
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	local lead = if line then MapMath.along(line, along + vel.X * 0.45) else pos + V3(vel.X, 0, vel.Z) * 0.4
	local goal = V3(lead.X, pos.Y, lead.Z)
	lookAt += (goal - lookAt) * (1 - math.exp(-3.6 * dt))
	zoom += ((if at and speed < 4 then 0.86 else 1) - zoom) * (1 - math.exp(-2.4 * dt))
	if camScene then
		cam.CFrame, cam.FieldOfView = camScene()
	else
		local sway = if player:GetAttribute("SetReducedMotion") then 0 else math.sin(now * 0.4) * 0.8
		local eye = V3(sway, 52, 92) * zoom
		local wide = math.clamp(1.6 / (cam.ViewportSize.X / math.max(cam.ViewportSize.Y, 1)), 1, 2) -- tall screens stand further back
		cam.CFrame, cam.FieldOfView = CFrame.lookAt(O + lookAt + eye * wide, O + lookAt + V3(sway * 0.3, 2, 1)), 34
	end
	local blur = Lighting:FindFirstChild("PeelMapFocus") :: DepthOfFieldEffect?
	if blur then blur.FocusDistance = (cam.CFrame.Position - O - pos).Magnitude end
end

---------------------------------------------------------------- opening up
local function arriveAt(): string
	local id = player:GetAttribute("InCourse")
	for n, d in Land.nodes do if d.kind == "world" and d.world == id then return n end end
	if inGame then return "lobby" end
	local last = "lobby" -- the newest world you have opened and not finished
	for _, w in Config.Worlds do
		if opened[w.id] and player:GetAttribute("Seen_gate_" .. w.id) and count > 0 then
			for n, d in Land.nodes do if d.kind == "world" and d.world == w.id then last = n end end
		end
	end
	return last
end
local function mayOpen(): boolean
	for _, a in { "Intro", "StageIntro", "Cutscene", "InRound", "Racing" } do if player:GetAttribute(a) then return false end end
	return not open and not busy
end
local function openMap()
	if not mayOpen() then return end
	local ok, why = pcall(setUp)
	if not ok then warn("[WorldMap]", why) return end
	open = true
	panel("Menu", "SetsCommand", "close")
	player:SetAttribute("WorldMenuOpen", true)
	local body = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if body then
		body.AssemblyLinearVelocity = Vector3.zero
		body.Anchored = true
	end
	camOwner = Juice.getExternalCamera()
	Juice.setExternalCamera("WorldMap")
	dress()
	if rigModel then rigModel.Parent = workspace end
	local id = arriveAt()
	placeAt(id)
	region = ""
	refresh()
	gui.Enabled = true
	for _, g in pg:GetChildren() do cover(g) end
	backBtn.Visible = inGame
	local touch, pad = Input.PreferredInput == Enum.PreferredInput.Touch, Input.PreferredInput == Enum.PreferredInput.Gamepad
	if touch then backBtn.AnchorPoint, backBtn.Position = Vector2.zero, UDim2.fromOffset(304, 40) end -- his thumb is in the other corner
	keysText.Text = if touch then "Walk him about. Tap GO" elseif pad then "Stick to walk, A to go in" else "WASD to walk, SPACE to go in"
	Pop.new("DepthOfFieldEffect", { Name = "PeelMapFocus", FocusDistance = 95, InFocusRadius = 34, NearIntensity = 0.28, FarIntensity = 0.3 }, Lighting)
	-- out of the bud he came by
	local n = nodes[id]
	if n and #n.petals > 0 then
		n.k, n.v = 0.1, 16
		local t0, to = os.clock(), pos
		acting = function()
			local u = math.clamp((os.clock() - t0) / 0.5, 0, 1)
			return n.bud:Lerp(to, u) + UP * math.sin(u * math.pi) * 9, (1 - u) * 7, if u < 1 then "ball" else "ground"
		end
		Sfx.cue("boing")
		task.delay(0.5, function() acting = nil end)
	end
end

local tidy = 0
RunService:BindToRenderStep("PeelWorldMap", Enum.RenderPriority.Camera.Value + 15, function(dt: number)
	if not open then return end
	tidy -= dt
	if tidy < 0 then -- things that switch themselves back on
		tidy = 0.3
		for _, g in pg:GetChildren() do cover(g) end
		local body = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if body then body.Anchored = true end -- also the one you get if you reset while you are here
	end
	if Juice.getExternalCamera() ~= "WorldMap" then -- whoever had it is done with it (or somebody new wants it next)
		camOwner = Juice.getExternalCamera()
		Juice.setExternalCamera("WorldMap")
	end
	local ok, why = pcall(frame, dt)
	if not ok then
		warn("[WorldMap]", why)
		acting, camScene, busy = nil, nil, false
		leaveMap()
	end
end)

local cmd = Instance.new("BindableEvent")
cmd.Name, cmd.Parent = "WorldMapCommand", script
cmd.Event:Connect(function(how: any)
	if how == "close" then shut() elseif how == "open" then inGame = true openMap() elseif open then shut() else inGame = true openMap() end
end)
Input.InputBegan:Connect(function(i, gpe)
	if Input:GetFocusedTextBox() then return end
	local k = i.KeyCode
	if k == Enum.KeyCode.M and not gpe then
		if open then if not player:GetAttribute("PopOpen") then shut() end elseif inGame and mayOpen() then Pop.iris(function() return workspace.CurrentCamera.CFrame.Position + workspace.CurrentCamera.CFrame.LookVector * 20 end, function() openMap() return function() return O + pos + UP * 4 end end) end
	elseif open and not busy and not player:GetAttribute("PopOpen") and not game:GetService("GuiService").SelectedObject and (k == Enum.KeyCode.Space or k == Enum.KeyCode.Return or k == Enum.KeyCode.ButtonA) then
		if at then hopInto(at) elseif hop <= 0 then hopV, hop = 30, 0.05 Sfx.cue("jump") end
	elseif open and k == Enum.KeyCode.ButtonB and not player:GetAttribute("PopOpen") then
		shut()
	end
end)

---------------------------------------------------------------- news
local function on(name: string, fn: (any, any) -> ())
	task.spawn(function() (remotes:WaitForChild(name) :: RemoteEvent).OnClientEvent:Connect(fn) end)
end
on("MenuState", function(d)
	for _, c in if type(d) == "table" and type(d.courses) == "table" then d.courses else {} do if c.mapId then pbs[c.mapId] = c.pbMs end end
	refresh()
end)
on("GoldenEvent", function(d)
	if type(d) ~= "table" then return end
	if type(d.found) == "table" then
		table.clear(found)
		count = #d.found
		for _, id in d.found do found[id] = true end
	end
	total = tonumber(d.total) or total
	if type(d.open) == "table" then
		table.clear(opened)
		for _, id in d.open do opened[id] = true end
	end
	heard = true
	refresh()
end)
on("GoToCourse", function(id) arrived = id end)
task.spawn(function()
	(remotes:WaitForChild("MenuState") :: RemoteEvent):FireServer();
	(remotes:WaitForChild("GoldenEvent") :: RemoteEvent):FireServer("hello")
end)
for _, a in { "SkipStartMenu", "Racing", "InRound" } do -- the server took you somewhere: the map gets out of the way
	player:GetAttributeChangedSignal(a):Connect(function()
		if player:GetAttribute(a) and open then inGame = true busy = false leaveMap() end
	end)
end

-- Intro.client decides how this visit starts: "menu" = here, "play" = already dropped into a world
local bootAt = os.clock()
while player:GetAttribute("BootDone") == nil and os.clock() - bootAt < 150 do task.wait(0.05) end -- longer than Intro.client waits for a loading ad
if player:GetAttribute("BootDone") == "play" or player:GetAttribute("SkipStartMenu") == true then
	inGame = true
else
	while not (heard and player.Character) and os.clock() - bootAt < 15 do task.wait(0.05) end
	openMap()
end
