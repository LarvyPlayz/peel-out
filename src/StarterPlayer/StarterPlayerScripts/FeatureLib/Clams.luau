--!strict
-- Singing clams (tag "Clams"): land on any of them and they sing you a tune; hop it back. Three rounds, each longer. Children: Model
-- "Clam1..4" holding Model "Lid" (pivot = hinge) and a solid part "Pad". Attributes: Banana, Rounds ("3,4,5").
local Players = game:GetService("Players")
local Scripts = script.Parent.Parent
local Juice = require(Scripts:WaitForChild("Juice")) :: any
local Sfx = require(Scripts:WaitForChild("Sfx")) :: any
local Lock = require(Scripts:WaitForChild("BananaLock")) :: any
local Card = require(Scripts:WaitForChild("PuzzleCard")) :: any
local NOTE = { 1, 3, 5, 8 }
local BEAT = 0.5

local function sing(s: any, i: number, F: any)
	local c = s.clams[i]
	c.open = 1
	Sfx.playScale(NOTE[i], 1.2)
	F.puff(c.pad.Position + Vector3.yAxis * 2, c.color, 7)
end
local function tune(s: any)
	s.tune = {}
	for i = 1, s.rounds[s.round] do
		local n = math.random(1, #s.clams)
		if n == s.tune[i - 1] then n = n % #s.clams + 1 end
		s.tune[i] = n
	end
	s.phase, s.at, s.wait = "listen", 1, 0.9
end

return {
	tags = { "Clams" },
	attach = function(m: Instance, _tag: string, _F: any): any
		local rounds = {}
		for _, n in string.split(tostring(m:GetAttribute("Rounds") or "3,4,5"), ",") do table.insert(rounds, tonumber(n)) end
		local s: any = { m = m, clams = {}, rounds = rounds, round = 1, phase = "idle", tune = {}, at = 1, wait = 0, banana = Lock.find(m, m:GetAttribute("Banana") :: any) }
		for i = 1, 4 do
			local c = m:WaitForChild("Clam" .. i, 10) :: Instance
			local lid = c:WaitForChild("Lid", 10) :: Model
			s.clams[i] = { lid = lid, base = lid:GetPivot(), pad = c:WaitForChild("Pad", 10), color = c:GetAttribute("Tint") or Color3.new(1, 1, 1), open = 0, held = false }
		end
		local function reset()
			s.phase, s.round = "idle", 1
			Lock.set(s.banana, true)
		end
		task.defer(reset)
		Players.LocalPlayer:GetAttributeChangedSignal("InCourse"):Connect(reset)
		Juice.ResetFired.Event:Connect(reset)
		return s
	end,
	step = function(s: any, now: number, dt: number, F: any)
		local root = F.root
		local near = root and (root.Position - s.m:GetPivot().Position).Magnitude < 36
		for i, c in s.clams do
			local on = F.floor == c.pad
			if on and not c.held then
				if s.phase == "idle" then
					tune(s)
					F.callout("LISTEN...", c.color)
				elseif s.phase == "play" then
					sing(s, i, F)
					if s.tune[s.at] == i then
						s.at += 1
						if s.at > #s.tune then
							s.round += 1
							if s.round > #s.rounds then
								s.phase = "done"
								Card.hide(s, 1)
								Lock.free(s.banana, "ENCORE!")
							else
								Sfx.cue("claps")
								tune(s)
							end
						end
					else
						Sfx.cue("nope")
						F.callout("OFF KEY! LISTEN AGAIN", Color3.fromHex("FF7A70"))
						s.phase, s.at, s.wait = "listen", 1, 1.3
					end
				end
			end
			c.held = on
			c.open *= math.exp(-3.2 * dt)
			c.lid:PivotTo(c.base * CFrame.Angles(math.rad(14 + 34 * c.open + 2 * math.sin(now * 1.7 + i)), 0, 0))
		end
		if s.phase == "listen" then
			s.wait -= dt
			if s.wait <= 0 then
				if s.at > #s.tune then
					s.phase, s.at = "play", 1
					F.callout("YOUR TURN!", Color3.fromHex("5BF2DA"))
				else
					sing(s, s.tune[s.at], F)
					s.at += 1
					s.wait = BEAT
				end
			end
		end
		if not near and s.phase ~= "done" and s.phase ~= "idle" then s.phase, s.round = "idle", 1 end
		if near and s.phase ~= "done" and not (s.banana and s.banana:GetAttribute("Ghost")) then
			local slots = {}
			for i = 1, math.max(3, #s.tune) do
				local n = s.tune[i]
				slots[i] = { text = "♪", on = s.phase ~= "idle" and i < s.at, color = n and s.clams[n].color or nil }
			end
			Card.show(s, if s.phase == "idle" then "HOP ON A CLAM" elseif s.phase == "listen" then ("LISTEN  %d/%d"):format(s.round, #s.rounds) else ("SING IT BACK  %d/%d"):format(s.round, #s.rounds), slots)
		elseif Card.owner() == s and s.phase ~= "done" then
			Card.hide(s)
		end
	end,
}
