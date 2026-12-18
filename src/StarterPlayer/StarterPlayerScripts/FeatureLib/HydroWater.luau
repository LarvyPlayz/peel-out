--!strict
-- HydroWater. Fast (flat speed >= MinSpeed): you skip across like a stone. Slow: SPLASH. You go under, the current rolls you along and
-- spits you out where you last stood, and you are SOAKED for a while: heavier, slower, dripping, combo gone.
-- Attribute Biter = a fish from Assets.Fish: that is who lives down there, and a school of them finds you. DiveWater pools are left alone.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Juice = require(script.Parent.Parent:WaitForChild("Juice"))
local Body = require(script.Parent.Parent:WaitForChild("RideBody"))

local UP = Vector3.yAxis
local SWEPT, SOAKED = 1.5, 5 -- s under water, s of wet socks afterwards
local TweenService = game:GetService("TweenService")
local Sfx = require(script.Parent.Parent:WaitForChild("Sfx")) :: any
local me = Players.LocalPlayer

-- the water closes over the screen, then opens again
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder, gui.Enabled = "PeelSplash", false, true, 40, false
gui.Parent = me:WaitForChild("PlayerGui")
local deep = Instance.new("Frame")
deep.Size, deep.Position, deep.BackgroundColor3, deep.BorderSizePixel = UDim2.fromScale(1, 1.3), UDim2.fromScale(0, 1), Color3.fromHex("1497C9"), 0
deep.Parent = gui
local tint = Instance.new("UIGradient")
tint.Rotation, tint.Color, tint.Transparency, tint.Parent = 90, ColorSequence.new(Color3.fromHex("7FF0FF"), Color3.fromHex("0B5FA8")), NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.2, 0.15), NumberSequenceKeypoint.new(1, 0) }), deep
local foam = {}
for i = 1, 12 do
	local b = Instance.new("Frame")
	b.AnchorPoint, b.Size = Vector2.new(0.5, 0.5), UDim2.new(0.13, 0, 0.13, 0)
	b.Position, b.BackgroundColor3, b.BorderSizePixel = UDim2.fromScale((i - 0.5) / 12, 0.0), Color3.fromHex("E9FDFF"), 0
	local r, c = Instance.new("UIAspectRatioConstraint"), Instance.new("UICorner")
	r.Parent, c.CornerRadius, c.Parent = b, UDim.new(1, 0), b
	b.Parent = deep
	foam[i] = b
end
for i = 1, 22 do
	local b = Instance.new("Frame")
	b.AnchorPoint, b.Size, b.Position = Vector2.new(0.5, 0.5), UDim2.fromOffset(8 + i % 5 * 7, 8 + i % 5 * 7), UDim2.fromScale((i * 0.37) % 1, 0.15 + (i * 0.23) % 0.8)
	b.BackgroundColor3, b.BackgroundTransparency, b.BorderSizePixel = Color3.new(1, 1, 1), 0.55, 0
	local c = Instance.new("UICorner")
	c.CornerRadius, c.Parent = UDim.new(1, 0), b
	b.Parent = deep
end

local soakToken = 0
local function soaked(root: BasePart)
	soakToken += 1
	local my = soakToken
	me:SetAttribute("Soaked", true) -- Movement: slower until it dries
	local e = Instance.new("ParticleEmitter")
	e.Name, e.Texture, e.Color = "Drips", "rbxasset://textures/particles/sparkles_main.dds", ColorSequence.new(Color3.fromHex("8FE9FF"))
	e.Rate, e.Lifetime, e.Speed, e.Acceleration = 26, NumberRange.new(0.5, 0.8), NumberRange.new(0.5, 2), Vector3.new(0, -34, 0)
	e.Size, e.SpreadAngle, e.Parent = NumberSequence.new(0.28, 0.1), Vector2.new(180, 180), root
	task.delay(SOAKED, function()
		e.Enabled = false
		game:GetService("Debris"):AddItem(e, 1)
		if soakToken == my then me:SetAttribute("Soaked", nil) end
	end)
end

local jumpAt = -math.huge

Body.onJump(function()
	jumpAt = os.clock()
end)

local function splash(F: any, point: Vector3, pitch: number)
	F.sound("splash", point, pitch, 0.65)
	F.puff(point, Color3.fromHex("ADFFF7"), 15)
	Juice.burst("rebound", point)
end

-- a school of teeth round whoever just fell in
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local function school(kind: string): { Model }
	local lib = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Fish")
	local out = {}
	for i = 1, 6 do
		local f = (lib:FindFirstChild(kind) :: Model):Clone()
		f:ScaleTo(0.75 + (i % 3) * 0.15)
		for _, d in f:GetDescendants() do if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false end end
		f.Parent = workspace
		out[i] = f
	end
	return out
end
local function swarm(fish: { Model }, at: Vector3, u: number, now: number)
	for i, f in fish do
		local a = now * (6 + i % 3) + i * 1.05
		local r = 3 + 8 * math.max(0, 1 - u * 4) + math.sin(now * 13 + i * 2) * 1.2
		local p = at + Vector3.new(math.cos(a) * r, math.sin(now * 5 + i) * 1.6, math.sin(a) * r)
		f:PivotTo(CFrame.lookAt(p, at) * CFrame.Angles(0, math.sin(now * 30 + i) * 0.3, 0))
	end
end

local function isWaterFloor(floor: BasePart?): boolean
	if not floor then
		return false
	end
	if CollectionService:HasTag(floor, "HydroWater") then
		return true
	end
	local anc: Instance? = floor.Parent
	while anc and anc ~= workspace do
		if CollectionService:HasTag(anc, "HydroWater") then
			return true
		end
		anc = anc.Parent
	end
	return false
end

local function step(s: any, now: number, dt: number, F: any)
	local under = s.under
	if under then
		local body = under.body
		if Body.lost(body) then
			Body.stop(body, nil)
			for _, f in under.fish do f:Destroy() end
			s.under, s.keepAlive = nil, false
			TweenService:Create(deep, TweenInfo.new(0.3), { Position = UDim2.fromScale(0, 1) }):Play()
			return
		end
		under.t += dt
		local u = under.t / SWEPT
		-- rolled along by the current, down and round
		local v = under.dir * (20 - 12 * u) + Vector3.new(math.sin(now * 7) * 5, if u < 0.25 then -9 else 1.5 * math.sin(now * 9), math.cos(now * 6) * 5)
		Body.driveCF(body, v, CFrame.Angles(0, now * 5, 0), dt, 10)
		swarm(under.fish, body.root.Position, u, now)
		if #under.fish > 0 and now > under.bite then
			under.bite = now + 0.17
			Sfx.cue("chomp", 1.1 + math.random() * 0.4, 0.6)
			Juice.bump(0.35)
		end
		if now > (s.wake or 0) then
			F.puff(body.root.Position + UP * 2, Color3.fromHex("C4FFF4"), 5)
			s.wake = now + 0.1
		end
		if not under.wiped and u > 0.45 then
			under.wiped = true
			gui.Enabled = true
			deep.Position = UDim2.fromScale(0, 1.1)
			TweenService:Create(deep, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0, -0.12) }):Play()
		end
		if u >= 1 then
			local root = body.root
			local back = under.back + UP * 3
			-- straight back in the water (the pad you stood on sank)? then the start of the course, not round and round
			local last = F.shared.waterLast
			local maps, id = workspace:FindFirstChild("Maps"), me:GetAttribute("InCourse")
			local start = maps and typeof(id) == "string" and maps:FindFirstChild(id) and maps[id]:FindFirstChild("Start")
			if last and start and now - last.t < SWEPT + 2.5 and (last.at - back).Magnitude < 8 then back = start.Position + UP * 5 end
			F.shared.waterLast = { t = now, at = back }
			Body.stop(body, nil)
			for _, f in under.fish do f:Destroy() end
			s.under, s.keepAlive, s.wet = nil, false, false
			F.shared.waterAnyWet, F.shared.waterSkips, F.shared.waterLock = false, 0, now + 0.5
			root.CFrame = CFrame.new(back) * CFrame.Angles(0, math.atan2(-root.CFrame.LookVector.X, -root.CFrame.LookVector.Z), 0)
			root.AssemblyLinearVelocity = UP * 24 -- spat out
			Juice.BounceFired:Fire(UP * 24)
			soaked(root)
			Sfx.cue("splash", 1.25)
			F.puff(back, Color3.fromHex("BFF8FF"), 20)
			F.callout(if #under.fish > 0 then "CHOMPED! SLOW FOR 5s" else "SOAKED! SLOW FOR 5s", if #under.fish > 0 then Color3.fromHex("FF7A70") else Color3.fromHex("7FD8FF"))
			local out = TweenService:Create(deep, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromScale(0, -1.5) })
			out.Completed:Once(function() gui.Enabled = false end)
			out:Play()
		end
		return
	end
	local root: BasePart? = F.root
	local hum: Humanoid? = F.hum
	local p: BasePart = s.part
	if root and F.shared.dive and F.shared.dive(root.Position) then -- a pool you can dive in
		s.wet, s.depth = false, nil
		return
	end
	if not root or not hum or hum.Health <= 0 or not Body.free() or hum:GetState() == Enum.HumanoidStateType.Physics then
		s.wet = false
		s.sinkTime = 0
		return
	end

	local q = p.CFrame:PointToObjectSpace(root.Position)
	local feet = hum.HipHeight + root.Size.Y / 2
	local depth = p.Size.Y / 2 + feet - q.Y
	local v = root.AssemblyLinearVelocity
	local inBounds = math.abs(q.X) <= p.Size.X / 2 and math.abs(q.Z) <= p.Size.Z / 2
	local crossed = s.root == root and s.depth and s.depth < 0 and depth >= 0 and depth - s.depth < 24
	s.root, s.depth = root, depth

	local inWater = inBounds and depth >= -0.18 and (depth <= math.max(3, p.Size.Y) or crossed or s.wet)
	if not inWater then
		s.wet = false
		s.sinkTime = 0
		-- the last dry place you stood: solid ground, never a sinking pad
		if F.floor and F.floor.Anchored and not (F.floor.Parent and CollectionService:HasTag(F.floor.Parent, "Sink")) and not isWaterFloor(F.floor) and not F.shared.waterAnyWet then
			local safeTick = F.shared.waterSafeTick or 0
			if now - safeTick >= 0.08 then
				F.shared.waterSafeTick = now
				F.shared.waterSafePos = root.Position
			end
		end
		return
	end

	if v.Y > 9 or now < (F.shared.waterLock or 0) then
		return
	end

	local c = F.C.HydroWater or {}
	local minSpeed = c.MinSpeed or 24
	local maxSkips = c.MaxSkips or 3
	local keep = c.Keep or 0.96
	local skipUp = c.SkipUp or 22
	local jumpUp = c.JumpUp or 28
	local flat = Vector3.new(v.X, 0, v.Z)
	local point = root.Position + UP * (depth - feet)
	local skips = F.shared.waterSkips or 0

	if not s.wet and flat.Magnitude >= minSpeed and (v.Y <= 4 or Juice.slideHeld) and skips < maxSkips then
		if depth > 0.45 then
			F.shift(UP * (depth - 0.45))
		end
		F.shared.waterSkips, F.shared.waterLock = skips + 1, now + 0.22
		s.sinkTime = 0
		F.launch(flat * keep + UP * skipUp)
		F.callout(("WATER SKIP x%d!"):format(skips + 1), Color3.fromHex("7FF0E0"))
		splash(F, point, 1 + 0.13 * skips)
		return
	end

	if not s.wet then
		s.wet = true
		s.sinkTime = 0
		F.shared.waterAnyWet = true
		splash(F, point, 0.93)
	end

	-- a jump pressed right as you hit the surface still saves you
	if os.clock() - jumpAt < 0.14 then
		s.wet, s.sinkTime, jumpAt, F.shared.waterLock = false, 0, -math.huge, now + 0.2
		F.shared.waterAnyWet = false
		F.shared.waterSkips = 0
		F.launch(flat + UP * jumpUp)
		splash(F, point, 1.3)
		return
	end

	if flat.Magnitude < minSpeed then
		local back: Vector3? = F.shared.waterSafePos
		if back then
			local dir = if flat.Magnitude > 3 then flat.Unit else Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
			Sfx.cue("splash", 0.9)
			Juice.bump(0.6)
			Juice.unbindCombo()
			local body = Body.start(hum, root, "Soak", dir)
			body.maxStepDist = 120
			s.under = { body = body, t = 0, dir = dir, back = back, bite = now + 0.25, fish = if s.biter then school(s.biter) else {} }
			s.keepAlive = true
		end
		return
	end

	-- Skimming steadily across the surface above MinSpeed.
	s.sinkTime = 0
	if depth > 0.45 then
		F.shift(UP * (depth - 0.45))
	end
	if now > (s.wake or 0) then
		F.puff(point, Color3.fromHex("C4FFF4"), 3)
		s.wake = now + 0.14
	end
	local lift = math.clamp(depth * 14 + math.sin(now * 4) * 0.75, -3, 7)
	root.AssemblyLinearVelocity = flat * math.exp(-0.65 * dt) + UP * (lift + workspace.Gravity * dt)
end

local function attach(m: Instance, _tag: string, F: any): any
	local part = if m:IsA("BasePart") then m else m:FindFirstChild("Water")
	if not part or not part:IsA("BasePart") then
		return nil
	end
	if not F.shared.waterBound then
		F.shared.waterBound = true
		local function reset()
			F.shared.waterSkips, F.shared.waterLock = 0, 0
			F.shared.waterAnyWet = false
			F.shared.waterSafePos = nil
			F.shared.waterSafeTick = 0
		end
		local player = Players.LocalPlayer
		local function bind(char: Model)
			reset()
			local hum = char:WaitForChild("Humanoid", 8)
			if hum and hum:IsA("Humanoid") then
				hum.StateChanged:Connect(function(_, state)
					if state == Enum.HumanoidStateType.Landed then
						F.shared.waterSkips = 0
						F.shared.waterAnyWet = false
					end
				end)
			end
		end
		Juice.ResetFired.Event:Connect(reset)
		player.CharacterAdded:Connect(bind)
		if player.Character then
			task.spawn(bind, player.Character)
		end
	end
	return { part = part, wet = false, sinkTime = 0, biter = m:GetAttribute("Biter") }
end

return { tags = { "HydroWater" }, attach = attach, step = step }
