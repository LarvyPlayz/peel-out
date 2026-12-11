-- Promo capture helpers (Client, Play). Sets _G.PO. Adapted from src/tools/KiteRunProbe.luau; touches nothing in the place.
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local P = {}
local K = Vector3.new(6000, 200, 6200)
P.K = K
function P.char() local c = player.Character return c, c and c:FindFirstChildOfClass("Humanoid"), c and c:FindFirstChild("HumanoidRootPart") end
function P.place(lp, vel, look)
	local _, hum, root = P.char()
	local pos = K + lp
	local f = look or Vector3.new(0, 0, 1)
	root.CFrame = CFrame.lookAt(pos, pos + Vector3.new(f.X, 0, f.Z))
	root.AssemblyLinearVelocity = vel or Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	if vel then hum:ChangeState(Enum.HumanoidStateType.Freefall) end
	local cam = workspace.CurrentCamera
	if player:GetAttribute("FirstPerson") ~= false then
		cam.CFrame = CFrame.lookAt(pos + Vector3.new(0, 1.5, 0), pos + Vector3.new(f.X, 1.5, f.Z))
	else
		cam.CFrame = CFrame.lookAt(pos - Vector3.new(f.X, 0, f.Z) * 11 + Vector3.new(0, 4, 0), pos + Vector3.new(f.X, 0, f.Z) * 6)
	end
end
local function act(path) local i = player:FindFirstChild("PlayerScripts") for _, n in path do i = i and i:FindFirstChild(n) end return i end
function P.jump()
	local _, hum = P.char()
	local st = hum:GetState()
	if st == Enum.HumanoidStateType.Running or st == Enum.HumanoidStateType.Landed then hum.Jump = true end
	local acts = { act({ "Movement", "PeelMovement", "Jump" }), act({ "Rides", "PeelRides", "RideJump" }) }
	for _, a in acts do if a then a:Fire(true) end end
	task.delay(0.05, function() for _, a in acts do if a then a:Fire(false) end end end)
end
function P.move(v)
	local pm = game:GetService("StarterPlayer"):FindFirstChild("PlayerModule")
	local ma = pm and pm:FindFirstChild("InputContexts") and pm.InputContexts:FindFirstChild("CharacterContext") and pm.InputContexts.CharacterContext:FindFirstChild("MoveAction")
	if ma then ma:Fire(v) end
	return ma ~= nil
end
-- o = { settle?, settleT?, pos, vel?, look, move?, jumpRide? (s after catch, or per-ride table), rideMove?, dur?, tail? }
function P.trial(o)
	local _, hum, root = P.char()
	if o.settle then P.place(o.settle, nil, o.look) task.wait(o.settleT or 0.8) end
	P.place(o.pos, o.vel, o.look)
	if o.move then P.move(o.move) end
	local t0, rides, lastRide, caughtAt, rj = os.clock(), {}, nil, nil, 0
	local result = "timeout"
	while os.clock() - t0 < (o.dur or 6) do
		local now = os.clock() - t0
		local r = player:GetAttribute("Ride")
		if r and r ~= lastRide then table.insert(rides, r) caughtAt = now rj = 0 end
		lastRide = r
		local jr = o.jumpRide and (if type(o.jumpRide) == "table" then o.jumpRide[#rides] else o.jumpRide)
		if r and jr and caughtAt and rj == 0 and now - caughtAt >= jr then rj = 1 if o.rideMove then P.move(o.rideMove) end P.jump() end
		if not r and now > 0.3 and hum.FloorMaterial ~= Enum.Material.Air then result = ("landed t%.1f"):format(now) break end
		task.wait()
	end
	task.wait(o.tail or 0.6)
	P.move(Vector2.zero)
	return table.concat(rides, ">") .. ">" .. result
end
_G.PO = P
return "ok"
