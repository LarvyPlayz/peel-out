# PEEL OUT — Standing Project & Workflow Rules

1. **Dedicated Tag Maps:** Don't build only linear running courses. Build compact, 3–4 layer, continuous-loop **Tag Arenas** (over/under/around chase routes, zero dead ends) and wire them into `RoundService` map rotation.
2. **Visual-First Asset & Map Pipeline (with Fable 5.2 Art Gate):**
   - **Oracle (Fable 5.2) directs & judges:** Fable decides which reference images to generate and writes the visual briefs. After lightweight `image-generator` (`flash`) generates **2–3 candidates**, **Fable visually inspects and judges them**—rejecting anything that looks off, unnatural, or "sci-fi launchpad"-y and redoing it *before* we ever run `generate_mesh` or build with it.
   - **Grounded stylized look (natural, not sci-fi slop):** Everyday objects (trampolines, monkey bars, bridges, windmills, rocks, trees) must read immediately as charming, stylized versions of **real objects** (e.g., a real round trampoline with black bounce mat, colored safety spring pad, and tubular metal legs—not a glowing alien launchpad). Playful fantasy touches (spotted bouncy mushrooms, fireflies, glowing golden bananas) stay whimsical and distinct.
   - Feed only **Oracle-approved** references into Roblox Studio's `store_image` → `generate_mesh(hintImage=...)`.
   - **Show in-game Studio viewport screenshots in chat** right alongside progress so the owner can visually see how every model and map looks in-game as we go.
3. **Model Roster & Usage Discipline:**
   - **Claude Fable 5.2 (`high`)** — Oracle (architecture, physics root-cause specs, security/DataStore audits).
   - **Claude Opus 5.5 (`high` default, `medium` for small edits)** — Main Luau & map implementer.
   - **GPT-6.2 Astra (`medium` / `high`, never `xhigh`)** — Studio sync, asset generation, Play Solo acceptance verification, and screenshots.
   - **Gemini 4 Neon** — Coordinator, research, diff reviews.
   - **Image Gen** — `image-generator` (`flash`) for low-usage concept/asset references.
4. **Progression & Monetization Split:**
   - **Speedrun Time Trials & Speedrun Leaderboard:** 100% pure skill, zero P2W.
   - **Multiplayer Racing + Tag + Casual Progression & Regular Leveling Leaderboard:** Full-body unlockable character skins, speed trails/auras, tag finishers & podium emotes, leaderboard prestige tags/crowns, animated glowing pets/companions, and social server events (*Banana Rain*, *2× Luck*, *Chaos Round*).
5. **Intentional Living 3D Art & Animation (Zero Random Floating Dots, Zero Obby Blocks):**
   - **Every glow must BE a real, intentional world object**—never random floating colored orbs/dots. Use bioluminescent fungi/blue glowing mushroom clusters, gently swaying hanging lanterns, pulsing crystal formations, turning windmill blades, shimmering waterfalls, fluttering winged fireflies/butterflies, and animated glowing pets/creatures.
   - **Use real 3D modeling (Blender + `generate_mesh` with Oracle-approved references) & animations** so worlds look like a handcrafted indie game (smooth, connected, alive, animated), not a static blocky Roblox obby.
   - **Oracle (Fable 5.2) judges all other judges** (Opus, Astra, Neon) into one cohesive direction, and the owner has final sign-off on plans and visual references.
