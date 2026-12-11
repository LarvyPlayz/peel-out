# PEEL OUT investor deck content (12 slides)

Text for the lead to lay out as a deck. Each slide lists its **image**. Use real Studio frames, or paint-overs of them marked "Concept paint-over of in-game frame". Market numbers come from `docs/promo/market.md`. Quote them only with their source line, and replace the `[MARKET: …]` tags once that file has landed.
**Honesty rules:** PEEL OUT is pre-launch: no players, revenue or retention data exist yet, so state none. Every screenshot is real gameplay or labelled as a paint-over. Amounts in the ask are `[OWNER]`.

---

## 1. Title
**PEEL OUT**
*Feel-first parkour in a cosy sky-village. Built for Roblox.*
- Footer: Pre-launch · [OWNER: contact line]
- **Image:** K1 banner (`docs/promo/art/K1_banner_r*.png`), or `docs/art-revamp2/refs/key/KR1_kiterun_start_paintover_r1.png` labelled "paint-over of an in-game frame".

## 2. The opportunity
**Movement is one of the most replayed ideas on Roblox. Few movement games feel great.**
- Roblox is one of the largest daily-use game platforms for teens and young adults. [MARKET: DAU, hours, payouts with source]
- Obbies and parkour sit in the top charts, built on run, jump and restart. [MARKET: top obby / parkour CCU and visits table]
- Most of them are static obstacle lists: tight jumps, instant fail, little momentum and a default-Roblox look.
- Premium parkour games outside Roblox prove players love flow and speed. [MARKET: VHOLUME / Cyber Hook Steam reviews]
- **Gap:** a Roblox parkour game with the feel of a premium movement game and a look that doesn't read as "Roblox".
- **Image:** split frame: a generic obby screenshot style (abstract grey blocks, no real game) | a PEEL OUT ride frame (`shots/kiterun/06_third_person_zip.jpg`). Don't show other games' real screenshots.

## 3. The game
**You're a Zippit, a tiny sky critter racing across a floating village built around a giant banana tree.**
- Sprint, slide, wall-kick and swing; catch zipline bars, grind rails and swing round poles without pressing a button.
- Run courses for medals and leaderboards, hunt golden bananas, show off in the village.
- Hard but fair: instant restart, no randomness, the same physics for everyone.
- **Image:** T1 thumbnail (zipline) + small inset of the Zippit (`shots/kiterun/13_rail_3p_pose.jpg`).

## 4. The core loop
```
Run a course  →  bananas + XP + medal  →  shop (trails, skins, pets for banana income only)
     ↑                                                         ↓
 daily quests · login streak · beat your ghost  ←  harder courses unlock with level
```
- Every session ends with something to buy, hatch or beat.
- A 30-second run is the unit: short enough for phones, deep enough for speedrunners.
- **Image:** loop diagram over a dim course frame (`shots/kiterun/05_overview.jpg`).

## 5. What makes it different (1/2): feel-first movement + Rides
**The first thing a player notices is how it moves.**
- The movement model was measured against a reference movement game and tuned frame by frame (fixed 60 Hz maths, self-tests on every build).
- **Rides:** zipline (Kite Line), grind rail (Peel Rail), corner swing (Ribbon Post), and new: vertical swing wheel (Pinwheel) and glide kite. Each one catches you in the air without a button press, keeps all your speed, and your release moment decides where you fly.
- Rides chain: rail → hop to the next rail → swing pole → landing, in one breath. This is the clip players share.
- **Image:** 3-frame strip: catch · ride · release (frames from the final trailer footage; rough frames from `promo/footage/`).

## 6. What makes it different (2/2): a hand-crafted look
**It shouldn't look like default Roblox, and it doesn't.**
- One art direction for the whole world: a warm stucco sky-village at golden hour, painted timber, teal for everything you can grab, gold only for bananas ("soft world, loud gameplay").
- Every model is hand-built in Blender, textured with one shared material system, and checked from all sides before it ships.
- Living world: swinging lanterns, butterflies, flowing water, all chosen for a reason.
- **Image:** before | after: greybox Studio frame (`shots/kiterun/14_start_rope.jpg`) | the dressed course from the same camera (final capture), or the approved paint-over `KR1_kiterun_start_paintover_r1.png` labelled as target.

## 7. Monetisation: fair by design
**Nothing you can buy makes you faster.**
- Cosmetics: trails, skins, hats; companion pets that boost **banana income only**, never movement, timers or leaderboards.
- Game passes (proposed): VIP 399 R$ · 2× Bananas 299 R$ · +2 Pet Slots 149 R$. Banana bundles 25–199 R$. Odds shown on every egg, with a PolicyService check and a direct-buy alternative where paid random items aren't allowed.
- Speedrun boards stay pure skill, so records keep their value and players trust the game.
- Roblox revenue model: Robux spend → Developer Exchange. [MARKET: DevEx rate + creator payouts, with source]
- **Image:** shop screen from Studio (`docs/ship/shots/06_phone_shop.jpg`) + trail on a running Zippit.

## 8. Retention
**Built-in reasons to come back tomorrow (all in the build, untested with real players).**
- 3 daily quests + 1 weekly, a 7-day login calendar, a streak counter.
- Medals (Bronze → Rainbow) per course, personal-best ghosts, server-timed leaderboards with anti-cheat.
- Banana Hunt: 20 hidden bananas per map, any order. Routing gives speedrunners a skill ceiling.
- Onboarding hints, a settings menu, touch and gamepad controls. Phone layout checked in the device simulator.
- **Metrics we'll report after launch:** D1 / D7 retention, session length, payer conversion. No numbers exist yet.
- **Image:** quests and daily-calendar UI frame (`docs/ship/shots/05_phone_quests_daily.jpg`).

## 9. Roadmap
| When | Milestone |
|---|---|
| Now (Dec 2026) | Core movement signed off; 5 Rides built; Kite Run 2.0 course being dressed; shop, quests, pets, badges and analytics in the build |
| Launch | Kite Run 2.0 + the Peelhaven sky-village hub + the original courses; Practice and Ranked modes; leaderboards |
| Launch + 1–2 months | Tag modes (Classic, Infection, Banana Bomb) on the village map; live race events; Sky Pass season 1 |
| Launch + 3–6 months | New themed worlds (Twilight Forest, Candy Galaxy), more Rides, creator / speedrun community tools |
- Dates after launch are plans, not commitments. **[OWNER: confirm the dates]**
- **Image:** the village map, top view (`docs/art-revamp2/shots/layout2/top.jpg`) with zones labelled.

## 10. AI-native production
**A small team shipping at studio speed.**
- One person directs a team of AI agents, each with a clear role:
  - an **Art Director / reviewer model** checks every brief before work starts and every output after;
  - **builder agents** write the game code, build the Blender models and wire them into Studio in parallel;
  - a second model does **layout maths** (jump gaps, ride trajectories, landing windows) and generates **reference images**.
- Hard rules in a shared memory (an Obsidian vault): review before every job, at least two revision rounds per image, measure instead of guessing, one Studio writer at a time.
- Output so far (Dec 9–11, 2026): ~20,000 lines of Luau across 47 scripts, 135 Blender build scripts, 700+ model renders, 120 reviewed reference images, and a 5-ride parkour system from zero.
- **Why it matters:** content is the bottleneck for Roblox games, and this pipeline makes new courses and art fast and cheap without lowering the bar.
- **Image:** pipeline diagram: Brief → Review → Build (code / Blender / Studio) → Review → Ship, with a lineup of Blender renders (`docs/art-revamp2/shots/blender/pass17/` or `pass22/pinwheel_6views.png`).

## 11. Market
- [MARKET: 3–4 headline numbers from `market.md`: Roblox DAU, creator payouts, top parkour / obby CCU + visits, one trend]
- Where PEEL OUT fits: [MARKET: 2–3 bullets from "Where PEEL OUT fits"]
- Risks we plan for: discoverability (short-form clips are built into the design: rides chain into shareable moments), short hit lifespans (courses and seasons are cheap to add with the pipeline), platform dependency.
- **Image:** a simple bar chart of the top movement / obby games by CCU (from market.md data; source line under it).

## 12. The ask
- Raising **[OWNER: amount]** for **[OWNER: % / instrument]**.
- Use of funds: **[OWNER]**, e.g. launch marketing (creator / short-form campaigns), sound and music, playtesting at scale, live-ops for the first seasons.
- Milestones this funds: **[OWNER]**, e.g. launch date, first season, first new world.
- Contact: **[OWNER]**
- **Image:** the trailer's end card (`promo/trailer/out/peelout-trailer.mp4` last frame) or the K1 banner.

---
### Speaker notes (short)
- Lead with the trailer (30–45 s) before slide 2 if the meeting allows video.
- If asked about traction: "Pre-launch. Here's what's in the build and what we'll measure in week one."
- If asked "why AI": the moat is iteration speed plus a quality bar enforced by review, not "AI-generated content". Every asset is reviewed and hand-directed.
