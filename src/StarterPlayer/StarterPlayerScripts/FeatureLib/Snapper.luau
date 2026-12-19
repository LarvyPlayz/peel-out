--!strict
-- A giant clam (tag "Snapper"): gapes, waits, snaps shut on its own slow clock; a shiver of the lid says when. Be inside when it shuts and it spits you out.
-- Children: Model "Lid" (pivot = hinge), part "Mouth" (the box you must not be in). Attribute Offset.
local Scripts = script.Parent.Parent
local Juice = require(Scripts:WaitForChild("Juice")) :: any
local Sfx = require(Scripts:WaitForChild("Sfx")) :: any
local PERIOD, SHUT, GAPE = 6.5, 2.2, math.rad(44)

return {
	tags = { "Snapper" },
	attach = function(m: Instance, _tag: string, _F: any): any
		local lid = m:WaitForChild("Lid", 10) :: Model
		local shell = {}
		for _, d in lid:GetDescendants() do if d:IsA("BasePart") then table.insert(shell, d) end end
		return { m = m, lid = lid, shell = shell, hinge = lid:GetPivot(), mouth = m:WaitForChild("Mouth", 10), offset = m:GetAttribute("Offset") or 0, k = 1, keepAlive = false }
	end,
	step = function(s: any, now: number, dt: number, F: any)
		local t = (now + s.offset) % PERIOD
		local shut = t < SHUT
		local warn = t > PERIOD - 0.7
		local goal = if shut then 0 else 1
		local was = s.k
		s.k += (goal - s.k) * (1 - math.exp(-(if shut then 26 else 3) * dt))
		s.lid:PivotTo(s.hinge * CFrame.Angles(GAPE * s.k + (if warn then 0.05 * math.sin(now * 60) else 0.03 * math.sin(now * 1.3) * s.k), 0, 0))
		local closed = s.k < 0.3 -- shut is shut: no swimming through the lid to the pearl
		if closed ~= s.closed then
			s.closed = closed
			for _, p in s.shell do p.CanCollide, p.CanQuery = closed, closed end
		end
		local root: BasePart? = F.root
		if was > 0.5 and s.k <= 0.5 and root then
			if (root.Position - s.hinge.Position).Magnitude < 90 then
				Sfx.cueAt("pot", s.hinge.Position, 1.2)
				F.puff(s.hinge.Position, Color3.fromHex("E6FCFF"), 14)
			end
			if F.inside(s.mouth, root.Position, 1) then
				local out = (s.mouth.CFrame.LookVector + Vector3.yAxis * 0.5).Unit
				if F.shared.shove then F.shared.shove(out * 60) else F.launch(out * 46) end
				Juice.bump(0.7)
				Sfx.cue("chomp")
				F.callout("SPAT OUT!", Color3.fromHex("FF8FC2"))
			end
		end
	end,
}
