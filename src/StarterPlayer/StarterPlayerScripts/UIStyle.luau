--!strict
-- One look for every PEEL OUT screen (docs/art-revamp2/style.md, launch polish 2026-12-11): cream panels with a soft
-- lavender outline and a lavender drop shadow, Fredoka One everywhere, chunky buttons with a darker lip, ONE teal for
-- primary actions, gold ONLY for banana amounts. Used by Menu, Onboarding and the Pets hatch card.
local MarketplaceService = game:GetService("MarketplaceService")
local TweenService = game:GetService("TweenService")

local UI = {}

UI.FONT = Enum.Font.FredokaOne
UI.CREAM = Color3.fromHex("FFF4E0")
UI.CARD = Color3.fromHex("FFFBF4")
UI.PLUM = Color3.fromHex("5A4466")
UI.PLUM_SOFT = Color3.fromHex("8A6FB8")
UI.LAVENDER = Color3.fromHex("C9B8E8")
UI.LAVENDER_SOFT = Color3.fromHex("EEE7F8")
UI.SHADE = Color3.fromHex("7668B8")
UI.TEAL = Color3.fromHex("3FA59C")
UI.TEAL_DEEP = Color3.fromHex("25636E")
UI.MINT = Color3.fromHex("BFE8C8")
UI.GOLD = Color3.fromHex("FFC83D") -- banana amounts ONLY
UI.DOT = Color3.fromHex("FF5A6E")
UI.WHITE = Color3.new(1, 1, 1)

local QUICK = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- highlight (unused since the face went solid), face, lip, text, outline
type Style = { Color3 }
local STYLES: { [string]: Style } = {
	primary = { Color3.fromHex("5CBDB3"), UI.TEAL, UI.TEAL_DEEP, UI.WHITE, UI.TEAL_DEEP },
	secondary = { UI.WHITE, UI.LAVENDER_SOFT, UI.LAVENDER, UI.PLUM, UI.LAVENDER },
	success = { Color3.fromHex("DDF4E2"), UI.MINT, Color3.fromHex("8FCDA0"), UI.PLUM, Color3.fromHex("7DB88C") },
}

function UI.corner(o: Instance, radius: number?): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 12)
	c.Parent = o
	return c
end

function UI.stroke(o: Instance, color: Color3?, thickness: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = color or UI.LAVENDER
	s.Thickness = thickness or 2.5
	s.Parent = o
	return s
end

-- Soft lavender drop shadow drawn UNDER its parent: the ScreenGui must use ZIndexBehavior.Global, and the parent must
-- not hold a UIListLayout (put laid-out content in an inner frame).
function UI.shadow(o: GuiObject, radius: number, drop: number?)
	for i, layer in { { drop or 6, 0.55, 0 }, { (drop or 6) + 4, 0.82, 4 } } do
		local s = Instance.new("Frame")
		s.Name = "Shadow" .. i
		s.BackgroundColor3 = UI.SHADE
		s.BackgroundTransparency = layer[2]
		s.BorderSizePixel = 0
		s.AnchorPoint = Vector2.new(0.5, 0)
		s.Position = UDim2.new(0.5, 0, 0, layer[1])
		s.Size = UDim2.new(1, layer[3], 1, 0)
		s.ZIndex = o.ZIndex - 1
		UI.corner(s, radius + layer[3] / 2)
		s.Parent = o
	end
end

-- Cream panel: rounded, lavender outline, drop shadow.
function UI.surface(o: GuiObject, radius: number?)
	o.BackgroundColor3 = UI.CREAM
	o.BackgroundTransparency = 0
	o.BorderSizePixel = 0
	UI.corner(o, radius or 18)
	UI.stroke(o, UI.LAVENDER, 3)
	UI.shadow(o, radius or 18)
end

-- Chunky button: solid face -> darker lip at the bottom (a hard UIGradient step), outline, text lifted onto the face.
-- A UIGradient also tints the text, so it stays white over the face (text keeps its colour) and only multiplies the
-- lip down to the lip colour. Re-painting an existing button reuses its gradient / stroke / padding.
function UI.paint(b: GuiObject, style: string)
	local s = STYLES[style] or STYLES.secondary
	b.BackgroundColor3 = s[2]
	b.BackgroundTransparency = 0
	b.BorderSizePixel = 0
	local face, lip = s[2], s[3]
	local lipMul = Color3.new(
		math.min(1, lip.R / math.max(face.R, 1e-3)),
		math.min(1, lip.G / math.max(face.G, 1e-3)),
		math.min(1, lip.B / math.max(face.B, 1e-3))
	)
	local g = b:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, UI.WHITE),
		ColorSequenceKeypoint.new(0.83, UI.WHITE),
		ColorSequenceKeypoint.new(0.84, lipMul),
		ColorSequenceKeypoint.new(1, lipMul),
	})
	g.Parent = b
	local st = b:FindFirstChildOfClass("UIStroke") or UI.stroke(b)
	st.Color, st.Thickness, st.Transparency = s[5], 2, 0
	if b:IsA("TextButton") or b:IsA("TextLabel") then
		local t = b :: any
		t.TextColor3 = s[4]
		t.Font = UI.FONT
	end
	local p = b:FindFirstChildOfClass("UIPadding") or Instance.new("UIPadding")
	p.PaddingBottom = UDim.new(0, 5)
	p.Parent = b
end

-- What it costs this player, on a button or a label: Roblox's own answer (prices differ by region), never the number in Config. Until it is
-- in: "R$ ...". If Roblox does not say: BUY, and the purchase window has the last word.
local prices: { [string]: number } = {}
function UI.price(b: any, id: number, pass: boolean?)
	local key = (if pass then "pass" else "product") .. id
	b:SetAttribute("PriceOf", key)
	b.Text = if prices[key] then "R$ " .. prices[key] else "R$ ..."
	if prices[key] then
		return
	end
	task.spawn(function()
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfoAsync(id, if pass then Enum.InfoType.GamePass else Enum.InfoType.Product)
		end)
		if ok and type(info) == "table" and type(info.PriceInRobux) == "number" then
			prices[key] = info.PriceInRobux
		end
		if b:GetAttribute("PriceOf") == key then -- the button may be about something else by now
			b.Text = if prices[key] then "R$ " .. prices[key] else "BUY"
		end
	end)
end

-- Tab-bar style: no face until selected.
function UI.ghost(b: TextButton)
	b.BackgroundTransparency = 1
	b.TextColor3 = UI.PLUM
	local st = b:FindFirstChildOfClass("UIStroke")
	if st then
		st.Transparency = 1
	end
end

-- Gentle hover / press / gamepad-select scale.
function UI.feel(b: GuiButton)
	local sc = Instance.new("UIScale")
	sc.Parent = b
	local hover = false
	local function to(v: number)
		TweenService:Create(sc, QUICK, { Scale = v }):Play()
	end
	b.MouseEnter:Connect(function()
		hover = true
		to(1.05)
	end)
	b.MouseLeave:Connect(function()
		hover = false
		to(1)
	end)
	b.SelectionGained:Connect(function()
		to(1.05)
	end)
	b.SelectionLost:Connect(function()
		to(1)
	end)
	b.InputBegan:Connect(function(i: InputObject)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			to(0.93)
		end
	end)
	b.InputEnded:Connect(function(i: InputObject)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			to(if hover then 1.05 else 1)
		end
	end)
end

return UI
