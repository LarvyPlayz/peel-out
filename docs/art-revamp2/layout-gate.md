# Lobby2 layout gate — before the layout is locked and art integration starts

Owner (2026-12-10): the greybox "already looks a lot better — I love the parkour features". Anything wrong in the layout now means redoing art later, so the layout passes several independent checks first. **Locked only after two consecutive full rounds find nothing important.** Each pass is logged in `decisions.md` and summarised in the table at the bottom.

Input to every pass: the expanded greybox built by `src/tools/maps/Lobby2.luau`, `layout.md` (route graph), `lobby2-collision.json`, captures in `shots/layout2/`.

## The four checks (one round = all four)
1. **Play-test pass** (Opus, Studio, Play mode, real input — not arc maths). Every edge of the route graph at **sprint and at walk** speed: every jump, kick block, ring, hoop, pad, bar, slide lands as intended. **Failure cases** for each edge: miss it on purpose (short, long, off-line) and record what happens — is there a fair recovery (a way back onto the route within ~10 s without respawning), is the fall a clean respawn rather than a trap, any soft-lock (a spot you can stand in and not leave), any dead end. Different agent from the one that built the layout.
2. **Flow pass** (Opus, Studio, Play). Is it fun to run? Timed runs of each loop without stopping (where does speed die? forced stops, blind turns, waiting); count of move types chained per loop; route choices at each major node (≥ 2 exits); an easy line and a skill line between the same two places; next goal readable from every node (capture + one line). Output: a ranked list of weak spots with a proposed fix each, not a verdict.
3. **Second opinion** (GPT `gpt-6.2-sol`): reads the route graph, the collision data and the screenshots cold and lists gaps and weak spots: unreachable or one-way places, margins that look too tight or too generous, missing connections, boring stretches, unclear landmarks, exploits (skips that bypass the intended route). It gets no hint of what the other passes found.
4. **Oracle review**: reads all three, judges each finding (important / minor / wrong, with the reason), decides the fixes. Important = a player can get stuck, fall unfairly, be misled, or a route does not work at one of the two speeds; or a stretch that is plainly dull or confusing.

Fixes are built and re-tested, then the next round runs **all four again** (fresh agents for 1–3). Two consecutive rounds with no important finding → the Oracle writes "LAYOUT LOCKED" in `layout.md` with the checksum, and art integration may start (D10).

## Log
| Round | Play-test | Flow | Second opinion | Oracle ruling | Important findings |
|---|---|---|---|---|---|
| 1 (incomplete) | PARTIAL — walk only on core + 4 expansion edges; 2 important (`gate/round1_playtest.md`) | not run | done — 14 important, 7 minor (`gate/round1_second_opinion.md`) | `gate/round1_oracle.md`: all accepted, fix decided for each | **16** (I01–I14, R1-01, R1-02 ≈ I01). No fix built. Round does not count toward the lock. |
