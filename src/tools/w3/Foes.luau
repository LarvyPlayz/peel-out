-- What fights back, and what it minds (docs/reason-to-play.md, stage 1). Goes into maps that stand already: everything here lives in one folder
-- "Foes" per map, so running it again replaces only that. Run after a map is rebuilt:  Deploy("build", "Foes").
-- Every one of them is somewhere for a reason: the thing under the bed is under the bed, tin guards walk a child's floor, acorns come out of the tree.
return function(W, _fetch)
	local V = Vector3.new
	local SS = game:GetService("ServerStorage")
	local trash = SS:FindFirstChild("_Trash") or Instance.new("Folder")
	trash.Name, trash.Parent = "_Trash", SS
	local out = {}

	local function into(id: string, origin: Vector3, fill: () -> ())
		local map = workspace.Maps:FindFirstChild(id)
		assert(map, "no map " .. id)
		local old = map:FindFirstChild("Foes")
		if old then
			old.Name = "Foes_" .. id .. "_" .. os.time()
			old.Parent = trash
		end
		local f, b = Instance.new("Folder"), Instance.new("Folder")
		f.Name, b.Name, b.Parent, f.Parent = "Foes", "Bananas", f, map
		W.open(id, origin, f)
		W.M, W.nB, W.mark = { Geometry = f, Decor = f, Bananas = b }, 0, "F"
		fill()
		W.settle()
		local want = 0
		for _, w in require(game:GetService("ReplicatedStorage").Shared.Config:Clone()).Worlds do if w.id == id then want = w.foes or 0 end end
		assert(W.nB == want, ("%s: %d bunches, Config.Worlds says %d"):format(id, W.nB, want))
		table.insert(out, ("%s: %d things, %d bunches"):format(id, #f:GetChildren() - 1, W.nB))
		W.mark = nil
	end
	-- how high the ground is at a local spot, looking down from `from`
	local function G(x: number, z: number, from: number): number
		local p = RaycastParams.new()
		p.RespectCanCollide = true
		local hit = workspace:Raycast(W.L(x, from, z), Vector3.yAxis * -80, p)
		assert(hit, ("no ground at %d, %d"):format(x, z))
		return hit.Position.Y - W.O.Y
	end

	---------------------------------------------------------------- the Giant Room
	into("GiantRoom", V(2400, 220, 6000), function()
		W.chatter("bed", 108, 0, -76, 180, 30)
		W.bunch("bed", "Monster Under the Bed", "Something under the bed is snoring", 126, 5.4, -98, { view = V(-0.5, 0.2, 1), gives = "Bananarang" })
		W.light(W.part("BedGlow", W.cf(108, 26, -76), V(1, 1, 1), "FFFFFF", nil, { Transparency = 1, CanCollide = false, CanQuery = false }), "FF9A7A", 46, 0.9)
		W.jack(-62, 0, -142, 180) -- beside the bookshelf: his head is the quick way up to the fourth board
		W.baddie("Robot", 174, 0, 30, 20) -- they walk their rounds where the floor is empty
		W.baddie("Robot", -172, 0, 100, 20)
		W.crystals("trick", "TRICK SHOT", V(40, 4, 62), { V(0, 23, 10), V(82, 15, 22), V(12, 31, 100) }, 8)
		W.bunch("trick", "Trick Shot", "Three crystals, all lit at once. Too high to reach, not too high to hit", 46, 4.8, 64)
	end)

	---------------------------------------------------------------- Emerald Canopy
	into("VinewildCanopy", V(9000, 200, 6000), function()
		for _, a in { { 76, -2 }, { -62, -62 }, { 96, 34 }, { -100, -78 } } do W.baddie("Acorn", a[1], G(a[1], a[2], 22), a[2], 24, nil, 26) end
		W.crystals("clear", "CRYSTAL CLEAR", V(102, 6, -6), { V(72, G(72, -46, 22), -46), V(130, G(130, -34, 22), -34), V(106, G(106, 42, 22), 42) }, 8)
		W.bunch("clear", "Crystal Clear", "Three crystals stand round the meadow. Throw something", 102, G(102, -6, 22) + 5, -6)
	end)

	---------------------------------------------------------------- Tidepeel Isles
	into("TidepeelIsles", V(12000, 200, 6000), function()
		W.crystals("sand", "SHINY THINGS", V(38, 8, 58), { V(6, G(6, 54, 30), 54), V(74, G(74, 46, 30), 46), V(36, G(36, 74, 30), 74) }, 7)
		W.bunch("sand", "Shiny Things", "The castle has three crystals at its door, and no bell", 40, G(40, 58, 30) + 5, 58)
	end)

	---------------------------------------------------------------- Starlight Pipeway: they float where nobody can walk
	into("StarlightPipeway", V(2400, 260, 11000), function()
		local pts = {}
		for i, p in { V(-46, 8, 4), V(48, 16, -22), V(-30, 26, -52) } do
			local rock = W.put("S_Asteroid_" .. ({ "A", "B", "C" })[i], W.cf(p.X, p.Y, p.Z, i * 70), { solo = true })
			local cf, size = rock:GetBoundingBox()
			rock:PivotTo(rock:GetPivot() + (W.L(p.X, p.Y, p.Z) - V(0, size.Y / 2, 0) - cf.Position))
			pts[i] = V(p.X, p.Y + 1, p.Z)
		end
		W.crystals("throw", "LONG THROW", V(0, 2, -8), pts, 8)
		W.bunch("throw", "Long Throw", "Three crystals on three rocks you cannot reach. You really cannot", -14, G(-14, -6, 14) + 4.8, -6)
	end)
	game:GetService("ChangeHistoryService"):SetWaypoint("Foes")
	return table.concat(out, "\n")
end
