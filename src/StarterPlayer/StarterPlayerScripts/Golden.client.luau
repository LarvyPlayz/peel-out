--!strict
-- Golden bananas, client side (GoldenService on the server): sweeps the tagged bananas near the rider, reports a touch,
-- hides the ones already found, and shows one sleek frosted-glass pill counter in the top-right corner.

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Juice = require(script.Parent:WaitForChild("Juice"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))
local UI = require(script.Parent:WaitForChild("UIStyle"))

local player = Players.LocalPlayer
local G = (Config :: any).Golden
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("GoldenEvent") :: RemoteEvent
local found: { [string]: boolean } = {}
local pending: { [string]: number } = {}
local total = 0

-- Unified frosted-glass top-right pill (backing Frame owns UIGradient so text stays crisp bright cream/gold).
local gui = Instance.new("ScreenGui")
gui.Name = "GoldenCounter"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
local chip = Instance.new("Frame")
chip.Name = "Pill"
chip.AnchorPoint = Vector2.new(1, 0)
chip.Position = UDim2.new(1, -14, 0, 10)
chip.Size = UDim2.fromOffset(0, 38)
chip.AutomaticSize = Enum.AutomaticSize.X
chip.BackgroundColor3 = Color3.fromHex("1B1E28")
chip.BackgroundTransparency = 0.24
chip.BorderSizePixel = 0
chip.ZIndex = 5
Instance.new("UICorner", chip).CornerRadius = UDim.new(1, 0)
local rim = Instance.new("UIStroke")
rim.Color, rim.Thickness, rim.Transparency = Color3.new(1, 1, 1), 1.4, 0.56
rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
rim.Parent = chip
local grad = Instance.new("UIGradient")
grad.Rotation, grad.Color = 90, ColorSequence.new(Color3.fromHex("3A3F50"), Color3.fromHex("14161E"))
grad.Parent = chip
local pad = Instance.new("UIPadding")
pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
pad.Parent = chip
local chipLabel = Instance.new("TextLabel")
chipLabel.Name = "Label"
chipLabel.Size = UDim2.fromScale(0, 1)
chipLabel.AutomaticSize = Enum.AutomaticSize.X
chipLabel.BackgroundTransparency = 1
chipLabel.Font = UI.FONT
chipLabel.TextSize = 18
chipLabel.TextColor3 = Color3.fromHex("FFD43F")
chipLabel.Text = ""
chipLabel.ZIndex = 6
local tStroke = Instance.new("UIStroke")
tStroke.Color, tStroke.Thickness, tStroke.Transparency = Color3.fromHex("121018"), 1.2, 0.35
tStroke.Parent = chipLabel
chipLabel.Parent = chip
chip.Visible = false
chip.Parent = gui
gui.Parent = player:WaitForChild("PlayerGui")

local inTimedRun = false
local function count(): number
	local n = 0
	for _ in found do
		n += 1
	end
	return n
end
local function refresh()
	chipLabel.Text = ("\u{1F34C} %d / %d"):format(count(), total)
	local hideForRun = inTimedRun or player:GetAttribute("InRound") == true
	chip.Visible = total > 0 and not player:GetAttribute("WorldMenuOpen") and not hideForRun
end
player:GetAttributeChangedSignal("WorldMenuOpen"):Connect(refresh)
player:GetAttributeChangedSignal("InRound"):Connect(refresh)
player:GetAttributeChangedSignal("InCourse"):Connect(refresh)
do
	local remotesFolder = ReplicatedStorage:WaitForChild("Remotes")
	local function hookSpeedrun(ev: Instance)
		if ev:IsA("RemoteEvent") then
			ev.OnClientEvent:Connect(function(e: any)
				if typeof(e) ~= "table" then
					return
				end
				if e.kind == "started" then
					inTimedRun = true
					refresh()
				elseif e.kind == "finished" or e.kind == "cancelled" then
					inTimedRun = false
					refresh()
				end
			end)
		end
	end
	local sr = remotesFolder:FindFirstChild("SpeedrunEvent")
	if sr then
		hookSpeedrun(sr)
	else
		local conn: RBXScriptConnection? = nil
		conn = remotesFolder.ChildAdded:Connect(function(c)
			if c.Name == "SpeedrunEvent" then
				if conn then
					conn:Disconnect()
				end
				hookSpeedrun(c)
			end
		end)
	end
end

local function hide(inst: Instance)
	local id = inst:GetAttribute("GoldenId")
	if typeof(id) == "string" and found[id] then
		inst:Destroy()
	end
end

remote.OnClientEvent:Connect(function(msg: any)
	if typeof(msg) ~= "table" then
		return
	end
	for _, id in msg.found or {} do
		found[id] = true
	end
	total = tonumber(msg.total) or total
	for _, inst in CollectionService:GetTagged("GoldenBanana") do
		hide(inst)
	end
	refresh()
	if typeof(msg.got) == "string" then
		local n = count()
		Sfx.playBanana(n, math.max(total, n))
		local text = ("GOLDEN BANANA %d / %d  +%d"):format(n, total, tonumber(msg.reward) or 0)
		if (tonumber(msg.bonus) or 0) > 0 then
			text ..= "  MILESTONE!"
		end
		Juice.CalloutFired:Fire(text, UI.GOLD)
	end
end)
CollectionService:GetInstanceAddedSignal("GoldenBanana"):Connect(function(inst)
	task.defer(hide, inst)
end)
remote:FireServer("hello")

-- sweep: 10 times a second, report the ones within reach (one report per banana per 1.5 s)
while true do
	task.wait(0.1)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		local now = os.clock()
		for _, inst in CollectionService:GetTagged("GoldenBanana") do
			local id = inst:GetAttribute("GoldenId")
			local hidden = inst:GetAttribute("RevealBy") ~= nil and inst:GetAttribute("Revealed") ~= true -- ring-run prizes
			if inst:IsA("BasePart") and typeof(id) == "string" and not found[id] and not hidden and now - (pending[id] or 0) > 1.5
				and (inst.Position - root.Position).Magnitude <= G.PickupRadius then
				pending[id] = now
				remote:FireServer("touch", id)
			end
		end
	end
end
