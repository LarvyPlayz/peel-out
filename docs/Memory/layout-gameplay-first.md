---
name: layout-gameplay-first
description: Map layout is designed from parkour gameplay, never copied from reference images (images = look only)
metadata:
  type: feedback
---

Reference images decide the LOOK, never the LAYOUT. Image generators make "six-finger" layout mistakes (pads aimed at nothing, stairs to nowhere, floating rings, unreachable waterfalls). For every map:
1. Lay out routes gameplay-first: every pad/ring/stair/ledge/kick wall/slide has a purpose, a readable landing and a destination; you can see where to go next from each spot.
2. Space gaps and arcs from real Config movement numbers (walk 20 / sprint 30, jump, KickOut/KickUp, hoop/pad speeds) and verify each arc lands.
3. Write the route graph (node → move → node, distances) into the area's layout doc.
4. Play-test every route in Studio (Opus agent), fix what doesn't connect.
5. Oracle signs off layout separately from art, only after MULTIPLE checks: a play-test of every route (including missed jumps, recovery and dead ends), a flow and fun pass (chains, route choices, easy and skill lines), and a second-opinion review from another AI judged by the Oracle. Repeat until two passes in a row find nothing important. Lock the layout before any art work: changing it later means redoing art. Then do a coverage audit: every greybox piece maps to an approved art asset, and anything missing gets new refs, a model and textures through the normal loop. Nothing is left as bare greybox. Then dress it with the look from the refs.

**Why:** owner (2026-12-10) spotted nonsense layouts in concept images and said the built map must never end up like that.
**How to apply:** any map/area build or redesign. See [[art-revision-process]], [[owner-working-style]].

**Update 2026-12-11 (owner):** too much play-testing. Use one probe pass per built batch (including misses), then fix and move on; no repeated two-clean-round gates. GPT lays out sections from Config numbers so the first build is usually right. See [[owner-working-style]].
