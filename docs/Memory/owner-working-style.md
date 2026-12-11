---
name: owner-working-style
description: "How the PEEL OUT owner wants work done in general: big intentional updates, measure don't guess, fix feel without removing abilities"
metadata:
  node_type: memory
  type: feedback
  originSessionId: 291304d9-44ea-407f-89ed-5e7687c7fadb
  modified: 2026-12-11T01:40:34.763Z
---

Cross-cutting lessons from the owner (2026-12-09..10):
- **Bigger updates, keep going.** Don't stop early or hand back partial work; usage is approved for ambitious passes. But everything must be **intentional**: each job states what it fixes/adds, or it's skipped.
- **Measure, don't guess.** When matching the reference game, take real data (owner plays while we record screen + keys via scratchpad/rec.ps1, or drive it via burg.ps1). The owner noticed when I only "looked at the number" instead of the felt result (sideways drift bug was a Humanoid read-order issue, not a tuning number).
- **Fix feel by changing how something works, never by taking an ability away** (e.g. corner kicks: kick further off the wall, don't block kicks).
- **Owner tests by feel and gives % tweaks** ("+8%", "−5%"); apply exactly, keep values config-driven, and put them in-game quickly ("put me in test mode").
- **Never end a run because usage ran out.** The owner may be asleep or away. Work in stages, update HANDOFF after each one, stop starting new work around half of a session, and always finish with a clean wrap-up.
- **Hand-off notes are extremely important.** When usage runs high or a session ends: leave Studio saved and working, and write a HANDOFF.md (state of each workstream, what is approved, what is in progress, exact next steps, refs, risks, how to verify nothing changed). A new session starts by reading the latest HANDOFF.md and then continues exactly from it, so things keep working the same as before.
- **Match effort to the task.** Big art and movement work gets the full workflow, but small utility tasks (like the Obsidian overview) get a light pass: short spec, one build, one quick review. Don't over-engineer side tasks.
- **Plain explanations, no jargon walls.** Show images/screenshots inline when reporting visual work.
- Log costly mistakes and design insights in [[lessons-mistakes]] / [[design-notes]] as they happen (★ repeats). Save durable lessons to memory proactively; reference images and docs live in the project `docs/` folder, registered as the Obsidian vault "docs" (open with obsidian://open?vault=9e1a7c3f5b2d4e60&file=Home; Home.md + Gallery.md, refresh via python scripts/gallery.py). Owner likes Obsidian as the place to store everything; the auto graph view is too noisy for them, so their main view is the Home.md dashboard (cards with hand-written summaries, styled by the CSS snippet .obsidian/snippets/peel-dashboard.css). When a key rule changes, update its card bullets in Home.md; docs/Memory is a junction to this memory folder so every memory edit is live in the vault.
- **Think bigger, use more resources (owner, 2026-12-11 afternoon):** "I've seen people make games that don't even look like Roblox anymore… you're not thinking big enough… this still seems so basic… making the parkour runs is taking so long… you're not calling GPT enough… we need more resources." Courses should be real courses (long, branching, vertical layers, set pieces, speed that builds), graphics should aim past the "Roblox look", and work should fan out: GPT sol designs level maths per section in parallel, up to 3 Opus builders (one Studio writer), GPT images alongside. (My reading: when a plan fits in one agent's afternoon it is probably too small for this owner — scope the ambitious version first, then parallelise it.)
- **Research comparable games widely** (2026-12-11): the original reference game was only for base movement. Study popular parkour, swing and momentum games (the owner rates the Roblox game Vholume) plus Reddit and forum player opinions, and learn the principles, never copy. Research file: docs/research/parkour-games.md.

- **Speed over ceremony (2026-12-11, overrides older "many checks" habits):** the owner said we play-test too often and take too long on non-graphical work. The target: a very good basis of the whole game in ONE night. Build big batches fast and in parallel, then run ONE test pass per batch, not after every change. Drop the "two consecutive clean rounds" gate for gameplay layout: one probe pass with deliberate misses, fix, move on. Take extra care only on graphics/look. Still never ship something broken: one real check before reporting done. Expect to get much more done than feels natural.
- **Speed on gameplay, care on graphics (owner, 2026-12-11 evening):** "You playtest a little too often… you're taking your time with things you don't need to. Only take your time on graphical things… be way more ambitious and expect to get things done, faster, but without messing up." For gameplay layout: GPT lays out, Opus builds whole sections in big batches, ONE probe pass per batch (misses included), fix, move on; don't re-check what passed; no two-clean-rounds gates unless the owner asks. Keep the full care loop (refs, turnarounds, Studio look check, phone cost) for visuals. One real player-view check before saying done. (This relaxes the layout-gate rule in [[layout-gameplay-first]] / [[art-revision-process]] for ship runs.)

**Why:** owner wants an assistant "trained" for this project across sessions.
**How to apply:** default to these in every PEEL OUT task. See [[peel-out-project]], [[art-revision-process]], [[subagent-model-roles]].
