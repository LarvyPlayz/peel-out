--!strict
-- Warp tube (tag "Tube"): drop into the mouth and you tumble through the glass to the other end, which throws you out. One way: the
-- far end blows, and has a lid on it (PipeLid) that only opens for you from inside. Children: "TrackLine" with Attachments P1..Pn down the middle, "Wall*" = the solid glass. Attributes Speed, Exit (Vector3).
local RideBody = require(script.Parent.Parent:WaitForChild("RideBody")) :: any
local Juice = require(script.Parent.Parent:WaitForChild("Juice")) :: any
local MOUTH = 4.6

return {
	tags = { "Tube" },
	attach = function(m: Instance, _tag: string, _F: any): any
		local line = m:WaitForChild("TrackLine", 5)
		local pts: { Vector3 }, at: { number } = {}, {}
		for i = 1, 400 do
			local a = line and line:FindFirstChild("P" .. i)
			if not (a and a:IsA("Attachment")) then break end
			pts[i] = a.WorldPosition
			at[i] = if i == 1 then 0 else at[i - 1] + (pts[i] - pts[i - 1]).Magnitude
		end
		assert(#pts > 2, "Tube needs P1..Pn")
		local walls = {}
		for _, d in m:GetChildren() do if d:IsA("BasePart") and d.Name == "Wall" then table.insert(walls, d) end end
		return { m = m, pts = pts, at = at, len = at[#at], walls = walls, speed = m:GetAttribute("Speed") or 60, exit = m:GetAttribute("Exit") or Vector3.new(0, 40, 0), cooldown = 0, keepAlive = false }
	end,
	step = function(s: any, _now: number, dt: number, F: any)
		local pts, at = s.pts, s.at
		-- inside, nothing touches you: the glass is round you and the pipe runs through decks on its way
		local function letGo(r: any, wait: number)
			s.ride, s.keepAlive, s.cooldown = nil, false, os.clock() + 1.2
			task.delay(wait, function()
				for _, w in s.walls do w.CanCollide = true end
				for p, c in r.solid do if p.Parent then p.CanCollide = c end end
			end)
		end
		local r = s.ride
		if r then
			if RideBody.lost(r.body) then
				RideBody.stop(r.body, nil)
				letGo(r, 0)
				return
			end
			for p in r.solid do if p.CanCollide then p.CanCollide = false end end
			r.d += s.speed * math.min(1, 0.35 + r.d / 40) * dt -- slips in, then goes
			while r.i < #pts - 1 and at[r.i + 1] < r.d do r.i += 1 end
			local a, b = pts[r.i], pts[r.i + 1]
			local dir = (b - a).Unit
			if r.d >= s.len then
				r.body.root.CFrame = CFrame.new(pts[#pts]) * r.body.root.CFrame.Rotation
				RideBody.stop(r.body, s.exit)
				if F.shared.openLid then F.shared.openLid(pts[#pts]) end
				letGo(r, 0.3) -- clear of the mouth first
				F.sound("jump", pts[#pts], 1.3, 0.8)
				F.puff(pts[#pts], Color3.fromHex("BFF6FF"), 18)
				Juice.bump(0.3)
				return
			end
			local p = a + dir * (r.d - at[r.i])
			local face = if math.abs(dir.Y) > 0.94 then r.face else dir
			r.face = face
			RideBody.driveCF(r.body, dir * s.speed + (p - r.body.root.Position) * 14, CFrame.lookAlong(Vector3.zero, face), dt, s.speed)
			return
		end
		local root, hum = F.root, F.hum
		if not (root and hum) or os.clock() < s.cooldown or not RideBody.open() then return end
		local din = root.Position - pts[1]
		if din.Magnitude < MOUTH + 1.2 then
			RideBody.release()
			local face = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			local body = RideBody.start(hum, root, "Tube", face)
			body.maxStepDist = 140
			local solid: { [BasePart]: boolean } = {}
			for _, d in (root.Parent :: Instance):GetDescendants() do if d:IsA("BasePart") then solid[d] = d.CanCollide end end
			s.ride, s.keepAlive = { body = body, d = 0, i = 1, face = if face.Magnitude > 0.1 then face.Unit else Vector3.zAxis, solid = solid }, true
			for _, w in s.walls do w.CanCollide = false end
			F.sound("swim", pts[1], 1.35, 0.8)
			F.puff(pts[1], Color3.fromHex("BFF6FF"), 12)
			return
		end
		local dout = root.Position - pts[#pts]
		if dout.Magnitude < MOUTH + 0.6 and RideBody.free() then -- wrong end: the wind throws you back out
			s.cooldown = os.clock() + 0.7
			if F.shared.openLid then F.shared.openLid(pts[#pts]) end
			F.launch(s.exit * 0.55 + Vector3.new(dout.X, 0, dout.Z) * 3)
			F.sound("wind", pts[#pts], 1.5, 0.8)
			F.puff(pts[#pts], Color3.fromHex("BFF6FF"), 14)
			F.callout("EXIT ONLY!", Color3.fromHex("7FF0E0"))
		end
	end,
}
