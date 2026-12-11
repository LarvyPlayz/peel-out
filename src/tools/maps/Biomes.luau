-- Biome table for the six SETS (docs/art-revamp2/biomes.md is the bible; this is its machine-readable twin).
-- Tool-side data: load with loadstring(Http:GetAsync(".../tools/maps/Biomes.luau"))(). A colour is typed once, here.
-- A map picks a biome with attribute Biome = <key> and its lighting with LightingPreset = <preset> (WorldFX.PRESETS).
-- roles: how a collidable part of that ROLE is styled = { MaterialVariant name, base Material, colour }.
-- The gameplay colour code is the same in every biome and is NOT in the roles: use Biomes.Code for it.
local function hex(h: string): Color3
	return Color3.fromHex(h)
end
local M = Enum.Material

export type Style = { variant: string, base: Enum.Material, color: Color3 }
export type Biome = { name: string, set: number, preset: string, shadow: Color3, accent: Color3, water: Color3, roles: { [string]: Style } }

local function s(variant: string, base: Enum.Material, color: string): Style
	return { variant = variant, base = base, color = hex(color) }
end

local Biomes = {
	-- frozen in every biome: teal = use, coral = tell, gold = bananas only
	Code = { Use = hex("2FB8A6"), Tell = hex("F2785C"), Gold = hex("FFC83D"), Kick = hex("FFF4E0"), Cream = hex("FFF4E0") },
	Order = { "Peelhaven", "Vinewild", "Dunewake", "Stormkeep", "Frostpeel", "Flickerweave" },

	Peelhaven = {
		name = "Peelhaven", set = 1, preset = "LANTERN", shadow = hex("7668B8"), accent = hex("F58A6E"), water = hex("56CFC8"),
		roles = {
			Deck = s("L2_Planks", M.WoodPlanks, "C98A52"), Pier = s("L2_Bark", M.Wood, "A8683F"),
			Block = s("L2_Stucco", M.Plaster, "EBC4B0"), Wall = s("L2_Stucco", M.Plaster, "EBC4B0"),
			Roof = s("L2_Flagstone", M.Slate, "E0BC8C"), Ground = s("L2_Flagstone", M.Slate, "EBC4B0"),
			Rock = s("L2_Rock", M.Rock, "A47AA6"), Rim = s("L2_StoneFace", M.Slate, "EBC4B0"),
			Cloth = s("L2_Peel", M.Plaster, "FFF4E0"), Kick = s("L2_Peel", M.Plaster, "FFF4E0"),
		},
	},
	Vinewild = {
		name = "Vinewild", set = 2, preset = "JUNGLE", shadow = hex("3F6E7A"), accent = hex("FF7FA8"), water = hex("63D9C2"),
		roles = {
			Deck = s("L2_Planks", M.WoodPlanks, "8F6247"), Pier = s("L2_Bark", M.Wood, "8E5C4A"),
			Block = s("L2_StoneFace", M.Slate, "9DA88A"), Wall = s("L2_StoneFace", M.Slate, "9DA88A"),
			Roof = s("L2_Moss", M.Grass, "7DB85A"), Ground = s("L2_Leaf", M.Grass, "4FA45E"),
			Rock = s("L2_Rock", M.Rock, "7E8A86"), Rim = s("L2_StoneFace", M.Slate, "CFC9A8"),
			Cloth = s("L2_Leaf", M.Grass, "B7DB6A"), Kick = s("L2_Peel", M.Plaster, "FFF4E0"),
		},
	},
	Dunewake = {
		name = "Dunewake", set = 3, preset = "DESERT", shadow = hex("8A6FB0"), accent = hex("4B56A8"), water = hex("6FE0D0"),
		roles = {
			Deck = s("L2_Planks", M.WoodPlanks, "A8805F"), Pier = s("L2_Bark", M.Wood, "A8805F"),
			Block = s("L2_Stucco", M.Plaster, "D29C7C"), Wall = s("L2_Stucco", M.Plaster, "D29C7C"),
			Roof = s("L2_Flagstone", M.Slate, "EFC9A6"), Ground = s("L2_Sand", M.Sand, "E2B79A"),
			Rock = s("L2_Rock", M.Rock, "C08C84"), Rim = s("L2_StoneFace", M.Slate, "EFC9A6"),
			Cloth = s("L2_Peel", M.Plaster, "FFF4E0"), Kick = s("L2_Peel", M.Plaster, "FFF4E0"),
		},
	},
	Stormkeep = {
		name = "Stormkeep", set = 4, preset = "STORM", shadow = hex("3A3A78"), accent = hex("8E3E6A"), water = hex("4FC8C0"),
		roles = {
			Deck = s("L2_Planks", M.WoodPlanks, "6E4638"), Pier = s("L2_Ashlar", M.Slate, "8E86A8"),
			Block = s("L2_Ashlar", M.Slate, "8E86A8"), Wall = s("L2_Ashlar", M.Slate, "8E86A8"),
			Roof = s("L2_RoofTile", M.Slate, "565E8C"), Ground = s("L2_Flagstone", M.Slate, "9A92B4"),
			Rock = s("L2_Rock", M.Rock, "5E5A86"), Rim = s("L2_StoneFace", M.Slate, "9A92B4"),
			Cloth = s("L2_Peel", M.Plaster, "8E3E6A"), Kick = s("L2_Peel", M.Plaster, "FFF4E0"),
		},
	},
	Frostpeel = {
		name = "Frostpeel", set = 5, preset = "AURORA", shadow = hex("5A62B8"), accent = hex("FFD2A0"), water = hex("A9C2F2"),
		roles = {
			Deck = s("L2_Planks", M.WoodPlanks, "86707E"), Pier = s("L2_Ice", M.Plaster, "A9C2F2"),
			Block = s("L2_StoneFace", M.Slate, "9098C4"), Wall = s("L2_StoneFace", M.Slate, "9098C4"),
			Roof = s("L2_Cloud", M.Fabric, "E6ECFF"), Ground = s("L2_Cloud", M.Fabric, "E6ECFF"),
			Rock = s("L2_Rock", M.Rock, "7C84B8"), Rim = s("L2_Ice", M.Plaster, "DDEBFF"),
			Cloth = s("L2_Peel", M.Plaster, "E6ECFF"), Kick = s("L2_Peel", M.Plaster, "FFF4E0"),
		},
	},
	Flickerweave = {
		name = "The Flickerweave", set = 6, preset = "WEAVE", shadow = hex("0E0C2A"), accent = hex("F0A0D8"), water = hex("B9A8F0"),
		roles = { -- L2_Weave (ships _Color, near-white threads on mid-grey); cream stitched borders are added by the dresser
			Deck = s("L2_Weave", M.Fabric, "3A3888"), Pier = s("L2_Weave", M.Fabric, "2A2866"),
			Block = s("L2_Weave", M.Fabric, "2A2866"), Wall = s("L2_Weave", M.Fabric, "2A2866"),
			Roof = s("L2_Weave", M.Fabric, "3A3888"), Ground = s("L2_Weave", M.Fabric, "3A3888"),
			Rock = s("L2_Weave", M.Fabric, "1B1A48"), Rim = s("L2_Weave", M.Fabric, "B9A8F0"),
			Cloth = s("L2_Peel", M.Plaster, "FFF4E0"), Kick = s("L2_Peel", M.Plaster, "FFF4E0"),
		},
	},
}

-- self-check: every biome in Order exists, has a preset name and every role
for _, key in Biomes.Order do
	local b = (Biomes :: any)[key]
	assert(b and b.preset and b.set, "biome " .. key)
	for _, role in { "Deck", "Pier", "Block", "Wall", "Roof", "Ground", "Rock", "Rim", "Cloth", "Kick" } do
		assert(b.roles[role], key .. " has no role " .. role)
	end
end

return Biomes
