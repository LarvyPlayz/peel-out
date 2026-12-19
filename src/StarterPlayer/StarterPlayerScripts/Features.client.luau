--!strict
-- PEEL OUT Feature Library runtime (client). docs/art-revamp2/feature-library.md.
-- Every feature is a tagged Model (built by src/tools/maps/FeatureKit.luau): collidable parts are named "Body*", trigger
-- volumes "Zone*", everything else is a visual prop. One ModuleScript per feature in ./FeatureLib returns
--   { tags = { "Tag", ... }, attach = (model, tag, F) -> state?, step = (state, now, dt, F) -> () }
-- This loader watches the tags, steps every attached feature once per frame (PreSimulation, before physics) and gives the
-- modules one shared toolbox F: the local rider (root / floor), carry (moving floors move the rider with them), launch
-- (through Juice's existing bounce hooks: Movement re-syncs its air state), 3D sounds and puffs.
-- Per-player rule: everything here acts on THIS client's rider only, so crumbles / plates / gates are per player and a time
-- trial is never affected by other players. Moving / timed features read server time, so every client agrees.
-- Movement / MoveMath / Juice are not edited: Movement owns root velocity, so moving floors carry the rider by position
-- (root CFrame shifted by the floor's frame-to-frame motion), not through the Humanoid's floor velocity.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local FeatureMath = require(Shared:WaitForChild("FeatureMath"))
local Juice = require(script.Parent:WaitForChild("Juice"))

local player = Players.LocalPlayer
local STEP_RANGE = 400 -- features farther than this from the camera are not stepped (their state is a function of time)

local F: any = {
	C = (Config :: any).Features,
	Math = FeatureMath,
	root = nil :: BasePart?,
	hum = nil :: Humanoid?,
	floor = nil :: BasePart?, -- the part under the rider's feet this frame (nil in the air)
	jumped = false, -- true on the frame the rider jumped off a floor
	wasGrounded = false,
	fallVy = 0, -- most negative vertical speed over the last 0.2 s (landing speed for soft bounces)
	shared = {} :: { [string]: any }, -- cross-module state (plate -> gate)
}

local moveAction: InputAction? = nil
task.spawn(function()
	local pm = game:GetService("StarterPlayer"):WaitForChild("PlayerModule", 30)
	local ctx = pm and pm:WaitForChild("InputContexts", 10)
	local char = ctx and ctx:WaitForChild("CharacterContext", 10)
	moveAction = char and char:WaitForChild("MoveAction", 10) :: any
end)

function F.getWish(): Vector3
	if moveAction then
		local mv = moveAction:GetState() :: Vector2
		if mv.Magnitude < 0.01 then
			return Vector3.zero
		end
		local cam = workspace.CurrentCamera
		if not cam then
			return Vector3.zero
		end
		local look = cam.CFrame.LookVector
		local f = Vector3.new(look.X, 0, look.Z)
		if f.Magnitude < 0.01 then
			return Vector3.zero
		end
		f = f.Unit
		local w = Vector3.new(-f.Z, 0, f.X) * mv.X + f * mv.Y
		return if w.Magnitude > 0.01 then w.Unit * math.min(mv.Magnitude, 1) else Vector3.zero
	end
	local hum = F.hum
	if hum then
		local md = hum.MoveDirection
		return Vector3.new(md.X, 0, md.Z)
	end
	return Vector3.zero
end

function F.getMoveInput(): Vector2
	if moveAction then
		return moveAction:GetState() :: Vector2
	end
	local hum = F.hum
	local cam = workspace.CurrentCamera
	if hum and cam then
		local md = hum.MoveDirection
		local look = cam.CFrame.LookVector
		local f = Vector3.new(look.X, 0, look.Z)
		if f.Magnitude > 0.01 then
			f = f.Unit
			local r = Vector3.new(-f.Z, 0, f.X)
			return Vector2.new(md:Dot(r), md:Dot(f))
		end
	end
	return Vector2.zero
end

-- 11 shipped sounds only (docs/Memory/roblox-builtin-sounds.md)
local SND: { [string]: string } = {
	wind = "rbxasset://sounds/action_falling.ogg",
	step = "rbxasset://sounds/action_footsteps_plastic.mp3",
	getUp = "rbxasset://sounds/action_get_up.mp3",
	jump = "rbxasset://sounds/action_jump.mp3",
	land = "rbxasset://sounds/action_jump_land.mp3",
	swim = "rbxasset://sounds/action_swim.mp3",
	boom = "rbxasset://sounds/impact_explosion_03.mp3",
	splash = "rbxasset://sounds/impact_water.mp3",
	blip = "rbxasset://sounds/volume_slider.ogg",
}
function F.sound(key: string, pos: Vector3, pitch: number?, volume: number?)
	local a = Instance.new("Attachment")
	a.WorldPosition = pos
	a.Parent = workspace.Terrain
	local s = Instance.new("Sound")
	s.SoundId = SND[key] or SND.blip
	s.Volume = volume or 0.6
	s.PlaybackSpeed = pitch or 1
	s.RollOffMaxDistance = 160
	s.SoundGroup = SoundService:FindFirstChild("PeelSfx") :: SoundGroup?
	s.Parent = a
	s:Play()
	Debris:AddItem(a, 4)
end

-- one shared puff emitter
local puffPart = Instance.new("Part")
puffPart.Name = "FeaturePuff"
puffPart.Anchored, puffPart.CanCollide, puffPart.CanQuery, puffPart.CanTouch = true, false, false, false
puffPart.Transparency, puffPart.Size = 1, Vector3.one
puffPart.Parent = workspace
local puff = Instance.new("ParticleEmitter")
puff.Texture = "rbxasset://textures/particles/smoke_main.dds"
puff.Rate, puff.Lifetime = 0, NumberRange.new(0.35, 0.6)
puff.Speed, puff.SpreadAngle = NumberRange.new(6, 12), Vector2.new(180, 180)
puff.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 2.6) })
puff.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
puff.Parent = puffPart
function F.puff(pos: Vector3, color: Color3?, n: number?)
	puffPart.CFrame = CFrame.new(pos)
	puff.Color = ColorSequence.new(color or Color3.fromHex("FFF4E0"))
	puff:Emit(n or 10)
end

-- launch the rider (pads, cannons, geysers, gusts): the same hand-over the bounce pads use
function F.launch(vel: Vector3, padStyle: string?)
	local root, hum = F.root, F.hum
	if not (root and hum) then
		return
	end
	hum:ChangeState(Enum.HumanoidStateType.Freefall)
	root.AssemblyLinearVelocity = vel
	if padStyle then
		Juice.triggerBounce(vel, padStyle) -- pad sound + bounce juice + BounceFired
	else
		Juice.BounceFired:Fire(vel)
	end
end

-- rim-of-screen callout (the HUD's existing Juice.CalloutFired)
function F.callout(text: string, color: Color3?)
	Juice.CalloutFired:Fire(text, color or Color3.fromHex("2FB8A6"))
end

-- is world point p inside box part `zone` (its own axes)?
function F.inside(zone: BasePart, p: Vector3, pad: number?): boolean
	local q = zone.CFrame:PointToObjectSpace(p)
	local h = zone.Size / 2 + Vector3.one * (pad or 0)
	return math.abs(q.X) <= h.X and math.abs(q.Y) <= h.Y and math.abs(q.Z) <= h.Z
end

function F.standingOn(m: Instance): boolean
	local f = F.floor
	return f ~= nil and f:IsDescendantOf(m)
end

-- shift the rider by a world offset (conveyors, rollers, carries); the root keeps its rotation and velocity
function F.shift(d: Vector3)
	local root = F.root
	if root and d.Magnitude > 1e-5 then
		root.CFrame += d
	end
end

-- move a feature Model to `cf`; with carry, a rider standing on it moves with it (position only)
function F.move(m: Model, cf: CFrame, carry: boolean?)
	local old = m:GetPivot()
	m:PivotTo(cf)
	local root = F.root
	if carry and root and F.standingOn(m) then
		local p = root.Position
		F.shift(cf:PointToWorldSpace(old:PointToObjectSpace(p)) - p)
	end
end

-- set Body* parts' collision (crumbles, sinking pads)
function F.solid(m: Instance, on: boolean)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and string.sub(d.Name, 1, 4) == "Body" then
			d.CanCollide = on
		end
	end
end

-- fade every visible part of a model (0 = as built); remembers the built transparency
local built: { [BasePart]: number } = setmetatable({}, { __mode = "k" }) :: any
function F.fade(m: Instance, alpha: number)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			local b = built[d]
			if b == nil then
				b = d.Transparency
				built[d] = b
			end
			if b < 1 then
				d.LocalTransparencyModifier = alpha
			end
		end
	end
end

function F.zone(m: Instance): BasePart?
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and string.sub(d.Name, 1, 4) == "Zone" then
			return d
		end
	end
	return nil
end

---------------------------------------------------------------- module registry
-- Auto-discovers every ModuleScript in FeatureLib, including TrickShelf, PullStar, Pipe2D,
-- GravityFlip, HydroWater, and TutorialSign.
type Mod = { tags: { string }, attach: (Instance, string, any) -> any, step: (any, number, number, any) -> () }
type Entry = { mod: Mod, state: any, inst: Instance }
local entries: { Entry } = {}
local loadedModules: { [string]: boolean } = {}
local folder = script.Parent:WaitForChild("FeatureLib")
for _, ms in folder:GetChildren() do
	if ms:IsA("ModuleScript") then
		local ok, mod = pcall(require, ms)
		if not ok then
			warn("[Features] " .. ms.Name .. " failed to load: " .. tostring(mod))
			continue
		end
		loadedModules[ms.Name] = true
		for _, tag in (mod :: Mod).tags do
			local seen: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
			local function add(inst: Instance)
				if seen[inst] then
					return
				end
				seen[inst] = true
				local ok2, state = pcall((mod :: Mod).attach, inst, tag, F)
				if not ok2 then
					warn(("[Features] %s attach %s: %s"):format(ms.Name, inst:GetFullName(), tostring(state)))
				elseif state ~= nil then
					table.insert(entries, { mod = mod :: Mod, state = state, inst = inst })
				end
			end
			CollectionService:GetInstanceAddedSignal(tag):Connect(function(inst)
				task.defer(add, inst) -- after its children replicated
			end)
			for _, inst in CollectionService:GetTagged(tag) do
				task.defer(add, inst)
			end
		end
	end
end

---------------------------------------------------------------- frame
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
local vyLog: { { t: number, vy: number } } = {}

RunService.PreSimulation:Connect(function(dt: number)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	F.root, F.hum, F.floor = root, hum, nil
	local now = workspace:GetServerTimeNow()
	if root and hum and char then
		rayParams.FilterDescendantsInstances = { char }
		local st = hum:GetState()
		if st ~= Enum.HumanoidStateType.Jumping and st ~= Enum.HumanoidStateType.Physics then
			local hit = workspace:Raycast(root.Position, Vector3.new(0, -(hum.HipHeight + root.Size.Y / 2 + 0.6), 0), rayParams)
			if hit and hit.Instance:IsA("BasePart") then
				F.floor = hit.Instance
			end
		end
		local c = os.clock()
		table.insert(vyLog, { t = c, vy = root.AssemblyLinearVelocity.Y })
		while #vyLog > 0 and c - vyLog[1].t > 0.2 do
			table.remove(vyLog, 1)
		end
		local m = 0
		for _, e in vyLog do
			m = math.min(m, e.vy)
		end
		F.fallVy = m
		-- a jump this frame: left the floor going up fast (Movement's jump is 24.43 up; pads / launches are separate events)
		local vy = root.AssemblyLinearVelocity.Y
		F.jumped = F.wasGrounded == true and F.floor == nil and vy > 15
		F.wasGrounded = F.floor ~= nil
	end
	local cam = workspace.CurrentCamera
	local eye = if cam then cam.CFrame.Position else Vector3.zero
	if player:GetAttribute("WorldMenuOpen") then return end -- you are on the map: the world waits, ride, breath, boss and all
	local scene = player:GetAttribute("Cutscene") ~= nil -- the camera is elsewhere and the body is held: only those who are in the film (state.film) move
	local i = 1
	while i <= #entries do
		local e = entries[i]
		if not e.inst.Parent then -- map rebuilt: drop it (the new copy attaches itself)
			entries[i] = entries[#entries]
			table.remove(entries)
			continue
		end
		local pv = e.inst :: any
		if scene and not e.state.film then
			i += 1
			continue
		end
		if e.state.keepAlive == true or (pv:GetPivot().Position - eye).Magnitude < STEP_RANGE then
			local ok, err = pcall(e.mod.step :: any, e.state, now, dt, F)
			if not ok then
				warn("[Features] step " .. e.inst:GetFullName() .. ": " .. tostring(err))
				entries[i] = entries[#entries]
				table.remove(entries)
				continue
			end
		end
		i += 1
	end
end)
