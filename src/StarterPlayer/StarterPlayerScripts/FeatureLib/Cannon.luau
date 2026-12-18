--!strict
-- Banana Cannon (tag "Cannon"): step into the barrel's "Zone" -> you are held at the "Mouth" for Load s (the barrel thumps) ->
-- fired along a fixed arc onto the Model's Target attribute (world Vector3), apex Apex (attribute) above the higher end,
-- computed for Movement's own air (FeatureMath.cannon, self-tested). The barrel is built aimed at the target.
-- Attribute Style: "Slingshot" (the rider is pulled back Pull studs into the pouch while it loads) or "Catapult" (the "Arm"
-- model whips forward as it throws) or "Plant" (the "Bulb" model gulps you down, swells, spits); same arc maths.
return {
	tags = { "Cannon" },
	attach = function(m: Instance, _tag: string, F: any): any
		local zone, mouth = F.zone(m), m:FindFirstChild("Mouth", true)
		local target = m:GetAttribute("Target")
		if not (zone and mouth and mouth:IsA("BasePart") and typeof(target) == "Vector3") then
			warn("[Features] Cannon needs Zone, Mouth and a Target attribute: " .. m:GetFullName())
			return nil
		end
		local arm, bulb = m:FindFirstChild("Arm"), m:FindFirstChild("Bulb")
		return { m = m, zone = zone, mouth = mouth, target = target, apex = tonumber(m:GetAttribute("Apex")), last = -math.huge, loadedAt = nil :: number?,
			style = tostring(m:GetAttribute("Style") or "Cannon"), arm = arm, armBase = if arm and arm:IsA("Model") then arm:GetPivot() else nil,
			bulb = if bulb and bulb:IsA("Model") then bulb else nil, swell = 0, v = 0 }
	end,
	step = function(s: any, _now: number, dt: number, F: any)
		local root = F.root
		if not root then
			return
		end
		local c = os.clock()
		if s.bulb then -- a fat spring: in when it swallows, out when it spits, a slow breath in between
			local goal = if s.loadedAt then -0.16 else 0.02 * math.sin(c * 2)
			s.v += ((goal - s.swell) * 260 - s.v * 11) * math.min(dt, 0.03)
			s.swell += s.v * math.min(dt, 0.03)
			if math.abs(s.swell - (s.drawn or 0)) > 0.004 then
				s.drawn = s.swell
				s.bulb:ScaleTo(1 + s.swell)
			end
		end
		local load = F.C.Cannon.Load * (if s.bulb then 1.6 else 1)
		if s.loadedAt then
			if c - s.loadedAt < load then
				local hold = s.mouth.Position
				if s.bulb then hold -= Vector3.yAxis * 3.4 * math.min(1, (c - s.loadedAt) / 0.2) end -- swallowed
				if s.style == "Slingshot" then -- pulled back into the pouch while it loads
					local back = -Vector3.new(s.target.X - hold.X, 0, s.target.Z - hold.Z).Unit
					hold += back * F.C.Cannon.Pull * ((c - s.loadedAt) / F.C.Cannon.Load)
				end
				root.CFrame = CFrame.new(hold) * root.CFrame.Rotation
				root.AssemblyLinearVelocity = Vector3.zero
				return
			end
			if s.arm and s.armBase then -- catapult: the arm whips forward as it throws
				local arm, base = s.arm, s.armBase
				arm:PivotTo(base * CFrame.Angles(math.rad(-80), 0, 0))
				task.delay(0.8, function()
					arm:PivotTo(base)
				end)
			end
			s.loadedAt, s.last, s.v = nil, c, 5
			root.Anchored = false
			local from = s.mouth.Position + Vector3.yAxis * (if s.bulb then 3 else 0)
			local v = F.Math.cannon(from, s.target, s.apex)
			root.CFrame = CFrame.lookAlong(from, Vector3.new(v.X, 0, v.Z).Unit)
			F.launch(v)
			F.sound("boom", s.mouth.Position, 1.25, 0.55)
			F.puff(s.mouth.Position, nil, 18)
		elseif c - s.last > F.C.Cannon.Cooldown and F.inside(s.zone, root.Position) then
			s.loadedAt = c
			root.Anchored = true -- client-owned character: held still in the barrel for the Load beat
			root.CFrame = CFrame.new(s.mouth.Position) * root.CFrame.Rotation
			F.sound("getUp", s.mouth.Position, 0.6, 0.6)
		end
	end,
}
