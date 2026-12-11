-- Lobby2 layout-gate play-test helpers (CLIENT, Play). Extends _G.P from Lobby2Probe.luau (require that first).
-- Adds: variant runs of a drive spec (line offset, jump earlier / later / none, hold forward after), batch runner with compact lines,
-- top-speed tracking, and the respawn wait. Sprint is still a real held LeftShift (user_keyboard_input).
local RunService = game:GetService("RunService")
local P = _G.P
local V = Vector3.new
local G = {}
_G.G = G

local function waitAlive()
	local plr = game.Players.LocalPlayer
	local t0 = os.clock()
	while os.clock() - t0 < 12 do
		local c = plr.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if h and h.Health > 0 and c:FindFirstChild("HumanoidRootPart") then return true end
		task.wait(0.2)
	end
	return false
end
G.waitAlive = waitAlive

-- variant: off = perpendicular offset (studs, + = right of the first segment), jshift = move each jump waypoint along its segment
-- (+ later, − earlier), nojump = drop jump acts, after/afterHold overrides.
function G.variant(spec, v)
	v = v or {}
	local s = table.clone(spec)
	s.wps = {}
	local prev = spec.start
	local d0 = V(spec.wps[1].p.X - spec.start.X, 0, spec.wps[1].p.Z - spec.start.Z).Unit
	local right = V(-d0.Z, 0, d0.X)
	local off = right * (v.off or 0)
	s.start = spec.start + off
	for _, w in spec.wps do
		local nw = table.clone(w)
		nw.p = w.p + off
		if w.look then nw.look = w.look + off end
		if w.act == "jump" then
			if v.nojump then nw.act = nil end
			if v.jshift then
				local seg = V(w.p.X - prev.X, 0, w.p.Z - prev.Z)
				if seg.Magnitude > 0.01 then nw.p = nw.p + seg.Unit * v.jshift end
			end
		end
		table.insert(s.wps, nw)
		prev = w.p
	end
	if v.after then s.after = v.after end
	if v.afterHold ~= nil then s.afterHold = v.afterHold end
	if v.timeout then s.timeout = v.timeout end
	return s
end

-- P.drive copy with one addition: a waypoint with `ground = true` fires only while grounded (so a jump mark near a wall is never
-- pressed mid-air, which would be a wall kick).
function G.drive(spec)
	P.move(Vector2.zero) P.grapple(false) P.slide(false)
	P.place(spec.start, spec.face or spec.wps[1].p)
	P.look(spec.face or spec.wps[1].p, 0)
	task.wait(spec.settle or 0.35)
	local log = { stalls = 0, maxY = -1e9, airT = 0, events = {} }
	local i, t0, lastFeet, afterT, lastGround = 1, os.clock(), P.feet(), nil, nil
	while true do
		local dt = RunService.Heartbeat:Wait()
		local now = os.clock() - t0
		local f = P.feet()
		local g, gy = P.ground()
		local airborne = g == nil or f.Y - gy > 0.6
		local v = P.root().AssemblyLinearVelocity
		local hs = V(v.X, 0, v.Z).Magnitude
		log.maxY = math.max(log.maxY, f.Y)
		if airborne then
			log.airT += dt
			if lastGround ~= "air" then table.insert(log.events, ("%.2f air y%.1f (%.1f,%.1f) hs%.0f"):format(now, f.Y, f.X, f.Z, hs)) end
			lastGround = "air"
		else
			if lastGround ~= g.Name then table.insert(log.events, ("%.2f on %s y%.1f (%.1f,%.1f) hs%.0f"):format(now, g.Name, f.Y, f.X, f.Z, hs)) end
			lastGround = g.Name
			if now > 0.5 and hs < 8 and not afterT and not spec.noStall then log.stalls += 1 end
		end
		local w = spec.wps[i]
		if w then
			P.look(w.look or w.p, w.pitch or 0)
			P.move(if w.hold == false then Vector2.zero else (w.dir or Vector2.new(0, 1)))
			local d = V(w.p.X - f.X, 0, w.p.Z - f.Z)
			local travel = V(f.X - lastFeet.X, 0, f.Z - lastFeet.Z)
			local passed = not w.noPass and travel.Magnitude > 1e-3 and d:Dot(travel) < 0
			local yok = (w.minY == nil or f.Y >= w.minY) and (w.maxY == nil or f.Y <= w.maxY) and (not w.ground or not airborne)
			if (d.Magnitude < (w.r or 1.5) or passed) and yok then
				if w.act == "jump" then P.jump()
				elseif w.act == "grapple" then P.grapple(true)
				elseif w.act == "release" then P.grapple(false)
				elseif w.act == "slide" then P.slide(true)
				elseif w.act == "unslide" then P.slide(false)
				elseif w.act == "stop" then P.move(Vector2.zero) end
				table.insert(log.events, ("%.2f wp%d %s at (%.1f,%.1f,%.1f) hs%.0f"):format(now, i, w.act or "-", f.X, f.Y, f.Z, hs))
				i += 1
				if not spec.wps[i] then afterT = now end
			end
		else
			P.move(if spec.afterHold then Vector2.new(0, 1) else Vector2.zero)
			if now - afterT > (spec.after or 1.2) then break end
		end
		if now > (spec.timeout or 10) then table.insert(log.events, "TIMEOUT") break end
		if f.Y < -30 then table.insert(log.events, "FELL") break end
		lastFeet = f
	end
	P.move(Vector2.zero) P.grapple(false) P.slide(false)
	task.wait(0.3)
	local g = P.ground()
	local f = P.feet()
	log.final = ("%s y%.2f (%.1f,%.1f)"):format(g and g.Name or "nil", f.Y, f.X, f.Z)
	log.pass = g ~= nil and (spec.expect == nil or string.match(g:GetFullName(), spec.expect) ~= nil)
	return log
end

-- one run → compact line: PASS/FAIL, final ground + pos, first landing after the last waypoint, fell flag, top horizontal speed.
function G.run(name, spec, v)
	waitAlive()
	if type(spec) == "function" then spec = spec() end
	local s = G.variant(spec, v)
	local top = 0
	local conn = RunService.Heartbeat:Connect(function()
		local r = P.root()
		if r then
			local vel = r.AssemblyLinearVelocity
			top = math.max(top, V(vel.X, 0, vel.Z).Magnitude)
		end
	end)
	local ok, log = pcall(G.drive, s)
	conn:Disconnect()
	if not ok then return name .. ": ERROR " .. tostring(log) end
	local fell = false
	for _, e in log.events do if e == "FELL" then fell = true end end
	local timeout = false
	for _, e in log.events do if e == "TIMEOUT" then timeout = true end end
	return ("%s: %s%s%s final %s | 1st %s | top %.0f stalls %d"):format(name, log.pass and "PASS" or "FAIL", fell and " FELL" or "",
		timeout and " TIMEOUT" or "", log.final, P.firstLand(log), top, log.stalls)
end

-- batch: list of {name, spec, v, n}; returns all lines.
function G.batch(list)
	local out = {}
	for _, t in list do
		for i = 1, t.n or 1 do
			table.insert(out, G.run(("%s#%d"):format(t.name, i), t.spec, t.v))
		end
	end
	return table.concat(out, "\n")
end

-- stand test: place at p, try to leave toward each of 8 directions with walk + jump (and a kick if a wall is met) for `secs`;
-- reports whether the feet moved > minMove from p and the final ground. Used for pockets (section C).
function G.escape(p, dirs, secs, minMove)
	waitAlive()
	local res = {}
	for i = 1, (dirs or 8) do
		local a = (i - 1) / (dirs or 8) * math.pi * 2
		local tgt = p + V(math.sin(a) * 40, 0, math.cos(a) * 40)
		P.move(Vector2.zero)
		P.place(p, tgt)
		P.look(tgt)
		task.wait(0.3)
		local t0, lastJ = os.clock(), 0
		local esc = false
		while os.clock() - t0 < (secs or 3) do
			RunService.Heartbeat:Wait()
			P.look(tgt)
			P.move(Vector2.new(0, 1))
			if os.clock() - lastJ > 0.35 then P.jump() lastJ = os.clock() end
			local f = P.feet()
			if V(f.X - p.X, 0, f.Z - p.Z).Magnitude > (minMove or 12) or f.Y < p.Y - 3 or f.Y > p.Y + 4 then esc = true break end
		end
		P.move(Vector2.zero)
		local f = P.feet()
		local g = P.ground()
		table.insert(res, ("%d:%s(%.0f,%.0f,%.0f %s)"):format(math.floor(math.deg(a)), esc and "out" or "STUCK", f.X, f.Y, f.Z,
			g and g.Name or "air"))
	end
	return table.concat(res, " ")
end

return "gate probe ready"
