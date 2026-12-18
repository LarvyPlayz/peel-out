-- Pull every script from src/ into Studio (Edit mode). Needs: `python -m http.server 34873 --bind 127.0.0.1` running in src/,
-- and 127.0.0.1:34873 in Assistant Settings -> MCP Permissions -> HTTP allow list.
local Http = game:GetService("HttpService")
local SES = game:GetService("ScriptEditorService")
local base = "http://127.0.0.1:34873/"
local files = {
	{ "ReplicatedStorage/Shared/Config.luau", "ModuleScript", game.ReplicatedStorage, "Shared", "Config" },
	{ "ReplicatedStorage/Shared/MoveMath.luau", "ModuleScript", game.ReplicatedStorage, "Shared", "MoveMath" },
	{ "ReplicatedStorage/Shared/RideMath.luau", "ModuleScript", game.ReplicatedStorage, "Shared", "RideMath" },
	{ "ReplicatedStorage/Shared/AirRideMath.luau", "ModuleScript", game.ReplicatedStorage, "Shared", "AirRideMath" },
	{ "ServerScriptService/DataService.luau", "ModuleScript", game.ServerScriptService, nil, "DataService" },
	{ "ServerScriptService/RunGuard.luau", "ModuleScript", game.ServerScriptService, nil, "RunGuard" },
	{ "ServerScriptService/PowerupService.luau", "ModuleScript", game.ServerScriptService, nil, "PowerupService" },
	{ "ServerScriptService/EconomyService.luau", "ModuleScript", game.ServerScriptService, nil, "EconomyService" },
	{ "ServerScriptService/SpeedrunService.luau", "ModuleScript", game.ServerScriptService, nil, "SpeedrunService" },
	{ "ServerScriptService/RoundService.luau", "ModuleScript", game.ServerScriptService, nil, "RoundService" },
	{ "ServerScriptService/Main.server.luau", "Script", game.ServerScriptService, nil, "Main" },
	{ "StarterPlayer/StarterPlayerScripts/Sfx.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, nil, "Sfx" },
	{ "StarterPlayer/StarterPlayerScripts/Ghost.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, nil, "Ghost" },
	{ "StarterPlayer/StarterPlayerScripts/Juice.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, nil, "Juice" },
	{ "StarterPlayer/StarterPlayerScripts/Movement.client.luau", "LocalScript", game.StarterPlayer.StarterPlayerScripts, nil, "Movement" },
	{ "StarterPlayer/StarterPlayerScripts/HUD.client.luau", "LocalScript", game.StarterPlayer.StarterPlayerScripts, nil, "HUD" },
	{ "StarterPlayer/StarterPlayerScripts/WorldFX.client.luau", "LocalScript", game.StarterPlayer.StarterPlayerScripts, nil, "WorldFX" },
	{ "StarterPlayer/StarterPlayerScripts/Rides.client.luau", "LocalScript", game.StarterPlayer.StarterPlayerScripts, nil, "Rides" },
	{ "StarterPlayer/StarterPlayerScripts/RideBody.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, nil, "RideBody" },
	{ "StarterPlayer/StarterPlayerScripts/RideGuard.client.luau", "LocalScript", game.StarterPlayer.StarterPlayerScripts, nil, "RideGuard" },
	{ "StarterPlayer/StarterPlayerScripts/Pinwheel.client.luau", "LocalScript", game.StarterPlayer.StarterPlayerScripts, nil, "Pinwheel" },
	{ "StarterPlayer/StarterPlayerScripts/GlideKite.client.luau", "LocalScript", game.StarterPlayer.StarterPlayerScripts, nil, "GlideKite" },
	-- Ship run (2026-12-11)
	{ "ServerScriptService/ShopService.luau", "ModuleScript", game.ServerScriptService, nil, "ShopService" },
	{ "ServerScriptService/ProgressService.luau", "ModuleScript", game.ServerScriptService, nil, "ProgressService" },
	{ "ServerScriptService/MenuService.luau", "ModuleScript", game.ServerScriptService, nil, "MenuService" },
	{ "StarterPlayer/StarterPlayerScripts/Menu.client.luau", "LocalScript", game.StarterPlayer.StarterPlayerScripts, nil, "Menu" },
	{ "StarterPlayer/StarterPlayerScripts/Onboarding.client.luau", "LocalScript", game.StarterPlayer.StarterPlayerScripts, nil, "Onboarding" },
	{ "StarterPlayer/StarterPlayerScripts/Music.client.luau", "LocalScript", game.StarterPlayer.StarterPlayerScripts, nil, "Music" },
	{ "ReplicatedStorage/Shared/PetLook.luau", "ModuleScript", game.ReplicatedStorage, "Shared", "PetLook" },
	{ "StarterPlayer/StarterPlayerScripts/UIStyle.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, nil, "UIStyle" },
	{ "StarterPlayer/StarterPlayerScripts/Pets.client.luau", "LocalScript", game.StarterPlayer.StarterPlayerScripts, nil, "Pets" },
	-- Lobby2 as the real spawn (Fable run, 2026-12-11)
	{ "ServerScriptService/Lobby2Spawn.server.luau", "Script", game.ServerScriptService, nil, "Lobby2Spawn" },
	{ "StarterPlayer/StarterPlayerScripts/FinishLast.client.luau", "LocalScript", game.StarterPlayer.StarterPlayerScripts, nil, "FinishLast" },
	-- Gameplay Producer (2026-12-11): Feature Library
	{ "ReplicatedStorage/Shared/FeatureMath.luau", "ModuleScript", game.ReplicatedStorage, "Shared", "FeatureMath" },
	{ "ReplicatedStorage/Shared/Reach.luau", "ModuleScript", game.ReplicatedStorage, "Shared", "Reach" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Crumble.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Crumble" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Tilt.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Tilt" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Sink.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Sink" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Soft.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Soft" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Updraft.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Updraft" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Gust.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Gust" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Boost.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Boost" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Conveyor.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Conveyor" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Pendulum.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Pendulum" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Timed.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Timed" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Roller.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Roller" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Cannon.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Cannon" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Geyser.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Geyser" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Slick.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Slick" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Plate.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Plate" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Goo.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Goo" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Rubber.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Rubber" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Skim.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Skim" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Fade.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Fade" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Phase.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Phase" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Mover.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Mover" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Flow.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Flow" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Slip.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Slip" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Vault.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Vault" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Balloon.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Balloon" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Flip.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Flip" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Ferris.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Ferris" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Sway.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Sway" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Track.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Track" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Boulder.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Boulder" },
	{ "StarterPlayer/StarterPlayerScripts/BloomShape.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, nil, "BloomShape" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Shallows.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Shallows" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/RingRun.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "RingRun" },
	{ "StarterPlayer/StarterPlayerScripts/Features.client.luau", "LocalScript", game.StarterPlayer.StarterPlayerScripts, nil, "Features" },
	{ "ServerScriptService/PeelPopService.luau", "ModuleScript", game.ServerScriptService, nil, "PeelPopService" },
	{ "StarterPlayer/StarterPlayerScripts/PeelPops.client.luau", "LocalScript", game.StarterPlayer.StarterPlayerScripts, nil, "PeelPops" },
	{ "ServerScriptService/GoldenService.luau", "ModuleScript", game.ServerScriptService, nil, "GoldenService" },
	{ "StarterPlayer/StarterPlayerScripts/Golden.client.luau", "LocalScript", game.StarterPlayer.StarterPlayerScripts, nil, "Golden" },	-- SETS and REPS (2026-12-11)
	{ "ReplicatedStorage/Shared/Sets.luau", "ModuleScript", game.ReplicatedStorage, "Shared", "Sets" },
	{ "ServerScriptService/SetService.luau", "ModuleScript", game.ServerScriptService, nil, "SetService" },
	{ "StarterPlayer/StarterPlayerScripts/SetsMenu.client.luau", "LocalScript", game.StarterPlayer.StarterPlayerScripts, nil, "SetsMenu" },
	{ "ReplicatedStorage/Shared/WallRunMath.luau", "ModuleScript", game.ReplicatedStorage, "Shared", "WallRunMath" },
	{ "StarterPlayer/StarterPlayerScripts/WallRun.client.luau", "LocalScript", game.StarterPlayer.StarterPlayerScripts, nil, "WallRun" },
	{ "StarterPlayer/StarterPlayerScripts/SetMapGates.client.luau", "LocalScript", game.StarterPlayer.StarterPlayerScripts, nil, "SetMapGates" },
	{ "StarterPlayer/StarterPlayerScripts/StartMenu.client.luau", "LocalScript", game.StarterPlayer.StarterPlayerScripts, nil, "StartMenu" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/SlingRing.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "SlingRing" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/CatchPeg.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "CatchPeg" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/MovingGrapple.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "MovingGrapple" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/HydroWater.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "HydroWater" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Enemies.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Enemies" },
	-- 1000x Nintendo/Steam Upgrade (Lane A & C): new FeatureLib mechanics + StarlightPipeway course builder
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/PullStar.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "PullStar" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/Pipe2D.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "Pipe2D" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/GravityFlip.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "GravityFlip" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/TutorialSign.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "TutorialSign" },
	{ "StarterPlayer/StarterPlayerScripts/FeatureLib/TrickShelf.luau", "ModuleScript", game.StarterPlayer.StarterPlayerScripts, "FeatureLib", "TrickShelf" },
}
-- Map builders fetched on demand in Edit mode (not synced into runtime services):
--   tools/maps/StarlightPipeway.luau, tools/maps/VinewildCanopy.luau, tools/maps/ApexGauntlet.luau, tools/maps/Lobby2.luau, tools/maps/Lobby2Dress.luau
local out = {}
for _, f in files do
	local src = Http:GetAsync(base .. f[1] .. "?t=" .. os.clock())
	local parent = f[3]
	if f[4] then
		parent = parent:FindFirstChild(f[4]) or (function()
			local fo = Instance.new("Folder")
			fo.Name = f[4]
			fo.Parent = f[3]
			return fo
		end)()
	end
	local s = parent:FindFirstChild(f[5])
	if s and s.ClassName ~= f[2] then
		s:Destroy()
		s = nil
	end
	if not s then
		s = Instance.new(f[2])
		s.Name = f[5]
		s.Parent = parent
	end
	SES:UpdateSourceAsync(s, function()
		return src
	end)
	table.insert(out, f[5])
end
local oldGate = game.StarterPlayer.StarterPlayerScripts:FindFirstChild("Stormkeep")
if oldGate and oldGate:IsA("LocalScript") then oldGate:Destroy() end
return "synced: " .. table.concat(out, ", ")
