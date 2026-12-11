--!strict
-- Flip Panel (tag "Flip"): turns over 180 deg about its long axis (the Model pivot's X) every Period s on a shared clock
-- (attribute Offset staggers). It wobbles and ticks for Tell s first; while it turns you fall through (no collision), then it is
-- solid again with its other face up (coral underside = the side that flips).
return {
	tags = { "Flip" },
	attach = function(m: Instance, _tag: string, _F: any): any
		assert(m:IsA("Model"), "Flip must be a Model")
		return { m = m, base = m:GetPivot(), offset = tonumber(m:GetAttribute("Offset")) or 0, solid = true, ticked = -1 }
	end,
	step = function(s: any, now: number, _dt: number, F: any)
		local P = F.C.Flip
		local t = now + s.offset
		local n = math.floor(t / P.Period)
		local into = t - n * P.Period
		local angle = n * math.pi
		local solid = true
		if into > P.Period - P.Turn then
			local k = (into - (P.Period - P.Turn)) / P.Turn
			angle += math.pi * (k * k * (3 - 2 * k))
			solid = false
		elseif into > P.Period - P.Turn - P.Tell then
			angle += math.sin(into * 40) * 0.06
			if s.ticked ~= n then
				s.ticked = n
				if F.root and (F.root.Position - s.base.Position).Magnitude < 60 then
					F.sound("blip", s.base.Position, 0.9, 0.3)
				end
			end
		end
		if solid ~= s.solid then
			s.solid = solid
			F.solid(s.m, solid)
		end
		F.move(s.m, s.base * CFrame.Angles(angle, 0, 0), solid)
	end,
}
