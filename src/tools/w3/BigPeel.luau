-- The Big Peel: the last stage there is (docs/nintendo-pass.md). Four slices of banana in the sky, then the big slice, and on it King Peel with
-- everything he stole (FeatureLib/King). Bunches: beat him; beat him without a scratch; let him throw you; the loot hill.
return function(W, _fetch)
	local V = Vector3.new
	local put, cf, L, part = W.put, W.cf, W.L, W.part
	local SM = Enum.Material.SmoothPlastic
	local PI = math.pi
	W.map("BigPeel", V(9000, 300, 11000), { DisplayName = "The Big Peel", LightingPreset = "KING", Goal = "Take it all back", FallDepth = 46 })
	local solo, ghost = { solo = true }, { solo = true, ghost = true }

	local function cloud(x: number, y: number, z: number, r: number, tint: string)
		part("CloudTop", cf(x, y - 2.5, z) * CFrame.Angles(0, 0, PI / 2), V(5, r * 2 + 3, r * 2 + 3), tint, SM, { Shape = Enum.PartType.Cylinder, CanCollide = false, CanQuery = false, CastShadow = false })
		local n = math.max(7, math.floor(r * 0.62))
		for i = 1, n do
			local a, q = i / n * 2 * PI, r * 0.42 * (0.8 + 0.4 * ((i * 7) % 5) / 5)
			part("CloudPuff", cf(x + r * math.cos(a), y - q * 0.55, z + r * math.sin(a)), V(q * 2, q * 1.5, q * 2), tint, SM, { Shape = Enum.PartType.Ball, CanCollide = false, CanQuery = false, CastShadow = false })
		end
	end

	---------------------------------------------------------------- the way there
	put("G8_SliceS", cf(0, -15, 172, 20), { solo = true, scale = 2.1 })
	cloud(0, -24, 172, 15, "CDBDF0")
	W.peelway(cf(0, -15.2, 180), { home = true, out = V(0, 34, -17) })
	W.start(0, -15, 160, V(0, 0, -1))
	W.finish(0, -12, 186, V(6, 6, 2))
	W.board(cf(13.5, -8.4, 176, 60), V(8, 10.4, 0.6), "3A2A55", "FFF1C9", SM)
	part("BoardPost", cf(13.5, -11, 176, 60) * CFrame.new(0, 0, 0.7), V(1, 9, 0.8), "6B5A78", Enum.Material.Rock)
	for i, s in { { -9, -12, 132, 1 }, { 9, -8.5, 109, 0.95 }, { -4, -4.2, 85, 1 } } do
		put("G8_SliceS", cf(s[1], s[2], s[3], i * 77), { solo = true, scale = s[4] })
	end

	---------------------------------------------------------------- his place
	put("G8_Slice", cf(0, 0, 0, 12), solo)
	cloud(0, -17, 0, 44, "B9A9DE")
	for _, l in { { -100, -12, -34, 62, 1 }, { 92, -16, -58, -38, 1.15 }, { 18, -22, -128, 8, 1.5 } } do
		put("G8_Loot", cf(l[1], l[2], l[3], l[4]), { solo = true, scale = l[5] })
		cloud(l[1], l[2] + 1, l[3], 27 * l[5], "CDBDF0")
	end
	put("G8_SliceS", cf(-70, -4, -10, 40), { solo = true, scale = 0.62 })
	put("G8_Goblet", cf(22, 0, -12, 30), { solo = true, scale = 1.5 })

	---------------------------------------------------------------- him
	local S = 1.12
	local RINGR, RINGY = 12.9 * S, 22.9 * S -- where his arms grow
	local at = cf(0, 0, 0, 180) -- he faces the way you come
	local king = W.group("KingPeel", at)
	local function piece(asset: string, name: string, x: number, y: number, z: number, rot: CFrame?, parent: Instance?)
		local m = put(asset, at * CFrame.new(V(x, y, z) * S) * (rot or CFrame.identity), { solo = true, ghost = true, scale = S, parent = parent or king })
		m.Name = name
		return m
	end
	local EYE, BROW, MOUTH = V(4.3, 43.5, -6.9), V(4.7, 48.7, -8.5), V(0, 34, -10.95) -- king7.py
	piece("G8_KingBody", "Body", 0, 0, 0)
	for _, k in { -1, 1 } do
		local side = if k < 0 then "L" else "R"
		piece("G8_KingEye", "Eye" .. side, EYE.X * k, EYE.Y, EYE.Z)
		piece("G8_KingLid", "Lid" .. side, EYE.X * k, EYE.Y, EYE.Z)
		piece("G8_KingBrow", "Brow" .. side, BROW.X * k, BROW.Y, BROW.Z, CFrame.Angles(0, math.rad(-27) * k, 0))
	end
	piece("G8_KingShut", "Shut", MOUTH.X, MOUTH.Y, MOUTH.Z)
	piece("G8_KingOpen", "Open", MOUTH.X, MOUTH.Y, MOUTH.Z)
	piece("G8_KingCrown", "Crown", 0, 54, 0)
	for i = 1, 5 do
		local arm = W.group("Arm" .. i, at, king)
		local c = at * CFrame.Angles(0, math.rad((i - 1) * 72), 0) * CFrame.new(0, RINGY, -RINGR) * CFrame.Angles(math.rad(48), 0, 0)
		for q, n in { "A", "B", "C" } do
			local m = put("G8_Arm" .. n, c, { solo = true, ghost = true, scale = S, parent = arm })
			m.Name = n
			c *= CFrame.new(0, 0, -17 * S) * CFrame.Angles(math.rad(({ -64, -58, 0 })[q]), 0, 0)
		end
	end
	local small = put("G8_KingSmall", at, { solo = true, ghost = true, parent = king })
	small.Name = "Small"
	for i = 1, 2 do
		local b = W.boomer("Alarm", cf(i * 12 - 18, 1, 40), { Held = true, Fuse = 11, Range = 400 })
		b.Name, b.Parent = "Boomer" .. i, king
	end
	for k, v in { Radius = 62, HingeR = RINGR, HingeY = RINGY, Seg = 17 * S, Len = 49 * S, Top = 55 * S } do king:SetAttribute(k, v) end
	game:GetService("CollectionService"):AddTag(king, "KingPeel")
	part("KingCore", cf(0, 12 * S, 0) * CFrame.Angles(0, 0, PI / 2), V(24 * S, 26 * S, 26 * S), "FFFFFF", nil, { Shape = Enum.PartType.Cylinder, Transparency = 1, CastShadow = false }).Parent = king
	W.light(part("KingLight", cf(0, 34, 58), V(1, 1, 1), "FFFFFF", nil, { Transparency = 1, CanCollide = false, CanQuery = false }), "FFE9C4", 60, 1.1)

	---------------------------------------------------------------- what he took
	W.bunch("king", "The Big Peel", "Wake him up. Then put him back to sleep", 0, 6, 27, { view = V(0.2, 0.2, 1), revealBy = "King" })
	W.bunch("clean", "Not a Scratch", "Beat him with all four hearts", -14, 6, 25, { view = V(-0.2, 0.2, 1), revealBy = "King" })
	W.bunch("fling", "Frequent Flyer", "Be standing on his arm when he wants it back", 0, 99, 0)
	W.bunch("loot", "He Had It Coming", "The hill of stolen things has a top", -100, 16, -34)
	return W.done()
end
