-- Section F "Feature Library placements" (Batch 4) - design + maths: docs/art-revamp2/sections/F_features.md.
-- Loaded by tools/maps/KiteRun.luau: fn()(ctx), ctx.FK = FeatureKit. All numbers K-local (x east, y up, z south); heights are deck
-- tops. Additive only: nothing on the probed main line moves. Each feature Model is named F_<slot>_<what> with a `Why` attribute.
-- Slot 5 (geyser / mushroom up the Kite Tower) is DROPPED by the numbers (see F_features.md): no code.
return function(ctx)
	-- per-slot switches: a slot that fails its probe is PARKED by setting it false (its code stays)
	local BUILD = { [1] = true, [2] = true, [3] = true, [4] = true }
	local L, FK, part, geo, col = ctx.L, ctx.FK, ctx.part, ctx.geo, ctx.colors
	local n = 0
	local function why(m: Instance, name: string, text: string)
		m.Name = name
		m:SetAttribute("Why", text)
		n += 1
	end

	-- 1. EASY route B -> C: three timed gangplanks round the outside of the kick chimney's west wall (no wall kicks needed).
	-- P1 out of the wall's north end (over B's west edge), P2 out of its outer west face, P3 out of C's west face; +3 / +3.5 /
	-- +0.5 / +3 steps. Each plank lags the one below by 0.7 s, so a climber who boards P1 finds the next one out.
	if BUILD[1] then
		local GW = "the workshop's loading gangplanks, slid in and out by the mill; EASY route B -> C for players who cannot wall-kick"
		local planks = {
			{ c = L(-66.75, 16.5, 143.5), look = Vector3.new(0, 0, -1), size = Vector3.new(4.5, 1, 5), off = 0 }, -- top 17
			{ c = L(-71, 20, 152.5), look = Vector3.new(-1, 0, 0), size = Vector3.new(9, 1, 4), off = -0.7 }, -- top 20.5
			{ c = L(-69.5, 20.5, 167.5), look = Vector3.new(-1, 0, 0), size = Vector3.new(10, 1, 7), off = -1.4 }, -- top 21 -> C 24
		}
		for i, p in planks do
			why(FK.timed(CFrame.lookAt(p.c, p.c + p.look), p.size, geo, p.off), "F_1_Gangplank" .. i, GW)
		end
		-- probe fix: a fall off P2 / P3 carried west over the 6-high rim (x -75) and south over it (z 185): off the map twice.
		-- Windbreak sails on the rim (like FenceW further north) keep every fall in the basin strip (way back: under B to RecoverB).
		part({ Name = "F_1_WestSail", Size = Vector3.new(1.5, 41, 47), CFrame = CFrame.new(L(-74.25, 11.5, 161.5)), Color = col.CREAM,
			Material = Enum.Material.SmoothPlastic }, geo)
		part({ Name = "F_1_SouthSail", Size = Vector3.new(35, 34, 1.5), CFrame = CFrame.new(L(-57.5, 8, 184.25)), Color = col.CREAM,
			Material = Enum.Material.SmoothPlastic }, geo)
		n += 2
	end

	-- 2. EASY route K1 -> Q: collapsing pier walkway SOUTH of the jump line (K1 top 20 -> Q top 16, 21.5 long, 8 planks). Clear of
	-- RecoverQ's pad (z 65..75) by 2.8+, of the Glide Kite line (z 70) and of the K1 -> Q jump lane. A fall lands by RecoverQ.
	if BUILD[2] then
		for _, m in FK.bridge(L(140, 19.5, 77), L(160, 15.5, 85), 8, 5, geo, "F2_PierWalk") do
			why(m, "F_2_PierWalk",
				"the old pier walkway nobody mended; EASY route K1 -> Q for players who dropped early off the Glide Kite (keep running)")
		end
	end

	-- 3. FAST route on Q: Peel Boost strip at Q's north end aimed south down SlideRamp 2's west half (x 175). On paper the 62 / 16
	-- hop lands on Q at z 82..86; in Play it left at 39-48 flat and landed at z 67..75 (15+ before the lip, 20+ before the
	-- DuckBeam); slide, duck the beam, kerb -> B4 (1.5 / 1.7) -> Pinwheel 2 caught.
	if BUILD[3] then
		why(FK.boost(CFrame.lookAt(L(175, 16, 54), L(175, 16, 55)), Vector3.new(6, 1, 4), geo), "F_3_Slipway",
			"a waxed slipway the dockhands slide kite crates down; FAST route: speed before the duck beam and Pinwheel 2")
	end

	-- 4. FINALE: the Parcel Cannon on the Bell Loft's loading jetty -> S. Flat throw (Apex 0) from the mouth (-1.5, 52, 23.5) to
	-- (-52.5, 32.47, 10.59): passes south of the Bell Line gantry, under the rope's end, through the Finish box 1.6 from B10 with
	-- no input and 3.7 with W held due west (probe: W bends the path 3.5 south), lands on S at ~73 flat (11 of room to the west
	-- parapet + finish sail; a short throw lands on N). The north sail behind the existing parapet catches a flyer who steers
	-- north for 0.3 s or more (probe 1: one landed on top of the parapet at the map edge).
	if BUILD[4] then
		ctx.deckP("F_4_Jetty", 4, 15, 8, 30, 46)
		ctx.deckP("F_4_JettyWest", -3, 4, 22, 30, 46)
		local target = L(-52.5, 32.47, 10.59)
		local mouth = L(-1.5, 46, 23.5)
		local d = Vector3.new(target.X - mouth.X, 0, target.Z - mouth.Z).Unit
		why(FK.cannon(mouth - d * 2.5, target, geo, 0), "F_4_ParcelCannon",
			"the harbour's parcel mortar lobbing the day's last sack home; FINALE: a second way home beside the Bell Line")
		part({ Name = "F_4_NorthSail", Size = Vector3.new(42.5, 14, 0.75), CFrame = CFrame.new(L(-43.25, 43, -0.375)), Color = col.CREAM,
			Material = Enum.Material.SmoothPlastic }, geo)
		n += 3
	end
	print("Section F built: " .. n .. " features / parts")
end
