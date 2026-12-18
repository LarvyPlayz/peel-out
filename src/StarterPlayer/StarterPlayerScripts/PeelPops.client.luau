--!strict
-- Peel Pops (Feature Library family G, PeelPopService on the server): temporary power-ups picked from village fruit stands
-- (tag "PeelPop", attribute Kind) at fixed spots on a route. This script:
--   * reports a pickup when you reach a stand (the server checks it and sets PeelPop / PeelPopEndsAt) and hides that fruit for you
--     until it regrows (Respawn s);
--   * draws the look on EVERY player who has one (Mario-style): a tint highlight in the fruit's colour, an aura of sparkles,
--     and for Mini / Big Zippit the size change;
--   * runs your own pop's effect (Speed / SuperJump are Movement's own Powerup path, nothing here): Feather Peel floats, Glide
--     Leaf caps your fall while jump is held, Bubble Shield saves one fall back to your last ledge, Banana Magnet pulls bananas,
--     Phase Fruit lets you through lavender ghost blocks (tag "GhostBlock"), Big Zippit smashes cracked crates (tag "BreakWall"),
--     Rocket Pop gives one mid-air burst on a jump press;
--   * shows a timer chip under the golden-banana counter.
-- AirAction is a fresh midair press after wall and grapple checks. Bloom Pod tosses a single-use spring.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config") :: ModuleScript)
local Juice = require(script.Parent:WaitForChild("Juice") :: ModuleScript)
local Sfx = require(script.Parent:WaitForChild("Sfx") :: ModuleScript)
local UI = require(script.Parent:WaitForChild("UIStyle") :: ModuleScript)

local player = Players.LocalPlayer
local PP = (Config :: any).PeelPops
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("PeelPop") :: RemoteEvent
local HState = Enum.HumanoidStateType

local function active(p: Player): (string?, any)
	local kind = p:GetAttribute("PeelPop")
	local ends = p:GetAttribute("PeelPopEndsAt")
	if typeof(kind) == "string" and typeof(ends) == "number" and workspace:GetServerTimeNow() < ends and PP.Kinds[kind] then
		return kind, PP.Kinds[kind]
	end
	return nil, nil
end

---------------------------------------------------------------- the look, on every player
local looks: { [Player]: any } = {}
local function scaleChar(char: Model, s: number)
	pcall(function()
		char:ScaleTo(s)
	end)
end
local function updateLook(p: Player)
	local char = p.Character
	local kind, def = active(p)
	local cur = looks[p]
	if cur and (cur.kind ~= kind or not char or not cur.hl:IsDescendantOf(char)) then
		cur.hl:Destroy()
		cur.aura:Destroy()
		if cur.scaled ~= 1 and char then
			scaleChar(char, 1)
		end
		looks[p] = nil
		cur = nil
	end
	if kind and def and char and not cur then
		local hl = Instance.new("Highlight")
		hl.FillColor, hl.FillTransparency = def.color, 0.65
		hl.OutlineColor, hl.OutlineTransparency = def.color, 0.2
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Parent = char
		local root = char:FindFirstChild("HumanoidRootPart")
		local aura = Instance.new("ParticleEmitter")
		aura.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		aura.Color = ColorSequence.new(def.color)
		aura.LightEmission, aura.Rate, aura.Lifetime = 0.6, 14, NumberRange.new(0.5, 0.9)
		aura.Speed, aura.SpreadAngle = NumberRange.new(1, 3), Vector2.new(180, 180)
		aura.Size = NumberSequence.new(0.35, 0)
		aura.Parent = root or char
		local s = if kind == "MiniZippit" then PP.MiniScale elseif kind == "BigZippit" then PP.BigScale else 1
		if s ~= 1 then
			scaleChar(char, s)
		end
		looks[p] = { kind = kind, hl = hl, aura = aura, scaled = s }
	end
end

---------------------------------------------------------------- HUD timer chip
local gui = Instance.new("ScreenGui")
gui.Name = "PeelPopTimer"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
local chip = Instance.new("Frame")
chip.AnchorPoint = Vector2.new(1, 0)
chip.Position = UDim2.new(1, -12, 0, 60)
chip.Size = UDim2.fromOffset(170, 44)
chip.ZIndex = 5
UI.surface(chip, 14)
chip.Visible = false
local label = Instance.new("TextLabel")
label.BackgroundTransparency = 1
label.Size = UDim2.new(1, -16, 0, 26)
label.Position = UDim2.fromOffset(8, 3)
label.Font, label.TextSize, label.TextColor3 = UI.FONT, 18, UI.PLUM
label.ZIndex = 6
label.Parent = chip
local barBack = Instance.new("Frame")
barBack.BackgroundColor3, barBack.BorderSizePixel = UI.LAVENDER_SOFT, 0
barBack.Position, barBack.Size = UDim2.fromOffset(10, 31), UDim2.new(1, -20, 0, 6)
barBack.ZIndex = 6
UI.corner(barBack, 3)
barBack.Parent = chip
local bar = Instance.new("Frame")
bar.BorderSizePixel, bar.Size = 0, UDim2.fromScale(1, 1)
bar.ZIndex = 7
UI.corner(bar, 3)
bar.Parent = barBack
chip.Parent = gui
gui.Parent = player:WaitForChild("PlayerGui")

---------------------------------------------------------------- stands: pickup + regrow (per player)
local hiddenUntil: { [Instance]: number } = {}
local function showFruit(stand: Instance, on: boolean)
	local f = stand:FindFirstChild("Fruit")
	if not f then
		return
	end
	local list: { Instance } = if f:IsA("BasePart") then { f :: Instance } else f:GetDescendants()
	for _, d in list do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = if on then 0 else 1
		end
	end
end

---------------------------------------------------------------- own effects
local usedRocket = false
local lastToken: number? = nil
local shape: any = require(script.Parent:WaitForChild("BloomShape") :: ModuleScript)
local bloom: Model? = nil
local function clearBloom()
	if bloom then bloom:Destroy() end
	bloom = nil
end

-- A private, one-use stepping stone. Sweep the feet through its plane, never
-- create shared collision or move the player to the target.
local function toss(root: BasePart, hum: Humanoid, forward: Vector3)
	clearBloom()
	local v = root.AssemblyLinearVelocity
	local drift = Vector3.new(v.X, 0, v.Z)
	local dir = if drift.Magnitude > 4 then drift.Unit else forward
	local start = root.Position
	local feet = hum.HipHeight + root.Size.Y / 2
	local rise = math.max(0, v.Y)
	local t = rise / Config.Jump.Gravity + math.sqrt((rise^2 / Config.Jump.Gravity + 5) / Config.Jump.FallGravity)
	if v.Y < 0 then t = (v.Y + math.sqrt(v.Y^2 + 5 * Config.Jump.FallGravity)) / Config.Jump.FallGravity end
	local target = start + dir * math.clamp(drift.Magnitude * t, 2, 14) - Vector3.yAxis * (feet + 2.5)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { root.Parent :: Model }
	params.RespectCanCollide = true
	if workspace:Raycast(start, target - start, params) then
		Juice.CalloutFired:Fire("BLOOM POD   •   Throw over open air")
		return false
	end
	local flower = Instance.new("Model")
	flower.Name = "BloomStep"
	for _, data in shape do
		local p = Instance.new("Part")
		p.Name, p.Color, p.CFrame, p.Size = data[1], Color3.fromHex(data[2]), data[3], data[4]
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType, mesh.Parent = Enum.MeshType.Sphere, p
		p.Parent = flower
	end
	flower.WorldPivot = CFrame.identity
	flower:PivotTo(CFrame.new(start))
	flower.Parent, bloom = workspace, flower
	local born, previous = os.clock(), start
	local connection: RBXScriptConnection
	connection = RunService.PreSimulation:Connect(function()
		local age = os.clock() - born
		if bloom ~= flower or (root.Position - start).Magnitude > 55 or root.Parent ~= player.Character or hum.Health <= 0 or age > 1.6 then
			connection:Disconnect()
			if bloom == flower then clearBloom() end
			return
		end
		local u = math.min(1, age / math.clamp(t * 0.5, 0.04, 0.18))
		flower:PivotTo(CFrame.new(start:Lerp(target, u) + Vector3.yAxis * (4*u*(1-u))) * CFrame.Angles(0, u*math.pi, 0))
		local pos = root.Position
		local y = target.Y + feet
		if previous.Y >= y and pos.Y <= y and previous.Y > pos.Y then
			local crossing = previous:Lerp(pos, (previous.Y-y)/(previous.Y-pos.Y))
			if (crossing - target - Vector3.yAxis * feet).Magnitude <= 3.55 then
				local speed = root.AssemblyLinearVelocity
				Juice.triggerBounce(Vector3.new(speed.X, 39, speed.Z), "Mushroom")
				connection:Disconnect()
				clearBloom()
			end
		end
		previous = pos
	end)
	return true
end
player.CharacterRemoving:Connect(clearBloom)
local lastSafe: Vector3? = nil
local savedGoldenRadius = (Config :: any).Golden.PickupRadius
local lastJumpReq = 0
local ghostOff, wallsOff = false, {} :: { [Instance]: boolean }
UserInputService.JumpRequest:Connect(function()
	lastJumpReq = os.clock()
end)
Juice.AirAction.Event:Connect(function()
	local kind = active(player)
	if (kind ~= "RocketPop" and kind ~= "BloomPod") or usedRocket or player:GetAttribute("Ride") ~= nil then
		return
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (hum and root and root:IsA("BasePart")) or hum:GetState() ~= HState.Freefall then
		return
	end
	local look = workspace.CurrentCamera.CFrame.LookVector
	local f = Vector3.new(look.X, 0, look.Z)
	f = if f.Magnitude > 0.05 then f.Unit else root.CFrame.LookVector
	if kind == "BloomPod" then
		if toss(root, hum, f) then
			usedRocket = true
			remote:FireServer("drop")
			Sfx.cue("blip", 1.3)
		end
		return
	end
	usedRocket = true
	local v = f * PP.RocketForward + Vector3.new(0, PP.RocketUp, 0)
	hum:ChangeState(HState.Freefall)
	root.AssemblyLinearVelocity = v
	Juice.BounceFired:Fire(v)
	Sfx.cue("mushroom", 1.4)
	remote:FireServer("drop")
end)
local function jumpHeld(): boolean
	return UserInputService:IsKeyDown(Enum.KeyCode.Space) or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonA)
		or os.clock() - lastJumpReq < 0.2
end
local function setGhosts(off: boolean)
	if off == ghostOff then
		return
	end
	ghostOff = off
	for _, m in CollectionService:GetTagged("GhostBlock") do
		local list: { Instance } = if m:IsA("BasePart") then { m :: Instance } else m:GetDescendants()
		for _, d in list do
			if d:IsA("BasePart") and string.sub(d.Name, 1, 4) == "Body" then
				d.CanCollide = not off
				d.LocalTransparencyModifier = if off then 0.6 else 0
			end
		end
	end
end
Juice.ResetFired.Event:Connect(function()
	clearBloom()
	if active(player) then
		remote:FireServer("drop")
	end
end)

local lastKind: string? = nil
local pendingStand: Instance? = nil
local pendingKind: any = nil
RunService.PreSimulation:Connect(function(dt: number)
	for _, p in Players:GetPlayers() do
		updateLook(p)
	end
	local kind, def = active(player)
	local token = player:GetAttribute("PeelPopToken")
	if kind ~= lastKind or (kind and token ~= lastToken) then
		lastToken = token
		if lastKind == "BananaMagnet" then
			(Config :: any).Golden.PickupRadius = savedGoldenRadius
		end
		if kind == "BananaMagnet" then
			(Config :: any).Golden.PickupRadius = PP.MagnetRadius
		end
		if kind then
			usedRocket = false
			Juice.CalloutFired:Fire(string.upper(def.name) .. "!", def.color)
		end
		if lastKind == "BigZippit" then -- crates you smashed grow back once you are small again
			for w in wallsOff do
				for _, d in w:GetDescendants() do
					if d:IsA("BasePart") and string.sub(d.Name, 1, 4) == "Body" then
						d.CanCollide = true
					end
					if d:IsA("BasePart") then
						d.LocalTransparencyModifier = 0
					end
				end
			end
			table.clear(wallsOff)
		end
		lastKind = kind
	end
	setGhosts(kind == "PhaseFruit")
	-- timer chip
	if kind and def then
		local left = (player:GetAttribute("PeelPopEndsAt") :: number) - workspace:GetServerTimeNow()
		chip.Visible = true
		local hint = if kind == "RocketPop" then "Jump again to dash" elseif kind == "BloomPod" then "Jump again to toss" else def.name
		label.Text = ("%s  %.1fs"):format(hint, math.max(0, left))
		chip.Size = UDim2.fromOffset(if hint == def.name then 170 else 240, 44)
		bar.BackgroundColor3 = def.color
		bar.Size = UDim2.fromScale(math.clamp(left / def.duration, 0, 1), 1)
	else
		chip.Visible = false
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (hum and root and root:IsA("BasePart")) then
		return
	end
	local now = os.clock()
	-- stands
	for _, s in CollectionService:GetTagged("PeelPop") do
		local until_ = hiddenUntil[s]
		if until_ and now > until_ then
			hiddenUntil[s] = nil
			showFruit(s, true)
		end
		if kind ~= s:GetAttribute("Kind") and not hiddenUntil[s] and (s:IsA("Model") or s:IsA("BasePart")) and ((s :: any):GetPivot().Position - root.Position).Magnitude < 5.5 then
			-- short hide until the server confirms (it checks reach on ITS copy of your position, which lags a fast run-up / a
			-- teleport); unconfirmed after 0.6 s, the fruit shows again and the next frame asks again
			hiddenUntil[s] = now + 0.6
			pendingStand, pendingKind = s, s:GetAttribute("Kind")
			showFruit(s, false)
			remote:FireServer("take", pendingKind)
		end
	end
	if pendingStand and kind ~= nil and kind == pendingKind then -- confirmed: the stand regrows after Respawn
		hiddenUntil[pendingStand] = now + PP.Respawn
		Sfx.cue("mushroom", 1.8)
		pendingStand, pendingKind = nil, nil
	end
	do
	end
	local grounded = hum.FloorMaterial ~= Enum.Material.Air and hum:GetState() ~= HState.Freefall
	if grounded and player:GetAttribute("Ride") == nil then
		lastSafe = root.Position
	end
	if not kind then
		return
	end
	local v = root.AssemblyLinearVelocity
	if kind == "FeatherPeel" and not grounded then -- hand back part of the gravity Movement applies
		local g = if v.Y < 0 then Config.Jump.FallGravity else Config.Jump.Gravity
		root.AssemblyLinearVelocity = v + Vector3.new(0, g * (1 - PP.LowScale) * dt, 0)
	elseif kind == "GlideLeaf" and not grounded and v.Y < -PP.GlideFall and jumpHeld() then
		root.AssemblyLinearVelocity = Vector3.new(v.X, -PP.GlideFall, v.Z)
	elseif kind == "BubbleShield" and lastSafe and not grounded and v.Y < -10 and root.Position.Y < lastSafe.Y - PP.ShieldDrop then
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = CFrame.new(lastSafe + Vector3.new(0, 1, 0)) * root.CFrame.Rotation
		Sfx.cue("mushroom", 2)
		Juice.CalloutFired:Fire("SAVED BY THE BUBBLE!", def.color)
		remote:FireServer("drop")
	elseif kind == "BananaMagnet" then -- pull bananas in reach toward you (HUD's pickup then takes them; the server re-checks at 9)
		local maps = workspace:FindFirstChild("Maps")
		for _, m in (if maps then maps:GetChildren() else {}) do
			local folder = m:FindFirstChild("Bananas")
			for _, b in (if folder then folder:GetChildren() else {}) do
				if b:IsA("BasePart") then
					local d = root.Position - b.Position
					if d.Magnitude < PP.MagnetRadius and d.Magnitude > 1 then
						b.CFrame += d.Unit * math.min(d.Magnitude, 40 * dt)
					end
				end
			end
		end
	elseif kind == "BigZippit" then -- smash cracked crates you run into
		for _, w in CollectionService:GetTagged("BreakWall") do
			if not wallsOff[w] then
				local cf, size = (w :: any):GetBoundingBox()
				local q = cf:PointToObjectSpace(root.Position)
				if math.abs(q.X) < size.X / 2 + 2.5 and math.abs(q.Y) < size.Y / 2 + 2.5 and math.abs(q.Z) < size.Z / 2 + 2.5 then
					wallsOff[w] = true
					for _, d in w:GetDescendants() do
						if d:IsA("BasePart") then
							d.CanCollide = false
							d.LocalTransparencyModifier = 1
						end
					end
					Sfx.cue("tagHit")
					Juice.CalloutFired:Fire("SMASH!", def.color)
				end
			end
		end
	end
end)
