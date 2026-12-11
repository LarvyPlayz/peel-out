# Blender Art Gate — Fable 5.2 judgment (2026-12-10)

Judged from the 12 images in `assets/preview/` only (one camera angle each). No mesh files, scripts, or Studio state were inspected.

## Verdict table

| Asset | Verdict | Why |
|---|---|---|
| Trampoline | **REDO** (parametric, not a redesign) | Reads as a blue disc / launchpad. Legs are 3 grey stubs under a solid grey under-disc; no air gap, no springs. |
| HangingLantern | **APPROVED WITH TWEAK** | Hex frame, iron ring, amber panes all read cleanly and chunky. The tassel reads as a cork/knob, not a tassel. |
| FungiCluster_A | **APPROVED** | 5 stout domes, clean silhouette, no fragile bits. |
| FungiCluster_B | **APPROVED** | Same; best cap-size contrast of the three. |
| FungiCluster_C | **APPROVED** | Same; tall/short stagger reads well. |
| WindmillRotor | **APPROVED WITH TWEAK** (scale only) | Stocks, lattice, hub and bolts are solid and well-proportioned. 25 studs is undersized for a 24-wide tower. |
| CliffSkirt_A | **APPROVED WITH TWEAK** | Chunky strata, scalloped grass lip, not noisy. Flat shading exposes the quad grid on the face. |
| CliffSkirt_B | **APPROVED WITH TWEAK** | Same as A, and too close to A to count as a variant. |
| CliffSkirt_C | **APPROVED WITH TWEAK** | Best of the three: the two-lobe underside gives a real silhouette change. Same grid issue. |
| Phase A Studio | **APPROVED** (with carry-overs) | Banana reads as banana, no magma or speckle visible, trampoline placeholder is a clean upgrade. |

## Blender tweaks before Studio import

1. **Trampoline:** delete the solid grey under-disc and replace it with an open tube frame ring plus 4 U-legs that splay about 0.5 stud outside the pad silhouette.
2. **Trampoline:** raise the bed to at least 0.22 × diameter (about 3 studs on a 14-stud bed) and use a leg tube radius of about 0.3 stud. A slight bump will not fix it; roughly double the current height.
3. **Trampoline:** add a light-grey spring band with 16–24 radial notches between the black mat and the blue pad, and even out the wobbly pad rim on the left.
4. **HangingLantern:** lengthen the tassel to about 2× and taper it (bead cap, then a flared skirt) so it stops reading as a plug.
5. **WindmillRotor:** scale to **34 studs** diameter (about 1.4 × tower width). 25 looks like a pinwheel on a 24-wide tower; 36 is the ceiling.
6. **CliffSkirt A/B/C:** shade smooth with auto-smooth at about 40°, or planar-decimate the face, so the displaced-grid checker disappears and only the ledge creases stay sharp.
7. **CliffSkirt_B:** differentiate it from A with an off-centre single lobe or an asymmetric taper on the underside.
8. **CliffSkirt A/B/C:** make the left and right end profiles identical across all three, or plan a 1-stud overlap, because the ledge lines currently terminate at a flat cut and will seam when tiled.

## Notes per asset

- **Trampoline:** the centre target ring is fine as a gameplay affordance. If the bounce surface has to stay low for gameplay, keep the collision part separate and let the visual mesh be taller.
- **HangingLantern:** there are small notch artifacts where the right-hand posts meet the lower band. They are minor and will not show at game scale.
- **FungiCluster:** the caps are one flat cyan, so the bioluminescent read depends entirely on Studio (Neon or emissive caps plus a small PointLight). Check them in the dusk lighting.
- **FungiCluster:** FlowLab already has red-and-white spotted mushrooms. Keep the cyan clusters in a different district, or the two styles will clash.
- **WindmillRotor:** the 34-stud size needs hub height above 17 studs plus roof and ground clearance. I could not verify the tower height.
- **WindmillRotor:** only the front view was rendered, so blade and hub thickness is unjudged. The sails read as red/cream checker rather than stripes, which suits the cozy look.
- **CliffSkirt:** the tan rock and saturated green lip do not match FlowLab's purple walls and mint tops. Use them only on the green districts, or keep rock and grass as separate material slots so Studio can recolour them.

## Phase A Studio check

- **Banana colour:** confirmed. It is golden yellow with a brown stem and reads instantly. It leans slightly amber; an optional nudge toward about (255, 221, 60) would make it more lemon-yellow.
- **Magma / speckle:** confirmed gone in all three shots. The tall cream wall-run walls still show a fine material grain in the day shot; confirm that is intended.
- **Trampoline placeholder:** a clean upgrade with the right colours (blue pad, black mat, white ring, grey legs). It has the same low-disc problem as the Blender mesh, which the redo fixes.
- **GrapplePoint:** the cyan glowing ball is still visible at the top of the slide in both the day and dusk shots. Replace it with the brass ring in Phase C.
- **Dusk:** very monochrome blue-purple, but the silhouettes and warm lantern pools still read.
- **Sign:** the "KICK SID… THE…" sign is clipped behind the navy block in the banana shot. This is probably just the camera angle; check it from the player's approach.

## Gate result

Import now: FungiCluster A/B/C. Import after one-line fixes: HangingLantern, WindmillRotor, CliffSkirt A/B/C. Blocked: Trampoline, until it is rebuilt and re-previewed from a lower three-quarter angle that shows the legs.
