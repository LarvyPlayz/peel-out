--!strict
-- Loading screen, up before anything else exists. It really loads: the characters, the pictures and the sounds go through PreloadAsync
-- here, so nobody meets a monkey with no face. It leaves when the intro or the start menu is standing ready behind it.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local PLUM, CREAM, TEAL = Color3.fromHex("43291F"), Color3.fromHex("FFF7E6"), Color3.fromHex("3FA59C")
local HEAD, BANANA = "rbxassetid://121415772032096", "rbxassetid://81064624195893"
local LINES = {
	"Teaching Kevin to run...", "Charging his earbuds...", "Counting bananas. There are fewer than before.", "Hiding the golden ones...",
	"Asking the moon to wake up...", "Kevin says he is ready. He is not.", "Putting the teddy back where you left it...",
}

local function new(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class) :: any
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local gui = new("ScreenGui", { Name = "Loading", IgnoreGuiInset = true, DisplayOrder = 1000, ResetOnSpawn = false })
local back = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ClipsDescendants = true, Active = true }, gui)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("BFEFFF"), Color3.fromHex("FFEBC9")) }, back)
-- bananas drifting past behind it all
local rows = new("Frame", { Size = UDim2.fromScale(1.4, 1.4), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Rotation = -14 }, back)
local tiles = {}
for r = 0, 6 do
	local row = new("Frame", { Size = UDim2.new(1, 440, 0, 90), Position = UDim2.new(0, 0, r / 6, -45), BackgroundTransparency = 1 }, rows)
	for c = 0, 13 do
		new("ImageLabel", { Image = BANANA, Size = UDim2.fromOffset(84, 84), Position = UDim2.fromOffset(c * 220 + (r % 2) * 110, 0), BackgroundTransparency = 1, ImageTransparency = 0.8, Rotation = (r + c) % 2 * 40 }, row)
	end
	tiles[r] = row
end
local logo = require(script.Parent:WaitForChild("Logo") :: ModuleScript)(back, workspace.CurrentCamera.ViewportSize.Y * 0.2)
logo.Position = UDim2.fromScale(0.5, 0.4)
local bar = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.78), Size = UDim2.new(0.42, 0, 0, 22), BackgroundColor3 = CREAM }, back)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
new("UIStroke", { Color = PLUM, Thickness = 3 }, bar)
local fill = new("Frame", { Size = UDim2.fromScale(0.04, 1), BackgroundColor3 = TEAL, BorderSizePixel = 0 }, bar)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
local head = new("ImageLabel", { Image = HEAD, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.04, 0.4), Size = UDim2.fromOffset(72, 72), BackgroundTransparency = 1, ZIndex = 3 }, bar)
local line = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.84), Size = UDim2.new(0.9, 0, 0, 30), BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, TextSize = 22, TextColor3 = PLUM, Text = LINES[math.random(#LINES)] }, back)

local player = Players.LocalPlayer
gui.Parent = player:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()

local shown, goal, t0 = 0.04, 0.12, os.clock()
local frame = RunService.RenderStepped:Connect(function(dt: number)
	local t = os.clock() - t0
	shown += (goal - shown) * math.min(1, dt * 4)
	fill.Size, head.Position = UDim2.fromScale(shown, 1), UDim2.new(shown, 0, 0.4, -math.abs(math.sin(t * 7)) * 14)
	head.Rotation, logo.Rotation = 10 * math.sin(t * 7), 1.6 * math.sin(t * 1.7)
	for r, row in tiles do row.Position = UDim2.new(0, -220 + (t * 30 * (if r % 2 == 0 then 1 else -1)) % 220, r / 6, -45) end
end)
task.spawn(function()
	while gui.Parent do
		task.wait(2.2)
		line.Text = LINES[math.random(#LINES)]
	end
end)

if not game:IsLoaded() then game.Loaded:Wait() end
goal = 0.3
local list: { any } = { HEAD, BANANA }
for _, n in { "PeelRig", "BodyArt", "GoldenBanana" } do table.insert(list, ReplicatedStorage:WaitForChild("Assets"):WaitForChild(n, 10)) end
for _, id in require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Icons") :: ModuleScript) :: any do table.insert(list, id) end
-- in small batches with a clock on it: a slow phone gets to play, the rest keeps loading behind its back
for i, item in list do
	task.spawn(function() ContentProvider:PreloadAsync({ item }) end)
	goal = 0.3 + 0.6 * i / #list
	if i % 3 == 0 then task.wait() end
end
local deadline = os.clock() + 12
while ContentProvider.RequestQueueSize > 12 and os.clock() < deadline do task.wait(0.1) end
goal = 0.95
while not (player:GetAttribute("Intro") or player:GetAttribute("BootDone")) and os.clock() < deadline + 12 do task.wait(0.05) end
goal = 1
task.wait(math.max(0.35, 1.6 - (os.clock() - t0)))
for _, o in { logo, bar, line } do TweenService:Create(o, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Position = o.Position - UDim2.fromScale(0, 1.1) }):Play() end
task.wait(0.22)
local up = TweenService:Create(back, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromScale(0, -1.1) })
up:Play()
player:SetAttribute("Loaded", true) -- the curtain is up: whoever waits behind it may begin
up.Completed:Wait()
frame:Disconnect()
gui:Destroy()
