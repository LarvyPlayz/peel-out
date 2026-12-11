--!strict
-- Side Gust (tag "Gust"): a box of sideways wind (its "Zone"); flying into it shoves you once along the Model pivot's
-- LookVector (Push), the streamers show the way it blows. Ground walkers are not shoved (it is a mid-air hazard / helper).
return {
	tags = { "Gust" },
	attach = function(m: Instance, _tag: string, F: any): any
		local z = F.zone(m)
		return if z then { m = m, zone = z, last = -math.huge } else nil
	end,
	step = function(s: any, _now: number, _dt: number, F: any)
		local root = F.root
		local c = os.clock()
		if not root or F.floor or c - s.last < F.C.Gust.Cooldown or not F.inside(s.zone, root.Position) then
			return
		end
		s.last = c
		local dir = s.m:GetPivot().LookVector
		dir = Vector3.new(dir.X, 0, dir.Z).Unit
		F.launch(root.AssemblyLinearVelocity + dir * F.C.Gust.Push)
		F.sound("wind", root.Position, 1.6, 0.6)
		F.puff(root.Position, nil, 8)
	end,
}
