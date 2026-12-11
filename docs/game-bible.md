# PEEL OUT — Game Bible (source of truth for every agent)

Read this before building anything. If a feature doesn't connect to the loop below, it doesn't ship.
Technical contracts (remotes, map names, attributes) live in `design.md`; this file is the *why* and the *what*.

## 1. The fantasy (one sentence)
You're a **Zippit** — a tiny, fluffy sky critter — racing, chasing and swinging across magical floating islands to gather **Golden Bananas**, the glowing fruit that keeps the Skylands floating.

Everything else hangs off that sentence:
- Bananas are the **collectible in runs** AND the **currency** (one word, no confusion).
- Islands float because of bananas → that's why every map is a floating island world and why bananas glow.
- Zippits are agile gliders → explains sprint/slide/wall-jump/grapple and a short **glide** (hold Jump in air = slow fall, no speed gain).

## 2. The player character: Zippit (original design)
- Chibi sugar-glider-like critter: big round head, huge sparkly eyes, soft fur, little glider flaps between arms and legs, fluffy tail, cream belly with a banana-gold heart mark.
- Default fur: warm caramel. **Skins** recolor/pattern the fur (this is the main cosmetic line).
- Every player is a Zippit (custom StarterCharacter). Readable silhouette in tag; "IT" Zippits glow red-orange.
- Animations stay snappy and cartoony (squash on land, tail streams behind at speed).

## 3. World & art direction (summary — full detail in `art-bible.md` by Neon)
Rule: **soft world, loud gameplay.** ~70% of what you see is low-saturation pastel; glow + saturation only on things you interact with.

| Theme | Where | Time/mood | Base palette | Accent (gameplay only) |
|---|---|---|---|---|
| Dreamy Sky Islands | Hub, Course 1 | golden-hour day | cream `#FFF4E0`, mint grass `#BFE8C8`, lavender rock `#C9B8E8`, peach `#FFD6B8`, cloud white `#F7F9FF` | banana gold `#FFC83D` + glow, grapple cyan `#5BE7FF`, portal pink `#FF7AC8` |
| Enchanted Twilight Forest | Course 2 | dusk, lanterns, fireflies | deep teal `#2C4A5A`, moss `#5E8C6A`, plum bark `#5A4466`, mushroom cap rose `#E89AB0` | same accents (they pop harder on dark) |
| Cosmic Candy Galaxy | Course 3 (post-launch) | starry night nebula | indigo `#2A2350`, nebula pink `#C98BDB`, star white | same accents |

Accent colors are **global and constant**: gold = collect, cyan = grab, pink = portal/teleport, warm stripe = wall-jumpable, red-orange = IT/danger. A kid learns this once and reads every map.

## 4. Modes (how speedrun + tag + courses fit together)
1. **Tag (the heart, social)** — rounds on tag maps (Hub "Sky Village" first). Modes: Classic, Infection, Banana Bomb. Random power-ups some rounds.
2. **Banana Hunt (the speedrun system, on tag maps)** — every tag map has **20 Golden Bananas** hidden across it, any order. Collect all, server-timed. Routing + movement skill = the high skill ceiling, exactly "speedrun the maps". Per-map global leaderboard. Available any time you're not in a tag round (solo servers, intermission, or a private hunt instance later).
3. **Courses (for the masses, obby-like)** — linear themed routes.
   - **Practice**: checkpoints, no leaderboard, reduced banana payout. Feels like an obby; anyone can finish.
   - **Ranked**: no checkpoints, R = instant restart, medals + leaderboard.
   - Difficulty: Course 1 Medium, Course 2 Hard (unlocks Level 5), Course 3 Insane (Level 15). **Rainbow medals are genuinely hard** — owner wants difficulty.

## 5. Difficulty philosophy
Hard but fair: instant restart, no RNG, clear accent colors, generous hitboxes on bananas, tight jumps. Skill expression comes from momentum (slide-hop, wall-jump chains, grapple flings). Medal times: Bronze = finish clean, Gold = good routing, Rainbow ≈ dev best. Practice mode is the pressure valve so the game stays mass-market.

## 6. The core loop (everything feeds the next thing)
```
Play (tag / hunt / course) → earn Bananas + XP (+ pet bonus %)
   → Bananas buy Sky Eggs (pets), Skins, Trails, Hats in the Hub shop
   → Pets boost Banana earning; cosmetics show off in tag
   → XP levels unlock harder courses + Sky Pass tiers
   → Daily quests / login calendar pull you back tomorrow
```
Session hooks: quest tracker always visible; "next reward" bar always visible; something to open/hatch every ~5 minutes of play.

## 7. Economy (numbers are starting points; tune after playtest)
- Earn: each banana in a run/hunt = 1; finish bonus = 10 (course) / 25 (hunt); first-time medal = 50/100/200/400 (B/S/G/Rainbow); tag win = 30, tag participate = 10; daily quest = 40–100.
- Practice mode payout = 25%.
- Sky Egg (common) 250 🍌, Crystal Egg 1,000 🍌, premium Robux eggs (odds shown).
- Pet rarities: Common 60 / Rare 28 / Epic 9 / Legendary 2.7 / Mythic 0.3 (%). Bonus: +5/+10/+20/+40/+75% bananas. 3 equipped (5 with pass).
- **Pets never affect movement, timers or tag.** Only banana income.

## 8. Monetization (each item answers "why would a kid want this *in this game*?")
| Item | Type | Why it fits |
|---|---|---|
| VIP | Game pass | Gold name + VIP cloud lounge in hub + Zippit golden-fur skin + 20% bananas |
| 2x Bananas | Game pass | Bananas are the currency; doubles everything you already do |
| +2 Pet Slots | Game pass | Pets are your income engine |
| Banana bundles | Dev products | Skip the grind to the next egg/skin |
| Premium eggs (Galaxy Egg etc.) | Dev products | Exclusive pets; odds shown; PolicyService gated with direct-buy alternative |
| Sky Pass Premium (per season) | Dev product | Premium track: exclusive skins, trail, pet, title |
| Exclusive skins / trails | Dev products / pass | Show-off in tag lobbies |
| Gifting | Dev products | Kids gift friends |
Never sold: speed, jump, timer, power-ups, tag advantages.

## 9. Progression & retention
- Levels (XP) with unlocks every level (title, emote, skin color, course).
- 7-day login calendar (day 7 = exclusive hat), streak shown.
- 3 daily quests + 1 weekly; quests always point at a mode ("Find 15 bananas in Banana Hunt", "Win a Banana Bomb round", "Get Silver on Course 1").
- Index book for pets/skins with completion rewards.
- Hub "Hall of Records": statues of the top-3 Banana Hunt record holders.
- Server-wide shouts: Legendary+ hatch, new world record.

## 10. Who builds what
- Lead (Opus 5.5): architecture, Studio building/imports, integration, reviews.
- Opus sub: Blender hero assets, movement upgrades (glide), pets/hatch FX.
- Neon (Gemini, medium): art bible, screenshot reviews, UI visual design.
- Astra (GPT-6.2): data schema v2, economy/quests/calendar, purchase code, reviews.
