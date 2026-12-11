-- Kite Run / Rides client probe (not synced). Copy into a temporary ModuleScript ReplicatedStorage.KiteProbeTmp in Edit, Play, require it on
-- the Client (sets _G.KP; P.check(1..4) = the loop + misses of kiterun-layout.md), then DELETE the ModuleScript.
local Players, RunService = game:GetService("Players"), game:GetService("RunService")
local P = {}
local player = Players.LocalPlayer
local K = Vector3.new(6000, 200, 6200)
P.K = K

function P.char()
	local c = player.Character
	return c, c and c:FindFirstChildOfClass("Humanoid"), c and c:FindFirstChild("HumanoidRootPart")
end

-- teleport to local pos facing look, set velocity, airborne
function P.place(lp: Vector3, vel: Vector3?, look: Vector3?)
	local _, hum, root = P.char()
	local pos = K + lp
	local f = look or Vector3.new(0, 0, 1)
	root.CFrame = CFrame.lookAt(pos, pos + Vector3.new(f.X, 0, f.Z))
	root.AssemblyLinearVelocity = vel or Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	if vel then
		hum:ChangeState(Enum.HumanoidStateType.Freefall)
	end
	local cam = workspace.CurrentCamera
	cam.CFrame = CFrame.lookAt(pos + Vector3.new(0, 1.5, 0), pos + Vector3.new(0, 1.5, 0) + Vector3.new(f.X, 0, f.Z))
end

-- record until `dur` s or a landing after the ride ended
function P.rec(dur: number)
	local log = {}
	P.log = log
	P.done = false
	local _, hum, root = P.char()
	local t0, last = os.clock(), root.Position
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		local pos = root.Position
		table.insert(log, {
			t = os.clock() - t0, pos = pos, v = (pos - last) / dt, set = root.AssemblyLinearVelocity,
			ride = player:GetAttribute("Ride"), want = player:GetAttribute("RideSpeed"), st = hum:GetState().Name,
			floor = hum.FloorMaterial ~= Enum.Material.Air,
		})
		last = pos
		if os.clock() - t0 > dur then
			conn:Disconnect()
			P.done = true
		end
	end)
end

function P.summary(): string
	local log = P.log
	local catchI, endI, landI
	for i, e in log do
		if e.ride and not catchI then
			catchI = i
		end
		if catchI and not e.ride and not endI then
			endI = i
		end
		if endI and i > endI + 2 and e.floor and not landI then
			landI = i
		end
	end
	if not catchI then
		local e = log[#log]
		return ("NO CATCH; end pos %s"):format(tostring(e.pos - K))
	end
	local cT = log[catchI].t
	local maxDev, maxDisp, n = 0, 0, 0
	for i = catchI + 1, (endI or #log) - 1 do
		local e = log[i]
		if e.t - cT > 0.15 and e.want then
			maxDev = math.max(maxDev, math.abs(e.set.Magnitude - e.want) / e.want) -- post-sim body velocity
			local j = math.max(i - 3, 1) -- 3-frame displacement (Heartbeat dt vs physics substeps jitter single frames)
			local w = (e.pos - log[j].pos).Magnitude / math.max(e.t - log[j].t, 1e-3)
			maxDisp = math.max(maxDisp, math.abs(w - e.want) / e.want)
			n += 1
		end
	end
	local s = ("%s catch@%.2f %s"):format(log[catchI].ride, cT, tostring(log[catchI].pos - K))
	if endI then
		local x = log[endI]
		local ev = log[math.min(endI + 1, #log)].v
		s ..= (" | ride %.2fs, maxDev %.1f%% (disp3 %.1f%%) over %d fr | exit %s spd %.1f (flat %.1f, vy %.1f)"):format(x.t - cT, maxDev * 100, maxDisp * 100, n,
			tostring(x.pos - K), ev.Magnitude, Vector3.new(ev.X, 0, ev.Z).Magnitude, ev.Y)
		if landI then
			local l = log[landI]
			local d = l.pos - x.pos
			s ..= (" | land %s flat %.1f dy %.1f after %.2fs"):format(tostring(l.pos - K), Vector3.new(d.X, 0, d.Z).Magnitude, d.Y, l.t - x.t)
		end
	else
		s ..= " | still riding"
	end
	return s
end

local function act(path: { string }): InputAction?
	local i: Instance? = player:FindFirstChild("PlayerScripts")
	for _, n in path do
		i = i and i:FindFirstChild(n)
	end
	return i :: any
end
-- Space, as both Space actions would see it (virtual keyboard does not reach Play this session; Fire is test-only)
function P.jump()
	local _, hum = P.char()
	local st = hum:GetState()
	if st == Enum.HumanoidStateType.Running or st == Enum.HumanoidStateType.Landed then
		hum.Jump = true -- the default controls' ground jump
	end
	for _, a in { act({ "Movement", "PeelMovement", "Jump" }), act({ "Rides", "PeelRides", "RideJump" }) } do
		a:Fire(true)
	end
	task.delay(0.05, function()
		for _, a in { act({ "Movement", "PeelMovement", "Jump" }), act({ "Rides", "PeelRides", "RideJump" }) } do
			a:Fire(false)
		end
	end)
end
function P.move(v: Vector2)
	local pm = game:GetService("StarterPlayer"):FindFirstChild("PlayerModule")
	local ma = pm and pm:FindFirstChild("InputContexts") and pm.InputContexts:FindFirstChild("CharacterContext") and pm.InputContexts.CharacterContext:FindFirstChild("MoveAction")
	if ma then
		ma:Fire(v)
	end
	return ma ~= nil
end

-- One course trial. o = { pos, vel?, look, move = Vector2? (held), jumpAt = s after launch?, jumpRide = s after a catch?,
-- dur? }. Lands = first floor contact (not a bounce pad) after the last ride. Returns "rides>landPart@pos".
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
function P.trial(o): string
	local _, hum, root = P.char()
	rp.FilterDescendantsInstances = { player.Character }
	if o.settle then
		P.place(o.settle, nil, o.look)
		task.wait(0.5)
	end
	P.place(o.pos, o.vel, o.look)
	if o.move then
		P.move(o.move)
	end
	local t0, rides, lastRide, caughtAt, jumped, rideJumps = os.clock(), {}, nil, nil, false, 0
	local result = "timeout"
	while os.clock() - t0 < (o.dur or 6) do
		local now = os.clock() - t0
		local r = player:GetAttribute("Ride")
		if r and r ~= lastRide then
			table.insert(rides, r)
			caughtAt = now
			rideJumps = 0
		end
		lastRide = r
		if o.jumpAt and not jumped and now >= o.jumpAt then
			jumped = true
			P.jump()
		end
		local jr = o.jumpRide and (if type(o.jumpRide) == "table" then o.jumpRide[#rides] else o.jumpRide)
		if r and jr and caughtAt and rideJumps == 0 and now - caughtAt >= jr then
			rideJumps = 1
			if o.rideMove then
				P.move(o.rideMove)
			end
			P.jump()
		end
		if not r and now > 0.15 and hum.FloorMaterial ~= Enum.Material.Air then
			local hit = workspace:Raycast(root.Position, Vector3.new(0, -6, 0), rp)
			local name = hit and hit.Instance.Name or "?"
			if not string.find(name, "Pad") and not string.find(name, "Recover") then
				local lp = root.Position - K
				result = ("%s@(%.0f,%.0f,%.0f) t%.1f"):format(name, lp.X, lp.Y, lp.Z, now)
				break
			end
		end
		if hum.Health <= 0 then
			result = "dead"
			break
		end
		task.wait()
	end
	P.move(Vector2.zero)
	return table.concat(rides, ">") .. (if #rides > 0 then ">" else "") .. result
end

-- run until standing on one of `targets` (or timeout): floors visited, rides, max root height
function P.untilOn(o, targets, dur): string
	local _, hum, root = P.char()
	rp.FilterDescendantsInstances = { player.Character }
	if o.settle then
		P.place(o.settle, nil, o.look)
		task.wait(0.5)
	end
	P.place(o.pos, o.vel, o.look)
	if o.move then
		P.move(o.move)
	end
	local t0, floors, last, maxY, rides, res = os.clock(), {}, nil, -99, {}, "timeout"
	while os.clock() - t0 < dur do
		task.wait()
		local r = player:GetAttribute("Ride")
		if r and rides[#rides] ~= r then
			table.insert(rides, r)
		end
		maxY = math.max(maxY, root.Position.Y - K.Y)
		if hum.FloorMaterial ~= Enum.Material.Air then
			local hit = workspace:Raycast(root.Position, Vector3.new(0, -6, 0), rp)
			local n = hit and hit.Instance.Name or "?"
			if n ~= last then
				table.insert(floors, n)
				last = n
			end
			if targets[n] then
				local lp = root.Position - K
				res = ("%s@(%.0f,%.0f,%.0f) t%.1f"):format(n, lp.X, lp.Y, lp.Z, os.clock() - t0)
				break
			end
		end
	end
	P.move(Vector2.zero)
	return res .. " maxRootY " .. math.floor(maxY) .. " rides " .. table.concat(rides, ">") .. " floors " .. table.concat(floors, ">")
end

-- kick chimney: launch south into it with a side push, strafe toward the wall ahead, kick on reaching each wall
function P.chimney(side: number): string
	local _, hum, root = P.char()
	P.place(Vector3.new(-58, 16.5, 138), nil, Vector3.zAxis)
	task.wait(0.5)
	P.place(Vector3.new(-58, 16.47, 146), Vector3.new(side * 12, 24.43, 10), Vector3.zAxis)
	local lastWall, kicks, t0, maxY = 0, 0, os.clock(), 0
	local conn = RunService.Heartbeat:Connect(function()
		local x = root.Position.X - K.X
		if root.Position.Y - K.Y - 2.47 > 25.5 then -- feet above C: stop kicking, steer south (what a player does)
			lastWall = 99
			P.move(Vector2.new(0, 1))
			return
		end
		P.move(Vector2.new(if root.AssemblyLinearVelocity.X > 0 then -1 else 1, 0.5)) -- camera looks +z: camera-right is -x
		maxY = math.max(maxY, root.Position.Y - K.Y)
		local w = if x > -54.6 then 1 elseif x < -61.4 then -1 else 0
		if w ~= 0 and w ~= lastWall then
			lastWall = w
			kicks += 1
			P.jump()
		end
	end)
	local res = "timeout"
	while os.clock() - t0 < 4 do
		task.wait()
		if os.clock() - t0 > 0.3 and hum.FloorMaterial ~= Enum.Material.Air then
			local hit = workspace:Raycast(root.Position, Vector3.new(0, -6, 0), rp)
			local lp = root.Position - K
			res = ("kicks %d → %s@(%.0f,%.1f,%.0f)"):format(kicks, hit and hit.Instance.Name or "?", lp.X, lp.Y, lp.Z)
			break
		end
	end
	conn:Disconnect()
	P.move(Vector2.zero)
	return res
end

-- full check: loop (every obstacle ≥ 5×) + deliberate misses. part = 1 (O1–O4), 2 (O5–O7), 3 (O8–O9 + misses)
function P.check(part: number): string
	local V = Vector3.new
	local out = {}
	local function rec(name: string, res: string, ok: boolean)
		table.insert(out, (if ok then "PASS " else "FAIL ") .. name .. " " .. res)
		task.wait(0.4)
	end
	local function has(res: string, s: string): boolean
		return string.find(res, s, 1, true) ~= nil
	end
	if part == 1 then
		for i = 1, 5 do
			local r = P.trial({ settle = V(-58, 33, 12), pos = V(-58 + (i - 3), 32.47, 20 + i * 0.4), vel = V(0, 24.43, 30), look = V(0, 0, 1), dur = 3 })
			rec("O1." .. i, r, has(r, "A@"))
		end
		for i = 1, 5 do
			local jr = if i == 4 then 0.5 elseif i == 5 then 0.9 else nil
			local r = P.trial({ settle = V(-58, 33, 40), pos = V(-58 + (i - 3) * 0.5, 32.47, 44 + i), vel = V(0, 24.43, 30), look = V(0, 0, 1), jumpRide = jr, dur = 5 })
			rec("O2." .. i, r, has(r, "zip>B@"))
			task.wait(1.3)
		end
		for i = 1, 5 do
			local r = P.chimney(if i % 2 == 0 then 1 else -1)
			rec("O3." .. i, r, has(r, "C@"))
		end
		for i = 1, 5 do
			local r = P.trial({ settle = V(-62, 27, 166), pos = V(-60 + i, 26.47, 169 + (i - 3) * 0.5), vel = V(26, 24.43, 0), look = V(1, 0, 0), dur = 5 })
			rec("O4." .. i, r, has(r, "rail>D@"))
		end
	elseif part == 2 then
		for i = 1, 5 do
			local t = 0.3 + i * 0.05
			task.spawn(function()
				task.wait(0.6)
				local t0 = os.clock()
				while player:GetAttribute("Ride") ~= "rail" and os.clock() - t0 < 2 do
					task.wait()
				end
				task.wait(t + 0.12)
				P.move(Vector2.zero)
			end)
			local r = P.trial({ settle = V(6, 23, 166), pos = V(4, 22.47, 170), vel = V(26, 24.43, 0), look = V(1, 0, 0), jumpRide = { t }, rideMove = Vector2.new(-1, 0), dur = 5 })
			rec(("O5.%d tapA@%.2f"):format(i, t), r, has(r, "rail>rail>E@") or has(r, "rail>rail>pole>F@"))
		end
		for i = 1, 5 do
			local t = 0.45 + i * 0.05
			local r = P.trial({ settle = V(54, 17, 158), pos = V(57, 17.47, 158), vel = V(26, 24.43, 0), look = V(1, 0, 0), jumpRide = { t }, dur = 5 })
			rec(("O6.%d rel@%.2f"):format(i, t), r, has(r, "pole>F@"))
			task.wait(0.8)
		end
		local T = { M = true, Basin = true }
		for i = 1, 3 do
			local r = P.untilOn({ settle = V(36, 16, 122 + (i - 2) * 2), pos = V(34, 15.47, 122 + (i - 2) * 2), look = V(-1, 0, 0), move = Vector2.new(0, 1) }, T, 8)
			rec("O7.walk" .. i, r, has(r, "M@"))
		end
		for _, sp in { 28, 45, 60 } do
			local r = P.untilOn({ settle = V(10, 11, 118), pos = V(6, 12.5, 122), vel = V(-sp, -2, 0), look = V(-1, 0, 0), move = Vector2.new(0, 1) }, T, 8)
			rec("O7.fast" .. sp, r, has(r, "M@"))
		end
	elseif part == 4 then -- deliberate misses: every failure must end somewhere fair with a way on
		local any = { B = true, C = true, D = true, E = true, F = true, G = true, H = true, M = true, N = true, S = true, Perch = true, Basin = true, WallJump = true, SlideRamp = true, FenceE = true, FenceS = true }
		local r = P.untilOn({ settle = V(-58, 33, 50), pos = V(-58, 32.5, 54), look = V(0, 0, 1), move = Vector2.new(0, 1) }, any, 6)
		rec("M1 zip1 no catch (walk off A)", r, has(r, "Basin@") or has(r, "B@"))
		r = P.untilOn({ settle = V(-25, -6, 96), pos = V(-28, -6.5, 100), look = V(-1, 0, 0), move = Vector2.new(0, 1) }, { B = true }, 6)
		rec("R1 RecoverB pad → B", r, has(r, "B@"))
		task.spawn(function()
			task.wait(0.6)
			local t0 = os.clock()
			while player:GetAttribute("Ride") ~= "rail" and os.clock() - t0 < 2 do
				task.wait()
			end
			task.wait(1.5)
			P.move(Vector2.zero)
		end)
		r = P.trial({ settle = V(6, 23, 166), pos = V(4, 22.47, 170), vel = V(26, 24.43, 0), look = V(1, 0, 0), jumpRide = { 0.45 }, rideMove = Vector2.new(-1, 0), dur = 5 })
		rec("M2 rail hop, A held (oversteer)", r, has(r, "E@") or has(r, "Basin@") or has(r, "F@"))
		r = P.untilOn({ settle = V(54, -6, 181), pos = V(54, -6.5, 182), look = V(0, 0, -1), move = Vector2.new(0, 1) }, { E = true }, 6)
		rec("R2 RecoverE pad → E", r, has(r, "E@"))
		r = P.trial({ settle = V(54, 17, 158), pos = V(57, 17.47, 158), vel = V(26, 24.43, 0), look = V(1, 0, 0), dur = 5 })
		rec("M3 post 1, no jump (auto 540°)", r, has(r, "pole>"))
		r = P.trial({ settle = V(54, 17, 158), pos = V(57, 17.47, 158), vel = V(26, 24.43, 0), look = V(1, 0, 0), jumpRide = { 0.95 }, dur = 5 })
		rec("M4 post 1, late release 0.95 s", r, not has(r, "timeout"))
		r = P.trial({ settle = V(60, 16, 140), pos = V(60, 17.5, 144), vel = V(26, 20, 0), look = V(1, 0, 0), jumpRide = { 0.5 }, dur = 5 })
		rec("M5 post 1 from the wrong side", r, not has(r, "timeout"))
		local any2 = table.clone(any)
		any2.M, any2.A = nil, true
		r = P.untilOn({ settle = V(-30, 51, 116), pos = V(-30, 50.5, 112), look = V(0, 0, -1), move = Vector2.new(0, 1) }, any2, 6)
		rec("M6 zip2 no catch (walk off M north)", r, has(r, "Basin@") or has(r, "Perch@"))
		r = P.untilOn({ settle = V(-2, -6, 40), pos = V(-4, -6.5, 44), look = V(-1, 0, 0), move = Vector2.new(0, 1) }, { G = true }, 6)
		rec("R3 RecoverG pad → G", r, has(r, "G@"))
		r = P.trial({ settle = V(-30, 29, 50), pos = V(-30, 28.47, 40), vel = V(0, 24.43, -26), look = V(0, 0, -1), dur = 6 })
		rec("M7 post 2, no jump (auto 540°)", r, not has(r, "timeout"))
		r = P.trial({ settle = V(-30, 29, 50), pos = V(-30, 28.47, 40), vel = V(0, 24.43, -26), look = V(0, 0, -1), jumpRide = { 0.6 }, dur = 5 })
		rec("M8 post 2, late release 0.6 s", r, not has(r, "timeout"))
		r = P.untilOn({ settle = V(4, 11, 116), pos = V(-1, 11.5, 122), look = V(-1, 0, 0) }, { M = true, H = true, Basin = true }, 4)
		rec("M9 launch pad, no W (bounces in place)", r, not has(r, "Basin@"))
	else
		for i = 1, 5 do
			local jr = if i == 4 then 1.0 elseif i == 5 then 1.2 else nil
			local r = P.trial({ settle = V(-30, 51, 146), pos = V(-30 + (i - 3) * 0.5, 50.47, 150), vel = V(0, 24.43, -26), look = V(0, 0, -1), jumpRide = jr, dur = 6 })
			rec("O8." .. i, r, has(r, "zip>G@") or has(r, "zip>Perch@") or (jr ~= nil and has(r, "zip>?@")))
			task.wait(1.3)
		end
		for i = 1, 5 do
			local t = 0.18 + i * 0.06
			local r = P.trial({ settle = V(-30, 29, 50), pos = V(-30, 28.47, 40), vel = V(0, 24.43, -26), look = V(0, 0, -1), jumpRide = { t }, dur = 5 })
			rec(("O9.%d rel@%.2f"):format(i, t), r, has(r, "S@") or has(r, "N@") or has(r, "G@") or has(r, "?@(-50,3"))
			task.wait(0.8)
		end
	end
	return table.concat(out, " || ")
end

-- mean of LeftHand / RightHand relative to the root (root space: x right, y up, -z forward), averaged over `dur` s
function P.hands(dur: number?): string
	local c, _, root = P.char()
	local lh, rh = c:FindFirstChild("LeftHand"), c:FindFirstChild("RightHand")
	local sum, n, t0, spread = Vector3.zero, 0, os.clock(), 0
	repeat
		local mid = (lh.Position + rh.Position) / 2
		sum += root.CFrame:PointToObjectSpace(mid)
		spread += (lh.Position - rh.Position).Magnitude
		n += 1
		task.wait()
	until os.clock() - t0 >= (dur or 1)
	local m = sum / n
	return ("handReach up %.2f, right %.2f, forward %.2f, hands %.2f apart (n %d)"):format(m.Y, m.X, -m.Z, spread / n, n)
end

_G.KP = P
return P
