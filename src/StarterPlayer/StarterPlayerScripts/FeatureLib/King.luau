--!strict
-- KING PEEL (tag "KingPeel"): the Big Peel himself, sitting in the middle of a slice of banana with everything he stole. His five peels are his arms.
-- Three rounds, each one the same question asked harder: he slams, sweeps and bounces; he spits a Boomer at you (you know those by now); bring it
-- back to him and he goes dizzy and his arms flop down flat: run up one, it throws you over his head, land in the crown. Three crowns and he is
-- what he always was: a banana. Four hearts; losing them starts the round again, not the fight. Everybody fights their own king.
-- Children (placed by tools/w3/BigPeel in his resting pose, pivot = his foot, front -Z): Body, EyeL/R, LidL/R, BrowL/R, Shut, Open, Crown, Small,
-- Arm1..5 { A, B, C }, Boomer1..2 (Boomers with attribute Held). Attributes: Radius (arena), HingeR, HingeY, Seg, Len, Top (y of his head).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Scripts = script.Parent.Parent
local Juice = require(Scripts:WaitForChild("Juice")) :: any
local Sfx = require(Scripts:WaitForChild("Sfx")) :: any
local Pop = require(Scripts:WaitForChild("Pop")) :: any
local Lock = require(Scripts:WaitForChild("BananaLock")) :: any
local Cutaway = require(Scripts:WaitForChild("Cutaway")) :: any
local KevinCam = require(Scripts:WaitForChild("KevinCam")) :: any
local me = Players.LocalPlayer
local UP, ZERO = Vector3.yAxis, Vector3.zero
local rad, clamp = math.rad, math.clamp
local HEARTS, ROUNDS = 4, 3
local PURPLE = Color3.fromHex("6A3FB0")
local IDLE, HIGH, RAISED = { 48, -64, -58 }, { 66, -30, -40 }, { 78, 12, 14 } -- arm poses: pitch of each piece against the one before it
local LINES = {
	wake = { "who let a monkey in.", "do you have an appointment.", "i'm not getting up for this." }, spit = { "here. hold this.", "for you.", "catch." },
	dizzy = { "the room. it is spinning.", "five more minutes.", "who turned that on." }, hurt = { "ow. the CROWN.", "i am calling someone.", "..." },
	lose = { "next.", "pathetic. lovely.", "and stay down there." }, hit = { "ha.", "got you.", "too slow." }, close = { "personal space.", "do you mind.", "off the robe." }, small = { "please tell nobody.", "again? fine. hit reset.", "i was bigger." },
}
local said: { [string]: number } = {}

local function turn(a: number, b: number): number return (b - a + math.pi) % (2 * math.pi) - math.pi end
local function smooth(u: number): number u = clamp(u, 0, 1) return u * u * (3 - 2 * u) end

---------------------------------------------------------------- the card: three crowns to take, four hearts to lose
local gui = Pop.screen("KingCard", 7)
local card = Pop.new("Frame", { Visible = false, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 58), Size = UDim2.fromOffset(300, 96), BackgroundColor3 = Pop.GLASS, BackgroundTransparency = 0.12 }, gui)
Pop.round(card, 20)
Pop.edge(card)
Pop.text(card, "KING PEEL", 24, { Position = UDim2.fromOffset(0, 8), TextColor3 = Pop.GOLD })
local crowns = Pop.text(card, "", 24, { Position = UDim2.fromOffset(0, 34) })
local hearts = Pop.text(card, "", 18, { Position = UDim2.fromOffset(0, 64) })
local fit = Pop.new("UIScale", {}, card)
local function score(s: any)
	fit.Scale = clamp(workspace.CurrentCamera.ViewportSize.Y / 640, 0.7, 1.5)
	crowns.Text = string.rep("👑", ROUNDS - s.round) .. string.rep("💥", s.round)
	hearts.Text = string.rep("❤️", s.hearts) .. string.rep("🖤", HEARTS - s.hearts)
end

local function show(m: Instance?, on: boolean)
	for _, d in if m then m:GetDescendants() else {} do
		if d:IsA("BasePart") then d.LocalTransparencyModifier = if on then 0 else 1 elseif d:IsA("Light") or d:IsA("ParticleEmitter") then (d :: any).Enabled = on end
	end
end
local function say(s: any, kind: string, t: number?)
	local list = (LINES :: any)[kind]
	said[kind] = (said[kind] or 0) % #list + 1
	s.words.Text, s.bubble.Enabled, s.quiet = list[said[kind]], true, os.clock() + (t or 2.2)
	Sfx.cueAt("hover", s.foot, 0.9)
end
local function solid(a: any, on: boolean)
	if a.solid == on then return end
	a.solid = on
	for _, p in a.parts do p.CanCollide, p.CanQuery = on, on end
end
-- which way an arm has to point to point at p
local function bearing(s: any, p: Vector3): number
	local d = s.base:PointToObjectSpace(p)
	return math.atan2(-d.X, -d.Z)
end
local function from(s: any, p: Vector3): (number, number) -- how far out, how high over the floor
	local d = p - s.foot
	return Vector3.new(d.X, 0, d.Z).Magnitude, d.Y
end
local function pose(a: any, p: { number }, rate: number, yaw: number?)
	a.goal, a.rate, a.aim = p, rate, yaw
end

-- the two bunches he keeps for himself: nobody sees them while he is in one piece
local function prizes(s: any, on: boolean)
	for _, key in { "king", "clean" } do
		local b = Lock.find(s.m, key)
		if b then
			b:SetAttribute("Revealed", on)
			Lock.set(b, not on or key == "clean" and not s.clean)
			show(b, on and (key == "king" or s.clean))
			local hl = b:FindFirstChildWhichIsA("Highlight", true)
			if hl then hl.Enabled = on end
		end
	end
end
local function reset(s: any)
	s.visit, s.gone = (s.visit or 0) + 1, nil
	s.mode, s.t, s.round, s.hearts, s.clean, s.act, s.acts = "asleep", 0, 0, HEARTS, true, nil, {}
	s.yaw, s.hop, s.lid, s.brow, s.shout, s.hurtAt, s.bend = 0, 0, 1, 0, false, 0, 0
	for i, a in s.arms do
		pose(a, IDLE, 4)
		a.yaw = rad((i - 1) * 72 + 36)
		solid(a, false)
	end
	for _, m in s.big do show(m, true) end
	show(s.small, false)
	s.wasShout = nil
	for _, w in s.warn do w.Transparency = 1 end
	table.clear(s.waves)
	for _, b in s.stars do show(b, false) end
	s.bubble.Enabled, s.low.Enabled, card.Visible = false, false, false -- the card, not its gui: the map and the films switch guis off and on again
	if s.far then s.far = false Juice.standBack(nil) end
	me:SetAttribute("BossFight", nil)
	prizes(s, false)
	if s.core then s.core.CanCollide = true end
end

---------------------------------------------------------------- getting hurt
local function lose(s: any, F: any)
	s.act, s.acts = nil, {}
	s.mode, s.t, s.hop, s.shout = "pause", 0, 0, false
	table.clear(s.waves)
	for _, w in s.warn do w.Transparency = 1 end
	for _, a in s.arms do
		solid(a, false)
		pose(a, HIGH, 6)
	end
	say(s, "lose", 3)
	local visit = s.visit
	task.spawn(Pop.iris, function() return if F.root then F.root.Position else s.foot end, function()
		if s.visit ~= visit then return nil end -- you left in the middle of it
		local root: BasePart? = F.root
		if root then
			root.AssemblyLinearVelocity = ZERO
			root.CFrame = CFrame.lookAt((s.base * CFrame.new(0, 3.2, 9 - s.radius)).Position, s.foot + UP * 3.2)
			Juice.BounceFired:Fire(ZERO)
		end
		s.hearts = HEARTS
		score(s)
		return function() return if F.root then F.root.Position else s.foot end
	end)
end
local function hurt(s: any, F: any, push: Vector3?)
	if os.clock() < s.hurtAt or s.mode ~= "fight" then return end
	s.hurtAt, s.clean = os.clock() + 1.5, false
	s.hearts -= 1
	score(s)
	Sfx.cue("smash", 1.3)
	Juice.bump(1)
	if push then
		F.launch(push * 40 + UP * 36)
		me:SetAttribute("Pose", "bonk")
		task.delay(0.6, function() if me:GetAttribute("Pose") == "bonk" then me:SetAttribute("Pose", nil) end end)
	end
	if s.hearts <= 0 then lose(s, F) elseif s.hearts < HEARTS then say(s, "hit") end
end
local function outward(s: any, p: Vector3): Vector3
	local d = Vector3.new(p.X - s.foot.X, 0, p.Z - s.foot.Z)
	return if d.Magnitude > 0.1 then d.Unit else Vector3.zAxis
end
-- An arm that hits: down steeply from the shoulder (STEEP), then out along the floor. Right by him there is room under it, but see "close" in step.
local STEEP = rad(60)
local function slap(s: any): { number } return { -60, 60 - math.deg(s.lie), math.deg(s.lie) } end
-- is it where you are?
local function struck(s: any, a: any, root: BasePart, wide: number): boolean
	local r, y = from(s, root.Position)
	local off = turn(a.yaw, bearing(s, root.Position))
	if r < s.elbow or r > s.tip + 2 or math.abs(off) > math.pi / 2 or math.abs(math.sin(off)) * r > wide then return false end
	local h = math.max(1.2, s.hingeY - math.sin(STEEP) * s.seg - math.tan(s.lie) * (r - s.elbow)) -- how high it is there
	return y - 3 < h + 1.4 and y + 2.6 > h - 2.4
end

---------------------------------------------------------------- what he does. Each is made once and called every frame with its own clock; true = done
local function flat(s: any): { number } return { -math.deg(s.slope), 0, 0 } end
local function slam(s: any, n: number, tell: number): any
	local arms: { any }, hitYet, done = {}, false, false
	return function(t: number, dt: number, F: any): boolean
		local root: BasePart = F.root
		if #arms == 0 then -- the arm nearest to you, and its neighbours
			local want = bearing(s, root.Position)
			for k = 1, n do
				local yaw = want + rad((if k % 2 == 0 then 1 else -1) * (k // 2) * 34)
				local best: any, d = nil, math.huge
				for _, a in s.arms do
					if not table.find(arms, a) and math.abs(turn(a.yaw, yaw)) < d then best, d = a, math.abs(turn(a.yaw, yaw)) end
				end
				arms[k] = best
				best.off = yaw - want
				pose(best, RAISED, 8, yaw)
			end
			s.want = want
			Sfx.cueAt("whoosh", s.foot + UP * 30, 1.2)
		end
		if t < tell then
			if t < tell - 0.34 then s.want += clamp(turn(s.want, bearing(s, root.Position)), -2.4 * dt, 2.4 * dt) end -- he aims, then he commits: that is when you move
			for k, a in arms do
				a.aim = s.want + a.off
				local w = s.warn[k]
				w.CFrame = s.base * CFrame.Angles(0, a.aim, 0) * CFrame.new(0, 0.25, -(s.elbow + s.tip) / 2)
				w.Transparency = 0.82 - 0.45 * (t / tell) - (if t > tell - 0.34 then 0.2 else 0)
			end
			return false
		end
		if not hitYet then
			for k, a in arms do
				if a.rate ~= 30 then pose(a, slap(s), 30, a.aim) end
				s.warn[k].Transparency = 1
			end
			if t < tell + 0.12 then return false end
			hitYet = true
			Sfx.cueAt("boom", root.Position, 1)
			Juice.bump(0.8)
			local away = outward(s, root.Position)
			for _, a in arms do
				a.yaw = a.aim
				for q = 1, 4 do F.puff((s.base * CFrame.Angles(0, a.yaw, 0) * CFrame.new(0, 1, -s.tip * (0.35 + q * 0.16))).Position, Color3.fromHex("FFF1C9"), 8) end
				if struck(s, a, root, 8.2) then hurt(s, F, (away + away:Cross(UP) * 0.7).Unit) end
				if s.mode ~= "fight" then return true end -- that was the last heart
			end
			return false
		end
		if t > tell + 0.24 and t < tell + 1.5 then for _, a in arms do solid(a, true) end end
		if t > tell + 1.5 and not done then -- standing on it when he takes it back: up you go
			done = true
			for _, a in arms do
				if F.floor and F.floor:IsDescendantOf(a.m) then
					local r = from(s, root.Position)
					F.launch(-outward(s, root.Position) * (r / 1.75) + UP * 108)
					Sfx.cue("boing", 0.8)
					F.callout("HE THREW YOU. RUDE", Color3.fromHex("FFD43F"))
				end
				solid(a, false)
				pose(a, IDLE, 5)
			end
		end
		return t > tell + 1.75
	end
end
local function sweep(s: any, n: number, dir: number, speed: number): any
	local arms: { any } = {}
	return function(t: number, dt: number, F: any): boolean
		if #arms == 0 then
			for _, a in s.arms do pose(a, HIGH, 6) end
			local at = bearing(s, F.root.Position) - dir * rad(95) -- it starts beside you: you see it coming
			for k = 1, n do
				local a = s.arms[(k - 1) * 2 + 1]
				arms[k] = a
				pose(a, slap(s), 7, at + (k - 1) * math.pi * 2 / n)
			end
			s.shout = true
			Sfx.cueAt("rattle", s.foot, 1.2)
		end
		if t < 0.95 then return false end
		if s.shout then
			s.shout = false
			Sfx.cueAt("whoosh", s.foot, 1.4)
		end
		local k = smooth((t - 0.95) / 0.5)
		for _, a in arms do
			a.aim += dir * speed * k * dt
			a.yaw = a.aim
			if struck(s, a, F.root, 6.4) then hurt(s, F, (outward(s, F.root.Position) * 0.7 + CFrame.Angles(0, a.yaw + dir * math.pi / 2, 0).LookVector).Unit) end
			if s.mode ~= "fight" then return true end
		end
		if t > 0.95 + 2 * math.pi * (if n > 1 then 0.8 else 1.1) / speed then
			for _, a in s.arms do pose(a, IDLE, 5) end
			return true
		end
		return false
	end
end
local BEAT = 1.15 -- one hop: down, up, and land at 1.05
local function quake(s: any, rings: number): any
	local landed = 0
	local hit: { [number]: boolean } = {}
	return function(t: number, _dt: number, F: any): boolean
		local i = math.floor(t / BEAT)
		local u = t - i * BEAT
		s.hop = if i >= rings or u > 1.05 then 0 elseif u < 0.45 then -5 * math.sin(u / 0.45 * math.pi / 2) else -5 * (1 - clamp((u - 0.45) / 0.1, 0, 1)) + 15 * math.sin((u - 0.45) / 0.6 * math.pi)
		if landed < rings and t > landed * BEAT + 1.05 then
			landed += 1
			s.waves[landed] = s.clock
			Sfx.cueAt("boom", s.foot, 1.2)
			Juice.bump(1)
		end
		for k, at in s.waves do
			local R = s.hingeR + (s.clock - at) * 33
			if R > s.radius + 3 then s.waves[k] = nil continue end
			local r, y = from(s, F.root.Position)
			if math.abs(r - R) < 2 and y < 4.6 and not hit[k] then
				hit[k] = true
				hurt(s, F, outward(s, F.root.Position) * 0.55)
			end
		end
		return landed >= rings and next(s.waves) == nil
	end
end
local function spit(s: any, n: number): any
	local thrown = false
	return function(t: number, _dt: number, F: any): boolean
		s.shout = t > 0.25 and t < 1.1
		if not thrown and t > 0.75 then
			thrown = true
			say(s, "spit")
			Sfx.cueAt("burst", s.foot, 1)
			F.shared.throw = F.shared.throw or {}
			local yaw = bearing(s, F.root.Position)
			for k = 1, n do
				local a = yaw + (if n > 1 then rad(26) * (k * 2 - 3) else 0)
				F.shared.throw[s.boomers[k]] = { (s.body * CFrame.new(0, s.top * 0.62, -s.hingeR)).Position, (s.base * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -s.radius * 0.6)).Position }
			end
			if not s.told then
				s.told = true
				F.callout("IT FOLLOWS YOU. BRING IT BACK TO HIM", Color3.fromHex("FF9469"))
			end
		end
		local out = false
		for k = 1, n do if not s.boomers[k]:GetAttribute("Resting") then out = true end end
		return t > 2.2 and not out or t > 17
	end
end

local function plan(s: any)
	local r = s.round
	s.acts = if r == 0 then { slam(s, 1, 1.25), slam(s, 1, 1.1), spit(s, 1) }
		elseif r == 1 then { sweep(s, 1, 1, rad(96)), slam(s, 3, 1.15), sweep(s, 1, -1, rad(104)), spit(s, 1) }
		else { quake(s, 2), slam(s, 1, 0.85), slam(s, 1, 0.75), slam(s, 3, 1), sweep(s, 2, if math.random() < 0.5 then 1 else -1, rad(92)), spit(s, 2) }
	s.act, s.at = nil, 0
end

---------------------------------------------------------------- dizzy, hit, and what becomes of him
local function dizzy(s: any, F: any)
	s.mode, s.t, s.act, s.acts, s.shout, s.hop = "dizzy", 0, nil, {}, true, 0
	table.clear(s.waves)
	for _, w in s.warn do w.Transparency = 1 end
	for i, a in s.arms do pose(a, flat(s), 9, s.yaw + rad((i - 1) * 72 + 36)) end
	say(s, "dizzy", 3)
	Sfx.cueAt("slip", s.foot, 1.3)
	for _, b in s.stars do show(b, true) end
	F.callout(if s.round == 0 then "HE'S DIZZY! RUN UP AN ARM, LAND IN THE CROWN" else "UP AN ARM! INTO THE CROWN!", Color3.fromHex("FFD43F"))
end
local function wakeUp(s: any)
	s.mode, s.t, s.shout = "fight", 0, false
	for _, a in s.arms do
		solid(a, false)
		pose(a, IDLE, 5)
	end
	for _, b in s.stars do show(b, false) end
	plan(s)
end
-- the air goes out of him: a banana-sized king, round the arena and back down to earth
local function finale(s: any, F: any)
	s.mode, s.t = "over", 0
	local visit = s.visit -- a reset or another world in the middle of it: the film stops and nothing is given
	card.Visible = false
	me:SetAttribute("BossFight", nil)
	for _, b in s.stars do show(b, false) end
	local home = s.base
	local head = s.foot + UP * s.top * 0.8
	local at = head
	Cutaway.play(function(setView: any, g: any)
		Cutaway.bars(g)
		local front = s.base * CFrame.Angles(0, s.yaw, 0)
		setView(function(t: number) return CFrame.lookAt((front * CFrame.new(6, s.top * 0.75, -s.top * 1.15 + t * 5)).Position, head), 46 end)
		s.words.Text, s.bubble.Enabled, s.quiet = "oh.", true, math.huge
		Cutaway.wait(1.2)
		s.bubble.Enabled = false
		for i = 1, 10 do
			s.shake = i / 10
			Sfx.cue("tick", 0.8 + i * 0.08)
			Cutaway.wait(0.07)
		end
		s.shake = 0
		if s.visit ~= visit then return end
		s.gone = true
		if s.core then s.core.CanCollide = false end
		for _, m in s.big do show(m, false) end
		show(s.small, true)
		Sfx.cue("burst")
		Sfx.cue("boom", 1.2)
		Pop.confetti(0.5, 0.4, 70)
		for i = 1, 6 do F.puff(head + Vector3.new(math.cos(i) * 9, (i % 3) * 9 - 12, math.sin(i) * 9), Color3.fromHex("FFE27A"), 16) end
		-- pffffffft
		local t0, puffAt = os.clock(), 0
		local far = (s.base * CFrame.new(0, s.top * 0.55, s.radius * -1.35)).Position
		setView(function() return CFrame.lookAt(far, at:Lerp(s.foot + UP * 14, 0.35)), 60 end)
		while os.clock() - t0 < 2.7 and not Cutaway.skipped() and s.visit == visit do
			local u = (os.clock() - t0) / 2.7
			local a, r = u * 21 + math.sin(u * 13) * 1.4, (1 - u) * s.radius * 0.75
			local p = s.foot + Vector3.new(math.cos(a) * r, 5 + (1 - u) * (s.top * 0.7) + math.sin(u * 37) * 7 * (1 - u), math.sin(a) * r)
			s.small:ScaleTo(math.max(1, 7 * (1 - u) ^ 0.8))
			s.small:PivotTo(CFrame.lookAt(p, p + (p - at) + Vector3.new(0.01, 0, 0)) * CFrame.Angles(rad(-90), u * 60, 0))
			at = p
			if os.clock() > puffAt then
				puffAt = os.clock() + 0.09
				F.puff(p, Color3.fromHex("FFF6DC"), 2)
				Sfx.cue("slip", 1.2 + u * 1.6, 0.35)
			end
			task.wait()
		end
		if s.visit ~= visit then return end
		s.small:ScaleTo(1)
		s.small:PivotTo(home)
		Sfx.cue("pot")
		if F.root then F.root.CFrame = CFrame.lookAt((home * CFrame.new(-5, 3.2, -16)).Position, s.foot + UP * 3.2) end
		-- and there he is
		setView(function(t: number) return CFrame.lookAt((home * CFrame.new(2.4, 3.2, -10 + t * 0.9)).Position, s.foot + UP * 2.3), 40 end)
		Cutaway.wait(0.9)
		s.lowWords.Text, s.low.Enabled = LINES.small[1], true
		Sfx.cue("hover", 1.6)
		KevinCam.show(g, "look")
		Cutaway.wait(1.3)
		KevinCam.say("boss")
		Cutaway.wait(1.9)
	end)
	if s.visit ~= visit then return end
	s.small:ScaleTo(1)
	s.small:PivotTo(home)
	s.mode, s.far = "small", false
	Juice.standBack(nil)
	Juice.addMove("king")
	prizes(s, true)
	Sfx.cue("unlock")
	F.callout(if s.clean then "EVERY LAST BANANA. AND NOT A SCRATCH" else "EVERY LAST BANANA, BACK", Color3.fromHex("FFD43F"))
end
local function crowned(s: any, F: any)
	s.round += 1
	score(s)
	Sfx.cue("smash", 0.7)
	Sfx.cue("boing", 0.6)
	Juice.bump(1.4)
	F.puff(F.root.Position, Color3.fromHex("FFE27A"), 40)
	for _, a in s.arms do
		solid(a, false)
		pose(a, RAISED, 12)
	end
	for _, b in s.stars do show(b, false) end
	s.bend = os.clock()
	if s.round >= ROUNDS then task.spawn(finale, s, F) return end
	F.launch(outward(s, F.root.Position) * 34 + UP * 44)
	s.mode, s.t, s.shout = "ouch", 0, true
	say(s, "hurt", 2.6)
end

local function wake(s: any)
	local visit = s.visit
	s.mode, s.t = "waking", 0
	task.spawn(function()
		Cutaway.look(s.foot + UP * s.top * 0.68, { dist = 112, view = s.base.LookVector + Vector3.new(0.12, 0.02, 0), without = { s.m }, kind = "king", color = PURPLE }, "KING PEEL", function()
			if s.visit ~= visit then return end
			s.mode = "woken"
			say(s, "wake", 3)
			Sfx.cue("bricks", 0.7)
		end)
		if s.mode ~= "woken" then return end
		s.mode, s.t = "fight", 0
		card.Visible = true
		me:SetAttribute("BossFight", true)
		score(s)
		s.far = true
		Juice.standBack(21)
		plan(s)
	end)
end

return {
	tags = { "KingPeel" },
	attach = function(m: Instance, _tag: string, F: any): any
		local model = m :: Model
		local base = model:GetPivot()
		local function num(n: string): number return m:GetAttribute(n) :: number end
		local s: any = { m = m, base = base, body = base, foot = base.Position, radius = num("Radius"), hingeR = num("HingeR"), hingeY = num("HingeY"), seg = num("Seg"), len = num("Len"), top = num("Top"),
			arms = {}, big = {}, rel = {}, warn = {}, wave = {}, waves = {}, stars = {}, boomers = {}, film = true, shake = 0, clock = 0 }
		s.slope = math.asin((s.hingeY - 1) / s.len)
		-- the same three pieces as slap() lays them: where the elbow is, how gently the second one comes down, where the tip lands
		s.elbow = s.hingeR + math.cos(STEEP) * s.seg
		s.lie = math.asin((s.hingeY - math.sin(STEEP) * s.seg - 1.2) / s.seg)
		s.tip = s.elbow + math.cos(s.lie) * s.seg + s.len - 2 * s.seg
		for _, n in { "Body", "EyeL", "EyeR", "LidL", "LidR", "BrowL", "BrowR", "Shut", "Open", "Crown" } do
			local p = m:WaitForChild(n, 10) :: Model
			s.rel[n] = base:ToObjectSpace(p:GetPivot())
			s[n] = p
			table.insert(s.big, p)
		end
		for i = 1, 5 do
			local a = m:WaitForChild("Arm" .. i, 10) :: Model
			local parts = {}
			for _, d in a:GetDescendants() do if d:IsA("BasePart") then table.insert(parts, d) end end
			s.arms[i] = { m = a, A = a:WaitForChild("A"), B = a:WaitForChild("B"), C = a:WaitForChild("C"), parts = parts, yaw = 0, cur = table.clone(IDLE), goal = IDLE, rate = 4, solid = true }
			table.insert(s.big, a)
		end
		s.small = m:WaitForChild("Small", 10)
		s.core = m:WaitForChild("KingCore", 10)
		for i = 1, 2 do s.boomers[i] = m:WaitForChild("Boomer" .. i, 10) end
		local function ghost(name: string, size: Vector3, color: Color3, shape: Enum.PartType?): Part
			local p = Instance.new("Part")
			p.Shape, p.Name, p.Size, p.Color, p.Material = shape or Enum.PartType.Block, name, size, color, Enum.Material.Neon
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency, p.Parent = true, false, false, false, false, 1, m
			return p
		end
		for i = 1, 3 do s.warn[i] = ghost("Warn", Vector3.new(14.5, 0.3, s.tip - s.elbow), PURPLE) end
		for i = 1, 72 do
			s.wave[i] = ghost("Wave", Vector3.one * 4, Color3.fromHex("FFF1C9"), Enum.PartType.Ball)
			s.wave[i].Material = Enum.Material.SmoothPlastic
		end
		for i = 1, 3 do
			local b = ReplicatedStorage.Assets.StarBit:Clone()
			for _, d in b:GetDescendants() do if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false end end
			b:ScaleTo(b:GetScale() * 2)
			b.Parent = m
			s.stars[i] = b
		end
		local function bubble(y: number, side: number): (any, any)
			local post = Instance.new("Attachment")
			post.WorldPosition, post.Parent = s.foot + UP * y, workspace.Terrain
			local b = Pop.new("BillboardGui", { Name = "PopKingSays", Adornee = post, Size = UDim2.fromOffset(420, 60), AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 400, ResetOnSpawn = false, Enabled = false, StudsOffset = Vector3.new(side, 0, 0) }, (me :: any).PlayerGui)
			local f = Pop.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(0, 48), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Pop.CREAM }, b)
			Pop.round(f, 18)
			Pop.new("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }, f)
			return b, Pop.text(f, "", 24, { Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X, TextColor3 = Pop.GLASS })
		end
		s.bubble, s.words = bubble(s.top * 0.72, 24)
		s.low, s.lowWords = bubble(8, 0)
		-- Boomer asks these: is it near enough to him, and it went off
		F.shared.king = {
			near = function(p: Vector3): boolean
				local r, y = from(s, p)
				return s.mode == "fight" and r < s.hingeR + 12 and y > -4 and y < 30
			end,
			over = function(): boolean return s.mode ~= "fight" end, -- no bombs while he is talking
			blast = function(p: Vector3)
				if s.mode == "fight" and (from(s, p)) < s.hingeR + 16 then dizzy(s, F) end
			end,
		}
		reset(s)
		local function again() reset(s) end
		me:GetAttributeChangedSignal("InCourse"):Connect(again)
		Juice.ResetFired.Event:Connect(again)
		return s
	end,
	step = function(s: any, now: number, dt: number, F: any)
		local root: BasePart? = F.root
		local held = me:GetAttribute("Cutscene") == true
		if root and not held then
			s.t += dt
			s.clock += dt -- his own: it stops while you look at the map
			local r, y = from(s, root.Position)
			if s.mode == "asleep" then
				if r < s.radius - 3 and y > -1 and y < 12 and F.floor and not Cutaway.racing() then wake(s) end
			elseif s.mode == "fight" then
				if y > -2 then
					s.fell = false
				elseif y < -22 and not s.fell then -- off the edge: it costs a heart, the rescue brings you back
					s.fell = true
					hurt(s, F, nil)
				end
				local calm = s.boomers[1]:GetAttribute("Resting") and s.boomers[2]:GetAttribute("Resting")
				s.close = if calm and r < 28 and y < 12 then (s.close or 0) + dt else 0 -- hiding under his chin is no answer, unless you bring him something
				if s.close > 1.5 then
					s.close = 0
					F.launch(outward(s, root.Position) * 44 + UP * 28)
					say(s, "close")
					Sfx.cue("boing", 0.9)
				end
				if not s.act then
					s.act, s.at = table.remove(s.acts, 1), 0
					if not s.act then plan(s) end
				else
					s.at += dt
					if s.act(s.at, dt, F) and s.mode == "fight" then s.act = nil end
				end
				if y > s.top - 4 and y < s.top + 12 and r < 10 and root.AssemblyLinearVelocity.Y < 0 then -- his head, before he is dizzy: no
					F.launch(outward(s, root.Position) * 36 + UP * 40, "Trampoline")
				end
			elseif s.mode == "dizzy" then
				if s.t > 0.35 then for _, a in s.arms do solid(a, true) end end
				if F.floor and y > s.hingeY - 2 and y < s.hingeY + 9 and r < s.hingeR + 9 then
					F.launch(-outward(s, root.Position) * 10 + UP * 84)
					Sfx.cue("boing", 0.75)
				elseif y > s.top - 3 and y < s.top + 13 and r < 11.5 and root.AssemblyLinearVelocity.Y < 0 then
					crowned(s, F)
				elseif s.t > 10 - s.round then
					wakeUp(s)
				end
			elseif s.mode == "ouch" then
				if s.t > 1.9 then wakeUp(s) end
			elseif s.mode == "pause" then
				if s.t > 2 then wakeUp(s) end
			elseif s.mode == "small" then
				if r < 12 and not s.low.Enabled then
					said.small = (said.small or 0) % #LINES.small + 1
					s.lowWords.Text = LINES.small[said.small]
					Sfx.cueAt("hover", s.foot, 1)
				end
				s.low.Enabled = r < 12
			end
			if s.mode ~= "asleep" and s.mode ~= "small" and s.mode ~= "over" and r > s.radius * 2.1 then
				reset(s)
			end
		end
		if s.bubble.Enabled and os.clock() > s.quiet then s.bubble.Enabled = false end
		if s.gone then
			if s.mode == "small" and root then -- he looks up at you. That is new for him
				s.small:PivotTo(s.base * CFrame.Angles(0, bearing(s, root.Position), 0) * CFrame.Angles(0, 0, 0.04 * math.sin(now * 23)))
			end
			return
		end

		-- the body
		if root and s.mode ~= "dizzy" and s.mode ~= "asleep" then s.yaw += clamp(turn(s.yaw, bearing(s, root.Position)), -1.5 * dt, 1.5 * dt) end
		local sway = if s.mode == "dizzy" then CFrame.Angles(0.09 * math.sin(now * 3.1), 0, 0.12 * math.cos(now * 2.6)) else CFrame.Angles(0.012 * math.sin(now * 1.4), 0, 0.02 * math.sin(now * 0.9))
		local dent = math.exp(-4 * (os.clock() - s.bend)) * math.cos((os.clock() - s.bend) * 16)
		s.body = s.base * CFrame.new(0, s.hop - 3.5 * dent + (if s.mode == "dizzy" then -2 else 0.35 * math.sin(now * 1.6)), 0) * CFrame.Angles(0, s.yaw, 0) * sway * CFrame.Angles(0, 0, s.shake * 0.12 * math.sin(now * 60))
		local lidWant, browWant = 0.35, 0
		if s.mode == "asleep" or s.mode == "waking" then lidWant = 1 elseif s.mode == "dizzy" or s.mode == "ouch" or s.mode == "over" then lidWant, browWant = 0, 1 elseif s.mode == "fight" then lidWant, browWant = 0.22 + 0.06 * s.round, -0.35 - 0.3 * s.round end
		if now % 3.7 < 0.12 and s.mode ~= "dizzy" then lidWant = 1 end
		s.lid += (lidWant - s.lid) * (1 - math.exp(-14 * dt))
		s.brow += (browWant - s.brow) * (1 - math.exp(-8 * dt))
		local function put(n: string, extra: CFrame?) s[n]:PivotTo(s.body * s.rel[n] * (extra or CFrame.identity)) end
		put("Body")
		local eyeTo = CFrame.identity
		if s.mode == "dizzy" then
			eyeTo = CFrame.Angles(0.5 * math.sin(now * 9), 0.5 * math.cos(now * 9), 0)
		elseif root and s.mode ~= "asleep" then
			local l = (s.body * CFrame.new(0, s.top * 0.8, 0)):PointToObjectSpace(root.Position)
			eyeTo = CFrame.Angles(clamp(math.atan2(l.Y, Vector3.new(l.X, 0, l.Z).Magnitude), -0.5, 0.35), clamp(math.atan2(-l.X, -l.Z), -0.5, 0.5), 0)
		end
		for _, side in { "L", "R" } do
			local k = if side == "L" then -1 else 1
			put("Eye" .. side, if s.mode == "dizzy" and k < 0 then eyeTo:Inverse() else eyeTo)
			put("Lid" .. side, CFrame.Angles(rad(32 - 112 * s.lid), 0, 0))
			put("Brow" .. side, CFrame.new(0, 1.6 * s.brow, 0) * CFrame.Angles(0, 0, k * rad(-17) * s.brow))
		end
		put("Shut")
		put("Open")
		if s.wasShout ~= s.shout then
			s.wasShout = s.shout
			show(s.Shut, not s.shout)
			show(s.Open, s.shout)
		end
		put("Crown", CFrame.new(0, 2.2 * math.max(0, dent), 0) * CFrame.Angles(rad(5) * s.round, 0, rad(-7) * s.round))

		-- the arms
		for i, a in s.arms do
			if a.solid and a.still then continue end -- lying flat and solid: nothing moves under your feet
			a.still = a.solid
			local e = if a.solid then 1 else 1 - math.exp(-a.rate * dt)
			for q = 1, 3 do
				local wave = if a.solid or a.rate >= 12 then 0 else (3 + q) * math.sin(now * (1.5 + i * 0.13) + i * 1.9 - q * 0.8)
				a.cur[q] += (a.goal[q] + wave - a.cur[q]) * e
			end
			a.yaw += turn(a.yaw, a.aim or s.yaw + rad((i - 1) * 72 + 36)) * (if a.aim then 1 - math.exp(-math.max(a.rate, 9) * dt) else 1 - math.exp(-3 * dt))
			local c = s.base * CFrame.new(0, s.hop, 0) * CFrame.Angles(0, a.yaw, 0) * CFrame.new(0, s.hingeY, -s.hingeR) * CFrame.Angles(rad(a.cur[1]), 0, 0)
			a.A:PivotTo(c)
			c *= CFrame.new(0, 0, -s.seg) * CFrame.Angles(rad(a.cur[2]), 0, 0)
			a.B:PivotTo(c)
			c *= CFrame.new(0, 0, -s.seg) * CFrame.Angles(rad(a.cur[3]), 0, 0)
			a.C:PivotTo(c)
		end

		-- the waves he makes, and the stars he sees
		local n = 0
		for _, t0 in s.waves do
			local R = s.hingeR + (s.clock - t0) * 33
			for q = 1, 36 do
				n += 1
				local w = s.wave[n]
				if not w then break end
				local ang = q / 36 * 2 * math.pi
				w.Transparency, w.Size = if R < s.radius then 0 else 1, Vector3.one * (3.4 + R * 0.075)
				w.CFrame = s.base * CFrame.new(math.cos(ang) * R, 0.2 + 0.5 * math.sin(q * 2.4), math.sin(ang) * R)
			end
		end
		for q = n + 1, #s.wave do if s.wave[q].Transparency < 1 then s.wave[q].Transparency = 1 end end
		if s.mode == "dizzy" then
			for i, b in s.stars do
				local a = now * 3.4 + i * 2.1
				b:PivotTo(s.base * CFrame.new(math.cos(a) * 15, s.top + 9 + math.sin(now * 5 + i) * 1.4, math.sin(a) * 15) * CFrame.Angles(0, now * 4, 0.3))
			end
		end
	end,
}
