-- Cinematic front door and reusable world picker. The server owns every unlock.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local Tween = game:GetService("TweenService")
local Input = game:GetService("UserInputService")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local remotes = RS:WaitForChild("Remotes")
local Config = require(RS:WaitForChild("Shared"):WaitForChild("Config"))
local Sets = require(RS.Shared:WaitForChild("Sets"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))
local images = Config.WorldMap.Images
local hex, xy, uv = Color3.fromHex, UDim2.fromOffset, UDim2.fromScale
local cream, plum, coral, aqua = hex("FFF2DA"), hex("52334D"), hex("F48169"), hex("75FFF4")
local worlds = {
	{
		key = "peelhaven",
		name = "Peelhaven Sky Village",
		x = 151,
		y = 510,
		tint = "F68C72",
		top = "A9CA71",
		icon = "\u{2600}",
		tags = "WALL RUN    /    SLING",
		courses = {
			{ "ApexGauntlet", "Apex Sky-Gauntlet (Hard)", 5, "APEX_", 5 },
			{ "KiteRun", "Kite Run 2.0", 3 },
			{ "LanternRooftops", "Lantern Rooftops", 4 },
			{ "FeatureGym", "Kinetic Training Yard", 1 },
			{ "Lobby2", "Free Roam Lobby", 1 },
		},
	},
	{
		key = "vinewild",
		name = "Vinewild Canopy",
		x = 458,
		y = 511,
		tint = "45B98A",
		top = "9EDA60",
		icon = "\u{273f}",
		tags = "VINE SWING    /    WATER DASH",
		courses = {
			{ "VinewildCanopy", "Vinewild Canopy Forest", 3, "VW_", 4 },
		},
	},
	{
		key = "dunewake",
		name = "Dunewake Bazaar",
		x = 255,
		y = 313,
		tint = "E99160",
		top = "FFD693",
		icon = "\u{263c}",
		tags = "DUNE SLIDE    /    VAULT",
		courses = {},
	},
	{
		key = "stormkeep",
		name = "Stormkeep Spire",
		x = 455,
		y = 151,
		tint = "737FA8",
		top = "B4B8D9",
		icon = "\u{2666}",
		tags = "DRAWBRIDGE    /    CRUSHER",
		courses = {
			{ "Stormkeep", "Stormkeep Spire Castle \u{2014} Exterior to Summit", 4, "SK_", 3 },
		},
	},
	{
		key = "aurora",
		name = "Aurora Rift",
		x = 703,
		y = 381,
		tint = "63C6D8",
		top = "C9FAFF",
		icon = "\u{2744}",
		tags = "ICE LUGE    /    HOT SPRINGS",
		courses = {
			{ "Frostpeel", "Aurora Rift \u{2014} Glacier & Hot-Springs", 4, "FP_", 3 },
		},
	},
	{
		key = "flickerweave",
		name = "The Flickerweave",
		x = 739,
		y = 115,
		tint = "B186DC",
		top = "F3C8FC",
		icon = "\u{2726}",
		tags = "BEAT BLOCK    /    PHASE",
		courses = {
			{ "Flickerweave", "The Flickerweave \u{2014} Cosmic Loom", 5, "FW_", 3 },
		},
	},
}
for i = 1, 3 do
	for j, rep in Sets.Sets[i].reps do
		table.insert(
			worlds[i].courses,
			{ rep.map, ("Rep %02d  /  %s"):format(j, rep.name), math.clamp(math.ceil(rep.difficulty / 15), 1, 5), nil, nil, j }
		)
	end
end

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
	return new(
		"UIStroke",
		item,
		{ Color = color, Thickness = width, Transparency = alpha or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }
	)
end
local function shade(item, a, b, angle) new("UIGradient", item, { Color = ColorSequence.new(a, b), Rotation = angle or 90 }) end
local function box(parent, x, y, w, h, color, r)
	local f = new("Frame", parent, {
		AnchorPoint = Vector2.one / 2,
		Position = xy(x, y),
		Size = xy(w, h),
		BorderSizePixel = 0,
		BackgroundColor3 = color or cream,
		BackgroundTransparency = if color then 0 else 1,
	})
	if r then round(f, r) end
	return f
end
local function label(parent, text, x, y, w, h, size, color)
	return new("TextLabel", parent, {
		AnchorPoint = Vector2.one / 2,
		Position = xy(x, y),
		Size = xy(w, h),
		Text = text,
		TextSize = size,
		TextColor3 = color or plum,
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		TextWrapped = true,
	})
end
local function button(parent, text, x, y, w, h, primary)
	local b = new("TextButton", parent, {
		AnchorPoint = Vector2.one / 2,
		Position = xy(x, y),
		Size = xy(w, h),
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	})
	round(b, math.floor(h / 2))
	stroke(b, if primary then hex("226F80") else hex("FFF9EF"), 3)
	shade(b, if primary then hex("72ECDB") else hex("FFFDF3"), if primary then hex("1592A7") else hex("F6DDBD"))
	local glint = box(b, w / 2, 6, w * 0.75, 4, Color3.new(1, 1, 1), 4)
	glint.BackgroundTransparency = 0.48
	local caption = label(b, text, w / 2, h / 2, w - 10, h - 5, math.min(28, h * 0.46), if primary then Color3.new(1, 1, 1) else plum)
	if primary then
		caption.TextStrokeColor3, caption.TextStrokeTransparency = hex("256279"), 0.35
	end
	local scale = new("UIScale", b, { Scale = 1 })
	b.MouseEnter:Connect(function() ease(scale, 0.19, { Scale = 1.045 }, Enum.EasingStyle.Back) end)
	b.MouseLeave:Connect(function() ease(scale, 0.18, { Scale = 1 }) end)
	b.Activated:Connect(function()
		scale.Scale = 0.93
		ease(scale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		Sfx.cue("click")
	end)
	return b, caption
end
local gui = new("ScreenGui", pg, {
	Name = "PeelStart",
	DisplayOrder = 40,
	ResetOnSpawn = false,
	ScreenInsets = Enum.ScreenInsets.None,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Enabled = false,
})
local Scrim = new("TextButton", gui, {
	Name = "Scrim",
	Size = uv(1, 1),
	Text = "",
	Selectable = false,
	AutoButtonColor = false,
	BackgroundColor3 = hex("201633"),
	BackgroundTransparency = 0.72,
	Modal = true,
})
local top = new(
	"ScreenGui",
	pg,
	{ Name = "WorldButton", ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets, DisplayOrder = 9, ResetOnSpawn = false }
)
local worldButton = button(top, "WORLD", 0, 0, 104, 39, true)
worldButton.Name = "World"
worldButton.Position = UDim2.new(1, -60, 0.5, 0)
local title = box(Scrim, 0, 0, 640, 570)
title.Position = uv(0.5, 0.52)
local titleScale = new("UIScale", title, { Scale = 1 })
local function emblem(parent, x, y, scale)
	local base = box(parent, x, y, 540, 132, hex("713E56"), 62)
	new("UIScale", base, { Scale = scale })
	stroke(base, hex("FCEBBE"), 6)
	local enamel = box(base, 270, 61, 528, 117, cream, 58)
	shade(enamel, hex("FFFFFF"), hex("F8C496"))
	local word = label(base, "PEEL   OUT", 270, 62, 524, 104, 91, hex("FF8161"))
	word.TextStrokeTransparency, word.TextStrokeColor3 = 0, plum
	local fruit = label(base, "\u{2605}", 278, 61, 80, 104, 62, hex("F8B440"))
	fruit.Rotation, fruit.TextStrokeTransparency, fruit.TextStrokeColor3 = -14, 0, plum
end
emblem(title, 320, 104, 1)
local pick = button(title, "WORLD MAP", 320, 267, 386, 72, true)
local roam = button(title, "FREE ROAM", 320, 360, 340, 62)
local train = button(title, "TRAINING YARD", 320, 440, 340, 62)
label(title, "SPACE   /   ENTER     TO PLAY", 320, 525, 420, 35, 20, cream)
local backdrop = new("Frame", Scrim, { Size = uv(1, 1), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), Visible = false })
shade(backdrop, hex("17183F"), hex("8277B2"), 78)
local dust = {}
local rng = Random.new(672)
for i = 1, 98 do
	local x, y = rng:NextNumber(), rng:NextNumber()
	local star = label(
		backdrop,
		if i % 7 == 0 then "\u{2726}" else "\u{2022}",
		0,
		0,
		24,
		24,
		rng:NextInteger(10, 22),
		if i % 3 == 0 then aqua else cream
	)
	star.Position = uv(x, y)
	table.insert(dust, { star, x, y })
end
for i = 1, 8 do
	local x, y = rng:NextNumber(), 0.2 + i * 0.1
	local cloud = box(backdrop, 0, 0, 270, 65)
	for j = 1, 5 do
		local puff = box(cloud, j * 47, 38 - math.sin(j * 0.9) * 20, 115, 62, hex("E5D5FF"), 52)
		puff.BackgroundTransparency = 0.92
	end
	table.insert(dust, { cloud, x, y, true })
end
local field = box(backdrop, 0, 0, 1300, 690)
field.Position = uv(0.5, 0.52)
local fit = new("UIScale", field, { Scale = 1 })
local islands = box(field, 450, 371, 900, 590)
local card = box(field, 1094, 376, 368, 580, cream, 35)
stroke(card, hex("FCEAD8"), 7)
stroke(box(card, 184, 290, 385, 597, nil, 40), hex("ECC1DA"), 4, 0.45)
shade(card, hex("FFFFFF"), hex("FFE7CE"))
local close = button(field, "CLOSE   \u{d7}", 1188, 39, 166, 42)
local home = button(field, "FREE ROAM", 975, 39, 184, 42)
emblem(field, 160, 47, 0.44)
local function layout()
	local size = gui.AbsoluteSize
	local portrait = size.X < size.Y * 1.15
	field.Size = if portrait then xy(920, 1360) else xy(1300, 690)
	fit.Scale = math.min(size.X / field.Size.X.Offset, size.Y * 0.92 / field.Size.Y.Offset)
	titleScale.Scale = math.min(size.X / 665, size.Y / 625)
	islands.Position = if portrait then xy(460, 383) else xy(450, 371)
	card.Position = if portrait then xy(460, 1025) else xy(1094, 376)
	home.Position = xy(if portrait then 581 else 975, 43)
	close.Position = xy(if portrait then 795 else 1188, 43)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()
-- A chain of short luminous chords follows a quadratic curve between islands.
for _, link in { { 1, 2, 82 }, { 2, 3, -44 }, { 3, 4, -50 }, { 4, 5, -75 }, { 4, 6, -35 }, { 2, 5, 85 } } do
	local a, b = worlds[link[1]], worlds[link[2]]
	local p, q = Vector2.new(a.x, a.y), Vector2.new(b.x, b.y)
	local previous = p
	for step = 1, 18 do
		local u = step / 18
		local at = p:Lerp(q, u) + Vector2.new(0, 4 * link[3] * u * (1 - u))
		local mid, dir = (previous + at) / 2, at - previous
		local glow = box(islands, mid.X, mid.Y, dir.Magnitude + 2, 10, aqua, 5)
		glow.BackgroundTransparency = 0.8
		glow.Rotation = math.deg(math.atan2(dir.Y, dir.X))
		local line = box(islands, mid.X, mid.Y, dir.Magnitude + 1, 3, cream, 2)
		line.Rotation = glow.Rotation
		if step == 9 then box(islands, at.X, at.Y, 12, 12, cream, 6) end
		previous = at
	end
end
local function art(parent, key)
	local uri = images[key]
	if not uri or uri == "" then return end
	local image =
		new("ImageLabel", parent, { Size = uv(1, 1), BackgroundTransparency = 1, Image = uri, ScaleType = Enum.ScaleType.Crop })
	round(image, 24)
end
-- Miniature silhouettes are also the offline artwork before the image upload.
local function miniature(parent, i)
	local w = worlds[i]
	local tint = hex(w.tint)
	local rock = box(parent, 100, 83, 137, 64, hex("89608A"), 31)
	shade(rock, cream, hex("644D78"))
	box(parent, 100, 68, 176, 49, hex(w.top), 30)
	for j = -1, 1 do
		local x = 100 + j * 44
		local y = 51 + math.abs(j) * 12
		if i == 2 or i == 6 or (i == 1 and j == 0) then
			box(parent, x, y - 6, 11, 42, hex("834F4C"), 5)
			box(parent, x, y - 29, 61, 42, tint, 27)
			box(parent, x - 9, y - 39, 32, 17, hex(w.top), 12)
		elseif i == 5 then
			local ice = box(parent, x, y - 10, 36, 66, hex("C2F4FF"), 9)
			ice.Rotation = j * 26
			shade(ice, cream, hex("4A9BBE"))
		else
			box(parent, x, y - 4, 33, 41, if i == 4 then tint else hex("F7BE88"), 4)
			box(parent, x, y - 25, 41, 18, if i == 4 then hex("515379") else tint, 8)
			box(parent, x, y, 11, 19, hex("633E58"), 6)
			box(parent, x + 9, y - 35, 3, 19, cream)
			box(parent, x + 17, y - 41, 15, 8, coral, 3)
		end
	end
	if i == 2 or i == 5 then box(parent, 115, 83, 22, 45, aqua, 9).Rotation = -14 end
	if i == 6 then label(parent, "\u{2726}", 101, 15, 60, 70, 58, cream) end
end
local nodes = {}
for i, w in worlds do
	local node = new("TextButton", islands, {
		Text = "",
		Name = w.key,
		Size = xy(200, 134),
		Position = xy(w.x, w.y),
		AnchorPoint = Vector2.one / 2,
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		ZIndex = 2,
	})
	local picture = box(node, 100, 57, 200, 118)
	miniature(picture, i)
	art(picture, w.key)
	local name = box(node, 100, 131, 214, 32, cream, 16)
	stroke(name, plum, 2, 0.4)
	label(name, string.upper(w.name), 107, 16, 210, 30, 17)
	nodes[i] = node
end
local halo = box(islands, 0, 0, 218, 118, nil, 58)
halo.ZIndex = 1
local ring = stroke(halo, aqua, 5)
local marker = box(islands, 0, 0, 48, 48, coral, 24)
marker.ZIndex = 4
stroke(marker, cream, 3)
local tip = box(marker, 24, 43, 21, 21, coral, 3)
tip.Rotation = 45
local jewel = box(marker, 24, 23, 34, 34, hex("269A9E"), 17)
label(jewel, "\u{2605}", 17, 16, 30, 30, 22, cream)
local banner = box(card, 184, 98, 336, 164, Color3.new(1, 1, 1), 23)
local badge = box(card, 184, 180, 125, 31, coral, 16)
local number = label(badge, "", 62, 15, 122, 30, 18, cream)
local heading = label(card, "", 184, 222, 344, 44, 26)
local stars = label(card, "", 184, 259, 334, 34, 25, hex("BA6738"))
local tags = label(card, "", 184, 294, 348, 29, 16, hex("9F4A50"))
local info = box(card, 184, 339, 330, 48, hex("F4DCC6"), 14)
local progress = label(info, "", 165, 24, 328, 46, 18)
local prev = button(card, "<", 38, 409, 45, 45)
local nextCourse = button(card, ">", 330, 409, 45, 45)
local pill = box(card, 184, 409, 232, 62, hex("E5F6EC"), 21)
local courseLabel = label(pill, "", 116, 31, 228, 58, 17)
local hint = label(card, "", 184, 467, 345, 40, 16, hex("8C5B68"))
local launch, launchText = button(card, "LAUNCH RUN  >", 184, 529, 325, 65, true)
local cardScale = new("UIScale", card, { Scale = 1 })
local selected, slot = 1, 1
local pbs, found, sets, run = {}, {}, {}, nil
local allowed = false
local function update()
	local w = worlds[selected]
	local item = w.courses[slot]
	local id, rep = item[1], item[6]
	local set = sets[selected]
	local state = rep and set and set.reps[rep]
	local pb = if state then state.pbMs elseif selected >= 4 then set and set.mapPB else pbs[id]
	local visit = id == "FeatureGym" or id == "Lobby2"
	allowed = not player:GetAttribute("InRound")
	local message = if #w.courses > 1 then ("COURSE  %d / %d"):format(slot, #w.courses) else "SUMMIT RUN"
	if not allowed then
		message = "Finish your round first"
	elseif rep and not (state and state.unlocked) then
		allowed = false
		message = if not set
			then "Loading progress..."
			elseif selected > 1 and not set.unlocked then "Clear " .. worlds[selected - 1].name
			else "Beat the previous rep"
	elseif selected >= 4 and not (set and set.unlocked and set.setMap == id) then
		allowed = false
		message = if not set
			then "Loading progress..."
			elseif not set.unlocked then "Clear " .. worlds[selected - 1].name
			else "Course unavailable"
	end
	heading.Text, number.Text = string.upper(w.name), "WORLD " .. selected
	courseLabel.Text, hint.Text = item[2], message
	prev.Visible, nextCourse.Visible = #w.courses > 1, #w.courses > 1
	stars.Text = if visit then "EXPLORE" else string.rep("\u{2605} ", item[3]) .. string.rep("\u{2606} ", 5 - item[3])
	tags.Text = if rep
		then string.upper(
			table.concat(Sets.Sets[selected].reps[rep].features, "  /  ", 1, math.min(3, #Sets.Sets[selected].reps[rep].features))
		)
		elseif id == "FeatureGym" then "KINETIC WING   /   TIDEWORKS"
		elseif id == "KiteRun" then "GLIDE    /    PINWHEEL"
		elseif id == "LanternRooftops" then "ROOFTOPS    /    RAILS"
		elseif id == "Lobby2" then "HEARTROOT    /    PLAZA"
		else w.tags
	local record = if pb then ("%02d:%02d.%02d"):format(pb // 60000, pb // 1000 % 60, pb // 10 % 100) else "--:--"
	local gold = 0
	if item[4] then
		for _, g in found do
			if g:sub(1, #item[4]) == item[4] then
				gold += 1
			end
		end
	end
	local tally = if run and run.mapId == id
		then ("RUN %d/%d"):format(run.count, run.total)
		elseif item[4] then ("GOLD %d/%d"):format(gold, item[5])
		elseif rep and set then ("REPS %d/%d"):format(set.beaten, #set.reps)
		elseif pb then "CLEARED"
		else "NEW RUN"
	progress.Text = if visit then "FREE ROAM   /   NO TIMER" else tally .. "     BEST " .. record
	launchText.Text = if not allowed then "LOCKED" elseif visit then "VISIT  >" else "LAUNCH RUN  >"
end
local function selectWorld(index, course)
	selected, slot = index, course
	local w = worlds[index]
	ease(halo, 0.32, { Position = xy(w.x, w.y - 12) })
	ease(marker, 0.46, { Position = xy(w.x, w.y - 88) }, Enum.EasingStyle.Back)
	banner:ClearAllChildren()
	round(banner, 23)
	shade(banner, hex(w.tint), hex("30274F"), 56)
	local sun = box(banner, 168, 81, 145, 145, hex(w.top), 75)
	sun.BackgroundTransparency = 0.64
	for j = 1, 9 do
		local dot = box(banner, 17 + j * 30, 35 + (j * 67) % 91, 6, 6, cream, 3)
		dot.BackgroundTransparency = 0.3
	end
	miniature(box(banner, 168, 91, 200, 118), index)
	label(banner, w.icon, 289, 49, 60, 63, 42, cream)
	art(banner, if w.courses[course][1] == "ApexGauntlet" and images.apex ~= "" then "apex" else w.key)
	cardScale.Scale = 0.95
	ease(cardScale, 0.38, { Scale = 1 }, Enum.EasingStyle.Back)
	update()
end
for i, node in nodes do
	node.Activated:Connect(function()
		Sfx.cue("hoop", 1 + i * 0.04)
		selectWorld(i, 1)
	end)
end
prev.Activated:Connect(function() selectWorld(selected, (slot - 2) % #worlds[selected].courses + 1) end)
nextCourse.Activated:Connect(function() selectWorld(selected, slot % #worlds[selected].courses + 1) end)
local origin = Vector3.new(6000, 200, 6000)
local orbiting, busy, skipPending = false, false, false
local focus, oldFov
local function stopOrbit()
	if not orbiting then return end
	orbiting = false
	player:SetAttribute("TitleOrbit", nil)
	Run:UnbindFromRenderStep("PeelTitleOrbit")
	if focus then focus:Destroy() end
	local camera = workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = oldFov or 70
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then camera.CameraSubject = hum end
	end
end
local function orbit()
	orbiting = true
	player:SetAttribute("TitleOrbit", true)
	task.spawn(function()
		pcall(function() player:RequestStreamAroundAsync(origin, 5) end)
	end)
	focus = new(
		"DepthOfFieldEffect",
		game:GetService("Lighting"),
		{ Name = "PeelTitleFocus", FocusDistance = 42, InFocusRadius = 30, FarIntensity = 0.25, NearIntensity = 0 }
	)
	Run:BindToRenderStep("PeelTitleOrbit", Enum.RenderPriority.Camera.Value + 15, function()
		local camera = workspace.CurrentCamera
		if not camera then return end
		oldFov = oldFov or camera.FieldOfView
		local a = if player:GetAttribute("SetReducedMotion") then 0.35 else 0.48 * math.sin(os.clock() * 0.075)
		local eye = origin + Vector3.new(120 * math.sin(a), 69 + 3 * math.sin(2 * a), 120 * math.cos(a))
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = 58
		camera.CFrame = CFrame.lookAt(eye, origin + Vector3.new(0, 28, 0))
	end)
end
local hidden = {}
local gameplay = { HUD = true, PeelGrappleAim = true, GoldenCounter = true, PeelMenuBar = true, Onboarding = true, PeelPopTimer = true }
local function hideOverlay(item)
	if gui.Enabled and item:IsA("ScreenGui") and gameplay[item.Name] and item.Enabled then
		hidden[item] = true
		item.Enabled = false
	end
end
pg.ChildAdded:Connect(hideOverlay)
local function show(mode)
	gui.Enabled, top.Enabled = mode ~= "closed", mode == "closed"
	title.Visible, backdrop.Visible = mode == "title", mode == "map"
	player:SetAttribute("WorldMenuOpen", gui.Enabled)
	if gui.Enabled then
		for _, item in pg:GetChildren() do hideOverlay(item) end
	else
		for item in hidden do
			if item.Parent == pg then item.Enabled = true end
		end
		table.clear(hidden)
	end
	if mode == "closed" then stopOrbit() end
	if mode == "map" then
		local oldMenu = script.Parent:FindFirstChild("Menu")
		local command = oldMenu and oldMenu:FindFirstChild("SetsCommand")
		if command and command:IsA("BindableEvent") then command:Fire("close") end
		layout()
		selectWorld(selected, slot)
		field.Position = uv(0.5, 0.58)
		ease(field, 0.42, { Position = uv(0.5, 0.52) })
	end
end
local function dismiss()
	if not busy then
		skipPending = false
		show("closed")
	end
end
local function toggle()
	if busy then return end
	if backdrop.Visible and gui.Enabled then
		dismiss()
	else
		show("map")
	end
end
local wipe = box(gui, 0, 0, 1, 1, cream, 10000)
wipe.Position, wipe.ZIndex, wipe.Visible = uv(0.5, 0.5), 10, false
shade(wipe, hex("DEFAFF"), hex("FFF3E3"))
local arrived = nil
local function travel(id, rep)
	if busy or player:GetAttribute("InRound") then return end
	local event = remotes:FindFirstChild(if rep then "GoToRep" else "GoToCourse")
	if not event or not event:IsA("RemoteEvent") then return end
	busy, arrived = true, nil
	local radius = gui.AbsoluteSize.Magnitude * 1.12
	wipe.Visible = true
	ease(wipe, 0.4, { Size = xy(radius, radius) }, Enum.EasingStyle.Quart).Completed:Wait()
	event:FireServer(id)
	local deadline = os.clock() + 5
	repeat
		task.wait()
	until arrived == id or os.clock() > deadline
	if arrived == id then
		stopOrbit()
		title.Visible, backdrop.Visible = false, false
	else
		show("map")
		hint.Text = "Travel unavailable. Try again."
	end
	ease(wipe, 0.44, { Size = xy(1, 1) }, Enum.EasingStyle.Quart).Completed:Wait()
	wipe.Visible, busy = false, false
	if arrived == id or skipPending then dismiss() end
end
pick.Activated:Connect(toggle)
worldButton.Activated:Connect(toggle)
close.Activated:Connect(dismiss)
roam.Activated:Connect(function() travel("Lobby2") end)
home.Activated:Connect(function() travel("Lobby2") end)
train.Activated:Connect(function() travel("FeatureGym") end)
launch.Activated:Connect(function()
	if not allowed then
		Sfx.cue("denied")
		return
	end
	local item = worlds[selected].courses[slot]
	travel(item[1], item[6] ~= nil)
end)
local function on(name, fn)
	task.spawn(function()
		local event = remotes:WaitForChild(name)
		event.OnClientEvent:Connect(function(data)
			fn(data)
			if gui.Enabled and backdrop.Visible then update() end
		end)
		-- A sibling UI can consume the initial state before this script loads.
		if name == "MenuState" or name == "SetsState" then event:FireServer() end
		if name == "GoldenEvent" then event:FireServer("hello") end
	end)
end
on("MenuState", function(data)
	for _, course in data.courses do
		pbs[course.mapId] = course.pbMs
	end
end)
on("SetsState", function(data) sets = data.sets end)
on("GoldenEvent", function(data) found = data.found end)
on("SpeedrunEvent", function(e)
	if e.kind == "started" then
		run = { mapId = e.mapId, count = 0, total = e.total }
	elseif e.kind == "banana" and run and run.mapId == e.mapId then
		run.count = e.count
	elseif e.kind == "cancelled" or e.kind == "finished" then
		run = nil
	end
end)
for _, name in { "GoToCourse", "GoToRep" } do
	on(name, function(id) arrived = id end)
end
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
	if
		gui.Enabled
		and (
			k == Enum.KeyCode.ButtonB
			or (not processed and k == Enum.KeyCode.Escape)
			or (title.Visible and not processed and (k == Enum.KeyCode.Space or k == Enum.KeyCode.Return or k == Enum.KeyCode.KeypadEnter))
		)
	then
		dismiss()
	elseif not processed and k == Enum.KeyCode.M then
		toggle()
	end
end)
local lastFrame = 0
Run.RenderStepped:Connect(function()
	if not gui.Enabled or not backdrop.Visible or player:GetAttribute("SetReducedMotion") then return end
	local t = os.clock()
	if t - lastFrame < 1 / 30 then return end
	lastFrame = t
	ring.Transparency = 0.26 + 0.22 * math.sin(t * 3.5)
	ring.Thickness = 5 + 1.4 * math.cos(t * 3.5)
	for j, d in dust do
		if d[4] then
			d[1].Position = uv((d[2] + t * 0.006) % 1.4 - 0.2, d[3])
		else
			d[1].Position = uv(d[2] + 0.005 * math.cos(t * 0.42 + j), d[3] + 0.008 * math.sin(t * 0.6 + j))
			d[1].TextTransparency = 0.38 + 0.32 * math.sin(t * 1.6 + j * 4)
		end
	end
end)
if player:GetAttribute("SkipStartMenu") == true then
	dismiss()
else
	show("title")
	orbit()
	title.Position = uv(0.5, 0.65)
	ease(title, 0.75, { Position = uv(0.5, 0.52) }, Enum.EasingStyle.Back)
end
