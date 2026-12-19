--!strict
-- Written by src/art/blender/w3/mapland7.py from map_land.json: where you can walk on the world map. Do not edit; edit the json.
-- fields = free roaming (circles { x, z, r } at height y), paths = one way along a line { x, z, y }, nodes = places to stop { x, z, y }.
return {
	fields = {
		yard = { y = 0, look = "yard", circles = { { 0, 0, 30 }, { -24, 6, 19 }, { 20, -12, 18 }, { 16, 14, 16 } } },
		woods = { y = 4, look = "woods", circles = { { 184, 2, 31 }, { 212, -12, 23 }, { 172, 22, 17 }, { 160, -10, 16 } } },
		beach = { y = -3, look = "beach", circles = { { 298, 10, 25 }, { 318, 18, 16 }, { 284, 18, 15 } } },
		isle = { y = -3, look = "beach", circles = { { 412, 4, 23 }, { 430, 12, 16 }, { 398, 12, 15 } } },
		cloud = { y = 32, look = "cloud", circles = { { 544, -12, 25 }, { 564, -2, 17 }, { 530, 2, 15 } } },
	} :: { [string]: any },
	nodes = {
		shop = { kind = "shop", field = "yard", at = { -26, 4 } },
		gifts = { kind = "gifts", field = "yard", at = { 20, 18 } },
		lobby = { kind = "lobby", field = "yard", at = { 6, -16 } },
		room = { kind = "world", world = "GiantRoom", at = { 92, -2, 1 } },
		theatre = { kind = "flat", world = "GiantRoom", spot = "ToyTheatre", at = { 92, 32, 0 } },
		canopy = { kind = "world", world = "VinewildCanopy", field = "woods", at = { 204, -8 } },
		bark = { kind = "flat", world = "VinewildCanopy", spot = "BarkWalk", field = "woods", at = { 168, 24 } },
		isles = { kind = "world", world = "TidepeelIsles", field = "isle", at = { 412, -2 } },
		bottle = { kind = "flat", world = "TidepeelIsles", spot = "Bottle", field = "isle", at = { 432, 14 } },
		star = { kind = "world", world = "StarlightPipeway", field = "cloud", at = { 544, -16 } },
		chart = { kind = "flat", world = "StarlightPipeway", spot = "StarChart", field = "cloud", at = { 566, 0 } },
		peel = { kind = "world", world = "BigPeel", at = { 668, -22, 42 } },
	} :: { [string]: any },
	paths = {
		{ id = "yard-room", a = "yard", b = "room", pts = { { 28, 4, 0 }, { 44, 8, 0 }, { 62, 6, 0.5 }, { 78, 0, 1 }, { 92, -2, 1 } } },
		{ id = "room-theatre", a = "room", b = "theatre", pts = { { 92, -2, 1 }, { 91, 10, 0.6 }, { 93, 21, 0.2 }, { 92, 32, 0 } } },
		{ id = "room-woods", a = "room", b = "woods", gate = "VinewildCanopy", pts = { { 92, -2, 1 }, { 106, 6, 1.2 }, { 120, 15, 1.8 }, { 131, 15, 2.4 }, { 135, 6, 3 }, { 137, -4, 3.4 }, { 144, -6, 3.8 }, { 157, -2, 4 } }, gate_at = { 135.5, 3 } },
		{ id = "woods-beach", a = "woods", b = "beach", gate = "TidepeelIsles", pts = { { 212, 4, 4 }, { 224, 14, 3 }, { 238, 18, 1.5 }, { 249, 17, 0 }, { 253, 8, -1 }, { 255, -2, -2 }, { 262, -2, -2.6 }, { 276, 6, -3 } }, gate_at = { 253.5, 6 } },
		{ id = "raft", a = "beach", b = "isle", raft = true, pts = { { 328, 16, -3 }, { 344, 24, -8 }, { 364, 26, -8 }, { 380, 16, -8 }, { 394, 8, -3 } } },
		{ id = "isle-cloud", a = "isle", b = "cloud", gate = "StarlightPipeway", stairs = true, pts = { { 430, 0, -3 }, { 442, 8, -2.6 }, { 454, 12, -1 }, { 463, 8, 1 }, { 466, -2, 3 }, { 472, -10, 7 }, { 488, -16, 17 }, { 506, -14, 26 }, { 524, -10, 32 } }, gate_at = { 465, 3 } },
		{ id = "cloud-peel", a = "cloud", b = "peel", gate = "BigPeel", stairs = true, pts = { { 564, -8, 32 }, { 582, 2, 32.5 }, { 598, 6, 34 }, { 607, 0, 35 }, { 610, -10, 36 }, { 622, -20, 38 }, { 646, -22, 41 }, { 668, -22, 42 } }, gate_at = { 608.5, -4 } },
	} :: { any },
	sea = -9,
}
