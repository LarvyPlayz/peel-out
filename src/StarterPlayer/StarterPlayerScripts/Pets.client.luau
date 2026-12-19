--!strict
-- Pets (client): every player's equipped pets as local critters that follow their owner, plus the egg hatch reveal.
-- Reads Player attribute "EquippedPets" (JSON array of kind ids, set by ShopService) for every player.
-- Speed is sacred: the local player's pets hide during a timed run and hatch reveals wait until it ends.
-- What an enemy drops (tag "LootDrop", made on this machine) gets fetched: your first pet flies to it, further the rarer it is, and the
-- Banana Magnet charm just calls it. Both only write whose it is on the part (attribute FetchedBy = your UserId); whoever dropped it brings it.
local CollectionService = game:GetService("CollectionService")
-- Perf: one PreRender loop + one BulkMoveTo for all pets; hidden past HIDE_DIST, 15 Hz past SLOW_DIST.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local PetLook = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PetLook") :: ModuleScript)
local Charms = require(ReplicatedStorage.Shared:WaitForChild("Charms") :: ModuleScript) :: any
local REACH: { [string]: number } = (require(ReplicatedStorage.Shared:WaitForChild("Config") :: ModuleScript) :: any).PetReach
local Sfx = require(script.Parent:WaitForChild("Sfx") :: ModuleScript)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local MAX_PETS = 5
local HIDE_DIST = 150 -- studs from the camera
local SLOW_DIST = 60
local SLOW_STEP = 1 / 15
local SNAP_DIST = 60 -- teleports snap instead of flying across the map
local MAX_LAG = 10 -- parkour is fast: pets never trail further than this
local HEIGHT = 0.6 -- above the owner's root
local K, DAMP = 55, 12 -- spring, a little under critical (2*sqrt(K) = 14.8) for a soft settle
local IDLE_HOP_AFTER = 1.2 -- seconds standing still
local FETCH_SPEED = 70 -- studs/s: quicker than you, or it is no help

type Pet = {
	model: Model,
	parts: { BasePart },
	offsets: { CFrame },
	shimmer: BasePart?,
	pos: Vector3,
	vel: Vector3,
	yaw: number,
	phase: number,
	acc: number,
	shown: boolean,
	fresh: boolean,
	away: boolean, -- out fetching, or still on its way back
}
type Owner = { player: Player, key: string, pets: { Pet }, still: number, conn: RBXScriptConnection? }

local folder = Instance.new("Folder")
folder.Name = "ClientPets"
folder.Parent = workspace

local owners: { [Player]: Owner } = {}
local runLive = false

local function clearPets(o: Owner)
	for _, pet in o.pets do
		pet.model:Destroy()
	end
	table.clear(o.pets)
end

local function rebuild(o: Owner)
	local raw = o.player:GetAttribute("EquippedPets")
	local key = if typeof(raw) == "string" then raw else ""
	if key == o.key then
		return
	end
	o.key = key
	clearPets(o)
	for i, kind in PetLook.parseEquipped(raw, MAX_PETS) do
		local model = PetLook.build(kind)
		local parts: { BasePart }, offsets: { CFrame } = {}, {}
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				table.insert(parts, d)
				table.insert(offsets, d.CFrame) -- Body sits at the origin, so this is the offset from Body
			end
		end
		local collar = model:FindFirstChild("Collar") :: BasePart?
		table.insert(o.pets, {
			model = model,
			parts = parts,
			offsets = offsets,
			shimmer = if collar and collar:GetAttribute("Shimmer") then collar else nil,
			pos = Vector3.zero,
			vel = Vector3.zero,
			yaw = 0,
			phase = i * 1.7,
			acc = 0,
			shown = false,
			fresh = true,
			away = false,
		})
	end
end

local function track(p: Player)
	local o: Owner = { player = p, key = "", pets = {}, still = 0 }
	owners[p] = o
	o.conn = p:GetAttributeChangedSignal("EquippedPets"):Connect(function()
		rebuild(o)
	end)
	rebuild(o)
end
Players.PlayerAdded:Connect(track)
for _, p in Players:GetPlayers() do
	track(p)
end
Players.PlayerRemoving:Connect(function(p)
	local o = owners[p]
	if o then
		if o.conn then
			o.conn:Disconnect()
		end
		clearPets(o)
		owners[p] = nil
	end
end)

local function lerpAngle(a: number, b: number, alpha: number): number
	return a + ((b - a + math.pi) % (2 * math.pi) - math.pi) * alpha
end

-- the nearest thing lying about that nobody has called yet
local function nearestDrop(from: Vector3, reach: number): BasePart?
	local best: BasePart? = nil
	for _, d in CollectionService:GetTagged("LootDrop") do
		if d:IsA("BasePart") and d:IsDescendantOf(workspace) and not d:GetAttribute("FetchedBy") and (d.Position - from).Magnitude < reach then
			best, reach = d, (d.Position - from).Magnitude
		end
	end
	return best
end
local fetching: BasePart? = nil

local moveParts: { BasePart } = {}
local moveCFs: { CFrame } = {}

RunService.PreRender:Connect(function(dt: number)
	local cam = workspace.CurrentCamera
	local camPos = if cam then cam.CFrame.Position else Vector3.zero
	local t = os.clock()
	local reduced = player:GetAttribute("SetReducedMotion") == true
	table.clear(moveParts)
	table.clear(moveCFs)
	if Charms.has("Magnet") then
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local drop = root and nearestDrop(root.Position, Charms.num("Magnet"))
		if drop then
			drop:SetAttribute("FetchedBy", player.UserId)
		end
	end
	for _, o in owners do
		local n = #o.pets
		if n == 0 then
			continue
		end
		local char = o.player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local dist = if root then (root.Position - camPos).Magnitude else math.huge
		local hide = root == nil or dist > HIDE_DIST or (o.player == player and runLive)
		local far = dist > SLOW_DIST
		if root then
			local v = root.AssemblyLinearVelocity
			o.still = if Vector3.new(v.X, 0, v.Z).Magnitude < 0.5 then o.still + dt else 0
		end
		for i, pet in o.pets do
			if pet.shown == hide then
				pet.shown = not hide
				pet.model.Parent = if hide then nil else folder
				pet.fresh = true
			end
			if hide or not root then
				continue
			end
			pet.acc += dt
			if far and pet.acc < SLOW_STEP and not pet.fresh then
				continue
			end
			local step = math.min(pet.acc, 0.1)
			pet.acc = 0
			local look = root.CFrame.LookVector
			local ownerYaw = math.atan2(-look.X, -look.Z)
			local target = root.Position
				+ CFrame.Angles(0, ownerYaw, 0):VectorToWorldSpace(PetLook.slot(i, n))
				+ Vector3.new(0, HEIGHT, 0)
			local drop: BasePart? = nil
			if i == 1 and o.player == player then
				if player:GetAttribute("PerksOn") ~= true then
					fetching = nil
				elseif not fetching or not fetching:IsDescendantOf(workspace) or fetching:GetAttribute("FetchedBy") or (fetching.Position - root.Position).Magnitude > SNAP_DIST then
					fetching = nearestDrop(root.Position, REACH[pet.model:GetAttribute("Rarity") :: string] or 0)
				end
				drop = fetching
			end
			if drop and not pet.fresh then
				local d = drop.Position - pet.pos
				pet.away = true
				pet.vel = if d.Magnitude > 0.1 then d.Unit * FETCH_SPEED else Vector3.zero
				if d.Magnitude <= FETCH_SPEED * step + 1 then
					pet.pos = drop.Position
					drop:SetAttribute("FetchedBy", player.UserId)
					fetching = nil
					Sfx.cue("mini", 1.4, 0.6)
				else
					pet.pos += pet.vel * step
				end
			elseif pet.fresh or (target - pet.pos).Magnitude > SNAP_DIST then
				pet.away = false
				pet.pos, pet.vel, pet.yaw, pet.fresh = target, Vector3.zero, ownerYaw, false
			else
				pet.vel += ((target - pet.pos) * K - pet.vel * DAMP) * step
				pet.pos += pet.vel * step
				local off = pet.pos - target
				if off.Magnitude < MAX_LAG * 0.7 then
					pet.away = false
				elseif off.Magnitude > MAX_LAG and not pet.away then
					pet.pos = target + off.Unit * MAX_LAG
				end
			end
			local flat = Vector3.new(pet.vel.X, 0, pet.vel.Z)
			local speed = flat.Magnitude
			pet.yaw = lerpAngle(pet.yaw, if speed > 2 then math.atan2(-flat.X, -flat.Z) else ownerYaw, 1 - math.exp(-8 * step))
			local lift, tilt = 0, 0
			if not reduced then
				tilt = -math.min(speed * 0.02, 0.35) -- nose dips into the direction of travel
				lift = if o.still > IDLE_HOP_AFTER
					then math.max(0, math.sin(t * 4 + pet.phase)) * 0.5 -- idle hop
					else math.sin(t * 2.2 + pet.phase) * 0.15 -- firefly bob
			end
			local cf = CFrame.new(pet.pos.X, pet.pos.Y + lift, pet.pos.Z) * CFrame.Angles(0, pet.yaw, 0) * CFrame.Angles(tilt, 0, 0)
			for j, p in pet.parts do
				table.insert(moveParts, p)
				table.insert(moveCFs, cf * pet.offsets[j])
			end
			local shimmer = pet.shimmer
			if shimmer then
				local c = PetLook.shimmer(t)
				shimmer.Color = c
				local light = shimmer:FindFirstChildOfClass("PointLight")
				if light then
					light.Color = c
				end
			end
		end
	end
	if #moveParts > 0 then
		workspace:BulkMoveTo(moveParts, moveCFs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)

---------------------------------------------------------------------------------------------------------------
-- Hatch reveal: egg wobble -> crack -> pet spinning in a ViewportFrame, name + rarity + bonus. <= 3 s, skippable.
---------------------------------------------------------------------------------------------------------------
local UI = require(script.Parent:WaitForChild("UIStyle") :: ModuleScript)
local CREAM = UI.CREAM
local PLUM = UI.PLUM
local GOLD = UI.GOLD -- banana amounts only
local FONT = UI.FONT
local WOBBLE, CRACK, TOTAL = 0.85, 1.1, 3.0
-- stylua: ignore
local EGG_COLORS: { [string]: { Color3 } } = {
	egg_sky = { Color3.fromHex("EAF6FF"), Color3.fromHex("5BE7FF") },
	egg_crystal = { Color3.fromHex("EDE6F8"), Color3.fromHex("C9B8E8") },
	egg_galaxy = { Color3.fromHex("3A3266"), Color3.fromHex("FF7AC8") },
}

local gui = Instance.new("ScreenGui")
gui.Name = "Hatch"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 50
gui.ZIndexBehavior = Enum.ZIndexBehavior.Global -- card shadow draws under the card, over the dim
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local skip = Instance.new("TextButton") -- whole screen: tap / click / ButtonA (selected) skips
skip.Name = "Skip"
skip.Size = UDim2.fromScale(1, 1)
skip.BackgroundColor3 = PLUM
skip.BackgroundTransparency = 0.45
skip.AutoButtonColor = false
skip.Text = ""
skip.Selectable = true
skip.ZIndex = 0
skip.Parent = gui

local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(300, 380)
panel.Parent = skip
UI.surface(panel, 20)
-- short phones: shrink the whole card to fit the screen height (the bottom line clipped at 338 px)
local fit = Instance.new("UIScale")
fit.Parent = panel
local function refit()
	local s = gui.AbsoluteSize
	fit.Scale = math.clamp(math.min((s.Y - 24) / 380, (s.X - 24) / 300), 0.5, 1)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)
refit()

local vp = Instance.new("ViewportFrame")
vp.Size = UDim2.new(1, -20, 0, 230)
vp.Position = UDim2.fromOffset(10, 10)
vp.BackgroundColor3 = UI.LAVENDER_SOFT -- a soft stage for the reveal
vp.BackgroundTransparency = 0
UI.corner(vp, 14)
vp.Ambient = Color3.fromRGB(200, 190, 210)
vp.LightColor = Color3.new(1, 1, 1)
vp.LightDirection = Vector3.new(-1, -1, 1)
vp.Parent = panel
local vpCam = Instance.new("Camera")
vpCam.FieldOfView = 40
vpCam.CFrame = CFrame.lookAt(Vector3.new(0, 0.9, -5), Vector3.new(0, 0.5, 0))
vpCam.Parent = vp
vp.CurrentCamera = vpCam

local flash = Instance.new("Frame")
flash.Size = UDim2.fromScale(1, 1)
flash.BackgroundColor3 = Color3.new(1, 1, 1)
flash.BackgroundTransparency = 1
flash.Parent = vp
UI.corner(flash, 14)

local function label(y: number, h: number, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.fromOffset(10, y)
	l.Size = UDim2.new(1, -20, 0, h)
	l.Font = FONT
	l.TextScaled = true
	l.TextColor3 = color
	l.TextStrokeColor3 = PLUM
	l.Text = ""
	l.Parent = panel
	return l
end
local nameLabel = label(244, 40, PLUM)
local rarityLabel = label(286, 30, PLUM)
rarityLabel.TextStrokeTransparency = 0.4
local bonusLabel = label(320, 28, GOLD)
bonusLabel.TextStrokeTransparency = 0.4
local hint = label(352, 18, PLUM)
hint.TextTransparency = 0.45
hint.Text = "tap to skip"

type Hatch = { kind: string, rarity: string, eggId: string }
local queue: { Hatch } = {}
local showing: RBXScriptConnection? = nil
local close: () -> () = function() end

local function eggModel(eggId: string): Model
	local colors = EGG_COLORS[eggId] or { CREAM, Color3.fromHex("C9B8E8") }
	local m = Instance.new("Model")
	local function blob(size: Vector3, color: Color3)
		local p = Instance.new("Part")
		p.Size = size
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CFrame = CFrame.new(0, 0.5, 0)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
		p.Parent = m
		return p
	end
	blob(Vector3.new(1.7, 2.2, 1.7), colors[1])
	blob(Vector3.new(1.76, 0.32, 1.76), colors[2])
	m.WorldPivot = CFrame.new(0, -0.6, 0) -- egg base: wobble rocks on it
	return m
end

local function showNext()
	if showing or runLive or #queue == 0 then
		return
	end
	local h = table.remove(queue, 1) :: Hatch
	local reduced = player:GetAttribute("SetReducedMotion") == true
	local name, _, bonus = PetLook.info(h.kind)
	local rarityColor = PetLook.RarityColor[h.rarity] or PLUM
	local egg = eggModel(h.eggId)
	egg.Parent = vp
	local pet = PetLook.build(h.kind, h.rarity)
	local prevSelected = GuiService.SelectedObject
	nameLabel.Text, rarityLabel.Text, bonusLabel.Text = "", "", ""
	flash.BackgroundTransparency = 1
	gui.Enabled = true
	GuiService.SelectedObject = skip
	local start = os.clock()
	local revealed = false

	close = function()
		if showing then
			showing:Disconnect()
			showing = nil
		end
		egg:Destroy()
		pet:Destroy()
		gui.Enabled = false
		if GuiService.SelectedObject == skip then
			GuiService.SelectedObject = if prevSelected and prevSelected:IsDescendantOf(game) then prevSelected else nil
		end
		task.defer(showNext)
	end

	showing = RunService.PreRender:Connect(function()
		local e = os.clock() - start
		if e >= TOTAL then
			close()
			return
		end
		if e < CRACK then
			local amp = if reduced then 0.08 else 0.28
			local wobble = if e < WOBBLE then math.sin(e * 18) * amp * (e / WOBBLE) else 0
			local grow = if e < WOBBLE then 1 else 1 + (e - WOBBLE) / (CRACK - WOBBLE) * 0.15
			egg:PivotTo(CFrame.new(0, -0.6, 0) * CFrame.Angles(0, 0, wobble))
			egg:ScaleTo(grow)
			return
		end
		if not revealed then
			revealed = true
			egg.Parent = nil
			pet.Parent = vp
			flash.BackgroundTransparency = if reduced then 1 else 0.1
			nameLabel.Text = name
			rarityLabel.Text = string.upper(h.rarity)
			rarityLabel.TextColor3 = rarityColor
			bonusLabel.Text = if bonus > 0 then string.format("+%d%% bananas", bonus) else ""
			Sfx.cue("powerup")
		end
		local r = e - CRACK
		flash.BackgroundTransparency = math.max(flash.BackgroundTransparency, math.min(1, 0.1 + r * 3))
		local spin = if reduced then 0.6 else 2.2
		pet:PivotTo(CFrame.new(0, 0.1 + (if reduced then 0 else math.sin(r * 3) * 0.08), 0) * CFrame.Angles(0, r * spin, 0)) -- yaw 0 faces the camera
		if h.rarity == "Mythic" then
			rarityLabel.TextColor3 = PetLook.shimmer(e)
		end
	end)
end

skip.Activated:Connect(function()
	close()
end)

local function onHatched(kind: any, rarity: any, eggId: any)
	if typeof(kind) ~= "string" then
		return
	end
	table.insert(queue, {
		kind = kind,
		rarity = if typeof(rarity) == "string" then rarity else select(2, PetLook.info(kind)),
		eggId = if typeof(eggId) == "string" then eggId else "",
	})
	showNext()
end

-- ShopService may create PetHatched after this script starts (or not at all while pets are off)
local function hook(ev: Instance)
	if ev.Name == "PetHatched" and ev:IsA("RemoteEvent") then
		ev.OnClientEvent:Connect(onHatched)
	end
end
remotes.ChildAdded:Connect(hook)
for _, c in remotes:GetChildren() do
	hook(c)
end

remotes:WaitForChild("SpeedrunEvent").OnClientEvent:Connect(function(e: any)
	if typeof(e) ~= "table" then
		return
	end
	if e.kind == "started" then
		runLive = true
		if showing then
			close() -- the run wins; the reveal is not re-queued (the pet is already in the inventory)
		end
	elseif e.kind == "finished" or e.kind == "cancelled" then
		runLive = false
		task.defer(showNext)
	end
end)
