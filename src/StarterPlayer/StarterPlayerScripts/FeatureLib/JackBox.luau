--!strict
-- Jack-in-the-box (tag "JackBox"): come near and his crank speeds up, the tune climbs, and out he comes. Stand at the box then and he has you
-- (a heart). But while he is out, swaying, his head is the best spring in the house: land on it. Numbers: Config.Combat.Jack.
-- Children: "Box" (solid), "Lid" (pivot = hinge), "Crank" (turns round its x), "Spring" (pivot = its foot), "Head" (pivot = its neck).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Scripts = script.Parent.Parent
local Juice = require(Scripts:WaitForChild("Juice")) :: any
local Sfx = require(Scripts:WaitForChild("Sfx")) :: any
local Health = require(Scripts:WaitForChild("Health")) :: any
local J = (require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")) :: any).Combat.Jack
local me = Players.LocalPlayer
local UP = Vector3.yAxis
local TALL, FLOOR = 5, 0.8 -- the spring's own length; where it stands in the box
local TUNE = { 1, 1.12, 1.26, 1.12, 1.33, 1.5, 1.33, 1.68 } -- not a real song. It sounds like one

return {
	tags = { "JackBox" },
	attach = function(m: Instance, _tag: string, _F: any): any
		local base = (m :: Model):GetPivot()
		local s: any = { m = m, base = base, mode = "shut", t = 0, out = 0, v = 0, turn = 0, note = 0, lid = 0, spring = {} }
		for _, n in { "Lid", "Crank", "Spring", "Head" } do
			local p = m:WaitForChild(n, 10) :: Model
			s[n] = { m = p, rel = base:ToObjectSpace(p:GetPivot()) }
		end
		for _, d in s.Spring.m:GetDescendants() do if d:IsA("BasePart") then s.spring[d] = { size = d.Size, rel = s.Spring.m:GetPivot():ToObjectSpace(d.CFrame) } end end
		return s
	end,
	step = function(s: any, now: number, dt: number, F: any)
		local root: BasePart? = F.root
		local d = if root then root.Position - s.base.Position else UP * 1e3
		local near = Vector3.new(d.X, 0, d.Z).Magnitude
		local ride = me:GetAttribute("Ride")
		s.t += dt
		local rate = 0.8
		if s.mode == "shut" then
			if near < J.Near and d.Y > -4 and d.Y < 14 and ride == nil and s.t > J.Rest then s.mode, s.t, s.note = "wind", 0, 0 end
		elseif s.mode == "wind" then -- the tell: you hear it coming
			local u = s.t / J.Wind
			rate = 4 + 22 * u
			if u * #TUNE > s.note then
				s.note += 1
				Sfx.cue("key", TUNE[math.min(s.note, #TUNE)] * 1.1, math.clamp(1.4 - near / 40, 0, 1))
			end
			Health.notice()
			if u >= 1 then
				s.mode, s.t, s.v = "out", 0, 60
				Sfx.cueAt("boing", s.base.Position, 1.2)
				Sfx.cueAt("claps", s.base.Position, 0.6)
				F.puff(s.base.Position + UP * 7, Color3.fromHex("FFE27A"), 22)
				if root and near < J.Bite and d.Y < 11 and d.Y > -3 and now > (F.shared.bonkUntil or 0) then
					F.shared.bonkUntil = now + 1.1
					Health.hurt()
					F.launch((if near > 0.2 then Vector3.new(d.X, 0, d.Z).Unit else s.base.LookVector) * 34 + UP * 24)
					Juice.bump(0.7)
				end
			end
		elseif s.mode == "out" then
			rate = 0
			if s.t > J.Out then
				s.mode, s.t = "in", 0
				Sfx.cueAt("close", s.base.Position, 1.1)
			end
		elseif s.mode == "in" and s.t > 0.5 then
			s.mode, s.t = "shut", 0
		end
		-- the spring: out fast, too far, and back; in with a pull
		local want = if s.mode == "out" then 1 else 0
		s.v += ((want - s.out) * (if want == 1 then 260 else 140) - s.v * (if want == 1 then 9 else 22)) * math.min(dt, 0.03)
		s.out = math.clamp(s.out + s.v * math.min(dt, 0.03), 0, 1.5)
		s.lid += ((if s.mode == "out" or s.out > 0.15 then 1 else 0) - s.lid) * (1 - math.exp(-26 * dt))
		s.turn += rate * dt
		local rattle = if s.mode == "wind" then 0.07 * math.sin(now * 55) * (s.t / J.Wind) else 0
		s.Lid.m:PivotTo(s.base * s.Lid.rel * CFrame.Angles(math.rad(122) * s.lid + math.abs(rattle), 0, 0))
		s.Crank.m:PivotTo(s.base * s.Crank.rel * CFrame.Angles(s.turn, 0, 0))
		local len = 0.6 + 9.2 * s.out
		local sway = CFrame.Angles(0.13 * math.sin(now * 3.1) * s.out, 0, 0.17 * math.sin(now * 2.3 + 1) * s.out)
		local foot = s.base * CFrame.new(0, FLOOR, 0) * sway
		local show = s.out > 0.04 or s.lid > 0.1
		for p, q in s.spring do
			p.Size = Vector3.new(q.size.X, q.size.Y * len / TALL, q.size.Z)
			p.CFrame = foot * (q.rel.Rotation + q.rel.Position * Vector3.new(1, len / TALL, 1))
			p.LocalTransparencyModifier = if show then 0 else 1
		end
		local head = foot * CFrame.new(0, len, 0) * sway
		if root and s.mode == "out" then -- he looks at you
			local q = head:PointToObjectSpace(root.Position)
			head *= CFrame.Angles(0, math.atan2(-q.X, -q.Z), 0)
		end
		s.Head.m:PivotTo(head)
		for _, p in s.Head.m:GetDescendants() do if p:IsA("BasePart") then p.LocalTransparencyModifier = if show then 0 else 1 end end
		-- his head is a trampoline
		if root and s.mode == "out" and s.t > 0.12 and ride == nil then
			local top = head.Position + UP * 3.4
			local e = root.Position - top
			local vy = math.min(root.AssemblyLinearVelocity.Y, F.fallVy)
			if vy < -4 and Vector3.new(e.X, 0, e.Z).Magnitude < 4.6 and e.Y > 0 and e.Y < 5.5 then
				local v = root.AssemblyLinearVelocity -- 122.14 = twice the gravity on the way up, as for every pad (tools/w3/W3)
				F.launch(Vector3.new(v.X, math.sqrt(122.14 * J.Rise), v.Z), "Trampoline")
				Juice.addMove("bounce")
				F.callout("OFF WITH HIS HEAD!", Color3.fromHex("FFD43F"))
				s.mode, s.t, s.v = "in", 0, -40
			end
		end
	end,
}
