--!strict
-- The thing under the bed (tag "BigChatter"): wind-up teeth the size of a car, and the first real fight. It sleeps until you come close. Then it
-- walks at you, stops, winds up (the jaw gapes, the key screams) and throws itself at where you were. It cannot stop: if it misses, its teeth go into
-- the floorboards and it is stuck, key whirring. That is when you spin its key. Config.Combat.Chatter.Hits of those and it is done; every
-- one makes it quicker. Lose all your hearts, or run away, and it goes back to sleep with all of its own.
-- It has the Bananarang. Children: "Low", "Top" (pivot = hinge), "Eyes" (same pivot), "Key" (turns round its x). Attributes: Banana, Radius.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Scripts = script.Parent.Parent
local Juice = require(Scripts:WaitForChild("Juice")) :: any
local Sfx = require(Scripts:WaitForChild("Sfx")) :: any
local Lock = require(Scripts:WaitForChild("BananaLock")) :: any
local Card = require(Scripts:WaitForChild("PuzzleCard")) :: any
local Cutaway = require(Scripts:WaitForChild("Cutaway")) :: any
local Health = require(Scripts:WaitForChild("Health")) :: any
local COMBAT = (require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")) :: any).Combat
local Charms = require(ReplicatedStorage.Shared:WaitForChild("Charms"))
local C = COMBAT.Chatter
local me = Players.LocalPlayer
local UP = Vector3.yAxis
local BODY, HIGH = 7, 15 -- studs: how far its sides are from its middle, how tall

local function flat(v: Vector3): Vector3 return Vector3.new(v.X, 0, v.Z) end
local function sleep(s: any)
	s.mode, s.t, s.pos, s.hits, s.hop, s.jaw, s.tip, s.keepAlive = "sleep", 0, s.home, 0, 0, 0, 0, false
	s.yaw = s.yaw0
	Card.hide(s)
	if s.fighting then
		s.fighting = false
		me:SetAttribute("BossFight", nil)
	end
end
local function show(s: any, on: boolean)
	for _, p in s.parts do p.LocalTransparencyModifier = if on then 0 else 1 end
end

return {
	tags = { "BigChatter" },
	attach = function(m: Instance, _tag: string, _F: any): any
		local base = (m :: Model):GetPivot()
		local look = base.LookVector
		local s: any = { m = m, home = base.Position, yaw0 = math.atan2(-look.X, -look.Z), radius = m:GetAttribute("Radius") or 30, sub = {}, parts = {}, banana = Lock.find(m, m:GetAttribute("Banana") :: any), met = false, gone = false, turn = 0 }
		for _, n in { "Low", "Top", "Eyes", "Key" } do
			local p = m:WaitForChild(n, 10) :: Model
			s.sub[n] = { m = p, rel = base:ToObjectSpace(p:GetPivot()) }
		end
		for _, d in m:GetDescendants() do if d:IsA("BasePart") then table.insert(s.parts, d) end end
		local function reset()
			sleep(s)
			s.gone = false
			show(s, true)
			Lock.set(s.banana, true)
		end
		task.defer(reset)
		me:GetAttributeChangedSignal("InCourse"):Connect(reset)
		Juice.ResetFired.Event:Connect(reset)
		return s
	end,
	step = function(s: any, now: number, dt: number, F: any)
		local done = s.banana and s.banana:GetAttribute("Ghost") -- you have what it had: it has moved out
		if s.gone or done then
			if done and not s.gone then
				sleep(s)
				s.gone = true
				show(s, false)
			end
			return
		end
		local root: BasePart? = F.root
		if not root then return end
		s.t += dt
		local to = root.Position - s.pos
		local far = flat(to).Magnitude
		local quick = 1 + C.Faster * s.hits
		local toy = me:GetAttribute("Racing") or me:GetAttribute("Ride") ~= nil
		if s.mode ~= "sleep" and s.mode ~= "dying" and ((root.Position - s.home).Magnitude > 95 or toy) then sleep(s) end
		local speed, goal, keyRate, jaw, tip = 0, nil :: Vector3?, 1, 0, 0
		s.hop = 0
		if s.mode == "sleep" then
			jaw = 5 + 5 * math.sin(now * 1.6) -- it snores
			keyRate = 0.5
			if far < C.Wake and to.Y < 20 and to.Y > -4 and not toy and not Cutaway.busy() then
				s.mode, s.t, s.keepAlive = "wake", 0, true
				s.fighting = true
				me:SetAttribute("BossFight", true)
				if not s.met then
					s.met = true
					s.film = true
					task.spawn(function()
						Cutaway.look(s.home + UP * 11, { dist = 66, view = flat(to).Unit + UP * 0.1, without = { s.m }, kind = "bed", color = Color3.fromHex("FF5A6E") }, "BIG CHATTER", function()
							s.mode, s.t = "roar", 0
							Sfx.cue("chomp", 0.6)
							Sfx.cue("rattle", 0.7)
							Juice.bump(1)
						end)
						s.film = false
						if s.mode == "roar" then s.mode, s.t = "walk", 0 end
					end)
				else
					s.mode = "roar"
				end
			end
		elseif s.mode == "wake" then
			jaw = 6
		elseif s.mode == "roar" then
			jaw, keyRate = 26 + 8 * math.sin(now * 30), 14
			s.hop = math.abs(math.sin(s.t * 9)) * 1.6
			goal = root.Position
			if s.t > 0.9 and not s.film then s.mode, s.t = "walk", 0 end
		elseif s.mode == "walk" then
			speed, goal, keyRate = C.Speed * quick, root.Position, 5
			jaw = 12 + 12 * math.sin(now * 13)
			s.hop = math.abs(math.sin(now * 7)) * 1.3
			if math.sin(now * 7) * (s.foot or 1) < 0 then -- every step is felt
				s.foot = -(s.foot or 1)
				Sfx.cueAt("bricks", s.pos, 0.35)
				if far < 40 then Juice.bump(0.12) end
			end
			if s.t > 0.9 / quick and far < 24 and math.abs(to.Y) < 14 then
				s.mode, s.t = "windup", 0
				Sfx.cue("key", 0.8)
			end
		elseif s.mode == "windup" then
			local u = math.min(1, s.t / (C.Windup / quick))
			goal = root.Position
			jaw, keyRate, tip = 52 * u, 10 + 34 * u, -14 * u
			s.hop = 0.35 * math.sin(now * 60) * u
			if u >= 1 then
				s.mode, s.t, s.dir = "lunge", 0, if far > 0.2 then flat(to).Unit else Vector3.zAxis
				Sfx.cue("whoosh", 0.7)
			end
		elseif s.mode == "lunge" then
			jaw, keyRate, tip = 56, 40, 6
			s.hop = 3.4 * math.sin(math.min(1, s.t / C.Lunge) * math.pi)
			local next_ = s.pos + s.dir * C.LungeSpeed * quick * dt
			if (flat(next_ - s.home)).Magnitude < s.radius then s.pos = Vector3.new(next_.X, s.pos.Y, next_.Z) end
			if s.t > C.Lunge then -- missed: nose first into the floor
				s.mode, s.t = "stuck", 0
				Sfx.cue("chomp", 0.7)
				Sfx.cueAt("smash", s.pos, 1)
				Juice.bump(0.9)
				F.puff(s.pos + s.dir * 6 + UP, Color3.fromHex("D9B27A"), 34)
				F.callout("STUCK! SPIN ITS KEY", Color3.fromHex("FFD43F"))
			end
		elseif s.mode == "stuck" then
			jaw, tip = 0, 24 + 3 * math.sin(now * 22)
			keyRate = 16
			if s.t > C.Stuck then
				s.mode, s.t = "walk", 0
				Sfx.cueAt("boing", s.pos, 1)
			end
		elseif s.mode == "ouch" then
			jaw, keyRate = 30, -30
			s.hop = 5 * math.sin(math.min(1, s.t / 0.7) * math.pi)
			if s.t > 0.8 then s.mode, s.t = "roar", 0 end
		elseif s.mode == "dying" then -- it runs down
			local u = math.min(1, s.t / 1.6)
			jaw, keyRate, tip = 60 * math.abs(math.sin(s.t * 14)) * (1 - u), 60 * (1 - u), 10 * math.sin(s.t * 18) * (1 - u)
			s.hop = math.abs(math.sin(s.t * 12)) * 2 * (1 - u)
			if u >= 1 then
				s.gone = true
				F.puff(s.pos + UP * 6, Color3.fromHex("FFE27A"), 60)
				Sfx.cue("burst")
				Juice.burst("banana", s.pos + UP * 7)
				Juice.bump(1.2)
				show(s, false)
				local b = s.banana
				sleep(s)
				Lock.free(b, "IT WAS GUARDING SOMETHING!")
				return
			end
		end
		if goal then
			local d = flat(goal - s.pos)
			if d.Magnitude > 0.5 then
				local face = math.atan2(-d.X, -d.Z)
				s.yaw += ((face - s.yaw + math.pi) % (2 * math.pi) - math.pi) * (1 - math.exp(-5 * quick * dt))
				if speed > 0 and d.Magnitude > BODY - 1 then
					local next_ = s.pos + d.Unit * speed * dt
					if flat(next_ - s.home).Magnitude < s.radius then s.pos = Vector3.new(next_.X, s.pos.Y, next_.Z) end
				end
			end
		end
		-- draw it
		s.jaw += (jaw - s.jaw) * (1 - math.exp(-22 * dt))
		s.tip += (tip - s.tip) * (1 - math.exp(-16 * dt))
		s.turn += keyRate * dt
		local cf = CFrame.new(s.pos + UP * s.hop) * CFrame.Angles(0, s.yaw, 0) * CFrame.Angles(math.rad(-s.tip), 0, 0)
		for n, p in s.sub do
			local c = p.rel
			if n == "Top" or n == "Eyes" then c *= CFrame.Angles(math.rad(s.jaw), 0, 0) elseif n == "Key" then c *= CFrame.Angles(s.turn, 0, 0) end
			p.m:PivotTo(cf * c)
		end
		if not s.fighting or s.film then return end
		Health.notice()
		local slots = {}
		for i = 1, C.Hits do slots[i] = { text = "🦷", on = i <= s.hits } end
		Card.show(s, if s.mode == "stuck" then "SPIN ITS KEY!" else "BIG CHATTER", slots, if s.mode == "stuck" then 1 - s.t / C.Stuck else nil)
		-- your turn
		if s.mode == "stuck" and os.clock() < ((me:GetAttribute("SpinUntil") :: number?) or 0) and far < BODY + COMBAT.SpinReach * (if Charms.has("LongTail") then Charms.num("LongTail") else 1) and to.Y < HIGH + 4 then
			s.hits += 1
			Juice.addMove("spin")
			Juice.bump(1)
			Juice.burst("banana", s.pos + UP * 8)
			Sfx.cue("smash", 0.8 + s.hits * 0.12)
			if s.hits >= C.Hits then
				s.mode, s.t = "dying", 0
				F.callout("IT IS RUNNING DOWN!", Color3.fromHex("FFD43F"))
			else
				s.mode, s.t = "ouch", 0
				F.callout(if s.hits == C.Hits - 1 then "ONE MORE!" else "GOT IT!", Color3.fromHex("FFD43F"))
			end
			return
		end
		-- its turn
		local bites = s.mode == "walk" or s.mode == "lunge" or s.mode == "windup" or s.mode == "roar"
		if bites and far < BODY + 0.8 and to.Y > -2 and to.Y < HIGH and now > (F.shared.bonkUntil or 0) then
			F.shared.bonkUntil = now + 1.2
			Health.hurt()
			F.launch((if far > 0.2 then flat(to).Unit else Vector3.xAxis) * 44 + UP * 26)
			Juice.bump(0.9)
			Sfx.cue("chomp", 0.8)
			me:SetAttribute("Pose", "bonk")
			task.delay(0.5, function() if me:GetAttribute("Pose") == "bonk" then me:SetAttribute("Pose", nil) end end)
		end
	end,
}
