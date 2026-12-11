-- Builder C (progress, onboarding, audio): append to src/ReplicatedStorage/Shared/Config.luau just above `return Config`.
-- Read by ProgressService (server), Onboarding.client and Music.client.

-- Badge ids from Creator Hub. 0 = not created yet: that badge is skipped (never called). See docs/ship/builder-C.md.
Config.Badges = {
	Ids = {
		Welcome = 0, -- first join
		FirstFinish = 0, -- first ranked finish on any course or hunt
		Bronze = 0, -- Bronze or better on any course
		Silver = 0,
		Gold = 0,
		Rainbow = 0,
		AllCourses = 0, -- finished every map in AllCourses
		Streak7 = 0, -- StreakDays-day login streak
		Level10 = 0, -- reached Level
	} :: { [string]: number },
	AllCourses = { "Course_0", "Course_1", "Course_2", "Course_3" }, -- add "KiteRun" once it is a real course
	StreakDays = 7,
	Level = 10,
}

-- Lobby + in-run music (Audio API). Asset ids of Roblox-licensed APM tracks (APMOfficial, free on the Creator Store).
-- 0 = no track. Volume = fallback when the LocalPlayer attribute SetMusicVolume is not set yet.
Config.Music = {
	Lobby = 1841083941, -- "Fun Times" (APMOfficial)  TODO owner: audition; swap if the mood is wrong
	Run = 1842314760, -- "All the Good Times (a)" (APMOfficial, "warm, optimistic activity")  TODO owner: audition
	Volume = 0.5,
	Fade = 1.5, -- s: crossfade between lobby and run tracks
}

-- Player-list Friends/Global leaderboard: ONE OrderedDataStore, key tostring(UserId), value = lifetime XP
-- (XP of every completed level + current xp). XP is pay-proof; bananas are not (passes multiply them).
-- Owner registers Store in Creator Hub -> Active leaderboard.
Config.Leaderboard = {
	Store = "Board_LifetimeXP_v1",
	Interval = 120, -- s: at most one write per player per Interval (plus join + leave)
}

-- First-time hints. text tokens: {jump} {slide} {grapple} {reset} {sprint} = the input name for the player's device.
-- tag = shown the first time a part with that CollectionService tag is within Radius studs and on screen.
Config.Hints = {
	Radius = 40,
	Duration = 4, -- s on screen
	ScanInterval = 0.25, -- s between proximity checks
	HintSeenGap = 0.5, -- s: server rate limit on HintSeen per player
	List = {
		{ id = "sprint", name = "Sprint", text = "{sprint} to sprint" },
		{ id = "jump", name = "Jump", text = "Press {jump} to jump" },
		{ id = "slide", name = "Slide", text = "Hold {slide} while running to slide" },
		{ id = "wallkick", name = "Wall kick", text = "In the air by a wall? Press {jump} to kick off it" },
		{ id = "grapple", name = "Grapple", tag = "GrapplePoint", text = "Hold {grapple} near a ringed point to swing, let go to fling" },
		{ id = "bounce", name = "Bounce pad", tag = "BouncePad", text = "Land on a bounce pad to launch up" },
		{ id = "hoop", name = "Launch hoop", tag = "LaunchHoop", text = "Fly through a hoop for a big boost" },
		{ id = "bar", name = "Monkey bars", tag = "MonkeyBar", text = "Fly into monkey bars to hop across" },
		{ id = "zip", name = "Kite Line", tag = "ZipLine", text = "Jump onto the line to ride it, {jump} to let go" },
		{ id = "rail", name = "Peel Rail", tag = "GrindRail", text = "Land on the rail to grind, {jump} to hop off" },
		{ id = "pole", name = "Ribbon Post", tag = "SwingPole", text = "Jump into the ring to swing round, {jump} to fling off" },
		{ id = "wheel", name = "Pinwheel", tag = "SwingWheel", text = "Fly into it moving forward to spin, {jump} to let go" },
		{ id = "kite", name = "Glide Kite", tag = "GlideKite", text = "Jump into the bar at speed to glide, {jump} to drop" },
		{ id = "reset", name = "Instant reset", text = "Messed up? Press {reset} to restart the run instantly" },
	} :: { { id: string, name: string, text: string, tag: string? } },
}
