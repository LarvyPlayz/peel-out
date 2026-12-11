--!strict
-- Lift / Drifting Leaf / Airship Deck (tags "Lift", "Drift"): platforms that travel between their built pose and pose + Offset
-- (attribute Vector3) and back on a shared cycle (server time: Period s, smooth ease, Offset (s) staggers), carrying anyone
-- standing on them. Lift = vertical Offset with a pause at each end; Drift = any Offset, a leaf or an airship deck.
return {
	tags = { "Lift", "Drift" },
	attach = function(m: Instance, tag: string, F: any): any
		assert(m:IsA("Model"), tag .. " must be a Model")
		local off = m:GetAttribute("Offset")
		return { m = m, base = m:GetPivot(), off = if typeof(off) == "Vector3" then off else Vector3.new(0, 20, 0),
			period = tonumber(m:GetAttribute("Period")) or F.C.Mover.Period, phase = tonumber(m:GetAttribute("Phase")) or 0, pause = tag == "Lift" }
	end,
	step = function(s: any, now: number, _dt: number, F: any)
		local t = F.Math.cycle(now, s.period, s.phase) / s.period -- 0..1
		local k: number
		if s.pause then -- hold 20 % at each end
			local u = math.clamp((math.abs(t * 2 - 1) - 0.2) / 0.6, 0, 1) -- 1 at the ends of the cycle, 0 mid-way
			k = 1 - u
		else
			k = 0.5 - 0.5 * math.cos(t * 2 * math.pi)
		end
		k = k * k * (3 - 2 * k)
		F.move(s.m, s.base + s.off * k, true)
	end,
}
