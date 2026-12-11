--!strict
-- Banana-Peel Slip Patch (tag "Slip"): run over it and your feet go: a comic skid forward (your speed x Skid, a small hop) with an
-- "oof", then you are fine. Walking onto it slowly does nothing. Pale cream peels: gold stays for collectibles.
return {
	tags = { "Slip" },
	attach = function(m: Instance, _tag: string, _F: any): any
		return { m = m, last = -math.huge }
	end,
	step = function(s: any, _now: number, _dt: number, F: any)
		local root = F.root
		local c = os.clock()
		if not root or c - s.last < 0.8 or not F.standingOn(s.m) then
			return
		end
		local v = root.AssemblyLinearVelocity
		local flat = Vector3.new(v.X, 0, v.Z)
		if flat.Magnitude < F.C.Slip.MinSpeed then
			return
		end
		s.last = c
		F.launch(flat * F.C.Slip.Skid + Vector3.new(0, F.C.Slip.Hop, 0))
		F.sound("land", root.Position, 1.4, 0.5)
		task.delay(0.12, function()
			F.sound("step", root.Position, 2.2, 0.5)
		end)
		F.puff(root.Position - Vector3.new(0, 2.5, 0), Color3.fromHex("FFF4E0"), 8)
	end,
}
