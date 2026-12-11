--!strict
-- Pure per-tick movement math (no instances, no state). Movement.client runs it at a fixed Config.Ground.Tick.
-- Model (inferred from the reference readouts, see docs/movement-v6-port.md): accelerate along the wish
-- direction only up to the cap ("projection"), then exponential drag. The readout is the post-drag speed,
-- so a sprint cap of 36.64 reads 30.00 and a sustained turn reads higher, because v.wish < |v| leaves room to add.

local MoveMath = {}

type Opts = { cap: number?, accel: number?, res: number?, old: boolean?, v0: Vector3? } -- selfTest run options

-- v += wishDir * min(accel*dt, cap - v.wishDir) when positive. wish may be shorter than 1 (analog): it scales the cap.
function MoveMath.accelerate(v: Vector3, wish: Vector3, cap: number, accel: number, dt: number): Vector3
	local m = math.min(wish.Magnitude, 1)
	if m < 0.01 then
		return v
	end
	local dir = wish.Unit
	local add = cap * m - v:Dot(dir)
	if add <= 0 then
		return v
	end
	return v + dir * math.min(accel * dt, add)
end

-- one ground tick: projection, then exponential drag. `heading` is a low-passed travel direction (time constant tau,
-- Vector3.zero = unseeded): acceleration may not raise speed along it past the cap, so alternating wish directions
-- (A/D taps, camera wiggle) net nothing, while a steady turn outruns the heading and keeps its full turn bonus.
function MoveMath.groundTick(
	v: Vector3,
	wish: Vector3,
	cap: number,
	accel: number,
	resistance: number,
	dt: number,
	heading: Vector3,
	tau: number
): (Vector3, Vector3)
	local s = v.Magnitude
	if s > 1 then
		heading = heading:Lerp(v / s, 1 - math.exp(-dt / tau))
	end
	local v2 = MoveMath.accelerate(v, wish, cap, accel, dt)
	if heading.Magnitude > 0.001 then
		local hu = heading.Unit
		-- max(): never cuts overspeed you already carry (landing 47 -> 38.5 -> 31.5 -> 30 is unchanged)
		local over = v2:Dot(hu) - math.max(cap * math.min(wish.Magnitude, 1), v:Dot(hu))
		if over > 0 then
			v2 -= hu * over
		end
	end
	return v2 * math.exp(-resistance * dt), heading
end

-- air input (measured in the reference): full accel along the wish every tick, then clamp to
-- max(speed at tick start, cap). Steers up to ~90° per jump, never adds speed; back brakes, then reverses to cap.
function MoveMath.airAccel(v: Vector3, wish: Vector3, _fwd: Vector3, cap: number, accel: number, dt: number): Vector3
	local m = math.min(wish.Magnitude, 1)
	if m < 0.01 then
		return v
	end
	local lim = math.max(v.Magnitude, cap * m)
	v += wish.Unit * (accel * m * dt)
	return if v.Magnitude > lim then v.Unit * lim else v
end

-- air overspeed drag: none at/below floor, exponential above it (the last tick may dip just under the floor, then it holds)
function MoveMath.airDrag(v: Vector3, floor: number, k: number, dt: number): Vector3
	if v.Magnitude <= floor then
		return v
	end
	return v * math.exp(-k * dt)
end

-- turn speed while sliding: the part of the wish perpendicular to the slide's ENTRY direction bends travel at
-- `accel`, speed unchanged. Measured against the entry (not the current) direction, so holding A/D turns at most 90 deg
-- off the entry line instead of circling.
function MoveMath.steer(dir: Vector3, speed: number, wish: Vector3, accel: number, dt: number, entry: Vector3): Vector3
	if wish.Magnitude < 0.1 or speed < 0.5 then
		return dir
	end
	local w = wish.Unit
	local perp = w - entry * w:Dot(entry)
	local bent = dir * speed + perp * (accel * dt)
	return if bent.Magnitude > 0.01 then bent.Unit else dir
end

-- Reference wall kick. v: full 3D velocity before the kick, n: the wall's unit contact normal, back: the camera's 3D
-- backward axis (CFrame.ZVector = -LookVector). Order: project v onto the wall plane (speed into or away from the wall
-- is dropped, along-wall speed kept), add n * KickOut, add back * CameraImpulse when back . n > CameraDot (strictly:
-- you are looking at the wall, the bonus throws you off it), then SET vy = KickUp last (camera pitch never adds height).
function MoveMath.wallKick(v: Vector3, n: Vector3, back: Vector3, WJ: any): Vector3
	local h = v - n * v:Dot(n) + n * WJ.KickOut
	if back:Dot(n) > WJ.CameraDot then
		h += back * WJ.CameraImpulse
	end
	return Vector3.new(h.X, WJ.KickUp, h.Z)
end

-- previous-kick gates (strict <, as in the reference): a kick needs n . lastN < 0.66, a wall slide < 0.9
function MoveMath.kickAllowed(n: Vector3, lastN: Vector3?, WJ: any): boolean
	return lastN == nil or n:Dot(lastN) < WJ.SameFaceDot
end
function MoveMath.slideAllowed(n: Vector3, lastKickN: Vector3?, WJ: any): boolean
	return lastKickN == nil or n:Dot(lastKickN) < WJ.SlidePrevDot
end

export type Contact = { part: any, n: Vector3, raw: Vector3, dist: number, kickable: boolean } -- one wall face touching the body (n flat, raw = contact normal)

-- the wall you push into hardest (lowest n . into); within 0.01 the nearer face wins, so into = 0 picks the nearest.
-- kickableOnly skips faces you may not kick. nil when nothing qualifies.
function MoveMath.pickWall(contacts: { Contact }, into: Vector3, kickableOnly: boolean): Contact?
	local best: Contact?, bestDot = nil, math.huge
	for _, c in contacts do
		if c.kickable or not kickableOnly then
			local d = c.n:Dot(into)
			if best == nil or d < bestDot - 0.01 or (d <= bestDot + 0.01 and c.dist < best.dist) then
				best, bestDot = c, d
			end
		end
	end
	return best
end

export type WallSlide = { ticks: number, n: Vector3, used: Vector3? } -- hang ticks left, its wall, last face that hung

-- One air tick of the reference wall slide; returns the new vy. walls: normals of every face in contact this tick.
-- Holds vy >= -SlideSpeed for SlideTicks while falling on a wall; ends early when input pushes away (wish . N >
-- SlideEscapeDot) or the hang's own face is lost (no contact within SlidePrevDot of it; another wall doesn't count). Not on the face you just kicked (N . lastKickN < SlidePrevDot), once per face per
-- airtime (`used`, cleared on landing; inferred), and never on `legacy` (swing-ring release) arcs.
function MoveMath.wallSlideTick(ws: WallSlide, walls: { Vector3 }, vy: number, wish: Vector3, lastKickN: Vector3?, legacy: boolean, WJ: any): number
	if ws.ticks > 0 then
		local onFace = false
		for _, n in walls do
			if n:Dot(ws.n) > WJ.SlidePrevDot then
				onFace = true
				break
			end
		end
		if not onFace or wish:Dot(ws.n) > WJ.SlideEscapeDot then
			ws.ticks = 0
			return vy
		end
		ws.ticks -= 1
		return math.max(vy, -WJ.SlideSpeed)
	end
	if vy >= 0 or legacy then
		return vy
	end
	for _, n in walls do
		if
			wish:Dot(n) <= WJ.SlideEscapeDot
			and MoveMath.slideAllowed(n, lastKickN, WJ)
			and (ws.used == nil or n:Dot(ws.used :: Vector3) < WJ.SlidePrevDot)
		then
			ws.ticks, ws.n, ws.used = WJ.SlideTicks - 1, n, n
			return math.max(vy, -WJ.SlideSpeed)
		end
	end
	return vy
end

-- Reference monkey-bar hop: flat velocity x 0.9, vy set, plus camera look x impulse. cross: the bar's flat crossing
-- axis (trigger LookVector; the bar runs along local X). Hops only when |flat dir . cross| > MaxApproachDot (strictly);
-- no flat speed, or travelling along the bar, is refused.
function MoveMath.barHop(v: Vector3, cross: Vector3, cam: Vector3, MB: any): Vector3?
	local h = Vector3.new(v.X, 0, v.Z)
	if h.Magnitude < 0.01 or math.abs(h.Unit:Dot(cross)) <= MB.MaxApproachDot then
		return nil
	end
	return h * MB.FlatVelMult + Vector3.new(0, MB.Up, 0) + cam * MB.CameraImpulse
end

-- Self-check against the reference readouts and the fairness rules (run from Studio: require(MoveMath).selfTest(Config)).
-- Every number below runs the real groundTick / airAccel / airDrag above; `old` is the pre-fix ground tick for comparison.
function MoveMath.selfTest(Config: any): string
	local Gd, Air, Jump, Ice = Config.Ground, Config.Air, Config.Jump, Config.Ice
	local dt, tau = Gd.Tick, Gd.HeadingTau
	local sCap, sAcc, res = Gd.SprintCap, Gd.Accel * Gd.SprintAccelMult, Gd.Resistance
	local report = {}
	local function near(a: number, b: number, tol: number, what: string)
		assert(math.abs(a - b) <= tol, string.format("%s: got %.3f, want %.3f +- %.3f", what, a, b, tol))
	end
	local function dirAt(deg: number): Vector3
		local r = math.rad(deg)
		return Vector3.new(math.sin(r), 0, math.cos(r))
	end
	-- ground run from v0 (heading unseeded, as after a landing); wishAt(i) gives the wish for tick i
	local function run(wishAt: (number) -> Vector3, n: number, o: Opts?): (Vector3, Vector3, { number })
		local cap, accel, r = (o and o.cap) or sCap, (o and o.accel) or sAcc, (o and o.res) or res
		local v, pos, h, seq = (o and o.v0) or Vector3.zero, Vector3.zero, Vector3.zero, {}
		for i = 1, n do
			local w = wishAt(i)
			if o and o.old then
				v = MoveMath.accelerate(v, w, cap, accel, dt) * math.exp(-r * dt)
			else
				v, h = MoveMath.groundTick(v, w, cap, accel, r, dt, h, tau)
			end
			pos += v * dt
			seq[i] = v.Magnitude
		end
		return v, pos, seq
	end
	local function straight(_: number): Vector3
		return Vector3.zAxis
	end
	local function turning(degPerS: number, hold: number?): (number) -> Vector3
		return function(i: number): Vector3
			local k = hold or 1
			return dirAt(degPerS * (math.floor((i - 1) / k) * k + 1) * dt)
		end
	end

	-- startup and readouts
	local vS, _, seq = run(straight, 120)
	near(vS.Magnitude, 30.00, 0.02, "sprint readout")
	near(run(straight, 120, { cap = Gd.WalkCap, accel = Gd.Accel }).Magnitude, 20.00, 0.02, "walk readout")
	near(run(straight, 120, { cap = sCap * 1.25, accel = sAcc * 1.25 }).Magnitude, 37.5, 0.03, "speed x1.25 readout")
	near(seq[1], 12.5, 0.15, "rest tick 1")
	near(seq[2], 22.7, 0.15, "rest tick 2")
	near(seq[3], 30.0, 0.05, "rest tick 3")

	-- carry: landing overspeed snaps back in 3 ticks, with or without a stale heading; never cut below the old model
	local land = { v0 = Vector3.new(0, 0, 47) }
	local _, _, ls = run(straight, 3, land)
	near(ls[1], 38.48, 0.05, "landing tick 1")
	near(ls[2], 31.50, 0.05, "landing tick 2")
	near(ls[3], 30.00, 0.05, "landing tick 3")
	do
		local v2 = MoveMath.groundTick(Vector3.new(0, 0, 47), Vector3.zAxis, sCap, sAcc, res, dt, Vector3.zAxis, tau)
		near(v2.Magnitude, 38.48, 0.05, "landing tick 1, seeded heading")
		-- diagonal landing with the heading still on the old line: identical to the unclamped model
		local v0 = dirAt(40) * 47
		local along = function(_: number): Vector3
			return dirAt(40)
		end
		local a, b = run(along, 6, { v0 = v0 }), run(along, 6, { v0 = v0, old = true })
		near((a - b).Magnitude, 0, 0.001, "diagonal landing carry")
	end

	-- genuine turns keep their bonus and still grow with turn rate (60 fps); 720 deg/s builds ~1 tick later than before
	local want = { [180] = 30.82, [360] = 33.03, [540] = 36.10, [720] = 39.46 }
	local prev, turnTxt = 0, {}
	for _, rate in { 180, 360, 540, 720 } do
		local got = run(turning(rate), 240).Magnitude
		near(got, want[rate], 0.05, rate .. " deg/s turn")
		assert(got > prev, "turn bonus must grow with rate")
		prev = got
		table.insert(turnTxt, string.format("%.2f", got))
	end
	local _, _, ts = run(turning(720), 10)
	assert(ts[10] >= 35.5, string.format("720 deg/s too slow to build: %.2f at tick 10 (old model: 35.5 at tick 8)", ts[10]))
	local t30 = run(turning(720, 2), 240).Magnitude -- 30 fps: wish held 2 ticks
	-- a 90 deg corner (1 s north, then east) follows the old path within a few tenths of a stud
	do
		local corner = function(i: number): Vector3
			return if i <= 60 then Vector3.zAxis else Vector3.xAxis
		end
		local _, p1 = run(corner, 120)
		local _, p0 = run(corner, 120, { old = true })
		assert((p1 - p0).Magnitude < 0.3, string.format("corner path moved %.2f studs", (p1 - p0).Magnitude))
	end

	-- A/D switch at sprint (W+D 120 ticks, then W+A): reference speed bump peaks 3 ticks after the switch
	local _, _, sw = run(function(i: number): Vector3
		return dirAt(if i <= 120 then 45 else -45)
	end, 130)
	near(sw[123], 34.22, 0.05, "switch bump tick 3")
	near(sw[126], 31.33, 0.05, "switch bump tick 6")
	near(sw[129], 30.41, 0.05, "switch bump tick 9")
	-- steady +-45 deg alternation every 15 ticks (0.25 s taps): lateral swing 3.78 studs (1.24 reference units)
	local swing = 0
	do
		local v, h, x, lo, hi = Vector3.zero, Vector3.zero, 0, math.huge, -math.huge
		for i = 1, 600 do
			v, h = MoveMath.groundTick(v, dirAt(if (i - 1) // 15 % 2 == 0 then 45 else -45), sCap, sAcc, res, dt, h, tau)
			x += v.X * dt
			if i > 300 then
				lo, hi = math.min(lo, x), math.max(hi, x)
			end
		end
		swing = hi - lo
		near(swing, 3.78, 0.1, "tap swing")
	end

	-- wiggle: no input pattern beats running straight (net displacement over 10 s, any direction)
	local N = 600
	local _, straightPos = run(straight, N)
	local base = straightPos.Magnitude
	local function gain(wishAt: (number) -> Vector3, o: Opts?, b: number?): number
		local _, p = run(wishAt, N, o)
		return p.Magnitude / (b or base)
	end
	local worst, worstOld, worstWhat = 0, 0, ""
	for _, amp in { 20, 30, 45, 60 } do
		for _, hz in { 2, 4, 6, 8, 10, 15, 30 } do
			for _, square in { false, true } do
				for hold = 1, 3 do
					local f = function(i: number): Vector3
						local t = (math.floor((i - 1) / hold) * hold + 1) * dt
						local x = math.sin(2 * math.pi * hz * t + 0.3)
						return dirAt(amp * (if square then (if x >= 0 then 1 else -1) else x))
					end
					local g = gain(f)
					if g > worst then
						worst, worstWhat = g, string.format("%s +-%d deg %d Hz hold %d", if square then "square" else "sine", amp, hz, hold)
					end
					worstOld = math.max(worstOld, gain(f, { old = true }))
				end
			end
		end
	end
	assert(worst <= 1.005, string.format("wiggle gains %.2f%% (%s)", (worst - 1) * 100, worstWhat))
	local function cycle(pattern: { number }): (number) -> Vector3
		return function(i: number): Vector3
			return dirAt(pattern[(i - 1) % #pattern + 1])
		end
	end
	local macro = gain(cycle({ 110, 5 }))
	local six = gain(cycle({ 76, -49, -46, -51, 78, 67 }))
	assert(macro <= 1.01 and six <= 1.01, string.format("tick macros gain %.2f%% / %.2f%%", (macro - 1) * 100, (six - 1) * 100))
	-- adversarial: hill-climb periodic per-tick sequences (fixed seed, so a failure reproduces)
	local rng = Random.new(6)
	local best = 0
	for _ = 1, 6 do
		local pattern = {}
		for k = 1, rng:NextInteger(2, 8) do
			pattern[k] = rng:NextNumber(-120, 120)
		end
		local cur = gain(cycle(pattern))
		for _ = 1, 40 do
			local k = rng:NextInteger(1, #pattern)
			local old = pattern[k]
			pattern[k] = math.clamp(old + rng:NextNumber(-40, 40), -180, 180)
			local g = gain(cycle(pattern))
			if g >= cur then
				cur = g
			else
				pattern[k] = old
			end
		end
		best = math.max(best, cur)
	end
	assert(best <= 1.01, string.format("hill-climbed wiggle gains %.2f%%", (best - 1) * 100))

	-- ice: same rule at the ice cap (W held, A/D tapped at 2 Hz is easy by hand)
	local iceO = { cap = sCap * Ice.TopSpeedMult, accel = sAcc * Ice.AccelMult, res = res * Ice.ResistanceMult }
	local iceTop = run(straight, 1200, iceO).Magnitude
	near(iceTop, 43.1, 0.05, "ice sprint readout")
	local _, iceStraight = run(straight, 1200, iceO)
	local iceWorst = 0
	for _, hz in { 1, 2, 4, 8 } do
		local f = function(i: number): Vector3
			return dirAt(if math.sin(2 * math.pi * hz * i * dt) >= 0 then 45 else -45)
		end
		local _, p = run(f, 1200, iceO)
		iceWorst = math.max(iceWorst, p.Magnitude / iceStraight.Magnitude)
	end
	assert(iceWorst <= 1.005, string.format("ice wiggle gains %.2f%%", (iceWorst - 1) * 100))

	-- jump: apex and flat air time under the configured gravities
	local vy, y, airT, apex = math.sqrt(2 * Jump.Gravity * Jump.Height), 0, 0, 0
	repeat
		vy -= (if vy < 0 then Jump.FallGravity else Jump.Gravity) * dt
		y += vy * dt
		airT += dt
		apex = math.max(apex, y)
	until y <= 0
	near(apex, 4.886, 0.25, "jump apex")
	near(airT, 0.727, 0.03, "jump air time")
	local hopTicks = math.round(airT / dt)

	-- air: W hold at sprint speed keeps it, back brakes, overspeed decays to the floor
	local function airTick(v: Vector3, wish: Vector3, fwd: Vector3): Vector3
		v = MoveMath.airAccel(v, wish, fwd, Air.WishCap, Air.Accel, dt)
		return MoveMath.airDrag(v, Air.CruiseFloor, Air.OverspeedDecay, dt)
	end
	local Z = Vector3.zAxis
	near(airTick(Vector3.new(0, 0, 30), Z, Z).Magnitude, 30, 0.001, "air W hold")
	near(30 - airTick(Vector3.new(0, 0, 30), -Z, Z).Magnitude, Air.Accel * dt, 0.001, "air brake")
	local o = Vector3.new(0, 0, 47)
	for _ = 1, hopTicks do
		o = airTick(o, Z, Z)
	end
	assert(o.Magnitude < 47 and o.Magnitude >= Air.CruiseFloor, string.format("air overspeed carry %.2f", o.Magnitude))
	local standing = Vector3.zero
	for _ = 1, hopTicks do
		standing = airTick(standing, Z, Z)
	end
	near(standing.Magnitude, Air.WishCap, 0.01, "standing jump drift")
	-- W held must not block A/D: with fwd = +Z, A (left) is +X; W+A is the keyboard diagonal
	local wa, aOnly, standWA = Vector3.new(0, 0, 30), Vector3.new(0, 0, 30), Vector3.zero
	local diag = Vector3.new(1, 0, 1).Unit
	for _ = 1, hopTicks do
		wa, aOnly, standWA = airTick(wa, diag, Z), airTick(aOnly, Vector3.xAxis, Z), airTick(standWA, diag, Z)
	end
	local aDeg, waDeg = math.deg(math.atan2(aOnly.X, aOnly.Z)), math.deg(math.atan2(wa.X, wa.Z))
	near(aDeg, 83.8, 1.5, "air A-hold heading")
	near(aOnly.Magnitude, 30, 0.01, "air A-hold speed")
	near(waDeg, 42.4, 1.5, "air W+A heading")
	near(wa.Magnitude, 30, 0.01, "air W+A speed")
	local back = Vector3.new(0, 0, 30)
	for _ = 1, hopTicks do
		back = airTick(back, -Z, Z)
	end
	near(back.Z, -Air.WishCap, 0.01, "air S-hold reverses to cap")
	assert(
		standWA.Magnitude <= Air.WishCap + 0.01,
		string.format("standing W+A %.2f", standWA.Magnitude)
	)
	-- greedy best strafe angle every tick, for one hop and six chained (buffered hops skip ground drag)
	local function strafe(v: Vector3, ticks: number): Vector3
		for _ = 1, ticks do
			local bestV, yaw = v, math.deg(math.atan2(v.X, v.Z))
			for a = -180, 179, 2 do
				local d = dirAt(yaw + a)
				local c = airTick(v, d, d)
				if c.Magnitude > bestV.Magnitude then
					bestV = c
				end
			end
			v = bestV
		end
		return v
	end
	local oneHop = strafe(Vector3.new(0, 0, 30), hopTicks).Magnitude
	local sixHops = strafe(Vector3.new(0, 0, 30), hopTicks * 6).Magnitude
	-- reference air strafes: gain is allowed, but AirResistance must keep chained hops bounded
	assert(oneHop <= 30.01 and sixHops <= 30.01, string.format("air strafe pumps: %.2f / %.2f", oneHop, sixHops))

	-- wall kick (reference formula) and its strict thresholds
	local WJ, MB = Config.WallJump, Config.MonkeyBar
	local wallN, level = Vector3.xAxis, Vector3.zAxis -- wall on our -X side, camera level along the wall
	local alongBack = -level -- ZVector of a camera looking along the wall: back . n = 0
	local k30 = MoveMath.wallKick(Vector3.new(0, -5, 30), wallN, alongBack, WJ)
	near(Vector3.new(k30.X, 0, k30.Z).Magnitude, math.sqrt(30 ^ 2 + WJ.KickOut ^ 2), 0.01, "kick along wall 30")
	near(k30.Y, WJ.KickUp, 0.001, "kick vy")
	near(k30.X, WJ.KickOut, 0.001, "kick out (not cut while running along)")
	near(MoveMath.wallKick(Vector3.zero, wallN, alongBack, WJ).Magnitude, math.sqrt(WJ.KickOut ^ 2 + WJ.KickUp ^ 2), 0.01, "standstill kick")
	-- projection: speed into the wall and speed already away from it are both replaced by exactly KickOut
	local kin = MoveMath.wallKick(Vector3.new(-20, -5, 30), wallN, alongBack, WJ)
	near(kin.X, WJ.KickOut, 0.001, "kick into wall: out = KickOut")
	near(kin.Z, 30, 0.001, "kick into wall: along kept")
	near(MoveMath.wallKick(Vector3.new(15, 0, 30), wallN, alongBack, WJ).X, WJ.KickOut, 0.001, "coyote kick drifting away: no stacking")
	-- footage pairs (k = 3.0535): 44.65, 47.81, 32.40 at the reference KickOut 24.43; the owner's +7.5% raises them
	for _, e in { 37.38, 41.10, 21.28 } do
		local kk = MoveMath.wallKick(Vector3.new(0, 0, e), wallN, alongBack, WJ)
		near(Vector3.new(kk.X, 0, kk.Z).Magnitude, math.sqrt(e ^ 2 + WJ.KickOut ^ 2), 0.02, "kick entry " .. e)
	end
	near(MoveMath.wallKick(Vector3.new(0, 10, 20), wallN, alongBack, WJ).Y, WJ.KickUp, 0.001, "kick sets vy while rising")
	local function backAt(d: number): Vector3 -- unit back axis with back . wallN = d
		return Vector3.new(d, 0, math.sqrt(1 - d * d))
	end
	local noBonus = MoveMath.wallKick(Vector3.zero, wallN, backAt(0.499), WJ)
	local bonus = MoveMath.wallKick(Vector3.zero, wallN, backAt(0.501), WJ)
	near(noBonus.X, WJ.KickOut, 0.001, "back dot 0.499: no bonus")
	assert(bonus.X > WJ.KickOut + 9 and bonus.Z > 15, "back dot 0.501: bonus")
	local facing = MoveMath.wallKick(Vector3.zero, wallN, wallN, WJ) -- looking straight at the wall
	near(facing.X, WJ.KickOut + WJ.CameraImpulse, 0.001, "facing the wall: 42.75 out")
	near(MoveMath.wallKick(Vector3.zero, wallN, -wallN, WJ).X, WJ.KickOut, 0.001, "looking away: no bonus")
	local pitched = (wallN + Vector3.new(0, 1.6, 0)).Unit -- facing the wall, pitched ~60 deg
	near(MoveMath.wallKick(Vector3.zero, wallN, pitched, WJ).Y, WJ.KickUp, 0.001, "pitched camera: vy still KickUp")
	near(MoveMath.wallKick(Vector3.zero, wallN, -pitched, WJ).Y, WJ.KickUp, 0.001, "pitched away: vy still KickUp")
	local cosA = 0.66
	assert(not MoveMath.kickAllowed(wallN, Vector3.new(cosA, 0, math.sqrt(1 - cosA * cosA)), WJ), "kick dot 0.66 refused")
	assert(MoveMath.kickAllowed(wallN, Vector3.new(0.659, 0, math.sqrt(1 - 0.659 ^ 2)), WJ), "kick dot 0.659 allowed")
	assert(MoveMath.kickAllowed(wallN, nil, WJ) and MoveMath.kickAllowed(wallN, -wallN, WJ), "first kick / opposite wall")
	assert(not MoveMath.slideAllowed(wallN, Vector3.new(0.901, 0, math.sqrt(1 - 0.901 ^ 2)), WJ), "slide dot 0.901 refused")
	assert(MoveMath.slideAllowed(wallN, Vector3.new(0.899, 0, math.sqrt(1 - 0.899 ^ 2)), WJ), "slide dot 0.899 allowed")
	-- wall slide: falling onto a wall holds vy at -SlideSpeed for exactly SlideTicks, then gravity resumes
	local function slideRun(opt: { wish: Vector3?, lastKick: Vector3?, legacy: boolean?, contactTicks: number?, ws: WallSlide? }): (number, WallSlide)
		local ws = opt.ws or { ticks = 0, n = Vector3.zero, used = nil }
		local fall, held = -20, 0
		for i = 1, 40 do
			local before = fall - Jump.FallGravity * dt
			fall = MoveMath.wallSlideTick(ws, if i <= (opt.contactTicks or 40) then { wallN } else {}, before, opt.wish or Vector3.zero,
				opt.lastKick, opt.legacy or false, WJ)
			if fall > before then
				held += 1
			end
		end
		return held, ws
	end
	local held, ws1 = slideRun({})
	assert(held == WJ.SlideTicks, "wall slide holds " .. held .. " ticks")
	assert(slideRun({ ws = ws1 }) == 0, "same face does not hang twice in one airtime")
	-- (Vector3 is float32: 0.4 itself rounds to 0.40000001, so the boundary is probed at 0.399 / 0.401)
	assert(slideRun({ wish = wallN * 0.401 }) == 0 and slideRun({ wish = wallN * 0.399 }) == WJ.SlideTicks, "escape dot 0.4")
	assert(slideRun({ contactTicks = 4 }) == 4, "losing contact ends the hang")
	assert(slideRun({ lastKick = wallN }) == 0, "no hang on the face just kicked")
	assert(slideRun({ lastKick = -wallN }) == WJ.SlideTicks, "hang on the opposite face")
	assert(slideRun({ legacy = true }) == 0, "no hang on a swing-ring release arc")
	-- corner (walls on our -X and -Z sides): the hang keeps its own face; losing that face ends it even on another wall
	local wallB = Vector3.zAxis
	do
		local ws: WallSlide = { ticks = 0, n = Vector3.zero, used = nil }
		local holds = 0
		for _ = 1, WJ.SlideTicks do
			if MoveMath.wallSlideTick(ws, { wallN, wallB }, -5, Vector3.zero, nil, false, WJ) > -5 then
				holds += 1
			end
		end
		assert(holds == WJ.SlideTicks and ws.n == wallN, "corner hang holds SlideTicks on its face")
		ws = { ticks = 0, n = Vector3.zero, used = nil }
		for _ = 1, 3 do
			MoveMath.wallSlideTick(ws, { wallN }, -5, Vector3.zero, nil, false, WJ)
		end
		assert(MoveMath.wallSlideTick(ws, { wallB }, -5, Vector3.zero, nil, false, WJ) == -5 and ws.ticks == 0, "hang ends when its face is lost")
	end
	-- wall pick: the face you push into, kickable beats nearer, nearest when there is no velocity or input
	do
		local A = { part = "A", n = wallN, raw = wallN, dist = 0.3, kickable = true }
		local B = { part = "B", n = wallB, raw = wallB, dist = 0.1, kickable = true }
		local pick = MoveMath.pickWall
		assert(pick({ A, B }, -wallN * 30, false) == A and pick({ A, B }, -wallB * 30, false) == B, "corner: pick the wall pushed into")
		local Bn = { part = "B", n = wallB, raw = wallB, dist = 0.1, kickable = false }
		assert(pick({ A, Bn }, Vector3.zero, true) == A and pick({ A, Bn }, Vector3.zero, false) == Bn, "nearer non-kickable doesn't hide kickable")
		assert(pick({ A, B }, Vector3.zero, false) == B, "no velocity, no wish: nearest face")
		assert(pick({}, Vector3.zero, false) == nil and pick({ Bn }, Vector3.zero, true) == nil, "nothing to pick")
	end
	-- air drag (no floor clamp): 32.31 -> 31.67 after 4 ticks, 31.35 after 6, settles just under CruiseFloor and holds
	do
		local v = Vector3.new(0, 0, 32.31)
		local at = {}
		for i = 1, 40 do
			v = MoveMath.airDrag(v, Air.CruiseFloor, Air.OverspeedDecay, dt)
			at[i] = v.Magnitude
		end
		near(at[4], 31.67, 0.01, "air drag tick 4")
		near(at[6], 31.35, 0.01, "air drag tick 6")
		near(at[40], 30.44, 0.06, "air drag settles")
		assert(at[40] == at[20], "air drag holds once under the floor")
	end
	-- wall coyote is `tick - contactTick <= CoyoteTicks` in Movement: 6 allowed, 7 refused
	assert(6 <= WJ.CoyoteTicks and not (7 <= WJ.CoyoteTicks), "wall coyote 6 ticks")

	-- monkey bar hop (bar along X, crossing axis Z): square approach hops, |dir . cross| must be > 0.25, no speed refused
	local hop = MoveMath.barHop(Vector3.new(0, -10, 30), Vector3.zAxis, level, MB) :: Vector3
	near(hop.Z, 30 * 0.9 + MB.CameraImpulse, 0.001, "bar hop flat")
	near(hop.Y, MB.Up, 0.001, "bar hop vy")
	assert(MoveMath.barHop(Vector3.new(30 * math.sqrt(1 - 0.251 ^ 2), 0, 30 * 0.251), Vector3.zAxis, level, MB) ~= nil, "bar cross dot 0.251 hops")
	assert(MoveMath.barHop(Vector3.new(30 * math.sqrt(1 - 0.249 ^ 2), 0, 30 * 0.249), Vector3.zAxis, level, MB) == nil, "bar cross dot 0.249 refused")
	assert(MoveMath.barHop(Vector3.new(0, -10, 0), Vector3.zAxis, level, MB) == nil, "bar: no flat speed refused")
	-- slide steering bends around the entry line: holding D for 5 s settles at 90 deg, never circles
	do
		local d = Vector3.zAxis
		for _ = 1, 300 do
			d = MoveMath.steer(d, 30, Vector3.xAxis, Config.Slide.SteerAccel, dt, Vector3.zAxis)
		end
		assert(d.Z > -0.01 and d.X > 0.99, string.format("slide steer circles: %.2f, %.2f", d.X, d.Z))
	end

	table.insert(report, string.format("kick 30 along -> %.2f flat / vy %.2f, cam bonus %.2f", Vector3.new(k30.X, 0, k30.Z).Magnitude,
		k30.Y, bonus.Magnitude))
	table.insert(report, string.format("sprint %.2f, rest %.1f/%.1f/%.1f, land %.1f/%.1f/%.1f", vS.Magnitude, seq[1], seq[2], seq[3], ls[1], ls[2], ls[3]))
	table.insert(report, string.format("turns %s (720 @30fps %.2f)", table.concat(turnTxt, "/"), t30))
	table.insert(report, string.format("A/D switch %.2f/%.2f/%.2f, tap swing %.2f", sw[123], sw[126], sw[129], swing))
	table.insert(report, string.format("wiggle worst %+.2f%% (%s; old model %+.1f%%), macros %+.2f%%/%+.2f%%, hill-climb %+.2f%%",
		(worst - 1) * 100, worstWhat, (worstOld - 1) * 100, (macro - 1) * 100, (six - 1) * 100, (best - 1) * 100))
	table.insert(report, string.format("ice top %.2f, ice wiggle %+.2f%%", iceTop, (iceWorst - 1) * 100))
	table.insert(report, string.format("apex %.2f, air %.3f s, strafe 1/6 hops %.2f/%.2f, standing %.2f, air A/W+A %.1f°/%.1f°",
		apex, airT, oneHop, sixHops, standing.Magnitude, aDeg, waDeg))
	return "MoveMath ok: " .. table.concat(report, " | ")
end

return MoveMath
