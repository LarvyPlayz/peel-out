--!strict
-- Who you can be. One skeleton (tools/w3/Peel.luau) carries every look: a skin is a set of art pieces (ReplicatedStorage.Assets.BodyArt, from
-- src/art/blender/w3/nana.py and peel.py) hung on it, tinted by material name. dress() works on a player's character (server) and on any
-- puppet (client: the 2D runner, the intro, shop previews).
-- Pure looks: nothing here may touch speed, jumps or hit boxes.
local Skins = {}
local RS = game:GetService("ReplicatedStorage")
local hex = Color3.fromHex
local V = Vector3.new

-- centre of every body box, feet at the origin, facing -z; tools/w3/Peel.luau builds the skeleton from the same table
Skins.REST = {
	HumanoidRootPart = V(0, 3, 0), Head = V(0, 4.5, 0), UpperTorso = V(0, 3.2, 0), LowerTorso = V(0, 2.2, 0),
	LeftUpperArm = V(-.78, 2.74, 0), LeftLowerArm = V(-.78, 2.07, 0), LeftHand = V(-.78, 1.5, 0), RightUpperArm = V(.78, 2.74, 0), RightLowerArm = V(.78, 2.07, 0), RightHand = V(.78, 1.5, 0),
	LeftUpperLeg = V(-.33, 1.52, 0), LeftLowerLeg = V(-.33, .8, 0), LeftFoot = V(-.33, .25, -.1), RightUpperLeg = V(.33, 1.52, 0), RightLowerLeg = V(.33, .8, 0), RightFoot = V(.33, .25, -.1),
	Tail1 = V(0, 1.97, .55), Tail2 = V(0, 1.86, .95), Tail3 = V(0, 2.0, 1.31), Tail4 = V(0, 2.37, 1.48), Tail5 = V(0, 2.73, 1.39), Tail6 = V(0, 2.85, 1.14),
}
do -- peel strips: front right, back right, back left, front left; A from the collar, B from the fold down
	for i, deg in { -48, 48, 132, 228 } do
		local t = math.rad(deg)
		local d = V(math.cos(t), 0, math.sin(t))
		Skins.REST["Flap" .. i .. "A"] = d * .78 + V(0, 3.56, 0)
		Skins.REST["Flap" .. i .. "B"] = d * 1.08 + V(0, 2.9, 0)
	end
end

type Look = { [string]: string } -- material name -> tint
export type Skin = { id: string, name: string, line: string, rarity: string, set: string, look: Look, wear: { string }?, whole: boolean?, shine: string?, fx: string?, cost: number?, earn: string?, earnText: string?, pass: string?, crate: boolean? }
local BASE: Look = { Peel = "FFD01F", Flesh = "FFF0C4", Limb = "FFC400", Shoe = "FFFFFF", Sole = "FFFFFF", Trim = "FF2D3A", Sock = "FFFFFF", Jacket = "1B1B24", Gold = "FFC93C", Hat = "15151B", Ice = "E8FBFF" }
local KEVIN: Look = { Cape = "C2203A", Fur = "8A5230", Skin = "FFCF9E", Hair = "4A2A1A", Top = "FF3B30", Pants = "1E2233", Shoe = "1E2233", Trim = "FFFFFF", Sock = "FFFFFF" }

-- name = what the card says, line = the one-liner under it. cost = bananas; earn = given free by RewardService when that goal is met;
-- pass = a Config.Shop pass that also unlocks it. whole = not peeled (no strips, yellow to the stem).
-- crate = only out of a Peel Crate (Config.Crates); its cost is the fixed price for players who may not buy crates. The lobby stands show the first 8: add at the end.
Skins.List = {
	{ id = "kevin", name = "Kevin", line = "No thoughts. Just Kevin.", rarity = "Common", set = "P", look = {}, cost = 0 },
	{ id = "kevin_mint", name = "Minty Kevin", line = "Brushed his teeth once.", rarity = "Common", set = "P", look = { Fur = "5FD9B4", Skin = "E9FFF4", Hair = "1E7F6B", Top = "FF5FA2", Pants = "FFFFFF", Shoe = "FF5FA2" }, cost = 600, earn = "B:5", earnText = "Find 5 bunches" },
	{ id = "peel", name = "Peel", line = "You have been collecting his family.", rarity = "Rare", set = "N", look = {}, cost = 1200, earn = "Collect", earnText = "Earn 1,500 bananas in total" },
	{ id = "cooked", name = "Cooked", line = "He is so cooked.", rarity = "Rare", set = "N", look = { Peel = "B8842A", Limb = "9C6B1E", Flesh = "E8CFA0", Trim = "5B3A1E", Shoe = "D8CDBB", Sock = "D8CDBB" }, wear = { "X_SpotsU", "X_SpotsL" }, fx = "Smoke", cost = 1500 },
	{ id = "frozen", name = "Freezer Aisle", line = "In there since 2019.", rarity = "Epic", set = "N", look = { Glove = "E4FAFF", Peel = "8FE3FF", Limb = "6BCBF5", Flesh = "F2FDFF", Trim = "2F7DF0" }, shine = "Ice", fx = "Frost", cost = 2600 },
	{ id = "scuba", name = "Glub Kevin", line = "Cannot swim. Never could.", rarity = "Epic", set = "P", look = { Top = "1F5FA8", Pants = "123A66", Trim = "FF7A3D", Jacket = "FFD43F" }, wear = { "X_Scuba", "X_Duck", "X_FlipperLeft", "X_FlipperRight" }, cost = 3200, earn = "B:20", earnText = "Find 20 bunches" },
	{ id = "king", name = "King Kevin", line = "Rules over one (1) bedroom.", rarity = "Legendary", set = "P", look = { Top = "6A35A8", Pants = "33205C", Trim = "FFC93C", Shoe = "33205C" }, wear = { "X_Crown", "X_Cape" }, cost = 9000, pass = "King" },
	{ id = "kevin_gold", name = "24K Kevin", line = "Do not bite.", rarity = "Legendary", set = "P", look = { Glove = "FFE08A", Fur = "FFC62B", Skin = "FFE9A8", Hair = "FFB300", Top = "FFFFFF", Pants = "FFC62B", Trim = "FFB300", Shoe = "FFFFFF" }, shine = "Foil", fx = "Sparkle",
		cost = 6000, earn = "Streak7", earnText = "Play 7 days in a row" },
	{ id = "drip", name = "Drip Peel", line = "The fit costs more than the game.", rarity = "Legendary", set = "N", whole = true, look = { Shoe = "15151B", Sock = "15151B", Trim = "FFC93C" },
		wear = { "X_Shades", "X_Chain", "X_Grill", "X_Cap", "X_Puffer", "X_SleeveLeft", "X_SleeveRight" }, cost = 12000, pass = "Drip" },
	{ id = "aura", name = "+1000 Aura", line = "Stood up once. Everyone saw.", rarity = "Mythic", set = "P", look = { Glove = "C58BFF", Fur = "2A1560", Skin = "C58BFF", Hair = "B46BFF", Top = "120A2E", Pants = "120A2E", Shoe = "120A2E", Trim = "D9A8FF", Sock = "B46BFF" }, fx = "Aura",
		cost = 15000, earn = "AllWorlds", earnText = "Find every bunch in every world" },
	{ id = "crate_unripe", name = "Unripe", line = "Come back Tuesday.", rarity = "Common", set = "N", look = { Peel = "8CC63F", Limb = "6FA52E", Flesh = "F2F8D8", Trim = "3E6B1F" }, cost = 600, crate = true },
	{ id = "crate_photo", name = "School Photo", line = "Blinked. Every year.", rarity = "Common", set = "P", look = { Top = "3F7BD8", Pants = "C9B28A", Hair = "2B1A10", Shoe = "5B3A1E" }, cost = 600, crate = true },
	{ id = "crate_npc", name = "NPC Kevin", line = "Says one thing. You have heard it.", rarity = "Rare", set = "P", look = { Glove = "C9CDD2", Fur = "9AA0A8", Skin = "C9CDD2", Hair = "6C727A", Top = "7E858E", Pants = "5B6169", Shoe = "5B6169", Trim = "C9CDD2" }, cost = 1500, crate = true },
	{ id = "crate_berry", name = "Blueberry", line = "Thinks he is a banana. Let him.", rarity = "Rare", set = "N", look = { Glove = "E3DEFF", Peel = "4A5BD8", Limb = "3846B0", Flesh = "E3DEFF", Trim = "FF86B2" }, cost = 1500, crate = true },
	{ id = "crate_micro", name = "Microwaved", line = "Two minutes too long.", rarity = "Epic", set = "N", look = { Peel = "FF6A2B", Limb = "E04A12", Flesh = "FFE0A8", Trim = "5B1A08" }, fx = "Smoke", cost = 3500, crate = true },
	{ id = "crate_chrome", name = "Chrome Kevin", line = "You can see yourself. So can he.", rarity = "Legendary", set = "P", look = { Glove = "E6EEF5", Fur = "DDE6EE", Skin = "F4F8FB", Hair = "AEB9C4", Top = "2A2F3A", Pants = "DDE6EE", Trim = "AEB9C4" }, shine = "Foil", fx = "Sparkle", cost = 8000, crate = true },
	{ id = "crate_404", name = "Kevin Not Found", line = "Did not load. Came anyway.", rarity = "Mythic", set = "P", look = { Glove = "FF00DC", Fur = "FF00DC", Skin = "17171C", Hair = "17171C", Top = "17171C", Pants = "FF00DC", Shoe = "17171C", Trim = "FF00DC", Sock = "FF00DC" }, fx = "Aura", cost = 15000, crate = true },
} :: { Skin }
Skins.DEFAULT = "kevin"
Skins.ById = {} :: { [string]: Skin }
for _, s in Skins.List do Skins.ById[s.id] = s end

-- first person: gloves, cuff and sleeve in the colours of the outfit. look.Glove overrides the cream
function Skins.gloves(id: string): { glove: Color3, cuff: Color3, sleeve: Color3 }
	local s = Skins.ById[id] or Skins.ById[Skins.DEFAULT]
	local l = s.look
	local jacket = s.wear ~= nil and table.find(s.wear, "X_Puffer") ~= nil
	return { glove = hex(l.Glove or "FFF6E6"), cuff = hex(l.Trim or (if s.set == "P" then KEVIN.Trim else BASE.Trim)),
		sleeve = hex(if s.set == "P" then l.Top or KEVIN.Top elseif jacket then l.Jacket or BASE.Jacket else l.Limb or BASE.Limb) }
end

local WEAR = { X_Shades = "Head", X_Cap = "Head", X_Grill = "Head", X_Chain = "UpperTorso", X_Puffer = "UpperTorso", X_SpotsU = "UpperTorso", X_SpotsL = "LowerTorso", X_SleeveLeft = "LeftUpperArm", X_SleeveRight = "RightUpperArm",
	X_Scuba = "Head", X_Duck = "LowerTorso", X_FlipperLeft = "LeftFoot", X_FlipperRight = "RightFoot", X_Crown = "Head", X_Cape = "UpperTorso" }
local SPECIAL = { Lids = "Head", LeftFist = "LeftHand", RightFist = "RightHand" } -- art that shares a body part

local function fx(char: Model, kind: string)
	local torso = char:FindFirstChild("UpperTorso") :: BasePart?
	if not torso then return end
	local e = Instance.new("ParticleEmitter")
	e.Name = "SkinFx"
	e.LightInfluence = 0
	if kind == "Smoke" then
		e.Texture, e.Color = "rbxasset://textures/particles/smoke_main.dds", ColorSequence.new(hex("6B6258"))
		e.Rate, e.Lifetime, e.Speed, e.SpreadAngle = 5, NumberRange.new(1, 1.6), NumberRange.new(1.5, 2.5), Vector2.new(18, 18)
		e.Size, e.Transparency, e.LightInfluence = NumberSequence.new(.35, 1.3), NumberSequence.new(.55, 1), 1
	elseif kind == "Aura" then
		e.Texture, e.Color = "rbxasset://textures/particles/fire_main.dds", ColorSequence.new(hex("D49BFF"), hex("5A22E0"))
		e.Rate, e.Lifetime, e.Speed, e.SpreadAngle = 26, NumberRange.new(.5, .95), NumberRange.new(3, 6), Vector2.new(24, 24)
		e.Size, e.Transparency, e.LightEmission, e.ZOffset = NumberSequence.new(1.5, .2), NumberSequence.new(.45, 1), 1, -1
	else
		e.Texture, e.Color = "rbxasset://textures/particles/sparkles_main.dds", ColorSequence.new(if kind == "Frost" then hex("D8F7FF") else hex("FFF0A8"))
		e.Rate, e.Lifetime, e.Speed, e.SpreadAngle = 7, NumberRange.new(.6, 1.1), NumberRange.new(.4, 1.2), Vector2.new(180, 180)
		e.Size, e.LightEmission = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(.4, .4), NumberSequenceKeypoint.new(1, 0) }), 1
	end
	e.Parent = torso
	if kind == "Aura" then
		local l = Instance.new("PointLight")
		l.Name, l.Color, l.Range, l.Brightness, l.Parent = "SkinFx", hex("A35BFF"), 12, 1.6, torso
	end
end

-- Puts a skin on a body built by tools/w3/Peel.luau. Safe to call again with another skin.
function Skins.dress(char: Model, id: string)
	local skin = Skins.ById[id] or Skins.ById[Skins.DEFAULT]
	local lib = RS:WaitForChild("Assets"):WaitForChild("BodyArt")
	local k = char:GetScale()
	for _, d in char:GetDescendants() do
		if d.Name == "Art" or d.Name == "Fist" or d.Name == "Lids" or d.Name == "SkinFx" then d:Destroy() end
	end
	local function hang(asset: string, partName: string, name: string)
		local src, part = lib:FindFirstChild(asset), char:FindFirstChild(partName) :: BasePart?
		if not src or not part then return end
		for _, a in src:GetChildren() do
			local p = a:Clone() :: MeshPart
			local tint = skin.look[p.Name] or (if skin.set == "P" then KEVIN[p.Name] else nil) or BASE[p.Name]
			local body = p.Name == "Peel" or p.Name == "Limb" or p.Name == "Fur"
			if p.Name == "Gold" then p.Material, p.Reflectance = Enum.Material.Metal, .25 elseif p.Name == "Jacket" then p.Reflectance = .06 end
			if tint then p.Color = hex(tint) end
			if body and skin.shine == "Foil" then
				p.Material, p.Reflectance = Enum.Material.Metal, .28
			elseif body and skin.shine == "Ice" then
				p.Material, p.Reflectance = Enum.Material.Glass, .12
			end
			p.Name = name
			p.Size *= k
			local rest = a.CFrame - (Skins.REST :: any)[partName]
			local w = Instance.new("Weld")
			w.Part0, w.Part1, w.C0 = part, p, CFrame.new(rest.Position * k) * rest.Rotation
			p.CFrame = part.CFrame * w.C0 -- in a ViewportFrame nothing else would put it there
			w.Parent = p
			if name == "Lids" then p.Size *= Vector3.new(1.02, 1.03, 1.2) end -- a side-eye pupil must not poke through a blink
			if name == "Fist" then p.Transparency = 1 end
			if asset == "X_Scuba" and a.Name == "Ice" then p.Material, p.Transparency = Enum.Material.Glass, 0.55 end
			p.Parent = part
		end
	end
	for partName in Skins.REST do
		if skin.whole and partName == "Head" then
			hang("X_HeadWhole", "Head", "Art")
		elseif not (skin.whole and string.sub(partName, 1, 4) == "Flap") then
			hang(skin.set .. "_" .. partName, partName, "Art")
		end
	end
	for art, partName in SPECIAL do hang(if skin.whole and art == "Lids" then "X_LidsWhole" else skin.set .. "_" .. art, partName, if art == "Lids" then "Lids" else "Fist") end
	for _, w in skin.wear or {} do hang(w, WEAR[w], "Art") end
	if skin.fx then fx(char, skin.fx) end
	char:SetAttribute("Slouch", if skin.set == "P" then 1 else nil)
	char:SetAttribute("Skin", skin.id)
end

return Skins
