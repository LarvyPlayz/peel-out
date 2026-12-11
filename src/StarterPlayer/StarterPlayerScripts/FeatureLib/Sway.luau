--!strict
-- Swaying Rope Bridge (tag "RopeBridge"): each plank Model (attributes Index, Count) sways sideways (along the pivot's
-- RightVector) and rolls a little on a shared clock, most in the middle of the span; riders are carried.
return {
	tags = { "RopeBridge" },
	attach = function(m: Instance, _tag: string, _F: any): any
		assert(m:IsA("Model"), "RopeBridge plank must be a Model")
		local i, n = tonumber(m:GetAttribute("Index")) or 1, tonumber(m:GetAttribute("Count")) or 1
		return { m = m, base = m:GetPivot(), w = math.sin(math.pi * i / (n + 1)), phase = i * 0.45 }
	end,
	step = function(s: any, now: number, _dt: number, F: any)
		local S = F.C.Sway
		local k = math.sin(2 * math.pi * now / S.Period + s.phase) * s.w
		F.move(s.m, s.base * CFrame.new(k * S.Amp, 0, 0) * CFrame.Angles(0, 0, k * math.rad(S.RollDeg)), true)
	end,
}
