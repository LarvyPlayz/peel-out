--!strict
-- The camera leaves you for a moment: to show you the bunch you just woke up, or to look at you holding one. Your body is held exactly
-- where it is (mid-swing too) and gets its speed back. Player attribute "Cutscene" is set meanwhile: clocks in a puzzle or a 2D stage wait.
-- Never used in a race.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Pop = require(script.Parent:WaitForChild("Pop")) :: any
local Sfx = require(script.Parent:WaitForChild("Sfx")) :: any

local player = Players.LocalPlayer
local Cutaway = {}
local STEP = "PeelCutaway"
local busy, skip = false, false

local function ease(x: number): number
	x = math.clamp(x, 0, 1)
	return 1 - (1 - x) ^ 3
end
Cutaway.ease = ease
function Cutaway.racing(): boolean return player:GetAttribute("Racing") == true end
function Cutaway.busy(): boolean return busy end
function Cutaway.skipped(): boolean return skip end

-- Runs `film(setView)`, holding the body and hiding everyone else's screen furniture. setView((t) -> (CFrame, fov)) swaps the picture.
-- Returns after the last shot; the view you had comes back in the same frame.
function Cutaway.play(film: ((((number) -> (CFrame, number))) -> (), any) -> ())
	while busy do task.wait() end
	busy, skip = true, false
	local cam = workspace.CurrentCamera
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local cf0, fov0, type0 = cam.CFrame, cam.FieldOfView, cam.CameraType
	local v0, w0, held = Vector3.zero, Vector3.zero, false
	if root and not root.Anchored then
		v0, w0, held = root.AssemblyLinearVelocity, root.AssemblyAngularVelocity, true
		root.Anchored = true
	end
	player:SetAttribute("Cutscene", true)
	local covered = {}
	for _, g in (player :: any).PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled and g.Name ~= "Loading" and string.sub(g.Name, 1, 3) ~= "Pop" then covered[g], g.Enabled = true, false end
	end
	local gui = Pop.screen("PopCutaway", 22)
	local view, at = function(_: number) return cf0, fov0 end :: any, os.clock()
	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Last.Value, function()
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame, cam.FieldOfView = view(os.clock() - at)
	end)
	local armed = os.clock() + 0.45
	local keys = UserInputService.InputBegan:Connect(function(i)
		if os.clock() > armed and (i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.Return or i.KeyCode == Enum.KeyCode.ButtonA or i.UserInputType == Enum.UserInputType.Touch) then skip = true end
	end)
	local ok, err = pcall(film, function(f) view, at = f, os.clock() end, gui)
	if not ok then warn("[Cutaway]", err) end
	keys:Disconnect()
	RunService:UnbindFromRenderStep(STEP)
	gui:Destroy()
	for g in covered do if g.Parent then g.Enabled = true end end
	cam.CFrame, cam.FieldOfView, cam.CameraType = cf0, fov0, type0
	if root and held then
		root.Anchored = false
		root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = v0, w0
	end
	player:SetAttribute("Cutscene", nil)
	busy = false
end

function Cutaway.wait(t: number)
	local t1 = os.clock() + t
	while os.clock() < t1 and not skip do task.wait() end
end

-- a clear place to look at p from: the side you are on if possible, never through a wall. `view` = offset chosen by the map builder.
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude
-- prefer = the side to try first (default: the side you are on); low = eye height shots first
function Cutaway.vantage(p: Vector3, dist: number, view: Vector3?, skipParts: { Instance }, prefer: Vector3?): Vector3
	if view then return view.Unit * dist end
	ray.FilterDescendantsInstances = skipParts
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local mine = prefer or (if root then root.Position - p else Vector3.zAxis)
	local yaw0 = math.atan2(mine.X, mine.Z)
	local best, bestD = Vector3.new(0, 0.5, 1), 0
	for _, pitch in if prefer then { 5, 24, 45 } else { 20, 38, 8, 60 } do
		for k = 0, 11 do
			local yaw = yaw0 + (if k % 2 == 0 then 1 else -1) * math.ceil(k / 2) * math.rad(30)
			local e = math.rad(pitch)
			local d = Vector3.new(math.sin(yaw) * math.cos(e), math.sin(e), math.cos(yaw) * math.cos(e))
			local hit = workspace:Spherecast(p + d * 1.5, 0.9, d * (dist + 3), ray)
			local free = if hit then hit.Distance else dist + 3
			if free >= dist + 2 then return d * dist end
			if free > bestD then best, bestD = d, free end
		end
	end
	return best * math.max(6, bestD - 2)
end

-- "There it is": cut to p, `reveal()` as it appears, hold, cut back.
function Cutaway.show(target: BasePart, text: string, reveal: () -> ())
	if Cutaway.racing() then reveal() return end
	local p = target.Position
	local view = target:GetAttribute("View")
	local off = Cutaway.vantage(p, 30, if typeof(view) == "Vector3" then view else nil, { target, player.Character :: any })
	Cutaway.play(function(setView, gui)
		for _, y in { 0, 1 } do
			local bar = Pop.new("Frame", { AnchorPoint = Vector2.new(0, y), Position = UDim2.fromScale(0, y), Size = UDim2.fromScale(1, 0), BackgroundColor3 = Pop.GLASS }, gui)
			Pop.tween(bar, 0.2, { Size = UDim2.fromScale(1, 0.1) }, Enum.EasingStyle.Quad)
		end
		Sfx.cue("whoosh")
		local side = off:Cross(Vector3.yAxis)
		side = if side.Magnitude > 0.1 then side.Unit else Vector3.xAxis
		setView(function(t)
			local k = ease(t / 1.1)
			return CFrame.lookAt(p + off * (1 - 0.48 * k) + side * (1.6 - t * 1.1), p), 58 - 8 * k
		end)
		Cutaway.wait(0.55)
		reveal()
		local l = Pop.text(gui, text, 52, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.8), Size = UDim2.fromOffset(1200, 64), TextColor3 = Pop.GOLD }, true)
		Pop.tween(Pop.new("UIScale", { Scale = 1.8 }, l), 0.26, { Scale = 1 })
		Cutaway.wait(1.45)
	end)
end

return Cutaway
