--!strict
-- Things that break (tag "Smash"): paper cups, crates, barrels, toy bricks, rotten boards, pots. Slide into them, run into them at more than
-- a sprint, drop on them or dash into them under water, and every piece flies. A piece = one Model / BasePart child.
-- Attributes: Light (a brisk run is enough), Sound ("wood" | "cups" | "brick" | "pot").
-- Broken things stay broken for the run and stand up again on a restart. Puzzle and StageIntro hook in through onBreak / smash / mend.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Scripts = script.Parent.Parent
local Juice = require(Scripts:WaitForChild("Juice")) :: any
local Sfx = require(Scripts:WaitForChild("Sfx")) :: any
local C = (require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")) :: any).Smash

type Piece = { parts: { BasePart }, at: CFrame }
type Thing = { m: Model, cf: CFrame, size: Vector3, pieces: { Piece }, solid: { BasePart }, light: boolean, sound: string, broken: boolean, last: Vector3? }
type Chunk = { parts: { BasePart }, rel: { CFrame }, size: { Vector3 }, cf: CFrame, v: Vector3, w: Vector3, floor: number, r: number, t: number }

local things: { [Instance]: Thing } = {}
local chunks: { Chunk } = {}
local listeners: { (Instance) -> () } = {}
local chain, chainAt = 0, -math.huge
local PARTY = { Color3.fromHex("FFD43F"), Color3.fromHex("FF86B2"), Color3.fromHex("5BF2DA"), Color3.fromHex("5EF2A8"), Color3.fromHex("A5B8FF"), Color3.fromHex("FF7A70") }
local Smash = {}

function Smash.onBreak(fn: (Instance) -> ()) table.insert(listeners, fn) end
function Smash.isBroken(m: Instance): boolean
	local s = things[m]
	return s ~= nil and s.broken
end

local function show(s: Thing, on: boolean)
	for _, p in s.pieces do
		for _, q in p.parts do q.LocalTransparencyModifier = if on then 0 else 1 end
	end
	for _, q in s.solid do q.CanCollide = on end
end

function Smash.mend(m: Instance)
	local s = things[m]
	if s and s.broken then
		s.broken = false
		show(s, true)
	end
end

-- v = the speed of whatever hit it
function Smash.smash(m: Instance, from: Vector3, v: Vector3)
	local s = things[m]
	if not s or s.broken then return end
	s.broken = true
	local ray = RaycastParams.new()
	ray.FilterType, ray.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, { m, Players.LocalPlayer.Character :: any }
	local hit = workspace:Raycast(s.cf.Position, Vector3.new(0, -s.size.Y - 60, 0), ray)
	local floor = if hit then hit.Position.Y else s.cf.Y - s.size.Y / 2
	local wet = m:GetAttribute("Wet") == true
	for i, p in s.pieces do
		if i > C.MaxPieces then break end
		local parts, rel, size = {}, {}, {}
		for _, q in p.parts do
			local c = q:Clone()
			for _, d in c:GetChildren() do if not d:IsA("SurfaceAppearance") and not d:IsA("SpecialMesh") then d:Destroy() end end
			c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch = true, false, false, false
			c.LocalTransparencyModifier = 0
			c.Parent = workspace
			table.insert(parts, c)
			table.insert(rel, p.at:ToObjectSpace(q.CFrame))
			table.insert(size, q.Size)
		end
		local out = p.at.Position - from
		out = if out.Magnitude > 0.1 then out.Unit else Vector3.yAxis
		local k = if wet then 0.35 else 1
		table.insert(chunks, { parts = parts, rel = rel, size = size, cf = p.at, floor = floor, t = 0, r = math.min(p.parts[1].Size.X, p.parts[1].Size.Y, p.parts[1].Size.Z) / 2,
			v = (v * (0.35 + math.random() * 0.45) + out * (10 + math.random() * 14) + Vector3.new(0, 14 + math.random() * 16, 0)) * k,
			w = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 22 * k })
	end
	show(s, false)
	Sfx.cueAt(if s.sound == "cups" then "cups" elseif s.sound == "pot" then "pot" elseif s.sound == "brick" then "bricks" else "smash", s.cf.Position)
	if Players.LocalPlayer:GetAttribute("PartySmash") then -- a pass: more bits, prettier bits, same speed
		Sfx.cueAt("shower", s.cf.Position)
		for i = 1, 22 do
			local c = Instance.new("Part")
			c.Size, c.Color, c.Material = Vector3.new(0.9, 0.12, 0.6), PARTY[i % #PARTY + 1], Enum.Material.SmoothPlastic
			c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow, c.Parent = true, false, false, false, false, workspace
			table.insert(chunks, { parts = { c }, rel = { CFrame.identity }, size = { c.Size }, cf = s.cf, floor = floor, t = 0, r = 0.1, v = Vector3.new(math.random() - 0.5, 0.9 + math.random(), math.random() - 0.5) * 34, w = Vector3.new(math.random(), math.random(), math.random()) * 20 })
		end
	end
	for _, fn in listeners do task.spawn(fn, m) end
end

Players.LocalPlayer:GetAttributeChangedSignal("InCourse"):Connect(function() for m in things do Smash.mend(m) end end)
Juice.ResetFired.Event:Connect(function() for m in things do Smash.mend(m) end end)

-- the pieces: gravity, one bounce or two on the floor under the thing, then they shrink away
RunService.PreRender:Connect(function(dt: number)
	dt = math.min(dt, 0.05)
	for i = #chunks, 1, -1 do
		local c = chunks[i]
		c.t += dt
		if c.t > C.PieceLife then
			for _, p in c.parts do p:Destroy() end
			chunks[i] = chunks[#chunks]
			chunks[#chunks] = nil
			continue
		end
		c.v -= Vector3.new(0, 90 * dt, 0)
		local p = c.cf.Position + c.v * dt
		if p.Y < c.floor + c.r and c.v.Y < 0 then
			p = Vector3.new(p.X, c.floor + c.r, p.Z)
			c.v = Vector3.new(c.v.X * 0.6, if c.v.Y < -12 then -c.v.Y * 0.38 else 0, c.v.Z * 0.6)
			c.w *= 0.55
		end
		c.cf = CFrame.new(p) * CFrame.Angles(c.w.X * dt, c.w.Y * dt, c.w.Z * dt) * c.cf.Rotation
		local k = math.clamp((C.PieceLife - c.t) / 0.35, 0.02, 1)
		for j, q in c.parts do
			if k < 1 then q.Size = c.size[j] * k end
			q.CFrame = c.cf * CFrame.new(c.rel[j].Position * k) * c.rel[j].Rotation
		end
	end
end)

Smash.tags = { "Smash" }
function Smash.attach(m: Instance, _tag: string, _F: any): any
	assert(m:IsA("Model"), "Smash must be a Model")
	local cf, size = m:GetBoundingBox()
	local s: Thing = { m = m, cf = cf, size = size, pieces = {}, solid = {}, light = m:GetAttribute("Light") == true, sound = tostring(m:GetAttribute("Sound") or "wood"), broken = false, last = nil }
	for _, c in m:GetChildren() do
		local parts = {}
		for _, d in (if c:IsA("BasePart") then { c :: Instance } else c:GetDescendants()) do
			if d:IsA("BasePart") then
				if d.CanCollide then table.insert(s.solid, d) end
				if d.Transparency < 1 then table.insert(parts, d) end
			end
		end
		if #parts > 0 then table.insert(s.pieces, { parts = parts, at = (c :: any):GetPivot() }) end
	end
	things[m] = s
	return s
end

function Smash.step(s: Thing, now: number, dt: number, F: any)
	local root: BasePart? = F.root
	if s.broken or not root then
		s.last = nil
		return
	end
	local here = root.Position
	local d = here - s.cf.Position
	if d.Magnitude > s.size.Magnitude / 2 + 14 then
		s.last = nil
		return
	end
	local v = root.AssemblyLinearVelocity
	local speed = Vector3.new(v.X, 0, v.Z).Magnitude
	local q = s.cf:PointToObjectSpace(here + v * dt * 2) -- a frame or two ahead: it goes before your body stops against it
	local feet = if Juice.isCrouching() then 1.6 else 2.8
	local h = s.size / 2
	if math.abs(q.X) > h.X + 1.5 or math.abs(q.Z) > h.Z + 1.5 or math.abs(q.Y) > h.Y + feet + 0.4 then return end
	local onTop = here.Y - feet > s.cf.Y + h.Y - 0.8
	local force = if onTop then -math.min(v.Y, F.fallVy) >= C.FallSpeed or Juice.isCrouching() and -F.fallVy > 12
		elseif F.shared.dashing then true
		else Juice.isCrouching() and speed >= C.SlideSpeed or speed >= (if s.light then C.LightSpeed else C.RunSpeed)
	if not force then return end
	Smash.smash(s.m, here, v)
	chain = if now - chainAt < C.ChainTime then chain + 1 else 1
	chainAt = now
	Juice.bump(if s.light then 0.3 else 0.55)
	Juice.addMove("smash")
	F.puff(s.cf.Position, Color3.fromHex("F6E6C8"), 12)
	F.callout(if chain > 1 then ("SMASH x%d!"):format(chain) else "SMASH!", Color3.fromHex("FF9469"))
end

return Smash
