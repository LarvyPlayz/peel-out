# Lobby2 (Peelhaven) dress notes - Batch 5

**Scope cut by the owner (via the Oracle) mid-run: graphics wait until tomorrow; tonight = Stage 0 only.** No dressing was placed
(no `Lobby2.Dress`, no Heartroot, no pennants, no Kite Run sail framing). Place version **183** (Studio in Edit, saved, lock FREE).

## Stage 0 (done)
- `Lobby2Spawn.server.luau` pushed ALONE into ServerScriptService (not the full `Sync.luau`, so no other agent's script was overwritten).
- `Portal_KiteRun`: new file `src/tools/maps/kiterun/SectionLink.luau`, loaded by `KiteRun.luau` as section "Link" (so a rebuild keeps it).
  Greybox: skywater Neon sheet 8 x 9 x 1.5 (CanTouch, no collide), two timber posts + beam, `Kit.sign` "KITE RUN" on the beam; all
  non-colliding props in `KiteRun.Link`. World centre (6000, 207.5, 6070.5) = Lobby2-local (0, 7.5, 70.5): south edge of SpawnApron.
  Built after the builder's `mine` snapshot, so the 3D LANTERN limit applies (71 from K-origin), not the course box: no assert change.
  Built in Studio by running the same file into the live `KiteRun.Link` (no rebuild / re-dress needed).
- Kite Run collision checksum before / after: **306098709 / 179** both. Lobby2 untouched.

## Play check (one session)
| Check | Result |
|---|---|
| Spawn | PASS: on a terrace pad (Lobby2-local 26, 5.5, 66.8), facing the trunk; LANTERN on (sky 119180934820202) |
| Gate | PASS: walking (W) into it -> Kite Run Start, `InCourse=KiteRun`; standing there the HUD shows `0:00.000` / `GO WHEN READY!` (armed) |
| HUB button | PASS: real click on "HUB" -> back on a terrace pad (3.7, 5.5, 64.1), `InCourse` cleared. Arrives facing SOUTH (Main.server's teleport keeps facing), not the tree |
| Self-tests | MoveMath, DataService, RunGuard, Economy, Progress, PetLook, Shop, Menu, FeatureMath, Golden, Reach, PeelPop, SetService, RideMath, AirRideMath printed passed |

Notes: holding W through the teleport carries you off the Start deck into the basin (momentum, not the portal). The pads' south edge is
~3 studs from the gate sheet: nobody spawns inside it.

## How to re-run
Rebuild Kite Run as before (`KiteRun.luau` now also builds the gate), then `KiteRunDress.luau`. Dressing (Stages 1-5) is not started.
