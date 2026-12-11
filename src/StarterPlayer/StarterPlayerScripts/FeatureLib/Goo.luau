--!strict
-- Sticky Honey / Mud (tags "Honey", "Mud"): surfaces that drag you. Movement owns velocity, so the drag is positional: each frame
-- the rider is pulled back by (1 - Keep) of their own flat motion (Honey keeps 55 %, Mud 40 %). Mud is heavy: a jump off it
-- loses a quarter of its lift. Slides are slowed the same way. Honey squelch / mud splat on entry.
return {
	tags = { "Honey", "Mud" },
	attach = function(m: Instance, tag: string, _F: any): any
		return { m = m, kind = tag, on = false }
	end,
	step = function(s: any, _now: number, dt: number, F: any)
		local G = F.C.Goo[s.kind]
		local root = F.root
		local on = root ~= nil and F.standingOn(s.m)
		if on and not s.on then
			F.sound("splash", root.Position, if s.kind == "Mud" then 0.5 else 0.8, 0.35)
		end
		if s.on and not on and F.jumped and s.kind == "Mud" and root then
			local v = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(v.X, v.Y * G.JumpKeep, v.Z)
		end
		s.on = on
		if on and root then
			local v = root.AssemblyLinearVelocity
			F.shift(-Vector3.new(v.X, 0, v.Z) * (1 - G.Keep) * dt)
		end
	end,
}
