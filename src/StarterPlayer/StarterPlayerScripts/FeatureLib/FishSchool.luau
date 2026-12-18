--!strict
-- Living water (tag "FishSchool"): a box part marks where the fish live; every client swims its own. Attributes: Fish (asset in
-- ReplicatedStorage.Assets.Fish), Count, Scale, Speed. Each fish rides a slow loop inside the box, beats its tail (the "<Fish>Tail" asset,
-- hinged at its origin) and darts off when you come close. Puffers puff up instead. Jellies have no tail: their bell pumps.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RANGE, SHY = 170, 9

type Fish = { body: Model, tail: Model?, base: number, phase: number, a: number, b: number, c: number, away: Vector3, last: Vector3, face: Vector3, puff: number }
type School = { zone: BasePart, half: Vector3, kind: string, speed: number, fish: { Fish }, live: boolean, scale: number, count: number }

local function ghost(m: Model)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false end
	end
end

local function spawn(s: School)
	local lib = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Fish")
	local rng = Random.new(math.floor(s.zone.Position.X * 7 + s.zone.Position.Z))
	for i = 1, s.count do
		local body = (lib:FindFirstChild(s.kind) :: Model):Clone()
		local t = lib:FindFirstChild(s.kind .. "Tail")
		local tail = if t then t:Clone() :: Model else nil
		local k = s.scale * rng:NextNumber(0.8, 1.2)
		body:ScaleTo(k)
		ghost(body)
		body.Parent = s.zone
		if tail then
			tail:ScaleTo(k)
			ghost(tail)
			tail.Parent = s.zone
		end
		table.insert(s.fish, { body = body, tail = tail, base = k, phase = rng:NextNumber(0, 6.28), a = rng:NextNumber(0.75, 1.2), b = rng:NextNumber(0.5, 1.1), c = rng:NextNumber(0.45, 0.95), away = Vector3.zero,
			last = s.zone.Position, face = Vector3.xAxis, puff = 0 })
	end
end

return {
	tags = { "FishSchool" },
	attach = function(zone: Instance, _tag: string, _F: any): any
		assert(zone:IsA("BasePart"), "FishSchool must be a Part")
		return { zone = zone, half = zone.Size / 2, kind = tostring(zone:GetAttribute("Fish") or "Clown"), speed = zone:GetAttribute("Speed") :: number? or 5, fish = {}, live = false, scale = zone:GetAttribute("Scale") :: number? or 1,
			count = zone:GetAttribute("Count") :: number? or 5 } :: School
	end,
	step = function(s: School, now: number, dt: number, F: any)
		local near = (s.zone.Position - workspace.CurrentCamera.CFrame.Position).Magnitude < RANGE + s.half.Magnitude
		if near ~= s.live then
			s.live = near
			if near then
				spawn(s)
			else
				for _, f in s.fish do
					f.body:Destroy()
					if f.tail then f.tail:Destroy() end
				end
				table.clear(s.fish)
			end
		end
		if not near then return end
		local me: BasePart? = F.root
		local lap = s.speed / math.max(s.half.X, s.half.Z, 1)
		for _, f in s.fish do
			local t = now * lap * f.a + f.phase
			local off = Vector3.new(math.sin(t) * s.half.X * f.c, math.sin(t * 0.63 * f.b + f.phase * 2) * s.half.Y * 0.75, math.cos(t) * s.half.Z * f.c)
			local at = s.zone.CFrame:PointToWorldSpace(off)
			local scared = 0
			if me then
				local d = at - me.Position
				if d.Magnitude < SHY then scared = 1 - d.Magnitude / SHY end
				local shove = if scared > 0 and d.Magnitude > 0.1 and s.kind ~= "Puffer" then d.Unit * scared * 7 else Vector3.zero
				f.away = f.away:Lerp(shove, 1 - math.exp(-5 * dt))
			end
			at += f.away
			local v = at - f.last
			f.last = at
			if v.Magnitude > 1e-4 and v.Magnitude < 8 then f.face = f.face:Lerp(v.Unit, 1 - math.exp(-6 * dt)) end
			local flat = Vector3.new(f.face.X, f.face.Y * 0.6, f.face.Z)
			if flat.Magnitude < 0.05 then flat = Vector3.xAxis end
			if s.kind == "Jelly" then
				local pump = math.sin(now * 2.4 + f.phase)
				f.body:ScaleTo(f.base * (1 + 0.1 * pump))
				f.body:PivotTo(CFrame.new(at + Vector3.yAxis * pump * 0.5) * CFrame.Angles(0.12 * math.sin(now + f.phase), f.phase, 0.12 * math.cos(now * 0.8 + f.phase)))
				continue
			end
			if s.kind == "Puffer" then
				f.puff += ((if scared > 0.05 then 1 else 0) - f.puff) * (1 - math.exp(-9 * dt))
				f.body:ScaleTo(f.base * (1 + 0.75 * f.puff))
			end
			local beat = math.sin(now * (9 + scared * 14) * f.a + f.phase)
			local cf = CFrame.lookAlong(at, flat) * CFrame.Angles(0, beat * 0.1, 0)
			f.body:PivotTo(cf)
			if f.tail then f.tail:PivotTo(cf * CFrame.Angles(0, -beat * 0.55, 0)) end
		end
	end,
}
