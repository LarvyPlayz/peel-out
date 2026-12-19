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

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Juice = require(script.Parent:WaitForChild("Juice"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))
local UI = require(script.Parent:WaitForChild("UIStyle"))

local player = Players.LocalPlayer
local PP: any = (Config :: any).PeelPops or {}
local kinds: { [string]: any } = table.clone(PP.Kinds or {})
local debris = game:GetService("Debris")
local tween = game:GetService("TweenService")
local up = Vector3.yAxis
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("PeelPop") :: RemoteEvent
local HState = Enum.HumanoidStateType

local function active(p: Player): (string?, any)
	local kind = p:GetAttribute("PeelPop")
	local ends = p:GetAttribute("PeelPopEndsAt")
	if typeof(kind) == "string" and typeof(ends) == "number" and workspace:GetServerTimeNow() < ends and kinds[kind] then
		return kind, kinds[kind]
	end
	return nil, nil
end

---------------------------------------------------------------- the look, on every player
local looks: { [Player]: any } = {}
Players.PlayerRemoving:Connect(function(p: Player)
	local cur = looks[p]
	if cur then
		cur.hl:Destroy()
		cur.aura:Destroy()
		for _, clear in cur.ribbons do clear() end
		looks[p] = nil
	end
end)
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
		for _, clear in cur.ribbons do clear() end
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
		local ribbons = {}
		if kind == "GaleStride" and root and root:IsA("BasePart") then
			for _, side in { -1, 1 } do
				local hand = char:FindFirstChild(if side < 0 then "LeftHand" else "RightHand")
				local limb = if hand and hand:IsA("BasePart") then hand else root
				table.insert(ribbons, Juice.windRibbon(limb, if limb == root then side * 0.92 else 0))
			end
		end
		looks[p] = { kind = kind, hl = hl, aura = aura, scaled = s, ribbons = ribbons }
	end
end

-- Clear verb callouts on pickup and concise action hints on the unified timer chip.
local CALLOUTS: { [string]: string } = {
	GaleStride = "GALE STRIDE \u{2014} RUN ON ANY WALL!",
	FlareCitrus = "FLARE CITRUS \u{2014} CLICK / F TO SHOOT FIREBALLS!",
	BloomPod = "BLOOM POD \u{2014} JUMP MID-AIR FOR SPRING PAD!",
	AnchorLash = "ANCHOR LASH \u{2014} JUMP TO WHIP / SLIDE TO SLAM!",
	FeatherPeel = "FEATHER PEEL \u{2014} FLOATY LOW-G JUMPS!",
	GlideLeaf = "GLIDE LEAF \u{2014} HOLD JUMP TO GLIDE!",
	RocketPop = "ROCKET POP \u{2014} JUMP MID-AIR TO BOOST!",
	BubbleShield = "BUBBLE SHIELD \u{2014} SAVES YOU FROM FALLS!",
	BananaMagnet = "BANANA MAGNET \u{2014} PULLS NEARBY BANANAS!",
	PhaseFruit = "PHASE FRUIT \u{2014} WALK THROUGH GHOST WALLS!",
	Speed = "ZEST RUSH \u{2014} TURBO SPRINT SPEED!",
	ZestRush = "ZEST RUSH \u{2014} TURBO SPRINT SPEED!",
	SuperJump = "SPRING SEED \u{2014} MEGA HIGH JUMPS!",
	SpringSeed = "SPRING SEED \u{2014} MEGA HIGH JUMPS!",
	MiniZippit = "MINI ZIPPIT \u{2014} TINY FOR SECRET TUNNELS!",
	BigZippit = "BIG ZIPPIT \u{2014} SMASH CRACKED CRATES!",
}
local CHIP_HINTS: { [string]: string } = {
	GaleStride = "GALE STRIDE \u{2022} WALL RUN",
	BloomPod = "BLOOM POD \u{2022} JUMP IN AIR",
	AnchorLash = "ANCHOR LASH \u{2022} JUMP / SLIDE",
	FeatherPeel = "FEATHER \u{2022} LOW-G JUMPS",
	GlideLeaf = "GLIDE \u{2022} HOLD JUMP",
	RocketPop = "ROCKET \u{2022} JUMP IN AIR",
	BubbleShield = "SHIELD \u{2022} FALL SAVE",
	BananaMagnet = "MAGNET \u{2022} PULLING",
	PhaseFruit = "PHASE \u{2022} GHOST WALLS",
	Speed = "ZEST RUSH \u{2022} TURBO",
	ZestRush = "ZEST RUSH \u{2022} TURBO",
	SuperJump = "SPRING SEED \u{2022} HIGH JUMP",
	SpringSeed = "SPRING SEED \u{2022} HIGH JUMP",
	MiniZippit = "MINI \u{2022} TINY FORM",
	BigZippit = "BIG \u{2022} SMASH CRATES",
}

---------------------------------------------------------------- HUD timer chip (unified frosted-glass style)
local gui = Instance.new("ScreenGui")
gui.Name = "PeelPopTimer"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
local chip = Instance.new("Frame")
chip.Name = "TimerPill"
chip.AnchorPoint = Vector2.new(1, 0)
chip.Position = UDim2.new(1, -14, 0, 56)
chip.Size = UDim2.fromOffset(230, 46)
chip.BackgroundColor3 = Color3.fromHex("1E2028")
chip.BackgroundTransparency = 0.28
chip.BorderSizePixel = 0
chip.ZIndex = 5
UI.corner(chip, 14)
local chipRim = Instance.new("UIStroke")
chipRim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
chipRim.Color, chipRim.Thickness, chipRim.Transparency = Color3.new(1, 1, 1), 1.4, 0.56
chipRim.Parent = chip
local chipGrad = Instance.new("UIGradient")
chipGrad.Rotation = 90
chipGrad.Color = ColorSequence.new(Color3.fromHex("464B58"), Color3.fromHex("16181F"))
chipGrad.Parent = chip
chip.Visible = false
local label = Instance.new("TextLabel")
label.BackgroundTransparency = 1
label.Size = UDim2.new(1, -22, 0, 26)
label.Position = UDim2.fromOffset(11, 5)
label.Font, label.TextSize, label.TextColor3 = UI.FONT, 14, Color3.fromHex("FFF7E6")
label.TextXAlignment = Enum.TextXAlignment.Left
label.ZIndex = 6
local labelStroke = Instance.new("UIStroke")
labelStroke.Color, labelStroke.Thickness, labelStroke.Transparency = Color3.fromHex("16131C"), 1.2, 0.45
labelStroke.Parent = label
label.Parent = chip
local barBack = Instance.new("Frame")
barBack.BackgroundColor3, barBack.BackgroundTransparency, barBack.BorderSizePixel = Color3.new(1, 1, 1), 0.78, 0
barBack.Position, barBack.Size = UDim2.fromOffset(11, 33), UDim2.new(1, -22, 0, 6)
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
local shots, fireAt = 0, 0
local slamTrail: (() -> ())? = nil
local landedAt: number? = nil
local function clearSlam()
	if slamTrail then slamTrail() end
	slamTrail, landedAt = nil, nil
	Juice.setMeteorSlam(false)
end
Juice.RefreshAirAction.Event:Connect(function()
	usedRocket = false
end)
Juice.SlideChanged.Event:Connect(function(on: boolean)
	if not on or active(player) ~= "AnchorLash" or player:GetAttribute("Ride") or slamTrail then return end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not hum or not root or not root:IsA("BasePart") then return end
	if hum:GetState() ~= HState.Freefall and hum:GetState() ~= HState.Jumping then return end
	local v = root.AssemblyLinearVelocity
	Juice.setMeteorSlam(true)
	slamTrail = Juice.windRibbon(root, 0)
	root.AssemblyLinearVelocity = Vector3.new(v.X, -78, v.Z)
	Sfx.cue("slide", 0.8)
end)
player.CharacterRemoving:Connect(clearSlam)

local shape: any = require(script.Parent:WaitForChild("BloomShape"))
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
	local target = start + dir * (if Juice.slideHeld then 0 else math.clamp(drift.Magnitude * t, 2, 14)) - Vector3.yAxis * (feet + 2.5)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { root.Parent :: Model }
	params.RespectCanCollide = true
	if workspace:Raycast(start, target - start, params) then
		Juice.CalloutFired:Fire("BLOOM POD   •   Throw over open air")
		return false
	end
	local flower = Instance.new("Model")
	flower.Name = "BloomStep"
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local source = assets and assets:FindFirstChild("L2_BloomPod")
	if source and (source:IsA("Model") or source:IsA("BasePart")) then
		local art = source:Clone() :: PVInstance
		art:PivotTo(CFrame.identity)
		art.Parent = flower
		for _, part in flower:GetDescendants() do
			if part:IsA("BasePart") then
				part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
			end
		end
	else
		for _, data in shape do
			local p = Instance.new("Part")
			p.Name, p.Color, p.CFrame, p.Size = data[1], Color3.fromHex(data[2]), data[3], data[4]
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType, mesh.Parent = Enum.MeshType.Sphere, p
			p.Parent = flower
		end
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
		flower:ScaleTo(0.25 + 0.75 * u)
		flower:PivotTo(CFrame.new(start:Lerp(target, u) + Vector3.yAxis * (4*u*(1-u))) * CFrame.Angles(0, u*math.pi, 0))
		local pos = root.Position
		local y = target.Y + feet
		if previous.Y >= y and pos.Y <= y and previous.Y > pos.Y then
			local crossing = previous:Lerp(pos, (previous.Y-y)/(previous.Y-pos.Y))
			if (crossing - target - Vector3.yAxis * feet).Magnitude <= 4.0 and not player:GetAttribute("Ride") then
				local speed = root.AssemblyLinearVelocity
				Juice.triggerBounce(Vector3.new(speed.X, 42, speed.Z), "Bloom")
				for i = 1, 10 do
					local angle = i * math.pi / 5
					local petal = Instance.new("Part")
					petal.Anchored, petal.CanCollide, petal.CanTouch, petal.CanQuery = true, false, false, false
					petal.Color = Color3.fromHex(if i % 2 == 0 then "6FD9AD" else "FFE4D6")
					petal.Size = Vector3.new(0.65, 0.15, 1.2)
					Instance.new("SpecialMesh", petal).MeshType = Enum.MeshType.Sphere
					petal.CFrame, petal.Parent = CFrame.new(target) * CFrame.Angles(0, angle, 0), workspace
					tween:Create(petal, TweenInfo.new(0.48), { CFrame = petal.CFrame * CFrame.new(0, i%3 + 1, -5)
						* CFrame.Angles(1.7, 0, 0), Transparency = 1 }):Play()
					debris:AddItem(petal, 0.5)
				end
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
local magnetHome: { [BasePart]: CFrame } = setmetatable({}, { __mode = "k" }) :: any
local magnetPulled: { [BasePart]: boolean } = {}
local function restoreMagnet(dt: number?, snapAll: boolean)
	for b in magnetPulled do
		local home = magnetHome[b]
		if not b.Parent or not home then
			magnetPulled[b] = nil
		elseif snapAll or not dt then
			b.CFrame = home
			magnetPulled[b] = nil
		else
			local alpha = math.clamp(dt * 12, 0, 1)
			local nextCf = b.CFrame:Lerp(home, alpha)
			if (nextCf.Position - home.Position).Magnitude < 0.05 then
				b.CFrame = home
				magnetPulled[b] = nil
			else
				b.CFrame = nextCf
			end
		end
	end
end
player.CharacterRemoving:Connect(function()
	restoreMagnet(nil, true)
end)
local lastJumpReq = 0
local ghostOff, wallsOff = false, {} :: { [Instance]: boolean }
UserInputService.JumpRequest:Connect(function()
	lastJumpReq = os.clock()
end)
local function rayFilter(char: Instance): RaycastParams
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	params.FilterDescendantsInstances = { char }
	return params
end

local function lash(root: BasePart, look: Vector3): boolean
	local pos = root.Position
	local params = rayFilter(root.Parent :: Model)
	local best, target = 38.01, nil :: Vector3?
	local function consider(point: Vector3, owner: Instance?)
		local d = point - pos
		if d.Magnitude < 2 or d.Magnitude >= best or d.Unit:Dot(look) < 0.48 then return end
		local hit = workspace:Raycast(pos, d, params)
		if hit and hit.Instance ~= owner and hit.Distance < d.Magnitude - 0.6 then return end
		best, target = d.Magnitude, point
	end
	for _, tag in { "GrapplePoint", "SlingRing", "RingGate", "PuffDrone", "BrambleHopper", "CatchPeg" } do
		for _, inst in CollectionService:GetTagged(tag) do
			if not inst:IsDescendantOf(workspace) then continue end
			local part = inst:FindFirstChild("Ring") or inst:FindFirstChild("Rung1") or inst
			if part:IsA("PVInstance") then consider(part:GetPivot().Position, part) end
		end
	end
	-- Probe toward the camera at several heights for the nearest reachable lip.
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude > 0.01 then
		for _, y in { -5, 0, 5, 10, 15 } do
			local hit = workspace:Raycast(pos + up * y, flat.Unit * 38, params)
			if hit and math.abs(hit.Normal.Y) < 0.3 then
				local part = hit.Instance
				if not part:IsA("BasePart") or part:IsA("Terrain") or part.Transparency >= 0.9 then continue end
				local cf, sz = part.CFrame, part.Size
				local halfY = (math.abs(cf.RightVector.Y) * sz.X + math.abs(cf.UpVector.Y) * sz.Y + math.abs(cf.LookVector.Y) * sz.Z) * 0.5
				local lip = Vector3.new(hit.Position.X, cf.Position.Y + halfY, hit.Position.Z)
				consider(lip + up * 2, part)
			end
		end
	end
	if not target then return false end
	clearSlam()
	local from, to = Instance.new("Attachment"), Instance.new("Attachment")
	from.Parent, to.Parent = root, workspace.Terrain
	to.WorldPosition = target
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1, beam.FaceCamera = from, to, true
	beam.Width0, beam.Width1, beam.LightEmission = 0.22, 0.11, 1
	beam.Color, beam.Parent = ColorSequence.new(Color3.fromHex("5BE7FF"), Color3.fromHex("D2FFFB")), from
	tween:Create(beam, TweenInfo.new(0.24), { Width0 = 0, Width1 = 0 }):Play()
	debris:AddItem(from, 0.26)
	debris:AddItem(to, 0.26)
	local v = (target - pos).Unit * 48 + up * 18
	root.AssemblyLinearVelocity = v
	Juice.BounceFired:Fire(v)
	Sfx.cue("grappleZip", 1.25)
	return true
end

local function modal(): boolean
	if UserInputService:GetFocusedTextBox() or game:GetService("GuiService").MenuIsOpen then return true end
	for _, button in player.PlayerGui:GetDescendants() do
		if button:IsA("GuiButton") and button.Modal then
			local item: Instance? = button
			while item and item ~= player.PlayerGui do
				if item:IsA("ScreenGui") and not item.Enabled then break end
				if item:IsA("GuiObject") and not item.Visible then break end
				item = item.Parent
			end
			if item == player.PlayerGui then return true end
		end
	end
	return false
end

local function shatter(wall: Instance)
	if wallsOff[wall] then return end
	wallsOff[wall] = true
	for _, d in wall:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide, d.LocalTransparencyModifier = false, 1
		end
	end
	Sfx.cue("tagHit")
	Juice.CalloutFired:Fire("SMASH!", Color3.fromHex("FF9469"))
end

-- Non-queryable enemy artwork uses swept segment distance, clipped by solid geometry.
local function flareTarget(a: Vector3, b: Vector3): Instance?
	local path = b - a
	local nearest, result = math.huge, nil :: Instance?
	for _, tag in { "FlareSwitch", "BrambleHopper", "PuffDrone" } do
		for _, inst in CollectionService:GetTagged(tag) do
			if not inst:IsA("Model") or not inst:IsDescendantOf(workspace) then continue end
			local d = inst:GetPivot().Position - a
			local t = math.clamp(d:Dot(path) / math.max(0.001, path:Dot(path)), 0, 1)
			if t < nearest and (d - path * t).Magnitude <= 2.65 then nearest, result = t, inst end
		end
	end
	return result
end

local orbs: { [BasePart]: any } = {}
local function clearShots()
	for orb in orbs do orb:Destroy() end
	table.clear(orbs)
end
player.CharacterRemoving:Connect(clearShots)
local function fire()
	if active(player) ~= "FlareCitrus" or shots <= 0 or os.clock() < fireAt or modal() then return end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not char or not root or not root:IsA("BasePart") then return end
	local cam = workspace.CurrentCamera
	if not cam then return end
	local aim = cam.CFrame.LookVector
	shots, fireAt = shots - 1, os.clock() + 0.35
	local orb = Instance.new("Part")
	orb.Name, orb.Shape, orb.Size = "FlareCitrus", Enum.PartType.Ball, Vector3.one * 1.12
	orb.Color, orb.Material = Color3.fromHex("FF6E40"), Enum.Material.Neon
	orb.Anchored, orb.CanCollide, orb.CanTouch, orb.CanQuery = true, false, false, false
	orb.Position, orb.Parent = root.Position + up * 0.8, workspace
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Parent = orb.Color, 8, 1.5, orb
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture, sparks.Rate = "rbxasset://textures/particles/sparkles_main.dds", 85
	sparks.Size, sparks.Lifetime, sparks.Speed = NumberSequence.new(0.65, 0), NumberRange.new(0.2), NumberRange.new(1)
	sparks.Color, sparks.LightEmission, sparks.Parent = ColorSequence.new(Color3.fromHex("FFDEAE"), orb.Color), 1, orb
	orbs[orb] = { velocity = aim * 76 + up * 6, params = rayFilter(char), ends = os.clock() + 2.5 }
	Sfx.cue("jump", 1.65)
end
local fireButton = Instance.new("TextButton")
fireButton.Name, fireButton.Text, fireButton.Font = "Fire", "FIRE", Enum.Font.FredokaOne
fireButton.TextColor3, fireButton.BackgroundColor3, fireButton.TextSize = UI.CREAM, Color3.fromHex("D95436"), 20
fireButton.Size, fireButton.Position = UDim2.fromOffset(68, 68), UDim2.new(1, -260, 1, -211)
fireButton.Visible, fireButton.Parent = false, gui
UI.corner(fireButton, 34)
fireButton.Activated:Connect(fire)
UserInputService.InputBegan:Connect(function(key, processed)
	if not processed and (key.KeyCode == Enum.KeyCode.F or key.KeyCode == Enum.KeyCode.ButtonR2
		or key.UserInputType == Enum.UserInputType.MouseButton1) then fire() end
end)

local function simulateShots(dt: number)
	for orb, state in orbs do
		local pos = orb.Position
		state.velocity -= up * 75 * dt
		local delta = state.velocity * dt
		local hit = workspace:Spherecast(pos, 0.52, delta, state.params)
		local stop = if hit and delta.Magnitude > 1e-4 then pos + delta.Unit * hit.Distance else pos + delta
		local target = flareTarget(pos, stop)
		local done = os.clock() >= state.ends
		if target then
			Juice.FlareHits:Fire(target)
			done = true
		elseif hit then
			local wall: Instance? = hit.Instance
			while wall and not wall:HasTag("BreakWall") do wall = wall.Parent end
			if wall then
				shatter(wall)
				done = true
			elseif hit.Normal.Y > 0.55 then
				state.velocity = Vector3.new(state.velocity.X, 19, state.velocity.Z)
				stop += hit.Normal * 0.08
			else
				done = true
			end
		end
		if done then
			orb:Destroy()
			orbs[orb] = nil
		else
			orb.Position = stop
		end
	end
end

Juice.AirAction.Event:Connect(function()
	local kind = active(player)
	if (kind ~= "RocketPop" and kind ~= "BloomPod" and kind ~= "AnchorLash") or usedRocket or player:GetAttribute("Ride") ~= nil then
		return
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (hum and root and root:IsA("BasePart")) or hum:GetState() ~= HState.Freefall then
		return
	end
	local cam = workspace.CurrentCamera
	local look = if cam then cam.CFrame.LookVector else root.CFrame.LookVector
	local f = Vector3.new(look.X, 0, look.Z)
	f = if f.Magnitude > 0.05 then f.Unit else root.CFrame.LookVector
	if kind == "AnchorLash" then
		usedRocket = lash(root, look)
		return
	end
	if kind == "BloomPod" then
		if toss(root, hum, f) then
			usedRocket = true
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
	clearSlam()
	clearShots()
	restoreMagnet(nil, true)
	if active(player) then
		remote:FireServer("drop")
	end
end)

local lastKind: string? = nil
local pendingStand: Instance? = nil
local pendingKind: any = nil
local pendingToken: any = nil
RunService.PreSimulation:Connect(function(dt: number)
	simulateShots(dt)
	for _, p in Players:GetPlayers() do
		updateLook(p)
	end
	local kind, def = active(player)
	local token = player:GetAttribute("PeelPopToken")
	if kind ~= lastKind or (kind and token ~= lastToken) then
		lastToken = token
		shots, fireAt = if kind == "FlareCitrus" then 4 else 0, 0
		if slamTrail then clearSlam() end
		if lastKind == "BananaMagnet" then
			(Config :: any).Golden.PickupRadius = savedGoldenRadius
			restoreMagnet(nil, true)
		end
		if kind == "BananaMagnet" then
			(Config :: any).Golden.PickupRadius = PP.MagnetRadius
		end
		if kind then
			usedRocket = false
			local callout = CALLOUTS[kind] or (def.powerup and CALLOUTS[def.powerup]) or (string.upper(def.name) .. "!")
			Juice.CalloutFired:Fire(callout, def.color)
		end
		if lastKind == "BigZippit" or lastKind == "FlareCitrus" then -- crates you smashed grow back once you are small again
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
	fireButton.Visible = kind == "FlareCitrus" and shots > 0 and UserInputService.PreferredInput == Enum.PreferredInput.Touch
	-- timer chip (hidden while world menu is open)
	if kind and def and not player:GetAttribute("WorldMenuOpen") then
		local left = (player:GetAttribute("PeelPopEndsAt") :: number) - workspace:GetServerTimeNow()
		chip.Visible = true
		local hint = if kind == "FlareCitrus"
			then ("FIREBALL x%d \u{2022} F / CLICK"):format(shots)
			else CHIP_HINTS[kind] or (def.powerup and CHIP_HINTS[def.powerup]) or string.upper(def.name)
		label.Text = ("%s  %.1fs"):format(hint, math.max(0, left))
		chip.Size = UDim2.fromOffset(math.max(220, #label.Text * 8 + 28), 46)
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
			if pendingStand == s then
				pendingStand, pendingKind, pendingToken = nil, nil, nil
			end
		end
		if not hiddenUntil[s] and (s:IsA("Model") or s:IsA("BasePart")) and ((s :: any):GetPivot().Position - root.Position).Magnitude < 5.5 then
			-- short hide until the server confirms (it checks reach on ITS copy of your position, which lags a fast run-up / a
			-- teleport); unconfirmed after 0.6 s, the fruit shows again and the next frame asks again
			hiddenUntil[s] = now + 0.6
			pendingStand, pendingKind, pendingToken = s, s:GetAttribute("Kind"), token
			showFruit(s, false)
			remote:FireServer("take", pendingKind)
		end
	end
	if pendingStand and kind ~= nil and kind == pendingKind and token ~= pendingToken then -- confirmed: the stand regrows after Respawn
		hiddenUntil[pendingStand] = now + (PP.Respawn or 8)
		Sfx.cue("mushroom", 1.8)
		pendingStand, pendingKind, pendingToken = nil, nil, nil
	end
	local grounded = hum.FloorMaterial ~= Enum.Material.Air and hum:GetState() ~= HState.Freefall
	if slamTrail then
		if grounded then landedAt = landedAt or now end
		if not player:GetAttribute("MeteorSlam") or player:GetAttribute("Ride") or root.AssemblyLinearVelocity.Y > 10
			or (landedAt and now - landedAt > 0.08) then clearSlam() end
	end
	if grounded and player:GetAttribute("Ride") == nil then
		if kind == "AnchorLash" or kind == "BloomPod" then usedRocket = false end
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
	elseif kind == "BananaMagnet" then -- pull uncollected bananas safely and restore original CFrame once released
		local inRange: { [BasePart]: boolean } = {}
		local maps = workspace:FindFirstChild("Maps")
		for _, m in (if maps then maps:GetChildren() else {}) do
			local folder = m:FindFirstChild("Bananas")
			for _, b in (if folder then folder:GetChildren() else {}) do
				if b:IsA("BasePart") and b.LocalTransparencyModifier < 0.99 then
					local d = root.Position - b.Position
					if d.Magnitude < PP.MagnetRadius and d.Magnitude > 1 then
						if not magnetHome[b] then
							magnetHome[b] = b.CFrame
						end
						magnetPulled[b] = true
						inRange[b] = true
						b.CFrame += d.Unit * math.min(d.Magnitude, 44 * dt)
					end
				end
			end
		end
		for b in magnetPulled do
			if not inRange[b] then
				local home = magnetHome[b]
				if not b.Parent or not home then
					magnetPulled[b] = nil
				else
					local nextCf = b.CFrame:Lerp(home, math.clamp(dt * 10, 0, 1))
					if (nextCf.Position - home.Position).Magnitude < 0.05 then
						b.CFrame = home
						magnetPulled[b] = nil
					else
						b.CFrame = nextCf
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
					shatter(w)
				end
			end
		end
	end
end)
