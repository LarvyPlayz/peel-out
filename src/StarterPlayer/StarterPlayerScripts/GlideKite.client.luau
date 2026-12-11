--!strict
--[[
	PEEL OUT Glide Kite (client): tag "GlideKite" (docs/art-revamp2/kiterun2-spec.md s2, s6, s7).
	Map data: the tagged (invisible) part sits at the BAR; its flat LookVector = the kite's facing. Child Model "Kite" (kite,
	strings, teal bar; pivot = the bar) is moved here: it follows above the rider, then flies home over ReturnTime.
	Catch in the air with no button: flat speed >= MinEntry, root within CatchRadius of the hang point (bar - HangDrop), kite
	home, flat travel within MaxYaw of the facing. Flight = a straight line from the hang point along heading x speed - Sink up
	(the body is projected onto it each step); heading = flat travel at the catch, speed = clamp(flat speed, MinSpeed, MaxSpeed).
	Exits: fresh jump (heading x speed + ReleaseUp), MaxTime (glide velocity), feet within 0.6 of a floor (glide velocity, a
	normal landing), blocked (moved < 30 % of the step for 0.1 s: drops, no fling). Body upright, facing the heading.
	shortcut: the kite's motion is local to each client (others see it at its perch); replicate it if players notice.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: ModuleScript)
local RideMath = require(Shared:WaitForChild("RideMath") :: ModuleScript)
local AirRideMath = require(Shared:WaitForChild("AirRideMath") :: ModuleScript)
local RideBody = require(script.Parent:WaitForChild("RideBody"))

local G, R = Config.Glide, Config.Rides
local UP = Vector3.yAxis
local flat = RideMath.flat
local HAND_BACK = 0.19 -- the Hang pose holds the hands this far behind the root (kiterun-layout.md "Stage 1")
local FLOOR_GAP = 0.6 -- feet this close above a floor end the glide (a normal landing)
local BLOCK_FRAC, BLOCK_TIME = 0.3, 0.1

local player = Players.LocalPlayer

type Kite = {
	part: BasePart,
	model: Model?,
	rest: CFrame?,
	home: boolean,
	from: CFrame?, -- pivot the kite flies home from
	returnAt: number,
}
type Active = {
	k: Kite,
	body: RideBody.Body,
	heading: Vector3,
	speed: number, -- flat glide speed
	start: Vector3, -- flight line start (the hang point at the catch)
	dir: Vector3, -- flight line direction (unit)
	fly: number, -- speed along the line
	along: number,
	blocked: number,
	prev: Vector3,
}

local kites: { [BasePart]: Kite } = {}
local active: Active? = nil
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = true

local function register(inst: Instance)
	if not inst:IsA("BasePart") or kites[inst] then
		return
	end
	local m = inst:FindFirstChild("Kite")
	kites[inst] = {
		part = inst,
		model = if m and m:IsA("Model") then m else nil,
		rest = if m and m:IsA("Model") then m:GetPivot() else nil,
		home = true,
		from = nil,
		returnAt = 0,
	}
end
for _, inst in CollectionService:GetTagged("GlideKite") do
	register(inst)
end
CollectionService:GetInstanceAddedSignal("GlideKite"):Connect(register)
CollectionService:GetInstanceRemovedSignal("GlideKite"):Connect(function(inst)
	kites[inst :: BasePart] = nil
end)

local function finish(a: Active, fling: Vector3?)
	active = nil
	local k = a.k
	k.from, k.returnAt = if k.model then k.model:GetPivot() else nil, os.clock()
	RideBody.fade(k.model, false)
	RideBody.stop(a.body, fling)
end

local function release(a: Active, why: string)
	if why == "blocked" then
		finish(a, -UP * G.Sink) -- drops where it stopped: no fling into or off the wall
	else
		finish(a, AirRideMath.glideExit(a.heading, a.speed, G, why))
	end
end

local function tryCatch(hum: Humanoid, root: BasePart)
	local pos, fv = root.Position, flat(root.AssemblyLinearVelocity)
	if fv.Magnitude < G.MinEntry then
		return
	end
	for _, k in kites do
		local hangAt = k.part.Position - UP * G.HangDrop
		if k.home and k.part:IsDescendantOf(workspace) and (pos - hangAt).Magnitude <= G.CatchRadius
			and AirRideMath.withinYaw(fv, k.part.CFrame.LookVector, G.MaxYaw) then
			local heading = fv.Unit
			local speed = AirRideMath.glideSpeed(fv.Magnitude, G)
			local gv = AirRideMath.glideVelocity(heading, speed, G.Sink)
			k.home = false
			active = {
				k = k,
				body = RideBody.start(hum, root, "glide", heading),
				heading = heading,
				speed = speed,
				start = hangAt,
				dir = gv.Unit,
				fly = gv.Magnitude,
				along = math.max((pos - hangAt):Dot(gv.Unit), 0),
				blocked = 0,
				prev = pos,
			}
			return
		end
	end
end

local function steer(a: Active, dt: number)
	if G.Steer == 0 then
		return
	end
	local pm = game:GetService("StarterPlayer"):FindFirstChild("PlayerModule")
	local ctx = pm and pm:FindFirstChild("InputContexts")
	local ma = ctx and ctx:FindFirstChild("CharacterContext") and ctx.CharacterContext:FindFirstChild("MoveAction")
	local mv = if ma and ma:IsA("InputAction") then ma:GetState() else nil
	if typeof(mv) ~= "Vector2" or math.abs(mv.X) < 0.3 then
		return
	end
	-- re-anchor the line where the body is, then turn it (camera-right = A/D)
	a.start += a.dir * a.along
	a.along = 0
	a.heading = CFrame.Angles(0, -math.sign(mv.X) * math.rad(G.Steer) * dt, 0):VectorToWorldSpace(a.heading)
	local gv = AirRideMath.glideVelocity(a.heading, a.speed, G.Sink)
	a.dir, a.fly = gv.Unit, gv.Magnitude
end

local function drive(a: Active, dt: number, now: number)
	local root, hum = a.body.root, a.body.hum
	local pos = root.Position
	if now - a.body.caughtAt >= G.MaxTime then
		release(a, "time")
		return
	end
	rayParams.FilterDescendantsInstances = { root.Parent :: Instance } -- the kite's parts never collide (RespectCanCollide)
	local feet = hum.HipHeight + root.Size.Y / 2
	if workspace:Raycast(pos, -UP * (feet + FLOOR_GAP), rayParams) then
		release(a, "floor")
		return
	end
	a.blocked = AirRideMath.blockedTime(a.blocked, (pos - a.prev).Magnitude, a.fly * dt, dt, BLOCK_FRAC)
	a.prev = pos
	if a.blocked >= BLOCK_TIME then
		release(a, "blocked")
		return
	end
	steer(a, dt)
	a.along = math.max(a.along, (pos - a.start):Dot(a.dir))
	local v = RideMath.drive(pos, a.start + a.dir * a.along, a.dir, a.fly, R.Follow)
	RideBody.drive(a.body, v, a.heading, dt, a.fly)
end

RunService.PreSimulation:Connect(function(dt: number)
	local a = active
	if a then
		if RideBody.lost(a.body) or not a.k.part:IsDescendantOf(workspace) then
			finish(a, nil) -- death, removal, teleport or something else took the Humanoid: end quietly
		else
			drive(a, dt, os.clock())
		end
	elseif RideBody.free() then
		local hum, root = RideBody.airborne()
		if hum and root then
			tryCatch(hum, root)
		end
	end
end)

player.CharacterRemoving:Connect(function()
	local a = active
	if a then
		finish(a, nil)
	end
end)

RideBody.onJump(function()
	local a = active
	if a and os.clock() - a.body.caughtAt >= R.ExitLock then
		release(a, "jump")
	end
end)

-- visual kites, placed right before render: above the rider in flight, then home over ReturnTime
RunService.PreRender:Connect(function()
	local now = os.clock()
	local a = active
	for _, k in kites do
		local m, rest = k.model, k.rest
		if not (m and rest and m.Parent) then
			if not (a and a.k == k) then
				k.home = true
			end
			continue
		end
		if a and a.k == k then
			local root = a.body.root
			m:PivotTo(CFrame.lookAlong(root.Position + UP * G.HangDrop - a.heading * HAND_BACK, a.heading))
			RideBody.fade(m, true)
		elseif not k.home then
			local t = math.min((now - k.returnAt) / G.ReturnTime, 1)
			m:PivotTo((k.from or rest):Lerp(rest, t * t * (3 - 2 * t)))
			k.home = t >= 1
		end
	end
end)
