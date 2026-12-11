# PEEL OUT — Movement v5 + Visual Overhaul Spec

Source: owner live playtest, 2026-12-09. Supersedes the movement parts of `docs/movement-v4-plan.md`.
Line numbers refer to the files as they are on disk today. `30 studs/s = 1.00×` (Burg `9.825 u/s`), so `1 u/s = 3.053 studs/s`.

**Status of this document:** every root cause below was found by reading the code. Nothing here has been run in Studio. Section 5 lists the four claims that need a probe before they are trusted.

---

## 0. Executive summary

| # | Owner said | Root cause | v5 fix |
|---|---|---|---|
| 1 | Slide goes too far, can't cancel | `slideAction.Released` is never connected (`Movement:1155–1166` handle `Pressed` only). The slide is a committed 0.6 s burst, then `endSlide` hands the full slide speed to `s.carry` (`:237`) which bleeds at only 40/s. | Hold-to-slide. Release = same-tick return to run speed (§2.2). |
| 2 | Clipping up near wall tops, glitching through things | (a) `tryMantle` is an instant `root.CFrame` teleport of up to 5.5 studs, checked every air frame with no "am I already rising" gate (`:703`, `:575`). (b) Air and slide code write a stored velocity into walls every frame; the only wall test is one zero-width ray from the chest (`:726`, `:307`). | Mantle becomes a physics-driven vault that never writes CFrame (§2.3). One swept-box clamp guards every velocity write (§2.1). |
| 3 | Wall jumps too fast and janky | Every kick, however lazy, is floored to 44 studs/s along the wall (`:511–513`) in one tick, plus an instant 4.5° camera roll (`Juice:156`). In a corner that is a 0→44→0 square wave with a 9° roll flip, four times a second. | Proportional kick: redirect entry speed, add 6–12, ramp the add over 0.08 s (§2.5). Smoothed roll (§2.7). |
| 4 | Hands stretched | 2.07:1 pill placed 39–47° off-axis at FOV 100–112 (`Juice:429`, `:535–539`). | 1.37:1 mitt, closer to centre, rendered at 0.4 scale near the camera so it cannot reach walls (§2.7). |
| 5 | Bananas are yellow circles with a beam and icon | `ReplicatedStorage.Assets.GoldenBanana` is missing, so `Kit.banana` falls back to a Neon ball (`Kit:329–333`), and always adds the beam (`:338`) and emoji billboard (`:340–351`). The modelled banana already exists on disk: `assets/export/GoldenBanana.glb`. | Import the existing mesh, delete beam and icon, outline + sparkle (§3.1). |
| 6 | Graphics bad, maps look the same | Every map except Course_2 shares one lighting preset (`WorldFX:38`); bloom threshold 1.25 means almost nothing glows; decks are flat SmoothPlastic blocks. | Per-map lighting presets, neon edge lines, layer-coded colours, glossy material, landmarks (§3). |

Not the cause (do not "fix"): running movement on `PreSimulation`. The camera is consistently one physics step behind, which is normal and stable. The jank is discontinuities in velocity, position and camera parameters, listed in §1.2. Keep `step` on `PreSimulation`.

---

## 1. Root-cause diagnosis

### 1.1 Clipping and glitching

| ID | Where | What happens |
|---|---|---|
| **C1** | `Movement:703` → `tryMantle` `:530–582` | **The "clip up near the top" bug.** `airStep` calls `tryMantle` first, every air frame. The only gates are grapple and a 0.25 s cooldown since the *last mantle* (`:531`). There is no check for upward speed and no lockout after a wall kick. A kick sets `vy = 56` (`:517`); on the very next frame, if you hold forward into the wall and a top exists 0.6–5.5 studs above your feet (`:555`, `Config:84–86`), `:575` teleports the root onto the ledge and `:576` zeroes vertical speed. You would have cleared that ledge on the kick arc 0.1 s later. The teleport moves the first-person camera up to 5.5 studs up and 1.4+ studs forward in one frame. |
| **C2** | `:575` `root.CFrame = …` | A CFrame write ignores collision. The pre-checks cannot make it safe: the headroom test is one ray from the centre of the landing spot (`:558`), and both Blockcasts use a 1.2 cube at head height only (`:563–571`). The body is roughly 2 × 5 × 1. Nothing tests whether the body fits where it lands, so landing beside a second wall leaves the root partly inside it and the engine pushes it out in whatever direction is shortest. |
| **C3** | `:549–550`, `:558` | Rays that start inside a solid do not report that solid. The top probe starts 1.4 studs *inside* the wall you hit, so against a wall taller than `feet + 7.5` it starts inside the wall and can land on an internal seam (for example the pillar top under `RoofSlab`, FlowLab `:144–147`). The headroom ray then also starts inside the slab and reports "clear". Today only the second Blockcast happens to reject this. |
| **C4** | `:540–541` | The mantle only requires *some* input and a ray hit. Running nearly parallel to a wall still hits it within 3.2 studs and mantles you sideways onto it. |
| **C5** | `airStep` `:721–731`, `:777` | **The main "I clip a lot" bug.** `s.airVel` is the authority and is re-written to the root every frame. It only adopts the real velocity when the real one is *faster* (`:721`). When physics stops you against something, the stored velocity is untouched and is pushed into the obstacle again next frame, at up to 95 studs/s. The single guard is one ray from the root centre along the velocity (`:726`). It cannot see: a wall edge that catches a shoulder (body is 2 wide, ray is 0 wide), a lip above or below chest height, or a wall you are skimming at a shallow angle. Being driven into a top edge is what pops a Roblox character upward over it. |
| **C6** | `:733–747` | Air control runs *after* the wall projection. Holding forward into a wall adds up to `80·dt` back into it each frame (`:738`) and the turn lerp rotates the whole momentum toward it (`:742`). At 44 studs/s that is about 2 studs/s of into-wall speed re-injected every frame. |
| **C7** | `:775–776` | `hum.WalkSpeed = |av|` and `hum:Move(av.Unit)` make the Humanoid's own controller push the same way, into the same wall. |
| **C8** | `updateSlide` `:305–307` | The slide writes `along * slideSpeed` (45–95 studs/s, all three axes) every frame with no wall test at all. "Blocked" (`:281`) is only noticed one frame *after* physics has absorbed a full-speed hit, and glancing hits that keep 40 % of the speed are re-driven forever. |
| **C9** | `:274–278` | The slide plane comes from one ray under the root and flips instantly at seams. At the ice chute's 18° down → 5° up lip the velocity direction changes 23° in one frame at 65–74 studs/s while the feet are already on the new slope, driving the body into the lip. `Kit.bridge` decks are only 1.2 thick (`Kit:130`). |
| **C10** | `updateBar` `:654` | `velocity = (target − root) * 20` with no cap and no collision test. A grab from 6 studs away pulls at ~120 studs/s (2 studs per frame) in a straight line through whatever is between. `tryGrabBar` has no line-of-sight test (`:601–609`), so a bar can be grabbed through a slab. |
| **C11** | `:603`, `:617` | The hang point is measured from the invisible 2.8 × 3.6 *trigger box* (`Kit:203`), not the bar. Entering from above hangs the root 0.8 below the bar, so the camera sits inside the bar and rails. |
| **C12** | `:675–676` + `:789–792` | A jump press that fails to wall-kick (cooldown, same wall) arms the ground jump buffer. If the feet graze the ledge top within 0.12 s the Humanoid "lands" and fires a full 8.5-stud jump off the lip. Reads as a second unexplained pop at the top of a climb. |
| **C13** | FlowLab `skin()` `:40–44` | The grass slab overhangs the real wall by 0.6 and the trim by 0.4, both with no collision. A body hugging the wall puts the camera 0.5–1.0 from the face, inside that overhang, so rising past any ledge draws the grass *through the camera*. This is a visual clip even where physics is correct, and it happens exactly when you wall-jump near a top. |
| **C14** | Kit `:248`, FlowLab `:113`, `:153`, Kit `:384` | Things you can see but pass through, or hit but cannot see: mushroom stems and gills are props; the chute mushroom has collision switched off entirely; mushroom and trampoline hitboxes are invisible 10 × 10 boxes whose corners stick out past the round cap; keystones dip 0.4 into the arch opening with no collision; checkpoint plates are a solid 0.2 lip that nothing in `src/` reads. |

### 1.2 Jank (why nothing feels smooth)

| ID | Where | Discontinuity |
|---|---|---|
| **J1** | `Movement:511–517` | Wall kick: horizontal speed snaps to ≥ 44 in one tick regardless of entry. Burg's own data (`burg-mechanics.md` §1.2) shows soft kicks are normal: 10.28→11.35, 10.58→11.47, 11.29→12.66 u/s (1.16–1.29×). A hard 1.47× floor is not Burg. |
| **J2** | `:517` | Kick sets `vy = 56` even when you are already rising faster (after a pad at 95–145), so a kick can *slow* your climb. |
| **J3** | `Juice:156` | Camera roll is assigned ±4.5° in one frame. In a corner climb it flips sign every 0.25 s: a 9° instant roll, 4 Hz. |
| **J4** | `Juice:262` | Landing dip is assigned up to −1.1 studs in one frame, then eased back. The ease-out is smooth; the onset is a step. |
| **J5** | `Movement:575` | Mantle teleport (C1). |
| **J6** | `Juice:378` | First-person eye height is rigidly `root.Y`. Every Humanoid step-up, hip-spring bounce and slope seam goes straight to the screen. |
| **J7** | `Movement:307` | The slide overwrites vertical velocity with `along.Y * speed`, which is 0 on flat ground, every frame. That cancels the Humanoid hip spring's own correction, so small bumps and the 0.2 checkpoint lips (`Kit:384`) turn into visible hitches. |
| **J8** | `:757–762` | Releasing Jump multiplies upward speed by 0.45 in one frame (58 → 26). |
| **J9** | `:1155–1166`, `:237` | No release cancel, long carry tail (feedback #1). |
| **J10** | `:675–678` | No wall-kick input buffer. A press 30 ms before the 0.25 s cooldown ends is dropped, so corner rhythm depends on frame-perfect timing. |

---

## 2. Movement v5

Architecture stays as it is: Humanoid-based, client-owned, `step` on `PreSimulation`. v5 is five changes: one clamp helper, hold-to-slide, vault state, proportional kick, camera smoothing. **Rule for the whole file: the only `root.CFrame` write left in `Movement.client.luau` is `instantReset` (`:1228`).**

### 2.0 Config deltas (`src/ReplicatedStorage/Shared/Config.luau`)

Unlisted values do not change.

```lua
Jump     -- remove CutMultiplier
	CutGravityMult = 4,      -- releasing Jump while rising: gravity ×4 until the apex (smooth short hop, min hop ≈ 4.8 studs)

Slide    -- add
	NormalSmooth = 22,       -- 1/s: ground-normal low-pass while sliding (≈45 ms)
	BlockFrac = 0.6,         -- a wall that leaves less than this fraction of slide speed ends the slide before impact

Mantle   -- replace the block
	Reach = 3.2, MaxRise = 5.5, MinRiseGround = 1.6, MinRiseAir = 0.6, Cooldown = 0.25,   -- unchanged
	Inset = 1.4,             -- how far past the face the top probe drops (was a literal)
	MinFacing = 0.5,         -- input must point into the face: wish · (−normal) ≥ 0.5 (within 60°)
	MaxUpSpeed = 10,         -- airborne: no mantle while rising faster than this
	KickLock = 0.18,         -- no mantle this long after a wall kick
	Clear = 0.3,             -- vault lifts the root this far above standing height before crossing the lip
	Crawl = 9,               -- horizontal speed toward the lip while rising (Burg: 3.0 u/s = 0.31×)
	RiseGain = 12, RiseMin = 20, RiseMax = 34,   -- vy = clamp(remaining * RiseGain, RiseMin, RiseMax)
	OverDist = 1.0,          -- vault ends this far past the wall face
	MaxTime = 0.5,           -- give up after this long

WallJump -- remove MinForward, ForwardBoost
	CheckDistance = 3.0, MaxNormalY = 0.35, Cooldown = 0.25, CoyoteTime = 0.12,
	KickOut = 13, KickUp = 56, BoostCap = 50, ControlLock = 0.04,                       -- unchanged
	Redirect = 0.55,         -- fraction of entry speed that was NOT along the wall which is turned along it
	GainSlow = 12, GainFast = 6, GainFrom = 30, GainTo = 42,   -- added speed: 12 at ≤30, falling to 6 at ≥42
	BlendTime = 0.08,        -- the added speed ramps in over this long
	ImpactMemory = 0.15,     -- a wall you slammed into this recently still counts its pre-impact speed
	BufferTime = 0.10,       -- a kick pressed this early fires the moment it becomes legal

MonkeyBar -- add
	HangDrop = 3.5,          -- root hangs this far under the bar's centre line
	PullGain = 14,           -- 1/s
	PullMaxSpeed = 45,       -- pull never exceeds max(entry speed, this)

Camera   -- change / add
	WallRollDeg = 3.5,       -- was 4.5
	RollFollow = 28,         -- 1/s: roll chases its target
	DipFollow = 35,          -- 1/s: landing dip chases its target
	EyeFollowGround = 18, EyeFollowAir = 40,   -- 1/s: vertical eye smoothing
	EyeLagDown = 0.6, EyeLagUp = 0.4,          -- eye may trail the head by at most this (studs)
	EyeSnap = 12,            -- a vertical jump larger than this snaps (teleport, respawn)
	ViewmodelScale = 0.4,    -- hands are drawn this fraction of their size, this fraction of the distance
```

### 2.1 Zero-clip primitive: `clampVelocity`

One helper, defined once in `Movement.client.luau` after `flat`/`capFlat` (`:122`). Every velocity write except `resetMomentum` goes through it.

It sweeps the character's real collision box (root 2 × 2 × 1 plus lower torso and head column) along this frame's motion. If the box would reach a surface, it removes exactly the part of the velocity that would cross it, so the body arrives 0.1 studs short of contact and slides along. It never adds speed, and a wall or ledge lip never adds lift.

```lua
local SKIN, SHRINK = 0.2, 0.1
local BODY_SIZE = Vector3.new(2, 3.5, 1) - Vector3.one * (SHRINK * 2) -- shrunk so resting contact is not "already overlapping"
local BODY_UP = Vector3.new(0, 0.45, 0) -- box spans root −1.2 … root +2.1 (legs excluded: the Humanoid steps those)

local function isCharacterPart(inst: Instance): boolean
	local model = inst:FindFirstAncestorOfClass("Model")
	return model ~= nil and model:FindFirstChildOfClass("Humanoid") ~= nil
end

local function bodyCFrame(root: BasePart): CFrame
	return CFrame.new(root.Position + BODY_UP) * root.CFrame.Rotation
end

-- Returns v with any motion that would enter geometry this frame removed, plus the first surface it was clamped against.
local function clampVelocity(s: State, v: Vector3, dt: number): (Vector3, RaycastResult?)
	local cf = bodyCFrame(s.root)
	local first: RaycastResult? = nil
	for _ = 1, 2 do -- 2 passes: slide along one wall, then stop in the crease of a corner
		local speed = v.Magnitude
		if speed < 1 then
			break
		end
		local hit = workspace:Blockcast(cf, BODY_SIZE, v * ((speed * dt + SKIN) / speed), rayParams)
		if not hit or isCharacterPart(hit.Instance) then
			break -- other players are never clamped against: tag needs real contact
		end
		local n = hit.Normal
		local isFloor = n.Y >= 0.7
		if math.abs(n.Y) < 0.7 then -- wall or ledge edge: act horizontally only, so a lip can never convert speed into lift
			local nf = flat(n)
			if nf.Magnitude < 0.05 then
				break
			end
			n = nf.Unit
		end
		local into = -v:Dot(n)
		if into <= 0 or (isFloor and into * dt <= 1) then
			break -- floors belong to the Humanoid; only step in when a fall would cross > 1 stud this frame
		end
		local allowed = math.max(hit.Distance - SKIN, 0) / dt * (into / speed) -- approach speed that lands exactly on the skin
		if allowed >= into then
			break
		end
		v += n * (into - allowed)
		first = first or hit
	end
	return v, first
end
```

Why a shrunk box and not a sphere: the root is 1 deep and 2 wide. A 1-radius sphere already overlaps a wall you are facing, and casts ignore parts they start inside. The box matches the collider in both directions.

Also in `onCharacter` next to `:1007`, create the overlap filter used by §2.3:

```lua
overlapParams.FilterDescendantsInstances = { char } -- module-level: OverlapParams.new(), FilterType Exclude, RespectCanCollide = true
```

### 2.2 Hold-to-slide with instant release cancel

**State.** Module-level `local slideHeld = false` (declare beside `local state`, `:108`). In `State`: remove `slideQueued`; add `slidePressedAt: number` (init `-math.huge`), `slideExitSpeed: number` (init 0), `slideN: Vector3` (init `UP`). Replace the `slideQueued` uses at `:466`, `:794`, `:797`, `:981`, `:1164`.

**Input** (replace `:1155–1166`, add the `Released` handler; pattern already exists at `:1179`):

```lua
slideAction.Pressed:Connect(function()
	local s = state
	if not s or typing() then
		return
	end
	slideHeld = true
	local now = os.clock()
	if s.grounded then
		trySlide(s, now)
	else
		s.slidePressedAt = now -- buffered: slides on landing if still held, or pressed within Slide.BufferTime
	end
end)

slideAction.Released:Connect(function()
	slideHeld = false
	local s = state
	if s and s.sliding then
		cancelSlide(s, os.clock())
	end
end)
UserInputService.WindowFocusReleased:Connect(function()
	slideHeld = false -- alt-tab must not leave the slide latched
end)
```

**`endSlide`** (`:230–243`): add one line after `:237`:

```lua
s.slideExitSpeed = if why == "released" or why == "slowed" then s.slideSpeed else 0 -- only clean exits can be slide-jumped
```

**`cancelSlide`** (new, directly after `endSlide`):

```lua
local function cancelSlide(s: State, now: number)
	local ice = onIce(s, groundRay(s))
	endSlide(s, now, "released")
	if not s.grounded or ice then
		return -- airborne: air momentum is untouched. Ice: carry = slideSpeed stays and bleeds at Ice.GroundDecay
	end
	local run = Sprint.MaxSpeed * speedMult()
	local v = s.root.AssemblyLinearVelocity
	local h = flat(v).Magnitude
	if h > run then
		s.root.AssemblyLinearVelocity = v * (run / h) -- scale all three axes so the motion stays along the slope
	end
	s.carry = 0
	s.moveTime = Sprint.RampTime -- already at full sprint: no re-ramp from 24
	s.hum.WalkSpeed = run
end
```

**What release does, exactly:**

| When you release C | `s.sliding` | `s.carry` | Speed |
|---|---|---|---|
| Flat ground | false, same tick | 0 | Horizontal velocity scaled to 30 (× Speed power-up), direction kept. `WalkSpeed = 30`. Holding a move key you keep running; with no key the Humanoid stops you. |
| Mid-slope, up or down | false, same tick | 0 | Same rule. The whole velocity vector is scaled, so you keep following the slope at 30. Slope speed is the reward for holding. |
| On ice | false, same tick | `slideSpeed` | Unchanged v4 ice glide: carry bleeds at 5/s. |
| In the air inside `AirGrace` (slid off a lip) | false | n/a | Air velocity untouched. Sliding off an edge and letting go keeps your speed. |
| Never (timer or friction ends it while held) | false, reason `slowed` | `slideSpeed` | Unchanged v4: carry bleeds at 40/s. Holding C does **not** restart a slide; press again. |

**Jump while holding C (slide-jump).** Unchanged capture at `:1022–1023`: the long jump takes `slideDir` and `slideSpeed`, the slide ends as `jumped`. C is still held, so on landing a new slide starts (slide-hop chain). Release C in the air and the landing is a normal landing.

**Tap C then Jump.** Replace `:1024–1025` so the grace jump uses the remembered exit speed, not `s.carry` (which release now zeroes):

```lua
elseif now - s.lastSlideEnd <= LJ.Grace and s.slideExitSpeed > Slide.EndSpeed then
	s.longJump = { dir = s.slideDir, speed = s.slideExitSpeed }
```

So releasing C up to 0.12 s before Space is still a full slide-jump.

**Landing slide** (replace `:794–801` in `groundStep`; compute `local landed = not s.grounded` before the `if` at `:782`):

```lua
s.lastWallHit, s.jumpedSinceGround = nil, false
resetWall(s)
s.jumpCutArmed, s.heavyFall = false, true
if landed and not s.sliding and (slideHeld or now - s.slidePressedAt <= Slide.BufferTime) then
	s.slidePressedAt = -math.huge
	trySlide(s, now)
end
```

**Smooth, clamped slide drive.** In `trySlide` add `local g = groundRay(s); s.slideN = if g then g.Normal else UP`. In `updateSlide` replace `:275` and `:304–307`:

```lua
-- :275
s.slideN = s.slideN:Lerp(if ground then ground.Normal else UP, 1 - math.exp(-Slide.NormalSmooth * dt)).Unit
local n = s.slideN

-- :304–307
local v2, hit = clampVelocity(s, along * s.slideSpeed, dt)
if hit and v2:Dot(along) < s.slideSpeed * Slide.BlockFrac then
	endSlide(s, now, "blocked") -- stopped BEFORE the impact, not one frame after it
	root.AssemblyLinearVelocity = Vector3.new(v2.X, v.Y, v2.Z)
	return
end
hum.WalkSpeed = s.slideSpeed
hum:Move(s.slideDir, false)
-- flat ground: leave Y to the Humanoid's hip spring (v4 zeroed it every frame, J7)
root.AssemblyLinearVelocity = Vector3.new(v2.X, if math.abs(along.Y) < 0.03 then v.Y else v2.Y, v2.Z)
```

Keep the existing post-physics check at `:281` as a safety net.

### 2.3 Mantle becomes a vault state (no teleport)

`tryMantle` only *decides*. A new `updateMantle` moves the body with velocity, with collision on the whole time. If a check was wrong the worst outcome is a stall and a clean abort, never a clip.

```lua
type Mantle = { inDir: Vector3, dir: Vector3, lip: Vector3, standY: number, speed: number, at: number, lastY: number, stall: number }
-- State: add  mantle: Mantle?
```

**`tryMantle`** (replace `:530–582`):

```lua
local function tryMantle(s: State, now: number): boolean
	if s.grapple or s.mantle or now - lastMantle < M.Cooldown or now - s.lastWallKick < M.KickLock then
		return false
	end
	local root, hum = s.root, s.hum
	local vel = root.AssemblyLinearVelocity
	if not s.grounded and vel.Y > M.MaxUpSpeed then
		return false -- still rising: you will clear it yourself. THIS is the gate that stops wall-kick clip-ups (C1)
	end
	local wish = flat(hum.MoveDirection)
	if wish.Magnitude < 0.3 then
		return false
	end
	local dir = wish.Unit
	local wall = workspace:Raycast(root.Position, dir * M.Reach, rayParams)
	if not wall or math.abs(wall.Normal.Y) > 0.35 or CollectionService:HasTag(wall.Instance, "NoMantle") or isCharacterPart(wall.Instance) then
		return false
	end
	local wn = flat(wall.Normal)
	if wn.Magnitude < 0.05 or dir:Dot(-wn.Unit) < M.MinFacing then
		return false -- skimming along a wall is not a mantle request (C4)
	end
	local inDir = -wn.Unit
	local feetY = root.Position.Y - (hum.HipHeight + root.Size.Y / 2)
	local probe = Vector3.new(wall.Position.X, feetY + M.MaxRise + 2, wall.Position.Z) + inDir * M.Inset
	local top = workspace:Raycast(probe, Vector3.new(0, -(M.MaxRise + 2), 0), rayParams)
	if not top or top.Normal.Y < 0.7 then
		return false
	end
	local rise = top.Position.Y - feetY
	if rise < (if s.grounded then M.MinRiseGround else M.MinRiseAir) or rise > M.MaxRise then
		return false
	end
	-- the whole body must fit where it will stand. An overlap query also sees solids the probe started inside (C2, C3)
	local fit = CFrame.new(top.Position.X, top.Position.Y + 2.7, top.Position.Z) -- box spans top +0.2 … top +5.2
	if #workspace:GetPartBoundsInBox(fit, Vector3.new(1.8, 5, 1.8), overlapParams) > 0 then
		return false
	end
	local standY = top.Position.Y + hum.HipHeight + root.Size.Y / 2 + M.Clear
	local up = standY - root.Position.Y
	if up > 0 and workspace:Blockcast(bodyCFrame(root), BODY_SIZE, Vector3.new(0, up, 0), rayParams) then
		return false -- something overhead on the way up
	end
	lastMantle = now
	endSlide(s, now, "mantle")
	if hum:GetState() ~= HState.Freefall then
		hum:ChangeState(HState.Freefall)
	end
	takeOff(s, now, Vector3.zero, true)
	s.kickGainLeft, s.longJump = 0, nil
	s.heavyFall, s.jumpCutArmed = false, false
	s.mantle = {
		inDir = inDir, dir = dir, lip = wall.Position, standY = standY,
		speed = math.max(flat(vel).Magnitude, Sprint.MaxSpeed), at = now, lastY = root.Position.Y, stall = 0,
	}
	Juice.onMantle()
	Juice.addMove("mantle")
	return true
end
```

**`updateMantle`** (new, after `tryMantle`):

```lua
local function updateMantle(s: State, m: Mantle, dt: number, now: number)
	local root, hum = s.root, s.hum
	local need = m.standY - root.Position.Y
	if now - m.at > M.MaxTime or m.stall >= 4 then -- blocked by something the checks missed: let go, do not teleport
		s.mantle = nil
		s.airVel = Vector3.zero
		return
	end
	local v: Vector3
	if need > 0.1 then -- RISE: straight up the face, creeping toward the lip
		if hum:GetState() ~= HState.Freefall then
			hum:ChangeState(HState.Freefall) -- keep the ground controller from holding us down
		end
		v = m.inDir * M.Crawl + UP * math.clamp(need * M.RiseGain, M.RiseMin, M.RiseMax)
		m.stall = if root.Position.Y - m.lastY < M.RiseMin * dt * 0.25 then m.stall + 1 else 0
		m.lastY = root.Position.Y
	else -- OVER: level, at full exit speed, in the direction you were pushing
		v = m.dir * m.speed
		if (root.Position - m.lip):Dot(m.inDir) >= M.OverDist then
			s.mantle = nil
			s.airVel, s.carry, s.lastAirVY = v, m.speed, 0 -- lands next frame at full speed, no landing dip
		end
	end
	hum:Move(Vector3.zero, false)
	root.AssemblyLinearVelocity = (clampVelocity(s, v, dt))
end
```

Timing: a 4.5-stud step rises at ~30 studs/s (0.17 s) and crosses 1 stud at ≥ 30 (0.03 s), about 0.2 s total. Burg measures 0.2–0.4 s.

**Wiring.** In `step`, after the bar branch (`:861–865`):

```lua
local m = s.mantle
if m then
	updateMantle(s, m, dt, now)
	return
end
```

Set `s.mantle = nil` in `resetMomentum`, `startGrapple`, the `BounceFired` handler and `cleanup`. In `onJumpPressed`, before the state check at `:667`: `if s.mantle then s.jumpPressedAt = now return end` (a jump pressed mid-vault fires on landing).

**What the owner gets:** a wall kick near the top of a wall never triggers a mantle (`KickLock` + `MaxUpSpeed`). You rise past the lip on the kick and steer onto it. If the kick falls short, the vault engages as you slow below 10 studs/s upward and carries you over smoothly.

### 2.4 Air step

State additions: `kickGain: Vector3` (init zero), `kickGainLeft: number` (0), `kickPressedAt: number` (`-math.huge`), `impactSpeed: number` (0), `impactAt: number` (`-math.huge`), `stuck: number` (0). Clear all of them in `resetMomentum`.

1. **Kick buffer.** First lines of `airStep`, before `tryMantle`:

```lua
if now - s.kickPressedAt <= WJ.BufferTime and tryWallJump(s, now) then
	s.kickPressedAt, s.jumpPressedAt = -math.huge, -math.huge -- one press, one action: no second pop on the ledge (C12)
end
```

In `onJumpPressed` `:675–677`, when `tryWallJump` fails set both `s.jumpPressedAt = now` and `s.kickPressedAt = now`. In the buffered ground jump (`:789–791`) also clear `s.kickPressedAt`.

2. **Stuck safety net and kick ramp.** Replace `:724–731` (delete the single-ray projection) with:

```lua
-- physics stopped us two frames running but the stored velocity kept pushing: believe physics (C5)
if av.Magnitude > 12 and actual.Magnitude < av.Magnitude * 0.5 then
	s.stuck += 1
	if s.stuck >= 2 then
		av = actual
	end
else
	s.stuck = 0
end
-- the kick's added speed arrives over WJ.BlendTime, not in one tick (J1)
if s.kickGainLeft > 0 then
	local a = math.min(dt, s.kickGainLeft)
	av += s.kickGain * (a / WJ.BlendTime)
	s.kickGainLeft -= a
end
```

3. **Air control, turn, cap, drag** (`:733–753`): unchanged.

4. **Smooth jump cut.** Replace `:757–762`:

```lua
if s.jumpCutArmed and vy > 0 then
	if not (hum.Jump or now - s.lastJumpRequest < Jump.PressGap) then
		vy -= workspace.Gravity * (Jump.CutGravityMult - 1) * dt
	end
```

(keep the `elseif vy <= 0` branch).

5. **Clamp last, then write.** Replace `:772–777`:

```lua
local pre = av.Magnitude
local v2, hit = clampVelocity(s, Vector3.new(av.X, vy, av.Z), dt) -- after air control, so input can never re-inject into a wall (C6)
av = flat(v2)
if hit and math.abs(hit.Normal.Y) < 0.7 and pre - av.Magnitude > 8 then
	s.impactSpeed, s.impactAt = pre, now -- remembered for a slam-kick (§2.5)
end
s.airVel = av
s.lastAirVY = v2.Y
hum.WalkSpeed = math.max(av.Magnitude, 1)
hum:Move(if av.Magnitude > 0.1 then av.Unit else Vector3.zero, false) -- now tangent to any wall, so the Humanoid stops pushing into it (C7)
root.AssemblyLinearVelocity = v2
```

Also: in the `groundStep` landing block set `s.kickGainLeft = 0`; clamp the long-jump write at `:896` and the `launchBar` write at `:633` with `clampVelocity(s, …, 1/60)`.

### 2.5 Wall kick v5

Rules that do not change: instant kick, no stick, no chain cap, never the same wall face twice in a row unless `StickyWall` or GeckoGrip (`canKickWall`, `:160–169`), cooldown 0.25 s, coyote 0.12 s, `KickOut 13`, `KickUp 56`.

Replace `:498–518` in `tryWallJump`:

```lua
local vel = s.root.AssemblyLinearVelocity
local h = flat(vel)
local entry = h.Magnitude
if now - s.impactAt <= WJ.ImpactMemory then
	entry = math.max(entry, s.impactSpeed) -- you hit this wall a moment ago: count the speed you arrived with
end
-- tDir: unchanged from v4 (:499–506): input, else look, projected onto the wall plane; else existing slide along it; else zero
local tan = Vector3.zero
s.kickGainLeft = 0
if tDir.Magnitude > 0.05 then
	tDir = tDir.Unit
	local tanIn = math.max(0, h:Dot(tDir))
	local base = math.min(tanIn + WJ.Redirect * math.max(0, entry - tanIn), Momentum.MaxSpeed)
	local gain = WJ.GainSlow + (WJ.GainFast - WJ.GainSlow) * math.clamp((base - WJ.GainFrom) / (WJ.GainTo - WJ.GainFrom), 0, 1)
	local target = if base >= WJ.BoostCap then base else math.min(WJ.BoostCap, base + gain)
	tan = tDir * base -- instant: your own speed, turned along the wall
	s.kickGain, s.kickGainLeft = tDir * (target - base), WJ.BlendTime -- ramped: the boost
end
local out = capFlat(tan + normal * WJ.KickOut, Momentum.MaxSpeed)
local up = math.max(vel.Y, WJ.KickUp * math.sqrt(s.jumpMult)) -- a kick never slows a faster rise (J2)
local v2 = clampVelocity(s, Vector3.new(out.X, up, out.Z), 1 / 60)
s.root.AssemblyLinearVelocity = v2
s.airVel = flat(v2)
s.impactAt = -math.huge
```

In words:

```
base   = tanIn + 0.55 · (entry − tanIn)            speed you bring, with 55 % of the off-wall part turned along the wall
gain   = 12 at base ≤ 30, linear down to 6 at base ≥ 42
target = base + gain, boost stops at 50, faster entries are kept
t = 0:        along-wall = base,  out = 13,  up = max(vy, 56)
t = 0→0.08 s: along-wall ramps base → target
```

**What each technique gives (30 = 1.00×):**

| Technique | Entry | v4 result | v5 result |
|---|---|---|---|
| Lazy jump at a wall from near standstill | 10, mostly into the wall | 44 | ≈ 21 (0.7×) |
| Corner climb, pressed in the corner | 0–6 | 44 into the other wall, then a dead stop | 12–18 drift into the other wall |
| Run along a wall, kick | 30 along | 44 | 42 (1.40×) — Burg 1.40–1.50× |
| Kick with overspeed | 37 along | 44 | 46 (1.52×) — Burg 12.24→14.33 = 1.46× |
| Wall-skim at high speed | 41 along | 47 | 47.5 (1.58×) — Burg 13.46→15.43 = 1.57× |
| Above the cap | ≥ 50 along | kept | kept, no boost |
| Slam-kick: slide-jump into a wall at 45°, kick within 0.15 s | 50, 35 along | 44 | 43→50 |
| Slam-kick head-on | 50, 0 along | 44 | 27.5→39.5 in the direction you hold |

That is the skill ceiling: a skim keeps and grows speed, a timed slam converts speed you would otherwise lose, a corner climb is a rhythm. A lazy kick is no longer a free 1.47×.

**Corner rhythm.** Unchanged vertical: `56` up, legal every 0.25 s, about 7–8 studs per kick. After kicking wall A you move 13 away from A and drift 12–18 into wall B, where the clamp parks you 0.1 off the surface. Holding into the corner pulls you back toward A (peak excursion ≈ 1.5 studs, inside `CheckDistance 3`). The kick buffer fires the B kick on the first legal frame. FlowLab's routes survive: the canyon depends on `KickOut 13` and `KickUp 56` (unchanged) and a 30 run-up now gives 42 → 48 → 50 along the canyon instead of 44 → 50 → 50.

### 2.6 Monkey bar

`tryGrabBar` (`:595–623`). Keep the grab detection (trigger box + `GrabRadius`) so FlowLab's bar timing holds. Change the hang point and add line of sight. After a `best` is found:

```lua
local lp = best.CFrame:PointToObjectSpace(head)
local hx = best.Size.X / 2 - 0.6
local axisPt = best.CFrame:PointToWorldSpace(Vector3.new(math.clamp(lp.X, -hx, hx), 0, 0)) -- on the visible bar, not the trigger box (C11)
if workspace:Raycast(head, axisPt - head, rayParams) then
	return false -- something solid between you and the bar: no grab through floors or roofs (C10)
end
-- :617
s.bar = { part = best, hang = axisPt - Vector3.new(0, MB.HangDrop, 0), dir = dir, speed = v.Magnitude, at = now }
```

`updateBar(s, b, dt, now)` (pass `dt` from `:863`), replace `:654`:

```lua
local pullV = (target - s.root.Position) * MB.PullGain
local cap = math.max(b.speed, MB.PullMaxSpeed)
if pullV.Magnitude > cap then
	pullV = pullV.Unit * cap
end
s.root.AssemblyLinearVelocity = (clampVelocity(s, pullV, dt)) -- capped and swept: cannot pass through a beam or roof
```

With gain 14 the root is within 4 % of the hang point by the 0.24 s auto-fling. `HangDrop 3.5` matches FlowLab's own note (`:191`, "root ≈ bar − 3.5").

### 2.7 Camera and viewmodel (`Juice.luau`)

**Roll** (J3). Add `local rollTarget = 0`. `:156` assigns `rollTarget` instead of `roll`. In the render step replace `:475`:

```lua
rollTarget *= math.exp(-Cam.WallRollDecay * dt)
roll += (rollTarget - roll) * (1 - math.exp(-Cam.RollFollow * dt))
```

Zero both in `onReset`.

**Landing dip** (J4). Add `local dipTarget = 0`. `:262` assigns `dipTarget`. Replace `:377`:

```lua
dipTarget *= math.exp(-Cam.DipRecover * dt)
dip += (dipTarget - dip) * (1 - math.exp(-Cam.DipFollow * dt))
```

**Smoothed eye follow** (J6). Add `local eyeY = 0`. Replace `:378`:

```lua
local y = r.Position.Y
if math.abs(y - eyeY) > Cam.EyeSnap then
	eyeY = y -- teleport or respawn
end
eyeY += (y - eyeY) * (1 - math.exp(-(if grounded then Cam.EyeFollowGround else Cam.EyeFollowAir) * dt))
local lag = math.clamp(eyeY - y, -Cam.EyeLagDown, Cam.EyeLagUp)
eyeY = y + lag
h.CameraOffset = Vector3.new(0, crouchOffset + dip + lag, 0)
```

The eye trails the head by at most 0.6 studs rising and 0.4 falling, so step-ups, seams, hip bounce, kick onsets and landings ease in over 25–55 ms. Juice stays the only writer of `CameraOffset`. Set `eyeY = r.Position.Y` in `Juice.bind`. To switch it off, set both follow rates to 1000.

**Hands.** Rounder mitt, closer to the centre of the screen, drawn small and near.

- `:429`: `local MITT = Vector3.new(0.44, 0.38, 0.52)` (was 0.3 × 0.3 × 0.62; aspect 2.07 → 1.37). The part size is set every frame as `MITT * vmScale`.
- `:436`: trail attachments at `±0.26` scaled the same way (set once at `ViewmodelScale`).
- Offsets, replacing `:535–539` (everything in old units; the scale is applied after):

```lua
local off = Vector3.new(
	side * (0.70 + 0.16 * flare + 0.12 * kick + 0.22 * bp - 0.34 * lift + 0.10 * lp) - right * (0.45 * gp + 0.30 * sp),
	-0.72 - 0.14 * flare + bob + 0.30 * kick + 0.40 * mantlePulse - 0.25 * bp + 1.5 * lift - 0.30 * lp + right * (0.22 * gp + 0.26 * sp),
	-1.40 - 0.30 * kick - 0.30 * mantlePulse + 0.40 * lift - right * (0.30 * gp + 0.70 * sp)
) * vmScale
```

- `:547`: `reach` is also multiplied by `vmScale`. Rotations (`:540–544`) do not change, so the wall-kick hand animation the owner likes is kept.
- `vmScale`, computed once per frame before the hand loop:

```lua
local nearMin = (math.abs(camera.NearPlaneZ) + 0.12) / 1.4 -- never behind the near clip plane
local vm = math.max(Cam.ViewmodelScale, nearMin)
local wallHit = workspace:Raycast(cf.Position, cf.LookVector * 1.2, vmParams)
if wallHit then
	vm = math.max(math.min(vm, wallHit.Distance / 2.2), nearMin) -- nose against a wall: pull the hands in further
end
vmScale += (vm - vmScale) * (1 - math.exp(-30 * dt))
```

`vmParams` is a module-level `RaycastParams` (Exclude, `RespectCanCollide = true`); set its filter to `{ r.Parent }` in `Juice.bind`.

Why this cannot clip: an object at 0.4 size and 0.4 distance covers the same pixels, but sits 0.56–0.84 studs from the camera instead of 1.4–2.1. Side walls are ≥ 1 stud from the camera; hands reach 0.34 sideways. Facing a wall, the ray shrinks them further. Off-axis angle falls from 39–47° to 36–41°, and with the rounder shape worst-case on-screen elongation drops from about 3:1 to 1.8:1.

### 2.8 Map rules that back the code up (`Kit.luau`, `FlowLab.luau`)

| Change | Where | Why |
|---|---|---|
| Grass overhang 0.6 → 0.15, trim 0.4 → 0.18 | FlowLab `:42–43` (sizes `w + 0.3`, `w + 0.36`) | What you see is what you hit (C13). Trim becomes the neon edge line of §3.3. |
| Bridge deck 1.2 → 2.0 thick, top unchanged | Kit `:129–130` (`CFrame.new(0, -1.0, 0)`, `Size.Y = 2`) | No free-standing collidable part thinner than 2 studs (C9). |
| Keystones up 0.4 | FlowLab `:153` (`y 12 → 12.4`) | Nothing visible inside the arch opening. |
| Checkpoint plates become props, flush | Kit `:384–385` (`Kit.prop`, size `8 × 0.3 × 8`, top 0.05 above ground) | Nothing in `src/` reads them; today they are a solid 0.2 lip (J7). |
| `Workspace.PhysicsSteppingMethod = Fixed` | Studio, Edit mode | 240 Hz for the character at all times. Cheap insurance for thin parts at 150 studs/s falls. |

Standing rule for all future builders: a prop may not stick out more than 0.25 studs past the collision surface of anything the player can touch.

Logged, **not** in this pass: invisible square pad hitboxes vs round caps (Kit `:248`), the pass-through chute mushroom (FlowLab `:113`), walk-through bridge rails and mushroom stems. They are unreported and each needs route re-timing.

### 2.9 Acceptance tests

Run with the existing client probe (speed readout + `SlideEnd` attribute) and by hand.

1. Slide on flat at 45+, release C: speed reads 30 within one frame, `SlideEnd` says `released`. Travel after release < 1 stud of extra glide.
2. Slide down the ice chute, never release: 65+ at the lip as before.
3. Tap C, press Space 0.1 s later: long jump at ≥ 46 horizontal.
4. Hold C through a slide-jump: slides again on landing. Release mid-air: lands running.
5. FlowLab corner 2a (`:196–197`): jump, kick A near the 18 top while holding W. The root's Y trace has **no step larger than 1.2 studs between frames** (56 studs/s at 60 Hz is 0.93). Same on 2b and the chimney.
6. Run into a 4.5 step: vault takes 0.15–0.3 s, exit speed ≥ entry speed, Y trace continuous.
7. Hold W into every wall in Flow Lab while airborne at 60+ (after the catapult): horizontal speed drops to the tangential part, the root never comes closer than 0.45 to the face along its depth axis, no upward pop.
8. Slide at 70 into the ridge backstop: `SlideEnd` says `blocked` with no penetration frame.
9. Ten-kick corner climb with Jump mashed at 8 Hz: one kick every 0.25–0.27 s, speed readout stays under 20 between kicks.
10. Run along the canyon east wall at 30, kick: 42 ± 1 within 0.1 s. Canyon route (`:129–133`) still reaches the ridge.
11. Monkey-bar row: every grab, camera sits 1.9–2.1 below the bar; grabbing from directly above still ends below it.
12. Stand nose-to-wall and wall-kick: no part of either hand intersects the wall in a screenshot.
13. `grep "\.CFrame *=" Movement.client.luau` → only `instantReset`.

---

## 3. Graphics: "Neon-Toy Skylands"

Identity in one line: **glossy toy-block architecture floating in a candy sky, with every edge and every mechanic drawn in light.** It is original: Burg Tag is flat-shaded indoor play structures; this is outdoor sky islands, layer-coded glow lines and a different time of day per map.

This deliberately moves `docs/art-bible.md` §1 from a 70/20/10 soft/mid/loud split to about 60/20/20. The art bible was written against "too vibrant, hard to see"; the owner now asks for more glow. The readability rules stay: jumpable tops are 12–20 % lighter than their walls, and the five fixed accent colours (art bible §1) and the mechanic colours (Kit `:11–12`) do not change. Extra glow goes on *edges and paths*, never on large faces.

### 3.1 The banana (feedback #5)

Do these in order and stop at the first that works.

1. **Import the mesh that already exists.** `assets/export/GoldenBanana.glb` (1,308 triangles, body + stem, origin at centre, 1.41 × 2.57 × 0.87). Use the `rbx-import-asset` skill, put it at `ReplicatedStorage.Assets.GoldenBanana`. Body: colour `#FFC83D`, SmoothPlastic, Reflectance 0.12. Stem: `#8A5A1E`. Not Neon: Neon is what turned it into a featureless yellow blob.
2. If the import fails: `generate_mesh` (see §3.5).
3. If that fails: `sculptBanana` in Kit, five overlapping cylinders on an arc. Radius `R = 1.5`, angles `θ = k·24°` for `k = −2…2`, centre `pos + (R·(0.85 − cos θ), R·sin θ, 0)`, rotation `CFrame.Angles(0, 0, math.rad(90) − θ)`, length 0.75, diameters `{0.5, 0.78, 0.9, 0.78, 0.5}`, plus a 0.3 brown stem cylinder past the top segment and a 0.25 dark tip past the bottom one. Returns a Model.

**`Kit.banana`** (replace `:329–359`; keep the hitbox at `:327–328` and the tag at `:360`):

```lua
local pose = CFrame.new(pos) * CFrame.Angles(0, i * 0.7, math.rad(18))
local model = visual("GoldenBanana", pose, 1.25, hit) or sculptBanana(pose, hit) -- 3.2 studs tall
local hl = Instance.new("Highlight") -- crisp rim; WorldFX switches on only the nearest dozen
hl.Name, hl.Enabled = "Outline", false
hl.FillTransparency, hl.OutlineTransparency = 1, 0.1
hl.OutlineColor = Color3.fromHex("FFF3B0")
hl.DepthMode = Enum.HighlightDepthMode.Occluded
hl.Parent = model
local light = Instance.new("PointLight")
light.Color, light.Range, light.Brightness = C.gold, 8, 0.9
light.Parent = hit
-- sparkle motes: keep the existing emitter block (:352–359) with Rate 4, Size 0.22 → 0, Speed 0.6–1.4,
-- and Texture "rbxasset://textures/particles/sparkles_main.dds"
```

Delete the `Beam` part (`:338–339`) and the `Icon` billboard (`:340–351`). No beam, no emoji.

**Other files this touches:**

- `Hub.luau:138–174` is a second copy of the old banana. Replace its body with a call to `Kit.banana` (load Kit the way FlowLab does at `:23`).
- `WorldFX:183–209` spins every child part around *its own* centre with a per-part phase. A two-piece banana would come apart. Spin about the hitbox instead:

```lua
-- addSpinner: one entry per child part
table.insert(spinners, { part = d, rel = hit.CFrame:ToObjectSpace(d.CFrame), phase = (tonumber(hit.Name:match("%d+")) or 0) * 0.7, hit = hit })
-- render
s.part.CFrame = CFrame.new(hit.Position + off + Vector3.new(0, math.sin(t * 2 + s.phase) * 0.5, 0)) * CFrame.Angles(0, t * 1.6 + s.phase, 0) * s.rel
```

  Drop the `d.Name ~= "Beam"` filter (`:186`).
- **Highlight budget.** Roblox draws at most 31 Highlights at once and the game already uses some (hands, IT, void). In WorldFX, four times a second: enable `Outline` on the 12 nearest bananas within 200 studs whose hitbox has `LocalTransparencyModifier < 1`, disable the rest.
- `HUD:496`: add `or d:IsA("Highlight")` so a collected banana's outline goes off in the same frame.
- Existing built maps keep the old bananas until rebuilt. Re-run `FlowLab.luau`, `Course0.luau`, `Hub.luau`.

Far-away readability now comes from the outline, the light and the sparkle within line of sight. That matches Burg (outlined collectibles, no pillars).

### 3.2 Lighting

Set once in Studio, Edit mode, and save the place (these are not written by the WorldFX presets):

- `Lighting.Technology = Future`. If the Properties panel shows the newer unified setting instead, choose `LightingStyle = Realistic`. I could not check which one this Studio build exposes.
- `Lighting.GlobalShadows = true`.

`WorldFX:18–38` — retune the shared preset and give Flow Lab and Practice Park their own. Starting values; tune by screenshot against the acceptance lines below.

```lua
local SKY: Preset = { -- Hub + Course_1: "Sunny Skylands", bright candy noon
	Lighting = { ClockTime = 14.2, Brightness = 2.6, Ambient = Color3.fromRGB(120, 140, 180), OutdoorAmbient = Color3.fromRGB(150, 175, 215),
		ColorShift_Top = Color3.fromRGB(255, 240, 214), ColorShift_Bottom = Color3.fromRGB(130, 200, 255), EnvironmentDiffuseScale = 1,
		EnvironmentSpecularScale = 1, ShadowSoftness = 0.2 },
	Atmosphere = { Density = 0.2, Offset = 0.3, Color = Color3.fromRGB(170, 225, 255), Decay = Color3.fromRGB(255, 170, 225), Glare = 0.25, Haze = 1.0 },
	BloomEffect = { Intensity = 0.55, Size = 28, Threshold = 1.05 },
	ColorCorrectionEffect = { Brightness = 0.03, Contrast = 0.14, Saturation = 0.3, TintColor = Color3.fromRGB(255, 250, 244) },
	SunRaysEffect = { Intensity = 0.14, Spread = 0.6 },
	Clouds = { Cover = 0.5, Density = 0.3, Color = Color3.fromRGB(255, 255, 255) },
}
local NEON_DUSK: Preset = { -- Course_3 Flow Lab: blue-hour arcade, the glow map
	Lighting = { ClockTime = 18.35, Brightness = 1.6, Ambient = Color3.fromRGB(96, 84, 150), OutdoorAmbient = Color3.fromRGB(120, 104, 176),
		ColorShift_Top = Color3.fromRGB(255, 150, 210), ColorShift_Bottom = Color3.fromRGB(70, 110, 220), EnvironmentDiffuseScale = 0.8,
		EnvironmentSpecularScale = 1, ShadowSoftness = 0.35 },
	Atmosphere = { Density = 0.28, Offset = 0.1, Color = Color3.fromRGB(150, 120, 230), Decay = Color3.fromRGB(255, 110, 180), Glare = 0.3, Haze = 1.6 },
	BloomEffect = { Intensity = 0.85, Size = 36, Threshold = 0.9 },
	ColorCorrectionEffect = { Brightness = 0.02, Contrast = 0.16, Saturation = 0.28, TintColor = Color3.fromRGB(246, 238, 255) },
	SunRaysEffect = { Intensity = 0.18, Spread = 0.7 },
	Clouds = { Cover = 0.4, Density = 0.35, Color = Color3.fromRGB(255, 170, 215) },
}
local SUNRISE: Preset = { -- Course_0 Practice Park: peach-and-mint morning, the gentle map
	Lighting = { ClockTime = 6.6, Brightness = 2.2, Ambient = Color3.fromRGB(150, 130, 140), OutdoorAmbient = Color3.fromRGB(175, 165, 185),
		ColorShift_Top = Color3.fromRGB(255, 205, 170), ColorShift_Bottom = Color3.fromRGB(150, 225, 205), EnvironmentDiffuseScale = 1,
		EnvironmentSpecularScale = 0.9, ShadowSoftness = 0.3 },
	Atmosphere = { Density = 0.24, Offset = 0.2, Color = Color3.fromRGB(255, 215, 190), Decay = Color3.fromRGB(150, 235, 215), Glare = 0.35, Haze = 1.3 },
	BloomEffect = { Intensity = 0.6, Size = 30, Threshold = 1.0 },
	ColorCorrectionEffect = { Brightness = 0.03, Contrast = 0.12, Saturation = 0.26, TintColor = Color3.fromRGB(255, 246, 236) },
	SunRaysEffect = { Intensity = 0.22, Spread = 0.75 },
	Clouds = { Cover = 0.55, Density = 0.3, Color = Color3.fromRGB(255, 220, 200) },
}
local ZONE: { [string]: Preset } = { Course_0 = SUNRISE, Course_2 = TWILIGHT, Course_3 = NEON_DUSK }
```

Screenshot acceptance: Neon parts bloom, cream walls do not; every walkable top is visibly lighter than the wall under it; a banana 150 studs away is findable in two seconds.

| Map | Preset | Sky / fog | Body palette | Edge-line colour | Landmark |
|---|---|---|---|---|---|
| Hub | SKY | blue to pink horizon | lavender rock, green tops (as built) | gold | Banana Crown beacon (exists, BuildMaps `:432`) |
| Course_0 Practice Park | SUNRISE | peach to mint | cream, peach wood | mint | one orb per station |
| Course_1 | SKY | as Hub | as built | cyan | — |
| Course_2 | TWILIGHT (unchanged) | dusk forest | as built | lantern amber | — |
| Course_3 Flow Lab | NEON_DUSK | violet to magenta | indigo, violet, plum by layer | cyan / magenta / gold by layer | spire beacon |

### 3.3 Kit and Flow Lab upgrades

All new visuals are `Kit.prop` (no collide, no query) and obey the 0.25-stud rule in §2.8.

**New Kit helpers**

```lua
-- Glowing line: ledge edges, pad rims, start rings.
function Kit.glow(cf: CFrame, size: Vector3, color: Color3, parent: Instance): BasePart
	return prop({ Name = "Glow", Size = size, CFrame = cf, Color = color, Material = NEON, CastShadow = false }, parent)
end

-- `count` floor chevrons from `from`, pointing along flat `dir`, 3 studs apart, 0.06 above the surface. 2 props each.
function Kit.chevrons(from: Vector3, dir: Vector3, count: number, color: Color3, parent: Instance)
	local f = Vector3.new(dir.X, 0, dir.Z).Unit
	for k = 0, count - 1 do
		local base = CFrame.lookAt(from + f * (k * 3) + Vector3.new(0, 0.06, 0), from + f * (k * 3 + 1))
		for _, side in { -1, 1 } do
			Kit.glow(base * CFrame.new(side * 0.85, 0, 0) * CFrame.Angles(0, side * math.rad(35), 0), Vector3.new(0.5, 0.12, 2.4), color, parent)
		end
	end
end

-- Landmark orb: neon core in a glass shell with a long-range light. 2 parts.
function Kit.orb(pos: Vector3, color: Color3, parent: Instance, size: number?): BasePart
	local d = size or 5
	local core = prop({ Name = "Orb", Shape = Enum.PartType.Ball, Size = Vector3.one * d * 0.7, CFrame = CFrame.new(pos), Color = color, Material = NEON }, parent)
	prop({ Name = "Shell", Shape = Enum.PartType.Ball, Size = Vector3.one * d, CFrame = CFrame.new(pos), Color = color,
		Material = Enum.Material.Glass, Transparency = 0.65, Reflectance = 0.2 }, core)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = color, 40, 2
	light.Parent = core
	return core
end
```

**Changes to existing Kit pieces**

| Piece | Change |
|---|---|
| `wjWall` (`:176–184`) | Body gets `Variant = "PeelKickChevron"` (§3.5). The two amber Neon stripes stay as the glow. |
| `stickyWall` | unchanged (already the loudest wall). |
| `start` (`:391–394`) | Add a gold `Kit.glow` ring: 4 strips, 12.6 long × 0.2 × 0.3, around the disc. |
| `iceRamp` (`:157–167`) | Rails become `Material = NEON`, colour `C.cyan`. |
| `mushroom`, `trampoline` | Unchanged shapes. Each gets `Kit.chevrons` leading to it where a route approaches on a deck. |
| `checkpoint` | Per §2.8, plus `Material = NEON`, colour `C.cyan`, Transparency 0.4. |
| `cloudSea` (`:397–408`) | Take a `color` argument so each map tints its clouds (Flow Lab: `#FFB4DC`). |

**Flow Lab (`FlowLab.luau`)**

- Layer palette, replacing `C.cobalt` / `SAND` / `C.brick` at `:88–97`. Bodies are dark so the cream kick walls and mechanic colours jump out; tops are light so they read as floor.

| Layer | Body | Top skin | Edge line |
|---|---|---|---|
| L0 (Y 0) | `#28306E` indigo | `#B8F5D8` mint | `C.cyan` `#3FE0FF` |
| L1 (Y 18 / 22.5) | `#5A3FB0` violet | `#B8F5D8` | `C.pink` `#FF5FB8` |
| L2 (Y 36) | `#9C3F8E` plum | `#B8F5D8` | `C.gold` `#FFD23F` |
| Central block, spire | block `#3A2A78`, spire `#B2F3FF` | `#E9E4FF` | white |

  The edge colour tells you which floor you are on from anywhere on the map.
- `deck()` (`:46–50`): add `edge: Color3` and pass it to `skin`. Body gets `Variant = "PeelToyGloss"`.
- `skin()` (`:40–44`): grass prop `w + 0.3`, colour = top skin; the trim becomes `Kit.glow`, size `(w + 0.36, 0.22, d + 0.36)`, centred at `top − 1.0`, colour = edge line. One part, a glowing line round the whole deck. No extra parts versus today.
- `step()` blocks (`:52–55`): keep cream, add a white `Kit.glow` cap line the same way (+1 part each, 9 steps).
- Chevrons (3 each, 6 parts): to the two courtyard roof trampolines (`:160–161`), the ridge trampoline (`:163`), the two spire trampolines (`:170–171`), the canyon recovery mushroom (`:137`), the tower mushroom (`:224`), and along the Summit toward the chute mouth. 8 runs, 48 parts.
- Landmarks: `Kit.orb` 6 studs, gold, floating 9 above the spire top (`L(0, 67, 0)`); 4-stud cyan orbs above the Summit and the SW Tower corners (2). If `ReplicatedStorage.Assets.PeelBeacon` exists (§3.5), place it instead of the spire orb.
- `Kit.cloudSea(…, Color3.fromHex("FFB4DC"))`.
- Budget: today 337 worst case. Adds: steps 9, chevrons 48, orbs 6, start ring 4, sculpted bananas only in the fallback case. About 405. Change the assert at `:267` to `< 520`.
- Bump `Config.MapVersion` for every map by 1: movement changed, old times no longer compare. Retune `Medals` and `MinRunMs` after real v5 runs.

### 3.4 What to build in Kit vs generate

Build in Kit (primitives, no generation): glow lines, chevrons, orbs, start ring, mitt hands, all trim, the sculpted-banana fallback.

### 3.5 Bespoke assets (four)

| # | Asset | How | Exact call | Used on |
|---|---|---|---|---|
| 1 | `GoldenBanana` | **Import existing** `assets/export/GoldenBanana.glb`. Fallback `generate_mesh`. | `textPrompt`: "A single stylized cartoon banana, plump smoothly curved crescent, glossy golden-yellow peel, short brown stem on top, small dark tip at the bottom, clean toy-like shape, no face, no text, no base". `size` `{x=1.5, y=2.8, z=1.0}`, `maxTriangles` 1500, `segmentation` "none". | Every banana. |
| 2 | `PeelToyGloss` | `generate_material` | `materialId` "PeelToyGloss", `baseMaterial` "SmoothPlastic", `materialPattern` "Regular", `materialDescription`: "Glossy injection-moulded toy plastic, perfectly smooth with a faint fine sparkle flake under a soft clearcoat sheen, no seams, no scratches, neutral white so the part colour tints it". | Deck, pillar and spire bodies. |
| 3 | `PeelKickChevron` | `generate_material` | `materialId` "PeelKickChevron", `baseMaterial` "SmoothPlastic", `materialPattern` "Regular", `materialDescription`: "Clean matte cream wall panel with bold evenly spaced rows of upward-pointing chevron arrows in warm amber, flat graphic arcade style, crisp edges, no text". | `wjWall` bodies. If the chevrons render sideways on vertical faces, drop it and keep the stripes. |
| 4 | `PeelBeacon` | `generate_mesh`. Fallback: import existing `assets/export/CrystalCluster.glb` at 3× scale. | `textPrompt`: "A tall faceted crystal obelisk landmark, three fused angular gem shards rising from a small rounded rock base, clean low-poly toy style, smooth bright surfaces, no text". `size` `{x=8, y=18, z=8}`, `maxTriangles` 2500, `segmentation` "explicit", `partNames` "crystals, base". Then crystals → Neon in the map's edge colour, base → `C.slate`. | One hero landmark per map. |

`Kit.part` already applies a variant only when it exists in `MaterialService` (`:39–41`), so builders run before the materials are generated.

---

## 4. Implementation order

1. `Config.luau` deltas (§2.0).
2. `Movement.client.luau`: helpers (§2.1) → state fields → slide (§2.2) → mantle (§2.3) → air step (§2.4) → wall kick (§2.5) → monkey bar (§2.6). No server changes: `RunGuard` only sees lower speeds.
3. `Juice.luau` (§2.7).
4. Sync, run acceptance tests 1–13 (§2.9). Fix before touching visuals.
5. Assets (§3.5), then `Kit.luau`, `FlowLab.luau`, `Hub.luau`, `WorldFX`, `HUD:496`.
6. Rebuild maps, set Studio lighting and physics stepping, bump `MapVersion`, screenshot check.

---

## 5. Unverified — probe these first

These were reasoned from the code and from how Roblox normally behaves. None was run.

1. **Vault lift-off from the ground.** The spec forces `Freefall` and re-writes ≥ 20 studs/s upward every frame. If the Humanoid's ground controller still holds the root down for the first frames (test 6 shows a slow start), switch the start of a *grounded* vault to `hum:ChangeState(HState.Jumping)` and add a flag that makes the `StateChanged` handler (`:1019–1029`) skip its body for that one transition.
2. **`Blockcast` normals on edges.** The clamp assumes a hit on a wall's top edge returns either the wall's face normal or something with `|Y| < 0.7`, which it then flattens. If an edge returns `Y ≥ 0.7` it is treated as floor and ignored, and physics handles that contact as today.
3. **`Lighting.Technology` vs unified lighting**, and whether `PhysicsSteppingMethod` is exposed in this Studio build. Both are set by hand in Edit mode.
4. **Bloom thresholds and the dusk palette** are starting values written without seeing a frame.

Also not checked: `get_best_practices` lists a newer Character Controller Library as the replacement for Humanoid speed tweaks. v5 deliberately stays on the Humanoid so this is a one-pass fix, not a rewrite. Worth reading before any v6.
