--!strict
-- Giant Room Trick Bookshelf (tag "TrickShelf").
-- Deterministic, client-local, zero-physics CFrame state machine:
--   Stable -> Warning (creak + wobble + sawdust) -> Tip (smooth hinge rotation + slide push + TRICK LAUNCH window)
--   -> Slide (child SlideBook parts glide down the tilted shelf slope to wedge) -> Recovery (spring back to exact home).
-- Resets instantly on Juice.ResetFired.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Juice = require(script.Parent.Parent:WaitForChild("Juice"))
local RideBody = require(script.Parent.Parent:WaitForChild("RideBody"))

local _ = ReplicatedStorage

type Phase = "Stable" | "Warning" | "Tip" | "Slide" | "Recovery"

type AttachedPart = {
	part: BasePart,
	relToBoard: CFrame,
	homeWorld: CFrame,
}

type SlideBook = {
	part: BasePart,
	relToBoard: CFrame,
	homeWorld: CFrame,
	slideDist: number,
	wedgeRot: CFrame,
}

type ShelfState = {
	m: Model,
	board: BasePart,
	boardHome: CFrame,
	hingeWorld: CFrame,
	boardRelToHinge: CFrame,
	tipSign: number, -- -1 when hinge is at back (+Z) so front (-Z) tips down
	tiltDeg: number,
	warnTime: number,
	tipTime: number,
	holdTime: number,
	resetTime: number,
	launchBonus: number,
	attached: { AttachedPart },
	books: { SlideBook },
	phase: Phase,
	t: number,
	creakedMid: boolean,
	launched: boolean,
	wasOnShelf: boolean,
	lastOnAt: number,
	currentBoardCF: CFrame,
	keepAlive: boolean,
}

local shelves: { ShelfState } = {}
local lastJumpPressedAt = -math.huge

RideBody.onJump(function()
	lastJumpPressedAt = os.clock()
end)

local function smoothstep(x: number): number
	local c = math.clamp(x, 0, 1)
	return c * c * (3 - 2 * c)
end

local function easeOutBackSmall(x: number): number
	local c = math.clamp(x, 0, 1)
	local s = 0.85
	local u = c - 1
	return 1 + u * u * ((s + 1) * u + s)
end

local function readNum(inst: Instance, name: string, fallback: number): number
	local v = inst:GetAttribute(name)
	return if typeof(v) == "number" then v else fallback
end

local function applyPose(s: ShelfState, angleRad: number, bookProgress: number, F: any?, dt: number, slidePush: number)
	local prevCF = s.currentBoardCF
	local boardCF = s.hingeWorld * CFrame.Angles(angleRad, 0, 0) * s.boardRelToHinge
	s.currentBoardCF = boardCF
	s.board.CFrame = boardCF

	for _, ap in s.attached do
		if ap.part.Parent then
			ap.part.CFrame = boardCF * ap.relToBoard
		end
	end

	local localSlope = Vector3.new(0, 0, s.tipSign)
	for _, book in s.books do
		if book.part.Parent then
			local offset = localSlope * (book.slideDist * bookProgress)
			local rot = CFrame.identity:Lerp(book.wedgeRot, math.clamp(bookProgress, 0, 1))
			book.part.CFrame = boardCF * CFrame.new(offset) * book.relToBoard * rot
		end
	end

	if F and F.root and F.standingOn(s.m) then
		local root = F.root :: BasePart
		local p = root.Position
		local carryDelta = boardCF:PointToWorldSpace(prevCF:PointToObjectSpace(p)) - p
		if carryDelta.Magnitude > 1e-5 then
			F.shift(carryDelta)
		end
		if slidePush > 0 and dt > 0 then
			local slopeWorld = boardCF:VectorToWorldSpace(localSlope)
			local flatSlope = Vector3.new(slopeWorld.X, 0, slopeWorld.Z)
			if flatSlope.Magnitude > 0.05 then
				F.shift(flatSlope.Unit * (slidePush * dt))
			end
		end
	end
end

local function snapHome(s: ShelfState)
	s.phase = "Stable"
	s.t = 0
	s.creakedMid = false
	s.launched = false
	s.wasOnShelf = false
	s.lastOnAt = -math.huge
	s.keepAlive = false
	s.currentBoardCF = s.boardHome
	s.board.CFrame = s.boardHome
	for _, ap in s.attached do
		if ap.part.Parent then
			ap.part.CFrame = ap.homeWorld
		end
	end
	for _, book in s.books do
		if book.part.Parent then
			book.part.CFrame = book.homeWorld
		end
	end
end

Juice.ResetFired.Event:Connect(function()
	lastJumpPressedAt = -math.huge
	for _, s in shelves do
		if s.m.Parent then
			snapHome(s)
		end
	end
end)

local function resolveBoard(m: Model): BasePart?
	local b = m:FindFirstChild("Board")
	if b and b:IsA("BasePart") then
		return b
	end
	if m.PrimaryPart then
		return m.PrimaryPart
	end
	local body = m:FindFirstChild("Body")
	if body and body:IsA("BasePart") then
		return body
	end
	return m:FindFirstChildWhichIsA("BasePart")
end

local function attach(inst: Instance, _tag: string, _F: any): any
	if not inst:IsA("Model") then
		return nil
	end
	local board = resolveBoard(inst)
	if not board then
		warn("[TrickShelf] missing Board BasePart: " .. inst:GetFullName())
		return nil
	end

	local boardHome = board.CFrame
	local rawHinge = inst:GetAttribute("HingeOffset")
	if typeof(rawHinge) ~= "Vector3" then
		rawHinge = board:GetAttribute("HingeOffset")
	end
	local hingeOffset: Vector3 = if typeof(rawHinge) == "Vector3"
		then rawHinge
		else Vector3.new(0, 0, board.Size.Z * 0.5)

	local hingeWorld = boardHome * CFrame.new(hingeOffset)
	local boardRelToHinge = hingeWorld:ToObjectSpace(boardHome)
	-- When hinge is on the back (+Z), front (-Z) tips down via negative X rotation.
	local tipSign = if hingeOffset.Z >= 0 then -1 else 1

	local attached: { AttachedPart } = {}
	local books: { SlideBook } = {}
	local halfZ = board.Size.Z * 0.5

	for _, d in inst:GetDescendants() do
		if d:IsA("BasePart") and d ~= board then
			local rel = boardHome:ToObjectSpace(d.CFrame)
			if d.Name == "SlideBook" or string.sub(d.Name, 1, 9) == "SlideBook" then
				local distToLip = if tipSign < 0
					then (rel.Position.Z + halfZ) - d.Size.Z * 0.55
					else (halfZ - rel.Position.Z) - d.Size.Z * 0.55
				local slideDist = math.clamp(distToLip, 1.5, math.max(1.5, board.Size.Z * 0.78))
				local tiltDir = if tipSign < 0 then 1 else -1
				local wedgeRot = CFrame.Angles(math.rad(14 * tiltDir), math.rad(10 * ((#books % 2 == 0) and 1 or -1)), 0)
				table.insert(books, {
					part = d,
					relToBoard = rel,
					homeWorld = d.CFrame,
					slideDist = slideDist,
					wedgeRot = wedgeRot,
				})
			elseif d:IsDescendantOf(board) or string.sub(d.Name, 1, 5) == "Board" or d.Name == "Trim" then
				table.insert(attached, {
					part = d,
					relToBoard = rel,
					homeWorld = d.CFrame,
				})
			end
		end
	end

	local s: ShelfState = {
		m = inst,
		board = board,
		boardHome = boardHome,
		hingeWorld = hingeWorld,
		boardRelToHinge = boardRelToHinge,
		tipSign = tipSign,
		tiltDeg = readNum(inst, "TiltDeg", 28),
		warnTime = math.max(0.05, readNum(inst, "WarnTime", 0.24)),
		tipTime = math.max(0.08, readNum(inst, "TipTime", 0.40)),
		holdTime = math.max(0.1, readNum(inst, "HoldTime", 1.2)),
		resetTime = math.max(0.2, readNum(inst, "ResetTime", 1.8)),
		launchBonus = readNum(inst, "LaunchBonus", 22),
		attached = attached,
		books = books,
		phase = "Stable",
		t = 0,
		creakedMid = false,
		launched = false,
		wasOnShelf = false,
		lastOnAt = -math.huge,
		currentBoardCF = boardHome,
		keepAlive = false,
	}
	table.insert(shelves, s)
	return s
end

local function triggerTrickLaunch(s: ShelfState, F: any)
	local root = F.root :: BasePart?
	if not root or s.launched then
		return
	end
	s.launched = true
	lastJumpPressedAt = -math.huge
	local localSlope = Vector3.new(0, 0, s.tipSign)
	local slopeWorld = s.currentBoardCF:VectorToWorldSpace(localSlope)
	local flatSlope = Vector3.new(slopeWorld.X, 0, slopeWorld.Z)
	local flatDir = if flatSlope.Magnitude > 0.05 then flatSlope.Unit else Vector3.zero
	local curVel = root.AssemblyLinearVelocity
	local curFlat = Vector3.new(curVel.X, 0, curVel.Z)
	local launchVel = curFlat * 0.65 + flatDir * (22 + s.launchBonus * 0.45) + Vector3.yAxis * (26 + s.launchBonus)
	F.launch(launchVel)
	F.callout("SHELF LAUNCH!", Color3.fromHex("FFD45C"))
	Juice.playMusicalStep(6)
	Juice.bump(0.24)
	Juice.addMove("trickshelf")
	F.puff(root.Position - Vector3.yAxis * 1.6, Color3.fromHex("FFE896"), 14)
end

local function step(s: ShelfState, _now: number, dt: number, F: any)
	if not s.board.Parent then
		return
	end
	local d = math.min(dt, 0.05)
	local clock = os.clock()
	local onShelf = F.standingOn(s.m)
	if onShelf then
		s.wasOnShelf = true
		s.lastOnAt = clock
	end

	local fullAngle = math.rad(s.tiltDeg) * s.tipSign

	if s.phase == "Stable" then
		if onShelf then
			s.phase = "Warning"
			s.t = 0
			s.creakedMid = false
			s.launched = false
			s.keepAlive = true
			F.sound("step", s.boardHome.Position, 0.42, 0.78)
			F.puff(s.boardHome.Position + Vector3.yAxis * 0.6, Color3.fromHex("D8B888"), 8)
		end
		return
	end

	s.t += d

	if s.phase == "Warning" then
		local u = math.clamp(s.t / s.warnTime, 0, 1)
		local wobble = math.sin(s.t * 58) * math.rad(1.2) * (0.45 + 0.55 * u)
		applyPose(s, wobble, 0, F, d, 0)
		if not s.creakedMid and u >= 0.5 then
			s.creakedMid = true
			F.sound("step", s.boardHome.Position, 0.52, 0.65)
		end
		if s.t >= s.warnTime then
			s.phase = "Tip"
			s.t = 0
			F.sound("getUp", s.boardHome.Position, 0.58, 0.75)
			F.puff(s.boardHome.Position + Vector3.yAxis * 0.4, Color3.fromHex("E3C9A2"), 10)
		end
	elseif s.phase == "Tip" then
		local u = math.clamp(s.t / s.tipTime, 0, 1)
		local angle = fullAngle * smoothstep(u)
		local bookStart = math.clamp((u - 0.35) / 0.65, 0, 1) * 0.25
		applyPose(s, angle, bookStart, F, d, 16)

		-- High-skill speedrun launch window during the tip (0.08s..0.42s).
		local inWindow = s.t >= 0.08 and s.t <= math.max(0.42, s.tipTime + 0.02)
		local recentJump = (clock - lastJumpPressedAt) <= 0.14
		local nearShelf = onShelf or (s.wasOnShelf and (clock - s.lastOnAt) <= 0.12)
		if inWindow and recentJump and nearShelf and not s.launched then
			triggerTrickLaunch(s, F)
		end

		if s.t >= s.tipTime then
			s.phase = "Slide"
			s.t = 0
		end
	elseif s.phase == "Slide" then
		-- Also honor late trick launch inside 0.42s total since Tip began.
		local sinceTip = s.tipTime + s.t
		local recentJump = (clock - lastJumpPressedAt) <= 0.12
		local nearShelf = onShelf or (s.wasOnShelf and (clock - s.lastOnAt) <= 0.12)
		if sinceTip <= 0.42 and recentJump and nearShelf and not s.launched then
			triggerTrickLaunch(s, F)
		end

		local slideU = math.clamp(s.t / math.min(0.65, s.holdTime), 0, 1)
		local bookProg = 0.25 + 0.75 * easeOutBackSmall(slideU)
		applyPose(s, fullAngle, bookProg, F, d, 14)

		if s.t >= s.holdTime and not onShelf then
			s.phase = "Recovery"
			s.t = 0
			F.sound("blip", s.boardHome.Position, 0.9, 0.35)
		end
	elseif s.phase == "Recovery" then
		local k = math.clamp(s.t / s.resetTime, 0, 1)
		local ease = 1 - smoothstep(k)
		applyPose(s, fullAngle * ease, ease, F, d, 0)
		if k >= 1 then
			snapHome(s)
		end
	end
end

return {
	tags = { "TrickShelf" },
	attach = attach,
	step = step,
}
