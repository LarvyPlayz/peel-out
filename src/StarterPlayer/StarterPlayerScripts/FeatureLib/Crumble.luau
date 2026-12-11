--!strict
-- Crumble Plank (tag "Crumble"): land on it -> it shakes for ShakeTime (the tell) -> drops away (no collision) -> respawns after
-- RespawnTime. Per player. Collapsing bridge: planks with the same attribute ChainId fall in Index order, ChainGap apart,
-- as soon as the rider lands on any of them (a chase: keep running).
local chains: { [string]: { any } } = {}

local function trigger(s: any, now: number, F: any)
	local id = s.m:GetAttribute("ChainId")
	if typeof(id) == "string" and chains[id] then
		for _, o in chains[id] do
			if not o.t0 then
				o.t0 = now
				o.delay = ((tonumber(o.m:GetAttribute("Index")) or 1) - 1) * F.C.Crumble.ChainGap
			end
		end
	else
		s.t0, s.delay = now, 0
	end
end

return {
	tags = { "Crumble" },
	attach = function(m: Instance, _tag: string, _F: any): any
		assert(m:IsA("Model"), "Crumble must be a Model")
		local s = { m = m, base = m:GetPivot(), t0 = nil :: number?, delay = 0, phase = 0 }
		local id = m:GetAttribute("ChainId")
		if typeof(id) == "string" then
			chains[id] = chains[id] or {}
			table.insert(chains[id], s)
		end
		return s
	end,
	step = function(s: any, now: number, _dt: number, F: any)
		local C = F.C.Crumble
		if not s.t0 then
			if F.standingOn(s.m) then
				trigger(s, now, F)
			end
			return
		end
		local t = now - s.t0 - s.delay
		if t < 0 then
			return
		elseif t < C.ShakeTime then
			if s.phase == 0 then
				s.phase = 1
				F.sound("step", s.base.Position, 0.45, 0.8)
				F.puff(s.base.Position, Color3.fromHex("E3C9A2"), 6)
			end
			local a = C.ShakeAmp * (0.5 + t / C.ShakeTime)
			F.move(s.m, s.base * CFrame.new((math.random() - 0.5) * a, 0, (math.random() - 0.5) * a) * CFrame.Angles(0, 0, (math.random() - 0.5) * a * 0.1))
		elseif t < C.ShakeTime + C.FallTime then
			if s.phase == 1 then
				s.phase = 2
				F.solid(s.m, false)
				F.sound("land", s.base.Position, 0.6, 0.7)
				F.puff(s.base.Position, Color3.fromHex("E3C9A2"), 14)
			end
			local k = (t - C.ShakeTime) / C.FallTime
			F.move(s.m, s.base * CFrame.new(0, -C.FallDepth * k * k, 0) * CFrame.Angles(k * 0.5, 0, k * 0.3))
			F.fade(s.m, k)
		elseif t >= C.ShakeTime + C.RespawnTime then
			F.move(s.m, s.base)
			F.fade(s.m, 0)
			F.solid(s.m, true)
			s.t0, s.phase = nil, 0
		elseif s.phase == 2 then
			s.phase = 3
			F.fade(s.m, 1)
		end
	end,
}
