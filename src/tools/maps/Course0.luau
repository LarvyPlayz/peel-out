-- Builds Workspace.Maps.Course_0 ("Practice Park"): one station per move from docs/movement-v2.md, in learning order.
-- Run in Studio Edit mode (execute_luau). Re-runnable. Helpers + palette come from Kit.luau (served by the Sync http server).
-- Route: X = -6000 (Fable C2 S1: ≥ 4,000 studs between map bounding boxes, so no other map is ever in view), starts at Z = 0 and runs toward -Z. Falling below Y = -70 resets you to Start (client), so no kill bricks.
-- Physics used for the gap math (Config.luau): g = 196.2, heavy fall ×1.45 (284.5) after normal jumps only,
-- run 30, jump vy 58 (apex 8.5), long jump h = max(slide,30)·1.03+3 with vy 52 (bonus capped at BoostCap 55, faster slides kept),
-- slide start min(max(v+14, 45), 50) unless already faster (kept, never cut), dive h = max(h,32)+9, vy ≥ 16,
-- wall kick out 30 / up 52, bounce pad sets vy = Power.
local Kit = loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/tools/maps/Kit.luau?t=" .. os.clock()))()
local CollectionService = game:GetService("CollectionService")
local C, part, island, bridge, ladder, wjWall, grapple, bounce, banana, sign =
	Kit.C, Kit.part, Kit.island, Kit.bridge, Kit.ladder, Kit.wjWall, Kit.grapple, Kit.bounce, Kit.banana, Kit.sign

-- ── build ───────────────────────────────────────────────────────
local course, maps, M = Kit.newMap("Course_0")
local bananas, cps, geo, deco = M.Bananas, M.Checkpoints, M.Geometry, M.Decor

local X = -6000
local function v(y: number, z: number): Vector3
	return Vector3.new(X, y, z)
end
local cpN = 0
local function checkpoint(topY: number, z: number)
	cpN += 1
	Kit.checkpoint(cpN, v(topY, z), cps)
end
local nB = 0
local function b(y: number, z: number)
	nB += 1
	banana(nB, v(y, z), bananas)
end
local function rampWithLip(a: Vector3, len: number, name: string): Vector3
	return Kit.rampWithLip(a, Vector3.new(0, 0, -1), len, geo, name) -- 15° down toward -Z, 16 wide
end

-- ── Start ──
island("StartIsle", X, 0, 0, 14, geo) -- far edge Z -14: 14 studs of run-up (run reaches 30 in 0.6 s ≈ 15 studs)
Kit.start(v(0, 0), course)

-- ── 1. Run + jump: gaps 12 / 14 / 16 ──
-- running jump at 30: rise 58/196.2 = 0.296 s + fall 8.5 at 284.5 = 0.244 s → 0.54 s × 30 = 16.2 studs flat
sign("RUN + JUMP!", X + 8, 0, -8, geo)
bridge(v(0, -26), v(0, -38), 10, geo, "Hop1") -- gap 12: Z -14 → -26 (4 studs spare)
bridge(v(0, -52), v(0, -64), 10, geo, "Hop2") -- gap 14: Z -38 → -52 (2 spare)
b(3, -32)
b(3, -58)
-- gap 16: Z -64 → -80, landing 2 lower: fall 10.5 at 284.5 = 0.272 s → 0.568 s × 30 = 17.0 studs (+ body width)
island("SlideIsle", X, -2, -92, 12, geo) -- Z -80 … -104
task.wait()

-- ── 2. Slide under the low bar → long jump over 24 ──
checkpoint(-2, -92)
sign("SLIDE + JUMP = LONG JUMP!", X + 8, -2, -96, geo)
bridge(v(-2, -100), v(-2, -130), 10, geo, "SlideRun") -- 20 studs of run-up from CP1 to the bar
-- Low bar: underside 3.8 above the deck. Sliding collides only up to the root top (3.47); standing (head top 5.94) can't pass.
part({ Name = "SlideBar", Size = Vector3.new(14, 1, 1.5), CFrame = CFrame.new(X, -2 + 3.8 + 0.5, -124.75), Color = C.timber,
	Material = Enum.Material.WoodPlanks }, geo)
for _, side in { -1, 1 } do
	part({ Name = "SlideBarPost", Size = Vector3.new(1, 7.8, 1), CFrame = CFrame.new(X + side * 6.5, -2 + 3.8 - 3.9, -124.75),
		Color = C.timber, Material = Enum.Material.WoodPlanks }, geo)
end
for i = 0, 3 do
	part({ Name = "SlideStrip", Size = Vector3.new(6, 0.1, 1.2), CFrame = CFrame.new(X, -1.95, -110 - i * 5), Color = C.gold,
		Material = Enum.Material.Neon, Transparency = 0.35, CanCollide = false, CanQuery = false }, geo)
end
b(-0.25, -126.5) -- right behind the bar at slide height: the slide collects it
-- edge Z -130 is 5.25 past the bar → jump ~0.25 s into the slide at ~36: h = 36·1.05+6 = 43.8
-- gap 24: Z -130 → -154, landing 5 lower: rise 50/196.2 = 0.255 s + fall 11.37 = 0.340 s → 0.595 s × 43.8 = 26.1 (fresh 40 → 28.6)
island("RampIsle", X, -7, -166, 12, geo) -- Z -154 … -178
task.wait()

-- ── 3. Long 15° downhill → 5° lip → 38-stud gap ──
checkpoint(-7, -166)
sign("SLIDE DOWNHILL, THEN JUMP!", X + 8, -7, -168, geo)
-- 70 long: drops 70·sin15 = 18.12 over 67.61; lip rises 0.52 over 5.98 → lip end (Y -24.60, Z -245.59)
local lip3 = rampWithLip(v(-7, -172), 70, "BigRamp")
-- slope slide accel 196.2·sin15·1.6 = 81/s² over 70 studs → hits the 90 cap; spec floor is ≥ 55
-- gap 38 → Z -283.59, landing 8 lower: rise 0.255 + fall 14.37 = 0.383 → 0.638 s × (55·1.05+6 = 63.75) = 40.7 (at 90: 64.1)
-- banana mid-gap: long-jump feet sit ~6 above the lip at the midpoint at any speed (vy fixed 50) → body 6…11; hitbox ±2.25
b(lip3.Y + 8.5, lip3.Z - 19)
island("BigLanding", X, lip3.Y - 8, lip3.Z - 38 - 24, 24, geo) -- r 24 catches 40.7 … 64.1 (spans 38 … 86 past the lip)
task.wait()

-- ── 4. Dive gap 22 ──
local big = lip3.Z - 62 -- BigLanding centre
checkpoint(lip3.Y - 8, big)
sign("SLIDE + JUMP AGAIN!", X + 10, lip3.Y - 8, big - 12.4, geo)
-- far edge Z big-24; running jump alone ≈ 17.4 (landing 3 lower) → can't make 22
-- jump + dive at apex: 0.296 s × 30 = 8.9, then h 41 with vy 16 falling 11.5 ≈ 0.35-0.42 s → 14-17 → 23-26 total
local diveTop = lip3.Y - 11
local diveZ = big - 24 - 22 - 12 -- near edge 22 past BigLanding's far edge
island("DiveLanding", X, diveTop, diveZ, 12, geo)
b(diveTop + 3, diveZ + 7.6)
task.wait()

-- ── 5. Wall-jump chimney: 12 wide, 24 tall, ledge 20 up ──
checkpoint(diveTop, diveZ - 2.4)
sign("JUMP WALL TO WALL!", X + 8, diveTop, diveZ - 4.4, geo)
local chim = diveZ - 24.4 -- chimney centre Z (walls span ±10)
bridge(v(diveTop, diveZ - 10.4), v(diveTop, chim), 12, geo, "ChimneyFloor") -- exactly as wide as the gap: no way around
for _, side in { -1, 1 } do -- inner faces at X ±6 → 12 wide
	wjWall(CFrame.new(X + side * 7, diveTop + 12, chim), Vector3.new(2, 24, 20), geo)
end
-- each kick: 10 studs across at 30 = 0.33 s, rising 52·0.33 − 98.1·0.33² = 6.5 → jump 8.5 + 3 kicks ≈ 28 > 20 (spec: ≥ 22)
local ledgeTop = diveTop + 20
part({ Name = "ChimneyLedge", Size = Vector3.new(12, 1.5, 20), CFrame = CFrame.new(X, ledgeTop - 0.75, chim - 10), Color = C.peach,
	Material = Enum.Material.WoodPlanks, Variant = "Sky_PeachWood" }, geo) -- Z chim … chim-20, first half between the walls
b(ledgeTop + 3, chim - 6)
task.wait()

-- ── 6. Grapple swing over 40 ──
local ledgeEnd = chim - 20
checkpoint(ledgeTop, ledgeEnd + 5)
sign("HOLD E TO SWING", X + 5, ledgeTop, ledgeEnd + 4, geo)
-- ring 22 above mid-gap: √(20² + 22²) = 29.7 from both edges (range 60); long jump + dive tops out ≈ 32 < 40
grapple(v(ledgeTop + 22, ledgeEnd - 20), geo)
local swingZ = ledgeEnd - 40 - 14 -- near edge 40 past the ledge end, same height
island("SwingLanding", X, ledgeTop, swingZ, 14, geo)
b(ledgeTop + 3, swingZ + 8)
task.wait()

-- ── 7. Bounce pad (Power 95) up to a 26-high cliff, ladder down ──
local F = ledgeTop -- station floor
checkpoint(F, swingZ - 2)
sign("BOUNCE UP!", X + 10, F, swingZ - 6, geo)
bridge(v(F, swingZ - 12), v(F, swingZ - 32), 12, geo, "BounceRun")
local padZ = swingZ - 24
-- vy 95 peaks 95²/392.4 = 23.0 above the pad: too short from the floor, so the pad sits on a 4.5 step (jump 8.5 clears it)
part({ Name = "CloudStep", Size = Vector3.new(10, 4.5, 10), CFrame = CFrame.new(X, F + 2.25, padZ), Color = C.cloud,
	Material = Enum.Material.Snow, Variant = "Sky_CloudFluff" }, geo)
bounce(v(F + 5, padZ), 95, geo) -- pad top F+5.5 → feet peak F+28.5, cliff top F+26 (2.5 spare)
local cliffZ = padZ - 18 -- front face 1 stud past the step, 24 deep, 16 wide (runway is 12)
part({ Name = "BounceCliff", Size = Vector3.new(16, 26, 24), CFrame = CFrame.new(X, F + 13, cliffZ), Color = C.lav,
	Material = Enum.Material.Rock, Variant = "Sky_LavenderRock" }, geo)
b(F + 29, cliffZ + 6)
ladder(X, F, F + 27, cliffZ - 13, geo) -- hugs the cliff's back face, stands on the finale island
task.wait()

-- ── 8. Finale: ramp → long jump over 30 → last banana ──
local finZ = cliffZ - 26 -- island near edge at the cliff's back face
island("FinaleIsle", X, F, finZ, 14, geo)
checkpoint(F, finZ + 2)
sign("SLIDE, JUMP, SLIDE-HOP!", X + 8, F, finZ - 4, geo)
-- 40 long: drops 10.35 over 38.64; slope accel 81/s² from 40 → 90 cap by the bottom
local lip8 = rampWithLip(v(F, finZ - 8), 40, "FinalRamp")
-- gap 30, landing 6 lower: rise 0.255 + fall 12.37 = 0.355 → 0.61 s × (50·1.05+6 = 58.5) = 35.7 (at 90: 61.3)
b(lip8.Y + 8.5, lip8.Z - 15)
local goalZ = lip8.Z - 30 - 20
island("GoalIsle", X, lip8.Y - 6, goalZ, 20, geo) -- r 20 catches 35.7 … 61.3 (spans 30 … 70 past the lip)
b(lip8.Y - 3, goalZ)


-- ── Kick Alley (side lane off the start, not part of the ranked route): alternating walls, each 17 forward + 5 up ──
-- v6 reference kick: out 24.43 (added), vy 27.48, run speed 30 kept, strafe toward the next wall. Faces 10 apart, contact
-- 1.6 from each face. Point-mass sim (strafe-held, kick on contact): feet at kicks 4.7 / 11.1 / 14.8 / 21.2 / 25.3 / 31.3,
-- then lands on the deck (top 36) at x −1.3, z −110. The old 7-up layout (deck 44) topped out at feet 31.8.
-- Panels 24 tall (±12) absorb the vertical spread.
do
	local AX = X + 36
	bridge(Vector3.new(X + 12, 0, 0), Vector3.new(AX - 7, 0, 0), 8, geo, "AlleyBridge")
	part({ Name = "AlleyFloor", Size = Vector3.new(34, 2, 156), CFrame = CFrame.new(AX, -1, -68), Color = C.cream,
		Material = Enum.Material.Cobblestone, Variant = "Sky_CreamStone" }, geo) -- Z +10 … -146: catches every miss, walk back and retry
	sign("KICK ALLEY: WALL TO WALL!", AX + 10, 0, 4, geo)
	for i = 1, 6 do
		local side = if i % 2 == 1 then -1 else 1
		-- inner faces at AX ± 5; panel i spans Z −16−17(i−1) ± 9, Y 6+5(i−1) ± 12 (panel 6: Z −92…−110, Y 19…43)
		wjWall(CFrame.new(AX + side * 6, 6 + 5 * (i - 1), -16 - 17 * (i - 1)), Vector3.new(2, 24, 18), geo)
	end
	-- top 36, Z −110…−134: kick 6 at feet ~31 peaks ~37 (no mantle: the chain has to clear the lip).
	part({ Name = "AlleyTop", Size = Vector3.new(16, 2, 24), CFrame = CFrame.new(AX, 35, -122), Color = C.peach,
		Material = Enum.Material.WoodPlanks, Variant = "Sky_PeachWood" }, geo)
end
-- Corner Climb: a 44-tall interior corner beside the alley. Kicks push you 24 off each face, so you have to steer back
-- into the corner every kick (alternate faces); hugging the corner and mashing falls off. Deck behind the wall tops.
do
	local CX, CZ = X + 72, -30
	part({ Name = "CornerFloor", Size = Vector3.new(40, 2, 40), CFrame = CFrame.new(CX + 6, -1, CZ + 6), Color = C.cream,
		Material = Enum.Material.Cobblestone, Variant = "Sky_CreamStone" }, geo)
	bridge(Vector3.new(X + 36 + 17, 0, -10), Vector3.new(CX - 14, 0, -10), 8, geo, "CornerBridge")
	wjWall(CFrame.new(CX - 9, 22, CZ + 1), Vector3.new(2, 44, 22), geo) -- face +X at CX - 8
	wjWall(CFrame.new(CX + 1, 22, CZ - 9), Vector3.new(22, 44, 2), geo) -- face +Z at CZ - 8
	part({ Name = "CornerDeck", Size = Vector3.new(22, 2, 22), CFrame = CFrame.new(CX - 21, 43, CZ - 21), Color = C.peach,
		Material = Enum.Material.WoodPlanks, Variant = "Sky_PeachWood" }, geo) -- top 44, flush with the wall tops, behind the corner
	sign("CORNER CLIMB: BOUNCE FACE TO FACE!", CX + 8, 0, CZ + 12, geo)
end
-- Flow Lab (side lane west of the start, mirrors Kick Alley): runway → running jump into 3 LaunchHoops → long landing deck.
-- (Vault posts removed with the vault move: hoop 1 has a fixed launch speed, so a plain running jump off the runway end feeds it.)
-- Lane centre FX = X − 40 (X −50 … −30); the main route never leaves X ± 24, Kick Alley / Corner Climb sit at +X.
-- VaultPost (Config.VaultPost): exit max(entry + 6, 38), up 16, root top + 1.6. Run 30 → 38 → 44 → 50 (46 if you touch down
--   between posts); posts 16 apart. Each post is 8 wide (lateral catch half + 0.5 = 4.5) so a centred run can't slip past.
-- LaunchHoop (Movement tryHoop): launch = max(|v| + 8, 50) along LookVector (+6 inside 1.5 of centre); same gravity as every arc.
--   After post 3 you cross hoop 1 at |v| 46…50 → launch 54…58. Hoops placed by stepping that arc (1/240 s, rise ×0.77,
--   fall ×0.7, apex band ×0.7 eases, overspeed decay 0.3): hoop 1 → 2 hits within the 5 radius for launch 54…59.5 (θ 20°/15°,
--   35 apart); hoop 2 launches ~85…90 (arrival |v| is large), hoop 3 sits 40 on, launches ~88…95, lands 47…54 past hoop 3.
-- shortcut: the 1→2 window is only ~±3 speed (bullseye +6 overshoots it); widen it in the mechanic if playtests miss.
do
	local FX = X - 40
	local function hoop(pos: Vector3, pitch: number, speed: number) -- fixed launch speed: the chain always connects
		local cf = CFrame.lookAt(pos, pos + Vector3.new(0, math.sin(math.rad(pitch)), -math.cos(math.rad(pitch))))
		local h = part({ Name = "LaunchHoop", Size = Vector3.new(10, 10, 1), CFrame = cf, Transparency = 1, CanCollide = false,
			CanQuery = false, CanTouch = false }, geo)
		CollectionService:AddTag(h, "LaunchHoop")
		h:SetAttribute("Speed", speed)
		local R = 5.5 -- tube centreline: 1-thick tube → 10-wide opening
		for k = 0, 11 do
			local th = k * math.pi / 6
			Kit.prop({ Name = "Ring", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2 * R * math.sin(math.pi / 12) + 0.15, 1, 1),
				CFrame = cf * CFrame.new(math.cos(th) * R * math.cos(math.pi / 12), math.sin(th) * R * math.cos(math.pi / 12), 0)
					* CFrame.Angles(0, 0, th + math.pi / 2), Color = C.pink }, h)
		end
		Kit.prop({ Name = "Disc", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 10, 10), CFrame = cf * CFrame.Angles(0, math.pi / 2, 0),
			Color = C.pink, Transparency = 0.8, CastShadow = false }, h)
	end
	bridge(Vector3.new(X - 12, 0, -4), Vector3.new(FX + 5, 0, -4), 8, geo, "FlowBridge") -- off StartIsle's west edge
	bridge(Vector3.new(FX, 0, 10), Vector3.new(FX, 0, -62), 10, geo, "FlowRunway") -- Z +10 … −62
	sign("FLOW LAB: JUMP INTO THE HOOPS!", FX, 0, 5, geo, Vector3.xAxis) -- faces the bridge
	hoop(Vector3.new(FX, 7.5, -66), 20, 56) -- a running jump off the runway end (Z −62) crosses it near root 6…8
	-- From the crossing (5.6, Z −65.3): hoop 2 at (−13.6, −32.5) → 35.2 apart; hoop 3 (−4.2, −39.9) → 40.1 apart.
	hoop(Vector3.new(FX, -4, -97.8), 15, 88)
	hoop(Vector3.new(FX, -8.2, -137.7), 15, 90)
	-- top −23 (root at hoop 3 − 7.5): lands Z −185 … −192. Starts under hoop 2 so a missed hoop 2 / 3 lands here too
	-- (ring bottoms −13.5 / −17.7 and every hoop arc stay above it). Z −90 … −204.
	part({ Name = "FlowLanding", Size = Vector3.new(20, 2, 114), CFrame = CFrame.new(FX, -24, -147), Color = C.peach,
		Material = Enum.Material.WoodPlanks, Variant = "Sky_PeachWood" }, geo)
end
task.wait()

-- ── Decor: beside (never on) the route — the route runs along X, so everything sits at X ± (radius − 3) ──
for _, d in {
	{ "CloudBush", v(0, 4) + Vector3.new(-10, 0, 0) }, { "LanternPost", v(0, -9) + Vector3.new(-9, 0, 0) },
	{ "PuffyCloudTree", v(-2, -88) + Vector3.new(-9, 0, 0) }, { "CloudBush", v(-7, -162) + Vector3.new(-9, 0, 0) },
	{ "PuffyCloudTree", v(lip3.Y - 8, big + 6) + Vector3.new(-18, 0, 0) }, { "CloudBush", v(lip3.Y - 8, big - 8) + Vector3.new(18, 0, 0) },
	{ "PuffyCloudTree", v(ledgeTop, swingZ + 2) + Vector3.new(-10, 0, 0) }, { "LanternPost", v(F, finZ + 4) + Vector3.new(-10, 0, 0) },
	{ "PuffyCloudTree", v(lip8.Y - 6, goalZ - 6) + Vector3.new(-15, 0, 0) }, { "CloudBush", v(lip8.Y - 6, goalZ - 10) + Vector3.new(14, 0, 0) },
} do
	Kit.dress(d[1], d[2], deco)
end
-- cloud sea far below the whole course (route spans Z 0 … -655), under the Y −70 fall reset
Kit.cloudSea(Vector3.new(X, -130, -320), 40, 420, 40, 11, deco)

assert(nB == 10 and cpN == 7, "Practice Park wants 10 bananas and 7 checkpoints")
course.Parent = maps
game:GetService("ChangeHistoryService"):SetWaypoint("Build Practice Park course")
return ("Course_0 built: %d parts, goal Z %.1f"):format(Kit.count, goalZ - 20)
