--!strict
-- A bunch you have to earn sits in a pink bubble with a padlock on it until whatever guards it (a 2D stage, a puzzle, a trial) lets it go. The
-- bubble pops on camera, so you know where to run. Nothing collects a bunch whose Locked attribute is set.
-- Three looks, three meanings, none like another (owner, 2026-12-19: locked and collected "look too much" alike): gold = take it; gold behind pink
-- and a padlock = earn it; an empty peel on the floor = you ate that one (Bunches.client).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Juice = require(script.Parent:WaitForChild("Juice")) :: any
local Sfx = require(script.Parent:WaitForChild("Sfx")) :: any
local Cutaway = require(script.Parent:WaitForChild("Cutaway")) :: any
local OPEN_GLASS = 0.5
local Lock = {}

-- the map (child of workspace.Maps) an instance belongs to
function Lock.mapOf(inst: Instance): Instance?
	local map: Instance? = inst
	while map and map.Parent and map.Parent.Name ~= "Maps" do map = map.Parent end
	return if map and map.Parent then map else nil
end

-- every bunch of a map: its own (a race collects those) and what its enemies mind (Foes: only while you explore)
function Lock.bunches(map: Instance): { Instance }
	local out = {}
	local foes = map:FindFirstChild("Foes")
	for _, f in { map:FindFirstChild("Bananas") or false, foes and foes:FindFirstChild("Bananas") or false } do
		if f then for _, b in (f :: Instance):GetChildren() do table.insert(out, b) end end
	end
	return out
end

-- name = the bunch's short name in the map ("laptop")
function Lock.find(inst: Instance, name: string?): BasePart?
	local map = Lock.mapOf(inst)
	for _, b in if map and name then Lock.bunches(map) else {} do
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
	p.Material, p.Color, p.Transparency, p.Reflectance = Enum.Material.SmoothPlastic, Color3.fromHex("FF5FA8"), OPEN_GLASS, 0.12
	p.Parent = b
	return p
end

-- the padlock hangs on the side of the bubble you see, and rattles now and then
local held: { [BasePart]: Model } = {}
local function padlock(b: BasePart, on: boolean)
	local m = held[b]
	if on and not m then
		local src = ReplicatedStorage:WaitForChild("Assets"):FindFirstChild("Padlock")
		if not src then return end
		m = src:Clone()
		m.Name, m.Parent = "Padlock", b
		held[b] = m
	elseif not on and m then
		held[b] = nil
		m:Destroy()
	end
end
RunService.PreRender:Connect(function()
	local eye, now = workspace.CurrentCamera.CFrame.Position, os.clock()
	for b, m in held do
		if not b:IsDescendantOf(workspace) then -- the map was rebuilt
			held[b] = nil
			m:Destroy()
			continue
		end
		local d = eye - b.Position
		if d.Magnitude < 160 and d.Magnitude > 1 then
			local beat = (now + b.Position.X) % 3.2
			local shake = if beat < 0.4 then 0.28 * math.sin(beat * 46) * (1 - beat / 0.4) else 0
			m:PivotTo(CFrame.lookAlong(b.Position + d.Unit * 4.4, d.Unit) * CFrame.Angles(0, 0, shake))
		end
	end
end)

function Lock.set(b: BasePart?, on: boolean)
	if not b then return end
	b:SetAttribute("Locked", if on then true else nil)
	bubble(b).Transparency = if on then OPEN_GLASS else 1
	padlock(b, on)
	for _, d in b:GetDescendants() do
		if d:IsA("ParticleEmitter") or d:IsA("Light") then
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
