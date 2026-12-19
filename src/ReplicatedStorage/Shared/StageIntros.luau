--!strict
-- The shots StageIntro.client plays when you arrive at a stage. Every position is in the stage's own studs (origin = the builder's
-- W.map origin in src/tools/w3). A shot: at -> to (via bends the path), look -> lookTo, t seconds, fov, text, ease = "lin" for a drift.
-- act = someone shows you how: kind (a BodyPose mode), path, from / time in the shot, smash = the Smash model they go through.
-- Keep it to four shots: where you are, the one new thing you can do here, the place you will want to go, the top.
local V = Vector3.new
return {
	GiantRoom = {
		title = "The Giant Room", line = "A normal bedroom. You are 5 cm tall.", origin = V(2400, 220, 6000),
		shots = {
			{ t = 2.6, at = V(-160, 186, 158), to = V(-112, 138, 112), look = V(40, 40, -70), lookTo = V(30, 40, -50), fov = 62 },
			{ t = 1.9, at = V(-84, 12, 12), to = V(-78, 10, 6), look = V(-46, 11, -9), lookTo = V(-46, 8, -16), fov = 52, ease = "lin", text = "KNOCK STUFF OVER",
				act = { kind = "ground", path = { V(-46, 0, 13), V(-46, 0, -44) }, from = 0.35, time = 1.15, smash = "CupPyramid" } },
			{ t = 1.8, at = V(-146, 104, -14), to = V(-162, 99, -26), look = V(-206, 88, -34), fov = 52, text = "HACK KEVIN'S LAPTOP" },
			{ t = 1.8, at = V(70, 13, -42), to = V(80, 11, -50), look = V(108, 11, -76), fov = 56, text = "DO NOT LOOK UNDER THE BED" },
			{ t = 1.8, at = V(-96, 168, -128), to = V(-70, 188, -96), look = V(30, 212, 0), fov = 64, text = "GO TO SPACE (SORT OF)" },
		},
	},
	VinewildCanopy = {
		title = "Emerald Canopy", line = "One very big tree. Somebody has to climb it.", origin = V(9000, 200, 6000),
		shots = {
			{ t = 2.6, at = V(-8, 22, 184), to = V(-2, 30, 154), look = V(0, 84, 0), lookTo = V(0, 96, 0), fov = 66 },
			{ t = 1.8, at = V(66, 11.5, 152), to = V(65, 10.5, 149), look = V(58.5, 8, 131), lookTo = V(59, 8, 126), fov = 56, ease = "lin", text = "SLIDE THROUGH HEAVY STUFF",
				act = { kind = "slide", path = { V(56.6, 4, 154), V(62, 4, 100) }, from = 0.35, time = 1.2, smash = "LogBoards" } },
			{ t = 1.8, at = V(34, 30, -54), to = V(44, 26, -60), look = V(96, 12, -92), fov = 58, text = "WAKE THE TOMB" },
			{ t = 1.8, at = V(94, 188, 18), to = V(86, 189, -20), look = V(0, 176, 4), fov = 40, text = "GET ALL THE WAY UP" },
		},
	},
	TidepeelIsles = {
		title = "Tidepeel Isles", line = "Somebody went home and left their sandcastle.", origin = V(12000, 200, 6000),
		shots = {
			{ t = 2.8, at = V(-150, 70, 300), to = V(-40, 46, 270), look = V(0, 46, -30), lookTo = V(0, 40, -30), fov = 64 },
			{ t = 1.9, at = V(44, 9, 222), to = V(40, 8, 216), look = V(26, 4, 204), fov = 56, text = "EAT THE FRUIT. BE THE FISH" },
			{ t = 2.2, at = V(-116, -50, 176), to = V(-140, -62, 184), look = V(-176, -84, 206), lookTo = V(-182, -86, 208), fov = 64, text = "GO DOWN. THEN GO FURTHER DOWN" },
			{ t = 1.8, at = V(60, 118, 70), to = V(40, 108, 46), look = V(0, 82, -30), fov = 60, text = "TAKE THE CASTLE" },
		},
	},
	StarlightPipeway = {
		title = "Starlight Pipeway", line = "The moon is asleep. Wake it up.", origin = V(2400, 260, 11000),
		shots = {
			{ t = 2.6, at = V(-104, 96, 96), to = V(-54, 38, 74), look = V(30, 70, -215), lookTo = V(10, 58, -215), fov = 64 },
			{ t = 1.8, at = V(-8, 24, -62), to = V(-26, 34, -58), look = V(-50, 4, -98), fov = 58, text = "RUN RIGHT ROUND PLANETS" },
			{ t = 1.8, at = V(58, 20, 46), to = V(74, 17, 42), look = V(104, 8, 2), fov = 60, text = "FALL UPWARDS" },
			{ t = 1.9, at = V(-92, 62, -196), to = V(-128, 40, -206), look = V(-172, 20, -228), lookTo = V(-176, 18, -232), fov = 60, text = "SWIM IN THE SKY" },
			{ t = 1.7, at = V(-112, 138, -160), to = V(-146, 130, -180), look = V(-200, 122, -205), fov = 58, text = "LIGHT THE GREAT STAR" },
		},
	},
	BigPeel = {
		title = "The Big Peel", line = "He has the rest of them. He is lying on them.", origin = V(9000, 300, 11000),
		shots = {
			{ t = 2.8, at = V(-120, 70, 150), to = V(-78, 44, 128), look = V(0, 22, 20), lookTo = V(0, 30, 0), fov = 60 },
			{ t = 1.9, at = V(-58, 34, 40), to = V(-62, 30, 26), look = V(-100, 2, -34), fov = 56, text = "EVERYTHING HE EVER TOOK" },
			{ t = 2.1, at = V(14, 40, 66), to = V(9, 43, 56), look = V(0, 46, 0), fov = 50, ease = "lin", text = "DO NOT WAKE HIM" },
		},
	},
} :: { [string]: any }
