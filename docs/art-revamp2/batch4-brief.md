# BATCH 4 brief - Feature Library placements in Kite Run (Oracle, 2026-12-11 evening)

You are the builder for BATCH 4 of PEEL OUT (an original Roblox parkour game that ships TONIGHT). Do the work yourself; start
no sub-agents; Claude only (no GPT); never max effort. Original design only.

Project root: C:\Users\Owner\.t3\scratch\2026-12-09-yo-so-i-m-gonna-934a0995 . Studio: studio_id
a7e9dd87-dd91-4495-86b4-253047d3aa0f. Last save of this run: place version 171 (Kite Run dressed; KiteRun = 447 parts,
10 bananas, checksum 383818545 over 159). Other agents have saved since: do not touch their maps or files.

## Goal
Kite Run's main line works and is dressed. The owner wants "tons more types of parkour features", each one blending into the
map with a reason to be where it is. A Feature Library exists (docs/art-revamp2/feature-library.md). Add the five placements
below to Kite Run as ADDITIVE branches: numbers worked out on disk first, then ONE build, ONE probe pass, ONE fix pass.

## Owner rules for this job (strict)
- **Speed over ceremony. Test budget: at most 2 Play sessions** (1 = probe of the new slots; 2 = re-check of ONLY what you
  fixed). Whatever still fails after the fix pass is PARKED: remove that slot's parts from the build (keep its code behind a
  flag), log it, move on. Never tune by repeated testing: compute, build once, test once.
- docs/STUDIO_LOCK.md is mandatory: other agents share this Studio. Do ALL the maths and code on disk first, claim the lock only
  when ready, keep the slot short, save, set it back to FREE.
- Never touch workspace.Maps.Hub, Course_0..3, Lobby2, FeatureGym, LanternRooftops or any other agent's map. Movement, MoveMath,
  Juice, Kit, FeatureKit, the FeatureLib modules and the ride modules are NOT edited. Shared files (Config, HUD, Main):
  append-only, re-read right before writing; you should not need them.
- Files UTF-8, LF, ASCII-only code comments; run luau-lsp on changed Luau (docs/Memory/roblox-toolchain.md).
- Captures only through Studio screen_capture / video_capture, Studio window brought to the front first (HANDOFF.md section 7
  "Studio capture gotcha"); never the desktop; do not close the owner's apps.
- Progress clip: in a Play you are ALREADY in, record ONE 5-20 s video_capture (the cannon shot home, or a rough moment), save
  it to docs/progress-clips/ under that folder's README rules and add its log line.

## Read first
- src/ReplicatedStorage/Shared/Config.luau in full: every number comes from the live file (walk, sprint, jump, air model, slide,
  ice, Config.Features, Config.Pad, rides). MoveMath.luau and FeatureMath.luau for the formulas (jump reach, cannon arc, boost).
- docs/art-revamp2/feature-library.md, src/tools/maps/FeatureKit.luau (exact constructors), the FeatureLib module of each
  feature you use, docs/art-revamp2/feature-art.md (what each feature IS in this world, and its colours).
- The map: src/tools/maps/KiteRun.luau, src/tools/maps/kiterun/Section{C,D,E}.luau; docs/art-revamp2/kiterun-layout.md
  sections "Nodes", "Batch 1", "Batch 2" (as-built tables, how the probes were driven, banana list B1-B10);
  docs/art-revamp2/sections/C_tower.md (the parked tilted-pad shortcut); docs/art-revamp2/kiterun-build-notes.md (rebuild).
- The dresser: src/tools/maps/KiteRunDress.luau + docs/art-revamp2/kiterun-dress-notes.md (how to re-run it after a build).
- Pickups: HUD.client.luau (COLLECT_R, swept pickup); SpeedrunService.luau (a run ends when EVERY banana is collected; B10
  only counts last through FinishLast.client.luau).
- docs/art-revamp2/HANDOFF.md section 4 (gotchas) and docs/Memory/lessons-mistakes.md (launchers need catchers; sweep, do not
  spot-check; keep W held through take-off in probes; the test-loop lesson).

## Hard constraints
1. Nothing on the probed main line moves: no existing deck, wall, ride, pad or sail changes position or size. You only ADD
   parts (slot 5 alone may move one banana).
2. Both branches of every fork still collect every main-line banana B1-B10, or the run cannot finish. Check each slot.
3. Every launcher has its catcher designed first. A miss falls at most one tier and has a way back (name the recovery pad).
4. No new part blocks an existing ride path, a recovery pad's bounce path or a probed jump line (head is 5.94 above the feet;
   a hanging rider's root is about 5.5 below the line).
5. Sweep on disk, do not spot-check: for each launcher / jump compute the outcome over the realistic entry speeds (walk,
   sprint, slide speeds reachable there) and headings (+-15 deg), with margins in studs. A tiny Luau or Python script is fine.
6. A slot that cannot be made safe by the numbers is DROPPED (say why). A dropped slot is a fine result; a guess is not.

## The five slots (the Art Director's choices: what, where, and why it is there)
1. **EASY route, section A: timed gangplanks beside the kick chimney (B -> C, +10).** Today the only way from deck B (top 14)
   up to ledge block C (top 24) is 2-3 wall kicks: a hard gate 15 seconds into the course. Add 2-3 `FK.timed` planks as steps
   for players who cannot wall-kick (out of the chimney's outer wall or C's north face: choose from the real geometry).
   In-world: the workshop's loading gangplanks, slid in and out by the mill. Offsets so a player arriving on the tell climbs
   without waiting more than one cycle; a fall lands on B or in the basin by RecoverB.
2. **EASY route, section B: collapsing bridge K1 -> Q (`FK.bridge`).** K1 (top 20) to Q (top 16) is a 20-stud sprint jump
   (limit 21.8): tight. A chained crumble bridge beside the jump line for players who dropped early off the Glide Kite.
   In-world: the old pier walkway nobody mended. Not in RecoverQ's bounce path (pad at (154, 70)) nor in the Glide Kite's
   ride-out line onto Q; a walker who does not stop must make it across; a fall lands by RecoverQ.
3. **FAST route, section B: Peel Boost strip on Q (`FK.boost`), optionally with an `FK.slick` lane.** A strip on Q's roof
   pointing at SlideRamp 2: hit it, land in a slide, duck the DuckBeam (west half of the ramp, underside 3.8), reach
   Pinwheel 2 fast. In-world: a waxed slipway (speed BEFORE the thing that spends it). Work out where the hop lands (an
   airborne player must not be carried into the DuckBeam), that Glide Kite arrivals do not trigger the strip by accident, that
   the player still crosses B4 at the funnel lip, and that the arrival at Pinwheel 2 is catchable (compare with Batch 1's
   probed speeds). If Q cannot be made safe, use the strip at the best other fast-route spot, or DROP.
4. **FINALE, section E: the Parcel Cannon on the Bell Loft -> deck S (`FK.cannon`).** A second way home beside the Bell Line:
   walk into the barrel on the Bell Loft (top 46), get fired on a fixed arc onto the start deck S (top 30) through the `Finish`
   box, under the bell arch. In-world: the harbour's parcel mortar lobbing the day's last sack home. The arc stays at least 6
   studs from the Bell Line rope and the trolley's rest position (a flyer must never catch the zip); passes within pickup
   range of B10 inside the Finish box; clears the FinishArch posts; lands on S with the west parapet + E_FinishSail as the
   head-on stop (give landing speed and stopping room); the barrel stands neither where the Homecoming Rail's exit lands nor
   in the Bell Line take-off lane. Use FeatureMath.cannon. This is the set piece: it must work.
5. **FAST / skill route, section C (optional): replace the parked tilted-pad shortcut** with an `FK.geyser` (the skill is
   arriving on the rumble) or an `FK.mushroom`, sized to reach the loft the spiral rail delivers to. B6 sits on the rail's
   east leg: move it to the first forced point after the merge and prove both routes cross it. Only if the numbers work.

## Build
- New module `src/tools/maps/kiterun/SectionF.luau` in the shape of SectionE.luau (`return function(ctx) ... end`, K-local
  numbers). Wire it into KiteRun.luau's section loader and pass FeatureKit as `ctx.FK` (smallest edit that does it).
- Each feature Model gets an attribute `Why` = one line (in-world reason + route reason), and is named `F_<slot>_<what>`.
- Rebuild KiteRun, print the new part count + checksum, then RE-RUN THE DRESSER (KiteRunDress.luau) and confirm the checksum is
  unchanged by it. The dresser's by-tag feature function must style the new models per feature-art.md (teal = the part you
  use, coral = a tell, cream cloth, timber / bronze / stone; NO yellow on the cannon). Fix that function if a family still
  reads as bare greybox.
- Two small look fixes in the dresser while you are in it (Art Director's review of the dressed shots against KR1):
  (a) deck / pier timber reads darker and redder than KR1's honey timber: lift the plank / post colour about 15 % toward
  honey (one constant; compare shots/kiterun/dressed/D1_start.jpg before | after from the same camera in your probe Play);
  (b) the nearest cloud bank (the big pink curl beside the kite pier, shot D3) reads as a solid sculpture: push it at least
  twice as far out or drop it. No other look changes.

## Probe (Play session 1) and fix
Per BUILD slot 2-3 real-input drives including one deliberate miss, driven as in Batch 2 (kiterun-layout.md). Record:
reached the intended landing yes / no, where the body ended, anyone stranded or off the map. Also, once each, because they
are on your way: confirm the Ribbon Post arm mesh and the Glide Kite mesh follow the rider (Batch 3 never saw them move), and
that the three + one self-tests print (MoveMath, RideMath, AirRideMath, FeatureMath). Player-camera screenshots of each built
slot into docs/art-revamp2/shots/kiterun/features/ (`F1_gangplanks.jpg` ... `F5_...jpg`), third person where the avatar
shows. Then ONE fix pass and, only if something was fixed, Play session 2 for those items alone.

## Finish
Studio in Edit, no probe leftovers, save_place, lock FREE. Write docs/art-revamp2/sections/F_features.md (per slot: verdict
BUILD / DROP / PARKED, the FeatureKit calls, the maths with margins and the sweep table, what a miss does, banana check, the
`Why` line) and append a section "Batch 4" to docs/art-revamp2/kiterun-layout.md (probe table, fixes, counts, checksum).
Do NOT edit HANDOFF.md or decisions.md.
Final reply (plain, short): verdict per slot with its key number; new part count / checksum / place version; the absolute
paths of the screenshots and the clip; whether the Ribbon Post arm and the kite mesh follow the rider; what is unverified.
