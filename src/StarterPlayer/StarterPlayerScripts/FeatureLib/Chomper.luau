--!strict
-- Piranhas (tag "Chomper"): one leaps out of the water from A to B (world points) every Period s, Height studs up. Bubbles tell you where
-- it will come out. Touch one and it bites: you are knocked away, almost always into the water. Hit one in the air with the Bananarang
-- (attribute StunUntil, server time) and it hangs there, belly up, long enough to stand on: a step where there was none.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Scripts = script.Parent.Parent
local Juice = require(Scripts:WaitForChild("Juice")) :: any
local Sfx = require(Scripts:WaitForChild("Sfx")) :: any
local AIR, TELL, BITE = 1.15, 0.8, 3.1 -- s in the air, s of bubbles before, studs

return {
	tags = { "Chomper" },
	attach = function(m: Instance, _tag: string, _F: any): any
		local lib = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Fish")
		local fish = (lib:WaitForChild("Piranha") :: Model):Clone()
		fish:ScaleTo(m:GetAttribute("Scale") :: number? or 1.6)
		for _, d in fish:GetDescendants() do if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false end end
		fish:PivotTo(CFrame.new(0, -900, 0))
		fish.Parent = m
		local deck = Instance.new("Part")
		deck.Name, deck.Size, deck.Transparency, deck.Anchored, deck.CanCollide, deck.CanTouch, deck.CFrame, deck.Parent = "Deck", Vector3.new(5, 1.4, 7), 1, true, false, false, CFrame.new(0, -900, 0), m
		return { deck = deck, at = Vector3.zero, m = m, fish = fish, a = m:GetAttribute("A") :: Vector3, b = m:GetAttribute("B") :: Vector3, h = m:GetAttribute("Height") :: number? or 14, period = m:GetAttribute("Period") :: number? or 3.4, phase = m:GetAttribute("Phase") :: number? or 0,
			out = false, bit = 0, bubble = 0 }
	end,
	step = function(s: any, now: number, _dt: number, F: any)
		local till = (s.m:GetAttribute("StunUntil") :: number?) or 0
		if now < till and (s.out or s.deck.CanCollide) then
			s.deck.CanCollide = true
			s.deck.CFrame = CFrame.new(s.at)
			s.fish:PivotTo(CFrame.new(s.at + Vector3.yAxis * 0.15 * math.sin(now * 5)) * CFrame.Angles(0, s.phase, math.pi + 0.08 * math.sin(now * 9)))
			return
		elseif s.deck.CanCollide then
			s.deck.CanCollide, s.out = false, false
			s.deck.CFrame = CFrame.new(0, -900, 0)
			F.puff(s.at, Color3.fromHex("D9FBFF"), 14)
		end
		local k = (now + s.phase) // s.period
		local t = (now + s.phase) % s.period
		local from, to = if k % 2 == 0 then s.a else s.b, if k % 2 == 0 then s.b else s.a
		if t < TELL then
			if now > s.bubble then
				s.bubble = now + 0.12
				F.puff(from, Color3.fromHex("E6FCFF"), 2)
			end
			s.fish:PivotTo(CFrame.new(0, -900, 0))
			s.out = false
			return
		end
		local u = (t - TELL) / AIR
		if u > 1 then
			if s.out then
				s.out = false
				F.puff(to, Color3.fromHex("D9FBFF"), 12)
				Sfx.cueAt("splash", to, 0.35)
				s.fish:PivotTo(CFrame.new(0, -900, 0))
			end
			return
		end
		if not s.out then
			s.out = true
			F.puff(from, Color3.fromHex("D9FBFF"), 12)
			Sfx.cueAt("splash", from, 0.35)
		end
		local at = from:Lerp(to, u) + Vector3.yAxis * s.h * 4 * u * (1 - u)
		local v = (to - from) + Vector3.yAxis * s.h * 4 * (1 - 2 * u)
		s.at = at
		s.fish:PivotTo(CFrame.lookAlong(at, v.Unit) * CFrame.Angles(0, math.sin(now * 26) * 0.25, 0))
		local root: BasePart? = F.root
		if root and now > s.bit and (root.Position - at).Magnitude < BITE and Players.LocalPlayer:GetAttribute("Ride") == nil then
			s.bit = now + 1.2
			local d = Vector3.new(root.Position.X - at.X, 0, root.Position.Z - at.Z)
			F.launch((if d.Magnitude > 0.2 then d.Unit else Vector3.xAxis) * 24 + Vector3.yAxis * 20)
			Sfx.cue("chomp")
			Juice.bump(0.9)
			Juice.unbindCombo()
			F.callout("CHOMP!", Color3.fromHex("FF7A70"))
		end
	end,
}
