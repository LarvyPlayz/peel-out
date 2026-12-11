--!strict
-- Pole Vault (tag "Vault"): run into the pole's "Zone" at VaultMin or faster and you vault: flat speed x Keep forward plus Lift x
-- your speed upward (the faster the run-up, the bigger the arc). The pole tips over with you. Slow approaches pass through.
local TweenService = game:GetService("TweenService")
return {
	tags = { "Vault" },
	attach = function(m: Instance, _tag: string, F: any): any
		local z = F.zone(m)
		return if z then { m = m, zone = z, pole = m:FindFirstChild("Pole", true), last = -math.huge } else nil
	end,
	step = function(s: any, _now: number, _dt: number, F: any)
		local root = F.root
		local V = F.C.Vault
		local c = os.clock()
		if not root or c - s.last < 1 or not F.inside(s.zone, root.Position) then
			return
		end
		local v = root.AssemblyLinearVelocity
		local flat = Vector3.new(v.X, 0, v.Z)
		if flat.Magnitude < V.Min then
			return
		end
		s.last = c
		F.launch(flat * V.Keep + Vector3.new(0, flat.Magnitude * V.Lift, 0))
		F.sound("jump", root.Position, 0.8, 0.7)
		if s.pole and s.pole:IsA("BasePart") then
			local base = s.pole.CFrame
			local tip = TweenService:Create(s.pole, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { CFrame = base * CFrame.Angles(math.rad(-70), 0, 0) })
			tip:Play()
			task.delay(1.2, function()
				s.pole.CFrame = base
			end)
		end
	end,
}
