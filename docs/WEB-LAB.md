# The web lab (`lab/`)

The web game is a single file, `lab/sandfall.html` (about 3 MB, most of it packed picture data). It's both the
playable web version and the level workshop for the native app.

## Everyday commands (run from `lab/`)

| Command | What it does |
| --- | --- |
| `./finish.sh` | Builds the Node harness, checks all 2,556 levels (must print `bad []`), checks block salts, writes `phone/index.html` |
| `python3 mkhook.py` | Writes `sf_hook.html`: the game with `window.__T` exposing internals, for Playwright tests and screenshots |
| `node tlevel.js` | Screenshots levels at phone sizes (env `LV`, `SZ`, `OUT`); prints layout boxes |
| `node tgal.js` | Screenshots the gallery for several worlds and sizes |
| `node tsizes.js`, `node tworlds.js` | Title screen at every size / across worlds |
| `node asshots.js && node compose.js` | App Store screenshots into `appstore/` (1320x2868) |
| `python3 packart.py` | Packs `art3/hi_all.json` into `sandfall.html` (first: `mkdir -p art3 && gunzip -c ../art/hi_all.json.gz > art3/hi_all.json`) |
| `python3 mkapp.py` | Copies `phone/index.html` into `../ios-wrapper/Sandfall/Web/` with bundled fonts (`fontwork/out`) |

Playwright and Chromium are pre-installed in Claude's cloud workspace (`require('playwright')`). Simulated safe areas:
the screenshot scripts replace `env(safe-area-inset-*)` in the CSS with fixed numbers (59/34 for iPhone 16).

## How the harness works

`mk36.py` pulls the game's main `<script>` out of `sandfall.html`, injects `globalThis.T = {...}` (internals), and
writes `t36b.js`. `stub.js` fakes just enough DOM for Node (it also loads an old `t.js` first; harmless, leave it).
`all36b.js` starts every level headless and checks it builds and is solvable; `gemcheck36b.js` checks block salts.

## Code map of `sandfall.html` (approximate; grep for the names)

| Area | Names to grep |
| --- | --- |
| Sound, haptics, prefs | `Snd`, `Haptic`, `Prefs`, `nativeMsg`, `hasNative` |
| Jar types and geometry | `TYPES`, `JC`, `GW`, `GH`, `dims(`, `layout(` |
| Level building | `levelMode`, `routeOf`, `isSide`, `BLOCK_SALT`, `startLevel`, `LEVEL_ART` (Proxy), `ART_Z` |
| Sand simulation | `cols`, `bottomAt`, `takeBottom`, `eachInReach`, `pullChance`, `tick(` |
| Drawing | `render(`, `crispGrains`, `jarBox`, `labJarShape` |
| Bonus levels (pour, tilt) | `openLab`, `closeLab`, `LAB_LEVELS`, `LAB_SET`, `mapLabDef`, `pourScene`, `__sfTilt` |
| Screens | `openTitle`, `sizeTitlePoster`, `renderMap` (now the gallery), `openSheet`, `showWin`, `openPause` |
| Themes | `THEMES` (per movement: colours, `poster`, `scene`, `emblem`), `applyTheme`, `WORLDS` |
| Progress and saves | `store`, `bestStars`, `worldOrder`, `worldOffer`, `progressTotals`, `progressShelf` |

## Native bridge (used by `ios-wrapper/`)

The page posts to `window.webkit.messageHandlers.<name>`: `haptic` (tick, light, medium, success, warn), `flow`
(0-1 sand flow strength), `motion` (start/stop tilt sensor; app calls `window.__sfTilt(deg)`), `share` (image +
text), `save` (localStorage mirror to iCloud), `theme` (dark status bar or not), `progress` (pictures, worlds for
Game Center), `gamecenter` (open dashboard).
