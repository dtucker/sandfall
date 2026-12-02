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
| Board drawing | Metal via MTKView, `preferredFramesPerSecond = 120` | Full control of grain lighting and 120 Hz; SpriteKit is an alternative if Metal proves slow to build | N6 |
| Level data | Exported from the web lab as JSON + compact picture packs | One source of truth; Swift only plays | N2 |
| Proof of sameness | Golden fixtures: per level, a solution move list and state hashes from the JS engine; Swift must match | Lets Claude verify the port without playing | N2-N5 |
| Project file | XcodeGen `project.yml` + committed `.xcodeproj` | Claude edits text; Dan just opens the project | N1 |
| Saves | Same keys as the web version, in iCloud key-value storage | Migration is a read, not a conversion | N10 |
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
