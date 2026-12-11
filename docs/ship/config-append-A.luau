-- Builder A (menus): append to src/ReplicatedStorage/Shared/Config.luau just above `return Config`.
-- Read by MenuService (server) and Menu.client (client). Runnable maps not in Order follow alphabetically,
-- so KiteRun appears by itself once it has a Start pad + Bananas folder.
Config.Menu = {
	Order = { "Course_0", "Course_1", "Course_2", "Course_3", "KiteRun", "Hub" },
	-- Menu names; a map not listed uses its DisplayName attribute, else its id.
	-- Course_3 / Hub use their DisplayName (matches the in-world boards)
	Names = { Course_0 = "Practice Park" } :: { [string]: string },
	GoPerSec = 1, -- GoToCourse token bucket
	SavePerSec = 2, -- SaveSettings token bucket (the client debounces to ~1 per second anyway)
	SaveDebounce = 1, -- s: client waits this long after the last change before SaveSettings
	JoinTimeout = 30, -- s: MenuService waits this long for DataService to load before giving up on the join MenuState
	-- Every saved setting: clamped to Min..Max and snapped to Step by MenuService.CleanSettings. 0/1 = off/on.
	-- fov has no Default: the client uses Config.Camera.BaseFOV as shipped.
	Settings = {
		fov = { Min = 70, Max = 110, Step = 1 },
		music = { Min = 0, Max = 1, Step = 0.05, Default = 0.6 },
		sfx = { Min = 0, Max = 1, Step = 0.05, Default = 1 },
		reducedMotion = { Min = 0, Max = 1, Step = 1, Default = 0 },
		firstPerson = { Min = 0, Max = 1, Step = 1 }, -- no Default: Config.Camera.DefaultFirstPerson
		ghost = { Min = 0, Max = 1, Step = 1, Default = 1 }, -- own-best ghost (LocalPlayer attribute SetGhost)
	} :: { [string]: { Min: number, Max: number, Step: number, Default: number? } },
	-- Reduced motion = these Config.Camera overrides at runtime (originals restored when it is turned off).
	ReducedMotion = {
		MaxFOVBoost = 0,
		MoveKickFOV = 0,
		SpeedLinesMin = 1e6, -- speed lines never reach any real speed
		SpeedLinesFull = 1e6 + 1,
		WallRollDeg = 0,
		LandDipMax = 0,
	} :: { [string]: number },
}
