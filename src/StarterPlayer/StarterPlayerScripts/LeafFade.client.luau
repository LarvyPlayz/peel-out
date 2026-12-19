--!strict
-- Leaves between the camera and your body go see-through, so a swing through a treetop is still a swing you can watch.
-- Foliage has no collision or queries (the camera sails into it), so this tests the leaf meshes' own boxes, ten times a second.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer

local leaves: { MeshPart } = {}
local inWay: { [MeshPart]: boolean } = {}
local function gather()
	table.clear(leaves)
	table.clear(inWay)
	local id, maps = player:GetAttribute("InCourse"), workspace:FindFirstChild("Maps")
	local map = maps and maps:FindFirstChild(if typeof(id) == "string" then id else "Lobby2")
	for _, d in if map then map:GetDescendants() else {} do
		if d:IsA("MeshPart") and d.Name == "Leaf" then table.insert(leaves, d) end
	end
end
player:GetAttributeChangedSignal("InCourse"):Connect(gather)
task.delay(2, gather)

local function crosses(p: MeshPart, a: Vector3, b: Vector3): boolean -- segment against the mesh's box, shrunk: a mesh rarely fills its corners
	local o, e, h = p.CFrame:PointToObjectSpace(a), p.CFrame:PointToObjectSpace(b), p.Size * 0.44
	local t0, t1 = 0, 1
	for _, k in { "X", "Y", "Z" } do
		local from, d, half = (o :: any)[k], (e :: any)[k] - (o :: any)[k], (h :: any)[k]
		if math.abs(d) < 1e-4 then
			if math.abs(from) > half then return false end
		else
			local u, v = (-half - from) / d, (half - from) / d
			t0, t1 = math.max(t0, math.min(u, v)), math.min(t1, math.max(u, v))
			if t0 > t1 then return false end
		end
	end
	return true
end

local faded: { [MeshPart]: number } = {}
local since = 0
RunService.RenderStepped:Connect(function(dt: number)
	since += dt
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if since > 0.1 and root and root:IsA("BasePart") then
		since = 0
		local eye, at = workspace.CurrentCamera.CFrame.Position, root.Position
		local near = (eye - at).Magnitude < 30 -- not while a cutscene or the menu holds the camera somewhere else
		for _, p in leaves do
			local hit = near and (p.Position - at).Magnitude < p.Size.Magnitude / 2 + 30 and crosses(p, eye, at)
			inWay[p] = hit or nil
			if hit and not faded[p] then faded[p] = 0 end
		end
	end
	for p, v in faded do
		local goal = if inWay[p] then 0.82 else 0
		v += (goal - v) * math.min(1, dt * 9)
		if goal == 0 and v < 0.01 then
			p.LocalTransparencyModifier, faded[p] = 0, nil
		else
			p.LocalTransparencyModifier, faded[p] = v, v
		end
	end
end)
