--!strict
-- Shallow water slows entry once, leaving enough speed to hop out immediately.
return {
	tags = { "TrainingPool" },
	attach = function(part: BasePart)
		return { part = part, wet = false }
	end,
	step = function(s: any, now: number, _dt: number, F: any)
		local root = F.root
		if not root or not F.hum then return end
		local p = s.part
		local q = p.CFrame:PointToObjectSpace(root.Position)
		local feet = q.Y - F.hum.HipHeight - root.Size.Y/2
		local wet = math.abs(q.X) < p.Size.X/2 and math.abs(q.Z) < p.Size.Z/2 and feet <= p.Size.Y/2 and feet > -2
		if wet and not s.wet and now > (s.nextSplash or 0) then
			local v = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(v.X * 0.72, v.Y, v.Z * 0.72)
			local surface = Vector3.new(root.Position.X, p.Position.Y + p.Size.Y/2, root.Position.Z)
			F.sound("splash", surface, 1.1, 0.5)
			F.puff(surface, Color3.fromHex("ADFFF7"), 9)
			s.nextSplash = now + 0.35
		end
		s.wet = wet
	end,
}
