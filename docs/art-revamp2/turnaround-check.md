# Cross-view consistency check (every turnaround, before approval)

Owner rule (2026-12-10): things must make sense and flow together — across views, across assets, across areas. A turnaround is not approved until every view is geometrically consistent. A painted view that contradicts the others is not trusted; the plan is derived from the agreeing views or from the Blender blockout.

## Procedure
1. **Count table.** For each feature, write what each view shows: front / back / left / right / top / 3-4s. Features at minimum: number and bearings of feet, legs, arches, openings; number of tiers; where each attached part sits (stair, hut, door, lamp); crown/roof shape and its number of petals / ridges / curls; which way asymmetric things point; overall width : height.
2. **Geometry test.** For each row ask: can one solid object produce all of these? (e.g. the sum of legs seen in four elevations must equal the legs in plan; a part on the back-right appears right in front, left in back, far side in the right view, hidden in the left view; an odd-count pinwheel cannot look mirror-symmetric from both front and back.)
3. **List every contradiction** with the views involved, and say which view is right and why (approved key art first, then gameplay geometry, then majority of views).
4. **Fix the offenders only**, with the agreeing views + approved key art + asset card as inputs. Never regenerate from scratch.
5. **If the image model cannot make a view agree after one retry, stop asking it to invent geometry.** Build a massing blockout in Blender (primitive level, colour-coded parts), render every view orthographically from that ONE model, review the massing against the approved art, and have the image model paint over each render ("keep every silhouette edge; add materials and detail only"). Views then agree by construction.
6. Record the count table in the asset card. A later rework is checked against it view by view.
