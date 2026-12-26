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

## 2026-11-30  Q1  Level scoring tools  (Done)
Done:
- `lab/quality/`: `mkq.py` (harness tq.js with a `Q` object; drops the drawing-only grain-flash sweep, 3x faster),
  `harness.js` (seeded Math.random, runs repeat exactly), `play.js` (search/greedy/random bots, all main modes),
  `run.js` (batch, resumable, sharded), `looks.js`, `score.js`, `report.py`, `boards.js`, `dumppics.js`,
  `fetchci.sh`, `claude-flags.csv`. How to run it all: docs/LEVEL-QUALITY.md, "How Q1 built it".
- CI `quality.yml` played all 2,178 main levels x 3 bots (run 46598353660). `quality/scores.csv`: fun and looks for
  all 2,556. Histograms `lab/quality/hist.png`. Medians: fun 56-60 (main modes), looks ~71.
- Reviewed contact sheets of the bottom 5% on both scores. Looks: the metrics catch noisy, near-empty and muddy
  pictures, but the 45-53 band also holds fine pictures (jungle world 8's leaf frames score low on specks and
  shape). Fun: bottom is mostly crowded blocks trays (lots of shuffling) and belts where random play is as fast as
  best play. Both are what Q2's calibration must check against Dan's taste.
Decisions:
- One run each of search, greedy, random per level (not 20 greedy runs). Best play = fastest winning run.
- Bonus levels get a provisional score (colour use, variety, readability); pour scenes repeat by design.
- Added 24 by-eye looks flags (claude-flags.csv): world 31's brown shard pictures and world 28's rain-noise
  pictures look weakest as groups.
Findings (for Q3; need Dan's call where they change feel):
- No level is unwinnable (0 hard fails).
- `end-sweep` in 550 of 807 slide levels: the last 2-6% of the sand sits between pot spots (packed sand walls it in)
  and only drains by sliding a pot back and forth along the top edge. Game-wide fix candidate: a bigger scrap sweep
  on slide levels (e.g. a colour's last 8% instead of 3%). Asked Dan.
- Level 944 "Captain's Log": two palette colours share #11737c, so two jar colours look identical. Fix in Q4.
- 138 levels flagged `trivial` (random play as fast as best play), mostly belts.
Open / next:
- Q2: rating page for Dan (30 levels across the score range), fit weights, set thresholds, fix list.
- Next full re-score: CI run (`quality.yml`) then `quality/fetchci.sh <run id>` and `node quality/score.js`.
  play.js gained "park" (pots wait on the top edge for the scrap sweep) and a resend penalty on belts after the
  CI run; neither is in scores.csv yet.
Needs from Dan:
- Q2 needs about 20 minutes of rating. And: should the slide end-sweep go (bigger scrap sweep)?

## 2026-12-01  Q2  Calibrate with Dan  (Done)
Done:
- `quality/pick.py`: 30 levels to rate (Latin hypercube over fun x looks per mode, extremes included, 1 pour, 1 tilt,
  2 eye-flagged), in `quality/rate-levels.json`.
- `quality/mkrate.py`: rating page = the whole game + a bar ("3 of 30", prev/next, Rate). Sheet opens on each win
  with the start picture; Fun 1-5, Looks 1-5, note; last screen asks the slide end-sweep question. Saves to the
  artifact db (and localStorage). Screenshots checked at SE, 16, Pro Max, iPad; no page errors.
- Published: https://claude.ai/artifact/EQ8CFoZ1NgizvRY2tsY56x
- `quality/fit.py`: Spearman agreement, NNLS fit blended 50/50 with current weights, leave-one-out check. Tested on
  fake ratings.
Decisions:
- Weights are fitted only for main modes; bonus levels (2 rated) are just compared by eye.
- Fitted weights are shrunk halfway to the current ones (30 ratings is little data); keep old weights for a score if
  held-out agreement doesn't improve.
Open / next (when Dan has rated):
- Pull ratings (db_list `ratings`, db_get `answers/endsweep`) -> `quality/ratings.json` -> `python3 quality/fit.py`.
- Put fitted weights into `score.js` (FUN_W, LOOKS_W), `node quality/score.js` needs `out/` (re-fetch CI run
  46598353660 with `fetchci.sh` and re-run `looks.js` first), or recompute from scores.csv metric columns.
- Thresholds: start at bottom 15% fun / 10% looks + hard flags; show Dan the list size and a sample sheet; he approves.
- Record the end-sweep answer in GAME.md; if "yes", add the bigger scrap sweep to Q3.
Needs from Dan:
- Rate the 30 levels on the page (about 20 minutes), including the end-sweep question at the end.

### Q2, second half (Dan rated all 30; end-sweep answer: no)
Done:
- Fit: Q1 looks score agreed -0.10 with Dan; fun +0.35. New `richness` looks score (`quality/artfeat.py`,
  no fitted weights) agrees +0.68. Fun weights left as they were.
- `quality/fixlist.py` -> `quality/fixlist.csv`: 430 levels at cut 20 (411 redraw, 14 re-roll, 5 replace).
  Threshold sheet reviewed: below ~18 the pictures are clearly sparse; 18-28 mixed; 45+ look good.
- Dan's notes turned into rules in GAME.md (belt 3 rows + start pot, pour picks colour, tilt corners/centre,
  no dirt strips, keep end-sweep, easy is fine).
Decisions:
- Looks cut defaults to 20 (Q4 budget raised to $60-120); Dan can move it to 25.
- Fun re-rolls only for real friction, not for `trivial`.
Next: Q3. Start with the mode changes Dan asked for, then the start-pot audit across all levels, then re-roll the
fun list. Then build the web file for Dan.
Dan chose cut 25: 572 levels on the fix list (553 redraw, 14 re-roll, 5 replace). Q4 may need three sessions.

## 2026-12-01  Q3  Fix fun  (Done)
Done:
- Belt always shows 3 rows of jars: waiting rows drawn at 72% size (`QS`, `qRowY`, `qScale`) and 72% opacity, so
  they fit on SE through iPad without dropping a row. Screenshots checked at 4 sizes.
- Start-pot rule: at level start, if no front jar can drink, the nearest usable jar moves to the front of its line.
  `quality/startpot.js` audit: 42 belt levels failed before, 0 after (slide/blocks never failed).
- Pour: an empty colour stays empty (sel = -1, "PICK A COLOR"); no auto switch.
- Tilt: sloped bottom corners (edge 14, like trays), no sideways creep; pot starts centred.
- `LEVEL_SALT` (belt/slide) beside `BLOCK_SALT`; `quality/reroll.js` tries salts and scores fun parts.
- Re-rolls (`reroll.js` + `pickroll.py`, keep only if all three bots finish and fun +8): 10 of 14 kept
  (belt 115, 818, 2029, 2258; blocks 501, 543, 1788, 1794, 1809, 1815). 182 and 1782 stayed (no better salt).
  Blocks are slow to bot-test (minutes each), so they got 4 salts, belt/slide 12; search capped at 10 game-minutes.
- 1073 (Dan: fun 1, "so many mixed colours"): no salt helps; the picture has 6 finely mixed colours. Moved to Q4:
  redraw with fewer, larger colour areas.
- finish.sh `bad []`; start-pot audit 0; tilt screenshots at 4 sizes reviewed; pour "PICK A COLOR" checked.
Next: Q4 (redraw 553 pictures + 1073, drop dirt strips). Start by finding what draws the dirt strips.
Needs from Dan: play the new web file (belt rows, pour, tilt) and say how it feels.

## 2026-12-01  Q4  Fix looks  (Done)
How redraws work (also in art/redraw.py's header):
- Each picture is hand-drawn as `art/redraw/<world>-<index>.svg` (192x192, flat fills, a big clear subject, a full
  scene, 5-7 colours). `art/apply.sh` renders (rsvg-convert at 4x, majority per 4x4 block, nearest palette colour),
  folds tiny colours (< 1.2%: dark -> darkest, light -> lightest, else nearest lightness), checks richness >= 25,
  writes hi_all.json.gz, packs, runs finish.sh and the start-pot audit. Originals: art/hi_all.orig.json.gz.
- Before/after sheet: `python3 art/redraw.py --sheet KEYS...` -> art/redraw/out/sheet.png. Review every batch.
- Pour levels use generated scenes (pourScene), not their picture: skip them on the fix list.
Done: packed-sand strips removed (rng draws kept). 228 redrawn and in the game (Outback, Sports Day, Haunted Hollow and Sky Islands finished;: the 12-picture pilot (Dan's notes)
  pilot 12). All checks pass (finish.sh bad [], start-pot 0, richness >= 25).
Next: rest of the fix list by world, worst first (19 Sports Day, 13 Haunted Hollow, 35 Outback, 30 Sky Islands,
5 Under the Sea, 9 Frozen North, 27 Rainy Day, ...). List: `python3 art/todo.py`.
Dan approved the pilot style (2026-12-01: "much better, please keep going"); taken as a go-ahead on the
  raised Q4 estimate too.
Sports Day (world 19) is done: its pictogram athletes ARE the world's style, so 39 of its pictures keep the original
  subject (SVG `<image href="orig">`, background colour made transparent) inside a new setting from
  `art/sportsframe.py` (stadium, gym with bunting, locker room); 12 object pictures were drawn fresh. Haunted Hollow (13) did the same with `art/hauntframe.py`
  (night graveyard; 13-17 drawn fresh, don't re-run the frame script on it). Sky Islands (30): `art/skyframe.py` (layered sky), 6 weak
  subjects drawn fresh (30-3, 14, 20, 21, 38, 44). The transparent background is now the colour filling the
  picture's edges. `redraw.py` only re-renders changed SVGs (`--all` forces). Use the same
  keep-the-subject trick for any world whose originals are a deliberate flat style that only lacks a setting.
Frozen North (9): white-on-pale originals don't frame well, so they are drawn fresh with deeper skies (night teal
  #1d4a5a + aurora, ice blue, pink dusk). 11 of 37 done (9-1..9-30); continue from 9-31 (`python3 art/todo.py 9`).
Dec 1 afternoon (Dan: "keep going until all of these new pictures are done"): `art/frame.py THEME KEY...` gives a
  kept subject a themed setting (snow, sea, japan, space, map, candy, farm, rain, cave, town, plain). Worlds done:
  Frozen North, Under the Sea, Cherry Blossom (japan), Outer Space, Pirate Cove (map), Candy Land, Crystal Caves
  (all 18 fresh), Farmyard (farm), Rainy Day (all 15 fresh). `python3 art/todo.py` shows what's left.
Pace: a batch of 12 SVGs + review + apply is one step; about 40 batches remain (469 pictures). Each session should
do as many batches as it can, committing after each. Order: finish Outback (12 left), then 19, 13, 30, 9, 5, 27, ...
Tips learned: draw eyes/sparkles freely (they fold into the darkest/lightest big colour), but make sure a dark big
colour exists where eyes must show (put light face masks under eyes). Avoid thin 1-2px lines; they fold away.
Reference style Dan rated 5: framed medallions, ornaments in the corners, big centred subject, 5-7 colours.

### Q4 finished (2026-12-01 evening)
- All 517 pictures on the fix list (every non-pour level with richness < 25, Dan's <= 2 ratings, eye flags, 1073)
  are redrawn: `art/redraw/*.svg` -> `art/hi_all.json.gz` (originals in `art/hi_all.orig.json.gz`).
  Re-score: 0 non-pour levels under richness 25. finish.sh `bad []`, start-pot audit 0.
- Approach by world: fresh drawings where subjects didn't read (Outback, Frozen North, Crystal Caves, Rainy Day,
  Pet Shop, Dino Valley, others piecemeal); keep-the-subject frames where the world's flat style was the point
  (Sports Day, Haunted Hollow, Sky Islands, Under the Sea, Cherry Blossom, Outer Space, Pirate Cove, Candy Land,
  Farmyard, Things That Go, Desert Canyon, Bauhaus worlds: Backyard, Toy Box, Science Lab).
- The 5 "replace" levels got new pictures; their puzzles regenerate from the new art and pass the checks.
Open items for Q5:
- Re-run the full bot scoring on CI (fun scores changed with new palettes) and look at the bottom of the new list.
- Frame-kept pictures shrink some subjects to ~80%; if Dan finds any too small on his phone, redraw those fresh.
- Dan to play on his phone (Q5).

## 2026-12-01  Q5  Re-score, final checks, ship web build  (Done)
Done:
- finish.sh `bad []` on Q4's head. Bot run 46756148692 (one shard hit the 60 min limit; 3 levels missing).
- `quality/rescore.py`: richness against the ORIGINAL pictures' percentiles (fixed yardstick), flags, bottom lists.
- Found: Q4 redraws had near-identical colours (e.g. #f4f4ef vs #f4f6f8) = look-alike jars on 94 levels (was 1),
  and 380 of 517 redraws had a colour pair < 16 apart (CIEDE2000); every original keeps >= 16.
  Fix: `redraw.py separate()` (MIN_DE 16): a true duplicate merges in a 7-colour palette, otherwise one colour of the
  pair moves lighter/darker/away by the smallest step. `art/de.py` = CIEDE2000. Now 0 look-alike jars.
- 27 redraws dropped under richness 25 only because a phantom duplicate colour no longer counts; checked by eye
  (sheets), all clearly better than their originals and not sparse: accepted.
- Kept-subject sizes checked by eye (smallest 12): none too small. Phone screenshots at 4 sizes fine.
- 4 hard fails in that run (395, 2141, 2171, 2463); puzzles change with the art, so re-run CI: 46770944056.
- Run 46770944056: 0 look-alike jars, but the 16-apart step had moved whole skies (Haunted Hollow sky went pale
  lavender to clear a 6% fence colour). Now `separate()` prices each fix as share x colour shift (folding = 3x) and
  takes the cheapest: mean shift vs Q4 is 0.9 dE; biggest moves checked on a sheet (some Outback cliffs redder).
- Level 395 re-rolled: LEVEL_SALT 395:3 (all three bots finish).
- Blocks hard fails 2141, 2171, 2408, 2463: CI says no bot wins; locally `reroll.js` salt 0 won 2171, 2408, 2463
  (seeded, no wall clock, so the difference is unexplained; maybe run order). Settle with the next CI run.
- On the fixed yardstick 11 pictures sat under 25 once phantom duplicate colours were folded; `art/q5_touchup.py`
  adds a moon / pumpkins / sun / window+plant / painting, and restores the candle flame and tower window that Q4's
  tiny-colour fold had dropped. All 11 now 25-62. CI run 46781018467 (pre-touch-up art; the 11 touched levels:
  609 2204 635 634 913 915 2326 871 894 905 892 need replaying locally).
- Run 46781018467 + local replays of the 9 touched main-mode levels: all win. 2408 and 395 fixed by then.
- `.github/workflows/reroll.yml`: one CI job per (level, salt); `quality/fetchroll.sh` pulls results. Blocks
  re-rolls (all three bots finish): BLOCK_SALT 2141:6, 2171:4, 2463:7. Checked on CI (run 46790391610, levels
  2100-2500): all win, no search fail in that range. (The old salts 2171:5 / 2463:1 do fail in fresh runs too, so
  the CI fails were real; my earlier "salt 0 wins locally" was a different puzzle, reroll's salt 0 = no table entry.)
Final re-score (quality/q5-report.txt): 0 hard fails, 0 look-alike jars, 0 non-pour pictures under richness 25
(median 55 vs originals 47), 14 main-mode levels under fun 35 (17 before Q4; all easy, not friction, which Dan said
is fine). finish.sh `bad []`, start-pot 0. Pre-existing, left: near-repeat Tugboat/Fire Boat (2017/2044), two
levels named Queen (1069/1826).
Open:
- Dan to play lab/phone/index.html on his phone (sent at session end). Some colours moved slightly so jars differ:
  a few Outback cliffs redder, a museum window grey; Haunted Hollow got moons and pumpkins.
Next: N1 (native project skeleton + CI). Needs from Dan: confirm iOS 26 minimum.

## 2026-12-01  N1  Native project skeleton + CI  (Done, Dan's phone run pending)
Done:
- Dan confirmed iOS 26 minimum (2026-12-01).
- Swift toolchain in Claude's workspace: not possible (download.swift.org blocked by the proxy). All Swift builds
  and tests run on CI.
- `native/SandfallKit` (Package.swift, `Game` enum: level count, world/index split; 2 tests). Named `Game`, not
  `Sandfall`, because the app module is called Sandfall.
- `native/project.yml` (XcodeGen): app (bundle id com.tucker.sandfall, same as the wrapper so it replaces it in the
  App Store listing), widget placeholder (com.tucker.sandfall.widget), unit + UI tests, Game Center + iCloud KV
  entitlements as in the wrapper. Assets copied from the wrapper. Placeholder home screen in the web palette.
- CI: `engine.yml` (Linux, swift test, every push under SandfallKit): green, Swift 6.4.3.
  `app.yml` (macos-26, on demand + release/*): xcodegen, build-for-testing once, test-without-building on SE 3rd
  gen, 16, 16 Pro Max, iPad Pro 13" (M4) (`native/ci/sims.py` creates them on the newest iOS 26 runtime), screenshots
  printed into the log (`native/ci/fetchshots.sh <run>`), regenerated .xcodeproj committed back by CI.
- First app run: 46798971110.
- Run 46798971110: build + unit + UI tests passed on all four (iOS 26.5 runtime, Xcode default on macos-26);
  screenshots reviewed (placeholder home screen correct at SE, 16, Pro Max, iPad). Commit-back lost a push race;
  fixed with `git pull --rebase`. Run 46800322144 green and committed native/Sandfall.xcodeproj (+ generated
  Info.plists, entitlements). Each app run takes about 6 minutes (x10 macOS minute multiplier = ~60 quota minutes).
- `native/README.md`: how Dan runs it on his iPhone.
Open:
- Dan setting his Team in Xcode edits the .xcodeproj locally, which the next CI regeneration overwrites. Asked Dan
  for his Team ID (not a secret) to put in project.yml `DEVELOPMENT_TEAM`, so signing works with no local edits.
- iPad layout of the placeholder is small-but-fine; real iPad layouts are N15.
Next: N2 (export levels, pictures, themes, golden fixtures). Start with `tools/export/levels.js` on the Node harness.
Needs from Dan: run the app on his iPhone (native/README.md); his Apple Team ID.
- Later (Dec 1 evening): Dan's Apple Developer enrollment page loops, so he's on a free account for now. Game Center +
  iCloud entitlements moved to Release only (`native/project.yml` configs.Release), so Debug signs with the free
  Personal Team; README updated. Dan asked to keep "make them required" on the list: PLAN.md N10 + N18. No Team ID
  needed for now.


## 2026-12-01  N2  Export levels, pictures, themes, golden fixtures  (Done)
Done:
- Found: the Node harness (stub.js fakes `isPointInPath` = always true) measured jar volumes VOL as box areas
  (vial 1, flask 1, jug 1.7, bottle 2.2) where Chromium measures the real shapes (vial 0.63, flask 0.80, jug 1.76,
  bottle 2.36). `planJarSet` uses VOL, so every belt and slide level in the harness had a different jar plan from the
  game players get. Blocks are unaffected (pots are sized by cells). So Q1-Q5's bot checks of slide levels ran on
  the wrong puzzles. Fix: `lab/vol.json` (Chromium's values) injected by mk36.py; harness level 0 now matches the
  browser jar for jar. Re-check: quality CI run 46804981310 (all modes).
- Tray drink spans checked at 375, 393, 440 and 1024 wide: identical in grain columns, so the layout doesn't change
  the puzzle (the `2*cellW-6` jug term only applies to jugs in trays, and trays have no jugs).
- `tools/export/hook.py`: builds `tools/export/build/export_hook.html` (the game + `window.__X`); exporters run in
  Chromium so volumes are the real ones.
- `tools/export/levels.js`: every level's start (mode, jars per line, tray pieces, par, bonus defs, startHash) per
  world in `native/Sandfall/Resources/Levels/`, `engine.json` (constants, jar types with measured volumes, floors),
  picture packs (`Pictures/world-NN.sfpx`, run-length, 9.9 MB). `--check`: byte-identical on re-run.
  `tools/export/verify.py` rebuilds all 2,556 starts from pictures + floor with no game code: all hashes match,
  every colour's jar caps add up to its sand exactly.
- SandfallKit: `Levels/LevelData.swift` (Codable), `Levels/Pictures.swift` (SFPX reader, StartGrid, FNV). Linux CI
  (engine run 46806630824): every level decodes and Swift reproduces all 2,556 start hashes.
- `tools/export/themes.js`: 36 themes (CSS tokens read from the live page, canvas palette), title posters SVG+PDF at
  4 web sizes (checked by eye: Bauhaus, Ukiyo-e, Deco, Sky Islands render), 104 theme font files as TTF
  (`Fonts/LICENSES.md`: OFL, except Permanent Marker and Syncopate, Apache 2.0). Posters will be re-exported at
  the native title's sizes in N11.
- Randomness: the sand now has its own dice (`simRand`, mulberry32, `SIM_SEED`) used only by stepSand, drinkSpan
  and the pour spout; sparks/particles keep Math.random. `scrapT` resets per level. Play feels the same (still a
  fresh seed every level). finish.sh `bad []`.
- Golden fixtures: `tools/export/golden.js` (bot plays, actions logged with rollback on the search's backtracks,
  then a fresh replay with SIM_SEED = n + 1 records hashes every 60 ticks and after each action); CI `golden.yml`,
  `fetchgolden.sh`, `--merge`. Run 46806177484.
- App bundles Levels/Pictures/Themes/Fonts as folders (project.yml); app test reads them from the bundle.
- `docs/DATA.md`: all schemas, replay rules, hash definitions, randomness order.
- Quality CI run 46804981310 on the real (Chromium-volume) jar plans: 0 hard fails across all 2,178 main levels;
  the search bot wins all 807 slide levels, 766/771 belt, 598/600 blocks (the rest won by another bot). So the
  levels players actually get were fine; now the harness checks the same puzzles they play.
- GitHub Actions stopped starting new jobs on Dec 2 ~04:25 UTC: "recent account payments have failed or your
  spending limit needs to be increased" (the private repo's free minutes are used up: two 16-job Linux runs and the
  macOS app runs at 10x). Jobs already running finished. Needs Dan (see end of entry).
- Golden fixtures recorded locally (CI blocked; the CI golden run's tray shards used the slow search bot, level
  2472 alone takes 35 min). golden.js now tries the greedy bot first (no backtracking, so the bot's own run replays
  exactly), search only if greedy can't finish. 2,178 fixtures (all belt/slide/blocks), 2,163 win on replay; 15
  don't (112 124 614 675 708 1234 1260 1283 1414 1521 1542 1816 1859 2328 2446), still valid as replay tests.
  Hashes thinned at merge to action ticks + every 120 ticks + final: 23 MB in
  `native/SandfallKit/Tests/SandfallKitTests/Golden/`. `GoldenTests.swift` checks they decode and match the levels.
Decisions:
- Native app never builds levels: it reads exported starts. Swift only needs mulberry32 for the sand's dice.
- Fixtures use SIM_SEED = n + 1; replays must match the JS order of dice rolls (docs/DATA.md).
Open / next:
- Engine CI run of GoldenTests (commit eee2356) didn't start: Actions minutes. Re-run engine.yml once CI is back.
- Theme posters are at web sizes; N11 re-exports at native sizes. Font licences to re-check before release (N20).
- Web build changed (simRand, scrapT reset): behaviour is the same, so no need to redeploy now; it goes out with the
  next web change.
- Next: N3 (engine: sand core + belt mode), replaying the 771 belt fixtures on Linux CI.
Needs from Dan:
- GitHub Actions is out of minutes for the private repo ("spending limit needs to be increased"). Options: set a
  small Actions spending limit (Linux minutes cost ~$0.008/min; macOS 10x), or make the repo public (Actions free),
  or wait for the monthly reset. N3 needs Linux CI to run Swift at all.
- Dec 1 late: Dan made the repo public (Actions free; he can make it private again later). Engine run 46822072901:
  all 6 tests green, including GoldenTests (all 2,178 fixtures decode and match the levels).

## 2026-12-02  N3  Engine: sand core + belt mode  (Done)
Done:
- `SandfallKit/Engine/SimRandom.swift` (mulberry32, checked against JS values), `Sand.swift` (grid, per-row
  candidate lists, stepSand phases 1-3 incl. floor creep for trays, wake/vacate, eachInReach), `Board.swift`
  (belt level: lines, boarding slot with spacing, belt loop and send-back rule, openings/necks, drinkSpan with the
  dice in JS order and a stable tie sort, retireDeadJars, sweepScraps, startFinish, grid and jar hashes).
- Engine CI runs 46826051810 and 46828472886 (parallel, ~10 min): all 771 belt levels replay their golden fixtures exactly (every checkpoint's grid
  hash, jar hash and grains left) on the first attempt.
- Tests now run in release with `--parallel` (belt replays split into 4 world groups); engine.yml uses pipefail
  (before, a failing `swift test` piped into tee would still have shown green).
Decisions:
- Grains are structure-of-arrays indices, not objects; jars stay classes (JS moves jars by identity).
- pullChance's `Math.pow(x, 2)` is ported as `x * x` (fdlibm special-cases y = 2); replays confirm.
Open / next:
- Speed: about 1.3 s per belt level on the CI runner (~0.5 ms per tick including hashing), fine for 60/120 Hz on a
  phone, but the full 2,178 replays will want the parallel split. Profile in N7 on device.
- Next: N4 (slide + blocks). Trays need tray jar spans (`trayJarW`, `jarSpans`), shaped pots, sandHeld, and the
  `set` actions. Drag physics (`dragSlide`/`dragFree`) are input, not in the fixtures: port and unit-test them.
Needs from Dan: nothing.

## 2026-12-02  N4  Engine: slide + blocks  (Done)
Done:
- Board plays tray levels: pieces (PlayPiece), trayStep (jars pressed within TOUCH of the top drink), tray jar
  spans from `engine.json` `trayOpenings` (new: per-type opening offset/half width in grain columns), pot spans
  across every column a pot covers, sandHeld until the first move, sweepScraps / retireDeadJars / startFinish for
  pieces, piece positions in the jar hash.
- Engine CI 46831188408: all 807 slide and 600 blocks levels replay their golden fixtures exactly (with all 771
  belt: 2,178 levels, ~27 min on 4 cores).
- `Engine/TrayDrag.swift`: dragSlide (one axis, push trains, turning at grid lines), dragFree (grid-line lanes,
  corner turns), endDrag snap (slide: nearest row/column, all the way up near the top; blocks: nearest open spot
  preferring the top row), and the snap glide at 9 cells/s in Board.tick (the web's snapAnim). JS `Math.round`
  ported as `jsRound` (halves go up). Fixtures: `tools/export/drags.js` (128 tray levels x 12 random finger paths,
  every step's blocked flag, positions before release and snap spots). CI 46835260856: all 1,536 drags match.
Decisions:
- Finger input is in points with the tray cell size, like the web's pixels (the 5 pt start threshold and the
  axis choice depend on it).
Open / next:
- The snap glide affects drinking while pieces move (as on the web) but isn't in the golden fixtures (they teleport).
  Covered by a unit test only.
- Next: N5 (pour + tilt + undo).
Needs from Dan: nothing.

## 2026-12-02  N5  Engine: pour + tilt + undo  (Done)
Done:
- Undo: `Board.snapshot/restore/undo`, 200-step history pushed by `place` and by a drag's first real move (`moves`,
  `jarsUsed` restored). Ported quirks kept: restore rebuilds the sand (every grain wakes, tick count resets),
  recounts grains left, cancels the finish, doesn't rewind the dice, and forgets each jar's home line (a jar sent
  back after an undo goes to the shortest line).
- `Engine/Bonus.swift`: `PourBoard` (pouring 14 grains a tick with spout jitter, empty colour deselects, poke stick,
  settle-then-score, stars at 84/70%) and `TiltBoard` (sloped corners, pots split per colour and shuffled with the
  level's own mulberry seed, lean physics with the exported `tiltDrag`, bumper bounce and shatter over 250, two
  drink passes a tick, auto send-back after 3.5 s with under 60 grains, finish at 2.5% left, par stars).
  `drinkSpan` is now one shared `Sand.drink` used by belt, trays and tilt; `Sand.putGrain` added.
- Fixtures: `tools/export/undo.js` (168 levels: snapshot a third in, undo two thirds in, replay on) and
  `tools/export/bonus.js` (126 pour/tilt levels, scripted player; tilt mostly 3 stars, the pour script is random so
  1 star). Engine CI 46910712791: all 25 tests green, including every undo and bonus replay.
- Fixed: fixture loops that ended on a tick limit recorded the last hash before that tick; they now hash after it.
- ARCHITECTURE.md: engine API table.
Open / next:
- Bonus fixtures cover every third pour/tilt level (all 378 export and decode; the 126 replay). Enough: the code
  paths are the same for all.
- Next: N6 (board renderer, still), the first session with screens to look at.
Needs from Dan: nothing.

## 2026-12-02  N6  Board renderer: still  (Done)
Done:
- Repo access: the session's first try to attach dtucker/sandfall with push access was refused; Dan re-approved.
- SandfallKit `Render/`: `BoardLayout` (the web's `dims` + `layout`), `GrainShades` (`shades`, `crispGrains`),
  `Board.swatchColour(space:)` and `isDrinking(_:)` (tray cues). `tools/export/board.js` records the web layout
  for 21 sample levels x 4 device sizes and a hash of every grain's shade; `BoardLayoutTests` match all of it (CI).
- Engine CI takes a `filter` input (workflow_dispatch) to run one test class in a minute instead of 26.
- App `Board/`: `GameData` (bundle data, themes.json, theme fonts registered at launch), `BoardScene`, `SandView`
  (MTKView + Sand.metal: crisp sand texture over the striped well), `BoardChrome` (Canvas: frame, grate, belt,
  pips, lines of jars, trays, swatches, spans, stones, pots, jars, "Move a pot" pill), `BoardView`.
  Launch argument `-board <n>` opens a level's board; `BoardScreenshotTests` screenshots the 21 samples.
Decisions:
- Board drawing is split: Metal draws the picture well (the part that moves every frame in N7); the chrome
  (jars, pots, belt, tray) is vector drawing in SwiftUI Canvas, ported from the web's canvas code line for line.
  Crisp at any scale, far less code than vector paths in Metal; revisit in N7 only if Canvas can't hold 120 Hz.
- The board sits at the bottom of its room, centred, with 62 pt kept clear above it for N9's header (as the web).
- App CI 46945199448: built first time; all unit and UI tests green on SE, 16, 16 Pro Max, iPad Pro 13".
  Reviewed native | web sheets for all 21 samples at all four sizes, plus zoomed crops: same layout to the point,
  same grain texture and bevels, same jars, pots, stones, swatches, spans, pips and "+N MORE". No difference worse
  than the web. The native "Move a pot" pill uses the world's own font (the web lab shot fell back to a system font).
- Engine CI (full, 46947509520) still green with the new tests.
Open / next:
- Not drawn yet (all moments that don't occur on a still start board): sand inside jars and pots (needs the web's
  FILL table exported, and `potPattern`), squash/wobble, grains in flight, finish sheen. The pour and tilt bonus
  boards. All moved into N7 (PLAN.md).
- UI screenshots take ~40 min of macOS time per app run now (21 launches x 4 devices). Fine while the repo is
  public (free); if it goes private, cut the samples per device.
- Next: N7, motion at 120 Hz.
Needs from Dan: nothing to unblock N7. Optional: open native/Sandfall.xcodeproj, add `-board 389` under
  Scheme > Run > Arguments, and run it on his phone to see a native board.

## 2026-12-02  N7  Board renderer: motion at 120 Hz  (Blocked on Dan: smoothness on his iPhone)
Done:
- SandfallKit: `Board.events` (`BoardEvents`: pulled, swept, boarded, wrapped, sentBack, done, finishing), the web's
  `EV`. `BoardEventsTests`: replays still match with hooks on; every grain is drunk, swept or left at the finish.
- App `BoardMotion`: the Metal view's display link is the clock; the game steps at a fixed 60 Hz, everything else
  animates per frame (port of the web's tick visuals): jars glide (dt*13), ride the belt in lockstep, fade in after
  a lap, squash on boarding, wobble while filling; grains fly in clumps of 8 (gravity timing as the web); jars fill
  by real shape volume (`FillTable`, the web's FILL traced with CGPath) with grainy sand (`SandPattern`); pots fill
  row by row; full jars crouch, hop and fade with sparks; hitstop 35 ms; the finish tops jars up and brings the
  picture back with the sheen (in the shader). Belt treads move; the "Move a pot" pill pulses.
- Debug: `-autoplay` plays the 21 sample levels by the golden bot (Resources/Debug/autoplay.json), skipping idle
  waits; `-overlay` shows fps, worst frame, missed frames; `-still` keeps N6's still board for screenshots.
  CADisableMinimumFrameDurationOnPhone on, so ProMotion iPhones get 120 Hz.
Decisions:
- Sand is redrawn per game step (60 Hz, like the web); jars, grains in flight and the belt move at 120 Hz. Grains
  inside the picture move one cell per step, so there's nothing between steps to interpolate.
- Pour and tilt boards split out to N7b, to keep this session to the main modes.
- App CI 46977719376 + 46986710272: everything green. `BoardMotionTests` play levels 0 (belt), 1 (slide) and 2
  (blocks) to the finish headless: every grain lands, nothing left in flight, the reveal runs. N6's 21 still
  boards re-checked against the web: unchanged.
- Motion screenshots (3 levels x 3 moments x 4 devices) reviewed: belt jars ride and fill, grains fly into the
  openings, tray jars and pots fill with grainy sand by shape, span strips and swatches follow the sand, pots move.
- Fixed on the way: the chrome canvas sometimes skipped redraws (it now reads the timeline's date); the engine ran
  unoptimised in Debug builds (game ~50-100 ms a frame in the simulator) and now builds with -O there (~1-2 ms).
- App CI: `only` input runs chosen tests; screenshots also come out of the result bundles; the log lists every
  test case. Overlay shows game and draw ms per frame.
Open / next:
- Real smoothness can only be judged on a phone: CI simulators render in software (30-40 fps there, draw ~1-2 ms,
  game ~1-2 ms). Dan's check: native/README.md, "Watch a board play itself".
- Grains in the picture move a cell per game step (60 Hz), as on the web; only jars and flying grains are drawn at
  120 Hz. If Dan finds the sand itself steppy at 120 Hz, interpolating grains needs per-grain drawing (a later
  session; note in QUALITY review).
- Next: N7b (pour + tilt boards) while waiting on Dan; then N8.
- Debug autoplay.json ships in the bundle (43 KB); drop it from Release builds in N17.
Needs from Dan:
- Run `-board 389 -autoplay -overlay` (and 1, 2) on his iPhone from Xcode; say how smooth it feels and what the
  overlay's fps / missed numbers read.

## 2026-12-02  N7b  Pour + tilt bonus boards  (Done)
Done:
- Dan (Dec 2): keep going while he can't test until tomorrow; remind him of everything put off after each step.
  New `docs/WAITING-ON-DAN.md`, listed in every closing message (rule in CLAUDE.md).
- `SandSource` protocol for the Metal view; `BonusMotion`, `BonusLayout`, `BonusChrome`, `BonusBoardView`,
  `BonusPreviewScreen` (`-board <pour or tilt level>`). Debug autoplay plays the golden bonus scripts for 8, 26,
  373, 878 (Resources/Debug/autoplay.json, "bonus").
- App CI 46996221022: built first time; `BonusMotionTests` (pour 8 and tilt 26 play to their end headless; the
  guide covers every cell) and `BonusScreenshotTests` green on all four devices. Reviewed native vs web (lab) at
  all sizes: guide hatching, headroom line, spout and HOLD TO POUR, rail and bumpers, pots, the pot line and +N
  match; zoomed the tilt rail side by side.
Decisions:
- The bonus board has no frame round the picture, as the web lab; the tool bar is N9's (level screen).
Open / next:
- Touch for pour (spout, poke) and tilt (lean, tap a pot) comes with N8, with the main modes' touch.
- Next: N8 (touch, haptics, tilt, sound). N7 still waits on Dan's phone check.
Needs from Dan: nothing new (see WAITING-ON-DAN.md).

## 2026-12-02  N8  Touch, haptics, tilt, sound  (Blocked on Dan: play on his phone)
Done:
- `Platform/`: `Haptics` (the wrapper's, plus the web's tick throttle and flow steps; off with `Settings.haptics`),
  `Motion` (the wrapper's; lean = degrees / 28 as the web), `Sound` (AVAudioEngine synth of the web's `Snd`: tones
  with 8 ms attack and exponential fades, glides, the filtered-noise pour hiss following the pour; ambient session),
  `Settings` (web keys `sandfall-sound`, `sandfall-haptics`).
- Touch (`BoardTouch` gesture -> `TouchTarget`): belt taps on a line's front jar (place; full belt flashes red,
  blocked sound, warn tap); tray drags through `TrayDrag` (tick per cell crossed, held-back shake + blocked sound,
  let go -> glide, land squash + clink + tap), lifted shadows while held. Pour: finger sets the spout and pours.
  Tilt: finger left/right of centre leans (else the phone's lean), tap a waiting pot to swap it in.
- Feedback from play: pops climbing with a streak, hitstop, win chord + success tap at the reveal, pour hiss and
  rumble from the smoothed pull count; tilt bumper clinks, pot pops, shatter.
Open / next:
- App CI 47000725154: `TouchTests` (taps fill the belt and the next is refused; a jar dragged up a row lands there
  and releases the sand; pour pours under the finger; tilt leans left) and `TouchScreenshotTests` (real XCUITest
  taps and a drag through the SwiftUI gesture) green on all four devices; screenshots reviewed.
- On the SE run only one of the three quick belt taps showed on the belt after 3 s (the others did on every other
  device, and the headless test covers placing). Recheck when Dan plays; if taps are dropped on a busy frame, move
  belt taps to the touch-down of a UIKit gesture recognizer.
- Next: N9 (level screen). N7 and N8 both wait on Dan's phone.
- Smoothed haptics and sound need Dan's phone to judge (simulators play neither).
Needs from Dan:
- Play about 10 levels on his phone (Xcode, `-board <n>`: 0 belt, 1 slide, 2 blocks, 8 pour, 26 tilt, or any level
  number) and say how it feels against the wrapper app: touch, taps, sounds, the sand rumble.

## 2026-12-03  N9  Level screen  (Done)
Done:
- SandfallKit `Board.hint()` (the web's `computeHint`) + `BoardHintTests`.
- `Screens/LevelScreen.swift`: `AppModel` (home or level, restart by rebuilding the level view), `LevelScreen`
  (builds the game once per level), `MainLevelScreen` / `BonusLevelScreen`, `LevelHeader` (Liquid Glass gallery,
  undo, pause buttons; kicker + heading in the world's type, 62 pt, same place on every level), `TipCard` (first
  time per kind, under the header until the first move), hints drawn on the board (first level of each kind and
  level 0), `PauseSheet` (Resume, Restart level, How to play, Settings, Back to gallery; swipe down resumes),
  `SettingsSheet` (sound, haptics for now), `WinCard` (Perfect/Done as the web; Next level primary, Gallery,
  Replay, Share the picture), `BonusTools` (colour jars with what's left, Poke stick, Done; Send back, Restart) and
  the bonus status line. `Screens/ThemeStyle.swift`: the world's display/label type from its tokens.
- Undo in `BoardMotion` (snaps everything to the restored state), pause freezes the game, `LevelStatus`
  (@Observable: canUndo, moved, won) so SwiftUI only watches what the screen shows.
- Home screen has a Play button (to the last level played) until N11's title and gallery.
Decisions:
- The tilt status line drops the seconds counter the web showed: no timers (standing rule). The par still decides
  stars, which stay quiet.
- Stars aren't shown on the win card (Dan doesn't care about them); "Perfect" says a level was played on par.
- Idle hints (after 20 s without progress) are not ported: GAME.md says hints only on the first level of each kind.
Open / next:
- App CI 47007339822: all unit tests (undo puts the jar back, a paused board doesn't step) and `LevelScreenTests`
  (tip + hint on a first slide level, pause sheet, belt level autoplayed to the win card and Next to level 2, pour
  level with tools) green on all four devices; screenshots reviewed at all sizes.
- Fixed after review: on the SE the kicker wrapped and the name clipped; both now stay on one line and shrink
  (47012016018). Container accessibility identifiers overrode the buttons' (removed). App CI now runs every device
  and exports screenshots even when one fails.
- Last run 47016104624: three devices green; the iPad timed out taking a screenshot in the simulator (CI flake;
  the same test passed on the iPad in 47007339822). If it recurs, give the iPad UI tests a longer screenshot wait.
- Open: the poke stick works but has no cursor; tips cover the top of the picture as on the web.
- Next: N10 (progress, saves, migration, Game Center). Its device check needs the paid developer account.
Needs from Dan: nothing new (see WAITING-ON-DAN.md).

## 2026-12-03  N10  Progress, saves, migration, Game Center  (Done)
Done:
- `tools/export/saves.js`: loads 14 save samples into the web game in Chromium (new player; layout 1, 2, 3; no order
  key; order without Bauhaus first; stale offer; legacy keys; unlockAll; level out of range; broken JSON; a wrapper
  iCloud copy with everything done) and records every stored key after load, the open levels, finished worlds,
  picks owed, totals and Next-level stops, plus every world's road -> `Tests/SandfallKitTests/Saves/saves.json`.
- SandfallKit `GameProgress` (+ `JSONValue`): the web's load/migrations/progression, `merge` for two copies.
  `ProgressTests` check every sample key by key and every level's open state against the web.
- App: `SaveStore` (the wrapper's `sandfall-save` in UserDefaults + iCloud KVS; merge on launch and on iCloud change;
  stamp and write both on every change; folds in the loose keys earlier native builds wrote), `Settings` and tips
  read/write through it, `GameCenter` (wrapper's, Release only for now), wins recorded with stars (bonus too; a
  broken tilt pot isn't a finish), Next follows the road (`next(after:)`; at a world's end, home until N11's picker),
  Game Center row in Settings (Release). `-fresh` launch argument for UI tests.
- `SaveStoreTests` (simulator): a wrapper-app save (layout 2) on the phone carries over and is written back
  migrated; iCloud-only copy carries over; two devices merge; changes stamped and kept; loose keys folded.
Decisions:
- Save format stays the web's, byte for byte in meaning: the native app, wrapper and web can all read each other.
- Two copies merge rather than newest-wins (the wrapper's rule): newer copy is the base, but best stars and worlds
  found on either survive. Nothing finished can be lost by a stale device.
- The web derives a missing world order from stars *before* the old-layout migrations move them (so a layout 1/2
  save without an order key keeps only Bauhaus open). Matched as is; only very old web saves are affected.
- `Progress` was renamed `GameProgress` (clashed with Foundation's `Progress`).
Open / next:
- Engine CI 47028883405 green: all 8 `ProgressTests` match the web on the first try.
- App CI 47028880489 (full suite): SE and Pro Max all green incl. `SaveStoreTests`; iPhone 16's first UI test
  failed to launch the simulator (Xcode "signal 19" flake); the run then hit the 60-minute limit on the iPad. The
  full suite now takes ~65 min on four devices: app.yml timeout raised to 90.
- App CI 47036856020 (SandfallTests + LevelScreenTests + ScreenshotTests): all unit tests incl. `SaveStoreTests`
  green on all four devices; LevelScreenTests green on the three iPhones (win -> Next follows the road to level 2).
  On the iPad the UI query timed out while waiting for the win card (the iPad flake N9 saw). Screenshots reviewed
  at all sizes: unchanged from N9, tips show on `-fresh` launches.
- Open: iPad UI tests time out on accessibility snapshots while a board animates; if it keeps happening, poll less
  often (sleep, then one check) or pause the board's accessibility updates in UI tests.
- Open: the belt tip stays up on an autoplayed win (autoplay doesn't count as "moved"); only in debug autoplay.
- Open (blocked on the paid account): make Game Center + iCloud required in Debug too (`project.yml` TODO), flip
  `GameCenter.available` to always true, drop the Personal Team notes from native/README.md. Folded into N18's
  prerequisite.
- Next: N11 (title, gallery, world picker, zoom). The world picker uses `GameProgress.currentOffer`/`choose`.
Needs from Dan: nothing new (on-device iCloud + Game Center checks wait for the paid account; see WAITING-ON-DAN.md).

## 2026-12-03  N11  Title, gallery, world picker, zoom  (Done; zoom feel on device pending)
Done:
- Web reference screenshots (title, gallery top/end, world end with the pick gate) taken with Playwright from
  `lab/sf_hook.html` at iPhone 16 size to port from.
- `Screens/AppModel.swift`: navigation stack (title → worlds → gallery → choose) + the level as a full-screen cover
  that zooms out of its gallery frame (`navigationTransition(.zoom)`, `matchedTransitionSource` on each frame;
  interactive dismissal off so board drags never close it). Next level swaps the level inside the cover; at a
  world's end it closes back into the gallery, whose gate offers the next world.
- `TitleScreen` (poster PDF for the nearest exported size, cover-scaled, bottom edge on the words; SAND/FALL in the
  world's display type; tagline; world · movement; `ProgressShelf`; Continue/Play + Worlds), `GalleryScreen`
  (header with back, kicker, name, movement · years, count, bar; 3/5/6-column wall; finished in colour, open as a
  faint grey study, locked empty with a lock, bonus round with POUR/TILT; next one glows; gate card; Key legend and
  Settings), `WorldsScreen` (cards in each world's own colours and type), `ChooseScreen` (the offer),
  `LockedSheet`, `Thumbs` (crisp thumbnails, posters).
- Debug args: `-done 0-13,71` and `-order 0,9` seed a `-fresh` save for screenshots.
Decisions:
- Tapping an open picture plays it straight away (zooming in), instead of the web's level card with a Play button:
  one tap fewer and the zoom is the feedback. Locked pictures still explain why in a small sheet.
- `ScreensTests` (UI): title → Continue → gallery → tap picture 15 (zooms into the level) → Gallery (zooms back)
  → Worlds list; and a finished world → the gate → the picker → a picked world opens on its gallery.
- App CI 47042970905: everything green on all four devices (incl. LevelScreenTests on the iPad this time) except
  the picker test on SE and 16: SwiftUI reused the previous world's gallery (same stack slot) with its scroll
  position, so the new world showed its end. Fixed with an identity per world (`.id(w)`); rerun 47048230526 green on all four devices; the picked world opens at picture 1 with it glowing.
- Screenshots reviewed at all four sizes (title, gallery, level from the gallery, worlds, gallery end, picker,
  new world): match the web's layout and each world's type and colours; iPad gallery 6 columns.
- CI: build-for-testing errors now reach the log (stderr was lost behind `tail`).
Open / next:
- On device (Dan): does the zoom into a picture and back feel smooth? Is tapping straight into a level right, or
  does he want the web's level card first?
- Later polish (N17): the gallery's back swipe (hidden nav bar turns off the edge swipe; the back button works);
  the tilt badge symbol ("level") reads as a small bar; title column on iPad could be larger.
- Next: N12 (the 36 world themes).
Needs from Dan: try the gallery and the zoom on his iPhone with the next Xcode run (added to WAITING-ON-DAN.md).

## 2026-12-03  N12  The 36 world themes  (Done on Claude's side; Dan's review of the sheets pending)
Done:
- Review sheet pipeline: `ThemeSheetTests` (UI, iPhone 16 only, told by the app window's size) shoots every world's
  title, gallery and a level with the win card (`-win` debug arg); web screenshots of the same three screens by
  Playwright (script in the log of this session: /tmp/websheet.js pattern, lab/sf_hook.html, 393x852, insets 59/34);
  `tools/compare/worlds.py` puts web and app side by side, six worlds per sheet.
- First sheet (run 47060998810): colours, fonts, posters and frames match; gaps: the SAND/FALL logo much smaller than
  the web's (squeezed by the poster), and each theme's own title CSS (colour, size, italic, slant, turn, outline,
  first letter, lowercase) missing; gallery opened at the top instead of at the next picture.
- Gallery frames now as the web hangs them (`#mapBoard.gal`): pale mat, 3-pt ink frame, shadow, 10% inset, todo
  at 30% grey, locked inset outline, accent frame + outward pulse for the next one.
- `tools/export/styles.js` → `Themes/styles.json`: computed styles of the logo, tagline, movement line, gallery
  kicker/name/movement, level kicker/name for every world at 393 and 1024 wide. `StyledText` draws them.
- Level screens follow the world's light/dark (status bar on dark worlds).
- Second sheet (run 47067707003): logo size, colour, outline, slant and case now follow each world. Note: the web
  reference shots fall back to system fonts (Google Fonts can't load in Claude's workspace), so where faces differ
  the app (bundled fonts) is the faithful one. Gallery now opens around the next picture.
- CSS font stacks fall back to families iOS has (Hiragino Mincho for Ukiyo-e, Didot for Art Deco) when the first
  isn't bundled.
- Final run 47075717407: ThemeSheetTests, ScreensTests, LevelScreenTests and unit tests green on SE and iPhone 16;
  Pro Max hit the known "UI query timed out" while the sand animates (tapping Next), iPad failed to launch the
  simulator (CI flakes, not N12). Four app-only review sheets made (`worlds.py --app-only`, nine worlds each) and
  sent to Dan.
- Fixed after the review: the win card's glass took the bright picture's colour under it, so a dark world's light
  words faded (Big City); it is now tinted with the world's surface.
Open / next:
- UI-test flake: snapshot queries time out while a board animates on the bigger simulators. Next session that
  touches UI tests: pause the board (or stop accessibility updates) while XCUITest queries, or wait without queries.
- The web's per-theme decorations around headings (Ukiyo-e's boxed name, Art Deco's double rules) are not drawn
  natively; fine for now, revisit in N17 polish if Dan misses them.
- Next: N13 (settings + accessibility).
Needs from Dan: look over the four world sheets; say which worlds look off.

## 2026-12-03  N13  Settings + accessibility  (Done)
Done:
- `Platform/A11y.swift`: Bold Text, Increase Contrast, Reduce Motion, Differentiate Without Color, VoiceOver, kept
  current from UIAccessibility notifications. Themed fonts go one weight heavier with Bold Text; muted text nearly
  full contrast with Increase Contrast.
- `Settings`: colour patterns (`sandfall-cb`) and reduce motion (`sandfall-rmotion`), web keys, defaulting to the
  iPhone's Differentiate Without Color / Reduce Motion until set in the game.
- Colour patterns on the board (the web's `cbMark`/`cbInk`): picture sand, jar sand (42-grain tile at grain size),
  lids and pot rims; switching mid-level shows on the next repaint.
- Reduce Motion: no zoom into levels (plain cover), no pulsing next frame, hint box holds still, no shake.
- Settings form: Sound, Haptics; Seeing (Colour patterns, Reduce motion, with explanations); Show tips again
  (`GameProgress.forget`); Game Center (Release); privacy line; version.
- VoiceOver on the board (`BoardAccessibility`, only while VoiceOver runs): the picture (% drained), every jar and
  pot by colour name and fill ("Red jar, half full, line 2, next"); double-tap sends a line's front jar.
- `AccessibilityTests`: screens at the largest accessibility text size, settings, colour patterns on belt and blocks.
- Largest text (AX5) review: the title squeezed its words off screen; now the poster takes what's left (at least a
  third) and the whole title scrolls; buttons stack at accessibility sizes; pause sheet scrolls; win card buttons
  stack. Pinned headers grow to a cap (gallery header xxxLarge, level HUD xLarge, gallery plaques accessibility1)
  so the wall and the board keep their room; the wall goes to 2 columns at accessibility sizes.
- Colour patterns screenshots (belt and blocks) checked: stripes, dots and grids in the picture and on pots.
- CI runs 47136425038, 47146570084 green (AccessibilityTests, ScreensTests, ScreenshotTests, unit tests); final run
  47152612529 green on SE, 16 and Pro Max, cancelled by GitHub before the iPad (iPad passed the same tests in 47146570084).
- QUALITY.md section 3 ticked, with notes on the caps and on VoiceOver play (belt only).
Open / next:
- VoiceOver play for slide and blocks levels (moving a piece by actions) is not done; stretch goal, revisit in N17.
- Turning colour patterns on while a tray level is still holding its sand repaints only once the sand moves.
- Next: N14 (keepsake video, Photos, widget).

## 2026-12-03  Fix  Dan's first native run: "Cannot find 'A11y' in scope"
- The committed Sandfall.xcodeproj is regenerated by CI only when a run succeeds; N13's runs ended in a flaky
  failure or a cancel, so the project in git missed A11y.swift, BoardAccessibility.swift, AccessibilityTests.swift.
  Fixed the project, and app.yml now commits the regenerated project right after a good build (run 47165134131
  built and committed it).
- Dan had first opened ios-wrapper/Sandfall.xcodeproj (needs iCloud in every build, so it can't sign with a
  Personal Team); pointed him to native/Sandfall.xcodeproj. His Apple Developer enrollment is pending with Apple.
- Dan sent his Personal Team ID (3P957J84L7); now DEVELOPMENT_TEAM in project.yml, so pulls keep it. Replace it
  with the paid team's ID once Apple approves the account. Signing on his iPhone works (profile created).

## 2026-12-03  Fix  Dan's first play on his iPhone
Dan's notes: a tilt win left sand behind; tilt shouldn't switch pots by itself; the waiting pots could be bigger;
Next level seemed to skip pictures; no sound.
Done:
- Tilt (`TiltBoard.picks`, on in the app, off for the web-golden replays): a full pot leaves the rail and the next
  waits for a tap; Send back empties the rail; no automatic send-back. "TAP A POT TO BRING IT ON" over the rail,
  status line says so too.
- Waiting pots: a row of six big slots under the rail (`BonusLayout.rowH`, `slot`), with the colour shown on empty
  pots; tilt keeps a 76-pt row for Send back / Restart.
- A tilt win dissolves the last scraps of sand over 0.6 s (they were the 2.5% the game lets go); the tip card goes
  once you steer, and never shows over the win card.
- Next level: picture order (`GameProgress.next`); the web's road order is `webNext` (still checked against the web).
- Sound: his phone was in Silent mode; the app follows the Silent switch (`.ambient`). Asked whether he wants sound
  in Silent mode.
- Dan: haptics "very cool" but a touch aggressive; sound should ignore Silent mode. Done: Haptics setting is now
  Off / Gentle / Strong (`sandfall-hapticLevel`; Gentle the default: rumble about half as strong and rounder, taps
  at 60%); audio session `.playback` + mixWithOthers, so sound plays in Silent mode at the phone's volume, and the
  Sound switch turns it off. (The phone has one vibration motor, so the rumble can't follow the jar.)
- Dan on the zoom (works; sometimes jittery, the gallery shifts during it, the black frame snaps back late, round
  frames start square) and Gentle haptics (good, but the blocked-pot buzz is too strong). Done: the zoom source is
  clipped to the frame's shape; the gallery no longer scrolls when a level opens (Next level scrolls it instantly,
  behind the open level); the Metal pipeline is made once at launch (`SandGPU`) instead of per level; on Gentle a
  blocked pot gives a soft tap instead of the warning buzz. Dropped the web-build check from his list.

## 2026-12-03  N14  Keepsake video, Photos, widget  (Done; device checks pending)
Done:
- CI flake: LevelScreenTests no longer waits for autoplay to reach the win card (it polled the UI while sand ran
  and timed out on the iPad); it opens the win card with `-win`. Playing to the end stays in BoardMotionTests.
- `Board/Keepsake.swift`: `KeepsakeRecorder` (BoardMotion keeps one-byte-a-cell sand snapshots, at most 160,
  halving when full); `KeepsakeVideo` (4 s, 1080x1350 H.264, 30 fps: whole picture, drain picked by sand left
  so undos never refill, a beat empty, the picture fades back; world page colour, well, level name, world).
- Win card shares the video once made (still picture until then); the share sheet's Save Video puts it in Photos
  (NSPhotoLibraryAddUsageDescription).
- Widget: `Shared/WidgetFeed.swift` (snapshot + face, compiled into app and widget), App Group
  `group.com.tucker.sandfall` (Release-only like iCloud), small/medium/large, tap opens the world
  (`sandfall://level/N`). App writes it on every main-mode win (`WidgetPublisher`).
- App and widget versions now come from MARKETING_VERSION / CURRENT_PROJECT_VERSION (were a fixed 1.0).
- `KeepsakeTests`: plays levels 0 (belt), 2 (blocks), 389 (Outer Space, dark) to the win, makes each video
  (120 frames, 4.0 s, 1080x1350, about 2.7 MB), checks length/size, attaches frame strips + the MP4; drain plan
  never refills; recorder stays under its cap; widget faces at iPhone 16 and SE sizes, light, dark and empty.
- Unit tests can't see SCREENSHOT_DIR, so review images go in as XCTAttachments; app.yml's fallback now pulls
  PNG and MP4 attachments out of the result bundles, and the log carries iPhone16-keepsake-0.mp4.
- app.yml commits the Info.plists XcodeGen rewrites (the commit step failed on them).
- Final run 47230972502: 25 unit tests + LevelScreenTests green on SE, 16, Pro Max and iPad. Reviewed: keepsake
  strips (light and dark worlds), the MP4 (h264 1080x1350 30 fps, 4.0 s), widgets small/medium/large.
Decisions:
- The video shows the picture's sand only (no jars or belt): it reads at a glance and loops cleanly.
- Sharing the video replaces sharing the still once it's ready (about a second); Save Video in the share sheet
  is the Photos path, so the win card keeps three buttons.
- Widget changes only on a win (no timeline polling); bonus levels (pour, tilt) don't update it yet.
Open / next:
- On device (Dan): share a keepsake to Messages and Save Video to Photos; the widget needs the App Group, which
  needs the paid account (Release-only until then, like iCloud).
- Later (N17): bonus-level keepsakes and widget updates; maybe show jars filling in the video.
- Next: N15 (iPad layout, keyboard, pointer).
Needs from Dan: try sharing a video from a win card; add the widget once the paid account is active.

## 2026-12-04  N15  iPad layout, keyboard, pointer  (Done)
Done:
- Board grows on iPad: `BoardLayout(maxW:)` (default 720, the web's cap; the app passes `BoardScene.maxBoard`
  1100), and bonus boards too. Phones never reach 720, so their layouts are unchanged.
- Tip and win cards at most 560 wide, centred. Pause sheet rises to a fixed, text-scaled height (`@ScaledMetric`
  470) on every device: the medium detent cut off Back to gallery on SE and iPad (size-class checks don't work
  inside a sheet, it reads compact), and measuring the content to size the sheet looped and hung the UI tests.
- Landscape title on iPad: poster fills the left half, words centred on the right. Gallery: 8 columns past 1200 pt.
- Keyboard (`Screens/KeyCommands.swift`): menu commands ⌘Z undo, ⌘P pause/resume, ⌘R restart, ⌘↩ next level,
  ⌘G gallery. They show in the iPad menu bar and the ⌘-hold list, and go through `AppModel.press` (the level
  watches `keyTick`). Tried first: `focusedSceneValue` (never reached the menus from the level's full-screen cover),
  bare Esc (never reached the app in the simulator), Return as `.defaultAction` on Next and Continue (didn't fire,
  and the iPad Next button stopped taking taps). Esc still closes the pause sheet like any sheet.
- Pointer: buttons, frames and cards lift (`PressStyle` hover effect); on the board a soft outline marks the jar
  or pot a click would move (`BoardMotion.hover`, `BoardChrome.drawHover`).
- `IPadTests` (UI, iPad only): landscape title, gallery, level, pause, win, blocks, bonus; ⌘P and ⌘G.
- app.yml: `devices` input to run on chosen simulators (iPad-only reruns are ~15 min instead of ~40).
- Runs: 47252181007 all four devices green (IPadTests, LevelScreenTests, ScreensTests, 25 unit tests); 47265916895
  SE + iPad green after the pause-sheet fix. Reviewed: iPad portrait level (board 840 wide, was 680), landscape
  title (poster left, words right), gallery (8 columns), levels (belt, blocks, bonus), pause, win; SE pause.
Decisions:
- Pause is ⌘P, not Esc (see above). Updated QUALITY.md.
- Landscape levels keep the board centred with room either side; the first-time tip overlaps the top of the
  picture until the first move, as it does on phones.
Open / next:
- Only the 13" iPad simulator is in CI; QUALITY 4 also names the 11" (portrait and landscape). Add it in N17.
- Pointer hover on the board and the ⌘ shortcuts are only tested by UI test, not felt on a real iPad.
- Next: N16 (glass app icon, launch, App Store art).
Needs from Dan: if he has an iPad, try it with a keyboard or trackpad (optional).

## 2026-12-04  Fix  Dan's bonus-level notes
Dan: a tilt pot just disappears (wants the slide levels' fill-and-pop); no sound on pour levels; on pour levels he
can't tell how much of a colour is left.
Done:
- Tilt: a filled pot tops up to the brim, crouches, hops up and fades with a spark burst; the pop chime (climbing
  within 4 s) and a medium tap sound at the hop (`BonusMotion.popping`, `BonusChrome.drawPot`). The result card
  waits for the last pop (0.85 s).
- Sound: pour levels hiss and rumble softly with the pour rate; tilt hisses while a pot drinks (it only rumbled).
- Pour colours are jars (`PourJar`): lid always in the colour, tinted glass, sand showing the share left, never
  below a 14% sliver until truly empty; poured-out jars fade but keep their colour. VoiceOver says "Red sand, 40% left".
- `BonusLookTests`: frames of a tilt pop, the jars at 100/60/30/4/0%, a real pour. Run 47268969741 green (iPhone 16,
  SE); reviewed the strips and the pour level screenshot.
Open: sounds and the pop feel only checked in tests; Dan to try on his phone.

## 2026-12-04  N16  Glass app icon, launch, App Store art  (Done; icon on device pending)
Done:
- Icon: `native/Sandfall/AppIcon.icon` (Icon Composer bundle: icon.json + Assets 1-sand.png, 2-jar.svg, 3-lid.svg),
  Dan's design: a big jar of sunset sand (pink on top) on a purple gradient, sand in the game's grain shades.
  Made by `tools/icon/make_icon.py` (also writes a flat preview to native/build/icon/). Glass on the jar and lid;
  iOS makes the dark, tinted and clear versions from the layers. The old asset-catalog icon (the wrapper's sand
  close-up) is removed, so `AppIconTests` fails if Xcode ever stops compiling the .icon. XcodeGen types it
  `wrapper.icon` and actool still compiles it (CFBundleIcons → AppIcon).
- Launch: kept the plain cream launch colour (LaunchBG); the title's first frame follows the last world, so a
  plain colour is the calm choice.
- Gallery fix: finished pour/tilt (round) frames drew nothing since the zoom-clip change (a 999-pt corner radius
  on `matchedTransitionSource`); round frames now use the default zoom source.
- `-notips` debug arg; CI sets a 9:41 status bar on every simulator.
- App Store screenshots: `AppStoreTests` (devices by real screenshot width, ≥1300 px) → CI commits full-size PNGs
  to `appstore/iPhone16ProMax/` (1320x2868) and `appstore/iPadPro13inchM4/` (2064x2752): title, gallery, belt,
  Space Dog, slide, win, worlds. Order and notes in `appstore/README.md`. Reviewed both sets.
Decisions:
- Plain screenshots, no captions (calm; real screens). Worlds list left out of the iPad upload.
Open / next:
- N17 polish: the phone gallery opens scrolled a little, so the top row's labels sit under the header; the win
  screenshot shows the level's start behind the card ("Move a pot" pill).
- Dan: see the icon on his phone after the next pull and run; open AppIcon.icon in Icon Composer only to tweak.
- Next: N16b (rating prompt + Send feedback), which needs the support email.

## 2026-12-04  N16b  Rating prompt + Send feedback  (Done; rows wait for the email + App Store ID)
Done:
- `GameProgress.shouldAskForRating(version:)` / `markRatingAsked` (SandfallKit, `RatingAskTests`): 8 pictures
  finished, once per app version, kept in the save as `sandfall-ratingAsked` (follows iCloud).
- Win card asks 1.6 s after it appears (after the win is saved), through SwiftUI's `requestReview`; never on the
  broken-tilt-pot card (`WinCard.finish`). `-fresh` runs skip it unless `-ratingTest`, so screenshots stay clean.
- `Platform/Support.swift`: support email and App Store ID in one place (both empty for now); Settings' Feedback
  section shows Send feedback (Mail draft with version, iOS, device model; else mailto; else copies the address)
  and Rate Sandfall (App Store write-review page) only once each value is set. Debug args `-supportEmail`,
  `-appStoreID` stand in for tests.
- `FeedbackTests` (UI): no ask at 7 pictures, ask at 8, none on Replay; Settings rows hidden without values,
  shown with them. QUALITY 6 and GAME.md updated to Dan's decision (8 pictures, not "after a world").
- Tests read the app's own ask count (`RatingAskMarker`, debug + `-ratingTest` only): XCUITest can't reliably see
  iOS's prompt, which is drawn in another process and on CI sometimes 10+ s late.
- CI: each simulator capped at 25 min (`perl alarm`), the test step at 78, so one hung simulator no longer loses
  every screenshot (the Pro Max hung twice: "Timed out while loading Accessibility"). `fetchshots.sh` now decodes
  a log GitHub cut off before the END marker.
- Runs: 47286997442 (SE, iPhone 16: all unit + LevelScreen + Feedback green), 47313924368 (Pro Max green),
  47330253791 (SE, iPad green; 16 and Pro Max simulators not found, CI hiccup). Reviewed: Apple's "Enjoying
  Sandfall?" prompt over the win card (SE), Settings with the Feedback section (Pro Max, iPad sheet), and the
  copy-the-address fallback (SE, no Mail on the simulator).
Decisions:
- With no address or App Store ID set, Settings shows no Feedback section at all (nothing broken-looking ships).
Open / next:
- Fill in the support email (Dan) and the App Store ID (exists once the App Store Connect record is made, N18), in
  `native/Sandfall/Platform/Support.swift`.
- CI simulators flake ("Unable to find a device", launch timeouts). If it keeps up, N17 could add a retry per device.
- Next: N17 polish pass 1.

## 2026-12-04  N17  Polish pass 1  (Done on Claude's side; device checks with Dan)
Done:
- `docs/AUDIT-N17.md`: every QUALITY.md item with Pass / Fix / Dan / Later and its evidence. Fix list there.
- Game freezes whenever the app isn't in front (Control Center, a call, the switcher); before, only the sound
  stopped and the sand kept falling. The open level is kept on the device (`sandfall-local-openLevel`) and comes
  back if iOS ends the app (`AppModel.reopen`). Scene state restoration was tried first and didn't survive the test.
- Edge swipe back on the worlds list, galleries and picker (`Platform/EdgeSwipe.swift`).
- Gallery scrolls by whole rows (the row above yours sits under the header; no half-hidden labels). Tilt badge
  symbol `angle`. The debug win card no longer shows "Move a pot" behind it (App Store shot).
- Release builds leave out `autoplay.json`; the widget has its own privacy manifest.
- Colour patterns repaint at once on a tray that still holds its sand; the poke stick draws a ring under the finger.
- `AllLevelsTests`: all 2,556 levels built, played a quarter second and drawn at phone and iPad sizes (iPhone 16
  only, ~7 min). First run: all pass.
- Launch: was 5.0 s to a responsive title on the CI simulator (`LifecycleTests.testLaunchTime`). The first frame
  now waits only for the last world's fonts (the other ~100 files register on a background thread) and the Metal
  shader compiles just after it.
- CI: one retry on a fresh simulator when a device can't be found, launched or read, or hangs 20 min; screenshot
  env vars exported (never were).
Decisions:
- Pour/tilt wins don't update the widget: a poured picture is whatever the player made; the widget keeps the last
  finished main picture.
- QUALITY 2's silent-switch line now says what Dan chose (sound in Silent mode, Sound switch to turn it off).
- Runs: 47352096788 (iPhone 16: 30 unit tests incl. AllLevelsTests, LevelScreen, Screens, edge swipe green),
  47374283153 (iPhone 16 + iPad 11": reopen after termination, Screens, Accessibility, Bonus green; iPad 11" passed
  on its retry). Reviewed: gallery by whole rows, tilt mark, worlds list and picker in other worlds' typefaces (fonts
  loaded in the background show correctly), reopened level, iPad 11" gallery and level.
- Final run 47390411118: SE all LifecycleTests green (reopen, edge swipe, launch); iPhone 16 AllLevelsTests green, then
  its simulator hung and the retry ran LifecycleTests green.
- Launch on the CI simulator: 5.06 s -> 4.27 s (iPhone 16), 3.90 s (iPad 11"). A baseline only; Dan's phone gives
  the real number.
- QUALITY.md: 9 more boxes ticked with evidence; every open box has its reason in AUDIT-N17.md.
Open / next:
- On Dan's phone: smoothness (N7), touch/sound feel (N8), launch under a second, sand stops under Control Center.
- The SE simulator hung twice this session; runs on it often need the retry. The edge-swipe UI test now tries twice.
- A board mid-play isn't saved: after iOS ends the app, the level reopens from its start. Exact restore needs the
  dice state; later if Dan wants it.
- VoiceOver play for slide/blocks levels; bonus-level keepsakes: after release unless Dan asks.
- Next: N18 (TestFlight). Needs the paid developer account to be active (Team ID) before anything can upload.
Needs from Dan: the Team ID once Apple approves; the two quick checks in WAITING-ON-DAN.md.

## 2026-12-04  Fix  Dan: drop the poke stick
- Dan found the pour levels' poke stick did nothing. It swapped grains with the ones three rows up, so it only
  showed where two colours met. He chose to drop it: the tool bar is the colour jars and Done; the tip no longer
  mentions it; the ring added in N17 is gone. `PourBoard.poke` stays for the golden replays and debug autoplay.

## 2026-12-04  Fix  Dan: why did the app icon change?  (Reverted)
- N16 redrew the icon as an Icon Composer glass icon from the note "jar of sunset sand on a purple background".
  That note was out of date: on Dec 1 Dan first chose C3 (purple background), then in a second round picked J4
  (the jar fills the icon, the icon's corners are the jar's outline, glare centred on the glass), which the web
  version and the wrapper use. N16 undid his final pick without asking.
- Fixed: the native app uses J4 again, the exact approved files (light, dark, tinted) copied from
  ios-wrapper/Sandfall/Assets.xcassets. `AppIcon.icon` and `tools/icon/` removed; `AppIconTests` updated.
- Rule for later sessions: never redraw Dan's approved art (icon, pictures, worlds) from a description. Use the
  approved files; a new look is a question for Dan first.

## 2026-12-04  Dan's phone check  N7 + N8 done
- Dan: "played well more than 10 levels and it's feeling really smooth." N7 (motion at 120 fps) and N8 (touch,
  haptics, tilt, sound) marked Done.
- Dan sent Team ID 3P957J84L7 as his paid team. project.yml already has that ID as his free Personal Team (Dec 3).
  Paid individual memberships usually get a new ID, so asked him to confirm it in Membership details before
  N18 turns Game Center + iCloud on in every build.
- Icon revert (J4) run 47428304651 green.

## 2026-12-04  N18  TestFlight beta  (Done 2026-12-07)
Done:
- Dan's paid team is active (Membership details, 2026-12-04: Individual, Team ID 3P957J84L7, the same ID as his old
  Personal Team, renews Dec 2027).
- project.yml: Game Center, iCloud key-value store and the App Group entitlements in every build (app and widget),
  not just Release. Version 1.0 (1): the first App Store version, since the wrapper never shipped (was 2.0).
- native/README.md: run steps for the paid team; "TestFlight": the iCloud + Game Center check, the App Store Connect
  app page (name, bundle ID, SKU), Archive and Upload, internal testing, What to Test text. Stale Icon Composer
  section replaced (J4 icon).
Next: Dan does the README steps; then N18 is Done when the build is on TestFlight and he's installed it.
Open: Game Center leaderboard/achievements in App Store Connect (optional until release); support email (before
external testers or release).

## 2026-12-05  Rename: Jar Nouveau
- Dan picked Jar Nouveau (favourites were Jar Nouveau, Siftworks, Sandvas; Siftworks now clashes with a jar puzzle
  called "Sift"). Visible name changed: title wordmark ("Jar" / "Nouveau"), CFBundleDisplayName (app + widget),
  Settings (Rate Jar Nouveau, privacy line), worlds kicker, share subtitle, keepsake file name, feedback mail,
  Photos permission text. Code, targets, repo and bundle ID stay "Sandfall".
- `HomeScreenTests`: finds the icon on the Home Screen and screenshots it, to check whether iOS cuts the name.
- Still to do: App Store screenshots (title shows the name) rerun before upload; wrapper/web keep "Sandfall".

## 2026-12-07  N18  Dan's phone: iCloud works; Game Center fixed
- Dan: deleted and reinstalled from Xcode, progress came back (iCloud check passed). No Game Center banner.
- Cause: `GameCenter.available` was false in every DEBUG build (left over from the free-team days); N18 turned the
  entitlement on for Debug but missed this. Now: on for every device build, off only in the simulator.
- If the banner still doesn't come after a pull and Run, Game Center may not recognise the app until its App Store
  Connect page exists (TestFlight step 2); check again after that.
- Dan, after the pull: Game Center works. iCloud + Game Center check done.
- 2026-12-07: Dan made the App Store Connect page (name Jar Nouveau accepted, so it's reserved) and uploaded build
  1.0 (1) from Xcode's Organizer; processing. Next: internal group "Family", install from TestFlight. (He also
  started an Xcode Cloud "Default" build-only workflow by accident; harmless, uses the free 25 h/month.)
- 2026-12-07: Dan installed 1.0 (1) from TestFlight. N18 Done. Next: N19 (beta fixes + polish pass 2): his notes
  from playing the TestFlight build, then testers. Internal testers must be users on his App Store Connect account;
  family/friends without that need an external group, which needs Beta App Review and the support email.
- 2026-12-07: Dan: the sand stops when he pulls down Control Center (N17 pause check passed on device).

## 2026-12-07  N20 prep  App Store listing drafted
- Claude Doc "Jar Nouveau: App Store listing" (https://claude.ai/artifact/HMSSNUR3wv8Hd5vjMU6QRX): checklist of every
  App Store Connect field; subtitle options (recommended "A calm sand-art puzzle"); promo text; description;
  keywords (98 chars); category Puzzle/Casual; 4+; Data Not Collected; new privacy and support page text; site
  address options (rename Netlify site to jarnouveau.netlify.app, or a domain); screenshot captions plan (no
  Midjourney for screenshots); preview video plan; App Review notes; Game Center IDs; price options; support email
  options (recommended an iCloud Mail alias); EU trader-status heads-up.
- Open for Claude (N19/N20): add Erase Progress to Settings (privacy page promises it); build the support/privacy/
  home pages folder; remake screenshots with the new name (captions if Dan says yes); draft the preview video.
- Waiting on Dan: support email, price, captions yes/no, Netlify rename or domain.

## 2026-12-10  N19  Beta fixes: pour levels removed; analytics decision  (In progress)
Done:
- Analytics: Dan chose Apple's own App Store Connect analytics only (opt-in usage data Apple collects itself). No
  SDK, nothing in the app, privacy label stays "Data Not Collected".
- Pour bonus levels removed (Dan: "the pour levels just aren't fun"). Like dig/sort on Nov 30: `levelMode` in
  `lab/sandfall.html` turns the 189 pour spots into ordinary levels (81 belt, 108 slide), same pictures, same
  numbers, so the total stays 2,556 and everyone's finished pictures stay finished. Re-exported; only those 189
  levels changed. Now: belt 852, slide 915, blocks 600, tilt 189.
- Native: `PourBoard`, the pour screen (colour jars, spout, guide), its tests and fixtures are gone; `BonusMotion`
  runs only `TiltBoard` (`board`). Gallery shows only the TILT tag. Golden fixtures recorded for the 189 new levels
  (`golden.yml` has an `only` input now; `tools/export/keepgolden.js` keeps the rest when merging).
- The web lab still contains `pourMode` code (unreachable now); the web version isn't the product any more.
Open / next:
- Dan's TestFlight feedback: the built-in browser hit Apple's account-unlock page (Apple ID locked after tries).
  Asked Dan to send the screenshots from Xcode Organizer → Feedback or Safari instead.
- A new TestFlight build (1.0 (2)) once the feedback fixes are in.

## 2026-12-14  Art direction: museum art (planning, no session id yet)
- Dan, after a lot of play: gameplay is in good shape, but the pictures look like poor AI art. Options weighed:
  Retro Diffusion, Recraft, Midjourney, public-domain museum art. Test: 7 Art Institute of Chicago (CC0) works run
  through an automatic converter (crop, mean-shift, Lab k-means, distinct-colour pick at CIEDE2000 >= 16, mode
  filter). Bold flat works (Hokusai's Great Wave and Red Fuji, Van Gogh's Bedroom) read well; soft or finely drawn
  ones (Monet, Mucha's Zodiaque, Hokusai's Cranes) don't. Script: `art/museum/` (to be added with the pilot).
- Dan chose museum art, every world an art period or movement, none a single artist. Bauhaus: menus only.
- Proposed world list (36): keep Pointillism, WPA posters, Ukiyo-e landscapes, American folk art, Art Nouveau,
  Expressionist woodcut, Illuminated manuscripts, Art Deco, Arts and Crafts, Belle Epoque posters, Victorian
  chromolithographs, Egyptian tomb painting, Rinpa, Constructivism; new: Roman & Byzantine mosaics, Islamic tile &
  ceramic art, Post-Impressionism, Japanese stencil & textile design, Golden Age picture books, Greek vase painting,
  Medieval tapestry, Needlework samplers, Persian miniatures, Plakatstil, Vienna Secession, Blue-and-white ceramics,
  Indian court painting, Ukiyo-e birds & flowers, Japonisme, Gothic stained glass, Ancient Andean textiles, Natural
  history illustration, Pennsylvania German fraktur, Chinese New Year prints, Medieval bestiaries. World 1 (was
  Bauhaus) needs a new movement. "Check" rows (supply unsure): Expressionist woodcut, Art Deco, Constructivism,
  Chinese New Year prints.
- Fallback: `art/archive/2026-12-14-before-museum/` (hi_all.json.gz + 36 contact sheets; full restore = commit 47710ec).
- Sources need these hosts allowed by Dan (Settings > Capabilities): done api.artic.edu, www.artic.edu; asked for the
  Met, Cleveland, Library of Congress, Getty.

## 2026-12-14  M1  Museum art: tools + first worlds  (In progress)
- Dan picked option 2 (Pointillism opens the game; Japanese surimono added as a new movement) and allowed the Met,
  Cleveland, Library of Congress and Getty hosts.
- Built `art/museum/` (README there). The Met retired its v1 search on 2026-10-01; `sources.py` uses v1.1.
- Pointillism supply test: 107 free-to-use works across AIC, Met, Cleveland, but only ~20 are colour works (the
  rest are etchings and drawings, 1-3 colours). Detail crops of those 20 (`details.py`) mostly become abstract
  blotches; maybe 30-40 readable. Not enough for 71 good pictures. Asked Dan (see closing message).
- Ukiyo-e landscapes: 690 works, 461 pass the colour rules after conversion; first 71 picked by eye
  (`art/museum/picks/ukiyoe-landscape.json` + sheet). About a quarter are muddy and the same print can come from two
  museums (two Red Fujis): next, swap the weak ones and dedupe by image hash.
- Open: the credits (artist, title, museum) need a place in the game (win card or a credits screen), M8.
- Open: Dan's plan doc has no M rows yet; add them at the end of M1.
- Dan (Dec 14): drop the fixed 71 levels per world; a world can be 12+ good pictures; add worlds to keep the total
  roughly the same. New session M1b (variable world sizes in web + native, progress, gallery, Game Center).
- Supply survey (`art/museum/survey.py`, results in `survey-out.json`): free-to-use works at AIC + Cleveland per
  movement and the share that are colourful pictures (est = upper bound; ~45% of est end up good, from the
  Pointillism and Ukiyo-e checks). Library of Congress: WPA 944 posters, Hohlwein ~50, Bernhard ~34, Soviet ~40.
  Too thin to keep: Art Deco, Fauvism, Cubism, De Stijl, Shin-hanga, Aesthetic Movement, Hudson River (muddy).
  New candidates that are deep: Pre-Columbian painted pottery, Coptic textiles, Ottoman textiles.
- Proposed 39 worlds, ~2,505 levels (sizes are estimates until each world is built): sent to Dan.
- Dan (Dec 14): cap every world at 70 pictures (so it doesn't get samey); where a movement has over ~100 good
  works, split it into two slightly more specific worlds. Result: 46 worlds, ~2,295 levels (list sent to Dan);
  offered 2-3 more (ukiyo-e kabuki actors, warrior prints) to get back near 2,500. Progress question still open.
- Dan (Dec 14): no extra worlds (keep it from getting too Japan-heavy): 46 worlds, ~2,300 levels. TestFlight
  progress: start everyone over (new save format, old saves ignored).
- M1b, web: done. `lab/sandfall.html` has SIZES/START (world `size`, default 71); worldOf/indexIn by lookup; a
  smaller world uses the first SIZES[w] spots of the same road; lastOf = last main-road spot. With every size 71
  the export is byte-identical (finish.sh `bad []`); a trial with sizes 35/12/70 also builds and solves.
- M1b, native: NEXT. Plan: `Game.configure(sizes:)` from engine.json (export writes `sizes` instead of
  `perWorld`); Game.worldCount/levelCount/size(of:)/start(of:)/place(level) by lookup; GameProgress routes cut to
  size like the web, isWorldDone = last main-road spot; save format v4, old saves ignored (Dan: start over);
  GameCenter `.all` targets from Game.levelCount / worldCount; gallery/worlds/widget use size(of:). Then CI.
- Dan (Dec 14): add an artwork reveal before each level (real art -> dissolve into sand -> play). Planned in M8;
  the art pipeline must keep each pick's crop image.
- M1b native: done in code (commit 7e0c1ca + fix). `Game.sizes` from engine.json (`sizes`, also found from the
  repo by the Linux tests), `Game.size/start/levels(inWorld:)/place`, routes cut to size
  (`GameProgress.route/last(ofWorld:)`), Game Center `.all` from the totals, gallery/worlds/widget per-world sizes,
  `GameProgress.contentVersion` + `forCurrentContent` (a save from another level set keeps settings, drops
  progress; bump to 2 when the museum worlds ship). New kit tests for 35/12/70 worlds. Engine CI green.
  App CI: twice "not acquired by hosted runner" (GitHub macOS capacity); NEXT: re-run app.yml
  (`only=SandfallTests SandfallUITests/ScreensTests SandfallUITests/ThemeSheetTests`).
- Converter: `sandify_hi` (colours and shapes chosen at 3x, then each cell's most common colour, like redraw.py)
  keeps outlines, boats, trees much crisper; now the default in `split.py`.
- Ukiyo-e split: `picks/ukiyoe-views.json` (209 candidates, top 70) and `picks/ukiyoe-roads.json` (97 candidates;
  only ~40 are clearly readable, so the roads world will likely be ~40). Known dup to drop: Red Fuji appears under
  two titles (views #1 and #3).
- Dan (Dec 14): drop the web/Netlify version (the lab stays as the level workshop, nothing deployed). Launch from
  the Home Screen and gallery-to-level both feel good (N17/N11 checks done). Keep going on worlds in batches.
  Open: the App Store still needs support + privacy page URLs; the Netlify plan is gone, so they need a new home.

## 2026-12-14  M2  Museum art batch 1: Pointillism + Japanese worlds  (In progress)
- Dan: drop the web version; launch + gallery checks done; keep going in batches.
- App CI: three runs cancelled, "not acquired by hosted runner" (GitHub macOS arm64 capacity). Engine CI green.
  NEXT: re-run app.yml for M1b.
- Picks (sandify_hi, `art/museum/picks/*.json` + sheets): Pointillism 40 (detail crops of ~20 works),
  Ukiyo-e famous views 69, Ukiyo-e roads 40, Ukiyo-e birds, flowers and fish 49 (one world: ~87 candidates, so
  no split), Japanese surimono 27 (270 candidates but most are too intricate to read), Japonisme 30.
- Dropped for lack of good free works: Rinpa (18 candidates, mostly scrolls with mounts), Japanese stencils and
  textiles (~10 real textiles; the searches mostly return paintings). World count now 44.
- Tools: `finalize.py RANKED WORLD keep:/drop:` records a world's final picks + sheet; autopick uses sandify_hi.
- Lesson: keyword searches without an artist filter pull in unrelated works (the textiles pool was mostly
  paintings, though the Post-Impressionist ones in it look good: reuse for that world).
- Dan (Dec 14, evening): not sure about variable-size worlds; keep every world the same size and crop the images
  to fit instead. Back to 36 worlds x 71 pictures (2,556). Worlds short of 71 good works are filled with detail
  crops of their best works (like Pointillism). The any-size code from M1b stays (every size is 71, so nothing
  changes for players); Game Center, saves and the start-over switch are unaffected.
- 36-world list (proposed to Dan): Pointillism; Ukiyo-e landscapes (views + roads merged); Ukiyo-e birds, flowers
  and fish; Japonisme; Egyptian tomb painting; Greek vase painting; Roman and Byzantine mosaics; Coptic textiles;
  Illuminated manuscripts; Gothic stained glass; Medieval tapestry; Islamic tile and ceramics; Ottoman textiles;
  Persian miniatures; Mughal painting; Rajput and Pahari painting; Blue-and-white ceramics; Chinese New Year
  prints; Paracas and Nasca textiles; Wari and Inca textiles; Andean painted pottery; Maya and Mesoamerican pottery;
  Navajo textiles; American folk art; Needlework samplers; Pennsylvania German fraktur; Golden Age picture books;
  Natural history illustration; Victorian chromolithographs; Arts and Crafts; Post-Impressionism; Art Nouveau;
  Belle Epoque posters; Plakatstil; Expressionist woodcut; WPA posters. Left out: surimono, Rinpa, stencils and
  textiles, bestiaries, Vienna Secession, Constructivism (thin or rights unclear).
- Worlds filled to 71: Pointillism (40 + 31 details), Ukiyo-e landscapes (views + roads merged, 71 whole prints),
  Ukiyo-e birds, flowers and fish (49 + 22 details). `fill.py` (detail candidates) + `addfill.py` (append chosen).
- Japonisme: only ~30 good works and ~30 good details, so it can't reach 71 without weak pictures. Replaced by a
  second WPA world (WPA had 944 posters: "WPA travel and parks" + "WPA health, safety and the arts"); Japonisme
  picks kept in `picks/` in case.
- `autopick.py` now scores every work cheaply first and only converts the best 170 (TOP), so big pools take
  minutes, not hours.
- Batch 2 so far (all 71, whole works + details, `autofill.py` picks the best detail per work, best works first):
  Egyptian tomb painting (50 + 21), Greek vase painting (26 whole vases + 45 painted-scene details, which read
  much better than photos of whole vases), Coptic textiles (38 + 33), Illuminated manuscripts (56 + 15; Indian and
  Persian leaves left out, they belong to their own worlds), Gothic stained glass (25 + 46).
- Roman and Byzantine mosaics: only ~12 real mosaics among 37 (the rest are glass vessels and photos). Replaced by
  splitting Natural history illustration into two worlds (botanical; birds and animals). World list: LOG above,
  with that swap and Japonisme -> second WPA.
- NEXT: Medieval tapestry (pooled + converting), then batch 3 (Islamic tile, Ottoman textiles, Persian, Mughal,
  Rajput and Pahari, blue-and-white, Chinese New Year prints, Andean textiles x2, Andean and Maya pottery, Navajo).
  App CI run 49426753357 still in progress (M1b + GameCenter import fix).
- M1b app CI (run 49426753357): builds; all app unit tests and ScreensTests pass. ThemeSheetTests (36 sheets)
  didn't finish inside the 20-minute cap that run; it only screenshots, re-run it on its own later.
- Medieval tapestry: whole tapestries are too detailed (muddy at 192); 16 kept + filling with close-ups, then judge.
  Batch 3 queued (pools + conversion run unattended, /tmp/b3.log).

## 2026-12-14 (late)  M3/M4  Museum art batches 2-3  (In progress)
- Worlds at 71 (picks/*.json + sheets): Pointillism, Ukiyo-e landscapes, Ukiyo-e birds/flowers/fish, Egyptian
  tomb painting, Greek vase painting, Coptic textiles, Illuminated manuscripts, Gothic stained glass, Medieval
  tapestry (weakest: tapestries are busy; mostly close-ups), Islamic tile and ceramics, Ottoman textiles (pool also
  had Persian/Caucasian carpets; kept the Islamic ones), Persian miniatures, Mughal painting, Rajput and Pahari
  painting (Mughal and Rajput split by title terms), Blue-and-white ceramics (16 whole + 55 painted-pattern
  close-ups). 15 worlds done.
- Filling (background, /tmp/f-an.log): Andean textiles (32 + details), Andean painted pottery (29 + details).
  Converting (/tmp/b3.log): Maya pottery, Navajo textiles.
- Problems / swaps for Dan:
  - Chinese New Year prints: the museums' "New Year" prints are almost all Japanese surimono; real Chinese
    nianhua are nearly absent. Drop.
  - Andean textiles: only ~117 good, so one world, not two.
  - So 2 worlds needed. Candidates: Japanese surimono (270 candidates + close-ups; but a third Japanese world),
    a second Post-Impressionism or Belle Epoque world, or a third WPA world. Ask Dan.
  - Pottery photos (Greek, Andean, Maya) have grey studio backgrounds; close-ups of the painted surface read
    better than whole pots, so those worlds lean on close-ups.
- NEXT: Maya + Navajo sheets; batch 4 (American folk art, samplers, fraktur, picture books, natural history x2,
  Victorian chromolithographs, Arts and Crafts); batch 5 needs a Library of Congress source in sources.py
  (WPA x2, Plakatstil, Belle Epoque, Art Nouveau, Expressionist woodcut) plus Post-Impressionism.
- Andean textiles and Andean painted pottery at 71. 17 worlds done.
- Maya pottery: only ~19 real painted Maya pieces (pool mixed with Islamic, Chinese, Greek); Navajo textiles: ~15
  real blankets (pool full of quilts and lace). Both too thin. Andean pottery world becomes "Pre-Columbian painted
  pottery" (Andean only for now).
- Worlds still to replace: Chinese New Year prints, second Andean textiles, Maya pottery, Navajo = 4. Proposed to
  Dan: American quilts (the Navajo pool showed many strong quilts; AIC + Met hold hundreds), Japanese surimono, and
  two poster/painting worlds with deep supply (e.g. a second Post-Impressionism or Belle Epoque world, or a third
  WPA). Waiting for his pick before building those.
- Dan picked for the open spots: American quilts, a second poster world, a second Post-Impressionism world.
  That's 3 of 4: the 36th spot is still open (ask in the next closing message; suggest a second quilts world or
  third WPA only if he wants).
- M5: American quilts picked (58 whole quilts + close-ups to 71; excellent). Library of Congress added to
  sources.py (`loc(q, collection=...)`; WPA collection = US government work). Batch 4 + 5 run unattended
  (/tmp/b4.log, /tmp/b5.log): samplers, fraktur, picture books, botanical, natural history animals, Victorian,
  Arts and Crafts; then WPA, Belle Epoque, Post-Impressionism, Art Nouveau, Plakatstil, Expressionist woodcut.
- American folk art: the pool is mostly ordinary American and French paintings (keyword searches), so it needs a
  tighter source (Met American Wing objects: weathervanes, decoys, fireboards, theorem paintings) or a swap.
- World count if all land: 17 done + quilts + 7 (batch 4) + 9 (batch 5: WPA x2, Belle Epoque x2, Post-Imp x2,
  Art Nouveau, Plakatstil, Expressionist) = 34, + folk art = 35, + Dan's open 36th spot.
- Batch 4 results: samplers pool 403 but only 8 pass whole (large plain linen grounds fail the 65% rule), so the
  world will be close-ups of the embroidered motifs (fill.py on the 36 best samplers, running). Fraktur only 35
  works: fold into American folk art (fraktur is American folk art). Golden Age picture books: 8 works (the
  museums hold the books, not digitized pages): drop.
- Open spots now: Dan's 36th + picture books + (fraktur merged) = 3. Ask Dan; candidates to survey: Japanese
  surimono (270), third WPA, Belle Epoque/Post-Imp already doubled.
  (picks/samplers.json currently holds the 36 base samplers used as fill sources: empty it before addfill, then add ~71 details.)
- Natural history (both worlds): the museum searches return painted plates and dishes, not the printed plates;
  Audubon at the Met isn't free to use. Needs the Biodiversity Heritage Library (www.biodiversitylibrary.org,
  public-domain book plates) allowed by Dan, or swaps. Asked.
- Status: 18 worlds at 71 (+ quilts). Batch 5 (posters, Post-Impressionism) runs after batch 4.

## 2026-12-15  M5/M6  Museum art batches 4-6  (In progress)
Done:
- At 71 (picks/*.json + sheets): samplers (all close-ups), natural history (botanical + bird plates already in the
  museum pools, no Biodiversity Heritage Library needed; mola textiles removed), American folk art + fraktur
  (weakish: plain boxes), Arts and Crafts (Morris patterns), Belle Epoque posters, Post-Impressionism (Gauguin,
  van Gogh, Cezanne; Volpini zincographs on yellow paper dropped), second poster world "posters2" (Art Nouveau +
  Plakatstil + leftover Belle Epoque; Art Nouveau alone had 14, Plakatstil 3), Expressionism (Kandinsky, Munch,
  Brücke; grim titles dropped), WPA arts & theatre, WPA everyday life (war/disease posters dropped).
- Nabis pool built as the second Post-Impressionism world (31 picks, filling with close-ups).
- Victorian chromolithographs: 5 pass. Dropped.
- 29 worlds when Nabis lands. Candidates for the last 7 (pooling/converting, /tmp/b9.log): Impressionism,
  Art Deco, Chinese bird-and-flower painting, Hudson River School, Dutch Golden Age still life, Fauvism.
  Japonisme (30) and surimono (27) picks kept as spares (Japan-heavy).
Decisions:
- LoC hi-res fetch fails for WPA close-ups; WPA worlds topped up with the next-ranked whole posters instead.
- Calm rule applied to picks: dropped titles about death, disease, war, raids, drugs.
Open / next:
- Finish the last 7 worlds, then show Dan the 36-world line-up with one contact sheet each.
- Folk art and tapestry are the weakest worlds; revisit if a better source turns up.
- Then M7 (world looks) and M8 (integration + artwork reveal).
- Later Dec 15: Nabis, Impressionism (bathers/nudes left out), Hudson River School (32 + close-ups; browner, mid
  quality) at 71. 31 worlds at 71 (overview: art/museum/overview.jpg).
- Dropped: Art Deco (6 public-domain works), Fauvism (6), Dutch still life (45, dark), Chinese painting (the pool
  is mostly other cultures; ink on silk converts poorly; a Chinese court textiles world needs its own search).
- 5 spots open. Spares on hand: Ukiyo-e views (69), Ukiyo-e roads (40), Japonisme (30), surimono (27).
  Options with depth: a second Impressionism world (190 candidates), Chinese court textiles (robes, rank badges),
  a third Ukiyo-e world. Asked Dan.
- Dan's picks for the last spots (Dec 15): second Impressionism, Chinese court textiles. Claude filled the other
  three: quilts II (quilts + Navajo blankets), carpets (Persia, Caucasus, Turkmen), Indian chintz and textiles.
- ALL 36 WORLDS AT 71 = 2,556 pictures (art/museum/picks/*.json + .png; overview.jpg, overview-new5.jpg).
  M1-M6 done. Weakest: folk art, tapestry, Hudson River School (browner). Spares: Ukiyo-e views/roads, Japonisme,
  surimono.
- NEXT: M7 world looks (names, order with Pointillism first, posters/fonts per movement; needs Dan's approval with
  pictures), then M8: pack picks into art/hi_all.json.gz, finish.sh, quality bots + level re-rolls, export,
  golden fixtures, contentVersion 2, artwork reveal + credits, CI, TestFlight build.

## 2026-12-15  M7  World looks for the museum worlds  (In progress)
Done:
- Pilot (art/looks/pilot-3-worlds.png): drawn poster vs real artwork for Greek vases, Persian, quilts. Dan chose
  drawn posters (A), keep the 14 approved posters, fun names + art style, and the pilot's colours and fonts.
- lab/museum_themes.js (also pasted into lab/sandfall.html before /MOVEMENTS): 22 new looks (palette from the
  world's art, bundled fonts only, drawn poster, map motifs, emblem) and MUSEUM, the 36-world list: order
  (Pointillism first), fun name, look, movement, years. impression2 and wpa2 are copies of approved looks.
- Sheet of all 36 posters: art/looks/posters-36-v1.png. finish.sh bad []. themes.js + styles.js exported
  (needs `pip install brotli`; re-encoded font TTFs were reverted, unchanged otherwise).
Decisions:
- Bauhaus is no longer any world's look; menus still take the last world's look (open: Dan asked for Bauhaus menus).
- Second worlds (Impressionism II, WPA everyday life) show the same poster as their first world.
Open / next:
- CI run 49622949869: build + unit tests + ScreensTests pass on iPhone 16 and SE. Title, Your worlds, Pick a world
  and gallery show the new names and looks (e.g. Cross-Stitch, Flying Carpets cards); no clipping at SE.
- Waiting on Dan: look over posters-36-v1.png and the names; Bauhaus for menus (title/worlds) or keep
  last-world looks.
- Pictures in the app are still the old ones until M8.
- Dan (Dec 15): every world its own poster: Impressionism II (road between poplars) and WPA everyday life (town,
  water tower) got new drawn posters in their look's palette (art/looks/posters-36-v2.png).
- Build 1.0 (2) ready for Dan to archive (CURRENT_PROJECT_VERSION 2; xcodeproj regenerated by CI 90a6a27). It has
  the new names and looks but still the old level pictures (museum pictures come in M8).

## 2026-12-15  M8  Museum pictures in the game  (In progress)
Done:
- art/museum/build_art.py: all 2,556 picks -> 192x192 sand pictures (art/hi_all.json.gz, keys world-index in
  MUSEUM order) + 384 px artwork crops + credits; tiny colours (<1.5%) folded into their nearest colour; 13-25
  re-converted (had 2 colours). names.py/put_names.py: level names from artwork titles (MUSEUM_NAMES in the lab).
- packart + finish.sh: bad [] (every level builds and is solvable). levels.js exported. Golden (run
  49652745240, 2367 fixtures), undo (183), tilt (bonus.json), drags (1656), layout and autoplay fixtures redone.
- Native: GameProgress.contentVersion = 2 (progress starts over, settings kept). ArtworkReveal (Board/): the real
  artwork with its credit over the picture for 1.6 s, then blurs away into the sand; tap to skip; not after a
  restart once you've moved; off with -noreveal/-notips. Resources/Reveal: 2,556 WebP (q72, 57 MB) + credits.json.
- Tests updated for the new set (save tests, counts).
- Reveal is drawn in the board's chrome canvas (a SwiftUI view over the Metal sand view is never shown), with a
  clear tap catcher on top; rests 2.4 s, blends 1.1 s. "Missing" in earlier CI shots was XCUITest waiting for idle
  after the tap (the whole reveal had already played): ScreensTests now pass -revealHold 30 and tap to skip.
  Verified run 49695269682: Seurat + credit, then sand after the tap.
- Build 1.0 (3) ready (xcodeproj regenerated, 2b23e9f). CI: unit tests, Screens, LevelScreen, Accessibility pass on
  iPhone 16 and SE. LifecycleTests fails only after other tests (a level left open from an earlier test); alone it
  passes except testLaunchTime's metric flake.
Open:
- Quality bots (fun/looks scoring and re-rolls) not yet run on the museum levels.
- Menus: Bauhaus or last world's look (Dan hasn't said; kept last world's).

## 2026-12-16  M8  Quality bots on the museum levels  (Fun pass done)
Done:
- Start-pot audit (quality/startpot.js): 0 levels without a usable pot at the start.
- Full bot run, CI quality 49933323910 (all 2,367 main levels). Median fun unchanged from the old art (belt 57,
  slide 58 vs 60, blocks 58 vs 59; tilt 79 vs 71). Under 35: belt 5, slide 0, blocks 18. 15 "hard fails", all
  blocks: the full run's time cap; with more time (reroll run) 9 of them win as they are.
- Re-rolls, CI reroll 49943500910 (23 levels x salts 0-5): 13 kept (belt 760, 794, 1277, 1304, 1442; blocks 917,
  1420, 1429, 1593, 1800, 2159, 2217, 2530). pickroll.py now always takes a winnable salt when search can't win
  today's puzzle (2159, 1800, 1429). fetchroll.sh pages past 100 jobs.
- Level names (art/museum/names.py): a repeated title gets the maker, else a 4-digit AD year, then I, II, III...
  (Samplers were "Sampler X" x32). Name repeats in the game 120 -> 60; the rest are the same title in two worlds.
- Old claude-flags (about the old pictures) retired; kept in quality/out/claude-flags-before-museum.csv (not committed).
- finish.sh bad []; levels.js exported, verify.py bad []; golden for the 13 (CI 49945640358, all win on replay).
Open:
- 8 artworks appear in two worlds (mostly carpets in Carpets + Ottoman textiles; Swan House carpet in Arts and
  Crafts; Two Birds on Hibiscus in Natural history + Ukiyo-e nature); ~30 title pairs across worlds (Lautrec
  posters in two poster worlds). Ask Dan whether to swap the second copies.
- Looks pass on the museum pictures (richness / eye review) not done; Dan already approved the picks by sheets.
  Seen in CI shots: 1245 Yodogawa keeps the print's paper margin and frame line; look for more like it.
- Golden merge mistake caught by engine CI (merge without keepgolden.js drops every other fixture); fixed, and
  DATA.md now says so. Undo fixture for 1277 re-recorded.
- CI: engine 49956854428 green. App 49949074171: 190 tests pass; only LifecycleTests.testLevelComesBackAfterTermination
  fails (known: a level left open by earlier tests). Screens and new names checked on SE and iPhone 16.
- Build number stays 1.0 (3): Dan hasn't uploaded it yet, so his archive picks up these levels.
Next: looks pass on the museum pictures (margins, frame lines, eye review of sheets), then N19.

## 2026-12-17  M8  Dan's two decisions: Bauhaus menus, no duplicate art; looks pass (margins)  (Done)
Dan (2026-12-16 evening): "No duplicate art, find new or just kill the level. Start with Bauhaus but then on continue
use the current level the user is on."
Done:
- Menus: Title, Your worlds and Pick a world use the approved Bauhaus look until the first picture is finished, then
  the look of the current level's world. Files restored unchanged from history: theme 326db1b (old world 0),
  styles 3553ef0, posters world-01-* at 326db1b -> Themes/menu-bauhaus.json + posters/menu-bauhaus-*.
  AppModel.menuTheme; GameData.menu (world index 36 = GameData.menuWorld, never level data). App CI 49986059389:
  builds, 190 pass, only the known LifecycleTests failure; fresh title (Bauhaus) and played title (Pointillism)
  checked on SE.
- Duplicates (art/museum/dupes.py): same object in two worlds (25), another museum's print by title (1), the same
  view twice in a world (crop IoU > 0.5: 46), and the same image as two museum objects found by ORB feature
  matching of the artwork crops (sameimage.py game, same-artist pairs: 19 more: Lautrec prints across Belle
  Epoque/Posters II, stained-glass panels, tapestry records, Hokusai prints). 91 in all. Detail crops of one work
  inside its world stay (Dan's Dec 14 fill rule).
- Replacements: fresh pools (pool.py, unused.py drops works already in the game, autopick.py), candidate sheets
  (candsheet.py, IN GAME marked by sameimage.py cand), picked by eye (choices.json; many pools drifted off-topic:
  plates in natural history, figures in bird prints), applied (apply.py), only those 91 rebuilt (rebuild_slots.py:
  hi_all.json.gz, Reveal webp q72, credits.json). After: dupes.py 0, sameimage.py game 0 pairs. No level removed.
- names.py + put_names.py, packart.py (from an unzipped copy of hi_all.json.gz), finish.sh bad [].
- Reroll CI on the 91 new levels x salts 0-4 (runs 50000759493, 50000776929): 16 re-rolled (pickroll --write).
- Looks pass, margins (art/museum/margins.py + trim.py): sand pictures with a flat strip on a side (paper margin,
  scanner bar, empty museum backdrop) re-cut in the source image inside the strips, centred. Applied where a strip is
  >= 10 of 192 px: 691 pictures (build/trimmed.json) + 52 Library of Congress posters (trimmed-loc.json; LoC image
  URL built from the id). Pictures with a 12+ px strip: 629 -> 50. Each pick that moved has "trimmed": true.
  Before/after sheets reviewed: fuller pictures, a few zoom closer into objects.
- Full quality CI run 50005004301 (all levels, after the 691) and reroll 50005515408 (the 52 LoC levels, salts 0-3).
- LoC reroll: 12 re-rolled. Full run scored (fun medians belt 57, slide 57, blocks 58, tilt 74: unchanged);
  19 to look at (12 hard fails, mostly the full run's time cap); reroll 50017495340: 7 re-rolled (2539 was
  unwinnable). finish.sh bad [].
- Export: levels.js + verify.py bad []; full golden CI 50021519467 merged (2,367); undo.js re-recorded.
- Engine CI 50028756006 failed on fixtures that also depend on the pictures (board layout shades, tilt bonus
  replays); re-recorded board.js, bonus.js, drags.js (DATA.md now lists every picture-dependent fixture). Engine CI
  50034444920: green.
- App CI: 50028753546 hit the 78-min test limit (cancelled, no logs); limits raised to 130/110 min. Two retries were
  never picked up (GitHub: macOS arm64 capacity). Retry 50054269372 ran: build fine; failures only the known
  LifecycleTests one and a simulator "Failed to launch" in testColourPatterns on one device (passed on another).
  Board shots checked (1245 Yodogawa now fills the frame). Earlier retry 50054269372 queued; the app code is unchanged since the
  green Bauhaus run 49986059389, only data.
Open: eye review of the rest of the pictures' looks (sheets per world); 29 titles still repeat across worlds (different
artworks, same title, e.g. "Carpet").
Next: Dan uploads build 1.0 (3) (it now carries all of this). Then N19 (beta fixes and polish 2), with an eye review
of each world's pictures (sheets) as its first step.

## 2026-12-17  N19  Beta fixes + polish pass 2  (In progress)
Done:
- Eye review of all 36 worlds' pictures (art/museum/worldsheet.py -> build/sheet-WW.png). Most read well. Real
  defects: thin frame lines left at an edge in 1-57, 2-12, 3-10, 10-66 (the automatic line finder flags 445, almost
  all pattern borders that belong to the art). Left for the next picture batch (each change costs a full
  bots + fixtures cycle). Some detail crops are abstract; Dan approved those sheets, so not re-picked unasked.
- Erase Progress (Settings, destructive, with a confirmation): GameProgress.erased + `sandfall-erasedAt`; merge drops
  the progress of any copy saved at or before the erase (settings stay), so another device's old copy can't bring it
  back. SaveStore.erase, AppModel.eraseProgress (back to the title). Tests: ProgressTests (kit), SaveStoreTests (app).
- QUALITY.md: the listing line now says public-domain museum art, credited in the game.
- Engine CI 50106292318 and app CI 50106285406 started (app run includes ThemeSheetTests: 36 worlds x title,
  gallery, win on iPhone 16).
- App CI: macos-26 machines unavailable all day (GitHub capacity); app.yml has a `runner` input now, macos-15 has
  Xcode 26.3 and works. It caught a colour-mix expression (GameData.swift RGBA.mixed) that times out type-checking
  there; split. Run 50121970972 (macos-15, four devices): 279 tests pass (Erase Progress tests on every device),
  only the known LifecycleTests failure; the step hit its 110-min limit on the last device (macos-15 is slower).
- 36-world sheet: run 50147986164 (ThemeSheetTests alone, iPhone 16): 108 shots (title, gallery, win per world)
  reviewed: all clean. QUALITY ticked.
Next: Dan's TestFlight notes on build 1.0 (3). Then support/privacy pages (need his support email and where the pages
live), App Store screenshots with the new name and museum pictures, the 4 frame lines with the next picture batch.

## 2026-12-18  N19  Ease score (Dan's note)  (Measuring only; nothing in the game changed)
Dan (2026-12-18): levels with big contiguous colour areas and clearly different colours (bright blue, red, white, black,
not muted greys and blues) are easier and more fun. Proposal agreed: measure first, then order easier worlds and
levels earlier.
- art/museum/ease.py -> build/ease.csv (per level), build/ease-worlds.csv (median, quartiles per world).
  contiguity = share in same-colour patches >= 1% of the picture; separation = area-weighted CIEDE2000 distance to
  the nearest other colour (cap 40); distinct = colours left after merging dE < 12, >= 3% each.
  ease = mean(rank(contiguity), 0.6 rank(separation) + 0.4 rank(distinct)), 0-100.
- Check: higher ease = fewer moves (Spearman -0.43 slide, -0.37 blocks), better picture readability (0.41) and looks
  (0.61); unrelated to the bots' fun score (bots don't see colour). Easiest/hardest sheets match Dan's description.
- Worlds: easiest WPA life (65), Rajput (65), Belle Epoque (62); hardest Arts and Crafts (28), Carpets (32), Ottoman
  textiles (34). Pointillism, the opener, is 27th of 36 (45).
Waiting on Dan: ramp vs strict sort inside worlds; whether Pointillism stays first; whether he uploaded 1.0 (3).

## 2026-12-19  N19  One level per artwork, top-ups, ease order  (Done; originals wait on Dan)
Dan (2026-12-18): "World one sucks, the same painting every other level"; top up thin worlds with museum art and
new-made pictures in the world's style ("both"); Post-Impressionism opens; easier first.
Done:
- art/museum/cut.py: one pick per artwork (widest crop), "Study/Sketch for X" dropped when X is in the world.
  2,556 -> 1,506. Every pick carries "from" (its old level key) so its picture, artwork and credit move with it.
- New-made samples: art/originals/iznik.py, six Islamic tile designs (cairo), sent to Dan for sign-off
  (art/originals/out/samples.jpg). Five of six score above the world's median ease.
- Museum top-ups (topup.py, topups.json; sheets candsheet.py SORT=ease, IN GAME by sameimage.py cand): 24 so far
  (Pointillism 7, Nabis 6, Folk art 6, Posters II 3, Expressionism 1, Arts and Crafts 1). Most pools are monochrome
  etchings (Pissarro, Munch, Lautrec proofs): skipped, they are the muddy kind Dan finds hard.
- ease.py: + chroma (area-weighted Lab C*): colour = 0.45 separation + 0.3 chroma + 0.25 distinct.
- assemble.py: keeps/builds each pick, orders each world as a ramp (3 easiest first, then by ease with mixing),
  writes hi_all, Reveal webp + credits at new keys, picks "from" = new key, build/sizes.json. Dry run: 1,530 levels.
- Top-ups for the other 16 thin worlds, picked by eye (bold colour, unused, no near-same series, no etchings, nothing
  unsuitable): +120 (Greek vases 14, Quilts II 12, Ottoman 10, Stained glass 9, Andean textiles 9, Hudson River 8,
  Islamic tile 8, Coptic 7, Persian 7, ...). Thinnest left: Blue-and-White 21, Tapestry 23 (pools are muted).
- Post-Impressionism moved to world 1 (museum_themes.js and sandfall.html). assemble.py for real: 1,650 levels,
  worlds 21-71. WORLD_SIZES and WORLD_EASE (median picture ease) blocks in sandfall.html (put_sizes.py).
  names.py + put_names.py, packart, salts cleared, finish.sh `bad []` (all36b.js now checks sized worlds).
- Offers lean easy: the three offered worlds come from the easier half of the locked worlds (web easierHalf, Swift
  GameProgress.easierHalf, Game.worldEase from engine.json `ease`). contentVersion 3: progress restarts, settings stay.
- Tests follow world sizes (offer test, app tests, ThemeSheetTests levels); new board samples (21, all modes).
- Bot run 50462261145: 1,528 main-mode levels played, 21 hard fails. Reroll run 50468370865 (32 levels x 8 salts):
  31 salts kept; every hard fail now wins (most busy blocks levels went from 200-360 moves to 30-60).
- Exports: themes/posters/styles (new order; fonts left as they were), levels.js + verify `bad []`.
- Fixtures re-recorded: golden (run 50471322437; now one file per world, golden.js groups by engine sizes), undo,
  bonus, drags, board (samples now 21 non-tilt levels), saves (samples ask only about real levels).
- Engine tests: counts for 1,650 levels; GameProgress.next/webNext return -1 outside the game. Engine CI green
  (50477860569).
- App CI: autoplay scripts rebuilt from the fixtures (tools/export/autoplay.py); app tests moved to levels that exist
  (tilt 12/60, belt 1144, world-1 ranges 0-51) and exact level counts. Run 50503861636 (macos-15): unit tests pass on
  SE, 16, Pro Max and iPad (31 each); UI failures only the known flaky LifecycleTests and one simulator launch
  failure; the run hit the 130-min limit before the last UI device. Screenshots reviewed (SE, 16, Pro Max): world 1
  Starry Fields 52/52 with the pick-a-world gate, boards, tilt, keepsake drain, worlds list all right.
Open: iPad UI screenshots not reached this run (macos-15 is slow; rerun on macos-26 when there is capacity).
Next: Dan's answer on new-made originals (thinnest worlds: Blue-and-White 21, Tapestry 23); his notes from TestFlight.


## 2026-12-20  N19  Scan borders off the pictures  (Done)
Dan: the cross-stitch levels show a huge border from the scan.
- Cause: when topping up thin worlds I took several whole-object photos; their crops kept the museum's grey or white
  backdrop, a mount or the picture frame. Samplers: 8 levels (one was lace, not cross-stitch).
- New art/museum/recrop.py: hand re-crops of single pictures in place (level number, world order, everything else
  kept; rebuilds sand picture, Reveal webp, credit). Crops recorded in recrops.json and recrops-2.json.
- Samplers 3, 9, 10, 16, 18, 24 re-cropped inside the stitching; 4 (lace) swapped for a banded 19th-century
  sampler; 29 swapped for Kitty Dodsley's alphabet sampler. 24 other top-ups across 12 worlds (Navajo blankets,
  tiles, Andean textiles, shawls, cushion covers, prints with paper margins) re-cropped inside the object
  (object found against the backdrop, 5% inset), six adjusted by hand; Andean 35-10 swapped (its crops never solved).
- Seven re-crops were slide levels the solver couldn't win: tighter crops found locally for five (all salt 0).
  Reroll run 50600405044 for the 32; every changed level wins. Fixtures re-recorded (golden only-run 50606150662,
  undo, drags; bonus and board unchanged). Engine CI green (50607406873).
- Also fetched museum medium for the plaque idea: art/museum/build/medium.json (1,488 of 1,650).
Open: plaque intro waits on Dan's OK of the mockup.

## 2026-12-21  N20  Museum plaque intro, tap-driven  (Done)
Dan approved the plaque mockup (every painting gets one), then asked that the player move it on with taps.
- Facts: art/museum/label.py fetches medium and artist nationality/dates from the museums (cached build/label.json),
  `--put` writes them into Reveal/credits.json: 1,488 mediums, 845 artist lines; anonymous works show no artist line.
- App: ArtworkReveal draws the plaque (EB Garamond + Archivo, one museum look everywhere) and the artwork with a cream
  label. `Intro` (level screens own it): plaque with everything else greyed + blurred and waits for a tap; tap ->
  artwork fades in, rest sharp but grey, nothing else takes taps; tap -> sand as colour returns. "Tap to continue"
  after 20 s on either step. First-time tips wait until the intro is done. UI tests use `-revealAuto` (old timing).
- Checks: ArtworkRevealTests (tap model), ScreensTests taps through plaque/art/sand, LevelScreenTests: pass on
  iPhone 16 (run 50783387669, macos-15); plaque also checked on SE (run 50757402241). Screens reviewed.
Open: full app run on all four devices still to do (macos-26 capacity cancelled one run).

## 2026-12-21  N20c  First-launch slowness  (Done; Dan to confirm on the next build)
Dan: on the first run the first plaque took forever, and Next after level 1 seemed stuck 5-10 s; fine after.
- Debug-only stall watch (`-stallLog`, App/StallWatch.swift): logs main-thread freezes > 0.2 s and marks (data,
  fonts, shader, plaque, win, keepsake, next); FirstRunTests plays a fresh install (title -> Play -> level 1's plaque;
  then level 1 won by -autoplay -> Next) and logs the report.
- Found once: a 25.8 s main-thread freeze right after launch on a fresh install (CI simulator). Fonts ruled out
  (93 files register in the background in 0.1 s). The only one-time main-thread work there: compiling the sand
  shader (SandGPU.warmUp). Now compiled off the main thread (MTLDevice async); the sand waits for it (still boards
  ask again). Later fresh runs: plaque 2.5 s after Play, next plaque 1.4 s after Next, no freeze over 1.2 s. The
  26 s freeze didn't recur but couldn't be pinned for certain (the shader compiled in 0.2 s in later runs).
- Win -> Next on the simulator: 0.3-0.8 s freezes around the win (keepsake start), not 5-10 s.
- AllLevelsTests and BoardScreenshotTests pass with the async shader (run 50876958085); boards checked.
Open: if Dan still sees a slow first plaque or Next on the next build, check keepsake (first VideoToolbox use) and
Game Center's first report on device.

## 2026-12-21  N20d  Intro: painting above, plaque below, one whimsical tap  (Done)
Dan: a streak down the middle (two grey/blur overlays stacking), centre and clean up the plaque, drop the small
label, put the painting above and the plaque where the jars go, animate the plaque away and the jars in.
- No more grey/blur layers (the streak's cause) or small label. Painting in the picture's square; the plaque hangs
  on a brass nail, centred in the jar area, every line centred (wrapped by hand: a canvas doesn't centre wrapped
  text), shrinks to fit short screens.
- One tap: the plaque swings round its nail and drops away turning; the painting crumbles top-down into grains (28x28,
  ragged edge, each grain falls a little in the painting's own colour) revealing the sand; the belt/trays rise in and
  each jar hops up with a spring, one after another (about 2 s). "Tap to continue" after 20 s.
- Tests pass (ArtworkRevealTests, ScreensTests) on iPhone 16, SE and iPad (runs 50900843862, 50904719568); shots
  reviewed. Bonus (tilt) levels: the plaque hangs over the painting's lower half (no jars there).

## 2026-12-22  N21  Pick-a-world, with whimsy  (Done)
Dan: the picker "sucks", no "?" marks (show an image), make it fun; it felt like a placeholder.
- ChooseScreen "Where to next?": the offered worlds are gallery postcards (one of the world's paintings on a white mat,
  a dashed postage stamp with its years, name in its own display type, movement, size, a round arrow in its colour).
  Dealt in from above one after another with a spring and a tick, each leaning its own way and swaying gently; a
  pick lifts with a bounce while the others fly off, then the world opens.
- Your worlds: each card shows a painting from the world with its number on a tag; the next-world card is a little
  fan of blurred peeks at worlds still to find, with sparkles (no "?" anywhere).
- ScreensTests pass on iPhone 16 and SE (run 51159061761, macos-26); shots reviewed.

## 2026-12-22  N20e  Tilt levels: same intro, and no play before it  (Done)
Done:
- Tilt levels drew the plaque over the painting's lower half. Now, as on the other levels, the painting sits over the
  sand and the plaque hangs where the rail and waiting pots go; the Send back / Restart bar fades in after the tap.
- The sand was live under the intro (tilting moved it). The bonus screen now pauses the sand while the intro is up
  (`motion.paused` also follows `intro.active`).
- LevelScreenTests takes `bonus-plaque` (1 s) as well as `bonus-level`.
Open / next:
- GitHub's macOS runners didn't pick up the app CI runs on 2026-12-22 ("not acquired ... capacity"); look at the
  `bonus-plaque` shots once one runs.

## 2026-12-22  N22  Six poster worlds, posters first  (Done)
Done:
- Dan: "I love these posters ... make all the poster levels you're describing ... lean posters early".
- Pools from the Library of Congress: the whole WPA poster collection (944), the Performing Arts poster collection
  (2,100) and a circus search (Barnum & Bailey, Ringling, Forepaugh & Sells ...), dropped anything already in the game,
  war, political, minstrel and sideshow posters. Picked by eye from candidate sheets (`art/museum/newposters.json`,
  `newposters.py`; squares re-cut inside the poster, then the margin/trim pass on 73 of them).
- Worlds 37-42 (added at the end so saves keep their numbers): See America (WPA travel, 26), Visit the Zoo (WPA
  nature, 23), Music in the Park (WPA music & dance, 32), Safety First (WPA health & play, 50) in the WPA look;
  Under the Big Top (circus, 57) and The Wonder Show (magic, 49) in the Belle Époque look. 1,887 levels.
- A look can now be reused by any number of worlds (`'wpa*'` → wpa2, wpa3 ...).
- Posters early: the first three picks after world 1 are offered from the poster worlds still locked (their easier
  half), web `offerPool` and Swift `GameProgress.offerPool`; `engine.json` has `posters`.
- Existing 36 worlds are byte-identical (assemble re-ramped some; restored from HEAD).
- Plaque medium from LoC records where it has one (Color lithograph, Chromolithograph, Color screen print ...).
- Palette variety (Dan, 2026-12-22: too many yellow/red/orange/black/brown in a row): `vary.py` keeps the 3 easiest
  first, then walks the ease ramp picking, from the next five, the picture least like the last two (colour histogram
  overlap). Circus and magic also lost their 20% most all-warm posters. 1,867 levels (circus 46, magic 40).
  Neighbour overlap: circus .53 -> .42, magic .51 -> .39, WPA worlds about .34 -> .27.
- Quality bots on 1650-1867; 4 blocks/belt levels rerolled; golden replays merged; save and drag fixtures; counts.
- The tilt screenshot test used level 8, which stopped being a tilt level when the museum worlds came; now 12.
- Engine CI green; app CI (iPhone 16) green with screens reviewed: Where to next? offers poster worlds, tilt plaque
  hangs where the pots go, pot stays still until the tap. Merged to main 2026-12-23.
Open / next:
- N23 hold to find (Dan, 2026-12-23).
- Old poster worlds' order: Dan's call (would move earned stars).

## 2026-12-23  N23  Palette order everywhere, swipe the plaque, hold to find  (Done)
Done:
- Dan: "order all the levels of all the worlds to not have back to back palettes". `vary.py` (WIN=8) on the 36 older
  worlds too: first 3 stay, then the least-alike of the next eight. Neighbour overlap e.g. impressionism .30 -> .17,
  quilts .36 -> .19, greek vases .62 -> .50 (vases are mostly black and orange whatever the order). Saved stars stay
  on level numbers, so some now sit on other pictures (Dan agreed). All salts cleared; bots on all 1,867; 43 levels
  rerolled; golden replays redone for every level; undo, bonus, saves, drags, board-layout fixtures redone.
- Swipe the plaque (Dan): it hangs as a pendulum; held, it follows the finger round its nail and its strings give;
  past 0.72 rad of swing or 44 pt of pull, or flung faster than 850 pt/s with some swing, it comes off and flies with
  the swipe (gravity, spin), and the crumble and jars start then. A tap only sets it swinging, and "Swipe the sign
  away" appears 1.2 s after a try that didn't knock it off (else after 20 s). VoiceOver: double-tap still moves on.
  UI tests swipe it via a hidden "plaque" element (`XCUIApplication.swipePlaqueOff()`).
- Hold to find (Dan): hold a belt jar, a slide/blocks pot or a waiting tilt pot for 0.38 s: the rest of the sand dims
  to a soft grey and that colour's grains glow with a slow breath; a tick haptic; fades on release. Belt jars and tilt
  pots now go out when the finger lifts (a hold doesn't send them). Taught once on world 1 level 9 (n 8, two close
  shades): "Two colors here look alike. Hold a jar to light up its color in the picture." How-to texts mention it.
  Shader: four shades of the held colour in the uniforms, exact 8-bit match. `-holdShot`, `-holdTip` for screenshots.
- Web lab not changed (no web version; the engine is the same).
- Checks: engine CI green; app CI green (unit tests, keepsakes, level screens on iPhone 16 and SE); screens reviewed
  (plaque hint, swipe, hold on belt/slide/tilt, the level 9 tip). Keepsake test sample 1144 -> 1102 (1144's bot now
  needs 450 s, past the test's 400). Merged to main.
Open:
- Hold to find glows only the sand, not the matching jars in the tray; worth a look on device.
- Swipe feel (how far / how hard) is tuned blind: offAngle 0.72 rad, offStretch 44 pt, offFling 850 pt/s.

## 2026-12-23  N24  Rooms, and you choose what's next  (Done)
Done:
- Dan: worlds feel samey; "every level you can pick what's next. Don't label difficulty at all, just show easiest at
  the top and hardest at the bottom. I like favoriting a room. Keep the guided start and explain favoriting."
- Mockups sent (choice page, Gallery of rooms); Dan: "just build it out".
- Progress: `Choices.swift` (guided start, picks, favourite, canPlay, collected). Old world-order code kept for the
  web-save parity tests. Difficulty per room (lab `difficultyFor`), exported per level (`engine.json` difficulty).
- Screens: PickScreen (What's next?, three postcards dealt in, hearts, the one-time favourite note), the Gallery of
  rooms (WorldsScreen: six frames per room, %, heart, What's next?), a room's wall (heart, still-to-come sheet),
  level header "Room · n of N", win button "Next painting" (guided) / "What's next?".
- UI tests moved to the new flow (`pickCards`, `pickFirst`, `openRoom`).
- Screens reviewed (iPhone 16): title, What's next? with the favourite note, hearted room in the choice, the Gallery
  of rooms, a room's wall (locks replaced by dashed "still to come" frames).
- Found: `difficultyFor` barely matters now (it only picks the tray size: belt/blocks/slide grow at 4, 6, 9), so the
  per-room ramp changes little; how hard a level is comes from its layout (salt) and picture.
- Dan: world 23 level 23 (n 1044, Sultan Ibrahim, shaped pots) "seems unbeatable". All three bots finish it, but
  with a lot of shuffling. Work-heavy levels re-rolled for less work (`quality/pickease.py`): any the greedy bot
  can't finish, or the top 5% by moves (blocks by pot steps). 181 levels x 8 salts, then 35 x 15: 140 easier
  layouts (1044: 59 -> 32 moves). The 34 left were all slide levels with 300+ moves; no salt helped.
- Tried two empty spaces in every slide tray: the bots' moves didn't change (median 203 -> 202; a slide level's moves
  are mostly pours, one per jar), so it was put back. Long slides (p95 ~290 moves) need fewer, bigger jars instead:
  asked Dan.
- Final bots: search and greedy now finish every level (before: 44 and 94 couldn't); golden replays won 1,729 of
  1,730 (was 1,704). Engine CI green; app CI: all UI tests passed on iPhone 16 (the SE leg ran out of time on the
  Intel runner after its unit tests). Merged to main.
Open:
- Long slide levels (p95 ~290 moves, mostly one pour per jar): fewer, bigger jars would shorten them. Asked Dan.

## 2026-12-25  N24b  Choice polish and the sign hint  (Done)
Done:
- The choice's "Gentlest at the top" line and the favourite-room note show only the first three times
  (`sandfall-pickViews`); the note is now a light outlined box, not the navy one. UI test testChoiceHintsFadeOut.
- The three choices are dealt one from each third of every room's next painting, lined up gentlest to trickiest
  (was: three random rooms, then sorted). The favourite takes its third's slot. Test testOneFromEachThird.
- The sign: "Swipe the sign away" after 5 s (was 20 s), and the sign gives a small swing on its own then and every
  6 s (not with Reduce Motion).
Decisions:
- Three views is "the first few times"; the last-painting line ("One painting left to find.") always shows.
Open / next:
- Zoom-from-the-whole-painting intro for detail levels (Dan's idea): sketch made; ~1,000 of the source pictures
  aren't in this workspace and the museum image sites are blocked here, so it needs those sites allowed.
Needs from Dan:
- Yes or no on the zoom intro (sketch sent), and allowing the museum image sites so the whole paintings can be fetched.

