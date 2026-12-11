--!strict
-- Peel Boost Strip (tag "Boost"): run over it -> a low skim hop at no less than Speed along the strip's LookVector. Air keeps
-- speed (no drag at cruise), so carry it: land in a slide and you keep most of it.
return {
	tags = { "Boost" },
	attach = function(m: Instance, _tag: string, _F: any): any
		return { m = m, last = -math.huge }
	end,
	step = function(s: any, _now: number, _dt: number, F: any)
		local c = os.clock()
		local B = F.C.Boost
		if c - s.last < B.Cooldown or not (F.root and F.standingOn(s.m)) then
			return
		end
		s.last = c
		local look = s.m:GetPivot().LookVector
		local dir = Vector3.new(look.X, 0, look.Z).Unit
		local v = F.root.AssemblyLinearVelocity
		F.shift(Vector3.new(0, 1, 0)) -- out of floor contact at once: a low hop otherwise rides 2 ground ticks of drag (probe: 62 -> 40)
		F.launch(dir * math.max(B.Speed, Vector3.new(v.X, 0, v.Z):Dot(dir)) + Vector3.new(0, B.Hop, 0))
		F.sound("jump", F.root.Position, 1.7, 0.6)
		F.sound("blip", F.root.Position, 1.4, 0.5)
		F.puff(F.root.Position - Vector3.new(0, 2.5, 0), Color3.fromHex("7FF0E0"), 10)
	end,
}
