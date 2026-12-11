--!strict
-- Geyser (tag "Geyser"): erupts on a shared rhythm (server time): bubbles + rumble for Tell s, then a water jet for Erupt s
-- that throws anyone in its "Zone" up at Up. The "Jet" part shows the column only while it erupts. Attribute Offset (s).
return {
	tags = { "Geyser" },
	attach = function(m: Instance, _tag: string, F: any): any
		local zone = F.zone(m)
		if not zone then
			return nil
		end
		local jet = m:FindFirstChild("Jet", true)
		local bubbles = m:FindFirstChildWhichIsA("ParticleEmitter", true)
		return { m = m, zone = zone, jet = jet, bubbles = bubbles, offset = tonumber(m:GetAttribute("Offset")) or 0, phase = "", fired = false }
	end,
	step = function(s: any, now: number, _dt: number, F: any)
		local ph = F.Math.geyser(now, s.offset)
		if ph ~= s.phase then
			s.phase = ph
			s.fired = false
			if s.jet and s.jet:IsA("BasePart") then
				s.jet.LocalTransparencyModifier = if ph == "erupt" then 0 else 1
			end
			if s.bubbles then
				s.bubbles.Enabled = ph ~= "idle"
			end
			if ph == "tell" and F.root and (F.root.Position - s.zone.Position).Magnitude < 80 then
				F.sound("swim", s.zone.Position, 0.6, 0.5)
			elseif ph == "erupt" and F.root and (F.root.Position - s.zone.Position).Magnitude < 120 then
				F.sound("splash", s.zone.Position, 0.7, 0.7)
			end
		end
		local root = F.root
		if ph == "erupt" and not s.fired and root and F.inside(s.zone, root.Position) then
			s.fired = true
			local v = root.AssemblyLinearVelocity
			F.launch(Vector3.new(v.X * 0.5, F.C.Geyser.Up, v.Z * 0.5))
			F.puff(root.Position, Color3.fromHex("BFF5EC"), 16)
		end
	end,
}
