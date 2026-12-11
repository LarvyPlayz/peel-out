-- Kite Run Batch 1 probe (not synced): section B edges + old-loop fixes + map-edge misses, ONE pass.
-- Copy into a temporary ModuleScript ReplicatedStorage.KRB1ProbeTmp in Edit, Play, require it on the Client (sets _G.KB1),
-- call P.run(1..5), then DELETE the ModuleScript. Drivers = KiteRunProbe / KiteRun2Probe (InputAction:Fire is test-only).
local Players = game:GetService("Players")
local P = {}
local player = Players.LocalPlayer
local K = Vector3.new(6000, 200, 6200)
local V = Vector3.new

function P.char()
	local c = player.Character
	return c, c and c:FindFirstChildOfClass("Humanoid"), c and c:FindFirstChild("HumanoidRootPart")
end

-- teleport to local pos facing look; with vel: airborne at that velocity
function P.place(lp: Vector3, vel: Vector3?, look: Vector3?)
	local _, hum, root = P.char()
	local pos = K + lp
	local l = look or V(0, 0, -1)
	local f = V(l.X, 0, l.Z).Unit
	root.CFrame = CFrame.lookAt(pos, pos + f)
	root.AssemblyLinearVelocity = vel or Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	if vel then
		hum:ChangeState(Enum.HumanoidStateType.Freefall)
	end
	workspace.CurrentCamera.CFrame = CFrame.lookAt(pos + V(0, 1.5, 0) - f * 10 + V(0, 3, 0), pos + V(0, 1.5, 0) + f * 10)
end

local function act(path: { string }): InputAction?
	local i: Instance? = player:FindFirstChild("PlayerScripts")
	for _, n in path do
		i = i and i:FindFirstChild(n)
	end
	return i :: any
end
local function jumpActs(): { InputAction }
	local out = {}
	for _, p in { { "Movement", "PeelMovement", "Jump" }, { "Rides", "PeelRides", "RideJump" }, { "RideBody", "PeelAirRides", "RideJump" } } do
		local a = act(p)
		if a then
			table.insert(out, a)
		end
	end
	return out
end
function P.jump()
	local _, hum = P.char()
	local st = hum:GetState()
	if st == Enum.HumanoidStateType.Running or st == Enum.HumanoidStateType.Landed then
		hum.Jump = true
	end
	local acts = jumpActs()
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

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
local function lp3(p: Vector3): string
	local l = p - K
	return ("(%.0f,%.0f,%.0f)"):format(l.X, l.Y, l.Z)
end

-- One trial. o = { settle?, pos, vel?, look, move? (Vector2 held), jumpRide? (s after the first catch), jumpAtX? (jump while riding
-- once root x <= this), tapMove? (s after the ride jump to let go of move), dur?, targets? (floor names that end it; default any
-- floor that is not a pad) }. Returns "rides>Floor@pos tT | rel Xs | minRootY over MLow".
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
	local t0, rides, lastRide, caughtAt, pressed, relT = os.clock(), {}, nil, nil, false, nil
	local result, mlow = "timeout", math.huge
	while os.clock() - t0 < (o.dur or 6) do
		local now = os.clock() - t0
		local r = player:GetAttribute("Ride")
		if r and r ~= lastRide then
			table.insert(rides, r)
			caughtAt = caughtAt or now
		end
		lastRide = r
		local l = root.Position - K
		if r and l.X >= -46 and l.X <= -14 and l.Z >= 108 and l.Z <= 124 then
			mlow = math.min(mlow, l.Y)
		end
		if r and not pressed and ((o.jumpRide and caughtAt and now - caughtAt >= o.jumpRide) or (o.jumpAtX and l.X <= o.jumpAtX)) then
			pressed, relT = true, now - (caughtAt or now)
			if o.rideMove then
				P.move(o.rideMove)
			end
			P.jump()
			if o.tapMove then
				task.delay(o.tapMove, function()
					P.move(Vector2.zero)
				end)
			end
		end
		if not r and now > 0.15 and hum.FloorMaterial ~= Enum.Material.Air then
			local hit = workspace:Raycast(root.Position, V(0, -6, 0), rp)
			local name = hit and hit.Instance.Name or "?"
			local stop = if o.targets then o.targets[name] else not (string.find(name, "Pad") or string.find(name, "Recover"))
			if stop then
				result = ("%s@%s t%.1f"):format(name, lp3(root.Position), now)
				break
			end
		end
		if hum.Health <= 0 or root.Position.Y - K.Y < -40 then
			result = "LEFT MAP / dead @" .. lp3(root.Position)
			break
		end
		task.wait()
	end
	if result == "timeout" then
		result = "timeout@" .. lp3(root.Position) .. " " .. hum:GetState().Name
	end
	P.move(Vector2.zero)
	local s = table.concat(rides, ">") .. (if #rides > 0 then ">" else "") .. result
	if relT then
		s ..= (" | rel %.2fs"):format(relT)
	end
	if mlow < math.huge then
		s ..= (" | min root over MLow %.1f (feet %.1f vs 40)"):format(mlow, mlow - 2.47)
	end
	task.wait(0.4)
	return s
end

local function T(names: { string }): { [string]: boolean }
	local t = {}
	for _, n in names do
		t[n] = true
	end
	return t
end

-- groups of the Batch 1 probe table (kiterun-layout.md "Batch 1")
function P.run(g: number): string
	local out = {}
	local function rec(name: string, o)
		table.insert(out, name .. ": " .. P.trial(o))
	end
	local N = V(0, 0, -1)
	if g == 1 then -- F -> Pinwheel 1 -> W; pier -> Glide Kite
		local f = { settle = V(40, 15.5, 114), pos = V(40, 15.47, 108), vel = V(0, 24.43, -30), look = N, dur = 5 }
		local f1 = table.clone(f)
		f1.jumpRide = 0.49
		rec("1a wheel1 rel 0.49", f1)
		local f2 = table.clone(f)
		f2.jumpRide = 0.52
		rec("1b wheel1 rel 0.52", f2)
		local f3 = table.clone(f)
		f3.jumpRide = 0.33
		rec("1c wheel1 early 0.33", f3)
		rec("1d wheel1 no press", f)
		local k = { settle = V(62, 27.5, 70), pos = V(72, 27.47, 70), vel = V(30, 24.43, 0), look = V(1, 0, 0), dur = 6 }
		rec("2a kite ride out", k)
		local k2 = table.clone(k)
		k2.jumpRide = 0.5
		rec("2b kite rel 0.5", k2)
		local k3 = table.clone(k)
		k3.jumpRide = 1.1
		rec("2c kite rel 1.1", k3)
		rec("2c' RecoverQ -> Q", { settle = V(143, -6, 70), pos = V(143, -6.5, 70), look = V(1, 0, 0), move = Vector2.new(0, 1), targets = T({ "Q" }), dur = 7 })
		rec("2d kite diagonal 20 deg", { settle = V(62, 27.5, 66), pos = V(72, 27.47, 65.6), vel = V(28.19, 24.43, 10.26), look = V(28.19, 0, 10.26), dur = 5 })
	elseif g == 2 then -- Q -> slide ramp -> lip -> Pinwheel 2 -> T1
		local q = { settle = V(181, 18.5, 84), pos = V(181, 18.47, 88), vel = V(0, 0, 30), look = V(0, 0, 1), move = Vector2.new(0, 1), dur = 6 }
		local q1 = table.clone(q)
		q1.jumpRide = 0.58
		rec("3a wheel2 rel 0.58", q1)
		local q2 = table.clone(q)
		q2.jumpRide = 0.62
		rec("3b wheel2 rel 0.62", q2)
		local q3 = table.clone(q)
		q3.jumpRide = 0.40
		rec("3c wheel2 low 0.40", q3)
		rec("3c' RecoverT -> lane", { settle = V(176, -6, 130), pos = V(176, -6.5, 130), look = N, move = Vector2.new(0, 1), targets = T({ "Lane" }), dur = 7 })
		rec("3d wheel2 no press", q)
	elseif g == 3 then -- T1 -> Kite Line 3
		local t = { settle = V(174, 26.5, 140), pos = V(170, 26.47, 140), vel = V(-30, 24.43, 0), look = V(-1, 0, 0), dur = 9 }
		rec("4a line3 ride out", t)
		local t2 = table.clone(t)
		t2.jumpAtX = 131
		rec("4b line3 jump-off at x 131", t2)
		rec("4b' RecoverF -> F", { settle = V(88, -6, 133), pos = V(88, -6.5, 133), look = V(-1, 0, 0), move = Vector2.new(0, 1), targets = T({ "F" }), dur = 7 })
	elseif g == 4 then -- old-loop fixes
		local h = { settle = V(6, 23, 166), pos = V(4, 22.47, 170), vel = V(26, 24.43, 0), look = V(1, 0, 0), jumpRide = 0.45, rideMove = Vector2.new(-1, 0),
			tapMove = 0.08, dur = 5 }
		rec("5a rail hop, A tapped 0.08 s (under-steer)", h)
		local h2 = table.clone(h)
		h2.tapMove = 1.5
		rec("5a' rail hop, A held (over-steer)", h2)
		rec("5b Kite Line 2 over MLow", { settle = V(-30, 51, 146), pos = V(-30, 50.47, 150), vel = V(0, 24.43, -26), look = N, dur = 6 })
		rec("5c RecoverS -> G", { settle = V(-54, -6, 40), pos = V(-54, -6.5, 40), look = V(1, 0, 0), move = Vector2.new(0, 1), targets = T({ "G" }), dur = 7 })
		rec("5d run west into the rim", { pos = V(-62, -6.5, 120), vel = V(-30, 0, 0), look = V(-1, 0, 0), move = Vector2.new(0, 1), targets = {}, dur = 3 })
	elseif g == 5 then -- map edge
		local w = { settle = V(60, 16, 140), pos = V(60, 17.5, 144), vel = V(26, 20, 0), look = V(1, 0, 0), dur = 5 }
		local w1 = table.clone(w)
		w1.jumpRide = 0.3
		rec("6a post 1 wrong side, rel 0.3", w1)
		local w2 = table.clone(w)
		w2.jumpRide = 0.5
		rec("6a' post 1 wrong side, rel 0.5", w2)
		-- (first version started at (185, 140) / (185, 150): inside the solid T1 block, the body fell through. Re-driven from open water.)
		rec("6b walk off the east basin (east)", { pos = V(183, -6.5, 128), look = V(1, 0, 0), move = Vector2.new(0, 1), targets = {}, dur = 3 })
		rec("6b' walk south past T1's east side", { pos = V(195.5, -6.5, 140), look = V(0, 0, 1), move = Vector2.new(0, 1), targets = {}, dur = 3 })
		rec("6b'' walk south-east", { pos = V(120, -6.5, 150), look = V(1, 0, 1), move = Vector2.new(0, 1), targets = {}, dur = 4 })
	end
	return table.concat(out, "\n")
end

_G.KB1 = P
return P
