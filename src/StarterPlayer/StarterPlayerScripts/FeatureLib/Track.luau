--!strict
-- Cart / Leaf-Boat track ride and Portal Pipe (tags "Cart", "Pipe"): walk (or fall) into the "Zone" at the start and you ride the
-- path (Attachments P1..Pn on the "TrackLine" part) at Speed, held by the same rider hand-over as the other rides (RideBody: Physics
-- state, the Hang pose, Juice on exit); a Cart's car rides with you and a jump press bails out early with a hop. At the end you
-- are thrown along the last segment (+ ExitUp). The car glides back to the start after ReturnTime.
local RideBody = require(script.Parent.Parent:WaitForChild("RideBody") :: ModuleScript)
local active: any = nil
RideBody.onJump(function()
	if active and active.kind == "Cart" and os.clock() - active.t0 > 0.25 then
		active.bail = true
	end
end)

local function pathOf(m: Instance): { Vector3 }
	local line = m:FindFirstChild("TrackLine", true)
	local pts = {}
	if line then
		for i = 1, 64 do
			local a = line:FindFirstChild("P" .. i)
			if not (a and a:IsA("Attachment")) then
				break
			end
			table.insert(pts, a.WorldPosition)
		end
	end
	return pts
end
local function at(pts: { Vector3 }, d: number): (Vector3, Vector3, boolean)
	for i = 2, #pts do
		local seg = pts[i] - pts[i - 1]
		local len = seg.Magnitude
		if d <= len or i == #pts then
			return pts[i - 1] + seg.Unit * math.min(d, len), seg.Unit, d >= len and i == #pts
		end
		d -= len
	end
	return pts[1], Vector3.zAxis, true
end

return {
	tags = { "Cart", "Pipe" },
	attach = function(m: Instance, tag: string, F: any): any
		local zone, pts = F.zone(m), pathOf(m)
		if not zone or #pts < 2 then
			warn("[Features] " .. tag .. " needs a Zone and TrackLine P1..Pn: " .. m:GetFullName())
			return nil
		end
		local car = m:FindFirstChild("Car")
		return { m = m, kind = tag, zone = zone, pts = pts, car = car, carBase = if car and car:IsA("Model") then car:GetPivot() else nil, ride = nil,
			back = nil :: number?, speed = tonumber(m:GetAttribute("Speed")) or F.C.Track[tag].Speed }
	end,
	step = function(s: any, _now: number, dt: number, F: any)
		local T = F.C.Track
		local root, hum = F.root, F.hum
		if s.ride then
			local r = s.ride
			r.d += s.speed * dt
			local p, dir, done = at(s.pts, r.d)
			if s.car then
				s.car:PivotTo(CFrame.lookAlong(p, Vector3.new(dir.X, 0, dir.Z).Magnitude > 0.1 and dir or Vector3.zAxis))
			end
			if RideBody.lost(r.body) then
				RideBody.stop(r.body, nil)
				s.ride, active, s.back = nil, nil, os.clock()
				return
			end
			if done or r.bail then
				local fling = dir * math.min(s.speed, T[s.kind].Exit or s.speed) + Vector3.new(0, if r.bail then T.BailUp else T.ExitUp, 0)
				RideBody.stop(r.body, fling)
				F.sound(if s.kind == "Pipe" then "wind" else "land", p, 1.3, 0.5)
				F.puff(p, nil, 10)
				s.ride, active, s.back = nil, nil, os.clock()
				return
			end
			local target = p + Vector3.new(0, T.RideHeight, 0)
			RideBody.drive(r.body, dir * s.speed + (target - r.body.root.Position) * 12, dir, dt, s.speed)
		elseif s.back then
			if os.clock() - s.back > T.ReturnTime then
				s.back = nil
				if s.carBase then
					s.car:PivotTo(s.carBase)
				end
			end
		elseif root and hum and RideBody.free() and F.inside(s.zone, root.Position) then
			local _, dir = at(s.pts, 0)
			local body = RideBody.start(hum, root, s.kind, dir)
			s.ride = { body = body, d = 0, t0 = os.clock(), bail = false, kind = s.kind }
			active = s.ride
			F.sound(if s.kind == "Pipe" then "swim" else "getUp", root.Position, 1.2, 0.5)
		end
	end,
}
