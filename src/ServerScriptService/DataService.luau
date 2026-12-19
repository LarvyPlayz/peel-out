--!strict
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

export type Quest = {
	id: string,
	description: string,
	target: number,
	progress: number,
	done: boolean,
	claimed: boolean,
	reward: number,
	passXp: number,
}
type Flags = { [string]: boolean }
type Lock = { job: string, t: number, token: string? } -- token: the owning load (old saves have none)
export type Profile = {
	v: number,
	xp: number,
	level: number,
	bananas: number,
	bananasEarned: number,
	pbs: { [string]: number }, -- keyed by DataService.MapKey(mapId)
	pbSplits: { [string]: { number } }, -- banana split times (ms) of the PB run, same keys, <= 20 per map
	finishes: { day: number, counts: { [string]: number } }, -- finishes per map today (payout cap)
	boardBan: boolean,
	lock: Lock?,
	streakDays: number,
	lastLoginDay: number,
	medals: { [string]: string },
	pets: { [string]: { kind: string, rarity: string } },
	equippedPets: { string },
	index: Flags,
	skins: Flags,
	equippedSkin: string,
	poses: Flags, -- bunch poses bought or earned (Shared/Poses)
	pose: string,
	finders: number, -- Banana Finders in the pocket (RewardService)
	trails: Flags,
	equippedTrail: string,
	hats: Flags,
	quests: { day: number, list: { Quest } },
	weekly: { week: number, list: { Quest } },
	calendar: { streakIndex: number, lastClaimDay: number },
	pass: { season: number, xp: number, premium: boolean, claimedFree: Flags, claimedPremium: Flags },
	receipts: Flags,
	receiptOrder: { string },
	gamepasses: Flags,
	settings: { [string]: number }, -- client settings (Settings menu): fov, music, sfx, reducedMotion (0/1), camera (0/1)
	hints: Flags, -- onboarding hints already shown (per move / ride)
	badges: Flags, -- badges already awarded (saves a BadgeService call per join)
	stats: { [string]: number }, -- lifetime counters for badges / analytics (finishes, medals, ...)
	golden: Flags, -- golden bananas found (GoldenService, keyed by GoldenId)
	charms: Flags, -- charms unlocked (Shared/Charms)
	equippedCharm: string,
	crates: number, -- Peel Crates earned and not opened yet (ShopService)
}
type Session = {
	profile: Profile,
	token: string, -- unique per load and stored in the lock: a stale session of the same server can't write
	loading: boolean,
	saveable: boolean,
	saving: boolean,
	releasing: boolean, -- final save started: gameplay changes (Get) and non-final saves stop
	released: boolean, -- final save confirmed or ownership lost: every later Save is a no-op
}
type Entry = { userId: number, name: string, ms: number }
type Board = { entries: { Entry }, limit: number, expires: number }

local PROFILE_STORE = "Profiles_v1"
local LOCK_TTL = 300 -- a lock older than this is from a crashed server and may be taken
local LOCK_RETRIES = 6
local MAX_SPLITS = 20
local LEAVE_WAIT = 60 -- s a same-server rejoin waits for the previous session's final save before kicking
local RELEASE_RETRY = 10 -- s between retries of a failed final save (1 s while the server shuts down)
local SHUTDOWN_BUDGET = 25 -- s BindToClose spends draining final saves (Roblox allows 30)

local sessions: { [Player]: Session } = {}
local leaving: { [number]: number } = {} -- userId -> departures whose final save is still pending (rejoin waits)
local backoff = 1 -- retry delay base in s (_selfTest sets 0)
local profileStore: () -> any = function() -- _selfTest swaps in a fake
	return DataStoreService:GetDataStore(PROFILE_STORE)
end
local boards: { [string]: Board } = {}
local names: { [number]: string } = {}
local warned = false
local closing = false
local DataService = {}
-- Opt into isolated local profiles for Studio sessions without API access.
local localStudio = RunService:IsStudio() and script:GetAttribute("LocalStudioData") == true

local function jobId(): string
	return if game.JobId ~= "" then game.JobId else "studio"
end

local function retry(label: string, operation: () -> any): (boolean, any)
	local lastError
	for attempt = 1, 3 do
		local ok, value = pcall(operation)
		if ok then
			return true, value
		end
		lastError = value
		if attempt < 3 then
			task.wait(backoff * 2 ^ (attempt - 1))
		end
	end
	if not RunService:IsStudio() or not warned then
		warn(`[DataService] {label} failed after 3 attempts: {lastError}`)
		warned = true
	end
	return false, nil
end

local function fillDefaults(result: any, defaults: any)
	for key, value in pairs(defaults) do
		if result[key] == nil then
			result[key] = value
		elseif type(value) == "table" then
			fillDefaults(result[key], value)
		end
	end
end

-- Receipts are never trimmed: a granted id must stay known forever, or a late re-sent receipt grants twice.
local function recordReceipt(profile: Profile, purchaseId: string)
	profile.receipts[purchaseId] = true
	table.insert(profile.receiptOrder, purchaseId)
end

-- Pure: did a stored profile (an uncached read after an ambiguous write) keep this purchase?
local function receiptSaved(raw: any, purchaseId: string): boolean
	return type(raw) == "table" and type(raw.receipts) == "table" and raw.receipts[purchaseId] == true
end

local function profileWithDefaults(raw: any): Profile
	assert(raw == nil or type(raw) == "table", "Invalid stored profile")
	local result = raw or {}
	assert(result.v == nil or result.v == 1 or result.v == 2, "Unsupported profile version")
	if result.v == 1 then
		result.bananasEarned = result.bananas or 0
	end
	local defaults: Profile = {
		v = 2,
		xp = 0,
		level = 1,
		bananas = 0,
		bananasEarned = 0,
		pbs = {},
		pbSplits = {},
		finishes = { day = 0, counts = {} },
		boardBan = false,
		streakDays = 0,
		lastLoginDay = 0,
		medals = {},
		pets = {},
		equippedPets = {},
		index = {},
		skins = {},
		equippedSkin = "",
		poses = {},
		pose = "hold",
		finders = 1,
		trails = {},
		equippedTrail = "",
		hats = {},
		quests = { day = 0, list = {} },
		weekly = { week = 0, list = {} },
		calendar = { streakIndex = 0, lastClaimDay = 0 },
		pass = { season = 1, xp = 0, premium = false, claimedFree = {}, claimedPremium = {} },
		receipts = {},
		receiptOrder = {},
		gamepasses = {},
		settings = {},
		hints = {},
		badges = {},
		stats = {},
		golden = {},
		charms = {},
		equippedCharm = "",
		crates = 0,
	}
	fillDefaults(result, defaults)
	result.v = 2
	result.gamepasses = {}
	return result
end

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, child in pairs(value) do
		copy[key] = deepCopy(child)
	end
	return copy
end

local function saveSnapshot(profile: Profile): Profile
	local snapshot: Profile = deepCopy(profile)
	snapshot.gamepasses = {}
	return snapshot
end

-- Pure load transform: nil = another live server holds the lock (abort the write and retry later).
-- The same server may take its own lock over (rejoin); the new token then locks the old session out.
local function transformLoad(raw: any, job: string, token: string, now: number): Profile?
	local data = profileWithDefaults(raw)
	local lock = data.lock
	if type(lock) == "table" and lock.job ~= job and now - (tonumber(lock.t) or 0) < LOCK_TTL then
		return nil
	end
	data.lock = { job = job, t = now, token = token }
	return data
end

-- Pure save transform: nil = the stored lock is not this session's (stolen / released / a newer load on this
-- server); never overwrite it.
local function transformSave(raw: any, snapshot: Profile, job: string, token: string, release: boolean, now: number): Profile?
	local lock = if type(raw) == "table" then raw.lock else nil
	if type(lock) ~= "table" or lock.job ~= job or lock.token ~= token then
		return nil
	end
	snapshot.lock = if release then nil else { job = job, t = now, token = token }
	return snapshot
end

local function applyDay(profile: Profile, day: number)
	if profile.lastLoginDay == day - 1 then
		profile.streakDays += 1
	elseif profile.lastLoginDay ~= day then
		profile.streakDays = 1
	end
	profile.lastLoginDay = day
end

local function grantXP(profile: Profile, amount: number): (boolean, number)
	local initial = profile.level
	profile.xp += amount
	local cost = 100 + (profile.level - 1) * 50
	while profile.xp >= cost do
		profile.xp -= cost
		profile.level += 1
		cost += 50
	end
	return profile.level > initial, profile.level
end

-- Pure: insert/replace a user's time in a sorted board, keeping at most `limit` rows.
local function patchBoard(entries: { Entry }, entry: Entry, limit: number): { Entry }
	local out: { Entry } = {}
	for _, e in entries do
		if e.userId ~= entry.userId then
			table.insert(out, e)
		end
	end
	table.insert(out, entry)
	table.sort(out, function(a, b)
		return a.ms < b.ms
	end)
	while #out > limit do
		table.remove(out)
	end
	return out
end

function DataService.MapKey(mapId: string): string
	return `{mapId}_v{Config.MapVersion[mapId] or 1}`
end

-- Returns nil only when the player was kicked (live load failure) or left while loading.
function DataService.Load(player: Player): Profile?
	local existing = sessions[player]
	if existing then
		while existing.loading do
			task.wait()
		end
		return if sessions[player] == existing then existing.profile else nil
	end
	local session: Session = {
		profile = profileWithDefaults(nil),
		token = HttpService:GenerateGUID(false),
		loading = true,
		saveable = false,
		saving = false,
		releasing = false,
		released = false,
	}
	sessions[player] = session
	-- Same-server rejoin: every earlier departure's final save must land first. Give up if this player left too
	-- (their own departure waits on this load) or the old save can't land in time.
	local giveUp = os.clock() + LEAVE_WAIT
	while (leaving[player.UserId] or 0) > 0 do
		if player.Parent ~= Players or os.clock() > giveUp then
			sessions[player] = nil
			session.loading = false
			if player.Parent == Players then
				player:Kick("Your last save is still being written. Please rejoin in a minute!")
			end
			return nil
		end
		task.wait()
	end
	local day = math.floor(os.time() / 86400)
	local studio = RunService:IsStudio()
	local loaded: Profile? = nil
	local failed = false
	for attempt = 1, if localStudio then 0 else LOCK_RETRIES do
		local locked = false
		local ok, profile = retry("load " .. player.UserId, function()
			return profileStore():UpdateAsync("u_" .. player.UserId, function(raw, info)
				local data = transformLoad(raw, jobId(), session.token, os.time())
				locked = data == nil
				if not data then
					return nil :: Profile?
				end
				applyDay(data, day)
				local metadata: { [string]: any } = if info then info:GetMetadata() else {}
				return data, if info then info:GetUserIds() else { player.UserId }, metadata
			end)
		end)
		if ok and profile and not locked then
			loaded = profile
			break
		elseif not ok then
			failed = true
			break
		end
		if attempt < LOCK_RETRIES and player.Parent == Players then
			task.wait(if studio then 1 else 5)
		end
	end
	if loaded then
		session.profile = loaded
		session.saveable = true
	elseif studio then
		-- Studio without API access (or locked by a live server): play on a local profile that never saves.
		applyDay(session.profile, day)
	else
		sessions[player] = nil
		session.loading = false
		if player.Parent == Players then
			player:Kick(
				if failed
					then "Couldn't load your save (Roblox data servers are busy). Please rejoin in a minute!"
					else "Your save is still in use by another server. Please rejoin in a minute!"
			)
		end
		return nil
	end
	session.loading = false
	return session.profile
end

function DataService.Get(player: Player): Profile?
	local session = sessions[player]
	return if session and not session.loading and not session.releasing then session.profile else nil
end

function DataService.AddXP(player: Player, amount: number): (boolean, number)
	local profile = DataService.Get(player)
	if not profile then
		return false, 1
	end
	if not (amount > 0 and amount < math.huge) then
		return false, profile.level
	end
	return grantXP(profile, amount)
end

local function positiveInteger(n: number): boolean
	return type(n) == "number" and n > 0 and n < math.huge and n % 1 == 0
end

function DataService.AddBananas(player: Player, n: number)
	local profile = DataService.Get(player)
	if profile and positiveInteger(n) then
		profile.bananas += n
		profile.bananasEarned += n
	end
end

function DataService.SpendBananas(player: Player, n: number): boolean
	local profile = DataService.Get(player)
	if not profile or not positiveInteger(n) or profile.bananas < n then
		return false
	end
	profile.bananas -= n
	return true
end

function DataService.HasFinished(profile: Profile, mapId: string): boolean
	return profile.pbs[DataService.MapKey(mapId)] ~= nil
end

function DataService.GetPB(player: Player, mapId: string): number?
	local profile = DataService.Get(player)
	return profile and profile.pbs[DataService.MapKey(mapId)]
end

function DataService.GetSplits(player: Player, mapId: string): { number }?
	local profile = DataService.Get(player)
	return profile and profile.pbSplits[DataService.MapKey(mapId)]
end

-- Counts a valid finish on mapId today and returns today's count (including this one).
function DataService.CountFinish(player: Player, mapId: string): number
	local profile = DataService.Get(player)
	if not profile then
		return math.huge
	end
	local day = math.floor(os.time() / 86400)
	if profile.finishes.day ~= day then
		profile.finishes = { day = day, counts = {} }
	end
	local n = (profile.finishes.counts[mapId] or 0) + 1
	profile.finishes.counts[mapId] = n
	return n
end

function DataService.SubmitTime(player: Player, mapId: string, ms: number, splits: { number }?): boolean
	local profile = DataService.Get(player)
	if not profile or not (ms > 0 and ms < math.huge and ms % 1 == 0) then
		return false
	end
	local key = DataService.MapKey(mapId)
	local best = profile.pbs[key]
	if best and best <= ms then
		return false
	end
	profile.pbs[key] = ms
	if splits then
		profile.pbSplits[key] = { table.unpack(splits, 1, math.min(#splits, MAX_SPLITS)) }
	end
	if profile.boardBan then
		return true
	end
	-- Patch the cached board now; a re-read could land before the write below does (P1-4).
	local board = boards[key]
	if board then
		board.entries = patchBoard(board.entries, { userId = player.UserId, name = player.Name, ms = ms }, board.limit)
	end
	if RunService:IsStudio() then
		return true -- Studio play-tests and probes keep the PB and rewards but never write the live PB_ boards
	end
	-- shortcut: board write is fire-and-forget; if all retries fail the PB is saved but missing from the board until beaten.
	task.spawn(retry, "write PB_" .. key, function()
		local store = DataStoreService:GetOrderedDataStore("PB_" .. key)
		return store:UpdateAsync(tostring(player.UserId), function(previous)
			return if previous == nil or ms < previous then ms else nil
		end)
	end)
	return true
end

-- Moderation: delete a user's time from a map's current board (and their in-memory PB if they are online).
function DataService.RemoveTime(userId: number, mapId: string): boolean
	local key = DataService.MapKey(mapId)
	local board = boards[key]
	if board then
		local kept: { Entry } = {}
		for _, e in board.entries do
			if e.userId ~= userId then
				table.insert(kept, e)
			end
		end
		board.entries = kept
	end
	for player, session in sessions do
		if player.UserId == userId then
			session.profile.pbs[key] = nil
			session.profile.pbSplits[key] = nil
		end
	end
	local ok = retry("remove PB_" .. key .. " " .. userId, function()
		return DataStoreService:GetOrderedDataStore("PB_" .. key):RemoveAsync(tostring(userId))
	end)
	return ok
end

-- Moderation: banned users keep PBs and medals but never post to boards. Online players only.
-- shortcut: offline bans need a locked profile write; add when moderation volume needs it.
function DataService.SetBoardBan(userId: number, banned: boolean): boolean
	for player, session in sessions do
		if player.UserId == userId and not session.loading then
			session.profile.boardBan = banned
			return true
		end
	end
	return false
end

local function resolveName(userId: number): string
	if names[userId] then
		return names[userId]
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	if ok then
		names[userId] = name
	end
	return if ok then name else tostring(userId)
end

function DataService.GetTop(mapId: string, n: number): { Entry }
	if not (n >= 1) then
		return {}
	end
	n = math.min(100, math.floor(n))
	local key = DataService.MapKey(mapId)
	local board = boards[key]
	if not board or board.expires <= os.clock() or board.limit < n then
		local ok, page = false, nil :: any
		if not localStudio then
			ok, page = retry("read PB_" .. key, function()
				local store = DataStoreService:GetOrderedDataStore("PB_" .. key)
				return store:GetSortedAsync(true, n):GetCurrentPage()
			end)
		end
		local entries: { Entry } = {}
		if ok then
			for _, row in ipairs(page) do
				local id = tonumber(row.key)
				if id then
					table.insert(entries, { userId = id, name = resolveName(id), ms = row.value })
				end
			end
		elseif board then
			return { table.unpack(board.entries, 1, math.min(n, #board.entries)) }
		else
			-- Keep the leaderboard usable with Studio API access disabled.
			for player, session in pairs(sessions) do
				local ms = session.profile.pbs[key]
				if ms and not session.profile.boardBan then
					table.insert(entries, { userId = player.UserId, name = player.Name, ms = ms })
				end
			end
			table.sort(entries, function(a, b)
				return a.ms < b.ms
			end)
		end
		local fresh: Board = { entries = entries, expires = os.clock() + 60, limit = n }
		boards[key] = fresh
		board = fresh
	end
	return { table.unpack(board.entries, 1, math.min(n, #board.entries)) }
end

-- One locked write of `snapshot` (caller holds session.saving). Returns (written, stolen); a stolen lock ends
-- the session's write access for good.
local function writeSnapshot(player: Player, session: Session, snapshot: Profile, final: boolean): (boolean, boolean)
	local stolen = false
	local ok = retry("save " .. player.UserId, function()
		return profileStore():UpdateAsync("u_" .. player.UserId, function(raw, info)
			local data = transformSave(raw, snapshot, jobId(), session.token, final, os.time())
			stolen = data == nil
			if not data then
				return nil :: Profile?
			end
			if not info then
				return data, { player.UserId }
			end
			return data, info:GetUserIds(), info:GetMetadata()
		end)
	end)
	if stolen then
		session.saveable = false
		session.released = true -- a stolen session must never report a later Save as successful
		warn(`[DataService] save lock for {player.UserId} is held by another session; saves stopped`)
		if not final and player.Parent == Players then
			player:Kick("Your save was opened on another server. Please rejoin!")
		end
	end
	return ok and not stolen, stolen
end

-- release = final save: clears the lock. Gameplay changes stop when it starts (releasing); the session counts as
-- released only once the write is confirmed or the lock is lost, so a failed final save can be retried.
-- Returns true only when this snapshot reached the DataStore under our lock. Exception: a Studio session without
-- API access (saveable = false, never saves) returns true. A stolen lock, a released session or failed retries
-- return false.
function DataService.Save(player: Player, release: boolean?): boolean
	local session = sessions[player]
	if not session then
		return false
	end
	while session.loading or session.saving do
		task.wait()
	end
	local final = release == true
	if session.released or sessions[player] ~= session or (session.releasing and not final) then
		return false
	end
	if not session.saveable then
		return RunService:IsStudio() -- only the Studio local profile is unsaveable without being released
	end
	session.saving = true
	session.releasing = session.releasing or final
	local ok = writeSnapshot(player, session, saveSnapshot(session.profile), final)
	session.released = session.released or (final and ok)
	session.saving = false
	return ok
end

-- Saves a Robux purchase before it can be used: `apply` runs on a save copy that is written together with
-- `purchaseId` under the session's save lock, and on the live profile only once that write is confirmed. After an
-- ambiguous write error an uncached read decides, still under the lock, so no other snapshot lands in between.
-- Returns true when the purchase is saved (now or earlier). A Studio local profile (never saved) applies at once.
function DataService.SavePurchase(player: Player, purchaseId: string, apply: (Profile) -> ()): boolean
	local session = sessions[player]
	if not session or type(purchaseId) ~= "string" or purchaseId == "" then
		return false
	end
	while session.loading or session.saving do
		task.wait()
	end
	if session.released or session.releasing or sessions[player] ~= session then
		return false
	end
	local live = session.profile
	if live.receipts[purchaseId] then
		return true -- already saved: never apply twice
	end
	local function commit(profile: Profile)
		apply(profile)
		recordReceipt(profile, purchaseId)
	end
	if not session.saveable then
		if not RunService:IsStudio() then
			return false
		end
		commit(live)
		return true
	end
	local snapshot = saveSnapshot(live)
	commit(snapshot) -- a broken `apply` throws here, before the save lock is taken
	session.saving = true
	local ok, stolen = writeSnapshot(player, session, snapshot, false)
	if not ok and not stolen then
		local read, raw = retry("verify " .. player.UserId, function()
			local options = Instance.new("DataStoreGetOptions")
			options.UseCache = false
			return profileStore():GetAsync("u_" .. player.UserId, options)
		end)
		ok = read and receiptSaved(raw, purchaseId)
	end
	if ok then
		local applied, err = pcall(function()
			commit(live)
			return true
		end)
		if not applied then
			warn("[DataService] purchase saved but not applied in memory; it will be re-sent", err)
			ok = false
		end
	end
	session.saving = false
	return ok
end

-- Final save. A failed one keeps the session in memory and retries until it lands or the lock is lost; while
-- the server shuts down BindToClose waits for it.
local function release(player: Player)
	local session = sessions[player]
	while session and not DataService.Save(player, true) and sessions[player] == session and not session.released do
		task.wait(if closing then 1 else RELEASE_RETRY)
	end
end

Players.PlayerRemoving:Connect(function(player)
	local userId = player.UserId
	leaving[userId] = (leaving[userId] or 0) + 1
	local session = sessions[player]
	release(player)
	if sessions[player] == session then
		sessions[player] = nil
	end
	local left = (leaving[userId] or 1) - 1
	if left > 0 then
		leaving[userId] = left
	else
		leaving[userId] = nil
	end
end)

task.spawn(function()
	while not closing do
		task.wait(120)
		if closing then
			break
		end
		for player in pairs(sessions) do
			task.spawn(DataService.Save, player)
		end
	end
end)

game:BindToClose(function()
	closing = true
	local deadline = os.clock() + SHUTDOWN_BUDGET
	local pending = 0
	for player in pairs(sessions) do
		pending += 1
		task.spawn(function()
			release(player) -- no-op once released; runs beside a departure retry already in progress
			pending -= 1
		end)
	end
	-- Drain: in-game sessions and departures still retrying their final save.
	while (pending > 0 or next(leaving) ~= nil) and os.clock() < deadline do
		task.wait()
	end
end)

function DataService._selfTest()
	local legacy = profileWithDefaults({
		v = 1,
		xp = 27,
		level = 4,
		bananas = 91,
		pbs = { Course_1 = 30000 },
		streakDays = 3,
		lastLoginDay = 12,
	})
	assert(legacy.v == 2 and legacy.bananas == 91 and legacy.bananasEarned == 91, "v1 migration")
	assert(legacy.xp == 27 and legacy.level == 4 and legacy.pbs.Course_1 == 30000, "v1 fields kept")
	assert(legacy.streakDays == 3 and legacy.lastLoginDay == 12 and legacy.finders == 1, "v1 defaults")
	assert(next(legacy.charms) == nil and legacy.equippedCharm == "" and legacy.crates == 0, "stage 2 defaults")
	assert(legacy.boardBan == false and next(legacy.pbSplits) == nil and legacy.finishes.day == 0, "new defaults")
	legacy.bananas = 40
	legacy.pass.claimedFree["1"] = true
	legacy.gamepasses.vip = true
	local saved = saveSnapshot(legacy)
	assert(saved.pass.claimedFree["1"] and not saved.gamepasses.vip and legacy.gamepasses.vip, "snapshot is a copy")
	legacy.pass.claimedFree["1"] = nil
	assert(profileWithDefaults(saved).bananasEarned == 91 and saved.pass.claimedFree["1"], "snapshot round trip")
	for id = 1, 250 do
		recordReceipt(saved, tostring(id))
	end
	local kept = profileWithDefaults(saveSnapshot(saved))
	assert(#kept.receiptOrder == 250 and kept.receipts["1"] and kept.receipts["250"], "receipts are never trimmed")
	local p = profileWithDefaults(nil)
	assert(not grantXP(p, 99) and p.level == 1 and p.xp == 99, "xp below level")
	local leveled, level = grantXP(p, 1)
	assert(leveled and level == 2 and p.xp == 0, "xp level up")
	assert(grantXP(p, 357) and p.level == 4 and p.xp == 7, "xp multi level")
	for _, day in ipairs({ 10, 10, 11 }) do
		applyDay(p, day)
	end
	assert(p.streakDays == 2 and p.lastLoginDay == 11, "streak continues")
	applyDay(p, 13)
	assert(p.streakDays == 1 and p.lastLoginDay == 13, "streak resets")

	-- Session lock: load
	local now = 1000000
	local fresh = transformLoad(nil, "A", "t1", now)
	assert(fresh and fresh.lock and fresh.lock.job == "A" and fresh.lock.t == now, "fresh load takes lock")
	assert(fresh.lock.token == "t1", "load stores its session token")
	assert(transformLoad({ v = 2, lock = { job = "B", t = now - 10 } }, "A", "t1", now) == nil, "live foreign lock blocks")
	local stale = transformLoad({ v = 2, lock = { job = "B", t = now - LOCK_TTL - 1 } }, "A", "t1", now)
	assert(stale and stale.lock and stale.lock.job == "A", "stale lock is taken")
	local own = transformLoad({ v = 2, xp = 5, lock = { job = "A", t = now - 10, token = "t0" } }, "A", "t1", now)
	assert(own and own.xp == 5 and own.lock and own.lock.t == now and own.lock.token == "t1", "same-server rejoin reloads")
	-- Session lock: save
	local snap = saveSnapshot(profileWithDefaults({ v = 2, xp = 9 }))
	local mine = { job = "A", t = 1, token = "t1" }
	local auto = transformSave({ lock = mine }, snap, "A", "t1", false, now)
	assert(auto and auto.xp == 9 and auto.lock and auto.lock.t == now and auto.lock.token == "t1", "autosave refreshes lock")
	local final = transformSave({ lock = mine }, saveSnapshot(snap), "A", "t1", true, now)
	assert(final and final.lock == nil, "final save releases lock")
	assert(transformSave({ lock = { job = "B", t = now, token = "t1" } }, saveSnapshot(snap), "A", "t1", false, now) == nil, "stolen lock")
	-- Stale session on the SAME server (JobId matches): a newer load's token locks it out.
	assert(transformSave({ lock = { job = "A", t = now, token = "t2" } }, saveSnapshot(snap), "A", "t1", false, now) == nil, "stale token")
	assert(transformSave({ lock = { job = "A", t = now } }, saveSnapshot(snap), "A", "t1", true, now) == nil, "old tokenless lock")
	assert(transformSave({ v = 2 }, saveSnapshot(snap), "A", "t1", true, now) == nil, "missing lock")
	assert(transformSave(nil, saveSnapshot(snap), "A", "t1", false, now) == nil, "missing profile")
	-- Released lock lets the next server in immediately.
	assert(transformLoad(final, "B", "t9", now + 1) ~= nil, "released profile loads elsewhere")

	-- SavePurchase end to end against a fake store: failed write + retry, replay, ambiguous write, final save.
	local stored: { [string]: any } = {}
	local mode = "ok" -- "ok" | "fail" (nothing written) | "lost" (written, then the call errors)
	local key = "u_-42"
	local realStore, realBackoff, realWarned = profileStore, backoff, warned
	local fakeStore = { -- only the test key; any real player's key still reaches the real store
		UpdateAsync = function(_, k: string, fn: (any, any) -> any)
			if k ~= key then
				return realStore():UpdateAsync(k, fn)
			end
			if mode == "fail" then
				error("fake outage")
			end
			local value = fn(deepCopy(stored[key]), nil)
			if value ~= nil then
				stored[key] = deepCopy(value)
			end
			if mode == "lost" then
				error("fake timeout after commit")
			end
			return value
		end,
		GetAsync = function(_, k: string, options: any)
			if k ~= key then
				return realStore():GetAsync(k, options)
			end
			assert(options and options.UseCache == false, "verify read must skip the cache")
			return deepCopy(stored[key])
		end,
	}
	local buyer = ({ UserId = -42, Parent = nil } :: any) :: Player
	profileStore, backoff, warned = function()
		return fakeStore
	end, 0, true
	local test: Session = { profile = profileWithDefaults(nil), token = "tok", loading = false, saveable = true, saving = false, releasing = false, released = false }
	stored[key] = { v = 2, bananas = 0, lock = { job = jobId(), t = now, token = "tok" } }
	sessions[buyer] = test
	local applies = 0
	local function pay(p: Profile)
		applies += 1
		p.bananas += 300
	end
	local ok, err = pcall(function()
		mode = "fail"
		assert(not DataService.SavePurchase(buyer, "p1", pay), "failed write -> false")
		assert(test.profile.bananas == 0 and not test.profile.receipts.p1, "failed write leaves the live profile untouched")
		assert(stored[key].bananas == 0 and not test.saving, "failed write stored nothing and freed the lock")
		mode = "ok"
		assert(DataService.SavePurchase(buyer, "p1", pay), "retry -> true")
		assert(test.profile.bananas == 300 and test.profile.receipts.p1, "retry applies to the live profile")
		assert(stored[key].bananas == 300 and stored[key].receipts.p1, "retry stored purchase + receipt together")
		local before = applies
		assert(DataService.SavePurchase(buyer, "p1", pay) and applies == before, "replay: saved, never applied again")
		assert(test.profile.bananas == 300, "replay pays nothing")
		mode = "lost"
		assert(DataService.SavePurchase(buyer, "p2", pay), "ambiguous write that landed -> uncached read confirms")
		assert(test.profile.bananas == 600 and test.profile.receipts.p2, "confirmed purchase applied once")
		mode = "fail"
		assert(not DataService.Save(buyer, true) and test.releasing and not test.released, "failed final save is kept")
		assert(DataService.Get(buyer) == nil and not DataService.SavePurchase(buyer, "p3", pay), "releasing stops changes")
		assert(not DataService.Save(buyer), "releasing stops autosaves")
		mode = "ok"
		assert(DataService.Save(buyer, true) and test.released and stored[key].lock == nil, "final save retry lands")
		assert(stored[key].bananas == 600, "final save kept the purchases")
	end)
	sessions[buyer] = nil
	profileStore, backoff, warned = realStore, realBackoff, realWarned
	if not ok then
		error(err, 0)
	end

	-- Board patch (P1-4)
	local rows = {
		{ userId = 1, name = "a", ms = 100 },
		{ userId = 2, name = "b", ms = 200 },
		{ userId = 3, name = "c", ms = 300 },
	}
	local patched = patchBoard(rows, { userId = 3, name = "c", ms = 150 }, 3)
	assert(#patched == 3 and patched[2].userId == 3 and patched[3].userId == 2, "board patch reorders")
	local trimmed = patchBoard(rows, { userId = 9, name = "z", ms = 50 }, 3)
	assert(#trimmed == 3 and trimmed[1].userId == 9 and trimmed[3].userId == 2, "board patch trims")
	assert(DataService.MapKey("Course_3") == `Course_3_v{Config.MapVersion.Course_3 or 1}`, "map key")
	assert(DataService.MapKey("Nope") == "Nope_v1", "map key default")
end

return DataService
