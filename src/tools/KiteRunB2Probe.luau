-- Kite Run Batch 2 probe + lap driver (not synced): sections C / D / E, ONE pass. Copy into a temporary ModuleScript
-- ReplicatedStorage.KRB2ProbeTmp in Edit, Play, require it on the Client (sets _G.KB2), call P.run(g) / P.lap(), then DELETE it.
-- Drivers: InputAction:Fire (Movement Jump, Rides RideJump, RideBody RideJump), MoveAction:Fire (W held), camera steered by a
-- RenderStep bind (MoveAction is camera-relative). Sprint = a real LeftShift held with user_keyboard_input before calling.
-- Lesson (lap): at a waypoint the steer heading points at the leftover offset, so every take-off re-faces first ("face"),
-- and precise take-offs settle (stop + wait) before a straight run-up.
-- Legs (P.leg) walk / jump / ride from where the body is; only a leg's optional `start` teleports (probe pass only, never in P.lap).
local Players, RunService = game:GetService("Players"), game:GetService("RunService")
local P = {}
local player = Players.LocalPlayer
local K = Vector3.new(6000, 200, 6200)
local V = Vector3.new
P.K = K

function P.char()
	local c = player.Character
	return c, c and c:FindFirstChildOfClass("Humanoid"), c and c:FindFirstChild("HumanoidRootPart")
end

---------------------------------------------------------------- camera (yaw only, third person behind the body)
local camYaw: Vector3 = V(0, 0, -1)
local camOn = false
function P.cam(on: boolean)
	if on and not camOn then
		RunService:BindToRenderStep("KB2Cam", Enum.RenderPriority.Camera.Value + 1, function()
			local _, _, root = P.char()
			if root then
				local f = camYaw
				local eye = root.Position + V(0, 4, 0) - f * 11
				workspace.CurrentCamera.CFrame = CFrame.lookAt(eye, root.Position + V(0, 1.5, 0) + f * 12)
			end
		end)
	elseif not on and camOn then
		RunService:UnbindFromRenderStep("KB2Cam")
	end
	camOn = on
end
local function face(dir: Vector3)
	local f = V(dir.X, 0, dir.Z)
	if f.Magnitude > 1e-3 then
		camYaw = f.Unit
	end
end

---------------------------------------------------------------- input
local function act(path: { string }): any
	local i: Instance? = player:FindFirstChild("PlayerScripts")
	for _, n in path do
		i = i and i:FindFirstChild(n)
	end
	return i
end
function P.jump()
	local _, hum = P.char()
	local st = hum:GetState()
	if st == Enum.HumanoidStateType.Running or st == Enum.HumanoidStateType.Landed then
		hum.Jump = true
	end
	local acts = {}
	for _, p in { { "Movement", "PeelMovement", "Jump" }, { "Rides", "PeelRides", "RideJump" }, { "RideBody", "PeelAirRides", "RideJump" } } do
		local a = act(p)
		if a then
			table.insert(acts, a)
		end
	end
	for _, a in acts do
		a:Fire(true)
	end
	task.delay(0.05, function()
		for _, a in acts do
			a:Fire(false)
		end
	end)
end
function P.move(v: Vector2)
	local pm = game:GetService("StarterPlayer"):FindFirstChild("PlayerModule")
	local ic = pm and pm:FindFirstChild("InputContexts")
	local cc = ic and ic:FindFirstChild("CharacterContext")
	local ma = cc and cc:FindFirstChild("MoveAction")
	if ma then
		(ma :: any):Fire(v)
	end
end

---------------------------------------------------------------- floor + watch points
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
local function floorName(): string?
	local _, hum, root = P.char()
	if hum.FloorMaterial == Enum.Material.Air then
		return nil
	end
	rp.FilterDescendantsInstances = { player.Character }
	local hit = workspace:Raycast(root.Position, V(0, -6, 0), rp)
	return if hit then hit.Instance.Name else "?"
end
local function lp3(p: Vector3): string
	local l = p - K
	return ("(%.1f,%.1f,%.1f)"):format(l.X, l.Y, l.Z)
end

-- D's rotated frame (SectionD.luau): P(s, y, w), K-local
local r10 = math.sqrt(10)
local function Pd(s: number, y: number, w: number?): Vector3
	w = w or 0
	return V(150 - 3 / r10 * s - 1 / r10 * w, y, 110 + 1 / 3 - 1 / r10 * s + 3 / r10 * w)
end
P.Pd = Pd
-- candidate main-line banana spots (root height), K-local: min distance of the root path is logged per leg / lap
local zipA, zipB = V(138.616, 113.5, 106.539), V(89.284, 88.5, 90.095)
P.watch = {
	A_KL1 = V(-58, 38, 61),
	A_Rail1End = V(-6, 25.8, 170),
	B_Wheel1 = V(40, 27.5 - 9 * math.cos(math.rad(30)), 96 - 9 * math.sin(math.rad(30))),
	B_Lip = V(181, 14, 111.5),
	C_Wheel = V(146, 42.47 - 12 * math.cos(math.rad(20)), 118.2 - 12 * math.sin(math.rad(20))),
	C_RailEast = V(170, 38.75 + 12.25 * 12 / 25 + 2.47, 118),
	C_P1 = V(159.2, 80, 97.7),
	C_P2 = V(157, 105, 116.1),
	D_Zip = zipA + (zipB - zipA).Unit * 7 - V(0, 4.5, 0),
	D_Hoop2 = Pd(143, 72.18),
	D_Hoop3 = Pd(151, 72.64),
	D_LOSail = Pd(163.5, 69.5),
	E_Rail = V(-7, 61.5, 36),
	E_BellLine = V(-21, 51.9, 12),
	E_Finish = V(-49.5, 36.6, 12),
}
local watchMin: { [string]: number } = {}
local watchConn: RBXScriptConnection? = nil
local lastRoot: Vector3? = nil
local finishX: { string } = {}
local function segDist(a: Vector3, b: Vector3, p: Vector3): number
	local ab = b - a
	local l2 = ab:Dot(ab)
	local s = if l2 > 1e-9 then math.clamp((p - a):Dot(ab) / l2, 0, 1) else 0
	return (a + ab * s - p).Magnitude
end
function P.watchStart()
	watchMin, lastRoot, finishX = {}, nil, {}
	if watchConn then
		watchConn:Disconnect()
	end
	watchConn = RunService.Heartbeat:Connect(function()
		local _, _, root = P.char()
		if not root then
			return
		end
		local now = root.Position - K
		local prev = lastRoot or now
		for name, w in P.watch do
			local d = segDist(prev, now, w)
			if d < (watchMin[name] or math.huge) then
				watchMin[name] = d
			end
		end
		if prev.X > -49 and now.X <= -49 and #finishX < 4 then -- root crossing the finish plane
			table.insert(finishX, ("x-49 root y %.1f z %.1f"):format(now.Y, now.Z))
		end
		lastRoot = now
	end)
end
function P.watchReport(maxD: number?): string
	local out = {}
	for name, d in watchMin do
		if d <= (maxD or 8) then
			table.insert(out, ("%s %.1f"):format(name, d))
		end
	end
	table.sort(out)
	return table.concat(out, ", ") .. (if #finishX > 0 then " | " .. table.concat(finishX, "; ") else "")
end

---------------------------------------------------------------- leg executor
-- steps: { "go", wp, tol?, until? } steer to wp with W held (done at tol, or when standing on a floor named in `until`);
-- { "jump" }; { "ride", kind, release? } (wait for the catch, then jump after `release` s or wait for the ride to end);
-- { "land", names?, dur? } (wait until standing on a named floor / any non-pad floor); { "face", dir }; { "wait", s };
-- { "stop" } (let go of W); { "chimney" } (kick up the old-loop chimney, then steer south onto C).
local function waitGround(dur: number)
	local t0 = os.clock()
	while not floorName() and os.clock() - t0 < dur do
		task.wait()
	end
end
local function isPad(n: string): boolean
	return string.find(n, "Pad") ~= nil or string.find(n, "Recover") ~= nil or string.find(n, "Bed") ~= nil or n == "Trampoline"
		or n == "D_Lift"
end
function P.leg(name: string, steps: { any }, start: { any }?): string
	local _, hum, root = P.char()
	P.cam(true)
	if start then -- probe pass only: settle, then place at the leg's start
		local pos, look = start[1], start[2]
		face(look)
		root.CFrame = CFrame.lookAt(K + pos, K + pos + camYaw)
		root.AssemblyLinearVelocity = Vector3.zero
		task.wait(0.6)
	end
	local t0 = os.clock()
	local log = {}
	local rides = {}
	local rideConn = RunService.Heartbeat:Connect(function()
		local r = player:GetAttribute("Ride")
		if r and rides[#rides] ~= r then
			table.insert(rides, r)
		elseif not r and rides[#rides] and rides[#rides] ~= "-" then
			table.insert(rides, "-")
		end
	end)
	local ok = true
	for i, s in steps do
		local kind = s[1]
		if hum.Health <= 0 or root.Position.Y - K.Y < -40 then
			table.insert(log, "LEFT MAP / dead @" .. lp3(root.Position))
			ok = false
			break
		end
		if kind == "go" then
			local wp: Vector3 = s[2]
			local tol = s[3] or 2
			local untilSet = s[4]
			local t1 = os.clock()
			local res = "timeout"
			while os.clock() - t1 < (s[5] or 12) do
				local d = (K + wp) - root.Position
				if not player:GetAttribute("Ride") then
					face(d)
				end
				P.move(Vector2.new(0, 1))
				if untilSet then
					local f = floorName()
					if f and untilSet[f] then
						res = "on " .. f
						break
					end
				elseif V(d.X, 0, d.Z).Magnitude <= tol then
					res = "at"
					break
				end
				if hum.Health <= 0 or root.Position.Y - K.Y < -40 then
					res = "LEFT MAP"
					break
				end
				task.wait()
			end
			if res ~= "at" then
				table.insert(log, ("%d go %s -> %s @%s"):format(i, lp3(K + wp), res, lp3(root.Position)))
			end
			if res == "timeout" or res == "LEFT MAP" then
				ok = false
				break
			end
		elseif kind == "jump" then
			P.jump()
			if s[2] then -- scripted sprint-jump launch (Batch 1 method): sprint cannot be driven from a script
				task.wait()
				root.AssemblyLinearVelocity = camYaw * s[2] + V(0, 24.43, 0)
				hum:ChangeState(Enum.HumanoidStateType.Freefall)
			end
		elseif kind == "ride" then
			local t1 = os.clock()
			while player:GetAttribute("Ride") ~= s[2] and os.clock() - t1 < (s[4] or 3) do
				task.wait()
			end
			if player:GetAttribute("Ride") ~= s[2] then
				table.insert(log, ("%d NO CATCH %s @%s"):format(i, s[2], lp3(root.Position)))
				ok = false
				break
			end
			local caught = os.clock()
			local catchAt = lp3(root.Position)
			if s[3] then
				task.wait(s[3])
				P.jump()
				table.insert(log, ("%d %s catch %s rel %.2f @%s"):format(i, s[2], catchAt, os.clock() - caught, lp3(root.Position)))
			else
				while player:GetAttribute("Ride") == s[2] and os.clock() - caught < 8 do
					task.wait()
				end
				table.insert(log, ("%d %s catch %s ride %.2f exit %s"):format(i, s[2], catchAt, os.clock() - caught, lp3(root.Position)))
			end
		elseif kind == "land" then
			local t1 = os.clock()
			local res = "timeout"
			task.wait(0.15)
			while os.clock() - t1 < (s[3] or 6) do
				local f = floorName()
				if f and not player:GetAttribute("Ride") then
					if (s[2] and s[2][f]) or (not s[2] and not isPad(f)) then
						res = f
						break
					end
				end
				if hum.Health <= 0 or root.Position.Y - K.Y < -40 then
					res = "LEFT MAP"
					break
				end
				task.wait()
			end
			table.insert(log, ("%d land %s @%s"):format(i, res, lp3(root.Position)))
			if s[2] and not s[2][res] then
				ok = false
				break
			end
		elseif kind == "face" then
			face(s[2])
		elseif kind == "wait" then
			task.wait(s[2])
		elseif kind == "stop" then
			P.move(Vector2.zero)
		elseif kind == "chimney" then
			-- old-loop chimney (KiteRunProbe.chimney): camera looks south (+z), camera-right is -x
			face(V(0, 0, 1))
			waitGround(1)
			P.move(Vector2.new(-1, 0.5))
			P.jump()
			task.wait()
			root.AssemblyLinearVelocity = V(12, 24.43, 10) -- the old-loop chimney launch (KiteRunProbe.chimney)
			hum:ChangeState(Enum.HumanoidStateType.Freefall)
			local lastWall, kicks, t1 = 0, 0, os.clock()
			local conn = RunService.Heartbeat:Connect(function()
				local x = root.Position.X - K.X
				if root.Position.Y - K.Y - 2.47 > 25.5 then
					lastWall = 99
					P.move(Vector2.new(0, 1))
					return
				end
				P.move(Vector2.new(if root.AssemblyLinearVelocity.X > 0 then -1 else 1, 0.5))
				local w = if x > -54.6 then 1 elseif x < -61.4 then -1 else 0
				if w ~= 0 and w ~= lastWall and root.Position.Z - K.Z < 161 then -- only inside the chimney, never over C
					lastWall = w
					kicks += 1
					P.jump()
				end
			end)
			task.wait(0.3)
			while os.clock() - t1 < 4 and not floorName() do
				task.wait()
			end
			conn:Disconnect()
			P.move(Vector2.zero)
			task.wait(0.6) -- the landing carries ~25 south: let the C parapet stop it
			table.insert(log, ("%d chimney kicks %d -> %s @%s"):format(i, kicks, floorName() or "air", lp3(root.Position)))
		end
	end
	rideConn:Disconnect()
	P.move(Vector2.zero)
	local s = ("%s: %s %.1fs [%s] %s"):format(name, if ok then "ok" else "FAIL", os.clock() - t0, table.concat(rides, ">"),
		table.concat(log, "; "))
	return s, ok
end

local function T(names: { string }): { [string]: boolean }
	local t = {}
	for _, n in names do
		t[n] = true
	end
	return t
end
P.T = T

---------------------------------------------------------------- main-line legs (K-local waypoints; numbers in kiterun-layout.md "Batch 2")
local N, S, E, W = V(0, 0, -1), V(0, 0, 1), V(1, 0, 0), V(-1, 0, 0)
local U = Pd(1, 0) - Pd(0, 0)
P.legs = {
	-- A: Start -> jump to A -> Kite Line 1 -> B -> chimney -> C -> Peel Rail 1 -> D -> walk to E -> F
	{ "A1 S->A->KL1->B", { { "go", V(-58, 30, 20.5), 1.2 }, { "jump", 30 }, { "land", T({ "A" }) }, { "go", V(-58, 30, 46), 1.2 }, { "jump", 30 },
		{ "ride", "zip" }, { "land", T({ "B" }) } }, { V(-58, 32.5, 8), S } },
	{ "A2 B->chimney->C", { { "go", V(-58, 14, 146), 1.2 }, { "chimney" }, { "land", T({ "C" }) } }, { V(-58, 16.5, 132), S } },
	{ "A3 C->Rail1->D", { { "go", V(-58, 24, 170), 1.5 }, { "face", E }, { "go", V(-56, 24, 170), 1 }, { "face", E }, { "jump", 26 }, { "ride", "rail" },
		{ "land", T({ "D" }) } }, { V(-60, 26.5, 165), E } },
	{ "A4 D->E->F", { { "go", V(16, 20, 165), 2 }, { "go", V(28, 15, 158), 2 }, { "go", V(40, 15, 152), 2 }, { "go", V(40, 13, 116), 2 } },
		{ V(8, 22.5, 170), E } },
	-- B: F -> Pinwheel 1 -> W -> pier -> Glide Kite -> Q -> slide ramp -> lane -> Pinwheel 2 -> T1
	{ "B1 F->Wheel1->W", { { "go", V(40, 13, 108.5), 1 }, { "jump" }, { "ride", "wheel", 0.5 }, { "land", T({ "W" }) } }, { V(40, 15.5, 122), N } },
	{ "B2 W->pier->kite->Q", { { "go", V(45, 25, 70), 2 }, { "go", V(72, 25, 70), 1 }, { "jump", 30 }, { "ride", "glide" }, { "land", T({ "Q" }) } },
		{ V(40, 27.5, 76), E } },
	{ "B3 Q->lip->Wheel2->T1", { { "go", V(181, 16, 84), 2 }, { "go", V(181, 10.5, 112), 1, nil }, { "ride", "wheel", 0.58 }, { "land", T({ "T1" }) } },
		{ V(177, 18.5, 70), S } },
	-- C: T1 -> G0 -> wheel -> G1N -> rail -> G2 -> P1 -> G3N -> P2 -> TT
	{ "C1 T1->G0 stripe", { { "go", V(181, 24, 154), 1.5 }, { "go", V(155, 25, 154), 1.5 }, { "go", V(155, 25, 136), 1.5 }, { "go", V(146, 25, 134.5), 1.2 } },
		{ V(181, 26.5, 145), S } },
	{ "C2 G0->Wheel->G1N", { { "go", V(146, 25, 135), 1 }, { "stop" }, { "face", N }, { "wait", 0.5 }, { "go", V(146, 25, 130.2), 0.8 }, { "face", N }, { "jump" }, { "ride", "wheel", 0.63 }, { "land", T({ "C_G1N" }) } }, { V(146, 27.5, 136), N } },
	{ "C3 G1N->Rail->G2", { { "go", V(170, 37, 94.3), 0.5, nil, 6 }, { "stop" }, { "face", S }, { "wait", 0.4 }, { "go", V(170, 37, 96.0), 0.5 }, { "face", S }, { "jump" }, { "ride", "rail" },
		{ "land", T({ "C_G2" }) } }, { V(158, 39.5, 97), E } },
	{ "C4 G2->P1->G3N", { { "go", V(151, 68, 97.7), 1.2 }, { "face", E }, { "go", V(172, 85, 97.7), 1, T({ "C_G3N" }) } }, { V(152, 70.5, 104), N } },
	{ "C5 G3N->P2->TT", { { "go", V(172, 85, 112), 1.5 }, { "go", V(172, 85, 116.1), 1 }, { "face", W }, { "go", V(140, 100, 116.1), 1, T({ "C_TT" }) } },
		{ V(170, 87.5, 98), S } },
	-- D: TT -> Long Drop -> R1 -> Loft 1 -> RL -> Loft 2 -> H1/H2/H3 -> LO
	{ "D1 TT->Z->...->LO", { { "go", Pd(-4, 100), 1.2 }, { "face", U }, { "go", Pd(4, 100), 0.8 }, { "face", U }, { "jump" }, { "ride", "zip" },
		{ "go", Pd(200, 66), 1, T({ "D_LO" }), 14 } }, { V(147, 102.5, 116), E } },
	-- E: LO -> gate -> Homecoming Rail -> Bell Loft -> Bell Line -> S (Finish)
	{ "E1 LO->gate->rail->loft", { { "go", Pd(163.2, 66, -3), 1 }, { "go", Pd(163.2, 66, -9), 0.8 }, { "go", V(-7, 66, 48.5), 1 }, { "face", N },
		{ "go", V(-7, 46, 20), 1, T({ "E_BellLoft" }), 6 } }, { V(-1.5, 68.5, 59.8), W } },
	{ "E2 loft->Bell Line->S", { { "go", V(-1, 46, 12), 1.2 }, { "face", W }, { "go", V(-8.5, 46, 12), 0.8 }, { "face", W }, { "jump" }, { "ride", "zip" },
		{ "land", T({ "S", "Parapet", "E_FinishSail" }) } }, { V(-4, 48.5, 6), W } },
}

-- Probe pass groups. g 1..3 = main-line legs of C / D / E from placed starts (with banana watch), g 4..6 = deliberate misses.
function P.trial(name: string, start: { any }, vel: Vector3?, steps: { any }): string
	local _, hum, root = P.char()
	P.cam(true)
	face(start[2])
	root.CFrame = CFrame.lookAt(K + start[1], K + start[1] + camYaw)
	root.AssemblyLinearVelocity = Vector3.zero
	task.wait(0.6)
	if vel then -- airborne launch (sprint-jump velocity), W held through take-off
		P.move(Vector2.new(0, 1))
		root.AssemblyLinearVelocity = vel
		hum:ChangeState(Enum.HumanoidStateType.Freefall)
	end
	return (P.leg(name, steps))
end
function P.run(g: number): string
	local out = {}
	local function leg(i: number)
		local l = P.legs[i]
		P.watchStart()
		local s = P.leg(l[1], l[2], l[3])
		table.insert(out, s .. " || watch: " .. P.watchReport())
		task.wait(0.5)
	end
	local function tr(name, start, vel, steps)
		P.watchStart()
		table.insert(out, P.trial(name, start, vel, steps) .. " || watch: " .. P.watchReport(5))
		task.wait(0.5)
	end
	local any = nil
	if g == 1 then
		for i = 8, 12 do
			leg(i)
		end
	elseif g == 2 then
		leg(13)
	elseif g == 3 then
		leg(14)
		leg(15)
	elseif g == 4 then -- C misses: wheel early / late / no press / sprint entry; rail bails; P1 / P2 neutral; Ps one try; T1 wall hang
		local wl = { V(146, 27.5, 134), N }
		local wv = V(0, 24.43, -20)
		tr("C2m wheel early 0.40", wl, wv, { { "ride", "wheel", 0.40 }, { "land", any, 6 } })
		tr("C2m wheel late 0.85", wl, wv, { { "ride", "wheel", 0.85 }, { "land", any, 6 } })
		tr("C2m wheel no press", wl, wv, { { "ride", "wheel" }, { "land", any, 6 } })
		tr("C2m wheel sprint entry rel 0.60", wl, V(0, 24.43, -30), { { "ride", "wheel", 0.60 }, { "land", any, 6 } })
		local rl = { V(170, 39.5, 92.8), S }
		local rv = V(0, 24.43, 20)
		tr("C3m rail bail 0.6", rl, rv, { { "ride", "rail", 0.6 }, { "land", any, 6 } })
		tr("C3m rail bail 1.4", rl, rv, { { "ride", "rail", 1.4 }, { "land", any, 6 } })
		tr("C3m rail bail 2.2", rl, rv, { { "ride", "rail", 2.2 }, { "land", any, 6 } })
		tr("C4m P1 neutral (W let go on the bed)", { V(150, 70.5, 97.7), E }, nil,
			{ { "go", V(155, 68, 97.7), 0.5 }, { "stop" }, { "wait", 2.5 }, { "land", any, 4 } })
		tr("C5m P2 stand on bed (no input)", { V(165, 87.6, 116.1), W }, nil, { { "wait", 2.5 }, { "land", any, 4 } })
		tr("C7 Ps tilted pad, one try", { V(162.5, 39.5, 100), S }, V(0, 24.43, 30),
			{ { "wait", 0.6 }, { "face", N }, { "go", V(162.5, 68, 100), 1, T({ "C_G2", "C_G1N", "C_G1E", "C_W", "C_G0", "C_G1S" }), 4 } })
		tr("B3c wall hang: Pinwheel 2 low release 0.40, W held", { V(181, 18.5, 84), S }, V(0, 0, 30),
			{ { "go", V(181, 10.5, 112), 1 }, { "ride", "wheel", 0.40 }, { "wait", 2.5 } })
		local _, _, root = P.char()
		table.insert(out, "  wall hang end: root " .. lp3(root.Position) .. " vy " .. ("%.1f"):format(root.AssemblyLinearVelocity.Y))
	elseif g == 5 then -- D misses: Z early 0.40 (water -> lift), 0.60 (shelf), TT walk-off without the trolley, lift pad
		local zl = { V(151.9, 102.5, 111), U }
		local zv = U * 30 + V(0, 24.43, 0)
		local p = Pd(2, 100)
		local function zt(name, rel)
			tr(name, { p + V(0, 2.5, 0), U }, zv, { { "ride", "zip", rel }, { "land", any, 6 } })
		end
		zt("D1m Z release 0.40", 0.40)
		zt("D1m Z release 0.60", 0.60)
		tr("D1m TT walk-off, no trolley", zl, nil, { { "go", Pd(20, 100), 1, T({ "Basin", "D_ThreadShelf", "W", "F", "KitePier", "Apron" }), 6 } })
		tr("D2 lift pad -> Loft 1", { V(76, -6.5, 89.5), W }, nil, { { "go", V(40, 70, 89.5), 1, T({ "D_LiftTower", "D_Loft1", "D_LiftBridge" }), 8 } })
		tr("D1m R1 hop (high line) 0.29", { p + V(0, 2.5, 0), U }, zv,
			{ { "ride", "zip" }, { "ride", "rail", 0.29 }, { "go", Pd(200, 66), 1, T({ "D_LO" }), 8 } })
	elseif g == 6 then -- E misses: rail early bail, no Bell Line jump (walk off west), Bell Line release at x -25, LO west-edge walk-off
		tr("E1m rail bail 0.2", { V(-7, 68.5, 52), N }, nil, { { "go", V(-7, 46, 20), 1, nil, 3 }, { "land", any, 6 } })
		tr("E2m walk off the loft west (no jump)", { V(-10, 48.5, 12), W }, nil, { { "go", V(-60, 30, 12), 1, T({ "G", "N", "S", "Basin" }), 6 } })
		tr("E2m Bell Line release at 0.30", { V(-10, 48.5, 12), W }, V(-30, 24.43, 0), { { "ride", "zip", 0.30 }, { "land", any, 6 } })
		tr("E2m Bell Line no-shift walk jump", { V(-10, 48.5, 12), W }, V(-20, 24.43, 0), { { "ride", "zip" }, { "land", any, 6 } })
		tr("E3 skip: LO west edge walk-off at z 50", { V(-4, 68.5, 49.5), W }, nil, { { "go", V(-40, 26, 49.5), 1, T({ "G", "Basin", "E_BellLoft" }), 6 } })
	end
	P.cam(false)
	return table.concat(out, "\n")
end

-- Full timed lap: arm on Start, run every main-line leg in order without teleports. Returns the leg log + watch report.
function P.lap(): string
	local _, _, root = P.char()
	local out = {}
	P.watchStart()
	P.cam(true)
	local t0 = os.clock()
	for i, l in P.legs do
		if i == 1 then -- onto the Start disc, wait for the HUD to arm
			root.CFrame = CFrame.lookAt(K + l[3][1], K + l[3][1] + l[3][2])
			root.AssemblyLinearVelocity = Vector3.zero
			face(l[3][2])
			task.wait(2)
			t0 = os.clock()
		end
		local s, ok = P.leg(l[1], l[2])
		table.insert(out, ("[%.1f] "):format(os.clock() - t0) .. s)
		if not ok then
			break
		end
	end
	table.insert(out, ("lap wall %.1fs, end %s || watch: %s"):format(os.clock() - t0, lp3(root.Position), P.watchReport(6)))
	P.cam(false)
	return table.concat(out, "\n")
end

_G.KB2 = P
return P
