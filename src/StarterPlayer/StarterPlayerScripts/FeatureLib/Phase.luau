--!strict
-- Rhythm Phase Blocks (tag "Phase", attribute Phase 0 / 1): solid on alternate beats of a shared metronome (server time, Beat s);
-- they blink for Tell s before they vanish, with a tick, so the rhythm is readable. Colour-Switch Blocks (tag "Switch", attribute
-- Set "A" / "B"): every jump YOU make toggles which set is solid (per player); the solid set is opaque, the other a ghost.
local TEAL, CORAL = Color3.fromHex("2FB8A6"), Color3.fromHex("F2785C")
return {
	tags = { "Phase", "Switch" },
	attach = function(m: Instance, tag: string, F: any): any
		F.shared.switchSet = F.shared.switchSet or "A"
		return { m = m, kind = tag, phase = tonumber(m:GetAttribute("Phase")) or 0, set = tostring(m:GetAttribute("Set") or "A"), solid = true, blink = false }
	end,
	step = function(s: any, now: number, _dt: number, F: any)
		local solid: boolean
		local P = F.C.Phase
		if s.kind == "Phase" then
			local beat = math.floor(now / P.Beat)
			local into = now - beat * P.Beat
			solid = (beat % 2) == s.phase
			local blink = solid and into > P.Beat - P.Tell
			if blink ~= s.blink then
				s.blink = blink
				if blink and F.root and (F.root.Position - (s.m :: any):GetPivot().Position).Magnitude < 60 then
					F.sound("blip", (s.m :: any):GetPivot().Position, 1.2, 0.25)
				end
			end
			if blink then
				F.fade(s.m, if math.floor(into * 10) % 2 == 0 then 0.5 else 0)
			end
		else
			if F.jumped and F.shared.switchedAt ~= now then
				F.shared.switchedAt = now -- one toggle per jump, however many switch blocks there are
				F.shared.switchSet = if F.shared.switchSet == "A" then "B" else "A"
			end
			solid = F.shared.switchSet == s.set
		end
		if solid ~= s.solid then
			s.solid = solid
			F.solid(s.m, solid)
			F.fade(s.m, if solid then 0 else 0.8)
			for _, d in s.m:GetDescendants() do
				if d:IsA("BasePart") and d.Name == "Band" then
					d.Color = if solid then TEAL else CORAL
				end
			end
		end
	end,
}
