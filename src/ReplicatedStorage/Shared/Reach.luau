--!strict
-- PEEL OUT reachability validator (Level tools, docs/art-revamp2/feature-library.md "Level tools"). Pure Luau: NO requires and
-- no Roblox types, every function takes the live Config table, so the same file runs in Studio (Main's self-test) and offline
-- under lune (tools/level/check.luau) on a section TABLE before anything is built.
-- Physics = the v6 air Movement flies (the same per-tick integration as MoveMath.selfTest's jump check): rise Jump.Gravity, fall
-- Jump.FallGravity, MaxFall, no flat drag at/below Air.CruiseFloor and e^(-OverspeedDecay t) above it, Ground.Tick steps.
-- Section table: { name, entries = { { kind, name, box = {x0, x1, z0, z1}, top } or { kind, name, center = {x, y, z},
-- size = {x, y, z} } ... }, hops = { { from = name, to = name, move = "jump" | "drop" | "launch" | "pad" | "kick" | "slide" |
-- "catch" | "cannon", ... } } }. Options on jump / launch: legacy = true (LegacyArc gravity: hoops, swing-ring releases; Movement
-- still applies the cruise drag), cross = { distance, minRise, maxRise } (airborne target: feet height after `distance` flat studs). Coordinates are the course's local ones (x east, z south, y up = deck tops).

export type Result = { ok: boolean, line: string, margin: number?, reach: number?, long: number? }
local Reach = {}
local BODY = 0.5 -- studs of ledge forgiveness at each end (the body is ~2 wide; conservative)
local ROOT = 2.47 -- standing root above the feet

-- speeds the player can bring (readouts): sprint = Ground.RunSpeed, walk = the same scaled by WalkCap / SprintCap
function Reach.speeds(C: any): (number, number)
	local sprint = C.Ground.RunSpeed
	return sprint * C.Ground.WalkCap / C.Ground.SprintCap, sprint
end
function Reach.jumpVy(C: any): number
	return math.sqrt(2 * C.Jump.Gravity * C.Jump.Height)
end

-- free flight from height 0 with flat speed vFlat and vertical vy: horizontal distance when the feet come back down
-- through height dh (nil if the arc never gets that high), the apex, and the time.
-- gravity this tick: v6 (Jump.Gravity / FallGravity) or, with legacy, Movement's LegacyArc rules on workspace gravity (hoops,
-- swing-ring releases): x RiseGravityMult / FallGravityMult, minus (1 - ApexGravityMult) inside the apex band
local G0 = 196.2 -- Roblox default workspace.Gravity (the place uses it)
local gScale = 1 -- Feather Peel (Peel Pops): the share of gravity that is left; set per hop by Reach.hop
local function gravity(C: any, vy: number, legacy: boolean?): number
	if not legacy then
		return (if vy < 0 then C.Jump.FallGravity else C.Jump.Gravity) * gScale
	end
	local LA = C.LegacyArc
	local g = G0 * (if vy < 0 then LA.FallGravityMult else LA.RiseGravityMult)
	if math.abs(vy) < LA.ApexBand then
		g -= G0 * (1 - LA.ApexGravityMult)
	end
	return g
end

-- height of the feet (relative to take-off) when the flight has covered `distance` flat studs; nil if it lands (drops 200) first
function Reach.heightAt(C: any, vFlat: number, vy: number, distance: number, legacy: boolean?): number?
	local dt = C.Ground.Tick
	local floor, k = C.Air.CruiseFloor, C.Air.OverspeedDecay
	local y, x = 0, 0
	for _ = 1, 60 * 30 do
		vy = math.max(vy - gravity(C, vy, legacy) * dt, -C.Jump.MaxFall)
		if vFlat > floor then
			vFlat = math.max(floor, vFlat * math.exp(-k * dt))
		end
		local nx = x + vFlat * dt
		if nx >= distance then
			return y + vy * dt * (distance - x) / math.max(nx - x, 1e-6)
		end
		x, y = nx, y + vy * dt
		if y < -200 then
			return nil
		end
	end
	return nil
end

function Reach.flight(C: any, vFlat: number, vy: number, dh: number, legacy: boolean?): (number?, number, number)
	local J, dt = C.Jump, C.Ground.Tick
	local floor, k = C.Air.CruiseFloor, C.Air.OverspeedDecay
	local y, x, t, apex = 0, 0, 0, 0
	for _ = 1, 60 * 30 do
		vy = math.max(vy - gravity(C, vy, legacy) * dt, -J.MaxFall)
		if vFlat > floor then
			vFlat = math.max(floor, vFlat * math.exp(-k * dt))
		end
		y += vy * dt
		x += vFlat * dt
		t += dt
		apex = math.max(apex, y)
		if vy < 0 and y <= dh then
			return x, apex, t
		end
	end
	return nil, apex, t
end

-- an entry's walkable box: { x0, x1, z0, z1, top }
local function boxOf(e: any): { number }?
	if e.box and e.top then
		return { e.box[1], e.box[2], e.box[3], e.box[4], e.top }
	elseif e.center and e.size then
		local c, s = e.center, e.size
		return { c[1] - s[1] / 2, c[1] + s[1] / 2, c[3] - s[3] / 2, c[3] + s[3] / 2, c[2] + s[2] / 2 }
	end
	return nil
end
function Reach.nodes(section: any): { [string]: { number } }
	local out = {}
	for _, e in section.entries or {} do
		local b = e.name and boxOf(e)
		if b then
			out[e.name] = b
		end
	end
	return out
end

-- gap / landing depth from box a to box b along the axis that separates them most (sign = direction of travel)
local function span(a: { number }, b: { number }): (number, number, string)
	local acx, acz = (a[1] + a[2]) / 2, (a[3] + a[4]) / 2
	local bcx, bcz = (b[1] + b[2]) / 2, (b[3] + b[4]) / 2
	if math.abs(bcx - acx) >= math.abs(bcz - acz) then
		if bcx >= acx then
			return b[1] - a[2], b[2] - b[1], "+x"
		end
		return a[1] - b[2], b[2] - b[1], "-x"
	end
	if bcz >= acz then
		return b[3] - a[4], b[4] - b[3], "+z"
	end
	return a[3] - b[4], b[4] - b[3], "-z"
end

-- something under the gap to catch a short miss (a lower box overlapping the gap strip), else the street
local function catcher(nodes: { [string]: { number } }, a: { number }, b: { number }, floorName: string): string
	local x0, x1 = math.min(a[1], b[1]), math.max(a[2], b[2])
	local z0, z1 = math.min(a[3], b[3]), math.max(a[4], b[4])
	local low = math.min(a[5], b[5])
	local best, bestTop = floorName, -math.huge
	for name, n in nodes do
		if n ~= a and n ~= b and n[5] < low and n[1] < x1 and n[2] > x0 and n[3] < z1 and n[4] > z0 and n[5] > bestTop then
			best, bestTop = name, n[5]
		end
	end
	return best
end

local function fmt(v: number?): string
	return if v then string.format("%+.1f", v) else "never"
end

-- one hop -> pass / fail + a report line
function Reach.hop(C: any, hop: any, nodes: { [string]: { number } }, floorName: string?): Result
	local a, b = nodes[hop.from], nodes[hop.to]
	local tag = ("%s%s %s -> %s"):format(hop.move, if hop.pop then "+" .. hop.pop else "", tostring(hop.from), tostring(hop.to))
	if not (a and b) then
		return { ok = false, line = "FAIL " .. tag .. ": unknown node" }
	end
	local floor = floorName or "street"
	local gap, depth, axis = span(a, b)
	local dh = b[5] - a[5]
	local walk, sprint = Reach.speeds(C)
	local move = hop.move
	-- Peel Pops: pop = "ZestRush" (sprint x Powerups.SpeedMult), "SpringSeed" (jump height x SuperJumpMult), "FeatherPeel" (gravity x
	-- PeelPops.LowScale) - the power-up a fast / secret line expects you to carry
	gScale = if hop.pop == "FeatherPeel" and C.PeelPops then C.PeelPops.LowScale else 1
	if hop.pop == "ZestRush" then
		walk, sprint = walk * C.Powerups.SpeedMult, sprint * C.Powerups.SpeedMult
	end
	local jumpVy = Reach.jumpVy(C) * (if hop.pop == "SpringSeed" then math.sqrt(C.Powerups.SuperJumpMult) else 1)
	-- capture plane (airborne targets: hoops, rail transfers): feet height after `distance` flat studs, incl. h0, in [minRise, maxRise]
	if hop.cross and (move == "jump" or move == "launch") then
		local cr = hop.cross
		local flat = if move == "launch" then hop.flat else (hop.speed or sprint)
		local vy0 = if move == "launch" then hop.vy else jumpVy
		local y = Reach.heightAt(C, flat, vy0, cr[1], hop.legacy)
		local yy = y and (y + (hop.h0 or 0)) or nil
		local ok = yy ~= nil and yy >= cr[2] and yy <= cr[3]
		return { ok = ok, line = ("%s %s: crosses %.1f studs on at %s (window %+.1f..%+.1f)%s"):format(if ok then "PASS" else "FAIL", tag, cr[1],
			if yy then string.format("%+.1f", yy) else "never", cr[2], cr[3], if hop.legacy then " [legacy arc]" else "") }
	end
	local function landing(reachShort: number?, reachLong: number?, label: string): Result
		local short = reachShort and (reachShort + BODY - gap) or nil
		local long = reachLong and (gap + depth + BODY - reachLong) or nil
		local ok = short ~= nil and short >= 0 and (long == nil or long >= 0 or hop.stop == true)
		local extra = if long and long < 0 and hop.stop then " (overshoot stopped by " .. tostring(hop.stop) .. ")" else ""
		return { ok = ok, line = ("%s %s: gap %.1f %s, dh %+.1f, %s short %s long %s%s, short miss -> %s"):format(if ok then "PASS" else "FAIL", tag, gap, axis,
			dh, label, fmt(short), fmt(long), extra, catcher(nodes, a, b, floor)), margin = short, reach = reachShort, long = long }
	end
	if move == "jump" then
		local vy = jumpVy
		local rw = Reach.flight(C, hop.speed or walk, vy, dh)
		local rs = Reach.flight(C, hop.speed or sprint, vy, dh)
		local r = landing(rs, rs, if hop.speed then ("at %.0f"):format(hop.speed) else ("walk %s / sprint"):format(fmt(rw and (rw + BODY - gap))))
		return r
	elseif move == "drop" then
		local rw = Reach.flight(C, walk, 0, dh)
		local rs = Reach.flight(C, sprint, 0, dh)
		return landing(rw and math.max(rw, rs or 0), rs, "walk-off")
	elseif move == "launch" then -- any authored launch: boost strip, ride exit, geyser...: hop.flat, hop.vy, hop.h0 (start above a's top)
		local h0 = hop.h0 or 0
		local r = Reach.flight(C, hop.flat, hop.vy, dh - h0, hop.legacy)
		return landing(r, r, ("launch %.0f/%.0f%s"):format(hop.flat, hop.vy, if hop.legacy then " legacy" else ""))
	elseif move == "pad" then -- trampoline: hop.power, hop.padTop (above a's top, default 1.4), arriving at hop.speed (default walk)
		local vy = C.Pad.SpeedPerPower * hop.power
		local flat = math.max(hop.speed or walk, C.Air.WishCap)
		local r, apex = Reach.flight(C, flat, vy, dh - (hop.padTop or 1.4))
		return landing(r, nil, ("pad P%d apex %.1f"):format(hop.power, apex)) -- no overshoot check: you steer onto the deck at the apex
	elseif move == "kick" then -- chimney: hop.gap (inner faces), hop.wallTop (local y), hop.maxKicks (default 6)
		local WJ = C.WallJump
		local t = hop.gap / WJ.KickOut
		local gain = WJ.KickUp * t - 0.5 * C.Jump.Gravity * t * t
		local need = dh - C.Jump.Height
		local kicks = if need <= 0 then 1 else math.ceil(need / math.max(gain, 1e-3)) + 1
		local ok = gain > 0.5 and kicks <= (hop.maxKicks or 6) and (hop.wallTop == nil or hop.wallTop >= b[5])
		return { ok = ok, line = ("%s %s: chimney %.1f wide, +%.1f per kick, %d kicks for dh %+.1f%s"):format(if ok then "PASS" else "FAIL", tag, hop.gap, gain,
			kicks, dh, if hop.wallTop and hop.wallTop < b[5] then " (walls lower than the landing)" else "") }
	elseif move == "slide" then -- hop.clear = beam underside above the floor
		local ok = hop.clear >= 3.6
		return { ok = ok, line = ("%s %s: clearance %.1f (slide fits 3.6%s)"):format(if ok then "PASS" else "FAIL", tag, hop.clear,
			if hop.clear < 5.5 then ", walkers blocked" else ", walkers pass too") }
	elseif move == "catch" then -- ride grab from deck a: hop.hangY = local height of the hanging root (rope - HangDrop, ring - HangDrop...)
		local R = C.Rides
		local radius = if hop.ride == "post" then R.Pole.CatchRadius
			elseif hop.ride == "rail" then R.Rail.CatchRadius
			elseif hop.ride == "pinwheel" and C.Pinwheel and C.Pinwheel.CatchRadius then C.Pinwheel.CatchRadius
			elseif hop.ride == "glide" and C.Glide and C.Glide.CatchRadius then C.Glide.CatchRadius
			else R.Zip.CatchRadius
		local d = hop.hangY - (a[5] + ROOT)
		local ok = d <= C.Jump.Height + radius and (d > radius or hop.walkCatch == true)
		return { ok = ok, line = ("%s %s: hang %.1f above the standing root (jump reaches %.1f, walk catches under %.1f)"):format(if ok then "PASS" else "FAIL", tag, d,
			C.Jump.Height + radius, radius) }
	elseif move == "cannon" then -- hop.target lands inside b (the cannon's arc is self-tested in FeatureMath)
		local p = hop.target
		local ok = p[1] >= b[1] and p[1] <= b[2] and p[3] >= b[3] and p[3] <= b[4] and math.abs(p[2] - ROOT - b[5]) < 3
		return { ok = ok, line = ("%s %s: target (%.0f, %.0f, %.0f) %s"):format(if ok then "PASS" else "FAIL", tag, p[1], p[2], p[3],
			if ok then "on the landing" else "misses the landing box / height") }
	end
	return { ok = false, line = "FAIL " .. tag .. ": unknown move" }
end

-- Owner rule: every feature / ride placement says WHY it is there (route + story) in a one-line `why`. Structure and markers
-- (houses, decks, plain parts, signs, bananas, checkpoints, start / finish, decor, validator nodes) are exempt.
local EXEMPT = { house = true, deck = true, part = true, node = true, sign = true, banana = true, golden = true, prize = true, checkpoint = true,
	start = true, finish = true, lights = true, lantern = true, banner = true, staticBridge = true, wall = true, tree = true }
function Reach.missingWhy(section: any): { string }
	local out = {}
	for i, e in section.entries or {} do
		if not EXEMPT[e.kind] and (type(e.why) ~= "string" or #e.why < 8) then
			table.insert(out, ("FAIL why: entry %d (%s %s) has no one-line `why` (route + story)"):format(i, tostring(e.kind), tostring(e.name or "")))
		end
	end
	return out
end

-- whole section: (all passed, report lines)
function Reach.validate(C: any, section: any): (boolean, { string })
	local nodes = Reach.nodes(section)
	local lines, ok = { ("== section %s: %d nodes, %d hops"):format(tostring(section.name), 0, #(section.hops or {})) }, true
	local n = 0
	for _ in nodes do
		n += 1
	end
	lines[1] = ("== section %s: %d nodes, %d hops"):format(tostring(section.name), n, #(section.hops or {}))
	for _, h in section.hops or {} do
		local r = Reach.hop(C, h, nodes, section.floor)
		ok = ok and r.ok
		table.insert(lines, r.line)
	end
	for _, line in Reach.missingWhy(section) do
		ok = false
		table.insert(lines, line)
	end
	return ok, lines
end

-- Difficulty score 0..100 for a section / rep table (the same formula the rep generator uses; docs/art-revamp2/sets.md):
-- 42 x tightness (1 - min margin share / 0.45, power-up hops excluded) + 3 x longest chain of hops landing on < 10-deep surfaces
-- + 3 x techniques (kick / slide / pad / ride catch / power-up / precision) + 1.5 x timed features + 0.4 x hops.
local TIMED = { crumble = true, bridge = true, lily = true, phase = true, flip = true, timed = true, switch = true, cloud = true, bubble = true,
	boulder = true, pendulum = true, geyser = true, timedDoor = true, sink = true }
function Reach.score(C: any, section: any): (number, { [string]: number })
	local nodes = Reach.nodes(section)
	local minFrac, chain, best, techs, timed = 1, 0, 0, {}, 0
	for _, h in section.hops or {} do
		local r = Reach.hop(C, h, nodes, section.floor)
		if r.margin and r.reach and r.reach > 0 and not h.pop then
			minFrac = math.min(minFrac, r.margin / r.reach)
		end
		local b = nodes[h.to]
		local depth = if b then math.min(b[2] - b[1], b[4] - b[3]) else 99
		if depth < 10 then
			chain += 1
			best = math.max(best, chain)
		else
			chain = 0
		end
		if h.move == "kick" or h.move == "slide" or h.move == "pad" or h.move == "catch" then
			techs[h.move] = true
		end
		if h.pop then
			techs.pop = true
		end
		if h.speed and h.move == "jump" then
			techs.precision = true
		end
	end
	for _, e in section.entries or {} do
		if TIMED[e.kind] then
			timed += 1
		end
	end
	local nt = 0
	for _ in techs do
		nt += 1
	end
	local tight = 1 - math.max(0, math.min(1, minFrac / 0.45))
	local sc = 42 * tight + 3 * math.min(best, 8) + 3 * math.min(nt, 5) + 1.5 * math.min(timed, 6) + 0.4 * math.min(#(section.hops or {}), 25)
	return math.floor(math.max(0, math.min(100, sc)) * 10 + 0.5) / 10, { minFrac = minFrac, chain = best, techs = nt, timed = timed, hops = #(section.hops or {}) }
end

-- known Kite Run / Feature Gym hops with a known outcome (KiteRun.luau, feature-library.md probe)
function Reach._selfTest(C: any): string
	local known = {
		name = "selftest",
		entries = {
			{ kind = "deck", name = "S", box = { -66, -50, 0, 22 }, top = 30 },
			{ kind = "deck", name = "A", box = { -66, -50, 36, 58 }, top = 30 },
			{ kind = "deck", name = "B", box = { -66, -50, 78, 162 }, top = 14 },
			{ kind = "house", name = "C", box = { -66, -36, 162, 178 }, top = 24 },
			{ kind = "deck", name = "H", box = { -7, 6, 113, 131 }, top = 9 },
			{ kind = "house", name = "M", box = { -14, -7, 108, 124 }, top = 48 },
			{ kind = "deck", name = "GustNear", box = { 78, 98, -18, -16 }, top = 2 },
			{ kind = "deck", name = "GustFar", box = { 78, 98, -46, -43 }, top = 2 },
			{ kind = "deck", name = "BoostNear", box = { -62, -42, -53.5, -48 }, top = 2 }, -- the strip's front edge
			{ kind = "deck", name = "BoostFar", box = { -62, -42, -90, -78 }, top = 2 },
		},
		hops = {},
	}
	local nodes = Reach.nodes(known)
	local function expect(h: any, want: boolean, why: string)
		local r = Reach.hop(C, h, nodes)
		assert(r.ok == want, why .. ": " .. r.line)
	end
	expect({ from = "S", to = "A", move = "jump" }, true, "Kite Run S -> A (14 gap) is a jump")
	expect({ from = "GustNear", to = "GustFar", move = "jump" }, false, "the gym's 25 gust pit is NOT a plain sprint jump")
	expect({ from = "BoostNear", to = "BoostFar", move = "launch", flat = C.Features.Boost.Speed, vy = 12.7, h0 = 1.8 }, true, "the boost strip clears its 24 pit") -- measured: root 6.3 at launch (lift + strip), 27.9 flown
	expect({ from = "B", to = "C", move = "kick", gap = 11, wallTop = 44 }, true, "Kite Run's B -> C chimney")
	expect({ from = "H", to = "M", move = "pad", power = 140, padTop = 1.4, speed = 9 }, true, "Kite Run's LaunchPad onto M")
	expect({ from = "A", to = "B", move = "catch", ride = "zip", hangY = 44 - C.Rides.Zip.HangDrop }, true, "Kite Line 1 caught by a jump from A")
	expect({ from = "A", to = "B", move = "catch", ride = "zip", hangY = 50 - C.Rides.Zip.HangDrop }, false, "a rope 6 higher is out of reach")
	expect({ from = "A", to = "B", move = "catch", ride = "zip", hangY = 34 - C.Rides.Zip.HangDrop }, false, "a rope at head height catches walkers")
	expect({ from = "GustNear", to = "GustFar", move = "jump", pop = "ZestRush" }, true, "Zest Rush (sprint x1.35) clears the 25 gust pit")
	gScale = 1
	return "9 known hops (incl. Zest Rush over the 25 pit); 8 known hops (Kite Run S->A, chimney, launch pad, Kite Line catch / too high / too low; gym gust + boost pits)"
end

return Reach
