--!strict
-- "What do I do here?", answered on screen for your first GUIDED bunches only: one line saying what to do, and a marker on the bunch it leads
-- to (the lowest-numbered one you have not got). After that you look for them yourself: the list (B) gives clues, a Banana Finder shows them.
-- Off screen, the marker sits on the edge and points the way. In a 2D stage it says how to run and jump.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Juice = require(script.Parent:WaitForChild("Juice"))
local Card = require(script.Parent:WaitForChild("PuzzleCard")) :: any
local player = Players.LocalPlayer
local GOLD, INK, CREAM = Color3.fromHex("FFD45C"), Color3.fromHex("2B2138"), Color3.fromHex("FFF8EA")

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder, gui.Enabled = "GoalGuide", false, true, 6, false
gui.Parent = player:WaitForChild("PlayerGui")

local pill = Instance.new("TextLabel")
pill.Name = "Hint"
pill.AnchorPoint, pill.Position = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 132)
pill.AutomaticSize, pill.Size = Enum.AutomaticSize.X, UDim2.fromOffset(0, 40)
pill.BackgroundColor3, pill.BackgroundTransparency = INK, 0.18
pill.Font, pill.TextSize, pill.TextColor3, pill.Text = Enum.Font.FredokaOne, 21, CREAM, ""
pill.Parent = gui
local pad = Instance.new("UIPadding")
pad.PaddingLeft, pad.PaddingRight, pad.Parent = UDim.new(0, 20), UDim.new(0, 20), pill
local corner = Instance.new("UICorner")
corner.CornerRadius, corner.Parent = UDim.new(0.5, 0), pill
local scale = Instance.new("UIScale")
scale.Parent = pill

local mark = Instance.new("Frame")
mark.Name, mark.AnchorPoint, mark.Size, mark.BackgroundTransparency = "Marker", Vector2.new(0.5, 0.5), UDim2.fromOffset(46, 46), 1
mark.Parent = gui
local ring = Instance.new("Frame")
ring.AnchorPoint, ring.Position, ring.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(30, 30)
ring.BackgroundColor3, ring.BackgroundTransparency, ring.Rotation = INK, 0.35, 45
ring.Parent = mark
local rc = Instance.new("UICorner")
rc.CornerRadius, rc.Parent = UDim.new(0.28, 0), ring
local rs = Instance.new("UIStroke")
rs.Color, rs.Thickness, rs.Parent = GOLD, 3, ring
local arrow = Instance.new("TextLabel")
arrow.AnchorPoint, arrow.Position, arrow.Size, arrow.BackgroundTransparency = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(30, 30), 1
arrow.Font, arrow.TextSize, arrow.TextColor3, arrow.Text = Enum.Font.FredokaOne, 22, GOLD, "▲"
arrow.Parent = mark
local dist = Instance.new("TextLabel")
dist.AnchorPoint, dist.Position, dist.Size, dist.BackgroundTransparency = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 1, 2), UDim2.fromOffset(80, 18), 1
dist.Font, dist.TextSize, dist.TextColor3, dist.TextStrokeTransparency, dist.TextStrokeColor3 = Enum.Font.FredokaOne, 16, CREAM, 0.3, INK
dist.Parent = mark

local GUIDED = 3
local target: BasePart? = nil
local count = 0
local MINI: { [string]: string } = { Shrimp = "🦐", StarBit = "⭐" }
local function refresh()
	if player:GetAttribute("StageIntro") then
		target, gui.Enabled = nil, false
		return
	end
	if Juice.getExternalCamera() == "Stage2D" then
		target = nil
		mark.Visible, gui.Enabled, pill.Visible = false, not player:GetAttribute("WorldMenuOpen"), true
		local touch, pad = UserInputService.PreferredInput == Enum.PreferredInput.Touch, UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
		local mode = player:GetAttribute("StageMode")
		pill.Text = if mode == "flip" then "Jump turns gravity over"
			elseif mode == "swim" then (if touch then "Swim! Jump to go up" elseif pad then "Stick to swim, B to dash" else "WASD to swim, C to dash")
			elseif mode == "orbit" then (if touch then "Run right round. Jump to the next one" elseif pad then "Run right round, A to jump across" else "A / D to run right round, Space to jump across")
			elseif touch then "Get all 3, then find the way out" elseif pad then "Stick to run, A to jump" else "A / D to run, Space to jump"
		local minis = player:GetAttribute("StageMinis")
		if minis then pill.Text = ("%s %d / 3   ·   "):format(MINI[player:GetAttribute("StageMini") or ""] or "🍌", minis) .. pill.Text end
		return
	end
	mark.Visible = true
	local id = player:GetAttribute("InCourse")
	local maps = workspace:FindFirstChild("Maps")
	local map = maps and typeof(id) == "string" and maps:FindFirstChild(id)
	local folder = map and map:FindFirstChild("Bananas")
	local best: BasePart?, bestN = nil, math.huge
	if folder and not player:GetAttribute("TitleOrbit") and not player:GetAttribute("Racing") and not player:GetAttribute("Cutscene") and (player:GetAttribute("BunchCount") or GUIDED) < GUIDED then
		for _, b in folder:GetChildren() do
			local n = tonumber(string.match(b.Name, "^B(%d+)$"))
			if n and n < bestN and b:IsA("BasePart") and b:GetAttribute("Hint") and not b:GetAttribute("Ghost") then
				best, bestN = b, n
			end
		end
	end
	if best ~= target then
		target = best
		if best then
			pill.Text = best:GetAttribute("Hint") :: string
			scale.Scale = 1.18
			TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end
	gui.Enabled = target ~= nil and not player:GetAttribute("WorldMenuOpen") and not player:GetAttribute("BossFight")
	pill.Visible = Card.owner() == nil -- the puzzle in front of you comes first
end
task.spawn(function()
	while true do
		refresh()
		task.wait(0.2)
	end
end)

RunService.RenderStepped:Connect(function(dt: number)
	local cam, t = workspace.CurrentCamera, target
	if not (gui.Enabled and cam and t and t.Parent) then
		return
	end
	count += dt
	local view = cam.ViewportSize
	local p, on = cam:WorldToViewportPoint(t.Position + Vector3.new(0, 4.5, 0))
	local margin = 54
	local x, y = p.X, p.Y
	if p.Z < 0 then x, y = view.X - x, view.Y - y end
	local inside = on and x > margin and x < view.X - margin and y > 200 and y < view.Y - margin
	if inside then
		arrow.Rotation, arrow.Text = 180, "▲"
		y += math.sin(count * 4) * 4
	else
		local c = Vector2.new(view.X / 2, view.Y / 2)
		local d = Vector2.new(x, y) - c
		if d.Magnitude < 1 then d = Vector2.new(0, 1) end
		local k = math.min((c.X - margin) / math.max(math.abs(d.X), 1e-3), (c.Y - margin - 60) / math.max(math.abs(d.Y), 1e-3))
		local e = c + d * k
		x, y = e.X, math.max(e.Y, 215) -- below the timer and the hint
		arrow.Rotation = math.deg(math.atan2(d.Y, d.X)) + 90
	end
	mark.Position = UDim2.fromOffset(x, y)
	local studs = (t.Position - cam.CFrame.Position).Magnitude
	dist.Text = ("%d m"):format(math.max(1, math.round(studs / 4)))
	-- fade out when you are right on it, so it never covers the jump itself
	local a = math.clamp((studs - 18) / 14, 0, 1)
	rs.Transparency, ring.BackgroundTransparency, arrow.TextTransparency, dist.TextTransparency = 1 - a, 1 - 0.65 * a, 1 - a, 1 - a
	dist.TextStrokeTransparency = 1 - 0.7 * a
end)
