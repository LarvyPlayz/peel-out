--!strict
-- Water Skim (tag "Skim"): a water surface you can run / slide across only while fast. Its Body is solid for YOU while your flat
-- speed is at least SkimSpeed (keep sprinting or slide onto it), and lets you sink (to the catch below) once you slow down.
return {
	tags = { "Skim" },
	attach = function(m: Instance, _tag: string, _F: any): any
		return { m = m, solid = true, on = false }
	end,
	step = function(s: any, _now: number, _dt: number, F: any)
		local root = F.root
		if not root then
			return
		end
		local v = root.AssemblyLinearVelocity
		local fast = Vector3.new(v.X, 0, v.Z).Magnitude >= F.C.Skim.Speed
		local on = F.standingOn(s.m)
		if on and not s.on then
			F.sound("splash", root.Position, 1.6, 0.3)
		end
		s.on = on
		if on and fast and os.clock() % 0.15 < 0.02 then
			F.puff(root.Position - Vector3.new(0, 2.6, 0), Color3.fromHex("BFF5EC"), 3)
		end
		-- solid while fast, or while you are above it in the air (a jump onto it is judged on landing speed)
		local want = fast or (F.floor == nil and v.Y > 0)
		if want ~= s.solid then
			s.solid = want
			F.solid(s.m, want)
			if not want and on then
				F.sound("splash", root.Position, 0.7, 0.6)
			end
		end
	end,
}
