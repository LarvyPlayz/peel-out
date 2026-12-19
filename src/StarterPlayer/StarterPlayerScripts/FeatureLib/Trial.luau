--!strict
-- Time trial (tag "Trial"): stomp the stopwatch and loose things pop up along a line; get them all before it runs out, they fly together and
-- the bunch wakes up. What the things are, and how they behave, belongs to the place: attribute Loot = a key of LOOT.
-- Children: Model "Button" (sinks), parts "Key1".."KeyN" with the models inside. Attributes: Banana, Time (s), Loot.
local Players = game:GetService("Players")
local Scripts = script.Parent.Parent
local Juice = require(Scripts:WaitForChild("Juice")) :: any
local Sfx = require(Scripts:WaitForChild("Sfx")) :: any
local Lock = require(Scripts:WaitForChild("BananaLock")) :: any
local Card = require(Scripts:WaitForChild("PuzzleCard")) :: any
local REACH = 6
-- card = the name on the card, icon = its slots, get = the shout at the start, move = where a thing is, given its age and seed
local LOOT: { [string]: any } = {
	Banana = { card = "BANANA TRIAL", icon = "🍌", get = "GET ALL %d!", move = function(t: number, i: number) return CFrame.new(0, 0.35 * math.sin(t * 3 + i), 0) * CFrame.Angles(0, t * 2.4 + i, 0) end },
	Marble = { card = "KEVIN LOST HIS MARBLES", icon = "🔮", get = "FIND HIS MARBLES!", move = function(t: number, i: number) return CFrame.new(0, 2.6 * math.abs(math.sin(t * 2.6 + i)) - 1, 0) * CFrame.Angles(t * 3, i, t * 2) end }, -- they will not stop bouncing
	Shrimp = { card = "SNACK TIME", icon = "🦐", get = "EAT THEM BEFORE THEY FLOAT OFF!", move = function(t: number, i: number) return CFrame.new(math.sin(t * 1.4 + i) * 0.8, t * 0.75, 0) * CFrame.Angles(0, math.sin(t + i), 0.3 * math.sin(t * 3 + i)) end }, -- each in its bubble, on its way up
	Coconut = { card = "GOING NUTS", icon = "🥥", get = "CATCH %d COCONUTS!", move = function(t: number, i: number) return CFrame.new(0, 9 * math.exp(-t * 2.2) * math.abs(math.cos(t * 5)) + 0.5 * math.abs(math.sin(t * 4 + i)), 0) * CFrame.Angles(0, i, t * 2) end }, -- just fell off something
	StarBit = { card = "OVERTIME", icon = "⭐", get = "CATCH THE FALLING STARS!", move = function(t: number, i: number) return CFrame.new(0, 46 * math.exp(-(t - i * 0.12) * 3) * (if t > i * 0.12 then 1 else 3), 0) * CFrame.Angles(0, t * 3 + i, 0.2 * math.sin(t * 4)) end }, -- they come down one after another
}
-- what you caught flies in a ring round the bunch, tighter and tighter, and IS the bunch
local function gather(s: any)
	local b = s.banana :: BasePart?
	if not b then return end
	local bits = {}
	for _, k in s.keys do
		if k.model then
			local c = k.model:Clone()
			for _, d in c:GetDescendants() do if d:IsA("BasePart") then d.LocalTransparencyModifier = 0 end end
			c.Parent = workspace
			table.insert(bits, c)
		end
	end
	local t0 = os.clock()
	while os.clock() - t0 < 0.72 do
		local u = (os.clock() - t0) / 0.72
		for i, c in bits do
			local a = i / #bits * math.pi * 2 + u * u * 11
			c:PivotTo(CFrame.new(b.Position + Vector3.new(math.cos(a), 0.4 * math.sin(a * 2), math.sin(a)) * 9 * (1 - u * u)) * CFrame.Angles(0, a * 2, u * 5))
		end
		task.wait()
	end
	for _, c in bits do c:Destroy() end
end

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
		local s: any = { m = m, button = button, base = button:GetPivot(), keys = {}, time = m:GetAttribute("Time") or 20, close = true, left = 0, n = 0, down = 0, tick = 0, done = false, banana = Lock.find(m, m:GetAttribute("Banana") :: any), keepAlive = false, loot = LOOT[m:GetAttribute("Loot") or "Banana"] }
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
			F.callout(string.find(s.loot.get, "%%d") and (s.loot.get):format(#s.keys) or s.loot.get, Color3.fromHex("FFD43F"))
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
			local at = k.base * s.loot.move(s.time - s.left, i)
			if k.model then k.model:PivotTo(at) end
			if root and (root.Position - at.Position).Magnitude < (if Juice.wideReach then 9 else REACH) then
				show(k, false)
				s.n += 1
				Sfx.playScale(s.n * 2)
				Juice.burst("banana", at.Position)
			end
		end
		local slots = {}
		for i = 1, #s.keys do slots[i] = { text = s.loot.icon, on = i <= s.n } end
		Card.show(s, s.loot.card, slots, s.left / s.time)
		if s.n >= #s.keys then
			stop(s, true)
			if s.banana and s.banana:GetAttribute("Locked") then task.delay(if (s.banana.Position - s.base.Position).Magnitude > 30 then 0.75 else 0, gather, s) end -- a far one: the film looks at the stopwatch first
			Lock.free(s.banana, "TRIAL CLEARED!", s.base.Position)
		elseif s.left <= 0 then
			stop(s, false)
			Sfx.cue("nope")
			F.callout("TOO SLOW! STOMP IT AGAIN", Color3.fromHex("FF7A70"))
		end
	end,
}
