--!strict
-- Menu backend (docs/ship/contracts.md): MenuState S->C (courses + PBs + medals + saved settings),
-- GoToCourse C->S (one-tap course travel, same rules as a Hub Portal_*), SaveSettings C->S (clamped into profile.settings).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local DataService = require(script.Parent.DataService)
local SpeedrunService = require(script.Parent.SpeedrunService)

type Range = { Min: number, Max: number, Step: number, Default: number? }
type MenuConfig = {
	Order: { string },
	Names: { [string]: string },
	GoPerSec: number,
	SavePerSec: number,
	JoinTimeout: number,
	Settings: { [string]: Range },
}

local Menu: MenuConfig = (Config :: any).Menu
assert(Menu, "Config.Menu missing: append docs/ship/config-append-A.luau to Config.luau")

local MenuService = {}
local stateRemote: RemoteEvent? = nil
local buckets: { [Player]: { [string]: { n: number, t: number } } } = {}

-- Token bucket per player and remote (same shape as Main's allow): bursts of perSec, refills perSec per second.
local function allow(player: Player, key: string, perSec: number): boolean
	local mine = buckets[player]
	if not mine then
		mine = {}
		buckets[player] = mine
	end
	local t = os.clock()
	local b = mine[key]
	if not b then
		b = { n = perSec, t = t }
		mine[key] = b
	end
	b.n = math.min(perSec, b.n + (t - b.t) * perSec)
	b.t = t
	if b.n < 1 then
		return false
	end
	b.n -= 1
	return true
end

-- Keeps only known keys with finite numbers (booleans -> 0/1), clamped and snapped to Config.Menu.Settings.
function MenuService.CleanSettings(raw: any): { [string]: number }
	local out: { [string]: number } = {}
	if type(raw) ~= "table" then
		return out
	end
	for key, r in Menu.Settings do
		local v = raw[key]
		if type(v) == "boolean" then
			v = if v then 1 else 0
		end
		if type(v) == "number" and v == v then -- v == v drops NaN
			v = math.clamp(v, r.Min, r.Max)
			if r.Step > 0 then
				v = math.clamp(math.floor((v - r.Min) / r.Step + 0.5) * r.Step + r.Min, r.Min, r.Max)
			end
			out[key] = v
		end
	end
	return out
end

-- Config.Menu.Order first, then any other runnable map alphabetically (a new map shows up without a config edit).
function MenuService.OrderIds(ids: { string }, order: { string }): { string }
	local rank: { [string]: number } = {}
	for i, id in order do
		rank[id] = i
	end
	local out = table.clone(ids)
	table.sort(out, function(a, b)
		local ra, rb = rank[a] or math.huge, rank[b] or math.huge
		if ra ~= rb then
			return ra < rb
		end
		return a < b
	end)
	return out
end

local SHOWCASE_COURSES: { [string]: string } = {
	GiantRoom = "The Giant Room",
	StarlightPipeway = "Starlight Pipeway",
}

-- Same rule as SpeedrunService's isCourse (local there): only linear courses set InCourse.
local function isCourse(mapId: string): boolean
	return string.sub(mapId, 1, 7) == "Course_"
		or SHOWCASE_COURSES[mapId] ~= nil
		or ((Config :: any).CourseMaps or {})[mapId] ~= nil
end

local function courses(player: Player): { any }
	local maps = workspace:FindFirstChild("Maps")
	local ids: { string } = {}
	for _, m in (if maps then maps:GetChildren() else {}) do
		-- StartPart = has a Start pad + Bananas folder (runnable); SetRep maps live in the SETS browser instead
		if SpeedrunService.StartPart(m.Name) and m:GetAttribute("SetRep") ~= true then
			table.insert(ids, m.Name)
		end
	end
	local profile = DataService.Get(player)
	local out = {}
	for _, id in MenuService.OrderIds(ids, Menu.Order) do
		local m = (maps :: Instance):FindFirstChild(id)
		local attr = m and m:GetAttribute("DisplayName")
		table.insert(out, {
			mapId = id,
			name = Menu.Names[id] or SHOWCASE_COURSES[id] or (if type(attr) == "string" then attr else (string.gsub(id, "_", " "))),
			pbMs = DataService.GetPB(player, id),
			medal = profile and profile.medals[id],
			medals = Config.Medals[id] or {},
		})
	end
	return out
end

function MenuService.Refresh(player: Player)
	local profile = DataService.Get(player)
	if not (stateRemote and profile) then
		return
	end
	stateRemote:FireClient(player, { courses = courses(player), settings = profile.settings })
end

local function onJoin(player: Player)
	local deadline = os.clock() + Menu.JoinTimeout
	while player.Parent == Players and not DataService.Get(player) and os.clock() < deadline do
		task.wait(0.25)
	end
	if player.Parent == Players then
		MenuService.Refresh(player)
	end
end

function MenuService.Init(remotes: Folder)
	local function make(name: string): RemoteEvent
		local r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = remotes
		return r
	end
	local state = make("MenuState")
	stateRemote = state
	state.OnServerEvent:Connect(function(player)
		if allow(player, "MenuState", 1) then MenuService.Refresh(player) end
	end)
	local go = make("GoToCourse")
	local save = make("SaveSettings")

	go.OnServerEvent:Connect(function(player, mapId, spotName) -- spotName (optional) = a part in the map's Spots folder: the door of its 2D stage
		if typeof(mapId) ~= "string" or not allow(player, "GoToCourse", Menu.GoPerSec) then
			return
		end
		-- InRound: a chased Tag player cannot escape the round through the menu (same as the portals)
		local start = SpeedrunService.Destination(player, mapId)
		if not (start and player.Character) or player:GetAttribute("InRound") == true then
			return
		end
		SpeedrunService.Cancel(player, "reset")
		player:SetAttribute("Racing", nil)
		player:SetAttribute("InCourse", if isCourse(mapId) then mapId else nil)
		local map = workspace.Maps:FindFirstChild(mapId)
		local spots = map and map:FindFirstChild("Spots")
		local spot = if spots and typeof(spotName) == "string" and #spotName < 40 then spots:FindFirstChild(spotName) else nil
		SpeedrunService.Teleport(player, if spot and spot:IsA("BasePart") then spot.Position else start.Position)
		go:FireClient(player, mapId)
	end)

	save.OnServerEvent:Connect(function(player, raw)
		local profile = DataService.Get(player)
		if not profile or not allow(player, "SaveSettings", Menu.SavePerSec) then
			return
		end
		for k, v in MenuService.CleanSettings(raw) do
			profile.settings[k] = v
		end
	end)

	SpeedrunService.Finished:Connect(function(player: Player)
		MenuService.Refresh(player)
	end)
	Players.PlayerAdded:Connect(onJoin)
	for _, p in Players:GetPlayers() do
		task.spawn(onJoin, p)
	end
	Players.PlayerRemoving:Connect(function(p)
		buckets[p] = nil
	end)
end

function MenuService._selfTest()
	local S = Menu.Settings
	local fov = S.fov
	assert(fov and S.music and S.sfx and S.reducedMotion and S.firstPerson and S.ghost, "settings schema")
	assert(MenuService.CleanSettings({ fov = fov.Max + 50 }).fov == fov.Max, "fov clamps high")
	assert(MenuService.CleanSettings({ fov = fov.Min - 50 }).fov == fov.Min, "fov clamps low")
	assert(MenuService.CleanSettings({ music = -1 }).music == S.music.Min, "music clamps")
	assert(MenuService.CleanSettings({ sfx = math.huge }).sfx == S.sfx.Max, "inf clamps")
	local junk = MenuService.CleanSettings({ fov = 0 / 0, music = "loud", hack = 5, sfx = { 1 } })
	assert(next(junk) == nil, "NaN, strings, tables and unknown keys are dropped")
	local flags = MenuService.CleanSettings({ reducedMotion = true, firstPerson = 0.7, ghost = false })
	assert(flags.reducedMotion == 1 and flags.firstPerson == 1 and flags.ghost == 0, "flags snap to 0/1")
	assert(next(MenuService.CleanSettings("x")) == nil and next(MenuService.CleanSettings(nil)) == nil, "non-table")
	local mid = (S.music.Min + S.music.Max) / 2
	assert(math.abs(MenuService.CleanSettings({ music = mid }).music - mid) <= S.music.Step / 2 + 1e-9, "step snap")
	local o = MenuService.OrderIds({ "Zeta", "Hub", "Course_0", "Alpha" }, { "Course_0", "Hub" })
	assert(o[1] == "Course_0" and o[2] == "Hub" and o[3] == "Alpha" and o[4] == "Zeta", "course order")
	return "settings clamp + course order"
end

return MenuService
