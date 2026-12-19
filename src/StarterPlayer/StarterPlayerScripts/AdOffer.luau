--!strict
-- Two moments where a rewarded video is worth offering: every heart gone, and the end of a duel. Always a button you may ignore, always one
-- fixed thing that also has a price (a developer product, so the receipt pays it: ShopService), never anything random, never in the way.
--   AdOffer.hearts(): call it when the last heart is gone, before you send them back. It waits for the player and says true when the hearts
--     are paid for (the player attribute HeartRefill has changed): fill them and carry on where they stand. false = go on as if it was never
--     asked; it says so at once while the product has no id, and when it was asked a moment ago.
--   AdOffer.duel(): a Banana Finder for an ad, above the result card. Rewards.client calls it.
local AdService = game:GetService("AdService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")) :: any
local Pop = require(script.Parent:WaitForChild("Pop")) :: any
local Sfx = require(script.Parent:WaitForChild("Sfx")) :: any
local UI = require(script.Parent:WaitForChild("UIStyle"))
local C = Config.AdOffer
local me = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local PAY_WAIT = 75 -- s: a video is 30 at most, and the receipt takes a moment

local AdOffer = {}
local asked = -math.huge
local gui = Pop.screen("PopOffer", 45)

local function productWith(what: string): any
	for _, p in Config.Shop.Products do
		if p[what] and p.id > 0 then return p end
	end
	return nil
end

-- Is there a video for this player, right now? Ask only when the button is about to be seen: one that is fetched and not offered is wasted.
function AdOffer.ready(): boolean
	local ok, r = pcall(function() return (AdService :: any):GetAdAvailabilityNowAsync((Enum :: any).AdFormat.RewardedVideo) end)
	return ok and r ~= nil and r.AdAvailabilityResult == (Enum :: any).AdAvailabilityResult.IsAvailable
end

function AdOffer.hearts(): boolean
	local product = productWith("hearts")
	if not product or os.clock() - asked < C.AskGap then return false end
	asked = os.clock()
	local had = me:GetAttribute("HeartRefill")
	local choice: string? = nil -- "ad" | "pay" | "no"
	local over = false
	local card = Pop.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -32, 0, 250), Active = true }, gui)
	Pop.new("UISizeConstraint", { MaxSize = Vector2.new(460, 250) }, card)
	Pop.glass(card, 20, 0.05)
	Pop.text(card, "OUT OF HEARTS", 32, { Position = UDim2.fromOffset(0, 14), TextColor3 = Pop.CORAL })
	local line = Pop.text(card, "Get them all back and carry on from here?", 18, { Position = UDim2.fromOffset(16, 54), Size = UDim2.new(1, -32, 0, 26), TextColor3 = Pop.SUB })
	local pay = Pop.button(card, { name = "Pay", text = " ", size = UDim2.new(1, -32, 0, 60), textSize = 22, props = { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 92) }, onClick = function() choice = choice or "pay" end })
	UI.price(pay, product.id)
	local ad: TextButton? = nil
	local no = Pop.button(card, { name = "No", text = "NO, START AGAIN", style = "secondary", size = UDim2.new(1, -32, 0, 60), textSize = 20, props = { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Modal = true }, onClick = function() -- Modal frees a first-person mouse
		choice = choice or "no"
		over = true
	end })
	Pop.tween(Pop.new("UIScale", { Scale = 0.7 }, card), 0.3, { Scale = 1 })
	Sfx.cue("open")
	task.spawn(function() -- the video joins the card when there is one: two buttons side by side
		if not AdOffer.ready() or choice or not card.Parent then return end
		pay.Size, pay.AnchorPoint, pay.Position = UDim2.new(0.34, -14, 0, 60), Vector2.new(1, 0), UDim2.new(1, -16, 0, 92)
		ad = Pop.button(card, { name = "Ad", text = "WATCH AD: ALL HEARTS", style = "success", size = UDim2.new(0.66, -26, 0, 60), textSize = 18, props = { Position = UDim2.fromOffset(16, 92) }, onClick = function() choice = choice or "ad" end })
	end)
	local t0 = os.clock()
	while not choice and os.clock() - t0 < C.AskTime do
		no.Text = ("NO, START AGAIN (%d)"):format(math.ceil(C.AskTime - (os.clock() - t0)))
		task.wait()
	end

	over = over or choice == nil
	local conns: { RBXScriptConnection } = {}
	if not over then
		for _, b in { pay, ad :: any } do b:Destroy() end
		line.Text, no.Text = "One moment...", "NEVER MIND"
		-- the server says it did not work out: the window was closed, the video was stopped, there was none after all
		table.insert(conns, MarketplaceService.PromptProductPurchaseFinished:Connect(function(_userId: number, id: number, bought: boolean) if id == product.id and not bought then over = true end end))
		table.insert(conns, (remotes:WaitForChild("RewardState") :: RemoteEvent).OnClientEvent:Connect(function(s: any) if type(s.event) == "table" and s.event.kind == "noAd" then over = true end end))
		if choice == "ad" then
			(remotes:WaitForChild("Rewards") :: RemoteEvent):FireServer("ad", "hearts")
		else
			(remotes:WaitForChild("ShopBuy") :: RemoteEvent):FireServer("product", product.key)
		end
		t0 = os.clock()
		while not over and me:GetAttribute("HeartRefill") == had and os.clock() - t0 < PAY_WAIT do task.wait() end
	end
	for _, c in conns do c:Disconnect() end
	card:Destroy()
	return me:GetAttribute("HeartRefill") ~= had
end

function AdOffer.duel()
	if not productWith("finders") or not AdOffer.ready() then return end
	local b: TextButton
	b = Pop.button(gui, { name = "DuelAd", text = "WATCH AD: 1 BANANA FINDER", style = "success", size = UDim2.new(1, -32, 0, 56), textSize = 20, props = { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -206) }, onClick = function()
		b:Destroy();
		(remotes:WaitForChild("Rewards") :: RemoteEvent):FireServer("ad")
	end })
	Pop.new("UISizeConstraint", { MaxSize = Vector2.new(440, 56) }, b)
	task.delay(C.DuelTime, function() b:Destroy() end)
end

return AdOffer
