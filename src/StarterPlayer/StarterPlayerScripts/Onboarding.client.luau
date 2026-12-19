--!strict
-- First-time hints for every move and ride (Config.Hints, docs/ship/builder-C.md). A small card on the left rim, one at
-- a time, Config.Hints.Duration s each, queued. Seen ids come from the server (HintState) and are marked with HintSeen,
-- so each hint shows once per account. Never during a live timed run, except the reset hint at the start pad.
-- Triggers: first spawn -> sprint / jump / slide; airborne next to a wall -> wall kick; a tagged part within Radius and on
-- screen -> its hint; a run start -> reset. Input names follow UserInputService.PreferredInput, live.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config") :: ModuleScript) :: any
local Sfx = require(script.Parent:WaitForChild("Sfx") :: ModuleScript)
local Juice = require(script.Parent:WaitForChild("Juice") :: ModuleScript) :: any
type Hint = { id: string, name: string, text: string, tag: string? }
local H: { Radius: number, Duration: number, ScanInterval: number, List: { Hint } } = Config.Hints

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local hintState = remotes:WaitForChild("HintState") :: RemoteEvent
local hintSeen = remotes:WaitForChild("HintSeen") :: RemoteEvent
local speedrunEvent = remotes:WaitForChild("SpeedrunEvent") :: RemoteEvent

-- Input names per device (Movement.client header: Slide C/LCtrl/ButtonB/SLIDE, Grapple E/ButtonX/GRAB, Reset R/DPadUp/RESET).
local INPUTS: { [string]: { [string]: string } } = {
	KeyboardAndMouse = { jump = "Space", slide = "C", grapple = "E", reset = "R", sprint = "Hold Shift while moving", spin = "Q or click", throw = "X" },
	Gamepad = { jump = "A", slide = "B", grapple = "X", reset = "D-pad Up", sprint = "Push the left stick (you always sprint)", spin = "R1", throw = "L1" },
	Touch = { jump = "the jump button", slide = "SLIDE", grapple = "GRAB", reset = "RESET", sprint = "Drag the thumbstick (you always sprint)", spin = "SPIN", throw = "THROW" },
}
local function render(h: Hint): string
	local inputs = INPUTS[UserInputService.PreferredInput.Name] or INPUTS.KeyboardAndMouse
	return (string.gsub(h.text, "{(%a+)}", inputs))
end

local byId: { [string]: Hint } = {}
for _, h in H.List do
	byId[h.id] = h
end

---------------------------------------------------------------- card

local UI = require(script.Parent:WaitForChild("UIStyle") :: ModuleScript)
local gui = Instance.new("ScreenGui")
gui.Name = "Onboarding"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets -- clear of the top bar and a landscape notch
gui.ZIndexBehavior = Enum.ZIndexBehavior.Global -- the card's drop shadow draws under it
-- Same design system as the menus: cream card, lavender outline + shadow, a teal "NEW MOVE" tab on top.
local card = Instance.new("Frame")
card.AnchorPoint = Vector2.new(0, 1)
card.Size = UDim2.fromOffset(300, 0)
card.AutomaticSize = Enum.AutomaticSize.Y
card.Visible = false
UI.surface(card, 16)
local content = Instance.new("Frame") -- layout lives here so the shadow frames stay out of it
content.BackgroundTransparency = 1
content.Size = UDim2.fromScale(1, 0)
content.AutomaticSize = Enum.AutomaticSize.Y
content.Parent = card
local pad = Instance.new("UIPadding", content)
pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 10), UDim.new(0, 12)
pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
local list = Instance.new("UIListLayout", content)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Padding = UDim.new(0, 4)
local function text(order: number, size: number, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.LayoutOrder = order
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 0)
	l.AutomaticSize = Enum.AutomaticSize.Y
	l.Font = UI.FONT
	l.TextSize = size
	l.TextColor3 = color
	l.TextWrapped = true
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = content
	return l
end
local title = text(1, 13, UI.WHITE) -- teal pill: "✨ NEW MOVE · <NAME>"
title.AutomaticSize = Enum.AutomaticSize.XY
title.Size = UDim2.new()
title.TextWrapped = false
title.BackgroundColor3 = UI.TEAL
title.BackgroundTransparency = 0
UI.corner(title, 9)
local tpad = Instance.new("UIPadding", title)
tpad.PaddingLeft, tpad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
tpad.PaddingTop, tpad.PaddingBottom = UDim.new(0, 3), UDim.new(0, 3)
local body = text(2, 18, UI.PLUM)
card.Parent = gui
gui.Parent = player:WaitForChild("PlayerGui")

-- Left rim: above HUD's control hint on keyboard / gamepad; above the thumbstick on touch. Never the centre.
local function home(): UDim2
	return if UserInputService.PreferredInput == Enum.PreferredInput.Touch
		then UDim2.new(0, 16, 0.55, 0)
		else UDim2.new(0, 16, 1, -44)
end

---------------------------------------------------------------- queue

local seen: { [string]: boolean }? = nil -- nil until HintState arrives
local queue: { Hint } = {}
local queued: { [string]: boolean } = {}
local running = false
local current: Hint? = nil
local shownAt = 0

local function want(id: string)
	local h = byId[id]
	if h and not queued[id] and not (seen and seen[id]) then
		queued[id] = true
		table.insert(queue, h)
	end
end

local function show(h: Hint, s: { [string]: boolean })
	s[h.id] = true
	hintSeen:FireServer(h.id)
	current, shownAt = h, os.clock()
	title.Text = "✨ NEW MOVE · " .. string.upper(h.name)
	body.Text = render(h)
	card.Position = home()
	card.Visible = true
	Sfx.cue("click", 1.3, 0.6)
	if player:GetAttribute("SetReducedMotion") ~= true then
		local to = card.Position
		card.Position = to + UDim2.fromOffset(0, 24)
		TweenService:Create(card, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Position = to }):Play()
	end
end

local function pump()
	local s = seen
	if not s then
		return
	end
	if player:GetAttribute("Cutscene") or player:GetAttribute("BunchPose") or Juice.getExternalCamera() == "Stage2D" then
		card.Visible = false -- the scene has the screen; the hint comes back after it
		shownAt = os.clock()
		return
	end
	local cur = current
	if cur then
		card.Visible = true
		if os.clock() - shownAt < H.Duration and not (running and cur.id ~= "reset") then
			return
		end
		card.Visible = false
		current = nil
	end
	for i, h in queue do
		if s[h.id] then
			table.remove(queue, i)
			return -- dropped a stale entry; the next pump continues
		elseif not running or h.id == "reset" then
			table.remove(queue, i)
			show(h, s)
			return
		end
	end
end

---------------------------------------------------------------- triggers

hintState.OnClientEvent:Connect(function(state: any)
	local s = seen or {}
	if type(state) == "table" and type(state.seen) == "table" then
		for id, v in state.seen do
			if type(id) == "string" and v == true then
				s[id] = true
			end
		end
	end
	seen = s
	player:SetAttribute("IntroSeen", s.intro == true) -- Intro.client waits for this
	for id, on in s do if on == true and string.sub(id, 1, 5) == "gate_" then player:SetAttribute("Seen_" .. id, true) end end -- WorldMap.client: gates already fed
end)

speedrunEvent.OnClientEvent:Connect(function(e: any)
	local kind = type(e) == "table" and e.kind
	if kind == "started" then
		running = true
		want("reset")
	elseif kind == "finished" or kind == "cancelled" then
		running = false
	end
end)

local function onCharacter()
	want("sprint")
	want("jump")
	want("slide")
end
player.CharacterAdded:Connect(onCharacter)
if player.Character then
	onCharacter()
end

UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
	local cur = current
	if cur then
		body.Text = render(cur)
		card.Position = home()
	end
end)

local SIDES = { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis }
local function scan()
	local s = seen
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local cam = workspace.CurrentCamera
	if not (s and char and root and hum and cam) or running then
		return
	end
	if not s.wallkick and not queued.wallkick and hum.FloorMaterial == Enum.Material.Air then
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = { char }
		for _, dir in SIDES do
			local hit = workspace:Raycast(root.Position, root.CFrame:VectorToWorldSpace(dir) * 3.5, params)
			if hit and hit.Instance.CanCollide and not CollectionService:HasTag(hit.Instance, "NoWallJump") then
				want("wallkick")
				break
			end
		end
	end
	for _, h in H.List do
		local tag = h.tag
		if tag and not s[h.id] and not queued[h.id] then
			for _, inst in CollectionService:GetTagged(tag) do
				local pos = if inst:IsA("BasePart") then inst.Position elseif inst:IsA("Model") then inst:GetPivot().Position else nil
				if pos and (pos - root.Position).Magnitude <= H.Radius then
					local _, onScreen = cam:WorldToViewportPoint(pos)
					if onScreen then
						want(h.id)
						break
					end
				end
			end
		end
	end
end

task.spawn(function()
	local nextScan = 0
	while true do
		task.wait(0.1)
		if os.clock() >= nextScan then
			nextScan = os.clock() + H.ScanInterval
			scan()
		end
		pump()
	end
end)
