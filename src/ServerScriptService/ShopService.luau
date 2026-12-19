--!strict
-- Shop + monetization (Ship Builder B). The ONLY MarketplaceService.ProcessReceipt in the game lives here.
-- Sells banana income (passes, pets) and cosmetics (trails) only: never speed, jump, timers, rides, tag or boards. A skin may bring a charm
-- (Shared/Charms): that is the one thing that changes how you play, and it is off wherever a time counts.
-- Peel Crates (Config.Crates) run on the same pipeline as the eggs. What is in one is decided here before anybody sees a reel.
local AnalyticsService = game:GetService("AnalyticsService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Charms = require(ReplicatedStorage.Shared.Charms)
local Config = require(ReplicatedStorage.Shared.Config)
local Poses = require(ReplicatedStorage.Shared.Poses)
local Skins = require(ReplicatedStorage.Shared.Skins)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
type Profile = DataService.Profile
type Flags = { [string]: boolean }

type Rarity = { rarity: string, pct: number }
type Pass = {
	key: string,
	id: number,
	name: string,
	desc: string,
	robux: number,
	multiplier: number?,
	extraSlots: number?,
}
type Product = { key: string, id: number, name: string, desc: string, robux: number, bananas: number, finders: number?, hearts: boolean? }
type Trail = { id: string, name: string, color: Color3, cost: number, pass: string? }
type PetKind = { name: string, rarity: string, bonus: number }
type PetsConfig = { MaxBonus: number, Kinds: { [string]: PetKind } }
type Egg = {
	id: string,
	name: string,
	line: string?,
	currency: string,
	cost: number,
	productId: number?,
	odds: { Rarity },
	pool: { string },
	fallbackBananas: number?,
}
type Direct = { id: string, kind: string, cost: number }
type ShopConfig = {
	PetsEnabled: boolean,
	PetEquipLimit: number,
	MaxPets: number,
	Rarities: { Rarity },
	Passes: { Pass },
	Products: { Product },
	Trails: { Trail },
	Eggs: { Egg },
	PetDirect: { Direct },
}
-- What a developer product id grants: a banana bundle, a Robux egg, a Robux crate, hearts.
type Item = { bananas: number?, egg: Egg?, crate: Egg?, finders: number?, hearts: boolean? }
type Thing = { type: string, name: string, rarity: string } -- what a pool can hold: "pet" | "trail" | "pose" | "skin"
type Unboxed = { crate: Egg, id: string, rarity: string, refund: number } -- refund > 0: they had it already
type CratesConfig = { List: { Egg }, Free: string, TrailRarity: { [string]: string }, Refund: { [string]: number }, Shout: { [string]: boolean }, ReelTime: number }
type Decision = Enum.ProductPurchaseDecision
type Policy = "eligible" | "restricted" -- PolicyService answer; no entry = still pending
type Apply = (profile: Profile) -> ()
type ReceiptDeps = {
	getPlayer: (userId: number) -> Player?,
	getProfile: (player: Player) -> Profile?,
	policy: (player: Player) -> Policy?,
	-- The grant decided up front (hatch roll, pet uid): a change to apply to a profile + its live effects.
	prepare: (player: Player, profile: Profile, item: Item) -> (Apply, () -> ()),
	commit: (player: Player, purchaseId: string, apply: Apply) -> boolean, -- DataService.SavePurchase
}

-- Config.Shop / Config.Pets come from docs/ship/config-append-B.luau (cast: builders don't edit Config.luau).
local Shop: ShopConfig = (Config :: any).Shop
local Pets: PetsConfig = (Config :: any).Pets
local Crates: CratesConfig = (Config :: any).Crates
assert(Shop and Pets, "Config.Shop / Config.Pets missing: append docs/ship/config-append-B.luau to Config.luau")

local ShopService = {}
-- (player, what RewardService shows): a crate was opened and what was in it is already theirs.
local openedEvent = Instance.new("BindableEvent")
ShopService.Opened = openedEvent.Event
local GRANTED = Enum.ProductPurchaseDecision.PurchaseGranted
local NOT_YET = Enum.ProductPurchaseDecision.NotProcessedYet
local PROFILE_WAIT = 30 -- s a receipt waits for the buyer's profile to finish loading before deferring

local passByKey: { [string]: Pass } = {}
local passById: { [number]: Pass } = {}
local productByKey: { [string]: Product } = {}
local trailById: { [string]: Trail } = {}
local eggById: { [string]: Egg } = {}
local crateById: { [string]: Egg } = {}
local things: { [string]: Thing } = {} -- everything an egg or a crate can hold, by its id (the ids never clash: self-test)
local directById: { [string]: Direct } = {}
local items: { [number]: Item } = {} -- developer product id -> grant
for _, pass in Shop.Passes do
	passByKey[pass.key] = pass
	if pass.id > 0 then
		passById[pass.id] = pass
	end
end
for _, product in Shop.Products do
	productByKey[product.key] = product
	if product.id > 0 then
		items[product.id] = { bananas = product.bananas, finders = product.finders, hearts = product.hearts }
	end
end
for _, trail in Shop.Trails do
	trailById[trail.id] = trail
end
for _, egg in Shop.Eggs do
	eggById[egg.id] = egg
	if egg.currency == "Robux" and (egg.productId or 0) > 0 then
		items[egg.productId :: number] = { egg = egg }
	end
end
for _, crate in Crates.List do
	crateById[crate.id] = crate
	if crate.currency == "Robux" and (crate.productId or 0) > 0 then
		items[crate.productId :: number] = { crate = crate }
	end
end
for _, direct in Shop.PetDirect do
	directById[direct.id] = direct
end
for kind, pet in Pets.Kinds do
	things[kind] = { type = "pet", name = pet.name, rarity = pet.rarity }
end
for id, rarity in Crates.TrailRarity do
	things[id] = { type = "trail", name = trailById[id].name, rarity = rarity }
end
for _, pose in Poses.List do
	things[pose.id] = { type = "pose", name = pose.name, rarity = pose.rarity }
end
for _, skin in Skins.List do
	if skin.crate then
		things[skin.id] = { type = "skin", name = skin.name, rarity = skin.rarity }
	end
end

local stateRemote: RemoteEvent? = nil
local hatchedRemote: RemoteEvent? = nil
local notifyRemote: RemoteEvent? = nil
local policyOf: { [Player]: Policy } = {} -- eggs are shown and sold only for "eligible" (pending = fail-closed)
local buckets: { [Player]: { [string]: { n: number, t: number } } } = {}
local inFlight: { [string]: boolean } = {} -- PurchaseIds being granted + saved right now
local rng = Random.new()

-- Pure helpers -----------------------------------------------------------------------------------------------

-- petBonus is the summed equipped bonus as a fraction (0.3 = +30%), capped at Config.Pets.MaxBonus.
local function multiplierOf(gamepasses: Flags, petBonus: number, petsEnabled: boolean): number
	local m = 1
	for _, pass in Shop.Passes do
		if pass.multiplier and gamepasses[pass.key] then
			m *= pass.multiplier
		end
	end
	return if petsEnabled then m * (1 + math.min(petBonus, Pets.MaxBonus)) else m
end

local function petBonus(profile: Profile): number
	local sum = 0
	for _, uid in profile.equippedPets do
		local pet = profile.pets[uid]
		local kind = pet and Pets.Kinds[pet.kind]
		sum += if kind then kind.bonus else 0
	end
	return sum
end

-- roll in [0, 100): walks the cumulative odds.
local function pickRarity(odds: { Rarity }, roll: number): string
	local acc = 0
	for _, r in odds do
		acc += r.pct
		if roll < acc then
			return r.rarity
		end
	end
	return odds[#odds].rarity
end

-- The egg's (or crate's) pool kinds of `rarity`.
local function kindsOf(egg: Egg, rarity: string): { string }
	local matches = {}
	for _, kind in egg.pool do
		local thing = things[kind]
		if thing and thing.rarity == rarity then
			table.insert(matches, kind)
		end
	end
	return matches
end

-- A random kind of `rarity` from the egg's pool (pick in [0, 1)): uniform within the rarity.
local function kindFor(egg: Egg, rarity: string, pick: number): string?
	local matches = kindsOf(egg, rarity)
	return matches[math.clamp(math.floor(pick * #matches) + 1, 1, #matches)]
end

-- Every pet the egg can hatch with its own chance: its rarity's % split evenly over that rarity's pets (as
-- kindFor picks). Roblox requires every outcome's odds before a paid random purchase.
local function oddsOf(egg: Egg): { { kind: string, name: string, rarity: string, pct: number, type: string } }
	local out = {}
	for _, r in egg.odds do
		local matches = kindsOf(egg, r.rarity)
		for _, kind in matches do
			local pct = math.round(r.pct / #matches * 1000) / 1000
			table.insert(out, { kind = kind, name = things[kind].name, rarity = r.rarity, pct = pct, type = things[kind].type })
		end
	end
	return out
end

local function hatch(egg: Egg): (string, string)
	local rarity = pickRarity(egg.odds, rng:NextNumber(0, 100))
	return kindFor(egg, rarity, rng:NextNumber()) :: string, rarity
end

local function petCount(profile: Profile): number
	local n = 0
	for _ in profile.pets do
		n += 1
	end
	return n
end

local function addPet(profile: Profile, kind: string, uid: string?)
	profile.pets[uid or HttpService:GenerateGUID(false)] = { kind = kind, rarity = Pets.Kinds[kind].rarity }
	profile.index[kind] = true
end

-- Does this profile have it already? (or nowhere to put it: then it pays the refund too)
local function holds(profile: Profile, id: string): boolean
	local thing = things[id]
	if thing.type == "trail" then
		return profile.trails[id] == true
	elseif thing.type == "skin" then
		return profile.skins[id] == true
	elseif thing.type == "pose" then
		local pass = Poses.ById[id].pass
		return profile.poses[id] == true or (pass ~= nil and profile.gamepasses[pass] == true)
	end
	if not Shop.PetsEnabled or petCount(profile) >= Shop.MaxPets then
		return true
	end
	for _, pet in profile.pets do
		if pet.kind == id then
			return true
		end
	end
	return false
end

-- One crate, decided now: what is in it, and the change that hands it over. Whether they have one already is asked when the change is
-- applied (a Robux crate is applied twice: to the copy that is saved, then to the live profile), so `out` ends up saying what really happened.
local function unbox(crate: Egg): (Apply, Unboxed)
	local id, rarity = hatch(crate)
	local uid = HttpService:GenerateGUID(false)
	local out: Unboxed = { crate = crate, id = id, rarity = rarity, refund = 0 }
	return function(p)
		p.stats.cratesOpened = (p.stats.cratesOpened or 0) + 1
		out.refund = if holds(p, id) then Crates.Refund[rarity] else 0
		if out.refund > 0 then
			p.bananas += out.refund -- not "earned": a crate must not climb the lifetime board
		elseif things[id].type == "pet" then
			addPet(p, id, uid)
		else
			local shelf = if things[id].type == "trail" then p.trails elseif things[id].type == "pose" then p.poses else p.skins
			shelf[id] = true
		end
	end, out
end

-- The receipt decision. Pure apart from `deps`, so _selfTest can drive it with fakes. Nothing reaches the live
-- profile before `commit` confirms the save, so a failed write + retry can never pay twice.
local function processReceipt(deps: ReceiptDeps, receipt: { [string]: any }): Decision
	local purchaseId = receipt.PurchaseId
	local player = deps.getPlayer(receipt.PlayerId)
	local profile = if player then deps.getProfile(player) else nil
	if type(purchaseId) ~= "string" or not player or not profile or inFlight[purchaseId] then
		return NOT_YET -- not here / not loaded / same receipt mid-save: Roblox retries (on rejoin at the latest)
	end
	if profile.receipts[purchaseId] then
		return GRANTED -- already granted and saved earlier: idempotent, no second grant
	end
	local item = items[receipt.ProductId]
	if not item then
		warn(`[ShopService] receipt for unknown product {receipt.ProductId}; check Config.Shop ids`)
		return NOT_YET
	end
	if (item.egg or item.crate) and not deps.policy(player) then
		return NOT_YET -- PolicyService hasn't answered: never guess between the egg (or crate) and the banana fallback
	end
	inFlight[purchaseId] = true
	local prepared, apply, after = pcall(deps.prepare, player, profile, item)
	local ok, saved = false, false
	if prepared then
		ok, saved = pcall(deps.commit, player, purchaseId, apply)
	else
		warn("[ShopService] grant failed", apply)
	end
	inFlight[purchaseId] = nil
	if not (ok and saved == true) then
		return NOT_YET
	end
	task.spawn(after) -- reveal / client refresh; the purchase is already saved
	return GRANTED
end

-- Live state -------------------------------------------------------------------------------------------------

local function owns(profile: Profile, passKey: string): boolean
	return profile.gamepasses[passKey] == true
end

local function isRestricted(player: Player): boolean
	return policyOf[player] ~= "eligible"
end

local function ownsTrail(profile: Profile, trail: Trail): boolean
	return if trail.pass then owns(profile, trail.pass) else profile.trails[trail.id] == true
end

local function equipLimit(profile: Profile): number
	local pass = passByKey.PetSlots
	return Shop.PetEquipLimit + (if pass and owns(profile, pass.key) then pass.extraSlots or 0 else 0)
end

local function allow(player: Player, key: string, maxPerSec: number): boolean
	local mine = buckets[player]
	if not mine then
		mine = {}
		buckets[player] = mine
	end
	local t = os.clock()
	local b = mine[key]
	if not b then
		b = { n = maxPerSec, t = t }
		mine[key] = b
	end
	b.n = math.min(maxPerSec, b.n + (t - b.t) * maxPerSec)
	b.t = t
	if b.n < 1 then
		return false
	end
	b.n -= 1
	return true
end

local function notify(player: Player, text: string)
	if notifyRemote then
		notifyRemote:FireClient(player, { text = text })
	end
end

local function pushState(player: Player)
	local profile = DataService.Get(player)
	if not stateRemote or not profile then
		return
	end
	local blocked = isRestricted(player)
	local equippedKinds = {}
	for _, uid in profile.equippedPets do
		local pet = profile.pets[uid]
		if pet and Shop.PetsEnabled then
			table.insert(equippedKinds, pet.kind)
		end
	end
	-- Replication for Builder D's followers: kind ids of the equipped pets (every push = join + every change).
	player:SetAttribute("EquippedPets", HttpService:JSONEncode(equippedKinds))
	local passes, products, trails, eggs, pets, direct, crates = {}, {}, {}, {}, {}, {}, {}
	for _, p in Shop.Passes do
		if p.id > 0 then
			table.insert(passes, { key = p.key, id = p.id, name = p.name, desc = p.desc, owned = owns(profile, p.key) }) -- the client asks Roblox for the price (UIStyle.price)
		end
	end
	for _, p in Shop.Products do
		if p.id > 0 and not p.hearts then -- hearts are offered when they are gone (AdOffer)
			table.insert(products, { key = p.key, id = p.id, name = p.name, desc = p.desc, bananas = p.bananas, finders = p.finders })
		end
	end
	for _, t in Shop.Trails do
		local pass = t.pass and passByKey[t.pass]
		if not t.pass or (pass and pass.id > 0) then
			local row = { id = t.id, name = t.name, color = t.color, cost = t.cost, owned = ownsTrail(profile, t), viaPass = t.pass }
			table.insert(trails, row)
		end
	end
	for _, c in Crates.List do -- a restricted player only sees the one they can earn
		if c.id == Crates.Free or (not blocked and (c.currency == "Bananas" or (c.productId or 0) > 0)) then
			table.insert(crates, { id = c.id, name = c.name, line = c.line, cost = c.cost, currency = c.currency, productId = c.productId, odds = oddsOf(c) })
		end
	end
	if Shop.PetsEnabled then
		if not blocked then
			for _, e in Shop.Eggs do
				if e.currency == "Bananas" or (e.productId or 0) > 0 then
					table.insert(eggs, { id = e.id, name = e.name, cost = e.cost, currency = e.currency, productId = e.productId, odds = oddsOf(e) })
				end
			end
		end
		for _, d in Shop.PetDirect do
			local pet = Pets.Kinds[d.kind]
			table.insert(direct, { id = d.id, kind = d.kind, name = pet.name, rarity = pet.rarity, cost = d.cost })
		end
		for uid, pet in profile.pets do
			local info = Pets.Kinds[pet.kind]
			local row = {
				uid = uid,
				kind = pet.kind,
				name = if info then info.name else pet.kind,
				rarity = pet.rarity,
				bonus = if info then info.bonus else 0,
			}
			table.insert(pets, row)
		end
	end
	stateRemote:FireClient(player, {
		passes = passes,
		products = products,
		trails = trails,
		equippedTrail = profile.equippedTrail,
		eggs = eggs,
		petsEnabled = Shop.PetsEnabled,
		paidRandomRestricted = blocked,
		pets = pets,
		equippedPets = profile.equippedPets,
		petDirect = direct, -- additive to the contract: fixed-price pets (the compliant alternative to eggs)
		petLimit = equipLimit(profile),
		petBonusCap = Pets.MaxBonus,
		crates = crates,
		freeCrates = profile.crates,
		freeCrate = Crates.Free,
	})
end

-- One trail called `name` on this character, or none (color = nil). The shop's, and the one Jet Peel leaves (RewardService).
function ShopService.Streak(player: Player, name: string, color: Color3?, top: number, bottom: number)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	for _, part in { name, name .. "A0", name .. "A1" } do
		local old = root:FindFirstChild(part)
		if old then
			old:Destroy()
		end
	end
	if not color then
		return
	end
	local a0 = Instance.new("Attachment")
	a0.Name = name .. "A0"
	a0.Position = Vector3.new(0, top, 0)
	a0.Parent = root
	local a1 = Instance.new("Attachment")
	a1.Name = name .. "A1"
	a1.Position = Vector3.new(0, bottom, 0)
	a1.Parent = root
	local fx = Instance.new("Trail")
	fx.Name = name
	fx.Attachment0 = a0
	fx.Attachment1 = a1
	fx.Color = ColorSequence.new(color)
	fx.Transparency = NumberSequence.new(0.25, 1)
	fx.WidthScale = NumberSequence.new(1, 0.2)
	fx.Lifetime = 0.35
	fx.LightEmission = 0.3
	fx.FaceCamera = true
	fx.Parent = root
end
local function applyTrail(player: Player)
	local profile = DataService.Get(player)
	local trail = profile and trailById[profile.equippedTrail]
	ShopService.Streak(player, "ShopTrail", if profile and trail and ownsTrail(profile, trail) then trail.color else nil, 0.9, -0.9)
end

local function applyPasses(player: Player, profile: Profile)
	player:SetAttribute("VIP", if owns(profile, "VIP") then true else nil) -- name tag flag; HUD/nametag reads it
	player:SetAttribute("PartySmash", if owns(profile, "PartySmash") then true else nil) -- FeatureLib/Smash: looks and noise only
	player:SetAttribute("RadioPass", if owns(profile, "Radio") then true else nil) -- Menu settings: pick the music
	applyTrail(player)
	pushState(player)
end

local function revealHatch(player: Player, kind: string, rarity: string, eggId: string)
	if hatchedRemote then
		hatchedRemote:FireClient(player, kind, rarity, eggId)
	end
	notify(player, `Hatched a {rarity} {Pets.Kinds[kind].name}!`)
end

-- A crate was opened and paid out: RewardService sends the reel. The refund and the shout wait until the reel has stopped: no spoilers.
local function reveal(player: Player, out: Unboxed, how: string)
	if not stateRemote then
		return -- self-test: nobody to show it to
	end
	local thing = things[out.id]
	openedEvent:Fire(player, { kind = "reel", name = out.crate.name, id = out.id, item = thing.name, type = thing.type, rarity = out.rarity, refund = out.refund, odds = oddsOf(out.crate) })
	local text = `{player.DisplayName} just got {thing.name} ({out.rarity}) out of a crate`
	task.delay(Crates.ReelTime + 0.6, function()
		EconomyService.Announce(player, out.refund, "refund")
		if notifyRemote and Crates.Shout[out.rarity] then
			notifyRemote:FireAllClients({ text = text, feed = true, color = Color3.fromHex(if out.rarity == "Mythic" then "FF86B2" else "FFD43F") })
		end
	end)
	local profile = DataService.Get(player)
	local step = if profile then ({ [1] = 2, [5] = 3 } :: { [number]: number })[profile.stats.cratesOpened] else nil -- step 1 is the first enemy popped (BunchService)
	local ok, err = pcall(function()
		local F = Enum.AnalyticsCustomFieldKeys
		AnalyticsService:LogCustomEvent(player, "CrateOpened", 1, { [F.CustomField01.Name] = "Crate - " .. out.crate.name, [F.CustomField02.Name] = "Rarity - " .. out.rarity, [F.CustomField03.Name] = "Paid - " .. how })
		if step then
			AnalyticsService:LogFunnelStepEvent(player, "Fighting", tostring(player.UserId), step, if step == 2 then "First crate opened" else "Five crates opened")
		end
	end)
	if not ok then
		warn("[ShopService] analytics:", err)
	end
end

-- Earned crates wait in the save until they are opened from the crate panel: a film over the fight would lose you the fight.
function ShopService.GiveCrates(player: Player, n: number)
	local profile = DataService.Get(player)
	if not profile or n < 1 then
		return
	end
	profile.crates += n
	notify(player, if n == 1 then "You earned a Peel Crate! Open it in the SHOP" else `You earned {n} Peel Crates! Open them in the SHOP`)
	pushState(player)
end

-- May this player not buy a crate? Then crate skins have a plain price instead (RewardService). Unknown counts as yes.
function ShopService.Restricted(player: Player): boolean
	return isRestricted(player)
end

-- Real receipt grant, decided up front so the save copy and the live profile get the same change: a Robux egg
-- hatches while pets are on for an eligible player with room; a confirmed restriction, a full inventory, pets off
-- and bundles pay bananas. Bought bananas never count toward bananasEarned (public leaderboard).
local function prepareItem(player: Player, profile: Profile, item: Item): (Apply, () -> ())
	local crate = item.crate
	if crate and policyOf[player] == "eligible" then
		local apply, out = unbox(crate)
		return apply, function()
			reveal(player, out, "Robux")
		end
	end
	local egg = item.egg
	if egg and Shop.PetsEnabled and policyOf[player] == "eligible" and petCount(profile) < Shop.MaxPets then
		local kind, rarity = hatch(egg)
		local uid = HttpService:GenerateGUID(false)
		return function(p)
			addPet(p, kind, uid)
		end, function()
			revealHatch(player, kind, rarity, egg.id)
		end
	end
	local random = egg or crate
	local amount = if random then random.fallbackBananas or 0 else item.bananas or 0
	return function(p)
		p.bananas += amount
		p.finders = (p.finders or 0) + (item.finders or 0)
	end, function()
		if item.hearts then
			player:SetAttribute("HeartRefill", workspace:GetServerTimeNow()) -- Health (client) fills up when this changes
		end
		EconomyService.Announce(player, math.max(amount, if item.finders then 1 else 0), "purchase") -- a Finder pays no bananas but the client must hear of it
	end
end

local function waitProfile(player: Player): Profile?
	local deadline = os.clock() + PROFILE_WAIT
	while not DataService.Get(player) and player.Parent == Players and os.clock() < deadline do
		task.wait(0.5)
	end
	return DataService.Get(player)
end

local liveDeps: ReceiptDeps = {
	getPlayer = function(userId)
		return Players:GetPlayerByUserId(userId)
	end,
	getProfile = waitProfile,
	policy = function(player) -- waits like getProfile: on join PolicyService answers after the profile loads
		local deadline = os.clock() + PROFILE_WAIT
		while not policyOf[player] and player.Parent == Players and os.clock() < deadline do
			task.wait(0.5)
		end
		return policyOf[player]
	end,
	prepare = prepareItem,
	commit = DataService.SavePurchase,
}

local function prompt(player: Player, productId: number)
	local ok, err = pcall(MarketplaceService.PromptProductPurchase, MarketplaceService, player, productId)
	if not ok then
		warn("[ShopService] prompt failed", err)
	end
end

local function buy(player: Player, profile: Profile, kind: string, id: string): string?
	if kind == "pass" then
		local pass = passByKey[id]
		if pass and pass.id > 0 and not owns(profile, pass.key) then
			local ok, err = pcall(MarketplaceService.PromptGamePassPurchase, MarketplaceService, player, pass.id)
			if not ok then
				warn("[ShopService] pass prompt failed", err)
			end
		end
	elseif kind == "product" then
		local product = productByKey[id]
		if product and product.id > 0 then
			prompt(player, product.id)
		end
	elseif kind == "trail" then
		local trail = trailById[id]
		if not trail or trail.pass or profile.trails[id] then
			return nil
		end
		if not EconomyService.Spend(player, trail.cost, "trail") then
			return "Not enough bananas"
		end
		profile.trails[id] = true
		profile.equippedTrail = id
		applyTrail(player)
		return `Got the {trail.name} trail!`
	elseif kind == "crate" then
		-- Same PolicyService gate as the eggs: bananas can be bought, so a banana crate is a paid random item too.
		local crate = crateById[id]
		if not crate or isRestricted(player) then
			return nil
		end
		if crate.currency == "Robux" then
			if (crate.productId or 0) > 0 then
				prompt(player, crate.productId :: number)
			end
			return nil
		end
		if not EconomyService.Spend(player, crate.cost, "crate") then
			return "Not enough bananas"
		end
		local apply, out = unbox(crate)
		apply(profile)
		reveal(player, out, "Bananas")
	elseif kind == "freeCrate" then -- earned by playing, so anybody may open it
		if profile.crates < 1 then
			return nil
		end
		profile.crates -= 1
		local apply, out = unbox(crateById[Crates.Free])
		apply(profile)
		reveal(player, out, "Free")
	elseif kind == "egg" or kind == "petDirect" then
		if not Shop.PetsEnabled then
			return nil
		end
		if petCount(profile) >= Shop.MaxPets then
			return "Pet storage is full"
		end
		local egg = eggById[id]
		if kind == "egg" then
			-- Server-side PolicyService gate: restricted (or unknown) players can't open any paid random item.
			if not egg or isRestricted(player) then
				return nil
			end
			if egg.currency == "Robux" then
				if (egg.productId or 0) > 0 then
					prompt(player, egg.productId :: number)
				end
				return nil
			end
			if not EconomyService.Spend(player, egg.cost, "egg") then
				return "Not enough bananas"
			end
			local pet, rarity = hatch(egg)
			addPet(profile, pet)
			revealHatch(player, pet, rarity, egg.id)
			return nil
		end
		local direct = directById[id]
		if not direct or not Pets.Kinds[direct.kind] then
			return nil
		end
		if not EconomyService.Spend(player, direct.cost, "pet") then
			return "Not enough bananas"
		end
		addPet(profile, direct.kind)
		return `Got {Pets.Kinds[direct.kind].name}!`
	end
	return nil
end

local function equip(player: Player, profile: Profile, kind: string, id: string, on: boolean?)
	if kind == "trail" then
		local trail = trailById[id]
		if on == false or id == "" then
			if profile.equippedTrail == id or id == "" then
				profile.equippedTrail = ""
			end
		elseif trail and ownsTrail(profile, trail) then
			profile.equippedTrail = id
		end
		applyTrail(player)
	elseif kind == "pet" and Shop.PetsEnabled and profile.pets[id] then
		local i = table.find(profile.equippedPets, id)
		local want = if on == nil then i == nil else on
		if want and not i and #profile.equippedPets < equipLimit(profile) then
			table.insert(profile.equippedPets, id)
		elseif not want and i then
			table.remove(profile.equippedPets, i)
		end
	end
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(char)
		char:WaitForChild("HumanoidRootPart", 5)
		applyTrail(player)
	end)
	local profile = DataService.Load(player) -- joins Main's load (Load is re-entrant), never starts a second one
	if not profile then
		return
	end
	for _, pass in Shop.Passes do
		if pass.id > 0 then
			local ok, owned = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.id)
			if ok and owned then
				profile.gamepasses[pass.key] = true
			end
		end
	end
	-- No answer after the retries = stays pending: eggs hidden + refused, Robux egg receipts wait for a rejoin.
	for attempt = 1, 3 do
		local ok, info = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
		if player.Parent ~= Players then
			return
		end
		if ok and type(info) == "table" and type(info.ArePaidRandomItemsRestricted) == "boolean" then
			policyOf[player] = if info.ArePaidRandomItemsRestricted then "restricted" else "eligible"
			break
		elseif attempt < 3 then
			task.wait(2)
		end
	end
	applyPasses(player, profile)
end

function ShopService.Init(remotes: Folder)
	assert(not stateRemote, "ShopService.Init called twice")
	local function remote(name: string): RemoteEvent
		local r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = remotes
		return r
	end
	stateRemote = remote("ShopState")
	hatchedRemote = remote("PetHatched") -- S->C (kindId, rarity, eggId) on every hatch, for Builder D's reveal
	local buyRemote = remote("ShopBuy")
	local equipRemote = remote("ShopEquip")
	local found = remotes:FindFirstChild("Notify")
	notifyRemote = if found and found:IsA("RemoteEvent") then found else nil

	-- The single ProcessReceipt dispatcher for every developer product in the game.
	MarketplaceService.ProcessReceipt = function(receipt)
		local decision = processReceipt(liveDeps, receipt)
		local player = Players:GetPlayerByUserId(receipt.PlayerId)
		if player then
			pushState(player)
		end
		return decision
	end

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		local pass = passById[passId]
		local profile = DataService.Get(player)
		if purchased and pass and profile then
			profile.gamepasses[pass.key] = true
			applyPasses(player, profile)
		end
	end)

	-- Reads cached state only (never yields): passes from profile.gamepasses, pets from the profile.
	EconomyService.SetMultiplierProvider(function(player)
		local profile = DataService.Get(player)
		return if profile then multiplierOf(profile.gamepasses, petBonus(profile), Shop.PetsEnabled) else 1
	end)

	buyRemote.OnServerEvent:Connect(function(player, kind, id)
		if typeof(kind) ~= "string" or typeof(id) ~= "string" or #id > 64 or not allow(player, "ShopBuy", 2) then
			return
		end
		local profile = DataService.Get(player)
		if not profile then
			return
		end
		local message = buy(player, profile, kind, id)
		if message then
			notify(player, message)
		end
		pushState(player)
	end)

	equipRemote.OnServerEvent:Connect(function(player, kind, id, on)
		if typeof(kind) ~= "string" or typeof(id) ~= "string" or #id > 64 then
			return
		end
		if (on ~= nil and typeof(on) ~= "boolean") or not allow(player, "ShopEquip", 4) then
			return
		end
		local profile = DataService.Get(player)
		if profile then
			equip(player, profile, kind, id, on)
			pushState(player)
		end
	end)

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, p in Players:GetPlayers() do
		task.spawn(onPlayerAdded, p)
	end
	Players.PlayerRemoving:Connect(function(p)
		policyOf[p] = nil
		buckets[p] = nil
	end)
end

function ShopService._selfTest()
	-- Odds: every table sums to 100 and every egg pool has at least one known pet per rarity.
	local function sum(odds: { Rarity }): number
		local total = 0
		for _, r in odds do
			total += r.pct
		end
		return total
	end
	assert(math.abs(sum(Shop.Rarities) - 100) < 1e-6, "rarity odds sum to 100")
	local everything: { Egg } = table.clone(Shop.Eggs)
	table.move(Crates.List, 1, #Crates.List, #everything + 1, everything)
	for _, egg in everything do
		assert(math.abs(sum(egg.odds) - 100) < 1e-6, egg.id .. " odds sum to 100")
		for _, r in egg.odds do
			assert(kindFor(egg, r.rarity, 0) and kindFor(egg, r.rarity, 0.999), egg.id .. " has a pet for " .. r.rarity)
		end
		for _, kind in egg.pool do
			assert(things[kind] and (crateById[egg.id] or Pets.Kinds[kind]), egg.id .. " pool kind " .. kind .. " exists")
		end
		assert(egg.currency == "Bananas" or egg.currency == "Robux", egg.id .. " currency")
		-- Shown odds: every pool pet once, named, with its own %, all summing to 100.
		local total, listed = 0, {}
		for _, o in oddsOf(egg) do
			assert(not listed[o.kind] and o.name ~= "" and o.pct > 0, `{egg.id} lists {o.kind} once with a name and %`)
			listed[o.kind] = true
			total += o.pct
		end
		for _, kind in egg.pool do
			assert(listed[kind], `{egg.id} shows odds for {kind}`)
		end
		assert(math.abs(total - 100) < (if crateById[egg.id] then 1e-6 else 0.01), `{egg.id} per-pet odds sum to 100 ({total})`)
	end
	-- Crates: ids are one namespace, a duplicate pays, and opening one for duplicates alone is never a way to earn.
	local n = 0
	for _, list in { Pets.Kinds, Crates.TrailRarity, Poses.ById } :: { { [string]: any } } do
		for _ in list do
			n += 1
		end
	end
	for _, skin in Skins.List do
		n += if skin.crate then 1 else 0
	end
	for _ in things do
		n -= 1
	end
	assert(n == 0, "two things in crates share an id")
	for _, crate in Crates.List do
		local back = 0
		for _, r in crate.odds do
			assert(Crates.Refund[r.rarity] > 0, "refund for " .. r.rarity)
			back += r.pct / 100 * Crates.Refund[r.rarity]
		end
		assert(back < (if crate.currency == "Bananas" then crate.cost else crate.fallbackBananas or 0), `{crate.id}: a full collection gets back {back}`)
	end
	assert(crateById[Crates.Free] and crateById[Crates.Free].currency == "Bananas", "the free crate exists")
	for _, d in Shop.PetDirect do
		assert(Pets.Kinds[d.kind] and d.cost > 0, d.id .. " direct pet")
	end
	local odds = Shop.Rarities
	assert(pickRarity(odds, 0) == odds[1].rarity, "roll 0 = first rarity")
	assert(pickRarity(odds, odds[1].pct) == odds[2].rarity, "boundary goes to the next rarity")
	assert(pickRarity(odds, 99.9999999) == odds[#odds].rarity, "top roll = last rarity")

	-- Multiplier relative to Config.
	local all: Flags, product = {}, 1
	for _, pass in Shop.Passes do
		if pass.multiplier then
			assert(pass.multiplier >= 1, pass.key .. " multiplier >= 1")
			all[pass.key] = true
			product *= pass.multiplier
		end
	end
	assert(multiplierOf({}, 0, true) == 1, "no passes = x1")
	assert(math.abs(multiplierOf(all, 0, true) - product) < 1e-9, "pass multipliers stack")
	local vip = passByKey.VIP.multiplier :: number
	assert(math.abs(multiplierOf({ VIP = true }, 0, false) - vip) < 1e-9, "VIP alone")
	local half = Pets.MaxBonus / 2
	assert(math.abs(multiplierOf({ VIP = true }, half, true) - vip * (1 + half)) < 1e-9, "pet bonus when pets on")
	assert(math.abs(multiplierOf({ VIP = true }, half, false) - vip) < 1e-9, "pet bonus ignored when pets off")
	-- Cap: the best possible loadout (every slot a top-bonus pet) can't exceed passes x (1 + MaxBonus).
	local best = 0
	for _, kind in Pets.Kinds do
		best = math.max(best, kind.bonus)
	end
	local slots = Shop.PetEquipLimit + (passByKey.PetSlots.extraSlots or 0)
	assert(math.abs(multiplierOf(all, best * slots, true) - product * (1 + Pets.MaxBonus)) < 1e-9, "pet bonus capped")
	local capped = ({ equippedPets = {}, pets = {} } :: any) :: Profile
	for i = 1, slots do
		capped.pets[tostring(i)] = { kind = next(Pets.Kinds) :: string, rarity = "" }
		table.insert(capped.equippedPets, tostring(i))
	end
	assert(math.abs(petBonus(capped) - slots * Pets.Kinds[next(Pets.Kinds) :: string].bonus) < 1e-9, "pet bonus sums")

	-- Nothing sold may carry a movement / timer / tag field; trails are never gold. What a skin does is a charm: it must be in the Charms
	-- table, and do nothing until the server says PerksOn (SpeedrunService._selfTest: never while a time counts).
	for _, skin in Skins.List do
		for key in skin :: any do
			assert(table.find({ "id", "name", "line", "rarity", "set", "look", "wear", "whole", "shine", "fx", "cost", "earn", "earnText", "pass", "crate" }, key), `{skin.id}: {key} is not a look. An effect goes in Shared/Charms`)
		end
		local charm = Charms.BySkin[skin.id]
		if charm then
			local gate = false
			local wearer = { GetAttribute = function(_, k: string): any
				return if k == "Charm" then charm.id elseif k == "PerksOn" then gate else nil
			end } :: any
			assert(not Charms.works(wearer, charm.id), charm.id .. " is gated")
			gate = true
			assert(Charms.works(wearer, charm.id), charm.id .. " works when the gate is open")
		end
	end
	local banned = { "speed", "jump", "walk", "gravity", "accel", "time", "power", "boost", "dash", "slide", "grapple", "ride", "tag", "glide" }
	local function clean(entry: { [string]: any }, label: string)
		for key in entry do
			local lower = string.lower(key)
			for _, word in banned do
				assert(not string.find(lower, word, 1, true), `{label} has movement-affecting field {key}`)
			end
		end
	end
	for _, list in { Shop.Passes, Shop.Products, Shop.Trails, everything, Shop.PetDirect, Shop.Rarities } :: { { any } } do
		for _, entry in list do
			clean(entry, entry.key or entry.id or entry.rarity)
		end
	end
	for kind, pet in Pets.Kinds do
		clean(pet :: any, kind)
	end
	for _, trail in Shop.Trails do
		local h, s = trail.color:ToHSV()
		assert(not (h > 0.09 and h < 0.18 and s > 0.45), trail.id .. " must not be gold / yellow")
	end

	-- Receipt decisions with the real prepareItem and a fake commit that applies only when the write "lands"
	-- (DataService._selfTest drives the real SavePurchase): not loaded, grant, replay, failed write + retry,
	-- in flight, policy pending / restricted / eligible.
	local fakePlayer = (newproxy() :: any) :: Player
	local profile = ({ receipts = {}, receiptOrder = {}, bananas = 0, bananasEarned = 0, pets = {}, index = {}, trails = {}, poses = {}, skins = {}, gamepasses = {}, stats = {} } :: any) :: Profile
	local loaded, saveOk, writes = false, true, 0
	local deps: ReceiptDeps = {
		getPlayer = function(userId)
			return if userId == 1 then fakePlayer else nil
		end,
		getProfile = function()
			return if loaded then profile else nil
		end,
		policy = function(player)
			return policyOf[player]
		end,
		prepare = prepareItem,
		commit = function(_, purchaseId, apply)
			if not saveOk then
				return false
			end
			writes += 1
			apply(profile)
			profile.receipts[purchaseId] = true
			return true
		end,
	}
	local testId, eggId, crateId, busy = -987654321, -987654322, -987654323, "t3"
	local testEgg = table.clone(Shop.Eggs[1])
	testEgg.fallbackBananas = 5
	items[testId] = { bananas = 7 }
	items[eggId] = { egg = testEgg }
	local testCrate = table.clone(Crates.List[1])
	testCrate.pool, testCrate.odds, testCrate.fallbackBananas = { "crate_npc" }, { { rarity = "Rare", pct = 100 } }, 5
	items[crateId] = { crate = testCrate }
	local function run(purchaseId: string, playerId: number?, productId: number?): Decision
		return processReceipt(deps, { PurchaseId = purchaseId, PlayerId = playerId or 1, ProductId = productId or testId })
	end
	local ok, err = pcall(function()
		assert(run("t1") == NOT_YET and writes == 0, "profile not loaded -> NotProcessedYet")
		loaded = true
		assert(run("t1", 2) == NOT_YET and writes == 0, "player not in server -> NotProcessedYet")
		assert(run("t1", 1, -1) == NOT_YET and writes == 0, "unknown product -> NotProcessedYet")
		assert(run("t1") == GRANTED and writes == 1 and profile.bananas == 7, "grant + save -> PurchaseGranted")
		assert(profile.bananasEarned == 0, "purchase bananas never raise bananasEarned")
		assert(run("t1") == GRANTED and writes == 1 and profile.bananas == 7, "replay -> Granted, no second grant")
		saveOk = false
		assert(run("t2") == NOT_YET and profile.bananas == 7, "failed write -> NotProcessedYet, nothing paid")
		assert(not profile.receipts.t2, "failed write records no receipt")
		saveOk = true
		assert(run("t2") == GRANTED and writes == 2 and profile.bananas == 14, "retry after a failed write pays once")
		inFlight[busy] = true
		assert(run("t3") == NOT_YET and writes == 2, "same receipt mid-save -> NotProcessedYet")
		inFlight[busy] = nil
		-- Robux egg while PolicyService is still pending: wait, never the banana fallback.
		assert(run("e1", 1, eggId) == NOT_YET and writes == 2 and profile.bananas == 14, "policy pending -> NotProcessedYet")
		policyOf[fakePlayer] = "restricted"
		assert(run("e1", 1, eggId) == GRANTED and profile.bananas == 19 and next(profile.pets) == nil, "restricted -> fallback")
		policyOf[fakePlayer] = "eligible"
		local hatches = Shop.PetsEnabled -- pets off pays the fallback instead
		assert(run("e2", 1, eggId) == GRANTED and (next(profile.pets) ~= nil) == hatches, "eligible -> pet")
		-- A Robux crate: a failed save pays nothing, the retry pays once, the replay nothing more, a second one is a duplicate.
		local had = profile.bananas
		saveOk = false
		assert(run("c1", 1, crateId) == NOT_YET and not profile.skins.crate_npc, "crate: failed write -> nothing")
		saveOk = true
		assert(run("c1", 1, crateId) == GRANTED and profile.skins.crate_npc and profile.stats.cratesOpened == 1, "crate: the retry hands it over")
		assert(run("c1", 1, crateId) == GRANTED and profile.stats.cratesOpened == 1 and profile.bananas == had, "crate: a replayed receipt pays nothing more")
		assert(run("c2", 1, crateId) == GRANTED and profile.bananas == had + Crates.Refund.Rare, "crate: a duplicate pays bananas")
		policyOf[fakePlayer] = nil
		assert(run("c3", 1, crateId) == NOT_YET, "crate: policy pending -> NotProcessedYet")
		policyOf[fakePlayer] = "restricted"
		assert(run("c3", 1, crateId) == GRANTED and profile.stats.cratesOpened == 2 and profile.bananas == had + Crates.Refund.Rare + 5, "crate: restricted -> bananas, nothing random")
		assert(buy(fakePlayer, profile, "crate", Crates.Free) == nil and profile.stats.cratesOpened == 2, "a restricted player cannot buy a crate")
		assert(buy(fakePlayer, profile, "crate", "nope") == nil, "unknown crate id")
		;(profile :: any).crates = 0
		assert(buy(fakePlayer, profile, "freeCrate", "") == nil and profile.stats.cratesOpened == 2, "no free crate, nothing to open")
		;(profile :: any).crates = 1
		buy(fakePlayer, profile, "freeCrate", "")
		assert(profile.crates == 0 and profile.stats.cratesOpened == 3, "an earned crate opens once, for anybody")
	end)
	items[testId] = nil
	items[eggId] = nil
	items[crateId] = nil
	inFlight[busy] = nil
	policyOf[fakePlayer] = nil
	if not ok then
		error(err, 0)
	end
end

return ShopService
