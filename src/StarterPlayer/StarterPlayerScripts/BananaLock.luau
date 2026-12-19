--!strict
-- A bunch you have to earn sits in a bubble until whatever guards it (a 2D stage, a puzzle, a trial) lets it go. The bubble pops on camera,
-- so you know where to run. Nothing collects a bunch whose Locked attribute is set.
local Juice = require(script.Parent:WaitForChild("Juice")) :: any
local Sfx = require(script.Parent:WaitForChild("Sfx")) :: any
local Cutaway = require(script.Parent:WaitForChild("Cutaway")) :: any
local Lock = {}

-- the map (child of workspace.Maps) an instance belongs to
function Lock.mapOf(inst: Instance): Instance?
	local map: Instance? = inst
	while map and map.Parent and map.Parent.Name ~= "Maps" do map = map.Parent end
	return if map and map.Parent then map else nil
end

-- name = the bunch's short name in the map ("laptop")
function Lock.find(inst: Instance, name: string?): BasePart?
	local map = Lock.mapOf(inst)
	local folder = map and map:FindFirstChild("Bananas")
	for _, b in if folder and name then folder:GetChildren() else {} do
		if b:IsA("BasePart") and (b.Name == name or b:GetAttribute("Key") == name) then return b end
	end
	return nil
end

local function bubble(b: BasePart): BasePart
	local s = b:FindFirstChild("Bubble")
	if s and s:IsA("BasePart") then return s end
	local p = Instance.new("Part")
	p.Name, p.Shape, p.Size, p.CFrame = "Bubble", Enum.PartType.Ball, Vector3.one * 8.4, b.CFrame
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material, p.Color, p.Transparency, p.Reflectance = Enum.Material.SmoothPlastic, Color3.fromHex("BFE6FF"), 0.6, 0.15
	p.Parent = b
	return p
end

function Lock.set(b: BasePart?, on: boolean)
	if not b then return end
	b:SetAttribute("Locked", if on then true else nil)
	bubble(b).Transparency = if on then 0.6 else 1
	for _, d in b:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "Bubble" then
			d.Color = if on then Color3.fromHex("8C93A8") else Color3.new(1, 1, 1)
		elseif d:IsA("ParticleEmitter") or d:IsA("Light") then
			(d :: any).Enabled = not on
		end
	end
end

-- it wakes up: you are shown where (in a race it just happens: you hear it and keep running). cause = where you did it, shown first if far away
function Lock.free(b: BasePart?, text: string, cause: Vector3?)
	if not b or not b:GetAttribute("Locked") then return end
	b:SetAttribute("Locked", nil) -- at once: two guards must not free it twice
	local function pop()
		Lock.set(b, false)
		Sfx.cue("unlock")
		Juice.burst("banana", b.Position)
	end
	Juice.addMove("puzzle")
	if Cutaway.racing() then
		pop()
		Juice.CalloutFired:Fire(text, Color3.fromHex("FFD43F"))
	else
		task.spawn(Cutaway.show, b, text, pop, cause)
	end
end

return Lock
