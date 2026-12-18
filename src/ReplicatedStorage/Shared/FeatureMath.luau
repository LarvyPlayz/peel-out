--!strict
-- PEEL OUT Feature Library maths (docs/art-revamp2/feature-library.md): pure, deterministic functions of server time and Config,
-- shared by the client feature modules (StarterPlayerScripts/FeatureLib/*) and the map tools. Every timed feature reads
-- workspace:GetServerTimeNow() through these, so all clients agree on where a moving thing is.

local Config = require(script.Parent:WaitForChild("Config") :: ModuleScript)

local FeatureMath = {}

-- Convert impact speed to the equivalent rising speed under asymmetric gravity.
-- A return from the pad's own apex cannot add energy on the next bounce.
function FeatureMath.trampoline(base: number, impact: number): number
	local j = Config.Jump
	local recovered = math.abs(impact) * math.sqrt(j.Gravity / j.FallGravity) * 0.96
	return math.max(base, math.min(94, recovered))
end

-- position in a repeating cycle: 0 <= result < period (offset shifts this instance's phase)
function FeatureMath.cycle(now: number, period: number, offset: number?): number
	return (now + (offset or 0)) % period
end

-- Timed Plank: extension 0 (in) .. 1 (out) and whether the "about to retract" tell is showing.
-- Cycle: out for OutTime, retract over MoveTime, in for the rest, extend over MoveTime (ends at the cycle end).
function FeatureMath.timedOut(now: number, offset: number?): (number, boolean)
	local T = (Config :: any).Features.Timed
	local t = FeatureMath.cycle(now, T.Period, offset)
	if t < T.OutTime then
		return 1, t > T.OutTime - T.Tell
	elseif t < T.OutTime + T.MoveTime then
		return 1 - (t - T.OutTime) / T.MoveTime, true
	elseif t < T.Period - T.MoveTime then
		return 0, false
	end
	return (t - (T.Period - T.MoveTime)) / T.MoveTime, false
end

-- Pendulum angle (radians) about its pivot; amp in degrees (default Config), period s
function FeatureMath.pendulum(now: number, ampDeg: number?, period: number?, offset: number?): number
	local P = (Config :: any).Features.Pendulum
	local T = period or P.Period
	return math.rad(ampDeg or P.AmpDeg) * math.sin(2 * math.pi * FeatureMath.cycle(now, T, offset) / T)
end

-- Geyser phase: "idle" | "tell" | "erupt" (erupt = the last Erupt seconds of the cycle, tell just before it)
function FeatureMath.geyser(now: number, offset: number?): string
	local G = (Config :: any).Features.Geyser
	local t = FeatureMath.cycle(now, G.Period, offset)
	if t >= G.Period - G.Erupt then
		return "erupt"
	elseif t >= G.Period - G.Erupt - G.Tell then
		return "tell"
	end
	return "idle"
end

-- Soft Bounce (mushroom): rebound speed scales with the landing speed
function FeatureMath.softBounce(vyIn: number): number
	local S = (Config :: any).Features.Soft
	return math.clamp(S.Restitution * math.abs(vyIn), S.MinUp, S.MaxUp)
end

-- Tilt Raft: target tilt (degrees, signed) for a rider `off` studs from the hinge along the tilt axis
function FeatureMath.tilt(off: number): number
	local T = (Config :: any).Features.Tilt
	return math.clamp(off * T.DegPerStud, -T.MaxDeg, T.MaxDeg)
end

-- Flat speed after `t` s of free flight under Movement's v6 air drag (no input): no drag at/below CruiseFloor, above it
-- speed *= e^(-OverspeedDecay t) until it reaches the floor. Returns (speed, distance).
local function dragged(v0: number, t: number): (number, number)
	local floor, k = Config.Air.CruiseFloor, Config.Air.OverspeedDecay
	if v0 <= floor then
		return v0, v0 * t
	end
	local tf = math.log(v0 / floor) / k -- time to decay to the floor
	if t <= tf then
		return v0 * math.exp(-k * t), v0 * (1 - math.exp(-k * t)) / k
	end
	return floor, v0 * (1 - math.exp(-k * tf)) / k + floor * (t - tf)
end

-- Banana Cannon: launch velocity from `from` that lands on `to` after an apex `apex` studs above the higher end, flown on
-- Movement's v6 air (rise Jump.Gravity, fall Jump.FallGravity, drag above CruiseFloor). Returns (velocity, flight time).
function FeatureMath.cannon(from: Vector3, to: Vector3, apex: number?): (Vector3, number)
	local J = Config.Jump
	local h = (apex or (Config :: any).Features.Cannon.Apex) + math.max(0, to.Y - from.Y)
	local vy = math.sqrt(2 * J.Gravity * h)
	local tUp = vy / J.Gravity
	local drop = from.Y + h - to.Y
	-- fall under FallGravity, capped at MaxFall
	local tCap = J.MaxFall / J.FallGravity
	local dCap = 0.5 * J.FallGravity * tCap * tCap
	local tDown = if drop <= dCap then math.sqrt(2 * drop / J.FallGravity) else tCap + (drop - dCap) / J.MaxFall
	local T = tUp + tDown
	local flat = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	local dist = flat.Magnitude
	-- invert dragged(v0, T).distance = dist (monotonic in v0): bisection
	local lo, hi = 0, Config.Momentum.MaxSpeed
	for _ = 1, 40 do
		local mid = (lo + hi) / 2
		local _, d = dragged(mid, T)
		if d < dist then
			lo = mid
		else
			hi = mid
		end
	end
	local dir = if dist > 1e-3 then flat.Unit else Vector3.zero
	return dir * hi + Vector3.new(0, vy, 0), T
end

-- Fixed-tick replay of Movement's v6 air (no input) for the self-test: where a launch lands at height `floorY`.
local function fly(p: Vector3, v: Vector3, floorY: number): Vector3
	local J, dt = Config.Jump, Config.Ground.Tick
	local hv, vy = Vector3.new(v.X, 0, v.Z), v.Y
	for _ = 1, 60 * 20 do
		local g = if vy < 0 then J.FallGravity else J.Gravity
		vy = math.max(vy - g * dt, -J.MaxFall)
		local s = hv.Magnitude
		if s > Config.Air.CruiseFloor then
			hv = hv.Unit * math.max(Config.Air.CruiseFloor, s * math.exp(-Config.Air.OverspeedDecay * dt))
		end
		p += (hv + Vector3.new(0, vy, 0)) * dt
		if vy < 0 and p.Y <= floorY then
			return p
		end
	end
	return p
end

function FeatureMath._selfTest(): string
	local F = (Config :: any).Features
	assert(F, "Config.Features exists")
	-- cannon: three arcs (flat, up, down) land within 2 studs of the target on the replayed v6 air
	for _, c in { { Vector3.zero, Vector3.new(60, 0, 0) }, { Vector3.zero, Vector3.new(0, 18, -70) }, { Vector3.new(0, 30, 0), Vector3.new(45, 0, 45) } } do
		local v, T = FeatureMath.cannon(c[1], c[2])
		assert(T > 0 and Vector3.new(v.X, 0, v.Z).Magnitude <= Config.Momentum.MaxSpeed + 1e-6, "cannon speed within MaxSpeed")
		local land = fly(c[1], v, c[2].Y)
		local miss = Vector3.new(land.X - c[2].X, 0, land.Z - c[2].Z).Magnitude
		assert(miss < 2, ("cannon arc lands %.2f off"):format(miss))
	end
	-- timed plank: fully out at cycle start, fully in mid-way, tell before retracting, continuous at the seams
	local T = F.Timed
	assert(T.OutTime + 2 * T.MoveTime < T.Period and T.Tell <= T.OutTime, "timed plank cycle fits")
	assert(FeatureMath.timedOut(0) == 1 and FeatureMath.timedOut(T.OutTime + T.MoveTime + 0.01) == 0, "timed plank out / in")
	local _, tell = FeatureMath.timedOut(T.OutTime - T.Tell / 2)
	assert(tell, "timed plank tells before it retracts")
	assert(math.abs(FeatureMath.timedOut(T.Period - 1e-4) - 1) < 1e-3, "timed plank extends back by the cycle end")
	local spring = FeatureMath.trampoline
	assert(spring(48, 0) == 48 and spring(48, -30) == 48)
	assert(spring(48, -90) > 65 and spring(48, -200) == 94)
	local v = spring(48, -90)
	assert(spring(48, -v * math.sqrt(Config.Jump.FallGravity / Config.Jump.Gravity)) <= v)
	-- geyser: tell precedes erupt
	local G = F.Geyser
	assert(FeatureMath.geyser(G.Period - G.Erupt - G.Tell / 2) == "tell" and FeatureMath.geyser(G.Period - G.Erupt / 2) == "erupt"
		and FeatureMath.geyser(0) == "idle", "geyser phases")
	-- pendulum: zero at 0 / half period, amplitude at a quarter
	local P = F.Pendulum
	assert(math.abs(FeatureMath.pendulum(P.Period / 4) - math.rad(P.AmpDeg)) < 1e-6, "pendulum amplitude")
	-- soft bounce clamps; tilt clamps
	assert(FeatureMath.softBounce(0) == F.Soft.MinUp and FeatureMath.softBounce(1e4) == F.Soft.MaxUp, "soft bounce clamp")
	assert(FeatureMath.tilt(1e4) == F.Tilt.MaxDeg and FeatureMath.tilt(-1e4) == -F.Tilt.MaxDeg, "tilt clamp")
	-- crumble: the tell (shake) is at least the reaction time the Fair rule asks for
	assert(F.Crumble.ShakeTime >= 0.4, "crumble shakes before it drops")
	return "cannon / timed / geyser / pendulum / soft / tilt"
end

return FeatureMath
