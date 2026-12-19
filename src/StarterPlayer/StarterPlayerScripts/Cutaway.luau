--!strict
-- The camera leaves you for a moment: to show you the bunch you just woke up, or to look at you holding one. Your body is held exactly
-- where it is (mid-swing too) and gets its speed back. Player attribute "Cutscene" is set meanwhile: clocks in a puzzle or a 2D stage wait.
-- Never used in a race. Every shot is tried out before it is taken (vantage): the camera never sits in a wall, a tree or a hill.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Pop = require(script.Parent:WaitForChild("Pop")) :: any
local Sfx = require(script.Parent:WaitForChild("Sfx")) :: any
local KevinCam = require(script.Parent:WaitForChild("KevinCam")) :: any
local Juice = require(script.Parent:WaitForChild("Juice")) :: any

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

---------------------------------------------------------------- a camera that cannot go through things
-- Most scenery is built with CanQuery off, so a plain ray calls it thin air: that is how shots used to end up inside trees. For the length of
-- a test everything you can SEE round a spot answers rays (locally), then it goes back to sleep.
local EYE = 1.7 -- studs of air the camera wants all round it
local asleep: { BasePart }, listedAt = {}, -math.huge
local function wake(p: Vector3, r: number): () -> ()
	if os.clock() - listedAt > 4 then -- maps stream in and out
		listedAt = os.clock()
		table.clear(asleep)
		local maps, id = workspace:FindFirstChild("Maps") or workspace, player:GetAttribute("InCourse")
		for _, d in (typeof(id) == "string" and maps:FindFirstChild(id) or maps):GetDescendants() do
			if d:IsA("BasePart") and not d.CanQuery and d.Transparency < 0.3 then table.insert(asleep, d) end
		end
	end
	local on = {}
	for _, d in asleep do
		if (d.Position - p).Magnitude < r + d.Size.Magnitude / 2 then
			d.CanQuery = true
			table.insert(on, d)
		end
	end
	return function() for _, d in on do d.CanQuery = false end end
end
local ray, over = RaycastParams.new(), OverlapParams.new()
ray.FilterType, over.FilterType = Enum.RaycastFilterType.Exclude, Enum.RaycastFilterType.Exclude
local eye = Instance.new("Part")
eye.Name, eye.Shape, eye.Size = "PeelEye", Enum.PartType.Ball, Vector3.one * EYE * 2
eye.Anchored, eye.CanCollide, eye.CanQuery, eye.CanTouch, eye.Transparency, eye.Parent = true, false, false, false, 1, workspace
local function seen(q: Instance): boolean return q:IsA("Terrain") or q:IsA("BasePart") and q.Transparency < 0.3 and q.LocalTransparencyModifier < 0.5 end

-- how far you can back off from p along d (unit) with the view of p still clear; `found` collects what is in the way
local function backOff(p: Vector3, d: Vector3, dist: number, without: { Instance }, found: { BasePart }?): number
	local skipping = table.clone(without)
	local far = dist
	for _, fat in { false, true } do -- a hair line for the view, a ball for the camera's own body (which ignores what it starts in)
		for _ = 1, 10 do
			ray.FilterDescendantsInstances = skipping
			local hit = if fat then workspace:Spherecast(p + d * 1.5, EYE, d * (far - 1.5), ray) else workspace:Raycast(p, d * far, ray)
			if not hit then break end
			if seen(hit.Instance) then
				if found and hit.Instance:IsA("BasePart") and not hit.Instance:IsA("Terrain") then
					table.insert(found, hit.Instance)
				else
					far = (hit.Position - p):Dot(d) - (if fat then 0 else EYE)
					break
				end
			end
			table.insert(skipping, hit.Instance)
		end
	end
	if far < 2 then return 0 end
	over.FilterDescendantsInstances = skipping
	eye.Position = p + d * far
	for _, q in workspace:GetPartsInPart(eye, over) do
		if seen(q) then
			if found then table.insert(found, q) else return 0 end
		end
	end
	return far
end

local inTheWay: { BasePart } = {} -- only when there is no clear spot at all: these step aside for the shot
-- A clear place to look at p from, as an offset. view = the side the map builder likes (kept if it is clear); prefer = the side to try first (default:
-- yours). The whole way in from there is clear too, so a shot may close in along it.
function Cutaway.vantage(p: Vector3, dist: number, view: Vector3?, without: { Instance }, prefer: Vector3?): Vector3
	local sleep = wake(p, dist + 6)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local mine = prefer or (if root then root.Position - p else Vector3.zAxis)
	local best, bestD = Vector3.new(0, 0.5, 1).Unit, 0
	local function try(d: Vector3): boolean
		local free = backOff(p, d, dist, without)
		if free > bestD then best, bestD = d, free end
		return free >= dist - 0.1
	end
	local done = view ~= nil and view.Magnitude > 0.01 and try(view.Unit)
	local yaw0 = math.atan2(mine.X, mine.Z)
	for _, pitch in if prefer then { 5, 24, 45, 68 } else { 20, 38, 8, 60, -14 } do
		if done then break end
		for k = 0, 15 do
			local yaw, e = yaw0 + (if k % 2 == 0 then 1 else -1) * math.ceil(k / 2) * math.rad(22.5), math.rad(pitch)
			if try(Vector3.new(math.sin(yaw) * math.cos(e), math.sin(e), math.cos(yaw) * math.cos(e))) then done = true break end
		end
	end
	local use = math.min(bestD, dist)
	if use < 7 then
		use = math.min(dist, 9)
		backOff(p, best, use, without, inTheWay)
	end
	sleep()
	return best * use
end
function Cutaway.forget() table.clear(inTheWay) end -- a vantage that is not for a Cutaway.play: nothing steps aside for it

---------------------------------------------------------------- the film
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
	local aside: { [BasePart]: number } = {}
	for _, p in inTheWay do
		if not aside[p] then aside[p] = p.LocalTransparencyModifier end
		p.LocalTransparencyModifier = 1
	end
	table.clear(inTheWay)
	local gui = Pop.screen("PopCutaway", 22)
	Pop.new("UIScale", { Scale = math.clamp(cam.ViewportSize.Y / 720, 0.5, 1.4) }, gui) -- the titles and Kevin's picture fit a phone too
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
	KevinCam.hide()
	gui:Destroy()
	for p, t in aside do if p.Parent then p.LocalTransparencyModifier = t end end
	for g in covered do if g.Parent then g.Enabled = true end end
	if type0 == Enum.CameraType.Scriptable and Juice.getExternalCamera() == nil then type0 = Enum.CameraType.Custom end -- the stage it belonged to ended meanwhile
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
	while os.clock() < t1 and not skip and not Cutaway.racing() do task.wait() end
end
function Cutaway.bars(gui: any)
	for _, y in { 0, 1 } do
		local bar = Pop.new("Frame", { AnchorPoint = Vector2.new(0, y), Position = UDim2.fromScale(0, y), Size = UDim2.fromScale(1, 0), BackgroundColor3 = Pop.GLASS }, gui)
		Pop.tween(bar, 0.2, { Size = UDim2.fromScale(1, 0.1) }, Enum.EasingStyle.Quad)
	end
end
-- a ring of light that runs out from p: something just happened HERE
function Cutaway.ring(p: Vector3, color: Color3)
	for i = 0, 1 do
		local r = Instance.new("Part")
		r.Shape, r.Material, r.Color, r.Transparency = Enum.PartType.Cylinder, Enum.Material.Neon, color, 0.35
		r.Anchored, r.CanCollide, r.CanQuery, r.CanTouch, r.CastShadow = true, false, false, false, false
		r.Size, r.CFrame, r.Parent = Vector3.new(0.25, 2, 2), CFrame.new(p - Vector3.yAxis * 1.5) * CFrame.Angles(0, 0, math.pi / 2), workspace
		Pop.tween(r, 0.55 + i * 0.25, { Size = Vector3.new(0.05, 22 - i * 8, 22 - i * 8), Transparency = 1 }, Enum.EasingStyle.Quad).Completed:Once(function() r:Destroy() end)
	end
end

-- "There it is": cut to it asleep, Kevin watches in the corner, it wakes (`reveal`), the picture jumps, he has something to say. Cut back.
-- cause = the thing you did it with, if it stands somewhere else: that is seen first.
function Cutaway.show(target: BasePart, text: string, reveal: () -> (), cause: Vector3?)
	local view = target:GetAttribute("View")
	Cutaway.look(target.Position, { view = if typeof(view) == "Vector3" then view else nil, without = { target }, cause = cause }, text, reveal)
end
-- the same shot for anything that changes: a wall that blew up, a door that opened. o: view, without, cause, dist, kind (what Kevin says), color
function Cutaway.look(p: Vector3, o: { [string]: any }, text: string, reveal: () -> ())
	if Cutaway.racing() then reveal() return end
	local cause = o.cause :: Vector3?
	local without = table.clone(o.without or {})
	table.insert(without, player.Character :: any)
	local off0 = if cause and (cause - p).Magnitude > 30 then Cutaway.vantage(cause, 24, nil, without) else nil
	local off = Cutaway.vantage(p, o.dist or 30, o.view, without)
	Cutaway.play(function(setView, gui)
		Cutaway.bars(gui)
		Sfx.cue("whoosh")
		KevinCam.show(gui, "look")
		if off0 and cause then
			setView(function(t) return CFrame.lookAt(cause + off0 * (1 - 0.2 * ease(t / 0.9)), cause), 56 end)
			Cutaway.wait(0.75)
			Sfx.cue("whoosh", 1.2)
		end
		local side = off:Cross(Vector3.yAxis)
		side = if side.Magnitude > 0.1 then side.Unit else Vector3.xAxis
		local woke = math.huge
		setView(function(t)
			local k = ease(t / 1.1)
			local punch = math.exp(-9 * math.max(0, os.clock() - woke)) * (if os.clock() > woke then 1 else 0)
			local at = p + off * (1 - 0.48 * k) + side * (1.2 - math.min(t, 2.2))
			return CFrame.lookAt(at, p + Vector3.yAxis * math.sin(os.clock() * 70) * punch * 0.6), 58 - 8 * k - 7 * punch
		end)
		Cutaway.wait(0.6)
		woke = os.clock()
		reveal()
		Cutaway.ring(p, o.color or Pop.GOLD)
		local l = Pop.text(gui, text, 52, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.8), Size = UDim2.fromOffset(1200, 64), TextColor3 = Pop.GOLD }, true)
		Pop.tween(Pop.new("UIScale", { Scale = 1.8 }, l), 0.26, { Scale = 1 })
		Cutaway.wait(0.35)
		KevinCam.say(o.kind or "unlock")
		Cutaway.wait(1.35)
	end)
end

return Cutaway
