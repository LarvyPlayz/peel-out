# Obsidian overview — spec (Oracle, 2026-12-10)

## Format and why
`Home.md` becomes a **dashboard note**: a grid of cards built from nested callouts, styled by one CSS snippet. No plugins.
Why not a canvas or the graph: a note is always at 100% zoom, text wraps to the window, there is nothing to pan, and card titles are ordinary links with hover preview. The canvas and graph stay as they are (not edited).
**No images.** The page is a map of notes, not a picture of the game. The Gallery is reached by a text link.

## Files
| File | Action |
|---|---|
| `Home.md` | rewrite (back up to `Home.md.bak` first) |
| `.obsidian/snippets/peel-dashboard.css` | new |
| `.obsidian/appearance.json` | add `"enabledCssSnippets": ["peel-dashboard"]`, keep `showRibbon` (back up to `.bak`) |
| `.obsidian/app.json` | `{"defaultViewMode": "preview"}` so notes open in Reading view (back up to `.bak`) |
| `Memory/*`, `🗺 Overview.canvas`, `graph.json`, `workspace.json` | **do not touch** |

## Markdown structure
Frontmatter `cssclasses: [dashboard]`. Then two top-level callouts:

```
> [!hero] PEEL OUT
> subtitle paragraph
>
> chip links paragraph

> [!board]
> > [!card|gold] [[Memory/visual-workflow|🎨 Visual workflow]]
> > - **Lead words** rest of bullet
>
> > [!card|big gold] ⭐ How we work
> > 1. ...
```
Sibling cards are separated by a lone `>` line. Callout metadata (`|gold big`) lands in `data-callout-metadata` and drives colour and placement.

## Layout (inside `[!board]`)
CSS grid, 4 equal columns, gap 14px, page max-width 1520px centred. Cards in this source order (auto-placement does the rest):

| # | Card | Metadata | Lands at |
|---|---|---|---|
| 1 | 🎨 Visual workflow | `gold` | col 1, row 1 |
| 2 | ⭐ How we work | `big gold` (span 2 cols × 2 rows) | cols 2–3, rows 1–2 = **the centre** |
| 3 | 🌳 New lobby: Peelhaven style | `lav` | col 4, row 1 |
| 4 | ⚠️ Mistakes to avoid | `rose` | col 1, row 2 |
| 5 | 🧭 Layout & routes | `lav` | col 4, row 2 |
| 6 | 💛 Owner's taste | `gold` | col 1, row 3 |
| 7 | 🏃 Movement | `aqua` | col 2, row 3 |
| 8 | 🎮 The game | `coral` | col 3, row 3 |
| 9 | 🌲 Heartroot | `lav` | col 4, row 3 |
| 10 | 🧠 Claude's memory index (live) | `wide muted` (full width) | row 4 |
| 11 | 📚 Everything else | `wide muted` | row 5 |

Left column = how Claude works (gold), right column = the new lobby (lavender), centre = the rules, bottom centre = movement and game.
Narrow pane (container query on the board): under 1100px → 2 columns, big card spans 2; under 640px → 1 column.

## Styling
- Colours come from Obsidian theme variables so light and dark both work. Accents: gold `#E0A82E`, lavender `#9F85E0`, rose `#E0607E`, aqua `#2FB5A8`, coral `#E8805C`, muted = `var(--text-faint)`.
- Card: background `color-mix(in srgb, accent 7%, var(--background-secondary))`, 1px border `color-mix(accent 30%, transparent)`, 3px accent top edge, radius 12px, padding 14px 16px, no callout icon, `mix-blend-mode: normal`.
- Type: UI font. Card title 15px/700 (the link inherits colour, no underline, underline on hover). Body 14px/1.5 `var(--text-muted)`; bold lead words `var(--text-normal)`. Bullet dots in the accent colour. Big card: title 18px, items 15.5px, 8px between items.
- Hero: plain band, no image: soft diagonal gradient from `color-mix(var(--interactive-accent) 18%, var(--background-secondary))` to `var(--background-secondary)`, radius 14px, padding 20px 26px. Title 30px/800, subtitle 15px muted. Chip links = pills (1px border, radius 999px, padding 3px 12px, 13.5px).
- `[!board]` wrapper: no title, no background, no border, no padding.
- Hide on this page: inline title, properties block. Embedded memory index: no embed border, no embed title, 2 columns of list items.
- Works in Reading view and Live Preview (`.dashboard` class is on both views).

## Content (exact text)
**Hero** — subtitle: "The map of the project. Click a card title to open the full note; hover with Ctrl for a preview." Chips: `[[Hubs/🧠 Claude Memory|🧠 Memory]]` `[[Hubs/🎨 Art|🎨 Art]]` `[[Hubs/🏃 Movement|🏃 Movement]]` `[[Hubs/💰 Game & Business|💰 Game & business]]` `[[Gallery|🖼 Gallery]]`

**⭐ How we work: the rules that never bend** (numbered list)
1. **Review before every job.** Fable checks the inputs and the brief before any agent starts, and the output after.
2. **Check it in the game before saying done.** From the player's camera, in Play. → `[[Memory/lessons-mistakes|mistakes]]`
3. **Measure, don't guess.** Record the real thing first, then model it. → `[[Memory/owner-working-style|working style]]`
4. **Never remove an ability to fix feel.** Change how the move works instead.
5. **Images decide the look, never the layout.** Routes come from real movement numbers and get play-tested. → `[[Memory/layout-gameplay-first|layout first]]`
6. **A review only counts if something gets remade.** At least 2 revision rounds per image. → `[[Memory/art-revision-process|art process]]`
7. **Everything has a reason.** One line in the `[[art-revamp2/decisions|decision log]]` before a job starts, or it is skipped.

Then a paragraph: "**Who does what:** Opus builds · Fable reviews and signs off · GPT makes images and gives second opinions · never max effort → `[[Memory/subagent-model-roles|roles]]`"

**`[[Memory/visual-workflow|🎨 Visual workflow]]`**
- **Style and materials first** so everything looks made by one hand
- **Hero assets:** turnaround sheet + asset card before modelling
- **Images:** scene → kit sheet → material sheet, 2+ revision rounds
- **Then:** greybox layout → material pilot → integrate in one go

**`[[Memory/lessons-mistakes|⚠️ Mistakes to avoid]]`**
- ★ **Saying "done"** without checking from the player's view
- ★ **Trusting the numbers** when the owner says it feels wrong
- ★ **Modelling a hero asset** from one angle
- ★ **Old Roblox APIs** from memory: check best practices first

**`[[Memory/design-notes|💛 Owner's taste]]`**
- **Swing rings** are the feel benchmark: build more like them
- **Soft world, loud gameplay:** colour and glow only on things you use
- **Gold = collectible.** Every glow is a real object
- **Effects:** few, intentional, each with a reason to exist

**`[[art-revamp2/style|🌳 New lobby: Peelhaven style]]`**
- **Lantern hour:** a sky village in one giant banana tree
- **Five signatures:** peel curls, skywater, lantern-pods, warm top / lavender foot, chunky bevels
- **One material system** shared by every asset
- `[[art-revamp2/decisions|Decision log]]` · `[[art-revamp2/lighting|Lighting]]` · `[[art-revamp2/living-world|Living effects]]`

**`[[art-revamp2/layout|🧭 Layout & routes]]`**
- **Route graph as built:** every pad, ring and stair has a landing
- **Gaps from real numbers:** walk 20, sprint 30, flat sprint jump ≈ 21.8 studs
- **Growing it:** three districts, a Promenade lap and a Sky Loop → `[[art-revamp2/expansion|expansion]]`
- **Grow by adding** routes and layers, never by scaling up

**`[[art-revamp2/assets/Heartroot|🌲 Heartroot (hero tree)]]`**
- **Squat and massive:** fat root arches carry a round timber deck
- **Crown:** one giant cream banana peel, never yellow
- **You run through it;** the Grand Gate shows through the arches
- **Asset card** lists every tier, layer and size in studs

**`[[movement-v6-port|🏃 Movement]]`**
- **Top priority:** parkour first, tag second
- **v6 follows the reference numbers:** walk 20, sprint 30 studs/s
- **Only upward wall move:** a fresh wall kick. No climbing, no mantles
- `[[burg-movement-spec|Reference rules]]` · `[[flow-study|Flow study]]`

**`[[game-bible|🎮 The game]]`**
- **You're a Zippit** gathering Golden Bananas across floating islands
- **Bananas** are both the collectible and the currency
- **Hard but fair:** nothing you can buy affects movement
- `[[design|Design doc]]` · `[[viral-market-strategy|Marketing]]` · `[[big-revamp-master-plan|Revamp plan]]`

**🧠 Claude's memory index (live)** — body is only `![[Memory/MEMORY]]`.

**📚 Everything else** — one paragraph: `[[Hubs/🧠 Claude Memory|All memory notes]]` · `[[Hubs/🎨 Art|All art notes]]` · `[[Hubs/🏃 Movement|All movement notes]]` · `[[Hubs/💰 Game & Business|Game, plans and old reviews]]` · `[[Gallery|🖼 Gallery]]` · `[[🗺 Overview.canvas|🗺 Old board]]` · `[[workflow-rules|Workflow rules]]`

## Acceptance
1. At 1920×1080 with the left sidebar open (pane ≈ 1500 × 880) and 100% zoom, the hero and all nine cards of rows 1–3 are visible without scrolling; the whole page is at most two screens.
2. Every card: title link + at most 4 bullets (the big card: 7 rules + 1 line). No bullet wraps past 2 lines at 1500px.
3. Readable in both dark and light themes; no images; no community plugins.
4. Every wikilink resolves to an existing file.
5. `Memory/`, the canvas, `graph.json` and `workspace.json` are byte-identical to before.
