--!strict
-- Charms: the one thing a skin does for you (owner, 2026-12-19: "nothing you earn changes how you play"). One slot. Unlocking a skin unlocks
-- its charm for good, and any charm you own goes with any skin. RewardService owns the saves and the player attribute Charm; SpeedrunService
-- owns PerksOn: on while you explore and in a duel, off on every clock that counts, so a charm can never buy a time.
-- Whatever a charm does reads it here, on the machine that does it: if Charms.has("LongTail") then reach *= Charms.num("LongTail") end
local Players = game:GetService("Players")

export type Charm = { id: string, name: string, line: string, skin: string, num: number, earn: string? }
local Charms = {}
-- skin = the skin that brings it; earn = only this goal unlocks it (a RewardService goal), owning the skin does not: never sold, not even for
-- bananas. num = the one number behind it, what it means is in the comment.
Charms.List = {
	{ id = "Parasol", name = "Parasol", line = "Hold jump and fall slowly. He took it from a drink.", skin = "kevin_mint", num = 12 }, -- studs/s down at most
	{ id = "SpringHeels", name = "Spring Heels", line = "Slide, then jump: 12% higher. He measured.", skin = "peel", num = 1.12 }, -- x jump height
	{ id = "ExtraHeart", name = "Extra Heart", line = "One more heart. Do not ask whose.", skin = "cooked", num = 1 }, -- hearts on top
	{ id = "IceGrip", name = "Ice Grip", line = "Hang on walls twice as long. He is stuck to it.", skin = "frozen", num = 2 }, -- x hang time
	{ id = "DolphinKick", name = "Dolphin Kick", line = "The underwater dash is back twice as fast.", skin = "scuba", num = 0.5 }, -- x wait between dashes
	{ id = "LongTail", name = "Long Tail", line = "Tail spins reach 30% further. Mind the furniture.", skin = "king", num = 1.3 }, -- x spin reach
	{ id = "LuckyStomp", name = "Lucky Stomp", line = "Popped enemies drop double. They had it on them.", skin = "kevin_gold", num = 2 }, -- x drops
	{ id = "Magnet", name = "Banana Magnet", line = "Loose bananas and hearts come to you. Lazy. Works.", skin = "drip", num = 12 }, -- studs
	{ id = "JetPeel", name = "Jet Peel", line = "Always sprinting, every direction, with a trail.", skin = "aura", num = 1, earn = "AllWorlds" }, -- on or off
} :: { Charm }
Charms.ById = {} :: { [string]: Charm }
Charms.BySkin = {} :: { [string]: Charm }
for _, c in Charms.List do
	Charms.ById[c.id] = c
	Charms.BySkin[c.skin] = c
end

-- is that charm working for that player right now? (server and client)
function Charms.works(player: Player, id: string): boolean
	return player:GetAttribute("Charm") == id and player:GetAttribute("PerksOn") == true
end
function Charms.has(id: string): boolean -- client: for you
	return Charms.works(Players.LocalPlayer, id)
end
function Charms.num(id: string): number
	return Charms.ById[id].num
end

function Charms._selfTest(): string
	local Skins = require(script.Parent.Skins)
	local seen: { [string]: boolean } = {}
	for _, c in Charms.List do
		assert(not seen[c.id] and Skins.ById[c.skin] and c.num > 0 and c.line ~= "", c.id .. ": one of it, a skin that exists, a number, a line")
		seen[c.id] = true
		local attrs: { [string]: any } = { Charm = c.id }
		local fake = { GetAttribute = function(_, k: string) return attrs[k] end } :: any
		assert(not Charms.works(fake, c.id), c.id .. " does nothing until the server says PerksOn")
		attrs.PerksOn = true
		assert(Charms.works(fake, c.id) and not Charms.works(fake, "Nope"), c.id .. " works with PerksOn")
	end
	assert(Charms.ById.JetPeel.earn ~= nil, "Jet Peel is earned, never sold")
	return ("%d charms"):format(#Charms.List)
end

return Charms
