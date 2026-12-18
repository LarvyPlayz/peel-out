--!strict
local Body = require(script.Parent.Parent:WaitForChild("RideBody"))
local Juice = require(script.Parent.Parent:WaitForChild("Juice"))
local input = game:GetService("UserInputService")
local pressAt = -math.huge
local resetGen = 0
Juice.ResetFired.Event:Connect(function() resetGen += 1 end)
local function press()
	pressAt = os.clock()
end
Body.onJump(press)
input.InputEnded:Connect(function(key)
	if key.KeyCode == Enum.KeyCode.Space or key.KeyCode == Enum.KeyCode.ButtonA then press() end
end)
local player = game:GetService("Players").LocalPlayer
local function bindJump(button: Instance)
	if button.Name == "JumpButton" and button:IsA("GuiButton") then
		button.InputEnded:Connect(function(key)
			if key.UserInputType == Enum.UserInputType.Touch then press() end
		end)
	end
end
local gui = player:WaitForChild("PlayerGui")
gui.DescendantAdded:Connect(bindJump)
for _, button in gui:GetDescendants() do bindJump(button) end

local function steer(forward: Vector3, hum: Humanoid): Vector3
	local flat = Vector3.new(forward.X, 0, forward.Z)
	local fwd = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.zAxis
	local right = fwd:Cross(Vector3.yAxis)
	local cam = workspace.CurrentCamera
	local look = if cam then cam.CFrame.LookVector else fwd
	local side = hum.MoveDirection:Dot(right)
	if input:IsKeyDown(Enum.KeyCode.A) then side = -1 elseif input:IsKeyDown(Enum.KeyCode.D) then side = 1 end
	local limit = math.rad(18)
	local yaw = if math.abs(side) > 0.2 then side * limit else math.clamp(math.atan2(look:Dot(right), look:Dot(fwd)), -limit, limit)
	return fwd * math.cos(yaw) + right * math.sin(yaw)
end

local function moveRing(s: any, cf: CFrame)
	s.ring.CFrame = cf
	for _, arc in s.ring:GetChildren() do
		if arc:IsA("BasePart") then
			local offset = arc:GetAttribute("GripLocal")
			if typeof(offset) == "CFrame" then arc.CFrame = cf * offset end
		end
	end
end

return {
	tags = { "SlingRing" },
	attach = function(m: Model, _tag: string, F: any): any
		local ring = m:FindFirstChild("Ring")
		if not ring or not ring:IsA("BasePart") then return nil end
		local c = F.C.SlingRing or {}
		return { m = m, ring = ring, home = ring.CFrame, aim = m:GetAttribute("AimDir") or m:GetPivot().LookVector,
			power = m:GetAttribute("Power") or c.Power or 92, lift = m:GetAttribute("Lift") or c.Lift or 38,
			duration = m:GetAttribute("ChargeTime") or c.ChargeTime or 0.75, cooldown = 0 }
	end,
	step = function(s: any, _now: number, _dt: number, F: any)
		local root, hum = F.root, F.hum
		if not root or not hum or hum.Health <= 0 or not Body.free() or hum:GetState() == Enum.HumanoidStateType.Physics
			or os.clock() < s.cooldown or (root.Position - s.home.Position).Magnitude > 4.5 then return end
		local start = root.Position
		local myGen = resetGen
		local b = Body.start(hum, root, "sling", s.aim)
		local tickIndex = -1
		local connection: RBXScriptConnection
		-- Keep cleanup running even if the loader culls or removes the feature.
		connection = game:GetService("RunService").PreSimulation:Connect(function(dt)
			local age = os.clock() - b.caughtAt
			local u = math.clamp(age / math.max(0.1, s.duration), 0, 1)
			local inputCharge = (pressAt - b.caughtAt) / math.max(0.1, s.duration)
			local sweet = inputCharge >= 0.55 and inputCharge <= 0.90
			local lost = resetGen ~= myGen or Body.lost(b) or not s.ring:IsDescendantOf(workspace) or (root.Position - start).Magnitude > 18
			local aim = steer(s.aim, hum)
			if lost or sweet or u >= 1 then
				connection:Disconnect()
				s.cooldown = os.clock() + 0.8
				moveRing(s, s.home)
				local v = aim * (s.power * (if sweet then F.C.SlingRing.SweetMultiplier else 1)) + Vector3.yAxis * s.lift
				Body.stop(b, if lost then nil else v)
				if not lost then
					F.sound("jump", root.Position, if sweet then 1.65 else 1.2, 0.9)
					F.puff(root.Position, Color3.fromHex("48E5C2"), 16)
					if sweet then
						F.puff(root.Position, Color3.fromHex("FFDE99"), 12)
						F.callout("SWEET SLING!", Color3.fromHex("7FF0E0"))
					end
				end
				return
			end
			local pull = u * u * (3 - 2 * u)
			moveRing(s, s.home - aim * (6.5 * pull))
			local grip = s.ring.Position - Vector3.yAxis * 1.8
			local target = start:Lerp(grip, math.min(1, u * 4))
			Body.drive(b, (target - root.Position) * math.min(32, 1 / math.max(dt, 0.001)), aim, dt, 0)
			if math.floor(u * 9) > tickIndex then
				tickIndex = math.floor(u * 9)
				F.sound("blip", grip, 0.8 + u * 1.4, 0.4)
			end
		end)
	end,
}
