--!strict
-- Shared water clock, local buoyancy. Preserve steering and never pin a rider to the jet.
return {
	tags = { "Geyser" },
	attach = function(m: Instance, _tag: string, F: any): any
		local zone = F.zone(m)
		local jet = m:FindFirstChild("Jet", true)
		if not zone or not jet or not jet:IsA("BasePart") then return nil end
		return { zone = zone, jet = jet, base = jet.Position - Vector3.yAxis * jet.Size.X/2,
			height = jet.Size.X, bubbles = m:FindFirstChildWhichIsA("ParticleEmitter", true),
			offset = tonumber(m:GetAttribute("Offset")) or 0, phase = "", fired = false }
	end,
	step = function(s: any, now: number, dt: number, F: any)
		local g = F.C.Geyser
		local phase = F.Math.geyser(now, s.offset)
		local root = F.root
		local remaining = g.Period - F.Math.cycle(now, g.Period, s.offset)
		local active = phase == "erupt"
		if s.phase ~= phase then
			s.phase, s.fired = phase, false
			s.jet.LocalTransparencyModifier = if active then 0 else 1
			if s.bubbles then
				s.bubbles.Enabled = phase ~= "idle"
				if s.bubbles.Parent and s.bubbles.Parent:IsA("Attachment") then
					s.bubbles.Parent.WorldPosition = s.base + Vector3.yAxis * 0.5
				end
			end
			if root and (root.Position - s.base).Magnitude < 100 then
				if phase == "tell" then F.sound("swim", s.base, 0.6, 0.5)
				elseif active then F.sound("splash", s.base, 0.7, 0.7) end
			end
		end
		if not active then return end
		local age = g.Erupt - remaining
		local h = math.max(0.1, (s.height + 0.65 * math.sin(age*5)) * math.min(1, age/0.65, remaining/0.38))
		s.jet.Size = Vector3.new(h, 5, 5)
		s.jet.Position = s.base + Vector3.yAxis * h/2
		if s.bubbles and s.bubbles.Parent and s.bubbles.Parent:IsA("Attachment") then
			s.bubbles.Parent.WorldPosition = s.base + Vector3.yAxis * h
		end
		if not root or not F.hum or remaining < 0.38 then return end
		local v = root.AssemblyLinearVelocity
		if not s.fired and F.inside(s.zone, root.Position) then
			s.fired = true
			F.launch(Vector3.new(v.X * 0.5, g.Up, v.Z * 0.5))
			F.puff(root.Position, Color3.fromHex("BFF5EC"), 16)
			return
		end
		local d = root.Position - s.base
		local depth = h + F.hum.HipHeight + root.Size.Y/2 - d.Y
		if age > 0.65 and d.X*d.X + d.Z*d.Z < 3.5^2 and depth >= -0.5 and depth < 7 and v.Y < 9 then
			local lift = math.clamp(depth * 11, -5, 16) + 3.25 * math.cos(age*5)
			root.AssemblyLinearVelocity = Vector3.new(v.X, lift, v.Z)
		end
	end,
}
