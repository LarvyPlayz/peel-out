--!strict
-- What you do with your body when you get a bunch. Everybody sees it, every time: pure show. id = the BodyPose mode.
-- cost = bananas, earn = "B:n" (n bunches found), pass = a Config.Shop pass that also unlocks it.
export type Pose = { id: string, name: string, line: string, rarity: string, cost: number?, earn: string?, earnText: string?, pass: string? }
local Poses = {}
Poses.List = {
	{ id = "hold", name = "Look At This", line = "The classic.", rarity = "Common", cost = 0 },
	{ id = "hold_flex", name = "Gym Kevin", line = "He went once.", rarity = "Rare", cost = 800, earn = "B:8", earnText = "Find 8 bunches" },
	{ id = "hold_bounce", name = "Silly Legs", line = "They just do this now.", rarity = "Epic", cost = 2200 },
	{ id = "hold_zen", name = "Inner Peace", line = "Ohm. Banana. Ohm.", rarity = "Epic", cost = 2800, earn = "B:30", earnText = "Find 30 bunches" },
	{ id = "hold_spin", name = "Head Spin", line = "Doctor said no.", rarity = "Legendary", cost = 5500 },
	{ id = "hold_aura", name = "Aura Farmer", line = "Does not move. Does not need to.", rarity = "Mythic", cost = 14000, pass = "AuraPose" },
} :: { Pose }
Poses.DEFAULT = "hold"
Poses.ById = {} :: { [string]: Pose }
for _, p in Poses.List do Poses.ById[p.id] = p end
return Poses
