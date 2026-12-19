--!strict
-- Kevin's laptop (tag "Laptop"): a real keyboard, every key the size of a doormat. Jump on the letters to type his password (it is on the
-- sticky note); he is the kind of person who uses one that short. Right, and the screen turns into a way in: the 2D stage built on it
-- (attribute Stage = its name in the map) opens, and that is where the bunch is guarded. Parts: "Screen", one "Key_<X>" per key.
-- The game on the screen is drawn ON the screen (gameView): it is a screen, so it is flat (owner, 2026-12-19: "more 2D than the others").
-- The map's "Pixel" blocks stay hidden; the stage gets attribute Flat, and Stage2D paints runner and minis one colour each.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local Scripts = script.Parent.Parent
local Juice = require(Scripts:WaitForChild("Juice")) :: any
local Sfx = require(Scripts:WaitForChild("Sfx")) :: any
local Lock = require(Scripts:WaitForChild("BananaLock")) :: any
local PASSWORD = "MONKE"
local FONT = Enum.Font.FredokaOne
local hex = Color3.fromHex

local function new(class: string, props: { [string]: any }, parent: Instance): any
	local o = Instance.new(class) :: any
	if o:IsA("GuiObject") then o.BorderSizePixel = 0 end
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local function text(str: string, size: number, color: string, pos: UDim2, parent: Instance): TextLabel
	return new("TextLabel", { Text = str, TextSize = size, TextColor3 = hex(color), Font = FONT, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.fromOffset(900, size + 10) }, parent)
end

-- BANANA.EXE. Everything is placed in the stage's own units (FeatureLib/Stage2D: x grows to the LEFT of the screen), read from the same
-- Items list the physics uses, so the picture cannot drift from what you stand on.
local function gameView(gui: SurfaceGui, screen: BasePart, stage: Instance?): (Frame, { Frame })
	local g = new("Frame", { Name = "Game", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), Visible = false, ClipsDescendants = true }, gui)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(hex("1D2158"), hex("0C0D22")) }, g)
	local sx, sy = gui.CanvasSize.X / screen.Size.X, gui.CanvasSize.Y / screen.Size.Y -- canvas pixels per stud
	local function rect(x: number, y: number, w: number, h: number, color: string, props: { [string]: any }?): Frame
		local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(gui.CanvasSize.X / 2 - x * sx, gui.CanvasSize.Y / 2 - y * sy), Size = UDim2.fromOffset(w * sx, h * sy), BackgroundColor3 = hex(color) }, g)
		if props then for k, v in props do (f :: any)[k] = v end end
		return f
	end
	local function word(str: string, x: number, y: number, w: number, h: number, color: string): TextLabel
		local l = text(str, 20, color, UDim2.fromOffset(gui.CanvasSize.X / 2 - x * sx, gui.CanvasSize.Y / 2 - y * sy), g)
		l.Font, l.TextScaled, l.Size = Enum.Font.Arcade, true, UDim2.fromOffset(w * sx, h * sy)
		return l
	end
	word("BANANA.EXE", 0, 5.4, 30, 3.4, "2A2F6B") -- the title, low in the wallpaper
	for i = -3, 3 do rect(i * 6, 0, 0.1, 27.6, "262B63") end
	for i = -2, 2 do rect(0, i * 5, 42.8, 0.1, "262B63") end
	local stars, rng = {}, Random.new(7)
	for i = 1, 28 do
		local d = if i % 4 == 0 then 0.24 else 0.14
		stars[i] = rect(rng:NextNumber(-20, 20), rng:NextNumber(-11, 11), d, d, "FFF7E6", { BackgroundTransparency = 0.5 })
	end
	local items: { any } = if stage then HttpService:JSONDecode(tostring(stage:GetAttribute("Items"))) else {}
	for _, it in items do
		if it.kind == "solid" then
			local b = rect(it.x, it.y, it.w, it.h, "3A4BB8")
			new("UIStroke", { Color = hex("12131C"), Thickness = 3 }, b)
			local lit = if it.y > 5 then 1 else 0 -- the lit edge faces the middle of the screen: gravity flips, you stand on both sides
			new("Frame", { AnchorPoint = Vector2.new(0, lit), Position = UDim2.fromScale(0, lit), Size = UDim2.new(1, 0, 0, 7), BackgroundColor3 = hex("5BF2DA") }, b)
			new("Frame", { AnchorPoint = Vector2.new(0, 1 - lit), Position = UDim2.fromScale(0, 1 - lit), Size = UDim2.new(1, 0, 0, 7), BackgroundColor3 = hex("2A3690") }, b)
		elseif it.kind == "hazard" then
			local inward = if it.y > 0 then -1 else 1
			rect(it.x, it.y - inward * 0.2, it.w, 0.7, "8E2147")
			for k = -14, 14 do rect(k * 1.5, it.y + inward * 0.5, 1.05, 1.05, "FF4F7B", { Rotation = 45 }) end
		end
	end
	local function door(at: any, color: string, label: string) -- in, and out: where the map's two pads stood
		if typeof(at) ~= "Vector2" then return end
		rect(at.X, -9.6, 3.6, 2.6, color)
		rect(at.X, -8.1, 4.6, 1, color)
		word(label, at.X, -5.2, 6, 1.5, color)
	end
	door(stage and stage:GetAttribute("Entry"), "8EDB4A", "IN")
	door(stage and stage:GetAttribute("Exit"), "FFD43F", "OUT")
	for i = 0, gui.CanvasSize.Y // 10 do -- scan lines, over everything drawn on the glass
		new("Frame", { Position = UDim2.fromOffset(0, i * 10), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.84, ZIndex = 5 }, g)
	end
	return g, stars
end

return {
	tags = { "Laptop" },
	attach = function(m: Instance, _tag: string, _F: any): any
		local screen = m:WaitForChild("Screen", 10) :: BasePart
		local gui = new("SurfaceGui", { Name = "Desktop", Face = Enum.NormalId.Front, CanvasSize = Vector2.new(1000, 640), LightInfluence = 0.4, Brightness = 1, ClipsDescendants = true }, screen)
		local wall = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1) }, gui)
		new("UIGradient", { Rotation = 60, Color = ColorSequence.new(hex("2B3A67"), hex("7B4B94")) }, wall)
		text("🐵", 120, "FFFFFF", UDim2.fromScale(0.5, 0.18), wall)
		text("Kevin", 50, "FFFFFF", UDim2.fromScale(0.5, 0.37), wall)
		local slots = {}
		for i = 1, #PASSWORD do
			local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, (i - (#PASSWORD + 1) / 2) * 104, 0.57, 0), Size = UDim2.fromOffset(90, 90), BackgroundColor3 = hex("FFF7E6"), BackgroundTransparency = 0.82 }, wall)
			new("UICorner", { CornerRadius = UDim.new(0, 20) }, f)
			new("UIStroke", { Color = hex("FFF7E6"), Thickness = 4, Transparency = 0.35 }, f)
			slots[i] = text("", 60, "FFFFFF", UDim2.fromScale(0.5, 0.5), f)
		end
		local word = text("jump on a key to type it", 34, "E6DFF7", UDim2.fromScale(0.5, 0.8), wall)
		local note = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.86, 0.25), Size = UDim2.fromOffset(220, 190), BackgroundColor3 = hex("FFE675"), Rotation = 7 }, wall)
		text("my password", 30, "5A4A12", UDim2.fromScale(0.5, 0.2), note)
		text(PASSWORD, 54, "5A4A12", UDim2.fromScale(0.5, 0.52), note)
		text("(secret!!)", 26, "5A4A12", UDim2.fromScale(0.5, 0.82), note)

		local keys = {}
		for _, part in m:GetChildren() do
			local letter = string.match(part.Name, "^Key_(.+)$")
			if letter and part:IsA("Model") then
				local cap = part:FindFirstChild("Body") :: BasePart
				local top = new("SurfaceGui", { Name = "Cap", Face = Enum.NormalId.Top, CanvasSize = Vector2.new(120, 120), LightInfluence = 1 }, cap)
				text(if #letter == 1 then letter else "", 84, "3A4050", UDim2.fromScale(0.5, 0.5), top).Rotation = -90
				table.insert(keys, { m = part, cap = cap, letter = letter, base = part:GetPivot(), down = 0, on = false, glow = 0, bad = 0 })
			end
		end
		local map = Lock.mapOf(m)
		local stage = map and map:FindFirstChild(tostring(m:GetAttribute("Stage")), true)
		if stage then stage:SetAttribute("Flat", true) end
		local play, stars = gameView(gui, screen, stage)
		local s: any = { m = m, wall = wall, gui = gui, slots = slots, word = word, keys = keys, at = 1, open = false, shake = 0, idle = 0, stage = stage, play = play, stars = stars }
		local function reset()
			s.at, s.open = 1, false
			wall.Visible, play.Visible, gui.LightInfluence, gui.Brightness = true, false, 0.4, 1
			word.Text, word.TextColor3 = "jump on a key to type it", hex("E6DFF7")
			for _, l in slots do l.Text = "" end
			if stage then
				stage:SetAttribute("Closed", true)
				for _, d in stage:GetDescendants() do if d:IsA("BasePart") then d.LocalTransparencyModifier = 1 end end
			end
		end
		s.reset = reset
		task.defer(reset)
		Players.LocalPlayer:GetAttributeChangedSignal("InCourse"):Connect(reset)
		Juice.ResetFired.Event:Connect(reset)
		return s
	end,
	step = function(s: any, now: number, dt: number, F: any)
		local near = F.root and (F.root.Position - s.m:GetPivot().Position).Magnitude < 42
		s.idle = if near and not s.open then s.idle + dt else 0
		local want = string.sub(PASSWORD, s.at, s.at)
		for _, k in s.keys do
			local on = F.floor ~= nil and F.floor:IsDescendantOf(k.m)
			k.down += ((if on then 1 else 0) - k.down) * (1 - math.exp(-26 * dt))
			local cf = k.base * CFrame.new(0, -0.6 * k.down, 0)
			if on and F.root then F.shift(cf.Position - k.m:GetPivot().Position) end
			if math.abs(k.down) > 0.01 or k.on then k.m:PivotTo(cf) end
			if on and not k.on then
				Sfx.cue("key", 0.8 + (string.byte(k.letter) % 13) * 0.05)
				if F.fallVy < -9 and not s.open then -- landed on it; strolling over the keyboard types nothing
					s.idle = 0
					if k.letter == want then
						s.slots[s.at].Text = want
						s.at += 1
						k.glow = 1
						Sfx.playScale(s.at)
						if s.at > #PASSWORD then
							s.open = true
							s.wall.Visible, s.play.Visible, s.gui.LightInfluence, s.gui.Brightness = false, true, 0, 1.4 -- a lit screen, whatever the room's lamp does
							Sfx.cue("win")
							F.callout("HACKED! JUMP INTO THE SCREEN", Color3.fromHex("5BF2DA"))
							if s.stage then
								s.stage:SetAttribute("Closed", nil)
								for _, d in s.stage:GetDescendants() do if d:IsA("BasePart") then d.LocalTransparencyModifier = if d.Name == "Pixel" then 1 else 0 end end -- the blocks are on the glass now
							end
						end
					else
						k.bad = 1
						s.shake = 1
						s.word.Text, s.word.TextColor3 = "wrong. it is LITERALLY on the note.", hex("FF9A8A")
						Sfx.cue("nope")
					end
				end
			end
			k.on = on
			k.glow *= math.exp(-2 * dt)
			k.bad *= math.exp(-4 * dt)
			local help = if not s.open and s.idle > 7 and k.letter == want then 0.5 + 0.5 * math.sin(now * 5) else 0 -- stuck for a while: the key you need breathes
			k.cap.Color = hex("F4F1EA"):Lerp(hex("FFD43F"), math.max(k.glow, help)):Lerp(hex("FF7A70"), k.bad)
		end
		if s.open then for i, st in s.stars do st.BackgroundTransparency = 0.5 + 0.35 * math.sin(now * (1.3 + i % 5 * 0.4) + i) end end
		s.shake *= math.exp(-5 * dt)
		s.wall.Position = UDim2.fromOffset(math.sin(now * 60) * 18 * s.shake, 0)
	end,
}
