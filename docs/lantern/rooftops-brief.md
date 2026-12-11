# Lantern Rooftops: layout + builder brief for GPT sol (Gameplay Producer, 2026-12-11)

PEEL OUT is an original Roblox parkour game. It launches TONIGHT. Kite Run 2.0 is course 1. You design AND write the builder
code for course 2, **Lantern Rooftops**: Peelhaven's upper town at lantern hour, a rooftop district (stucco townhouses, tiled
roofs, chimneys, washing lines, lamp posts, a lantern bell tower, kite festival bunting). Original IP only; never copy another
game's maps, names or art.

## Your job (one pass, then stop)
1. Read: `src/ReplicatedStorage/Shared/Config.luau` (LIVE movement + Rides / Pinwheel / Glide / Grapple numbers: use these, not
   comments elsewhere), `src/tools/maps/LanternRooftops.luau` (the shell that loads your sections: ctx API, constructors, box
   asserts), `src/tools/maps/KiteRun.luau` + `src/tools/maps/kiterun/Section{C,D,E}.luau` (how a section module is written and
   how every ride is placed), measured ride behaviour in `docs/art-revamp2/kiterun-layout.md`, `docs/art-revamp2/kiterun2-build-notes.md`,
   `docs/art-revamp2/kiterun2-spec.md` (catch radii, exit speeds, release windows), section designs `docs/art-revamp2/sections/*.md`
   (the format and the level of maths wanted), `docs/research/parkour-mechanics.md` §B–C (tuning setpoints) and
   `docs/research/parkour-games.md` (principles).
2. Write the design `docs/lantern/rooftops-layout.md`: node table (box, top, what it is), ride table (exact points + numbers:
   entry speed, exit speed/velocity, where the exit lands), catchers for every release window and every miss, recovery from the
   street, two routes per section, sight lines, required-banana list, lap-time estimate per route.
3. Write the four builder modules `src/tools/maps/lanternrooftops/SectionA.luau` … `SectionD.luau`, each `return function(ctx)`
   like the Kite Run sections, using ONLY ctx (+ Roblox globals). UTF-8, LF, ASCII-only comments, Luau strict-compatible.
   Type-check: `cd tools-cache && rojo sourcemap peelout.project.json -o sourcemap.json && luau-lsp analyze --definitions=@roblox=globalTypes.d.luau --sourcemap=sourcemap.json ../src/tools/maps/lanternrooftops/*.luau`
   (the "Unknown require" / loadstring-nil warnings are known noise). Do NOT edit any other file. No Studio access: you cannot
   run it; the Producer builds and probes it once in Studio and sends fixes back if needed.
4. Final reply: a short summary, the per-section main/fast route times, and a probe list (the 10–15 moments most likely to
   fail, each with the release time / input to try and the expected landing).

## Space (R-local; R = (6000, 200, 5860); x east, z SOUTH, so the course lies at negative z)
- Every part: `z <= -5`, `y >= -20`, `x^2 + y^2 + (z - 140)^2 <= 410^2` (LANTERN lighting zone). The shell asserts it.
  That makes a fan: wide near the lobby (|x| up to ~200 at z -150), narrow far north (|x| <= ~75 at z -260).
- Peelhaven (the lobby, spawn) is SOUTH (z > 0) and is visible from the course: frame the finale toward it.
- `Street` catch floor top y 0 covers x -210..210, z -5..-295 (the lanes). Falling below Start.Y - 70 resets the run, so
  Start top must be >= 30; every miss lands on the street or a lower roof, never a reset.

## Structure (teach -> test -> twist -> finale), linear course, about 55-75 s main line, faster skill line
- **A "Chimney Row" (teach)**, west side, heading north (x about -200..-80, z -15..-170). Start terrace top >= 30 at the
  south-west (Start disc via `ctx.Kit.start`, facing north). Teach one verb at a time with a safe landing each: sprint roof
  hops (gaps from the live jump: flat airtime 0.727 s at sprint 30 -> 21.8 max, use 10-16), slide under a washing-line beam,
  a two-wall kick chimney up to a higher roof (inner faces 11 apart; `Kit.wjWall`), the first Kite Line (a washing line over
  a lane), a trampoline (awning). Signs (`Kit.sign`) name the new move on its first use.
- **B "Ridge Rails" (test)**, across the north (x about -150..110, z -140..-235). Peel Rails along roof ridges with a rail
  hop to a parallel ridge (12 apart, the measured hop) = fast route; gutter decks / roof walkways = easy route; a Ribbon
  Post on a corner lamp post that turns the route; swing rings (`Kit.grapple`, Config.Grapple: hold the grapple key) across
  a courtyard as a fast shortcut with a walk-around. Routes merge with both landings visible from the fork.
- **C "Lantern Tower" (twist)**, north-east (around x 40..140, z -160..-240). Climb to a tower top ~80-100: two Pinwheel
  "weather vanes" stepping up, wall kicks, trampolines; a skill shortcut. Misses fall one tier, not to the street, where you can.
- **D "Festival Finale"**, east side heading south toward Peelhaven (x about 90..220, z -200..-10). Glide Kite off the
  tower top over the roofs -> a long Kite Line drop with festival bunting -> three wind hoops (`ctx.hoop`, fixed Speed
  like SectionD's 62/72/82) -> a last Ribbon Post or slide -> the Finish plaza (south-east, top 20-35) facing the lobby.
  A non-colliding CanTouch `Finish` Part box on the plaza (contract), Start disc not inside it.
- Use every mechanic at least once on the main line: sprint, jump, slide, wall kick, trampoline, Kite Line, Peel Rail,
  Ribbon Post, Pinwheel, Glide Kite, wind hoops; swing rings at least on a skill line.

## Rules from the owner + past mistakes (follow all)
- Every launcher has a catcher designed first (landing before launcher). Every release window you claim comes from a sweep of
  the whole release range (not three hand-picked angles); main-route windows >= 0.15 s; no self-recatch.
- Every pad / ring / stair / ledge has a readable landing and a next goal visible from it. No stairs to nowhere.
- Slide run-outs end square into a flat wall or a long lane. Parallel rails 12 apart for hops. Kite Line catch = a jump
  from a deck whose standing root is 7 below the hang point (as Kite Run does). Ride grab = teal bar (the constructors do it).
- `ctx.banana` = REQUIRED main-line bananas (the run finishes when every one is collected): 12-16, ONLY on lines BOTH routes
  pass (merges, forced rides), the last one inside the Finish box. `ctx.golden` = skill rewards (optional collectibles): 6-8,
  on fast / hard lines and hidden corners. Gold = collectibles only; never colour anything else gold / saturated yellow.
- Checkpoints `ctx.checkpoint(1..3, ...)` at the end of A, B, C (on the deck you land on).
- Recovery: from every street spot under the course a visible way back up (stairs = `Kit.bridge` ramps of <= 25 deg, or a
  recovery trampoline 1 stud from a solid face, as Kite Run's `Recover*` pads) to the start of the section you fell from.
  Fence the outer map edges where releases can overshoot (Kite Run's FenceE / Parapet pattern).
- Collidable parts >= 0.7 thick; no TrussPart; no SpawnLocation; nothing named Portal_* (the Producer adds links).
- Houses: use `ctx.house` for the solid buildings (street -> roof top) so the dressing pass can treat them as buildings; decks on
  piers via `ctx.deckP`. Leave decoration light (lamp posts, a few `Kit.hangingLantern`, `Kit.stringLights` over lanes,
  `Kit.banner`): the art pass dresses it later; the layout must not depend on decoration.
- Keep the part count sane (target <= 900 parts total).

## ADDED (lead's order): use the Feature Library — at least 10 different features on the course
Read `docs/art-revamp2/feature-library.md`, `src/tools/maps/FeatureKit.luau`, `src/ReplicatedStorage/Shared/FeatureMath.luau` and
`Config.Features`. In the section modules load it with
`local FK = loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/tools/maps/FeatureKit.luau?t=" .. os.clock()))()(ctx.Kit)`.
Use at least 10 different features across the course (plus every ride), each taught once in a safe spot before it is mixed:
e.g. A: crumble planks on a rotten roof, a seesaw plank between chimneys, a boost strip into the first gap, timed shutters
(Timed planks) out of a wall; B: conveyor vine along a gutter, tilt rafts on the canal, sinking lily pads (easy route), gusts
over the courtyard (fast route), a pressure plate opening a gate to a shortcut; C: geysers / updraft in the tower court, swing
platforms and pendulum lanterns (Pendulum) on the climb, log rollers; D: a Banana Cannon onto a far roof, a collapsing bridge
chase, a bounce mushroom, slick peel slides down the roofs. Measured in Play (feature-library.md "Probe results"): boost 62
flat + hop 16 (~27 studs over a gap), cannon lands within 1.3 of its target, geyser peak ~30 above its base, updraft rises past
its column top by ~12, gust adds ~34 along its LookVector. Crumble / lily / timed planks / rollers need a catcher one tier down.
