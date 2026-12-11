--!strict
-- Spinning Log Roller (tag "Roller"): a log turning about the Model pivot's RightVector; its top surface pulls whoever stands
-- on it along the pivot's LookVector at SurfaceSpeed (attribute overrides Config): keep running against it. The "Spin" model
-- (stripes) turns to show the direction.
return {
	tags = { "Roller" },
	attach = function(m: Instance, _tag: string, F: any): any
		local spin = m:FindFirstChild("Spin")
		local radius = tonumber(m:GetAttribute("Radius")) or 3
		return { m = m, spin = spin, spinBase = if spin and spin:IsA("Model") then spin:GetPivot() else nil,
			speed = tonumber(m:GetAttribute("SurfaceSpeed")) or F.C.Roller.SurfaceSpeed, radius = radius }
	end,
	step = function(s: any, now: number, dt: number, F: any)
		if s.spinBase then
			s.spin:PivotTo(s.spinBase * CFrame.Angles(-(now * s.speed / s.radius) % (2 * math.pi), 0, 0))
		end
		if F.standingOn(s.m) then
			local look = s.m:GetPivot().LookVector
			F.shift(Vector3.new(look.X, 0, look.Z).Unit * s.speed * dt)
		end
	end,
}
