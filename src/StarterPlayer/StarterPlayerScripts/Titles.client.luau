--!strict
-- What you have done, over your head, for everybody else: the earned title (player attribute Title, an id of Config.Titles, set by
-- RewardService), wins in a row (DuelStreak, RaceService) and the VIP pass (VIP, ShopService). You see your own in the plaza only: in a
-- world it would hang in front of your jump.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")) :: any
local Pop = require(script.Parent:WaitForChild("Pop")) :: any
local me = Players.LocalPlayer

local byId: { [string]: { text: string, rarity: string } } = {}
for _, t in Config.Titles do byId[t.id] = t end

local function watch(p: Player)
	local tag: BillboardGui? = nil
	local function draw()
		if tag then tag:Destroy() end
		tag = nil
		local head = p.Character and p.Character:FindFirstChild("Head")
		if not head or p == me and me:GetAttribute("InCourse") ~= nil then return end
		local title = byId[p:GetAttribute("Title") :: string]
		local streak = (p:GetAttribute("DuelStreak") :: number?) or 0
		local lines: { { any } } = {}
		if title then
			table.insert(lines, { title.text, Pop.RARITY[title.rarity] })
		elseif p:GetAttribute("VIP") then
			table.insert(lines, { "VIP", Pop.VIOLET })
		end
		if streak >= 2 then table.insert(lines, { ("🔥 %d wins in a row"):format(streak), Pop.CORAL }) end
		if #lines == 0 then return end
		-- studs, so it shrinks with them; above the name Roblox draws
		local g = Pop.new("BillboardGui", { Name = "Title", Adornee = head, Size = UDim2.fromScale(9, 0.85 * #lines), StudsOffsetWorldSpace = Vector3.new(0, 3.1 + 0.42 * #lines, 0), MaxDistance = 90, LightInfluence = 0, ResetOnSpawn = false }, head)
		for i, l in lines do
			Pop.text(g, l[1], 20, { Position = UDim2.fromScale(0, (i - 1) / #lines), Size = UDim2.fromScale(1, 1 / #lines), TextScaled = true, TextColor3 = l[2] }, true)
		end
		tag = g
	end
	for _, a in { "Title", "DuelStreak", "VIP" } do p:GetAttributeChangedSignal(a):Connect(draw) end
	if p == me then p:GetAttributeChangedSignal("InCourse"):Connect(draw) end
	p.CharacterAdded:Connect(function(char)
		char:WaitForChild("Head", 10)
		draw()
	end)
	while p.Parent do -- somebody far away streams out, and comes back without it
		if not (tag and tag.Parent) then draw() end
		task.wait(2)
	end
end
Players.PlayerAdded:Connect(watch)
for _, p in Players:GetPlayers() do task.spawn(watch, p) end
