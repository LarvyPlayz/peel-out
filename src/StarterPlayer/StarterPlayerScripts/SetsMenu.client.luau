--!strict
-- SETS browser (docs/ship/builder-sets.md): draws the body of Menu's SETS tab (Menu owns the panel, scrim, scale and
-- gamepad close) and the post-finish NEXT REP button. Server: SetService (SetsState S->C, GoToRep C->S).
-- Static set / rep data comes from Shared/Sets; the server sends only unlocks, PBs, medals and totals.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local Sets = require(ReplicatedStorage.Shared:WaitForChild("Sets")) :: any
local UI = require(script.Parent:WaitForChild("UIStyle"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))
local menu = script.Parent:WaitForChild("Menu")
local renderSets = menu:WaitForChild("RenderSets") :: BindableFunction
local setsCommand = menu:WaitForChild("SetsCommand") :: BindableEvent

local MEDAL_ICON: { [string]: string } = { Bronze = "🥉", Silver = "🥈", Gold = "🥇", Rainbow = "🌈" }
local NEXT_SHOW = 6 -- s the NEXT REP button stays up after a rep finish

local state: any = nil
local openSet: number? = nil -- nil = the six set cards; n = that set's rep grid
local index = Sets.index()
local maxDifficulty = 1e-6
for _, at in index do
	maxDifficulty = math.max(maxDifficulty, at.entry.difficulty)
end

local function fire(name: string, ...: any)
	local r = remotes:FindFirstChild(name)
	if r and r:IsA("RemoteEvent") then
		r:FireServer(...)
	end
end

local function onRemote(name: string, fn: (any) -> ())
	task.spawn(function() -- SetsState appears when SetService.Init runs, after this script starts
		(remotes:WaitForChild(name, math.huge) :: RemoteEvent).OnClientEvent:Connect(fn)
	end)
end

local function fmt(ms: number): string
	return string.format("%d:%02d.%03d", ms // 60000, (ms // 1000) % 60, ms % 1000)
end

local function label(parent: Instance, str: string, size: number, props: { [string]: any }?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = UI.FONT
	l.Text = str
	l.TextSize = size
	l.TextColor3 = UI.PLUM
	l.TextWrapped = true
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Size = UDim2.new(1, 0, 0, size + 8)
	for k, v in (props or {}) :: { [string]: any } do
		(l :: any)[k] = v
	end
	l.Parent = parent
	return l
end

-- Chunky UIStyle button; no onClick = a flat status tag (not selectable).
local function button(parent: Instance, text: string, style: string, onClick: (() -> ())?): TextButton
	local b = Instance.new("TextButton")
	b.Text = text
	b.TextSize = 18
	b.Size = UDim2.fromOffset(112, 44)
	b.AutoButtonColor = false
	b.Selectable = onClick ~= nil
	b.Active = onClick ~= nil
	UI.corner(b)
	UI.paint(b, style)
	if onClick then
		UI.feel(b)
		b.Activated:Connect(function()
			Sfx.cue("click")
			onClick()
		end)
	else
		local g = b:FindFirstChildOfClass("UIGradient")
		if g then
			g:Destroy()
		end
		b.BackgroundColor3 = UI.LAVENDER_SOFT
	end
	b.Parent = parent
	return b
end

local function card(parent: Instance, height: number, locked: boolean): Frame
	local f = Instance.new("Frame")
	f.BackgroundColor3 = if locked then UI.LAVENDER_SOFT else UI.CARD
	f.Size = UDim2.new(1, -8, 0, height)
	UI.corner(f, 14)
	UI.stroke(f, UI.LAVENDER, 2)
	f.Parent = parent
	return f
end

local function goRep(map: string)
	fire("GoToRep", map)
	setsCommand:Fire("close")
end

-- "Beat 15 reps of Set 1 or its finale" (finale with a minimum medal: "or Silver on its finale")
local function unlockHint(i: number): string
	local prev = Sets.Sets[i - 1]
	if #prev.reps == 0 and prev.finale then
		return "Clear " .. prev.district
	end
	local need = math.min(prev.unlockReps, math.max(#prev.reps, 1))
	local finale = if prev.finale
		then (if prev.finaleMedal then " or " .. prev.finaleMedal .. " on its finale" else " or its finale")
		else ""
	return `Beat {need} reps of {prev.name}{finale}`
end

local function setCard(root: Instance, i: number, s: any, st: any)
	local unlocked = st and st.unlocked == true
	local f = card(root, 112, not unlocked)
	local band = Instance.new("Frame")
	band.BackgroundColor3 = Color3.fromHex(s.color)
	band.BackgroundTransparency = if unlocked then 0 else 0.6
	band.Size = UDim2.new(0, 12, 1, -16)
	band.Position = UDim2.fromOffset(8, 8)
	UI.corner(band, 6)
	band.Parent = f
	local x = 30
	local soft = if unlocked then UI.PLUM_SOFT else UI.SHADE
	label(f, (if unlocked then "" else "🔒 ") .. s.name .. "  ·  " .. s.district, 21, {
		Position = UDim2.fromOffset(x, 6),
		Size = UDim2.new(1, -(x + 124), 0, 28),
		TextColor3 = if unlocked then UI.PLUM else soft,
	})
	local line2: string
	if st and st.setMap then
		line2 = if unlocked then "4 floors  ·  20 rooms" .. (if st.mapPB then "  ·  PB " .. fmt(st.mapPB) else "") else unlockHint(i)
	elseif #s.reps == 0 then
		line2 = "Reps coming soon"
	elseif not unlocked then
		line2 = unlockHint(i)
	else
		line2 = `{st.beaten} / {#s.reps} reps` .. (if type(st.totalMs) == "number" then "   ·   Total " .. fmt(st.totalMs) else "")
	end
	label(f, line2, 16, { Position = UDim2.fromOffset(x, 38), Size = UDim2.new(1, -(x + 124), 0, 20), TextColor3 = soft })
	local finale = if st and st.setMap then "Finale: " .. (st.finaleName or s.district) .. (if st.finaleDone then "  ✅" else "")
		elseif s.finale
		then "Finale: " .. (if st and st.finaleName then st.finaleName else s.finale) .. (if st and st.finaleDone then "  ✅" else "")
		else "Finale: coming soon"
	label(f, finale, 15, { Position = UDim2.fromOffset(x, 62), Size = UDim2.new(1, -(x + 124), 0, 20), TextColor3 = soft })
	label(f, s.blurb, 12, {
		Position = UDim2.fromOffset(x, 84),
		Size = UDim2.new(1, -(x + 124), 0, 22),
		TextColor3 = soft,
		TextTransparency = 0.25,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextWrapped = false,
	})
	local available = #s.reps > 0 or (st and st.setMap ~= nil)
	local open = unlocked and available
	local b = button(f, if open then "OPEN" elseif not available then "SOON" else "LOCKED", if open then "primary" else "secondary", if open
		then function()
			if st.setMap then
				goRep(st.setMap)
				return
			end
			openSet = i
			setsCommand:Fire("refresh")
		end
		else nil)
	b.AnchorPoint = Vector2.new(1, 0.5)
	b.Position = UDim2.new(1, -10, 0.5, 0)
end

local function repTile(grid: Instance, setId: number, r: number, rep: any, st: any)
	local unlocked = st and st.unlocked == true
	local t = Instance.new("TextButton")
	t.Text = ""
	t.AutoButtonColor = false
	t.Selectable = unlocked
	t.Active = unlocked
	t.BackgroundColor3 = if unlocked then UI.CARD else UI.LAVENDER_SOFT
	t.LayoutOrder = r
	UI.corner(t, 12)
	UI.stroke(t, UI.LAVENDER, 2)
	t.Parent = grid
	local ink = if unlocked then UI.PLUM else UI.SHADE
	label(t, `{setId}-{r}`, 22, { Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -44, 0, 26), TextColor3 = ink })
	label(t, if unlocked then (MEDAL_ICON[st.medal or ""] or "") else "🔒", 20, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 4),
		Size = UDim2.fromOffset(30, 26),
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	label(t, rep.name, 13, {
		Position = UDim2.fromOffset(10, 30),
		Size = UDim2.new(1, -20, 0, 16),
		TextColor3 = ink,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextWrapped = false,
	})
	-- difficulty bar, scaled to the hardest rep of every set (so Set 1 reads short, Set 6 long)
	local bar = Instance.new("Frame")
	bar.BackgroundColor3 = UI.LAVENDER_SOFT
	bar.Position = UDim2.fromOffset(10, 52)
	bar.Size = UDim2.new(1, -20, 0, 8)
	UI.corner(bar, 4)
	UI.stroke(bar, UI.LAVENDER, 1)
	bar.Parent = t
	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = if unlocked then UI.TEAL else UI.LAVENDER
	fill.Size = UDim2.fromScale(math.clamp(rep.difficulty / maxDifficulty, 0.06, 1), 1)
	UI.corner(fill, 4)
	fill.Parent = bar
	label(t, if not unlocked then "Locked" elseif st.pbMs then "PB " .. fmt(st.pbMs) else "No time yet", 13, {
		Position = UDim2.fromOffset(10, 66),
		Size = UDim2.new(1, -20, 0, 18),
		TextColor3 = if unlocked then UI.PLUM_SOFT else UI.SHADE,
	})
	if unlocked then
		UI.feel(t)
		t.Activated:Connect(function()
			Sfx.cue("click")
			goRep(rep.map)
		end)
	end
end

local function drawSet(root: Instance, i: number)
	local s = Sets.Sets[i]
	local st = state.sets[i] or {}
	local head = Instance.new("Frame")
	head.BackgroundTransparency = 1
	head.Size = UDim2.new(1, -8, 0, 44)
	head.Parent = root
	local back = button(head, "< SETS", "secondary", function()
		openSet = nil
		setsCommand:Fire("refresh")
	end)
	back.Size = UDim2.fromOffset(100, 44)
	label(head, s.name .. "  ·  " .. s.district, 21, {
		Position = UDim2.fromOffset(112, 0),
		Size = UDim2.new(1, -112, 1, 0),
		TextYAlignment = Enum.TextYAlignment.Center,
	})
	local total = if type(st.totalMs) == "number" then "   ·   Total " .. fmt(st.totalMs) else ""
	label(root, `{st.beaten or 0} / {#s.reps} reps{total}   ·   {s.blurb}`, 14, {
		Size = UDim2.new(1, -8, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextColor3 = UI.PLUM_SOFT,
	})
	local grid = Instance.new("Frame")
	grid.BackgroundTransparency = 1
	grid.Size = UDim2.new(1, -8, 0, 0)
	grid.AutomaticSize = Enum.AutomaticSize.Y
	local layout = Instance.new("UIGridLayout")
	layout.CellPadding = UDim2.fromOffset(8, 8)
	layout.CellSize = UDim2.new(0.25, -6, 0, 90)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	grid.Parent = root
	for r, rep in s.reps do
		repTile(grid, s.id, r, rep, (st.reps or {})[r])
	end
	if s.finale then
		local f = card(root, 64, false)
		label(f, "FINALE: " .. (st.finaleName or s.finale) .. (if st.finaleDone then "  ✅" else ""), 19, {
			Position = UDim2.fromOffset(14, 0),
			Size = UDim2.new(1, -140, 1, 0),
			TextYAlignment = Enum.TextYAlignment.Center,
		})
		local b = button(f, "GO", "primary", function()
			fire("GoToCourse", s.finale)
			setsCommand:Fire("close")
		end)
		b.AnchorPoint = Vector2.new(1, 0.5)
		b.Position = UDim2.new(1, -10, 0.5, 0)
	end
	-- the grid sorts by LayoutOrder: keep creation order inside the body list too
	for n, c in root:GetChildren() do
		if c:IsA("GuiObject") then
			c.LayoutOrder = n
		end
	end
end

renderSets.OnInvoke = function(root: Instance)
	if not state then
		label(root, "Loading sets...", 18)
		return
	end
	if openSet and not (state.sets[openSet] and state.sets[openSet].unlocked) then
		openSet = nil
	end
	if openSet then
		drawSet(root, openSet)
		return
	end
	label(root, "Six districts of the sky village. Beat reps to open the next set!", 16, { TextColor3 = UI.PLUM_SOFT })
	for i, s in Sets.Sets do
		setCard(root, i, s, state.sets[i])
	end
	for n, c in root:GetChildren() do
		if c:IsA("GuiObject") then
			c.LayoutOrder = n
		end
	end
end
renderSets:SetAttribute("Ready", true)

---------------------------------------------------------------- NEXT REP button (6 s after a rep finish)

local nextGui = Instance.new("ScreenGui")
nextGui.Name = "PeelNextRep"
nextGui.ResetOnSpawn = false
nextGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
nextGui.DisplayOrder = 5
nextGui.Parent = player:WaitForChild("PlayerGui")
local nextMap: string? = nil
local nextBtn = button(nextGui, "", "primary", function()
	if nextMap then
		fire("GoToRep", nextMap)
	end
	nextGui.Enabled = false
end)
nextBtn.AnchorPoint = Vector2.new(0.5, 1)
nextBtn.Position = UDim2.new(0.5, 0, 1, -76) -- clears the HUD's bottom LVL / streak chip
nextBtn.Size = UDim2.fromOffset(0, 50)
nextBtn.AutomaticSize = Enum.AutomaticSize.X
nextBtn.TextSize = 22
local pad = nextBtn:FindFirstChildOfClass("UIPadding") :: UIPadding
pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 22), UDim.new(0, 22)
nextGui.Enabled = false
local nextToken = 0

onRemote("SpeedrunEvent", function(e)
	if type(e) ~= "table" then
		return
	end
	if e.kind == "started" then
		nextGui.Enabled = false
		return
	end
	local at = if e.kind == "finished" then index[e.mapId] else nil
	local nextRep = at and Sets.Sets[at.set].reps[at.rep + 1]
	if not (at and nextRep) then
		return
	end
	nextMap = nextRep.map
	nextBtn.Text = `NEXT REP {at.set}-{at.rep + 1}  >`
	nextGui.Enabled = true -- no gamepad auto-select: it would steal A (jump) right after the finish
	nextToken += 1
	local mine = nextToken
	task.delay(NEXT_SHOW, function()
		if mine == nextToken then
			nextGui.Enabled = false
		end
	end)
end)

onRemote("SetsState", function(s)
	if type(s) == "table" and type(s.sets) == "table" then
		state = s
		setsCommand:Fire("refresh")
	end
end)

-- The Grand Gate is a separate marker so the original Lobby2 can be rebuilt unchanged.
task.spawn(function()
	local gate = workspace:WaitForChild("Maps"):WaitForChild("SetsHub", 30)
	local trigger = gate and gate:WaitForChild("SetsGate", 10)
	if not trigger or not trigger:IsA("BasePart") then
		return
	end
	local last = -math.huge
	trigger.Touched:Connect(function(hit)
		if hit.Parent == player.Character and os.clock() - last > 2 and not player:GetAttribute("InRound") then
			last = os.clock()
			openSet = nil
			setsCommand:Fire("open")
		end
	end)
end)
