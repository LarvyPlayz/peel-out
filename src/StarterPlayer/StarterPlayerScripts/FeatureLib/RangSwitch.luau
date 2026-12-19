--!strict
-- Crystals you light with the Bananarang (tag "RangGroup"). Hit one and it burns for Time seconds; have them all burning at once and the bunch
-- they mind is yours. Children: Models "Crystal1".."CrystalN", each with a "Base" and a "Gem"; the gem's part wears the tag "RangSwitch", so
-- Combat.client can aim at it and tell it (attribute RangHit, server time). Attributes: Banana (bunch key), Time, Name (on the card).
local Players = game:GetService("Players")
local Scripts = script.Parent.Parent
local Juice = require(Scripts:WaitForChild("Juice")) :: any
local Sfx = require(Scripts:WaitForChild("Sfx")) :: any
local Lock = require(Scripts:WaitForChild("BananaLock")) :: any
local Card = require(Scripts:WaitForChild("PuzzleCard")) :: any
local ASLEEP, LIT = Color3.fromHex("FF6B5C"), Color3.fromHex("5CFFF0")

return {
	tags = { "RangGroup" },
	attach = function(m: Instance, _tag: string, _F: any): any
		local s: any = { m = m, time = m:GetAttribute("Time") or 8, name = m:GetAttribute("Name") or "LIGHT THEM ALL", gems = {}, done = false, banana = Lock.find(m, m:GetAttribute("Banana") :: any), keepAlive = false }
		for i = 1, 9 do
			local c = m:FindFirstChild("Crystal" .. i)
			local gem = c and c:WaitForChild("Gem", 10) :: Model?
			if not gem then break end
			local part = gem:FindFirstChildWhichIsA("BasePart") :: BasePart
			s.gems[i] = { m = gem, part = part, at = gem:GetPivot(), light = part:FindFirstChildOfClass("PointLight"), seen = (part:GetAttribute("RangHit") :: number?) or 0, on = 0 }
			part.Color = ASLEEP
		end
		assert(#s.gems > 0, "RangGroup without crystals")
		local function reset()
			s.done, s.keepAlive = false, false
			for _, g in s.gems do g.on = 0 end
			Card.hide(s)
			Lock.set(s.banana, true)
		end
		task.defer(reset)
		Players.LocalPlayer:GetAttributeChangedSignal("InCourse"):Connect(reset)
		Juice.ResetFired.Event:Connect(reset)
		return s
	end,
	step = function(s: any, now: number, dt: number, F: any)
		local lit, left = 0, 1
		for i, g in s.gems do
			local hit = (g.part:GetAttribute("RangHit") :: number?) or 0
			if hit > g.seen then
				g.seen = hit
				if not s.done then
					g.on, g.pop = s.time, 1
					F.puff(g.at.Position, LIT, 18)
					Juice.bump(0.25)
				end
			end
			if not s.done and g.on > 0 then
				g.on -= dt
				if g.on <= 0 then
					g.on = 0
					Sfx.cueAt("nope", g.at.Position, 0.6)
				end
			end
			local on = s.done or g.on > 0
			if on then lit += 1 left = math.min(left, if s.done then 1 else g.on / s.time) end
			g.pop = math.max(0, (g.pop or 0) - dt * 3)
			local blink = on and not s.done and g.on < 2 and math.floor(g.on * 8) % 2 == 0 -- going out
			g.part.Color = if on and not blink then LIT else ASLEEP
			if g.light then g.light.Color, g.light.Brightness = g.part.Color, if on then 2.4 else 0.8 end
			g.m:PivotTo(g.at * CFrame.new(0, 0.22 * math.sin(now * 2 + i) + 0.9 * math.sin(g.pop * math.pi), 0) * CFrame.Angles(0, now * (if on then 5 else 0.8) + i, 0))
		end
		s.keepAlive = lit > 0 and not s.done
		if lit ~= s.was then
			if lit > (s.was or 0) and not s.done then Sfx.playScale(lit * 2) end
			s.was = lit
		end
		if s.done then return end
		if lit >= #s.gems then
			s.done, s.keepAlive = true, false
			Card.hide(s, 1)
			Lock.free(s.banana, "ALL LIT!", s.gems[1].at.Position)
			return
		end
		local root: BasePart? = F.root
		local near = root and (root.Position - (s.m :: Model):GetPivot().Position).Magnitude < 70
		if near and not (s.banana and s.banana:GetAttribute("Ghost")) then
			local slots = {}
			for i, g in s.gems do slots[i] = { text = "💎", on = g.on > 0, color = LIT } end
			Card.show(s, s.name, slots, if lit > 0 then left else nil)
		elseif Card.owner() == s then
			Card.hide(s)
		end
	end,
}
