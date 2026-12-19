--!strict
-- The Peelway (tag "Peelway"): the one thing that is the same in every world. A giant banana bud; come near and its four peels fold open, hop in,
-- they zip shut, and you are somewhere else. Children: Models "Petal1".."Petal4" (pivot = hinge). Attributes:
--   Link   another Peelway of this map with the same Link: in here, out there (both ways)
--   Home   the way out of a world: opens the world map
--   Out    Vector3, how it throws you out (default: up and along its LookVector)
-- It stays shut in a race. Every visit starts in the Home one: StageIntro puts you in it (inside) and has it throw you out (burst).
local Players = game:GetService("Players")
local Scripts = script.Parent.Parent
local RideBody = require(Scripts:WaitForChild("RideBody")) :: any
local Juice = require(Scripts:WaitForChild("Juice")) :: any
local Sfx = require(Scripts:WaitForChild("Sfx")) :: any
local Pop = require(Scripts:WaitForChild("Pop")) :: any

local me = Players.LocalPlayer
local OPEN, NEAR, MOUTH = math.rad(-98), 24, 4.6
local all: { any } = {}
local busy = false
local UP = Vector3.yAxis

local function swing(s: any)
	for i, p in s.petals do
		p:PivotTo(s.hinges[i] * CFrame.Angles(OPEN * s.k, 0, 0))
	end
end
local function outOf(s: any): Vector3
	local look = s.cf.LookVector
	return s.m:GetAttribute("Out") or Vector3.new(look.X, 0, look.Z).Unit * 17 + UP * 33
end
-- thrown out of s: it bursts open under you
local function spit(s: any, F: any)
	s.k, s.v, s.hush = 0.1, 16, os.clock() + 1.1
	Sfx.cueAt("boing", s.cf.Position, 0.9)
	Sfx.cueAt("mini", s.cf.Position, 1)
	F.puff(s.cf.Position + UP * 4, Color3.fromHex("FFE27A"), 22)
	Juice.bump(0.35)
end

local function hopIn(s: any, hum: Humanoid, root: BasePart, F: any)
	busy = true
	RideBody.release()
	local look = root.CFrame.LookVector
	local body = RideBody.start(hum, root, "Peelway", Vector3.new(look.X, 0.001, look.Z).Unit)
	body.maxStepDist = 1e5
	local from, t0, home = root.Position, os.clock(), s.m:GetAttribute("Home") == true
	local goal = s.cf.Position + UP * 1.5
	s.ride = { body = body, from = from, goal = goal, t0 = t0 }
	s.shut = true
	Sfx.cue("slip", 1.25)
	task.delay(0.2, function()
		if not s.ride then return end
		Sfx.cueAt("close", s.cf.Position, 1.4)
		Pop.iris(function() return s.cf.Position + UP * 5 end, function()
			local r = s.ride
			s.ride, s.shut, busy = nil, false, false
			if not r or RideBody.lost(r.body) then
				if r then RideBody.stop(r.body, nil) end
				return nil
			end
			local to = if home then s else s.other
			root.CFrame = CFrame.lookAlong(to.cf.Position + UP * 5, Vector3.new(outOf(to).X, 0.001, outOf(to).Z).Unit)
			RideBody.stop(r.body, outOf(to))
			spit(to, F)
			if home then
				local map = Scripts:FindFirstChild("WorldMap")
				local go = map and map:FindFirstChild("WorldMapCommand")
				if go and go:IsA("BindableEvent") then go:Fire("open") end
			end
			return function() return root.Position end
		end)
	end)
end

-- a reset, a duel or another world in the middle of the hop: let go of you
local function drop()
	for _, s in all do
		if s.ride then
			RideBody.stop(s.ride.body, nil)
			s.ride, s.shut, busy = nil, false, false
		end
	end
end
Juice.ResetFired.Event:Connect(drop)
me:GetAttributeChangedSignal("InCourse"):Connect(drop)
me:GetAttributeChangedSignal("Racing"):Connect(drop)

local Peelway = {}
local toolbox: any = nil
-- put yourself inside the bud a world starts with (it has to be there), and later let it throw you out
function Peelway.homeOf(map: Instance): any
	for _, s in all do if s.m.Parent and s.m:GetAttribute("Home") and s.m:IsDescendantOf(map) then return s end end
	return nil
end
function Peelway.inside(s: any): CFrame
	s.k, s.v, s.shut = 0, 0, true
	local out = outOf(s)
	return CFrame.lookAlong(s.cf.Position + UP * 5, Vector3.new(out.X, 0.001, out.Z).Unit)
end
function Peelway.burst(s: any)
	s.shut = false
	local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (root and toolbox) then return end
	local v = outOf(s)
	root.AssemblyLinearVelocity = v
	Juice.BounceFired:Fire(v)
	spit(s, toolbox)
end

for k, v in {
	tags = { "Peelway" },
	attach = function(m: Instance, _tag: string, F: any): any
		toolbox = F
		local s: any = { m = m, cf = (m :: Model):GetPivot(), petals = {}, hinges = {}, k = 0, v = 0, hush = 0, shut = false, seed = math.random() * 9, keepAlive = false, link = m:GetAttribute("Link") }
		for i = 1, 4 do
			local p = m:WaitForChild("Petal" .. i, 10) :: Model
			s.petals[i], s.hinges[i] = p, p:GetPivot()
		end
		if s.link then
			for _, o in all do
				if o.link == s.link and o.m.Parent and o.m.Parent == m.Parent then s.other, o.other = o, s end
			end
		end
		table.insert(all, s)
		return s
	end,
	step = function(s: any, now: number, dt: number, F: any)
		local r = s.ride
		if r then -- a hop over the lip, then down and round
			local u = math.clamp((os.clock() - r.t0) / 0.3, 0, 1)
			local at = r.from:Lerp(r.goal, u) + UP * math.sin(u * math.pi) * 4.5
			RideBody.driveCF(r.body, (at - r.body.root.Position) * math.min(24, 1 / math.max(dt, 1e-3)), CFrame.Angles(0, u * 9, 0), dt, 20)
		end
		local root, hum = F.root, F.hum
		local d = if root then root.Position - s.cf.Position else Vector3.one * 1e4
		local flat = Vector3.new(d.X, 0, d.Z).Magnitude
		local works = (s.other or s.m:GetAttribute("Home")) and not me:GetAttribute("Racing")
		local want = if s.shut or not works then 0 elseif flat < NEAR and math.abs(d.Y) < 26 or os.clock() < s.hush then 1 else 0
		if want == 1 and s.want == 0 and flat < NEAR then Sfx.cueAt("open", s.cf.Position, 1.2) end
		s.want = want
		-- a springy hinge: it overshoots a little when it opens and shivers while it is shut
		s.v += ((want - s.k) * (if s.shut then 420 else 150) - s.v * (if s.shut then 30 else 13)) * math.min(dt, 0.03)
		s.k += s.v * math.min(dt, 0.03)
		if s.k < 0 then s.k, s.v = 0, math.abs(s.v) * 0.25 end
		local beat = (now * 0.4 + s.seed) % 2.4
		local shiver = if want == 0 and beat < 0.35 then 0.035 * math.abs(math.sin(beat / 0.35 * math.pi * 3)) else 0.02 * math.sin(now * 2.2 + s.seed) * s.k
		s.k += shiver
		swing(s)
		s.k -= shiver
		if not works or busy or r or not (root and hum) or os.clock() < s.hush or not RideBody.open() then return end
		if flat < MOUTH and d.Y > 0 and d.Y < 9 and s.k > 0.5 then hopIn(s, hum, root, F) end
	end,
} :: { [string]: any } do (Peelway :: any)[k] = v end
return Peelway
