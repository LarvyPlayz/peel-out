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

type Fish = { m: Model, tail: Model, phase: number, roll: number, yaw: number, bank: number }
local shoal: { [Player]: Fish } = {} -- everybody who is a fish right now and near enough to see, me too
local body: Fish? = nil -- me
local flops, flopAt = 0, 0

local function make(): Fish
	local a = ReplicatedStorage.Assets
	local f: Fish = { m = a.FishKevin:Clone() :: Model, tail = a.FishKevinTail:Clone() :: Model, phase = 0, roll = 0, yaw = 0, bank = 0 }
	f.m.Parent, f.tail.Parent = workspace, workspace
	return f
end
local function drop(p: Player)
	local f = shoal[p]
	if not f then return end
	shoal[p] = nil
	f.m:Destroy()
	f.tail:Destroy()
	for _, d in if p.Character then p.Character:GetDescendants() else {} do if d:IsA("BasePart") then d.LocalTransparencyModifier = 0 end end
end

local function setForm(on: boolean)
	if on == (body ~= nil) then return end
	local char = me.Character
	drop(me)
	body = nil
	me:SetAttribute("Form", if on then "Fish" else nil)
	Juice.setViewmodelHidden("Fish", on)
	if on then
		local f = make()
		shoal[me], body, flops = f, f, 0
	end
	Sfx.cue(if on then "powerup" else "bubble")
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then Juice.burst("banana", root.Position) end
end
me.CharacterAdded:Connect(function() setForm(false) end)
Juice.ResetFired.Event:Connect(function() setForm(false) end)
me:GetAttributeChangedSignal("InCourse"):Connect(function() setForm(false) end)
me:GetAttributeChangedSignal("Ride"):Connect(function() if me:GetAttribute("Ride") == "Stage2D" then setForm(false) end end) -- no fish in a flat world

local function draw(p: Player, f: Fish, dt: number)
	local char = p.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (char and root and hum) then return end
	for _, d in char:GetDescendants() do if d:IsA("BasePart") then d.LocalTransparencyModifier = 1 end end
	local mine = p == me
	local hide = mine and Juice.isFirstPerson() and Juice.getExternalCamera() == nil and not me:GetAttribute("Cutscene")
	local v = root.AssemblyLinearVelocity
	local speed = v.Magnitude
	-- in the water the body is already turned the way it swims. Somebody else's is not, here: follow where he is going
	local wet = if mine then me:GetAttribute("Ride") == "Dive" or Juice.getExternalCamera() ~= nil else hum.FloorMaterial == Enum.Material.Air and speed <= 8
	local swims = wet or hum.FloorMaterial == Enum.Material.Air
	local cf: CFrame
	if wet then
		cf = root.CFrame
	else -- in the air he follows his nose; on the sand he lies on his side and slaps
		local flat = Vector3.new(v.X, 0, v.Z)
		local air = if mine then math.abs(v.Y) > 6 else swims
		local dir = if air and speed > 8 then v.Unit elseif flat.Magnitude > 3 then flat.Unit else root.CFrame.LookVector
		if math.abs(dir.Y) > 0.97 then dir = (dir + root.CFrame.LookVector * 0.2).Unit end
		f.roll += ((if air then 0 else math.pi / 2) - f.roll) * (1 - math.exp(-12 * dt))
		cf = CFrame.lookAlong(root.Position - Vector3.yAxis * (if air then 0 else 2), dir) * CFrame.Angles(if air then 0 else 0.18 * math.sin(os.clock() * 26), 0, f.roll)
		swims = air
	end
	-- The beat is added up frame by frame. It used to be sin(clock * rate(speed)): with the clock in the tens of thousands, the smallest change
	-- of speed threw the tail to a random place (owner, 2026-12-19: "it glitches, it does not swim properly").
	f.phase = (f.phase + dt * (5 + math.min(speed, 70) * 0.16)) % (2 * math.pi)
	local amp = 0.3 + math.clamp(speed / 60, 0, 1) * 0.35 -- lazy hanging still, wide at a dash
	local yaw = math.atan2(cf.LookVector.X, cf.LookVector.Z)
	local turn = ((yaw - f.yaw + math.pi) % (2 * math.pi) - math.pi) / math.max(dt, 1 / 240)
	f.yaw = yaw
	f.bank += ((if swims then math.clamp(turn * 0.12, -0.55, 0.55) else 0) - f.bank) * (1 - math.exp(-8 * dt)) -- he leans into a turn
	local joint = cf * CFrame.Angles(0, 0, f.bank) * CFrame.new(0, 0, 2.3)
	f.m:PivotTo(joint * CFrame.Angles(0, math.sin(f.phase) * amp * 0.22, 0))
	f.tail:PivotTo(joint * CFrame.Angles(0, math.sin(f.phase - 1.1) * amp * 1.4, 0)) -- the tail is a beat behind the head: that is what makes it a wave
	for _, m in { f.m, f.tail } do for _, d in m:GetDescendants() do if d:IsA("BasePart") then d.LocalTransparencyModifier = if hide then 1 else 0 end end end
end

RunService:BindToRenderStep("PeelFish", Enum.RenderPriority.Camera.Value + 4, function(dt: number)
	local cam = workspace.CurrentCamera.CFrame.Position
	for _, p in Players:GetPlayers() do
		if p == me then continue end
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local is = p:GetAttribute("BodyMode") == "fish" and root ~= nil and (root.Position - cam).Magnitude < 260
		if is and not shoal[p] then shoal[p] = make() elseif not is and shoal[p] then drop(p) end
	end
	for p, f in shoal do
		if p.Parent then draw(p, f, dt) else drop(p) end
	end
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
