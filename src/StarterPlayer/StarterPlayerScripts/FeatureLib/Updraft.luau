--!strict
-- Wind Updraft (tag "Updraft"): a column of rising air (its "Zone" part). Inside it you are pushed up (Lift) to a capped rise
-- speed (MaxUp); standing in its foot lifts you off. Ride it up, drift out of the top onto a ledge.
return {
	tags = { "Updraft" },
	attach = function(m: Instance, _tag: string, F: any): any
		local z = F.zone(m)
		return if z then { m = m, zone = z, inside = false } else nil
	end,
	step = function(s: any, _now: number, dt: number, F: any)
		local root = F.root
		local inside = root ~= nil and F.inside(s.zone, root.Position)
		if inside and not s.inside then
			F.sound("wind", root.Position, 1.2, 0.5)
		end
		s.inside = inside
		if not inside then
			return
		end
		local U = F.C.Updraft
		local v = root.AssemblyLinearVelocity
		if F.floor then
			F.launch(Vector3.new(v.X, U.MaxUp * 0.6, v.Z))
		elseif v.Y < U.MaxUp then
			root.AssemblyLinearVelocity = Vector3.new(v.X, math.min(U.MaxUp, v.Y + U.Lift * dt), v.Z)
		end
	end,
}
