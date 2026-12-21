# Data exported from the web version (N2)

The web lab stays the workshop; the native app plays what it exports. Everything here is made by scripts in
`tools/export/`, from `lab/sandfall.html`, in real Chromium (jar volumes are measured on a canvas, see below).

| Command (from the repo root) | Writes |
| --- | --- |
| `node tools/export/levels.js` | `native/Sandfall/Resources/Levels/{engine.json, world-NN.json}`, `Pictures/world-NN.sfpx`, `lab/vol.json` |
| `node tools/export/themes.js` | `native/Sandfall/Resources/Themes/{themes.json, posters/}`, `Fonts/*.ttf` |
| `python3 tools/export/verify.py` | nothing: rebuilds every start from pictures + floor without game code and checks the hashes |
| `tools/export/golden.yml` on CI, then `tools/export/fetchgolden.sh <run>`, then (partial runs with `only`: `node tools/export/keepgolden.js <the same levels>`, or every other fixture is lost), then `node tools/export/golden.js --merge` | `native/SandfallKit/Tests/SandfallKitTests/Golden/world-NN.json` |

Re-run the level and theme exports after any change to `lab/sandfall.html` that touches levels, pictures or themes,
then run `verify.py`. `levels.js --check` and `themes.js --check` export to a temp folder and confirm the output is
byte-identical to what's committed. `NODE_PATH=$(npm root -g)` if Playwright isn't found.

World files are numbered from 01. Level numbers `n` are global (0-2555), as in the web version and its saves.

## engine.json

The engine's constants as the web version has them, so the port reads them rather than copying by hand:
grid size `GW`x`GH` (192), tray columns `GC` (6), `STEP` (1/60 s), `RATE` (grains a jar opening takes per tick),
`REACH_UP`, `SLIP`, `SAND_STEPS` (sand steps per tick), belt geometry (`JC`, `SPEED`, `ENTRY`, `LOOP`, `GAP`),
`TOUCH`, `EPS`, `trayJarW` (a tray jar's width in grain columns, for its openings), `types` (each jar type's
box, cells, weight, mouth, necks and measured volume `vol`), `floor.belt`/`floor.tray` (raised floor cells per
column), `flow.belt`/`flow.tray` (which way floor sand creeps per column), world names.

## world-NN.json

```
{ version: 1, index, name, color, levels: [ Level ] }
Level: { n, index, name, mode: belt|slide|blocks|tilt, difficulty,
         startHash,           FNV-1a of the starting sand (below)
         grains,              sand grains at the start
         belt?: { slots, lines: [[Jar]] }                 belt levels; lines front first
         tray?: { rows, cols, pieces: [{ r, c, cells: [[dr, dc]], jar?: Jar, block?: true }] }   slide, blocks
         par?: [threeStarMoves, twoStarMoves]
         bonus?: { par } (tilt) }
Jar:   { c: colour index into the level picture's palette, cap: grains when full, type }
```

The starting sand is not stored: it is the level's picture scaled to 192x192 (`pixel[y*size/192][x*size/192]`)
with the cells under the raised floor removed (`floor.tray` for slide and blocks, `floor.belt`, all zero, for the
rest). Rocks, gems, mystery and packed sand are retired, so every grain starts as plain sand. Each colour's jar
capacities add up exactly to its grains (checked by `verify.py` and the Swift test).

Tilt levels are played in their own scene: `bonus` holds its par and the pack holds its picture as kind 1 (the
level picture cut to 3 colours). (Pour levels, with a 48x48 layered scene, were removed on 2026-12-10.)

## Pictures: world-NN.sfpx

Little-endian binary.
```
"SFPX"  u16 version (1)  u16 count
count x { u32 n   u8 kind (0 level picture, 1 bonus scene)   u16 size   u8 colours
          colours x (u8 r, u8 g, u8 b)
          u32 runs   runs x (u16 length, u8 index) }     run-length over size*size, row by row
```
Palette order is the web's (`art.keys`), so `Jar.c` indexes it directly.

## Themes: themes.json

`worlds[]`: `{ world, name, theme, movement, years, dark, status, tokens, cv }`. `tokens` are the CSS custom
properties the web theme sets (`bg`, `fg`, `accent`, `display`/`body`/`label` font stacks, weights, radii...);
`cv` is the canvas palette for the board (well, frame, belt, jar...). `fonts[]`: `{ family, weight, style, file,
postscript }` for the TTFs in `Fonts/` (licences: `Fonts/LICENSES.md`). `posterSizes[]` and
`posters/world-NN-<size>.svg|pdf`: the title poster, drawn for the web title's free space at iPhone SE, 16,
Pro Max and iPad 13" sizes. Posters are generated for the size they're shown at; N11 re-runs the export with the
native title's sizes.

## Golden fixtures: Golden/world-NN.json

```
{ version: 1, levels: [ { n, mode, seed, actions: [Action], botWon, won, end, hashes: [[t, grid, jars, rem]] } ] }
Action: { t, place: line }               belt: tap the front jar of that line, before tick t
        { t, set: [[k, r, c], ...] }      tray: start-piece k now sits at (r, c) (may be fractional); sand flows
```
Replay: start level `n` with the sand dice seeded to `seed` (`SIM_SEED`, mulberry32), then for t = 0, 1, 2...:
apply the actions for tick t, run one tick (1/60 s), and after ticks with an action or with t % 120 == 119 the state
must hash to the recorded `grid` and `jars`, with `rem` grains left. The last entry is the final state at `end`.
`won`: whether the replay finished the picture. Tilt is covered by Golden/bonus.json (tools/export/bonus.js).

Hashes (FNV-1a 32, lower-case hex):
- `grid`: every cell row by row: 0xFE floor, 0xFF empty, colour index for sand, 0xF0 + kind for other grains.
- `jars`: each jar's `got` (u32 LE; 0xFFFFFFFF once it has left) in start order; then 0xA0 + each line's jar
  indices; 0xA1 + pending (boarding) jar indices; 0xA2 + belt jars as index then `x.toFixed(6)` as ASCII;
  0xA3 + tray pieces as start index then `"r.toFixed(6),c.toFixed(6)"`. Start order: belt lines flattened, or tray
  pieces with a jar, in order.

## Randomness (what the port must reproduce)

The sand has its own dice, `simRand` (mulberry32), re-seeded at every level start (`SIM_SEED` in tests, otherwise
from `Math.random`). They are used, in this order within a tick, by: `stepSand` (each falling grain: one roll
against `SLIP`, and if it slips, one roll for the side), `drinkSpan` (one roll per reachable matching grain to
break ties, in the order found; then, walking that sorted list until the jar has taken `RATE`, one roll against `pullChance` per matching grain at depth 2 or more), and the pour spout
jitter. Everything else that uses `Math.random` only draws (sparks, particles, grain shades). Level layouts use
their own seeded mulberry32 streams, but the native app never builds a level, so it doesn't need them.

## Things learned while exporting

- The Node harness (`lab/stub.js`) fakes `isPointInPath`, so before N2 it measured jar volumes as box areas and
  built different belt and slide jar plans from the browser. `lab/vol.json` (Chromium's numbers) now feeds it.
- Tray drink spans come out the same in grain columns at every screen size (checked at 375, 393, 440, 1024 wide).
- `sweepScraps`' counter `scrapT` used to carry over between levels; it now resets at level start.

## After pictures or puzzles change (M8 lesson)

Every fixture below depends on the pictures: re-record all of them, then push (engine CI checks them).
`node tools/export/levels.js` + `python3 tools/export/verify.py`; golden (CI golden.yml, full or `only` with
keepgolden.js first); `python3 lab/quality/mkq.py` then `node tools/export/undo.js`, `bonus.js`, `drags.js`;
`python3 lab/mkhook.py` then `node tools/export/board.js`.


## Museum plaque facts (N20)
The plaque before every level shows artist, nationality and dates, title and year, medium and museum. Medium and the
artist's line come from each museum's open API: `python3 art/museum/label.py` (cached in build/label.json), then
`python3 art/museum/label.py --put` writes them into native Resources/Reveal/credits.json (only plain
"Nationality, 1840–1926" lines are kept; a medium is its first clause, cut to about 64 characters). Run `--put`
again after assemble.py (it rewrites credits.json); recrop.py keeps them.
