--!strict
-- The Peel character's whole body language, worked out from numbers: no animation clips. solve(mode, p) returns every joint's angles
-- for this instant, apply() writes them onto a rig and melts the last pose into the next one, so nothing ever pops.
-- Used for every player's body (PeelBody.client), the runner in the 2D stages (Pipe2D) and the actors of the intro (Intro.client).
-- Angle signs (radians, about the joint): x > 0 swings a limb forward and leans a torso BACK; z > 0 swings a limb to the body's right.
local BodyPose = {}

export type Params = {
	phase: number?, -- run cycle, 2 pi = two steps
	speed: number?, -- studs/s along the ground
	vy: number?, -- speed along the body's own up
	t: number?, -- seconds, for idle motion
	land: number?, jump: number?, fall: number?, -- 0..1 pulses
	lean: number?, bank: number?, -- run lean, turn bank
	side: number?, -- wall run: 1 = the wall is on the right
	swing: number?, -- -1 = behind the swing point, 1 = in front of it
	up: Vector3?, -- swing / hang: the rope's direction in body space
	tuck: number?, spin: number?, roll: number?, -- somersaults
	twirl: number?, -- 0..1 through a tail spin: once round, arms wide, tail out
	look: Vector2?, -- head yaw, pitch
	slouch: number?, -- 0..1 posture problem
	still: number?, -- seconds spent standing still
}
export type Pose = { [string]: Vector3 }
export type Rig = {
	model: Model, joints: { [string]: any }, out: Pose, off: Pose, mode: string?, root: Vector3, rootOff: Vector3,
	lids: { BasePart }, handle: BasePart?, hands: { BasePart }, fists: { BasePart }, blinkAt: number, tail: Vector2, tailV: Vector2, lift: number, liftV: number, skin: any, grip: boolean?,
}

local V = Vector3.new
local sin, cos, pi, clamp = math.sin, math.cos, math.pi, math.clamp
local LEG = 1.42 -- hip to ankle
local NAMES = { "Root", "Waist", "Neck", "LeftShoulder", "RightShoulder", "LeftElbow", "RightElbow", "LeftWrist", "RightWrist", "LeftHip", "RightHip",
	"LeftKnee", "RightKnee", "LeftAnkle", "RightAnkle", "Tail1", "Tail2", "Tail3", "Tail4", "Tail5", "Tail6",
	"Flap1A", "Flap2A", "Flap3A", "Flap4A", "Flap1B", "Flap2B", "Flap3B", "Flap4B" }
local FLAP = {} -- each strip hinges about the line across it
for i, deg in { -48, 48, 132, 228 } do FLAP[i] = Vector3.new(-math.sin(math.rad(deg)), 0, math.cos(math.rad(deg))) end
BodyPose.STRIDE = 10.5 -- studs per full cycle at a sprint

function BodyPose.stride(speed: number): number
	return 4.6 + (BodyPose.STRIDE - 4.6) * clamp((speed - 5) / 27, 0, 1.25)
end

-- legs and arms of a run; k = 0 walk .. 1 sprint
local function runCycle(a: Pose, p: number, k: number)
	for _, s in { -1, 1 } do
		local side = if s < 0 then "Left" else "Right"
		local q = if s > 0 then p else p + pi
		local lift = (0.5 + 0.5 * cos(q + 0.5)) ^ 1.6
		a[side .. "Hip"] = V(sin(q) * (0.5 + 0.55 * k) + 0.12 + 0.16 * k, 0, s * 0.03)
		a[side .. "Knee"] = V(-(0.14 + 0.18 * k + lift * (0.7 + 1.15 * k)), 0, 0)
		a[side .. "Ankle"] = V(0.1 + 0.4 * sin(q - 0.6) * (0.4 + 0.6 * k) - lift * 0.3, 0, 0)
		a[side .. "Shoulder"] = V(-sin(q) * (0.45 + 0.8 * k) + 0.1 * k, 0, s * (0.16 + 0.16 * k))
		a[side .. "Elbow"] = V(0.35 + 1.1 * k + 0.3 * k * -sin(q), 0, 0)
		a[side .. "Wrist"] = V(0.1, 0, 0)
	end
end

local function crouch(a: Pose, root: Vector3, c: number): Vector3 -- c = knee half-angle; keeps the feet where they are
	for _, side in { "Left", "Right" } do
		a[side .. "Hip"] += V(c, 0, 0)
		a[side .. "Knee"] += V(-2 * c, 0, 0)
		a[side .. "Ankle"] += V(c, 0, 0)
	end
	return root - V(0, LEG * (1 - cos(c)), 0)
end

function BodyPose.solve(mode: string, P: Params): (Pose, Vector3)
	local a: Pose = {}
	for _, n in NAMES do a[n] = Vector3.zero end
	local root = Vector3.zero
	local t, p, speed = P.t or 0, P.phase or 0, P.speed or 0
	local land, jump, fall = P.land or 0, P.jump or 0, P.fall or 0
	local k = clamp((speed - 6) / 24, 0, 1)
	local tailUp, tailWag = 0, 0.16

	if mode == "ground" or mode == "wall" then
		if speed < 1.5 and mode == "ground" then
			local b = sin(t * 2.1)
			root = V(0.03 * sin(t * 0.9), -0.02 + 0.015 * b, 0)
			a.Waist = V(0.03 + 0.03 * b, 0.05 * sin(t * 0.9), 0.03 * sin(t * 0.9))
			a.Neck = V(0.02 - 0.02 * b, 0.5 * math.noise(t * 0.35, 3) * 1.6, 0.14 * math.noise(t * 0.3, 8))
			for _, s in { -1, 1 } do
				local side = if s < 0 then "Left" else "Right"
				a[side .. "Shoulder"] = V(0.06 + 0.03 * b, 0, s * (0.17 + 0.03 * b))
				a[side .. "Elbow"] = V(0.28 + 0.05 * b, 0, 0)
				a[side .. "Hip"] = V(0, 0, s * 0.07)
			end
			local still = (P.still or 0) % 13
			if still > 9 then -- scratches its head, then looks round
				local w = sin(clamp((still - 9) / 0.5, 0, 1) * pi / 2) * clamp((12.4 - still) / 0.4, 0, 1)
				a.RightShoulder = a.RightShoulder:Lerp(V(2.5, 0, 0.75), w)
				a.RightElbow = a.RightElbow:Lerp(V(1.5 + 0.28 * sin(t * 17), 0, 0), w)
				a.Neck += V(0.1, 0.3, 0.22) * w
			end
		else
			runCycle(a, p, k)
			local lean = P.lean or k * 0.24
			root = V(0, -0.06 * k - 0.13 * k * cos(2 * p) - 0.03, 0)
			a.Root = V(-lean * 0.6, -0.16 * k * sin(p), (P.bank or 0) + 0.04 * k * sin(p))
			a.Waist = V(-lean * 0.6, 0.36 * k * sin(p) + 0.08 * sin(p), (P.bank or 0) * 0.5)
			a.Neck = V(lean * 0.95, -0.2 * k * sin(p), -(P.bank or 0) * 0.9)
			tailUp, tailWag = 0.5 * k, 0.16 + 0.1 * k
			if speed > 44 and mode == "ground" then -- flat out: arms stream behind
				local w = clamp((speed - 44) / 12, 0, 1)
				for _, s in { -1, 1 } do
					local side = if s < 0 then "Left" else "Right"
					a[side .. "Shoulder"] = a[side .. "Shoulder"]:Lerp(V(-1.15, 0, s * 0.42), w)
					a[side .. "Elbow"] = a[side .. "Elbow"]:Lerp(V(0.12, 0, 0), w)
				end
				a.Waist += V(-0.28 * w, 0, 0)
				a.Neck += V(0.3 * w, 0, 0)
			end
		end
		if land > 0.02 then
			root = crouch(a, root, land * 0.95)
			a.Waist += V(-0.5 * land, 0, 0)
			a.Neck += V(0.35 * land, 0, 0)
			for _, s in { -1, 1 } do
				local side = if s < 0 then "Left" else "Right"
				a[side .. "Shoulder"] += V(-0.5 * land, 0, s * 0.7 * land)
			end
		end
		if mode == "wall" then -- feet planted on the wall, body hanging off it, the near hand brushing along
			local w = P.side or 1
			a.Root = V(-0.2, w * 0.16, w * 0.62)
			root = V(w * 0.62, 0.12 - 0.12 * cos(2 * p), 0)
			a.Waist = V(-0.14, -w * 0.28 + 0.25 * sin(p), -w * 0.12)
			a.Neck = V(0.2, w * -0.1, -w * 0.36)
			local near, far = if w > 0 then "Right" else "Left", if w > 0 then "Left" else "Right"
			a[near .. "Shoulder"] = V(0.25 + 0.12 * sin(p), 0, w * 1.5)
			a[near .. "Elbow"] = V(0.35, 0, 0)
			a[near .. "Wrist"] = V(0, 0, w * 0.5)
			a[far .. "Shoulder"] = V(a[far .. "Shoulder"].X * 0.8, 0, -w * 0.75)
			tailUp = 0.5
		end
	elseif mode == "air" then
		local pedal = sin(t * 11) * fall
		a.Root = V((P.spin or 0) - (P.lean or 0) * 0.5, 0, P.roll or 0)
		local tuck = P.tuck or 0
		root = V(0, 0.25 * tuck, 0)
		a.Waist = V(-0.08 - tuck * 0.75 + fall * 0.24 + jump * 0.14, 0, 0)
		a.Neck = V(0.12 - tuck * 0.4 - fall * 0.3, 0, 0)
		for _, s in { -1, 1 } do
			local side = if s < 0 then "Left" else "Right"
			local lead = if s > 0 then 1 else 0
			a[side .. "Shoulder"] = V(0.5 + jump * (if s > 0 then 0.1 else 2.1) + tuck * 0.8 + fall * 0.5, 0, s * (0.35 + fall * 1.45 + jump * 0.25) + pedal * 0.3)
			a[side .. "Elbow"] = V(0.5 + tuck * 1.2 + jump * 0.3 - fall * 0.2, 0, 0)
			a[side .. "Hip"] = V(0.25 + lead * (0.55 + jump * 0.75) - (1 - lead) * (0.2 + jump * 0.4) + tuck * 1.7 + s * pedal * 0.7, 0, s * fall * 0.2)
			a[side .. "Knee"] = V(-(0.5 + lead * (0.45 + jump * 0.8) + (1 - lead) * 0.35 + tuck * 1.5 + fall * 0.25), 0, 0)
			a[side .. "Ankle"] = V(-0.4 * (1 - tuck), 0, 0)
		end
		tailUp, tailWag = clamp(-(P.vy or 0) / 50, -0.7, 0.9), 0.1
	elseif mode == "slide" then -- baseball slide: low, one leg out, one tucked, a hand trailing on the floor
		local j = 0.03 * sin(t * 38)
		root = V(0, -1.42 + j, 0.15)
		a.Root = V(0.62, 0.22, 0.08)
		a.Waist = V(-0.2 + j, -0.1, 0)
		a.Neck = V(-0.42, -0.1, 0)
		a.RightHip, a.RightKnee, a.RightAnkle = V(0.98, 0, 0.1), V(-0.12, 0, 0), V(-0.1, 0, 0)
		a.LeftHip, a.LeftKnee, a.LeftAnkle = V(1.75, 0, -0.42), V(-2.0, 0, 0), V(-0.3, 0, 0)
		a.LeftShoulder, a.LeftElbow = V(-1.05, 0, -0.5), V(0.1, 0, 0)
		a.RightShoulder, a.RightElbow = V(1.5 + j * 3, 0, 0.9), V(0.6, 0, 0)
		tailUp = 0.9
	elseif mode == "swing" or mode == "hang" then
		local s = clamp(P.swing or 0, -1, 1)
		local u = P.up or Vector3.yAxis
		a.Root = V(math.atan2(u.Z, u.Y) * 0.9, 0, -math.atan2(u.X, u.Y) * 0.9)
		a.Waist = V(0.22 - s * 0.4, 0, 0)
		a.Neck = V(0.25 + s * 0.15, 0, 0)
		for _, q in { -1, 1 } do
			local side = if q < 0 then "Left" else "Right"
			local lag = if q < 0 then 0.22 else 0
			a[side .. "Shoulder"] = V(2.86 - s * 0.16, 0, -q * 0.3) -- both hands together on the handle, right above the head
			a[side .. "Elbow"] = V(0.16 + 0.1 * (1 - math.abs(s)), 0, 0)
			if mode == "swing" then -- legs pump: tucked behind on the way down, kicked out in front on the way up
				a[side .. "Hip"] = V(0.12 + 1.25 * s - (if s > 0 then lag else -lag), 0, q * 0.07)
				a[side .. "Knee"] = V(-(0.5 - 0.42 * s + lag), 0, 0)
			else
				local w = sin(t * 3.4 + q * 0.5) * 0.16
				a[side .. "Hip"] = V(-0.42 + w, 0, q * 0.1)
				a[side .. "Knee"] = V(-0.75 + w, 0, 0)
			end
			a[side .. "Ankle"] = V(-0.5, 0, 0)
		end
		tailUp = 0.35 - s * 0.5
	elseif mode == "grind" then -- sideways on the rail, arms out for balance
		local w = sin(t * 5) * 0.12
		root = V(0, -0.5, 0)
		a.Root = V(-0.05, -1.15, w * 0.6)
		a.Waist, a.Neck = V(-0.35, 0.25, w), V(0.2, 0.95, -w)
		a.LeftHip, a.RightHip = V(0.95, 0, -0.42), V(0.75, 0, 0.42)
		a.LeftKnee, a.RightKnee = V(-1.45, 0, 0), V(-1.25, 0, 0)
		a.LeftAnkle, a.RightAnkle = V(0.45, 0, 0.3), V(0.45, 0, -0.3)
		a.LeftShoulder, a.RightShoulder = V(0.35, 0, -1.35 + w * 2), V(0.2, 0, 1.45 + w * 2)
		a.LeftElbow, a.RightElbow = V(0.4, 0, 0), V(0.35, 0, 0)
	elseif mode == "fly" then -- hero pose: fists first, body stretched out behind
		local w = sin(t * 9) * 0.07
		a.Root = V(-1.28, 0, sin(t * 3.1) * 0.22)
		a.Waist, a.Neck = V(0.2, 0, 0), V(0.75, 0, 0)
		a.RightShoulder, a.RightElbow = V(2.95, 0, -0.1), V(0.08, 0, 0)
		a.LeftShoulder, a.LeftElbow = V(0.2, 0, -0.35), V(0.35, 0, 0)
		a.RightHip, a.LeftHip = V(-0.12 + w, 0, 0.05), V(0.3 - w, 0, -0.05)
		a.RightKnee, a.LeftKnee = V(-0.15, 0, 0), V(-0.7, 0, 0)
		a.RightAnkle, a.LeftAnkle = V(-0.7, 0, 0), V(-0.7, 0, 0)
		tailUp, tailWag = 0.5, 0.35
	elseif mode == "ball" then -- rolling through a pipe
		root = V(0, 0.4, 0)
		a.Root = V(-t * 13, 0, 0)
		a.Waist, a.Neck = V(-0.95, 0, 0), V(-0.45, 0, 0)
		for _, q in { -1, 1 } do
			local side = if q < 0 then "Left" else "Right"
			a[side .. "Shoulder"], a[side .. "Elbow"] = V(1.05, 0, q * 0.1), V(1.45, 0, 0)
			a[side .. "Hip"], a[side .. "Knee"] = V(2.05, 0, q * 0.12), V(-2.2, 0, 0)
		end
	elseif mode == "soak" then -- thrashing in the water
		a.Root = V(0.25 * sin(t * 6), 0, 0.28 * sin(t * 7.3))
		a.Waist, a.Neck = V(0.15, 0.3 * sin(t * 9), 0), V(-0.35, 0, 0)
		for _, q in { -1, 1 } do
			local side = if q < 0 then "Left" else "Right"
			a[side .. "Shoulder"], a[side .. "Elbow"] = V(2.3 + 0.8 * sin(t * 13 + q), 0, q * 0.75), V(0.6 + 0.4 * cos(t * 13 + q), 0, 0)
			a[side .. "Hip"], a[side .. "Knee"] = V(0.3 + 0.6 * sin(t * 11 + q * 1.5), 0, q * 0.1), V(-0.8, 0, 0)
		end
	elseif mode == "swim" then -- belly down, arms sweep wide and the legs kick after them; hanging still, it treads water
		local w = clamp((speed - 4) / 12, 0, 1)
		local fast = clamp((speed - 34) / 10, 0, 1) -- dolphin dash: an arrow
		local q = t * (3.2 + 4.5 * w)
		local pull = 0.5 + 0.5 * sin(q)
		a.Root = V(-1.36 * w + 0.12 * sin(q) * w, 0, 0.1 * sin(t * 1.3))
		a.Waist, a.Neck = V(0.16 * w - 0.1 * sin(q) * w, 0, 0), V(0.72 * w, 0.12 * sin(t * 0.9), 0)
		for _, s in { -1, 1 } do
			local side = if s < 0 then "Left" else "Right"
			local tread = V(0.5 + 0.25 * sin(t * 4 + s), 0, s * (1.15 + 0.3 * sin(t * 4)))
			local stroke = V(2.75 - 1.5 * pull, 0, s * (0.12 + 1.25 * sin(pull * pi)))
			a[side .. "Shoulder"] = tread:Lerp(stroke, w):Lerp(V(2.95, 0, -s * 0.08), fast)
			a[side .. "Elbow"] = V(0.35 + 0.7 * pull * w, 0, 0):Lerp(V(0.05, 0, 0), fast)
			local kick = sin(t * (6 + 8 * w) + s * pi / 2)
			a[side .. "Hip"] = V(0.28 * (1 - w) + kick * 0.34, 0, s * 0.1)
			a[side .. "Knee"] = V(-0.32 - 0.3 * math.max(kick, 0), 0, 0)
			a[side .. "Ankle"] = V(-0.75 * w, 0, 0)
		end
		tailUp, tailWag = 0.2, 0.45
	elseif mode == "cheer" then -- banana held high, hopping
		local h = math.abs(sin(t * 6))
		root = V(0, h * 0.75, 0)
		a.Root, a.Waist, a.Neck = V(0.06, 0, 0.06 * sin(t * 6)), V(0.14, 0, 0), V(0.3, 0, 0)
		a.RightShoulder, a.RightElbow = V(2.95, 0, 0.2), V(0.1, 0, 0)
		a.LeftShoulder, a.LeftElbow = V(0.9 + 0.3 * sin(t * 12), 0, -0.5), V(1.9, 0, 0)
		for _, q in { -1, 1 } do
			local side = if q < 0 then "Left" else "Right"
			a[side .. "Hip"], a[side .. "Knee"] = V(0.25 + 0.5 * h, 0, q * 0.12), V(-0.5 - 0.9 * h, 0, 0)
		end
		tailWag = 0.5
	elseif mode == "bonk" then -- flat against something that did not move
		local w = sin(t * 30) * 0.12
		a.Root, a.Waist, a.Neck = V(0.5, 0, w), V(0.3, 0, 0), V(-0.5, 0, w * 2)
		for _, q in { -1, 1 } do
			local side = if q < 0 then "Left" else "Right"
			a[side .. "Shoulder"], a[side .. "Elbow"] = V(0.9, 0, q * 1.35), V(0.4, 0, 0)
			a[side .. "Hip"], a[side .. "Knee"] = V(1.0, 0, q * 0.35), V(-0.5, 0, 0)
		end
	elseif string.sub(mode, 1, 4) == "hold" then -- he has a bunch. The variants are what the shop sells (Shared/Poses)
		local b = sin(t * 3)
		root = V(0, 0.02 * b, 0)
		a.Waist, a.Neck = V(0.12, 0, 0.03 * b), V(0.34, 0, 0.05 * b)
		for _, q in { -1, 1 } do
			local side = if q < 0 then "Left" else "Right"
			a[side .. "Shoulder"], a[side .. "Elbow"], a[side .. "Wrist"] = V(2.95, 0, q * 0.62), V(0.12, 0, 0), V(-0.4, 0, 0) -- clear of his own big head
			a[side .. "Hip"], a[side .. "Knee"] = V(0.08, 0, q * 0.2), V(-0.12, 0, 0)
		end
		if mode == "hold_flex" then -- one arm for the bunch, one for himself
			a.LeftShoulder, a.LeftElbow = V(0.2, 0, -1.5), V(2.2 + 0.25 * sin(t * 8), 0, 0)
			a.Root, a.Neck = V(0, 0.35, 0), V(0.05, 0.5, 0)
		elseif mode == "hold_zen" then -- cross-legged, a foot off the ground
			root = V(0, 0.9 + 0.22 * sin(t * 2.2), 0)
			for _, q in { -1, 1 } do
				local side = if q < 0 then "Left" else "Right"
				a[side .. "Hip"], a[side .. "Knee"] = V(1.45, 0, q * 0.75), V(-2.15, 0, 0)
				a[side .. "Shoulder"], a[side .. "Elbow"] = V(0.55, 0, q * 0.6), V(0.9, 0, 0)
			end
			a.Neck = V(-0.1, 0, 0)
		elseif mode == "hold_spin" then -- on his head
			root = V(0, 0.35, 0)
			a.Root = V(0, t * 9, pi)
			for _, q in { -1, 1 } do
				local side = if q < 0 then "Left" else "Right"
				a[side .. "Hip"], a[side .. "Knee"] = V(q * 0.5, 0, q * 1.1), V(-0.4, 0, 0)
				a[side .. "Shoulder"], a[side .. "Elbow"] = V(0.3, 0, q * 1.2), V(0.9, 0, 0)
			end
		elseif mode == "hold_bounce" then -- the silly legs
			local h = t * 9
			root = V(0, 0.28 * math.abs(sin(h)), 0)
			a.Root = V(0, 0.4 * sin(h), 0)
			for _, q in { -1, 1 } do
				local side = if q < 0 then "Left" else "Right"
				local k = math.max(0, q * sin(h))
				a[side .. "Hip"], a[side .. "Knee"], a[side .. "Ankle"] = V(0.9 * k, 0, q * (0.15 + 0.7 * k)), V(-1.7 * k, 0, 0), V(0.5 * k, 0, 0)
			end
		elseif mode == "hold_aura" then -- does not move. Does not need to
			root = V(0, 0.55, 0)
			a.Root, a.Waist, a.Neck = V(0.08, 0, 0), V(0.1, 0, 0), V(0.22, 0, 0)
			for _, q in { -1, 1 } do
				local side = if q < 0 then "Left" else "Right"
				a[side .. "Shoulder"], a[side .. "Elbow"] = V(-0.25, 0, q * 0.5), V(0.1, 0, 0)
				a[side .. "Hip"], a[side .. "Knee"], a[side .. "Ankle"] = V(0, 0, q * 0.06), V(-0.1, 0, 0), V(-0.7, 0, 0)
			end
		end
	elseif mode == "point" then -- "over there!"
		local b = sin(t * 2.4)
		a.Root, a.Waist, a.Neck = V(0, 0.25, 0), V(0.02 * b, -0.3, 0), V(0.1, -0.1, 0.06)
		a.RightShoulder, a.RightElbow = V(1.85 + 0.05 * b, 0, 0.12), V(0.06, 0, 0)
		a.LeftShoulder, a.LeftElbow = V(-0.3, 0, -0.75), V(1.75, 0, 0)
		a.LeftHip, a.RightHip = V(0, 0, -0.14), V(0, 0, 0.14)
	end
	if P.slouch then -- belly out, shoulders round, neck forward, arms hanging like wet socks
		local w = P.slouch * (if mode == "ground" then 1 - 0.65 * k else 0)
		a.Root += V(0.1 * w, 0, 0)
		a.Waist += V(-0.3 * w, 0, 0)
		a.Neck += V(0.2 * w, 0, 0)
		for _, side in { "Left", "Right" } do
			a[side .. "Hip"] += V(-0.1 * w, 0, 0)
			a[side .. "Shoulder"] += V(0.22 * w, 0, 0)
			a[side .. "Elbow"] *= 1 - 0.6 * w
		end
	end
	if P.look then a.Neck += V(P.look.Y, P.look.X, 0) end
	if P.twirl then
		local u = clamp(P.twirl, 0, 1)
		local w = sin(u * pi) -- how far into the pose: nothing at either end, so it melts in and out of what you were doing
		a.Root += V(0, -2 * pi * u * u * (3 - 2 * u), 0)
		a.Waist += V(0.12 * w, 0, 0)
		for _, s in { -1, 1 } do
			local side = if s < 0 then "Left" else "Right"
			a[side .. "Shoulder"] = a[side .. "Shoulder"]:Lerp(V(0.1, 0, s * 1.45), w)
			a[side .. "Elbow"] = a[side .. "Elbow"]:Lerp(V(0.1, 0, 0), w)
		end
		tailUp, tailWag = tailUp + (1.15 - tailUp) * w, tailWag * (1 - w)
	end
	-- tail: an S that follows through a beat behind the body
	for i = 1, 6 do
		a["Tail" .. i] = V(-tailUp * (if i < 3 then 0.35 else 0.22) + 0.05 * sin(t * 2.2 - i * 0.7), tailWag * sin(t * 2.7 + p - i * 0.75) * (0.4 + i * 0.12), 0)
	end
	return a, root
end

-- how long each joint takes to leave its old pose when the mode changes, 1/s
local MELT = 10

function BodyPose.rig(model: Model): Rig?
	local joints: { [string]: any } = {}
	for _, d in model:GetDescendants() do
		if (d:IsA("Motor6D") or d:IsA("AnimationConstraint")) and table.find(NAMES, d.Name) then joints[d.Name] = d end
	end
	if not (joints.Root and joints.Waist) then return nil end
	return { model = model, joints = joints, out = {}, off = {}, mode = nil, root = Vector3.zero, rootOff = Vector3.zero, lids = {}, handle = model:FindFirstChild("Handle") :: any,
		hands = {}, fists = {}, blinkAt = os.clock() + 2, tail = Vector2.zero, tailV = Vector2.zero, lift = 0, liftV = 0, skin = false, grip = nil }
end

-- the art on the body changes with the skin: find its eyelids and its two sets of hands again
local function findArt(r: Rig)
	r.skin = r.model:GetAttribute("Skin")
	r.lids, r.hands, r.fists, r.grip = {}, {}, {}, nil
	for _, d in r.model:GetDescendants() do
		local up = d.Parent and d.Parent.Name
		if not d:IsA("BasePart") then continue
		elseif d.Name == "Lids" then table.insert(r.lids, d)
		elseif d.Name == "Fist" then table.insert(r.fists, d)
		elseif d.Name == "Art" and (up == "LeftHand" or up == "RightHand") then table.insert(r.hands, d) end
	end
end

local function wrap(v: Vector3): Vector3
	local function w(x: number): number return (x + pi) % (2 * pi) - pi end
	return V(w(v.X), w(v.Y), w(v.Z))
end
local GRIP = { swing = true, hang = true }

-- drag: sideways / upward tug on the tail from how the body is being thrown about (body space, about -1..1)
function BodyPose.apply(r: Rig, mode: string, P: Params, dt: number, drag: Vector2?)
	if r.skin ~= r.model:GetAttribute("Skin") then findArt(r) end
	P.slouch = r.model:GetAttribute("Slouch")
	local a, root = BodyPose.solve(mode, P)
	if r.mode ~= mode then
		if r.mode then
			for n, v in a do r.off[n] = wrap((r.out[n] or v) - v) end
			r.rootOff = r.root - root
		end
		r.mode = mode
	end
	local keep = math.exp(-MELT * dt)
	-- tail spring
	local goal = drag or Vector2.zero
	r.tailV += ((goal - r.tail) * 70 - r.tailV * 9) * dt
	r.tail += r.tailV * dt
	-- peel strips: fall and they stream up past your ears, stop and they slap back down, run and they flap
	local wind = clamp(-(P.vy or 0) / 34, -0.5, 1.5) + clamp((P.speed or 0) / 60, 0, 0.6) + math.abs(goal.X) * 0.12
	r.liftV += ((wind - r.lift) * 95 - r.liftV * 8) * dt
	r.lift += r.liftV * dt
	local t = P.t or 0
	for i, axis in FLAP do
		local flutter = 0.1 * sin(t * 13 + i * 1.7) * clamp((P.speed or 0) / 26, 0, 1) + 0.05 * sin(t * 2 + i)
		local up = clamp(r.lift + flutter, -0.35, 1.9)
		a["Flap" .. i .. "A"] = axis * up * 0.55 + V(0, 0, goal.X * 0.1)
		a["Flap" .. i .. "B"] = axis * (clamp(r.lift * 1.25 + flutter * 2.2 - r.liftV * 0.03, -0.5, 1.7) * 0.75)
	end
	for n, v in a do
		local off = r.off[n]
		if off then
			off *= keep
			r.off[n] = off
			v += off
		end
		if string.sub(n, 1, 4) == "Tail" then v += V(r.tail.Y * 0.16, r.tail.X * 0.16, 0) end
		r.out[n] = v
	end
	r.rootOff *= keep
	root += r.rootOff
	r.root = root
	for n, j in r.joints do
		local v = r.out[n]
		if v and j.Parent then
			j.Transform = if n == "Root" then CFrame.new(root) * CFrame.Angles(v.X, v.Y, v.Z) else CFrame.Angles(v.X, v.Y, v.Z)
		end
	end
	-- blink
	local now = os.clock()
	for _, l in r.lids do l.LocalTransparencyModifier = if now > r.blinkAt then 0 else 1 end
	if now > r.blinkAt + 0.12 then r.blinkAt = now + (if math.random() < 0.2 then 0.12 else 2.4 + math.random() * 4) end
	local grip = GRIP[mode] == true
	if grip ~= r.grip then
		r.grip = grip
		for _, h in r.hands do h.Transparency = if grip then 1 else 0 end
		for _, f in r.fists do f.Transparency = if grip then 0 else 1 end
		if r.handle then r.handle.Transparency = if mode == "swing" then 0 else 1 end
	end
end

return BodyPose
