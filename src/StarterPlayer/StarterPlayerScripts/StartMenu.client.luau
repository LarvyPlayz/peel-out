-- Live 3D flagship world selector and front door. No flat vector map or opaque backdrop.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local Tween = game:GetService("TweenService")
local Input = game:GetService("UserInputService")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local remotes = RS:WaitForChild("Remotes")
local Config = require(RS:WaitForChild("Shared"):WaitForChild("Config"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))

local hex, xy, uv = Color3.fromHex, UDim2.fromOffset, UDim2.fromScale
local WHITE = Color3.new(1, 1, 1)
local CREAM = hex("FFF7E6")
local PLUM = hex("43291F")
local AQUA = hex("5BF2DA")
local AQUA_DEEP = hex("1B9E96")
local GOLD_TOP = hex("FFF08C")
local GOLD_MID = hex("F8BE3D")
local GOLD_BOT = hex("D9821E")
local GLASS = hex("24201E")

local FALLBACK_FLAGSHIPS = {
	{
		id = "GiantRoom",
		name = "THE GIANT ROOM",
		subtitle = "Toy-Scale Collectathon Sandbox",
		difficulty = "FEATURED",
		isHub = false,
		camPos = Vector3.new(2250, 372, 6140),
		camLook = Vector3.new(2430, 262, 5950),
		lighting = "GIANTROOM",
		accent = "D98E45",
		accentTop = "FFE29E",
		goldPrefix = "GR_",
		goldTotal = 3,
		imageKey = "giantroom",
		image = "",
	},
	{
		id = "VinewildCanopy",
		name = "EMERALD CANOPY",
		subtitle = "Sunlit Forest Basin Sandbox",
		difficulty = "BEGINNER",
		isHub = false,
		camPos = Vector3.new(9010, 222, 6166),
		camLook = Vector3.new(9000, 268, 6000),
		lighting = "JUNGLE",
		accent = "35A879",
		accentTop = "B4E97D",
		goldPrefix = "VW_",
		goldTotal = 4,
		imageKey = "vinewild",
		image = "",
	},
	{
		id = "Lobby2",
		name = "PEELHAVEN PLAZA",
		subtitle = "Sunlit Sky Village Hub",
		difficulty = "HUB",
		isHub = true,
		camPos = Vector3.new(6000, 232, 2866),
		camLook = Vector3.new(6000, 218, 2600),
		lighting = "LANTERN",
		accent = "63C7A9",
		accentTop = "FFE29E",
		goldPrefix = "HUB_",
		goldTotal = 3,
		imageKey = "peelhaven",
		image = "",
	},
	{
		id = "StarlightPipeway",
		name = "STARLIGHT PIPEWAY",
		subtitle = "Pull-Stars, 2D Mural & Gravity",
		difficulty = "ADVANCED",
		isHub = false,
		camPos = Vector3.new(2500, 330, 11190),
		camLook = Vector3.new(2395, 318, 10990),
		lighting = "STARLIGHT",
		accent = "4E5EC7",
		accentTop = "A6DCFF",
		goldPrefix = "SP_",
		goldTotal = 3,
		imageKey = "starlight",
		image = "",
	},
}

local function toColor(value, fallbackHex)
	if typeof(value) == "Color3" then
		return value
	end
	if type(value) == "string" and value ~= "" then
		local clean = value:gsub("^#", "")
		local ok, c = pcall(hex, clean)
		if ok then return c end
	end
	return hex(fallbackHex)
end

local images = (Config.WorldMap and Config.WorldMap.Images) or {}
local function buildFlagships()
	local rawList = Config.WorldMap and Config.WorldMap.Flagships
	if type(rawList) ~= "table" or #rawList == 0 then
		local out = {}
		for i, fb in FALLBACK_FLAGSHIPS do
			local copy = table.clone(fb)
			local img = images[copy.imageKey]
			if type(img) == "string" and img ~= "" then copy.image = img end
			out[i] = copy
		end
		return out
	end
	local out = {}
	for i, raw in rawList do
		local fb = FALLBACK_FLAGSHIPS[i] or FALLBACK_FLAGSHIPS[1]
		local id = raw.id or raw.mapId or raw.courseId or raw.key or fb.id
		local matchFb = fb
		for _, candidate in FALLBACK_FLAGSHIPS do
			if candidate.id == id then
				matchFb = candidate
				break
			end
		end
		local imageKey = raw.imageKey or raw.key or matchFb.imageKey
		local img = raw.image or images[imageKey] or matchFb.image or ""
		local isHub = if raw.isHub ~= nil then raw.isHub elseif raw.visit ~= nil then raw.visit else id == "Lobby2"
		local camPos = if typeof(raw.camPos) == "Vector3" then raw.camPos else matchFb.camPos
		local camLook = if typeof(raw.camLook) == "Vector3" then raw.camLook else matchFb.camLook
		out[#out + 1] = {
			id = id,
			name = string.upper(tostring(raw.name or raw.title or matchFb.name)),
			subtitle = tostring(raw.subtitle or raw.desc or raw.tagline or matchFb.subtitle),
			difficulty = string.upper(tostring(raw.difficulty or raw.tier or raw.badge or matchFb.difficulty)),
			isHub = isHub,
			camPos = camPos,
			camLook = camLook,
			lighting = tostring(raw.lighting or raw.preset or matchFb.lighting),
			accent = raw.accent or raw.tint or matchFb.accent,
			accentTop = raw.accentTop or raw.top or matchFb.accentTop,
			goldPrefix = tostring(raw.goldPrefix or raw.prefix or matchFb.goldPrefix),
			goldTotal = tonumber(raw.goldTotal or raw.total or raw.goldens) or matchFb.goldTotal,
			imageKey = imageKey,
			image = if type(img) == "string" then img else "",
		}
	end
	return out
end

local flagships = buildFlagships()

local function new(class, parent, props)
	local item = Instance.new(class)
	for k, v in props do
		item[k] = v
	end
	item.Parent = parent
	return item
end

local function ease(item, duration, props, style)
	local tween = Tween:Create(item, TweenInfo.new(duration, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props)
	tween:Play()
	return tween
end

local function round(item, r)
	new("UICorner", item, { CornerRadius = UDim.new(0, r) })
	return item
end

local function stroke(item, color, width, alpha)
	return new("UIStroke", item, {
		Color = color,
		Thickness = width,
		Transparency = alpha or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local function gradient(item, seq, angle)
	return new("UIGradient", item, { Color = seq, Rotation = angle or 90 })
end

local function text(parent, props)
	local base = {
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		TextColor3 = WHITE,
		TextWrapped = false,
	}
	for k, v in props do
		base[k] = v
	end
	return new("TextLabel", parent, base)
end

-- Stylized miniature scene illustration for each flagship card (used whenever no uploaded art URI exists).
local function paintCardScene(layer, entry)
	local base = toColor(entry.accent, "35A879")
	local top = toColor(entry.accentTop, "B4E97D")
	local deep = base:Lerp(hex("0E141E"), 0.58)
	gradient(layer, ColorSequence.new({
		ColorSequenceKeypoint.new(0, top),
		ColorSequenceKeypoint.new(0.5, base),
		ColorSequenceKeypoint.new(1, deep),
	}), 98)

	if entry.id == "GiantRoom" then
		-- Sunlit window + diagonal golden beams
		local win = new("Frame", layer, {
			Position = uv(0.06, 0.08),
			Size = uv(0.32, 0.5),
			BackgroundColor3 = hex("FFF6D2"),
			BackgroundTransparency = 0.25,
			BorderSizePixel = 0,
		})
		round(win, 6)
		stroke(win, hex("6E4B2B"), 3, 0.2)
		new("Frame", win, { Position = uv(0.48, 0), Size = uv(0.06, 1), BackgroundColor3 = hex("6E4B2B"), BackgroundTransparency = 0.3, BorderSizePixel = 0 })
		new("Frame", win, { Position = uv(0, 0.48), Size = uv(1, 0.07), BackgroundColor3 = hex("6E4B2B"), BackgroundTransparency = 0.3, BorderSizePixel = 0 })
		local beam = new("Frame", layer, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = uv(0.34, 0.44),
			Size = uv(0.36, 1.35),
			Rotation = -28,
			BackgroundColor3 = hex("FFEFA6"),
			BackgroundTransparency = 0.72,
			BorderSizePixel = 0,
		})
		new("UIGradient", beam, {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.2),
				NumberSequenceKeypoint.new(0.75, 0.85),
				NumberSequenceKeypoint.new(1, 1),
			}),
		})
		-- Towering oak bookshelf with colorful book spines
		local shelf = new("Frame", layer, {
			AnchorPoint = Vector2.new(1, 1),
			Position = uv(0.95, 0.82),
			Size = uv(0.3, 0.74),
			BackgroundColor3 = hex("54331C"),
			BorderSizePixel = 0,
		})
		round(shelf, 4)
		for row = 0, 2 do
			new("Frame", shelf, { Position = uv(0.06, 0.28 + row * 0.28), Size = uv(0.88, 0.06), BackgroundColor3 = hex("382010"), BorderSizePixel = 0 })
			local spineColors = { "D95848", "4D9C8A", "EAB844", "5F7AC4" }
			for b = 1, 4 do
				new("Frame", shelf, {
					AnchorPoint = Vector2.new(0, 1),
					Position = uv(0.08 + (b - 1) * 0.21, 0.28 + row * 0.28),
					Size = uv(0.16, 0.16 + ((b + row) % 2) * 0.05),
					BackgroundColor3 = hex(spineColors[((b + row - 1) % 4) + 1]),
					BorderSizePixel = 0,
				})
			end
		end
		-- Glowing desk lamp silhouette + shade
		local lampGlow = new("Frame", layer, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = uv(0.54, 0.36),
			Size = xy(74, 74),
			BackgroundColor3 = hex("FFE896"),
			BackgroundTransparency = 0.62,
			BorderSizePixel = 0,
		})
		round(lampGlow, 37)
		new("Frame", layer, { Position = uv(0.53, 0.38), Size = xy(5, 42), BackgroundColor3 = hex("3E2A1E"), BorderSizePixel = 0 })
		local shade = new("Frame", layer, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = uv(0.54, 0.36),
			Size = xy(34, 18),
			BackgroundColor3 = hex("FFF0B8"),
			BorderSizePixel = 0,
		})
		round(shade, 8)
		-- Checkered woven rug along the floor
		local rug = new("Frame", layer, {
			Position = uv(0, 0.72),
			Size = uv(1, 0.28),
			BackgroundColor3 = hex("78442B"),
			BorderSizePixel = 0,
		})
		for c = 0, 7 do
			if c % 2 == 0 then
				new("Frame", rug, { Position = uv(c / 8, 0), Size = uv(1 / 8, 0.5), BackgroundColor3 = hex("D9A86C"), BackgroundTransparency = 0.22, BorderSizePixel = 0 })
			else
				new("Frame", rug, { Position = uv(c / 8, 0.5), Size = uv(1 / 8, 0.5), BackgroundColor3 = hex("D9A86C"), BackgroundTransparency = 0.22, BorderSizePixel = 0 })
			end
		end
	elseif entry.id == "VinewildCanopy" then
		-- Sunlit emerald canopy arches + mossy cliffs
		local sun = new("Frame", layer, { AnchorPoint = Vector2.new(0.5, 0.5), Position = uv(0.5, 0.2), Size = xy(76, 76), BackgroundColor3 = hex("FFF3B8"), BackgroundTransparency = 0.55, BorderSizePixel = 0 })
		round(sun, 38)
		local cliffL = new("Frame", layer, { Position = uv(-0.04, 0.42), Size = uv(0.46, 0.6), BackgroundColor3 = hex("1F4E3B"), BorderSizePixel = 0 })
		round(cliffL, 18)
		local cliffR = new("Frame", layer, { Position = uv(0.56, 0.36), Size = uv(0.5, 0.66), BackgroundColor3 = hex("1B4232"), BorderSizePixel = 0 })
		round(cliffR, 18)
		-- Cascading emerald-aqua waterfall ribbon
		local fall = new("Frame", layer, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = uv(0.5, 0.26),
			Size = uv(0.18, 0.74),
			BackgroundColor3 = hex("75F0DF"),
			BackgroundTransparency = 0.22,
			BorderSizePixel = 0,
		})
		round(fall, 10)
		new("Frame", fall, { Position = uv(0.28, 0.08), Size = uv(0.14, 0.72), BackgroundColor3 = WHITE, BackgroundTransparency = 0.45, BorderSizePixel = 0 })
		new("Frame", fall, { Position = uv(0.64, 0.18), Size = uv(0.1, 0.58), BackgroundColor3 = WHITE, BackgroundTransparency = 0.55, BorderSizePixel = 0 })
		-- Canopy foliage puffs
		for _, leaf in { { 0.12, 0.14, 62, "2D8C5C" }, { 0.28, 0.08, 48, "56B86C" }, { 0.86, 0.14, 68, "24754F" }, { 0.72, 0.08, 46, "6AC978" } } do
			local f = new("Frame", layer, { AnchorPoint = Vector2.new(0.5, 0.5), Position = uv(leaf[1], leaf[2]), Size = xy(leaf[3], leaf[3]), BackgroundColor3 = hex(leaf[4]), BorderSizePixel = 0 })
			round(f, math.floor(leaf[3] / 2))
		end
		-- Red-spotted toadstool mushrooms
		for _, mush in { { 0.22, 0.68, 28 }, { 0.78, 0.66, 34 } } do
			new("Frame", layer, { AnchorPoint = Vector2.new(0.5, 0), Position = uv(mush[1], mush[2]), Size = xy(8, 22), BackgroundColor3 = hex("F2E6CE"), BorderSizePixel = 0 })
			local cap = new("Frame", layer, { AnchorPoint = Vector2.new(0.5, 1), Position = uv(mush[1], mush[2] + 0.03), Size = xy(mush[3], 15), BackgroundColor3 = hex("DF4C40"), BorderSizePixel = 0 })
			round(cap, 10)
			for _, dx in { -0.25, 0.22 } do
				local dot = new("Frame", cap, { AnchorPoint = Vector2.new(0.5, 0.5), Position = uv(0.5 + dx, 0.42), Size = xy(5, 5), BackgroundColor3 = hex("FFF7E8"), BorderSizePixel = 0 })
				round(dot, 3)
			end
		end
	elseif entry.id == "Lobby2" then
		-- Golden Heartroot silhouette + sunlit stone arches + lanterns
		local glow = new("Frame", layer, { AnchorPoint = Vector2.new(0.5, 0.5), Position = uv(0.5, 0.42), Size = xy(118, 118), BackgroundColor3 = hex("FFE7A8"), BackgroundTransparency = 0.55, BorderSizePixel = 0 })
		round(glow, 59)
		-- Stone plaza arches
		for _, ax in { 0.18, 0.82 } do
			local arch = new("Frame", layer, { AnchorPoint = Vector2.new(0.5, 1), Position = uv(ax, 0.8), Size = xy(54, 62), BackgroundColor3 = hex("6E6672"), BorderSizePixel = 0 })
			round(arch, 24)
			local cutout = new("Frame", arch, { AnchorPoint = Vector2.new(0.5, 1), Position = uv(0.5, 1), Size = xy(30, 42), BackgroundColor3 = top:Lerp(base, 0.5), BorderSizePixel = 0 })
			round(cutout, 15)
		end
		-- Central golden Heartroot tree
		new("Frame", layer, { AnchorPoint = Vector2.new(0.5, 1), Position = uv(0.5, 0.82), Size = xy(18, 60), BackgroundColor3 = hex("543828"), BorderSizePixel = 0 })
		for _, crown in { { 0.5, 0.34, 68, "FFD86B" }, { 0.41, 0.42, 46, "F0A948" }, { 0.59, 0.42, 46, "FFE899" } } do
			local c = new("Frame", layer, { AnchorPoint = Vector2.new(0.5, 0.5), Position = uv(crown[1], crown[2]), Size = xy(crown[3], crown[3] - 12), BackgroundColor3 = hex(crown[4]), BorderSizePixel = 0 })
			round(c, 32)
		end
		for _, lx in { 0.28, 0.4, 0.6, 0.72 } do
			local lantern = new("Frame", layer, { AnchorPoint = Vector2.new(0.5, 0.5), Position = uv(lx, 0.62), Size = xy(9, 11), BackgroundColor3 = hex("FFE999"), BorderSizePixel = 0 })
			round(lantern, 5)
		end
	elseif entry.id == "StarlightPipeway" then
		-- Swirling aurora ribbons + golden stars + curved bronze pipe
		local aur1 = new("Frame", layer, { AnchorPoint = Vector2.new(0.5, 0.5), Position = uv(0.45, 0.26), Size = uv(1.2, 0.18), Rotation = -12, BackgroundColor3 = hex("5BF2DA"), BackgroundTransparency = 0.55, BorderSizePixel = 0 })
		round(aur1, 18)
		local aur2 = new("Frame", layer, { AnchorPoint = Vector2.new(0.5, 0.5), Position = uv(0.58, 0.4), Size = uv(1.15, 0.14), Rotation = 10, BackgroundColor3 = hex("B488FF"), BackgroundTransparency = 0.58, BorderSizePixel = 0 })
		round(aur2, 16)
		for i, spot in { { 0.16, 0.2, 16 }, { 0.42, 0.15, 12 }, { 0.78, 0.24, 19 }, { 0.64, 0.45, 13 }, { 0.28, 0.42, 10 } } do
			local star = text(layer, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = uv(spot[1], spot[2]),
				Size = xy(spot[3] + 8, spot[3] + 8),
				Text = "\u{2605}",
				TextSize = spot[3],
				TextColor3 = if i % 2 == 0 then hex("C5ECFF") else hex("FFE985"),
				TextTransparency = 0.08,
			})
			star.Name = "Star" .. i
		end
		-- Bronze warp pipe silhouette emerging from lower right
		local pipeBody = new("Frame", layer, { AnchorPoint = Vector2.new(0.5, 1), Position = uv(0.76, 0.92), Size = xy(48, 56), BackgroundColor3 = hex("B8793E"), BorderSizePixel = 0 })
		stroke(pipeBody, hex("4A2E14"), 2, 0.25)
		local pipeRim = new("Frame", layer, { AnchorPoint = Vector2.new(0.5, 1), Position = uv(0.76, 0.6), Size = xy(60, 16), BackgroundColor3 = hex("DFA058"), BorderSizePixel = 0 })
		round(pipeRim, 5)
		stroke(pipeRim, hex("4A2E14"), 2, 0.25)
		local glowDot = new("Frame", layer, { AnchorPoint = Vector2.new(0.5, 0.5), Position = uv(0.24, 0.62), Size = xy(24, 24), BackgroundColor3 = hex("84F7FF"), BackgroundTransparency = 0.25, BorderSizePixel = 0 })
		round(glowDot, 12)
	end

	-- Real uploaded key-art image takes over automatically when configured in Config.WorldMap.Images.
	if entry.image ~= "" then
		local img = new("ImageLabel", layer, {
			Size = uv(1, 1),
			BackgroundTransparency = 1,
			Image = entry.image,
			ScaleType = Enum.ScaleType.Crop,
		})
		round(img, 16)
	end
end

-- Root full-bleed ScreenGui (no separate WorldButton ScreenGui).
local gui = new("ScreenGui", pg, {
	Name = "PeelStart",
	DisplayOrder = 40,
	ResetOnSpawn = false,
	ScreenInsets = Enum.ScreenInsets.None,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Enabled = false,
})

-- Completely transparent modal catch layer so the live 3D sky shines unobstructed while freeing the mouse.
local Scrim = new("TextButton", gui, {
	Name = "Scrim",
	Size = uv(1, 1),
	Text = "",
	Selectable = false,
	AutoButtonColor = false,
	BackgroundColor3 = hex("000000"),
	BackgroundTransparency = 1,
	Modal = true,
})

-- Safe inner container scaled cleanly for phones, tablets, 720p, 1080p and 4K.
local root = new("Frame", Scrim, {
	Name = "Stage",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = uv(0.5, 0.5),
	Size = xy(1280, 720),
	BackgroundTransparency = 1,
})
local stageScale = new("UIScale", root, { Scale = 1 })

-- Top-left sculpted gold-gradient PEEL OUT badge (matches the Switch-2 North Star).
local logo = new("Frame", root, {
	Name = "LogoBadge",
	Position = xy(44, 24),
	Size = xy(218, 128),
	BackgroundTransparency = 1,
})
local function logoLine(word, y, rot, size)
	local shadow = text(logo, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = xy(106, y + 6),
		Size = xy(220, 72),
		Text = word,
		TextSize = size,
		TextColor3 = PLUM,
		TextTransparency = 0.45,
		Rotation = rot,
		ZIndex = 1,
	})
	new("UIStroke", shadow, { Color = PLUM, Thickness = 8, Transparency = 0.5 })
	local fg = text(logo, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = xy(104, y),
		Size = xy(220, 72),
		Text = word,
		TextSize = size,
		TextColor3 = WHITE,
		Rotation = rot,
		ZIndex = 2,
	})
	gradient(fg, ColorSequence.new({
		ColorSequenceKeypoint.new(0, GOLD_TOP),
		ColorSequenceKeypoint.new(0.48, GOLD_MID),
		ColorSequenceKeypoint.new(1, GOLD_BOT),
	}), 90)
	new("UIStroke", fg, { Color = hex("6B3B1E"), Thickness = 6, LineJoinMode = Enum.LineJoinMode.Round })
end
logoLine("PEEL", 40, -4, 68)
logoLine("OUT", 92, -3, 62)
local logoScale = new("UIScale", logo, { Scale = 1 })

-- Top-right single frosted-glass pill: golden bananas + settings gear (+ close button when already in-game).
local topPill = new("Frame", root, {
	Name = "TopPill",
	AnchorPoint = Vector2.new(1, 0),
	Position = xy(1236, 36),
	Size = xy(0, 52),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundColor3 = GLASS,
	BackgroundTransparency = 0.36,
	BorderSizePixel = 0,
})
round(topPill, 26)
stroke(topPill, WHITE, 1.8, 0.55)
gradient(topPill, ColorSequence.new(hex("4F4A46"), hex("201D1B")), 90)
new("UIPadding", topPill, {
	PaddingLeft = UDim.new(0, 16),
	PaddingRight = UDim.new(0, 10),
})
new("UIListLayout", topPill, {
	FillDirection = Enum.FillDirection.Horizontal,
	VerticalAlignment = Enum.VerticalAlignment.Center,
	Padding = UDim.new(0, 10),
	SortOrder = Enum.SortOrder.LayoutOrder,
})

text(topPill, {
	Name = "BananaIcon",
	LayoutOrder = 1,
	Size = xy(28, 32),
	Text = "\u{1F34C}",
	TextSize = 24,
})
local totalGoldLabel = text(topPill, {
	LayoutOrder = 2,
	Size = xy(0, 32),
	AutomaticSize = Enum.AutomaticSize.X,
	Text = "0",
	TextSize = 26,
	TextColor3 = CREAM,
})
new("UIStroke", totalGoldLabel, { Color = PLUM, Thickness = 1.5, Transparency = 0.4 })

local divider = new("Frame", topPill, {
	LayoutOrder = 3,
	Size = xy(1.5, 24),
	BackgroundColor3 = WHITE,
	BackgroundTransparency = 0.62,
	BorderSizePixel = 0,
})
divider.Name = "Divider"

local function iconBtn(parent, name, glyph, layoutOrder, sizePx)
	local b = new("TextButton", parent, {
		Name = name,
		LayoutOrder = layoutOrder,
		Size = xy(sizePx, sizePx),
		Text = glyph,
		TextSize = 21,
		Font = Enum.Font.FredokaOne,
		TextColor3 = CREAM,
		AutoButtonColor = false,
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	})
	round(b, math.floor(sizePx / 2))
	local sc = new("UIScale", b, { Scale = 1 })
	b.MouseEnter:Connect(function()
		b.BackgroundTransparency = 0.85
		ease(sc, 0.16, { Scale = 1.08 }, Enum.EasingStyle.Back)
	end)
	b.MouseLeave:Connect(function()
		b.BackgroundTransparency = 1
		ease(sc, 0.16, { Scale = 1 })
	end)
	return b
end

local settingsBtn = iconBtn(topPill, "SettingsBtn", "\u{2699}", 4, 36)
local closeBtn = iconBtn(topPill, "CloseBtn", "X", 5, 34)
closeBtn.TextSize = 18
closeBtn.Visible = false

-- Floating frosted-glass info card perched directly above the active bottom card.
local infoCard = new("Frame", root, {
	Name = "InfoCard",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = xy(494, 520),
	Size = xy(332, 188),
	BackgroundColor3 = GLASS,
	BackgroundTransparency = 0.34,
	BorderSizePixel = 0,
	ZIndex = 4,
})
round(infoCard, 22)
stroke(infoCard, WHITE, 1.8, 0.48)
gradient(infoCard, ColorSequence.new(hex("5A544E"), hex("292522")), 90)
local infoScale = new("UIScale", infoCard, { Scale = 1 })

local cardTitle = text(infoCard, {
	Name = "Title",
	Position = xy(22, 16),
	Size = xy(212, 32),
	Text = "",
	TextSize = 23,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = WHITE,
	TextTruncate = Enum.TextTruncate.AtEnd,
})
new("UIStroke", cardTitle, { Color = hex("1A1614"), Thickness = 1.4, Transparency = 0.45 })

local diffBadge = new("Frame", infoCard, {
	Name = "DifficultyBadge",
	AnchorPoint = Vector2.new(1, 0),
	Position = xy(310, 20),
	Size = xy(0, 22),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundColor3 = hex("5BF2DA"),
	BackgroundTransparency = 0.15,
	BorderSizePixel = 0,
})
round(diffBadge, 11)
new("UIPadding", diffBadge, { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) })
local diffText = text(diffBadge, {
	Name = "Label",
	Size = xy(0, 22),
	AutomaticSize = Enum.AutomaticSize.X,
	Text = "",
	TextSize = 11,
	TextColor3 = hex("161A22"),
})

local loadingPill = new("Frame", root, {
	Name = "VistaLoading",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = xy(640, 38),
	Size = xy(0, 32),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundColor3 = hex("1B1E28"),
	BackgroundTransparency = 0.25,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 8,
})
round(loadingPill, 16)
stroke(loadingPill, WHITE, 1.2, 0.62)
new("UIPadding", loadingPill, { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) })
text(loadingPill, {
	Name = "Label",
	Size = xy(0, 32),
	AutomaticSize = Enum.AutomaticSize.X,
	Text = "Loading vista...",
	TextSize = 13,
	TextColor3 = CREAM,
})

local cardSub = text(infoCard, {
	Name = "Subtitle",
	Position = xy(22, 46),
	Size = xy(288, 22),
	Text = "",
	TextSize = 14,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = CREAM,
	TextTransparency = 0.1,
	TextTruncate = Enum.TextTruncate.AtEnd,
})

-- Three glowing medal badges (Bronze, Silver, Gold/Rainbow).
local medalRow = new("Frame", infoCard, {
	Name = "Medals",
	Position = xy(22, 74),
	Size = xy(288, 42),
	BackgroundTransparency = 1,
})
local medalDefs = {
	{ key = "Bronze", top = "EBA068", bot = "8C4A26", rim = "FFD0A3", star = "FFF0DC" },
	{ key = "Silver", top = "F2F6FA", bot = "7E8E9E", rim = "FFFFFF", star = "FFFFFF" },
	{ key = "Gold", top = "FFF08A", bot = "D88E1A", rim = "FFF7CE", star = "FFFFFF" },
}
local medals = {}
for i, def in medalDefs do
	local disc = new("Frame", medalRow, {
		Name = def.key,
		Position = xy((i - 1) * 44, 2),
		Size = xy(36, 36),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.68,
		BorderSizePixel = 0,
	})
	round(disc, 18)
	local rim = stroke(disc, hex(def.rim), 2.4, 0.72)
	local grad = gradient(disc, ColorSequence.new(hex(def.top), hex(def.bot)), 135)
	local star = text(disc, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = uv(0.5, 0.5),
		Size = xy(24, 24),
		Text = "\u{2605}",
		TextSize = 18,
		TextColor3 = hex(def.star),
		TextTransparency = 0.65,
	})
	medals[i] = { disc = disc, rim = rim, grad = grad, star = star, def = def }
end

local pbPill = new("Frame", medalRow, {
	Name = "PBPill",
	Position = xy(138, 6),
	Size = xy(0, 28),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundColor3 = WHITE,
	BackgroundTransparency = 0.86,
	BorderSizePixel = 0,
})
round(pbPill, 14)
stroke(pbPill, WHITE, 1.2, 0.65)
new("UIPadding", pbPill, { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 10) })
local pbText = text(pbPill, {
	Size = xy(0, 28),
	AutomaticSize = Enum.AutomaticSize.X,
	Text = "PB --:--.--",
	TextSize = 15,
	TextColor3 = CREAM,
})

local goldBadge = text(infoCard, {
	Name = "GoldCount",
	AnchorPoint = Vector2.new(1, 0),
	Position = xy(310, 128),
	Size = xy(120, 42),
	Text = "",
	TextSize = 14,
	TextXAlignment = Enum.TextXAlignment.Right,
	TextColor3 = GOLD_TOP,
})
new("UIStroke", goldBadge, { Color = PLUM, Thickness = 1.2, Transparency = 0.4 })

-- Bold glowing emerald-aqua PLAY / EXPLORE pill button.
local launch = new("TextButton", infoCard, {
	Name = "Play",
	Position = xy(22, 126),
	Size = xy(164, 46),
	Text = "",
	AutoButtonColor = false,
	BackgroundColor3 = WHITE,
	BorderSizePixel = 0,
})
round(launch, 23)
stroke(launch, hex("CFFFF6"), 2.4, 0.1)
gradient(launch, ColorSequence.new(AQUA, AQUA_DEEP), 90)
local launchGlow = new("Frame", launch, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 4),
	Size = UDim2.new(0.76, 0, 0, 5),
	BackgroundColor3 = WHITE,
	BackgroundTransparency = 0.46,
	BorderSizePixel = 0,
})
round(launchGlow, 3)
local launchText = text(launch, {
	Size = uv(1, 1),
	Text = "\u{25B6}  PLAY",
	TextSize = 22,
	TextColor3 = WHITE,
})
new("UIStroke", launchText, { Color = hex("105E61"), Thickness = 1.8, Transparency = 0.25 })
local launchScale = new("UIScale", launch, { Scale = 1 })
launch.MouseEnter:Connect(function() ease(launchScale, 0.16, { Scale = 1.055 }, Enum.EasingStyle.Back) end)
launch.MouseLeave:Connect(function() ease(launchScale, 0.16, { Scale = 1 }) end)

local statusText = text(infoCard, {
	Name = "Status",
	AnchorPoint = Vector2.new(1, 0),
	Position = xy(310, 152),
	Size = xy(128, 22),
	Text = "",
	TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Right,
	TextColor3 = hex("FFC6B0"),
})

-- Bottom horizontal 4-card flagship carousel.
local dock = new("Frame", root, {
	Name = "Carousel",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = xy(640, 694),
	Size = xy(1188, 158),
	BackgroundTransparency = 1,
})

local CARD_W, CARD_H, CARD_GAP = 278, 146, 24
local totalDockW = #flagships * CARD_W + math.max(0, #flagships - 1) * CARD_GAP
dock.Size = xy(totalDockW, 158)

local cards = {}
local cardCenters = {}
for i, entry in flagships do
	local cx = (i - 1) * (CARD_W + CARD_GAP) + CARD_W / 2
	cardCenters[i] = cx
	local btn = new("TextButton", dock, {
		Name = entry.id,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = xy(cx, 154),
		Size = xy(CARD_W, CARD_H),
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = hex("1D2229"),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 2,
	})
	round(btn, 16)
	local rim = stroke(btn, WHITE, 1.8, 0.52)
	local rimGrad = gradient(rim, ColorSequence.new(hex("FFF8CC"), AQUA), 45)
	rimGrad.Enabled = false

	local artLayer = new("Frame", btn, {
		Name = "Scene",
		Size = uv(1, 1),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
	})
	round(artLayer, 16)
	paintCardScene(artLayer, entry)

	local captionBar = new("Frame", btn, {
		Name = "Caption",
		AnchorPoint = Vector2.new(0, 1),
		Position = uv(0, 1),
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundColor3 = hex("14171A"),
		BackgroundTransparency = 0.28,
		BorderSizePixel = 0,
	})
	local titleLabel = text(captionBar, {
		Size = uv(1, 1),
		Text = entry.name,
		TextSize = 15,
		TextColor3 = WHITE,
	})
	new("UIStroke", titleLabel, { Color = hex("0F1215"), Thickness = 1.2, Transparency = 0.35 })

	local sc = new("UIScale", btn, { Scale = 1 })
	cards[i] = { button = btn, rim = rim, rimGrad = rimGrad, scale = sc, cx = cx }
end

local function layout()
	local size = gui.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then return end
	local sx = size.X / 1280
	local sy = size.Y / 720
	stageScale.Scale = math.clamp(math.min(sx, sy), 0.45, 1.65)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()

-- State.
local selected = 1
local pbs, found, goldenTotal, run = {}, {}, 0, nil
local allowed, orbiting, busy, skipPending, inGame = true, false, false, false, false
local focus, oldFov
local camCurPos, camCurLook, camTargetPos, camTargetLook
local camReady = false
local arrived = nil

local function formatPB(ms)
	return ("%02d:%02d.%02d"):format(ms // 60000, ms // 1000 % 60, ms // 10 % 100)
end

local function goldCount(prefix)
	if prefix == "" then return 0 end
	local n = 0
	for _, g in found do
		if type(g) == "string" and g:sub(1, #prefix) == prefix then
			n += 1
		end
	end
	return n
end

local function totalGoldFound()
	return #found
end

local function updateMedals(entry, pbMs)
	local m = Config.Medals and Config.Medals[entry.id]
	local earnedBronze = not entry.isHub and pbMs ~= nil and (not m or not m.Bronze or pbMs <= m.Bronze)
	local earnedSilver = not entry.isHub and pbMs ~= nil and (m and m.Silver and pbMs <= m.Silver)
	local earnedGold = not entry.isHub and pbMs ~= nil and (m and m.Gold and pbMs <= m.Gold)
	local earnedRainbow = not entry.isHub and pbMs ~= nil and (m and m.Rainbow and pbMs <= m.Rainbow)
	local states = { earnedBronze, earnedSilver, earnedGold or earnedRainbow }

	for i, item in medals do
		local lit = states[i] == true
		item.disc.BackgroundTransparency = if lit then 0.04 else 0.72
		item.rim.Transparency = if lit then 0 else 0.74
		item.star.TextTransparency = if lit then 0 else 0.68
		if i == 3 then
			if earnedRainbow then
				item.grad.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, hex("FF94F1")),
					ColorSequenceKeypoint.new(0.5, hex("84FFF1")),
					ColorSequenceKeypoint.new(1, hex("FFE678")),
				})
			else
				item.grad.Color = ColorSequence.new(hex(item.def.top), hex(item.def.bot))
			end
		end
	end
end

local DIFF_COLORS = {
	FEATURED = hex("FFD43F"),
	BEGINNER = hex("69F0AE"),
	HUB = hex("5BF2DA"),
	ADVANCED = hex("A5B8FF"),
	INTERMEDIATE = hex("A5B8FF"),
	MASTER = hex("FF8A75"),
}

local function update()
	local entry = flagships[selected]
	local pbMs = pbs[entry.id]
	allowed = not player:GetAttribute("InRound")
	cardTitle.Text = entry.name
	cardSub.Text = entry.subtitle
	diffText.Text = entry.difficulty
	diffBadge.BackgroundColor3 = DIFF_COLORS[entry.difficulty] or hex("5BF2DA")
	updateMedals(entry, pbMs)

	if entry.isHub then
		pbText.Text = "FREE ROAM"
		goldBadge.Text = ""
		launchText.Text = if allowed then "\u{25B6}  EXPLORE" else "IN ROUND"
	else
		pbText.Text = if pbMs then "PB " .. formatPB(pbMs) else "PB --:--.--"
		if run and run.mapId == entry.id then
			goldBadge.Text = ("RUN %d/%d"):format(run.count, run.total)
		elseif entry.goldPrefix ~= "" and entry.goldTotal > 0 then
			goldBadge.Text = ("GOLD %d/%d"):format(goldCount(entry.goldPrefix), entry.goldTotal)
		else
			goldBadge.Text = ""
		end
		launchText.Text = if allowed then "\u{25B6}  PLAY" else "IN ROUND"
	end

	statusText.Text = if allowed then "" else "Finish round first"
	local nFound = totalGoldFound()
	totalGoldLabel.Text = if goldenTotal > 0 then ("%d / %d"):format(nFound, goldenTotal) else tostring(nFound)
	closeBtn.Visible = inGame
end

local streamToken = 0
local function requestStream(pos)
	streamToken += 1
	local mine = streamToken
	loadingPill.Visible = true
	task.spawn(function()
		pcall(function() player:RequestStreamAroundAsync(pos, 5) end)
		if mine == streamToken then
			loadingPill.Visible = false
		end
	end)
end

local function selectFlagship(index, instant)
	selected = math.clamp(index, 1, #flagships)
	local entry = flagships[selected]
	camTargetPos = entry.camPos
	camTargetLook = entry.camLook
	if instant or not camReady then
		camCurPos = camTargetPos
		camCurLook = camTargetLook
		camReady = true
	end
	player:SetAttribute("PreviewLighting", entry.lighting)
	requestStream(entry.camLook)

	for i, c in cards do
		local active = i == selected
		c.rim.Thickness = if active then 3.2 else 1.8
		c.rim.Transparency = if active then 0.04 else 0.54
		c.rimGrad.Enabled = active
		c.button.ZIndex = if active then 5 else 2
		ease(c.scale, 0.24, { Scale = if active then 1.045 else 1 }, Enum.EasingStyle.Back)
		ease(c.button, 0.26, { Position = xy(c.cx, if active then 148 else 154) })
	end

	-- Glide floating frosted info card neatly above the selected card, clamped inside stage width.
	local dockLeft = 640 - totalDockW / 2
	local desiredX = dockLeft + cardCenters[selected]
	local clampedX = math.clamp(desiredX, 206, 1074)
	if instant then
		infoCard.Position = xy(clampedX, 514)
	else
		ease(infoCard, 0.34, { Position = xy(clampedX, 514) }, Enum.EasingStyle.Quint)
		infoScale.Scale = 0.96
		ease(infoScale, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	update()
end

for i, c in cards do
	c.button.MouseEnter:Connect(function()
		if i ~= selected then
			ease(c.scale, 0.16, { Scale = 1.03 }, Enum.EasingStyle.Back)
			c.rim.Transparency = 0.28
		end
	end)
	c.button.MouseLeave:Connect(function()
		if i ~= selected then
			ease(c.scale, 0.16, { Scale = 1 })
			c.rim.Transparency = 0.54
		end
	end)
	c.button.Activated:Connect(function()
		Sfx.cue("hoop", 1 + i * 0.04)
		selectFlagship(i, false)
	end)
end

-- Live 3D camera swoop + gentle orbit with subtle DepthOfField (FarIntensity <= 0.08).
local function stopOrbit()
	if not orbiting then return end
	orbiting = false
	player:SetAttribute("TitleOrbit", nil)
	player:SetAttribute("PreviewLighting", nil)
	Run:UnbindFromRenderStep("PeelTitleOrbit")
	if focus then
		focus:Destroy()
		focus = nil
	end
	local camera = workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = oldFov or 70
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then camera.CameraSubject = hum end
	end
end

local function startOrbit()
	if orbiting then return end
	orbiting = true
	local entry = flagships[selected]
	camTargetPos, camTargetLook = entry.camPos, entry.camLook
	camCurPos, camCurLook, camReady = camTargetPos, camTargetLook, true
	player:SetAttribute("TitleOrbit", true)
	player:SetAttribute("PreviewLighting", entry.lighting)
	requestStream(entry.camLook)
	focus = new("DepthOfFieldEffect", Lighting, {
		Name = "PeelTitleFocus",
		FocusDistance = 110,
		InFocusRadius = 85,
		FarIntensity = 0.06,
		NearIntensity = 0,
	})
	Run:BindToRenderStep("PeelTitleOrbit", Enum.RenderPriority.Camera.Value + 15, function(dt)
		local camera = workspace.CurrentCamera
		if not camera then return end
		oldFov = oldFov or camera.FieldOfView
		local reduced = player:GetAttribute("SetReducedMotion") == true
		local step = if reduced or not dt then 1 else math.clamp(dt * 4.5, 0, 1)
		camCurPos = camCurPos:Lerp(camTargetPos, step)
		camCurLook = camCurLook:Lerp(camTargetLook, step)
		local offset = camCurPos - camCurLook
		local horiz = math.sqrt(offset.X * offset.X + offset.Z * offset.Z)
		local baseAngle = math.atan2(offset.X, offset.Z)
		local sway = if reduced then 0 else 0.14 * math.sin(os.clock() * 0.14)
		local bob = if reduced then 0 else 1.8 * math.sin(os.clock() * 0.28)
		local eye = camCurLook + Vector3.new(horiz * math.sin(baseAngle + sway), offset.Y + bob, horiz * math.cos(baseAngle + sway))
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = 58
		camera.CFrame = CFrame.lookAt(eye, camCurLook)
	end)
end

-- Hide overlapping gameplay GUIs while the live flagship selector is open.
local hidden = {}
local gameplay = { HUD = true, PeelGrappleAim = true, GoldenCounter = true, PeelMenuBar = true, Onboarding = true, PeelPopTimer = true }
local function hideOverlay(item)
	if gui.Enabled and item:IsA("ScreenGui") and gameplay[item.Name] and item.Enabled then
		hidden[item] = true
		item.Enabled = false
	end
end
pg.ChildAdded:Connect(hideOverlay)

local function setVisible(open)
	gui.Enabled = open
	player:SetAttribute("WorldMenuOpen", open)
	if open then
		for _, item in pg:GetChildren() do hideOverlay(item) end
		local menuScript = script.Parent:FindFirstChild("Menu")
		local menuCmd = menuScript and menuScript:FindFirstChild("SetsCommand")
		if menuCmd and menuCmd:IsA("BindableEvent") then menuCmd:Fire("close") end
		layout()
		startOrbit()
		selectFlagship(selected, true)
		if not player:GetAttribute("SetReducedMotion") then
			logoScale.Scale = 0.4
			ease(logoScale, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
			for i, c in cards do
				ease(c.button, 0, { Position = xy(c.cx, 420) }) -- a tween, so it cancels the one select just started
				task.delay(0.07 * i, function() ease(c.button, 0.5, { Position = xy(c.cx, if i == selected then 148 else 154) }, Enum.EasingStyle.Back) end)
			end
		end
	else
		stopOrbit()
		for item in hidden do
			if item.Parent == pg then item.Enabled = true end
		end
		table.clear(hidden)
	end
end

local function dismiss()
	if busy then return end
	skipPending = false
	inGame = true
	setVisible(false)
end

local function openMenu()
	if busy or player:GetAttribute("Intro") then return end
	setVisible(true)
end

local function toggle()
	if busy then return end
	if gui.Enabled then
		dismiss()
	else
		openMenu()
	end
end

local wipe = new("Frame", gui, {
	Name = "Wipe",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = uv(0.5, 0.5),
	Size = xy(1, 1),
	BackgroundColor3 = CREAM,
	BorderSizePixel = 0,
	ZIndex = 20,
	Visible = false,
})
round(wipe, 10000)
gradient(wipe, ColorSequence.new(hex("DEFAFF"), hex("FFF3E3")), 90)

local function travel(id)
	if busy or player:GetAttribute("InRound") then return end
	local event = remotes:FindFirstChild("GoToCourse")
	if not event or not event:IsA("RemoteEvent") then return end
	busy, arrived = true, nil
	local radius = gui.AbsoluteSize.Magnitude * 1.12
	wipe.Visible = true
	ease(wipe, 0.36, { Size = xy(radius, radius) }, Enum.EasingStyle.Quart).Completed:Wait()
	event:FireServer(id)
	local deadline = os.clock() + 5
	repeat
		task.wait()
	until arrived == id or os.clock() > deadline
	local ok = arrived == id or id == "Lobby2"
	if ok then
		stopOrbit()
		inGame = true
	else
		statusText.Text = "Travel unavailable."
	end
	ease(wipe, 0.4, { Size = xy(1, 1) }, Enum.EasingStyle.Quart).Completed:Wait()
	wipe.Visible, busy = false, false
	if ok or skipPending then dismiss() end
end

local function launchSelected()
	if not allowed then
		Sfx.cue("denied")
		return
	end
	Sfx.cue("click")
	travel(flagships[selected].id)
end

launch.Activated:Connect(launchSelected)
closeBtn.Activated:Connect(function()
	Sfx.cue("click")
	dismiss()
end)
settingsBtn.Activated:Connect(function()
	Sfx.cue("click")
	dismiss()
	local menuScript = script.Parent:FindFirstChild("Menu")
	local cmd = menuScript and menuScript:FindFirstChild("MenuCommand")
	if cmd and cmd:IsA("BindableEvent") then cmd:Fire("open", "settings") end
end)

-- Allow Menu.client.luau to open/toggle the unified flagship selector.
local worldCmd = new("BindableEvent", script, { Name = "WorldMapCommand" })
worldCmd.Event:Connect(function(action)
	if action == "open" then
		openMenu()
	elseif action == "close" then
		dismiss()
	else
		toggle()
	end
end)

local function on(name, fn)
	task.spawn(function()
		local event = remotes:WaitForChild(name)
		event.OnClientEvent:Connect(function(data)
			fn(data)
			if gui.Enabled then update() end
		end)
		if name == "MenuState" then event:FireServer() end
		if name == "GoldenEvent" then event:FireServer("hello") end
	end)
end

on("MenuState", function(data)
	if type(data) ~= "table" or type(data.courses) ~= "table" then return end
	for _, course in data.courses do
		if course.mapId then pbs[course.mapId] = course.pbMs end
	end
end)

on("GoldenEvent", function(data)
	if type(data) ~= "table" then return end
	if type(data.found) == "table" then found = data.found end
	if tonumber(data.total) then goldenTotal = tonumber(data.total) end
end)

on("SpeedrunEvent", function(e)
	if type(e) ~= "table" then return end
	if e.kind == "started" then
		run = { mapId = e.mapId, count = 0, total = e.total }
	elseif e.kind == "banana" and run and run.mapId == e.mapId then
		run.count = e.count
	elseif e.kind == "cancelled" or e.kind == "finished" then
		run = nil
	end
end)

on("GoToCourse", function(id) arrived = id end)

player:GetAttributeChangedSignal("InRound"):Connect(update)
player:GetAttributeChangedSignal("SkipStartMenu"):Connect(function()
	if player:GetAttribute("SkipStartMenu") == true then
		if busy then
			skipPending = true
		else
			dismiss()
		end
	end
end)

Input.InputBegan:Connect(function(key, processed)
	if Input:GetFocusedTextBox() or busy then return end
	local k = key.KeyCode
	if not processed and k == Enum.KeyCode.M then
		toggle()
	elseif gui.Enabled and inGame and (k == Enum.KeyCode.ButtonB or (not processed and k == Enum.KeyCode.Escape)) then
		dismiss()
	elseif gui.Enabled and not processed and (k == Enum.KeyCode.Space or k == Enum.KeyCode.Return or k == Enum.KeyCode.KeypadEnter or k == Enum.KeyCode.ButtonA) then
		launchSelected()
	elseif gui.Enabled and not processed and (k == Enum.KeyCode.Left or k == Enum.KeyCode.DPadLeft) then
		selectFlagship((selected - 2) % #flagships + 1, false)
	elseif gui.Enabled and not processed and (k == Enum.KeyCode.Right or k == Enum.KeyCode.DPadRight) then
		selectFlagship(selected % #flagships + 1, false)
	end
end)

-- Intro.client decides how this visit starts (BootDone): "menu" = the live 3D showcase, "play" = already dropped into a world.
local bootAt = os.clock()
while player:GetAttribute("BootDone") == nil and os.clock() - bootAt < 60 do task.wait(0.05) end
if player:GetAttribute("BootDone") == "play" or player:GetAttribute("SkipStartMenu") == true then
	dismiss()
else
	setVisible(true)
end
