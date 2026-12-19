--!strict
-- Fin Fruit (tag "FinFruit"): eat it and you are a fish, with Kevin's face. Player attribute Form = "Fish": Dive swims you faster and never
-- asks for a breath. On dry land you flop three times (FISH.Flops), which is as long as it is funny, and then you are a monkey again.
-- The fruit (child Model "Fruit") grows back for you after a while.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Scripts = script.Parent.Parent
local FISH = (require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")) :: any).Fish
local Juice = require(Scripts:WaitForChild("Juice")) :: any
local Sfx = require(Scripts:WaitForChild("Sfx")) :: any
local me = Players.LocalPlayer

local body: { m: Model, tail: Model }? = nil
local flops, flopAt, roll = 0, 0, 0

local function setForm(on: boolean)
	if on == (body ~= nil) then return end
	local char = me.Character
	local old = body
	if old then
		old.m:Destroy()
		old.tail:Destroy()
		body = nil
	end
	me:SetAttribute("Form", if on then "Fish" else nil)
	Juice.setViewmodelHidden("Fish", on)
	for _, d in if char then char:GetDescendants() else {} do if d:IsA("BasePart") then d.LocalTransparencyModifier = 0 end end
	if on then
		local a = ReplicatedStorage.Assets
		local b = { m = a.FishKevin:Clone() :: Model, tail = a.FishKevinTail:Clone() :: Model }
		b.m.Parent, b.tail.Parent = workspace, workspace
		body, flops = b, 0
	end
	Sfx.cue(if on then "powerup" else "bubble")
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then Juice.burst("banana", root.Position) end
end
me.CharacterAdded:Connect(function() setForm(false) end)
Juice.ResetFired.Event:Connect(function() setForm(false) end)
me:GetAttributeChangedSignal("InCourse"):Connect(function() setForm(false) end)
me:GetAttributeChangedSignal("Ride"):Connect(function() if me:GetAttribute("Ride") == "Stage2D" then setForm(false) end end) -- no fish in a flat world

RunService:BindToRenderStep("PeelFish", Enum.RenderPriority.Camera.Value + 4, function(dt: number)
	local b = body
	local char = me.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (b and char and root) then return end
	for _, d in char:GetDescendants() do if d:IsA("BasePart") then d.LocalTransparencyModifier = 1 end end
	local hide = Juice.isFirstPerson() and Juice.getExternalCamera() == nil and not me:GetAttribute("Cutscene")
	local wet = me:GetAttribute("Ride") == "Dive"
	local v = root.AssemblyLinearVelocity
	local t = os.clock()
	local cf: CFrame
	if wet or Juice.getExternalCamera() ~= nil then
		cf = root.CFrame
	else -- in the air he follows his nose; on the sand he lies on his side and slaps
		local flat = Vector3.new(v.X, 0, v.Z)
		local air = math.abs(v.Y) > 6
		local dir = if air and v.Magnitude > 8 then v.Unit elseif flat.Magnitude > 3 then flat.Unit else root.CFrame.LookVector
		if math.abs(dir.Y) > 0.97 then dir = (dir + root.CFrame.LookVector * 0.2).Unit end
		roll += ((if air then 0 else math.pi / 2) - roll) * (1 - math.exp(-12 * dt))
		cf = CFrame.lookAlong(root.Position - Vector3.yAxis * (if air then 0 else 2), dir) * CFrame.Angles(if air then 0 else 0.18 * math.sin(t * 26), 0, roll)
	end
	local beat = math.sin(t * (6 + math.min(v.Magnitude, 60) * 0.35))
	local joint = cf * CFrame.new(0, 0, 2.3)
	b.m:PivotTo(joint * CFrame.Angles(0, beat * 0.08, 0))
	b.tail:PivotTo(joint * CFrame.Angles(0, beat * 0.6, 0))
	for _, m in { b.m, b.tail } do for _, d in m:GetDescendants() do if d:IsA("BasePart") then d.LocalTransparencyModifier = if hide then 1 else 0 end end end
end)

local stepped = 0
local function land(now: number, F: any) -- once a frame, whichever fruit gets there first
	if not body or stepped == now then return end
	stepped = now
	if me:GetAttribute("Ride") == "Dive" then flops = 0 return end
	if not F.floor or now < flopAt then return end
	flops += 1
	if flops > FISH.Flops then
		setForm(false)
		F.launch(Vector3.new(0, 20, 0))
		F.callout("...AND BACK TO MONKEY", Color3.fromHex("FFD43F"))
	else
		flopAt = now + 0.3
		local w = F.getWish() :: Vector3
		F.launch(w * FISH.Flop + Vector3.new((math.random() - 0.5) * 6, 17, (math.random() - 0.5) * 6))
		Sfx.cue("slip", 1.3 + math.random() * 0.4, 0.5)
	end
end

return {
	tags = { "FinFruit" },
	attach = function(m: Instance, _tag: string, _F: any): any
		local fruit = m:WaitForChild("Fruit", 10) :: Model
		return { m = m, fruit = fruit, base = fruit:GetPivot(), back = 0, shown = true, keepAlive = true }
	end,
	step = function(s: any, now: number, dt: number, F: any)
		land(now, F)
		local root = F.root
		local here = now > s.back
		if here ~= s.shown then
			s.shown = here
			for _, d in s.fruit:GetDescendants() do if d:IsA("BasePart") then d.LocalTransparencyModifier = if here then 0 else 1 elseif d:IsA("Light") or d:IsA("ParticleEmitter") then d.Enabled = here end end
		end
		if not (root and here) then return end
		local d = (root.Position - s.base.Position).Magnitude
		if d < 160 then s.fruit:PivotTo(s.base * CFrame.new(0, 0.4 * math.sin(now * 2.4), 0) * CFrame.Angles(0, now * 1.4, 0)) end
		if d < 5.5 and not body then
			s.back = now + 8
			setForm(true)
			F.callout("YOU ARE A FISH NOW", Color3.fromHex("5BF2DA"))
		end
	end,
}
