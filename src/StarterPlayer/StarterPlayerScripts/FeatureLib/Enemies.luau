--!strict
local Juice = require(script.Parent.Parent:WaitForChild("Juice"))
local player = game:GetService("Players").LocalPlayer
local up = Vector3.yAxis
local coral, aqua, peach = Color3.fromHex("F2785C"), Color3.fromHex("7FF0E0"), Color3.fromHex("FFBD92")
local states: { [Instance]: any } = setmetatable({}, { __mode = "kv" }) :: any

local function ringBell(s: any, now: number, F: any)
	local id = tostring(s.m:GetAttribute("GateId"))
	F.shared.gates = F.shared.gates or {}
	F.shared.gates[id] = now + 8
	F.shared["gate_" .. id] = now + 8
	s.untilTime = now + 0.65
	s.body.Material, s.body.Color = Enum.Material.Neon, peach
	F.sound("blip", s.body.Position, 1.55, 1)
	F.sound("getUp", s.body.Position, 1.25, 0.85)
	F.puff(s.body.Position, peach, 14)
	F.callout("GATE OPEN!  8s", peach)
end

local function flare(m: Instance, F: any)
	local s = states[m]
	if not s or not m:IsDescendantOf(workspace) then return end
	local now = workspace:GetServerTimeNow()
	if s.kind == "FlareSwitch" then
		ringBell(s, now, F)
	elseif s.kind == "BrambleHopper" or s.kind == "PuffDrone" then
		s.fixed = s.m:GetPivot().Position
		local drone = s.kind == "PuffDrone"
		s.untilTime = now + (if drone then 4 else 5)
		F.puff(s.fixed, aqua, 24)
		F.sound(if drone then "wind" else "jump", s.fixed, 1.4, 0.9)
		if drone then
			F.fade(s.m, 1)
			s.wind.Enabled = true
		else
			s.body.Color = aqua
			s.m:PivotTo(CFrame.new(s.fixed) * CFrame.Angles(0, 0, math.pi))
		end
	end
end

local function knock(s: any, now: number, F: any)
	if now < (F.shared.bonkUntil or 0) then return end
	local d = (F.root.Position - s.body.Position) * Vector3.new(1, 0, 1)
	local away = if d.Magnitude > 0.05 then d.Unit else s.home.RightVector
	F.shared.bonkUntil = now + 0.8
	F.launch(away * 28 + up * 12)
	F.sound("boom", F.root.Position, 1.8, 0.45)
	F.puff(F.root.Position, peach, 10)
	Juice.bump(0.38)
end

local function slam(s: any, now: number, F: any, live: boolean)
	local period = math.max(3.2, s.period)
	local t = F.Math.cycle(now, period, s.offset)
	local start = period - 3.15
	local age = t - start
	local tell = age >= 0 and age < 0.65
	local drop = math.clamp((age - 0.65) / 0.2, 0, 1)
	local rise = math.clamp((age - 1.95) / 1.2, 0, 1)
	local h = 1 - drop * drop + rise * rise * (3 - 2 * rise)
	local pos = s.home + up * (h * s.rise)
	if tell then
		pos += s.home.RightVector * (0.13 * math.sin(age * 83))
		if now >= s.nextDust then
			s.nextDust = now + 0.12
			F.puff(pos.Position, peach, 3)
		end
	end
	if s.tell ~= tell then
		s.tell = tell
		for _, eye in s.eyes do
			eye.Material, eye.Color =
				if tell then Enum.Material.Neon else Enum.Material.SmoothPlastic, if tell then coral else Color3.fromHex("482C42")
		end
	end
	local under = false
	if live and drop > 0 and rise == 0 and not F.standingOn(s.m) then
		local q = s.home:PointToObjectSpace(F.root.Position)
		local size = s.body.Size
		under = math.abs(q.X) < size.X / 2 + 0.8
			and math.abs(q.Z) < size.Z / 2 + 0.8
			and q.Y > -1
			and q.Y < size.Y
			and q.Y >= h * s.rise - 2
	end
	if under and not s.crushed then
		s.crushed = true
		knock(s, now, F)
	end
	if drop == 0 then s.crushed = false end
	F.move(s.m, pos, true)
	local landed = drop == 1 and rise == 0
	if landed and s.landed == false then
		F.puff(pos.Position, Color3.fromHex("E7C5A2"), 25)
		F.sound("boom", pos.Position, 0.78, 0.8)
		if live and (F.root.Position - pos.Position).Magnitude < 36 then Juice.bump(0.6) end
	end
	s.landed = landed
end

return {
	tags = { "BrambleHopper", "PuffDrone", "SlamTotem", "FlareSwitch" },
	attach = function(m: Model, tag: string, F: any): any
		local body = m:FindFirstChild("Body")
		if not body or not body:IsA("BasePart") then return nil end
		if not F.shared.flareHits then
			F.shared.flareHits = Juice.FlareHits
			Juice.FlareHits.Event:Connect(function(target: Instance) flare(target, F) end)
		end
		local s: any = {
			m = m,
			kind = tag,
			home = m:GetPivot(),
			body = body,
			size = body.Size,
			color = body.Color,
			material = body.Material,
			eyes = {},
			nextDust = 0,
			untilTime = 0,
			cooldown = 0,
			a = m:GetAttribute("PointA"),
			b = m:GetAttribute("PointB"),
			speed = m:GetAttribute("Speed") or 2,
			amp = m:GetAttribute("BobAmp") or 1.5,
			span = m:GetAttribute("Span") or 4,
			period = m:GetAttribute("Period") or 5,
			rise = m:GetAttribute("Rise") or 12,
			offset = m:GetAttribute("Offset") or 0,
		}
		for _, child in m:GetDescendants() do
			if child:IsA("BasePart") and child.Name == "Eye" then table.insert(s.eyes, child) end
		end
		if tag == "PuffDrone" then
			local wind = Instance.new("ParticleEmitter")
			wind.Texture, wind.Color = "rbxasset://textures/particles/sparkles_main.dds", ColorSequence.new(aqua)
			wind.Speed, wind.Lifetime, wind.Rate = NumberRange.new(16, 22), NumberRange.new(0.8, 1), 40
			wind.Size, wind.Enabled, wind.Parent = NumberSequence.new(0.6, 0), false, body
			s.wind = wind
		end
		states[m] = s
		return s
	end,
	step = function(s: any, now: number, dt: number, F: any)
		local root, hum = F.root, F.hum
		local live = root ~= nil
			and hum ~= nil
			and hum.Health > 0
			and not player:GetAttribute("Ride")
			and hum:GetState() ~= Enum.HumanoidStateType.Physics
		local powered = now < s.untilTime
		if s.kind == "SlamTotem" then
			slam(s, now, F, live)
			return
		end
		if s.kind == "FlareSwitch" then
			if not powered then
				s.body.Material, s.body.Color = s.material, s.color
			end
			local touch = live and hum.FloorMaterial == Enum.Material.Air and (root.Position - s.body.Position).Magnitude <= 4.5
			if touch and not s.touch and not powered then ringBell(s, now, F) end
			s.touch = touch
			return
		end
		local drone = s.kind == "PuffDrone"
		if not powered then
			if s.fixed then
				s.fixed, s.body.Color = nil, s.color
				if drone then
					F.fade(s.m, 0)
					s.wind.Enabled = false
				end
			end
			if drone then
				local t = ((now + s.offset) * s.speed) % (2 * math.pi)
				s.m:PivotTo(s.home * CFrame.new(s.span * math.sin(t), s.amp * math.sin(2 * t), 0))
			else
				local u = ((now + s.offset) * s.speed / math.max(0.01, (s.b - s.a).Magnitude)) % 2
				s.m:PivotTo(CFrame.new(s.a:Lerp(s.b, 1 - math.abs(u - 1))))
			end
		end
		if not live then return end
		local d = root.Position - s.body.Position
		local v = root.AssemblyLinearVelocity
		local distance = Vector3.new(d.X, 0, d.Z).Magnitude
		if drone and powered then
			if distance < 5 and d.Y >= -3 and d.Y < 18 and v.Y < 40 then
				root.AssemblyLinearVelocity = Vector3.new(v.X, math.min(40, v.Y + 165 * dt), v.Z)
			end
			return
		end
		if
			now < s.cooldown
			or distance > (if powered then 4.7 else 3.1)
			or d.Y < -1.8
			or d.Y > hum.HipHeight + root.Size.Y / 2 + s.size.Y / 2
		then
			return
		end
		if d.Y > 0.5 or v.Y < -3 or powered then
			if v.Y > 12 and d.Y > 0.5 then return end
			local flat = Vector3.new(v.X, 0, v.Z)
			local forward = if flat.Magnitude > 1 then flat.Unit else root.CFrame.LookVector
			local tuning = F.C.Enemies
			local vel = if drone
				then flat + forward * tuning.DroneForward + up * tuning.DroneUp
				else Juice.meteorRebound(flat + up * (if powered then tuning.PoweredUp else tuning.HopperUp))
			s.cooldown = now + 0.38
			F.launch(vel)
			F.shared.refreshAirAction = os.clock()
			Juice.RefreshAirAction:Fire()
			F.callout(if drone then "AIR STOMP!" else "STOMP BOUNCE!", aqua)
			F.sound("jump", root.Position, if drone then 1.6 else 1.25, 0.8)
			F.puff(s.body.Position, aqua, 12)
			Juice.addMove("bounce")
			s.body.Size = s.size * Vector3.new(1.3, 0.46, 1.3)
			game:GetService("TweenService"):Create(s.body, TweenInfo.new(0.34, Enum.EasingStyle.Elastic), { Size = s.size }):Play()
		elseif not drone then
			knock(s, now, F)
		end
	end,
}
