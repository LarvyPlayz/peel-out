--!strict
-- Water Current / Waterfall / Low-Gravity Zone (tags "Current", "Waterfall", "LowGrav"): volumes (their "Zone") that act on you
-- while inside. Current: carries you along the Model pivot's LookVector at Speed (standing or swimming). Waterfall: pushes you
-- DOWN (Push) and a little out of its face while airborne. Low-gravity: while airborne, gives back (1 - Scale) of Movement's
-- gravity, so arcs float (bubbles drift up inside).
return {
	tags = { "Current", "Waterfall", "LowGrav" },
	attach = function(m: Instance, tag: string, F: any): any
		local z = F.zone(m)
		return if z then { m = m, kind = tag, zone = z, inside = false } else nil
	end,
	step = function(s: any, _now: number, dt: number, F: any)
		local root = F.root
		local inside = root ~= nil and F.inside(s.zone, root.Position)
		if inside and not s.inside then
			F.sound(if s.kind == "LowGrav" then "blip" else "splash", root.Position, if s.kind == "LowGrav" then 0.6 else 1.1, 0.35)
		end
		s.inside = inside
		if not inside then
			return
		end
		local W = F.C.Flow
		local v = root.AssemblyLinearVelocity
		if s.kind == "Current" then
			local look = s.m:GetPivot().LookVector
			F.shift(Vector3.new(look.X, 0, look.Z).Unit * W.CurrentSpeed * dt)
		elseif s.kind == "Waterfall" then
			if not F.floor then
				local out = s.zone.CFrame.LookVector
				root.AssemblyLinearVelocity = Vector3.new(v.X, math.max(v.Y - W.FallPush * dt, -F.C.Flow.FallMax), v.Z)
				F.shift(Vector3.new(out.X, 0, out.Z).Unit * W.FallOut * dt)
			end
		elseif not F.floor then -- low gravity: hand back part of the gravity Movement applied this frame
			local g = if v.Y < 0 then 91.61 else 61.07
			root.AssemblyLinearVelocity = v + Vector3.new(0, g * (1 - W.LowScale) * dt, 0)
		end
	end,
}
