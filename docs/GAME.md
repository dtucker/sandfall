# Sandfall: the game and the decisions behind it

The web version in `lab/sandfall.html` is the reference: when this file and the code disagree, the code wins and
this file gets fixed.

## In one paragraph

Every level is a picture made of sand. Jars and pots sit under it; each jar catches one colour. Move the pots so
every colour drains into a jar of its own, and the picture empties into the jars. It's meant to be calm: no timers,
no lives, no pressure. Dan finds it peaceful, and that's the point.

## Size

- 36 worlds x 71 levels = **2,556 levels**. `PER_WORLD = 71`.
- Each world is an art movement (Bauhaus, Ukiyo-e, Art Deco, Pop Art, Memphis, ...). The world's theme styles
  everything in it: colours, type, the title poster, and the sand pictures themselves. `THEMES` in the code.
- The jars and pots look the same in every world, whatever the art style (Dan's decision).

## Level types

| Mode | Count | How it plays |
| --- | --- | --- |
| belt | 852 | Jars ride a conveyor under the picture; you choose which jar goes next |
| slide | 915 | Pots sit in a tray under the picture; slide them into place |
| blocks | 600 | Tray with blocks in the way, like a sliding-block puzzle; each has a verified "salt" in `BLOCK_SALT` |
| tilt | 189 | Bonus level: lean the phone to roll a jar under its colour (motion sensor in the app). Native: the player picks every pot (a full pot leaves the rail; nothing comes on or goes back by itself), Dan, Dec 2026 |

Dig and sort bonus levels were removed (Nov 30): Dan found them not fun. Their spots became ordinary belt or slide
levels with the same pictures, so the total stays 2,556 and nobody's progress changed. Pour bonus levels went the
same way (Dec 10, Dan after a lot of TestFlight play: "the pour levels just aren't fun"): 81 became belt and 108
slide, same pictures; tilt is the only bonus level left.

Rules every level obeys (`lab/finish.sh` checks every level builds and runs; real solvability was checked per mode
by the bots in `lab/bots/`, to be unified in session Q1):
- At least 3 colours.
- Solvable.
- Nothing drains before your first move, so you can look at the picture first.

## Progression

**Since N24 (Dan, 2026-12-23): rooms, and you choose what's next.** Worlds were too samey to play through one after
another, so they're now rooms of one gallery, all visible from the start.
- A guided start in the first room (levels 1, 2, 3, 4, 9, 13: belt, tray, shaped pots, tray, the hold-to-find
  lesson, tilt), then after every painting a choice of three: each the next painting of a different room (not the
  room just played while others are left), easiest at the top, hardest at the bottom, with no difficulty words.
  How the three are dealt (Dan, 2026-12-25): every room's next painting lined up gentlest to trickiest, cut into
  thirds, one at random from each third, so there's always a gentle one, a middle one and a tricky one.
  Kept until one is played (`sandfall-picks`).
- Favourite room: a heart on a room (in the Gallery, on its wall, or on a card in the choice). One at a time; its next
  painting is always one of the three, in place of its third's pick (`sandfall-favRoom`). Explained on the choice
  ("Have a favourite room?", a light outlined note) the first three times only, and on a still-to-come frame's sheet.
  The "Gentlest at the top" line also shows only the first three times (`sandfall-pickViews`, Dan 2026-12-25).
- Rooms ramp on their own: `difficultyFor` no longer grows with the world number (room 1 as before; other rooms
  2 + 0.6 a painting up to 40, then 0.25; every fourth a breather). Choices sort by that, then the room's ease.
- A room's wall: finished paintings in colour (play again), ones in the choice as grey studies, the rest empty frames
  ("Still to come"). No locks, gates or world picking. Title: Play/Continue (the choice, or the guided start) and
  Gallery. Game Center: paintings, and rooms finished.
- Saves from before N24 keep their stars; 20 or more paintings done skips the guided start.

Before N24:

- World 1 is always Bauhaus (Dan loves that art). After that the order is the player's choice.
- Dec 14 (Dan): the level pictures move to real public-domain museum art, one art period or movement per world (no
  single-artist worlds). Bauhaus stays as the look of the menus only, not a world of pictures, so world 1 needs a
  new opening movement. Proposed world list: LOG 2026-12-14. Old pictures kept in
  `art/archive/2026-12-14-before-museum/` (restore steps in its README).
- Dec 16 (Dan): menus (title, Your worlds, Pick a world) start in the Bauhaus look; once the player has finished a
  picture they take the look of the world of the level they're on. The Bauhaus files are the approved ones, restored
  unchanged (`native/Sandfall/Resources/Themes/menu-bauhaus.json`, `posters/menu-bauhaus-*`).
- Dec 16 (Dan): no artwork appears twice in the game. A duplicate gets new art from the same movement, or the level
  is removed.
- Dec 18 (Dan): easier and more fun = big single-colour areas and clearly different colours (bright blue, red, white,
  black; not muted greys and blues). Measured as the ease score (art/museum/ease.py). Easier worlds and levels come
  earlier: Post-Impressionism opens the game (Pointillism, 27th of 36 for ease, joins the rotation); inside a world the
  levels run in a gentle easy-to-harder ramp; the worlds offered next lean easier early on.
- Dec 18 (Dan): "World one sucks, the same painting every other level." One level per artwork everywhere (no detail
  crops of the same work, no studies of a painting that is already in the world). Thin worlds are topped up with more
  museum works in the same style, and with some new-made pictures in the world's style ("both"), shown to Dan as
  samples first.
- How that landed (Dec 19): 1,650 levels in 36 worlds of 21-71 (one per artwork, ~120 museum top-ups). Each world opens
  with its 3 easiest pictures, then runs easy-to-harder with a little mixing (assemble.py). The offer after a world is
  3 worlds drawn from the easier half of those still locked (WORLD_EASE = median picture ease). Progress restarted
  (native contentVersion 3); settings kept.
- Finishing a world offers 2-3 random locked worlds (leaning easy, above); you pick the next one. No stars or gems gate anything.
  (Stars still exist in the code as a record of finished levels; Dan doesn't care about them, so they stay quiet.)
- Inside a world, the gallery shows the world's frames (21-71) in order. Bonus levels open early beside the level they used to
  branch from. Dan may later want one-at-a-time opening; ask before changing it.
- A shelf of jars on the title screen shows overall progress (pictures and worlds finished).
- After a win: **Next level** is the primary button, then back to the gallery, then replay. In the native app
  Next level goes to the next picture in number order that's open and unplayed (Dan, Dec 2026: following the
  road's main line skipped side spots, which looked like skipped pictures in the grid gallery). The web keeps the
  road order (`GameProgress.webNext`).

## Screens (web version, Nov 30)

- Title: the last-played world's poster, the game name, progress shelf, Play/Continue.
- Gallery (per world): grid of framed pictures; finished in colour, open ones as grey sketches, locked frames empty,
  the next one pulses. Bonus levels in round frames tagged Tilt. At the end: pick the next world.
- Level: header pinned to the top (gallery button, world + level name, undo, pause), board anchored to the bottom.
  No bottom bar, no hint button, no drain-progress bar (all removed Nov 30).
- Pause: Resume, Restart level, How to play, Settings, Back to gallery.
- Settings: sound, haptics, colour patterns (colour-blind), reduced motion, Game Center (app only).
- Hints: only on the first level of each tray type, pointing at a move until you make one.

## Saves (what a native app must migrate)

The web game saves to localStorage; the wrapper app mirrors it to iCloud key-value storage (newest `sandfall-savedAt`
wins). Keys all start with `sandfall-`:

| Key | Holds |
| --- | --- |
| `sandfall-stars` | `{ "L<n>": stars }` for every finished level n (0-based global index) |
| `sandfall-level` | last level played |
| `sandfall-order` | worlds in the order the player unlocked them (world 0 = Bauhaus first) |
| `sandfall-offer` | the worlds currently offered to pick from |
| `sandfall-layout` | save-format version (migrations run on load) |
| `sandfall-seen`, `-seen-slide`, `-seen-blocks` | tutorials already shown |
| `sandfall-sound`, `sandfall-haptics` | toggles; other prefs are `sandfall-<pref>` = "1"/"0" |
| `sandfall-gems`, `-gates`, `-glass`, `-owned`, `-mypics` | legacy, keep reading them, never write new meaning into them |

The native app must read these (from the iCloud copy) on first launch, so wrapper-app players keep their progress.

## App Store details already decided

- Name: **Jar Nouveau** (Dan, 2026-12-05; reserved in App Store Connect 2026-12-07), Art Nouveau in jars. Chosen from the Dec 1 list (Sandfall clashed with
  "Sandfall Blocks"; Siftworks with the jar puzzle "Sift"). Players see it on the title, Home Screen, widget,
  Settings, shares and feedback mail. The code, repo, targets and bundle ID (`com.tucker.sandfall`) keep "Sandfall".
- Bundle ID `com.tucker.sandfall`, iPhone first, portrait.
- Icon: Dan's pick J4 (Dec 1): the jar fills the whole icon (the icon's rounded corners are the jar's outline), a
  pink lid band on top, sunset sand layers (pink on top), no pouring stream, glare centred on the glass. An earlier
  pick (C3, the jar on purple) was replaced by J4 the same night. The files are the approved PNGs (light, dark,
  tinted) in `ios-wrapper/` and `native/Sandfall/Resources/Assets.xcassets/AppIcon.appiconset`; don't redraw them.
- Game Center: leaderboard `sandfall.pictures`; achievements `sandfall.pictures.{1,25,100,500,1000,all}` and
  `sandfall.worlds.{1,5,12,all}` (`all` = 2,556 pictures / 36 worlds). Table in `ios-wrapper/README.md`.
- Business: one price, no ads, no tracking, no accounts. Privacy: "Data Not Collected".
- Spelling in the game is "colour".
- Rating ask (N16b, Dan 2026-12-03): Apple's own review prompt, straight away with no question first, on a win card
  (never mid-level, never on a broken tilt pot) once 8 pictures are finished; once per app version, kept in the save
  (`sandfall-ratingAsked`, so it follows iCloud). Settings has Send feedback (Mail draft with version, iOS and
  device; else a mailto link; else copies the address) and Rate Jar Nouveau (the App Store review page). Each row only
  shows once its value is set in `native/Sandfall/Platform/Support.swift` (support email; App Store ID).

## Decisions from Dan's level ratings (Q2, 2026-12-01)

- Slide end-sweep: keep it as it is (the last grains drain when you slide a pot along the top). No auto sweep.
- Belt: show 3 rows of pots, so the player can see which colours are coming (Dan's suggestion). Every level must
  have at least one usable pot visible at the start.
- Tilt: add the bottom-left and bottom-right sand corners the other modes have; jars start in the middle, not the left.
- Pictures: drop the dirt strips that appear at the bottom of some levels.
- Easy levels are fine. Peaceful beats clever; don't re-roll a level just because the bots find it trivial.

### Level intro (Dan, 2026-12-20/21)
Every painting opens with a museum wall plaque (artist, nationality and dates, title and year, medium, museum; one
museum-style card in every world). Everything else is greyed and blurred and nothing else takes a tap. The player
taps: the artwork fades in, the rest comes into focus but stays grey. Tap again: the artwork softens into sand and
the colour comes back. After 20 s on either step, a quiet "Tap to continue" shows. A level shows its intro each time
it opens until a move is made in it (then a restart goes straight to the sand, this launch).

Revised (Dan, 2026-12-21 afternoon): the painting shows in the picture's place and its plaque hangs on a little nail
where the jars go (centred, centred text, no grey or blur, no small label on the painting). One tap: the plaque
swings off its nail and drops away, the painting crumbles top-down into grains that fall into the sand, and the
belt/trays rise in while each jar hops in, one after another (about 2 s). "Tap to continue" after 20 s.

Revised (Dan, 2026-12-25): the plaque is swiped off (N23). After 5 s with no try, "Swipe the sign away" fades in
under it and the sign gives a small swing on its own (again every 6 s; none with Reduce Motion); right after a try
that didn't knock it off, the words show at once.
