--!strict
-- Sinking Lily Pad (tag "Sink"): sinks while you stand on it (Speed), drops you at Depth (no collision), rises back when left
-- (RiseSpeed). The water below is the catcher. Per player.
return {
	tags = { "Sink" },
	attach = function(m: Instance, _tag: string, _F: any): any
		assert(m:IsA("Model"), "Sink must be a Model")
		return { m = m, base = m:GetPivot(), depth = 0, on = false, solid = true }
	end,
	step = function(s: any, _now: number, dt: number, F: any)
		local S = F.C.Sink
		local on = s.solid and F.standingOn(s.m)
		if on and not s.on then
			F.sound("splash", s.base.Position, 1.3, 0.35)
			F.puff(s.base.Position, Color3.fromHex("BFF5EC"), 6)
		end
		s.on = on
		local d = if on then math.min(S.Depth, s.depth + S.Speed * dt) else math.max(0, s.depth - S.RiseSpeed * dt)
		if s.solid and d >= S.Depth then
			s.solid = false
			F.solid(s.m, false)
			F.sound("splash", s.base.Position, 0.8, 0.6)
		elseif not s.solid and d <= 0 then
			s.solid = true
			F.solid(s.m, true)
		end
		if d ~= s.depth then
			s.depth = d
			F.move(s.m, s.base - Vector3.new(0, d, 0), true)
		end
	end,
}
