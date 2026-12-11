-- Kite Run Batch 4 probe (not synced): section F feature slots, ONE pass. Copy into a temporary ModuleScript
-- ReplicatedStorage.KRB4ProbeTmp in Edit, Play, require it on the Client, call P.s1() .. P.s4(), P.rides(), then DELETE it.
-- Drivers as Batch 2: InputAction:Fire (Movement Jump / Slide, Rides RideJump), MoveAction:Fire (camera-relative W / A / D),
-- camera steered by a RenderStep bind (third person behind the body). Each drive starts with a teleport onto its deck.
local Players, RunService = game:GetService("Players"), game:GetService("RunService")
local P = {}
local player = Players.LocalPlayer
local K = Vector3.new(6000, 200, 6200)
local V = Vector3.new
local FM = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("FeatureMath") :: ModuleScript) :: any

local function char()
	local c = player.Character
	return c, c and c:FindFirstChildOfClass("Humanoid"), c and c:FindFirstChild("HumanoidRootPart")
end
local function lp(p: Vector3): string
	local l = p - K
	return ("(%.1f,%.1f,%.1f)"):format(l.X, l.Y, l.Z)
end

local camYaw = V(0, 0, 1)
RunService:BindToRenderStep("KB4Cam", Enum.RenderPriority.Camera.Value + 1, function()
	local _, _, root = char()
	if root and P.camOn then
		local eye = root.Position + V(0, 5, 0) - camYaw * 13
		workspace.CurrentCamera.CFrame = CFrame.lookAt(eye, root.Position + V(0, 1.5, 0) + camYaw * 10)
	end
end)
P.camOn = true
function P.face(d: Vector3)
	camYaw = V(d.X, 0, d.Z).Unit
end

local function act(path: { string }): any
	local i: Instance? = player:FindFirstChild("PlayerScripts")
	for _, n in path do
		i = i and i:FindFirstChild(n)
	end
	return i
end
function P.jump()
	local _, hum = char()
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
function P.slide(on: boolean)
	local a = act({ "Movement", "PeelMovement", "Slide" })
	if a then
		a:Fire(on)
	end
end
function P.move(x: number, y: number)
	local pm = game:GetService("StarterPlayer"):FindFirstChild("PlayerModule")
	local ic = pm and pm:FindFirstChild("InputContexts")
	local cc = ic and ic:FindFirstChild("CharacterContext")
	local ma = cc and cc:FindFirstChild("MoveAction")
	if ma then
		(ma :: any):Fire(Vector2.new(x, y))
	end
end

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
function P.floor(): string?
	local c, hum, root = char()
	if hum.FloorMaterial == Enum.Material.Air then
		return nil
	end
	rp.FilterDescendantsInstances = { c }
	local hit = workspace:Raycast(root.Position, V(0, -6, 0), rp)
	if not hit then
		return "?"
	end
	local n = hit.Instance.Name
	return if n == "Body" then hit.Instance.Parent.Name else n
end
function P.place(pos: Vector3, look: Vector3)
	local _, _, root = char()
	P.move(0, 0)
	P.slide(false)
	P.face(look)
	root.CFrame = CFrame.lookAt(K + pos, K + pos + camYaw)
	root.AssemblyLinearVelocity = Vector3.zero
	task.wait(0.7)
end
-- wait until standing on something other than `except`, or timeout; returns floor name
function P.land(timeout: number, except: string?): string
	local t0 = os.clock()
	task.wait(0.15)
	while os.clock() - t0 < timeout do
		local f = P.floor()
		if f and f ~= except then
			return f
		end
		task.wait()
	end
	return "none (" .. timeout .. " s)"
end
function P.pos(): string
	local _, _, root = char()
	return lp(root.Position)
end
-- path tracker: min distance of the root path to watch points (K-local), finish plane crossings, max speed
local function segDist(a: Vector3, b: Vector3, p: Vector3): number
	local ab = b - a
	local l2 = ab:Dot(ab)
	local s = if l2 > 1e-9 then math.clamp((p - a):Dot(ab) / l2, 0, 1) else 0
	return (a + ab * s - p).Magnitude
end
local W = { B4 = V(181, 14, 111.5), B10 = V(-49.5, 36.6, 12), RopeEnd = V(-47, 41, 12), Trolley = V(-15, 55.47, 12) }
local tr: any = nil
function P.track(on: boolean): string?
	if on then
		local last: Vector3? = nil
		tr = { min = {}, notes = {}, vmax = 0 }
		tr.conn = RunService.Heartbeat:Connect(function()
			local _, hum, root = char()
			if not root then
				return
			end
			local now = root.Position - K
			local prev = last or now
			for k, w in W do
				local d = segDist(prev, now, w)
				if d < (tr.min[k] or math.huge) then
					tr.min[k] = d
				end
			end
			local v = root.AssemblyLinearVelocity
			tr.vmax = math.max(tr.vmax, V(v.X, 0, v.Z).Magnitude)
			if prev.X > -49 and now.X <= -49 then
				table.insert(tr.notes, ("x-49 root y %.1f z %.1f"):format(now.Y, now.Z))
			end
			if prev.Z < 96 and now.Z >= 96 and now.X > 160 then
				table.insert(tr.notes, ("z96 root x %.1f y %.1f flat %.0f state %s"):format(now.X, now.Y, V(v.X, 0, v.Z).Magnitude, hum:GetState().Name))
			end
			if prev.Z < 112 and now.Z >= 112 and now.X > 160 then
				table.insert(tr.notes, ("lip root x %.1f y %.1f flat %.0f"):format(now.X, now.Y, V(v.X, 0, v.Z).Magnitude))
			end
			if hum:GetState() == Enum.HumanoidStateType.Physics and not tr.ride then
				tr.ride = lp(root.Position)
			end
			last = now
		end)
		return nil
	end
	tr.conn:Disconnect()
	local out = {}
	for k, d in tr.min do
		table.insert(out, ("%s %.2f"):format(k, d))
	end
	table.sort(out)
	return table.concat(out, ", ") .. (" | vmax %.0f | ride %s | %s"):format(tr.vmax, tostring(tr.ride), table.concat(tr.notes, "; "))
end
local function waitPhase(offset: number, lo: number, hi: number)
	local t0 = os.clock()
	while os.clock() - t0 < 6 do
		local t = (workspace:GetServerTimeNow() + offset) % 4
		if t >= lo and t <= hi then
			return
		end
		task.wait()
	end
end
local function hop(dir: Vector3, runup: number, air: number?): string
	P.face(dir)
	P.move(0, 1)
	task.wait(runup)
	P.jump()
	task.wait(air or 0.25)
	local f = P.land(2.5)
	P.move(0, 0)
	return f .. " " .. P.pos()
end

-- 1: gangplanks B -> P1 -> P2 -> P3 -> C (boards P1 just after it is fully out)
function P.s1(): string
	P.place(V(-65.3, 14, 138.5), V(0, 0, 1))
	waitPhase(0, 3.95, 4)
	local r = { "P1: " .. hop(V(0, 0, 1), 0.12) }
	P.face(V(-1, 0, 0))
	P.move(0, 1)
	task.wait(0.12)
	P.move(0, 0)
	task.wait(0.1)
	table.insert(r, "P2: " .. hop(V(-0.4, 0, 0.92), 0.1))
	table.insert(r, "P3: " .. hop(V(0, 0, 1), 0.15))
	table.insert(r, "C: " .. hop(V(1, 0, 0), 0.15))
	return table.concat(r, " | ")
end
-- 1 miss: stand on P1 until it pulls in
function P.s1miss(): string
	P.place(V(-65.3, 14, 138.5), V(0, 0, 1))
	waitPhase(0, 3.95, 4)
	local a = "P1: " .. hop(V(0, 0, 1), 0.12)
	task.wait(3)
	return a .. " | after 3 s: " .. tostring(P.floor()) .. " " .. P.pos()
end
-- 2: walk the pier walkway K1 -> Q without stopping; miss = stop on plank 2
function P.s2(stopAt: number?): string
	local d = V(20, 0, 8).Unit
	P.place(V(137, 20, 77) - d * 1, d)
	P.move(0, 1)
	if stopAt then
		task.wait(stopAt)
		P.move(0, 0)
		local on = tostring(P.floor())
		task.wait(3)
		local _, _, root = char()
		local l = root.Position - K
		return ("stopped on %s, after 3 s %s %s; RecoverQ %.1f away (flat)"):format(on, tostring(P.floor()), P.pos(),
			V(l.X - 154, 0, l.Z - 70).Magnitude)
	end
	local f = P.land(4, "F_2_PierWalk")
	P.move(0, 0)
	return "walk: " .. f .. " " .. P.pos()
end
-- 3: boost strip on Q -> slide -> duck beam -> lip -> Pinwheel 2 (slide held); miss = no slide
function P.s3(slide: boolean): string
	P.place(V(175, 16, 47), V(0, 0, 1))
	P.track(true)
	if slide then
		P.slide(true)
	end
	P.move(0, 1)
	task.wait(4.5)
	P.move(0, 0)
	P.slide(false)
	task.wait(2.5)
	return P.track(false) .. " | end " .. tostring(P.floor()) .. " " .. P.pos()
end
-- 4: walk into the parcel cannon from the jetty; steer = hold D (north) through the flight
function P.s4(steer: boolean?): string
	P.place(V(13, 46, 23.5), V(-1, 0, 0))
	P.track(true)
	P.move(0, 1)
	local t0 = os.clock()
	local _, _, root = char()
	while root.Anchored == false and os.clock() - t0 < 2 do
		task.wait()
	end
	while root.Anchored and os.clock() - t0 < 3 do
		task.wait()
	end
	local fired = lp(root.Position)
	if steer then
		P.move(1, 0)
	end
	local f = P.land(3)
	local v = root.AssemblyLinearVelocity
	local landAt = P.pos()
	P.move(0, 0)
	task.wait(1.5)
	return ("fired at %s, landed %s at %s flat %.0f vy %.0f, rest %s %s | %s"):format(fired, f, landAt, V(v.X, 0, v.Z).Magnitude, v.Y,
		tostring(P.floor()), P.pos(), P.track(false))
end
-- rides: Glide Kite + Ribbon Post 1 with their dressed meshes: does the DressMesh move with the ride Model?
local function meshWatch(model: Instance): () -> string
	local dm = model:FindFirstChild("DressMesh", true)
	if not dm then
		return function()
			return "no DressMesh"
		end
	end
	local m0 = (dm :: Model):GetPivot().Position
	local g0 = (model :: Model):GetPivot().Position
	local best, gbest = 0, 0
	local conn = RunService.Heartbeat:Connect(function()
		best = math.max(best, ((dm :: Model):GetPivot().Position - m0).Magnitude)
		gbest = math.max(gbest, ((model :: Model):GetPivot().Position - g0).Magnitude)
	end)
	return function()
		conn:Disconnect()
		return ("DressMesh moved %.1f, ride model moved %.1f"):format(best, gbest)
	end
end
function P.rides(): string
	local geo = workspace.Maps.KiteRun.Geometry
	local kite = geo.GlideKite1.GlideKite.Kite
	local stop = meshWatch(kite)
	P.place(V(56, 25, 70), V(1, 0, 0))
	P.track(true)
	P.move(0, 1)
	local _, _, root = char()
	local t0 = os.clock()
	while root.Position.X - K.X < 78.5 and os.clock() - t0 < 3 do
		task.wait()
	end
	P.jump()
	task.wait(2.8)
	P.move(0, 0)
	local a = "kite: " .. stop() .. ", " .. P.track(false) .. ", end " .. tostring(P.land(3)) .. " " .. P.pos()
	local arm = geo.RibbonPost1.SwingPole.Arm
	local stop2 = meshWatch(arm)
	P.place(V(50, 15, 158), V(1, 0, 0))
	P.track(true)
	P.move(0, 1)
	t0 = os.clock()
	while root.Position.X - K.X < 61 and os.clock() - t0 < 3 do
		task.wait()
	end
	P.jump()
	task.wait(1.0)
	P.move(0, 0)
	task.wait(1.5)
	return a .. " || post: " .. stop2() .. ", " .. P.track(false) .. ", end " .. tostring(P.land(3)) .. " " .. P.pos()
end
-- timed-plank phase now (sanity)
function P.phase(): string
	local out = {}
	for _, off in { 0, -0.7, -1.4 } do
		local e = FM.timedOut(workspace:GetServerTimeNow(), off)
		table.insert(out, ("%.2f"):format(e))
	end
	return table.concat(out, " ")
end
_G.KB4 = P
return P
