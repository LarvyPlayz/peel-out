--!strict
-- Slick Ice Peel (tag "SlickPeel"): a glossy peel surface; FeatureKit also tags its Body "IceSurface", so Movement's own ice
-- rules apply (Config.Ice: low grip, slides keep speed, top speed x1.2). This module only adds the squeak + spray on entry.
return {
	tags = { "SlickPeel" },
	attach = function(m: Instance, _tag: string, _F: any): any
		return { m = m, on = false }
	end,
	step = function(s: any, _now: number, _dt: number, F: any)
		local on = F.root ~= nil and F.standingOn(s.m)
		if on and not s.on then
			F.sound("swim", F.root.Position, 1.6, 0.4)
			F.puff(F.root.Position - Vector3.new(0, 2.5, 0), Color3.fromHex("FFF8C8"), 6)
		end
		s.on = on
	end,
}
