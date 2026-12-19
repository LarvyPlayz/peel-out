--!strict
-- Hearts (owner, 2026-12-19: "the enemies can't even damage you. I don't even think you have health"). Config.Combat.Hearts of them; whatever
-- bites you (FeatureLib/Baddies) takes one. None left: the screen wipes and you start the world again from its first pad with all of them.
-- Nothing you have found is lost. They only count while you explore: in a race a hit still only knocks you back, so no race changes, and
-- the King keeps his own (Config.Combat.NoHearts). The row shows while something is after you or a heart is missing, and hides otherwise.
-- shortcut: the count lives on this machine like everything else an enemy does here; move it to the server when hearts gate a reward.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")) :: any
local Juice = require(script.Parent:WaitForChild("Juice")) :: any
local Sfx = require(script.Parent:WaitForChild("Sfx")) :: any
local Pop = require(script.Parent:WaitForChild("Pop")) :: any
local C = Config.Combat
assert(C.Hearts >= 1 and C.SafeTime > 0 and C.HeartDrop >= 0 and C.HeartDrop <= 1, "Config.Combat")

local me = Players.LocalPlayer
local worlds: { [string]: boolean } = {}
for _, w in Config.Worlds do worlds[w.id] = true end

local Health = {}
local max: number = C.Hearts
local hearts = max
local safeUntil, seenUntil, busy = 0, 0, false

function Health.on(): boolean
	local id = me:GetAttribute("InCourse")
	return typeof(id) == "string" and worlds[id] == true and not C.NoHearts[id] and not me:GetAttribute("Racing") and not me:GetAttribute("DuelFoe")
end
function Health.get(): number return hearts end
function Health.max(): number return max end
function Health.missing(): boolean return Health.on() and hearts < max end
-- something has seen you: the row comes out for a while
function Health.notice() seenUntil = os.clock() + 6 end

---------------------------------------------------------------- the row, and the flash
local gui = Pop.screen("PopHearts", 7)
local row = Pop.new("Frame", { Name = "Hearts", BackgroundTransparency = 1, Position = UDim2.fromOffset(18, 66), Size = UDim2.fromOffset(300, 44), Visible = false }, gui)
Pop.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, row)
local red = Pop.new("Frame", { Name = "Ouch", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("FF3B4E"), BackgroundTransparency = 1, ZIndex = 0 }, gui)
local icons: { TextLabel } = {}
local function draw()
	for i = 1, math.max(max, #icons) do
		local l = icons[i]
		if not l then
			l = Pop.text(row, "", 30, { Size = UDim2.fromOffset(38, 44), LayoutOrder = i })
			Pop.new("UIScale", {}, l)
			icons[i] = l
		end
		l.Visible = i <= max
		l.Text = if i <= hearts then "❤️" else "🖤"
	end
end
draw()
local function bounce(i: number)
	local l = icons[i]
	local sc = l and l:FindFirstChildOfClass("UIScale")
	if sc then
		sc.Scale = 1.7
		Pop.tween(sc, 0.35, { Scale = 1 })
	end
end

local function refill()
	hearts = max
	draw()
end
me:GetAttributeChangedSignal("InCourse"):Connect(refill)
me.CharacterAdded:Connect(refill)
Juice.ResetFired.Event:Connect(refill)

-- every heart gone: the world's first pad again, with all of them
local function out()
	if busy then return end
	busy = true
	Sfx.cue("fall")
	Pop.wipe(function()
		local char = me.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local maps, id = workspace:FindFirstChild("Maps"), me:GetAttribute("InCourse")
		local map = maps and typeof(id) == "string" and maps:FindFirstChild(id)
		local start = map and map:FindFirstChild("Start")
		if root and start and start:IsA("BasePart") then
			root.AssemblyLinearVelocity = Vector3.zero
			root.CFrame = CFrame.new(start.Position + Vector3.yAxis * 4) * root.CFrame.Rotation
			Juice.BounceFired:Fire(Vector3.zero) -- Movement drops what it was carrying
		end
		refill()
		safeUntil = os.clock() + 2
	end)
	busy = false
end

-- something hit you. true = it cost a heart (false: not counting here, or still blinking from the last one)
function Health.hurt(): boolean
	local now = os.clock()
	if not Health.on() or now < safeUntil or busy or hearts <= 0 then return false end
	safeUntil, seenUntil = now + C.SafeTime, now + 6
	bounce(hearts)
	hearts -= 1
	draw()
	red.BackgroundTransparency = 0.55
	Pop.tween(red, 0.4, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
	if hearts <= 0 then task.spawn(out) end
	return true
end
function Health.heal(n: number)
	if hearts >= max then return end
	hearts = math.min(max, hearts + n)
	draw()
	bounce(hearts)
	Sfx.cue("powerup", 1.3)
end

---------------------------------------------------------------- hearts that fall out of what you pop
local drops: { { part: BasePart, at: Vector3, born: number } } = {}
function Health.drop(at: Vector3)
	if not Health.missing() or math.random() > C.HeartDrop then return end
	local p = Pop.new("Part", { Name = "HeartDrop", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one, CFrame = CFrame.new(at) }, workspace)
	local b = Pop.new("BillboardGui", { Size = UDim2.fromScale(3.2, 3.2), AlwaysOnTop = false, LightInfluence = 0 }, p)
	Pop.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "❤️", TextScaled = true }, b)
	table.insert(drops, { part = p, at = at + Vector3.yAxis * 2.5, born = os.clock() })
end

RunService.Heartbeat:Connect(function()
	local now = os.clock()
	local shown = Health.on() and (hearts < max or now < seenUntil) and not (me:GetAttribute("Cutscene") or me:GetAttribute("StageIntro") or me:GetAttribute("WorldMenuOpen"))
	row.Visible = shown and not (now < safeUntil and math.floor(now * 12) % 2 == 0) -- the row flickers while nothing can hurt you (the body is left alone: five scripts already hide and show it)
	local char = me.Character
	if #drops == 0 then return end
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	for i = #drops, 1, -1 do
		local d = drops[i]
		local age = now - d.born
		d.part.CFrame = CFrame.new(d.at + Vector3.yAxis * 0.5 * math.sin(age * 3))
		local got = root ~= nil and (root.Position - d.at).Magnitude < 5
		if got then Health.heal(1) end
		if got or age > C.HeartLife or not Health.on() then
			d.part:Destroy()
			table.remove(drops, i)
		end
	end
end)

return Health
