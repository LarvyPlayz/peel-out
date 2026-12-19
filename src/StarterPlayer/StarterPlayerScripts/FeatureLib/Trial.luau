--!strict
-- Banana Trial (tag "Trial"): stomp the stopwatch and loose bananas pop up along a line; get them all before it runs out and the bunch
-- wakes up. Children: Model "Button" (sinks), parts "Key1".."KeyN" with the banana models inside. Attributes: Banana, Time (s).
local Players = game:GetService("Players")
local Scripts = script.Parent.Parent
local Juice = require(Scripts:WaitForChild("Juice")) :: any
local Sfx = require(Scripts:WaitForChild("Sfx")) :: any
local Lock = require(Scripts:WaitForChild("BananaLock")) :: any
local Card = require(Scripts:WaitForChild("PuzzleCard")) :: any
local REACH = 6

local function show(k: any, on: boolean)
	k.on = on
	for _, d in k.part:GetDescendants() do
		if d:IsA("BasePart") then d.LocalTransparencyModifier = if on then 0 else 1 elseif d:IsA("Light") or d:IsA("ParticleEmitter") then d.Enabled = on end
	end
end
local function stop(s: any, done: boolean)
	s.left, s.n, s.done = 0, 0, done
	for _, k in s.keys do show(k, false) end
	Card.hide(s, if done then 1 else 0)
end

return {
	tags = { "Trial" },
	attach = function(m: Instance, _tag: string, _F: any): any
		local button = m:WaitForChild("Button", 10) :: Model
		local s: any = { m = m, button = button, base = button:GetPivot(), keys = {}, time = m:GetAttribute("Time") or 20, left = 0, n = 0, down = 0, tick = 0, done = false, banana = Lock.find(m, m:GetAttribute("Banana") :: any), keepAlive = false }
		for i = 1, 20 do
			local p = m:FindFirstChild("Key" .. i)
			if not p then break end
			s.keys[i] = { part = p, on = false, model = p:FindFirstChildWhichIsA("Model"), base = (p :: BasePart).CFrame }
		end
		assert(#s.keys > 0, "Trial without bananas")
		local function reset()
			stop(s, false)
			Lock.set(s.banana, true)
		end
		task.defer(reset)
		Players.LocalPlayer:GetAttributeChangedSignal("InCourse"):Connect(reset)
		Juice.ResetFired.Event:Connect(reset)
		return s
	end,
	step = function(s: any, now: number, dt: number, F: any)
		local on = F.standingOn(s.button) or Players.LocalPlayer:GetAttribute("Ride") == "Dive" and F.root and (F.root.Position - s.base.Position).Magnitude < 5 -- under water you bump it
		local live = s.left > 0
		s.keepAlive = live
		s.down += ((if live or on then 1 else 0) - s.down) * (1 - math.exp(-22 * dt))
		local cf = s.base * CFrame.new(0, -1.1 * s.down, 0)
		if math.abs(s.button:GetPivot().Y - cf.Y) > 0.005 then F.move(s.button, cf, true) end
		if on and not live and not s.done and not s.held then
			s.left, s.n, s.tick = s.time, 0, 0
			for _, k in s.keys do show(k, true) end
			Sfx.cue("go")
			Juice.bump(0.4)
			F.puff(s.base.Position, Color3.fromHex("FFD43F"), 16)
			F.callout(("GET ALL %d!"):format(#s.keys), Color3.fromHex("FFD43F"))
		end
		s.held = on
		if not live then return end
		s.left -= dt
		s.tick -= dt
		if s.tick <= 0 then -- the clock hurries as it runs out
			s.tick = math.clamp(s.left / s.time, 0.16, 0.6)
			Sfx.cue("tick", if s.left < 5 then 1.5 else 1)
		end
		local root = F.root
		for i, k in s.keys do
			if not k.on then continue end
			if k.model then k.model:PivotTo(k.base * CFrame.new(0, 0.35 * math.sin(now * 3 + i), 0) * CFrame.Angles(0, now * 2.4 + i, 0)) end
			if root and (root.Position - k.part.Position).Magnitude < (if Juice.wideReach then 9 else REACH) then
				show(k, false)
				s.n += 1
				Sfx.playScale(s.n * 2)
				Juice.burst("banana", k.part.Position)
			end
		end
		local slots = {}
		for i = 1, #s.keys do slots[i] = { text = "🍌", on = i <= s.n } end
		Card.show(s, "BANANA TRIAL", slots, s.left / s.time)
		if s.n >= #s.keys then
			stop(s, true)
			Lock.free(s.banana, "TRIAL CLEARED!")
		elseif s.left <= 0 then
			stop(s, false)
			Sfx.cue("nope")
			F.callout("TOO SLOW! STOMP IT AGAIN", Color3.fromHex("FF7A70"))
		end
	end,
}
