# Architecture of the native app

Status: planned (Nov 30, 2026). Sessions update this file as decisions are made; mark each with its session id.

## Principle

Keep what's Sandfall's own (the sand, the levels, the pictures, the feel) and rebuild everything around it from
current Apple parts. The web lab stays the workshop: levels and pictures are made and checked there, then exported
as data. The Swift app never generates a level; it plays them.

## Layout

```
native/
  SandfallKit/            Swift package, no UIKit: runs and tests on Linux too
    Sources/SandfallKit/
      Levels/             decode exported level data (JSON + picture packs)
      Engine/             sand simulation, jars, pots, the five modes, undo; deterministic
      Progress/           stars, world order and offers, save format, migration from web keys
    Tests/                golden replays against the web version
  Sandfall/               the iOS app (SwiftUI)
    App/                  app entry, scenes, settings storage
    Board/                Metal renderer (MTKView in UIViewRepresentable), touch handling, effects
    Screens/              Title, Gallery, Level, Pause, Win, Settings, WorldPicker
    Platform/             Haptics, Motion, GameCenter, iCloudSave, Share, Sound (reuse ios-wrapper code)
    Resources/            exported levels, pictures, theme fonts, posters, sounds
  SandfallWidget/         WidgetKit extension
  project.yml             XcodeGen spec (text, easy for Claude to edit); the generated .xcodeproj is committed too
tools/export/             Node scripts that export levels, pictures, themes and golden fixtures from lab/
```

## Decisions

| Decision | Choice | Why | Session |
| --- | --- | --- | --- |
| Minimum iOS | iOS 26 (iPhone 11 and later) | Liquid Glass and zoom transitions without fallbacks; one design to polish. Dan confirmed 2026-12-01 | N1 |
| UI | SwiftUI throughout | Native behaviour for free; Marco rebuilt Overcast this way | N1 |
| Board drawing | Metal (MTKView) for the picture well: the sand texture, one texel per grain, over the striped well. SwiftUI Canvas for the chrome (frame, grate, belt, jars, trays, pots, stones), ported line for line from the web's canvas code. Layout numbers in SandfallKit (`BoardLayout`), tested against the web | The sand is what moves every frame and gets per-grain lighting; the chrome is vector shapes that Canvas draws crisp at any scale with a fraction of the code. If Canvas can't hold 120 Hz in N7, move the jars into Metal | N6 |
| Level data | Exported from the web lab as JSON + compact picture packs | One source of truth; Swift only plays | N2 |
| Proof of sameness | Golden fixtures: per level, a solution move list and state hashes from the JS engine; Swift must match | Lets Claude verify the port without playing | N2-N5 |
| Project file | XcodeGen `project.yml` + committed `.xcodeproj` | Claude edits text; Dan just opens the project | N1 |
| Saves | The web's save as is (`[String: String]` of `sandfall-*` keys) under `sandfall-save` in UserDefaults and iCloud key-value storage, exactly where the wrapper app kept it. `GameProgress` (SandfallKit) ports the web's load, migrations and progression and is checked against the web on 14 save samples (`tools/export/saves.js`). `SaveStore` (app) merges the two copies: newer is the base, best stars and found worlds from both | Migration is a read, not a conversion; same bundle id, so updating from the wrapper keeps the save with no import step | N10 |
| Builds without a Mac | GitHub Actions: Linux runs `swift test` on SandfallKit every push; macOS builds the app, runs UI tests and saves simulator screenshots as artifacts, on demand | Claude can't run Xcode; CI is its Mac | N1 |

## Engine notes for the port (fill in during N3-N5)

- Sim grid: picture is 192x192 cells, 1 cell per grain (`GW`, `GH`). Columns structure `cols` with per-column
  bottoms.
- Randomness (N2, done): the sand's dice are `simRand` (mulberry32, seeded per level; `SIM_SEED` in tests). Order of
  rolls is in docs/DATA.md; port it exactly. Visual randomness stays separate and needn't match.
- Data the engine reads instead of copying: `Resources/Levels/engine.json` (constants, jar types with measured
  volumes, floors, flows). Start states come from pictures + floor (`StartGrid` in SandfallKit, already matching).
- Tray drink spans: openings are `trayJarW` (22.98 grain columns) x mouth, centred on the jar; the same at every
  screen size. Pots (blocks) drink across every column they span.
- Frame rate: the JS sim steps per animation frame (60 Hz). The Swift sim keeps a fixed 60 Hz step; the renderer
  draws at 120 Hz and interpolates falling grains, so replays stay identical.

## Board renderer (N6)

| Piece | What |
| --- | --- |
| `BoardLayout` (SandfallKit) | The web's `dims` + `layout`: board size, picture, jar boxes, tray cells, belt and line positions. Matches `Golden/layout.json` (21 levels x 4 devices) |
| `GrainShades` (SandfallKit) | Four shades per colour (`shades`); each grain's shade from `crispGrains`, fixed at the start and kept by grain id |
| `Board.swatchColour(space:)`, `isDrinking(_:)` | Tray cues: the colour over each space, the glow behind a drinking jar |
| `Board/GameData.swift` | Bundle data, themes.json (`cv` = the web's `CV`, already merged with the shared jar/tray colours), theme fonts registered at launch |
| `Board/BoardScene.swift` | One level on screen: Board + theme + shades; paints the 192x192 RGBA sand image |
| `Board/SandView.swift`, `Sand.metal` | MTKView: crisp sand over the well stripes. Paused (draws on demand) until N7 |
| `Board/BoardChrome.swift` | Canvas layers under (frame) and over (grate, belt, pips, lines, tray, swatches, spans, stones, pots, jars, pill) the sand |
| `Board/BoardView.swift` | Composes them; board centred at the bottom of its room, 62 pt kept for N9's header. `-board <n>` launch argument opens one |

Checking: `node tools/export/board.js --shots` (web layout fixture + web board PNGs at 3x), the app CI run's
`BoardScreenshotTests`, then `python3 tools/compare/sheet.py <run id>` for native | web sheets.

## Motion (N7)

- Clock: the MTKView's display link (`preferredFramesPerSecond = 120`, `CADisableMinimumFrameDurationOnPhone`).
  Each frame calls `BoardMotion.frame(dt)`: whole 1/60 s game steps (`Board.tick`), then per-frame animation with
  the real dt (capped at 0.1 s). The sand texture is re-uploaded only after a step. The chrome Canvas sits in a
  `TimelineView(.animation)` and redraws every frame (it must read `timeline.date`, or SwiftUI may skip redraws).
- `Board.events` (SandfallKit) tells `BoardMotion` what happened, as the web's `EV` tells its renderer: grains pulled
  or swept (for particles), jars boarding, lapping, sent back, done, and the finish. Watching changes nothing
  (`BoardEventsTests`).
- `BoardMotion` keeps per-jar looks (drawn position, fade, bump, pour wobble, grains in flight, shown fill),
  particles, completing jars, sparks, the reveal clock and hitstop: the web's visual state, same constants.
- Jars fill by shape volume (`FillTable`, traced from the jar paths with CGPath at 100 x 132 like the web) with a
  16 x 16 grainy tile (`SandPattern`). The finish reveal and sheen are in the Metal shader.
- SandfallKit builds with -O in Debug too (Package.swift), so Xcode runs play at full speed.
- Debug: `-autoplay` (golden bot moves for the 21 samples, idle waits skipped), `-overlay` (frame stats),
  `-still` (draw once). `BoardMotionTests` play belt, slide and blocks levels to the finish headless.

## Bonus boards (N7b)

- `Board/BonusBoard.swift`: `BonusMotion` (runs `PourBoard` / `TiltBoard` at 60 Hz, paints the sand: grains keep a
  `newGrain`-style shade from a hash of their id; pour's empty cells show the hatched guide, tilt's the dark well),
  `BonusLayout` (the lab's `sizeLab`: a square picture, tilt adds a 0.3 band for the rail and pot line),
  `BonusChrome` (Canvas port of `pourMode.draw` / `tiltMode.draw`: headroom line, spout, PICK A COLOR / HOLD TO POUR,
  rail and bumpers, pot with speed glow, pour stream, shards, the pot line), `BonusBoardView`.
- The Metal view takes any `SandSource` (BoardMotion and BonusMotion both are).
- 140 pt under the board is kept for N9's tool bar (colour jars, Poke stick, Done; Try tilt, Send back, Restart).

## Engine API (SandfallKit, N3-N5)

Everything is plain Swift with no UI or timing; one call = one 1/60 s step. Built from exported data
(docs/DATA.md): `LevelData.engine(at:)`, `LevelData.world(_:at:)`, `PicturePack.world(_:at:)`.

| Type | What |
| --- | --- |
| `Board(level:picture:engine:seed:)` | A belt, slide or blocks level. `tick()`; `place(line)` (belt); `pieces`, `startPieces`, `piece(startIndex:)`; `remaining`, `totalGrains`, `won` (finishing); `jarsUsed`, `moves` (par); `snapshot()`, `restore(_:)`, `undo()`, `history` (200). `gridHash`, `jarHash` for tests |
| `TrayDrag(board:piece:cellW:rowH:)` | One finger drag on a tray: `move(dx:dy:)` in points from the touch-down (returns "held back" for the bump), `end()` snaps (pieces glide at 9 cells/s in `Board.tick`). The first real move pushes undo history and counts a move |
| `PourBoard(picture:engine:seed:)` | Pour bonus: `select(c)`, `down(x:)`, `move(x:)`, `up()`, `poke(from:to:)`, `finish()`, `step()`; `result` (score, stars) |
| `TiltBoard(picture:level:par:engine:seed:)` | Tilt bonus: `lean` (-1...1), `swapIn(k)`, `sendBack()`, `step()`; `broke`, `result` (seconds, stars) |
| `Sand` | The grain grid, used by all of the above: `cell`, `gc` (colour), `gkd` (kind), `wall`, `step(slip:random:)` |
| `SimRandom` | mulberry32, the sand's dice. Seed per level start; in play use any fresh seed |

Seeds: tests use `n + 1` to match the fixtures. Undo restores the sand but not the dice (as on the web).

## Progress and saves (N10)

| Piece | What |
| --- | --- |
| `SandfallKit/Progress/GameProgress.swift` | The save's meaning: stars, world order, offer, last level, tutorials seen, switches. `init` runs the web's `loadSaves` + `migrate15` + `migrate71` and writes their results back like the web. `isOpen`, `next(after:)`, `picksOwed`, `currentOffer`, `choose(world:)`, `totals` (Game Center), `merge` |
| `SandfallKit/Progress/JSONValue.swift` | `JSON.parse` / `JSON.stringify` for save values, the same on Apple platforms and Linux |
| `Tests/SandfallKitTests/Saves/saves.json` | 14 web saves (new player, layouts 1-3, missing or odd keys, a wrapper iCloud copy) and what the web makes of each; `ProgressTests` must match every key and every open level |
| `Sandfall/Platform/SaveStore.swift` | Local + iCloud copies, merge on launch and on `didChangeExternallyNotification`, stamp (`sandfall-savedAt`) and write both on every change. `-fresh` launch argument: a new player, nothing kept (UI tests) |
| `Sandfall/Platform/GameCenter.swift` | The wrapper's Game Center, for SwiftUI. Release builds only until the paid account (Debug would show a sign-in sheet over UI tests and has no entitlement) |

## Keepsake video and widget (N14)
- `Board/Keepsake.swift`: `BoardMotion.keepsake` records the sand every few ticks as one byte a cell
  (0 empty, 1 floor, 2 + colour * 4 + shade), at most 160 snapshots (thinned by half when full). On a win,
  `KeepsakeVideo.make` writes `Caches/Sandfall picture N.mp4` off the main thread: 4.0 s, 1080x1350, H.264, 30 fps
  (`beats`: whole, drain, empty, fade back, whole). The drain picks snapshots by grains left, only ever going down.
- `Shared/WidgetFeed.swift` is compiled into the app and the widget: `WidgetSnapshot` (names, progress, colours),
  `WidgetFeed` (App Group `group.com.tucker.sandfall`: `latest.png`, one pixel a grain, and `latest.json`), and
  `SandfallWidgetContent` (the widget's face; `inWidget: false` lets tests render it). `WidgetPublisher` writes it on
  every main-mode win and reloads the widget. The widget's tap opens `sandfall://level/N` (the picture's world).
- App Group entitlements are Release-only (like iCloud) until the paid account; without them the widget shows its
  empty state.

## iPad (N15)
- `BoardLayout(maxW:)`: the app passes `BoardScene.maxBoard` (1100); the web's 720 stays the default. Bonus boards
  use the same cap. Cards over the board stop at `LevelScreen.cardWidth` (560).
- Keyboard: `Screens/KeyCommands.swift` (menu commands) → `AppModel.press(_:)` → `keyTick`, which the open level
  watches. Pointer: `PressStyle` lifts on hover; `BoardMotion.hover(at:)` + `BoardChrome.drawHover` outline the
  jar or pot a click would move.
