--!strict
-- HydroWater: joyful speed-gated water skimming + fair slow-drop sink penalty.
-- Fast skim (flatSpeed >= MinSpeed and v.Y <= 4): buoyant aqua skip, spray wake, rising chime, Keep = 0.96.
-- Slow drop (< MinSpeed): heavy drag, splash bubbles, and after 0.55s submersion upright respawn at lastSafePos + (0, 2.5, 0)
-- preserving run timer and collected bananas.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Juice = require(script.Parent.Parent:WaitForChild("Juice"))
local Body = require(script.Parent.Parent:WaitForChild("RideBody"))

local UP = Vector3.yAxis
local SINK_DRAG = 3.4
local SINK_LIMIT = 0.55
local jumpAt = -math.huge

Body.onJump(function()
	jumpAt = os.clock()
end)

local function splash(F: any, point: Vector3, pitch: number)
	F.sound("splash", point, pitch, 0.65)
	F.puff(point, Color3.fromHex("ADFFF7"), 15)
	Juice.burst("rebound", point)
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
	local root: BasePart? = F.root
	local hum: Humanoid? = F.hum
	local p: BasePart = s.part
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
		-- Track last safe dry-land position when firmly grounded off any water surface.
		if hum.FloorMaterial ~= Enum.Material.Air and not isWaterFloor(F.floor) and not F.shared.waterAnyWet then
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

	-- Allow immediate hop-out rescue before sink penalty completes.
	if os.clock() - jumpAt < 0.14 then
		s.wet, s.sinkTime, jumpAt, F.shared.waterLock = false, 0, -math.huge, now + 0.2
		F.shared.waterAnyWet = false
		F.shared.waterSkips = 0
		F.launch(flat + UP * jumpUp)
		splash(F, point, 1.3)
		return
	end

	-- Slow-drop sink penalty: heavy drag, rising splash bubbles, respawn on dry land after 0.55s.
	if flat.Magnitude < minSpeed then
		s.sinkTime = (s.sinkTime or 0) + dt
		if now > (s.wake or 0) then
			F.puff(point, Color3.fromHex("C4FFF4"), 5)
			s.wake = now + 0.11
		end
		local dragFlat = flat * math.exp(-SINK_DRAG * dt)
		local sinkY = math.clamp(-2.8 + depth * 1.2, -5, -1.2)
		root.AssemblyLinearVelocity = dragFlat + UP * sinkY

		local safePos: Vector3? = F.shared.waterSafePos
		if s.sinkTime >= SINK_LIMIT and safePos then
			s.wet = false
			s.sinkTime = 0
			F.shared.waterAnyWet = false
			F.shared.waterSkips = 0
			F.shared.waterLock = now + 0.35
			local respawnPos = safePos + Vector3.new(0, 2.5, 0)
			root.CFrame = CFrame.new(respawnPos) * root.CFrame.Rotation
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			hum:ChangeState(Enum.HumanoidStateType.Freefall)
			F.sound("splash", point, 0.72, 0.7)
			F.puff(respawnPos, Color3.fromHex("7FF0E0"), 12)
			F.callout("SANK! KEEP SPEED TO SKIM", Color3.fromHex("FF8A7A"))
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
	return { part = part, wet = false, sinkTime = 0 }
end

return { tags = { "HydroWater" }, attach = attach, step = step }
