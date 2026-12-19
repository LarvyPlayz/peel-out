--!strict
-- Server-side plausibility checks for ranked runs (P0-5). Movement is client-owned, so this cannot stop a cheater
-- who flies at legit top speed; it stops teleports, speed hacks and remote-fired pickups.
-- One Heartbeat loop samples only players with an active run, at 20 Hz into a 1 s buffer.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

export type Sample = { t: number, pos: Vector3 }
type Track = {
	player: Player,
	samples: { Sample }, -- last BUFFER_TIME seconds, oldest first
	trace: { Sample }, -- whole run at TRACE_RATE, for top-run evidence / WR ghost
	nextAt: number,
	nextTraceAt: number,
	flags: number,
	lastFlagT: number,
	lastPos: Vector3, -- previous accepted banana (or the start pad)
	lastT: number,
	onFlag: (reason: string) -> (),
}

local RunGuard = {}

local SAMPLE_RATE = 20
local BUFFER_TIME = 1.0
local WINDOW = 0.5
-- Allow burst launches from PullStar, Pipe2D, SlingRing and GravityFlip while still catching teleports.
local WINDOW_LIMIT = Config.Momentum.MaxSpeed * 1.5 * WINDOW + 20 -- studs of horizontal travel per 0.5 s window
local TELEPORT_STEP = 160 -- single-step horizontal displacement threshold for instant flagging
local FLAG_DECAY_S = 2.0 -- isolated legit burst flags decay after clean movement
local FLAGS_TO_CANCEL = 2
local LEG_SPEED = 155 -- studs/s, straight line between consecutive bananas
local LEG_FALL_SPEED = 240 -- vertical studs/s allowance (terminal fall + launch bursts)
local LEG_MIN_DT = 0.05
local DEFAULT_RADIUS = 9
local LEAD_TIME = 0.15 -- a touch report can beat position replication: extend the sweep along velocity this far
local TRACE_RATE = 10
local TRACE_MAX = 6000 -- 10 minutes

local tracks: { [Player]: Track } = {}
local conn: RBXScriptConnection? = nil

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function rootOf(player: Player): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Pure: distance from point p to segment ab.
function RunGuard.SegmentDistance(a: Vector3, b: Vector3, p: Vector3): number
	local ab = b - a
	local len2 = ab:Dot(ab)
	local s = if len2 > 1e-9 then math.clamp((p - a):Dot(ab) / len2, 0, 1) else 0
	return (a + ab * s - p).Magnitude
end

-- Pure: horizontal travel between the newest sample and the oldest one inside the last `window` seconds.
function RunGuard.WindowTravel(samples: { Sample }, window: number): number
	local n = #samples
	if n < 2 then
		return 0
	end
	local newest = samples[n]
	local oldest = newest
	for i = n - 1, 1, -1 do
		if newest.t - samples[i].t > window + 1e-3 then
			break
		end
		oldest = samples[i]
	end
	return flat(newest.pos - oldest.pos).Magnitude
end

-- Pure: does any segment of the path (samples, then `extra` points) pass within radius of target?
function RunGuard.SweptHit(samples: { Sample }, extra: { Vector3 }, target: Vector3, radius: number): boolean
	local path: { Vector3 } = {}
	for _, s in samples do
		table.insert(path, s.pos)
	end
	for _, p in extra do
		table.insert(path, p)
	end
	if #path == 1 then
		return (path[1] - target).Magnitude <= radius
	end
	for i = 2, #path do
		if RunGuard.SegmentDistance(path[i - 1], path[i], target) <= radius then
			return true
		end
	end
	return false
end

-- Pure: is going from (fromPos, fromT) to (toPos, toT) humanly possible? Both ends get pickup-radius slack.
function RunGuard.LegOk(fromPos: Vector3, fromT: number, toPos: Vector3, toT: number, radius: number?): boolean
	local slack = 2 * (radius or DEFAULT_RADIUS)
	local dt = math.max(math.abs(toT - fromT), LEG_MIN_DT)
	local d = toPos - fromPos
	local horizontal = math.max(0, flat(d).Magnitude - slack)
	local vertical = math.max(0, math.abs(d.Y) - slack)
	return horizontal / dt <= LEG_SPEED and vertical / dt <= LEG_FALL_SPEED
end

local function sample(track: Track, r: BasePart, t: number): boolean
	local samples = track.samples
	local prev = samples[#samples]
	table.insert(samples, { t = t, pos = r.Position })
	while #samples > 1 and t - samples[1].t > BUFFER_TIME do
		table.remove(samples, 1)
	end
	if t >= track.nextTraceAt and #track.trace < TRACE_MAX then
		track.nextTraceAt = t + 1 / TRACE_RATE
		table.insert(track.trace, { t = t, pos = r.Position })
	end
	if track.flags > 0 and t - track.lastFlagT > FLAG_DECAY_S then
		track.flags = 0
	end
	local stepDist = if prev then flat(r.Position - prev.pos).Magnitude else 0
	if stepDist > TELEPORT_STEP or RunGuard.WindowTravel(samples, WINDOW) > WINDOW_LIMIT then
		track.flags += 1
		track.lastFlagT = t
		-- Start a fresh window so one teleport counts once, not once per sample it stays in view.
		track.samples = { samples[#samples] }
		return track.flags >= FLAGS_TO_CANCEL
	end
	return false
end

local function step()
	local t = os.clock()
	for player, track in tracks do
		if t >= track.nextAt then
			track.nextAt = t + 1 / SAMPLE_RATE
			local r = rootOf(player)
			if r and sample(track, r, t) then
				tracks[player] = nil
				task.spawn(track.onFlag, "guard_speed")
			end
		end
	end
	if next(tracks) == nil and conn then
		conn:Disconnect()
		conn = nil
	end
end

-- Start guarding a run. onFlag fires once (reason "guard_speed") if the run must be cancelled.
function RunGuard.Begin(player: Player, startPos: Vector3, onFlag: (reason: string) -> ())
	local t = os.clock()
	local r = rootOf(player)
	tracks[player] = {
		player = player,
		samples = if r then { { t = t, pos = r.Position } } else {},
		trace = {},
		nextAt = t,
		nextTraceAt = t,
		flags = 0,
		lastFlagT = 0,
		lastPos = startPos,
		lastT = t,
		onFlag = onFlag,
	}
	if not conn then
		conn = RunService.Heartbeat:Connect(step)
	end
end

-- Stop guarding; returns the run's server trace (nil if the player was not tracked).
function RunGuard.End(player: Player): { Sample }?
	local track = tracks[player]
	tracks[player] = nil
	return track and track.trace
end

-- Swept pickup: did the server-seen path pass within radius of the banana?
function RunGuard.CheckPickup(player: Player, bananaPos: Vector3, radius: number?): boolean
	local track = tracks[player]
	local r = rootOf(player)
	if not (track and r) then
		return false
	end
	local v = r.AssemblyLinearVelocity
	local lead = v * LEAD_TIME
	local maxLead = Config.Momentum.MaxSpeed * LEAD_TIME
	if lead.Magnitude > maxLead then
		lead = lead.Unit * maxLead
	end
	return RunGuard.SweptHit(track.samples, { r.Position, r.Position + lead }, bananaPos, radius or DEFAULT_RADIUS)
end

-- Consecutive-banana straight-line speed. On success the banana becomes the new leg origin.
function RunGuard.CheckLeg(player: Player, bananaPos: Vector3, t: number): boolean
	local track = tracks[player]
	if not track then
		return false
	end
	if not RunGuard.LegOk(track.lastPos, track.lastT, bananaPos, t) then
		return false
	end
	track.lastPos = bananaPos
	track.lastT = math.max(track.lastT, t)
	return true
end

game:GetService("Players").PlayerRemoving:Connect(function(p)
	tracks[p] = nil
end)

function RunGuard._selfTest()
	-- Legit: 1 s at 90 studs/s in a straight line never trips the window.
	local run: { Sample } = {}
	for i = 0, 20 do
		table.insert(run, { t = i / 20, pos = Vector3.new(i / 20 * 90, 0, 0) })
	end
	assert(RunGuard.WindowTravel(run, WINDOW) <= WINDOW_LIMIT, "legit 90 studs/s flagged")
	-- Big falls are vertical and never count.
	local fall = { { t = 0, pos = Vector3.zero }, { t = 0.5, pos = Vector3.new(0, -75, 0) } }
	assert(RunGuard.WindowTravel(fall, WINDOW) == 0, "fall counted as horizontal travel")
	-- Teleport: 200 studs in one sample.
	local tp = { { t = 0, pos = Vector3.zero }, { t = 0.05, pos = Vector3.new(200, 0, 0) } }
	assert(RunGuard.WindowTravel(tp, WINDOW) > WINDOW_LIMIT, "teleport not flagged")
	-- Two teleports through the sampler cancel with "guard_speed"; one does not.
	local track: Track = {
		player = (nil :: any) :: Player,
		samples = {},
		trace = {},
		nextAt = 0,
		nextTraceAt = 0,
		flags = 0,
		lastFlagT = 0,
		lastPos = Vector3.zero,
		lastT = 0,
		onFlag = function() end,
	}
	local fake = { Position = Vector3.zero }
	assert(not sample(track, fake :: any, 0), "first sample flagged")
	fake.Position = Vector3.new(300, 0, 0)
	assert(not sample(track, fake :: any, 0.05) and track.flags == 1, "one teleport should flag once, not cancel")
	assert(not sample(track, fake :: any, 0.1) and track.flags == 1, "same teleport counted twice")
	fake.Position = Vector3.new(600, 0, 0)
	assert(sample(track, fake :: any, 0.15), "second teleport should cancel")
	-- Swept pickup: a 100-stud pass between two samples still collects a banana 4 studs off the line.
	local pass = { { t = 0, pos = Vector3.zero }, { t = 0.05, pos = Vector3.new(100, 0, 0) } }
	assert(RunGuard.SweptHit(pass, {}, Vector3.new(50, 3, 4), 9), "fast pass missed banana")
	assert(not RunGuard.SweptHit(pass, {}, Vector3.new(50, 0, 20), 9), "far banana collected")
	assert(RunGuard.SweptHit({}, { Vector3.zero }, Vector3.new(0, 0, 8), 9), "standing pickup missed")
	-- Banana-to-banana: 100 studs in 1 s is fine; 300 studs in 1 s is a teleport ("sync"); clustered pair is fine.
	assert(RunGuard.LegOk(Vector3.zero, 0, Vector3.new(100, 0, 0), 1), "legit leg rejected")
	assert(not RunGuard.LegOk(Vector3.zero, 0, Vector3.new(300, 0, 0), 1), "teleport leg accepted")
	assert(RunGuard.LegOk(Vector3.zero, 0, Vector3.new(12, 0, 0), 0), "clustered bananas rejected")
	assert(RunGuard.LegOk(Vector3.zero, 0, Vector3.new(10, -120, 0), 1), "fall between bananas rejected")
	assert(
		math.abs(RunGuard.SegmentDistance(Vector3.zero, Vector3.zero, Vector3.new(3, 4, 0)) - 5) < 1e-6,
		"degenerate segment"
	)
end

return RunGuard
