--!strict
-- Kevin's laptop (tag "Laptop"): a screen as big as a cinema and four keys you can jump on. The password is on a sticky note, because of
-- course it is. Type it and the folder opens: that is where the banana (attribute Banana) is. Parts: "Screen", "Key1".."Key4".
local Players = game:GetService("Players")
local Scripts = script.Parent.Parent
local Juice = require(Scripts:WaitForChild("Juice")) :: any
local Sfx = require(Scripts:WaitForChild("Sfx")) :: any
local Lock = require(Scripts:WaitForChild("BananaLock")) :: any
local PASSWORD = { 1, 2, 3, 1 }
local KEYS = { { "🍌", "FFD43F" }, { "🐵", "F2957A" }, { "💀", "B9C6FF" }, { "👑", "8FE3B0" } }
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

return {
	tags = { "Laptop" },
	attach = function(m: Instance, _tag: string, _F: any): any
		local screen = m:WaitForChild("Screen", 10) :: BasePart
		local gui = new("SurfaceGui", { Name = "Desktop", Face = Enum.NormalId.Front, CanvasSize = Vector2.new(1000, 640), LightInfluence = 0.55, Brightness = 1, ClipsDescendants = true }, screen)
		local wall = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1) }, gui)
		new("UIGradient", { Rotation = 60, Color = ColorSequence.new(hex("2B3A67"), hex("7B4B94")) }, wall)
		-- locked
		local login = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, wall)
		text("🐵", 130, "FFFFFF", UDim2.fromScale(0.5, 0.2), login)
		text("Kevin", 54, "FFFFFF", UDim2.fromScale(0.5, 0.4), login)
		local slots = {}
		for i = 1, #PASSWORD do
			local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, (i - 2.5) * 116, 0.6, 0), Size = UDim2.fromOffset(100, 100), BackgroundColor3 = hex("FFF7E6"), BackgroundTransparency = 0.82 }, login)
			new("UICorner", { CornerRadius = UDim.new(0, 22) }, f)
			new("UIStroke", { Color = hex("FFF7E6"), Thickness = 4, Transparency = 0.35 }, f)
			slots[i] = text("", 66, "FFFFFF", UDim2.fromScale(0.5, 0.5), f)
		end
		local word = text("Jump on the keys to type the password", 34, "E6DFF7", UDim2.fromScale(0.5, 0.82), login)
		local note = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.86, 0.24), Size = UDim2.fromOffset(210, 190), BackgroundColor3 = hex("FFE675"), Rotation = 7 }, login)
		text("my password", 30, "5A4A12", UDim2.fromScale(0.5, 0.2), note)
		local clue = ""
		for _, n in PASSWORD do clue ..= KEYS[n][1] end
		text(clue, 42, "5A4A12", UDim2.fromScale(0.5, 0.5), note)
		text("(secret!!)", 26, "5A4A12", UDim2.fromScale(0.5, 0.8), note)
		-- unlocked
		local desk = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, wall)
		for i, f in { { "📁", "bananas" }, { "📁", "more bananas" }, { "🎮", "touch_grass.exe" }, { "🗑", "aura" } } do
			text(f[1], 84, "FFFFFF", UDim2.fromScale(0.12, 0.02 + i * 0.2), desk)
			text(f[2], 24, "FFFFFF", UDim2.fromScale(0.12, 0.105 + i * 0.2), desk)
		end
		local win = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.6, 0.48), Size = UDim2.fromOffset(620, 400), BackgroundColor3 = hex("FFF7E6") }, desk)
		new("UICorner", { CornerRadius = UDim.new(0, 20) }, win)
		local bar = new("Frame", { Size = UDim2.new(1, 0, 0, 56), BackgroundColor3 = hex("FFD43F") }, win)
		new("UICorner", { CornerRadius = UDim.new(0, 20) }, bar)
		text("definitely_homework.txt", 30, "4A3A10", UDim2.fromScale(0.5, 0.5), bar)
		text("🍌", 170, "FFFFFF", UDim2.fromScale(0.5, 0.5), win)
		text("ok you got me. take it.", 36, "4A3A10", UDim2.fromScale(0.5, 0.86), win)

		local keys = {}
		for i, k in KEYS do
			local part = m:WaitForChild("Key" .. i, 10) :: BasePart
			local top = new("SurfaceGui", { Name = "Cap", Face = Enum.NormalId.Top, CanvasSize = Vector2.new(200, 200), LightInfluence = 1 }, part)
			text(k[1], 130, "FFFFFF", UDim2.fromScale(0.5, 0.5), top)
			part.Color = hex(k[2])
			keys[i] = { part = part, base = part.CFrame, down = 0, on = false }
		end
		local s: any = { m = m, wall = wall, login = login, desk = desk, win = win, slots = slots, word = word, keys = keys, typed = {}, open = false, shake = 0, banana = Lock.find(m, m:GetAttribute("Banana") :: any), wipeAt = math.huge }
		local function reset()
			table.clear(s.typed)
			s.open, login.Visible, desk.Visible = false, true, false
			s.word.Text, s.word.TextColor3 = "Jump on the keys to type the password", hex("E6DFF7")
			for _, l in slots do l.Text = "" end
			Lock.set(s.banana, true)
		end
		reset()
		Players.LocalPlayer:GetAttributeChangedSignal("InCourse"):Connect(reset)
		Juice.ResetFired.Event:Connect(reset)
		return s
	end,
	step = function(s: any, now: number, dt: number, F: any)
		for i, k in s.keys do
			local on = F.floor == k.part
			k.down += ((if on then 1 else 0) - k.down) * (1 - math.exp(-24 * dt))
			local cf = k.base - Vector3.yAxis * 0.55 * k.down
			if on and F.root then F.shift(cf.Position - k.part.Position) end
			k.part.CFrame = cf
			if on and not k.on and not s.open and s.wipeAt == math.huge then
				table.insert(s.typed, i)
				s.slots[#s.typed].Text = KEYS[i][1]
				Sfx.cue("key", 0.9 + i * 0.12)
				if #s.typed == #PASSWORD then
					local right = true
					for n, want in PASSWORD do right = right and s.typed[n] == want end
					if right then
						s.open, s.login.Visible, s.desk.Visible = true, false, true
						s.win.Size = UDim2.fromOffset(60, 40)
						s.win:TweenSize(UDim2.fromOffset(620, 400), Enum.EasingDirection.Out, Enum.EasingStyle.Back, 0.4, true)
						Lock.free(s.banana, "HACKED!")
					else
						s.word.Text, s.word.TextColor3 = "WRONG. it is literally on the note.", hex("FF9A8A")
						s.shake, s.wipeAt = 1, now + 0.9
						Sfx.cue("nope")
					end
				end
			end
			k.on = on
		end
		if now > s.wipeAt then
			s.wipeAt = math.huge
			table.clear(s.typed)
			for _, l in s.slots do l.Text = "" end
		end
		s.shake *= math.exp(-5 * dt)
		s.wall.Position = UDim2.fromOffset(math.sin(now * 60) * 18 * s.shake, 0)
	end,
}
