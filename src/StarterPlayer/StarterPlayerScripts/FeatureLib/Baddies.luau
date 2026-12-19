--!strict
-- Things that are cross with you (tag "Baddie"): wind-up teeth, acorns, crabs, moon blobs. They potter about, spot you, hop in surprise and
-- come for you. Land on one, slide through it, dash into it or catch it with a tail spin and it pops; just walk into it and you are the one
-- who flies, and it costs a heart (Health). A Bananarang leaves one dizzy for a moment (attribute StunUntil, server time): touch it then
-- and it pops. Wind-up teeth do not just run at you: near enough, they stop, wind up, and throw themselves (Config.Combat.Teeth).
-- Attributes: Kind ("Teeth" | "Acorn" | "Crab" | "Blob"), Range (how far from home it goes), Guard (bunch key: pop every baddie with that
-- key and the bunch wakes up). The map builds the body from named sub-models; this moves them.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Scripts = script.Parent.Parent
local Juice = require(Scripts:WaitForChild("Juice")) :: any
local Sfx = require(Scripts:WaitForChild("Sfx")) :: any
local Lock = require(Scripts:WaitForChild("BananaLock")) :: any
local Card = require(Scripts:WaitForChild("PuzzleCard")) :: any
local Health = require(Scripts:WaitForChild("Health")) :: any
local COMBAT = (require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")) :: any).Combat
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("GoldenEvent") :: RemoteEvent
local me = Players.LocalPlayer
local UP = Vector3.yAxis
local SEE, LOSE = 27, 44
local KIND: { [string]: any } = { Teeth = { speed = 17, h = 4.4, r = 2.6 }, Acorn = { speed = 15, h = 5, r = 2.4 }, Crab = { speed = 19, h = 3.6, r = 3.4 }, Blob = { speed = 13, h = 4.8, r = 2.4 } }

local ray = RaycastParams.new()
ray.FilterType, ray.RespectCanCollide = Enum.RaycastFilterType.Exclude, true
local groups: { [string]: { list: { any }, banana: BasePart?, solved: boolean } } = {}
local chain = 0
local lungeTurn = 0 -- os.clock: one of them throws itself at you at a time, the rest wait their turn (three at once emptied your hearts in four seconds)

local function flat(v: Vector3): Vector3 return Vector3.new(v.X, 0, v.Z) end
local function ground(s: any, p: Vector3): number?
	ray.FilterDescendantsInstances = { s.m, me.Character :: any }
	local hit = workspace:Raycast(p + UP * 4, UP * -9, ray)
	return if hit and hit.Normal.Y > 0.6 then hit.Position.Y else nil
end
local function visible(s: any, on: boolean)
	for _, p in s.parts do p.LocalTransparencyModifier = if on then 0 else 1 end
end
local function wake(s: any)
	s.mode, s.t, s.pos, s.goal, s.squash = "wander", 0, s.home, s.home, 0
	visible(s, true)
end

local shards: { any } = {}
local function pop(s: any, F: any)
	s.mode, s.t = "flat", 0
	Sfx.cueAt("pot", s.pos)
	Sfx.cue("mushroom", 1.1 + math.min(chain, 6) * 0.08)
	Juice.bump(0.4)
	Juice.burst("banana", s.pos + UP * 2)
	remote:FireServer("stomp")
	Health.drop(s.pos + UP * 2)
	local src = ReplicatedStorage.Assets:FindFirstChild("LooseBanana")
	for i = 1, if src then 3 else 0 do
		local b = src:Clone()
		for _, d in b:GetDescendants() do if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false end end
		b.Parent = workspace
		table.insert(shards, { m = b, p = s.pos + UP * 2, v = Vector3.new(math.cos(i * 2.1) * 13, 26 + i * 3, math.sin(i * 2.1) * 13), t = 0 })
	end
	local g = s.guard and groups[s.guard]
	if g and not g.solved then
		local left = 0
		for _, x in g.list do if x.mode ~= "flat" and x.mode ~= "gone" then left += 1 end end
		if left == 0 then
			g.solved = true
			Card.hide(g, 1)
			Lock.free(g.banana, "THAT SHOWED THEM!")
		end
	end
end

RunService.PreRender:Connect(function(dt: number)
	for i = #shards, 1, -1 do
		local b = shards[i]
		b.t += dt
		local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		b.v -= UP * 80 * dt
		b.p += b.v * dt
		if b.t > 0.35 and root then b.p = b.p:Lerp(root.Position, 1 - math.exp(-(b.t - 0.35) * 22 * dt)) end
		if b.t > 1.1 or root and b.t > 0.4 and (b.p - root.Position).Magnitude < 2 then
			b.m:Destroy()
			Sfx.cue("mini", 1 + i * 0.1, 0.7)
			table.remove(shards, i)
		else
			b.m:PivotTo(CFrame.new(b.p) * CFrame.Angles(0, b.t * 9, b.t * 5))
		end
	end
end)

local function pose(s: any, now: number, moving: number)
	local cf = CFrame.new(s.pos) * CFrame.Angles(0, s.yaw, 0)
	local w = now * 13 + s.seed
	local angry = s.mode == "chase" or s.mode == "windup" or s.mode == "lunge"
	local wound = if s.mode == "windup" then math.clamp(s.t / COMBAT.Teeth.Windup, 0, 1) else 0 -- the tell: the jaw gapes and the key screams round
	for name, p in s.sub do
		local c = p.rel
		if s.kind == "Teeth" then
			c = CFrame.new(0, math.abs(math.sin(w * 0.7)) * 0.75 * moving + s.hop, 0) * c
			if name == "Top" then c *= CFrame.Angles(math.rad((if angry then 12 + 12 * math.sin(now * 26) else 5 + 4 * math.sin(now * 5)) + 34 * wound), 0, 0) elseif name == "Key" then c *= CFrame.Angles(now * (if wound > 0 then 34 elseif angry then 12 else 3), 0, 0) end
		elseif s.kind == "Acorn" then
			if name == "Body" then c = CFrame.new(0, 0.16 * math.abs(math.sin(w)) * moving + s.hop, 0) * c * CFrame.Angles(-0.12 * moving, 0, 0.15 * math.sin(w) * moving)
			else c = CFrame.new(0, math.max(0, math.sin(w + p.side * 1.57)) * 0.7 * moving + s.hop, math.cos(w + p.side * 1.57) * 0.7 * moving) * c end
		elseif s.kind == "Crab" then
			c = CFrame.new(0, 0.12 * math.sin(w * 2) * moving + s.hop, 0) * c
			if string.sub(name, 1, 4) == "Claw" then c *= CFrame.Angles(math.rad(if angry then 22 * math.sin(now * 15 + p.side) else 6 * math.sin(now * 2)), 0, 0)
			elseif string.sub(name, 1, 3) == "Leg" then c *= CFrame.Angles(0, math.sin(w * 2 + p.side * 2) * 0.35 * moving, 0) end
		else
			c = CFrame.new(0, math.abs(math.sin(w * 0.5)) * 1.3 * moving + s.hop, 0) * c
		end
		p.m:PivotTo(cf * c)
	end
end

return {
	tags = { "Baddie" },
	attach = function(m: Instance, _tag: string, _F: any): any
		local s: any = { m = m, kind = m:GetAttribute("Kind"), range = m:GetAttribute("Range") or 18, guard = m:GetAttribute("Guard"), home = (m :: Model):GetPivot().Position, sub = {}, parts = {}, size = {}, yaw = math.random() * 6, seed = math.random() * 6, hop = 0 }
		s.K = assert(KIND[s.kind], "unknown baddie")
		local base = (m :: Model):GetPivot()
		for _, c in m:GetChildren() do
			if c:IsA("Model") then s.sub[c.Name] = { m = c, rel = base:ToObjectSpace(c:GetPivot()), side = c:GetAttribute("Side") or 0 } end
		end
		for _, d in m:GetDescendants() do if d:IsA("BasePart") then table.insert(s.parts, d) s.size[d] = d.Size end end
		wake(s)
		if s.guard then
			local g = groups[s.guard]
			if not g or not g.list[1].m.Parent then
				g = { list = {}, banana = Lock.find(m, s.guard), solved = false }
				groups[s.guard] = g
				task.defer(Lock.set, g.banana, true)
			end
			table.insert(g.list, s)
		end
		local function reset()
			for d, z in s.size do d.Size = z end
			wake(s)
			local g = s.guard and groups[s.guard]
			if g then g.solved = false Lock.set(g.banana, true) end
		end
		me:GetAttributeChangedSignal("InCourse"):Connect(reset)
		Juice.ResetFired.Event:Connect(reset)
		return s
	end,
	step = function(s: any, now: number, dt: number, F: any)
		local root: BasePart? = F.root
		if F.floor then chain = 0 end
		s.t += dt
		if s.mode == "gone" then
			if not s.guard and s.t > 14 and root and (root.Position - s.home).Magnitude > 34 then
				wake(s)
				F.puff(s.home + UP * 2, nil, 10)
			end
			return
		elseif s.mode == "flat" then
			local k = math.clamp(s.t / 0.07, 0, 1)
			for d, z in s.size do d.Size = Vector3.new(z.X * (1 + 0.25 * k), z.Y * (1 - 0.75 * k), z.Z * (1 + 0.25 * k)) end
			if s.t > 0.26 then
				visible(s, false)
				for d, z in s.size do d.Size = z end
				F.puff(s.pos + UP, Color3.fromHex("FFF4E0"), 16)
				s.mode, s.t = "gone", 0
			end
			return
		end
		if not root then return end
		local to = root.Position - s.pos
		local far = math.max(flat(to).Magnitude, math.abs(to.Y) * 1.6) -- high over their heads is far away too
		if far > 150 then
			local gang = s.guard and groups[s.guard]
			if gang and Card.owner() == gang then Card.hide(gang) end
			return
		end
		local low = Juice.isCrouching()
		local ride = me:GetAttribute("Ride")
		local busy = ride ~= nil and ride ~= "Dive" and ride ~= "Gravity" or Juice.getExternalCamera() == "StageIntro"
		-- what it is up to
		local speed, goal = 0, s.goal
		s.hop = 0
		local stunned = now < ((s.m:GetAttribute("StunUntil") :: number?) or 0)
		local T = COMBAT.Teeth
		if s.mode == "alert" or s.mode == "chase" or s.mode == "windup" or s.mode == "lunge" then Health.notice() end
		if stunned then -- seeing stars: it turns on the spot and anything you do to it pops it
			if s.mode ~= "wander" then s.mode, s.t = "chase", 0 end
			s.yaw += dt * 11
			s.hop = 0.25 * math.abs(math.sin(now * 9))
			goal = s.pos
		elseif s.mode == "windup" then
			goal = root.Position
			s.hop = 0.18 * math.sin(now * 60) -- shaking with it
			if s.t > T.Windup then
				local d = flat(to)
				s.mode, s.t, s.dir = "lunge", 0, if d.Magnitude > 0.2 then d.Unit else Vector3.zAxis
				Sfx.cueAt("chomp", s.pos, 1.2)
			end
		elseif s.mode == "lunge" then
			speed, goal = s.K.speed * T.LungeSpeed, s.pos + s.dir * 30 -- where you WERE: step aside and it goes past
			if s.t > T.Lunge then s.mode, s.t = "rest", 0 end
		elseif s.mode == "rest" then -- out of spring for a moment: the time to get it
			goal = s.pos
			if s.t > T.Rest then s.mode, s.t = "chase", 0 end
		elseif s.mode == "wander" then
			speed = 5
			if flat(goal - s.pos).Magnitude < 1.5 then
				speed = 0
				if s.t > 1.6 + s.seed * 0.3 then
					local a = math.random() * math.pi * 2
					s.goal, s.t = s.home + Vector3.new(math.cos(a), 0, math.sin(a)) * s.range * 0.55 * math.random(), 0
				end
			end
			if far < SEE and math.abs(to.Y) < 11 and not busy then
				s.mode, s.t = "alert", 0
				Sfx.cueAt("key", s.pos, 1.3)
				F.sound("blip", s.pos, 2.4, 0.8)
			end
		elseif s.mode == "alert" then
			s.hop = 2.6 * math.max(0, math.sin(s.t / 0.42 * math.pi))
			goal = root.Position
			if s.t > 0.5 then s.mode, s.t = "chase", 0 end
		elseif s.mode == "chase" then
			speed, goal = s.K.speed, root.Position
			if far > LOSE or flat(s.pos - s.home).Magnitude > s.range + 8 or busy then s.mode, s.goal, s.t = "wander", s.home, 0
			elseif s.kind == "Teeth" and far < T.LungeAt and s.t > 0.6 and math.abs(to.Y) < 6 and os.clock() > lungeTurn then
				lungeTurn = os.clock() + T.Windup + T.Lunge + T.Wait
				s.mode, s.t = "windup", 0
				Sfx.cueAt("key", s.pos, 1.9)
			end
		elseif s.mode == "laugh" then
			s.hop = math.abs(math.sin(s.t * 12)) * 0.9
			goal = root.Position
			if s.t > 0.9 then s.mode, s.t = "chase", 0 end
		end
		-- walk: stays on its own floor, stops at edges
		local d = flat(goal - s.pos)
		local moving = 0
		if d.Magnitude > 0.6 then
			local face = math.atan2(-d.X, -d.Z)
			s.yaw += ((face - s.yaw + math.pi) % (2 * math.pi) - math.pi) * (1 - math.exp(-9 * dt))
			if speed > 0 then
				local next_ = s.pos + d.Unit * math.min(speed * dt, d.Magnitude)
				local y = ground(s, next_ + d.Unit * s.K.r * 0.6)
				if y and math.abs(y - s.pos.Y) < 2.5 then
					s.pos = Vector3.new(next_.X, s.pos.Y + (y - s.pos.Y) * (1 - math.exp(-16 * dt)), next_.Z)
					moving = math.clamp(speed / 12, 0, 1)
				elseif s.mode == "wander" then
					s.goal = s.home
				end
			end
		end
		pose(s, now, moving)
		-- the meeting. Measured along the floor: `far` counts height 1.6 times over, and a standing body's middle is 3 up, so teeth, acorns and
		-- blobs (reach 4.1 and less) could never touch anybody who was not sliding. No bump, no stomp: "he doesn't even damage you".
		local near = flat(to).Magnitude
		if not busy and os.clock() < ((me:GetAttribute("SpinUntil") :: number?) or 0) and near < s.K.r + COMBAT.SpinReach and to.Y > -3 and to.Y < s.K.h + 5 then
			Juice.addMove("spin")
			pop(s, F)
			return
		end
		if not busy and near < s.K.r + 1.5 and to.Y > -2 and to.Y < s.K.h + 3.6 and s.mode ~= "alert" or (s.mode == "alert" and near < s.K.r + 1 and to.Y < s.K.h + 3.6 and to.Y > 0) then
			local v = root.AssemblyLinearVelocity
			local feet = to.Y - (if low then 1.6 else 3)
			local above = math.min(v.Y, F.fallVy) < -5 and feet > s.K.h * 0.3 and not F.floor
			if above or low and flat(v).Magnitude > 8 or F.shared.dashing or stunned then
				if above then
					chain += 1
					F.launch(flat(v) + UP * 36)
					if chain > 1 then F.callout(("POP x%d!"):format(chain), Color3.fromHex("FFD43F")) end
				end
				Juice.addMove("stomp")
				pop(s, F)
			elseif now > (F.shared.bonkUntil or 0) then
				F.shared.bonkUntil = now + 1.1
				Health.hurt()
				local away = if far > 0.2 then flat(to).Unit else Vector3.xAxis
				F.launch(away * 30 + UP * 20)
				Juice.bump(0.6)
				Sfx.cue("chomp")
				s.mode, s.t = "laugh", 0
				me:SetAttribute("Pose", "bonk")
				task.delay(0.45, function() if me:GetAttribute("Pose") == "bonk" then me:SetAttribute("Pose", nil) end end)
			end
		end
		-- the card for a guarded bunch (the first of the gang speaks for all)
		local g = s.guard and groups[s.guard]
		if g and g.list[1] == s or g and g.list[1].mode == "gone" and g.list[2] == s or g and g.list[1].mode == "gone" and g.list[2] and g.list[2].mode == "gone" and g.list[3] == s then
			if far < 40 and not g.solved and not (g.banana and g.banana:GetAttribute("Ghost")) then
				local slots = {}
				local n = 0
				for _, x in g.list do if x.mode == "flat" or x.mode == "gone" then n += 1 end end
				for i = 1, #g.list do slots[i] = { text = "💥", on = i <= n } end
				Card.show(g, "POP THEM ALL", slots)
			elseif Card.owner() == g and not g.solved then
				Card.hide(g)
			end
		end
	end,
}
