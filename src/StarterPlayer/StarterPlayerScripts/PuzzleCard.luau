--!strict
-- The card that slides in while you are at a puzzle: its name, a row of slots that fill as you go, and a bar when time is running.
-- One card at a time (the last one touched); owners call show() as often as they like, hide() when the player is done or gone.
local Players = game:GetService("Players")
local Pop = require(script.Parent:WaitForChild("Pop")) :: any
local player = Players.LocalPlayer
local Card = {}
export type Slot = { text: string, color: Color3?, on: boolean }

local gui = Pop.screen("PuzzleCard", 8)
gui.Enabled = false
local card = Pop.new("Frame", { Name = "Card", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -150), Size = UDim2.fromOffset(120, 108) }, gui)
Pop.glass(card, 20, 0.12)
Pop.new("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }, card)
local title = Pop.text(card, "", 20, { Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 24), TextColor3 = Pop.GOLD })
local row = Pop.new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 38), Size = UDim2.fromOffset(0, 54), AutomaticSize = Enum.AutomaticSize.X }, card)
Pop.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, row)
local track = Pop.new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -7), Size = UDim2.new(1, 0, 0, 5), BackgroundColor3 = Pop.EDGE, Visible = false }, card)
Pop.round(track, 3)
local bar = Pop.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Pop.AQUA }, track)
Pop.round(bar, 3)

local owner: any = nil
local cells: { any } = {}
local out = true

function Card.owner(): any return owner end
-- time = share of the time left (nil = no clock)
function Card.show(who: any, name: string, slots: { Slot }, time: number?)
	if owner ~= who or #cells ~= #slots then
		for _, c in cells do c.f:Destroy() end
		table.clear(cells)
		for i in slots do
			local f = Pop.new("Frame", { Size = UDim2.fromOffset(54, 54), BackgroundColor3 = Pop.CARD, LayoutOrder = i }, row)
			Pop.round(f, 14)
			cells[i] = { f = f, edge = Pop.edge(f, Pop.EDGE, 2.5), l = Pop.text(f, "", 32, { Size = UDim2.fromScale(1, 1) }), s = Pop.new("UIScale", {}, f), on = false }
		end
	end
	owner = who
	title.Text = name
	card.Size = UDim2.fromOffset(math.max(#slots * 62 - 8, #name * 13) + 36, 108)
	for i, s in slots do
		local c = cells[i]
		c.l.Text = s.text
		if s.on ~= c.on then
			c.on = s.on
			if s.on then
				c.s.Scale = 1.5
				Pop.tween(c.s, 0.3, { Scale = 1 })
			end
		end
		c.f.BackgroundColor3 = if s.on then s.color or Pop.GOLD else Pop.CARD
		c.l.TextColor3 = if s.on then Pop.GLASS else Pop.SUB
		c.edge.Color = if s.on then Pop.WHITE else Pop.EDGE
	end
	track.Visible = time ~= nil
	if time then
		bar.Size = UDim2.fromScale(math.clamp(time, 0, 1), 1)
		bar.BackgroundColor3 = if time < 0.3 then Pop.CORAL else Pop.AQUA
	end
	if out then
		out, gui.Enabled = false, true
		Pop.tween(card, 0.35, { Position = UDim2.new(0.5, 0, 0, 62) })
	end
end
function Card.hide(who: any, delay: number?)
	if owner ~= who then return end
	owner = nil
	task.delay(delay or 0, function()
		if owner ~= nil then return end
		out = true
		Pop.tween(card, 0.25, { Position = UDim2.new(0.5, 0, 0, -150) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Once(function() if out then gui.Enabled = false end end)
	end)
end
player:GetAttributeChangedSignal("InCourse"):Connect(function() if owner then Card.hide(owner) end end)

return Card
