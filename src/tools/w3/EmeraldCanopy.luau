-- Emerald Canopy, rebuilt as one place: a hollow giant tree standing in a river glade, walled in by forest cliffs.
-- The route is the tree itself. Bracket fungi grow out of its bark and wind up it, its roots are ramps, its limbs are roads, and the
-- nest in its crown is the goal you can see from the first step. Lily pads lie only on the still pond, toadstools only in a fairy ring.
-- Two waters, and you can tell them apart: the green pond bites (piranhas, a warning sign), the blue plunge pool under the waterfall is
-- deep, clear and yours. What lives here gives you things to do: rotten boards in the log, bulb plants that spit you across the glade, a
-- ring that only counts if you never touch the grass, a rockfall on the pool floor with something behind it.
-- Map id stays VinewildCanopy (save data, menu and boards use it).
return function(W, _fetch)
	local V, hex = Vector3.new, W.hex
	local put, cf, L, part = W.put, W.cf, W.L, W.part
	local CS = game:GetService("CollectionService")
	local terrain = workspace.Terrain
	local O = V(9000, 200, 6000)
	W.map("VinewildCanopy", O, { DisplayName = "Emerald Canopy", Biome = "Vinewild", LightingPreset = "JUNGLE", FinishLast = false,
		Goal = "Climb the great tree and find all 16 bunches" })
	local rng = Random.new(7)
	local PI = math.pi

	---------------------------------------------------------------- ground: glade, river, pond, cliffs (Roblox terrain, our own materials)
	local WATER = -2.4
	local river = { V(-62, 0, -176), V(-92, 0, -128), V(-128, 0, -62), V(-112, 0, 18), V(-64, 0, 74), V(-14, 0, 98), V(52, 0, 106), V(112, 0, 84), V(152, 0, 52), V(196, 0, 40) }
	local function segDist(x: number, z: number): number
		local best = 1e9
		for i = 1, #river - 1 do
			local a, b = river[i], river[i + 1]
			local dx, dz = b.X - a.X, b.Z - a.Z
			local t = math.clamp(((x - a.X) * dx + (z - a.Z) * dz) / (dx * dx + dz * dz), 0, 1)
			best = math.min(best, math.sqrt((x - a.X - dx * t) ^ 2 + (z - a.Z - dz * t) ^ 2))
		end
		return best
	end
	local function smooth(a: number, b: number, x: number): number
		local t = math.clamp((x - a) / (b - a), 0, 1)
		return t * t * (3 - 2 * t)
	end
	-- the plunge pool at the foot of the fall, and a drowned grotto under the cliff beside it
	local POOL, CAVE = { x = -70, z = -144, r = 27, deep = -44 }, { x = -22, z = -158, r = 17, y = -33 }
	local path = { V(0, 0, 168), V(6, 0, 146), V(-2, 0, 131) } -- trodden earth from the start to the pond
	local function pathDist(x: number, z: number): number
		local best = 1e9
		for i = 1, #path - 1 do
			local a, b = path[i], path[i + 1]
			local dx, dz = b.X - a.X, b.Z - a.Z
			local t = math.clamp(((x - a.X) * dx + (z - a.Z) * dz) / (dx * dx + dz * dz), 0, 1)
			best = math.min(best, math.sqrt((x - a.X - dx * t) ^ 2 + (z - a.Z - dz * t) ^ 2))
		end
		return best
	end
	local function ground(x: number, z: number): number
		local r = math.sqrt(x * x + z * z * 0.92)
		local n = math.noise(x * 0.018, z * 0.018, 3.1)
		local h = 3 + n * 4 + math.noise(x * 0.06, z * 0.06, 9) * 1.2
		h += 5 * math.exp(-(r / 46) ^ 2) -- the tree stands on its own mound
		local edge = 158 + 13 * math.noise(x * 0.02, z * 0.02, 5) + 8 * math.noise(x * 0.05, 2, z * 0.05)
		h += 30 * smooth(edge, edge + 10, r) + 44 * smooth(edge + 16, edge + 30, r) + 14 * smooth(edge + 34, 230, r) -- two cliff steps
		local start = smooth(34, 16, math.sqrt(x * x + (z - 162) ^ 2))
		h = h * (1 - start) + 4 * start
		local pond = math.sqrt(((x + 12) / 1.15) ^ 2 + (z - 96) ^ 2)
		local d = math.min(segDist(x, z) - 3 + 2.5 * math.noise(x * 0.05, z * 0.05, 1), pond - 30)
		local bed = smooth(13, 1, d)
		h = h * (1 - bed) + -11 * bed
		-- the old tree stands on an islet in the stream, with a clearing toward the glade: you see the whole Bark Walk from there
		local ex, ez = x + 112, z + 98
		local far = math.sqrt(ex * ex + ez * ez)
		local open = 20 + 24 * math.max(0, (ex * 0.753 + ez * 0.658) / math.max(far, 1) - 0.35)
		local islet = smooth(open + 9, open - 3, far)
		h = h * (1 - islet) + 2.6 * islet
		local q = math.sqrt((x - POOL.x) ^ 2 + (z - POOL.z) ^ 2) + 3 * math.noise(x * 0.07, z * 0.07, 7)
		local bowl = smooth(POOL.r + 5, POOL.r - 9, q)
		return math.min(h, h * (1 - bowl) + (POOL.deep + 3 * math.noise(x * 0.09, z * 0.09, 2)) * bowl)
	end
	do
		local RES, SX, SY = 4, 464, 200
		local base = O + V(-SX / 2, -72, -SX / 2)
		base = V(math.floor(base.X / 4) * 4, math.floor(base.Y / 4) * 4, math.floor(base.Z / 4) * 4)
		local MAT = Enum.Material
		for slot = 2, 22 do
			local s = terrain:GetMaterialSlot(slot)
			local m = s and (if typeof(s) == "table" then (s.BaseMaterial or s.Material or s[1]) else s)
			if m == MAT.Grass then terrain:SetMaterialSlot(slot, MAT.Grass, "L2_Grass", hex("A6CF6B"))
			elseif m == MAT.Rock then terrain:SetMaterialSlot(slot, MAT.Rock, "L2_Rock", hex("A79F9A"))
			elseif m == MAT.Sand then terrain:SetMaterialSlot(slot, MAT.Sand, "L2_Sand", hex("D8C79A")) end
		end
		terrain:SetMaterialColor(MAT.Ground, hex("A67C52"))
		terrain:SetMaterialColor(MAT.LeafyGrass, hex("7FB24F"))
		terrain.GrassLength = 0.28 -- ankle high: the camera sits low and must see over it
		pcall(function() (terrain :: any).Decoration = true end)
		local n, ny = SX / RES, SY / RES
		for x0 = 0, n - 1, 29 do -- strips, one yield each
			local w = math.min(29, n - x0)
			local mats, occ = table.create(w), table.create(w)
			for i = 1, w do
				mats[i], occ[i] = table.create(ny), table.create(ny)
				for j = 1, ny do mats[i][j], occ[i][j] = table.create(n), table.create(n) end
				for k = 1, n do
					local wx, wz = base.X - O.X + (x0 + i - 0.5) * RES, base.Z - O.Z + (k - 0.5) * RES
					local h = ground(wx, wz)
					local slope = math.max(math.abs(ground(wx + 3, wz) - h), math.abs(ground(wx, wz + 3) - h)) / 3
					local top = if wx * wx + wz * wz < 400 then MAT.Ground elseif h < WATER + 1.2 then MAT.Sand elseif slope > 1.05 then MAT.Rock elseif pathDist(wx, wz) < 5.5 then MAT.Ground
						elseif math.noise(wx * 0.04, wz * 0.04, 20) > 0.22 then MAT.LeafyGrass else MAT.Grass
					for j = 1, ny do
						local y = base.Y - O.Y + (j - 1) * RES
						local o = math.clamp((h - y) / RES, 0, 1)
						-- the grotto and the way into it are dug out of the rock
						local wy = y + RES / 2
						if wy < -12 then
							local c = math.sqrt((wx - CAVE.x) ^ 2 + ((wy - CAVE.y) * 1.35) ^ 2 + (wz - CAVE.z) ^ 2) - CAVE.r - 2 * math.noise(wx * 0.1, wy * 0.1, wz * 0.1)
							local u = math.clamp((wx - POOL.x) / (CAVE.x - POOL.x), 0, 1)
							local tz, ty = POOL.z + (CAVE.z - POOL.z) * u, -34 + 1.5 * u
							local t = math.max(math.sqrt((wz - tz) ^ 2 + (wy - ty) ^ 2) - 7, POOL.x - wx, wx - CAVE.x)
							o = math.min(o, math.clamp(math.min(c, t) / RES + 0.5, 0, 1))
						end
						occ[i][j][k] = o
						mats[i][j][k] = if o <= 0 then MAT.Air elseif h - y > 9 then MAT.Rock else top
					end
				end
			end
			terrain:WriteVoxels(Region3.new(base + V(x0 * RES, 0, 0), base + V((x0 + w) * RES, SY, SX)), RES, mats, occ)
			task.wait()
		end
	end
	W.FK.hydroWater(CFrame.new(L(0, WATER - 2, 0)), V(440, 4, 440), W.geo):SetAttribute("Biter", "Piranha")
	for _, d in W.geo:GetDescendants() do
		if d.Name == "Water" and d:IsA("BasePart") then
			d.Material, d.Color, d.Transparency, d.Reflectance = Enum.Material.Glass, hex("3FB7B0"), 0.32, 0.12
		end
	end

	---------------------------------------------------------------- the plunge pool: dive in
	do
		local function floor(x, z) return ground(x, z) end
		local function sea(asset, x, z, scale, yaw, opts)
			local o = opts or {}
			o.solo, o.scale = true, scale
			if o.ghost == nil then o.ghost = true end
			return put(asset, cf(x, (o.y or floor(x, z)) - 0.6, z, yaw), o)
		end
		local P = POOL
		W.FK.diveBox(CFrame.new(L(P.x + 24, WATER - 24, P.z - 4)), V(112, 48, 74), W.geo, { L(P.x - 10, -34, P.z + 8), L(P.x + 14, -38, P.z - 8), L(CAVE.x - 6, CAVE.y - 6, CAVE.z + 7) }, false)
		part("PoolShine", CFrame.new(L(P.x, WATER + 0.08, P.z)) * CFrame.Angles(0, 0, PI / 2), V(0.12, P.r * 2 - 4, P.r * 2 - 4), "7FEFFF", Enum.Material.Glass, { Shape = Enum.PartType.Cylinder, Transparency = 0.55, CanCollide = false, CanQuery = false, CastShadow = false })
		for i, c in { { "C5_Branch", -14, 6, 1.5 }, { "C5_Fan", -19, -7, 1.6 }, { "C5_Tube", 8, 16, 1.5 }, { "C5_Brain", -4, -15, 1.5 }, { "C5_Anemone", 3, 9, 1.4 }, { "C5_Branch", 16, 10, 1.2 }, { "C5_Fan", 12, -17, 1.3 }, { "C5_Anemone", -9, -4, 1.2 }, { "C5_Tube", -20, 10, 1.1 }, { "C5_Brain", 10, 2, 0.9 } } do
			sea(c[1], P.x + c[2], P.z + c[3], c[4], i * 67, { ghost = c[1] ~= "C5_Brain" })
		end
		for i = 0, 8 do
			local a = i * 0.72 + 0.4
			sea("C5_Kelp", P.x + 21 * math.cos(a), P.z + 21 * math.sin(a), 1.05 + (i % 3) * 0.25, i * 80, { tag = "Sway", attrs = { AngleDeg = 3, Period = 4.5 + i % 3, Rooted = true } })
		end
		W.FK.fish("Angel", 6, CFrame.new(L(P.x, -18, P.z)), V(40, 14, 38), W.deco, 1.1, 6)
		W.FK.fish("Clown", 7, CFrame.new(L(P.x - 4, -33, P.z + 2)), V(34, 9, 30), W.deco, 0.9, 6)
		W.FK.fish("Tang", 8, CFrame.new(L(P.x + 4, -25, P.z)), V(42, 10, 40), W.deco, 1, 8)
		W.FK.fish("Jelly", 5, CFrame.new(L(CAVE.x, CAVE.y + 5, CAVE.z)), V(24, 10, 22), W.deco, 0.9, 1.5)
		for i = 0, 4 do
			local a = i * 1.3
			W.FK.shaft(L(P.x + 12 * math.cos(a), WATER, P.z + 12 * math.sin(a)), L(P.x + 12 * math.cos(a) - 9, -42, P.z + 12 * math.sin(a) + 5), 5, 15, W.deco)
		end
		W.light(part("PoolLight", cf(P.x, -20, P.z), V(1, 1, 1), "BFF6FF", nil, { Transparency = 1, CanCollide = false, CanQuery = false }), "9FEFFF", 46, 1.5)
		-- the way into the grotto has fallen in: dash at it
		local mouth = L(P.x + 25.5, -34, P.z - 7)
		local fallen = W.FK.smash("Rockfall", CFrame.new(mouth) * CFrame.Angles(0, math.rad(16), 0), W.geo, { Sound = "brick", Wet = true })
		for i, r in { { "A", 0, -6, -5 }, { "B", 1, -6, 4 }, { "A", -1, 0.4, 3.6 }, { "B", 0.6, 0.6, -4.4 }, { "C", -0.6, 6, 0.6 }, { "C", 1, 5.4, -6 }, { "C", 0, 5.2, 6.4 } } do
			put("S5_Rock" .. r[1], CFrame.new(mouth) * CFrame.Angles(0, math.rad(16), 0) * CFrame.new(r[2], r[3], r[4]) * CFrame.Angles(i, i * 2, 0), { solo = true, parent = fallen, scale = 1.5 })
		end
		part("Plug", CFrame.new(mouth) * CFrame.Angles(0, math.rad(16), 0), V(4, 17, 19), "A79F9A", nil, { Transparency = 1, CastShadow = false }).Parent = fallen
		W.stencil(CFrame.new(mouth) * CFrame.Angles(0, math.rad(16 + 90), 0) * CFrame.new(0, 0, -5), fallen, 1.6)
		-- inside: someone's treasure, glowing fungus, jellyfish asleep under the roof
		local cy = CAVE.y - CAVE.r / 1.35 + 1.6
		put("C5_Chest", cf(CAVE.x + 6, cy, CAVE.z - 2, -70), { solo = true, scale = 1.2 })
		put("C5_ChestLid", cf(CAVE.x + 6, cy, CAVE.z - 2, -70) * CFrame.new(0, 4.8, -3.2) * CFrame.Angles(math.rad(62), 0, 0) * CFrame.Angles(0, PI, 0), { solo = true, ghost = true, scale = 1.2 })
		for i, g in { { -8, -8, 1.1 }, { 9, 9, 0.9 }, { -4, 11, 0.8 } } do
			local s = put("F_Glow", cf(CAVE.x + g[1], cy - 0.6, CAVE.z + g[2], i * 90), { ghost = true, solo = true, scale = g[3] })
			W.light(s:FindFirstChild("Glow") :: BasePart, "7FF2DC", 26, 1.1)
		end
		sea("C5_Fan", CAVE.x - 9, CAVE.z + 4, 1.1, 30, { y = cy })
		sea("C5_Anemone", CAVE.x + 1, CAVE.z + 9, 1.1, 0, { y = cy })
		put("S5_SignDive", cf(P.x + 18, ground(P.x + 18, P.z + 34) - 0.2, P.z + 34, 28), { solo = true, scale = 1.1 })
	end

	---------------------------------------------------------------- the Mother Tree
	local HT = 152
	local function trunkR(y: number, t: number): number -- same curve as forest.py trunkR
		local lobes = 5.5 * math.max(0, math.cos(3.5 * (t - 0.5 - y * 0.004))) ^ 2 * math.exp(-y / 30)
		return 25 - 11 * (math.max(y, 0) / HT) ^ 0.8 + 15 * math.exp(-y / 11) + lobes
	end
	local G = 7 -- the mound's height under the trunk
	put("T_Trunk", cf(0, G, 0))
	for i = 1, 7 do put("T_Root_" .. i, cf(0, G - 1, 0), { solo = true }) end
	for _, k in { "W", "N", "E", "S" } do put("T_Limb_" .. k, cf(0, G, 0), { solo = true }) end
	put("T_Boughs", cf(0, G, 0), { solo = true, ghost = true })
	part("HollowFloor", cf(0, G - 1, 0) * CFrame.Angles(0, 0, PI / 2), V(3, 34, 34), "7A5A3E", Enum.Material.Ground, { Shape = Enum.PartType.Cylinder })
	-- a bracket fungus growing out of the bark at angle t, its flat top at height y (tree space)
	-- `wide` / `deep` stretch it: neighbours must not overlap, or the next one hangs over your head when you jump.
	local function shelf(t: number, y: number, wide: number, deep: number, inside: boolean?)
		local r = if inside then 15 else trunkR(y, t) + 1.2
		local yaw = math.deg(PI / 2 - t) + (if inside then 180 else 0)
		local m = put("F_Shelf", cf(r * math.cos(t), G + y, r * math.sin(t), yaw), { solo = true })
		local pv = m:GetPivot()
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				local rel = pv:ToObjectSpace(p.CFrame)
				local k = V(wide, 0.62, deep)
				p.Size *= k
				p.CFrame = pv * CFrame.new(rel.Position * k) * rel.Rotation
			end
		end
		for j = 1, 3 do -- bracket fungus grows in colonies: small ones crowd the bark under and beside each big one
			local k = math.sin(t * 37 + j * 2.3)
			local tt, yy = t + (if j % 2 == 0 then -1 else 1) * (0.1 + wide * 0.22) + k * 0.05, y - 2.4 - j * 1.5 + k
			local rr = if inside then 15 else trunkR(yy, tt) + 0.8
			local c = put("F_Shelf", cf(rr * math.cos(tt), G + yy, rr * math.sin(tt), math.deg(PI / 2 - tt) + (if inside then 180 else 0)), { solo = true, ghost = true, scale = 0.13 + 0.05 * j + 0.04 * k })
		end
		return m
	end
	-- outside: step off the south-east root's ridge, round the east and north sides, up to the broad fungus beside the west limb
	for _, f in { { 0.8, 0, 0.5, 1.05 }, { 0.5, 3.5, 0.4, 0.85 }, { 0.14, 7.2, 0.52, 1.15 }, { -0.2, 10.8, 0.42, 0.9 }, { -0.49, 14.6, 0.4, 1 }, { -0.86, 18.1, 0.56, 1.2 }, { -1.2, 21.9, 0.4, 0.85 }, { -1.49, 25.5, 0.42, 1 }, { -1.81, 29.3, 0.44, 1.1 } } do
		shelf(f[1], 27.5 + f[2], f[3], f[4])
	end
	-- inside the hollow: two and a half turns up to the knot-hole (it opens onto the west limb)
	for i = 0, 15 do shelf(PI - 1.0 * (15 - i), 3.4 + 3.5 * i, 0.56, 0.78, true) end
	for i, g in { { 0.6, 0.4, 2.2 }, { 11, 0.4, 5 }, { 13.6, 18, 0.2 }, { 13.6, 34, 3.4 }, { 13.4, 50, 1.2 } } do
		local x, z = g[1] * math.cos(g[3]), g[1] * math.sin(g[3])
		local s = put("F_Glow", if g[2] > 1 then cf(x, G + g[2], z, math.deg(PI / 2 - g[3]) + 180, 60) else cf(x * 0.9, G + g[2], z * 0.9, i * 50), { ghost = true, solo = true, scale = 0.9 })
		W.light(s:FindFirstChild("Glow") :: BasePart, "7FF2DC", 24, 0.8)
	end
	W.zone("FireflyZone", L(0, G + 26, 0), 11)

	---------------------------------------------------------------- crown and limb foliage
	local function clump(kind: string, x: number, y: number, z: number, s: number, yaw: number)
		put("T_Clump_" .. kind, cf(x, G + y, z, yaw), { ghost = true, solo = true, scale = s, tag = if kind == "C" then "Sway" else nil, attrs = if kind == "C" then { AngleDeg = 1.2, Period = 5 } else nil })
	end
	for i = 0, 5 do
		local t = i * PI / 3 + 0.3
		clump(if i % 2 == 0 then "A" else "B", 46 * math.cos(t + 0.3), 192 + (i % 3) * 5, 46 * math.sin(t + 0.3), 1.35, i * 60)
	end
	clump("A", 0, 222, 0, 1.7, 20)
	clump("B", 20, 210, -26, 1.4, 80)
	local LIMB = { -- same numbers as forest.py LIMBS: angle, y, {r, dy}, bend
		W = { PI, 52, { { 17, 0 }, { 38, 1 }, { 62, 4 }, { 86, 5 }, { 104, 12 } }, 0.10, 6.2 },
		N = { -PI / 2 - 0.25, 78, { { 14, 0 }, { 34, 3 }, { 58, 5 }, { 80, 5 }, { 98, 12 } }, -0.16, 5.6 },
		E = { 0.12, 98, { { 12, 0 }, { 32, 2 }, { 56, 4 }, { 78, 5 }, { 94, 12 } }, 0.14, 5.4 },
		S = { PI / 2 + 0.5, 116, { { 12, 0 }, { 28, 3 }, { 48, 6 }, { 68, 12 } }, -0.1, 4.8 },
	}
	-- point i of a limb's centre line; `up` studs above it
	local function limb(k: string, i: number, up: number): Vector3
		local d = LIMB[k]
		local q = d[3][i]
		local t = d[1] + d[4] * (i - 1) / (#d[3] - 1) * 2
		return V(q[1] * math.cos(t), d[2] + q[2] + up, q[1] * math.sin(t))
	end
	for k, d in LIMB do
		local n = #d[3]
		local tip, mid = limb(k, n, 0), limb(k, n - 1, 0)
		clump("A", tip.X * 1.06, tip.Y + 22, tip.Z * 1.06, 0.95, d[2] * 7)
		local side = V(-mid.Z, 0, mid.X).Unit
		for s = -1, 1, 2 do
			if s == ({ W = 1, N = 1, E = -1 })[k] then continue end -- open toward the vine rings (forest.py boughs() matches)
			local p = mid + side * (s * 30)
			clump(if s > 0 then "B" else "A", p.X, p.Y + 22, p.Z, 0.95, d[2] * 3 + s * 50)
			local q = limb(k, math.max(2, n - 2), 0) + side * (s * 26)
			clump("C", q.X, q.Y + 24, q.Z, 1.3, s * 70)
		end
		for _, i in { 2, 3 } do -- vines trail from the underside
			local p = limb(k, i, -d[5] + 1)
			put("T_Vine", cf(p.X, G + p.Y, p.Z, i * 70), { ghost = true, solo = true, tag = "Sway", attrs = { AngleDeg = 3, Period = 4 + i } })
		end
		local p = limb(k, 2, -d[5] - 0.5)
		local lan = put("T_Lantern", cf(p.X * 1.25, G + p.Y, p.Z * 1.25), { ghost = true, solo = true, scale = 1.2, tag = "Sway", attrs = { AngleDeg = 6, Period = 3 } })
		W.light(lan:FindFirstChild("Glow") :: BasePart, "FFD98A", 22, 1.2)
	end

	---------------------------------------------------------------- soft toadstools (lilac + cream spots = bounce)
	local function toad(x: number, y: number, z: number, footY: number, scale: number, rise: number, groundY: number?)
		local capTop = y
		local cap = put("F_ToadCap", cf(x, capTop, z, x * 9), { solo = true, scale = scale })
		local stem = put("F_ToadStem", cf(x, capTop - 5 * scale, z), { solo = true, scale = scale })
		local h = capTop - 5 * scale - footY
		for _, p in stem:GetDescendants() do
			if p:IsA("BasePart") then -- stretch the stem to the ground
				p.Size = V(p.Size.X, h, p.Size.Z)
				p.CFrame = cf(x, footY + h / 2, z, 180)
			end
		end
		W.bounce(cap, cf(x, capTop - 1.6 * scale, z), V(15 * scale, 3 * scale, 15 * scale), rise)
	end
	do -- a toadstool at the side of the broad fungus where the rope bridge lands: up to the north limb. The way across stays open.
		local t = -2.36 - 0.36
		local r = trunkR(60, t) + 6
		toad(r * math.cos(t), G + 63.5, r * math.sin(t), G + 59.8, 0.55, 34)
	end
	-- the fairy ring, on the open grass between the pond and the south-east root
	local ring, caps = V(84, 0, 34), {}
	for i = 0, 7 do
		local t = i * PI / 4 + 0.35
		local r = 17 + (i % 3) * 1.2
		local x, z = ring.X + r * math.cos(t), ring.Z + r * math.sin(t)
		local g = ground(x, z)
		local s = ({ 0.62, 0.5, 0.8, 0.55, 0.7, 0.95, 0.58, 0.74 })[i + 1]
		toad(x, g + 5 + s * 4, z, g - 1, s, 14 + s * 16)
		table.insert(caps, { cf = cf(x, g + 5 + s * 4, z), size = V(13 * s, 2.4, 13 * s), color = hex("F6E7A8") })
	end
	-- the old rule about fairy rings: go round on the caps and do not touch the grass
	W.FK.puzzle("FairyRing", cf(ring.X, ground(ring.X, ring.Z), ring.Z), { Kind = "All", Need = 5, AirOnly = true, Banana = "ring", Done = "THE RING WAKES UP!", Card = "5 CAPS, NEVER THE GRASS", Icon = "🍄", Near = 40 }, caps, W.geo)
	put("T_Flowers", cf(ring.X, ground(ring.X, ring.Z), ring.Z), { ghost = true, solo = true, scale = 1.5 })

	---------------------------------------------------------------- pond: one patch of lily pads, the way they really spread
	for i, p in { { -2, 120, 1 }, { -16, 108, 1.08 }, { 5, 101, 0.95 }, { -10, 89, 1.1 }, { 11, 83, 0.9 }, { -28, 92, 0.9 }, { -4, 71, 1 } } do
		local lily = W.FK.lily(L(p[1], WATER + 0.7, p[2]), 8 * p[3], W.geo)
		for _, d in lily:GetChildren() do
			if d.Name == "Body" then d.Transparency = 1 else d:Destroy() end
		end
		put("T_Lily", cf(p[1], WATER + 0.75, p[2], i * 77), { ghost = true, solo = true, scale = p[3], parent = lily })
	end
	for i, p in { { -20, 121, 0.5 }, { 16, 113, 0.42 }, { -34, 107, 0.6 }, { 22, 92, 0.5 }, { -22, 75, 0.45 }, { 14, 70, 0.36 } } do
		put("T_Lily", cf(p[1], WATER + 0.3, p[2], i * 50), { ghost = true, solo = true, scale = p[3] })
		if i % 2 == 0 then put("T_Lotus", cf(p[1], WATER + 0.5, p[2], i * 31), { ghost = true, solo = true, scale = 0.8 }) end
	end

	---------------------------------------------------------------- the fallen log bridges the river east of the pond
	local lz, lx = 100, 62
	put("T_Log", cf(lx, 2.2, lz, 84, 0, -2))
	do -- both ends boarded up long ago, and rotten since
		for s = -1, 1, 2 do
			local at = CFrame.new(L(lx, 2.2, lz)) * CFrame.Angles(0, math.rad(84), 0) * CFrame.new(s * 30.5, 7, 0) * CFrame.Angles(0, PI / 2, 0)
			local m = W.FK.smash(if s < 0 then "LogBoards" else "LogBoardsFar", at, W.geo, { Sound = "wood" })
			for i = 0, 2 do put("S5_Plank", at * CFrame.new(0.3 * (i - 1), (i - 1) * 4, i * 0.1) * CFrame.Angles(0, 0, math.rad((i - 1) * 7 + 3)), { solo = true, parent = m, scale = 0.8 }) end
			W.stencil(at * CFrame.new(0, 0.4, s * 0.9) * CFrame.Angles(0, if s < 0 then 0 else PI, 0), m, 1.25)
		end
		W.snap(W.put("K_SignSlide", cf(51, 4, 141, 172), { solo = true }))
	end
	-- the pond bites: whoever crosses the pads has company
	for i, c in { { 20, 116, -34, 112 }, { 26, 91, -38, 86 }, { 18, 74, -26, 78 } } do W.FK.chomper(L(c[1], WATER, c[2]), L(c[3], WATER, c[4]), 13, 3.8, i * 1.3, W.geo) end
	put("S5_SignFish", cf(17, ground(17, 136) - 0.2, 136, -22), { solo = true, scale = 1.1 })
	W.FK.fish("Piranha", 9, CFrame.new(L(-8, WATER - 4.5, 96)), V(54, 2, 50), W.deco, 0.8, 9)
	-- bulb plants: hop in, get spat out. One by the plunge pool up to the treehouse, one in the meadow up to the east limb
	local function spitter(x: number, z: number, target: Vector3, apex: number)
		local g = ground(x, z)
		local flat = V(target.X - x, 0, target.Z - z).Unit
		local at = CFrame.lookAlong(L(x, g - 0.5, z), flat)
		local m = Instance.new("Model")
		m.Name, m.WorldPivot = "BulbPlant", at
		m:SetAttribute("Target", L(target.X, target.Y, target.Z))
		m:SetAttribute("Apex", apex)
		m:SetAttribute("Style", "Plant")
		m.Parent = W.geo
		local bulb = put("K_Spitter", at, { ghost = true, solo = true, parent = m })
		bulb.Name = "Bulb"
		local zone = part("Zone", at * CFrame.new(0, 8, 0), V(6.5, 9, 6.5), "FFFFFF", nil, { Transparency = 1, CanCollide = false, CanQuery = false })
		local mouthPart = part("Mouth", at * CFrame.new(0, 8.5, 0), V(1, 1, 1), "FFFFFF", nil, { Transparency = 1, CanCollide = false, CanQuery = false })
		zone.Parent, mouthPart.Parent = m, m
		part("BulbBody", at * CFrame.new(0, 3.6, 0) * CFrame.Angles(0, 0, PI / 2), V(7.2, 7.4, 7.4), "B3261E", nil, { Shape = Enum.PartType.Cylinder, Transparency = 1, CastShadow = false })
		for a = 0, 3 do part("LeafStep", at * CFrame.Angles(0, a * PI / 2, 0) * CFrame.new(0, 1.8, 5.8), V(6, 3.6, 4), "2F7A35", nil, { Transparency = 1, CastShadow = false }) end -- its leaves are steps up to the lips
		CS:AddTag(m, "Cannon")
	end
	for _, r in { { "C", -38, -162, 1, 130 }, { "A", 30, 128, 1, 40 }, { "B", -40, 128, 1.1, 10 }, { "A", -52, 46, 1.1, 200 }, { "B", 40, 66, 1, 80 }, { "A", 118, 112, 1.2, 10 },
		{ "B", 96, 104, 0.9, 60 }, { "A", -140, 40, 1.2, 300 }, { "C", 149, 16, 1, 240 }, { "B", 124, -50, 1.2, 33 }, { "A", -70, -92, 1, 70 }, { "B", 64, -78, 1.3, 170 } } do
		put("T_Rock_" .. r[1], cf(r[2], ground(r[2], r[3]) - 2.5 * r[4], r[3], r[5]), { scale = r[4] })
	end

	---------------------------------------------------------------- the old tree by the waterfall and its treehouse
	local E = V(-112, 0, -98)
	local eg = ground(E.X, E.Z) + 2 -- the turf stands that much over the sums
	local DK = G + 60 -- deck height
	put("T_Elder", cf(E.X, eg - 1.6, E.Z, 40), { solo = true })
	put("T_Deck", cf(E.X, DK, E.Z), { solo = true })
	for i = 0, 7 do -- rail all round except where the swing arrives (south-east) and the bridge leaves (east)
		local a = i * 45
		if i ~= 1 and i ~= 2 then put("T_Rail", cf(E.X, DK, E.Z, a), { solo = true, ghost = true }) end
	end
	for i = 0, 5 do
		local t = i * PI / 3 + 0.5
		clump(if i % 2 == 0 then "B" else "A", E.X + 38 * math.cos(t), eg + 98 + i * 3 - G, E.Z + 38 * math.sin(t), 0.95, i * 55)
	end
	clump("A", E.X, eg + 118 - G, E.Z, 1.2, 0)
	local lan = put("T_Lantern", cf(E.X + 15, DK + 13, E.Z + 8), { ghost = true, solo = true, scale = 1.3, tag = "Sway", attrs = { AngleDeg = 5, Period = 3 } })
	W.light(lan:FindFirstChild("Glow") :: BasePart, "FFD98A", 30, 1.5)
	-- cabin on the deck's back edge, a ladder of deck round it
	put("T_Hut", cf(E.X - 25, DK - 0.6, E.Z - 14, 60), { scale = 0.82, solo = true })
	put("T_Deck", cf(E.X - 25, DK - 0.6, E.Z - 14), { scale = 0.6, solo = true })
	for i, q in { { 9, 12 }, { 12.5, 10 }, { -13, 8 }, { -10.5, 12.5 }, { 4, -15 } } do -- the old picker's jars
		local at = cf(E.X + q[1], DK, E.Z + q[2], i * 50)
		put("S5_Pot", at, { solo = true, scale = 0.9 - (i % 2) * 0.15, parent = W.FK.smash("Jar" .. i, at, W.geo, { Light = true, Sound = "pot" }) })
	end
	part("HutFloor", cf(E.X - 25, DK - 1.2, E.Z - 14) * CFrame.Angles(0, 0, PI / 2), V(1, 14, 14), "B98556", Enum.Material.Wood, { Shape = Enum.PartType.Cylinder })
	-- vine ring: swing from the west limb to the treehouse
	local function vineRing(x: number, y: number, z: number, topY: number)
		W.Kit.grapple(L(x, y, z), W.geo)
		put("T_Vine", cf(x, topY, z, x * 13), { ghost = true, solo = true, scale = math.max(0.6, (topY - y) / 26) })
	end
	vineRing(-112, G + 84, -48, G + 106)
	clump("B", -112, 112, -48, 0.9, 30)

	-- the long rope bridge back to the Mother Tree (96 studs), landing on a broad fungus on the north-west side
	local bt = -2.36
	local bridgeEnd = V((trunkR(58, bt) + 10) * math.cos(bt), DK, (trunkR(58, bt) + 10) * math.sin(bt))
	local from = V(E.X, DK, E.Z) + (V(bridgeEnd.X - E.X, 0, bridgeEnd.Z - E.Z)).Unit * 20
	local span = (bridgeEnd - from).Magnitude
	local mid = (from + bridgeEnd) / 2
	put("T_RopeBridge", CFrame.lookAt(L(mid.X, DK, mid.Z), L(bridgeEnd.X, DK, bridgeEnd.Z)) * CFrame.Angles(0, PI / 2, 0), { scale = span / 60, solo = true })
	shelf(bt - 0.06, 60, 1.4, 1.3)

	---------------------------------------------------------------- north limb: three vine rings over the glade (fast) or the bark path (safe)
	for i = 1, 5 do shelf(-1.8 + 0.33 * i, 84.9 + 3.35 * i + (i % 2) * 0.3, 0.38 + (i % 3) * 0.05, 0.85 + (i % 2) * 0.25) end
	for i, p in { { -10, 118, -98 }, { 46, 124, -76 }, { 84, 130, -22 } } do
		vineRing(p[1], G + p[2], p[3], G + p[2] + 24)
		clump(if i == 2 then "A" else "B", p[1], p[2] + 34, p[3], 0.85, i * 80)
	end
	-- east limb -> south limb
	for i = 1, 4 do shelf(0.14 + 0.36 * i, 104.75 + 3.7 * i, 0.46, 1) end
	-- south limb: the last toadstool throws you into the crown nest
	local sl = limb("S", 2, LIMB.S[5] - 1):Lerp(limb("S", 3, LIMB.S[5] - 1), 0.4)
	toad(sl.X, G + sl.Y + 6, sl.Z, G + sl.Y - 1, 0.85, 60)

	---------------------------------------------------------------- crown nest: the goal
	local NY = G + 162
	put("T_Nest", cf(0, NY, 0), { solo = true })
	local bloom = put("T_Bloom", cf(0, NY + 0.4, -5), { solo = true, ghost = true, tag = "GlowBreathe" })
	W.light(bloom:FindFirstChild("Glow") :: BasePart, "FFE58A", 60, 2.5)
	-- the way home: a living vine from the nest down over the glade to the log, off to the side so it never cuts across the tree
	do
		local a, b = V(19, NY + 12, 17), V(98, ground(98, 92) + 15, 92)
		W.ride("ZipLine", { L(a.X, a.Y, a.Z), L(b.X, b.Y, b.Z) }, "6F9E57", 0.5)
		local len = (b - a).Magnitude
		local n = math.round(len / 20)
		local along = CFrame.lookAt(L(a.X, a.Y, a.Z), L(b.X, b.Y, b.Z)) * CFrame.Angles(0, PI / 2, 0)
		for i = 0, n - 1 do put("F_Vine", along * CFrame.new((i + 0.5) * len / n, 0, 0) * CFrame.Angles(i * 1.9, 0, 0), { ghost = true, solo = true, scale = len / n / 20 }) end
		put("F_VinePost", cf(b.X, b.Y, b.Z, -45), { solo = true })
		put("F_VinePost", cf(a.X - 1, a.Y, a.Z - 1, -45), { solo = true })
	end

	---------------------------------------------------------------- waterfall at the head of the river
	local wx, wz = -60, -172
	local fallTop = math.min(ground(wx, wz - 34), 82)
	for i = 0, 2 do
		local sheet = part("Fall", cf(wx + (i - 1) * 9, (fallTop + WATER) / 2, wz - 2 - i % 2 * 1.4, 18, -4), V(12, fallTop - WATER + 4, 1), "BDEFEA", Enum.Material.Glass,
			{ Transparency = 0.35, CanCollide = false, CanQuery = false, CastShadow = false })
		for _, f in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local t = Instance.new("Texture")
			t.Name, t.Face, t.Texture, t.Color3 = "SkywaterFlow", f, "rbxassetid://87656556250953", hex("F2FFFC")
			t.StudsPerTileU, t.StudsPerTileV, t.Parent = 12, 18, sheet
		end
		sheet:SetAttribute("Speed", -16)
		CS:AddTag(sheet, "WaterFlow")
	end
	for i = -1, 1 do W.Kit.waterfallMist(L(wx + i * 8, WATER + 2, wz + 6), W.deco) end

	---------------------------------------------------------------- forest: trees on the cliffs and at the glade's edge, undergrowth
	local function clear(x: number, z: number, river_: number): boolean
		return segDist(x, z) > river_ and (x + 12) ^ 2 + (z - 96) ^ 2 > 44 ^ 2 and (x - POOL.x) ^ 2 + (z - POOL.z) ^ 2 > 38 ^ 2 and pathDist(x, z) > 10 and (x - ring.X) ^ 2 + (z - ring.Z) ^ 2 > 30 ^ 2
	end
	local kinds = { "A", "B", "C" }
	for i = 0, 33 do
		local t = i / 34 * 2 * PI + rng:NextNumber(-0.06, 0.06)
		local r = 196 + (i % 3) * 11
		local x, z = r * math.cos(t), r * math.sin(t)
		if math.abs(x - wx) > 24 or z > 0 then
			put("T_Tree_" .. kinds[i % 3 + 1], cf(x, ground(x, z) - 1, z, i * 67), { solo = true, ghost = true, scale = rng:NextNumber(0.95, 1.35) })
		end
	end
	for _, p in { { 128, 18, 0.9, "B" }, { 118, -92, 1, "A" }, { 34, -138, 0.95, "C" }, { -24, -138, 0.8, "B" }, { -140, -8, 0.9, "A" }, { 48, 146, 0.7, "B" }, { -62, 138, 0.8, "A" }, { -128, 84, 0.95, "C" }, { 100, 132, 0.8, "C" } } do
		put("T_Tree_" .. p[4], cf(p[1], ground(p[1], p[2]) - 1, p[2], p[1]), { scale = p[3], solo = true, solid = false })
	end
	for i = 1, 210 do
		local t, r = rng:NextNumber(0, 2 * PI), 30 + 122 * math.sqrt(rng:NextNumber())
		local x, z = r * math.cos(t), r * math.sin(t)
		if clear(x, z, 17) and (r > 46) then
			local kind = if i % 7 == 0 then "T_Flowers" elseif i % 3 == 0 then "T_Fern" elseif i % 11 == 0 then "T_Shrooms" else "T_Grass"
			put(kind, cf(x, ground(x, z) - 0.2, z, i * 51), { ghost = true, solo = true, scale = rng:NextNumber(0.75, 1.25) * (if kind == "T_Grass" then 0.6 else 1), noShadow = kind == "T_Grass", tag = if kind == "T_Shrooms" then nil else "Brush" }) -- it leans out of your way (WorldFX)
		end
	end
	for _, p in { { -46, 112 }, { -50, 92 }, { 28, 124 }, { 34, 92 }, { -30, 126 }, { 84, 112 }, { 134, 82 }, { -104, 44 }, { -118, -18 }, { -78, 70 } } do
		put("T_Reeds", cf(p[1], WATER - 2, p[2], p[1] * 3), { ghost = true, solo = true, tag = "Sway", attrs = { AngleDeg = 2, Period = 4 } })
	end
	W.zone("FlutterZone", L(ring.X, 14, ring.Z), 18)
	W.zone("FlutterZone", L(-20, 12, 60), 16)
	W.zone("FireflyZone", L(-100, 12, -40), 20)

	---------------------------------------------------------------- the Bark Walk (2D, round the old tree): in by the hole at its foot, up and round, out on the treehouse deck
	do
		local R = 12.5 -- the picture plane bends round the trunk this far from its middle
		local look = CFrame.Angles(0, 0.3, 0):VectorToWorldSpace(V(-E.X, 0, -E.Z).Unit) -- the open side: the cliff is close behind the tree
		local axis = CFrame.lookAlong(L(E.X, eg + 25.5, E.Z), look)
		local function at(x: number, y: number, off: number?): CFrame return axis * CFrame.Angles(0, -x / R, 0) * CFrame.new(0, y, -R - (off or 0)) end
		local side = CFrame.Angles(0, 0.72, 0):VectorToWorldSpace(look) -- beside the first ledges, not under them
		local door = CFrame.lookAlong(L(E.X, eg - 0.4, E.Z) + side * 15.2, side)
		local mouth = W.cut("Bark", door, "9BE38A", 0.94)
		W.spot("BarkWalk", door * CFrame.new(0, 4.5, -15) * CFrame.Angles(0, math.pi, 0))
		local ledges = { { 2, -17.5, 8 }, { -9, -12.5, 8 }, { -18, -7, 7 }, { -5, -2.5, 13 }, { 9, 2.5, 8 }, { 18, 8, 7 }, { -6, 12.5, 9 }, { 6, 16, 7 }, { 15, 20, 8 } }
		local items = { { x = 14, y = -23.5, w = 16, h = 3, kind = "solid" } }
		for _, q in ledges do table.insert(items, { x = q[1], y = q[2], w = q[3], h = 1.6, kind = "oneway" }) end
		for _, q in {
			{ x = -9, y = -0.2, w = 4, h = 2.6, kind = "hazard", move = { dx = 8, dy = 0, period = 4.4, phase = 0 } }, -- 11: the beetle walks his beat
			{ x = -15.5, y = 2.2, w = 5, h = 2, kind = "bounce" }, -- 12: the snail
			{ x = 1, y = 22.5, w = 2.2, h = 3.2, kind = "hazard", move = { dx = 0, dy = -18, period = 2.8, phase = 0 } }, -- 13: sap
			{ x = 12.4, y = 10.6, w = 4, h = 3.4, kind = "hazard", move = { dx = -2.6, dy = 0, period = 1.1, phase = 0 } }, -- 14: the woodpecker, who has opinions
			{ x = -6, y = 15, w = 3, h = 3, kind = "check" },
			{ x = -18, y = -2.4, w = 2.6, h = 2.6, kind = "mini" }, { x = 18, y = 14.6, w = 2.6, h = 2.6, kind = "mini" }, { x = -17, y = 17, w = 2.6, h = 2.6, kind = "mini" },
		} do table.insert(items, q) end
		local stage = W.FK.stage2d({ name = "BarkWalk", mode = "run", wrap = R, view = Vector2.new(46, 30), fov = 44, cf = axis, size = Vector2.new(44, 50), entry = Vector2.new(17, -19), exit = Vector2.new(18.5, 23.4), banana = "bark", door = "Hole",
			entryMouth = mouth, exitMouth = L(E.X + 15, DK + 4, E.Z + 4), exitFling = V(10, 22, 8), items = items }, W.geo)
		local function on2(asset: string, x: number, y: number, off: number, item: number?, o: { [string]: any }?): Model
			local t = o or {}
			t.ghost, t.solo, t.parent = true, true, if item then stage else nil
			local m = put(asset, at(x, y, off), t)
			if item then m.Name = "Item" .. item end
			return m
		end
		for i = 0, 1 do on2("B7_Ledge", 10 + i * 8, -22, 2.5) end
		for _, q in ledges do -- as many pieces as it is wide
			if q[3] > 11 then
				on2("B7_Ledge", q[1] - 3, q[2] + 0.8, 2.5)
				on2("B7_LedgeShort", q[1] + 4, q[2] + 0.8, 2.5)
			else
				on2("B7_Ledge", q[1], q[2] + 0.8, 2.5, nil, { scale = if q[3] < 8 then 0.94 else 1 })
			end
		end
		on2("B7_Beetle", -9, -1.6, 3, 11, { scale = 0.9 })
		on2("B7_LedgeShort", -15.5, 0.4, 2.5)
		on2("B7_Snail", -15.5, 3.2, 3, 12)
		on2("B7_Sap", 1, 22.5, 3, 13, { scale = 0.8 })
		on2("B7_Pecker", 12.4, 10.6, 2.4, 14, { scale = 0.62 })
		on2("B7_Knot", 18.5, 19.4, 0.2, nil, { scale = 0.86 })
		for i, c in { { -2, -8, 0 }, { 8, 8.5, 1 }, { -10, 20, 2 } } do on2("B7_Carving", c[1], c[2], 1.2, nil, { scale = 0.9, tag = "GlowBreathe" }) end
		for i, f in { { 22, -20 }, { -14, -14 }, { 14, 4 }, { -12, 14 } } do W.light(part("BarkLight", at(f[1], f[2] + 4, 7), V(1, 1, 1), "FFFFFF", nil, { Transparency = 1, CanCollide = false, CanQuery = false }), if i % 2 == 0 then "9BE38A" else "FFD98A", 22, 1.2) end
	end

	---------------------------------------------------------------- a cave in the east cliff, stopped up with rocks; a chestnut that could do something about it
	do
		local function hollow(x: number, y: number, z: number, r: number) terrain:FillBall(L(x, y, z), r, Enum.Material.Air) end
		for i = 0, 6 do hollow(150 + i * 5.4, 11 + i * 0.4, -24 - i * 0.8, 8.5) end
		hollow(190, 15, -30, 13)
		hollow(198, 14, -24, 10)
		W.boomWall("CliffPlug", cf(153, ground(146, -24) - 1.4, -24, 90), 3, 3, "THERE IS A CAVE IN THERE!", { view = V(-1, 0.3, 0.2) })
		W.boomer("Chestnut", cf(112, ground(112, -40), -40, 90), { Fuse = 9 })
		for i, q in { { 186, -38 }, { 196, -18 }, { 202, -30 } } do
			local m = put("T_GlowShrooms", cf(q[1], 4.4, q[2], i * 80), { ghost = true, solo = true, scale = 0.8 })
			local p = m:FindFirstChildWhichIsA("BasePart")
			if p then W.light(p, "7FF2DC", 26, 1.6) end
		end
		W.zone("FireflyZone", L(190, 12, -28), 8)
	end

	---------------------------------------------------------------- start, checkpoints, bananas
	-- targets read off the limbs, so they can only be set down here
	local tl = limb("E", 4, LIMB.E[5] + 1)
	spitter(110, -4, V(tl.X, G + tl.Y, tl.Z), 16)
	spitter(-36, -118, V(E.X + 15, DK + 1, E.Z - 9), 22)
	W.start(0, 4.2, 160, V(0, 0, -1))
	W.Kit.checkpoint(1, L(limb("W", 2, 0).X, G + limb("W", 2, 6.4).Y, limb("W", 2, 0).Z), W.M.Checkpoints)
	W.Kit.checkpoint(2, L(E.X + 12, DK + 0.1, E.Z + 9), W.M.Checkpoints)
	W.Kit.checkpoint(3, L(limb("E", 2, 0).X, G + limb("E", 2, 5.6).Y, limb("E", 2, 0).Z), W.M.Checkpoints)
	local function on(k: string, i: number): (number, number, number)
		local p = limb(k, i, LIMB[k][5] + 4)
		return p.X, G + p.Y, p.Z
	end
	---------------------------------------------------------------- a trial over the pond, acorns with a grudge, and a tomb that wants its faces straight
	W.snap(W.trial("pond", cf(-7, 8, 146), { V(-2, 5, 120), V(-16, 5, 108), V(5, 5, 101), V(-10, 5, 89), V(11, 5, 83) }, 15))
	for _, n in { { 16, -72 }, { 40, -70 }, { 24, -96 } } do W.baddie("Acorn", n[1], ground(n[1], n[2]), n[2], 24, "nuts") end
	local tombBunch: () -> ()
	do
		local T = V(96, 0, -92)
		local tg = ground(T.X, T.Z) - 0.5
		local face = CFrame.lookAt(L(T.X, tg, T.Z), L(40, tg, -36)) -- looks in at the tree
		local function slab(x, y, z, w, h, d, r) part("Tomb", face * CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(r or 0)), V(w, h, d), "9A948E", Enum.Material.Slate, { MaterialVariant = "L2_StoneFace" }) end
		slab(-9.6, 8, 8, 4, 17, 18) slab(9.6, 8, 8, 4, 17, 18) slab(0, 8, 16, 20, 17, 4)
		slab(0, 17.6, 7.4, 25, 3.4, 21, 1.5) slab(0, 20.2, 8, 17, 2.4, 14, -2)
		W.totems("tomb", face * CFrame.new(0, 0, -17), { 1, 3, 4 }, 16, face * CFrame.new(0, 0, 0.6))
		local s1 = put("F_Glow", face * CFrame.new(-5, 0, 12), { ghost = true, solo = true, scale = 0.8 })
		W.light(s1:FindFirstChild("Glow") :: BasePart, "7FF2DC", 22, 1)
		local b = (face * CFrame.new(0, 5.4, 8.6)).Position - W.O
		local out = face.LookVector
		tombBunch = function() W.bunch("tomb", "Face Value", "Three totems and a door with three pictures on it", b.X, b.Y, b.Z, { view = out * 1 + V(0, 0.28, 0) }) end
	end

	W.bunch("log", "Log Off", "Something is boarded up inside the fallen log", 62, 9.8, 100)
	W.bunch("pond", "Lily Hopper", "Stomp the stopwatch by the pond", 26, ground(26, 72) + 6, 72)
	W.bunch("ring", "Circle of Fungi", "Round the fairy ring on the caps, never touching the grass", ring.X, ground(ring.X, ring.Z) + 20, ring.Z)
	W.bunch("nuts", "Nut Job", "Three acorns behind the tree are asking for it", 27, ground(27, -80) + 8.5, -80)
	W.bunch("hollow", "Heartwood", "The great tree is hollow. Climb inside", 0, G + 34, 0)
	W.bunch("hut", "Treehouse Rules", "Somebody lives in the old tree by the waterfall", E.X - 25, DK + 4.6, E.Z - 14)
	W.bunch("swing", "Swing Voter", "Between the second vine ring and the third: let go and fly", 66, G + 129, -48)
	do
		local x, y, z = on("S", 2)
		W.bunch("south", "Fun Guy", "Follow the fungus round to the south limb", x, y, z)
	end
	W.bunch("spit", "Spit Take", "Let a bulb plant in the meadow swallow you", (110 + tl.X) / 2, G + tl.Y + 12, (-4 + tl.Z) / 2)
	W.bunch("falls", "Behind the Falls", "Waterfalls always have something behind them", wx, WATER + 6.6, wz - 12, { view = V(0.5, 0.3, 1) })
	tombBunch()
	W.bunch("grotto", "Sunken Treasure", "Dive in the blue pool: dash into the rocks at the bottom", CAVE.x + 1, CAVE.y - 1, CAVE.z)
	W.bunch("bark", "The Bark Walk", "The old tree has a Kevin-shaped hole in it. Up and round and round", E.X + 11, DK + 5, E.Z + 13)
	W.bunch("boom", "Nutcracker", "Rocks in the east cliff. There is a chestnut with a temper in the meadow", 192, 10, -28, { view = V(-1, 0.15, 0.1) })
	W.bunch("nest", "King of the Canopy", "All the way up, in the nest", 0, NY + 5.6, 4)
	W.raceArch(-16, 4, 172, 180)
	W.finish(0, NY + 5, 4, V(10, 10, 10))
	W.board(cf(21, 10, 166, 66), V(11, 14, 0.8), "C99A63", "FFF6E0", Enum.Material.WoodPlanks)
	for _, s in { -4.6, 4.6 } do part("BoardPost", cf(21, 6.5, 166, 66) * CFrame.new(s, 0, 0.8), V(1, 13, 1), "7A5132", Enum.Material.Wood) end
	W.peelway(cf(0, ground(0, 177) - 0.2, 177), { home = true, out = V(0, 34, -19) })
	return W.done()
end
