--!strict
-- The native RopeConstraint attaches to Ring. Pivoting the rig moves its attachment too.
return {
	tags = { "MovingGrapple" },
	attach = function(m: Model, _tag: string, F: any): any
		local ring = m:FindFirstChild("Ring")
		if not ring or not ring:IsA("BasePart") then return nil end
		local c = F.C.MovingGrapple or {}
		local home = m:GetPivot()
		return { m = m, home = home, ring = ring, offset = m:GetAttribute("Offset") or 0,
			amplitude = math.rad(tonumber(m:GetAttribute("AmpDeg")) or c.AmpDeg or 38),
			period = math.max(0.5, tonumber(m:GetAttribute("Period")) or c.Period or 5),
			axis = if m:GetAttribute("Mode") == "pendulum" then Vector3.zAxis else Vector3.yAxis }
	end,
	step = function(s: any, now: number, _dt: number, F: any)
		local omega = 2 * math.pi / s.period
		local phase = F.Math.cycle(now, s.period, s.offset) * omega
		local cf = s.home * CFrame.fromAxisAngle(s.axis, math.sin(phase) * s.amplitude)
		s.m:PivotTo(cf)
		local spin = s.home:VectorToWorldSpace(s.axis) * (omega * math.cos(phase) * s.amplitude)
		s.ring:SetAttribute("SwingVel", spin:Cross(s.ring.Position - cf.Position))
	end,
}
