--!strict
-- Kevin's laptop (tag "Laptop"): a real keyboard, every key the size of a doormat. Jump on the letters to type his password (it is on the
-- sticky note); he is the kind of person who uses one that short. Right, and the screen turns into a way in: the 2D stage built on it
-- (attribute Stage = its name in the map) opens, and that is where the bunch is guarded. Parts: "Screen", one "Key_<X>" per key.
local Players = game:GetService("Players")
local Scripts = script.Parent.Parent
local Juice = require(Scripts:WaitForChild("Juice")) :: any
local Sfx = require(Scripts:WaitForChild("Sfx")) :: any
local Lock = require(Scripts:WaitForChild("BananaLock")) :: any
local Card = require(Scripts:WaitForChild("PuzzleCard")) :: any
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
				local l = text(if #letter == 1 then letter else "", 84, "3A4050", UDim2.fromScale(0.5, 0.5), top)
				table.insert(keys, { m = part, cap = cap, letter = letter, base = part:GetPivot(), down = 0, on = false, label = l, glow = 0, bad = 0 })
			end
		end
		local map = Lock.mapOf(m)
		local stage = map and map:FindFirstChild(tostring(m:GetAttribute("Stage")), true)
		local s: any = { m = m, wall = wall, gui = gui, slots = slots, word = word, keys = keys, at = 1, open = false, shake = 0, idle = 0, stage = stage }
		local function reset()
			s.at, s.open, gui.Enabled = 1, false, true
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
							s.open, s.gui.Enabled = true, false
							Sfx.cue("win")
							F.callout("HACKED! JUMP INTO THE SCREEN", Color3.fromHex("5BF2DA"))
							if s.stage then
								s.stage:SetAttribute("Closed", nil)
								for _, d in s.stage:GetDescendants() do if d:IsA("BasePart") then d.LocalTransparencyModifier = 0 end end
							end
							Card.hide(s, 1)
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
		if near and not s.open and not (s.stage and Lock.find(s.m, s.stage:GetAttribute("Banana")) and Lock.find(s.m, s.stage:GetAttribute("Banana")):GetAttribute("Ghost")) then
			local slots = {}
			for i = 1, #PASSWORD do slots[i] = { text = if i < s.at then string.sub(PASSWORD, i, i) else "•", on = i < s.at } end
			Card.show(s, "KEVIN'S PASSWORD", slots)
		elseif Card.owner() == s and not s.open then
			Card.hide(s)
		end
		s.shake *= math.exp(-5 * dt)
		s.wall.Position = UDim2.fromOffset(math.sin(now * 60) * 18 * s.shake, 0)
	end,
}
