--!strict
-- Fading Cloud / Bubble Platform (tags "FadeCloud", "Bubble"). Cloud: stand on it and it thins out over FadeTime, then you fall
-- through; it returns after Respawn. Bubble: pops PopDelay after you land, with a little hop up (PopUp), returns after Respawn.
return {
	tags = { "FadeCloud", "Bubble" },
	attach = function(m: Instance, tag: string, _F: any): any
		return { m = m, kind = tag, t0 = nil :: number?, gone = false }
	end,
	step = function(s: any, now: number, _dt: number, F: any)
		local C = F.C.Fade
		if not s.t0 then
			if F.standingOn(s.m) then
				s.t0 = now
				F.sound(if s.kind == "Bubble" then "blip" else "wind", F.root.Position, if s.kind == "Bubble" then 1.8 else 1.4, 0.4)
			end
			return
		end
		local t = now - s.t0
		local life = if s.kind == "Bubble" then C.PopDelay else C.FadeTime
		if not s.gone then
			if t < life then
				F.fade(s.m, (t / life) * 0.7)
			else
				s.gone = true
				F.solid(s.m, false)
				F.fade(s.m, 1)
				local pos = (s.m :: any):GetPivot().Position
				F.puff(pos, if s.kind == "Bubble" then Color3.fromHex("DDF7FF") else Color3.new(1, 1, 1), 14)
				if s.kind == "Bubble" then
					F.sound("blip", pos, 2.2, 0.6)
					if F.root and (F.root.Position - pos).Magnitude < 8 then -- whoever was on it gets the hop (probe: the old "not standing" test never fired)
						local v = F.root.AssemblyLinearVelocity
						F.launch(Vector3.new(v.X, C.PopUp, v.Z))
					end
				end
			end
		elseif t >= life + C.Respawn then
			F.solid(s.m, true)
			F.fade(s.m, 0)
			s.t0, s.gone = nil, false
		end
	end,
}
