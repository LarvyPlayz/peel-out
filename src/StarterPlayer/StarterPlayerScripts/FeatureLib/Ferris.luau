--!strict
-- Ferris Wheel (tag "Ferris"): gondolas (child Models "Gondola1..n", each with a Body floor) ride a circle of Radius round the
-- Model pivot in its X-Y plane, one turn per Period s (server time), floors staying level; riders are carried. The "Spokes" model
-- turns with them.
return {
	tags = { "Ferris" },
	attach = function(m: Instance, _tag: string, F: any): any
		local gondolas = {}
		for _, c in m:GetChildren() do
			if c:IsA("Model") and string.sub(c.Name, 1, 7) == "Gondola" then
				table.insert(gondolas, c)
			end
		end
		table.sort(gondolas, function(a, b)
			return a.Name < b.Name
		end)
		local spokes = m:FindFirstChild("Spokes")
		return { m = m, hub = (m :: Model).WorldPivot, gondolas = gondolas, spokes = spokes, spokeBase = if spokes and spokes:IsA("Model") then spokes:GetPivot() else nil,
			radius = tonumber(m:GetAttribute("Radius")) or 14, period = tonumber(m:GetAttribute("Period")) or F.C.Ferris.Period }
	end,
	step = function(s: any, now: number, _dt: number, F: any)
		local a0 = 2 * math.pi * F.Math.cycle(now, s.period) / s.period
		local n = #s.gondolas
		for i, g in s.gondolas do
			local a = a0 + (i - 1) * 2 * math.pi / n
			local p = s.hub:PointToWorldSpace(Vector3.new(math.cos(a) * s.radius, math.sin(a) * s.radius, 0))
			F.move(g, CFrame.new(p) * s.hub.Rotation, true)
		end
		if s.spokeBase then
			s.spokes:PivotTo(s.spokeBase * CFrame.Angles(0, 0, a0))
		end
	end,
}
