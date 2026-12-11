# Feature Library: art direction per family (Art Director, 2026-12-11, v2)

Answer to the Gameplay Producer's request in `decisions.md`. The in-world identity of each feature is the column "In the
village" of `feature-library.md` (owner-approved; that column is the source of truth, this file never renames a feature).
This file says how each FAMILY looks, which uploaded pieces it borrows today, and which need a new model after launch.
All ids: `assets/export/asset_ids.json`. Variants: `L2_*` MaterialVariants (`studio/materials.luau`).

## One hand: the rules every family follows
1. **Five materials, nothing else.** Timber `L2_Planks` / `L2_Bark` (honey, never red-brown); stone `L2_StoneFace` /
   `L2_Flagstone` (pink-cream); stucco `L2_Stucco`; cloth `L2_Peel` (cream) / `L2_CanvasCoral`; metal `L2_Bronze` straps,
   hoops and hinges. Plants: `L2_Leaf`, `L2_Petal`, `L2_PeelInner`, `L2_Moss`. No bare SmoothPlastic, no Neon.
2. **Colour code, never broken.** Teal `#2FB8A6` = the part you USE (stand on, grab, step into). Coral `#F2785C` = a tell: it
   moves, drops or pushes. Cream = neutral cloth and wind. Aqua = water. **Gold / saturated yellow = bananas and golden
   bananas ONLY.** Consequences: honey is dark amber-caramel, not yellow; the banana-peel slip is a cream-rose Heartroot
   peel with a coral edge, not a yellow banana skin; cannons are timber and bronze; "festival colours" means coral, cream,
   teal and the rose of the petals, not a rainbow. Lilac for the soft bounce and royal blue for the fixed spring pad are
   accepted as the two bounce codes (they exist in the Kit already).
3. **Glow** only on lantern pods, lit windows and water. Lantern platforms (Phase / Switch) are lanterns, so they may glow
   warm when solid. Low gravity is shown with rising petals and a soft lavender tint, not a glowing sphere.
4. **Motion is shown by cloth, water or petals**: streamers blow the way the wind pushes, stripes wound on a drum show its
   spin, petals rise in an updraft, a rope creaks before a plank drops. Never arrows of light.
5. **Feet and fixings.** In water: the pink stone foot (`L2_FootSkirt_A`, `L2_KR_PierFoot_5`). On a deck: a bronze strap or
   a rope lashing. Hanging: a rope to something that could carry it (`L2_CraneArm`, a gantry, a mast). Nothing floats
   without a reason the world gives (cloud tufts, leaves on the breeze, bubbles, balloons are the reasons).
6. **Silhouette first.** Each family has ONE outline a player learns at speed (below). A feature may be restyled per
   district, but never loses its family outline or its colour code.
7. **Why is it here?** Every placement carries the `Why` line (story + route). The Art Director's extra test: would a
   villager have put this thing in this spot? A cannon stands on a loading deck facing a deck you can see; a lily grows
   in water; a gust needs a gap between tall walls. If the answer is no, move it or cut it.

## A. Surfaces (10): things you run across
- **Outline:** flat inlays, flush with the floor they sit in, with a 0.3 raised kerb or rim so the edge reads at speed.
- **Look:** slick peel and boost = `L2_PeelInner` runners, glossy rose-cream; the boost adds coral chevron stitches and teal
  edge strips. Honey = dark amber-caramel pool with comb cells pressed in, a drip over the edge. Mud = lavender-brown,
  matte, with `L2_MossPatch_*` at the rim. Water skim = aqua with `Skywater_Caustic`, stone rim. Rubber wall = quilted coral
  and cream cloth pads laced to the wall. Conveyor vine = woven `L2_Leaf` / cream belt between two timber drums. Sticky
  wall = `L2_VineDrape_A/B` over stucco. Quarter pipe = `L2_Planks` staves on bronze hoops (a cut barrel). Slide tunnel =
  the chute family.
- **Borrow now:** `L2_ChuteTrough`, `L2_ChuteHead`, `L2_ChuteEnd`, `L2_ChuteTrestle` (tunnel, chutes); `L2_ChannelKerb*`,
  `L2_KR_Coping_12` (pond and inlay rims); `L2_MossPatch_A/B/C`, `L2_FlowerBed` (mud beds); `L2_VineDrape_A/B`, `L2_Vine`.
- **New model after launch:** none needed; two tiling textures (honey comb, woven belt) would lift it.

## B. Moving platforms (17): things that carry or drop you
- **Outline:** a plank deck you could lift with a crane: boards, an edge beam, a visible hinge, rope or float.
- **Look:** every standable top is `L2_Planks` with the teal band on the edge you board from. What makes it move is
  visible: the seesaw's barrel, the raft's float logs, the lift's rope and pulley in a goods-elevator frame, the swing
  platform's crane arm. Crumble planks are the same boards gone grey-lavender with frayed lashings and a coral rag (the
  tell), no scroll ends, no teal. Lily pad = `L2_Leaf` disc with a notch and one `L2_Petal` blossom. Drifting leaf = a big
  `L2_Leaf` blade, curled rim. Fading cloud = `L2_Cloud` tuft, paler as it fades. Bubble = clear with a rose rim, pops to
  petals. Flip panel = a shop sign or shutter on bronze pivots (coral edge: it moves). Phase / switch blocks = square paper
  lanterns in timber frames, warm when solid, dark frame only when not; switch pairs use teal vs coral paper. Ferris wheel
  = pinwheel-family timber wheel with plank gondolas. Hamster drum and log roller = timber with cream / coral cloth
  stripes wound round. Rope bridge = planks on two ropes between `L2_BridgePost`s. Timed plank = plank with a bronze nose
  out of a stucco wall slot with a stone sill; its stripe is teal, coral before it pulls in.
- **Borrow now:** `L2_KR_DeckEdge_12`, `L2_KR_DeckScroll`, `L2_DeckStraight*`, `L2_DeckEdgeBeam` (all decks);
  `L2_Barrel` (seesaw fulcrum, raft floats); `L2_CraneArm` (swing platform); `L2_Crate`, `L2_CrateStack` (pallet loads);
  `L2_KR_LampBracket`, `L2_KR_PierPost_12`, `L2_KR_PierCapital_5` (lift frame); `L2_BridgePost`, `L2_BridgeSpan`,
  `L2_RopeBridgeFar` (rope bridge); `L2_KR_Window` shutters, `L2_Awning_A/B` (flip panels); `L2_HangingPod`,
  `L2_LanternPost` (lantern blocks); `L2_CloudWisp`, `L2_Cloud_A` (cloud tufts); `L2_PinwheelPost` (ferris axle).
- **New model after launch:** lily pad + blossom; ferris gondola; goods-elevator cage; paper-lantern block.

## C. Launchers and air (13): things that throw or lift you
- **Outline:** a fat round body on a stone cradle, aimed where it sends you; or, for wind, a mast with cloth.
- **Look:** cannon, slingshot and catapult are one family: `L2_Bark` barrel or arm, three `L2_Bronze` hoops, coral cloth
  collar at the business end, teal rim on the part you step into, pink stone cradle; the target deck flies a cream landing
  pennant. Spring pad keeps the Kit trampoline (royal blue bed) in the `L2_Trampoline` frame. Puffcap = fat `L2_PeelInner`
  cap (lilac-rose, cream speckles) on a short bark stalk with a leaf collar. Geyser = carved stone lip in the water, aqua
  jet, bubbles first. Updraft = round stone windmill vent with a bronze grille, petals and cream ribbon tails rising.
  Gust = a mast with a cream windsock and coral streamers blowing the push direction. Wind hoop keeps `L2_LaunchHoop`.
  Bumper = a mooring bollard wrapped in a coral rope fender. Balloons = coral / cream / rose cluster on one rope, the
  handle teal. Pole vault = a flag pole with a cream pennant and a teal grip band.
- **Borrow now:** `L2_Barrel` (barrel stand-in), `L2_FootSkirt_A` (cradle), `L2_Trampoline`, `L2_LaunchHoop`,
  `L2_LaunchHoop_Ribbon`, `L2_Windsock`, `L2_Bunting`, `L2_KiteMast_Sway`, `L2_SkyMast_Sway` (wind tells), `L2_Bollard`
  (bumper), `L2_Blossom`, `L2_Sprout` leaves (puffcap collar), `L2_LanternMast` (vault pole).
- **New model after launch (highest value of all families):** the cannon / slingshot / catapult trio; the puffcap;
  the vent grille; the balloon cluster.

## D. Rides and grabs (10)
- **Outline and look are set** by the ride kit (`new-assets-rides.md`, `new-assets-rides2.md`): timber gantries, candy
  rope, every grab is a TEAL BAR at chest height (D39). New rides follow it: the crane hook is `L2_GrappleRing` on a
  `L2_CraneArm`; drying racks are `L2_MonkeyBarFrame` + `L2_MonkeyBarRail` with `L2_BarRung`; the harvest cart is
  `L2_Cart` on a `L2_Rail_12` pair (leaf boat = a curled `L2_Leaf` hull); the rain pipe is a bronze-banded `L2_ChuteTrough`
  closed over, mouth with a teal rim; the water current is a `L2_ChannelKerb` channel with `Skywater_Flow`.
- **New model after launch:** leaf boat; rain-pipe mouth and elbow.

## E. Hazards (6): always telegraphed
- **Outline:** the thing that hits or pushes you is the biggest shape in view and wears coral.
- **Look:** pendulum log = a `L2_Bark` log with two coral cloth bands on ropes from a `L2_CraneArm`. Boulder = a runaway
  coconut: round, bark-brown, three dark eyes, rolling down a planked gutter with kerbs. Waterfall = `L2_FallSheet` from a
  stone spout. Peel slip = cream-rose curled peel, coral edge. Collapsing path = family B's crumble boards in a row.
  Airship deck = a plank deck under a cream / coral sail with kite tails.
- **Borrow now:** `L2_CraneArm`, `L2_FallSheet`, `L2_Boulder_A` (coconut stand-in, tinted bark), `L2_SailWall_26`,
  `L2_Kite_A/B`, `L2_DeckStraight`.
- **New model after launch:** coconut; airship hull.

## F. Doors and secrets (6)
- **Outline:** a framed opening in a wall you already believe in (stucco frame with quoins), never a free-standing gate.
- **Look:** plate = bronze disc in a flagstone ring, teal rim. Gates = timber lattice or plank doors in the gate family.
  Timed door = doors with a small bronze bell above (it chimes its rhythm). Key = bronze, big bow, on a coral ribbon.
  Secret wall = stucco with a hairline crack and one loose vine: findable, not signposted. Ring run = `L2_LaunchHoop`s
  with cream tails; the prize stand is a market stall.
- **Borrow now:** `L2_GateDoors`, `L2_GateDoors_Grand`, `L2_SmallGate`, `L2_GrandGate`, `L2_GateLantern`, `L2_GateSteps`,
  `L2_KR_Door`, `L2_KR_Quoin_12`, `L2_NoticeBoard`, `L2_MarketStall`, `L2_LaunchHoop`.
- **New model after launch:** key; plate.

## The training yards
Scrap rigs the runners built themselves: the same pieces, lashed with rope, patched cloth, chalk marks on a `L2_NoticeBoard`
per station. No station plinths in a foreign colour; the ground is `L2_Flagstone` with `L2_PavingEdge`.

## Dressing by tag (how this reaches the place tonight)
`src/tools/maps/KiteRunDress.luau` has `dressFeatures(mapRoot)`: it restyles every feature model it finds BY TAG with the
materials and colours above (greybox parts first; a kit mesh only where one clearly fits). It is run on Kite Run and may be
run on any map root. New Blender models come after launch, one lineup pass per family in the order C, B, E, D, F, A.
**No new image is needed for tonight.** For the after-launch models one kit sheet per family (six sheets) would be the
proper first reference; that is a request to the owner, not something this run generates.
