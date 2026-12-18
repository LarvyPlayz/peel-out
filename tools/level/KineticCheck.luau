-- Extra trajectory checks for mechanics outside Reach's single-flight model.
local h = require("./MapHarness")
local C, Reach = h.C, h.Reach
local wall = h.load("ReplicatedStorage/Shared/WallRunMath")
local V = h.env.Vector3.new
local up = V(0, 1, 0)
local _, sprint = Reach.speeds(C)
local ROOT = 2.47
local function point(b) return V((b[1] + b[2]) / 2, b[5], (b[3] + b[4]) / 2) end
local function inside(b, p) return p.X >= b[1] and p.X <= b[2] and p.Z >= b[3] and p.Z <= b[4] end
local function lands(start, velocity, b, legacy)
	local flat = V(velocity.X, 0, velocity.Z)
	local range = Reach.flight(C, flat.Magnitude, velocity.Y, b[5] - start.Y, legacy)
	return range and inside(b, start + flat.Unit * range)
end
-- Project a pumped point mass onto a moving, shortening rope. Test actual
-- swept anchors, including their velocity, before feeding the exit to Reach.
local function swing(e, start, dir, goal)
	local g, dt = C.Grapple, C.Ground.Tick / 2
	local function anchor(t)
		if e.at then return V(unpack(e.at)) end
		local a = math.sin(t * 2 * math.pi / e.period) * math.rad(e.ampDeg)
		local arm = V(unpack(e.look))
		return V(unpack(e.pivot)) + (arm * math.cos(a) + up:Cross(arm) * math.sin(a)) * e.armLen - up * e.ropeLen
	end
	for phase = 0, 11 do
		local t = phase * (e.period or 1) / 12
		local pos = start + up * ROOT
		local rel = anchor(t) - pos
		local length = rel.Magnitude
		if length > g.Range or length < g.MinDistance then continue end
		local v = dir * sprint + up * Reach.jumpVy(C) + rel.Unit * g.AttachBoost
		local target = math.max(g.MinLength, length * g.ReelTo)
		for step = 1, math.floor(math.min(g.MaxTime, 1.6) / dt) do
			local n = (anchor(t) - pos).Unit
			v += ((dir - n * n:Dot(dir)) * g.PumpAccel - up * 196.2) * dt
			t += dt
			local last = pos
			pos += v * dt
			length = math.max(target, length - g.ReelSpeed * dt)
			local radial = pos - anchor(t)
			if radial.Magnitude > length then
				pos = anchor(t) + radial.Unit * length
				v = (pos - last) / dt
			end
			local exit = v * g.ReleaseBoost + up * g.ReleaseUp
			if exit:Dot(dir) > 0 and exit.Y > 0 and (pos - start):Dot(dir) > 15 and lands(pos - up * ROOT, exit, goal, true) then
				return true
			end
		end
	end
	return false
end
-- Follow the entire chain at a single clock phase. Do not reset horizontal
-- speed or centre the runner over a target between contacts.
local function chain(start, dir, enemies, goal)
	local dt, tuning = C.Ground.Tick, C.Features.Enemies
	for frame = 0, 239 do
		local t = frame * dt
		local p = start
		local speed, vy = sprint, Reach.jumpVy(C)
		local nextEnemy = 1
		for step = 1, 360 do
			t += dt
			vy = math.max(-C.Jump.MaxFall, vy - (if vy < 0 then C.Jump.FallGravity else C.Jump.Gravity) * dt)
			if speed > C.Air.CruiseFloor then speed = math.max(C.Air.CruiseFloor, speed * math.exp(-C.Air.OverspeedDecay * dt)) end
			p += dir * speed * dt + up * vy * dt
			if vy >= 0 then continue end
			local e = enemies[nextEnemy]
			if not e then
				if p.Y <= goal[5] then
					if inside(goal, p) then return true end
					break
				end
				continue
			end
			local drone = e.kind == "puffDrone"
			local phase = (t + (e.offset or 0)) * e.speed
			local target
			if drone then
				target = V(unpack(e.at)) + V(e.span * math.sin(phase), e.bobAmp * math.sin(2 * phase), 0)
			else
				local a, b = V(unpack(e.a)), V(unpack(e.b))
				target = a:Lerp(b, 1 - math.abs((phase / (b - a).Magnitude) % 2 - 1))
			end
			local delta = p - target
			if delta.Y < -ROOT then break end
			if delta.Y <= (if drone then 1.3 else 1.4) and delta.X ^ 2 + delta.Z ^ 2 <= 3.1 ^ 2 then
				nextEnemy += 1
				vy = if drone then tuning.DroneUp else tuning.HopperUp
				if drone then
					speed += tuning.DroneForward
				end
			end
		end
	end
	return false
end
local routes = {
	ApexGauntlet = {
		[1] = {
			walls = {
				{ "CedarGrip", "CedarKick", "Turn" },
				{ "PineGrip", "PineKick", "CraneDock" },
				{
					"TowerGrip",
					"TowerKick",
					"CraneDock",
					true,
				},
			},
			swings = { { "CraneDock", V(165, 14, 0), V(1, 0, 0), "Spire" } },
		},
		[5] = { walls = { { "CrownGrip", "CrownKick", "Rig" } }, swings = { { "Rig", V(1250, 119, 16), V(1, 0, 0), "Roost" } } },
	},
	VinewildCanopy = {
		[2] = {
			walls = {
				{ "GaleEntry", "GaleKick", "BellTree", true },
				{ "BarkEntry", "BarkKick", "Elbow" },
				{
					"EastEntry",
					"EastKick",
					"BellTree",
				},
			},
			swings = { { "Buttress", V(-22, 10, -86), V(-1, 0, 0), "Crook" }, { "Crook", V(-74, 12, -74), V(0, 0, 1), "Split" } },
		},
		[4] = { swings = { { "SunPerch", V(-86, 77, -44), V(0, 0, 1), "Crown" } } },
	},
}
return function(id, i, section)
	local nodes = Reach.nodes(section)
	local route = routes[id][i] or {}
	local boards, grapples, enemies = {}, {}, {}
	local f = C.Features
	for _, e in section.entries do
		if e.kind == "brambleHopper" or e.kind == "puffDrone" then table.insert(enemies, e) end
		if e.kind == "wallRunBoard" or e.name == "GaleTower" or e.name == "GaleBark" then
			table.insert(boards, e)
		elseif e.kind == "movingGrapple" or e.kind == "grapple" then
			table.insert(grapples, e)
		elseif e.kind == "catchPeg" then
			local peg = f.CatchPeg
			assert(e.rungs == 4 and e.spacing / peg.RiseSpeed < 0.45 and peg.Window > 0.1)
			local release = V(unpack(e.base)) + up * (4 + 3 * e.spacing - 1.65 - ROOT)
			assert(lands(release, V(unpack(e.look)) * peg.VaultForward + up * peg.VaultUp, nodes.Loft or nodes.HighBough), "peg vault")
		elseif e.kind == "slingRing" then
			local dir = V(unpack(e.look))
			local goal = nodes.Rack or nodes.Railhead or nodes.Summit
			for _, u in { 0.55, 0.90, 1 } do
				local start = V(unpack(e.base)) - dir * (6.5 * u * u * (3 - 2 * u))
				local speed = e.power * (if u < 1 then f.SlingRing.SweetMultiplier else 1)
				for _, v in { speed, math.min(C.Momentum.MaxSpeed, speed) } do
					assert(lands(start, dir * v + up * e.lift, goal), "sling landing")
				end
			end
		elseif e.kind == "pad" then
			local power = e.power * C.Pad.SpeedPerPower
			local bounce = (power + math.clamp((C.Jump.MaxFall - 28) * 0.42, 0, power * 0.48)) * 1.45
			assert(lands(point(nodes.Impact), V(sprint, bounce, 0), nodes.Spring), "meteor")
		elseif e.kind == "pinwheel" then
			local angle = math.rad(40)
			local speed = math.min(e.maxSpeed, C.Pinwheel.MinSpeed + C.Pinwheel.Boost)
			local p = V(unpack(e.hub)) + V(e.radius * math.sin(angle), -e.radius * math.cos(angle) - ROOT, 0)
			assert(lands(p, V(math.cos(angle), math.sin(angle), 0) * speed, nodes.Porch), "wheel")
		elseif e.kind == "kite" then
			for _, v in { C.Glide.MinSpeed, C.Glide.MaxSpeed } do
				local p = V(unpack(e.bar)) + V(1.8 * v, -ROOT - C.Glide.HangDrop - 1.8 * C.Glide.Sink, 0)
				assert(C.Glide.MaxTime >= 1.8 and lands(p, V(v, C.Glide.ReleaseUp, 0), nodes.CrownRoad), "glide")
			end
		end
	end
	assert(#boards == #(route.walls or {}) and #grapples == #(route.swings or {}))
	if nodes.Stripe then
		assert(chain(point(nodes.Stripe), V(1, 0, 0), { enemies[1] }, nodes.Citrus), "picker stomp")
		assert(chain(V(86, 35, -10), V(0, 0, -1), { unpack(enemies, 2) }, nodes.Rack), "drone sequence")
	elseif nodes.Orchard and nodes.Shell then
		assert(chain(V(540, 39, 0), V(1, 0, 0), enemies, nodes.Arbour), "orchard stomp sequence")
	elseif nodes.Roost then
		assert(chain(V(1320, 121, 0), V(1, 0, 0), enemies, nodes.Garden), "crown stomp")
	else
		assert(#enemies == 0)
	end
	for j, e in boards do
		local grip, kick, goal, gale = unpack(route.walls[j])
		local a, b = point(nodes[grip]), point(nodes[kick])
		local normal = if e.look then V(unpack(e.look)) else V(0, 0, 1)
		local t = V(b.X - a.X, 0, b.Z - a.Z).Unit
		local center = V(unpack(e.center))
		local c = C.WallRun
		local distance = (a - center):Dot(normal) - e.size[3] / 2
		assert(wall.canAttach(t * sprint, normal, distance, 1, c))
		assert(math.max(math.abs((a - center):Dot(t)), math.abs((b - center):Dot(t))) <= e.size[1] / 2)
		local _, speed = wall.computeRunVelocity(t, sprint, 0, gale, c)
		local duration = (b - a):Dot(t) / speed
		local limit = if gale then c.GaleDuration else c.MaxDuration
		assert(duration <= limit)
		local exit = a + t * speed * duration + up * (5 * duration - 6 * duration * duration / limit)
		local v = wall.computeExitVelocity(t, normal, speed, true)
		assert(lands(exit, v, nodes[goal]), "wall kick misses " .. goal .. " from " .. tostring(exit))
	end
	for j, e in grapples do
		local from, p, dir, goal = unpack(route.swings[j])
		assert(inside(nodes[from], p) and p.Y == nodes[from][5])
		assert(swing(e, p, dir, nodes[goal]), "swing misses " .. goal)
	end
	for _, hop in section.hops do
		if hop.from:match("^Skip") then
			local k = tonumber(hop.from:sub(5))
			assert(k <= f.HydroWater.MaxSkips and hop.vy == f.HydroWater.SkipUp)
			assert(math.abs(hop.flat - sprint * f.HydroWater.Keep ^ k) < 0.01 and hop.flat >= f.HydroWater.MinSpeed)
		elseif hop.from == "Shell" then
			assert(hop.vy == f.Enemies.HopperUp and hop.flat == sprint)
		elseif hop.from:match("^Drone") then
			assert(
				hop.vy == f.Enemies.DroneUp
					and math.abs(
							hop.flat
								- (if hop.from == "Drone" or hop.from == "Drone1" then sprint else C.Air.CruiseFloor)
								- f.Enemies.DroneForward
						)
						< 0.01
			)
		end
	end
end
