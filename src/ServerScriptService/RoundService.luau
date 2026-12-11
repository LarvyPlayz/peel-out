--!strict
-- Tag round loop: Classic, Infection, Banana Bomb. Server decides every tag by distance (swept, every Heartbeat).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local PowerupService = require(script.Parent.PowerupService)
local RunGuard = require(script.Parent.RunGuard)
local SpeedrunService = require(script.Parent.SpeedrunService)

local RoundService = {}

local MODES = { "Classic", "Infection", "BananaBomb" }
-- Tag arenas under workspace.Maps; one only qualifies with a non-empty Spawns folder.
local ARENAS = { "Hub", "Course_3", "Course_1" }
local INTERMISSION, ROUND_TIME, RESULTS, COUNTDOWN = 15, 150, 8, 3
local ARENA_COUNTDOWN = 5 -- off-Hub rounds: extra time for everyone to stream in after the teleport
local TAG_DIST, IMMUNITY, BOMB_FUSE = 6, 1.5, 20
local MAX_SWEEP_STEP = 25 -- a jump bigger than this in one frame is a teleport/respawn: point check only
local IDLE_PASS = 8 -- IT that hasn't moved this long hands IT to the nearest runner
local IDLE_MOVE = 4 -- studs from the last anchor that count as "moved"
local MIN_STUDS_FOR_REWARD = 150
local TAG_BANANAS, TAG_XP = 5, 10
local GHOST_TRANSPARENCY = 0.7
local IT_COLOR = Color3.fromRGB(255, 70, 40)

local remotes: Folder
local sendProfile: (Player) -> ()

local participants: { [Player]: boolean } = {}
local taggers: { [Player]: boolean } = {}
local immuneUntil: { [Player]: number } = {}
local itTime: { [Player]: number } = {}
local alive: { [Player]: boolean } = {}
local moved: { [Player]: number } = {} -- horizontal studs moved this round
local tags: { [Player]: number } = {}
local rewardedPairs: { [string]: boolean } = {} -- tag reward pays once per (tagger, target) per round
local lastPos: { [Player]: Vector3 } = {}
local anchor: { [Player]: { pos: Vector3, t: number } } = {}
local mode = "Classic"
local arenaId = "Hub"
local lastArena = "" -- previous round's arena: never picked twice running while another one qualifies
local phase = "intermission"
local endsAt = 0
local startsAt = 0
local bombEndsAt = 0

local function now(): number
	return workspace:GetServerTimeNow()
end

local function root(p: Player): BasePart?
	local c = p.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if not h or h.Health <= 0 then
		return nil
	end
	return (c :: Model):FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function eligible(p: Player): boolean
	return p:GetAttribute("InCourse") == nil and not SpeedrunService.IsRunning(p) and p.Character ~= nil
end

local function notify(p: Player?, text: string, color: Color3?, feed: boolean?)
	local r = remotes.Notify :: RemoteEvent
	local payload = { text = text, color = color, feed = feed }
	if p then
		r:FireClient(p, payload)
	else
		r:FireAllClients(payload)
	end
end

local function ids(set: { [Player]: boolean }, want: boolean): { number }
	local out = {}
	for p, v in set do
		if v == want then
			table.insert(out, p.UserId)
		end
	end
	return out
end

local function broadcast()
	(remotes.RoundState :: RemoteEvent):FireAllClients({
		mode = mode,
		map = arenaId,
		phase = phase,
		endsAt = endsAt,
		startsAt = startsAt,
		bombEndsAt = if mode == "BananaBomb" and phase == "playing" then bombEndsAt else nil,
		taggers = ids(taggers, true),
		participants = ids(participants, true),
		eliminated = ids(alive, false),
	})
end

local function setIt(p: Player, on: boolean)
	taggers[p] = if on then true else nil
	p:SetAttribute("IsIt", on or nil)
	local c = p.Character
	if not c then
		return
	end
	local hl = c:FindFirstChild("ItHighlight")
	if on and not hl then
		local h = Instance.new("Highlight")
		h.Name = "ItHighlight"
		h.FillColor = IT_COLOR
		h.OutlineColor = Color3.new(1, 1, 0)
		h.FillTransparency = 0.4
		h.Parent = c
	elseif not on and hl then
		hl:Destroy()
	end
end

-- Eliminated Banana Bomb players turn see-through (and are never tagged: alive[p] == false).
local function ghost(p: Player, on: boolean)
	local c = p.Character
	if not c then
		return
	end
	for _, d in c:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			local orig = d:GetAttribute("GhostOrig")
			if on and orig == nil then
				d:SetAttribute("GhostOrig", d.Transparency)
				d.Transparency = math.max(d.Transparency, GHOST_TRANSPARENCY)
			elseif not on and typeof(orig) == "number" then
				d.Transparency = orig
				d:SetAttribute("GhostOrig", nil)
			end
		end
	end
end

local function list(set: { [Player]: boolean }): { Player }
	local out = {}
	for p in set do
		table.insert(out, p)
	end
	return out
end

local function pickRandom(set: { [Player]: boolean }, exclude: { [Player]: boolean }?): Player?
	local pool = {}
	for p in set do
		if not (exclude and exclude[p]) then
			table.insert(pool, p)
		end
	end
	return if #pool > 0 then pool[math.random(#pool)] else nil
end

local function living(): { Player }
	local out = {}
	for p, a in alive do
		if a and p.Parent then
			table.insert(out, p)
		end
	end
	return out
end

local function spawnPads(id: string): { BasePart }
	local maps = workspace:FindFirstChild("Maps")
	local map = maps and maps:FindFirstChild(id)
	local folder = map and map:FindFirstChild("Spawns")
	local pads: { BasePart } = {}
	for _, s in (if folder then folder:GetChildren() else {}) do
		if s:IsA("BasePart") then
			table.insert(pads, s)
		end
	end
	return pads
end

-- Arenas that exist with spawns and where nobody is in the course or speedrunning (no tag mob through a time trial).
local function pickArena(): string
	local pool = {}
	for _, id in ARENAS do
		local busy = false
		for _, p in Players:GetPlayers() do
			local inCourse = p:GetAttribute("InCourse")
			-- a run without InCourse is a Hub Banana Hunt
			busy = busy or inCourse == id or (id == "Hub" and inCourse == nil and SpeedrunService.IsRunning(p))
		end
		if not busy and #spawnPads(id) > 0 then
			table.insert(pool, id)
		end
	end
	if #pool > 1 then
		local i = table.find(pool, lastArena)
		if i then
			table.remove(pool, i)
		end
	end
	return if #pool > 0 then pool[math.random(#pool)] else "Hub"
end

-- Spread players over distinct spawn pads of an arena; extra players get a ring offset instead of stacking.
local function spreadToSpawns(players: { Player }, id: string)
	local pads = spawnPads(id)
	if #pads == 0 then
		return
	end
	for i = #pads, 2, -1 do
		local j = math.random(i)
		pads[i], pads[j] = pads[j], pads[i]
	end
	for i, p in players do
		local lap = (i - 1) // #pads
		local angle = i * 2.4
		local offset = if lap > 0 then Vector3.new(math.cos(angle), 0, math.sin(angle)) * (4 * lap) else Vector3.zero
		task.spawn(SpeedrunService.Teleport, p, pads[(i - 1) % #pads + 1].Position + offset)
	end
end

local function resetAnchor(p: Player, t: number)
	local r = root(p)
	if r then
		anchor[p] = { pos = r.Position, t = t }
	end
end

local function doTag(tagger: Player, target: Player, hitPos: Vector3)
	immuneUntil[tagger] = os.clock() + IMMUNITY
	tags[tagger] = (tags[tagger] or 0) + 1
	if mode == "Infection" then
		setIt(target, true)
		notify(target, "🧟 YOU GOT INFECTED! Tag the survivors!", IT_COLOR)
	else -- Classic + BananaBomb pass it on
		setIt(tagger, false)
		setIt(target, true)
		immuneUntil[target] = 0
		notify(target, if mode == "BananaBomb" then "💣 YOU HAVE THE BOMB! PASS IT!" else "🔥 YOU'RE IT!", IT_COLOR)
	end
	resetAnchor(target, os.clock())
	local tagEvent = remotes.TagEvent :: RemoteEvent
	tagEvent:FireAllClients({
		tagger = tagger.UserId,
		target = target.UserId,
		pos = hitPos,
		mode = mode,
	})
	local verb = if mode == "Infection" then "infected" elseif mode == "BananaBomb" then "bombed" else "tagged"
	notify(nil, `{tagger.Name} {verb} {target.Name}`, IT_COLOR, true)
	local pair = tagger.UserId .. ":" .. target.UserId
	if not rewardedPairs[pair] then -- two friends tagging back and forth must not farm bananas
		rewardedPairs[pair] = true
		local got = EconomyService.Grant(tagger, TAG_BANANAS, "tag")
		DataService.AddXP(tagger, TAG_XP)
		notify(tagger, `TAGGED {target.Name}! +{got} 🍌  +{TAG_XP} XP`, Color3.fromRGB(255, 230, 0))
		sendProfile(tagger)
	end
	broadcast()
end

-- Heartbeat: swept tag check between each frame's positions, plus movement bookkeeping for AFK rules.
local function tagStep()
	local live = now() >= startsAt
	local t = os.clock()
	local positions: { [Player]: Vector3 } = {}
	for p in participants do
		local r = root(p)
		if r then
			local pos = r.Position
			positions[p] = pos
			local prev = lastPos[p]
			if prev and live then
				local step = Vector3.new(pos.X - prev.X, 0, pos.Z - prev.Z).Magnitude
				if step <= MAX_SWEEP_STEP then
					moved[p] = (moved[p] or 0) + step
				end
			end
		end
	end
	if live then
		for tagger in taggers do
			local tNow = positions[tagger]
			if tNow and t >= (immuneUntil[tagger] or 0) then
				local tPrev = lastPos[tagger] or tNow
				for target in participants do
					local rNow = positions[target]
					if rNow and not taggers[target] and alive[target] and t >= (immuneUntil[target] or 0) then
						local rPrev = lastPos[target] or rNow
						-- Closest approach of the two moving points this frame = distance from origin to the relative segment.
						local a, b = rPrev - tPrev, rNow - tNow
						local swept = (tNow - tPrev).Magnitude <= MAX_SWEEP_STEP
							and (rNow - rPrev).Magnitude <= MAX_SWEEP_STEP
						local d = if swept then RunGuard.SegmentDistance(a, b, Vector3.zero) else b.Magnitude
						if d <= TAG_DIST then
							for p, pos in positions do
								lastPos[p] = pos
							end
							doTag(tagger, target, (tNow + rNow) / 2)
							return -- one tag per frame keeps chains sane
						end
					end
				end
			end
		end
	end
	for p, pos in positions do
		lastPos[p] = pos
	end
end

-- An IT that stands still for IDLE_PASS seconds hands IT to the nearest runner (P1-7).
local function idleCheck()
	local t = os.clock()
	for p in participants do
		local r = root(p)
		local a = anchor[p]
		if r and (not a or (r.Position - a.pos).Magnitude > IDLE_MOVE) then
			anchor[p] = { pos = r.Position, t = t }
		end
	end
	for it in taggers do
		local a = anchor[it]
		local r = root(it)
		if a and r and t - a.t >= IDLE_PASS then
			local best, bestDist = nil, math.huge
			for p in participants do
				local pr = root(p)
				if pr and not taggers[p] and alive[p] then
					local d = (pr.Position - r.Position).Magnitude
					if d < bestDist then
						best, bestDist = p, d
					end
				end
			end
			if best then
				setIt(it, false)
				setIt(best, true)
				immuneUntil[best] = os.clock() + IMMUNITY -- a free second to react
				resetAnchor(best, t)
				notify(it, "💤 You stood still, so IT moved on.", IT_COLOR)
				notify(
					best,
					if mode == "BananaBomb" then "💣 THE BOMB JUMPED TO YOU!" else "🔥 IT was idle — YOU'RE IT!",
					IT_COLOR
				)
				broadcast()
				return
			end
		end
	end
end

local function roundOver(): boolean
	if now() >= endsAt or #living() < (if mode == "BananaBomb" then 2 else 1) then
		return true
	end
	if #list(participants) < 2 then
		return true -- everyone else left
	end
	local survivors = 0
	for p in participants do
		if alive[p] and not taggers[p] then
			survivors += 1
		end
	end
	if mode == "Infection" then
		return survivors == 0
	end
	return false -- Classic and BananaBomb run until time / last survivor
end

local function explodeBomb()
	for holder in taggers do
		setIt(holder, false)
		alive[holder] = false
		ghost(holder, true)
		local r = root(holder)
		if r then
			local e = Instance.new("Explosion")
			e.BlastPressure = 0
			e.DestroyJointRadiusPercent = 0
			e.Position = r.Position
			e.Parent = workspace
		end
		notify(nil, "💥 " .. holder.Name .. " EXPLODED!", Color3.fromRGB(255, 200, 0), true)
	end
	local pool = living()
	if #pool > 1 then
		local nextHolder = pool[math.random(#pool)]
		setIt(nextHolder, true)
		resetAnchor(nextHolder, os.clock())
	end
	bombEndsAt = now() + BOMB_FUSE
	broadcast()
end

local function award(winners: { Player })
	local winSet = {}
	for _, w in winners do
		winSet[w] = true
	end
	for p in participants do
		if p.Parent then
			if (moved[p] or 0) < MIN_STUDS_FOR_REWARD and (tags[p] or 0) < 1 then
				notify(p, "No reward this round: you barely moved.", Color3.fromRGB(200, 200, 200))
				continue
			end
			local xp = if winSet[p] then 60 else 15
			local leveled, level = DataService.AddXP(p, xp)
			local nanas =
				EconomyService.Grant(p, if winSet[p] then 30 else 10, if winSet[p] then "tag_win" else "tag_play")
			EconomyService.Track(p, "tag_round_played", 1, { mode = mode })
			if winSet[p] then
				EconomyService.Track(p, "tag_round_won", 1, { mode = mode })
			end
			notify(
				p,
				(if winSet[p] then "🏆 YOU WIN! " else "") .. "+" .. nanas .. " 🍌  +" .. xp .. " XP",
				if winSet[p] then Color3.fromRGB(255, 230, 0) else nil
			)
			if leveled then
				notify(p, "⭐ LEVEL UP! Level " .. level, Color3.fromRGB(180, 90, 255))
			end
			sendProfile(p)
		end
	end
end

local function winners(): { Player }
	local w = {}
	if mode == "Classic" then
		local best = math.huge
		for p in participants do
			local t = itTime[p] or 0
			if p.Parent and t < best then
				best = t
			end
		end
		for p in participants do
			if p.Parent and (itTime[p] or 0) == best then
				table.insert(w, p)
			end
		end
	elseif mode == "Infection" then
		for p in participants do
			if p.Parent and not taggers[p] then
				table.insert(w, p)
			end
		end
		if #w == 0 then
			w = list(taggers) -- infection wiped everyone: zombies win
		end
	else
		for p, a in alive do
			if a and p.Parent then
				table.insert(w, p)
			end
		end
	end
	return w
end

local function removeParticipant(p: Player)
	participants[p] = nil
	alive[p] = nil
	if p.Parent then
		p:SetAttribute("InRound", false)
		p:SetAttribute("InArena", nil)
		ghost(p, false)
	end
	if taggers[p] then
		if p.Parent then
			setIt(p, false)
		end
		taggers[p] = nil
	end
	broadcast()
end

local heartbeat: RBXScriptConnection? = nil

-- The live round's arena ("Hub" between rounds).
function RoundService.CurrentArena(): string
	return arenaId
end

-- A random spawn pad position in an arena (default: the live one), falling back to the Hub.
function RoundService.SpawnPos(id: string?): Vector3
	local pads = spawnPads(id or arenaId)
	if #pads == 0 then
		pads = spawnPads("Hub")
	end
	-- shortcut: map origin when even the Hub has no Spawns (broken build), upgrade if maps ever ship without them
	return if #pads > 0 then pads[math.random(#pads)].Position else Vector3.new(0, 10, 0)
end

-- Always runs after a round, even a crashed one: no player may keep IT / InRound / ghost state.
local function cleanup()
	if heartbeat then
		heartbeat:Disconnect()
		heartbeat = nil
	end
	pcall(PowerupService.Stop)
	local back = {} -- still standing in an off-Hub arena: walk them home
	for _, p in Players:GetPlayers() do
		local arena = p:GetAttribute("InArena")
		if arena ~= nil and arena ~= "Hub" then
			table.insert(back, p)
		end
		pcall(function()
			setIt(p, false)
			ghost(p, false)
			p:SetAttribute("InRound", false)
			p:SetAttribute("InArena", nil)
		end)
	end
	if #back > 0 then
		pcall(spreadToSpawns, back, "Hub")
	end
	arenaId = "Hub"
	table.clear(taggers)
	table.clear(participants)
	table.clear(alive)
	table.clear(lastPos)
	table.clear(anchor)
end

local function runRound()
	mode = MODES[math.random(#MODES)]
	table.clear(participants)
	table.clear(taggers)
	table.clear(immuneUntil)
	table.clear(itTime)
	table.clear(alive)
	table.clear(moved)
	table.clear(tags)
	table.clear(rewardedPairs)
	table.clear(lastPos)
	table.clear(anchor)
	for _, p in Players:GetPlayers() do
		if eligible(p) then
			participants[p] = true
			alive[p] = true
		end
	end
	local players = list(participants)
	if #players < 2 then
		table.clear(participants)
		table.clear(alive)
		return
	end
	arenaId = pickArena()
	lastArena = arenaId
	for _, p in players do
		p:SetAttribute("InRound", true)
		p:SetAttribute("InArena", arenaId)
	end
	spreadToSpawns(players, arenaId) -- SpeedrunService.Teleport streams the target in (pcall) before moving
	local countdown = if arenaId == "Hub" then COUNTDOWN else ARENA_COUNTDOWN
	-- IT is revealed during the countdown; tags only count from startsAt (P1-6).
	local first = pickRandom(participants) :: Player
	setIt(first, true)
	if mode == "Infection" and #players >= 8 then
		local second = pickRandom(participants, taggers)
		if second then
			setIt(second, true)
		end
	end
	local powerups = math.random() < 0.5
	if powerups then
		PowerupService.Start(remotes.Powerup :: RemoteEvent, function(p)
			return participants[p] == true and alive[p] == true
		end, arenaId)
	end
	phase = "playing"
	startsAt = now() + countdown
	endsAt = startsAt + ROUND_TIME
	bombEndsAt = startsAt + BOMB_FUSE
	broadcast()
	notify(
		nil,
		(
			if mode == "BananaBomb"
				then "💣 BANANA BOMB"
				elseif mode == "Infection" then "🧟 INFECTION"
				else "🏃 CLASSIC TAG"
		) .. (if powerups then "  +  ⚡ POWER-UPS!" else ""),
		Color3.fromRGB(0, 230, 255)
	)
	for p in taggers do
		notify(p, if mode == "BananaBomb" then "💣 YOU HAVE THE BOMB! PASS IT!" else "🔥 YOU'RE IT!", IT_COLOR)
	end
	heartbeat = RunService.Heartbeat:Connect(tagStep)
	task.wait(countdown)
	local startClock = os.clock()
	for p in participants do
		resetAnchor(p, startClock)
	end

	local last = os.clock()
	while not roundOver() do
		task.wait(0.1)
		local dt = os.clock() - last
		last = os.clock()
		for p in taggers do
			itTime[p] = (itTime[p] or 0) + dt
		end
		-- leavers / hopped into a course portal
		for p in participants do
			if not p.Parent or p:GetAttribute("InCourse") or SpeedrunService.IsRunning(p) then
				removeParticipant(p)
			end
		end
		if mode == "BananaBomb" and now() >= bombEndsAt then
			explodeBomb()
		end
		if next(taggers) == nil then -- tagger left: hand IT to someone still in
			local pool = living()
			if #pool > 1 then
				local p = pool[math.random(#pool)]
				setIt(p, true)
				resetAnchor(p, os.clock())
				broadcast()
			end
		end
		idleCheck()
	end

	if heartbeat then
		heartbeat:Disconnect()
		heartbeat = nil
	end
	PowerupService.Stop()
	phase = "results"
	award(winners())
	endsAt = now() + RESULTS
	cleanup()
	broadcast()
	task.wait(RESULTS)
end

function RoundService.Init(r: Folder, sp: (Player) -> ())
	remotes = r
	sendProfile = sp
	Players.PlayerRemoving:Connect(function(p)
		immuneUntil[p] = nil
		itTime[p] = nil
		moved[p] = nil
		tags[p] = nil
		lastPos[p] = nil
		anchor[p] = nil
	end)
	-- re-apply IT highlight / ghost after respawn mid-round
	local function hook(p: Player)
		p:SetAttribute("InRound", false)
		task.delay(3, broadcast) -- late joiner gets the live round state
		p.CharacterAdded:Connect(function()
			lastPos[p] = nil -- no sweep from the old body to the new one
			if taggers[p] then
				task.defer(setIt, p, true)
			end
			if participants[p] and alive[p] == false then
				task.defer(ghost, p, true)
			end
		end)
	end
	Players.PlayerAdded:Connect(hook)
	for _, p in Players:GetPlayers() do
		hook(p)
	end
	if not Config.TagEnabled then
		return -- no round loop: CurrentArena() stays "Hub", nobody is ever teleported or made IT
	end
	task.spawn(function()
		while true do
			phase = "intermission"
			startsAt = 0
			endsAt = now() + INTERMISSION
			table.clear(taggers)
			broadcast()
			task.wait(INTERMISSION)
			local ok, err = pcall(runRound)
			if not ok then
				warn("[RoundService] round crashed:", err)
			end
			cleanup()
		end
	end)
end

return RoundService
