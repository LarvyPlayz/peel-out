--!strict
-- A geyser you ride (tag "Geyser"). It tells you first: bubbles, a rumble, a few spits. Then a fat twisting column goes up with a mushroom of foam
-- on top, and the foam is a floor: stand on it, walk about on it, jump off it (a jump from the foam is a big one). Come at the column from the
-- side and it sucks you up to the top. It goes down slower than it came up, so you are never dropped.
-- Children: Models "Column" (pivot bottom, built 10 tall), "Crown" (pivot = top of the foam), "Splash", part "Deck" (the floor), "Lid" (opt.).
-- Attributes: Height, Offset, Period / Erupt (s; Erupt = 0: it never stops), Group + Gain: geysers of a group share one pressure. Knock the lid of one
-- shut (run into it) and the others go Gain x higher for each lid that is shut, until it blows open again.
local Players = game:GetService("Players")
local Scripts = script.Parent.Parent
local Juice = require(Scripts:WaitForChild("Juice")) :: any
local Sfx = require(Scripts:WaitForChild("Sfx")) :: any
local UP = Vector3.yAxis
local TELL, RISE, SINK = 0.95, 0.5, 1.1
local LID_OPEN, LID_TIME = math.rad(104), 16
local groups: { [string]: { any } } = {}

-- share of full height at age s of an eruption lasting `len`: up with a swing past the top, down gently
local function shape(age: number, len: number): number
	if age < 0 or age > len then return 0 end
	local up = math.clamp(age / RISE, 0, 1)
	local over = if age > RISE then 1 + 0.12 * math.exp(-3 * (age - RISE)) * math.cos((age - RISE) * 9) else (1 - (1 - up) ^ 3) * 1.12
	local left = math.clamp((len - age) / SINK, 0, 1)
	return over * left * left * (3 - 2 * left)
end
assert(shape(-1, 4) == 0 and shape(4.1, 4) == 0 and math.abs(shape(2.6, 5) - 1) < 0.02 and shape(0.2, 4) > 0.5, "geyser shape")

return {
	tags = { "Geyser" },
	attach = function(m: Instance, _tag: string, _F: any): any
		local column, crown, deck = m:FindFirstChild("Column"), m:FindFirstChild("Crown"), m:FindFirstChild("Deck")
		if not (column and crown and deck and deck:IsA("BasePart")) then return nil end -- a geyser of the old kind in an archived map
		local s: any = { m = m, cf = (m :: Model):GetPivot(), column = {}, crown = crown, splash = m:FindFirstChild("Splash"), deck = deck, lid = m:FindFirstChild("Lid"), height = m:GetAttribute("Height") or 30, offset = m:GetAttribute("Offset") or 0,
			period = m:GetAttribute("Period") or 7, erupt = m:GetAttribute("Erupt") or 4.6, gain = m:GetAttribute("Gain") or 1, group = m:GetAttribute("Group"), h = 0, k = 1, phase = "", shut = 0, lidAt = 1, lidV = 0, seed = math.random() * 6, keepAlive = false, spray = {} }
		for _, p in column:GetDescendants() do if p:IsA("BasePart") then table.insert(s.column, { p = p, size = p.Size, rel = s.cf:ToObjectSpace(p.CFrame) }) end end
		for _, e in m:GetDescendants() do if e:IsA("ParticleEmitter") then table.insert(s.spray, e) end end
		if s.lid then s.hinge = (s.lid :: Model):GetPivot() end
		if s.group then
			local g = groups[s.group]
			if not g or not g[1].m.Parent then g = {} groups[s.group] = g end
			table.insert(g, s)
		end
		Juice.ResetFired.Event:Connect(function() s.shut = 0 end)
		return s
	end,
	step = function(s: any, now: number, dt: number, F: any)
		local root: BasePart? = F.root
		local base: Vector3 = s.cf.Position
		local far = if root then (root.Position - base).Magnitude else 1e4
		-- the lid: open against its hinge, or down on the vent and rattling harder and harder
		local shut = now < s.shut
		if s.lid then
			local goal = if shut then 0 else 1
			s.lidV += ((goal - s.lidAt) * 260 - s.lidV * 17) * math.min(dt, 0.03)
			s.lidAt += s.lidV * math.min(dt, 0.03)
			local left = s.shut - now
			local shake = if shut then (0.02 + 0.1 * math.clamp(1 - left / 5, 0, 1)) * math.abs(math.sin(now * 31)) else 0
			s.lid:PivotTo(s.hinge * CFrame.Angles(LID_OPEN * math.max(0, s.lidAt) + shake, 0, 0))
			if s.was and not shut then
				Sfx.cueAt("pot", base, 1)
				F.puff(base + UP * 3, Color3.fromHex("E6FCFF"), 20)
			end
			s.was = shut
			if not shut and s.lidAt > 0.9 and root then
				local q = (s.hinge :: CFrame):PointToObjectSpace(root.Position) -- the standing lid: run into it from either side
				if math.abs(q.X) < 6 and math.abs(q.Z) < 3.6 and q.Y > -2 and q.Y < 11 then
					s.shut = now + LID_TIME
					Sfx.cueAt("land", base, 1)
					Sfx.cueAt("bricks", base, 0.8)
					Juice.bump(0.5)
					local g = s.group and groups[s.group]
					F.callout(if g then "PRESSURE UP!" else "PLUGGED!", Color3.fromHex("7FF0E0"))
				end
			end
		end
		-- how high the group's pressure lets this one go
		local k = 1
		for _, o in if s.group then groups[s.group] or {} else {} do if o ~= s and now < o.shut then k += s.gain end end
		s.k += (k - s.k) * (1 - math.exp(-3 * dt))
		-- where in its cycle
		local share, phase = 0, "idle"
		if shut then
			share = 0
		elseif s.erupt <= 0 then
			share, phase = 1 + 0.06 * math.sin(now * 1.7 + s.seed), "erupt"
		else
			local age = (now + s.offset) % s.period
			local start = s.period - s.erupt
			share = shape(age - start, s.erupt)
			phase = if age > start then "erupt" elseif age > start - TELL then "tell" else "idle"
		end
		if phase ~= s.phase then
			s.phase = phase
			for _, e in s.spray do e.Enabled = phase ~= "idle" end
			if far < 130 and s.erupt > 0 then
				if phase == "tell" then
					F.sound("swim", base, 0.5, 0.7)
					if far < 24 then Juice.bump(0.25) end
				elseif phase == "erupt" then
					Sfx.cueAt("splash", base, 1.2)
					Sfx.cueAt("whoosh", base, 1)
					if far < 30 then Juice.bump(0.5) end
				end
			end
		end
		local spit = if phase == "tell" then 1.2 + 1.1 * math.abs(math.sin(now * 13)) else 0
		local h = math.max(spit, s.height * s.k * share + 0.35 * math.sin(now * 5 + s.seed) * math.min(share, 1))
		local up = h - s.h
		s.h = h
		local on = h > 0.4
		for _, c in s.column do
			c.p.LocalTransparencyModifier = if on then 0 else 1
			if on then
				local fat = 1 + 0.05 * math.sin(now * 7 + s.seed) + 0.25 * math.clamp(1 - h / 8, 0, 1)
				c.p.Size = Vector3.new(c.size.X * fat, c.size.Y * h / 10, c.size.Z * fat)
				c.p.CFrame = s.cf * CFrame.Angles(0, now * 3.4, 0) * CFrame.new(c.rel.X * fat, c.rel.Y * h / 10, c.rel.Z * fat) * c.rel.Rotation
			end
		end
		local top = s.cf * CFrame.new(0, h + 0.6, 0) * CFrame.Angles(0.04 * math.sin(now * 3.1), now * 0.7, 0.04 * math.cos(now * 2.7))
		s.crown:PivotTo(if on then top else s.cf * CFrame.new(0, -14, 0))
		if s.splash then s.splash:PivotTo(if on then s.cf * CFrame.new(0, 0.6, 0) * CFrame.Angles(0, now * 1.3, 0) else s.cf * CFrame.new(0, -14, 0)) end
		-- the rider
		local deck: BasePart = s.deck
		local solid = h > 5
		if root then
			local d = root.Position - base
			local flat = Vector3.new(d.X, 0, d.Z)
			local standing = solid and F.floor == deck
			if standing then
				F.shift(UP * up)
			elseif solid and flat.Magnitude < 4.6 and d.Y > -2 and d.Y < h - 0.5 and Players.LocalPlayer:GetAttribute("Ride") == nil then -- in the column: up you go
				local v = root.AssemblyLinearVelocity
				root.AssemblyLinearVelocity = Vector3.new(v.X * 0.9 - flat.X * 1.5, math.max(v.Y, 62), v.Z * 0.9 - flat.Z * 1.5)
				s.sucked = now
				solid = false -- nothing to bang your head on
			elseif now - (s.sucked or 0) < 0.35 and flat.Magnitude < 6 and d.Y < h + 3 then
				solid = false
			end
			if s.stood and F.jumped then -- off the foam: the geyser jumps with you
				local v = root.AssemblyLinearVelocity
				F.launch(Vector3.new(v.X * 1.15, 50 + math.clamp(up / math.max(dt, 1e-3), 0, 30) * 0.6, v.Z * 1.15))
				Sfx.cue("dive", 1.3)
				F.puff(root.Position - UP * 2, Color3.fromHex("E6FCFF"), 16)
				Juice.addMove("geyser")
			end
			s.stood = standing
		end
		deck.CanCollide = solid
		deck.CFrame = s.cf * CFrame.new(0, h + 0.2 - deck.Size.X / 2, 0) * CFrame.Angles(0, 0, math.pi / 2)
	end,
}
