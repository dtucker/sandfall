# Level quality: scoring fun and looks, then fixing the worst

Phase 0 of the plan (sessions Q1-Q5), before any native work, because the native app exports whatever levels exist.
Dan's ask (Nov 30): "create a way to score levels based on how fun they are, go through all of the levels and find
ones below a threshold to be redone or thrown out and replaced entirely. Similarly, score how nice they look at the
start, and replace the ugly ones."

Everything runs in `lab/` against the Node harness (`t36b.js`, see `WEB-LAB.md`) and Playwright for images.
Outputs go to `lab/quality/` (gitignored except the final `scores.csv` and `decisions.csv`).

## Ground truth first: what the bots can and can't tell us

`lab/finish.sh` today only proves every level *builds* and runs 20 frames. Real solvability was checked per mode
by one-off bots, now in `lab/bots/` (belt: `beltrun2.js`, `greedy.js`; slide: `potsolve.js`, `solvecheck.js`,
`sandcheck.js`, `potfill*.js`; blocks: `pathblocks.js`, `aimblocks.js`, `blockplay.js`; pour/tilt: `pourbot.js`,
`tiltbot.js` via Playwright). Q1 starts by unifying these into one `lab/quality/play.js` with a common interface:

```
play(n, strategy) -> { won, moves, decisions:[{t, options, chosen}], idleTicks, totalTicks, undos, stuckAt }
strategies: 'search' (best play, bounded search), 'greedy' (one-step look-ahead), 'random' (seeded random legal moves)
```

Any level `search` can't win is a hard fail, whatever its scores.

## How Q1 built it (what actually runs)

All in `lab/quality/` (run from `lab/`):

| Step | Command | Output |
| --- | --- | --- |
| Harness | `python3 quality/mkq.py` (after finish.sh) | `quality/tq.js`: game + `Q` internals, grain-flash sweep removed (3x faster, no game-state change) |
| Bots | `node quality/play.js <strategy> <levels...>` | one line per level |
| All bot runs | CI `quality.yml` (Actions, run by hand), or `node quality/run.js <shard> <shards>` locally (~2 h on 2 cores) | `out/play.<shard>.jsonl` (CI: download the artifacts into `quality/out/`) |
| Picture metrics | `node quality/looks.js` (2 min) | `out/looks.jsonl` |
| Scores | `node quality/score.js` | `quality/scores.csv` (committed), `out/scores.json` |
| Reports | `python3 quality/report.py --list looks` / `--list fun`, then `node quality/dumppics.js <n...>`, `node quality/boards.js <n...>`, then `python3 quality/report.py` | `out/hist.png`, `out/sheet-looks-*.png`, `out/sheet-fun-*.png` |
| Eye flags | edit `quality/claude-flags.csv` (`n,kind,reason`) | looks capped at 30 for flagged levels |

Changes from the plan below, and why:
- One run each of search, greedy and random per level (not 20 greedy runs): 20 runs x 2,556 levels was hours of CPU.
  Random is capped at 2x the best run's time. Runs are seeded (`harness.js` replaces Math.random), so they repeat.
- "Best play" is the fastest winning run among search (ranked look-ahead, up to 25 back-ups), greedy and random.
  Belt bots can loop on a clogged belt that random play escapes (level 2066), so random counts too.
- Results come from CI: `quality/fetchci.sh <run id>` pulls them out of the job logs (Claude's workspace can't reach
  the artifact storage host). One full run: about 45 min, 16 jobs, about 200 Linux minutes of the free quota.
- Tray moves are one-cell moves into free cells (a subset of real drags), so a bot win is a real win.
- "Real choices" is a proxy: distinct colours among the moves that reach at least 25% of the best move's sand
  (trays), or distinct useful colours at the front of the lines (belt). Not a 2-step outcome comparison.
- Pace on trays = seconds watching per move (the bot is never short of moves on trays).
- Each metric's 0-1 value is half an absolute band (below) and half its percentile within the mode.
- Hard flags: `hard-fail` (no bot wins), `end-sweep` (the last part only drains by sliding a pot along the top edge, see below),
  `same-colour-jars`, `near-repeat`, `name-repeat`, `trivial` (random play as fast as best play), `claude-eye`.
- Bonus levels (pour, tilt): fun = colour use 40, variety 30, readability 30; looks as for any picture
  (pour: its generated 48x48 scene).

`end-sweep`: slide pots snap to 6 spots, and their openings reach only 14 of every 32 sand columns. Normal sand
slumps into reach, but packed (speckled) sand walls sand into the gaps, and the scrap sweep only takes a colour's last
3%. Pots drink while dragged, so the player finishes by sliding a pot back and forth along the top edge. Q1 found this
in 550 of 807 slide levels (typically the last 2-6% of the picture). It lowers busywork; a game-wide fix (for
example a bigger scrap sweep on slide levels) is Dan's call. The bots also "park" a pot of each remaining colour on
the top edge before sweeping (added after the first full run; it rarely changes the result).

## How Q2 runs it

| Step | Command | Output |
| --- | --- | --- |
| Pick 30 levels | `python3 quality/pick.py` | `quality/rate-levels.json` (committed): 26 main-mode levels as a Latin hypercube over fun x looks (bottom and top 3% bands included), 1 pour, 1 tilt, 2 Claude-flagged; shuffled |
| Rating page | `python3 quality/mkrate.py` | `quality/out/rate/index.html`: the full game plus a rating bar; published as the artifact "Rate Sandfall levels" (https://claude.ai/artifact/EQ8CFoZ1NgizvRY2tsY56x, slug `6c8157c0-b255-492f-808d-68c599059e81`) with `db` declared (owner read/write) |
| Read ratings | db tools: `db_list` on collection `ratings` (docs `L<n>`: fun, looks, note) and `db_get` `answers/endsweep` | save as `quality/ratings.json` (list of {n, fun, looks, note}) |
| Fit | `python3 quality/fit.py` | agreement before/after (Spearman), leave-one-out check, blended weights, biggest disagreements; `out/fit.json` |

Scores are hidden on the page so they can't sway Dan. The sheet opens on every win (with the start picture) and from
the Rate button. The last screen also asks the slide end-sweep question. If Dan's db isn't reachable the page keeps
ratings in localStorage only; then ask him to read the numbers from the page's summary.

## Q2 result: what Dan's 30 ratings showed (2026-12-01)

| Score | Agreement with Dan (Spearman, 28 main-mode levels) | Decision |
| --- | --- | --- |
| Q1 looks score | -0.10 | Not used to rank. Its metrics stay as hard flags only |
| `richness` (new) | +0.68 | The looks ranking. Equal-weight percentiles of colour entropy, edge density, palette size and (inverted) background share, from `art/hi_all.json.gz` (`quality/artfeat.py`). No fitted weights, so no overfitting on 30 ratings |
| Q1 fun score | +0.35 (fitted: +0.38 held out) | Kept as is; not worth refitting. Used only for the extreme bottom (fun < 35) |

- Dan rated fun 4-5 on almost every level, including ones the bots call `trivial` (155: Dan 5). Easy is fine: the
  game is meant to be peaceful. Low fun came from friction: no usable pot visible at the start (2419), too many
  mixed colours on a long slide level (1073), and 1809 (blocks, no note).
- Low looks came from sparse pictures (few colours, big empty background) and from pictures that don't read as their
  subject (969 key, 554 monkey, 1959, 775). Richness catches the first kind; the second needs eyes.
- Ratings are in `quality/ratings.json`; the artifact keeps the originals.

Fix list (`python3 quality/fixlist.py [cut]` -> `quality/fixlist.csv`, with reason per level):
- Looks: richness < 25 (Dan chose 25 on 2026-12-01: about 550 pictures, 22%), Dan looks <= 2, Claude
  eye flags. Redraw these in Q4. Richness is low in whole worlds (Sports Day, Haunted Hollow, Outback, Sky Islands,
  Under the Sea, Frozen North, Rainy Day): redraw with more colours and less empty background, not a new style.
- Fun: fun < 35 plus Dan fun <= 2 (19 levels), plus Q3's start-pot audit.
- Q3 added 1073 (Knight's Sword) to the redraw list: six finely mixed colours made it a chore; redraw with fewer,
  larger colour areas.
- Sample sheet around the cut: `quality/out/threshold-sheet.png` (rebuild with fixlist.py).


Fun in a calm puzzle = a few real choices, an "aha" now and then, little waiting, little busywork, and variety.
Each metric is normalised 0-1 *within its mode* (a belt level is compared with belt levels), then weighted.

| Metric | How it's measured | Good | Bad | Weight |
| --- | --- | --- | --- | --- |
| Real choices | Mean number of meaningfully different moves per decision (moves leading to different outcomes within 2 steps) | 2-4 | 1 (on rails) or 8+ (anything works) | 20 |
| Thinking needed | Greedy win rate over 20 seeded runs, and random win rate | greedy sometimes fails, search wins | random wins (trivial) or greedy never close (opaque) | 20 |
| Aha | Search finds the win; greedy fails at a point where the right move looks worse one step ahead | at least one such point | none | 10 |
| Pace | Share of ticks with no decision available (watching sand) | under 40% | over 70% | 15 |
| Busywork | Moves that don't change which colour drains next (shuffling) as a share of the search solution | under 20% | over 50% | 10 |
| Length | Search solution length against the level's spot in its world (gentle rise, saw-tooth) | within the curve | far below (too short) or far above | 10 |
| Variety | Similarity to the 3 levels before it (same mode + similar jar set + similar layout fingerprint) | distinct | near-copy | 10 |
| Colour use | Colours in play (3+ required), and whether every jar matters | 4-6 colours, all matter | 3 with one jar irrelevant | 5 |

Bonus levels (pour, tilt) get their own simpler score: win rate across strategies, duration, and idle share.

## Looks score (0-100), per level, at the start before any move

Measured on the 192x192 picture plus a rendered screenshot of the starting board (iPhone 16 size).

| Metric | How it's measured | Bad sign | Weight |
| --- | --- | --- | --- |
| Specks and noise | Isolated cells or 1-3 cell islands of a colour, per 1,000 cells | confetti, dirty edges | 20 |
| Readability | Largest connected subject vs background: fills 25-80% of the frame; outline smooth (perimeter / sqrt(area)) | tiny subject, shapeless blob | 20 |
| Colour balance | No colour under 1.5% of cells (barely visible but needs a jar), none over 65% | one colour floods the picture | 15 |
| Contrast | Colour difference (CIEDE2000) between touching colours; flag pairs under 12 | muddy neighbours that blur together | 15 |
| Jaggies | Staircase steps along diagonals and curves vs a smoothed outline | chunky, broken curves | 10 |
| Fits its world | Palette distance from the world theme's palette | colours that clash with the world | 10 |
| Board tidiness | Screenshot: overlapping or crowded pots, jar colours that are hard to tell apart in the tray | cluttered start | 5 |
| Not a repeat | Perceptual hash distance to every other picture | near-duplicate picture elsewhere | 5 |

Metrics catch most ugly pictures, not all. So Claude also reviews contact sheets by eye (64 thumbnails per sheet,
about 40 sheets) and can flag any level as ugly with a one-line reason.

## Calibration with Dan (Q2)

Scores mean nothing until they agree with Dan's taste.
- A small rating page (artifact with a shared database) shows 30 levels picked across the score range: Dan plays each
  or looks at it and taps Fun 1-5 and Looks 1-5, with an optional note.
- Fit the weights so the scores rank his ratings as closely as possible (Spearman). Report the agreement.
- Set thresholds from the calibrated scores. Starting points: fix the bottom 15% on fun, the bottom 10% on looks,
  plus every hard fail. Dan approves the final list size before Q3.

## Fixing (Q3, Q4)

Every flagged level gets one of three fixes, chosen by why it scored low:
- **Re-roll the puzzle** (fun problems, picture is fine): regenerate jars, pots, order, tray layout or block salt
  for the same picture; keep the best of up to 50 candidates by fun score; must pass the threshold.
- **Redraw the picture** (looks problems, puzzle is fine): redraw in the world's style with the same art pipeline
  (`art/hi_all.json.gz` -> `packart.py`); keep the puzzle if it still works with the new palette, else re-roll it.
- **Replace entirely** (both bad, or a near-duplicate): new subject, new picture, new puzzle.

Rules that stay true after every fix: 71 levels per world, 2,556 total; at least 3 colours; nothing drains before
the first move; `search` wins; mode counts per world stay roughly the same; a replaced level keeps its index, so
players' finished-level records stay valid.

## Sessions

| Id | Session | Done when |
| --- | --- | --- |
| Q1 | Scoring tools: unified bots, fun metrics, looks metrics, reports | `lab/quality/score.js` scores all 2,556 levels in one run; `scores.csv`; histograms per mode; contact sheets of the bottom 5% on each score reviewed by Claude |
| Q2 | Calibrate with Dan, set thresholds, pick the fix list | Dan has rated 30 levels; weights fitted; agreement reported; Dan approved the list and its size |
| Q3 | Fix fun: re-roll puzzles | Every fun-flagged level re-rolled and above threshold; all checks pass; web build for Dan to play |
| Q4 | Fix looks: redraw and replace pictures (may need two sessions, by world) | Every looks-flagged level redrawn or replaced and above threshold; before/after sheets reviewed by Claude and Dan |
| Q5 | Re-score everything, final checks, ship the web build | Full re-score shows no level under threshold; finish.sh clean; Dan has played the new levels on his phone |

Estimated usage: Q1 $25-45, Q2 $10-20, Q3 $20-40, Q4 $40-80, Q5 $10-20. Total about $105-205.
