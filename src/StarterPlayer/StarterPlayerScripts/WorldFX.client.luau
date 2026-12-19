--!strict
-- World juice that lives on the client: bounce pads, spinning bananas (+ magnet pull, nearest-12 outline budget), banana / tag
-- bursts, per-course lighting, ambient sky dust, and the living world: Spin / Sway / GlowBreathe / WaterFlow tags, winged
-- creatures in FireflyZone / FlutterZone markers, idle-bobbing toadstool caps.
-- HUD writes WorldFX-readable pull offsets into Juice.BananaPull[hitbox] and fires bursts via Juice.burst(kind, pos).
-- Lighting presets come from docs/art-bible.md sec. 2.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Juice = require(script.Parent:WaitForChild("Juice"))
local PAD = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config")).Pad

local player = Players.LocalPlayer

-- -- Lighting zones -----------------------------------------------
type Preset = { [string]: { [string]: any } }
local SKY: Preset = { -- Hub: "Sunny Skylands", bright candy noon (spec sec. 3.2); Brightness 1.9: Fable P1b, sunlit paving still clipped at 2.2
	Lighting = { ClockTime = 14.2, Brightness = 1.9, Ambient = Color3.fromRGB(120, 140, 180), OutdoorAmbient = Color3.fromRGB(150, 175, 215),
		ColorShift_Top = Color3.fromRGB(255, 240, 214), ColorShift_Bottom = Color3.fromRGB(130, 200, 255), EnvironmentDiffuseScale = 1,
		EnvironmentSpecularScale = 1, ShadowSoftness = 0.2, ExposureCompensation = 0, GeographicLatitude = 41.733 },
	Atmosphere = { Density = 0.2, Offset = 0.3, Color = Color3.fromRGB(170, 225, 255), Decay = Color3.fromRGB(255, 170, 225), Glare = 0.25, Haze = 1.0 },
	BloomEffect = { Intensity = 0.28, Size = 28, Threshold = 1.44 },
	ColorCorrectionEffect = { Brightness = 0.03, Contrast = 0.14, Saturation = 0.12, TintColor = Color3.fromRGB(255, 250, 244) },
	SunRaysEffect = { Intensity = 0.14, Spread = 0.6 },
	Clouds = { Cover = 0.5, Density = 0.3, Color = Color3.fromRGB(255, 255, 255) },
}
local NEON_DUSK: Preset = { -- Course_3 Flow Lab: blue-hour arcade, the glow map
	Lighting = { ClockTime = 18.35, Brightness = 1.6, Ambient = Color3.fromRGB(96, 84, 150), OutdoorAmbient = Color3.fromRGB(120, 104, 176),
		ColorShift_Top = Color3.fromRGB(255, 150, 210), ColorShift_Bottom = Color3.fromRGB(70, 110, 220), EnvironmentDiffuseScale = 0.8,
		EnvironmentSpecularScale = 1, ShadowSoftness = 0.35, ExposureCompensation = 0, GeographicLatitude = 41.733 },
	Atmosphere = { Density = 0.2, Offset = 0.1, Color = Color3.fromRGB(92, 86, 160), Decay = Color3.fromRGB(255, 150, 170), Glare = 0.3, Haze = 1.0 },
	BloomEffect = { Intensity = 0.32, Size = 36, Threshold = 1.45 },
	ColorCorrectionEffect = { Brightness = 0.02, Contrast = 0.16, Saturation = 0.18, TintColor = Color3.fromRGB(246, 238, 255) },
	SunRaysEffect = { Intensity = 0.18, Spread = 0.7 },
	Clouds = { Cover = 0.4, Density = 0.35, Color = Color3.fromRGB(255, 170, 215) },
}
local SUNRISE: Preset = { -- Course_0 Practice Park: peach-and-mint morning, the gentle map
	Lighting = { ClockTime = 6.6, Brightness = 2.2, Ambient = Color3.fromRGB(150, 130, 140), OutdoorAmbient = Color3.fromRGB(175, 165, 185),
		ColorShift_Top = Color3.fromRGB(255, 205, 170), ColorShift_Bottom = Color3.fromRGB(150, 225, 205), EnvironmentDiffuseScale = 1,
		EnvironmentSpecularScale = 0.9, ShadowSoftness = 0.3, ExposureCompensation = 0, GeographicLatitude = 41.733 },
	Atmosphere = { Density = 0.24, Offset = 0.2, Color = Color3.fromRGB(255, 215, 190), Decay = Color3.fromRGB(150, 235, 215), Glare = 0.35, Haze = 1.3 },
	BloomEffect = { Intensity = 0.28, Size = 30, Threshold = 1.44 },
	ColorCorrectionEffect = { Brightness = 0.03, Contrast = 0.12, Saturation = 0.26, TintColor = Color3.fromRGB(255, 246, 236) },
	SunRaysEffect = { Intensity = 0.22, Spread = 0.75 },
	Clouds = { Cover = 0.55, Density = 0.3, Color = Color3.fromRGB(255, 220, 200) },
}
local TWILIGHT: Preset = {
	Lighting = { ClockTime = 18.6, Brightness = 1.45, Ambient = Color3.fromRGB(72, 92, 114), OutdoorAmbient = Color3.fromRGB(92, 108, 132),
		ColorShift_Top = Color3.fromRGB(168, 152, 214), ColorShift_Bottom = Color3.fromRGB(78, 115, 128), EnvironmentDiffuseScale = 0.55,
		EnvironmentSpecularScale = 0.45, ShadowSoftness = 0.55, ExposureCompensation = 0, GeographicLatitude = 41.733 },
	Atmosphere = { Density = 0.34, Offset = 0.15, Color = Color3.fromRGB(110, 138, 168), Decay = Color3.fromRGB(164, 112, 152), Glare = 0.12, Haze = 2.4 },
	BloomEffect = { Intensity = 0.28, Size = 32, Threshold = 1.44 },
	ColorCorrectionEffect = { Brightness = 0.02, Contrast = 0.06, Saturation = 0.06, TintColor = Color3.fromRGB(238, 242, 255) },
	SunRaysEffect = { Intensity = 0.05, Spread = 0.5 },
	Clouds = { Cover = 0.48, Density = 0.55, Color = Color3.fromRGB(172, 158, 196) },
}
local MORNING: Preset = { -- Windmill Terraces: crisp mid-morning over brick, sandstone and timber (Fable W9: lower sun, longer shadows)
	Lighting = { ClockTime = 9.2, Brightness = 2.2, Ambient = Color3.fromRGB(128, 132, 150), OutdoorAmbient = Color3.fromRGB(165, 170, 190),
		ColorShift_Top = Color3.fromRGB(255, 226, 176), ColorShift_Bottom = Color3.fromRGB(150, 190, 230), EnvironmentDiffuseScale = 1,
		EnvironmentSpecularScale = 0.9, ShadowSoftness = 0.15, ExposureCompensation = 0, GeographicLatitude = 41.733 },
	Atmosphere = { Density = 0.18, Offset = 0.25, Color = Color3.fromRGB(200, 225, 250), Decay = Color3.fromRGB(240, 215, 180), Glare = 0.2, Haze = 0.9 },
	BloomEffect = { Intensity = 0.26, Size = 26, Threshold = 1.44 },
	ColorCorrectionEffect = { Brightness = 0.03, Contrast = 0.12, Saturation = 0.1, TintColor = Color3.fromRGB(255, 249, 238) },
	SunRaysEffect = { Intensity = 0.12, Spread = 0.55 },
	Clouds = { Cover = 0.45, Density = 0.28, Color = Color3.fromRGB(255, 252, 245) },
}
local GOLDEN: Preset = { -- Hub (art-revamp locked sec. 3): 15:40 golden afternoon, lavender shadows, horizon-blue haze
	-- latitude -20 at 15:00 puts the sun at -Z (direction -0.51, 0.51, -0.69, elevation ~31 deg; phase1-gate fix 1); ColorShift_Bottom / DiffuseScale = SKY's so nothing leaks in from a course
	Lighting = { ClockTime = 15.0, Brightness = 2.2, ExposureCompensation = -0.3, GeographicLatitude = -20, Ambient = Color3.fromRGB(106, 112, 152),
		OutdoorAmbient = Color3.fromRGB(124, 134, 184), ColorShift_Top = Color3.fromRGB(255, 222, 170), ColorShift_Bottom = Color3.fromRGB(130, 200, 255),
		EnvironmentDiffuseScale = 1, EnvironmentSpecularScale = 0.7, ShadowSoftness = 0.25 },
	Atmosphere = { Density = 0.22, Offset = 0.2, Color = Color3.fromRGB(184, 208, 253), Decay = Color3.fromRGB(207, 224, 255), Glare = 0.3, Haze = 1.0 },
	BloomEffect = { Intensity = 0.26, Size = 28, Threshold = 1.44 },
	ColorCorrectionEffect = { Brightness = 0, Contrast = 0.12, Saturation = 0.16, TintColor = Color3.fromRGB(255, 246, 234) },
	SunRaysEffect = { Intensity = 0.1, Spread = 0.6 },
	Clouds = { Cover = 0.42, Density = 0.25, Color = Color3.fromRGB(254, 242, 236) },
}
local LANTERN: Preset = { -- Lobby2 "Peelhaven": warm golden afternoon, sunlit sky plaza, crisp shadow bounce
	Lighting = { ClockTime = 15.65, Brightness = 2.05, ExposureCompensation = 0, GeographicLatitude = 69.75, Ambient = Color3.fromRGB(98, 96, 138),
		OutdoorAmbient = Color3.fromRGB(156, 144, 188), ColorShift_Top = Color3.fromRGB(255, 208, 148), ColorShift_Bottom = Color3.fromRGB(126, 138, 208),
		EnvironmentDiffuseScale = 0.55, EnvironmentSpecularScale = 0.35, ShadowSoftness = 0.24 },
	Atmosphere = { Density = 0.16, Offset = 0.18, Color = Color3.fromRGB(255, 218, 182), Decay = Color3.fromRGB(196, 186, 228), Glare = 0.1, Haze = 0.45 },
	BloomEffect = { Intensity = 0.28, Size = 34, Threshold = 1.46 },
	ColorCorrectionEffect = { Brightness = 0.03, Contrast = 0.09, Saturation = 0.08, TintColor = Color3.fromRGB(255, 249, 240) },
	SunRaysEffect = { Intensity = 0.06, Spread = 0.68 },
	Clouds = { Cover = 0, Density = 0.3, Color = Color3.fromRGB(255, 224, 198) },
	Sky = { -- warm golden afternoon sky gradient
		SkyboxBk = "rbxassetid://119180934820202", SkyboxDn = "rbxassetid://126484121340170", SkyboxFt = "rbxassetid://119180934820202",
		SkyboxLf = "rbxassetid://119180934820202", SkyboxRt = "rbxassetid://119180934820202", SkyboxUp = "rbxassetid://113392713391803", StarCount = 0 },
}
-- Biome presets for SETS 2-6 and StarlightPipeway. Same field set as LANTERN so nothing leaks between transitions.
local function biomeSky(side: string, up: string, dn: string, stars: number): { [string]: any }
	local s, u, d = "rbxassetid://" .. side, "rbxassetid://" .. up, "rbxassetid://" .. dn
	return { SkyboxBk = s, SkyboxDn = d, SkyboxFt = s, SkyboxLf = s, SkyboxRt = s, SkyboxUp = u, StarCount = stars }
end
local JUNGLE: Preset = { -- Set 2 Vinewild: Ocarina-of-Time sunlit god-ray forest canopy with emerald-gold haze
	-- 2026-12-19: dark under the leaves and gold where the sun gets through (it was the same green everywhere)
	Lighting = { ClockTime = 9.2, Brightness = 3.1, ExposureCompensation = 0.06, GeographicLatitude = 22, Ambient = Color3.fromRGB(82, 99, 101),
		OutdoorAmbient = Color3.fromRGB(118, 138, 127), ColorShift_Top = Color3.fromRGB(255, 226, 150), ColorShift_Bottom = Color3.fromRGB(78, 132, 116),
		EnvironmentDiffuseScale = 0.55, EnvironmentSpecularScale = 0.32, ShadowSoftness = 0.18 },
	Atmosphere = { Density = 0.29, Offset = 0.12, Color = Color3.fromRGB(206, 232, 178), Decay = Color3.fromRGB(104, 158, 128), Glare = 0.6, Haze = 1.8 },
	BloomEffect = { Intensity = 0.26, Size = 32, Threshold = 1.44 },
	ColorCorrectionEffect = { Brightness = 0.04, Contrast = 0.07, Saturation = 0.02, TintColor = Color3.fromRGB(255, 252, 240) },
	SunRaysEffect = { Intensity = 0.28, Spread = 0.85 },
	Clouds = { Cover = 0, Density = 0.3, Color = Color3.fromRGB(255, 250, 224) },
	Sky = biomeSky("76555150161659", "79909782902650", "108337207291769", 0),
}
local STARLIGHT: Preset = { -- StarlightPipeway: vibrant celestial golden-azure sky, never black void
	Lighting = { ClockTime = 17.6, Brightness = 1.6, ExposureCompensation = 0.02, GeographicLatitude = 48, Ambient = Color3.fromRGB(108, 128, 184),
		OutdoorAmbient = Color3.fromRGB(144, 168, 222), ColorShift_Top = Color3.fromRGB(255, 222, 152), ColorShift_Bottom = Color3.fromRGB(82, 138, 218),
		EnvironmentDiffuseScale = 0.6, EnvironmentSpecularScale = 0.45, ShadowSoftness = 0.25 },
	Atmosphere = { Density = 0.2, Offset = 0.28, Color = Color3.fromRGB(148, 194, 248), Decay = Color3.fromRGB(246, 206, 158), Glare = 0.38, Haze = 0.9 },
	BloomEffect = { Intensity = 0.22, Size = 30, Threshold = 1.9 }, -- stars and furnace glow, the ground does not
	ColorCorrectionEffect = { Brightness = 0.02, Contrast = 0.12, Saturation = 0.14, TintColor = Color3.fromRGB(248, 250, 255) },
	SunRaysEffect = { Intensity = 0.07, Spread = 0.5 },
	Clouds = { Cover = 0, Density = 0.3, Color = Color3.fromRGB(255, 232, 196) },
	Sky = biomeSky("105236063328601", "94188906169445", "118518904749486", 1200),
}
local DESERT: Preset = { -- Set 3 Dunewake: bleached late morning, rose-sand haze
	Lighting = { ClockTime = 10.6, Brightness = 2.0, ExposureCompensation = 0, GeographicLatitude = 30, Ambient = Color3.fromRGB(120, 96, 120),
		OutdoorAmbient = Color3.fromRGB(176, 150, 168), ColorShift_Top = Color3.fromRGB(255, 226, 190), ColorShift_Bottom = Color3.fromRGB(138, 111, 176),
		EnvironmentDiffuseScale = 0.35, EnvironmentSpecularScale = 0.25, ShadowSoftness = 0.28 },
	Atmosphere = { Density = 0.22, Offset = 0.35, Color = Color3.fromRGB(255, 222, 196), Decay = Color3.fromRGB(214, 170, 190), Glare = 0.5, Haze = 1.6 },
	BloomEffect = { Intensity = 0.26, Size = 34, Threshold = 1.44 },
	ColorCorrectionEffect = { Brightness = 0.02, Contrast = 0.08, Saturation = 0.02, TintColor = Color3.fromRGB(255, 246, 236) },
	SunRaysEffect = { Intensity = 0.12, Spread = 0.55 },
	Clouds = { Cover = 0, Density = 0.3, Color = Color3.fromRGB(255, 246, 238) },
	Sky = biomeSky("116263698315755", "127500330312302", "72481425531013", 0),
}
local STORM: Preset = { -- Set 4 Stormkeep: luminous twilight storm dusk, amber-violet horizon
	Lighting = { ClockTime = 18.2, Brightness = 1.45, ExposureCompensation = 0.24, GeographicLatitude = 58, Ambient = Color3.fromRGB(126, 122, 174),
		OutdoorAmbient = Color3.fromRGB(138, 134, 188), ColorShift_Top = Color3.fromRGB(255, 200, 152), ColorShift_Bottom = Color3.fromRGB(78, 86, 148),
		EnvironmentDiffuseScale = 0.45, EnvironmentSpecularScale = 0.35, ShadowSoftness = 0.28 },
	Atmosphere = { Density = 0.26, Offset = 0.12, Color = Color3.fromRGB(164, 158, 212), Decay = Color3.fromRGB(116, 108, 168), Glare = 0.18, Haze = 1.6 },
	BloomEffect = { Intensity = 0.3, Size = 36, Threshold = 1.44 },
	ColorCorrectionEffect = { Brightness = 0.04, Contrast = 0.1, Saturation = 0.04, TintColor = Color3.fromRGB(240, 238, 255) },
	SunRaysEffect = { Intensity = 0.08, Spread = 0.55 },
	Clouds = { Cover = 0, Density = 0.3, Color = Color3.fromRGB(172, 162, 212) },
	Sky = biomeSky("116588810191864", "91200397892752", "81726366508900", 0),
}
local AURORA: Preset = { -- Set 5 Frostpeel: luminous aurora twilight, moonlit azure readability
	Lighting = { ClockTime = 1.2, Brightness = 1.6, ExposureCompensation = 0.22, GeographicLatitude = 75, Ambient = Color3.fromRGB(118, 140, 192),
		OutdoorAmbient = Color3.fromRGB(146, 162, 216), ColorShift_Top = Color3.fromRGB(198, 236, 255), ColorShift_Bottom = Color3.fromRGB(108, 122, 198),
		EnvironmentDiffuseScale = 0.48, EnvironmentSpecularScale = 0.38, ShadowSoftness = 0.28 },
	Atmosphere = { Density = 0.2, Offset = 0.3, Color = Color3.fromRGB(166, 194, 244), Decay = Color3.fromRGB(112, 132, 198), Glare = 0.12, Haze = 0.9 },
	BloomEffect = { Intensity = 0.32, Size = 38, Threshold = 1.44 },
	ColorCorrectionEffect = { Brightness = 0.03, Contrast = 0.08, Saturation = 0.08, TintColor = Color3.fromRGB(238, 246, 255) },
	SunRaysEffect = { Intensity = 0.04, Spread = 0.5 },
	Clouds = { Cover = 0, Density = 0.3, Color = Color3.fromRGB(178, 200, 246) },
	Sky = biomeSky("105236063328601", "94188906169445", "118518904749486", 1500),
}
local WEAVE: Preset = { -- Set 6 Flickerweave: luminous indigo twilight loom, zero black void
	Lighting = { ClockTime = 19.1, Brightness = 1.25, ExposureCompensation = 0.18, GeographicLatitude = 41.733, Ambient = Color3.fromRGB(122, 118, 188),
		OutdoorAmbient = Color3.fromRGB(142, 138, 212), ColorShift_Top = Color3.fromRGB(224, 212, 255), ColorShift_Bottom = Color3.fromRGB(72, 68, 148),
		EnvironmentDiffuseScale = 0.45, EnvironmentSpecularScale = 0.35, ShadowSoftness = 0.28 },
	Atmosphere = { Density = 0.26, Offset = 0.1, Color = Color3.fromRGB(118, 112, 188), Decay = Color3.fromRGB(82, 76, 148), Glare = 0.12, Haze = 1.1 },
	BloomEffect = { Intensity = 0.34, Size = 40, Threshold = 1.45 },
	ColorCorrectionEffect = { Brightness = 0.04, Contrast = 0.09, Saturation = 0.1, TintColor = Color3.fromRGB(242, 238, 255) },
	SunRaysEffect = { Intensity = 0.04, Spread = 0.5 },
	Clouds = { Cover = 0, Density = 0.3, Color = Color3.fromRGB(126, 120, 194) },
	Sky = biomeSky("138557533239398", "119815473778779", "117402319400376", 0),
}
local GIANTROOM: Preset = { -- GiantRoom: late afternoon. The sun stands where it comes in at the window and lies across the rug (the trees outside cast no
	-- shadow, or it never would); less light from nowhere, so that it shows
	Lighting = { ClockTime = 15.5, Brightness = 3.4, ExposureCompensation = 0.1, GeographicLatitude = 12, Ambient = Color3.fromRGB(150, 134, 134),
		OutdoorAmbient = Color3.fromRGB(164, 148, 146), ColorShift_Top = Color3.fromRGB(255, 216, 160), ColorShift_Bottom = Color3.fromRGB(150, 140, 136),
		EnvironmentDiffuseScale = 0.65, EnvironmentSpecularScale = 0.42, ShadowSoftness = 0.28 },
	Atmosphere = { Density = 0.16, Offset = 0.2, Color = Color3.fromRGB(255, 234, 196), Decay = Color3.fromRGB(224, 186, 148), Glare = 0.3, Haze = 0.6 },
	BloomEffect = { Intensity = 0.26, Size = 30, Threshold = 1.48 },
	ColorCorrectionEffect = { Brightness = 0.02, Contrast = 0.09, Saturation = 0.1, TintColor = Color3.fromRGB(255, 248, 236) },
	SunRaysEffect = { Intensity = 0.24, Spread = 0.72 },
	Clouds = { Cover = 0.3, Density = 0.22, Color = Color3.fromRGB(255, 244, 222) },
}
local BEDTIME: Preset = { -- the Giant Room with the bedside lamp pulled: moonlight, still readable (FeatureLib/LampCord)
	Lighting = { ClockTime = 0.4, Brightness = 0.9, ExposureCompensation = 0.25, GeographicLatitude = 12, Ambient = Color3.fromRGB(98, 106, 150),
		OutdoorAmbient = Color3.fromRGB(88, 98, 146), ColorShift_Top = Color3.fromRGB(150, 176, 255), ColorShift_Bottom = Color3.fromRGB(60, 66, 120),
		EnvironmentDiffuseScale = 0.3, EnvironmentSpecularScale = 0.3, ShadowSoftness = 0.4 },
	Atmosphere = { Density = 0.18, Offset = 0.1, Color = Color3.fromRGB(96, 112, 180), Decay = Color3.fromRGB(60, 60, 120), Glare = 0, Haze = 0.6 },
	BloomEffect = { Intensity = 0.3, Size = 24, Threshold = 1.3 },
	ColorCorrectionEffect = { Brightness = 0.01, Contrast = 0.1, Saturation = 0.04, TintColor = Color3.fromRGB(222, 230, 255) },
	SunRaysEffect = { Intensity = 0, Spread = 0.5 },
	Clouds = { Cover = 0.2, Density = 0.2, Color = Color3.fromRGB(120, 130, 190) },
}
local ISLES: Preset = { -- Tidepeel Isles: high summer noon over warm shallow sea
	Lighting = { ClockTime = 13.4, Brightness = 2.7, ExposureCompensation = 0.06, GeographicLatitude = 24, Ambient = Color3.fromRGB(118, 136, 158),
		OutdoorAmbient = Color3.fromRGB(150, 172, 196), ColorShift_Top = Color3.fromRGB(255, 236, 196), ColorShift_Bottom = Color3.fromRGB(96, 190, 206),
		EnvironmentDiffuseScale = 0.7, EnvironmentSpecularScale = 0.6, ShadowSoftness = 0.16 },
	Atmosphere = { Density = 0.22, Offset = 0.24, Color = Color3.fromRGB(190, 230, 246), Decay = Color3.fromRGB(120, 196, 220), Glare = 0.2, Haze = 0.9 },
	BloomEffect = { Intensity = 0.24, Size = 28, Threshold = 1.6 },
	ColorCorrectionEffect = { Brightness = 0.02, Contrast = 0.1, Saturation = 0.12, TintColor = Color3.fromRGB(255, 252, 244) },
	SunRaysEffect = { Intensity = 0.1, Spread = 0.6 },
	Clouds = { Cover = 0.5, Density = 0.32, Color = Color3.fromRGB(255, 255, 255) },
}
-- the Big Peel: the hour before evening, high up, violet below and gold above
local KING: Preset = table.clone(STARLIGHT)
KING.Lighting = { ClockTime = 16.9, Brightness = 2.1, ExposureCompensation = 0.02, GeographicLatitude = 34, Ambient = Color3.fromRGB(122, 104, 160),
	OutdoorAmbient = Color3.fromRGB(168, 146, 206), ColorShift_Top = Color3.fromRGB(255, 220, 168), ColorShift_Bottom = Color3.fromRGB(140, 104, 208),
	EnvironmentDiffuseScale = 0.5, EnvironmentSpecularScale = 0.35, ShadowSoftness = 0.2 }
KING.Atmosphere = { Density = 0.24, Offset = 0.2, Color = Color3.fromRGB(226, 184, 226), Decay = Color3.fromRGB(150, 108, 196), Glare = 0.2, Haze = 1.2 }
local ZONE: { [string]: Preset } = { Course_0 = SUNRISE, Course_2 = TWILIGHT, Course_3 = NEON_DUSK, StarlightPipeway = STARLIGHT, GiantRoom = GIANTROOM } -- everything else is SKY
-- a map can override with a LightingPreset attribute naming one of these
local PRESETS: { [string]: Preset } = { SKY = SKY, NEON_DUSK = NEON_DUSK, SUNRISE = SUNRISE, TWILIGHT = TWILIGHT, MORNING = MORNING, GOLDEN = GOLDEN,
	LANTERN = LANTERN, JUNGLE = JUNGLE, STARLIGHT = STARLIGHT, GIANTROOM = GIANTROOM, DESERT = DESERT, STORM = STORM, AURORA = AURORA, WEAVE = WEAVE, ISLES = ISLES, KING = KING }

local function ensure(className: string, parent: Instance): Instance
	local x = parent:FindFirstChildOfClass(className)
	if not x then
		local created = Instance.new(className)
		created.Parent = parent
		return created
	end
	return x :: Instance
end

-- default Sky = clean daylight skybox; without one the background renders flat grey
if not Lighting:FindFirstChildOfClass("Sky") then
	local sky = Instance.new("Sky")
	sky.SunAngularSize = 14
	sky.MoonAngularSize = 0 -- moon disc showed below the horizon (phase1-gate)
	sky.CelestialBodiesShown = true
	sky.Parent = Lighting
end
-- presets without a Sky entry get the place's own sky back
local sky = Lighting:FindFirstChildOfClass("Sky") :: Sky
local SKY_DEFAULT: { [string]: any } = {}
for _, k in { "SkyboxBk", "SkyboxDn", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp", "StarCount" } do
	SKY_DEFAULT[k] = (sky :: any)[k]
end

local current: Preset? = nil
local function applyPreset(p: Preset)
	if current == p then
		return
	end
	current = p
	local info = TweenInfo.new(if player:GetAttribute("PreviewSnap") then 0 else 1.2, Enum.EasingStyle.Sine) -- a film cuts, a walk blends
	for className, props in p do
		local target: Instance = if className == "Lighting" then Lighting
			elseif className == "Clouds" then ensure("Clouds", workspace.Terrain)
			else ensure(className, Lighting)
		local tweenable, instant = {}, {}
		for k, v in props do
			if typeof(v) == "number" or typeof(v) == "Color3" then
				tweenable[k] = v
			else
				instant[k] = v
			end
		end
		for k, v in instant do
			(target :: any)[k] = v
		end
		TweenService:Create(target, info, tweenable):Play()
	end
	if not p.Sky then
		for k, v in SKY_DEFAULT do
			(sky :: any)[k] = v
		end
	end
end

local function presetFor(mapId: string): Preset
	local maps = workspace:FindFirstChild("Maps")
	local map = maps and maps:FindFirstChild(mapId)
	local named = map and map:GetAttribute("LightingPreset")
	return (typeof(named) == "string" and PRESETS[named]) or ZONE[mapId] or SKY
end

-- Peelhaven (Lobby2) has no portal / arena attribute: within LOBBY2_R of its origin it is LANTERN, whatever the attributes say
local LOBBY2_O, LOBBY2_R = require(game:GetService("ReplicatedStorage").Shared.Config).LobbyOrigin, 420
local nearLobby2 = false

-- Peelhaven, else a course you portalled into, else the tag arena you were teleported to, else the Hub
local function updateZone()
	local preview = player:GetAttribute("PreviewLighting")
	if typeof(preview) == "string" and PRESETS[preview] then
		applyPreset(PRESETS[preview])
		return
	end
	if player:GetAttribute("LightsOut") then
		applyPreset(BEDTIME)
		return
	end
	if nearLobby2 or player:GetAttribute("TitleOrbit") then
		applyPreset(LANTERN)
		return
	end
	local inCourse = player:GetAttribute("InCourse")
	local inArena = player:GetAttribute("InArena")
	applyPreset(presetFor(if typeof(inCourse) == "string" then inCourse elseif typeof(inArena) == "string" then inArena else "Hub"))
end
player:GetAttributeChangedSignal("PreviewLighting"):Connect(updateZone)
player:GetAttributeChangedSignal("InCourse"):Connect(updateZone)
player:GetAttributeChangedSignal("LightsOut"):Connect(updateZone)
player:GetAttributeChangedSignal("TitleOrbit"):Connect(updateZone)
player:GetAttributeChangedSignal("InArena"):Connect(updateZone)
player:GetAttributeChangedSignal("Underwater"):Connect(function() -- what Dive puts back may be another world's light, if you went under in the middle of a change
	if not player:GetAttribute("Underwater") then
		current = nil
		updateZone()
	end
end)
updateZone()
task.spawn(function() -- distance check twice a second: character root, else the camera
	while true do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local cam = workspace.CurrentCamera
		local pos = if root and root:IsA("BasePart") then root.Position elseif cam then cam.CFrame.Position else nil
		local near = pos ~= nil and (pos - LOBBY2_O).Magnitude < LOBBY2_R
		if near ~= nearLobby2 then
			nearLobby2 = near
			updateZone()
		end
		task.wait(0.5)
	end
end)

-- -- Bounce pads (client-owned character -> client applies the launch) --
-- Movement.client syncs its own air state from Juice.BounceFired; this side launches, squashes the prop, sparkles.
local PAD_DEBOUNCE = 0.18 -- per pad, so pad -> pad chains never get eaten
local lastBounce: { [BasePart]: number } = setmetatable({}, { __mode = "k" }) :: any
local baseSize: { [BasePart]: Vector3 } = setmetatable({}, { __mode = "k" }) :: any
local squashUntil: { [BasePart]: number } = setmetatable({}, { __mode = "k" }) :: any
type Bob = { part: BasePart, base: CFrame, phase: number }
local bobs: { Bob } = {} -- toadstool caps idle-bob +/-0.12 studs between squashes

-- one shared burst emitter, moved to each pad as it fires (world-space particles stay put)
local sparkPart = Instance.new("Part")
sparkPart.Name = "PeelBounceSparks"
sparkPart.Anchored, sparkPart.CanCollide, sparkPart.CanQuery, sparkPart.CanTouch = true, false, false, false
sparkPart.Transparency = 1
sparkPart.Size = Vector3.new(1, 1, 1)
local sparks = Instance.new("ParticleEmitter")
sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
sparks.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromHex("D5FFF6")),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(120, 255, 200)),
	ColorSequenceKeypoint.new(1, Color3.fromHex("2FB8A6")),
})
sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
sparks.Transparency = NumberSequence.new(0, 1)
sparks.Lifetime = NumberRange.new(0.45, 0.7)
sparks.Speed = NumberRange.new(16, 26)
sparks.SpreadAngle = Vector2.new(70, 70)
sparks.EmissionDirection = Enum.NormalId.Front -- part's LookVector is set to the pad normal
sparks.Acceleration = Vector3.new(0, -40, 0)
sparks.Drag = 3
sparks.LightEmission = 1
sparks.LightInfluence = 0
sparks.Rate = 0
sparks.Parent = sparkPart
sparkPart.Parent = workspace

-- the part players see: Cap (mushroom) / Mat (trampoline), also Blender-import names and nested, / the pad itself if
-- visible / any visible child
local CAP_NAMES = { Cap = true, Mushroom_Cap = true }
local function visualOf(pad: BasePart): BasePart?
	for _, name in { "Cap", "Mushroom_Cap", "Mat", "Trampoline_Mat" } do
		local c = pad:FindFirstChild(name, true)
		if c and c:IsA("BasePart") then
			return c
		end
	end
	if pad.Transparency < 1 then
		return pad
	end
	for _, d in pad:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 then
			return d
		end
	end
	return nil
end

-- Touched can arrive after the solver has already cancelled the downward velocity.
local incoming, sampledRoot = Vector3.zero, nil :: BasePart?
RunService.PreSimulation:Connect(function()
	local char = player.Character
	sampledRoot = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	incoming = if sampledRoot then sampledRoot.AssemblyLinearVelocity else Vector3.zero
end)

local function hookPad(pad: Instance)
	if not pad:IsA("BasePart") then
		return
	end
	task.defer(function() -- after the cap has replicated
		local vis = visualOf(pad)
		if vis and vis.Anchored and CAP_NAMES[vis.Name] then
			table.insert(bobs, { part = vis, base = vis.CFrame, phase = vis.Position.X * 0.37 + vis.Position.Z * 0.21 })
		end
	end)
	pad.Touched:Connect(function(hit)
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local now = os.clock()
		if not root or not hum or not hit:IsDescendantOf(char :: Model) or now - (lastBounce[pad] or 0) < PAD_DEBOUNCE then
			return
		end
		lastBounce[pad] = now
		-- launch along the pad's facing: flat pads go straight up, tilted pads catapult (keeps speed along the pad surface)
		local n = pad.CFrame.UpVector
		local v = root.AssemblyLinearVelocity
		-- reference bounce: set the speed along the pad normal, keep the rest (Config.Pad: authored Power -> same height on v6 air)
		local speed = ((pad:GetAttribute("Power") :: number?) or 90) * PAD.SpeedPerPower
		local fallSpeed = -math.min(0, v.Y, if sampledRoot == root then incoming.Y else 0)
		speed += math.clamp((fallSpeed - 28) * 0.42, 0, speed * 0.48)
		local meteor = player:GetAttribute("MeteorSlam") == true
		local launchVel = Juice.meteorRebound((v - n * v:Dot(n)) + n * speed)
		if not meteor then Juice.burst("rebound", pad.Position + n * (pad.Size.Y / 2 + 0.25)) end
		hum:ChangeState(Enum.HumanoidStateType.Freefall) -- otherwise the Humanoid's ground controller eats the launch
		root.AssemblyLinearVelocity = launchVel -- Movement re-applies this capped via BounceFired
		local style = pad:GetAttribute("BounceStyle")
		Juice.triggerBounce(launchVel, if typeof(style) == "string" then style else pad.Name)

		-- squash-and-stretch the visible prop (base size cached so overlapping bounces never shrink it for good)
		local vis = visualOf(pad)
		if vis then
			local sz = baseSize[vis] or vis.Size
			baseSize[vis] = sz
			squashUntil[vis] = now + 0.45
			vis.Size = Vector3.new(sz.X * 1.2, sz.Y * 0.55, sz.Z * 1.2)
			TweenService:Create(vis, TweenInfo.new(0.45, Enum.EasingStyle.Elastic), { Size = sz }):Play()
		end
		sparkPart.CFrame = CFrame.lookAlong(pad.Position + n * (pad.Size.Y / 2 + 0.5), n)
		sparks:Emit(9)
	end)
end
CollectionService:GetInstanceAddedSignal("BouncePad"):Connect(hookPad)
for _, p in CollectionService:GetTagged("BouncePad") do
	hookPad(p)
end

-- -- Banana spin + bob (visual children only; the B# hitbox never moves) --
-- Every visual part orbits the hitbox centre with one shared phase, so multi-part (sculpted / mesh) bananas stay in one piece.
type Spinner = { part: BasePart, rel: CFrame, phase: number, hit: BasePart }
local spinners: { Spinner } = {}
-- hitbox -> its Outline highlight, light(s) and sparkle emitter(s); only the nearest 12 burn any of them (budgeted below)
type BananaFx = { hl: Highlight?, lights: { Light }, emitters: { ParticleEmitter } }
local bananaFx: { [BasePart]: BananaFx } = {}
local spinning: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function addSpinner(hit: Instance)
	if not hit:IsA("BasePart") or spinning[hit] then
		return
	end
	spinning[hit] = true
	local phase = (tonumber(hit.Name:match("%d+")) or 0) * 0.7
	local fx: BananaFx = { lights = {}, emitters = {} }
	for _, d in hit:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(spinners, { part = d, rel = hit.CFrame:ToObjectSpace(d.CFrame), phase = phase, hit = hit })
		elseif d:IsA("Highlight") and d.Name == "Outline" then
			fx.hl = d
		elseif d:IsA("Light") then
			table.insert(fx.lights, d)
		elseif d:IsA("ParticleEmitter") then
			table.insert(fx.emitters, d)
		end
	end
	bananaFx[hit] = fx
end
local pull: { [Instance]: Vector3 } = Juice.BananaPull
CollectionService:GetInstanceAddedSignal("BananaSpin"):Connect(function(h)
	task.defer(addSpinner, h)
end)
for _, h in CollectionService:GetTagged("BananaSpin") do
	addSpinner(h)
end

local function setBananaFx(fx: BananaFx, on: boolean)
	local hl = fx.hl
	if hl then
		hl.Enabled = on
	end
	for _, l in fx.lights do
		l.Enabled = on
	end
	for _, e in fx.emitters do
		e.Enabled = on
	end
end

-- swap-remove entries whose instance was destroyed (map rebuilt / streamed out)
local function alive<T>(list: { T }, i: number, inst: Instance): boolean
	if inst.Parent then
		return true
	end
	list[i] = list[#list]
	table.remove(list)
	return false
end

-- -- Living world (B3): tag-driven, client-only motion on visual props. Everything is a pure function of time, so a
-- prop culled by distance resumes in phase when it comes back; destroyed / streamed-out props drop out of their list.
local LIVE_RANGE = 300 -- Spin / Sway / GlowBreathe / WaterFlow / cap bob animate only this close to the camera
local GLOW_LIGHTS, GLOW_LIGHT_RANGE = 4, 220 -- only the 4 nearest GlowBreathe props keep a PointLight (mobile budget)
local FLUTTER_RANGE, FLUTTER_ZONE_MAX, FLUTTER_MAX = 160, 6, 24
local MIST_RANGE = 180
local BLACK = Color3.new(0, 0, 0)

local function num(inst: Instance, name: string, default: number): number
	local v = inst:GetAttribute(name)
	return if typeof(v) == "number" then v else default
end

-- calls add once per tagged instance (deferred so its children have replicated)
local function watch(tag: string, add: (Instance) -> ())
	local seen: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
	local function go(inst: Instance)
		if not seen[inst] then
			seen[inst] = true
			add(inst)
		end
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(function(inst)
		task.defer(go, inst)
	end)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(inst)
		seen[inst] = nil
	end)
	for _, inst in CollectionService:GetTagged(tag) do
		task.defer(go, inst)
	end
end

-- Spin (Axis "X" | "Y" | "Z" = "Z", SpeedDeg = 12): windmill rotors, water wheels, weathervanes, about their pivot.
type Spin = { inst: PVInstance, base: CFrame, axis: Vector3, speed: number }
local spins: { Spin } = {}
local AXES: { [string]: Vector3 } = { X = Vector3.xAxis, Y = Vector3.yAxis, Z = Vector3.zAxis }
watch("Spin", function(inst)
	if inst:IsA("PVInstance") then
		local a = inst:GetAttribute("Axis")
		local axis = AXES[if typeof(a) == "string" then string.upper(a) else "Z"] or Vector3.zAxis
		table.insert(spins, { inst = inst, base = inst:GetPivot(), axis = axis, speed = math.rad(num(inst, "SpeedDeg", 12)) })
	end
end)

-- Sway (AngleDeg = 6, Period = 3): pendulum about the top of the prop's bounds (the bottom with attribute Rooted), random phase, lights flicker +/-8%.
type Sway = { inst: PVInstance, hinge: CFrame, rel: CFrame, amp: number, w: number, phase: number, lights: { { light: Light, b: number } } }
local sways: { Sway } = {}
watch("Sway", function(inst)
	local cf: CFrame, size: Vector3
	if inst:IsA("Model") then
		cf, size = inst:GetBoundingBox()
	elseif inst:IsA("BasePart") then
		cf, size = inst.CFrame, inst.Size
	else
		return
	end
	local pv = inst :: PVInstance
	local hinge = cf * CFrame.new(0, if inst:GetAttribute("Rooted") then -size.Y / 2 else size.Y / 2, 0)
	local lights = {}
	for _, d in inst:GetDescendants() do
		if d:IsA("Light") then
			table.insert(lights, { light = d, b = d.Brightness })
		end
	end
	table.insert(sways, {
		inst = pv,
		hinge = hinge,
		rel = hinge:ToObjectSpace(pv:GetPivot()),
		amp = math.rad(num(inst, "AngleDeg", 6)),
		w = 2 * math.pi / math.max(num(inst, "Period", 3), 0.1),
		phase = math.random() * 2 * math.pi,
		lights = lights,
	})
end)

-- Brush: grass, ferns and flowers lean out of your way, more the faster you go, and flat before a tail spin; then they spring back.
type Brush = { inst: Model, base: CFrame, b: number, v: number, axis: Vector3 }
local brushes: { Brush } = {}
watch("Brush", function(inst)
	if inst:IsA("Model") then table.insert(brushes, { inst = inst, base = inst:GetPivot(), b = 0, v = 0, axis = Vector3.xAxis }) end
end)
local brushT = 0
local function stepBrushes(t: number)
	local dt = math.clamp(t - brushT, 0, 0.04)
	brushT = t
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local at = if root then root.Position else Vector3.one * 1e6
	local v = if root then root.AssemblyLinearVelocity else Vector3.zero
	local pace = math.min(Vector3.new(v.X, 0, v.Z).Magnitude / 34, 1)
	local spun = os.clock() < ((player:GetAttribute("SpinUntil") :: number?) or 0)
	local reach = if spun then 10 else 6
	for i = #brushes, 1, -1 do
		local s = brushes[i]
		if not alive(brushes, i, s.inst) then continue end
		local d = s.base.Position - at
		local want = 0
		if math.abs(d.X) < reach and math.abs(d.Z) < reach and math.abs(d.Y) < 7 then
			local flat = Vector3.new(d.X, 0, d.Z)
			local near = 1 - flat.Magnitude / reach
			if near > 0 then
				want = if spun then 0.5 + near else near * (0.35 + 0.9 * pace)
				if flat.Magnitude > 0.05 then s.axis = Vector3.yAxis:Cross(flat.Unit) end
			end
		elseif s.b < 0.004 and s.b > -0.004 and math.abs(s.v) < 0.02 then
			continue
		end
		s.v += ((want - s.b) * 130 - s.v * 9) * dt
		s.b += s.v * dt
		s.inst:PivotTo(CFrame.new(s.base.Position) * CFrame.fromAxisAngle(s.axis, math.clamp(s.b, -0.5, 1.2)) * s.base.Rotation)
	end
end

-- GlowBreathe (Period = 4): emissive (Neon) parts and PointLights breathe; phase follows position, so a cluster breathes together.
type Glow = {
	inst: PVInstance,
	pos: Vector3,
	w: number,
	phase: number,
	lit: boolean,
	parts: { { part: BasePart, color: Color3, t: number } },
	lights: { { light: PointLight, b: number, r: number } },
}
local glows: { Glow } = {}
watch("GlowBreathe", function(inst)
	if not inst:IsA("PVInstance") then
		return
	end
	local pos = inst:GetPivot().Position
	local g: Glow = {
		inst = inst,
		pos = pos,
		w = 2 * math.pi / math.max(num(inst, "Period", 4), 0.1),
		phase = (pos.X * 0.013 + pos.Z * 0.007) % (2 * math.pi),
		lit = false,
		parts = {},
		lights = {},
	}
	local all = inst:GetDescendants()
	table.insert(all, inst)
	for _, d in all do
		if d:IsA("BasePart") and d.Material == Enum.Material.Neon then
			table.insert(g.parts, { part = d, color = d.Color, t = d.Transparency })
		elseif d:IsA("PointLight") then
			d.Enabled = false -- the gate loop lights the nearest few
			table.insert(g.lights, { light = d, b = d.Brightness, r = d.Range })
		end
	end
	table.insert(glows, g)
end)

-- WaterFlow (Speed = 1.5): child Textures scroll in V; untextured see-through surfaces ripple; mist emitters only up close.
type Water = {
	inst: PVInstance,
	pos: Vector3,
	speed: number,
	phase: number,
	textures: { { tex: Texture, v: number } },
	surfaces: { { part: BasePart, t: number } },
	emitters: { ParticleEmitter },
}
local waters: { Water } = {}
watch("WaterFlow", function(inst)
	if not inst:IsA("PVInstance") then
		return
	end
	local pos = inst:GetPivot().Position
	local w: Water = {
		inst = inst,
		pos = pos,
		speed = num(inst, "Speed", 1.5),
		phase = math.random() * 2 * math.pi,
		textures = {},
		surfaces = {},
		emitters = {},
	}
	local all = inst:GetDescendants()
	table.insert(all, inst)
	local parts = {}
	for _, d in all do
		if d:IsA("Texture") then
			table.insert(w.textures, { tex = d, v = d.OffsetStudsV })
		elseif d:IsA("BasePart") and d.Transparency > 0 and d.Transparency < 1 then
			table.insert(parts, { part = d, t = d.Transparency })
		elseif d:IsA("ParticleEmitter") and d.Enabled then
			table.insert(w.emitters, d)
		end
	end
	if #w.textures == 0 then
		w.surfaces = parts
	end
	table.insert(waters, w)
end)

-- Flutter: FireflyZone / FlutterZone markers (Radius = 10) fill with winged creatures on looping figure-8 wander paths:
-- gold-pulsing fireflies on dusk maps, pastel butterflies on day maps. <= 6 per zone, <= 24 alive, nearest zones first.
type Critter = {
	model: Model,
	body: BasePart,
	wingL: BasePart,
	wingR: BasePart,
	wingOff: number,
	center: Vector3,
	ax: number,
	az: number,
	h: number,
	speed: number,
	phase: number,
	flap: number,
	firefly: boolean,
}
type Zone = { inst: PVInstance, pos: Vector3, radius: number, firefly: boolean, critters: { Critter } }
local zones: { Zone } = {}
local FIREFLY_GLOW, FIREFLY_DIM = Color3.fromRGB(255, 214, 90), Color3.fromRGB(110, 60, 18)
local PASTELS = {
	Color3.fromRGB(255, 196, 214), Color3.fromRGB(196, 226, 255), Color3.fromRGB(255, 236, 160),
	Color3.fromRGB(214, 200, 255), Color3.fromRGB(200, 245, 210),
}

-- the workspace.Maps child an instance lives in ("Hub" if none)
local function mapIdOf(inst: Instance): string
	local maps = workspace:FindFirstChild("Maps")
	local x: Instance? = inst
	while x and x.Parent ~= maps do
		x = x.Parent
	end
	return if x and maps then x.Name else "Hub"
end

local function addZone(inst: Instance)
	if inst:IsA("PVInstance") then
		local clock = presetFor(mapIdOf(inst)).Lighting.ClockTime
		table.insert(zones, {
			inst = inst,
			pos = inst:GetPivot().Position,
			radius = num(inst, "Radius", 10),
			firefly = inst:HasTag("FireflyZone") or (typeof(clock) == "number" and clock > 17),
			critters = {},
		})
	end
end
watch("FireflyZone", addZone)
watch("FlutterZone", addZone)

local function bit(name: string, size: Vector3, color: Color3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.SmoothPlastic
	p.Size, p.Color = size, color
	p.Parent = parent
	return p
end

local function spawnCritter(z: Zone): Critter
	local fly = z.firefly
	local m = Instance.new("Model")
	m.Name = if fly then "Firefly" else "Butterfly"
	local body = bit("Body", if fly then Vector3.new(0.42, 0.16, 0.16) else Vector3.new(0.36, 0.1, 0.1), if fly then FIREFLY_GLOW else Color3.fromRGB(70, 50, 40), m)
	body.Shape = Enum.PartType.Cylinder -- a pill along X, the flight direction
	if fly then
		body.Material = Enum.Material.Neon
	end
	local wingSize = if fly then Vector3.new(0.26, 0.02, 0.3) else Vector3.new(0.42, 0.02, 0.5)
	local wingColor = if fly then Color3.fromRGB(225, 230, 255) else PASTELS[math.random(#PASTELS)]
	local wingL, wingR = bit("WingL", wingSize, wingColor, m), bit("WingR", wingSize, wingColor, m)
	for _, w in { wingL, wingR } do -- round wings, not bits of paper
		local round = Instance.new("SpecialMesh")
		round.MeshType, round.Scale, round.Parent = Enum.MeshType.Sphere, Vector3.new(1, 2, 1), w
		if fly then w.Transparency = 0.55 end
	end
	local r = z.radius
	local ang, dist = math.random() * 2 * math.pi, math.random() * r * 0.5
	m.Parent = z.inst -- goes away with its zone
	return {
		model = m,
		body = body,
		wingL = wingL,
		wingR = wingR,
		wingOff = wingSize.Z / 2 + body.Size.Y / 2,
		center = z.pos + Vector3.new(math.cos(ang) * dist, (math.random() - 0.3) * r * 0.4, math.sin(ang) * dist),
		ax = r * (0.3 + math.random() * 0.3),
		az = r * (0.3 + math.random() * 0.3),
		h = 0.6 + math.random() * 0.9,
		speed = (if fly then 0.25 else 0.35) + math.random() * 0.2,
		phase = math.random() * 2 * math.pi,
		flap = if fly then 38 else 14,
		firefly = fly,
	}
end

-- a figure-8 that slowly turns, with a vertical bob
local function critterPos(c: Critter, t: number): Vector3
	local u = t * c.speed + c.phase
	local yaw = t * 0.05 + c.phase
	local cs, sn = math.cos(yaw), math.sin(yaw)
	local x, z = math.sin(u) * c.ax, math.sin(2 * u) * 0.5 * c.az
	return c.center + Vector3.new(x * cs - z * sn, math.sin(u * 1.7 + c.phase) * c.h, x * sn + z * cs)
end

-- 0.25 s budget pass: only the nearest glow lights, flutter zones and mist emitters get the expensive bits.
local function gateLiving(camPos: Vector3)
	local near: { { g: Glow, d: number } } = {}
	for i = #glows, 1, -1 do
		local g = glows[i]
		if alive(glows, i, g.inst) then
			table.insert(near, { g = g, d = (g.pos - camPos).Magnitude })
		end
	end
	table.sort(near, function(a, b)
		return a.d < b.d
	end)
	for i, n in near do
		local on = i <= GLOW_LIGHTS and n.d < GLOW_LIGHT_RANGE
		n.g.lit = on
		for _, l in n.g.lights do
			l.light.Enabled = on
		end
	end

	local order: { { z: Zone, d: number } } = {}
	for i = #zones, 1, -1 do
		local z = zones[i]
		if alive(zones, i, z.inst) then -- a destroyed zone took its critters with it
			table.insert(order, { z = z, d = (z.pos - camPos).Magnitude })
		end
	end
	table.sort(order, function(a, b)
		return a.d < b.d
	end)
	local budget = FLUTTER_MAX
	for _, o in order do
		local z = o.z
		local want = if o.d < FLUTTER_RANGE then math.min(budget, math.clamp(math.round(z.radius / 2), 2, FLUTTER_ZONE_MAX)) else 0
		budget -= want
		while #z.critters < want do
			table.insert(z.critters, spawnCritter(z))
		end
		while #z.critters > want do
			local c = table.remove(z.critters)
			if c then
				c.model:Destroy()
			end
		end
	end

	for i = #waters, 1, -1 do
		local w = waters[i]
		if alive(waters, i, w.inst) then
			local on = (w.pos - camPos).Magnitude < MIST_RANGE
			for _, e in w.emitters do
				e.Enabled = on
			end
		end
	end
end

-- per frame, inside the culling range
local function stepLiving(t: number, camPos: Vector3)
	for i = #spins, 1, -1 do
		local s = spins[i]
		if alive(spins, i, s.inst) and (s.base.Position - camPos).Magnitude < LIVE_RANGE then
			s.inst:PivotTo(s.base * CFrame.fromAxisAngle(s.axis, t * s.speed))
		end
	end
	stepBrushes(t)
	for i = #sways, 1, -1 do
		local s = sways[i]
		if alive(sways, i, s.inst) and (s.hinge.Position - camPos).Magnitude < LIVE_RANGE then
			local u = t * s.w + s.phase
			s.inst:PivotTo(s.hinge * CFrame.Angles(math.sin(u) * s.amp, 0, math.sin(u * 0.7 + 1.3) * s.amp * 0.35) * s.rel)
			for _, l in s.lights do
				l.light.Brightness = l.b * (1 + 0.16 * math.clamp(math.noise(t * 3, s.phase), -0.5, 0.5))
			end
		end
	end
	for _, g in glows do -- dead ones are dropped by gateLiving
		if g.inst.Parent and (g.pos - camPos).Magnitude < LIVE_RANGE then
			local k = 0.5 + 0.5 * math.sin(t * g.w + g.phase)
			for _, p in g.parts do
				p.part.Color = p.color:Lerp(BLACK, (1 - k) * 0.2)
				p.part.Transparency = p.t + (1 - p.t) * 0.1 * (1 - k)
			end
			if g.lit then
				for _, l in g.lights do
					l.light.Brightness = l.b * (0.7 + 0.3 * k)
					l.light.Range = l.r * (0.85 + 0.15 * k)
				end
			end
		end
	end
	for _, w in waters do
		if w.inst.Parent and (w.pos - camPos).Magnitude < LIVE_RANGE then
			for _, x in w.textures do
				x.tex.OffsetStudsV = (x.v + t * w.speed) % math.max(x.tex.StudsPerTileV, 0.01)
			end
			for _, x in w.surfaces do
				x.part.Transparency = x.t + 0.06 * (0.5 + 0.5 * math.sin(t * w.speed * 1.4 + w.phase))
			end
		end
	end
	for _, z in zones do
		for _, c in z.critters do
			local p = critterPos(c, t)
			local cf = CFrame.lookAt(p, critterPos(c, t + 0.1)) * CFrame.Angles(0, math.pi / 2, 0) -- body X = heading
			local a = 0.25 + math.sin(t * c.flap + c.phase) * 0.75
			c.body.CFrame = cf
			c.wingL.CFrame = cf * CFrame.Angles(-a, 0, 0) * CFrame.new(0, 0, c.wingOff)
			c.wingR.CFrame = cf * CFrame.Angles(a, 0, 0) * CFrame.new(0, 0, -c.wingOff)
			if c.firefly then
				c.body.Color = FIREFLY_DIM:Lerp(FIREFLY_GLOW, 0.5 + 0.5 * math.sin(t * 2.4 + c.phase))
			end
		end
	end
	for i = #bobs, 1, -1 do
		local b = bobs[i]
		if alive(bobs, i, b.part) and t >= (squashUntil[b.part] or 0) and (b.base.Position - camPos).Magnitude < LIVE_RANGE then
			b.part.CFrame = b.base + Vector3.new(0, math.sin(t * 1.2 + b.phase) * 0.12, 0)
		end
	end
end

-- Roblox draws at most 31 Highlights (hands, IT and void use some): only the 12 nearest uncollected bananas within 200 get
-- an outline, light and sparkles. The same pass budgets the living-world lights, creatures and mist.
local OUTLINE_MAX, OUTLINE_RANGE = 12, 200
task.spawn(function()
	while true do
		task.wait(0.25)
		local cam = workspace.CurrentCamera
		if cam then
			local camPos = cam.CFrame.Position
			local near: { { fx: BananaFx, d: number } } = {}
			for hit, fx in bananaFx do
				if not hit.Parent then
					bananaFx[hit] = nil
				else
					local d = (hit.Position - camPos).Magnitude
					if d < OUTLINE_RANGE and hit.LocalTransparencyModifier < 1 then
						table.insert(near, { fx = fx, d = d })
					else
						setBananaFx(fx, false)
					end
				end
			end
			table.sort(near, function(a, b)
				return a.d < b.d
			end)
			for i, n in near do
				setBananaFx(n.fx, i <= OUTLINE_MAX)
			end
			gateLiving(camPos)
		end
	end
end)

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	local cam = workspace.CurrentCamera
	local camPos = cam and cam.CFrame.Position or Vector3.zero
	for i = #spinners, 1, -1 do
		local s = spinners[i]
		if alive(spinners, i, s.part) and (s.hit.Position - camPos).Magnitude < 250 then
			local off = pull[s.hit] or Vector3.zero -- magnet: HUD pulls the visual toward the player
			s.part.CFrame = CFrame.new(s.hit.Position + off + Vector3.new(0, math.sin(t * 2 + s.phase) * 0.5, 0))
				* CFrame.Angles(0, t * 1.6 + s.phase, 0) * s.rel
		end
	end
	stepLiving(t, camPos)
end)

-- -- Banana / tag bursts (one shared emitter per kind, moved to the hit point) --
local function burstEmitter(name: string, texture: string, colors: { Color3 }, size: number, speed: NumberRange, life: NumberRange): ParticleEmitter
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.Transparency = 1
	part.Size = Vector3.one
	local keys = {}
	for i, c in colors do
		table.insert(keys, ColorSequenceKeypoint.new((i - 1) / math.max(#colors - 1, 1), c))
	end
	local e = Instance.new("ParticleEmitter")
	e.Texture = texture
	e.Color = ColorSequence.new(keys)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new(0, 1)
	e.Lifetime = life
	e.Speed = speed
	e.SpreadAngle = Vector2.new(180, 180)
	e.RotSpeed = NumberRange.new(-360, 360)
	e.Rotation = NumberRange.new(0, 360)
	e.Acceleration = Vector3.new(0, -35, 0)
	e.Drag = 2.5
	e.LightEmission = 0.8
	e.LightInfluence = 0
	e.Rate = 0
	e.Parent = part
	part.Parent = workspace
	return e
end
local GOLD = { Color3.fromRGB(255, 245, 120), Color3.fromRGB(255, 200, 40), Color3.fromRGB(255, 150, 30) }
local bananaSparks = burstEmitter("PeelBananaBurst", "rbxasset://textures/particles/sparkles_main.dds", GOLD, 1.1, NumberRange.new(10, 22), NumberRange.new(0.35, 0.6))
local bananaBits = burstEmitter("PeelBananaBits", "rbxasset://textures/particles/SquareParticle.png", GOLD, 0.35, NumberRange.new(8, 16), NumberRange.new(0.5, 0.8))
local CONFETTI = { Color3.fromRGB(255, 225, 40), Color3.fromRGB(255, 60, 170), Color3.fromRGB(0, 230, 255), Color3.fromRGB(150, 255, 60), Color3.fromRGB(170, 90, 255) }
local tagBits = burstEmitter("PeelTagConfetti", "rbxasset://textures/particles/SquareParticle.png", CONFETTI, 0.55, NumberRange.new(18, 34), NumberRange.new(0.7, 1.1))
local tagRing = burstEmitter("PeelTagRing", "rbxasset://textures/particles/explosion01_shockwave_main.dds", { Color3.new(1, 1, 1), Color3.fromRGB(255, 120, 60) }, 9, NumberRange.new(0, 0), NumberRange.new(0.25, 0.3))
tagRing.Acceleration = Vector3.zero
tagRing.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 12) })

local shock = tagRing:Clone()
shock.Color = ColorSequence.new(Color3.fromHex("BEFFF6"), Color3.fromHex("2FB8A6"))
shock.Parent = tagRing.Parent
local function emitAt(e: ParticleEmitter, pos: Vector3, count: number)
	local part = e.Parent
	if part and part:IsA("BasePart") then
		part.CFrame = CFrame.new(pos)
		e:Emit(count)
	end
end
Juice.BurstFired.Event:Connect(function(kind: string, pos: Vector3)
	if kind == "rebound" then
		emitAt(shock, pos, 1)
	elseif kind == "banana" then
		emitAt(bananaSparks, pos, 14)
		emitAt(bananaBits, pos, 10)
	elseif kind == "tag" then
		emitAt(tagBits, pos, 36)
		emitAt(tagRing, pos, 1)
	end
end)

-- -- Ambient sky dust + drifting golden sun-motes volume attached to the camera --
local dustPart = Instance.new("Part")
dustPart.Name = "AmbientDust"
dustPart.Anchored, dustPart.CanCollide, dustPart.CanQuery, dustPart.CanTouch = true, false, false, false
dustPart.Transparency = 1
dustPart.Size = Vector3.new(80, 30, 80)
local dust = Instance.new("ParticleEmitter")
dust.Color = ColorSequence.new(Color3.fromRGB(255, 248, 224))
dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.55), NumberSequenceKeypoint.new(0.75, 0.55), NumberSequenceKeypoint.new(1, 1) })
dust.Size = NumberSequence.new(0.18, 0.32)
dust.Lifetime = NumberRange.new(5, 9)
dust.Rate = 10
dust.Speed = NumberRange.new(0.8, 1.8)
dust.SpreadAngle = Vector2.new(180, 180)
dust.Drag = 0.5
dust.LightEmission = 0.6
dust.LightInfluence = 0.2
dust.Shape = Enum.ParticleEmitterShape.Box
dust.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
dust.Parent = dustPart

local sunMotes = Instance.new("ParticleEmitter")
sunMotes.Name = "SunMotes"
sunMotes.Texture = "rbxasset://textures/particles/sparkles_main.dds"
sunMotes.Color = ColorSequence.new(Color3.fromRGB(255, 232, 148), Color3.fromRGB(255, 248, 206))
sunMotes.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.25, 0.35),
	NumberSequenceKeypoint.new(0.75, 0.35),
	NumberSequenceKeypoint.new(1, 1),
})
sunMotes.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.14), NumberSequenceKeypoint.new(0.5, 0.34), NumberSequenceKeypoint.new(1, 0.08) })
sunMotes.Lifetime = NumberRange.new(4, 8)
sunMotes.Rate = 8
sunMotes.Speed = NumberRange.new(0.45, 1.35)
sunMotes.Acceleration = Vector3.new(0.2, 0.18, -0.1)
sunMotes.SpreadAngle = Vector2.new(180, 180)
sunMotes.Drag = 0.35
sunMotes.LightEmission = 0.9
sunMotes.LightInfluence = 0.1
sunMotes.Shape = Enum.ParticleEmitterShape.Box
sunMotes.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
sunMotes.Parent = dustPart

dustPart.Parent = workspace

-- Selective glistening sparkle aura on GoldenBanana and PullStar tagged models/parts.
local function attachGlintTo(inst: Instance, color: Color3)
	if inst:IsA("BasePart") then
		Juice.addGlint(inst, color)
		return
	end
	if inst:IsA("Model") then
		local core = inst:FindFirstChild("Core") or inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
		if core and core:IsA("BasePart") then
			Juice.addGlint(core, color)
		end
	end
end
watch("Bunch", function(inst)
	attachGlintTo(inst, Color3.fromRGB(255, 232, 118))
end)
watch("PullStar", function(inst)
	attachGlintTo(inst, Color3.fromRGB(142, 232, 255))
end)

-- Diegetic uncollected banana firefly beacons for the active course.
type Beacon = { part: BasePart, beam: Beam, a0: Attachment, a1: Attachment }
local activeBeacons: { [BasePart]: Beacon } = {}
local beaconFolder: Instance? = nil
local beaconConn: RBXScriptConnection? = nil
local BEACON_HEIGHT = 52
local BEACON_FADE_DIST = 25

local function removeBeacon(part: BasePart)
	local b = activeBeacons[part]
	if b then
		activeBeacons[part] = nil
		b.beam:Destroy()
		b.a0:Destroy()
		b.a1:Destroy()
	end
end

local function clearBeacons()
	if beaconConn then
		beaconConn:Disconnect()
		beaconConn = nil
	end
	beaconFolder = nil
	for part in activeBeacons do
		removeBeacon(part)
	end
end

local function attachBeacon(inst: Instance)
	if not inst:IsA("BasePart") or activeBeacons[inst] then
		return
	end
	local a0 = Instance.new("Attachment")
	a0.Name = "BeaconBottom"
	a0.Position = Vector3.zero
	a0.Parent = inst
	local a1 = Instance.new("Attachment")
	a1.Name = "BeaconTop"
	a1.Position = Vector3.new(0, BEACON_HEIGHT, 0)
	a1.Parent = inst
	local beam = Instance.new("Beam")
	beam.Name = "BananaFireflyBeacon"
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.Width0 = 1.2
	beam.Width1 = 0.2
	beam.FaceCamera = true
	beam.LightEmission = 0.8
	beam.LightInfluence = 0.1
	beam.Color = ColorSequence.new(Color3.fromRGB(255, 224, 96), Color3.fromRGB(255, 244, 180))
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.52),
		NumberSequenceKeypoint.new(0.45, 0.72),
		NumberSequenceKeypoint.new(1, 1),
	})
	beam.Segments = 1
	beam.Parent = inst
	activeBeacons[inst] = { part = inst, beam = beam, a0 = a0, a1 = a1 }
end

local function syncBeacons()
	local mapId = player:GetAttribute("InCourse")
	local maps = workspace:FindFirstChild("Maps")
	local map = if typeof(mapId) == "string" and maps then maps:FindFirstChild(mapId) else nil
	local folder = if player:GetAttribute("Racing") then map and map:FindFirstChild("Bananas") else nil -- exploring, you find them yourself
	if folder == beaconFolder then
		return
	end
	clearBeacons()
	if not folder then
		return
	end
	beaconFolder = folder
	for _, child in folder:GetChildren() do
		attachBeacon(child)
	end
	beaconConn = folder.ChildAdded:Connect(attachBeacon)
end
player:GetAttributeChangedSignal("InCourse"):Connect(syncBeacons)
player:GetAttributeChangedSignal("Racing"):Connect(syncBeacons)
syncBeacons()

RunService.Heartbeat:Connect(function()
	local cam = workspace.CurrentCamera
	if cam then
		dustPart.CFrame = CFrame.new(cam.CFrame.Position)
	end
	if current == GIANTROOM then
		sunMotes.Rate = 18
		sunMotes.Color = ColorSequence.new(Color3.fromRGB(255, 232, 162), Color3.fromRGB(255, 248, 218))
	elseif current == JUNGLE then
		sunMotes.Rate = 18
		sunMotes.Color = ColorSequence.new(Color3.fromRGB(255, 236, 134), Color3.fromRGB(218, 255, 192))
	elseif current == STARLIGHT then
		sunMotes.Rate = 16
		sunMotes.Color = ColorSequence.new(Color3.fromRGB(255, 234, 152), Color3.fromRGB(168, 224, 255))
	elseif current == LANTERN then
		sunMotes.Rate = 12
		sunMotes.Color = ColorSequence.new(Color3.fromRGB(255, 226, 156), Color3.fromRGB(255, 246, 214))
	else
		sunMotes.Rate = 6
		sunMotes.Color = ColorSequence.new(Color3.fromRGB(255, 244, 200))
	end
	if not beaconFolder then
		syncBeacons()
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local refPos = if root and root:IsA("BasePart") then root.Position elseif cam then cam.CFrame.Position else nil
	for part, b in activeBeacons do
		if not part.Parent then
			removeBeacon(part)
		else
			local hidden = part.LocalTransparencyModifier >= 0.9 or part.Transparency >= 0.9
			if hidden or not refPos then
				b.beam.Enabled = false
			else
				local dist = (part.Position - refPos).Magnitude
				local vis = math.clamp((dist - 8) / (BEACON_FADE_DIST - 8), 0, 1)
				if vis <= 0.02 then
					b.beam.Enabled = false
				else
					b.beam.Enabled = true
					local botT = 1 - 0.48 * vis
					local midT = 1 - 0.28 * vis
					b.beam.Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, botT),
						NumberSequenceKeypoint.new(0.45, midT),
						NumberSequenceKeypoint.new(1, 1),
					})
				end
			end
		end
	end
end)
