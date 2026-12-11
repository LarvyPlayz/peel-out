--!strict
-- Pure maths for the Kite Run 2.0 air rides (docs/art-revamp2/kiterun2-spec.md): Pinwheel (vertical swing wheel), Glide Kite,
-- and the rider-facing yaw used by every ride. No Instances. Builds on RideMath (flat, exitVelocity, drive).
--
-- Wheel frame: hub c, forward F (flat unit), axle A = F x up (the wheel plane is span(F, up)).
-- Angle t = 0 at the bottom of the circle, + turns the bottom point toward F (forward and up).

local RideMath = require(script.Parent:WaitForChild("RideMath"))

local AirRideMath = {}

local UP = Vector3.yAxis
local flat = RideMath.flat

function AirRideMath.axle(forward: Vector3): Vector3
	return forward:Cross(UP)
end

-- point on the circle and the unit tangent toward +t
function AirRideMath.wheelPoint(c: Vector3, F: Vector3, r: number, t: number): (Vector3, Vector3)
	local s, co = math.sin(t), math.cos(t)
	return c + (F * s - UP * co) * r, F * co + UP * s
end

-- (in-plane forward offset, in-plane up offset, off-plane offset along the axle)
local function local3(c: Vector3, F: Vector3, p: Vector3): (number, number, number)
	local d = p - c
	return d:Dot(F), d.Y, d:Dot(F:Cross(UP))
end

function AirRideMath.wheelAngle(c: Vector3, F: Vector3, p: Vector3): number
	local u, w = local3(c, F, p)
	return math.atan2(u, -w)
end

-- distance from p to the circle: in-plane radial error combined with the off-plane offset
function AirRideMath.wheelDist(c: Vector3, F: Vector3, r: number, p: Vector3): number
	local u, w, off = local3(c, F, p)
	return math.sqrt((math.sqrt(u * u + w * w) - r) ^ 2 + off * off)
end

-- velocity with the axle component removed
function AirRideMath.inPlane(F: Vector3, v: Vector3): Vector3
	local A = F:Cross(UP)
	return v - A * v:Dot(A)
end

-- +1 if velocity v at p turns +t round the hub (under the hub moving forward = +1), else -1
function AirRideMath.wheelSpin(c: Vector3, F: Vector3, p: Vector3, v: Vector3): number
	local u, w = local3(c, F, p)
	return if u * v.Y - w * v:Dot(F) >= 0 then 1 else -1
end

function AirRideMath.wheelSpeed(entry: number, P: { MinSpeed: number, Boost: number }, maxSpeed: number): number
	return math.min(math.max(entry, P.MinSpeed) + P.Boost, maxSpeed)
end

function AirRideMath.wheelRelease(F: Vector3, t: number, spin: number, speed: number, up: number): Vector3
	local _, tan = AirRideMath.wheelPoint(Vector3.zero, F, 1, t)
	return RideMath.exitVelocity(tan * spin, speed, up)
end

-- self-recatch rule: the same wheel re-arms only after Recatch AND a ground touch after the release
function AirRideMath.rearmed(now: number, releasedAt: number, groundedAt: number, recatch: number): boolean
	return now - releasedAt >= recatch and groundedAt > releasedAt
end

---------------------------------------------------------------- glide

function AirRideMath.glideSpeed(flatSpeed: number, G: { MinSpeed: number, MaxSpeed: number }): number
	return math.clamp(flatSpeed, G.MinSpeed, G.MaxSpeed)
end

-- constant flight velocity: heading x speed, sinking at Sink
function AirRideMath.glideVelocity(heading: Vector3, speed: number, sink: number): Vector3
	return flat(heading).Unit * speed - UP * sink
end

-- exit velocity by reason: "jump" lifts by ReleaseUp, anything else keeps the glide velocity (no lift)
function AirRideMath.glideExit(heading: Vector3, speed: number, G: { Sink: number, ReleaseUp: number }, why: string): Vector3
	if why == "jump" then
		return flat(heading).Unit * speed + UP * G.ReleaseUp
	end
	return AirRideMath.glideVelocity(heading, speed, G.Sink)
end

-- blocked timer: grows while the body moved less than `frac` of the intended step, else resets
function AirRideMath.blockedTime(acc: number, moved: number, intended: number, dt: number, frac: number): number
	return if moved < intended * frac then acc + dt else 0
end

---------------------------------------------------------------- facing

-- yaw of a flat direction in Roblox's convention (CFrame.Angles(0, yaw, 0).LookVector = dir)
function AirRideMath.yawOf(dir: Vector3): number
	return math.atan2(-dir.X, -dir.Z)
end

local function wrapPi(a: number): number
	return (a + math.pi) % (2 * math.pi) - math.pi
end
AirRideMath.wrapPi = wrapPi

-- absolute flat angle between a facing and a direction, degrees
function AirRideMath.yawError(look: Vector3, dir: Vector3): number
	return math.deg(math.abs(wrapPi(AirRideMath.yawOf(flat(dir)) - AirRideMath.yawOf(flat(look)))))
end

function AirRideMath.withinYaw(dir: Vector3, look: Vector3, maxDeg: number): boolean
	return AirRideMath.yawError(look, dir) <= maxDeg
end

-- body yaw rate (rad/s about +Y) that follows a turning target: the target's own turn rate + gain x the error
AirRideMath.FaceGain = 15 -- 1/s: a 90 deg error falls under 15 deg in ~0.12 s
function AirRideMath.yawRate(look: Vector3, want: Vector3, prevWant: Vector3, dt: number, gain: number?): number
	local yw = AirRideMath.yawOf(want)
	local ff = if dt > 0 then wrapPi(yw - AirRideMath.yawOf(prevWant)) / dt else 0
	return ff + (gain or AirRideMath.FaceGain) * wrapPi(yw - AirRideMath.yawOf(flat(look)))
end

---------------------------------------------------------------- self-test (relative to Config)

function AirRideMath.selfTest(Config: any): string
	local P, G, R = Config.Pinwheel, Config.Glide, Config.Rides
	local function near(a: number, b: number, eps: number?): boolean
		return math.abs(a - b) <= (eps or 1e-4)
	end
	local function vnear(a: Vector3, b: Vector3): boolean
		return (a - b).Magnitude <= 1e-4
	end
	-- wheel geometry: bottom, forward point, angle round-trip, tangent perpendicular, matches a rotation about the axle
	local c, F, r = Vector3.new(3, 20, -4), Vector3.new(0, 0, -1), P.Radius
	local A = AirRideMath.axle(F)
	assert(vnear(A, Vector3.xAxis), "axle = forward x up")
	local p0, t0 = AirRideMath.wheelPoint(c, F, r, 0)
	assert(vnear(p0, c - UP * r) and vnear(t0, F), "bottom point moves forward")
	local p90 = AirRideMath.wheelPoint(c, F, r, math.pi / 2)
	assert(vnear(p90, c + F * r), "90 deg = forward of the hub")
	for _, t in { 0.3, 1.2, 2.5, -1.0 } do
		local p, tan = AirRideMath.wheelPoint(c, F, r, t)
		assert(near(AirRideMath.wheelAngle(c, F, p), t), "angle round-trip")
		assert(near(tan:Dot(p - c), 0) and near(tan.Magnitude, 1), "tangent")
		assert(vnear(p - c, CFrame.fromAxisAngle(A, t):VectorToWorldSpace(-UP * r)), "rotation about the axle (visual wheel)")
	end
	-- release table of the spec: position (R sin t fwd, R(1 - cos t) up), velocity v(cos t, sin t)
	local v = 38
	local rv = AirRideMath.wheelRelease(F, math.rad(60), 1, v, P.ReleaseUp)
	assert(near(rv:Dot(F), v * math.cos(math.rad(60))) and near(rv.Y, v * math.sin(math.rad(60)) + P.ReleaseUp), "release velocity")
	-- distance: on the circle 0, radial error, off-plane offset, both combined
	assert(near(AirRideMath.wheelDist(c, F, r, p0), 0), "dist on circle")
	assert(near(AirRideMath.wheelDist(c, F, r, p0 - UP * P.CatchRadius), P.CatchRadius), "dist radial")
	assert(near(AirRideMath.wheelDist(c, F, r, p0 + A * P.CatchRadius), P.CatchRadius), "dist off-plane")
	assert(near(AirRideMath.wheelDist(c, F, r, p0 + A * 3 - UP * 4), 5), "dist combined")
	-- spin sense + in-plane speed
	assert(AirRideMath.wheelSpin(c, F, p0, F * 30) == 1, "under the hub forward = +1")
	assert(AirRideMath.wheelSpin(c, F, c + UP * r, F * 30) == -1, "over the hub forward = -1")
	assert(vnear(AirRideMath.inPlane(F, F * 20 + A * 7 + UP * 3), F * 20 + UP * 3), "in-plane")
	-- ride speed: floor + boost, cap
	assert(near(AirRideMath.wheelSpeed(0, P, P.MaxSpeed), math.min(P.MinSpeed + P.Boost, P.MaxSpeed)), "speed floor")
	assert(AirRideMath.wheelSpeed(P.MaxSpeed * 2, P, P.MaxSpeed) == P.MaxSpeed, "speed cap")
	-- self-recatch: needs both the time and a ground touch after the release
	assert(not AirRideMath.rearmed(10 + P.Recatch, 10, 9, P.Recatch), "no ground touch: not armed")
	assert(not AirRideMath.rearmed(10 + P.Recatch * 0.5, 10, 10.1, P.Recatch), "too soon: not armed")
	assert(AirRideMath.rearmed(10 + P.Recatch, 10, 10.1, P.Recatch), "armed")
	-- glide: clamp, constant velocity, exits
	assert(AirRideMath.glideSpeed(0, G) == G.MinSpeed and AirRideMath.glideSpeed(1e3, G) == G.MaxSpeed, "glide clamp")
	local gv = AirRideMath.glideVelocity(Vector3.new(2, 5, 0), G.MinSpeed, G.Sink)
	assert(near(gv.X, G.MinSpeed) and near(gv.Y, -G.Sink) and near(gv.Z, 0), "glide velocity")
	assert(near(AirRideMath.glideExit(Vector3.xAxis, G.MinSpeed, G, "jump").Y, G.ReleaseUp), "glide jump exit")
	assert(vnear(AirRideMath.glideExit(Vector3.xAxis, G.MinSpeed, G, "time"), gv), "glide timed exit = glide velocity")
	assert(AirRideMath.blockedTime(0.05, 0.1, 1, 0.05, 0.3) > 0.05 and AirRideMath.blockedTime(0.05, 0.5, 1, 0.05, 0.3) == 0, "blocked")
	-- range of a full glide sits between MinSpeed and MaxSpeed x MaxTime
	assert(G.MinSpeed <= G.MaxSpeed and G.MaxTime > R.ExitLock and G.HangDrop < G.CatchRadius, "glide bounds")
	-- yaw: convention, error, gate, controller drives the error down and follows a turning target
	assert(vnear(CFrame.Angles(0, AirRideMath.yawOf(Vector3.new(1, 0, 1).Unit), 0).LookVector, Vector3.new(1, 0, 1).Unit), "yaw convention")
	assert(near(AirRideMath.yawError(Vector3.new(0, 0, -1), Vector3.new(1, 0, 0)), 90), "yaw error")
	local look = CFrame.Angles(0, AirRideMath.yawOf(Vector3.zAxis) + math.rad(G.MaxYaw * 0.5), 0).LookVector
	assert(AirRideMath.withinYaw(Vector3.zAxis, look, G.MaxYaw), "inside gate")
	assert(not AirRideMath.withinYaw(Vector3.new(1, 0, 1), Vector3.zAxis, G.MaxYaw), "45 deg is outside the gate")
	local yaw, wantYaw, dt = 0, math.rad(90), 1 / 60
	for _ = 1, math.ceil(0.2 / dt) do
		local prev = CFrame.Angles(0, wantYaw, 0).LookVector
		wantYaw += math.rad(300) * dt -- target turning like a ride at speed
		yaw += AirRideMath.yawRate(CFrame.Angles(0, yaw, 0).LookVector, CFrame.Angles(0, wantYaw, 0).LookVector, prev, dt) * dt
	end
	assert(math.deg(math.abs(wrapPi(wantYaw - yaw))) < 15, "facing within 15 deg after 0.2 s")
	assert(P.CatchRadius < P.Radius and P.MaxAngle >= 180 and P.MinSpeed <= P.MaxSpeed, "pinwheel bounds")
	return "[SelfTest] AirRideMath passed"
end

return AirRideMath
