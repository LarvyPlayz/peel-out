--!strict
-- Pure maths for the Rides (Kite Line / Peel Rail / Ribbon Post), docs/art-revamp2/parkour-features.md. No Instances.
-- Polylines are arrays of world points; distances are measured along them from the first point.

local RideMath = {}

local UP = Vector3.yAxis

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end
RideMath.flat = flat

function RideMath.length(pts: { Vector3 }): number
	local len = 0
	for i = 2, #pts do
		len += (pts[i] - pts[i - 1]).Magnitude
	end
	return len
end

-- point and unit tangent (toward the last point) at distance d, clamped to the ends
function RideMath.at(pts: { Vector3 }, d: number): (Vector3, Vector3)
	local rest = math.max(d, 0)
	for i = 2, #pts do
		local seg = pts[i] - pts[i - 1]
		local l = seg.Magnitude
		if rest <= l or i == #pts then
			local t = if l > 1e-6 then math.min(rest / l, 1) else 0
			return pts[i - 1] + seg * t, if l > 1e-6 then seg / l else Vector3.xAxis
		end
		rest -= l
	end
	return pts[1], Vector3.xAxis
end

-- closest point on the polyline to p: (distance along, distance to it, the point)
function RideMath.closest(pts: { Vector3 }, p: Vector3): (number, number, Vector3)
	local bestAlong, bestDist, bestPt, along = 0, math.huge, pts[1], 0
	for i = 2, #pts do
		local a, seg = pts[i - 1], pts[i] - pts[i - 1]
		local l2 = seg:Dot(seg)
		local t = if l2 > 1e-9 then math.clamp((p - a):Dot(seg) / l2, 0, 1) else 0
		local q = a + seg * t
		local dist = (p - q).Magnitude
		if dist < bestDist then
			bestAlong, bestDist, bestPt = along + math.sqrt(l2) * t, dist, q
		end
		along += math.sqrt(l2)
	end
	return bestAlong, bestDist, bestPt
end

-- speed along a slope: `dir` = unit direction of travel; downhill (dir.Y < 0) speeds up by accel x sin(slope), clamped
function RideMath.slopeSpeed(speed: number, dir: Vector3, accel: number, dt: number, lo: number, hi: number): number
	return math.clamp(speed - accel * dir.Y * dt, lo, hi)
end

-- circle orbit in the XZ plane at height y: angle 0 = +X, +angle turns +X toward +Z
function RideMath.orbit(center: Vector3, radius: number, angle: number, y: number): (Vector3, Vector3)
	local c, s = math.cos(angle), math.sin(angle)
	return Vector3.new(center.X + radius * c, y, center.Z + radius * s), Vector3.new(-s, 0, c)
end

function RideMath.angleOf(center: Vector3, p: Vector3): number
	return math.atan2(p.Z - center.Z, p.X - center.X)
end

-- +1 if velocity v at position p turns +angle round center, -1 otherwise
function RideMath.spinDir(center: Vector3, p: Vector3, v: Vector3): number
	local r = p - center
	return if r.X * v.Z - r.Z * v.X >= 0 then 1 else -1
end

-- jump take-off speed of a standing jump: sqrt(2 g h)
function RideMath.jumpSpeed(Jump: { Gravity: number, Height: number }): number
	return math.sqrt(2 * Jump.Gravity * Jump.Height)
end

-- exit velocities: path velocity + lift (+ an optional flat side hop)
function RideMath.exitVelocity(tangent: Vector3, speed: number, up: number, side: Vector3?, sideHop: number?): Vector3
	local v = tangent * speed + UP * up
	if side and sideHop and side.Magnitude > 1e-3 then
		v += flat(side).Unit * sideHop
	end
	return v
end

-- velocity that drives a body at `pos` along `tangent` x speed while pulling it onto `target`
function RideMath.drive(pos: Vector3, target: Vector3, tangent: Vector3, speed: number, follow: number): Vector3
	return tangent * speed + (target - pos) * follow
end

function RideMath.selfTest(Config: any): string
	local R = Config.Rides
	local function near(a: number, b: number, eps: number?): boolean
		return math.abs(a - b) <= (eps or 1e-4)
	end
	-- polyline basics
	local pts = { Vector3.new(0, 10, 0), Vector3.new(10, 10, 0), Vector3.new(10, 10, 10) }
	assert(near(RideMath.length(pts), 20), "length")
	local p, t = RideMath.at(pts, 15)
	assert((p - Vector3.new(10, 10, 5)).Magnitude < 1e-4 and (t - Vector3.zAxis).Magnitude < 1e-4, "at")
	local pe = RideMath.at(pts, 99)
	assert((pe - pts[3]).Magnitude < 1e-4, "at clamps")
	local along, dist = RideMath.closest(pts, Vector3.new(4, 13, 0))
	assert(near(along, 4) and near(dist, 3), "closest")
	-- slope: downhill gains, uphill loses, both clamped by the ride's own Config bounds
	local Z = R.Zip
	local down = Vector3.new(1, -1, 0).Unit
	local s1 = RideMath.slopeSpeed(Z.MinSpeed, down, Z.SlopeAccel, 0.1, 0, Z.MaxSpeed)
	assert(near(s1, math.min(Z.MinSpeed + Z.SlopeAccel * math.sin(math.rad(45)) * 0.1, Z.MaxSpeed)), "downhill gain")
	assert(RideMath.slopeSpeed(Z.MaxSpeed, down, Z.SlopeAccel, 1, 0, Z.MaxSpeed) == Z.MaxSpeed, "max clamp")
	local Rl = R.Rail
	assert(RideMath.slopeSpeed(Rl.FloorSpeed, -down, Rl.SlopeAccel, 1, Rl.FloorSpeed, Rl.MaxSpeed) == Rl.FloorSpeed, "floor clamp")
	-- orbit: position on the circle, tangent perpendicular, spin sign from the side you pass on
	local c, r = Vector3.new(5, 0, 5), R.Pole.Radius
	local op, ot = RideMath.orbit(c, r, math.pi / 2, 3)
	assert((op - Vector3.new(5, 3, 5 + r)).Magnitude < 1e-4 and math.abs(ot:Dot(op - Vector3.new(5, 3, 5))) < 1e-4, "orbit")
	assert(near(RideMath.angleOf(c, op), math.pi / 2), "angleOf")
	assert(RideMath.spinDir(c, c + Vector3.new(r, 0, 0), Vector3.zAxis) == 1, "spin +")
	assert(RideMath.spinDir(c, c + Vector3.new(r, 0, 0), -Vector3.zAxis) == -1, "spin -")
	-- exits keep the path momentum and add only the named lift / hop
	local js = RideMath.jumpSpeed(Config.Jump)
	assert(near(js * js, 2 * Config.Jump.Gravity * Config.Jump.Height), "jump speed")
	local ev = RideMath.exitVelocity(Vector3.xAxis, Z.MaxSpeed, Z.JumpUp)
	assert(near(ev.X, Z.MaxSpeed) and near(ev.Y, Z.JumpUp), "zip exit")
	local rv = RideMath.exitVelocity(Vector3.xAxis, Rl.MinSpeed, js, Vector3.zAxis, Rl.SideHop)
	assert(near(rv.X, Rl.MinSpeed) and near(rv.Y, js) and near(rv.Z, Rl.SideHop), "rail exit")
	-- drive: on the path = pure tangent speed; off it = pulled back at Follow
	local dv = RideMath.drive(Vector3.new(0, -1, 0), Vector3.zero, Vector3.xAxis, Z.MinSpeed, R.Follow)
	assert(near(dv.X, Z.MinSpeed) and near(dv.Y, R.Follow), "drive")
	-- sanity of the tunables themselves
	assert(R.ExitLock > 0 and R.Follow > 0, "shared")
	assert(Z.MinSpeed <= Z.MaxSpeed and Rl.FloorSpeed <= Rl.MinSpeed and Rl.MinSpeed <= Rl.MaxSpeed, "speed bounds")
	assert(R.Pole.CatchRadius < R.Pole.Radius and R.Pole.MaxAngle >= 180, "pole")
	return "[SelfTest] RideMath passed"
end

return RideMath
