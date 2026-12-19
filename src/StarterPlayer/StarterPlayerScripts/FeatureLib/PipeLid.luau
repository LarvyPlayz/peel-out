--!strict
-- The lid on a pipe that only lets you out (tag "PipeLid", pivot = its hinge, opens about the pivot's X axis). Shut, it says so by being
-- shut; when the pipe spits you out it flies open and clangs down behind you. F.shared.openLid(mouth) opens the one over that mouth.
local lids: { any } = {}
local OPEN, UP, DOWN = math.rad(112), 0.07, 0.55

return {
	tags = { "PipeLid" },
	attach = function(m: Instance, _tag: string, F: any): any
		local s = { m = m, base = (m :: Model):GetPivot(), t = math.huge, solid = {}, seed = math.random() * 6, keepAlive = true }
		for _, d in m:GetDescendants() do if d:IsA("BasePart") and d.CanCollide then table.insert(s.solid, d) end end
		table.insert(lids, s)
		F.shared.openLid = function(mouth: Vector3)
			local best, bd = nil, 14
			for _, l in lids do
				local d = (l.base.Position - mouth).Magnitude
				if l.m.Parent and d < bd then best, bd = l, d end
			end
			if best then
				best.t = 0
				for _, p in best.solid do p.CanCollide = false end
				F.sound("getUp", mouth, 1.5, 0.8)
			end
		end
		return s
	end,
	step = function(s: any, now: number, dt: number, F: any)
		if s.t == math.huge then -- shut, but something in there wants out
			local w = (now * 0.5 + s.seed) % 3
			if w < 0.3 then s.m:PivotTo(s.base * CFrame.Angles(math.abs(math.sin(w / 0.3 * math.pi * 3)) * 0.05, 0, 0)) end
			return
		end
		s.t += dt
		local k = if s.t < UP then s.t / UP elseif s.t < DOWN then 1 else 1 - ((s.t - DOWN) / 0.22) ^ 2
		if k <= 0 then
			k, s.t = 0, math.huge
			for _, p in s.solid do p.CanCollide = true end
			F.sound("land", s.base.Position, 0.8, 0.9)
			F.puff(s.base.Position, nil, 6)
		end
		s.m:PivotTo(s.base * CFrame.Angles(OPEN * k, 0, 0))
	end,
}
