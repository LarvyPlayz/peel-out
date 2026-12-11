--!strict
-- Tilt Raft / Seesaw (tag "Tilt"): tips toward the rider's weight about the Model pivot's Z axis (the hinge), so the side you
-- stand on goes down (Config.Features.Tilt: DegPerStud off the hinge, MaxDeg, eased with Spring). Fast lines run along the
-- high edge / the hinge. Per player: only your own weight tips your copy.
return {
	tags = { "Tilt" },
	attach = function(m: Instance, _tag: string, _F: any): any
		assert(m:IsA("Model"), "Tilt must be a Model")
		return { m = m, base = m:GetPivot(), deg = 0 }
	end,
	step = function(s: any, _now: number, dt: number, F: any)
		local target = 0
		if F.root and F.standingOn(s.m) then
			target = -F.Math.tilt(s.base:PointToObjectSpace(F.root.Position).X)
			if not s.on then
				s.on = true
				F.sound("getUp", F.root.Position, 0.7, 0.4)
			end
		else
			s.on = false
		end
		local deg = s.deg + (target - s.deg) * (1 - math.exp(-F.C.Tilt.Spring * dt))
		if math.abs(deg - s.deg) > 1e-3 then
			s.deg = deg
			F.move(s.m, s.base * CFrame.Angles(0, 0, math.rad(deg)), true)
		end
	end,
}
