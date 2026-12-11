# PEEL OUT — Big Revamp Master Plan

**Supreme Oracle ruling (Fable 5.2) over Judge 1 (Fable, art/world), Judge 2 (Opus, gameplay/maps), Judge 3 (Astra, Studio forensics/UX). The owner is the final judge and can change any line.**
Sources: the three verdicts in `docs/judging/`, `docs/workflow-rules.md`, `src/art/blender/`, and spot-checks in `Kit.luau`, `WorldFX.client.luau`, `Config.luau`, `DataService.luau`.
Not done: Studio was not opened and no code was changed. Every coordinate and speed below is a greybox target until Play Solo confirms it.

---

## The plan in 2 minutes

1. **One law for every map: collision skeleton + visual shell.** Plain invisible-or-plain primitives decide physics. Meshes and dressing decide the look, always with collide/query/touch off (`Kit.visual` already does this). Nothing a player can touch sticks out more than 0.25 studs.
2. **Opus owns the skeletons, Fable owns the shells, Astra owns the measurements.** Opus's layer system (0 / 18 / 36 / 52–54, one trampoline = one layer) is the layout for all three maps. Fable's palette, materials and "everything is a building or a hill" rule is the look. Astra's forensics set the cleanup list and the budgets.
3. **Every glow is a physical object.** `Kit.orb`, neon edge lines, cyan sparkle motes and neon pads are deleted. Light comes from hanging lanterns, bioluminescent fungi clusters, crystals, windows, a reflecting pool and winged fireflies.
4. **Blender builds what must move, glow or fit exactly. `generate_mesh` builds organic one-offs.** Motion is code-driven in `WorldFX` on separate mesh parts with correct pivots (the Blender exporter has animations off, and static MeshParts need no rigs).
5. **Bananas keep their shape.** Only the colour is fixed: the mesh is tinted grey `#A3A2A5` over its texture. No beam, no emoji icon.
6. **Four phases:** A cleanup + movement (one pass) → B 10 reference images, Art Gate, asset + animation kit → C three worlds + tag rotation → D sign-off with screenshots.

**Four owner decisions, defaults already chosen (say the word to flip any):**

| # | Decision | Default |
|---|---|---|
| 1 | Jump+Slide feel | `MaxEntrySpeed = 50`, `BoostCap = 55` → held chain peaks at 54.5. Dial: 52/57 → 56.6, 55/60 → 59.7. |
| 2 | Side effect of those caps | Speed power-up chain drops from ~92 to ~74. Accepted unless you object. |
| 3 | Twilight Grove (Course_2) | Its gate is shuttered "Coming Soon". It is 97 neon parts with no builder left, so it fails every visual gate. The map itself is untouched. |
| 4 | Blender → Studio import | Needs the MCP upload-folder permission once, or a 1-minute manual import per `.glb`. If neither, every Blender asset falls back to `generate_mesh` from the same approved image. |

---

## 1. Oracle's ruling on all three judges

### 1.1 Judge 2 — Opus (movement, Hub, tag rotation)

| Item | Ruling |
|---|---|
| Jump+Slide diagnosis (hop chain climbing to the 66 cap, HUD reads ~65) | **APPROVED.** The arithmetic checks: 50 × 1.03 + 3 = 54.5 takeoff, 46.5 landing, re-capped at 50. |
| `MaxEntrySpeed = 50`, `LongJump.BoostCap = 55`, the two edits in `trySlide` and the long-jump apply | **APPROVED as written.** "Boost up to a cap, never cut" also fixes the bug where a fast landing was cut to 66. |
| Key-order fix (§1.4.1) and deleting the `baseHipHeight` re-capture (§1.4.2) | **APPROVED**, same patch. |
| `max(v, s.carry)` on landing (§1.4.3) | **HELD.** It changes chain feel. Add it only if acceptance check 2 shows hop-to-hop spread above ±2. One feel variable at a time. |
| Portal-escape guard in `SpeedrunService` | **APPROVED**, Phase A. |
| `RoundService` rotation (5 hardcodes, `ARENAS`, `pickArena`, `SpawnPos`, `InArena`, cleanup return to Hub, 5 s countdown) | **APPROVED** with one addition: `pickArena` skips the previous arena when the pool has more than one map, so the same arena cannot repeat three times running. |
| Layer system 0 / 18 / 36 / 52–54 on every map | **APPROVED.** It is the backbone of the revamp. |
| Suncrest Plaza skeleton (§2.2–2.5: courtyard, four L1 buildings, clocktower, Launch Deck, 14 spawns, Suncrest Circuit) | **APPROVED as the collision layout.** It beats Judge 1's kidney island because every pad and gap already has proven numbers. |
| Opus §2.6 art direction (candy palette, lime trampolines, cyan ice, edge lines on every deck, "dark plum" board) | **OVERRULED.** Look comes from Judge 1's palette (§2.8 A). The mechanic grammar survives in grounded form: bounce = real trampoline or red toadstool, kick = cream plaster with one matte amber chevron, slide = glazed aqua tile, grab = yellow rungs, grapple = brass ring. |
| "Sunflower Rim: 3 floating toadstools over the cloud sea" | **ADJUSTED.** Same hitboxes, but they grow from a mossy rock shelf attached to the cliff. Nothing floats. |
| Grapple rings hung in empty sky | **ADJUSTED.** Each ring hangs from a timber crane arm or a lantern cable strung between two buildings. |
| Fountain "lily trampoline" in the basin | **ADJUSTED.** The banana monument takes the centre plinth. The P95 "fountain pop" pad becomes a real trampoline beside the south rim. |
| `Kit.wedge` (solid ramps) | **APPROVED. No conflict with the shell.** The glazed-tile skin sits ≤ 0.25 proud on the top face, the solid sides become a stone-buttressed mill race, and the "tile kerb" Judge 1 asked for is painted, not raised. Tag the wedge `IceSurface` + `NoWallJump`. Flow Lab's existing chute is not touched. |
| Windmill Terraces spec (§3.2: zones, pad math, 12 bananas, 14 spawns, 6 power-ups, asserts) | **APPROVED as the skeleton.** Three changes: brick/sandstone/timber palette instead of lavender rock; its own late-morning lighting preset instead of sharing SKY with the Hub; **sails spin** (Opus said static for v1, the owner's rule says otherwise). |
| `MapVersion.Course_1 = 3` for PB migration | **APPROVED and verified in code.** `DataService.MapKey` builds `Course_1_v3`, so old `Course_1_v2` PBs and boards are orphaned, not deleted, and no migration code is needed. The bump, the new `Medals`/`MinRunMs` and the portal label ship in the same publish as the map. The daily quest "Course_1 Silver" (`EconomyService:71`) keeps working; retune it with the medals. |
| Retire `BuildMaps.luau` | **APPROVED, with a safety step.** This workspace is not a git repo, and that file is the only builder source for Course_2. Phase A moves it out of `src/tools` to `docs/archive/` so it cannot run. It is deleted for good at Phase D, after the new Course_1 passes. |
| Part budgets (`Kit.count < 700` Hub, `< 600` Windmill) | **ADJUSTED** to 450 each, see 1.2. |

### 1.2 Judge 3 — Astra (Studio forensics, tech, UX)

| Item | Ruling |
|---|---|
| Material forensics: clear `PeelToyGloss` and `PeelKickChevron`, retire the two neon `Stripe` parts per wall | **APPROVED.** This is the Phase A cleanup list. |
| Banana root cause: one MeshPart, grey `#A3A2A5` tint over the texture, no SurfaceAppearance, all 42 copies | **APPROVED.** It settles the question Judge 1 left open. Fix the tint first, then the A/B/C swatch test picks the final look. |
| Two stray unanchored island meshes above the Hub portals | **APPROVED.** Out of Workspace in Phase A (parked in `ServerStorage._Trash`, purged at Phase D). |
| Lighting has two sources of truth (Edit settings vs `WorldFX` presets) | **APPROVED.** `WorldFX` presets are the truth. Each map gets a `LightingPreset` attribute and its own preset. |
| Movement v5 contract: one collider per kick face, kicks compare instance identity, no collidable trim | **APPROVED as law.** It is the technical reason for the two-layer rule. |
| Pickup FX gating (lights and emitters only on the nearest set) | **APPROVED.** Extend the existing 0.25 s nearest-12 outline loop to also switch `PointLight` and emitter `Enabled`. |
| Budgets (Hub ≤ 300 parts / ≤ 100 queryable) | **ADJUSTED.** Astra's cap is too tight for a dressed village and Opus's 700 too loose with streaming off. Target per new map: **≤ 450 BaseParts, ≤ 150 queryable**, Flow Lab stays under its existing 520. Scene targets stand: ≤ 200k triangles in the worst view, ≤ 4 local lights near the camera. |
| Smooth Terrain as the main continuous play space | **OVERRULED for v1.** Terrain is one instance (every cliff would be "the same wall" to the kick logic), its voxels are 4 studs, and it cannot be made non-colliding. Skirts and undersides are **modular Blender cliff meshes**. Terrain gets one time-boxed trial on Windmill Terraces' off-route rim and background hills; it is promoted only if running, sliding and kicking next to it all test clean. |
| `generate_procedural_model` for bridges and awnings | **OVERRULED (cut).** `Kit.bridge` exists and is proven. |
| Custom six-face painted skybox | **DEFERRED.** Keep the installed Sky. Replace the cloud balls with smaller clusters and add three distant island silhouettes. |
| "First slice around the Practice Park entrance" | **ADJUSTED.** The slice-first idea is adopted, but on the new Hub: dress *spawn → Launch Gate arch → Practice Park gate* first and judge that before dressing the rest. Dressing the old Hub's portal row would be thrown away. Practice Park itself inherits the Kit clean-up by re-running `Course0.luau`. |
| First-10-seconds upgrade 1 (frame the first move) | **APPROVED**, built into the Hub: courtyard spawns face the Launch Gate, the Practice Park gate sits on the arch axis with a signboard and a short banana trail. |
| Upgrade 2 (arena chip, "Tag needs 2 players", the "Next round in 0" glitch) | **APPROVED**, ships with the rotation HUD since Opus's `map = arenaId` payload feeds it. |
| Upgrades 3–5 (phone HUD hierarchy, quest/shop display, input overlay) | **DEFERRED** to a separate UX pass. Good ideas, but the shop needs a purchase flow that does not exist yet, and none of it is world revamp. |
| Real-phone 60 FPS profile | **DEFERRED to ship gate.** Phase D checks counts and Studio stats only. |

### 1.3 Judge 1 — Fable, self-critique against the owner's latest rules

| My first-pass call | Ruling on myself |
|---|---|
| Listed "breathing orbs" as a keeper, proposed tethered lantern-balloons and a "ground ring of tiny glowing spores" | **CUT.** All three are floating dots under a new name. `Kit.orb` is deleted. The summit orb becomes the clock tower's lit lantern room; the corner orbs become fungi clusters and hanging lanterns. |
| Kept the fireflies as they are | **WRONG.** They are sparkle-texture motes in gold and cyan, which is exactly the "blue dots" complaint. Cyan goes now; motes become winged creatures in Phase B. |
| Routed every asset through `generate_mesh`, zero Blender | **WRONG TOOL for half the kit.** Baked textures fight tints (the banana bug itself), lattice sails are too thin to generate, and pivots come out wherever they land. Blender takes everything that moves, glows or must fit. |
| Planned almost no motion beyond the sails | **FIXED** by the Living World table in Phase B. |
| "Regenerate the banana if the tint cannot be fixed" | **OVERRULED by the owner.** The shape stays. |
| Kidney island Hub with terraces at Y 0 / 6 / 12 / 24–45 | **LOSES to Opus's skeleton.** New heights meant new, unproven pad math. My palette, materials, water line and distinct gates carry over. Amphitheatre, arcade tunnel and the two satellite islets are cut. |
| Terrain as the main silhouette tool | **DEMOTED** to a trial: three traps I flagged myself were never verified. |
| 18 reference images | **CUT to 10** for the first wave. |
| Zero-Obby 12-point ship gate, five-materials-per-map rule, base/body/cap banding, three hero palettes | **KEPT**, with two new fail conditions (see Phase D). |

---

## 2. The unified plan

**Roles (from `workflow-rules.md`):** Opus implements Luau and builders. Astra does Studio sync, asset generation, Play Solo and screenshots. Fable writes briefs and judges every image, mesh and screenshot. The owner signs off at four points: reference images, Phase A screenshots, the Hub slice, final.

### Phase A — Instant cleanup and movement polish (one pass, no new assets)

| # | Change | Where |
|---|---|---|
| A1 | Move the two stray island models out of Workspace | Studio |
| A2 | Kick walls: clear `PeelKickChevron`, delete both neon `Stripe` parts, plain cream `Plaster` with one matte amber `#FFB870` chevron band (visual, ≤ 0.2 proud) | `Kit.wjWall` |
| A3 | Clear `PeelToyGloss` from the Flow Lab deck/body builders; delete both variants from MaterialService once nothing references them | `FlowLab.luau`, Studio |
| A4 | Delete the three `Kit.orb` calls and `Kit.orb` itself; delete the cyan firefly emitter | `FlowLab.luau:190, 291, 292`, `Kit.luau:456`, `WorldFX:386` |
| A5 | De-neon in place: `Kit.glow` edge lines and `Kit.chevrons` become matte light stone `#F4E9D4`, `PulseGlow` tag dropped; mushroom neon rim removed | `Kit.luau` |
| A6 | Trampoline placeholder until the mesh lands: charcoal `Rubber` mat, matte royal-blue pad ring, grey metal legs, zero `Neon` | `Kit.trampoline` |
| A7 | Banana: set the template's tint to white, run Astra's three-swatch test (white tint / solid `#FFC83D` no texture / repainted texture), pick by screenshot, refresh all 42 copies. Hitbox, spin and shape unchanged. | `ReplicatedStorage.Assets.GoldenBanana` |
| A8 | Bloom and grade: NEON_DUSK bloom 0.85 / 0.9 → about 0.5 / 1.15; SKY saturation 0.30 → about 0.12 | `WorldFX` presets |
| A9 | Movement patch: `MaxEntrySpeed = 50`, `LongJump.BoostCap = 55`, the `trySlide` and long-jump edits, key-order fix, hip-height line deleted, stale comments corrected | `Config.luau`, `Movement.client.luau`, map headers, `SpeedrunService:29` |
| A10 | Portal-escape guard: add the `InRound` check to the portal `Touched` early return | `SpeedrunService:329` |
| A11 | Disarm `BuildMaps.luau`: move to `docs/archive/BuildMaps.legacy.luau` | file move |
| A12 | Re-run the Flow Lab and Practice Park builders | Studio |

**Phase A gate:** Opus's five movement checks pass (single press ≈ 49, six held hops settle at 54–55, ice-chute lip speed kept, a 60+ landing slide is not cut, late slide press still long-jumps). Screenshots of Flow Lab (day and dusk) and a banana close-up show no magma, no speckle, no orb, no neon pad and a gold banana. Owner looks at the screenshots.

### Phase B — Reference gallery → Oracle Art Gate → asset and animation kit

**B1. Ten `flash` images, five sets.** Full prompts are in the appendix. Fable judges every image before anything is built from it; one redo round per set, then change the prompt rather than re-roll.

| Set | Images | Purpose |
|---|---|---|
| 1 Suncrest Plaza | aerial + spawn-eye (16:9) | Locks the Hub look on Opus's layout |
| 2 Starlight Courtyard | aerial + player-eye (16:9) | Locks the Flow Lab re-skin at blue hour |
| 3 Backyard trampoline | blue pad + two-tone pad (1:1, white) | Modelling target, also a valid `hintImage` |
| 4 Glow kit | two variants of a fungi cluster + hanging lantern two-up (1:1, white) | Modelling target for the two glow props |
| 5 Windmill | full brick mill + rotor front view (1:1, white) | Tower `hintImage`; rotor modelling target |

Sets 1, 2 and 5 are two complementary views. Sets 3 and 4 are two variants and the Oracle picks one. Trees, toadstool and boulders are a second wave of images, generated only after wave 1 passes (Judge 1's briefs 3A and 4A/4B are reused unchanged).

**B2. How each asset gets built.**

The existing pipeline: one script per asset in `src/art/blender/`, `common.run()` builds it procedurally, checks a triangle budget, writes `assets/export/<Name>.glb`, a preview PNG and a manifest entry; `build_all.py` runs them all. Meshes are flat-colour (no baked texture), so Roblox `Color` and `Material` stay fully controllable, and each named object imports as its own MeshPart. The preview PNG is the Art Gate image for Blender assets.

| Asset | Route | Why | If Blender import is blocked |
|---|---|---|---|
| Trampoline (`Frame`, `Pad`, `Mat`) | **Blender** `trampoline.py` | Needs a separate `Mat` child for the squash, exact 10.6 wide and pad top at 1.4; `torus()` and `sweep()` helpers already exist | `generate_mesh`, explicit parts `frame and legs, safety pad, mat`, size 10.6 × 1.7 × 10.6, 3,000 tris |
| Hanging lantern (`Frame`, `Glass`) | **Blender** `hanging_lantern.py` | Pivot at the hook for sway; `Glass` must take `Neon` cleanly | `generate_mesh`, parts `frame, glass`, 800 tris |
| Fungi cluster A/B/C (`Caps`, `Stems`, `Mound`) | **Blender** `fungi_cluster.py` | Caps must glow and breathe; a baked texture would fight the tint | `generate_mesh`, parts `glowing caps, stems, mossy base`, then test `Neon` on the caps |
| Windmill rotor (hub + 4 lattice sails) | **Blender** `windmill_rotor.py` | Lattice is too thin to generate; pivot must be dead centre on the axle | `generate_mesh` from the rotor image, segmentation none, 3,000 tris |
| Cliff skirt A/B/C | **Blender** `cliff_skirt.py` | Flat back and flat top so modules sit flush on deck faces and tile; `island_underside.py` already has the rock code | Recoloured `IslandUnderside_A/B/C` only |
| Windmill tower + cap | **`generate_mesh`** from Set 5 | Organic hero shape; collision is a Kit cylinder so exact form is free. Explicit parts `tower, roof cap, sails`, size 24 × 54 × 24, 10,000 tris; discard the generated sails | — |
| Bounce toadstool (`Cap`, `Stem`) | **`generate_mesh`**, wave 2 | Organic; parts `cap, stem`, 10.6 × 7 × 10.6, 2,500 tris | — |
| Round tree, cypress, bush, boulders | **`generate_mesh`**, wave 2 | Organic one-offs, no moving parts | — |
| Banana monument, egg displays, crystals, gates | **Reuse**: `GoldenBanana` × 10, `SkyEgg`/`CrystalEgg`, `CrystalCluster`, `PortalArch` recoloured and dressed per destination | Already exported and live | — |

Rules for both routes: reference images carry no glow halo, no ground shadow and no particles, because whatever is in the picture becomes geometry. Every new prop enters a map through `Kit.visual`. Recolour the existing lavender Blender assets to the new warm rock before reuse. Before any prop enters a map, Fable judges a **family line-up screenshot**: every prop beside a character, in Hub sun and in Starlight dusk, to catch a style clash between flat-colour Blender meshes and painted generated meshes.

**Import permission:** earlier `.glb` files did reach Studio (the banana, undersides and portal arch are live MeshParts), but each new batch needs the MCP upload-folder permission or a manual Studio import. Ask the owner once at the start of Phase B and import all `.glb` files in one session.

**B3. Living World animations in `WorldFX.client.luau`.** All client-side, visual parts only, tag-driven, distance-culled, in the existing render loop. The `PulseOrb` loop is repurposed as the glow driver; `PulseGlow` is removed.

| Tag | What moves | Motion |
|---|---|---|
| `Spin` | Windmill rotor, water wheel, weathervane | Constant rotation about a set axis. Rotor about 8–14°/s, tuned by eye. |
| `Sway` | Hanging lanterns, hanging signs | Pendulum about the top pivot, about ±6°, 3 s period, random phase; warm light flickers about ±8%. |
| `GlowBreathe` | Fungi caps, crystal clusters, reflecting pool, lit windows | Brightness and light range breathe on a 4 s period, phase offset per cluster. Only the 4 nearest keep a `PointLight`; the rest are emissive only. |
| `Flutter` | Winged fireflies (dusk maps), butterflies (day maps) | Replaces the sparkle motes inside the existing `FireflyZone` markers. Each creature is a tiny body with two flapping wings on a looping wander path; a firefly's abdomen pulses gold. At most 6 per zone and 24 alive. |
| `WaterFlow` | Waterfall, fountain, tile slide, mill race, pool | Scrolling texture offset, plus one mist emitter at each waterfall foot. |
| existing pad squash | Trampoline `Mat`, toadstool `Cap` | Kept. Toadstool caps gain a slow idle bob and a ripple after a bounce. |

**Phase B gate:** all ten images judged, the owner approves the winners, every mesh passes the family line-up, and a short Studio clip shows each of the five motions working.

### Phase C — Connected zero-obby worlds and multi-map tag rotation

Build order: **C0 rotation → C1 Starlight Courtyard → C2 Suncrest Plaza → C3 Windmill Terraces.** Starlight goes first because it changes no collision, so it proves the shell and the whole prop kit on a tested layout, and gives the rotation a second arena straight away. For C2 and C3: greybox the skeleton, pass the 30-second loop test, and only then dress. New and rebuilt maps sit at least 3,000 studs apart (one origin constant per builder) so no other map is ever in view.

**C0 — Rotation (can start during Phase B; no art dependency).** Opus §3.1 as written, plus the no-repeat rule and Astra's arena chip. Start with `ARENAS = { "Hub", "Course_3" }`; add `"Course_1"` when Windmill Terraces passes its gate.

**C1 — Starlight Courtyard (Flow Lab shell + tag spawns).**
- Collision skeleton untouched. The builder prints a checksum of every collidable part's size and local position; it must equal the pre-reskin value. No `MapVersion` bump, PBs kept.
- Shell follows Judge 1's §2.8 B table: three different buildings in lilac-grey plaster on dark stone with lit inset windows, garden terraces, a gatehouse with two real arches, a lantern clock tower, cliff skirt and underside so the square disappears.
- Kick walls are cream plaster in dark timber frames, the lightest verticals in the scene. Sticky wall becomes ivy. Ice chute becomes a glazed aqua-tile slide. Monkey bars hang under a timber pergola.
- Five real trampolines, six toadstools (the three over the void grow from a rock shelf), hanging lanterns in every arch and along the garden walls, fungi clusters at wall feet and planters, winged fireflies in the trees, a glowing reflecting pool.
- Add `Spawns` (14) and `PowerupSpawns` (6) at Opus's coordinates, as plain invisible non-colliding parts.

**C2 — Suncrest Plaza (Hub full rebuild on Kit).** Skeleton is Opus §2.2–2.5 with these amendments:
- **One connected landmass**: main disc plus the south Launch Deck lobe, wrapped in cliff-skirt meshes with a rock underside. No void between walkable areas, no TrussPart anywhere.
- **Courtyard**: central fountain with the banana monument on its plinth, the "fountain pop" trampoline beside the rim, 3D podium in front of the **Leaderboard Wall** (dark timber board, flush, `NoWallJump`).
- **Market Hall** (north): shop and skins stalls with striped awnings under two run-through arches. **Egg Pavilion** (west): open-sided, three egg pedestals and a counter. **Clock House + Clocktower** (east): the bell tower with a gold sun weathervane and a bell you can hit. **Gate House** (south) with the Launch Gate arch.
- All roofs you can stand on are flat terraces paved in terracotta tile with a stone coping. Pitched terracotta appears only where nobody walks (tower cap, awnings, finials).
- **Launch Deck**: off every chase loop. Practice Park gate on the arch axis, Windmill Terraces and Starlight Courtyard gates either side, Twilight Grove shuttered. Each gate is built differently (flowered timber, stucco with a mini-windmill finial, aqua tile with string lights). The hunt Start pad sits off the arch axis and the hunt Leaderboard is placed by hand.
- **Roof-to-courtyard loop**: the Suncrest Circuit as specified, ending on the Sunrise Chute (`Kit.wedge`, tiled) into the Waterfall Pool with its cliff backstop.
- **Water line**: fountain → flush fake-water rill → pool → waterfall off the south-east cliff. All fake water; no Terrain water (it would trigger Swimming).
- **Glow and life**: lanterns in all arches and the pavilion, fungi in the shade (pavilion, Lookout Rock foot), a pulsing crystal cluster at the Lookout Rock, butterflies, bunting.
- **Contracts**: 14 spawns (4 courtyard `SpawnLocation`s facing the Launch Gate, 10 plain parts), 8 power-up spots, 20 bananas on skill moments, `MapVersion.Hub = 3`, medals re-timed after real runs, builder asserts for all of these.
- **Slice first**: after the loop test, dress only spawn → arch → Practice Park gate (one trampoline, one kick wall, one lantern, one fungi cluster, the banana trail). Fable and the owner judge that screenshot before the rest is dressed.

**C3 — Windmill Terraces (new `Course_1`, tag + time trial).** Skeleton is Opus §3.2 as written (`tools/maps/WindmillTerraces.luau`, `Kit.newMap("Course_1")`), with these amendments:
- Palette: warm brick and sandstone walls, timber shingle, red-and-cream sail canvas, late-morning lighting preset of its own.
- **The windmill turns.** Tower mesh over the Kit cylinder, gallery kit-built so what you see is what you stand on, Blender rotor mounted on the cap's cliff-side face with its sail plane outside the gallery rim. Sails are visual only. The Wheelhouse water wheel turns too.
- Red Barn with the hayloft arch and a real walkable gable; Mill Pond basin with fake water and a toadstool exit; Millrace Chute as a solid tiled wedge caught by the Wheel Wall.
- Real trampolines at all five one-layer climbs, orchard trees, hay bales, fences as flush visuals only.
- 12 bananas, 14 spawns, 6 power-up spots, `Start` with `Facing`, part count under 450, all asserted. `MapVersion.Course_1 = 3`, new medals and `MinRunMs`, portal label "Windmill Terraces".
- The Terrain trial happens here, off-route only. If it fails any movement test it is removed and the mesh skirt stays.

### Phase D — Visual and playtest sign-off

**Visual gate (Astra captures, Fable judges, owner sees all of it in chat):**
- Per map: one screenshot from spawn, one from above, in that map's own lighting. Flow Lab also in daylight, since daylight is the honest read of the geometry.
- Close-ups beside a character: trampoline, toadstool, fungi cluster (day and dusk), hanging lantern, windmill, each Launch Deck gate, and the banana at 10 and 30 studs in Hub sun and Starlight dusk.
- One short clip per map showing motion: sails, lantern sway, fungi breathing, winged creatures, water.
- **Zero-Obby test**: Judge 1's 12 fail conditions (§2.9), plus **13: any glow that is not a physical object**, and **14: any pad that reads as a launchpad instead of a trampoline or toadstool**. One hit fails the map.

**Gameplay gate (Astra in Play Solo, two clients for tag):**
- Opus's five movement checks.
- Flow Lab skeleton checksum unchanged; a full time-trial run completes.
- Each new map: 30-second loop test (a move every 1–2 seconds, no dead end), then every climb, gap and catch in Opus's tables is hit for real: one-layer trampolines, both chutes and their backstops, the buttress corner, the barn alley, the B11 grapple arc.
- Tag: rotation visits Hub, Starlight and Windmill; a hunted player cannot escape through a portal; a void fall respawns inside the arena; round end returns everyone to the Hub; a mid-round joiner sees the right arena chip.
- All builder asserts pass. Part and triangle counts are inside the targets set in section 1.2.

**After sign-off:** purge `ServerStorage._Trash`, delete `docs/archive/BuildMaps.legacy.luau`, mark `movement-v5-spec.md` §3.3 (Neon-Toy look) and `art-bible.md` §3–4 as superseded by this plan.

**Still open after this revamp:** real-phone frame profile, Twilight Grove re-skin, painted skybox, HUD/shop/input-overlay pass, server-wide leaderboard data feed for the Hub wall.

---

## Appendix — paste-ready prompts for the 10 images

Append **STYLE LOCK** to every prompt. Append **MESH LOCK** before it on Sets 3, 4 and 5.

**STYLE LOCK**

> Art style: stylized 3D game art for a cozy indie 3D platformer. Chunky hand-crafted shapes with softly bevelled, slightly rounded edges. Clean hand-painted textures made of large simple shapes, with no fine noise, no speckle, no sparkle and no grunge. Soft ambient occlusion. Vivid but natural colours. Clear readable silhouettes. Every object is a charming stylized version of a real-world thing. Every light source is a physical object such as a lantern, a window, a mushroom or a crystal: no floating glowing orbs, no dots of light hanging in the air. No science fiction: no holograms, no energy rings, no glowing launch pads, no metal tech panels, no neon outlines on buildings or ledges. No lava, no molten or zig-zag patterns. No text, no letters, no numbers, no logos, no UI, no characters, no watermark.

**MESH LOCK**

> Seen from a three-quarter view about 30 degrees above. Isolated on a pure flat white (#FFFFFF) background: no floor, no ground shadow, no gradient, no glow halo, no light rays, no bloom, no particles, no sparkles. Soft even studio lighting, matte surfaces, no strong highlights. Solid chunky closed forms only: no thin wires, no loose strings, no netting, no transparent parts. Everything is fully in frame with a white margin on every side. Square image.

### Set 1 — Suncrest Plaza (16:9)

**1A aerial**

> High three-quarter aerial view of Suncrest Plaza, a small cozy sky village built on ONE single connected floating island with rounded layered warm tan rock cliffs, grass hanging over the cliff edge and a tapering rocky underside. Golden late-afternoon sun. In the centre, a square sandstone-paved courtyard with a circular stone fountain, and a large polished golden banana statue on a plinth in the middle of the fountain. Four long, low buildings stand around the courtyard, one on each side, with open lanes between them at the four corners. Every building has cream stucco walls on a darker stone base, chunky timber beams, teal window shutters and a flat walkable roof terrace paved in terracotta tiles with a low rounded cream stone edge and planter boxes. North building: a market hall with two wide open archways through it and striped fabric awnings over stalls. East building: a clock house with a slim cream bell tower rising from its roof, topped by a small terracotta cone cap and a golden sun weathervane, and a glazed aqua ceramic-tile slide running from the tower down to the roof. West building: an open-sided pavilion on timber posts with three large pastel spotted eggs on stone pedestals inside. South building: a gate house with one central archway leading out to a round stone terrace that juts over the sky, with three different archway gates on its outer edge: a wooden garden gate with flowers, a cream stucco arch with a tiny windmill on top, and a blue glazed-tile arch with string lights. Around the buildings runs a ring of green lawn with lush rounded trees in clusters of three and tall slim cypress trees. In one corner of the island a big rounded rock outcrop with pale crystals at its foot. In another corner a small pond with a waterfall pouring off the cliff into the clouds. A low round backyard trampoline with a black mat and a royal blue safety pad sits against the market hall. Warm lanterns hang inside every archway. Small clusters of softly glowing teal mushrooms grow in the shade under the pavilion and at the foot of the rock. Bunting flags between rooftops, a few butterflies. Deep blue sky, big soft white clouds, a few small distant islands, a sea of clouds far below.

**1B spawn-eye**

> Eye-level view standing in the sandstone courtyard of Suncrest Plaza, a cozy sky village on a single floating island, in golden late-afternoon sun. Camera at the eye height of a small character, wide lens. Straight ahead: a low cream stucco gate house with a flat terracotta-tiled roof terrace and one wide central archway, a warm lantern hanging from its keystone, and through the archway a sunlit stone terrace with a wooden garden gate covered in flowers. A short trail of three golden bananas leads toward the archway. A wooden signboard on a post stands beside the arch. On the left: an open-sided timber pavilion with large pastel spotted eggs on stone pedestals. On the right: a cream clock house with a slim bell tower, a terracotta cone cap and a golden sun weathervane, and a glazed aqua tile slide coming down from the tower. In the foreground at the right edge: the rim of a circular stone fountain with turquoise water. A low round backyard trampoline with a black mat and a royal blue safety pad sits against a wall. Rounded green trees and cypress trees behind the roofs, bunting flags overhead, a small cluster of softly glowing teal mushrooms in the shade under the pavilion, two butterflies. Deep blue sky with big white clouds.

**Judge for:** one landmass; four buildings read as a village, not boxes; flat walkable roofs; fountain and banana are the focal point; gates differ from each other; trampoline reads as a trampoline; every glow has an object. **Reject:** scattered islands, pitched roofs on the main buildings, any floating light.

### Set 2 — Starlight Courtyard (16:9)

**2A aerial**

> High three-quarter aerial view of Starlight Courtyard, a compact hilltop festival courtyard at blue hour, built on ONE single floating island with rounded rock cliffs. The plan is roughly square. Four corner buildings of different heights stand around a sunken stone-paved central courtyard and are joined to each other by garden terraces, so everything is connected. The buildings have smooth lilac-grey plaster walls over a darker stone base, small softly glowing warm windows, and flat walkable rooftops paved in pale sandstone with a low rounded stone edge. In the middle of the courtyard stands a long low stone gatehouse with two big open archways through it and a flat roof terrace, and from its roof rises a slim lantern clock tower with a deep teal tiled cap and a lit lantern room at the top. Several tall clean warm-cream plaster wall panels framed in dark timber, each with one small painted amber chevron band, stand out as the lightest walls in the scene. A glazed aqua ceramic-tile water slide runs down from the tallest corner rooftop. Low round backyard trampolines with black mats and royal blue safety pads sit at the foot of walls. Big red toadstool mushrooms with cream spots grow in the gardens. A timber pergola with yellow monkey-bar rungs spans between two rooftops. One wall of the tower is covered in green ivy. A shallow reflecting pool in the courtyard glows soft turquoise. Warm lanterns hang from timber brackets and from the keystone of each archway, and strings of warm bulb lights run between the buildings. Clusters of softly glowing teal mushrooms grow at the foot of walls and around the tree planters. Dark green trees and cypresses stand in planters and along the cliff edge, with a few small winged fireflies near their leaves. The sky is deep indigo above and magenta-peach at the horizon with the first stars, soft pink clouds below, and two small distant islands with lit windows. Lighting: warm orange pools from lanterns and windows against cool blue-violet shade. Light comes only from lanterns, bulbs, windows, the pool and the mushrooms.

**2B player-eye**

> Eye-level view standing in the sunken stone courtyard of Starlight Courtyard at blue hour, looking at a low stone gatehouse with two big open archways and a slim lantern clock tower rising from its roof. Camera at the eye height of a small character, wide lens. On the left, a tall warm-cream plaster wall panel in a dark timber frame with one small painted amber chevron band, lit by a lantern hanging from a timber bracket. At its foot, a low round backyard trampoline with a black mat and a royal blue safety pad. On the right, a garden terrace with a big red cream-spotted toadstool, a dark green tree with two small winged fireflies near its leaves, and a cluster of softly glowing teal mushrooms at the foot of a stone stair. Smooth lilac-grey plaster buildings with softly glowing warm windows and flat rooftops with a stone edge rise around the courtyard. A warm lantern hangs from the keystone of each archway, strings of warm bulb lights run overhead, and a shallow turquoise glowing reflecting pool is set into the paving. Deep indigo sky with a magenta-peach horizon and the first stars. Warm lantern light against cool blue-violet shade.

**Judge for:** still unmistakably the dusk map; warm against cool; cream kick walls are the brightest verticals; zero edge lines, zero floor glow, zero floating lights; nothing that could be called magma. **Reject:** if it looks like the Hub at night.

### Set 3 — Backyard trampoline (1:1, white)

**3A blue pad**

> A single stylized low-profile round backyard trampoline, chunky and toy-like, centred. A round matte charcoal-black stretchy bounce mat in the centre, about 70 percent of the total diameter, with a simple pale grey stitched ring at its centre. Around the mat, a thick padded safety ring covering the springs, in bright royal blue vinyl with eight stitched panel seams and thin yellow piping. Underneath, a round tubular galvanized steel frame standing on four short, wide U-shaped tube legs. The trampoline is squat: its total height is about one sixth of its diameter. The springs are hidden under the pad. No safety net, no poles, no ladder.

**3B two-tone pad** — same prompt, replacing the safety-ring sentence with:

> Around the mat, a thick padded safety ring covering the springs, in alternating royal blue and sunny yellow vinyl panels, eight panels in total, with stitched seams.

**Judge for:** a ten-year-old says "trampoline" at once; black mat clearly visible; four tube legs visible; squat; nothing thinner than a finger. **Reject:** disc on a pedestal, drum, UFO, any glow, thin coil springs.

### Set 4 — Glow kit: fungi cluster + hanging lantern (1:1, white)

**4A**

> Two separate stylized game props side by side with wide white space between them, not touching. On the left: a cluster of five bioluminescent mushrooms of different heights growing from one small mossy rock mound. Smooth rounded dome caps in pale luminous teal-blue, evenly coloured as if softly lit from inside, with a slightly lighter rim and a few large pale round spots. Short stout cream-white stems. The tallest mushroom is twice the height of the smallest. On the right: a hanging festival lantern. A chunky dark timber top cap with a thick iron hook and a short thick hanging bar above it, a rounded warm amber frosted-glass body held by four sturdy dark timber ribs, and a small timber base with a short thick tassel. Both props are chunky and toy-like with matte surfaces.

**4B** — same prompt with these swaps:

> …a cluster of seven bioluminescent mushrooms… some caps are wide and flat and some are tall and bell-shaped, in pale luminous blue shading to teal… | …a six-sided hanging lantern with a small pitched dark timber roof, warm amber frosted-glass panels in a thick dark timber frame, and a thick iron ring at the top.

**Judge for:** caps read as "the glowing part" by colour alone; no halo anywhere; lantern has an obvious hang point at the top; both would survive as chunky geometry. **Reject:** thin stems, chains or cords, glass you can see through, light rays.

### Set 5 — Windmill (1:1, white)

**5A full mill**

> A single stylized cozy village tower windmill, chunky and toy-like, centred. A round, slightly tapering tower of warm orange-red brick with pale sandstone blocks around the door and windows, on a base of large rounded fieldstones. A small arched wooden door at the bottom and two small windows with teal wooden shutters. A conical cap roof of dark timber shingles. Four large sails on a thick wooden hub and axle near the top: each sail is a sturdy thick wooden lattice frame covered with red and cream striped canvas cloth. The tower has no balcony and no gallery. The sails face the viewer at a three-quarter angle.

**5B rotor front view** — replace the view sentence in MESH LOCK with "Seen straight from the front."

> The rotor of a stylized village windmill on its own, centred. Four large sails in a cross on a thick round wooden hub: each sail is a sturdy thick wooden lattice frame covered with red and cream striped canvas cloth. Chunky and toy-like. No tower, no building.

**Judge for:** reads as a windmill at thumbnail size; sails thick enough to model; no balcony (the gallery is kit-built for collision); clear hub so the pivot is obvious. **Reject:** neon strips, thin spars, a tower so tapered a 12-stud-wide collision cylinder would show through.
