--!strict
-- Little puzzles that guard a banana (tag "Puzzle"). The map builds the props; this listens to the invisible key boxes laid over them.
-- Children "Key*" are box parts with attribute N. Attributes of the model:
--   Banana   the banana it frees                       Done     what it shouts when solved
--   Kind     "All": touch Need different keys          "Order": touch them in the order of Sequence ("1,2,2,3")
--            "Smash": break every Smash child
--   Window   s: all of it within this long             AirOnly  standing on anything else starts it over
--   Letters  spelled out on the card as you go ("PEEL") Take    a key's own props vanish when it is taken
--   Door     (instead of Banana) name of a model of the map that rolls out of the way: attribute Slide of that model = where to (Vector3)
--   Card     name on the puzzle card                   Icon     what its slots show           Near  how close the card appears (34)
-- A key's colour shows while it is lit. Everything starts over on a restart, like the rest of a run.
local Players = game:GetService("Players")
local Scripts = script.Parent.Parent
local Juice = require(Scripts:WaitForChild("Juice")) :: any
local Sfx = require(Scripts:WaitForChild("Sfx")) :: any
local Lock = require(Scripts:WaitForChild("BananaLock")) :: any
local Smash = require(script.Parent:WaitForChild("Smash")) :: any
local Card = require(Scripts:WaitForChild("PuzzleCard")) :: any
local Cutaway = require(Scripts:WaitForChild("Cutaway")) :: any

type Key = { part: BasePart, n: number, lit: boolean, inside: boolean, shown: number }
type State = { m: Model, kind: string, banana: BasePart?, keys: { Key }, need: number, order: { number }, at: number, count: number, first: number, solved: boolean, off: number, crates: { [Instance]: boolean }, keepAlive: boolean, close: boolean? }
local LIT, REACH = 0.35, 0.7

local function paint(s: State, k: Key, on: boolean)
	k.lit = on
	k.part.Transparency = if on and not s.m:GetAttribute("Take") then LIT else 1
	if s.m:GetAttribute("Take") then
		for _, d in k.part:GetDescendants() do
			if d:IsA("BasePart") then d.LocalTransparencyModifier = if on then 1 else 0
			elseif d:IsA("ParticleEmitter") then d.Enabled = not on end
		end
	end
end

local doors: { [Model]: { home: CFrame, solid: { BasePart } } } = {}
local function slide(door: Model, u: number)
	local d = doors[door]
	if not d then
		d = { home = door:GetPivot(), solid = {} }
		for _, p in door:GetDescendants() do if p:IsA("BasePart") and p.CanCollide then table.insert(d.solid, p) end end
		doors[door] = d
	end
	local by = (door:GetAttribute("Slide") or Vector3.new(0, -20, 0)) :: Vector3
	door:PivotTo((d.home + by * u) * CFrame.Angles(0, 0, u * 2.6))
	for _, p in d.solid do p.CanCollide = u < 0.3 end
end
local function doorOf(s: State): Model?
	local name, map = s.m:GetAttribute("Door"), Lock.mapOf(s.m)
	return if typeof(name) == "string" and map then map:FindFirstChild(name, true) :: Model? else nil
end
local function openDoor(s: State, door: Model)
	local view = door:GetAttribute("View")
	task.spawn(Cutaway.look, door:GetPivot().Position, { without = { door }, dist = 46, view = if typeof(view) == "Vector3" then view else nil, color = Color3.fromHex("7FF0E0") }, tostring(s.m:GetAttribute("Done") or "OPEN!"), function()
		Sfx.cue("bricks", 0.6)
		Sfx.cue("unlock")
		task.spawn(function()
			local t0 = os.clock()
			while os.clock() - t0 < 1.3 and s.solved do
				local u = (os.clock() - t0) / 1.3
				slide(door, u * u * (3 - 2 * u))
				task.wait()
			end
			if s.solved then slide(door, 1) end
		end)
	end)
end

local function reset(s: State)
	s.at, s.count, s.solved, s.off = 1, 0, false, 0
	local door = doorOf(s)
	if door then slide(door, 0) end
	for _, k in s.keys do paint(s, k, false) end
	table.clear(s.crates)
	Lock.set(s.banana, true)
end

local function fail(s: State)
	if s.count == 0 then return end
	s.at, s.count = 1, 0
	for _, k in s.keys do paint(s, k, false) end
	Sfx.cue("nope")
end

local function progress(s: State, F: any, pos: Vector3)
	Sfx.playScale(math.min(s.count, 7))
	F.puff(pos, Color3.fromHex("FFE7A0"), 6)
	if s.count >= s.need then
		s.solved = true
		local door = doorOf(s)
		if door then openDoor(s, door) else Lock.free(s.banana, tostring(s.m:GetAttribute("Done") or "UNLOCKED!"), s.m:GetPivot().Position) end
	end
end

-- the card: one slot per thing to do
local function card(s: State, now: number, near: boolean)
	local b = s.banana
	if s.solved or not near or b and b:GetAttribute("Ghost") then
		if Card.owner() == s then Card.hide(s) end
		return
	end
	local who = Card.owner()
	if who and who ~= s and (who.close or not s.close) then return end -- the one you are standing at goes first (a running Trial always is)
	local letters, icon = s.m:GetAttribute("Letters"), tostring(s.m:GetAttribute("Icon") or "⭐")
	local slots = {}
	for i = 1, s.need do
		local on = i <= s.count
		slots[i] = { text = if typeof(letters) == "string" then (if on then string.sub(letters, i, i) else "") else icon, on = on, color = if s.kind == "Order" or letters then nil else Color3.fromHex("5BF2DA") }
	end
	local window = tonumber(s.m:GetAttribute("Window"))
	Card.show(s, tostring(s.m:GetAttribute("Card") or ""), slots, if window and s.count > 0 and not s.solved then 1 - (now - s.first) / window else nil)
end

return {
	tags = { "Puzzle" },
	attach = function(m: Instance, _tag: string, F: any): any
		assert(m:IsA("Model"), "Puzzle must be a Model")
		local order = {}
		for _, n in string.split(tostring(m:GetAttribute("Sequence") or ""), ",") do table.insert(order, tonumber(n)) end
		local s: State = { m = m, kind = tostring(m:GetAttribute("Kind") or "All"), banana = Lock.find(m, m:GetAttribute("Banana") :: any), keys = {}, need = 0, order = order, at = 1, count = 0, first = 0, solved = false, off = 0, crates = {}, keepAlive = true } -- its keys may lie further apart than features are stepped (the pearls)
		local total = 0
		for _, c in m:GetDescendants() do
			if c:IsA("BasePart") and string.sub(c.Name, 1, 3) == "Key" then
				table.insert(s.keys, { part = c, n = c:GetAttribute("N") or #s.keys + 1, lit = false, inside = false, shown = 0 })
			elseif c:HasTag("Smash") then
				total += 1
			end
		end
		s.need = tonumber(m:GetAttribute("Need")) or (if s.kind == "Order" then #order elseif s.kind == "Smash" then total else #s.keys)
		assert(s.need > 0, "Puzzle has nothing to do: " .. m:GetFullName())
		if s.kind == "Smash" then
			Smash.onBreak(function(x: Instance)
				if s.solved or s.crates[x] or not x:IsDescendantOf(m) or not F.root then return end
				s.crates[x] = true
				s.count += 1
				progress(s, F, (x :: any):GetPivot().Position)
			end)
		end
		reset(s)
		Players.LocalPlayer:GetAttributeChangedSignal("InCourse"):Connect(function() reset(s) end)
		Juice.ResetFired.Event:Connect(function() reset(s) end)
		return s
	end,
	step = function(s: State, now: number, dt: number, F: any)
		local root: BasePart?, hum: Humanoid? = F.root, F.hum
		if not root or not hum then return end
		s.close = (root.Position - s.m:GetPivot().Position).Magnitude < (s.m:GetAttribute("Near") or 34)
		if s.m:GetAttribute("Card") then card(s, now, Players.LocalPlayer:GetAttribute("Ride") ~= "Stage2D" and (s.close or s.m:GetAttribute("Near") ~= nil and s.count > 0)) end
		if s.solved or s.kind == "Smash" then return end
		local window = tonumber(s.m:GetAttribute("Window"))
		if window and s.count > 0 and now - s.first > window then fail(s) end
		local feet = root.Position - root.CFrame.UpVector * (hum.HipHeight + root.Size.Y / 2 - 0.4)
		local touched: Key? = nil
		for _, k in s.keys do
			local inside = F.inside(k.part, feet, REACH) or F.inside(k.part, root.Position, REACH)
			if inside and not k.inside then touched = k end
			k.inside = inside
		end
		if s.m:GetAttribute("AirOnly") and s.count > 0 then -- the floor is lava
			s.off = if F.floor and not touched then s.off + dt else 0
			if s.off > 0.12 then fail(s) end
		end
		if not touched then return end
		if s.kind == "Order" then
			if touched.n == s.order[s.at] then
				s.at += 1
			elseif s.at > 1 and touched.n == s.order[s.at - 1] then
				return -- still hopping on the one you just did
			else
				fail(s)
				if touched.n ~= s.order[1] then return end
				s.at = 2
			end
		elseif touched.lit then
			return
		end
		if s.count == 0 then s.first = now end
		s.count += 1
		paint(s, touched, true)
		progress(s, F, touched.part.Position)
	end,
}
