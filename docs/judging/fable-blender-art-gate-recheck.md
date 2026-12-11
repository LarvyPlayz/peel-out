# Blender Art Gate Re-Check — Fable 5.2 judgment (2026-12-10)

Follows `fable-blender-art-gate.md`. All 8 tweaks from that gate are done and every asset passes. Two mounting numbers for the windmill need changing in Studio before the rotor goes on, and the trampoline needs one seating rule (below).

## How this was checked

- **Looked at:** all 9 preview images.
- **Measured from the GLB files** (vertex positions parsed directly, 0.28 m per stud): Trampoline, HangingLantern, WindmillRotor, CliffSkirt A/B/C. Bounds, pivots and triangle counts match `manifest.json`.
- **Measured in Studio, read-only** (vertex sample of `ReplicatedStorage.Assets.WindmillTower`, nothing changed in the place): tower bounds, pivot, triangle count and front profile.
- **Not checked:** the rotor actually mounted on the tower in Studio, the stain position (estimated from screenshot pixels only), any asset under the map lighting presets, and whether `WorldFX` / `Juice` look up the old placeholder's child part names on the trampoline.

## Verdict table

| Asset | Verdict | Why |
|---|---|---|
| Trampoline | **APPROVED** | Reads as a backyard trampoline from both angles: open air under the bed, tube ring, 4 splayed U-legs, spring ticks, even blue pad. No launchpad feel left. |
| HangingLantern | **APPROVED** | Bead knot plus flared scalloped skirt reads as a tassel, not a cork. Posts meet the bands cleanly; the old notch artifacts are gone. |
| WindmillRotor | **APPROVED** | Swept diameter measures 33.93 studs. Side view shows a solid hub (3.1 studs deep, 6.5 across) and real lattice depth (1.6 studs). Canvas is a thin slab, not a single plane. |
| CliffSkirt_A | **APPROVED** | Smooth face, grid checker gone, ledge creases stay sharp. |
| CliffSkirt_B | **APPROVED** | Shallow left, one deep off-centre lobe on the right. Now clearly its own silhouette. |
| CliffSkirt_C | **APPROVED** | Two lobes, still the strongest of the three. |
| Studio WindmillTower | **APPROVED mesh, TWEAK mounting** | Chunky plaster, stone base, shingle cone and blue shutters fit the cozy look and the rotor palette. Two mounting fixes below; no regeneration needed. |

## Previous gate items, one by one

1. **Trampoline under-disc removed, open ring and 4 U-legs:** done. Legs reach 6.1 studs from centre against a 5.5 pad radius, so they splay 0.6 outside the pad.
2. **Trampoline bed height:** done. 2.75 studs on an 11.12 bed is 0.247 × diameter (the bar was 0.22).
3. **Trampoline spring band and even pad rim:** done. About two dozen light ticks between mat and pad; the rim is even all round.
4. **Lantern tassel:** done. It is 0.75 stud long against a 2.25 body, with a bead cap and a flare.
5. **Rotor at 34 studs:** done (33.93 measured).
6. **CliffSkirt smooth shading:** done. Faint vertical shading bands remain on the face; they read as rock folds and are fine.
7. **CliffSkirt_B differentiated:** done.
8. **CliffSkirt tileable ends:** done and verified. The 38-point end profile is identical at x = −10 and x = +10, and identical across A, B and C. `CliffRock` and `CliffGrass` are separate objects and separate material slots in all three.

## Windmill: rotor on tower

Measured tower facts: 24 × 54 × 24, pivot at base centre, 7,076 triangles. The roof eave is the front-most surface near the axle, at z = −10.59 on the centreline and z = −10.09 just outside the hub disc. Below the eave the wall is recessed to about z = −8.3. The stone base and door arch sit at z = −12 but stop by y = 16.

- **Clearance is fine vertically.** Blade tips run from y = 19 to y = 53. The door arch tops out 3 studs below the lowest tip, and the roof finial is at 54.
- **Tweak 1 — move the rotor 1 stud forward.** With the rotor origin at the measured axle point `(0, 36, −10.26)`, the back of the blades sits at z = −9.69, which is 0.4 studs inside the eave. Mount the origin at **`(0, 36, −11.25)`** instead, yawed 180° (the file's hub cap faces +Z, the tower front is −Z). Blade backs then clear the eave by 0.6, and the hub's rear boss sinks 0.8 into the eave so it looks like the axle enters the cap.
- **Do not resize the rotor MeshPart to 34.** Its bounding box is 28.7 × 28.7 × 3.12 because the sails sit in an X. 34 is the swept circle. Import at file size.
- **Tweak 2 (optional) — the dark triangle under the eave.** It is acceptable, and it reads as eave shadow or soot. It will not be hidden by the rotor: the hub disc only covers down to about y = 32.75, and the stain runs from roughly y = 28 to 34, so most of it shows between the two lower blades. If it bothers anyone in Studio, cover it with one timber axle bracket in hub brown (`#5A3E28`): a 5 × 4.5 × 1.4 Part centred at local `(0, 30.5, −9.0)`. That sits 1 stud behind the blades and also sells the axle mount.
- **Watch item — red on orange.** The sail red (`#D94B3D`) is close to the tower plaster. The cream stripes and dark lattice carry the read, and about half of each blade is against sky. If it mushes in Studio, darken `Mat_RotorCanvasRed` there; it is its own slot.
- **Note — the tower is stretched.** The generated mesh was scaled ×1.31 in X/Z and ×1.75 in Y to reach 24 × 54 × 24. It still reads well in the screenshot, so no action.

## Trampoline seating ruling

**Rule for `Kit.trampoline`: the bed top is always flush with the hitbox top, at one mesh scale and one footprint. Only the hitbox height differs, and anything below the deck is buried.**

- **Why C1 cannot go to 2.75:** the master plan's checksum covers every collidable part's size and position, and the `BouncePad` hitbox is `CanCollide = true`. Raising it would break the checksum and lift every top-bounce apex by 1.35, so the kept PBs would no longer be comparable.
- **Signature:** add an optional fifth argument, `height`, defaulting to `1.4`. Flow Lab's `tramp()` and `Kit.bounce` stay untouched, so C1's hitboxes stay byte-identical.
- **Hitbox:** `10 × height × 10` centred on `pos`, as now.
- **Mesh scale:** uniform 0.935 everywhere. That gives 10.4 wide × 2.57 tall, the same 0.2 overhang per side as today's placeholder frame. At file scale (11.12 wide) the pad would hang 0.56 outside the hitbox.
- **Mesh position:** origin at `hitboxTop − 2.57`.
- **C2 / C3:** pass `height = 2.6` with `pos = deckTop + 1.3`. Feet land on the deck (0.03 buried). Opus must re-run every trampoline assert with pad top = deck + 2.6 instead of deck + 1.4, or trim Power to keep the same apex.
- **C1:** nothing passed, hitbox stays 1.4. The bottom 1.17 studs of leg are buried in the deck, leaving about 1.07 studs of open air under the pad. It reads as a low backyard trampoline, and the springs, pad and mat are untouched. I accept that as the C1 compromise; squashing the mesh in Y or shrinking it to fit would both look worse.

## Carry-overs still open from the first gate

- CliffSkirt tan rock and saturated green do not match Flow Lab's purple and mint. Use them on the green districts only, or recolour through the two slots.
- FungiCluster caps still depend on Studio emissive and a small light for the bioluminescent read.

## Gate result

Import now: Trampoline, HangingLantern, WindmillRotor, CliffSkirt A/B/C. WindmillTower is cleared for Phase C3 with the rotor mounted at z = −11.25.
