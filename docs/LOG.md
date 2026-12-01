# Session log

Newest entry at the bottom. One entry per session; keep the current one up to date as you work, because a usage limit
can end a session at any moment.

Template:

```
## YYYY-MM-DD  N#  <session name>  (<status at end>)
Done:
- ...
Decisions:
- ...
Open / next:
- ...
Needs from Dan:
- ...
```

## Before the plan (Nov 3 - Nov 30, 2026): one long chat

Built the web game from a prototype to an App Store candidate: 36 art-movement worlds, 2,556 checked levels,
hi-res Claude-drawn pictures, pick-a-world progression, gallery view, a native iOS wrapper (`ios-wrapper/`) with real
haptics, sand-flow rumble, tilt, Game Center, iCloud save, share sheet, bundled fonts, App Store screenshots, listing
text and privacy/support pages (`ios-wrapper/site/`, support email still `YOUR-EMAIL-HERE`).
Last web version: v86 of the web artifact (https://claude.ai/artifact/YTSuEFXPkxaf23vMkLpDJ4).
Usage over that chat: about $404 at API rates; 85% of it was re-reading the long conversation, which is why this
plan uses fresh sessions.

## 2026-11-30  N0  Home base  (Done)
Done:
- Curated the project into this repo layout; wrote CLAUDE.md and docs/ (PLAN, QUALITY, ARCHITECTURE, GAME, WEB-LAB).
- `lab/finish.sh` runs from the new layout: `bad []`.
- Plan doc for Dan: https://claude.ai/artifact/Q12hFca4wB5wGgyJ98bG8k
- Dan made level quality the first phase (Q1-Q5); designed the scoring in docs/LEVEL-QUALITY.md; copied the
  per-mode solver bots into lab/bots/.
- Dan: OK with GitHub + CI; decide on paid macOS minutes later.
- Repo: github.com/dtucker/sandfall (private, Dan's personal account; keep it out of his work organization).
  Pushed to `main`.
Open / next:
- Start Q1 (level scoring tools) in a fresh session. Spec: docs/LEVEL-QUALITY.md.
Needs from Dan:
- Nothing. Say "Keep going on Sandfall" in a new session.

## 2026-11-30  Q1  Level scoring tools  (In progress)
Done:
- finish.sh clean on fresh clone (`bad []`, 57 s).
- `lab/quality/`: `mkq.py` (harness tq.js with a `Q` object; drops the drawing-only grain-flash sweep, 3x faster),
  `harness.js` (seeded Math.random, runs repeat exactly), `play.js` (search/greedy/random bots, all modes),
  `run.js` (batch, resumable, sharded), `looks.js` (picture metrics, 2 min for all), `score.js`.
- CI `quality.yml`: 16 jobs x 2 processes play every main level (local would take ~2 h on 2 cores).
Decisions:
- 20 greedy runs per level (spec) was too slow; using 1 search + 1 greedy + 1 random per level. Random is capped
  at 2x the search time. Documented in LEVEL-QUALITY.md.
- Fun "real choices" for trays = distinct colours among moves that reach at least 25% of the best move's sand.
Findings (fix in Q3, ask Dan where it changes feel):
- Slide levels can strand sand: snapped 1-cell pots only reach 14 of every 32 sand columns; packed (speckled) sand
  walls can trap sand in the gaps. Finishing then needs holding a pot mid-drag between two spots. Flagged `hold`.
- Level 944 "Captain's Log": palette has two colours with the same hex (#11737c), so two jar colours look identical.
Open / next:
- Collect CI results, run score.js, histograms, contact sheets of bottom 5% (fun, looks), review them.
Needs from Dan:
- 
