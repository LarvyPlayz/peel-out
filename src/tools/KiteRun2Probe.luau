-- Kite Run 2.0 bench probe (not synced). Copy into a temporary ModuleScript ReplicatedStorage.KR2ProbeTmp in Edit, build the bench
-- (KiteRun.luau "bench"), Play, require it on the Client (sets _G.KR2), then DELETE the ModuleScript.
-- P.watch(dur) records every ride event in the background (drive the body with real keys meanwhile), P.report() summarises it.
-- P.trial(o) = scripted run: place, launch, press jump `rel` s after the catch (test-only InputAction:Fire), then report.
local Players, RunService = game:GetService("Players"), game:GetService("RunService")
local CS = game:GetService("CollectionService")
local AirRideMath = require(game:GetService("ReplicatedStorage").Shared.AirRideMath)
local P = {}
local player = Players.LocalPlayer
local K = Vector3.new(6000, 200, 6200)
P.K = K
local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

function P.char()
	local c = player.Character
	return c, c and c:FindFirstChildOfClass("Humanoid"), c and c:FindFirstChild("HumanoidRootPart")
end

-- teleport to local pos facing look; with vel: airborne at that velocity
function P.place(lp: Vector3, vel: Vector3?, look: Vector3?)
	local _, hum, root = P.char()
	local pos = K + lp
	local f = flat(look or Vector3.new(0, 0, -1))
	root.CFrame = CFrame.lookAt(pos, pos + f)
	root.AssemblyLinearVelocity = vel or Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	if vel then
		hum:ChangeState(Enum.HumanoidStateType.Freefall)
	end
	workspace.CurrentCamera.CFrame = CFrame.lookAt(pos + Vector3.new(0, 1.5, 0), pos + Vector3.new(0, 1.5, 0) + f)
end

local function act(path: { string }): InputAction?
	local i: Instance? = player:FindFirstChild("PlayerScripts")
	for _, n in path do
		i = i and i:FindFirstChild(n)
	end
	return i :: any
end
-- Space as every Space action sees it (test-only Fire)
function P.jump()
	local _, hum = P.char()
	local st = hum:GetState()
	if st == Enum.HumanoidStateType.Running or st == Enum.HumanoidStateType.Landed then
		hum.Jump = true
	end
	local acts = { act({ "Movement", "PeelMovement", "Jump" }), act({ "Rides", "PeelRides", "RideJump" }), act({ "RideBody", "PeelAirRides", "RideJump" }) }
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
	local ma = pm and pm.InputContexts.CharacterContext:FindFirstChild("MoveAction")
	if ma then
		ma:Fire(v)
	end
end

-- nearest tagged part of a tag to a world point
local function nearest(tag: string, p: Vector3): BasePart?
	local best, bd = nil, math.huge
	for _, inst in CS:GetTagged(tag) do
		if inst:IsA("BasePart") and (inst.Position - p).Magnitude < bd then
			best, bd = inst, (inst.Position - p).Magnitude
		end
	end
	return best
end

---------------------------------------------------------------- recorder
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
rp.RespectCanCollide = true
function P.watch(dur: number)
	local _, hum, root = P.char()
	rp.FilterDescendantsInstances = { player.Character }
	local log = {}
	P.log, P.done = log, false
	local t0, last = os.clock(), root.Position
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		local pos = root.Position
		local floorHit = hum.FloorMaterial ~= Enum.Material.Air and workspace:Raycast(pos, Vector3.new(0, -4, 0), rp)
		table.insert(log, {
			t = os.clock() - t0, pos = pos, v = (pos - last) / dt, set = root.AssemblyLinearVelocity, look = root.CFrame.LookVector,
			ride = player:GetAttribute("Ride"), want = player:GetAttribute("RideSpeed"), st = hum:GetState().Name,
			floor = floorHit and floorHit.Instance.Name or nil, hp = hum.Health,
		})
		last = pos
		if os.clock() - t0 > dur then
			conn:Disconnect()
			P.done = true
		end
	end)
end

-- one line per ride segment in P.log
function P.report(): { string }
	local log, out = P.log, {}
	local i = 1
	while i <= #log do
		local e = log[i]
		if e.ride and (i == 1 or not log[i - 1].ride) then
			local kind, c = e.ride, i
			local j = c
			while j <= #log and log[j].ride do
				j += 1
			end
			local cT = log[c].t
			-- speed error after 0.15 s (body velocity vs intended) and facing error at 0.2 s
			local maxDev, face = 0, nil
			local wheel = if kind == "wheel" then nearest("SwingWheel", log[c].pos) else nil
			local F = wheel and flat(wheel.CFrame.LookVector).Unit
			for k = c + 1, j - 1 do
				local x = log[k]
				if x.t - cT > 0.15 and x.want then
					maxDev = math.max(maxDev, math.abs(x.set.Magnitude - x.want) / x.want)
				end
				if not face and x.t - cT >= 0.2 then
					local travel = if F then F else flat(x.set)
					face = AirRideMath.yawError(x.look, travel)
				end
			end
			local s = ("%s catch@%.2f %s want %.1f | ride %.2fs maxDev %.1f%% face0.2 %s"):format(kind, cT, tostring(log[c].pos - K),
				log[c + 1] and log[c + 1].want or 0, (log[math.min(j, #log)].t - cT), maxDev * 100, face and ("%.1f"):format(face) or "-")
			if wheel and F then
				local rel = log[j - 1].pos
				local ang = math.deg(AirRideMath.wheelAngle(wheel.Position, F, rel))
				s ..= (" | rel angle %.0f"):format(ang)
			end
			if j <= #log then
				local ev = log[j].set -- the release frame (post-simulation)
				local relPos = log[j].pos
				s ..= (" | exit %s v(%.1f flat %.1f, vy %.1f)"):format(tostring(relPos - K), ev.Magnitude, flat(ev).Magnitude, ev.Y)
				local apex, land, cross = relPos.Y, nil, nil
				local refY = if wheel then wheel.Position.Y - ((wheel:GetAttribute("Radius") or 9) :: number) else relPos.Y
				for k = j + 1, #log do
					local x = log[k]
					if x.ride then
						s ..= " -> next ride " .. x.ride
						break
					end
					apex = math.max(apex, x.pos.Y)
					if not cross and k > j + 2 and x.pos.Y <= refY and log[k - 1].pos.Y > refY then
						cross = x.pos
					end
					if k > j + 3 and x.floor then
						land = x
						break
					end
				end
				s ..= (" | apex +%.1f over ref"):format(apex - refY)
				if wheel and F and cross then
					local d = flat(cross - wheel.Position) -- from the bottom point (under the hub)
					s ..= (" | crosses ref %.1f fwd %.1f side"):format(d:Dot(F), d:Dot(F:Cross(Vector3.yAxis)))
				end
				if land then
					s ..= (" | land %s @ %s after %.2fs"):format(land.floor, tostring(land.pos - K), land.t - log[j].t)
				end
				if log[#log].ride == nil then
					local _, hum, root = P.char()
					s ..= (" | end state %s, Ride=%s, constraints %d"):format(hum:GetState().Name, tostring(player:GetAttribute("Ride")),
						#root:GetChildren())
				end
			else
				s ..= " | still riding"
			end
			table.insert(out, s)
			i = j
		end
		i += 1
	end
	if #out == 0 then
		table.insert(out, "NO CATCH; last " .. tostring(log[#log].pos - K) .. " " .. log[#log].st)
	end
	return out
end

-- scripted trial: o = { settle, pos, vel, look, rel (s after catch, nil = no press), dur, move (Vector2 held) }
function P.trial(o): { string }
	if o.settle then
		P.place(o.settle, nil, o.look)
		task.wait(0.6)
	end
	P.watch(o.dur or 5)
	P.place(o.pos, o.vel, o.look)
	if o.move then
		P.move(o.move)
	end
	local caughtAt, pressed = nil, false
	while not P.done do
		local r = player:GetAttribute("Ride")
		if r and not caughtAt then
			caughtAt = os.clock()
		end
		if caughtAt and o.rel and not pressed and os.clock() - caughtAt >= o.rel then
			pressed = true
			P.jump()
		end
		if caughtAt and not r and os.clock() - caughtAt > 0.2 and o.stopOnLand then
			local _, hum = P.char()
			if hum.FloorMaterial ~= Enum.Material.Air then
				task.wait(0.1)
				break
			end
		end
		task.wait()
	end
	P.move(Vector2.zero)
	while not P.done do
		task.wait()
	end
	return P.report()
end

-- client-side temporary part (collides locally; the character is client-owned)
function P.temp(name: string, size: Vector3, lp: Vector3, tag: string?): BasePart
	local p = Instance.new("Part")
	p.Name, p.Size, p.Anchored, p.CFrame = name, size, true, CFrame.new(K + lp)
	p.Color = Color3.fromHex("FF00FF")
	p.Parent = workspace
	if tag then
		CS:AddTag(p, tag)
	end
	return p
end

_G.KR2 = P
return P
