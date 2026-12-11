--!strict
-- Rolling Boulder (tag "Boulder"): a coconut boulder rolls from the Model pivot to pivot + Offset (attribute) in Travel s, once
-- every Period s on a shared clock (Offset (s) staggers). Tell: a rumble + dust at the top Tell s before it rolls. It never
-- blocks (no collision); if it reaches you, you are bowled aside (Knock) - out of the lane, not dead. A chase: keep ahead of it.
return {
	tags = { "Boulder" },
	attach = function(m: Instance, _tag: string, F: any): any
		assert(m:IsA("Model"), "Boulder must be a Model")
		local off = m:GetAttribute("Offset")
		local body = m:FindFirstChild("Body", true)
		return { m = m, base = m:GetPivot(), off = if typeof(off) == "Vector3" then off else Vector3.new(0, 0, -60), phase = tonumber(m:GetAttribute("Phase")) or 0,
			r = if body and body:IsA("BasePart") then body.Size.X / 2 else 4, last = -math.huge, told = -1 }
	end,
	step = function(s: any, now: number, _dt: number, F: any)
		local B = F.C.Boulder
		local t = now + s.phase
		local n = math.floor(t / B.Period)
		local into = t - n * B.Period
		local k = math.clamp((into - B.Tell) / B.Travel, 0, 1)
		if into < B.Tell and s.told ~= n then
			s.told = n
			if F.root and (F.root.Position - s.base.Position).Magnitude < 120 then
				F.sound("boom", s.base.Position, 0.45, 0.4)
				F.puff(s.base.Position, Color3.fromHex("D2A27E"), 12)
			end
		end
		local pos = s.base.Position + s.off * k
		local roll = (s.off.Magnitude * k) / s.r
		local axis = Vector3.yAxis:Cross(s.off.Unit)
		F.move(s.m, CFrame.new(pos) * CFrame.fromAxisAngle(axis, roll) * s.base.Rotation)
		F.fade(s.m, if k >= 1 then 1 else 0)
		local root = F.root
		if root and k > 0 and k < 1 and os.clock() - s.last > 1 and (root.Position - pos).Magnitude < s.r + 2 then
			s.last = os.clock()
			local side = Vector3.yAxis:Cross(s.off.Unit)
			if (root.Position - pos):Dot(side) < 0 then
				side = -side
			end
			F.launch(side * B.Knock + s.off.Unit * 12 + Vector3.new(0, 18, 0))
			F.sound("land", root.Position, 0.7, 0.8)
		end
	end,
}
