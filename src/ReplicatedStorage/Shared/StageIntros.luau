--!strict
-- The shots StageIntro.client plays when you arrive at a stage. Every position is in the stage's own studs (origin = the builder's
-- W.map origin in src/tools/w3). A shot: at -> to (via bends the path), look -> lookTo, t seconds, fov, text, ease = "lin" for a drift.
-- act = someone shows you how: kind (a BodyPose mode), path, from / time in the shot, smash = the Smash model they go through.
local V = Vector3.new
return {
	GiantRoom = {
		title = "The Giant Room", line = "You are 5 cm tall. 15 bananas are hiding in here.", origin = V(2400, 220, 6000),
		shots = {
			{ t = 2.5, at = V(-160, 186, 158), to = V(-112, 138, 112), look = V(40, 40, -70), lookTo = V(30, 40, -50), fov = 62 },
			{ t = 1.9, at = V(-88, 11, 12), to = V(-82, 9, 4), look = V(-54, 11, -8), lookTo = V(-58, 8, -18), fov = 52, ease = "lin", text = "SMASH THROUGH STUFF",
				act = { kind = "slide", path = { V(-44, 0, 13), V(-70, 0, -44) }, from = 0.35, time = 1.15, smash = "CupPyramid" } },
			{ t = 1.9, at = V(-138, 104, 92), to = V(-174, 94, 118), look = V(-211, 84, 130), lookTo = V(-211, 80, 126), fov = 56, text = "GO FOR A SWIM" },
			{ t = 1.6, at = V(-146, 102, -22), to = V(-162, 98, -32), look = V(-212, 92, -34), fov = 50, text = "GUESS HIS PASSWORD" },
			{ t = 1.7, at = V(-96, 168, -128), to = V(-70, 188, -96), look = V(30, 212, 0), fov = 64, text = "AND GET UP THERE" },
		},
	},
	VinewildCanopy = {
		title = "Emerald Canopy", line = "13 bananas, one very big tree.", origin = V(9000, 200, 6000),
		shots = {
			{ t = 2.6, at = V(-84, 128, 150), to = V(14, 40, 168), via = V(-60, 60, 170), look = V(0, 92, 0), lookTo = V(0, 70, 0), fov = 64 },
			{ t = 1.8, at = V(66, 11.5, 152), to = V(65, 10.5, 149), look = V(58.5, 8, 131), lookTo = V(59, 8, 126), fov = 56, ease = "lin", text = "SMASH THROUGH STUFF",
				act = { kind = "slide", path = { V(56.6, 4, 154), V(62, 4, 100) }, from = 0.35, time = 1.2, smash = "LogBoards" } },
			{ t = 2.3, at = V(-30, 34, -92), to = V(-58, -20, -124), via = V(-48, 8, -108), look = V(-70, -4, -146), lookTo = V(-74, -34, -152), fov = 64, text = "THIS WATER: YES" },
			{ t = 1.6, at = V(22, 12, 140), to = V(12, 9, 132), look = V(-10, 4, 98), fov = 56, text = "THIS WATER: NO" },
			{ t = 1.7, at = V(74, 206, 82), to = V(44, 190, 50), look = V(0, 172, 0), fov = 60, text = "ALL THE WAY UP" },
		},
	},
	StarlightPipeway = {
		title = "Starlight Pipeway", line = "The moon is asleep. 16 bananas are not.", origin = V(2400, 260, 11000),
		shots = {
			{ t = 2.6, at = V(-104, 96, 96), to = V(-54, 38, 74), look = V(30, 70, -215), lookTo = V(10, 58, -215), fov = 64 },
			{ t = 1.8, at = V(-21, 9, -37), to = V(-19, 8, -33), look = V(0, 6, -13), lookTo = V(0, 4, -22), fov = 54, ease = "lin", text = "SMASH THROUGH STUFF",
				act = { kind = "slide", path = { V(0, 0.2, 8), V(0, 0.2, -40) }, from = 0.35, time = 1.15, smash = "SupplyCrates" } },
			{ t = 1.8, at = V(-8, 24, -62), to = V(-26, 34, -58), look = V(-50, 4, -98), fov = 58, text = "RUN RIGHT ROUND IT" },
			{ t = 2.1, at = V(-92, 40, -166), to = V(-134, 20, -202), look = V(-150, 16, -214), lookTo = V(-156, 12, -220), fov = 60, text = "SWIM IN THE SKY" },
			{ t = 1.7, at = V(-112, 138, -160), to = V(-146, 130, -180), look = V(-200, 122, -205), fov = 58, text = "LIGHT THE GREAT STAR" },
		},
	},
} :: { [string]: any }
