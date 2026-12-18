--!strict
local player = game:GetService("Players").LocalPlayer
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local WallRunMath = require(Shared:WaitForChild("WallRunMath"))
local Body = require(script.Parent:WaitForChild("RideBody"))
local Juice = require(script.Parent:WaitForChild("Juice"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))
print(WallRunMath.selfTest(Config))

local c = (Config :: any).WallRun or WallRunMath.defaults
local up = Vector3.yAxis
local ray = RaycastParams.new()
ray.RespectCanCollide = true
local recent: { { normal: Vector3, time: number } } = {}
local active: any = nil

local function gale(): boolean
	return player:GetAttribute("PeelPop") == "GaleStride"
		and (tonumber(player:GetAttribute("PeelPopEndsAt")) or 0) > workspace:GetServerTimeNow()
end

local function wall(root: BasePart, dir: Vector3, boosted: boolean): RaycastResult?
	local hit = workspace:Raycast(root.Position, dir * c.Reach, ray)
	if not hit or math.abs(hit.Normal.Y) >= 0.25 then return nil end
	local inst: Instance? = hit.Instance
	local tagged, blocked = false, false
	while inst and inst ~= workspace do
		tagged = tagged or inst:HasTag("WallRun")
		blocked = blocked or inst:HasTag("NoWallJump")
		inst = inst.Parent
	end
	return if tagged or (boosted and not blocked) then hit else nil
end

local function release(kick: boolean, lost: boolean?)
	local a = active
	if not a then return end
	active = nil
	Juice.setCameraTilt(0)
	a.clearTrail()
	table.insert(recent, { normal = a.normal, time = os.clock() })
	local v = WallRunMath.computeExitVelocity(a.tangent, a.normal, a.speed, kick)
	Body.stop(a.body, if lost then nil else v)
	if kick then Juice.addMove("wallrun") end
end

-- Queue input until PreSimulation so Movement sees Physics for this whole press.
Body.onJump(function()
	if active then active.kick = true end
end)
Juice.SlideChanged.Event:Connect(function(on: boolean)
	if active and on then active.drop = true end
end)
local function cancel()
	release(false, true)
	table.clear(recent)
end
player.CharacterRemoving:Connect(cancel)
Juice.ResetFired.Event:Connect(cancel)

local function catch(now: number, boosted: boolean)
	if not Body.free() or Juice.slideHeld or player:GetAttribute("MeteorSlam") then return end
	local hum, root = Body.airborne()
	if not root or not hum or not root.Parent then return end
	local v = root.AssemblyLinearVelocity
	local flat = Vector3.new(v.X, 0, v.Z)
	if flat.Magnitude < c.MinEntry then return end
	ray.FilterDescendantsInstances = { root.Parent }
	for _, side in { -1, 1 } do
		local hit = wall(root, flat.Unit:Cross(up) * side, boosted)
		if not hit then continue end
		local n = Vector3.new(hit.Normal.X, 0, hit.Normal.Z).Unit
		local since = math.huge
		for _, prev in recent do
			if n:Dot(prev.normal) > 0.94 then since = math.min(since, now - prev.time) end
		end
		if not WallRunMath.canAttach(v, hit.Normal, hit.Distance, since, c) then continue end
		local t = up:Cross(n)
		if t:Dot(v) < 0 then t = -t end
		local body = Body.start(hum, root, "wallrun", t)
		if body.track then body.track:Stop(0.08) end
		active = {
			body = body,
			tangent = t,
			normal = n,
			entry = t:Dot(v),
			speed = t:Dot(v),
			lastStep = -math.huge,
			clearTrail = Juice.windRibbon(root, side * 0.85),
		}
		return
	end
end

game:GetService("RunService").PreSimulation:Connect(function(dt: number)
	local now, boosted = os.clock(), gale()
	while recent[1] and now - recent[1].time >= c.Recatch do
		table.remove(recent, 1)
	end
	local a = active
	if not a then
		-- ChangeState takes effect during simulation. Check for a lost ride next frame.
		catch(now, boosted)
		return
	end
	if Body.lost(a.body) then
		release(false, true)
		return
	end
	local age = now - a.body.caughtAt
	local hit = wall(a.body.root, -a.normal, boosted)
	if a.kick or a.drop or not hit or hit.Normal:Dot(a.normal) < 0.8 or age >= (if boosted then c.GaleDuration else c.MaxDuration) then
		release(a.kick == true)
		return
	end
	a.normal = Vector3.new(hit.Normal.X, 0, hit.Normal.Z).Unit
	local t = up:Cross(a.normal)
	a.tangent = if t:Dot(a.tangent) < 0 then -t else t
	local velocity, speed = WallRunMath.computeRunVelocity(a.tangent, a.entry, age, boosted, c)
	a.speed = speed
	Body.drive(a.body, velocity + a.normal * (1.55 - hit.Distance) * 9, a.tangent, dt, speed)
	Juice.setCameraTilt(-workspace.CurrentCamera.CFrame.RightVector:Dot(a.normal) * c.Tilt)
	if now - a.lastStep > 4.6 / speed then
		a.lastStep = now
		Sfx.cue("step", 1.25, 0.65)
	end
end)
