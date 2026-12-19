--!strict
-- Things that break (tag "Smash"): paper cups, crates, barrels, toy bricks, rotten boards, pots. One rule: Light things go down when you run
-- into them, heavy things (they carry a stencil of a sliding monkey) when you SLIDE into them; dropping on either, or dashing under water,
-- works too. Run into a heavy one and it shudders, you bounce off and it tells you what to do. A piece = one Model / BasePart child.
-- Attributes: Light, Sound ("wood" | "cups" | "brick" | "pot"), Boom (wears the burst sign: only a Boomer breaks it), Opens (what the shot says
-- when it goes: it was in the way of something, and you are shown what), View (Vector3: where that shot looks from).
-- Broken things stay broken for the run and stand up again on a restart. Puzzle and StageIntro hook in through onBreak / smash / mend.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Scripts = script.Parent.Parent
local Juice = require(Scripts:WaitForChild("Juice")) :: any
local Sfx = require(Scripts:WaitForChild("Sfx")) :: any
local Cutaway = require(Scripts:WaitForChild("Cutaway")) :: any
local C = (require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")) :: any).Smash

type Piece = { parts: { BasePart }, home: { CFrame }, at: CFrame }
type Thing = { m: Model, cf: CFrame, size: Vector3, pieces: { Piece }, solid: { BasePart }, light: boolean, sound: string, broken: boolean, bonk: number, tip: BillboardGui? }
type Chunk = { parts: { BasePart }, rel: { CFrame }, size: { Vector3 }, cf: CFrame, v: Vector3, w: Vector3, floor: number, r: number, t: number, film: boolean? }

local things: { [Instance]: Thing } = {}
local chunks: { Chunk } = {}
local listeners: { (Instance) -> () } = {}
local chain, chainAt = 0, -math.huge
local fast = 0 -- your flat speed, remembered for a moment: bumping into the thing must not eat the run-up
local bonkFree = 0
local PARTY = { Color3.fromHex("FFD43F"), Color3.fromHex("FF86B2"), Color3.fromHex("5BF2DA"), Color3.fromHex("5EF2A8"), Color3.fromHex("A5B8FF"), Color3.fromHex("FF7A70") }
local opened: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local Smash = {}

function Smash.onBreak(fn: (Instance) -> ()) table.insert(listeners, fn) end
-- is there something unbroken with the burst sign within r of p? / break all of it
local function reachOf(s: Thing, p: Vector3): number
	local q, h = s.cf:PointToObjectSpace(p), s.size / 2
	return Vector3.new(math.max(math.abs(q.X) - h.X, 0), math.max(math.abs(q.Y) - h.Y, 0), math.max(math.abs(q.Z) - h.Z, 0)).Magnitude
end
function Smash.wantsBoom(p: Vector3, r: number): boolean
	for m, s in things do if m.Parent and not s.broken and m:GetAttribute("Boom") and reachOf(s, p) < r then return true end end
	return false
end
function Smash.blast(p: Vector3, r: number, from: Vector3)
	for m, s in things do
		if not m.Parent or s.broken or reachOf(s, p) >= r then continue end
		local function go() Smash.smash(m, p, (s.cf.Position - p).Unit * 40) end
		local text = m:GetAttribute("Opens")
		if typeof(text) == "string" and not opened[m] then -- the first time, you are shown what you did
			opened[m] = true
			local view = m:GetAttribute("View")
			task.spawn(Cutaway.look, s.cf.Position, { view = if typeof(view) == "Vector3" then view else nil, without = { m }, kind = "boom", color = Color3.fromHex("FF9469"), dist = math.clamp(s.size.Magnitude * 1.6, 26, 60) }, text, go)
		else
			go()
		end
	end
end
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
		table.insert(chunks, { parts = parts, rel = rel, size = size, cf = p.at, floor = floor, t = 0, film = Players.LocalPlayer:GetAttribute("Cutscene") ~= nil, r = math.min(p.parts[1].Size.X, p.parts[1].Size.Y, p.parts[1].Size.Z) / 2,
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
	local eye = workspace.CurrentCamera.CFrame.Position
	local scene = Players.LocalPlayer:GetAttribute("Cutscene") ~= nil -- nothing tumbles through the shot, unless it broke in it
	for i = #chunks, 1, -1 do
		local c = chunks[i]
		c.t = if scene and not c.film then math.max(c.t + dt, C.PieceLife - 0.2) else c.t + dt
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
		local near = if (p - eye).Magnitude < c.r * 2 + 4 then 0.8 else 0
		for j, q in c.parts do
			q.LocalTransparencyModifier = near
			if k < 1 then q.Size = c.size[j] * k end
			q.CFrame = c.cf * CFrame.new(c.rel[j].Position * k) * c.rel[j].Rotation
		end
	end
end)

Smash.tags = { "Smash" }
function Smash.attach(m: Instance, _tag: string, _F: any): any
	assert(m:IsA("Model"), "Smash must be a Model")
	local cf, size = m:GetBoundingBox()
	local s: Thing = { m = m, cf = cf, size = size, pieces = {}, solid = {}, light = m:GetAttribute("Light") == true, sound = tostring(m:GetAttribute("Sound") or "wood"), broken = false, bonk = 0, tip = nil }
	for _, c in m:GetChildren() do
		local parts = {}
		for _, d in (if c:IsA("BasePart") then { c :: Instance } else c:GetDescendants()) do
			if d:IsA("BasePart") then
				if d.CanCollide then table.insert(s.solid, d) end
				if d.Transparency < 1 then table.insert(parts, d) end
			end
		end
		if #parts > 0 then
			local home = {}
			for i, q in parts do home[i] = q.CFrame end
			table.insert(s.pieces, { parts = parts, home = home, at = (c :: any):GetPivot() })
		end
	end
	things[m] = s
	return s
end

-- it is solid, you were not sliding: it shudders, you hop back, and it says so
local function bonk(s: Thing, now: number, away: Vector3, F: any)
	bonkFree, s.bonk, fast = now + 0.7, now, 0
	Sfx.cue("rattle", 0.8)
	Juice.bump(0.35)
	local me = Players.LocalPlayer
	local wet = s.m:GetAttribute("Wet") == true
	if not wet then
		F.launch(away * 17 + Vector3.new(0, 13, 0))
		me:SetAttribute("Pose", "bonk")
	end
	task.delay(0.4, function() if me:GetAttribute("Pose") == "bonk" then me:SetAttribute("Pose", nil) end end)
	if not s.tip then
		local pin = Instance.new("Attachment")
		pin.Parent, pin.WorldPosition = workspace.Terrain, s.cf.Position + Vector3.new(0, s.size.Y / 2 + 3.5, 0)
		local g = Instance.new("BillboardGui")
		g.Size, g.AlwaysOnTop, g.MaxDistance, g.Adornee, g.Parent = UDim2.fromOffset(250, 60), true, 90, pin, me:WaitForChild("PlayerGui")
		local l = Instance.new("TextLabel")
		l.Size, l.BackgroundColor3, l.TextColor3, l.Font, l.TextSize = UDim2.fromScale(1, 1), Color3.fromHex("1B1E28"), Color3.fromHex("FFD43F"), Enum.Font.FredokaOne, 28
		l.BackgroundTransparency = 0.1
		local c = Instance.new("UICorner")
		c.CornerRadius, c.Parent, l.Parent = UDim.new(0, 18), l, g
		s.tip = g
	end
	local tip = s.tip :: BillboardGui
	local how = if UserInputService.PreferredInput == Enum.PreferredInput.Touch then "SLIDE" elseif UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then "B" else "C";
	(tip:FindFirstChildOfClass("TextLabel") :: TextLabel).Text = if s.m:GetAttribute("Boom") then "NEEDS A BIG BANG" else (if wet then "DASH INTO IT  [%s]" else "SLIDE INTO IT  [%s]"):format(how)
	tip.Enabled = true
	task.delay(2.4, function() if workspace:GetServerTimeNow() - s.bonk > 2.2 then tip.Enabled = false end end)
end

function Smash.step(s: Thing, now: number, dt: number, F: any)
	local root: BasePart? = F.root
	if s.broken or not root then return end
	local here = root.Position
	local d = here - s.cf.Position
	if d.Magnitude > s.size.Magnitude / 2 + 14 then return end
	local v = root.AssemblyLinearVelocity
	local age = now - s.bonk
	if age < 0.45 then -- shudder
		local k = math.sin(age * 70) * 0.28 * (1 - age / 0.45)
		for _, p in s.pieces do
			for i, q in p.parts do q.CFrame = p.home[i] + s.cf.RightVector * k end
		end
	end
	local q = s.cf:PointToObjectSpace(here + v * dt * 2) -- a frame or two ahead: it goes before your body stops against it
	local low = Juice.isCrouching() or Juice.slideHeld
	local feet = if Juice.isCrouching() then 1.6 else 2.8
	local h = s.size / 2
	if math.abs(q.X) > h.X + 1.6 or math.abs(q.Z) > h.Z + 1.6 or math.abs(q.Y) > h.Y + feet + 0.4 then return end
	local toward = Vector3.new(d.X, 0, d.Z)
	local force = false
	if here.Y - feet > s.cf.Y + h.Y - 0.8 then
		force = -math.min(v.Y, F.fallVy) >= C.FallSpeed or low and -F.fallVy > 12
	elseif F.shared.dashing then
		force = true
	elseif low then
		local wish = F.getWish() :: Vector3 -- already standing against it: slide and push is enough
		force = fast >= C.SlideSpeed or toward.Magnitude > 0.1 and wish:Dot(toward.Unit) < -0.4
	else
		force = fast >= (if s.light then C.LightSpeed else C.RunSpeed)
		local wet = s.m:GetAttribute("Wet") == true
		if not force and not s.light and fast > 15 and now > bonkFree and (F.floor or wet) then -- flat against it, and it did not give
			local n = if math.abs(q.X) / h.X > math.abs(q.Z) / h.Z then s.cf.RightVector * math.sign(q.X) else s.cf.LookVector * -math.sign(q.Z)
			n = Vector3.new(n.X, 0, n.Z)
			local wish = F.getWish() :: Vector3
			if n.Magnitude > 0.1 and (wet or wish:Dot(n.Unit) < -0.5) then bonk(s, now, n.Unit, F) end
			return
		end
	end
	if force and s.m:GetAttribute("Boom") then
		if now > bonkFree then bonk(s, now, if toward.Magnitude > 0.1 then toward.Unit else Vector3.zAxis, F) end
		return
	end
	if not force then return end
	if s.tip then s.tip.Enabled = false end
	Smash.smash(s.m, here, if v.Magnitude > 8 or toward.Magnitude < 0.1 then v else toward.Unit * -fast)
	chain = if now - chainAt < C.ChainTime then chain + 1 else 1
	chainAt = now
	Juice.bump(if s.light then 0.3 else 0.55)
	Juice.addMove("smash")
	F.puff(s.cf.Position, Color3.fromHex("F6E6C8"), 12)
	F.callout(if chain > 1 then ("SMASH x%d!"):format(chain) else "SMASH!", Color3.fromHex("FF9469"))
end

RunService.Heartbeat:Connect(function(dt: number)
	local r = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	local v = if r and r:IsA("BasePart") then r.AssemblyLinearVelocity else Vector3.zero
	fast = math.max(Vector3.new(v.X, 0, v.Z).Magnitude, fast - 110 * dt)
end)

return Smash
