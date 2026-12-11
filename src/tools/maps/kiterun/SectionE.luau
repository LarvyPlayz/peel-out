-- Section E "Finale" - design: docs/art-revamp2/sections/E_finale.md (Oracle; GPT was out of quota).
-- Loaded by tools/maps/KiteRun.luau: fn()(ctx). All numbers K-local (x east, y up, z south); heights are deck tops.
-- LO (66) -> run off its north edge onto the steep Homecoming Rail (north, 66.3 -> 50.3) -> Bell Loft (46) with a head-on
-- north sail -> jump west into the Bell Line (30.7 deg) -> end exit lands on S through the Finish box, stopped by S's west
-- parapet + the finish sail above it. Builds also: the Finish trigger (D41), a bell arch landmark (props), 3 bananas.
return function(ctx)
	local L, part, prop, col = ctx.L, ctx.part, ctx.prop, ctx.colors
	local geo, deco = ctx.geo, ctx.deco
	local SMOOTH = Enum.Material.SmoothPlastic
	local n = 0
	local function box(name, x0, x1, y0, y1, z0, z1, color, collide, parent)
		n += 1
		local f = if collide then part else prop
		return f({ Name = name, Size = Vector3.new(x1 - x0, y1 - y0, z1 - z0),
			CFrame = CFrame.new(L((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)), Color = color, Material = SMOOTH }, parent or geo)
	end

	-- LO west sail (Batch 2 finding E3): walking off LO's west edge landed on G and skipped the finale (then the run could not
	-- finish). Stands just outside the deck edge (x -9), full length; the gate still leads north to the rail.
	box("E_LOWestSail", -9.75, -9, 60, 76, 47, 77, col.CREAM, true)
	box("E_LOWestSailSeam", -9, -8.9, 74, 76, 47, 77, col.CORAL, false, deco)

	-- Homecoming Rail: starts 0.3 above LO's top, 1 beyond its north edge (z 47): running off the edge drops you onto it
	ctx.grindRail("E_HomecomingRail", { L(-7, 66.3, 46), L(-7, 50.3, 24) }, nil, geo)

	-- Bell Loft: the rail's end exit (about 41 flat north, falling) lands near z 19; the north sail is the head-on stop
	ctx.deck("E_BellLoft", -18, 4, 2, 22, 46, geo)
	box("E_LoftSail", -18, 4, 46, 60, 2, 2.7, col.CREAM, true)
	box("E_LoftSailSeam", -18, 4, 58, 60, 2.7, 2.8, col.CORAL, false, deco)
	box("E_LoftPost", -7.75, -6.25, ctx.BASIN, 44, 11.25, 12.75, col.TIMBER, false, deco)

	-- Bell Line: trolley 3 inside the loft's west edge, hang root = standing root + 7; ends over the N deck, 3 east of S
	ctx.zipLine("E_BellLine", L(-15, 59.97, 12), L(-47, 41, 12), ctx.K.Y + 46, ctx.K.Y + 28, geo)

	-- head-on catcher on S: a sail standing on the existing west parapet (parapet x -66..-64.5, top 35)
	box("E_FinishSail", -66, -64.5, 35, 50, 0.75, 22, col.CREAM, true)
	box("E_FinishSailSeam", -64.5, -64.4, 48, 50, 0.75, 22, col.CORAL, false, deco)

	-- Finish (contract D41): every arrival - Bell Line, short loop from Ribbon Post 2 / Peel Rail 4 / the N deck - crosses S's
	-- east edge heading west; the Start disc (x -64..-52) does not reach it
	local finish = part({ Name = "Finish", Size = Vector3.new(4, 16, 20), CFrame = CFrame.new(L(-49, 38, 11)), Transparency = 1,
		CanCollide = false, CanQuery = false, CanTouch = true, Color = col.TEAL, Material = SMOOTH }, ctx.map)
	finish:SetAttribute("MapId", "KiteRun")
	n += 1

	-- FinishArch (Batch 2; Batch 3 dresses it): two cream posts on S's east edge, a coral beam, a cream banner with "FINISH" on
	-- both faces plus a billboard (read from LO's direction and from the Bell Line). All props: nothing collides, so the Bell Line
	-- arrival (rider's root 35.5 at x -49, head ~38.5) and the short loop from Ribbon Post 2 (z 19) pass untouched; banner bottom 42.
	local arch = Instance.new("Model")
	arch.Name = "FinishArch"
	arch.Parent = deco
	for _, z in { 1.5, 20.5 } do
		box("FinishPost", -49.7, -48.3, 28, 47, z - 0.7, z + 0.7, col.CREAM, false, arch)
	end
	box("FinishBeam", -49.8, -48.2, 47, 48.4, 0.6, 21.4, col.CORAL, false, arch)
	local banner = box("FinishBanner", -49.15, -48.85, 42, 46.6, 3.5, 18.5, col.CREAM, false, arch)
	for _, face in { Enum.NormalId.Right, Enum.NormalId.Left } do -- +x (east: the Bell Line / LO side) and -x (west: from S)
		local g = Instance.new("SurfaceGui")
		g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = face, Enum.SurfaceGuiSizingMode.PixelsPerStud, 30, 0.2
		local t = Instance.new("TextLabel")
		t.Size, t.BackgroundTransparency, t.Text = UDim2.fromScale(1, 1), 1, "FINISH"
		t.TextScaled, t.Font, t.TextColor3 = true, Enum.Font.FredokaOne, col.CORAL
		t.Parent = g
		g.Parent = banner
	end
	local bb = Instance.new("BillboardGui")
	bb.Name, bb.Size, bb.StudsOffsetWorldSpace, bb.LightInfluence = "FinishLabel", UDim2.fromScale(14, 3.2), Vector3.new(0, 7.6, 0), 0
	bb.MaxDistance = 400
	local bt = Instance.new("TextLabel")
	bt.Size, bt.BackgroundTransparency, bt.Text = UDim2.fromScale(1, 1), 1, "FINISH"
	bt.TextScaled, bt.Font, bt.TextColor3, bt.TextStrokeTransparency = true, Enum.Font.FredokaOne, col.CREAM, 0.2
	bt.TextStrokeColor3 = col.CORAL
	bt.Parent = bb
	bb.Parent = banner
	n += 1
	prop({ Name = "E_Bell", Shape = Enum.PartType.Ball, Size = Vector3.new(2.4, 2.4, 2.4), CFrame = CFrame.new(L(-49, 49.6, 11)),
		Color = col.BRONZE, Material = Enum.Material.Metal }, arch)

	-- Batch 2 main-line bananas only: the Homecoming Rail (rider's root 61.5 at z 36), and the finish (Bell Line rider's root 35.5
	-- at x -49: 1.1 away; a walker on S / N stays 4.1+ below it, so leaving the Start disc does not take it)
	ctx.banana(-7, 61.5, 36)
	ctx.banana(-49.5, 36.6, 12)
	print("Section E built: " .. n .. " parts (+ rides)")
end
