-- Ship Builder B (2026-12-11): shop / monetization / pets config. Producer: paste above `return Config` in Config.luau.
-- Prices from docs/ship/prices.md. Every id = 0 means "not created on Creator Hub yet": the item is hidden from
-- ShopState and never prompted. Paste the real ids from Creator Hub > Monetization (docs/ship/builder-B.md).
-- Robux prices here are DISPLAY only (the prompt charges the Creator Hub price): keep them in sync.
-- Nothing here may affect movement, timers, rides, tag or leaderboards (ShopService._selfTest asserts it).
-- Colors: never gold / saturated yellow (gold = bananas only).

-- Pets: original sky critters. Kind ids are save keys (profile.pets[uid].kind): never rename one.
-- bonus = extra banana income while equipped, as a fraction (0.05 = +5%); game-bible section 7 per rarity.
-- Builder D builds the 3D followers + hatch reveal from Kinds.
Config.Pets = {
	MaxBonus = 1.0, -- cap on the summed equipped-pet bonus (+100%), so 2x * VIP * pets tops out at 4.8x
	Kinds = {
		puffling = { name = "Puffling", rarity = "Common", bonus = 0.05 },
		pebble_pup = { name = "Pebble Pup", rarity = "Common", bonus = 0.05 },
		kitefin = { name = "Kitefin", rarity = "Rare", bonus = 0.10 },
		prism_frog = { name = "Prism Frog", rarity = "Rare", bonus = 0.10 },
		breezy_fox = { name = "Breezy Fox", rarity = "Epic", bonus = 0.20 },
		geode_bat = { name = "Geode Bat", rarity = "Epic", bonus = 0.20 },
		storm_owl = { name = "Storm Owl", rarity = "Legendary", bonus = 0.40 },
		crystal_stag = { name = "Crystal Stag", rarity = "Legendary", bonus = 0.40 },
		comet_cat = { name = "Comet Cat", rarity = "Mythic", bonus = 0.75 },
		aurora_drake = { name = "Aurora Drake", rarity = "Mythic", bonus = 0.75 },
	},
}

local shopOdds = { -- game-bible section 7; must sum to 100 (self-test)
	{ rarity = "Common", pct = 60 },
	{ rarity = "Rare", pct = 28 },
	{ rarity = "Epic", pct = 9 },
	{ rarity = "Legendary", pct = 2.7 },
	{ rarity = "Mythic", pct = 0.3 },
}
Config.Shop = {
	PetsEnabled = true, -- off = no eggs, no pets, no pet bonus
	PetEquipLimit = 3, -- +Passes.PetSlots.extraSlots with the pass (bible: 3, 5 with pass)
	MaxPets = 100, -- inventory cap; hatching / buying refuses when full
	Rarities = shopOdds,
	Passes = {
		{ key = "VIP", id = 0, name = "VIP", desc = "+20% bananas, VIP trail and VIP name tag", robux = 399, multiplier = 1.2 },
		{ key = "DoubleBananas", id = 0, name = "2x Bananas", desc = "Double every banana you earn", robux = 299, multiplier = 2 },
		{ key = "PetSlots", id = 0, name = "+2 Pet Slots", desc = "Equip 2 more pets", robux = 149, multiplier = 1, extraSlots = 2 },
	},
	Products = { -- banana bundles: source "purchase" (no multiplier) and never counted in bananasEarned
		{ key = "Bananas_S", id = 0, name = "Banana Bunch", desc = "300 bananas", robux = 25, bananas = 300 },
		{ key = "Bananas_M", id = 0, name = "Banana Crate", desc = "700 bananas", robux = 49, bananas = 700 },
		{ key = "Bananas_L", id = 0, name = "Banana Truck", desc = "1,650 bananas", robux = 99, bananas = 1650 },
		{ key = "Bananas_XL", id = 0, name = "Banana Haul", desc = "3,600 bananas", robux = 199, bananas = 3600 },
	},
	Trails = { -- pure cosmetic Trail on the character
		{ id = "trail_cloud", name = "Cloud Puff", color = Color3.fromRGB(255, 244, 224), cost = 125 },
		{ id = "trail_mint", name = "Mint Breeze", color = Color3.fromRGB(191, 232, 200), cost = 300 },
		{ id = "trail_cyan", name = "Sky Dash", color = Color3.fromRGB(91, 231, 255), cost = 550 },
		{ id = "trail_pink", name = "Portal Pink", color = Color3.fromRGB(255, 122, 200), cost = 900 },
		{ id = "trail_lavender", name = "Dream Lavender", color = Color3.fromRGB(201, 184, 232), cost = 1400 },
		{ id = "trail_vip", name = "VIP Aurora", color = Color3.fromRGB(170, 140, 255), cost = 0, pass = "VIP" },
	},
	-- Eggs are paid random items (bananas are buyable, so banana eggs count too): every egg is hidden and refused
	-- for players whose PolicyService says ArePaidRandomItemsRestricted, or when PolicyService fails (fail-closed).
	-- A hatch rolls a rarity from `odds`, then a random kind of that rarity from `pool` (>= 1 per rarity, self-test).
	Eggs = {
		{ id = "egg_sky", name = "Sky Egg", currency = "Bananas", cost = 250, odds = shopOdds,
			pool = { "puffling", "kitefin", "breezy_fox", "storm_owl", "comet_cat" } },
		{ id = "egg_crystal", name = "Crystal Egg", currency = "Bananas", cost = 1000, odds = shopOdds,
			pool = { "pebble_pup", "prism_frog", "geode_bat", "crystal_stag", "aurora_drake" } },
		{ id = "egg_galaxy", name = "Galaxy Egg", currency = "Robux", cost = 75, productId = 0, odds = shopOdds,
			pool = { "puffling", "pebble_pup", "kitefin", "prism_frog", "breezy_fox", "geode_bat", "storm_owl",
				"crystal_stag", "comet_cat", "aurora_drake" },
			fallbackBananas = 900 }, -- paid while restricted / full / pets off (client-side prompt only): bananas instead
	},
	PetDirect = { -- the compliant alternative to eggs: a fixed pet for a fixed banana price, no randomness
		{ id = "direct_puffling", kind = "puffling", cost = 250 },
		{ id = "direct_prism_frog", kind = "prism_frog", cost = 1000 },
		{ id = "direct_kitefin", kind = "kitefin", cost = 1000 },
	},
}
