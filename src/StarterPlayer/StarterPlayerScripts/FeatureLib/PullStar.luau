--!strict
-- Pull-Star magnetic tether & chaining (tag "PullStar").
-- Supports instant star-to-star chaining, pentatonic chimes, device-aware auto-aim reticle,
-- dedicated Touch PULL button, and forgiving PullStarHazard zip-back honoring ReturnPos.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local RideBody = require(script.Parent.Parent:WaitForChild("RideBody"))
local Juice = require(script.Parent.Parent:WaitForChild("Juice"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local CFG = Config.PullStar

type StarState = {
	inst: Instance,
	core: BasePart,
	radius: number,
	speed: number,
	exitBoost: number,
	chainId: string?,
	index: number,
	returnPos: Vector3,
	keepAlive: boolean,
}

local stars: { [Instance]: StarState } = {}
local currentTarget: StarState? = nil
local lastSafePos: Vector3? = nil
local resetGen = 0

-- Active ride state shared across all stars so chaining never drops RideBody.
type ActiveRide = {
	body: RideBody.Body,
	star: StarState,
	chainStep: number,
	dir: Vector3,
	lastPos: Vector3,
	arrivedAt: number?,
	beam: Beam,
	attPlayer: Attachment,
	attStar: Attachment,
	gen: number,
	ownerState: StarState,
}
local active: ActiveRide? = nil
local latchQueuedAt = -math.huge
local hazardHooked: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local hazardCooldown = 0

-- Auto-aim reticle BillboardGui (reused across whichever star is targeted).
local reticleGui = Instance.new("BillboardGui")
reticleGui.Name = "PeelPullStarReticle"
reticleGui.Size = UDim2.fromOffset(88, 88)
reticleGui.AlwaysOnTop = true
reticleGui.LightInfluence = 0
reticleGui.Enabled = false
reticleGui.ResetOnSpawn = false
reticleGui.Parent = playerGui

local reticleRing = Instance.new("Frame")
reticleRing.AnchorPoint = Vector2.new(0.5, 0.5)
reticleRing.Position = UDim2.fromScale(0.5, 0.5)
reticleRing.Size = UDim2.fromScale(0.72, 0.72)
reticleRing.BackgroundTransparency = 1
reticleRing.Rotation = 45
reticleRing.Parent = reticleGui

local reticleStroke = Instance.new("UIStroke")
reticleStroke.Color = Color3.fromHex("5BE7FF")
reticleStroke.Thickness = 3.5
reticleStroke.Parent = reticleRing

local innerRing = Instance.new("Frame")
innerRing.AnchorPoint = Vector2.new(0.5, 0.5)
innerRing.Position = UDim2.fromScale(0.5, 0.5)
innerRing.Size = UDim2.fromScale(0.48, 0.48)
innerRing.BackgroundTransparency = 1
innerRing.Parent = reticleGui

local innerStroke = Instance.new("UIStroke")
innerStroke.Color = Color3.fromHex("FFE896")
innerStroke.Thickness = 2.5
innerStroke.Parent = innerRing

local innerCorner = Instance.new("UICorner")
innerCorner.CornerRadius = UDim.new(0.5, 0)
innerCorner.Parent = innerRing

local hintLabel = Instance.new("TextLabel")
hintLabel.AnchorPoint = Vector2.new(0.5, 0)
hintLabel.Position = UDim2.new(0.5, 0, 1, -2)
hintLabel.Size = UDim2.fromOffset(78, 22)
hintLabel.BackgroundColor3 = Color3.fromHex("1B1E28")
hintLabel.BackgroundTransparency = 0.14
hintLabel.TextColor3 = Color3.fromHex("FAF5E8")
hintLabel.Font = Enum.Font.FredokaOne
hintLabel.TextSize = 13
hintLabel.Text = "[E] PULL"
hintLabel.Parent = reticleGui

local hintCorner = Instance.new("UICorner")
hintCorner.CornerRadius = UDim.new(0.5, 0)
hintCorner.Parent = hintLabel

local hintStroke = Instance.new("UIStroke")
hintStroke.Color = Color3.fromHex("5BE7FF")
hintStroke.Thickness = 1.5
hintStroke.Parent = hintLabel

-- Dedicated Touch PULL button shown only on touch devices when a target star is in view.
local touchGui = Instance.new("ScreenGui")
touchGui.Name = "PeelPullStarTouch"
touchGui.ResetOnSpawn = false
touchGui.IgnoreGuiInset = true
touchGui.DisplayOrder = 18
touchGui.Enabled = false
touchGui.Parent = playerGui

local pullBtn = Instance.new("TextButton")
pullBtn.Name = "PullButton"
pullBtn.AnchorPoint = Vector2.new(1, 1)
pullBtn.Position = UDim2.new(1, -28, 1, -148)
pullBtn.Size = UDim2.fromOffset(84, 84)
pullBtn.BackgroundColor3 = Color3.fromHex("1B1E28")
pullBtn.BackgroundTransparency = 0.16
pullBtn.TextColor3 = Color3.fromHex("FAF5E8")
pullBtn.Font = Enum.Font.FredokaOne
pullBtn.TextSize = 18
pullBtn.Text = "PULL"
pullBtn.AutoButtonColor = true
pullBtn.Parent = touchGui

local pullBtnCorner = Instance.new("UICorner")
pullBtnCorner.CornerRadius = UDim.new(0.5, 0)
pullBtnCorner.Parent = pullBtn

local pullBtnStroke = Instance.new("UIStroke")
pullBtnStroke.Color = Color3.fromHex("5BE7FF")
pullBtnStroke.Thickness = 3
pullBtnStroke.Parent = pullBtn

local function refreshPromptGlyph()
	local pref = UserInputService.PreferredInput
	if pref == Enum.PreferredInput.Touch then
		hintLabel.Text = "TAP PULL"
	elseif pref == Enum.PreferredInput.Gamepad then
		hintLabel.Text = "[X] PULL"
	else
		hintLabel.Text = "[E] PULL"
	end
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refreshPromptGlyph)
refreshPromptGlyph()

local function queueLatch()
	if UserInputService:GetFocusedTextBox() then
		return
	end
	latchQueuedAt = os.clock()
end

pullBtn.Activated:Connect(queueLatch)

UserInputService.InputBegan:Connect(function(input: InputObject, gpe: boolean)
	if gpe then
		return
	end
	-- Strict bindings: E / Q / ButtonX (no MouseButton1 or airborne Space hijack).
	if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.ButtonX then
		queueLatch()
	end
end)

local function stopActive(fling: Vector3?)
	local r = active
	if not r then
		return
	end
	active = nil
	r.ownerState.keepAlive = false
	r.beam:Destroy()
	r.attPlayer:Destroy()
	r.attStar:Destroy()
	RideBody.stop(r.body, fling)
	if not currentTarget then
		player:SetAttribute("PullStarTarget", nil)
	end
end

Juice.ResetFired.Event:Connect(function()
	resetGen += 1
	lastSafePos = nil
	if active then
		stopActive(nil)
	end
	currentTarget = nil
	reticleGui.Enabled = false
	touchGui.Enabled = false
	player:SetAttribute("PullStarTarget", nil)
end)

local function resolveCore(inst: Instance): BasePart?
	if inst:IsA("BasePart") then
		return inst
	end
	if inst:IsA("Model") then
		local core = inst:FindFirstChild("Core", true)
		if core and core:IsA("BasePart") then
			return core
		end
		if inst.PrimaryPart then
			return inst.PrimaryPart
		end
		return inst:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local function readNum(a: Instance, b: Instance, name: string, fallback: number): number
	local v = a:GetAttribute(name)
	if typeof(v) == "number" then
		return v
	end
	v = b:GetAttribute(name)
	if typeof(v) == "number" then
		return v
	end
	return fallback
end

local function readStr(a: Instance, b: Instance, name: string): string?
	local v = a:GetAttribute(name)
	if typeof(v) == "string" and v ~= "" then
		return v
	end
	v = b:GetAttribute(name)
	if typeof(v) == "string" and v ~= "" then
		return v
	end
	return nil
end

local function readVec(a: Instance, b: Instance, name: string): Vector3?
	local v = a:GetAttribute(name)
	if typeof(v) == "Vector3" then
		return v
	end
	v = b:GetAttribute(name)
	if typeof(v) == "Vector3" then
		return v
	end
	return nil
end

local function segDist(a: Vector3, b: Vector3, p: Vector3): number
	local ab = b - a
	local len2 = ab:Dot(ab)
	local t = if len2 > 1e-6 then math.clamp((p - a):Dot(ab) / len2, 0, 1) else 0
	return (a + ab * t - p).Magnitude
end

local function isClear(origin: Vector3, core: BasePart, inst: Instance): boolean
	local char = player.Character
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	if char then
		params.FilterDescendantsInstances = { char }
	end
	local offset = core.Position - origin
	if offset.Magnitude < 0.25 then
		return true
	end
	local hit = workspace:Raycast(origin, offset, params)
	if not hit then
		return true
	end
	return hit.Instance == core or hit.Instance:IsDescendantOf(inst) or hit.Instance:IsDescendantOf(core)
end

local function pickTarget(root: BasePart): StarState?
	local cam = workspace.CurrentCamera
	local camCF = if cam then cam.CFrame else root.CFrame
	local best: StarState? = nil
	local bestScore = -math.huge
	for inst, s in stars do
		if not inst.Parent or not s.core.Parent then
			stars[inst] = nil
			continue
		end
		local offset = s.core.Position - root.Position
		local dist = offset.Magnitude
		if dist <= s.radius and dist >= 3.2 then
			local look = camCF.LookVector:Dot((s.core.Position - camCF.Position).Unit)
			if look >= 0.35 and isClear(root.Position, s.core, inst) then
				local score = look * 1.8 - (dist / s.radius) + (if currentTarget == s then 0.1 else 0)
				if score > bestScore then
					best, bestScore = s, score
				end
			end
		end
	end
	return best
end

local function findNextChainStar(s: StarState): StarState?
	if not s.chainId then
		return nil
	end
	local best: StarState? = nil
	for inst, other in stars do
		if inst.Parent and other ~= s and other.chainId == s.chainId and other.index == s.index + 1 then
			best = other
			break
		end
	end
	return best
end

local function startPull(s: StarState, hum: Humanoid, root: BasePart, F: any)
	local toStar = s.core.Position - root.Position
	local dir = if toStar.Magnitude > 0.1 then toStar.Unit else Vector3.new(0, 0, -1)
	RideBody.release() -- off a planet
	local body = RideBody.start(hum, root, "PullStar", dir)
	body.maxStepDist = 140

	local attPlayer = Instance.new("Attachment")
	attPlayer.Name = "PeelPullAtt0"
	attPlayer.Parent = root

	local attStar = Instance.new("Attachment")
	attStar.Name = "PeelPullAtt1"
	attStar.Parent = s.core

	local beam = Instance.new("Beam")
	beam.Name = "PeelPullBeam"
	beam.Attachment0 = attPlayer
	beam.Attachment1 = attStar
	beam.Width0 = 0.55
	beam.Width1 = 0.25
	beam.Color = ColorSequence.new(Color3.fromHex("5BE7FF"), Color3.fromHex("FFE896"))
	beam.Transparency = NumberSequence.new(0.15, 0.35)
	beam.LightEmission = 0.9
	beam.FaceCamera = true
	beam.Parent = root

	s.keepAlive = true
	-- Do NOT overwrite lastSafePos until the star is actually reached!
	active = {
		body = body,
		star = s,
		chainStep = 1,
		dir = dir,
		lastPos = root.Position,
		arrivedAt = nil,
		beam = beam,
		attPlayer = attPlayer,
		attStar = attStar,
		gen = resetGen,
		ownerState = s,
	}
	player:SetAttribute("PullStarTarget", true)
	Juice.playMusicalStep(1)
	Juice.bump(0.16)
	F.puff(s.core.Position, Color3.fromHex("5BE7FF"), 12)
end

local function switchStar(r: ActiveRide, nextStar: StarState, F: any)
	local root = r.body.root
	local toNext = nextStar.core.Position - root.Position
	local dir = if toNext.Magnitude > 0.1 then toNext.Unit else r.dir
	r.star = nextStar
	r.dir = dir
	r.lastPos = root.Position
	r.arrivedAt = nil
	r.chainStep += 1
	r.attStar.Parent = nextStar.core
	-- Do NOT overwrite lastSafePos until nextStar is actually reached!
	Juice.playMusicalStep(r.chainStep)
	Juice.bump(0.18)
	Juice.addMove("pullstar")
	F.puff(nextStar.core.Position, Color3.fromHex("FFE896"), 14)
end

-- Forgiving PullStarHazard: honor hazard ReturnPos attribute first, then last reached star's ReturnPos.
local function hookHazardPart(part: BasePart, ownerInst: Instance)
	if hazardHooked[part] then
		return
	end
	hazardHooked[part] = true
	part.Touched:Connect(function(hit: BasePart)
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not (char and root and root:IsA("BasePart") and hum and hum.Health > 0) then
			return
		end
		if not hit:IsDescendantOf(char) then
			return
		end
		local now = os.clock()
		if now < hazardCooldown then
			return
		end
		local dest = readVec(part, ownerInst, "ReturnPos") or lastSafePos
		if not dest then
			return
		end
		hazardCooldown = now + 0.55
		if active then
			stopActive(nil)
		end
		root.CFrame = CFrame.new(dest + Vector3.new(0, 3.2, 0)) * root.CFrame.Rotation
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		hum:ChangeState(Enum.HumanoidStateType.Freefall)
		Juice.bump(0.24)
		Juice.BurstFired:Fire("rebound", dest + Vector3.new(0, 2, 0))
	end)
end

local function hookHazard(inst: Instance)
	if inst:IsA("BasePart") then
		hookHazardPart(inst, inst)
	elseif inst:IsA("Model") then
		for _, d in inst:GetDescendants() do
			if d:IsA("BasePart") then
				hookHazardPart(d, inst)
			end
		end
	end
end
CollectionService:GetInstanceAddedSignal("PullStarHazard"):Connect(hookHazard)
for _, h in CollectionService:GetTagged("PullStarHazard") do
	hookHazard(h)
end

-- Smooth reticle spin + pulse + touch button visibility on RenderStepped.
RunService.RenderStepped:Connect(function(_dt: number)
	local target = currentTarget
	local show = target ~= nil and target.core.Parent ~= nil and active == nil
	if show and target then
		local t = os.clock()
		reticleGui.Adornee = target.core
		reticleGui.Enabled = true
		reticleRing.Rotation = 45 + t * 90
		local s = 0.68 + math.sin(t * 7) * 0.08
		reticleRing.Size = UDim2.fromScale(s, s)
		touchGui.Enabled = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	else
		reticleGui.Enabled = false
		touchGui.Enabled = false
	end
end)

local lastSteppedFrame = -1
local frameTick = 0
RunService.PreSimulation:Connect(function()
	frameTick += 1
end)

return {
	tags = { "PullStar" },
	attach = function(inst: Instance, _tag: string, _F: any): any
		local core = resolveCore(inst)
		if not core then
			warn("[PullStar] missing Core part: " .. inst:GetFullName())
			return nil
		end
		local s: StarState = {
			inst = inst,
			core = core,
			radius = readNum(inst, core, "AttractorRadius", CFG.Radius),
			speed = readNum(inst, core, "PullSpeed", CFG.Speed),
			exitBoost = readNum(inst, core, "ExitBoost", CFG.ExitBoost),
			chainId = readStr(inst, core, "ChainId"),
			index = math.floor(readNum(inst, core, "Index", 0)),
			returnPos = readVec(inst, core, "ReturnPos") or core.Position,
			keepAlive = false,
		}
		stars[inst] = s
		return s
	end,
	step = function(_s: StarState, _now: number, dt: number, F: any)
		-- Step target selection and active ride at most once per PreSimulation frame.
		if lastSteppedFrame == frameTick then
			return
		end
		lastSteppedFrame = frameTick

		local hum, root = RideBody.live()
		if not (hum and root) then
			if active then
				stopActive(nil)
			end
			currentTarget = nil
			player:SetAttribute("PullStarTarget", nil)
			return
		end

		local now = os.clock()
		local r = active
		if r then
			if r.gen ~= resetGen or RideBody.lost(r.body) or not r.star.core:IsDescendantOf(workspace) then
				stopActive(nil)
				return
			end
			local starPos = r.star.core.Position
			local toStar = starPos - root.Position
			local dist = toStar.Magnitude
			local swept = segDist(r.lastPos, root.Position, starPos)
			r.lastPos = root.Position

			local desiredDir = if dist > 0.1 then toStar.Unit else r.dir
			r.dir = r.dir:Lerp(desiredDir, math.clamp(dt * 12, 0, 1)).Unit
			local vel = r.dir * r.star.speed
			local lookCF = CFrame.lookAlong(Vector3.zero, r.dir)
			RideBody.driveCF(r.body, vel, lookCF, dt, r.star.speed)

			-- Advance only when squarely through the star (<= 2.4 studs, swept to prevent tunneling).
			if dist <= 2.4 or swept <= 2.4 then
				if not r.arrivedAt then
					r.arrivedAt = now
					lastSafePos = r.star.returnPos
					F.puff(starPos, Color3.fromHex("5BE7FF"), 14)
				end
				local nextStar = findNextChainStar(r.star)
				if nextStar then
					switchStar(r, nextStar, F)
					return
				end
				-- Check manual chain grab during ChainWindow.
				local manualTarget = pickTarget(root)
				if manualTarget and manualTarget ~= r.star and (now - latchQueuedAt <= CFG.ChainWindow) then
					latchQueuedAt = -math.huge
					switchStar(r, manualTarget, F)
					return
				end
				if now - (r.arrivedAt :: number) >= 0.04 then
					local exitDir = (r.dir + Vector3.new(0, 0.28, 0)).Unit
					local exitVel = exitDir * (r.star.speed * r.star.exitBoost * 0.85)
					stopActive(exitVel)
					F.sound("jump", root.Position, 1.35, 0.6)
					return
				end
			end
			return
		end

		-- Idle: find nearest clear star in range.
		if not RideBody.open() then
			currentTarget = nil
			player:SetAttribute("PullStarTarget", nil)
			return
		end

		local target = pickTarget(root)
		currentTarget = target
		player:SetAttribute("PullStarTarget", if target then true else nil)

		if target and now - latchQueuedAt <= 0.18 then
			latchQueuedAt = -math.huge
			startPull(target, hum, root, F)
		end
	end,
}
