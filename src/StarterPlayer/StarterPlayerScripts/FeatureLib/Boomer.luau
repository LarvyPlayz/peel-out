--!strict
-- Boomers (tag "Boomer"): a nervous little thing that goes off. Touch it and its fuse is lit: it panics and runs after YOU, because you did this. Lead it to
-- something solid with the burst sign on it (a Smash thing with attribute Boom) and that is how the way gets open. Run into it again and you
-- kick it ahead of you. It comes back at home a few seconds later, so nothing can get stuck.
-- One per world: an alarm clock, a chestnut, a pufferfish, a baby comet. Attributes: Kind ("walk" | "swim"), Fuse (s), Range.
-- Attribute Held = somebody else has it until F.shared.throw[model] = { from, to } (King): it flies there and is lit when it lands; Resting = it is back.
-- Children: Model "Calm", Model "Lit" (shown while the fuse burns; may be missing), PointLight anywhere.
local Players = game:GetService("Players")
local Scripts = script.Parent.Parent
local Juice = require(Scripts:WaitForChild("Juice")) :: any
local Sfx = require(Scripts:WaitForChild("Sfx")) :: any
local Smash = require(script.Parent:WaitForChild("Smash")) :: any
local me = Players.LocalPlayer
local UP = Vector3.yAxis
local SPEED, KICK, TOUCH, REACH = 27, 58, 4.6, 11
local ray = RaycastParams.new()
ray.FilterType, ray.RespectCanCollide = Enum.RaycastFilterType.Exclude, true

local function show(m: Instance?, on: boolean)
	for _, d in if m then m:GetDescendants() else {} do
		if d:IsA("BasePart") then d.LocalTransparencyModifier = if on then 0 else 1 elseif d:IsA("Light") then d.Enabled = on end
	end
end
local function home(s: any)
	s.mode, s.t, s.p, s.v, s.yaw = "idle", 0, s.at.Position, Vector3.zero, s.yaw0
	show(s.lit, false)
	show(s.calm, true)
	if s.m:GetAttribute("Held") then
		s.mode = "held"
		show(s.calm, false)
		s.m:SetAttribute("Resting", true)
	end
end

local function boom(s: any, F: any)
	s.mode, s.t = "gone", 0
	show(s.calm, false)
	show(s.lit, false)
	local p = s.p + UP * 2
	Sfx.cueAt("boom", p, 1.1)
	Sfx.cueAt("burst", p, 0.9)
	F.puff(p, Color3.fromHex("FFE0A0"), 40)
	local flash = Instance.new("Part")
	flash.Shape, flash.Material, flash.Color, flash.Size = Enum.PartType.Ball, Enum.Material.Neon, Color3.fromHex("FFF3C0"), Vector3.one * 3
	flash.Anchored, flash.CanCollide, flash.CanQuery, flash.CanTouch, flash.CastShadow, flash.Position, flash.Parent = true, false, false, false, false, p, workspace
	game:GetService("TweenService"):Create(flash, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.one * 22, Transparency = 1 }):Play()
	task.delay(0.3, flash.Destroy, flash)
	local root: BasePart? = F.root
	if root then
		local d = root.Position - p
		Juice.bump(math.clamp(1.4 - d.Magnitude / 50, 0.1, 1.2))
		if d.Magnitude < 12 and me:GetAttribute("Ride") == "Dive" and F.shared.shove then
			F.shared.shove((if d.Magnitude > 0.1 then d.Unit else UP) * 60)
		elseif d.Magnitude < 10 and me:GetAttribute("Ride") == nil then -- it stings your pride
			local flat = Vector3.new(d.X, 0, d.Z)
			F.launch((if flat.Magnitude > 0.1 then flat.Unit else UP) * 34 + UP * 34)
			me:SetAttribute("Pose", "bonk")
			task.delay(0.5, function() if me:GetAttribute("Pose") == "bonk" then me:SetAttribute("Pose", nil) end end)
		end
	end
	Smash.blast(p, REACH, root and root.Position or p)
	if F.shared.king then F.shared.king.blast(p) end
end

return {
	tags = { "Boomer" },
	attach = function(m: Instance, _tag: string, _F: any): any
		local at = (m :: Model):GetPivot()
		local s: any = { m = m, at = at, yaw0 = math.atan2(-at.LookVector.X, -at.LookVector.Z), calm = m:WaitForChild("Calm", 10), lit = m:FindFirstChild("Lit"), swim = m:GetAttribute("Kind") == "swim", fuse = m:GetAttribute("Fuse") or 8, range = m:GetAttribute("Range") or 120,
			light = m:FindFirstChildWhichIsA("PointLight", true), seed = math.random() * 6, tick = 0, keepAlive = false }
		if s.light and s.lit then s.light.Parent = s.lit:FindFirstChildWhichIsA("BasePart", true) end -- it glows where the fuse burns
		home(s)
		local function reset() home(s) end
		me:GetAttributeChangedSignal("InCourse"):Connect(reset)
		Juice.ResetFired.Event:Connect(reset)
		return s
	end,
	step = function(s: any, now: number, dt: number, F: any)
		local root: BasePart? = F.root
		s.t += dt
		if s.mode == "held" then
			local to = F.shared.throw and F.shared.throw[s.m]
			if not to then return end
			F.shared.throw[s.m] = nil
			s.m:SetAttribute("Resting", nil)
			s.mode, s.t, s.from, s.p = "fly", 0, to[1], to[2]
			show(s.calm, true)
		end
		if s.m:GetAttribute("Held") and (s.mode == "fly" or s.mode == "lit") and F.shared.king and F.shared.king.over() then
			F.puff(s.p + UP * 2, nil, 12)
			home(s)
			return
		end
		if s.mode == "fly" then
			local u = math.min(s.t / 0.85, 1)
			s.calm:PivotTo(CFrame.new(s.from:Lerp(s.p, u) + UP * 26 * 4 * u * (1 - u)) * CFrame.Angles(u * 9, 0, 0))
			if u >= 1 then
				s.mode, s.t, s.kickable, s.trail, s.v = "lit", 0, now + 0.4, {}, Vector3.zero
				Sfx.cueAt("boing", s.p, 1)
				Sfx.cueAt("rattle", s.p, 1.2)
			end
			return
		end
		if s.mode == "gone" then
			if s.t > (if s.m:GetAttribute("Held") then 1 else 3) then
				home(s)
				if s.mode == "held" then return end
				F.puff(s.p + UP * 2, nil, 12)
				Sfx.cueAt("mini", s.p, 0.8)
			end
			return
		end
		if not root then return end
		local to = root.Position - s.p - (if s.swim then Vector3.zero else UP * 3)
		local hop, size, spin = 0, 1, 0
		if s.mode == "idle" then
			hop = if s.swim then 0.5 * math.sin(now * 1.6 + s.seed) else 0
			s.yaw = s.yaw0 + 0.5 * math.sin(now * 0.6 + s.seed)
			if to.Magnitude < TOUCH + (if s.swim then 1.5 else 0.6) then
				s.mode, s.t, s.kickable, s.trail = "lit", 0, now + 0.5, {}
				if s.lit then show(s.calm, false) show(s.lit, true) end
				Sfx.cueAt("rattle", s.p, 1.2)
				Sfx.cueAt("boing", s.p, 1)
				F.callout("IT'S GOING TO GO OFF. RUN!", Color3.fromHex("FF9469"))
			end
		else
			local left = s.fuse - s.t
			-- it wants to be near you; round a corner it runs where you ran. A kick sends it ahead for a moment
			ray.FilterDescendantsInstances = { s.m, me.Character :: any }
			local eye = s.p + UP * 2
			local feet = root.Position - (if s.swim then Vector3.zero else UP * 3)
			local trail: { Vector3 } = s.trail
			if #trail == 0 or (trail[#trail] - feet).Magnitude > 4 then table.insert(trail, feet) end
			if not workspace:Raycast(eye, root.Position - eye, ray) then s.trail = { feet } end
			while #s.trail > 1 and (s.trail[1] - s.p).Magnitude < 4 do table.remove(s.trail, 1) end
			local go = (if to.Magnitude > 5 then s.trail[1] - s.p else Vector3.zero) * (if s.swim then Vector3.one else Vector3.new(1, 0, 1))
			local want = if go.Magnitude > 0.5 then go.Unit * SPEED else Vector3.zero
			s.v += (want - s.v) * (1 - math.exp(-(if now < (s.flying or 0) then 0.6 else 5) * dt))
			if to.Magnitude < TOUCH and now > s.kickable then
				local v = root.AssemblyLinearVelocity
				local dir = if s.swim then v else Vector3.new(v.X, 0, v.Z)
				if dir.Magnitude > 10 and dir:Dot(to) < 0 then
					s.v, s.kickable, s.flying = dir.Unit * KICK, now + 0.4, now + 0.7
					Sfx.cueAt("boing", s.p, 1)
					F.puff(s.p + UP, nil, 6)
					Juice.bump(0.2)
				end
			end
			local step = s.v * dt
			if step.Magnitude > 1e-3 then
				local ahead = workspace:Raycast(s.p + UP * 2, step.Unit * (step.Magnitude + 2.6), ray)
				if ahead then
					s.v -= ahead.Normal * s.v:Dot(ahead.Normal) * (if now < (s.flying or 0) then 1.6 else 1)
					step = Vector3.zero
				end
				local next_ = s.p + step
				if not s.swim then
					local down = workspace:Raycast(next_ + UP * 5, UP * -60, ray)
					if down then next_ = Vector3.new(next_.X, math.max(down.Position.Y, s.p.Y - 45 * dt), next_.Z) end
				end
				s.p = next_
				s.yaw = math.atan2(-s.v.X, -s.v.Z)
			end
			hop = if s.swim then 0 else math.abs(math.sin(now * 14)) * 1.3
			-- tick, tick, tick
			s.tick -= dt
			if s.tick <= 0 then
				s.tick = math.clamp(left / s.fuse * 0.55, 0.09, 0.5)
				Sfx.cueAt("tick", s.p, 1.6)
				s.beat = now
			end
			local b = math.exp(-12 * (now - (s.beat or 0)))
			size = 1 + 0.16 * b + (if left < 1 then 0.3 * (1 - left) else 0)
			spin = 0.12 * math.sin(now * 40) * math.clamp(1 - left / 3, 0, 1)
			if s.light then s.light.Brightness = 1 + 4 * b end
			if left <= 0 or Smash.wantsBoom(s.p + UP * 2, REACH - 3) or F.shared.king and F.shared.king.near(s.p) then boom(s, F) return end
			if (s.p - s.at.Position).Magnitude > s.range then s.t = math.max(s.t, s.fuse - 1) end
		end
		local body: Model = if s.mode == "lit" and s.lit then s.lit else s.calm
		if math.abs(body:GetScale() - size) > 0.01 then body:ScaleTo(size) end
		body:PivotTo(CFrame.new(s.p + UP * hop) * CFrame.Angles(0, s.yaw, spin))
	end,
}
