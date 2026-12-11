--!strict
-- Golden bananas, client side (GoldenService on the server): sweeps the tagged bananas near the rider, reports a touch, hides the
-- ones already found (destroyed locally: WorldFX drops them from its spin list), shows a small counter chip and a callout.

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config") :: ModuleScript)
local Juice = require(script.Parent:WaitForChild("Juice") :: ModuleScript)
local Sfx = require(script.Parent:WaitForChild("Sfx") :: ModuleScript)
local UI = require(script.Parent:WaitForChild("UIStyle") :: ModuleScript)

local player = Players.LocalPlayer
local G = (Config :: any).Golden
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("GoldenEvent") :: RemoteEvent
local found: { [string]: boolean } = {}
local pending: { [string]: number } = {}
local total = 0

-- counter chip: top-right, under Roblox's top bar
local gui = Instance.new("ScreenGui")
gui.Name = "GoldenCounter"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
local chip = Instance.new("TextLabel")
chip.AnchorPoint = Vector2.new(1, 0)
chip.Position = UDim2.new(1, -12, 0, 12)
chip.Size = UDim2.fromOffset(150, 40)
chip.Font = UI.FONT
chip.TextSize = 20
chip.TextColor3 = UI.PLUM
chip.Text = ""
chip.ZIndex = 5
UI.surface(chip, 14)
chip.Visible = false
chip.Parent = gui
gui.Parent = player:WaitForChild("PlayerGui")

local function count(): number
	local n = 0
	for _ in found do
		n += 1
	end
	return n
end
local function refresh()
	chip.Text = ("\u{1F34C} Golden %d / %d"):format(count(), total)
	chip.Visible = total > 0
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
