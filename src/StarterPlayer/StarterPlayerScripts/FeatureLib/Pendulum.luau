--!strict
-- Pendulum (tag "Pendulum"): swings about the Model pivot's Z axis (pivot = the hinge at the top) from server time. A swinging
-- platform carries whoever stands on it; with attribute Knock = true the body shoves you away if it hits you (dodge it).
-- Attributes: AmpDeg, Period, Offset (phase, s).
return {
	tags = { "Pendulum" },
	attach = function(m: Instance, _tag: string, _F: any): any
		assert(m:IsA("Model"), "Pendulum must be a Model")
		local body: BasePart? = nil
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") and string.sub(d.Name, 1, 4) == "Body" then
				body = d
			end
		end
		return { m = m, base = m:GetPivot(), body = body, knock = m:GetAttribute("Knock") == true, last = -math.huge,
			amp = tonumber(m:GetAttribute("AmpDeg")), period = tonumber(m:GetAttribute("Period")), offset = tonumber(m:GetAttribute("Offset")) or 0 }
	end,
	step = function(s: any, now: number, _dt: number, F: any)
		local th = F.Math.pendulum(now, s.amp, s.period, s.offset)
		F.move(s.m, s.base * CFrame.Angles(0, 0, th), true)
		local root, body = F.root, s.body
		if not (s.knock and root and body) or F.standingOn(s.m) or os.clock() - s.last < 1 then
			return
		end
		if F.inside(body, root.Position, 1.6) then
			s.last = os.clock()
			local th2 = F.Math.pendulum(now + 0.05, s.amp, s.period, s.offset)
			local p0 = body.Position
			local p1 = (s.base * CFrame.Angles(0, 0, th2)):PointToWorldSpace((s.base * CFrame.Angles(0, 0, th)):PointToObjectSpace(p0))
			local swing = Vector3.new(p1.X - p0.X, 0, p1.Z - p0.Z)
			local away = Vector3.new(root.Position.X - p0.X, 0, root.Position.Z - p0.Z)
			local dir = if swing.Magnitude > 1e-3 then swing.Unit elseif away.Magnitude > 1e-3 then away.Unit else Vector3.xAxis
			F.launch(dir * F.C.Pendulum.Knock + Vector3.new(0, 18, 0))
			F.sound("land", root.Position, 0.8, 0.8)
			F.puff(root.Position, nil, 10)
		end
	end,
}
