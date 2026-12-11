-- Lobby2 route probe (Play mode, CLIENT datamodel): drives the real input actions so every route edge is played, not simulated.
--   Paste the whole file into execute_luau (Client): loadstring and client HTTP are unavailable there. It sets _G.P for later calls.
--   Sprint = hold a REAL LeftShift via user_keyboard_input keyDown (and keyUp after).
-- Moves: CharacterContext.MoveAction:Fire(Vector2) / JumpAction + PeelMovement.Jump / Grapple / Slide :Fire(bool); the camera is pinned
-- each frame (RenderPriority.Last + 10) to look from the head toward the current waypoint, which is what Movement reads for the wish.
local RunService = game:GetService("RunService")
local plr = game.Players.LocalPlayer
local O = Vector3.new(6000, 200, 6000)
local V = Vector3.new
local CC = game:GetService("StarterPlayer").PlayerModule.InputContexts.CharacterContext
local PM = plr.PlayerScripts:WaitForChild("Movement"):WaitForChild("PeelMovement")
local P = { O = O }
_G.P = P
local cam = workspace.CurrentCamera
local camTarget: Vector3? = nil
local camPitch = 0
RunService:UnbindFromRenderStep("ProbeCam")
RunService:BindToRenderStep("ProbeCam", Enum.RenderPriority.Last.Value + 10, function()
	local root = camTarget and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if root then
		local eye = root.Position + V(0, 1.5, 0)
		local flat = V(camTarget.X - eye.X, 0, camTarget.Z - eye.Z)
		if flat.Magnitude > 0.05 then
			cam.CFrame = CFrame.lookAt(eye, eye + flat.Unit * math.cos(math.rad(camPitch)) + V(0, math.sin(math.rad(camPitch)), 0))
		end
	end
end)
function P.look(t: Vector3?, pitch: number?)
	camTarget = t and (O + t) or nil
	camPitch = pitch or 0
end
function P.move(v: Vector2)
	CC.MoveAction:Fire(v)
end
function P.jump()
	task.spawn(function()
		pcall(function() CC.JumpAction:Fire(true) end)
		PM.Jump:Fire(true)
		task.wait(0.05)
		pcall(function() CC.JumpAction:Fire(false) end)
		PM.Jump:Fire(false)
	end)
end
function P.grapple(on: boolean) PM.Grapple:Fire(on) end
function P.slide(on: boolean) PM.Slide:Fire(on) end
function P.root() return plr.Character.HumanoidRootPart end
function P.feet()
	local r = P.root()
	return r.Position - O - V(0, r.Size.Y / 2 + plr.Character.Humanoid.HipHeight, 0)
end
function P.place(p: Vector3, face: Vector3)
	local r = P.root()
	local w = O + p + V(0, r.Size.Y / 2 + plr.Character.Humanoid.HipHeight + 0.05, 0)
	plr.Character:PivotTo(CFrame.lookAt(w, V(O.X + face.X, w.Y, O.Z + face.Z)))
	r.AssemblyLinearVelocity = Vector3.zero
end
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
function P.ground()
	rp.FilterDescendantsInstances = { plr.Character }
	local r = workspace:Raycast(P.root().Position, V(0, -6, 0), rp)
	return r and r.Instance or nil, r and (r.Position.Y - O.Y)
end

-- drive{ start, face, wps = {{ p, act = "jump"|"grapple"|"release"|"slide"|"unslide"|"stop", r, look, pitch, minY, maxY, noPass }},
--        after, afterHold, timeout, expect = pattern on the final ground part's full name, noStall }
-- A waypoint fires when within r (horizontal) or once passed, and only inside [minY, maxY]. Logs surfaces, air time, stalls (< 8 studs/s
-- grounded while driving), and PASS when the final ground matches `expect`.
function P.drive(spec)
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
			local yok = (w.minY == nil or f.Y >= w.minY) and (w.maxY == nil or f.Y <= w.maxY)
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
function P.fmt(name, log)
	return ("%s: %s final %s maxY %.1f air %.2fs stalls %d\n  %s"):format(name, log.pass and "PASS" or "FAIL", log.final, log.maxY, log.airT,
		log.stalls, table.concat(log.events, "\n  "))
end
function P.short(name, log)
	local land = {}
	for _, e in log.events do
		local s = e:match(" on (%S+ y[%d%.%-]+ %([%d%.%-]+,[%d%.%-]+%))")
		if s then table.insert(land, s) end
	end
	return ("%s: %s final %s air %.2fs stalls %d | %s"):format(name, log.pass and "PASS" or "FAIL", log.final, log.airT, log.stalls,
		table.concat(land, " > "):sub(-300))
end

local lobby = workspace.Maps.Lobby2
-- crest top-centre points (heartroot-collision.json walk boxes) in climb order
function P.crestPts(root: string)
	local pts = {}
	for i = 1, 20 do
		local p = lobby:FindFirstChild(("Root%s_Crest_%02d"):format(root, i), true)
		if not p then break end
		table.insert(pts, { p = p.CFrame * V(0, p.Size.Y / 2, 0) - O, r = 2 })
	end
	return pts
end

-- Kick chimney (x −62.5 / −51.5 faces): run north in, jump at z −5, look up the chimney (north) and strafe into alternate walls, jump on
-- contact (≤ 2.2 from the root); after the kick that crests 17.5+ steer north for `holdN` s, then let go.
function P.chimney(holdN: number, fwd: number)
	P.move(Vector2.zero)
	P.place(V(-57, 0, 6), V(-57, 0, -20))
	P.look(V(-57, 0, -40))
	task.wait(0.4)
	local ev, t0 = {}, os.clock()
	P.move(Vector2.new(0, 1))
	while P.feet().Z > -5 and os.clock() - t0 < 3 do RunService.Heartbeat:Wait() end
	P.jump()
	local wallX = { -62.5, -51.5 }
	local k, kicks, lastKick, topT = 1, 0, 0, nil
	while os.clock() - t0 < 8 do
		RunService.Heartbeat:Wait()
		local f = P.feet()
		local g, gy = P.ground()
		P.look(V(-57, f.Y + 2, -40))
		if topT and g and gy and f.Y - gy < 0.6 then
			table.insert(ev, ("landed %s y%.1f (%.1f,%.1f)"):format(g.Name, f.Y, f.X, f.Z))
			break
		end
		if not topT then
			P.move(Vector2.new(k == 1 and -1 or 1, fwd))
			if math.abs(P.root().Position.X - (O.X + wallX[k])) < 2.2 and os.clock() - lastKick > 0.15 then
				P.jump()
				kicks += 1
				lastKick = os.clock()
				table.insert(ev, ("kick %d %s feet %.1f"):format(kicks, k == 1 and "W" or "E", f.Y))
				k = 3 - k
				if f.Y > 17.5 then topT = os.clock() end
			end
		else
			P.move(if os.clock() - topT < holdN then Vector2.new(0, 1) else Vector2.zero)
		end
		if f.Y < -5 then break end
	end
	P.move(Vector2.zero)
	task.wait(0.8)
	local g = P.ground()
	local f = P.feet()
	table.insert(ev, ("final %s y%.1f (%.1f,%.1f)"):format(g and g.Name or "nil", f.Y, f.X, f.Z))
	return table.concat(ev, ", "), g ~= nil and (g.Name == "YardTower" or g.Name == "TowerKiosk")
end

-- Grapple: run east on the tower roof (z −22), jump at the edge, aim at the ring and hold Grapple, look at `target`, release past relX.
local RING = V(-36, 40, -22)
function P.grap(relX: number, target: Vector3)
	P.move(Vector2.zero) P.grapple(false)
	P.place(V(-60, 22, -22), V(-36, 22, -22))
	P.look(RING, 0)
	task.wait(0.4)
	local ev, t0, phase = {}, os.clock(), "run"
	P.move(Vector2.new(0, 1))
	while os.clock() - t0 < 9 do
		RunService.Heartbeat:Wait()
		local f = P.feet()
		local g, gy = P.ground()
		if phase == "run" then
			P.look(V(-36, 26, -22), 0)
			if f.X > -49.2 then P.jump() phase = "jumped" end
		elseif phase == "jumped" then
			local eye = P.root().Position + V(0, 1.5, 0) - O
			local d = RING - eye
			P.look(RING, math.deg(math.atan2(d.Y, V(d.X, 0, d.Z).Magnitude)))
			task.wait(0.05)
			P.grapple(true)
			phase = "swing"
		elseif phase == "swing" then
			P.look(target, 0)
			if f.X > relX then
				P.grapple(false)
				phase = "fly"
				table.insert(ev, ("release (%.1f,%.1f,%.1f)"):format(f.X, f.Y, f.Z))
			end
		elseif g and gy and f.Y - gy < 0.6 then
			table.insert(ev, ("landed %s y%.1f (%.1f,%.1f)"):format(g.Name, f.Y, f.X, f.Z))
			break
		else
			P.look(target, 0)
		end
		if f.Y < -5 then table.insert(ev, "FELL") break end
	end
	P.move(Vector2.zero) P.grapple(false)
	task.wait(0.6)
	local g = P.ground()
	return table.concat(ev, ", "), g
end

-- Expansion (2026-12-10): single kick step-up. Run from `start` at `wallPt` (a point on the kick face, `n` = its outward normal), jump
-- `jumpAt` before the face, press Jump again when the root is within 2.2 of the face (the kick), then look at / steer to `target`.
function P.kick(spec)
	P.move(Vector2.zero)
	P.place(spec.start, spec.wallPt)
	P.look(spec.wallPt)
	task.wait(0.4)
	local ev, t0, phase = {}, os.clock(), "run"
	P.move(Vector2.new(0, 1))
	while os.clock() - t0 < 6 do
		RunService.Heartbeat:Wait()
		local f = P.feet()
		local g, gy = P.ground()
		local dist = (P.root().Position - O - spec.wallPt):Dot(spec.n)
		if phase == "run" then
			P.look(spec.wallPt, spec.pitch or 0)
			if dist < spec.jumpAt then P.jump() phase = "jumped" table.insert(ev, ("jump d%.1f"):format(dist)) end
		elseif phase == "jumped" then
			if dist < 2.2 then
				P.jump()
				phase = "kicked"
				table.insert(ev, ("kick feet %.1f"):format(f.Y))
				P.look(spec.target)
			end
		else
			P.look(spec.target)
			P.move(if spec.hold == false then Vector2.zero else Vector2.new(0, 1))
			if g and gy and f.Y - gy < 0.6 and os.clock() - t0 > 0.6 then
				table.insert(ev, ("landed %s y%.1f"):format(g.Name, f.Y))
				break
			end
		end
		if f.Y < -40 then table.insert(ev, "FELL") break end
	end
	P.move(Vector2.zero)
	task.wait(0.5)
	local g = P.ground()
	local f = P.feet()
	table.insert(ev, ("final %s y%.1f (%.1f,%.1f)"):format(g and g.Name or "nil", f.Y, f.X, f.Z))
	return table.concat(ev, ", "), g and g.Name
end
-- Generic grapple swing: run from `start` toward `edge` (flat point), jump when within 0.8, aim at `ring`, hold Grapple, release once the
-- feet pass `relPlane` ({p, n}: released when (feet − p)·n > 0), then look at `target`.
function P.swing(spec)
	P.move(Vector2.zero) P.grapple(false)
	P.place(spec.start, spec.edge)
	P.look(spec.edge)
	task.wait(0.4)
	local ev, t0, phase = {}, os.clock(), "run"
	P.move(Vector2.new(0, 1))
	while os.clock() - t0 < 9 do
		RunService.Heartbeat:Wait()
		local f = P.feet()
		local g, gy = P.ground()
		if phase == "run" then
			P.look(spec.edge)
			if (Vector3.new(f.X, 0, f.Z) - Vector3.new(spec.edge.X, 0, spec.edge.Z)).Magnitude < 0.8 then P.jump() phase = "jumped" end
		elseif phase == "jumped" then
			local eye = P.root().Position + V(0, 1.5, 0) - O
			local d = spec.ring - eye
			P.look(spec.ring, math.deg(math.atan2(d.Y, V(d.X, 0, d.Z).Magnitude)))
			task.wait(0.05)
			P.grapple(true)
			phase = "swing"
		elseif phase == "swing" then
			P.look(spec.target, 0)
			if (f - spec.relPlane.p):Dot(spec.relPlane.n) > 0 then
				P.grapple(false)
				phase = "fly"
				table.insert(ev, ("release (%.1f,%.1f,%.1f)"):format(f.X, f.Y, f.Z))
			end
		elseif g and gy and f.Y - gy < 0.6 then
			table.insert(ev, ("landed %s y%.1f (%.1f,%.1f)"):format(g.Name, f.Y, f.X, f.Z))
			break
		else
			P.look(spec.target, 0)
		end
		if f.Y < -40 then table.insert(ev, "FELL") break end
	end
	P.move(Vector2.zero) P.grapple(false)
	task.wait(0.6)
	local g = P.ground()
	return table.concat(ev, ", "), g and g.Name
end
-- Landing spread helper: the first ground contact after the last waypoint, from a drive log.
function P.firstLand(log)
	for i = #log.events, 1, -1 do
		local e = log.events[i]
		if e:match(" wp%d+ ") then
			for j = i + 1, #log.events do
				local s = log.events[j]:match(" on (%S+ y[%d%.%-]+ %([%d%.%-]+,[%d%.%-]+%))")
				if s then return s end
			end
			return "?"
		end
	end
	return "?"
end
return "probe ready"
