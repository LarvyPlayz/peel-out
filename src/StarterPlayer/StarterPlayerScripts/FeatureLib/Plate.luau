--!strict
-- Pressure Plate + Gate (tags "Plate", "Gate"): stand on a plate -> every Gate with the same GateId rises GateRise for
-- OpenTime s (ticking, faster in the last 2 s), then closes. Per player: your plate opens your gates only.
-- Timed Door = a Gate with attribute Period (opens for OpenTime at the start of every Period, shared clock). Key + Secret Door =
-- a "Key" Model (attribute KeyId) you touch, and Gates with the same KeyId stay open for you from then on.
return {
	tags = { "Plate", "Gate", "Key" },
	attach = function(m: Instance, tag: string, F: any): any
		assert(m:IsA("Model"), tag .. " must be a Model")
		F.shared.gates = F.shared.gates or {}
		F.shared.keys = F.shared.keys or {}
		return { m = m, kind = tag, id = tostring(m:GetAttribute("GateId")), base = m:GetPivot(), rise = 0, lastTick = 0,
			period = tonumber(m:GetAttribute("Period")), keyId = m:GetAttribute("KeyId"), got = false }
	end,
	step = function(s: any, now: number, dt: number, F: any)
		local P = F.C.Plate
		local gates = F.shared.gates
		if s.kind == "Plate" then
			local pressed = F.standingOn(s.m)
			F.move(s.m, s.base - Vector3.new(0, if pressed then 0.3 else 0, 0), true)
			if pressed then
				if (gates[s.id] or 0) < now + P.OpenTime - 0.5 then
					F.sound("blip", s.base.Position, 1.0, 0.6)
				end
				gates[s.id] = now + P.OpenTime
			end
			return
		end
		if s.kind == "Key" then -- a key: touch it and every gate with its KeyId opens for you, for good (this session)
			if not s.got and F.root and ((s.m :: any):GetPivot().Position - F.root.Position).Magnitude < 4 then
				s.got = true
				F.shared.keys[tostring(s.keyId)] = true
				F.fade(s.m, 1)
				F.sound("blip", F.root.Position, 1.6, 0.7)
				F.callout("KEY FOUND: a door has opened")
			end
			return
		end
		local left = (gates[s.id] or 0) - now
		if s.period then -- timed door: open for OpenTime at the start of every Period (shared clock)
			local into = F.Math.cycle(now, s.period)
			left = if into < P.DoorOpen then P.DoorOpen - into else 0 -- probe: OpenTime (6 of 7 s) made it a door that is always open
		end
		if s.keyId ~= nil then
			left = if F.shared.keys[tostring(s.keyId)] then 1e9 else 0
		end
		local target = if left > 0 then P.GateRise else 0
		local rise = if target > s.rise then math.min(target, s.rise + P.GateRise / P.GateMoveTime * dt)
			else math.max(target, s.rise - P.GateRise / P.GateMoveTime * dt)
		if rise ~= s.rise then
			s.rise = rise
			F.move(s.m, s.base + Vector3.new(0, rise, 0), true)
		end
		if left > 0 and left < 1e8 then
			local gap = if left < 2 then 0.25 else 1
			if now - s.lastTick >= gap then
				s.lastTick = now
				F.sound("blip", s.base.Position, if left < 2 then 1.5 else 1.1, 0.35)
			end
		end
	end,
}
