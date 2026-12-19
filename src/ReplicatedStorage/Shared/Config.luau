--!strict
-- PEEL OUT shared tunables. Speeds are studs/s, times are seconds unless named *Ms.

local Config = {
	-- Numbers below implement docs/movement-v4-plan.md; change the spec first, then these.
	-- v6 port (docs/movement-v6-port.md): reference build 26778557 values x 3.0535 studs/u (k = 30 / 9.8248, so the
	-- sprint readout stays 30). Times: ticks / 60. Resistances are per second and unscaled.
	Ground = {
		Tick = 1 / 60, -- fixed integrator step; every movement tick runs at this rate whatever the frame rate
		MaxTicksPerFrame = 6, -- after a hitch, drop the rest instead of spiralling
		WalkCap = 24.43, -- WalkingMaxSpeed 8 (no Shift on keyboard): reads 20.0
		SprintCap = 36.64, -- SprintMaxSpeed 12: reads 30.0 (= cap x e^(-Resistance x Tick))
		RunSpeed = 30, -- the sprint readout; used where code needs "run speed"
		Accel = 610.7, -- Acceleration 200
		SprintAccelMult = 1.5, -- sprint scales acceleration as well as the cap (needed for the 7.45 -> 9.82 rest ramp)
		Resistance = 12, -- 1/s exponential drag on the ground (also what snaps landing overspeed back to run speed)
		HeadingTau = 0.15, -- s: low-passed travel direction; input can't raise speed along it past the cap (no wiggle gain)
	},

	Momentum = {
		MaxSpeed = 95, -- hard cap on horizontal speed from any source
	},

	Air = {
		WishCap = 9.16, -- AirMaxSpeed 3: minimum air speed cap; otherwise the cap is your entry speed
		Accel = 122.1, -- AirAcceleration 40 (holding back brakes at this rate)
		CruiseFloor = 30.54, -- AirResistanceSpeedThreshold 10: no drag at/below
		OverspeedDecay = 0.30, -- AirResistance: above CruiseFloor speed *= e^(-0.3 dt); the tick that crosses it can end just under, then holds
	},

	Jump = {
		Height = 4.886, -- JumpForce 8 (24.43 studs/s) under Gravity: apex 4.89, flat air time 0.727 s
		Gravity = 61.07, -- Gravity -20 (studs/s^2 while rising)
		FallGravity = 91.61, -- x DownwardGravityMultiplier 1.5 while falling
		MaxFall = 80, -- terminal fall speed (ours; the reference has none)
		CoyoteTime = 0.10, -- CoyoteTicks 6
		BufferTime = 0.10, -- JumpBufferTicks 6
		PressGap = 0.1, -- touch only (keyboard/gamepad use the Jump InputAction): JumpRequest repeats while held; a gap this long counts as a new press
	},

	-- Air rules from before the v6 port, kept for authored launches with no reference counterpart: the swing-ring (grapple)
	-- release the owner wants unchanged and launch hoops. Ends on landing or a wall kick.
	LegacyArc = {
		StrafeSpeed = 30,
		Accel = 60,
		TurnRate = 1.5,
		RiseGravityMult = 0.77, -- x workspace.Gravity (WorldFX pads scale Power by sqrt(0.77) for this)
		FallGravityMult = 0.7,
		ApexBand = 10,
		ApexGravityMult = 0.7,
	},

	Slide = { -- hold to slide; ends when released, blocked, airborne too long or below StopSpeed
		StartSpeed = 9.16, -- SlideStartSpeed 3
		LandingMinSpeed = 3.05, -- LandingSlideMinSpeed 1: slide held/buffered on landing
		StopSpeed = 3.05, -- SlideStopSpeed 1
		Impulse = 13.74, -- StartSlideImpulse 4.5, added at slide start...
		ImpulseMaxSpeed = 30.54, -- ...only if speed <= this (SlideImpulseMaxSpeed 10)...
		ImpulseCooldown = 0.5, -- ...and not within this of the last impulse
		Resistance = 1, -- 1/s exponential (a flat slide drops below run speed after ~0.38 s)
		SteerAccel = 61.07, -- SlideSteerAcceleration 20: sideways input bends the slide at this rate, speed kept
		DownhillAccel = 244.3, -- DownhillSlideAcceleration 80, x sin(slope) along the slope (inferred law)
		-- (uphill uses the same DownhillAccel x sin(slope), so an uphill slide decelerates at 244 x sin)
		DownhillLandMult = 1.2, -- DownhillVelocityMultiplier: a landing slide on any slope projects the full incoming velocity (fall included) onto the floor, x this
		DownhillMinNormalDrop = 0.001, -- slope counts when ground normal.Y < 0.999
		AirGrace = 0.35, -- ours (Roblox body): a slide survives being airborne this long (ramp crests, bumps)
		BufferTime = 0.25, -- Slide pressed in the air this long before landing slides on landing
		NormalSmooth = 22, -- 1/s: ground-normal low-pass while sliding (~45 ms)
		BreakDot = 0.7, -- SlideBreakThreshold: forward-only input pointing < this (dot) along the slide's entry direction ends it
		BlockFrac = 0.6, -- ours: a wall that leaves less than this fraction of slide speed ends the slide before impact
		-- Slide capsule (1 u) + HeadArea: Movement's low profile turns off collision on body parts above the root top
		-- (HipHeight is untouched: lowering it knocks the Humanoid into Freefall). Collides from feet to root top, 3.47
		-- studs on the Zippit rig (reference 3.05); standing waits for headroom. Gaps need >= 3.6 studs of clearance.
	},

	Ice = { -- CollectionService tag "IceSurface" or Material == Ice ("slippy")
		AccelMult = 0.1,
		ResistanceMult = 0.1, -- ground and slide drag
		TopSpeedMult = 1.2, -- ground cap: sprint on ice reads ~43
	},

	MonkeyBar = { -- tag "MonkeyBar" (a no-collide trigger): entering it while airborne = instant reference hop, no hang
		FlatVelMult = 0.9, -- MonkeyBarFlatVelMultiplier: flat velocity x this...
		Up = 24.43, -- ...vy set to MonkeyBarVerticalImpulse 8 (set, like a jump; inferred)...
		CameraImpulse = 4.58, -- ...plus camera look x MonkeyBarCameraImpulse 1.5
		MaxApproachDot = 0.25, -- MaxMonkeyBarApproachDeviation: |flat travel . crossing axis (trigger LookVector)| must be > this
		BodyRadius = 1.0, -- body (root column, feet+0.5 ... head) counts as inside the trigger within this
	},

	Pad = { -- tag "BouncePad": reference bounce = set the velocity along the pad normal, keep the rest, fly on v6 air
		-- reference pads are 20 u (61.07 studs/s), 17.5 and 40. Ours keep their authored Power heights: the old pad rose
		-- Power^2 / 392.4 on LegacyArc, so on v6 gravity the same rise needs sqrt(2 x 61.07 / 392.4) = 0.558 x Power.
		SpeedPerPower = 0.558, -- Power 109.5 = the reference default 20 u
	},

	LaunchHoop = { -- tag "LaunchHoop" or attribute LaunchHoop = true; axis = part LookVector. Fly through along it -> launch
		Radius = 5, -- crossing point must be this close to the ring centre
		Boost = 8, -- added to entry speed
		MinSpeed = 50, -- minimum launch speed along the axis
		Bullseye = 1.5, -- crossing this close to the centre...
		BullseyeBonus = 6, -- ...adds this much speed
		Cooldown = 0.4, -- per hoop
		AimDist = 34, -- launches converge on the centre line this far ahead (about one hoop spacing)
	},

	Anims = {
		Slide = "rbxassetid://132836278440002", -- generated: low baseball-slide pose
	},

	WallJump = { -- reference kick: v projected onto the wall plane, + N x KickOut, + camBack x CameraImpulse when camBack . N > 0.5, then vy = KickUp
		ContactReach = 1.9, -- wall contact: yaw-free 0.8 square body box Blockcast this far (detects to 2.3 from the root). Owner corner log: real presses against a wall sat 1.0-2.13 from the root and 70 presses at 1.9-2.1 were refused as "no wall" at 1.5
		MaxNormalY = 0.707, -- floor_max_angle 45 deg: steeper surfaces are walls
		SameFaceDot = 0.66, -- wall_kick_previous_kick_dot_strictly_below: kick only if N . lastKickN < 0.66
		CameraDot = 0.5, -- wall_kick_camera_bonus_dot_strictly_above: camera backward axis (3D ZVector) . N, i.e. looking at the wall
		CameraImpulse = 18.32, -- WallKickCameraImpulse 6, along the camera's backward axis (flattened by the vy set)
		CoyoteTicks = 6, -- WallCoyoteTicks: kick within 6 ticks of the last wall contact
		KickOut = 25.06, -- WallKickNormalImpulse 8 (24.43) +8% then -5% (owner, 2026-12-10; net +2.6%)
		KickUp = 27.48, -- WallKickVerticalImpulse 9: vy is set after the impulses (apex 6.2 studs)
		SlideSpeed = 0, -- WallSlideSpeed: falling is held at -this (0 = a hang) ...
		SlideTicks = 10, -- ... for WallSlideDurationTicks, once per wall face per airtime (re-arm inferred)
		SlidePrevDot = 0.9, -- wall_slide_previous_kick_dot_strictly_below: no slide on the face you just kicked (also: a hang needs a contact this close to its face)
		SlideEscapeDot = 0.4, -- wall_slide_escape_dot_strictly_above: input . N above this ends the slide (operands inferred)
		BufferTime = 0.10, -- JumpBufferTicks 6: an air press kicks the moment contact arrives
	},

	Grapple = {
		Range = 60,
		ViewAngle = 50, -- degrees from camera center a point must be within (38 missed rings placed above ledges)
		MinDistance = 4,
		AttachBoost = 14, -- speed added toward the point on attach
		ReelTo = 0.75, -- rope shortens to this fraction of the start distance...
		MinLength = 8, -- ...but never below this
		ReelSpeed = 20, -- studs/s the rope shortens
		PumpAccel = 40, -- input acceleration perpendicular to the rope
		MaxTime = 5, -- auto release
		KickSpeed = 50, -- you are thrown into the arc at no less than this, the way you are looking or steering
		Lift = 0.5, -- share of gravity the swing takes off you: the arc carries through instead of dying at the bottom
		DriveAccel = 85, DriveSpeed = 62, -- steering along the arc keeps adding speed up to this
		Regrab = 0.35, -- s before the ring you just left can be caught again without touching the ground first (owner, 2026-12-19: 1.6 felt like no re-grab at all, none felt like spam)
		ReleaseBoost = 1.1, -- velocity multiplier on release
		ReleaseUp = 12, -- extra upward speed on release
		RopeThickness = 0.15,
		RopeColor = BrickColor.new("New Yeller"),
	},

	Powerups = {
		SpeedMult = 1.35, -- Powerup == "Speed": ground/air caps, slide impulse gate
		SuperJumpMult = 1.6, -- Powerup == "SuperJump": jump height multiplier
	},

	Camera = {
		BaseFOV = 100, -- wide FOV sells speed in first person
		MaxFOVBoost = 9, -- owner, 2026-12-18: the view has to open up when you run
		FOVSpeedMin = 20, -- no FOV boost below this horizontal speed
		FOVSpeedMax = 31, -- full sprint boost at this speed...
		RushFOV = 9, RushSpeed = 72, -- ...and this much more on top by the time you fly at RushSpeed
		FOVLerp = 5, -- higher = snappier FOV follow
		TurnRoll = 2.4, -- degrees the view leans into a running turn
		MoveKickFOV = 0, -- brief FOV punch on each combo move
		SpeedLinesMin = 30, -- speed lines start here
		SpeedLinesFull = 60, -- fully visible here
		SpeedLineCount = 24,
		SlideCameraDrop = 3.05, -- StandingHeadHeight 1.75 - SlidingHeadHeight 0.75 = 1 u
		LandDipMinFall = 35, -- fall speed below this = no landing dip
		LandDipMaxFall = 120,
		LandDipMax = 1.1, -- studs of camera dip at LandDipMaxFall
		DipRecover = 9, -- higher = faster recovery
		WallRollDeg = 5, -- camera roll away from the wall on each wall kick
		WallRollDecay = 6, -- roll target *= e^(-WallRollDecay*dt)
		RollFollow = 28, -- 1/s: roll chases its target
		DipFollow = 35, -- 1/s: landing dip chases its target
		EyeFollowGround = 18, -- 1/s: vertical eye smoothing on the ground
		EyeFollowAir = 25, -- 1/s: in the air any leftover eye lag fades out at this rate (no smoothing in the air)
		EyeLagDown = 0.6, -- eye may trail the head by at most this (studs)
		EyeLagUp = 0.4,
		EyeSnap = 12, -- a vertical jump larger than this snaps (teleport, respawn)
		ViewmodelScale = 0.4, -- hands are drawn this fraction of their size, this fraction of the distance
		DefaultFirstPerson = false, -- 3rd-person default; V toggles 1P / 3P
		ThirdPersonDist = 13, -- 3P zoom is clamped around this
		ThirdPersonFOV = 0.74, -- share of BaseFOV (and of the FOV setting) used in third person: a longer lens, so you see the character
	},

	Combo = {
		GroundGrace = 0.6, -- combo resets after this long on the ground (sliding doesn't count as ground)
		StopSpeed = 4, -- below this horizontal speed counts as stopped
		StopGrace = 0.25, -- combo resets after being stopped this long
	},

	-- shortcut: guessed before playtesting; retune from real runs (Rainbow ~ dev best, Min ~ 60% of that).
	MinRunMs = { Course_0 = 12000, Course_1 = 10000, Course_2 = 16000, Course_3 = 20000, Hub = 35000 } :: { [string]: number },
	Medals = {
		Course_3 = { Rainbow = 34000, Gold = 42000, Silver = 55000, Bronze = 85000 }, -- Flow Lab (route estimate, untested)
		Course_0 = { Rainbow = 24000, Gold = 30000, Silver = 40000, Bronze = 70000 }, -- Practice Park (~655 studs, 8 stations)
		Hub = { Rainbow = 80000, Gold = 105000, Silver = 140000, Bronze = 200000 }, -- Banana Hunt (20 bananas, any order)
		Course_1 = { Rainbow = 26000, Gold = 32000, Silver = 42000, Bronze = 60000 },
		Course_2 = { Rainbow = 40000, Gold = 50000, Silver = 65000, Bronze = 90000 },
	} :: { [string]: { [string]: number } },
	-- Bump a map's version after rebuilding it: boards and PBs are keyed PB_<mapId>_v<n>, so old times drop off.
	MapVersion = { Course_0 = 4, Course_1 = 4, Course_2 = 3, Course_3 = 3, Hub = 4 } :: { [string]: number }, -- +1 each for the v6 movement port (old times ran on old physics); Course_0 +1 more for the slide bar
	-- UserIds allowed to moderate boards in chat: ";rmtime <userId> <mapId>", ";boardban <userId>", ";unban <userId>".
	Admins = {} :: { number },
	-- UserIds that may walk into every world without the bunches, like the owner (BunchService.CanEnter). Playtesting only: no other powers.
	Testers = { 1997397874 } :: { number }, -- ShisuiUchi1ha
	TagEnabled = false, -- owner: lobby is just a lobby for now; flip to true to bring tag rounds + the round banner back

	-- Rides (docs/art-revamp2/parkour-features.md): catch in the air, ride a path in Physics state, exit via Juice.BounceFired.
	Rides = {
		Follow = 12, -- 1/s: pull toward the path (velocity = tangent x speed + error x Follow)
		ExitLock = 0.15, -- s after a catch when no jump press can release (a jump held through the catch never exits)
		Zip = { -- Kite Line, tag "ZipLine": child Attachments P1 (top) .. P2 (bottom)
			CatchRadius = 4.0, -- root within this of the trolley's hang point (trolley waits at the top)
			HangDrop = 4.5, -- root hangs this far below the line
			MinSpeed = 34, -- entry speed along the line is at least this
			SlopeAccel = 60, -- x sin(slope) downhill
			MaxSpeed = 62, -- cap along the line
			JumpUp = 20, -- jump-off: line velocity + this upward
			EndUp = 14, -- end stop: line velocity + this upward (auto)
			ReturnTime = 1.5, -- s for the trolley to glide back to the top after a release
		},
		Rail = { -- Peel Rail, tag "GrindRail": child Attachments P1..Pn on the rail's top line, rideable both ways
			CatchRadius = 2.2, -- feet within this of the top line
			MaxRise = 2, -- no catch while rising faster than this (studs/s)
			MinEntry = 6, -- speed along the rail needed to catch
			Recatch = 0.4, -- s before the same rail can catch you again
			MinSpeed = 32, -- ride speed is at least this at the catch
			SlopeAccel = 50, -- x downhill sine
			FloorSpeed = 24, -- speed never drops below this on a climb
			MaxSpeed = 60, -- cap along the rail
			SideHop = 10, -- jump-off: + this toward held A/D (the jump itself is Config.Jump's take-off speed)
		},
		Pole = { -- Ribbon Post, tag "SwingPole": part = axis, attributes Radius, RingY, RestAngle
			Radius = 7, -- orbit radius the builder writes into the Radius attribute
			MinEntry = 12, -- flat speed needed to catch
			CatchRadius = 3.0, -- root within this of the hang circle (Radius round the axis, RingY - HangDrop)
			MinSpeed = 34, -- orbit speed is at least this...
			Boost = 4, -- ...plus this once at the catch
			HangDrop = 3.5, -- root eases to RingY - this
			ReleaseUp = 18, -- jump release: tangent velocity + this upward
			MaxAngle = 540, -- degrees swept before the auto release (tangent, no lift)
		},
		Anims = { -- generated looping poses, played at Action priority from catch to exit (Rides.client)
			Hang = "rbxassetid://102969595300102", -- Kite Line + Ribbon Post: arms straight up, hands shoulder width apart
			Grind = "rbxassetid://127980863344144", -- Peel Rail: low wide crouch, knees bent, arms raised out
		},
	},

	-- Kite Run 2.0 rides (docs/art-revamp2/kiterun2-spec.md s1-s3, s7). ExitLock / Follow / Anims.Hang reuse Config.Rides.
	Pinwheel = { -- vertical swing wheel, tag "SwingWheel": part = hub (centre of the root's circle), LookVector = forward
		Radius = 9, -- root circle radius (part attribute Radius overrides)
		CatchRadius = 3.0, -- root within this of the circle (in-plane radial error and off-plane offset combined)
		MinEntry = 12, -- in-plane speed along the wheel's forward needed to catch (one way)
		MinSpeed = 34, -- ride speed is at least this...
		Boost = 4, -- ...plus this once at the catch...
		MaxSpeed = 62, -- ...capped here (part attribute MaxSpeed overrides)
		ReleaseUp = 0, -- jump release: tangent velocity + this upward (the tangent already carries the lift)
		MaxAngle = 540, -- degrees swept before the auto release (tangent)
		Recatch = 0.4, -- s after a release before the same wheel can catch you again (and you must have been grounded)
		IdleDeg = 25, -- visual idle spin, degrees per second
	},
	Glide = { -- glide kite, tag "GlideKite": part = the bar, LookVector = the kite's facing
		CatchRadius = 4.0, -- root within this of the hang point (bar - HangDrop)
		HangDrop = 0.28, -- root hangs this far below the bar (hands 0.28 above the root centre in the Hang pose)
		MinEntry = 10, -- flat speed needed to catch
		MinSpeed = 36, -- flat glide speed = clamp(flat entry speed, MinSpeed, MaxSpeed), constant
		MaxSpeed = 46,
		Sink = 5, -- studs/s down, constant
		Steer = 0, -- deg/s toward held A/D (0 = no air steering)
		MaxYaw = 10, -- flat travel direction must be within this of the kite's facing to catch
		MaxTime = 2.4, -- s: auto release (heading x speed, sinking, no lift)
		ReleaseUp = 14, -- jump release: heading x speed + this upward
		ReturnTime = 2.0, -- s for the kite to fly back to its perch; no catch until it is home
	},
}

-- Ship run (2026-12-11): maps that are linear courses although not named Course_n (InCourse, finish pay, board title).
-- A map only becomes runnable once it has a Start part + Bananas folder (SpeedrunService.course).
Config.CourseMaps = { KiteRun = true } :: { [string]: any }

-- Ship Builder B (2026-12-11): shop / monetization / pets config. Producer: paste above `return Config` in Config.luau.
-- Prices from docs/ship/prices.md. Every id = 0 means "not created on Creator Hub yet": the item is hidden from
-- ShopState and never prompted. Paste the real ids from Creator Hub > Monetization (docs/ship/builder-B.md).
-- Robux prices here are DISPLAY only (the prompt charges the Creator Hub price): keep them in sync.
-- Nothing here may affect movement, timers, rides, tag or leaderboards (ShopService._selfTest asserts it).
-- Colors: never gold / saturated yellow (gold = bananas only).

-- Pets: original sky critters. Kind ids are save keys (profile.pets[uid].kind): never rename one.
-- bonus = extra banana income while equipped, as a fraction (0.05 = +5%); game-bible section 7 per rarity.
-- Builder D builds the 3D followers + hatch reveal from Kinds.
Config.Pets = {
	MaxBonus = 1.0, -- cap on the summed equipped-pet bonus (+100%), so 2x * VIP * pets tops out at 4.8x
	Kinds = {
		puffling = { name = "Puffling", rarity = "Common", bonus = 0.05 },
		pebble_pup = { name = "Pebble Pup", rarity = "Common", bonus = 0.05 },
		kitefin = { name = "Kitefin", rarity = "Rare", bonus = 0.10 },
		prism_frog = { name = "Prism Frog", rarity = "Rare", bonus = 0.10 },
		breezy_fox = { name = "Breezy Fox", rarity = "Epic", bonus = 0.20 },
		geode_bat = { name = "Geode Bat", rarity = "Epic", bonus = 0.20 },
		storm_owl = { name = "Storm Owl", rarity = "Legendary", bonus = 0.40 },
		crystal_stag = { name = "Crystal Stag", rarity = "Legendary", bonus = 0.40 },
		comet_cat = { name = "Comet Cat", rarity = "Mythic", bonus = 0.75 },
		aurora_drake = { name = "Aurora Drake", rarity = "Mythic", bonus = 0.75 },
	},
}

local shopOdds = { -- game-bible section 7; must sum to 100 (self-test)
	{ rarity = "Common", pct = 60 },
	{ rarity = "Rare", pct = 28 },
	{ rarity = "Epic", pct = 9 },
	{ rarity = "Legendary", pct = 2.7 },
	{ rarity = "Mythic", pct = 0.3 },
}
Config.Shop = {
	PetsEnabled = true, -- off = no eggs, no pets, no pet bonus
	PetEquipLimit = 3, -- +Passes.PetSlots.extraSlots with the pass (bible: 3, 5 with pass)
	MaxPets = 100, -- inventory cap; hatching / buying refuses when full
	Rarities = shopOdds,
	Passes = {
		{ key = "VIP", id = 0, name = "VIP Supporter", desc = "Aurora trail, VIP tag & +20% bonus bananas", robux = 399, multiplier = 1.2 },
		{ key = "DoubleBananas", id = 0, name = "2x Cosmetic Bananas", desc = "Double earned cosmetic bananas for trails & companions", robux = 299, multiplier = 2 },
		{ key = "Drip", id = 2129123047, name = "Drip Peel", desc = "The fit. Yours forever, in every world", robux = 249, multiplier = 1 },
		{ key = "King", id = 0, name = "King Kevin", desc = "Crown, cape, no responsibilities. Looks only", robux = 199, multiplier = 1 },
		{ key = "AuraPose", id = 0, name = "Aura Farmer", desc = "The pose. Every time you get a bunch. Looks only", robux = 99, multiplier = 1 },
		{ key = "PartySmash", id = 0, name = "Party Smash", desc = "Everything you break goes off like a party popper. Looks and noise only", robux = 129, multiplier = 1 },
		{ key = "Radio", id = 0, name = "Banana Radio", desc = "Play any stage's music in any stage", robux = 79, multiplier = 1 },
		{ key = "PetSlots", id = 0, name = "+2 Companion Slots", desc = "Bring 2 extra sky-critter companions on free-roam", robux = 149, multiplier = 1, extraSlots = 2 },
	},
	Products = { -- banana bundles: source "purchase" (no multiplier) and never counted in bananasEarned
		{ key = "Finder", id = 3747764008, name = "Banana Finder", desc = "Shows every banana in the world for 90 seconds", robux = 15, bananas = 0, finders = 1 }, -- also what a rewarded video ad pays
		{ key = "Bananas_S", id = 0, name = "Banana Bunch", desc = "300 cosmetic bananas", robux = 25, bananas = 300 },
		{ key = "Bananas_M", id = 0, name = "Banana Crate", desc = "700 cosmetic bananas", robux = 49, bananas = 700 },
		{ key = "Bananas_L", id = 0, name = "Banana Truck", desc = "1,650 cosmetic bananas", robux = 99, bananas = 1650 },
		{ key = "Bananas_XL", id = 0, name = "Banana Haul", desc = "3,600 cosmetic bananas", robux = 199, bananas = 3600 },
	},
	Trails = { -- pure cosmetic Trail on the character
		{ id = "trail_cloud", name = "Cloud Puff", color = Color3.fromRGB(255, 244, 224), cost = 125 },
		{ id = "trail_mint", name = "Mint Breeze", color = Color3.fromRGB(191, 232, 200), cost = 300 },
		{ id = "trail_cyan", name = "Sky Dash", color = Color3.fromRGB(91, 231, 255), cost = 550 },
		{ id = "trail_pink", name = "Portal Pink", color = Color3.fromRGB(255, 122, 200), cost = 900 },
		{ id = "trail_lavender", name = "Dream Lavender", color = Color3.fromRGB(201, 184, 232), cost = 1400 },
		{ id = "trail_vip", name = "VIP Aurora", color = Color3.fromRGB(170, 140, 255), cost = 0, pass = "VIP" },
	},
	-- Eggs are paid random items (bananas are buyable, so banana eggs count too): every egg is hidden and refused
	-- for players whose PolicyService says ArePaidRandomItemsRestricted, or when PolicyService fails (fail-closed).
	-- A hatch rolls a rarity from `odds`, then a random kind of that rarity from `pool` (>= 1 per rarity, self-test).
	Eggs = {
		{ id = "egg_sky", name = "Sky Egg", currency = "Bananas", cost = 250, odds = shopOdds,
			pool = { "puffling", "kitefin", "breezy_fox", "storm_owl", "comet_cat" } },
		{ id = "egg_crystal", name = "Crystal Egg", currency = "Bananas", cost = 1000, odds = shopOdds,
			pool = { "pebble_pup", "prism_frog", "geode_bat", "crystal_stag", "aurora_drake" } },
		{ id = "egg_galaxy", name = "Galaxy Egg", currency = "Robux", cost = 75, productId = 0, odds = shopOdds,
			pool = { "puffling", "pebble_pup", "kitefin", "prism_frog", "breezy_fox", "geode_bat", "storm_owl",
				"crystal_stag", "comet_cat", "aurora_drake" },
			fallbackBananas = 900 }, -- paid while restricted / full / pets off (client-side prompt only): bananas instead
	},
	PetDirect = { -- the compliant alternative to eggs: a fixed pet for a fixed banana price, no randomness
		{ id = "direct_puffling", kind = "puffling", cost = 250 },
		{ id = "direct_prism_frog", kind = "prism_frog", cost = 1000 },
		{ id = "direct_kitefin", kind = "kitefin", cost = 1000 },
	},
}

-- Builder C (progress, onboarding, audio): append to src/ReplicatedStorage/Shared/Config.luau just above `return Config`.
-- Read by ProgressService (server), Onboarding.client and Music.client.

-- Badge ids from Creator Hub. 0 = not created yet: that badge is skipped (never called). See docs/ship/builder-C.md.
Config.Badges = {
	Ids = {
		Welcome = 0, -- first join
		FirstFinish = 0, -- first ranked finish on any course or hunt
		Bronze = 0, -- Bronze or better on any course
		Silver = 0,
		Gold = 0,
		Rainbow = 0,
		AllCourses = 0, -- finished every map in AllCourses
		Streak7 = 0, -- StreakDays-day login streak
		Level10 = 0, -- reached Level
	} :: { [string]: number },
	AllCourses = { "Course_0", "Course_1", "Course_2", "Course_3" }, -- add "KiteRun" once it is a real course
	StreakDays = 7,
	Level = 10,
}

-- Lobby + in-run music (Audio API). Asset ids of Roblox-licensed APM tracks (APMOfficial, free on the Creator Store).
-- 0 = no track. Volume = fallback when the LocalPlayer attribute SetMusicVolume is not set yet.
Config.Music = {
	Lobby = 1841083941, -- "Fun Times" (APMOfficial)  TODO owner: audition; swap if the mood is wrong
	Run = 1842314760, -- "All the Good Times (a)" (APMOfficial, "warm, optimistic activity")  TODO owner: audition
	Maps = { -- a track of its own for each stage, from the moment you arrive (all APMOfficial, free to use on Roblox)
		GiantRoom = 9039543444, -- "Playing it Straight (c)": pizzicato strings, mallets and vibes, up to no good
		VinewildCanopy = 1847430117, -- "African Encounter": three balaphones in conversation, light and bouncy
		StarlightPipeway = 1839930857, -- "Sparkle Breeze (b)": carefree synth pop, glowing textures
		TidepeelIsles = 9038114208, -- "Flirty Flutter": dainty flutes and bubbly clarinets
		BigPeel = 9045540328, -- "Primetime Cartoon - 60": zany, bouncy orchestra that takes him exactly as seriously as he deserves
	},
	Volume = 0.5,
	Fade = 1.5, -- s: crossfade between tracks
}

-- Player-list Friends/Global leaderboard: ONE OrderedDataStore, key tostring(UserId), value = lifetime XP
-- (XP of every completed level + current xp). XP is pay-proof; bananas are not (passes multiply them).
-- Owner registers Store in Creator Hub -> Active leaderboard.
Config.Leaderboard = {
	Store = "Board_LifetimeXP_v1",
	Interval = 120, -- s: at most one write per player per Interval (plus join + leave)
}

-- First-time hints. text tokens: {jump} {slide} {grapple} {reset} {sprint} = the input name for the player's device.
-- tag = shown the first time a part with that CollectionService tag is within Radius studs and on screen.
Config.Hints = {
	Radius = 40,
	Duration = 4, -- s on screen
	ScanInterval = 0.25, -- s between proximity checks
	HintSeenGap = 0.5, -- s: server rate limit on HintSeen per player
	List = {
		{ id = "intro", name = "Intro", text = "" }, -- never shown as a card: Intro.client marks its film as seen here
		{ id = "gate_VinewildCanopy", name = "Gate", text = "" }, { id = "gate_TidepeelIsles", name = "Gate", text = "" }, { id = "gate_StarlightPipeway", name = "Gate", text = "" }, { id = "gate_BigPeel", name = "Gate", text = "" }, -- fed on the world map
		{ id = "sprint", name = "Sprint", text = "{sprint} to sprint" },
		{ id = "jump", name = "Jump", text = "Press {jump} to jump" },
		{ id = "slide", name = "Slide", text = "Hold {slide} while running to slide" },
		{ id = "wallkick", name = "Wall kick", text = "In the air by a wall? Press {jump} to kick off it" },
		{ id = "grapple", name = "Grapple", tag = "GrapplePoint", text = "Hold {grapple} near a ringed point to swing, let go to fling" },
		{ id = "bounce", name = "Bounce pad", tag = "BouncePad", text = "Land on a bounce pad to launch up" },
		{ id = "smash", name = "Smash", tag = "Smash", text = "Slide ({slide}) or charge into things that look breakable" },
		{ id = "spin", name = "Tail spin", tag = "Baddie", text = "Press {spin} to spin your tail. It pops enemies and you keep your speed. One that touches you first takes a heart" },
		{ id = "rang", name = "Bananarang", tag = "Baddie", text = "Press {throw} to throw the Bananarang at what you are looking at. An enemy it hits sees stars: pop it" },
		{ id = "dive", name = "Dive", tag = "DiveWater", text = "Dive in! Swim where you look, {jump} to rise, {slide} to dash. Bubbles are air" },
		{ id = "hoop", name = "Launch hoop", tag = "LaunchHoop", text = "Fly through a hoop for a big boost" },
		{ id = "bar", name = "Monkey bars", tag = "MonkeyBar", text = "Fly into monkey bars to hop across" },
		{ id = "zip", name = "Kite Line", tag = "ZipLine", text = "Jump onto the line to ride it, {jump} to let go" },
		{ id = "rail", name = "Peel Rail", tag = "GrindRail", text = "Land on the rail to grind, {jump} to hop off" },
		{ id = "pole", name = "Ribbon Post", tag = "SwingPole", text = "Jump into the ring to swing round, {jump} to fling off" },
		{ id = "wheel", name = "Pinwheel", tag = "SwingWheel", text = "Fly into it moving forward to spin, {jump} to let go" },
		{ id = "kite", name = "Glide Kite", tag = "GlideKite", text = "Jump into the bar at speed to glide, {jump} to drop" },
		{ id = "reset", name = "Instant reset", text = "Messed up? Press {reset} to restart the run instantly" },
	} :: { { id: string, name: string, text: string, tag: string? } },
}

-- Builder A (menus): append to src/ReplicatedStorage/Shared/Config.luau just above `return Config`.
-- Read by MenuService (server) and Menu.client (client). Runnable maps not in Order follow alphabetically,
-- so KiteRun appears by itself once it has a Start pad + Bananas folder.
Config.Menu = {
	Order = { "Course_0", "Course_1", "Course_2", "Course_3", "KiteRun", "Hub" },
	-- Menu names; a map not listed uses its DisplayName attribute, else its id.
	-- Course_3 / Hub use their DisplayName (matches the in-world boards)
	Names = { Course_0 = "Practice Park" } :: { [string]: string },
	GoPerSec = 1, -- GoToCourse token bucket
	SavePerSec = 2, -- SaveSettings token bucket (the client debounces to ~1 per second anyway)
	SaveDebounce = 1, -- s: client waits this long after the last change before SaveSettings
	JoinTimeout = 30, -- s: MenuService waits this long for DataService to load before giving up on the join MenuState
	-- Every saved setting: clamped to Min..Max and snapped to Step by MenuService.CleanSettings. 0/1 = off/on.
	-- fov has no Default: the client uses Config.Camera.BaseFOV as shipped.
	Settings = {
		fov = { Min = 70, Max = 110, Step = 1 },
		music = { Min = 0, Max = 1, Step = 0.05, Default = 0.6 },
		sfx = { Min = 0, Max = 1, Step = 0.05, Default = 1 },
		reducedMotion = { Min = 0, Max = 1, Step = 1, Default = 0 },
		firstPerson = { Min = 0, Max = 1, Step = 1 }, -- no Default: Config.Camera.DefaultFirstPerson
		ghost = { Min = 0, Max = 1, Step = 1, Default = 1 }, -- own-best ghost (LocalPlayer attribute SetGhost)
	} :: { [string]: { Min: number, Max: number, Step: number, Default: number? } },
	-- Reduced motion = these Config.Camera overrides at runtime (originals restored when it is turned off).
	ReducedMotion = {
		MaxFOVBoost = 0,
		TurnRoll = 0,
		MoveKickFOV = 0,
		SpeedLinesMin = 1e6, -- speed lines never reach any real speed
		SpeedLinesFull = 1e6 + 1,
		WallRollDeg = 0,
		LandDipMax = 0,
	} :: { [string]: number },
}

-- Gameplay Producer (2026-12-11): PEEL OUT Feature Library (docs/art-revamp2/feature-library.md). One tag + one client module
-- per feature (StarterPlayerScripts/FeatureLib/<Name>), maths in Shared/FeatureMath (self-tested). Per-player effects run on the
-- toucher's client; timed / moving features run from workspace:GetServerTimeNow() so every client agrees.
Config.Features = {
	Crumble = { ShakeTime = 0.6, FallTime = 0.7, FallDepth = 16, RespawnTime = 3.0, ShakeAmp = 0.14, ChainGap = 0.16 }, -- ChainGap: s per plank in a collapsing bridge
	Tilt = { MaxDeg = 22, DegPerStud = 3.5, Spring = 5 }, -- deg toward the rider per stud off the hinge; Spring 1/s ease
	Sink = { Speed = 2.2, Depth = 2.6, RiseSpeed = 5 }, -- sinks Depth in Depth / Speed s (~1.2 s), then drops you; rises when left
	Soft = { Restitution = 1.0, MinUp = 34, MaxUp = 105 }, -- mushroom: vy out = clamp(R x |vy in|, Min, Max)
	Updraft = { Lift = 150, MaxUp = 40 }, -- accel up inside the column, rise speed capped
	Gust = { Push = 36, Cooldown = 0.8 }, -- one sideways shove along the gust's LookVector per entry
	Boost = { Speed = 62, Hop = 16, Cooldown = 0.5 }, -- flat speed at least Speed along the strip + a skim hop (0.47 s air: ~27 studs over a gap)
	Conveyor = { Speed = 14 },
	Pendulum = { AmpDeg = 38, Period = 4.2, Knock = 42 }, -- Knock: shove speed when the swinging body hits you
	Timed = { Period = 4, OutTime = 2.2, MoveTime = 0.35, Tell = 0.6 },
	Roller = { SurfaceSpeed = 11 }, -- the log's top surface pulls you backwards: keep running
	Cannon = { Load = 0.45, Apex = 14, Cooldown = 1.2 }, -- seconds held in the barrel before it fires
	Plate = { OpenTime = 6, GateRise = 12, GateMoveTime = 0.35, DoorOpen = 2.5 }, -- DoorOpen: a timed door's open window per period
}

-- Gameplay Producer (2026-12-11): golden bananas (GoldenService): hidden collectibles in Peelhaven + course skill lines.
Config.Golden = {
	Reward = 25, -- bananas per bunch (through EconomyService: pass multipliers apply)
	PickupRadius = 6.5, -- studs from the root
	SwingRadius = 11, -- while you hang on a ring and until you land: one good swing has to be enough
	Slack = 10, -- server: latency plus the swing reach
	Milestones = { [10] = 150, [25] = 400, [50] = 1500 } :: { [number]: number }, -- bonus on the n-th find
	StompPay = 2, StompCap = 150, -- bananas per popped enemy, popped enemies paid per visit
}

-- Gameplay Producer (2026-12-11): Rooftop Dash (Peelhaven mini-challenge, src/tools/maps/Playground.luau).
-- shortcut: route estimate (~170 studs of roofs + bars at ~28 studs/s); retune from real runs.
Config.Medals.RooftopDash = { Rainbow = 10000, Gold = 13000, Silver = 18000, Bronze = 28000 }
Config.MinRunMs.RooftopDash = 4000 -- probe: a 40 studs/s glide of the whole route took 4.2 s

-- Gameplay Producer (2026-12-11): Lantern Rooftops, the second full course (src/tools/maps/LanternRooftops.luau): a linear course
-- (InCourse, finish pay, board), listed in the Play menu after Kite Run. Medals / MinRunMs appended after its probe lap.
Config.CourseMaps.LanternRooftops = true
table.insert(Config.Menu.Order, table.find(Config.Menu.Order, "Hub") or #Config.Menu.Order + 1, "LanternRooftops")

-- Feature Library wave 2 (Gameplay Producer, 2026-12-11): docs/art-revamp2/feature-library.md
local FX = (Config :: any).Features
FX.Goo = { Honey = { Keep = 0.55, JumpKeep = 1 }, Mud = { Keep = 0.4, JumpKeep = 0.75 } } -- share of your own motion you keep; Mud also damps the jump
FX.Rubber = { MinOut = 34, BumperOut = 44, Cooldown = 0.3, Hop = 16 } -- sideways rebound speed floor / bumper shove (no added height)
FX.Skim = { Speed = 26 } -- flat speed to stay on skim water: sprinting (30) skims, walking (20) sinks (probe: landing drag snaps boosts to ~29)
FX.Fade = { FadeTime = 1.2, PopDelay = 0.25, PopUp = 30, Respawn = 3 }
FX.Phase = { Beat = 1.6, Tell = 0.45 } -- rhythm blocks swap every Beat s, blinking Tell s before they vanish
FX.Mover = { Period = 6 } -- lifts / drifting leaves / airship decks: default round trip
FX.Flow = { CurrentSpeed = 16, FallPush = 120, FallMax = 60, FallOut = 6, LowScale = 0.35 } -- LowScale: share of gravity left in low-g
FX.Slip = { MinSpeed = 18, Skid = 1.35, Hop = 9 }
FX.Vault = { Min = 22, Keep = 0.85, Lift = 1.25 } -- vy = Lift x run-up speed (30 -> 37.5: ~11.5 up)
FX.Balloon = { Rise = 14, Hold = 2.6, Respawn = 3 }

-- Feature Library wave 3 (Gameplay Producer, 2026-12-11)
FX.Flip = { Period = 3.2, Turn = 0.5, Tell = 0.45 }
FX.Ferris = { Period = 24 } -- s per turn
FX.Sway = { Period = 3.4, Amp = 1.6, RollDeg = 6 } -- rope bridge sway at mid-span
FX.Track = { Cart = { Speed = 38 }, Pipe = { Speed = 55, Exit = 22 }, RideHeight = 2.2, ExitUp = 10, BailUp = 22, ReturnTime = 2.5 }
FX.Boulder = { Period = 7, Tell = 1.0, Travel = 3.2, Knock = 40 }
FX.Cannon.Pull = 3 -- slingshot: studs pulled back into the pouch while it loads

-- Gameplay Producer (2026-12-11): Feature Library family G - Peel Pops (temporary power-ups, village fruit at FIXED stands on the
-- route; free, never sold, never needed for the easy route). One at a time. Speed / SuperJump reuse Movement's own Powerup path.
Config.PeelPops = {
	Respawn = 8, -- s before a stand regrows its fruit for you
	Kinds = {
		ZestRush = { name = "Zest Rush", duration = 8, color = Color3.fromRGB(91, 214, 196), powerup = "Speed" }, -- sprint 40: long gaps, skim water
		SpringSeed = { name = "Spring Seed", duration = 8, color = Color3.fromRGB(150, 210, 110), powerup = "SuperJump" }, -- jump x1.6 height: tall ledges
		FeatherPeel = { name = "Feather Peel", duration = 8, color = Color3.fromRGB(235, 230, 250) }, -- floaty: keeps LowScale of gravity
		GlideLeaf = { name = "Glide Leaf", duration = 10, color = Color3.fromRGB(127, 176, 106) }, -- hold jump in the air: fall at most GlideFall
		BubbleShield = { name = "Bubble Shield", duration = 20, color = Color3.fromRGB(190, 235, 255) }, -- one fall saved back to the last ledge
		BananaMagnet = { name = "Banana Magnet", duration = 10, color = Color3.fromRGB(242, 120, 92) }, -- pulls bananas within MagnetRadius
		MiniZippit = { name = "Mini Zippit", duration = 10, color = Color3.fromRGB(201, 167, 232) }, -- small: fits tiny tunnels
		BigZippit = { name = "Big Zippit", duration = 8, color = Color3.fromRGB(185, 128, 63) }, -- big and heavy: smashes cracked crates
		PhaseFruit = { name = "Phase Fruit", duration = 8, color = Color3.fromRGB(150, 140, 230) }, -- pass through lavender ghost blocks
		BloomPod = { name = "Bloom Pod", duration = 12, color = Color3.fromHex("6FD9AD") },
		RocketPop = { name = "Rocket Pop", duration = 12, color = Color3.fromRGB(255, 150, 110) }, -- one mid-air burst (press jump)
	} :: { [string]: { name: string, duration: number, color: Color3, powerup: string? } },
	LowScale = 0.45, GlideFall = 7, MagnetRadius = 8.5, MiniScale = 0.55, BigScale = 1.5, ShieldDrop = 18,
	RocketForward = 46, RocketUp = 24,
}

-- Lantern Rooftops medals (Gameplay Producer, 2026-12-11): a straight-line glide through the 13 required bananas at 40 studs/s took
-- 17.3 s (the floor for MinRunMs); the layout estimate is 63 s main / 37 s fast line. shortcut: retune from real laps.
Config.Medals.LanternRooftops = { Rainbow = 40000, Gold = 52000, Silver = 70000, Bronze = 100000 }
Config.MinRunMs.LanternRooftops = 15000

-- Gameplay Producer (2026-12-11): SETS and REPS (Shared/Sets.luau, docs/art-revamp2/sets.md). Every rep is a linear course map:
-- merge its medals / MinRunMs and mark it a course, so SpeedrunService / MenuService / PBs / boards treat it like any course.
-- (Guarded: offline tools load Config without `script`.)
local setsModule = (script and script.Parent and script.Parent:FindFirstChild("Sets")) :: ModuleScript? -- a Clone() (tools) has no parent
if setsModule then
	local Sets = require(setsModule) :: any
	for _, set in Sets.Sets do
		for _, rep in set.reps do
			Config.CourseMaps[rep.map] = true
			Config.Medals[rep.map] = rep.medals
			Config.MinRunMs[rep.map] = rep.minRunMs
		end
	end
end

Config.WallRun = {
	MinEntry = 16, Reach = 2.8, Recatch = 0.32, MinSpeed = 34, MaxSpeed = 58,
	MaxDuration = 1.75, GaleDuration = 2.3, GaleMultiplier = 1.18, Tilt = 11,
}
FX.SlingRing = { Power = 92, Lift = 38, ChargeTime = 0.75, SweetMultiplier = 1.22 }
FX.CatchPeg = { Window = 0.42, VaultForward = 32, VaultUp = 27, RiseSpeed = 35 }
FX.MovingGrapple = { AmpDeg = 38, Period = 5 }
FX.HydroWater = { MinSpeed = 24, MaxSkips = 3, SkipUp = 22, Keep = 0.96 }
FX.Enemies = { HopperUp = 46, PoweredUp = 58, DroneUp = 42, DroneForward = 12 }
Config.PeelPops.Kinds.GaleStride = { name = "Gale Stride", duration = 14, color = Color3.fromHex("48E5C2") }
Config.PeelPops.Kinds.FlareCitrus = { name = "Flare Citrus", duration = 14, color = Color3.fromHex("FF6E40") }
Config.PeelPops.Kinds.AnchorLash = { name = "Anchor Lash", duration = 14, color = Color3.fromHex("5BE7FF") }
-- The worlds, in the order bunches open them (need = bunches found anywhere). Total = bunches in it; the map builder asserts it.
Config.Worlds = {
	-- foes = how many of them tools/w3/Foes puts in (not the map's own builder, and not part of a race)
	{ id = "GiantRoom", name = "The Giant Room", prefix = "GR_", need = 0, total = 18, foes = 2 },
	{ id = "VinewildCanopy", name = "Emerald Canopy", prefix = "VW_", need = 4, total = 16, foes = 1 },
	{ id = "TidepeelIsles", name = "Tidepeel Isles", prefix = "TI_", need = 10, total = 19, foes = 1 },
	{ id = "StarlightPipeway", name = "Starlight Pipeway", prefix = "SP_", need = 18, total = 20, foes = 1 },
	{ id = "BigPeel", name = "The Big Peel", prefix = "BP_", need = 40, total = 4 }, -- the boss: more than half of everything there is
} :: { { id: string, name: string, prefix: string, need: number, total: number, foes: number? } }
Config.Duel = { Target = 5, Countdown = 5, TimeLimit = 300, InviteTime = 25, Win = 120, Lose = 30 } -- first to Target bunches
Config.WorldMap = {
	Origin = Vector3.new(-4000, 200, 4000), -- Maps.WorldMap (tools/w3/WorldMap), walked by WorldMap.client
	Images = { GiantRoom = "rbxassetid://82474611449455", VinewildCanopy = "rbxassetid://83971869242017", TidepeelIsles = "rbxassetid://105905772548000", StarlightPipeway = "rbxassetid://133601059575773" }, -- Race.client
	-- the stops that are not worlds. Flat = a world's 2D stage, by the name of its Spot (tools/w3 W.spot); bunch = the one it guards
	Stops = {
		shop = { title = "Kevin's Stall", subtitle = "Everything fell off a truck. He was driving", go = "SHOP" },
		gifts = { title = "The Gift Tree", subtitle = "Grows something every few minutes. Do not ask", go = "SHAKE" },
		lobby = { title = "Peelhaven", subtitle = "The plaza. Other people are there", go = "VISIT" },
	},
	Flat = {
		ToyTheatre = { title = "Standing Ovation", subtitle = "Paper Kevin, paper sea, real splinters", stars = 1, bunch = "GR_theatre" },
		BarkWalk = { title = "The Bark Walk", subtitle = "Round and round the old tree, and up", stars = 2, bunch = "VW_bark" },
		Bottle = { title = "Message in a Bottle", subtitle = "It says: do not swim in here", stars = 3, bunch = "TI_bottle" },
		StarChart = { title = "Star Chart", subtitle = "Every star pulls its own way", stars = 4, bunch = "SP_chart" },
	},
	Flagships = {
		{ id = "GiantRoom", title = "THE GIANT ROOM", subtitle = "A bedroom, and you are 5 cm tall", stars = 1, difficulty = "EASY", camPos = Vector3.new(2250, 372, 6140), camLook = Vector3.new(2430, 262, 5950), lighting = "GIANTROOM" },
		{ id = "VinewildCanopy", title = "EMERALD CANOPY", subtitle = "One very big tree. Climb it", stars = 2, difficulty = "EASY", camPos = Vector3.new(9010, 222, 6166), camLook = Vector3.new(9000, 268, 6000), lighting = "JUNGLE" },
		{ id = "TidepeelIsles", title = "TIDEPEEL ISLES", subtitle = "Eat the fruit. Become the fish", stars = 3, difficulty = "MEDIUM", camPos = Vector3.new(12060, 262, 6330), camLook = Vector3.new(12000, 236, 5960), lighting = "ISLES" },
		{ id = "StarlightPipeway", title = "STARLIGHT PIPEWAY", subtitle = "Run round planets. Wake the moon", stars = 4, difficulty = "HARD", camPos = Vector3.new(2346, 296, 11074), camLook = Vector3.new(2410, 318, 10785), lighting = "STARLIGHT" },
		{ id = "BigPeel", title = "THE BIG PEEL", subtitle = "He has the rest of them. He is lying on them", stars = 5, difficulty = "BOSS", camPos = Vector3.new(8930, 348, 11150), camLook = Vector3.new(9000, 330, 11000), lighting = "KING" },
	} :: { { id: string, title: string, subtitle: string, stars: number, difficulty: string, camPos: Vector3, camLook: Vector3, lighting: string } },
}
Config.LobbyOrigin = Vector3.new(6000, 200, 2600) -- Peelhaven (Maps.Lobby2): Lobby2Spawn and WorldFX read it; same O as tools/w3/Peelhaven.luau
Config.PullStar = { Radius = 30, Speed = 72, ExitBoost = 1.15, ChainWindow = 0.22 }
Config.Stage2D = { MoveSpeed = 28, JumpSpeed = 38, Rise = 84, Fall = 118, CamFov = 14, InTime = 0.6, OutTime = 0.5, MiniSize = 3.8, SwimSpeed = 20, OrbitJump = 31, FlatView = 1.2 } -- FeatureLib/Stage2D, stage units. FlatView: a stage with attribute Flat is a screen (the laptop); the camera stands this far back and stays there, so you see the monitor round the game (1 = the screen fills the picture)
-- Fighting (owner, 2026-12-19). Hearts: Health.luau. The tail spin and the Bananarang: Combat.client. What enemies do with them: FeatureLib/Baddies.
-- The spin never changes your velocity, so no jump, medal time or record moves. NoHearts: worlds that keep their own count (the King).
-- RangFromStart = false: the thing under the bed in the Giant Room has the Bananarang (bunch GR_bed). true: everybody has it.
Config.Combat = { Hearts = 3, SafeTime = 1, NoHearts = { BigPeel = true }, HeartDrop = 0.34, HeartLife = 12,
	SpinTime = 0.28, SpinGap = 0.42, SpinReach = 6,
	RangFromStart = false, RangBunch = "GR_bed", RangSpeed = 95, RangRange = 70, RangAngle = 35, RangThrow = 46, StunTime = 2.2,
	Robot = { LungeAt = 13, Windup = 0.75, Lunge = 0.45, LungeSpeed = 3.2, Rest = 1.3, Wait = 0.7 }, -- the tin guard: puts his shield down while he rests
	Jack = { Near = 15, Wind = 1.15, Out = 2.6, Rest = 1.6, Bite = 7.5, Rise = 78 }, -- jack-in-the-box: you come this near, the tune runs this long, he is out this long; Rise = studs his head throws you
	Chatter = { Hits = 3, Wake = 30, Speed = 13, Windup = 0.85, Lunge = 0.75, LungeSpeed = 50, Stuck = 3.2, Faster = 0.16 }, -- Big Chatter: every hit makes him this much quicker
	Teeth = { LungeAt = 11, Windup = 0.5, Lunge = 0.38, LungeSpeed = 2, Rest = 0.8, Wait = 0.7 } } -- wind-up teeth: this near they stop, wind up (the tell), throw themselves at you (x their walk: 34, a sprint is 36.6, so running gets you clear), and need a rest. Wait: one at a time, the others hold back this long after it
Config.Dive = { Speed = 25, Accel = 5, Drag = 2.4, DashSpeed = 50, DashTime = 0.34, DashGap = 0.75, LeapSpeed = 34, HopOut = 37, BallLeap = 40, Breath = 22, Warn = 6, AirGives = 12, AirBack = 5, AirReach = 4.5 } -- studs, seconds (FeatureLib/Dive)
Config.Fish = { Speed = 36, Dash = 66, Leap = 58, Flops = 3, Flop = 17 } -- Fin Fruit (FeatureLib/Dive, FinFruit): no breath to count; this many flops on dry land and you are a monkey again. Speed was 44 / 82 (owner, 2026-12-19: too fast); the reef current and the shrimp trial in tools/w3/TidepeelIsles are sized against it
Config.Smash = { SlideSpeed = 9, LightSpeed = 11, RunSpeed = 33, FallSpeed = 34, ChainTime = 1.6, MaxPieces = 26, PieceLife = 2.1 } -- a plain sprint (30) only breaks Light things (FeatureLib/Smash)
Config.GravityField = { RunSpeed = 30, JumpSpeed = 27, Bounce = 44, Rise = 61, Fall = 92, GroundAccel = 10, AirAccel = 3, CamFollow = 6 } -- planets and the moon's inside (FeatureLib/GravityField)
Config.CourseMaps.GiantRoom = {
	name = "The Giant Room",
	bananas = 15,
	anyOrder = true,
	rainbow = 65000,
	gold = 90000,
	silver = 125000,
	bronze = 180000,
	minMs = 15000,
}
Config.Menu.Names.GiantRoom = "The Giant Room"
Config.MinRunMs.GiantRoom = 15000
Config.Medals.GiantRoom = { Rainbow = 65000, Gold = 90000, Silver = 125000, Bronze = 180000 }
table.insert(Config.Menu.Order, 1, "GiantRoom")
Config.CourseMaps.StarlightPipeway = {
	name = "Starlight Pipeway",
	bananas = 16,
	rainbow = 55000,
	gold = 72000,
	silver = 95000,
	bronze = 125000,
	minMs = 18000,
}
Config.Menu.Names.StarlightPipeway = "Starlight Pipeway"
Config.MinRunMs.StarlightPipeway = 18000
Config.Medals.StarlightPipeway = { Rainbow = 55000, Gold = 72000, Silver = 95000, Bronze = 125000 }
table.insert(Config.Menu.Order, table.find(Config.Menu.Order, "Hub") or #Config.Menu.Order + 1, "StarlightPipeway")
-- Provisional targets in seconds. Calibrate against recorded laps after playtesting.
local function registerCourse(id: string, minimum: number, rainbow: number, gold: number, silver: number, bronze: number)
	Config.CourseMaps[id] = true
	table.insert(Config.Menu.Order, table.find(Config.Menu.Order, "Hub") or #Config.Menu.Order + 1, id)
	Config.MinRunMs[id] = minimum * 1000
	Config.Medals[id] = { Rainbow = rainbow * 1000, Gold = gold * 1000, Silver = silver * 1000, Bronze = bronze * 1000 }
end
registerCourse("ApexGauntlet", 13, 48, 65, 90, 140)
registerCourse("VinewildCanopy", 12, 42, 58, 80, 120)
registerCourse("Stormkeep", 25, 140, 185, 250, 360)
registerCourse("Frostpeel", 25, 150, 200, 270, 390)
registerCourse("Flickerweave", 25, 165, 220, 300, 420)

-- World rework (2026-12-18): new routes, so old times no longer count. shortcut: medal times are route estimates, retune from real laps.
registerCourse("TidepeelIsles", 20, 160, 220, 310, 480)
Config.Menu.Names.TidepeelIsles = "Tidepeel Isles"
registerCourse("BigPeel", 40, 110, 150, 210, 400)
Config.Menu.Names.BigPeel = "The Big Peel"
for _, id in { "GiantRoom", "VinewildCanopy", "StarlightPipeway", "TidepeelIsles" } do Config.MapVersion[id] = 4 end -- bunches moved
Config.Medals.GiantRoom = { Rainbow = 150000, Gold = 210000, Silver = 300000, Bronze = 480000 }
Config.Medals.VinewildCanopy = { Rainbow = 110000, Gold = 150000, Silver = 210000, Bronze = 360000 }
Config.Medals.StarlightPipeway = { Rainbow = 130000, Gold = 180000, Silver = 250000, Bronze = 420000 }
(Config.Medals :: any).RooftopDash, (Config.MinRunMs :: any).RooftopDash = nil, nil -- its roofs went with the old plaza

-- Reasons to come back (RewardService, Rewards.client). Times in seconds of this visit; the six gifts start over every GiftRound.
Config.Rewards = {
	CollectGoal = 1500, -- bananas earned in total that unlock Peel
	CrateFinders = 1, -- in every daily crate, next to the calendar's bananas
	FinderCost = 150, FinderTime = 90,
	GiftRound = 3600,
	Gifts = { { at = 120, bananas = 60 }, { at = 420, finders = 1 }, { at = 900, bananas = 150 }, { at = 1500, finders = 1, bananas = 80 }, { at = 2400, bananas = 320 }, { at = 3300, finders = 2, bananas = 600 } },
} :: { [string]: any }

-- Stage 2 and 4
-- Peel Crates (ShopService decides, Rewards.client shows). Same shape as Config.Shop.Eggs, plus a line; a pool holds pets (Config.Pets.Kinds),
-- trails (Config.Shop.Trails), poses (Shared/Poses) and skins (Shared/Skins). odds = % per rarity, split evenly over that rarity's things: the
-- numbers are picked so every thing's own % is exact and the list adds up to 100 (self-test). Change a pool, change the odds with it.
local crateFrom = {
	Common = { "trail_cloud", "trail_mint", "puffling", "pebble_pup", "crate_unripe", "crate_photo" },
	Rare = { "trail_cyan", "trail_pink", "hold_flex", "kitefin", "prism_frog", "crate_npc", "crate_berry" },
	Epic = { "trail_lavender", "hold_bounce", "hold_zen", "breezy_fox", "geode_bat", "crate_micro" },
	Legendary = { "hold_spin", "storm_owl", "crystal_stag", "crate_chrome" },
	Mythic = { "hold_aura", "comet_cat", "aurora_drake", "crate_404" },
} :: { [string]: { string } }
local function crate(id: string, name: string, line: string, currency: string, cost: number, pct: { [string]: number }, productId: number?, fallback: number?): any
	local odds, pool = {}, {}
	for _, rarity in { "Common", "Rare", "Epic", "Legendary", "Mythic" } do
		if pct[rarity] then
			table.insert(odds, { rarity = rarity, pct = pct[rarity] })
			for _, thing in crateFrom[rarity] do table.insert(pool, thing) end
		end
	end
	return { id = id, name = name, line = line, currency = currency, cost = cost, odds = odds, pool = pool, productId = productId, fallbackBananas = fallback }
end
Config.Crates = {
	List = {
		crate("crate_peel", "Peel Crate", "It was behind a shop. It is yours now.", "Bananas", 300, { Common = 54, Rare = 31.5, Epic = 12, Legendary = 2.2, Mythic = 0.3 }),
		crate("crate_heavy", "Heavy Crate", "Heavier. That has to mean something.", "Bananas", 600, { Common = 30, Rare = 42, Epic = 21, Legendary = 6, Mythic = 1 }),
		crate("crate_nice", "The Nice Crate", "No common things in it. It has standards.", "Bananas", 1000, { Rare = 49, Epic = 36, Legendary = 12, Mythic = 3 }),
		crate("crate_royal", "Royal Crate", "The King packed it himself. Epic or better.", "Robux", 99, { Epic = 60, Legendary = 32, Mythic = 8 }, 0, 1200), -- id 0 = not created yet, hidden. The last number: bananas instead, if Roblox says no crates for this player after all
	} :: { any },
	Free = "crate_peel", -- what an earned crate is
	TrailRarity = { trail_cloud = "Common", trail_mint = "Common", trail_cyan = "Rare", trail_pink = "Rare", trail_lavender = "Epic" } :: { [string]: string },
	Refund = { Common = 60, Rare = 120, Epic = 300, Legendary = 900, Mythic = 2500 } :: { [string]: number }, -- bananas for one you already have
	Shout = { Legendary = true, Mythic = true } :: { [string]: boolean }, -- the whole server hears about these...
	ReelTime = 5.6, -- ...once the reel (this long) has stopped on your own screen
	-- earned: the first enemy popped, each of these boss bunches, day 7 of the calendar, every LevelStep levels, DuelWins in a row (once a day)
	Bosses = { "GR_bed", "BP_king" }, LevelStep = 5, DuelWins = 3,
}
-- over your head: the first one you have. bunch = a bunch you found, stat = a counter in profile.stats
Config.Titles = {
	{ id = "clean", text = "Beat the King. Not a scratch", rarity = "Mythic", bunch = "BP_clean" },
	{ id = "king", text = "Beat the King", rarity = "Legendary", bunch = "BP_king" },
	{ id = "unhurt", text = "Cannot Be Touched", rarity = "Epic", stat = "unhurt" },
} :: { { id: string, text: string, rarity: string, bunch: string?, stat: string? } }
Config.PetReach = { Common = 12, Rare = 16, Epic = 20, Legendary = 26, Mythic = 34 } :: { [string]: number } -- studs: how far the first pet goes for what an enemy dropped
Config.ClaimGap = 0.8 -- s between two claims of the same kind that a client may send (pops, stuns, hits)
-- Out of hearts: an ad or this product fills them where you stand (AdOffer). Never in the shop list: it is only good for anything right there
table.insert(Config.Shop.Products, { key = "HeartRefill", id = 0, name = "Heart Refill", desc = "All your hearts back, right where you are", robux = 10, bananas = 0, hearts = true } :: any)
Config.AdOffer = { AskTime = 8, AskGap = 120, DuelTime = 12 } -- s: how long the question stands, and not again for this long; the offer after a duel

return Config
