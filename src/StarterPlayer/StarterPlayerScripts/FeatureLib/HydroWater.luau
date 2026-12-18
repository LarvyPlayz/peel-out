--!strict
local Juice = require(script.Parent.Parent:WaitForChild("Juice"))
local Body = require(script.Parent.Parent:WaitForChild("RideBody"))
local up = Vector3.yAxis
local jumpAt = -math.huge
Body.onJump(function() jumpAt = os.clock() end)

local function splash(F: any, point: Vector3, pitch: number)
	F.sound("splash", point, pitch, 0.65)
	F.puff(point, Color3.fromHex("ADFFF7"), 15)
	Juice.burst("rebound", point)
end

local function step(s: any, now: number, dt: number, F: any)
	local root, hum, p = F.root, F.hum, s.part
	if not root or not hum or hum.Health <= 0 or not Body.free() or hum:GetState() == Enum.HumanoidStateType.Physics then
		s.wet = false
		return
	end
	local q = p.CFrame:PointToObjectSpace(root.Position)
	local feet = hum.HipHeight + root.Size.Y / 2
	local depth = p.Size.Y / 2 + feet - q.Y
	local v = root.AssemblyLinearVelocity
	local inBounds = math.abs(q.X) <= p.Size.X / 2 and math.abs(q.Z) <= p.Size.Z / 2
	local crossed = s.root == root and s.depth and s.depth < 0 and depth >= 0 and depth - s.depth < 24
	s.root, s.depth = root, depth
	if not inBounds or depth < -0.18 or (depth > math.max(3, p.Size.Y) and not crossed and not s.wet) then
		s.wet = false
		return
	end
	if v.Y > 9 or now < (F.shared.waterLock or 0) then return end
	local c = F.C.HydroWater or {}
	local flat = Vector3.new(v.X, 0, v.Z)
	local point = root.Position + up * (depth - feet)
	local skips = F.shared.waterSkips or 0
	if depth > 0.45 then F.shift(up * (depth - 0.45)) end
	if not s.wet and flat.Magnitude >= (c.MinSpeed or 24) and (v.Y < 0 or Juice.slideHeld) and skips < (c.MaxSkips or 3) then
		F.shared.waterSkips, F.shared.waterLock = skips + 1, now + 0.22
		F.launch(flat * c.Keep + up * (c.SkipUp or 22))
		F.callout(("WATER SKIP x%d!"):format(skips + 1), Color3.fromHex("7FF0E0"))
		splash(F, point, 1 + 0.13 * skips)
		return
	end
	if not s.wet then
		s.wet = true
		splash(F, point, 0.93)
	end
	if os.clock() - jumpAt < 0.14 then
		s.wet, jumpAt, F.shared.waterLock = false, -math.huge, now + 0.2
		F.shared.waterSkips = 0
		F.launch(flat + up * (c.JumpUp or 28))
		splash(F, point, 1.3)
		return
	end
	if flat.Magnitude > 4 and now > (s.wake or 0) then
		F.puff(point, Color3.fromHex("C4FFF4"), 3)
		s.wake = now + 0.14
	end
	local lift = math.clamp(depth * 14 + math.sin(now * 4) * 0.75, -3, 7)
	root.AssemblyLinearVelocity = flat * math.exp(-0.65 * dt) + up * (lift + workspace.Gravity * dt)
end

local function attach(m: Instance, _tag: string, F: any): any
	local part = if m:IsA("BasePart") then m else m:FindFirstChild("Water")
	if not part or not part:IsA("BasePart") then return nil end
	if not F.shared.waterBound then
		F.shared.waterBound = true
		local function reset()
			F.shared.waterSkips, F.shared.waterLock = 0, 0
		end
		local player = game:GetService("Players").LocalPlayer
		local function bind(char: Model)
			reset()
			local hum = char:WaitForChild("Humanoid", 8)
			if hum and hum:IsA("Humanoid") then
				hum.StateChanged:Connect(function(_, state)
					if state == Enum.HumanoidStateType.Landed then reset() end
				end)
			end
		end
		Juice.ResetFired.Event:Connect(reset)
		player.CharacterAdded:Connect(bind)
		if player.Character then task.spawn(bind, player.Character) end
	end
	return { part = part, wet = false }
end

return { tags = { "HydroWater" }, attach = attach, step = step }
