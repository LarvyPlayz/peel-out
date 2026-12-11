--!strict
-- Conveyor Vine (tag "Conveyor"): a moving walkway; standing on it carries you along the Model pivot's LookVector at the
-- Model's Speed attribute (default Config Speed; negative runs backwards). Its "Belt" texture scrolls to show the flow.
return {
	tags = { "Conveyor" },
	attach = function(m: Instance, _tag: string, F: any): any
		local tex = m:FindFirstChildWhichIsA("Texture", true)
		return { m = m, speed = tonumber(m:GetAttribute("Speed")) or F.C.Conveyor.Speed, tex = tex }
	end,
	step = function(s: any, now: number, dt: number, F: any)
		local look = s.m:GetPivot().LookVector
		if s.tex then
			s.tex.OffsetStudsV = -(now * s.speed) % s.tex.StudsPerTileV
		end
		if F.standingOn(s.m) then
			F.shift(Vector3.new(look.X, 0, look.Z).Unit * s.speed * dt)
		end
	end,
}
