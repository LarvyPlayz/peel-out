-- Level tools: the ONE generic builder for data-driven course sections (docs/art-revamp2/feature-library.md "Level tools").
-- A section is a plain Luau table (validated offline first: lune run tools/level/check.luau <dir>); a course shell (e.g.
-- LanternRooftops.luau) loads it and calls  LevelBuilder(ctx, section)  with its ctx (origin L(), ride constructors, Kit, FK).
-- Coordinates are course-local {x, y, z} arrays; heights are deck tops. Every entry is { kind = "...", ... }:
--   house / deck   name, box = {x0, x1, z0, z1}, top                 solid building (street -> top) / deck on a pier
--   part           name, center, size, color? ("TIMBER" / "CREAM" / ... or hex), transparency?, noKick? (tag NoWallJump), collide? (default true)
--   wall           center, size                                     Kit.wjWall kick wall
--   start          at, facing                                       Kit start disc (once per course)
--   banana / golden / checkpoint   at (checkpoint: i)               required banana / skill reward / checkpoint disc
--   sign           text, at, facing?, width?
--   pad            name?, at = {x, deckTop, z}, power                Spring Pad (trampoline)
--   zip            a, b, mastFloor?, stopFloor?                     Kite Line: rope from a (higher) to b; floors = local tops
--   rail           pts = { {x, y, z}, ... }, postFloor?             Peel Rail along its top line
--   post           at = {x, floorY, z}, ringY, restAngle (rad)      Ribbon Post
--   pinwheel       hub, forward, radius, maxSpeed?, floorY, side
--   kite           bar, facing                                      Glide Kite
--   hoop           at, fwd, speed                                   wind hoop (LaunchHoop)
--   node           name, box + top or center + size                validator-only reference (built: nothing)
--   grapple        name?, at, craneBase?, color? (default TEAL)       swing ring (hold grapple)
--   staticBridge   name?, a, b, width (+ center / size for the validator)   fixed walkway ramp (Kit.bridge)
--   finish         center, size, mapId?                             the Finish trigger box at the map root
--   part look      optional flat facing for rotated parts (chamfers)
--   lights         a, b, n?                                         Kit.stringLights (decor)   lantern: at (Kit.hangingLantern)   banner: at
--   Feature Library (FeatureKit; look = a flat direction {x, 0, z}):
--   crumble center, size | bridge a, b, n, width, chain | tilt hinge, look, size | lily top, r | mushroom top | updraft base, height, r
--   gust center, look, size | boost center (on the deck top), look, size | conveyor center, look, size, speed? | pendulum hinge, look, len,
--   size, knock, offset?, amp?, period? | timed center, look, size, offset? | roller center, look, length, r, speed? | cannon base, target,
--   apex? | geyser base, height, offset? | slick center, size | plate top, id | gate center, size, id
--   wave 2 (center = top-surface centre for slabs): honey / mud / skim / slip center, look?, size | rubberWall center, look, size |
--   bumper base, height?, r? | cloud top, w? | bubble top, r? | phase center, size, phase (0/1) | switch center, size, set ("A"/"B") |
--   lift center, size, rise, period?, phase? | drift center, size, offset {x,y,z}, period?, airship?, phase? | current / waterfall
--   center, look, size | lowgrav center, size | vault base, look, height? | balloon at
--   wave 3: flip center (top), look (= flip axis is its RightVector... axis = local X), size, offset? | ferris hub, look (axle along look),
--   r, n?, w?, period? | ropeBridge a, b, n?, width? | cart pts {{x,y,z}...} (feet line), boat?, speed? | pipe pts, speed? | boulder
--   start, r?, offset, phase? | slingshot / catapult base, target, apex? | timedDoor center, look, size, period? | key at, id |
--   keyDoor center, look, size, id | ringGate center, look (through-direction), id, index, count, limit? | prize at, id (golden
--   revealed by ring run id) | secretWall center, look, size | quarterPipe base, look, width, radius, maxDeg? | slideTunnel a, b,
--   width, clear? | drum center, look, length, r?, speed?
--   power-ups: peelPop / powerupSpot at, pop (Config.PeelPops.Kinds key) -> a tagged PowerupSpot (+ the stand while Stands ~= false) | ghostBlock center, look?, size (Phase Fruit passes) |
--   breakWall center, look?, size (Big Zippit smashes). Hops may carry pop = "ZestRush" / "SpringSeed" / "FeatherPeel".
-- `hops` in the same table are for the validator only; the builder ignores them.
return function(ctx: any, section: any): (number, { string })
	local L, Kit, FK, geo, deco = ctx.L, ctx.Kit, ctx.FK, ctx.geo, ctx.deco
	local function P(t: { number }): Vector3
		return L(t[1], t[2], t[3])
	end
	local function D(t: { number }?): Vector3
		local v = if t then Vector3.new(t[1], t[2] or 0, t[3]) else Vector3.new(0, 0, -1)
		return Vector3.new(v.X, 0, v.Z).Unit
	end
	local function V(t: { number }): Vector3
		return Vector3.new(t[1], t[2], t[3])
	end
	local function look(center: { number }, dir: { number }?): CFrame
		local c = P(center)
		return CFrame.lookAlong(c, D(dir))
	end
	local function color(c: any): Color3?
		if c == nil then
			return nil
		end
		return ctx.colors[c] or Color3.fromHex(c)
	end
	local B = {}
	function B.house(e)
		ctx.house(e.name, e.box[1], e.box[2], e.box[3], e.box[4], e.top, color(e.color))
	end
	function B.deck(e)
		ctx.deckP(e.name, e.box[1], e.box[2], e.box[3], e.box[4], e.top, color(e.color))
	end
	function B.part(e)
		local p = ctx.part({ Name = e.name or "Part", Size = V(e.size), CFrame = if e.look then look(e.center, e.look) else CFrame.new(P(e.center)),
			Color = color(e.color) or ctx.colors.STONE_MID,
			Transparency = e.transparency or 0, CanCollide = e.collide ~= false, Material = Enum.Material.SmoothPlastic }, geo)
		if e.noKick then
			ctx.CollectionService:AddTag(p, "NoWallJump")
		end
	end
	function B.node(_e) end -- validator-only reference box (cross-section decks, release points): nothing is built
	function B.grapple(e) -- swing ring (Kit.grapple), crane post from craneBase when given; ring recoloured (default teal = use)
		local before = {}
		for _, d in geo:GetChildren() do
			before[d] = true
		end
		Kit.grapple(P(e.at), geo, e.craneBase and P(e.craneBase) or nil)
		local c = color(e.color or "TEAL")
		for _, d in geo:GetChildren() do
			if not before[d] then
				if e.name and d:IsA("BasePart") and ctx.CollectionService:HasTag(d, "GrapplePoint") then
					d.Name = e.name
				end
				for _, q in d:GetDescendants() do
					if q:IsA("BasePart") and q.Name:find("Ring") then
						q.Color = c :: Color3
					end
				end
			end
		end
	end
	function B.staticBridge(e) -- fixed walkway ramp (Kit.bridge) from a to b; center / size are validator metadata only
		Kit.bridge(P(e.a), P(e.b), e.width, geo, e.name or "Bridge") -- Kit's own planks look
	end
	function B.finish(e) -- the course Finish trigger (map root): invisible, no collision / query, touchable
		local f = ctx.part({ Name = "Finish", Size = V(e.size), CFrame = CFrame.new(P(e.center)), Transparency = 1, CanCollide = false, CanQuery = false,
			CanTouch = true }, ctx.map)
		f:SetAttribute("MapId", e.mapId or ctx.map.Name)
	end
	function B.wall(e)
		Kit.wjWall(CFrame.new(P(e.center)), V(e.size), geo)
	end
	function B.start(e)
		Kit.start(P(e.at), ctx.map, D(e.facing))
	end
	function B.banana(e)
		ctx.banana(e.at[1], e.at[2], e.at[3])
	end
	function B.golden(e)
		ctx.golden(e.at[1], e.at[2], e.at[3])
	end
	function B.checkpoint(e)
		ctx.checkpoint(e.i, e.at[1], e.at[2], e.at[3])
	end
	function B.sign(e)
		local p = P(e.at)
		Kit.sign(e.text, p.X, p.Y, p.Z, deco, e.facing and D(e.facing) or nil, e.width)
	end
	function B.pad(e)
		ctx.pad(e.name or "Pad", e.at[1], e.at[2], e.at[3], e.power)
	end
	function B.zip(e)
		ctx.zipLine(e.name or "KiteLine", P(e.a), P(e.b), e.mastFloor and (ctx.K.Y + e.mastFloor), e.stopFloor and (ctx.K.Y + e.stopFloor), geo)
	end
	function B.rail(e)
		local pts = {}
		for _, t in e.pts do
			table.insert(pts, P(t))
		end
		ctx.grindRail(e.name or "PeelRail", pts, e.postFloor and (ctx.K.Y + e.postFloor), geo)
	end
	function B.post(e)
		local p = P(e.at)
		ctx.ribbonPost(e.name or "RibbonPost", p.X, p.Y, p.Z, ctx.K.Y + e.ringY, e.restAngle, geo)
	end
	function B.pinwheel(e)
		ctx.pinwheel(e.name or "Pinwheel", P(e.hub), D(e.forward), e.radius, e.maxSpeed, ctx.K.Y + e.floorY, e.side, geo)
	end
	function B.kite(e)
		ctx.glideKite(e.name or "GlideKite", P(e.bar), D(e.facing), geo)
	end
	function B.hoop(e)
		ctx.hoop(e.name or "Hoop", P(e.at), V(e.fwd), e.speed)
	end
	function B.lights(e)
		Kit.stringLights(P(e.a), P(e.b), deco, e.n)
	end
	function B.lantern(e)
		Kit.hangingLantern(P(e.at), deco)
	end
	function B.tree(e) -- decor: an orchard tree on a deck corner
		Kit.tree(P(e.at), deco, e.scale)
	end
	function B.banner(e)
		Kit.banner(P(e.at), color(e.color) or ctx.colors.CORAL, deco)
	end
	-- Feature Library
	function B.crumble(e)
		FK.crumble(CFrame.new(P(e.center)), V(e.size), geo)
	end
	function B.bridge(e)
		FK.bridge(P(e.a), P(e.b), e.n, e.width, geo, e.chain)
	end
	function B.tilt(e)
		FK.tilt(look(e.hinge, e.look), V(e.size), geo, e.name)
	end
	function B.lily(e)
		FK.lily(P(e.top), e.r, geo)
	end
	function B.mushroom(e)
		FK.mushroom(P(e.top), geo)
	end
	function B.updraft(e)
		FK.updraft(P(e.base), e.height, e.r, geo)
	end
	function B.gust(e)
		FK.gust(look(e.center, e.look), V(e.size), geo)
	end
	function B.boost(e)
		FK.boost(look(e.center, e.look), V(e.size), geo)
	end
	function B.conveyor(e)
		FK.conveyor(look(e.center, e.look), V(e.size), e.speed, geo)
	end
	function B.pendulum(e)
		FK.pendulum(look(e.hinge, e.look), e.len, V(e.size), e.knock == true, geo, e.offset, e.amp, e.period)
	end
	function B.timed(e)
		FK.timed(look(e.center, e.look), V(e.size), geo, e.offset)
	end
	function B.roller(e)
		FK.roller(look(e.center, e.look), e.length, e.r, geo, e.speed)
	end
	function B.cannon(e)
		FK.cannon(P(e.base), P(e.target), geo, e.apex)
	end
	function B.geyser(e)
		FK.geyser(P(e.base), e.height, geo, e.offset)
	end
	function B.slick(e)
		FK.slick(CFrame.new(P(e.center)), V(e.size), geo)
	end
	function B.plate(e)
		FK.plate(P(e.top), e.id, geo)
	end
	function B.gate(e)
		FK.gate(CFrame.new(P(e.center)), V(e.size), e.id, geo)
	end

	-- Feature Library wave 2
	local function top(e): CFrame
		return look(e.center, e.look)
	end
	function B.honey(e)
		FK.honey(top(e), V(e.size), geo)
	end
	function B.mud(e)
		FK.mud(top(e), V(e.size), geo)
	end
	function B.rubberWall(e)
		FK.rubberWall(look(e.center, e.look), V(e.size), geo)
	end
	function B.bumper(e)
		FK.bumper(P(e.base), geo, e.height, e.r)
	end
	function B.skim(e)
		FK.skim(top(e), V(e.size), geo)
	end
	function B.cloud(e)
		FK.cloud(P(e.top), e.w or 7, geo)
	end
	function B.bubble(e)
		FK.bubble(P(e.top), e.r or 3, geo)
	end
	function B.phase(e)
		FK.phase(top(e), V(e.size), e.phase or 0, geo)
	end
	function B.switch(e)
		FK.switch(top(e), V(e.size), e.set or "A", geo)
	end
	function B.lift(e)
		FK.lift(top(e), V(e.size), e.rise, geo, e.period, e.phase)
	end
	function B.drift(e)
		FK.drift(top(e), V(e.size), V(e.offset), geo, e.period, e.airship == true, e.phase)
	end
	function B.current(e)
		FK.current(look(e.center, e.look), V(e.size), geo)
	end
	function B.waterfall(e)
		FK.waterfall(look(e.center, e.look), V(e.size), geo)
	end
	function B.lowgrav(e)
		FK.lowgrav(CFrame.new(P(e.center)), V(e.size), geo)
	end
	function B.slip(e)
		FK.slip(top(e), V(e.size), geo)
	end
	function B.vault(e)
		FK.vault(P(e.base), D(e.look), geo, e.height)
	end
	function B.balloon(e)
		FK.balloon(P(e.at), geo)
	end

	-- Feature Library wave 3
	local function pts(list): { Vector3 }
		local out = {}
		for _, t in list do
			table.insert(out, P(t))
		end
		return out
	end
	function B.flip(e)
		FK.flip(look(e.center, e.look), V(e.size), geo, e.offset)
	end
	function B.ferris(e)
		FK.ferris(look(e.hub, e.look), e.r, e.n or 6, e.w or 6, geo, e.period)
	end
	function B.ropeBridge(e)
		FK.ropeBridge(P(e.a), P(e.b), e.n or 8, e.width or 6, geo)
	end
	function B.cart(e)
		FK.cart(pts(e.pts), geo, e.boat == true, e.speed)
	end
	function B.pipe(e)
		FK.pipe(pts(e.pts), geo, e.speed)
	end
	function B.boulder(e)
		FK.boulder(P(e.start), e.r or 4, V(e.offset), geo, e.phase)
	end
	function B.slingshot(e)
		FK.slingshot(P(e.base), P(e.target), geo, e.apex)
	end
	function B.catapult(e)
		FK.catapult(P(e.base), P(e.target), geo, e.apex)
	end
	function B.timedDoor(e)
		FK.timedDoor(look(e.center, e.look), V(e.size), e.period or 6, geo)
	end
	function B.key(e)
		FK.key(P(e.at), e.id, geo)
	end
	function B.keyDoor(e)
		FK.keyDoor(look(e.center, e.look), V(e.size), e.id, geo)
	end
	function B.ringGate(e)
		FK.ringGate(look(e.center, e.look), e.id, e.index, e.count, e.limit or 10, geo)
	end
	function B.prize(e) -- a golden banana hidden until ring run e.id is beaten
		local g = ctx.golden(e.at[1], e.at[2], e.at[3])
		g:SetAttribute("RevealBy", e.id)
	end
	function B.secretWall(e)
		FK.secretWall(look(e.center, e.look), V(e.size), geo)
	end
	function B.quarterPipe(e)
		FK.quarterPipe(look(e.base, e.look), e.width, e.radius, geo, e.maxDeg)
	end
	function B.slideTunnel(e)
		FK.slideTunnel(P(e.a), P(e.b), e.width, e.clear or 4, geo)
	end
	function B.drum(e)
		FK.drum(look(e.center, e.look), e.length, geo, e.r, e.speed)
	end

	-- Kinetic kit. Base is the foot of a rack/yoke/totem. Center denotes a volume.
	function B.wallRunBoard(e)
		FK.wallRunBoard(look(e.center, e.look), V(e.size), geo)
	end
	function B.slingRing(e)
		local cf = look(e.base or e.center or e.at, e.look)
		if not e.base then cf -= Vector3.yAxis * 3.5 end
		local ring = FK.slingRing(cf, e.power, e.lift, geo)
		if e.chargeTime then ring:SetAttribute("ChargeTime", e.chargeTime) end
	end
	function B.catchPeg(e)
		FK.catchPeg(look(e.base or e.at or e.center, e.look), e.rungs, e.spacing, geo)
	end
	function B.movingGrapple(e)
		local crane = FK.movingGrapple(P(e.pivot), D(e.look), e.armLen, e.ropeLen, e.ampDeg, e.period, e.offset, geo)
		if e.mode then crane:SetAttribute("Mode", e.mode) end
	end
	function B.hydroWater(e)
		FK.hydroWater(look(e.center, e.look), V(e.size), geo)
	end
	function B.brambleHopper(e)
		FK.brambleHopper(P(e.a), P(e.b), e.speed, e.offset, geo)
	end
	function B.puffDrone(e)
		FK.puffDrone(P(e.at or e.pos), e.bobAmp, e.span, e.speed, e.offset, geo)
	end
	function B.slamTotem(e)
		FK.slamTotem(P(e.base), e.rise, V(e.size), e.period, e.offset, geo)
	end
	function B.flareSwitch(e)
		FK.flareSwitch(P(e.at or e.pos), e.id, geo)
	end

	-- family G: Peel Pops (power-up fruit stands) and what they open
	-- Power-up placements: always a tagged `PowerupSpot` part (attribute Kind: Speed / SuperJump / Feather / Glide / Shield / Magnet /
	-- Mini / Big / Phase / Rocket, plus Why) for the power-up system to wire (lead, 2026-12-11: power-ups move to a separate trial
	-- run); and, while Config.PeelPops.Stands is not false, the existing Peel Pop fruit stand so the route stays beatable tonight.
	local SPOT_KIND = { ZestRush = "Speed", SpringSeed = "SuperJump", FeatherPeel = "Feather", GlideLeaf = "Glide", BubbleShield = "Shield",
		BananaMagnet = "Magnet", MiniZippit = "Mini", BigZippit = "Big", PhaseFruit = "Phase", RocketPop = "Rocket" }
	local POP_COLOR = { GaleStride = "48E5C2", FlareCitrus = "FF6E40", BloomPod = "6FD9AD", AnchorLash = "5BE7FF" }
	function B.peelPop(e)
		local spot = ctx.part({ Name = "PowerupSpot", Size = Vector3.new(3, 3, 3), CFrame = CFrame.new(P(e.at) + Vector3.new(0, 3, 0)), Transparency = 1,
			CanCollide = false, CanQuery = false, CanTouch = false }, geo)
		ctx.CollectionService:AddTag(spot, "PowerupSpot")
		spot:SetAttribute("Kind", SPOT_KIND[e.pop] or e.pop)
		spot:SetAttribute("Why", e.why)
		local PP = ctx.Config.PeelPops
		local def = PP and PP.Kinds and PP.Kinds[e.pop]
		local tint = if def then def.color elseif POP_COLOR[e.pop] then Color3.fromHex(POP_COLOR[e.pop]) else nil
		if tint and (not PP or PP.Stands ~= false) then
			FK.peelPop(P(e.at), e.pop, geo, tint)
		end
	end
	B.powerupSpot = B.peelPop -- same thing, by its new name
	function B.ghostBlock(e)
		FK.ghostBlock(look(e.center, e.look), V(e.size), geo)
	end
	function B.breakWall(e)
		FK.breakWall(look(e.center, e.look), V(e.size), geo)
	end

	local made, problems = 0, {}
	for i, e in section.entries or {} do
		local f = B[e.kind]
		if not f then
			table.insert(problems, ("entry %d: unknown kind %s"):format(i, tostring(e.kind)))
			continue
		end
		local before = {}
		if e.why then
			for _, d in geo:GetChildren() do
				before[d] = true
			end
		end
		local ok, err = pcall(f, e)
		if ok and e.why then -- the placement's reason travels with it (Studio: select it, read the Why attribute)
			for _, d in geo:GetChildren() do
				if not before[d] then
					d:SetAttribute("Why", e.why)
				end
			end
		end
		if ok then
			made += if e.kind == "node" then 0 else 1
		else
			table.insert(problems, ("entry %d (%s %s): %s"):format(i, tostring(e.kind), tostring(e.name or ""), tostring(err)))
		end
	end
	return made, problems
end
