--!strict
-- Getting about on the world map (Shared/MapLand), used by the builder that lays the stones (tools/w3/WorldMap) and by the menu (WorldMap.client):
-- fields you roam, lines you can only follow. Everything in the map's own studs: V3(x, y, z), y up, z toward the camera.
local MapMath = {}
local V3 = Vector3.new
export type Line = { id: string, a: string, b: string, pts: { Vector3 }, at: { number }, len: number, def: any }

-- smooth line through control points { x, z, y }, about `step` apart
function MapMath.line(def: any, step: number?): Line
	local c: { Vector3 } = {}
	for i, p in def.pts do c[i] = V3(p[1], p[3], p[2]) end
	local pts, at = {}, { 0 }
	for i = 1, #c - 1 do
		local p1, p2 = c[i], c[i + 1]
		local p0, p3 = c[i - 1] or p1 * 2 - p2, c[i + 2] or p2 * 2 - p1
		local n = math.max(1, math.round((p2 - p1).Magnitude / (step or 1.5)))
		for k = 0, n - 1 do
			local u = k / n
			table.insert(pts, 0.5 * ((2 * p1) + (p2 - p0) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u ^ 2 + (3 * p1 - p0 - 3 * p2 + p3) * u ^ 3))
		end
	end
	table.insert(pts, c[#c])
	for i = 2, #pts do at[i] = at[i - 1] + (pts[i] - pts[i - 1]).Magnitude end
	return { id = def.id, a = def.a, b = def.b, pts = pts, at = at, len = at[#at], def = def }
end
-- where you are s studs along it, and which way it runs there
function MapMath.along(l: Line, s: number): (Vector3, Vector3)
	s = math.clamp(s, 0, l.len)
	local i = 1
	while i < #l.pts - 1 and l.at[i + 1] < s do i += 1 end
	local a, b = l.pts[i], l.pts[i + 1]
	return a:Lerp(b, (s - l.at[i]) / math.max(l.at[i + 1] - l.at[i], 1e-4)), (b - a).Unit
end

-- how far along it the point (x, z) is
function MapMath.near(l: Line, x: number, z: number): number
	local best, s = math.huge, 0
	for i, p in l.pts do
		local d = (p.X - x) ^ 2 + (p.Z - z) ^ 2
		if d < best then best, s = d, l.at[i] end
	end
	return s
end

-- p pushed back inside a field (union of circles { x, z, r }) and out of its obstacles (same shape). y untouched
function MapMath.keepIn(circles: { { number } }, p: Vector3, solid: { { number } }?): Vector3
	for _ = 1, 2 do
		for _, o in solid or {} do
			local d = V3(p.X - o[1], 0, p.Z - o[2])
			if d.Magnitude < o[3] then
				local u = if d.Magnitude > 0.01 then d.Unit else Vector3.zAxis
				p = V3(o[1], p.Y, o[2]) + u * o[3]
			end
		end
		local best, over = nil :: Vector3?, math.huge
		for _, c in circles do
			local d = V3(p.X - c[1], 0, p.Z - c[2])
			if d.Magnitude <= c[3] then best = nil over = 0 break end
			if d.Magnitude - c[3] < over then best, over = V3(c[1], p.Y, c[2]) + d.Unit * c[3], d.Magnitude - c[3] end
		end
		if best then p = best end
	end
	return p
end

do
	local l = MapMath.line({ id = "t", a = "x", b = "y", pts = { { 0, 0, 0 }, { 10, 0, 0 }, { 20, 0, 5 } } })
	local p, d = MapMath.along(l, 5)
	assert(math.abs(p.X - 5) < 0.6 and d.X > 0.8 and MapMath.along(l, 1e3) == V3(20, 5, 0), "line")
	assert(math.abs(MapMath.near(l, 10, 1) - 10) < 1, "near")
	local q = MapMath.keepIn({ { 0, 0, 10 }, { 14, 0, 10 } }, V3(40, 2, 0))
	assert(math.abs(q.X - 24) < 1e-3 and q.Y == 2 and MapMath.keepIn({ { 0, 0, 10 } }, V3(1, 0, 0), { { 0, 0, 4 } }).X > 3.9, "field")
end
return MapMath
