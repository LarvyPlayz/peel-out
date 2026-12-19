--!strict
-- Big slow swimmers (tag "SeaRide") on a round trip through the sea: the old turtle, the mantas. Grab the turtle (swim on to its back) and it
-- takes you along, air and all: the tour of the place, and it ends where you would never have looked. Jump or dash lets go.
-- Children: Model "Body" (pivot = middle, nose -Z), Models "FinL" / "FinR" (pivot = shoulder), attachments "P1".."Pn" (a closed loop).
-- Attributes: Speed, Ride (bool), Beat (fin strokes per second), Flap (degrees).
local Players = game:GetService("Players")
local Scripts = script.Parent.Parent
local Juice = require(Scripts:WaitForChild("Juice")) :: any
local Sfx = require(Scripts:WaitForChild("Sfx")) :: any
local me = Players.LocalPlayer
local GRAB = 9

return {
	tags = { "SeaRide" },
	attach = function(m: Instance, _tag: string, _F: any): any
		local pts = {}
		for i = 1, 80 do
			local a = m:FindFirstChild("P" .. i, true)
			if not a then break end
			pts[i] = (a :: Attachment).WorldPosition
		end
		assert(#pts > 3, "SeaRide needs P1..Pn")
		-- an even, smooth loop: Catmull-Rom, then distances along it
		local line, at = {}, { 0 }
		local n = #pts
		for i = 1, n do
			local p0, p1, p2, p3 = pts[(i - 2) % n + 1], pts[i], pts[i % n + 1], pts[(i + 1) % n + 1]
			for k = 0, 11 do
				local u = k / 12
				table.insert(line, 0.5 * ((2 * p1) + (p2 - p0) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u ^ 2 + (3 * p1 - p0 - 3 * p2 + p3) * u ^ 3))
			end
		end
		table.insert(line, line[1])
		for i = 2, #line do at[i] = at[i - 1] + (line[i] - line[i - 1]).Magnitude end
		local body = m:WaitForChild("Body", 10) :: Model
		local base = body:GetPivot()
		local fins = {}
		for _, side in { "FinL", "FinR" } do
			local f = m:FindFirstChild(side) :: Model?
			if f then table.insert(fins, { m = f, rel = base:ToObjectSpace(f:GetPivot()), s = if side == "FinL" then -1 else 1 }) end
		end
		return { m = m, body = body, fins = fins, line = line, at = at, len = at[#at], speed = m:GetAttribute("Speed") or 12, ride = m:GetAttribute("Ride") == true, beat = m:GetAttribute("Beat") or 0.4, flap = math.rad(m:GetAttribute("Flap") or 26),
			off = (m:GetAttribute("Offset") or 0) :: number, keepAlive = true, free = 0, seen = 0, look = base.LookVector }
	end,
	step = function(s: any, now: number, dt: number, F: any)
		-- a little faster with you on its back, but only for you: your own copy runs ahead
		if s.on and now - s.seen > 0.3 then s.off -= (now - s.seen) * s.speed end -- you looked at the map: he waited
		s.seen = now
		if s.on then s.off += s.speed * 0.9 * dt end
		local d = (now * s.speed + s.off) % s.len
		local lo, hi = 1, #s.line - 1
		while lo < hi do
			local mid = (lo + hi + 1) // 2
			if s.at[mid] <= d then lo = mid else hi = mid - 1 end
		end
		local a, b = s.line[lo], s.line[lo + 1]
		local p = a:Lerp(b, (d - s.at[lo]) / math.max(s.at[lo + 1] - s.at[lo], 1e-3))
		s.look = s.look:Lerp((b - a).Unit, 1 - math.exp(-2.4 * dt))
		local w = now * s.beat * math.pi * 2
		local cf = CFrame.lookAlong(p + Vector3.yAxis * math.sin(w) * 0.5, s.look.Unit) * CFrame.Angles(0.04 * math.cos(w), 0, 0)
		if (p - workspace.CurrentCamera.CFrame.Position).Magnitude < 420 then
			s.body:PivotTo(cf)
			for _, f in s.fins do f.m:PivotTo(cf * f.rel * CFrame.Angles(0.25 * math.cos(w), 0, f.s * s.flap * math.sin(w))) end
		end
		if not s.ride then return end
		local root: BasePart? = F.root
		local diving = me:GetAttribute("Ride") == "Dive"
		if s.on and not (root and diving) then s.on, F.shared.tow = false, nil end
		if s.on then
			F.shared.tow.at, F.shared.tow.look = (cf * CFrame.new(0, 4.6, 1.5)).Position, s.look.Unit
		elseif root and diving and not F.shared.tow and os.clock() > s.free and (root.Position - (cf * CFrame.new(0, 3, 0)).Position).Magnitude < GRAB then
			s.on = true
			F.shared.tow = { at = root.Position, look = s.look, drop = function()
				s.on, s.free, F.shared.tow = false, os.clock() + 2.5, nil
				Sfx.cue("bubble", 0.8)
			end }
			Sfx.cue("powerup", 0.9)
			Juice.addMove("turtle")
			F.callout("HOLD ON! HE KNOWS A PLACE", Color3.fromHex("9BE38A"))
		end
	end,
}
