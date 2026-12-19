--!strict
-- Server-timed banana speedruns. The client reports touches; RunGuard checks each one against the server's own
-- position samples, and every time is stamped when the report arrives (never after a wait).
-- InCourse (replicated attribute) is *where you are*: set by a Course_* portal only. runs[player] is *a run in
-- progress*; a Hub Banana Hunt is a run without InCourse, so it never locks a player out of tag.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local RunGuard = require(script.Parent.RunGuard)

local SpeedrunService = {}
-- Fired after every ranked finish: (player, mapId, ms, medal: string?, isPB, newMedal). Menu / badges / analytics listen.
local finishedEvent = Instance.new("BindableEvent")
SpeedrunService.Finished = finishedEvent.Event
-- Fired for every banana a run really collects: (player, mapId, count). RaceService keeps a duel's score with it.
local collectedEvent = Instance.new("BindableEvent")
SpeedrunService.Collected = collectedEvent.Event

type Run = {
	id: number,
	mapId: string,
	startT: number,
	collected: { [string]: boolean },
	count: number,
	total: number,
	splits: { number },
	duel: boolean, -- a race against somebody: charms may be on, so it can never become a time
}
type Allow = (Player, string, number) -> boolean

local START_RADIUS = 14
local PICKUP_RADIUS = 13 -- the client reaches 11 off a swing
local MURAL_PICKUP_RADIUS = 24
local MAX_START_SPEED = 95 -- raised from 70 so normal run-ups and slide starts never falsely reject
local BANANA_COOLDOWN = 120 -- a given (map, banana) pays a player at most once per this many seconds
local FULL_RATE_FINISHES = 5 -- per map per day; after that finish bananas + XP pay REDUCED_RATE
local REDUCED_RATE = 0.2
local MAX_SPLITS = 20
local MEDAL_ORDER = { "Rainbow", "Gold", "Silver", "Bronze" }
local MEDAL_RANK = { [""] = 0, Bronze = 1, Silver = 2, Gold = 3, Rainbow = 4 }
local MEDAL_BONUS = { 50, 100, 200, 400 } -- first time reaching Bronze/Silver/Gold/Rainbow (game-bible sec. 7)

local worldIds: { [string]: boolean } = {}
for _, w in (Config :: any).Worlds do worldIds[w.id] = true end

local runs: { [Player]: Run } = {}
local paidAt: { [Player]: { [string]: number } } = {}
-- shortcut: top-10 traces live in server memory only; persist them with WR ghosts in Sprint 4.
local topTraces: { [string]: { [number]: { RunGuard.Sample } } } = {}
local nextRunId = 0
local event: RemoteEvent? = nil
local notifyRemote: RemoteEvent? = nil

-- Any map with a Start pad + Bananas folder is runnable: Course_n (linear) or a tag map's Banana Hunt (e.g. "Hub").
local function course(mapId: string): Model?
	local maps = workspace:FindFirstChild("Maps")
	local m = maps and maps:FindFirstChild(mapId)
	if m and m:FindFirstChild("Start") and m:FindFirstChild("Bananas") then
		return m :: Model
	end
	return nil
end

local SHOWCASE_COURSES: { [string]: boolean } = {
	GiantRoom = true,
	StarlightPipeway = true,
}

-- True when the player and a mural banana are both within MURAL_PICKUP_RADIUS of a Pipe2D WallPlane.
local function nearMuralWall(m: Model?, playerPos: Vector3, bananaPos: Vector3): boolean
	if not m then
		return false
	end
	for _, d in m:GetDescendants() do
		if d.Name == "WallPlane" and d:IsA("BasePart") then
			local wp = d.Position
			local half = d.Size.Magnitude * 0.5 + MURAL_PICKUP_RADIUS
			local dPlayer = (playerPos - wp).Magnitude
			local dBanana = (bananaPos - wp).Magnitude
			if dPlayer <= half and dBanana <= half then
				return true
			end
		end
	end
	return false
end

-- A linear course (vs a tag map's Banana Hunt): Course_n, or a map listed in Config.CourseMaps (e.g. KiteRun).
local function isCourse(mapId: string): boolean
	return string.sub(mapId, 1, 7) == "Course_"
		or SHOWCASE_COURSES[mapId] == true
		or ((Config :: any).CourseMaps or {})[mapId] ~= nil
end
SpeedrunService.IsCourse = isCourse

local function root(player: Player): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function fire(player: Player, payload: { [string]: any })
	if event then
		event:FireClient(player, payload)
	end
end

local function medalFor(mapId: string, ms: number): string?
	local t = Config.Medals[mapId]
	if not t then
		return nil
	end
	for _, m in MEDAL_ORDER do
		if t[m] and ms <= t[m] then
			return m
		end
	end
	return nil
end

-- The next better medal than `medal` on this map, with its time.
local function nextMedalFor(mapId: string, medal: string?): { name: string, ms: number }?
	local t = Config.Medals[mapId]
	local name = MEDAL_ORDER[#MEDAL_ORDER - (MEDAL_RANK[medal or ""] or 0)]
	if t and name and t[name] then
		return { name = name, ms = t[name] }
	end
	return nil
end

local function fmt(ms: number): string
	return string.format("%d:%02d.%03d", ms // 60000, (ms // 1000) % 60, ms % 1000)
end

-- The Start pad of a runnable map.
function SpeedrunService.StartPart(mapId: string): BasePart?
	local m = course(mapId)
	local start = m and m:FindFirstChild("Start")
	return if start and start:IsA("BasePart") then start else nil
end

-- Visiting the yard or lobby must not create a timed run. Both portals and
-- menu travel share the same server-owned destinations and set access check.
local setAccess: ((Player, string) -> boolean)? = nil
local worldAccess: ((Player, string) -> boolean)? = nil -- BunchService: enough bunches for that world?
local worldMissing: ((Player, string) -> number)? = nil
function SpeedrunService.SetWorldCheck(check: (Player, string) -> boolean, missing: (Player, string) -> number)
	worldAccess, worldMissing = check, missing
end
function SpeedrunService.SetAccessCheck(check: (Player, string) -> boolean)
	setAccess = check
end

function SpeedrunService.Destination(player: Player, id: string): BasePart?
	local maps = workspace:FindFirstChild("Maps")
	local map = maps and maps:FindFirstChild(id)
	if not map or (worldAccess and not worldAccess(player, id)) then return nil end
	if id == "Lobby2" or id == "FeatureGym" then
		local folder = map:FindFirstChild(if id == "Lobby2" then "Spawns" else "Geometry")
		local pad = folder and folder:FindFirstChild(if id == "Lobby2" then "Spawn_1" else "Approach")
		return if pad and pad:IsA("BasePart") then pad else nil
	end
	if map:GetAttribute("SetRep") or map:GetAttribute("MapKind") == "SetMap" then
		local check = setAccess
		if not check or not check(player, id) then return nil end
	end
	return SpeedrunService.StartPart(id)
end

-- A random Hub spawn pad, or nil if the Hub has none.
function SpeedrunService.HubSpawn(): BasePart?
	local maps = workspace:FindFirstChild("Maps")
	local hub = maps and maps:FindFirstChild("Hub")
	local folder = hub and hub:FindFirstChild("Spawns")
	local pads: { BasePart } = {}
	for _, s in (if folder then folder:GetChildren() else {}) do
		if s:IsA("BasePart") then
			table.insert(pads, s)
		end
	end
	return if #pads > 0 then pads[math.random(#pads)] else nil
end

-- Upright teleport (never copy a pad's CFrame: Kit pads are rotated cylinders) with the area streamed in first.
function SpeedrunService.Teleport(player: Player, pos: Vector3)
	pcall(function()
		player:RequestStreamAroundAsync(pos)
	end)
	local r = root(player)
	if r then
		r.AssemblyLinearVelocity = Vector3.zero
		r.CFrame = CFrame.new(pos + Vector3.new(0, 4, 0))
	end
end

-- Fill the map's Leaderboard part (builders may place one; otherwise one is made upright behind the start).
local function boardLabel(m: Model, start: BasePart): TextLabel
	local found = m:FindFirstChild("Leaderboard")
	local board: BasePart
	if found and found:IsA("BasePart") then
		board = found
	else
		local b = Instance.new("Part")
		b.Name = "Leaderboard"
		b.Anchored = true
		b.Size = Vector3.new(14, 18, 1)
		b.Color = Color3.fromHex("4A3525") -- warm timber
		b.Material = Enum.Material.Wood
		b.CFrame = CFrame.new(start.Position + Vector3.new(0, 10, 16)) -- Front face looks back at the pad
		b.Parent = m
		board = b
	end
	local gui = board:FindFirstChildOfClass("SurfaceGui")
	if not gui then
		local g = Instance.new("SurfaceGui")
		g.Face = Enum.NormalId.Front
		g.CanvasSize = Vector2.new(420, 540)
		g.Parent = board
		gui = g
	end
	local label = (gui :: SurfaceGui):FindFirstChild("Text")
	if label and label:IsA("TextLabel") then
		return label
	end
	local l = Instance.new("TextLabel")
	l.Name = "Text"
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.TextColor3 = Color3.fromHex("FFF1DC") -- cream, matches Kit.sign
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextYAlignment = Enum.TextYAlignment.Top
	l.Parent = gui
	return l
end

local function refreshBoard(mapId: string)
	local m = course(mapId)
	local start = SpeedrunService.StartPart(mapId)
	if not (m and start) then
		return
	end
	local label = boardLabel(m, start)
	local top = DataService.GetTop(mapId, 10)
	local displayName = m:GetAttribute("DisplayName")
	local title = if type(displayName) == "string"
		then string.upper(displayName)
		elseif isCourse(mapId) then string.upper((string.gsub(mapId, "_", " ")))
		else "BANANA HUNT"
	local lines = { "🏆 " .. title .. " 🏆" }
	for i, e in top do
		table.insert(lines, string.format("%d. %s  %s", i, e.name, fmt(e.ms)))
	end
	if #top == 0 then
		table.insert(lines, "No runs yet. Be #1!")
	end
	label.Text = table.concat(lines, "\n")
end

-- Charms (Shared/Charms) work while you explore and in a duel, never on a clock that counts: time attack, the courses and reps with a board,
-- hunts, tag. This is the only place that writes PerksOn.
local function perksFor(running: boolean, duel: boolean, racing: boolean, inRound: boolean, course: any): boolean
	if duel then return true end
	return not running and not racing and not inRound and (course == nil or worldIds[course] == true)
end
local function setPerks(player: Player)
	local run = runs[player]
	player:SetAttribute("PerksOn", perksFor(run ~= nil and not run.duel, player:GetAttribute("DuelFoe") ~= nil, player:GetAttribute("Racing") == true, player:GetAttribute("InRound") == true, player:GetAttribute("InCourse")))
end
-- may this run become a time? Not with charms on, whatever the reason they are
local function mayRecord(player: Player, run: Run): boolean
	return not run.duel and player:GetAttribute("PerksOn") ~= true
end

-- Cancels the active run (if any) and tells the client. Returns the cancelled run's mapId.
function SpeedrunService.Cancel(player: Player, reason: string?): string?
	local run = runs[player]
	if not run then
		return nil
	end
	runs[player] = nil
	RunGuard.End(player)
	setPerks(player)
	fire(player, { kind = "cancelled", mapId = run.mapId, runId = run.id, reason = reason })
	return run.mapId
end

function SpeedrunService.IsRunning(player: Player): boolean
	return runs[player] ~= nil
end

-- Server trace of a top-10 run on the map's current version, if this server saw it.
function SpeedrunService.GetTrace(mapId: string, userId: number): { RunGuard.Sample }?
	local byUser = topTraces[DataService.MapKey(mapId)]
	return byUser and byUser[userId]
end

-- P0-4: instant +1, but a given (map, banana) pays at most once per BANANA_COOLDOWN, so reset-farming earns nothing.
local function payBanana(player: Player, mapId: string, name: string)
	local paid = paidAt[player]
	if not paid then
		paid = {}
		paidAt[player] = paid
	end
	local key = mapId .. ":" .. name
	local t = os.clock()
	local last = paid[key]
	if last and t - last < BANANA_COOLDOWN then
		return
	end
	paid[key] = t
	if mapId == "Hub" then
		return -- the lobby pays nothing: bananas there are just for fun
	end
	EconomyService.Grant(player, 1, "banana")
	EconomyService.Track(player, "banana_collected", 1)
end

local function keepTrace(player: Player, mapId: string, trace: { RunGuard.Sample }?)
	if not trace then
		return
	end
	for _, e in DataService.GetTop(mapId, 10) do
		if e.userId == player.UserId then
			local key = DataService.MapKey(mapId)
			local byUser = topTraces[key] or {}
			topTraces[key] = byUser
			byUser[player.UserId] = trace
			return
		end
	end
end

local function finish(player: Player, run: Run, ms: number, sendProfile: (Player) -> ())
	runs[player] = nil
	local trace = RunGuard.End(player)
	local mapId = run.mapId
	local counts = mayRecord(player, run)
	setPerks(player)
	if not counts then
		fire(player, { kind = "cancelled", mapId = mapId, runId = run.id, reason = if run.duel then "duel" else "perks" })
		return
	end
	local minMs = Config.MinRunMs[mapId] or 5000
	if ms < minMs then
		-- P1-2: never silent. Logged so a real record can be used to retune MinRunMs.
		warn(`[SpeedrunService] {player.Name} ({player.UserId}) finished {mapId} in {ms} ms, under MinRunMs {minMs}`)
		fire(player, { kind = "cancelled", mapId = mapId, runId = run.id, reason = "too_fast" })
		if notifyRemote then
			notifyRemote:FireClient(player, {
				text = `⚠ {fmt(ms)} beats the verified limit ({fmt(minMs)}), so it wasn't ranked. It's logged for review!`,
				color = Color3.fromRGB(255, 170, 40),
			})
		end
		return
	end
	local prevPbMs = DataService.GetPB(player, mapId)
	local isPB = DataService.SubmitTime(player, mapId, ms, run.splits)
	local medal = medalFor(mapId, ms)
	local isHunt = not isCourse(mapId)
	local p = DataService.Get(player)
	local rate = if mapId == "Hub" then 0 -- lobby runs are timed but pay no bananas, medal bonus or XP
		elseif DataService.CountFinish(player, mapId) <= FULL_RATE_FINISHES then 1
		else REDUCED_RATE
	-- Finish bonus + finish XP scale with the daily cap; PB and first-medal bonuses always pay in full.
	local earned = EconomyService.Grant(player, (if isHunt then 25 else 10) * rate, "finish")
	local prevRank = p and MEDAL_RANK[p.medals[mapId] or ""] or 0
	local newRank = MEDAL_RANK[medal or ""] or 0
	local medalBonus = 0
	for rank = prevRank + 1, newRank do
		medalBonus += MEDAL_BONUS[rank]
	end
	if p and newRank > prevRank then
		p.medals[mapId] = medal :: string
		earned += EconomyService.Grant(player, if rate > 0 then medalBonus else 0, "medal")
	end
	EconomyService.Track(
		player,
		if isHunt then "hunt_finished" else "course_finished",
		1,
		{ mapId = mapId, medal = medal }
	)
	local runXp = 20 + run.total * 2 + (if medal == "Rainbow" then 50 elseif medal == "Gold" then 25 else 0)
	local xp = math.floor(runXp * rate) + (if isPB and rate > 0 then 30 else 0)
	local leveled, level = DataService.AddXP(player, xp)
	fire(player, {
		kind = "finished",
		mapId = mapId,
		runId = run.id,
		count = run.count,
		total = run.total,
		timeMs = ms,
		pbMs = DataService.GetPB(player, mapId),
		prevPbMs = prevPbMs,
		isPB = isPB,
		medal = medal,
		nextMedal = nextMedalFor(mapId, medal),
		xp = xp,
		leveledUp = leveled,
		level = level,
		bananas = earned,
		newMedal = newRank > prevRank,
	})
	sendProfile(player)
	finishedEvent:Fire(player, mapId, ms, medal, isPB, newRank > prevRank)
	if isPB then
		task.spawn(function()
			refreshBoard(mapId)
			keepTrace(player, mapId, trace)
		end)
	end
end

-- Starts the clock for a player who is allowed to run this map (pad rules are the caller's job: the Start remote, or a duel's GO).
function SpeedrunService.Begin(player: Player, mapId: string)
	local m = course(mapId)
	local start = m and m:FindFirstChild("Start") :: BasePart?
	local bananas = m and m:FindFirstChild("Bananas")
	if not (start and bananas) then return end
	RunGuard.End(player) -- a restart replaces any run in progress
	player:SetAttribute("Powerup", nil) -- no tag power-ups in ranked runs
	player:SetAttribute("PowerupEndsAt", nil)
	nextRunId += 1
	local run: Run = {
		id = nextRunId,
		mapId = mapId,
		startT = os.clock(),
		collected = {},
		count = 0,
		total = #bananas:GetChildren(),
		splits = {},
		duel = player:GetAttribute("DuelFoe") ~= nil,
	}
	runs[player] = run
	setPerks(player) -- off before the first step of a run that counts
	RunGuard.Begin(player, start.Position, function(reason)
		if runs[player] == run then
			SpeedrunService.Cancel(player, reason)
		end
	end)
	fire(player, {
		kind = "started",
		mapId = mapId,
		total = run.total,
		startAt = workspace:GetServerTimeNow(),
		runId = run.id,
		pbMs = DataService.GetPB(player, mapId),
		pbSplits = DataService.GetSplits(player, mapId),
	})
end

function SpeedrunService.Init(remotes: Folder, sendProfile: (Player) -> (), allow: Allow)
	local ev = remotes:WaitForChild("SpeedrunEvent") :: RemoteEvent
	event = ev
	notifyRemote = remotes:WaitForChild("Notify") :: RemoteEvent
	local maps = workspace:WaitForChild("Maps")

	-- Hub portals -> course start. Only Course_* portals mark the player as InCourse.
	for _, portal in maps:GetDescendants() do
		if portal:IsA("BasePart") and string.sub(portal.Name, 1, 7) == "Portal_" then
			local mapId = string.sub(portal.Name, 8)
			local debounce: { [Player]: boolean } = {}
			portal.Touched:Connect(function(hit)
				local player = Players:GetPlayerFromCharacter(hit.Parent)
				local start = player and SpeedrunService.Destination(player, mapId)
				if player and not start and worldMissing and not debounce[player] and notifyRemote then
					debounce[player] = true
					notifyRemote:FireClient(player, { text = `🔒 {worldMissing(player, mapId)} more banana bunches open this world`, color = Color3.fromHex("FFD43F") })
					task.delay(3, function() debounce[player] = nil end)
					return
				end
				-- InRound: a chased Tag player cannot escape the round through a course portal
				if not (player and start and root(player)) or debounce[player] or player:GetAttribute("InRound") == true then
					return
				end
				debounce[player] = true
				SpeedrunService.Cancel(player, "reset")
				player:SetAttribute("Racing", nil)
				player:SetAttribute("InCourse", if isCourse(mapId) then mapId else nil)
				SpeedrunService.Teleport(player, start.Position)
				task.delay(1, function()
					debounce[player] = nil
				end)
			end)
		end
	end

	(remotes:WaitForChild("SpeedrunStart") :: RemoteEvent).OnServerEvent:Connect(function(player, mapId)
		if typeof(mapId) ~= "string" or not allow(player, "SpeedrunStart", 4) then
			return
		end
		local m = course(mapId)
		local start = m and SpeedrunService.Destination(player, mapId)
		local bananas = m and m:FindFirstChild("Bananas")
		local r = root(player)
		if not (start and bananas and r) or (r.Position - start.Position).Magnitude > START_RADIUS then
			return
		end
		if player:GetAttribute("InRound") == true then
			fire(player, { kind = "cancelled", mapId = mapId, reason = "in_round" })
			return
		end
		local v = r.AssemblyLinearVelocity
		if Vector3.new(v.X, 0, v.Z).Magnitude > MAX_START_SPEED then -- no reset-boost starts
			fire(player, { kind = "cancelled", mapId = mapId, reason = "start_speed" })
			return
		end
		if worldIds[mapId] and player:GetAttribute("Racing") ~= true then return end -- exploring has no clock
		SpeedrunService.Begin(player, mapId)
	end);

	(remotes:WaitForChild("BananaTouched") :: RemoteEvent).OnServerEvent:Connect(function(player, mapId, name)
		local t = os.clock() -- P1-1: the official time is when the report arrived
		if not allow(player, "BananaTouched", 30) then
			return
		end
		local run = runs[player]
		if not run or run.mapId ~= mapId or typeof(name) ~= "string" or run.collected[name] then
			return
		end
		local m = course(run.mapId)
		local folder = m and m:FindFirstChild("Bananas")
		local b = folder and folder:FindFirstChild(name)
		if not (b and b:IsA("BasePart")) then
			return
		end
		-- Any-order collectathon mode when FinishLast ~= true: any banana may be collected in any order,
		-- and collecting the final remaining banana completes the run immediately below.
		if m and m:GetAttribute("FinishLast") == true and name == "B" .. run.total and run.count < run.total - 1 then
			fire(player, { kind = "rejected", mapId = run.mapId, name = name, runId = run.id })
			return
		end
		local layer = b:GetAttribute("Layer")
		if m and folder and m:GetAttribute("MapKind") == "SetMap" then
			if type(layer) ~= "number" or layer < 1 or layer % 1 ~= 0 then
				fire(player, { kind = "rejected", mapId = run.mapId, name = name, runId = run.id })
				return
			end
			if layer > 1 then
				local gate = m:FindFirstChild("LayerGate_" .. (layer - 1))
				local count = 0
				for _, other in folder:GetChildren() do
					if other:GetAttribute("Layer") == layer - 1 and run.collected[other.Name] then
						count += 1
					end
				end
				if not gate or count < (tonumber(gate:GetAttribute("Need")) or math.huge) then
					fire(player, { kind = "rejected", mapId = run.mapId, name = name, runId = run.id })
					return
				end
			end
		end
		local r = root(player)
		local muralOk = r ~= nil and nearMuralWall(m, r.Position, b.Position)
		-- a banana that rides about on the client (toy train): judge it by where the player is, within its range
		local where, roam = b.Position, b:GetAttribute("Roam")
		if type(roam) == "number" and r and (r.Position - where).Magnitude < roam then where = r.Position end
		if not RunGuard.CheckPickup(player, where, if muralOk then MURAL_PICKUP_RADIUS else PICKUP_RADIUS) then
			fire(player, { kind = "rejected", mapId = run.mapId, name = name, runId = run.id })
			return
		end
		if not RunGuard.CheckLeg(player, where, t) then
			SpeedrunService.Cancel(player, "sync")
			return
		end
		run.collected[name] = true
		run.count += 1
		collectedEvent:Fire(player, run.mapId, run.count)
		local tMs = math.floor((t - run.startT) * 1000)
		if #run.splits < MAX_SPLITS then
			table.insert(run.splits, tMs)
		end
		payBanana(player, run.mapId, name)
		fire(player, {
			kind = "banana",
			mapId = run.mapId,
			layer = layer,
			name = name,
			count = run.count,
			total = run.total,
			tMs = tMs,
			runId = run.id,
		})
		if run.count >= run.total then
			finish(player, run, tMs, sendProfile)
		end
	end);

	-- The client resets itself instantly (upright, zero momentum); the server only drops the run.
	(remotes:WaitForChild("SpeedrunReset") :: RemoteEvent).OnServerEvent:Connect(function(player)
		if allow(player, "SpeedrunReset", 10) then
			SpeedrunService.Cancel(player, "reset")
		end
	end)

	local function watchPerks(p: Player)
		for _, a in { "Racing", "DuelFoe", "InRound", "InCourse" } do
			p:GetAttributeChangedSignal(a):Connect(function() setPerks(p) end)
		end
		setPerks(p)
	end
	Players.PlayerAdded:Connect(watchPerks)
	for _, p in Players:GetPlayers() do watchPerks(p) end

	Players.PlayerRemoving:Connect(function(p)
		runs[p] = nil
		paidAt[p] = nil
		RunGuard.End(p)
	end)

	task.spawn(function()
		while true do
			for _, m in maps:GetChildren() do
				if course(m.Name) then
					task.spawn(refreshBoard, m.Name)
				end
			end
			task.wait(60)
		end
	end)
end

-- Runs before Init (no remotes yet): a fake player, the real finish().
function SpeedrunService._selfTest(): string
	local world = (Config :: any).Worlds[1].id
	assert(perksFor(false, false, false, false, nil) and perksFor(false, false, false, false, world), "charms on: the plaza, exploring a world")
	assert(perksFor(false, true, true, false, world), "charms on: a duel")
	assert(not perksFor(false, false, true, false, world) and not perksFor(true, false, true, false, world), "charms off: time attack, before and after GO")
	assert(not perksFor(true, false, false, false, nil), "charms off: a hunt from the plaza")
	assert(not perksFor(false, false, false, false, "Course_1") and not perksFor(false, false, false, true, nil), "charms off: a course with a board, a tag round")
	local attrs: { [string]: any } = {}
	local fake = { UserId = -7, Name = "Test", GetAttribute = function(_, k: string) return attrs[k] end, SetAttribute = function(_, k: string, v: any) attrs[k] = v end } :: any
	local function run(duel: boolean): Run
		return { id = 0, mapId = world, startT = 0, collected = {}, count = 1, total = 1, splits = {}, duel = duel }
	end
	local function recorded(r: Run): boolean
		local done = false
		finish(fake, r, Config.MinRunMs[world] + 1, function() done = true end) -- sendProfile is the last thing a time that counts does
		return done
	end
	attrs.PerksOn = true
	assert(not recorded(run(false)), "a time with charms on is refused")
	attrs.PerksOn = false
	assert(not recorded(run(true)), "a duel is never a time")
	attrs.Racing = true
	runs[fake] = run(false)
	setPerks(fake)
	assert(attrs.PerksOn == false and mayRecord(fake, run(false)), "a run that counts switches them off, and may be recorded")
	runs[fake] = nil
	return "charms never touch a time"
end

return SpeedrunService
