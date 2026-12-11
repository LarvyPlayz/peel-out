"""Regenerate docs/Gallery.md. Run: python scripts/gallery.py

Sections, top to bottom:
  ⭐⭐ In use now      - images listed in docs/art-revamp2/refs/CURRENT.md (Oracle maintains it)
  ⭐ Still referenced  - auto: any other image whose name appears in a doc, any round, with the notes citing it
  🆕 New (24 h)        - auto: newest files
  Latest reference images (newest round of each), then collapsed renders, older rounds, Revamp 1 archive.
"""
import re
import time
from pathlib import Path

docs = Path(__file__).resolve().parent.parent / "docs"
IMG = {".png", ".jpg", ".jpeg", ".webp"}
CURRENT = docs / "art-revamp2" / "refs" / "CURRENT.md"
ROUND = re.compile(r"^(.*?)(?:_r(\d+)([a-z]?))?$")


def key(p):  # (base name, round order): K1.png < K1_r1 < K1_r1b < K1_r2
    m = ROUND.match(p.stem)
    return m.group(1), (int(m.group(2) or 0), m.group(3) or "")


imgs = [p for p in sorted(docs.rglob("*")) if p.suffix.lower() in IMG and ".obsidian" not in p.parts]
rel = lambda p: p.relative_to(docs).as_posix()
embed = lambda p, w=400: f"![[{rel(p)}|{w}]]"

current_names = set()
if CURRENT.exists():
    current_names = {l.strip(" -*`[]!") for l in CURRENT.read_text(encoding="utf-8").splitlines() if l.strip() and not l.startswith("#")}
def newest_per_name(ps):  # the same file name exists in several pass folders; keep the newest copy
    best = {}
    for p in ps:
        if p.name not in best or p.stat().st_mtime > best[p.name].stat().st_mtime:
            best[p.name] = p
    return [p for p in ps if best[p.name] is p]


current = newest_per_name([p for p in imgs if p.name in current_names])

# 📌 images a doc still points to (stem match, so "K3_grand_gate_r1" cites that exact round)
texts = {d: d.read_text(encoding="utf-8", errors="ignore") for d in docs.rglob("*.md")
         if ".obsidian" not in d.parts and d.name not in ("Gallery.md", "CURRENT.md")}
cited = {}
for p in imgs:
    if p in current or p.stem.startswith("_") or len(p.stem) < 4:
        continue
    pat = re.compile(r"(?<![\w-])" + re.escape(p.stem) + r"(?![\w-])")
    hits = sorted({d.stem for d, t in texts.items() if pat.search(t)})
    if hits:
        cited[p] = hits
cited = {p: cited[p] for p in newest_per_name(list(cited)) if p.name not in current_names}

recent = sorted((p for p in imgs if time.time() - p.stat().st_mtime < 86400), key=lambda p: -p.stat().st_mtime)[:24]

new, old_rounds, archive, by_base = {}, [], [], {}
for p in imgs:
    if "art-revamp2" not in p.parts:
        archive.append(p)
        continue
    by_base.setdefault((p.parent, key(p)[0]), []).append(p)
for (folder, _), ps in by_base.items():
    ps.sort(key=lambda p: key(p)[1])
    new.setdefault(rel(folder), []).append(ps[-1])
    old_rounds += ps[:-1]


def collapsed(title, ps):
    return [f"> [!note]- {title} ({len(ps)})"] + [f"> {embed(p, 250)}" for p in ps] + [""]


out = ["# 🖼 Gallery", "", "Regenerate with `python scripts/gallery.py`.", ""]
out += ["## ⭐⭐ In use now", "The references current builds are matched against.", ""]
out += [embed(p, 500) for p in current] or ["_Nothing listed yet in art-revamp2/refs/CURRENT.md._"]
out += ["", "## ⭐ Still referenced in the docs",
        "Other images (any round, even old ones) that a decision, asset card or review still points to. The notes citing each are listed.", ""]
ranked = sorted(cited.items(), key=lambda kv: -len(kv[1]))
for p, hits in ranked[:20]:  # most-cited first; the long tail is collapsed
    out += [embed(p, 250), f"`{p.name}` ← " + ", ".join(f"[[{h}]]" for h in hits), ""]
if ranked[20:]:
    out += [f"> [!note]- Cited less often ({len(ranked) - 20})"]
    for p, hits in ranked[20:]:
        out += [f"> {embed(p, 200)}", f"> `{p.name}` ← " + ", ".join(f"[[{h}]]" for h in hits), ">"]
    out += [""]
if not cited:
    out += ["_None._"]
out += ["", "## 🆕 New in the last 24 hours", ""] + ([embed(p, 250) for p in recent] or ["_Nothing new._"])
out += ["", "## Latest reference images", ""]
for folder in sorted(f for f in new if "/refs" in f):
    out += [f"### {folder} ({len(new[folder])})", ""] + [embed(p, 300) for p in new[folder]] + [""]
out += ["## Renders & screenshots", ""]
for folder in sorted(f for f in new if "/refs" not in f):
    out += collapsed(folder, new[folder])
out += ["## Older", ""] + collapsed("Older revision rounds", old_rounds) + collapsed("Archive: Revamp 1 and earlier", archive)
(docs / "Gallery.md").write_text("\n".join(out), encoding="utf-8")
print(f"current={len(current)} cited={len(cited)} recent={len(recent)} latest={sum(map(len, new.values()))} older={len(old_rounds)} archive={len(archive)}")
