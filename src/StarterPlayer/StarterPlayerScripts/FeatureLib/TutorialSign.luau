--!strict
-- Interactive Hologram Tutorial Sign (tag "TutorialSign").
-- Attributes: Topic, Title, Caption, Icon.
-- Floating geometric hologram BillboardGui lifted above the sign when within 16 studs + ProximityPrompt (E) & clickable button
-- opening a warm obsidian glass modal with cream text, glowing aqua accents, and a live 60fps animated trajectory diagram
-- tailored per topic (including HubIntro, Stomp, and TrickShelf).
-- Closes on E, Esc, ButtonB, click [X]/outside, or walking away (>22 studs). Does NOT close on Space.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

type SignState = {
	inst: Instance,
	anchor: BasePart,
	topic: string,
	badgeTitle: string,
	title: string,
	caption: string,
	holo: BillboardGui,
	holoFrame: Frame,
	prompt: ProximityPrompt,
}

local TOPIC_TITLES: { [string]: string } = {
	HubIntro = "PEELHAVEN GUIDE",
	TrickShelf = "TRICK BOOKSHELF",
	Stomp = "CRITTER STOMP",
	WallRun = "WALL-RUN",
	WallKick = "WALL-KICK",
	PullStar = "PULL-STAR CHAIN",
	Pipe2D = "2D MURAL PIPE",
	GravityFlip = "GRAVITY FLIP",
	SlingRing = "SKY SLINGSHOT",
	WaterSkim = "WATER SKIM",
	PowerUp = "PEEL POP",
}

local OBSIDIAN = Color3.fromHex("1B1E28")
local OBSIDIAN_DEEP = Color3.fromHex("12151E")
local CREAM = Color3.fromHex("FAF5E8")
local CREAM_SOFT = Color3.fromHex("D9D3C4")
local AQUA = Color3.fromHex("5BE7FF")
local TEAL = Color3.fromHex("2FB8A6")
local CORAL = Color3.fromHex("F2785C")
local GOLD = Color3.fromHex("FFD45C")
local AMETHYST = Color3.fromHex("A474EC")

-- Shared warm obsidian glass modal.
local modalGui = Instance.new("ScreenGui")
modalGui.Name = "PeelTutorialModal"
modalGui.IgnoreGuiInset = true
modalGui.ResetOnSpawn = false
modalGui.DisplayOrder = 40
modalGui.Enabled = false
modalGui.Parent = playerGui

local backdrop = Instance.new("TextButton")
backdrop.Name = "Backdrop"
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.BackgroundColor3 = Color3.fromHex("090C12")
backdrop.BackgroundTransparency = 0.52
backdrop.BorderSizePixel = 0
backdrop.Text = ""
backdrop.AutoButtonColor = false
backdrop.Parent = modalGui

local card = Instance.new("Frame")
card.Name = "Card"
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.5)
card.Size = UDim2.fromOffset(486, 336)
card.BackgroundColor3 = OBSIDIAN
card.BackgroundTransparency = 0.08
card.BorderSizePixel = 0
card.Parent = modalGui

local cardCorner = Instance.new("UICorner")
cardCorner.CornerRadius = UDim.new(0, 18)
cardCorner.Parent = card

local cardStroke = Instance.new("UIStroke")
cardStroke.Color = AQUA
cardStroke.Thickness = 2.5
cardStroke.Transparency = 0.12
cardStroke.Parent = card

local badge = Instance.new("TextLabel")
badge.Position = UDim2.fromOffset(22, 18)
badge.Size = UDim2.fromOffset(172, 28)
badge.BackgroundColor3 = Color3.fromHex("163442")
badge.BackgroundTransparency = 0.1
badge.TextColor3 = AQUA
badge.Font = Enum.Font.FredokaOne
badge.TextSize = 13
badge.Text = "GUIDE"
badge.Parent = card

local badgeCorner = Instance.new("UICorner")
badgeCorner.CornerRadius = UDim.new(0.5, 0)
badgeCorner.Parent = badge

local badgeStroke = Instance.new("UIStroke")
badgeStroke.Color = AQUA
badgeStroke.Thickness = 1.5
badgeStroke.Transparency = 0.25
badgeStroke.Parent = badge

local closeBtn = Instance.new("TextButton")
closeBtn.AnchorPoint = Vector2.new(1, 0)
closeBtn.Position = UDim2.new(1, -18, 0, 16)
closeBtn.Size = UDim2.fromOffset(34, 34)
closeBtn.BackgroundColor3 = Color3.fromHex("272C3A")
closeBtn.TextColor3 = CREAM
closeBtn.Font = Enum.Font.FredokaOne
closeBtn.TextSize = 16
closeBtn.Text = "X"
closeBtn.Parent = card

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0.5, 0)
closeCorner.Parent = closeBtn

local closeStroke = Instance.new("UIStroke")
closeStroke.Color = AQUA
closeStroke.Thickness = 1.5
closeStroke.Transparency = 0.55
closeStroke.Parent = closeBtn

local titleLabel = Instance.new("TextLabel")
titleLabel.Position = UDim2.fromOffset(22, 54)
titleLabel.Size = UDim2.new(1, -44, 0, 32)
titleLabel.BackgroundTransparency = 1
titleLabel.TextColor3 = CREAM
titleLabel.Font = Enum.Font.FredokaOne
titleLabel.TextSize = 24
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Text = ""
titleLabel.Parent = card

-- Live 60fps animated trajectory diagram viewport.
local diagram = Instance.new("Frame")
diagram.Name = "Diagram"
diagram.Position = UDim2.fromOffset(22, 94)
diagram.Size = UDim2.new(1, -44, 0, 138)
diagram.BackgroundColor3 = OBSIDIAN_DEEP
diagram.BorderSizePixel = 0
diagram.ClipsDescendants = true
diagram.Parent = card

local diagCorner = Instance.new("UICorner")
diagCorner.CornerRadius = UDim.new(0, 12)
diagCorner.Parent = diagram

local diagStroke = Instance.new("UIStroke")
diagStroke.Color = Color3.fromHex("2A5264")
diagStroke.Thickness = 2
diagStroke.Parent = diagram

local captionLabel = Instance.new("TextLabel")
captionLabel.Position = UDim2.fromOffset(22, 244)
captionLabel.Size = UDim2.new(1, -44, 0, 52)
captionLabel.BackgroundTransparency = 1
captionLabel.TextColor3 = CREAM_SOFT
captionLabel.Font = Enum.Font.GothamMedium
captionLabel.TextSize = 15
captionLabel.TextWrapped = true
captionLabel.TextXAlignment = Enum.TextXAlignment.Left
captionLabel.TextYAlignment = Enum.TextYAlignment.Top
captionLabel.Text = ""
captionLabel.Parent = card

local dismissHint = Instance.new("TextLabel")
dismissHint.AnchorPoint = Vector2.new(0.5, 1)
dismissHint.Position = UDim2.new(0.5, 0, 1, -11)
dismissHint.Size = UDim2.new(1, -44, 0, 20)
dismissHint.BackgroundTransparency = 1
dismissHint.TextColor3 = Color3.fromHex("8AA5B3")
dismissHint.Font = Enum.Font.GothamBold
dismissHint.TextSize = 12
dismissHint.Text = "Press E, Esc, or B to close"
dismissHint.Parent = card

-- Diagram actor elements (rebuilt per topic).
local openSign: SignState? = nil
local diagTime = 0
local diagStepFn: ((number) -> ())? = nil

local function makeDot(size: number, color: Color3, round: number?): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Size = UDim2.fromOffset(size, size)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Parent = diagram
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(round or 0.5, 0)
	c.Parent = f
	return f
end

local function makeBar(x: number, y: number, w: number, h: number, color: Color3, round: number?): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Parent = diagram
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(round or 0.2, 0)
	c.Parent = f
	return f
end

local function makeGeo(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, rot: number?, round: number?): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	f.Rotation = rot or 0
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Parent = parent
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(round or 0.25, 0)
	c.Parent = f
	return f
end

-- Crisp geometric UI icons rendered inside the floating hologram badge (never raw text words).
local function buildHoloIcon(parent: Frame, topic: string)
	local holder = Instance.new("Frame")
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromScale(0.68, 0.68)
	holder.BackgroundTransparency = 1
	holder.ZIndex = 2
	holder.Parent = parent

	if topic == "PullStar" then
		makeGeo(holder, 0.5, 0.5, 0.52, 0.52, AQUA, 0, 0.15)
		makeGeo(holder, 0.5, 0.5, 0.52, 0.52, GOLD, 45, 0.15)
		makeGeo(holder, 0.5, 0.5, 0.22, 0.22, CREAM, 0, 0.5)
	elseif topic == "GravityFlip" then
		makeGeo(holder, 0.34, 0.42, 0.16, 0.52, AMETHYST, 0, 0.3)
		makeGeo(holder, 0.34, 0.22, 0.28, 0.28, AMETHYST, 45, 0.15)
		makeGeo(holder, 0.66, 0.58, 0.16, 0.52, AQUA, 0, 0.3)
		makeGeo(holder, 0.66, 0.78, 0.28, 0.28, AQUA, 45, 0.15)
	elseif topic == "WaterSkim" then
		makeGeo(holder, 0.5, 0.36, 0.72, 0.15, AQUA, -8, 0.5)
		makeGeo(holder, 0.5, 0.60, 0.78, 0.15, TEAL, 6, 0.5)
		makeGeo(holder, 0.5, 0.80, 0.48, 0.12, CREAM, 0, 0.5)
	elseif topic == "Pipe2D" then
		makeGeo(holder, 0.5, 0.32, 0.68, 0.24, TEAL, 0, 0.2)
		makeGeo(holder, 0.5, 0.62, 0.48, 0.44, Color3.fromHex("1E7870"), 0, 0.15)
		makeGeo(holder, 0.5, 0.32, 0.46, 0.08, AQUA, 0, 0.5)
	elseif topic == "WallRun" then
		makeGeo(holder, 0.32, 0.5, 0.42, 0.16, AQUA, 45, 0.5)
		makeGeo(holder, 0.62, 0.5, 0.42, 0.16, GOLD, 45, 0.5)
		makeGeo(holder, 0.5, 0.76, 0.82, 0.12, CREAM_SOFT, 0, 0.5)
	elseif topic == "WallKick" then
		makeGeo(holder, 0.18, 0.5, 0.14, 0.82, AQUA, 0, 0.3)
		makeGeo(holder, 0.82, 0.5, 0.14, 0.82, AQUA, 0, 0.3)
		makeGeo(holder, 0.5, 0.62, 0.42, 0.13, CORAL, -32, 0.5)
		makeGeo(holder, 0.5, 0.36, 0.42, 0.13, GOLD, 32, 0.5)
	elseif topic == "SlingRing" then
		local ring = makeGeo(holder, 0.5, 0.5, 0.76, 0.76, AQUA, 0, 0.5)
		ring.BackgroundTransparency = 1
		local rs = Instance.new("UIStroke")
		rs.Color = AQUA
		rs.Thickness = 4
		rs.Parent = ring
		makeGeo(holder, 0.5, 0.5, 0.24, 0.24, GOLD, 45, 0.2)
	elseif topic == "TrickShelf" then
		makeGeo(holder, 0.5, 0.58, 0.78, 0.18, Color3.fromHex("C88A55"), 22, 0.25)
		makeGeo(holder, 0.20, 0.54, 0.16, 0.16, AQUA, 0, 0.5)
		makeGeo(holder, 0.62, 0.40, 0.22, 0.32, CORAL, 22, 0.18)
		makeGeo(holder, 0.42, 0.26, 0.18, 0.18, GOLD, 0, 0.5)
	elseif topic == "Stomp" then
		makeGeo(holder, 0.5, 0.68, 0.62, 0.32, CORAL, 0, 0.45)
		makeGeo(holder, 0.5, 0.50, 0.52, 0.12, AQUA, 0, 0.5)
		makeGeo(holder, 0.5, 0.25, 0.28, 0.28, GOLD, 0, 0.5)
	elseif topic == "HubIntro" then
		local compass = makeGeo(holder, 0.5, 0.5, 0.76, 0.76, AQUA, 0, 0.5)
		compass.BackgroundTransparency = 1
		local cs = Instance.new("UIStroke")
		cs.Color = AQUA
		cs.Thickness = 3
		cs.Parent = compass
		makeGeo(holder, 0.5, 0.38, 0.22, 0.42, GOLD, 0, 0.3)
		makeGeo(holder, 0.5, 0.62, 0.22, 0.42, CREAM, 0, 0.3)
	else -- PowerUp
		local aura = makeGeo(holder, 0.5, 0.5, 0.76, 0.76, AQUA, 0, 0.5)
		aura.BackgroundTransparency = 0.72
		makeGeo(holder, 0.5, 0.5, 0.58, 0.18, GOLD, 0, 0.5)
		makeGeo(holder, 0.5, 0.5, 0.18, 0.58, GOLD, 0, 0.5)
	end
end

local function buildDiagram(topic: string)
	diagram:ClearAllChildren()
	local dc = Instance.new("UICorner")
	dc.CornerRadius = UDim.new(0, 12)
	dc.Parent = diagram
	local ds = Instance.new("UIStroke")
	ds.Color = Color3.fromHex("2A5264")
	ds.Thickness = 2
	ds.Parent = diagram

	diagTime = 0

	if topic == "HubIntro" then
		-- Start pad -> leaping arc over banana -> glowing portal arch.
		makeBar(0.16, 0.78, 0.16, 0.1, TEAL, 0.35)
		makeBar(0.50, 0.78, 0.16, 0.1, Color3.fromHex("3A465C"), 0.35)
		local portal = makeDot(34, AQUA)
		portal.Position = UDim2.fromScale(0.82, 0.58)
		portal.BackgroundTransparency = 0.68
		local ps = Instance.new("UIStroke")
		ps.Color = AQUA
		ps.Thickness = 3.5
		ps.Parent = portal
		local banana = makeDot(14, GOLD)
		banana.Position = UDim2.fromScale(0.5, 0.36)
		local runner = makeDot(18, CORAL)
		diagStepFn = function(t)
			local u = (t * 0.58) % 1
			local x = 0.16 + u * 0.66
			local y = 0.68 - math.abs(math.sin(u * math.pi * 2)) * 0.32
			runner.Position = UDim2.fromScale(x, y)
			banana.Visible = u < 0.48 or u > 0.88
			local pulse = 32 + math.sin(t * 5) * 6
			portal.Size = UDim2.fromOffset(pulse, pulse)
		end
	elseif topic == "Stomp" then
		-- Patrolling critter below; runner drops from above, squash-flash + spark burst + high rebound arc.
		makeBar(0.5, 0.84, 0.84, 0.08, Color3.fromHex("2C3548"), 0.35)
		local critter = makeBar(0.5, 0.74, 0.12, 0.15, CORAL, 0.45)
		local cap = makeBar(0.5, 0.66, 0.09, 0.05, AQUA, 0.5)
		local spark = makeDot(26, GOLD)
		spark.BackgroundTransparency = 1
		local runner = makeDot(18, CREAM)
		diagStepFn = function(t)
			local u = (t * 0.72) % 1
			local cx = 0.5 + math.sin(t * 1.4) * 0.14
			local squash = 0
			local rx, ry
			if u < 0.45 then
				local k = u / 0.45
				rx = cx - 0.22 * (1 - k)
				ry = 0.24 + (0.61 - 0.24) * (k * k)
			else
				local k = (u - 0.45) / 0.55
				rx = cx + 0.24 * k
				ry = 0.61 - math.sin(k * math.pi * 0.92) * 0.42
				squash = math.max(0, 1 - k * 4.5)
			end
			critter.Position = UDim2.fromScale(cx, 0.74 + squash * 0.04)
			critter.Size = UDim2.fromScale(0.12 + squash * 0.05, 0.15 - squash * 0.06)
			cap.Position = UDim2.fromScale(cx, 0.66 + squash * 0.06)
			runner.Position = UDim2.fromScale(rx, ry)
			spark.Position = UDim2.fromScale(cx, 0.64)
			spark.BackgroundTransparency = 1 - squash * 0.85
			local sz = 16 + (1 - squash) * 28
			spark.Size = UDim2.fromOffset(sz, sz)
		end
	elseif topic == "TrickShelf" then
		-- Hinged shelf: stable -> wobble + sawdust -> tip 28 deg + sliding book -> coral dot LAUNCHES off rising edge!
		local hingeX, hingeY = 0.22, 0.64
		local hinge = makeDot(10, AQUA)
		hinge.Position = UDim2.fromScale(hingeX, hingeY)
		local board = Instance.new("Frame")
		board.AnchorPoint = Vector2.new(0, 0.5)
		board.Position = UDim2.fromScale(hingeX, hingeY)
		board.Size = UDim2.fromScale(0.42, 0.11)
		board.BackgroundColor3 = Color3.fromHex("C88A55")
		board.BorderSizePixel = 0
		board.Parent = diagram
		local bc = Instance.new("UICorner")
		bc.CornerRadius = UDim.new(0.25, 0)
		bc.Parent = board
		local bs = Instance.new("UIStroke")
		bs.Color = GOLD
		bs.Thickness = 1.5
		bs.Transparency = 0.4
		bs.Parent = board
		local book = makeBar(0.44, 0.52, 0.05, 0.14, CORAL, 0.2)
		local dust = makeDot(12, CREAM_SOFT)
		dust.BackgroundTransparency = 1
		local spark = makeDot(26, GOLD)
		spark.BackgroundTransparency = 1
		local runner = makeDot(18, AQUA)
		diagStepFn = function(t)
			local u = (t * 0.52) % 1
			local deg = 0
			local bookSlide = 0
			local rx, ry
			if u < 0.25 then
				local k = u / 0.25
				deg = math.sin(u * 90) * 2.5
				rx = 0.36
				ry = 0.54
				dust.Position = UDim2.fromScale(hingeX + 0.16, hingeY + 0.06 + k * 0.14)
				dust.BackgroundTransparency = 0.3 + k * 0.7
				spark.BackgroundTransparency = 1
			elseif u < 0.55 then
				local k = (u - 0.25) / 0.30
				local s = k * k * (3 - 2 * k)
				deg = 28 * s
				bookSlide = 0.14 * s
				rx = 0.36 + k * 0.08
				ry = 0.54 + k * 0.12
				dust.BackgroundTransparency = 1
				spark.BackgroundTransparency = 1
			else
				local k = (u - 0.55) / 0.45
				deg = 28 * (1 - k * 0.65)
				bookSlide = 0.14 + math.min(0.08, k * 0.18)
				rx = 0.44 + k * 0.44
				ry = 0.66 - math.sin(k * math.pi * 0.85) * 0.50
				local flash = math.max(0, 1 - k * 3.8)
				spark.Position = UDim2.fromScale(0.44, 0.64)
				spark.BackgroundTransparency = 1 - flash * 0.85
				local sz = 16 + (1 - flash) * 28
				spark.Size = UDim2.fromOffset(sz, sz)
			end
			board.Rotation = deg
			local rad = math.rad(deg)
			local dist = 0.18 + bookSlide
			book.Rotation = deg
			book.Position = UDim2.fromScale(hingeX + math.cos(rad) * dist, hingeY + math.sin(rad) * dist - 0.10)
			runner.Position = UDim2.fromScale(rx, ry)
		end
	elseif topic == "WallRun" then
		makeBar(0.5, 0.56, 0.72, 0.16, Color3.fromHex("2A4D5E"), 0.3)
		local runner = makeDot(20, CORAL)
		local trail: { Frame } = {}
		for i = 1, 5 do
			local tr = makeDot(12 - i, AQUA)
			tr.BackgroundTransparency = 0.18 + i * 0.15
			table.insert(trail, tr)
		end
		diagStepFn = function(t)
			local u = (t * 0.75) % 1
			local x = 0.12 + u * 0.76
			local y = 0.46 - math.sin(u * math.pi) * 0.18
			runner.Position = UDim2.fromScale(x, y)
			for i, tr in trail do
				local tu = math.max(0, u - i * 0.045)
				tr.Position = UDim2.fromScale(0.12 + tu * 0.76, 0.46 - math.sin(tu * math.pi) * 0.18)
			end
		end
	elseif topic == "WallKick" then
		makeBar(0.28, 0.5, 0.06, 0.84, TEAL, 0.25)
		makeBar(0.72, 0.5, 0.06, 0.84, TEAL, 0.25)
		local runner = makeDot(20, CORAL)
		local spark = makeDot(26, GOLD)
		spark.BackgroundTransparency = 0.65
		diagStepFn = function(t)
			local phase = (t * 0.85) % 4
			local seg = math.floor(phase)
			local u = phase - seg
			local fromX = if seg % 2 == 0 then 0.32 else 0.68
			local toX = if seg % 2 == 0 then 0.68 else 0.32
			local y = 0.84 - (seg + u) * 0.17 - math.sin(u * math.pi) * 0.08
			local x = fromX + (toX - fromX) * u
			runner.Position = UDim2.fromScale(x, y)
			spark.Position = UDim2.fromScale(fromX, 0.84 - seg * 0.17)
			local pulse = math.max(0, 1 - u * 2.5)
			spark.Size = UDim2.fromOffset(14 + (1 - pulse) * 24, 14 + (1 - pulse) * 24)
			spark.BackgroundTransparency = 1 - pulse * 0.7
		end
	elseif topic == "PullStar" then
		local s1 = makeDot(22, AQUA)
		s1.Position = UDim2.fromScale(0.32, 0.36)
		local s2 = makeDot(22, GOLD)
		s2.Position = UDim2.fromScale(0.72, 0.28)
		local tether = makeBar(0.5, 0.5, 0.02, 0.02, AQUA, 0.5)
		tether.Size = UDim2.fromOffset(10, 4)
		local runner = makeDot(18, CORAL)
		diagStepFn = function(t)
			local u = (t * 0.7) % 1
			local x, y, tx, ty
			if u < 0.5 then
				local k = u * 2
				x = 0.12 + (0.32 - 0.12) * k
				y = 0.76 + (0.36 - 0.76) * k
				tx, ty = 0.32, 0.36
			else
				local k = (u - 0.5) * 2
				x = 0.32 + (0.72 - 0.32) * k
				y = 0.36 + (0.28 - 0.36) * k - math.sin(k * math.pi) * 0.1
				tx, ty = 0.72, 0.28
			end
			runner.Position = UDim2.fromScale(x, y)
			local dx = (tx - x) * diagram.AbsoluteSize.X
			local dy = (ty - y) * diagram.AbsoluteSize.Y
			local len = math.sqrt(dx * dx + dy * dy)
			tether.Position = UDim2.fromScale((x + tx) * 0.5, (y + ty) * 0.5)
			tether.Size = UDim2.fromOffset(math.max(2, len), 4)
			tether.Rotation = math.deg(math.atan2(dy, dx))
		end
	elseif topic == "Pipe2D" then
		makeBar(0.14, 0.76, 0.1, 0.34, TEAL, 0.2)
		makeBar(0.86, 0.76, 0.1, 0.34, TEAL, 0.2)
		makeBar(0.5, 0.62, 0.26, 0.1, Color3.fromHex("6BD3C4"), 0.35)
		local coin = makeDot(14, GOLD)
		coin.Position = UDim2.fromScale(0.5, 0.42)
		local runner = makeDot(18, CORAL, 0.3)
		diagStepFn = function(t)
			local u = (t * 0.6) % 1
			local x = 0.14 + u * 0.72
			local y = 0.74 - math.abs(math.sin(u * math.pi * 2)) * 0.34
			runner.Position = UDim2.fromScale(x, y)
			coin.Visible = u < 0.5 or u > 0.85
		end
	elseif topic == "GravityFlip" then
		makeBar(0.5, 0.82, 0.8, 0.08, Color3.fromHex("3A5A6A"), 0.25)
		makeBar(0.5, 0.18, 0.8, 0.08, AMETHYST, 0.25)
		makeBar(0.42, 0.5, 0.03, 0.58, AQUA, 0.5)
		local runner = makeDot(20, CORAL)
		diagStepFn = function(t)
			local u = (t * 0.65) % 1
			local x = 0.12 + u * 0.76
			local y
			if u < 0.32 then
				y = 0.74
			elseif u < 0.56 then
				local k = (u - 0.32) / 0.24
				local s = k * k * (3 - 2 * k)
				y = 0.74 + (0.26 - 0.74) * s
			else
				y = 0.26
			end
			runner.Position = UDim2.fromScale(x, y)
		end
	elseif topic == "SlingRing" then
		local ring = makeDot(34, AQUA)
		ring.BackgroundTransparency = 0.7
		local rs = Instance.new("UIStroke")
		rs.Color = AQUA
		rs.Thickness = 4
		rs.Parent = ring
		ring.Position = UDim2.fromScale(0.3, 0.62)
		local runner = makeDot(18, CORAL)
		diagStepFn = function(t)
			local u = (t * 0.7) % 1
			if u < 0.35 then
				local k = u / 0.35
				runner.Position = UDim2.fromScale(0.3 - k * 0.12, 0.62 + k * 0.08)
			else
				local k = (u - 0.35) / 0.65
				runner.Position = UDim2.fromScale(0.18 + k * 0.7, 0.7 - math.sin(k * math.pi * 0.85) * 0.52)
			end
		end
	elseif topic == "WaterSkim" then
		makeBar(0.5, 0.78, 0.96, 0.3, Color3.fromHex("2682A8"), 0.1)
		local runner = makeDot(18, CORAL)
		local ripple = makeBar(0.5, 0.63, 0.12, 0.04, AQUA, 0.5)
		diagStepFn = function(t)
			local u = (t * 0.75) % 1
			local bounces = 3
			local x = 0.1 + u * 0.8
			local y = 0.58 - math.abs(math.sin(u * math.pi * bounces)) * 0.24
			runner.Position = UDim2.fromScale(x, y)
			ripple.Position = UDim2.fromScale(x, 0.63)
		end
	else -- PowerUp
		local aura = makeDot(58, AQUA)
		aura.Position = UDim2.fromScale(0.5, 0.5)
		aura.BackgroundTransparency = 0.78
		local fruit = makeDot(26, GOLD)
		local orb = makeDot(12, AQUA)
		diagStepFn = function(t)
			local bob = math.sin(t * 3.5) * 0.08
			fruit.Position = UDim2.fromScale(0.5, 0.5 + bob)
			aura.Size = UDim2.fromOffset(52 + math.sin(t * 5) * 10, 52 + math.sin(t * 5) * 10)
			orb.Position = UDim2.fromScale(0.5 + math.cos(t * 4) * 0.16, 0.5 + math.sin(t * 4) * 0.22)
		end
	end
end

local function closeModal()
	openSign = nil
	diagStepFn = nil
	modalGui.Enabled = false
end

local function openModal(s: SignState)
	openSign = s
	badge.Text = s.badgeTitle
	titleLabel.Text = s.title
	captionLabel.Text = s.caption
	buildDiagram(s.topic)
	modalGui.Enabled = true
end

backdrop.Activated:Connect(closeModal)
closeBtn.Activated:Connect(closeModal)

-- Close on E, Esc, or ButtonB (do NOT close on Space so jumping never dismisses).
UserInputService.InputBegan:Connect(function(input: InputObject, gpe: boolean)
	if not openSign then
		return
	end
	if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB then
		closeModal()
	elseif not gpe and input.KeyCode == Enum.KeyCode.E then
		closeModal()
	end
end)

RunService.RenderStepped:Connect(function(dt: number)
	local s = openSign
	if not s then
		return
	end
	diagTime += dt
	if diagStepFn then
		diagStepFn(diagTime)
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not s.anchor.Parent or not (root and root:IsA("BasePart")) or (root.Position - s.anchor.Position).Magnitude > 22 then
		closeModal()
	end
end)

local function resolveAnchor(inst: Instance): BasePart?
	if inst:IsA("BasePart") then
		return inst
	end
	if inst:IsA("Model") then
		return inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local function readStr(inst: Instance, name: string, fallback: string): string
	local v = inst:GetAttribute(name)
	return if typeof(v) == "string" and v ~= "" then v else fallback
end

return {
	tags = { "TutorialSign" },
	attach = function(inst: Instance, _tag: string, _F: any): any
		local anchor = resolveAnchor(inst)
		if not anchor then
			return nil
		end
		local topic = readStr(inst, "Topic", "PowerUp")
		local badgeTitle = TOPIC_TITLES[topic] or string.upper(topic)
		local title = readStr(inst, "Title", badgeTitle)
		local caption = readStr(inst, "Caption", "Explore this mechanic to chain faster routes.")

		-- Floating geometric hologram badge lifted high above the sign.
		local holo = Instance.new("BillboardGui")
		holo.Name = "PeelSignHolo"
		holo.Size = UDim2.fromOffset(72, 72)
		holo.StudsOffset = Vector3.zero
		holo.StudsOffsetWorldSpace = Vector3.yAxis * 6.8
		holo.MaxDistance = 24
		holo.AlwaysOnTop = false
		holo.LightInfluence = 0
		holo.Adornee = anchor
		holo.Enabled = false
		holo.ResetOnSpawn = false
		holo.Parent = playerGui

		local holoFrame = Instance.new("Frame")
		holoFrame.AnchorPoint = Vector2.new(0.5, 0.5)
		holoFrame.Position = UDim2.fromScale(0.5, 0.5)
		holoFrame.Size = UDim2.fromOffset(54, 54)
		holoFrame.BackgroundColor3 = OBSIDIAN
		holoFrame.BackgroundTransparency = 0.14
		holoFrame.BorderSizePixel = 0
		holoFrame.Parent = holo

		local hc = Instance.new("UICorner")
		hc.CornerRadius = UDim.new(0.5, 0)
		hc.Parent = holoFrame
		local hs = Instance.new("UIStroke")
		hs.Color = AQUA
		hs.Thickness = 2.5
		hs.Parent = holoFrame

		buildHoloIcon(holoFrame, topic)

		local holoBtn = Instance.new("TextButton")
		holoBtn.Size = UDim2.fromScale(1, 1)
		holoBtn.BackgroundTransparency = 1
		holoBtn.Text = ""
		holoBtn.ZIndex = 5
		holoBtn.Parent = holoFrame

		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Read Guide"
		prompt.ObjectText = badgeTitle
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.MaxActivationDistance = 12
		prompt.RequiresLineOfSight = false
		prompt.HoldDuration = 0
		prompt.Parent = anchor

		local s: SignState = {
			inst = inst,
			anchor = anchor,
			topic = topic,
			badgeTitle = badgeTitle,
			title = title,
			caption = caption,
			holo = holo,
			holoFrame = holoFrame,
			prompt = prompt,
		}

		prompt.Triggered:Connect(function(triggerPlayer: Player)
			if triggerPlayer == player then
				openModal(s)
			end
		end)
		holoBtn.Activated:Connect(function()
			openModal(s)
		end)

		return s
	end,
	step = function(s: SignState, now: number, _dt: number, F: any)
		local root = F.root
		if not root or not s.anchor.Parent then
			s.holo.Enabled = false
			return
		end
		local d = (root.Position - s.anchor.Position).Magnitude
		local show = d <= 16
		s.holo.Enabled = show
		if show then
			local bob = math.sin(now * 2.8) * 0.45
			s.holo.StudsOffsetWorldSpace = Vector3.new(0, 6.8 + bob, 0)
			local fade = math.clamp((d - 11) / 5, 0, 1)
			s.holoFrame.BackgroundTransparency = 0.14 + fade * 0.72
		end
	end,
}
