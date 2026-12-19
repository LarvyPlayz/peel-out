--!strict
-- Turning totems (tag "Totems"): land on a totem's cap and its drum turns a quarter. Make every face match the pictures over the door and
-- the door sinks into the ground. Children: Model "Drum1..3" (pivot = its axis, faces banana -Z, star +X, leaf +Z, skull -X), Model
-- "Cap1..3", Model "Door". Attributes: Want ("1,4,2": which face must look along -Z of the model), Banana.
local Players = game:GetService("Players")
local Scripts = script.Parent.Parent
local Juice = require(Scripts:WaitForChild("Juice")) :: any
local Sfx = require(Scripts:WaitForChild("Sfx")) :: any
local Lock = require(Scripts:WaitForChild("BananaLock")) :: any
local Card = require(Scripts:WaitForChild("PuzzleCard")) :: any
local FACE = { "🍌", "⭐", "🍃", "💀" }

return {
	tags = { "Totems" },
	attach = function(m: Instance, _tag: string, _F: any): any
		local want = {}
		for _, n in string.split(tostring(m:GetAttribute("Want")), ",") do table.insert(want, tonumber(n)) end
		local s: any = { m = m, want = want, t = {}, open = false, sink = 0, door = m:FindFirstChild("Door"), banana = Lock.find(m, m:GetAttribute("Banana") :: any) }
		s.doorAt = s.door and s.door:GetPivot()
		for i = 1, #want do
			local drum, cap = m:WaitForChild("Drum" .. i, 10) :: Model, m:WaitForChild("Cap" .. i, 10) :: Model
			s.t[i] = { drum = drum, cap = cap, base = drum:GetPivot(), capBase = cap:GetPivot(), turns = 0, shown = 0, held = false, down = 0 }
		end
		local function reset()
			s.open = false
			for i, t in s.t do
				t.turns = (want[i] + i) % 4 -- never solved to begin with
				if (t.turns % 4) + 1 == want[i] then t.turns += 1 end
				t.shown = t.turns
				t.drum:PivotTo(t.base * CFrame.Angles(0, t.turns * math.pi / 2, 0))
			end
			if s.door then s.sink = 0 s.door:PivotTo(s.doorAt) end
			Lock.set(s.banana, true)
		end
		task.defer(reset)
		Players.LocalPlayer:GetAttributeChangedSignal("InCourse"):Connect(reset)
		Juice.ResetFired.Event:Connect(reset)
		return s
	end,
	step = function(s: any, _now: number, dt: number, F: any)
		local root = F.root
		local right = 0
		for i, t in s.t do
			local on = F.standingOn(t.cap)
			if on and not t.held and not s.open then
				t.turns += 1
				Sfx.cue("bricks", 0.7 + i * 0.1, 0.6)
				Juice.bump(0.25)
				F.puff(t.base.Position, Color3.fromHex("D8CDBB"), 8)
			end
			t.held = on
			t.down += ((if on then 1 else 0) - t.down) * (1 - math.exp(-20 * dt))
			F.move(t.cap, t.capBase * CFrame.new(0, -0.5 * t.down, 0), true)
			if t.shown ~= t.turns then
				t.shown += math.clamp(t.turns - t.shown, -6 * dt, 6 * dt)
				t.drum:PivotTo(t.base * CFrame.Angles(0, t.shown * math.pi / 2, 0))
			end
			if t.turns % 4 + 1 == s.want[i] then right += 1 end
		end
		if right == #s.t and not s.open then
			s.open = true
			Card.hide(s, 1)
			Sfx.cue("rattle", 0.6)
			if not s.door then Lock.free(s.banana, "THE TOMB IS OPEN!") end
		end
		if s.open and s.door and s.sink < 1 then
			s.sink = math.min(1, s.sink + dt / 1.1)
			s.door:PivotTo(s.doorAt * CFrame.new(0.12 * math.sin(s.sink * 90) * (1 - s.sink), -17 * s.sink * s.sink, 0))
			if s.sink == 1 then Lock.free(s.banana, "THE TOMB IS OPEN!") end -- everything holds still during the shot: the door goes first
		end
		local near = root and (root.Position - (s.m :: Model):GetPivot().Position).Magnitude < 40
		if near and not s.open and not (s.banana and s.banana:GetAttribute("Ghost")) then
			local slots = {}
			for i, t in s.t do slots[i] = { text = FACE[s.want[i]], on = t.turns % 4 + 1 == s.want[i] } end
			Card.show(s, "TURN THE TOTEMS", slots)
		elseif Card.owner() == s and not s.open then
			Card.hide(s)
		end
	end,
}
