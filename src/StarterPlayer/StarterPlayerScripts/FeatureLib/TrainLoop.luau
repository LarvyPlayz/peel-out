--!strict
-- Toy train (tag "TrainLoop"): cars run a closed wooden track on server time, so every client sees them in the same place, and
-- carry whoever stands on them. Model attributes: Points = "x,z;x,z;..." (closed Catmull-Rom, world studs), Y, Speed.
-- Children are the cars, attribute Behind = studs behind the engine. The same curve is baked into the G_Track mesh (room.py).
local SAMPLES = 300

type State = { banana: BasePart?, behind: number, m: Model, cars: { { m: Model, behind: number } }, pos: { Vector3 }, at: { number }, len: number, speed: number }

return {
	tags = { "TrainLoop" },
	attach = function(m: Instance, _tag: string, _F: any): any
		assert(m:IsA("Model"), "TrainLoop must be a Model")
		local y = m:GetAttribute("Y") :: number
		local P: { Vector3 } = {}
		for _, s in string.split(m:GetAttribute("Points") :: string, ";") do
			local xz = string.split(s, ",")
			table.insert(P, Vector3.new(tonumber(xz[1]) :: number, y, tonumber(xz[2]) :: number))
		end
		local n = #P
		local pos, at, len = {}, {}, 0
		for i = 0, SAMPLES do
			local t = i / SAMPLES * n
			local k, u = math.floor(t), t % 1
			local a, b, c, d = P[(k - 1) % n + 1], P[k % n + 1], P[(k + 1) % n + 1], P[(k + 2) % n + 1]
			local p = 0.5 * ((2 * b) + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u ^ 2 + (3 * b - a - 3 * c + d) * u ^ 3)
			if i > 0 then len += (p - pos[i]).Magnitude end
			table.insert(pos, p)
			table.insert(at, len)
		end
		local cars = {}
		for _, c in m:GetChildren() do
			if c:IsA("Model") then table.insert(cars, { m = c, behind = c:GetAttribute("Behind") :: number }) end
		end
		local map: Instance? = m
		while map and map.Parent and map.Parent.Name ~= "Maps" do map = map.Parent end
		local folder, carry = map and map:FindFirstChild("Bananas"), m:GetAttribute("Carry") :: string?
		return { banana = folder and carry and folder:FindFirstChild(carry) :: any, behind = m:GetAttribute("CarryBehind") or 0, m = m, cars = cars, pos = pos, at = at, len = len, speed = m:GetAttribute("Speed") :: number } :: State
	end,
	step = function(s: State, now: number, _dt: number, F: any)
		local function point(d: number): Vector3
			d %= s.len
			local lo, hi = 1, #s.at
			while hi - lo > 1 do
				local mid = (lo + hi) // 2
				if s.at[mid] <= d then lo = mid else hi = mid end
			end
			return s.pos[lo]:Lerp(s.pos[hi], (d - s.at[lo]) / math.max(s.at[hi] - s.at[lo], 1e-4))
		end
		local b = s.banana
		if b then
			local at = now * s.speed - s.behind
			b.CFrame = CFrame.new((point(at + 8) + point(at - 8)) / 2 + Vector3.new(0, 10.6, 0))
		end
		for _, c in s.cars do
			local d = now * s.speed - c.behind
			local front, back = point(d + 8), point(d - 8) -- both axles sit on the rails
			F.move(c.m, CFrame.lookAt((front + back) / 2, front), true)
		end
	end,
}
