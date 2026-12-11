--!strict
-- Balloon Cluster (tag "Balloon"): touch it and it lifts you: rise at Rise for up to Hold s, steering with your normal air control;
-- press jump (or run out of time) to let go and glide down. The cluster floats back to its post after Respawn.
local UserInputService = game:GetService("UserInputService")
return {
	tags = { "Balloon" },
	attach = function(m: Instance, _tag: string, F: any): any
		local z = F.zone(m)
		if not z then
			return nil
		end
		local s = { m = m, zone = z, base = (m :: any):GetPivot(), holding = nil :: number?, away = nil :: number?, let = false }
		UserInputService.JumpRequest:Connect(function()
			if s.holding and os.clock() - s.holding > 0.25 then
				s.let = true
			end
		end)
		return s
	end,
	step = function(s: any, _now: number, _dt: number, F: any)
		local root = F.root
		local B = F.C.Balloon
		local c = os.clock()
		if s.holding then
			if not root or s.let or c - s.holding > B.Hold then
				s.holding, s.let, s.away = nil, false, c
				F.sound("blip", (root and root.Position) or s.base.Position, 0.7, 0.5)
				return
			end
			local v = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(v.X, B.Rise, v.Z)
			F.move(s.m, CFrame.new(root.Position + Vector3.new(0, 5, 0)) * s.base.Rotation)
		elseif s.away then
			if c - s.away > B.Respawn then
				s.away = nil
				F.move(s.m, s.base)
			end
		elseif root and F.inside(s.zone, root.Position) then
			s.holding = c
			if F.floor then
				F.launch(Vector3.new(root.AssemblyLinearVelocity.X, B.Rise, root.AssemblyLinearVelocity.Z))
			end
			F.sound("getUp", root.Position, 1.6, 0.5)
		end
	end,
}
