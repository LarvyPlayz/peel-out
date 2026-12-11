---
name: subagent-model-roles
description: "Which model does what on PEEL OUT (Opus builds, Fable is Oracle, GPT images + second opinions), effort limits"
metadata:
  node_type: memory
  type: feedback
  originSessionId: 291304d9-44ea-407f-89ed-5e7687c7fadb
  modified: 2026-12-11T01:40:28.027Z
---

**NO GPT (owner decision via the lead, 2026-12-11 ~4:45 PM CST; overrides every GPT line below):** Claude only for maths, images and reviews. If something truly needs a new image, say so in the report instead of generating it. Level-design maths is done by the Opus builder (or Fable) from live Config. Scope as stated: "from now on"; ask before using GPT again in a later session.

Current roles (as of 2026-12-10, supersedes earlier notes):
- **Opus 5.5 agents do the building** (code, Blender, Studio), several in parallel and visible to the owner. The lead thread mainly wires, syncs, tests and relays.
- **Fable 5.2 is always the Oracle**: reviews and signs off every round, judges other models' work, and can act as Art Director orchestrating GPT + Opus. Fable can't generate images.
- **GPT** (Codex): gpt-6.2-astra low for images; gpt-6.2-sol for maths/measurement second opinions. Always get a second opinion from a different AI on non-trivial calls, then have Fable check it. The owner can reset GPT limits; don't ration it hard, but don't waste it.
- **GPT sol is the level-design maths PARTNER, not only a checker (owner, 2026-12-11):** for every new course section give it live `Shared/Config.luau`, measured ride exits, the route graph and the section goal; it returns positions, gaps, heights, trajectories with margins, catchers and a skill line. Run one job per section in parallel (effort medium, high for hard ones). Fable sets sections + hand-over points and reviews; Opus builds; the probe checks.
- **Never max effort.** Usage is usually plentiful; the owner prefers big updates with many agents at once.
- Gemini/Neon: quota exhausted until ~2026-12-13, don't use.
- **Review before dispatch** (owner, 2026-12-10): Fable reviews the inputs and brief of every Opus/GPT job BEFORE it starts, and reviews each output before the next job builds on it. No agent works from unreviewed material.
- Mid-run owner feedback goes to the running delegate via t3_thread_send (auto/steer), not a new task.

**Why:** owner set these roles directly and repeated them several times; they want to see many agents and always have the smartest model check the work.
**How to apply:** pick delegate targets by this list for every task. See [[peel-out-project]], [[art-revision-process]], [[owner-working-style]].

**2026-12-11 owner feedback: use MORE resources, think bigger.** GPT (gpt-6.2-sol, medium/high) is the **level-design maths partner**: it proposes placement, gaps, heights and trajectories for each course section (several in parallel, one per section); Fable reviews; Opus builds; Fable probe-checks. Up to 3 Opus builders at once (only one writes to Studio). Graphics goal: "doesn't look like Roblox" — research and use general game-dev tools/assets too (see docs/art-revamp2/graphics-leap.md, [[roblox-toolchain]]).

**Fallback when GPT hits its limit** (it happened at 12:26 PM CST on 2026-12-11; GPT was back at 4:16 PM): the owner wants **Claude only** (Opus or Fable): no Gemini. Image generation waits for GPT. When a child fails on a usage limit, tell every running run right away.

**Usage limit on agent count (owner, 2026-12-11):** too many agents at once burns usage. Agents may do the work, but run them **one after another, not many at once**: at most one builder child per run, and no more than about two top-level runs at a time. Do small jobs inline.

**GPT-6.3 Astra (released 2026-12-11; researched, NOT yet usable).**

What the reviews show:
- Agentic coding: Terminal-Bench 4.1 scores 67.3% (Opus 5.5 and Fable 5.2 both 65.8%), at about 1/3 of Opus's cost and 1/10 of Fable's.
- General intelligence: Fable 64.8 is still just ahead of Astra 64.0; Opus is 59.1.
- FrontierCode: Fable 48.8, Astra 48.4, Opus 46.9.
- It understands video and audio natively, and has a 24-hour "persistent" mode.
- Reddit worries about usage limits.

Planned role:
1. **Video reviewer:** watches video_capture clips to judge feel, animation and readability, which replaces a lot of manual play-testing.
2. **Main builder candidate,** replacing Opus for code-heavy jobs if a head-to-head trial on a real job (e.g. power-ups) holds up.
3. **Layout maths,** instead of 6.2 Sol.

Fable stays Oracle/Art Director until a trial says otherwise.

**Blocker:** Codex returns "gpt-6.3-astra is not supported when using Codex with a ChatGPT account" (Codex CLI 0.177.1 is already the latest). It probably needs an OpenAI API key login, or a later rollout to ChatGPT plans. When it becomes available, run the two trial briefs: power-ups build and clip review (they're in the 2026-12-11 thread).

**Owner decision (2026-12-11 evening): NO GPT for now. Claude only (Fable + Opus).** **On hold:** the owner will ask when GPT-6.3 Astra reaches the Codex app; it was on ChatGPT web on 2026-12-11 but not on Codex with a ChatGPT account. WHEN THE OWNER ASKS: write a full hand-off pack (all project info, the Obsidian vault, tools, plan, and a ready prompt) at `docs/astra-test/`, and re-test with a tiny `delegate_task` to codex `gpt-6.3-astra`. Don't build it before then.
