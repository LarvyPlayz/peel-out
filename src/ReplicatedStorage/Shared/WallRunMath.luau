--!strict
-- All speeds are in studs/s. Tangent and outward normal are horizontal unit vectors.
local M = {}
local up = Vector3.yAxis
M.defaults = {
	MinEntry = 16, Reach = 2.8, Recatch = 0.32, MinSpeed = 34, MaxSpeed = 58,
	MaxDuration = 1.75, GaleDuration = 2.3, GaleMultiplier = 1.18, Tilt = 11,
}

function M.canAttach(v: Vector3, normal: Vector3, distance: number, sinceExit: number, c: any): boolean
	return math.abs(normal.Y) < 0.25 and distance <= c.Reach and sinceExit >= c.Recatch
		and math.abs(v:Dot(up:Cross(normal).Unit)) >= c.MinEntry
end

function M.computeRunVelocity(tangent: Vector3, entry: number, age: number, gale: boolean, c: any): (Vector3, number)
	local duration = if gale then c.GaleDuration else c.MaxDuration
	local speed = math.clamp(math.max(entry, c.MinSpeed) * (if gale then c.GaleMultiplier else 1), c.MinSpeed, c.MaxSpeed)
	return tangent * speed + up * (5 - 12 * math.clamp(age / duration, 0, 1)), speed
end

function M.computeExitVelocity(tangent: Vector3, normal: Vector3, speed: number, kick: boolean): Vector3
	if kick then
		return tangent * math.max(speed * 1.12, 38) + normal * 26 + up * 28
	end
	return tangent * speed + normal * 6 + up * 4
end

function M.selfTest(Config: any): string
	local c = Config.WallRun or M.defaults
	local t, n = Vector3.xAxis, Vector3.zAxis
	assert(M.canAttach(-t * c.MinEntry, n, c.Reach, c.Recatch, c))
	assert(not M.canAttach(n * 100, n, 1, 1, c))
	assert(not M.canAttach(t * 40, up, 1, 1, c))
	assert(not M.canAttach(t * 40, n, 1, c.Recatch * 0.9, c))
	assert(not M.canAttach(t * 40, n, c.Reach + 0.1, 1, c))
	local start = M.computeRunVelocity(t, 0, 0, false, c)
	local finish = M.computeRunVelocity(t, 100, c.GaleDuration, true, c)
	assert(start.X == c.MinSpeed and start.Y == 5 and finish.X == c.MaxSpeed and finish.Y == -7)
	assert((M.computeExitVelocity(t, n, 50, true) - Vector3.new(56, 28, 26)).Magnitude < 0.001)
	assert(M.computeExitVelocity(t, n, 34, false) == Vector3.new(34, 4, 6))
	return "[SelfTest] WallRunMath passed"
end

return M
