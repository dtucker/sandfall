# Sandfall native: the plan

**Goal:** replace the web-in-a-wrapper app with a fully native iPhone game (Swift, SwiftUI, Metal) that meets every
item in `QUALITY.md`, ships on the App Store, and is good enough to pitch to Apple writers.

- Dan's plan doc (Claude Doc, his view of this file): https://claude.ai/artifact/Q12hFca4wB5wGgyJ98bG8k
- Research behind it: https://claude.ai/artifact/Y2GUwZLKRHi7DX2BCqjZtp
- Estimates are Claude usage at API rates, assuming a fresh session each time. Total: about $420-820
  (Phase 0 level quality $105-205, then the native app $315-615).
- Order: N0, then Phase 0 (Q1-Q5, Dan's priority: better levels first), then N1 onward.

Status values: `Not started`, `In progress`, `Blocked on Dan`, `Done`. Update the row when a session starts and ends.

## Tracker

| Id | Session | Phase | Status | Dan's part | Est. usage |
| --- | --- | --- | --- | --- | --- |
| N0 | Home base: repo, docs, plan | Setup | Done | Connect GitHub to Claude; create the repo | $5-10 |
| Q1 | Level scoring tools: fun + looks | 0 Levels | Done | none | $25-45 |
| Q2 | Calibrate with Dan, set thresholds, fix list | 0 Levels | Done | Rate 30 levels (about 20 min) | $10-20 |
| Q3 | Fix fun: Dan's mode changes (belt 3 rows, pour, tilt), start-pot audit, re-roll weak puzzles | 0 Levels | Done | Play the new web build | $25-45 |
| Q4 | Fix looks: redraw ~530 pictures (richness < 25), drop dirt strips | 0 Levels | Done (517 redrawn) | Review before/after sheets | $150-250 (4-6 sessions) |
| Q5 | Re-score all, final checks, ship web build | 0 Levels | Done (phone play pending) | Play on phone | $10-20 |
| N1 | Native project skeleton + CI | 1 Board | Done (phone run pending) | Confirm iOS 26 minimum | $15-30 |
| N2 | Export levels, pictures, themes, golden fixtures | 1 Board | Done | none | $20-40 |
| N3 | Engine: sand core + belt mode | 1 Board | Done | none | $25-45 |
| N4 | Engine: slide + blocks modes | 1 Board | Done | none | $25-45 |
| N5 | Engine: pour + tilt + undo; all 2,556 replay | 1 Board | Done | none | $20-40 |
| N6 | Board renderer: still picture, jars, pots | 1 Board | Done | none | $25-50 |
| N7 | Board renderer: motion at 120 Hz | 1 Board | Done (Dan, 2026-12-04: really smooth) | Run a build on his iPhone, report smoothness | $25-50 |
| N7b | Pour + tilt bonus boards (drawing, motion) | 1 Board | Done | none | $15-30 |
| N8 | Touch, haptics, tilt, sound | 1 Board | Done (Dan played 10+ levels, 2026-12-04) | Play 10 levels on device, say how it feels | $15-30 |
| N9 | Level screen: header, pause, win, hints | 2 Screens | Done | none | $15-30 |
| N10 | Progress, saves, migration, Game Center | 2 Screens | Done (device check waits for paid account) | Paid developer account (to test iCloud + Game Center on device) | $10-20 |
| N11 | Title, gallery, world picker, zoom transition | 2 Screens | Done (zoom feel on device pending) | Try the gallery on device | $20-40 |
| N12 | The 36 world themes | 2 Screens | Done (Dan's review of the sheets pending) | Review the world sheet | $15-30 |
| N13 | Settings + accessibility | 3 Details | Done | none | $10-20 |
| N14 | Keepsake video, Photos, widget | 3 Details | Done (device checks pending) | Share a video from his iPhone; widget once the paid account is active | $15-25 |
| N15 | iPad layout, keyboard, pointer | 3 Details | Done (iPad device try optional) | Try on iPad if he has one | $10-20 |
| N16 | Glass app icon, launch, App Store art | 3 Details | Done (icon look on device pending) | Look at the icon on his phone; Icon Composer only if he wants changes | $5-10 |
| N16b | Rating prompt + Send feedback | 3 Details | Done (rows show once the email + App Store ID are set) | Pick the support email | $5-10 |
| N17 | Polish pass 1: full review, performance, bugs | 3 Details | Done (device checks with Dan; see AUDIT-N17.md) | Play for a week, send notes | $15-30 |
| N18 | TestFlight beta | 4 Launch | Done (2026-12-07: build 1.0 (1) installed from TestFlight) | Archive + upload in Xcode, invite testers | $5-10 |
| N19 | Beta fixes + polish pass 2 | 4 Launch | In progress (Erase Progress done; 36-world sheet clean; one level per artwork + ease order done 2026-12-19; waiting on Dan's notes and the new-made pictures answer); tilt intro fixed 2026-12-22; six poster worlds (42 worlds, 1,867 levels) on branch n22-posters 2026-12-22 | Forward tester feedback | $15-30 |
| N20 | Release + pitch | 4 Launch | Not started | Submit for review, send the pitch emails | $5-10 |
| M1 | Museum art: sourcing + conversion tools; pilot world (Pointillism) | 5 Museum art | Done (36 worlds x 71 picks in art/museum/picks; see LOG 2026-12-15) | Review the pilot sheet, play it | $20-40 |
| M1b | Worlds of any size (12+ levels each, more worlds): web lab, native engine, progress, gallery, Game Center | 5 Museum art | Done (in code, every world 71; app CI: build + all unit and screen tests pass) | Decide what happens to TestFlight progress | $25-50 |
| M2 | Museum art: worlds batch 1 (Japanese worlds: Ukiyo-e landscapes, birds and flowers, surimono, Rinpa, stencils, Japonisme) | 5 Museum art | Done (36 worlds x 71 picks in art/museum/picks; see LOG 2026-12-15) | Review sheets | $25-50 |
| M3 | Museum art: worlds batch 2 (ancient + medieval: Egypt, Greek vases, mosaics, manuscripts, bestiaries, stained glass, tapestry) | 5 Museum art | Done (36 worlds x 71 picks in art/museum/picks; see LOG 2026-12-15) | Review sheets | $25-50 |
| M4 | Museum art: worlds batch 3 (Islamic tiles, Persian, Indian, blue-and-white, Andean, Chinese New Year prints) | 5 Museum art | Done (36 worlds x 71 picks in art/museum/picks; see LOG 2026-12-15) | Review sheets | $25-50 |
| M5 | Museum art: worlds batch 4 (folk art, samplers, fraktur, picture books, natural history, Victorian, Arts and Crafts) | 5 Museum art | Done (36 worlds x 71 picks in art/museum/picks; see LOG 2026-12-15) | Review sheets | $25-50 |
| M6 | Museum art: worlds batch 5 (posters and modern: Post-Impressionism, Art Nouveau, Belle Epoque, Vienna Secession, Plakatstil, Expressionist woodcut, Art Deco, Constructivism, WPA) | 5 Museum art | Done (36 worlds x 71 picks in art/museum/picks; see LOG 2026-12-15) | Review sheets | $25-50 |
| M7 | World looks: names, order (Pointillism first), colours, fonts, posters for the new movements; Bauhaus menus | 5 Museum art | Done (36 looks; Dan reviewing names) | Approve the new looks (pictures first) | $20-40 |
| M8 | Puzzles re-checked for every new picture, artwork reveal + credits, native export, TestFlight build | 5 Museum art | Fun pass done; Bauhaus menus; no duplicate art (91 replaced); 743 pictures re-cropped inside margins; all fixtures and CI green (bar known flakes). Build 1.0 (3) ready for Dan to upload | Play the new build | $15-30 |

## Sessions in detail

Each session: goal, steps, done when, notes. "Done when" items are the checks; don't mark Done without them.

### N0 Home base (Nov 30, started in the long original chat)
- Goal: the project lives in one repo with docs good enough that a fresh session can carry on alone.
- Steps: curate the working files into `lab/`, `art/`, `ios-wrapper/`; write `CLAUDE.md` and `docs/`; Dan creates a
  private GitHub repo and attaches it; push; save a copy to Dan's Mac.
- Done when: repo pushed; a fresh session told only "Keep going on Sandfall" finds the repo and starts N1.

### Q1-Q5 Level quality
- Full spec, metrics, thresholds and session checks: `docs/LEVEL-QUALITY.md`.
- If GitHub still isn't connected when Q1 starts, work from Dan's Mac copy (`~/Downloads/Sandfall-project.zip`,
  via the device bridge) or ask Dan to attach the zip, and keep the LOG current so nothing is lost.

### N1 Native project skeleton + CI
- Goal: an empty but real native app that builds on CI, with screenshots Claude can look at.
- Steps:
  1. `native/project.yml` (XcodeGen): app target `Sandfall` (iOS 26, iPhone + iPad, portrait on iPhone), widget target
     placeholder, `SandfallKit` local package, unit and UI test targets. Bundle id `com.tucker.sandfall`.
  2. `SandfallKit` package with one passing test.
  3. CI `.github/workflows/engine.yml`: Linux, `swift test` in `native/SandfallKit` on every push.
  4. CI `.github/workflows/app.yml`: macOS, on demand (workflow_dispatch) and on pushes to `release/*`: install
     XcodeGen, generate, build, run UI tests on iPhone SE (3rd gen), iPhone 16, iPhone 16 Pro Max, iPad Pro 13";
     upload `screenshots/*.png` as an artifact.
  5. A UI test that launches the app and screenshots it.
  6. Try installing a Swift toolchain in Claude's workspace (swift.org tarball); if the network allows, note in
     CLAUDE.md that `swift test` runs locally.
- Done when: both workflows green; Claude has downloaded and looked at the four screenshots; Dan can open
  `native/Sandfall.xcodeproj` and run it on his phone.

### N2 Export levels, pictures, themes, golden fixtures
- Goal: everything the native app needs from the web version, as data, plus proof material for the port.
- Steps:
  1. `tools/export/levels.js` (uses the Node harness): for each of the 2,556 levels write its full starting state:
     mode, picture id, palette, jars/pots and their order or tray positions, blocks, salt-derived layout, bonus-level
     definitions. One JSON file per world in `native/Sandfall/Resources/Levels/`.
  2. Pictures: pack `art/hi_all.json.gz` into one binary per world (indexed colour, 192x192), with a palette table.
  3. Themes: per world, colours, fonts, and the title poster exported as PDF (render the SVG in Chromium) into
     `Resources/Themes/`. Copy theme fonts from `lab/fontwork/out` (check licences: Fontsource, all OFL).
  4. Golden fixtures: for every level, the solver's move list and a hash of the sand state after each move, from the
     JS engine (`tools/export/golden.js`). Find and document every source of randomness first (ARCHITECTURE.md).
  5. Document the schemas in `docs/DATA.md`.
- Done when: export is one command; re-running it gives byte-identical output; schemas documented; fixtures for all
  2,556 levels; JSON decodes in a SandfallKit test.

### N3 Engine: sand core + belt mode
- Goal: the sand simulation in Swift, matching the web version exactly, for belt levels.
- Steps: port grid, columns, falling, draining into jar openings (`openings`, `jarSpan`), jar fill, win check, the
  belt (queue, slot, loop), and the exact PRNG. Test: every belt level replays its golden moves with matching hashes.
- Done when: all 771 belt levels pass on CI Linux.

### N4 Engine: slide + blocks
- Goal: tray modes in Swift. Port pieces, sliding, block collisions, drag paths (`dragSlide`, `dragFree`).
- Done when: all 807 slide and 600 blocks levels pass golden replays.

### N5 Engine: pour + tilt + undo
- Goal: bonus modes and undo (200-step history, packed states). Tilt takes a lean angle input; pour as in `pourScene`.
- Done when: all 2,556 levels pass; undo round-trips tested; engine API documented in ARCHITECTURE.md.

### N6 Board renderer: still
- Goal: a Metal view that draws a level's starting state looking at least as good as the web: crisp grains with the
  calm texture and bevel (`crispGrains`), the funnel, jars, pots, tray, belt.
- Done when: CI screenshots of 20 sample levels (every mode, light and dark worlds) sit side by side with web
  screenshots (`lab/tlevel.js`) on a comparison sheet, and Claude finds no differences worse than the web.

### N7 Board renderer: motion at 120 Hz
- Goal: falling grains, draining, jars filling, pot movement; 120 Hz with interpolation; per-grain lighting.
- Steps: fixed 60 Hz sim + interpolated render; debug overlay with frame times (hidden behind a settings switch in
  debug builds); Instruments notes for Dan.
- Also from N6 (open items): sand inside jars and pots (export the web's `FILL` table so a jar fills to its real
  volume; grainy `potPattern` sand; the pots' row-by-row fill), the jar landing squash and pour wobble, grains in
  flight. (The pour and tilt boards moved to N7b.)

### N7b Pour + tilt bonus boards
- Goal: the two bonus scenes drawn and moving like the web (`pourScene` and the pour UI, the tilt pots, bumpers,
  lean), on the same renderer (Metal sand + Canvas chrome), driven by `PourBoard` / `TiltBoard`.
- Done when: pour and tilt samples screenshotted against the web (`tools/export/board.js` + `tools/compare/sheet.py`),
  and a full autoplay of each finishes in a headless test.
- Done when: Dan reports it's smooth on his iPhone, and the debug overlay shows no dropped frames over a full drain.

### N8 Touch, haptics, tilt, sound
- Goal: playing feels great. Drag with springs, snapping, cell-crossing ticks, jar-full bump, win pattern, sand
  rumble (reuse `ios-wrapper/Sandfall/Haptics.swift`), CoreMotion tilt (`Motion.swift`), a grain-level sand sound
  in AVAudioEngine following the flow.
- Done when: Dan has played 10 levels on device and says it feels better than the wrapper app.

### N9 Level screen
- Goal: SwiftUI around the board: header (gallery button, world + level name, undo, pause) in Liquid Glass; pause
  as a sheet (Resume, Restart, How to play, Settings, Back to gallery); win card (Next level primary, gallery,
  replay, share); first-of-kind hints.
- Done when: screenshots pass section 4 of QUALITY.md at all sizes; header in the same place on every level.

### N10 Progress, saves, migration, Game Center
- Goal: progress model in SandfallKit; iCloud key-value save using the web keys; first-launch import from the
  wrapper app's iCloud copy; Game Center reporting (reuse `GameCenter.swift`).
- Done when: unit tests cover migration from real web save samples; a wrapper-app save carries over in a simulator test.
- Before this session: Game Center + iCloud are Release-only (set in N1 so Dan's free Personal Team can sign Debug
  builds). Once Dan has the paid account, make them required: add `CODE_SIGN_ENTITLEMENTS` to Debug in
  `native/project.yml` (see the TODO there), and drop the Personal Team notes from `native/README.md`.

### N11 Title, gallery, world picker, zoom
- Goal: the screens outside the level. Title with the world poster and progress shelf; gallery grid (3 columns on
  phone, 5-6 on iPad) with finished/open/locked/next/bonus frames; world picker at a world's end; the zoom transition
  from a frame into its level and back into the frame on a win.
- Done when: the zoom is smooth on device (Dan) and screenshots pass at all sizes.

### N12 The 36 world themes
- Goal: each world's colours, type, poster and frame style in the native app, matching or bettering the web.
- Done when: a sheet of all 36 worlds (title, gallery, level, win) reviewed by Claude and by Dan.

### N13 Settings + accessibility
- Goal: settings as a native form (sound, haptics, colour patterns, Game Center); QUALITY.md section 3 complete.
- Done when: every item in section 3 checked, with screenshots at the largest text size.

### N14 Keepsake video, Photos, widget
- Goal: on a win, share a short video (about 4 s) of the picture draining into its jars, or save it to Photos;
  Home Screen widget with the latest finished picture and progress.
- Done when: the video plays in Messages; the widget renders in all sizes in screenshots.

### N15 iPad
- Goal: layouts for iPad (board larger, gallery wider), keyboard shortcuts, pointer hover, landscape on iPad.
- Done when: iPad screenshots pass section 4; shortcuts listed in the Cmd-key overlay.

### N16 Icon, launch, App Store art
- Goal: icon layers (glass jar, sand, background) prepared for Icon Composer; Dan assembles it (15 minutes);
  launch screen; new App Store screenshots from the native app (6.9" iPhone, 13" iPad).
- Done when: icon in the app with dark and tinted versions; screenshots in `appstore/`.

### N16b Rating prompt + Send feedback (added by Dan, 2026-12-03)
- Goal: the rating ask, done calmly. Decided by Dan (2026-12-03): option (b). After the player has finished a few
  pictures (around 8), on a win card and never mid-level, call Apple's own review prompt (`AppStore.requestReview`)
  directly, with no "Enjoying Sandfall?" question first. iOS decides whether to show it and shows it at most
  3 times a year; the app asks at most once per version.
- Send feedback: a "Send feedback" row in Settings that opens a Mail draft to the support email, with the app
  version, iOS version and device model filled in. Falls back to a mailto link or copying the address when Mail
  isn't set up. Also a "Rate Sandfall" row in Settings that opens the App Store review page.
- Fits the calm rule: no repeat nagging, no badges, nothing during play.
- Needs: the support email (already on the waiting list).
- Done when: the ask appears once after the threshold in a UI test, Mail draft opens with the details, screenshots
  at all sizes reviewed.

### N17 Polish pass 1
- Goal: go through QUALITY.md item by item; fix everything open; performance profile with Dan.
- Done when: every QUALITY.md box is ticked or has a written reason.

### N18 TestFlight
- Prerequisite: Dan's paid Apple Developer account (enrollment looped on Dec 1; he's retrying), and the N10 step
  above that makes Game Center + iCloud required in every build.
- Goal: first beta. Dan archives and uploads in Xcode (or CI does it, if Dan sets up an App Store Connect API key
  himself and adds it as a repo secret). Release notes and tester instructions.
- Done when: the build is on TestFlight and Dan has invited testers (including two or three Apple writers if he wants).

### N19 Beta fixes + polish pass 2
- Goal: fix what testers find; final 36-world review; crash-free.
- Done when: no open bugs above "nit"; QUALITY.md fully ticked.

### M1-M8 Museum art (Dec 14, Dan: the pictures look like poor AI art)
- Goal: every level picture is a real public-domain artwork (CC0 / no known restrictions) from a museum, turned into
  a 192x192 sand picture; every world is one art period or movement, never a single artist. Bauhaus is the menus'
  look only. World list and reasons: LOG 2026-12-14. Fallback: `art/archive/2026-12-14-before-museum/`.
- Tools: `art/museum/` (search the Art Institute of Chicago, the Met, Cleveland, Library of Congress, Getty; keep only
  works marked free to use; convert; rank; contact sheets). Each world's picks are recorded in
  `art/museum/picks/world-NN.json` (source, id, crop, credit) so any picture can be rebuilt or swapped.
- Picture rules (as before): 3-7 colours, CIEDE2000 >= 16 between any two, no colour under 1.5% or over 65%, reads at
  phone size. Claude reviews every world's sheet by eye before it goes in.
- Dec 14 evening (Dan): keep every world at 71 pictures after all; crop details from a world's best works to fill
  it. 36 worlds (list in LOG). The paragraph below is superseded.
- Dec 14 (Dan): worlds no longer need 71 levels. A world can be as small as 12 good pictures; add worlds so the
  total stays roughly 2,500. Supply survey: `art/museum/survey-out.json` (AIC + Cleveland; the Met and Library of
  Congress add more). Proposed 39-world list with sizes: LOG 2026-12-14 (M1). M1b makes world sizes variable
  everywhere before new pictures go in.
- Artwork reveal (Dan, Dec 14): each level opens on the real artwork (its square crop) with its credit (title,
  artist, date, museum), then dissolves grain by grain into the sand picture and play starts. Tap skips; Reduce
  Motion gets a plain crossfade. Needs each level's crop shipped with the app (about 384px JPEG, ~25 KB each, ~55 MB
  for ~2,300 levels): the art pipeline saves every pick's crop. This is also where the credits live.
- Done when: every level picture is museum art, `lab/finish.sh` prints `bad []`, bots win every level, native export
  and golden fixtures pass CI, and Dan has played the TestFlight build.

### N20 Release + pitch
- Listing draft: Claude Doc "Jar Nouveau: App Store listing" (https://claude.ai/artifact/HMSSNUR3wv8Hd5vjMU6QRX).
- Goal: App Store listing (text from `ios-wrapper/README.md`, refreshed), privacy, price; submit; a press page;
  pitch emails drafted for Dan to send (3 sentences, a video, a promo code, how the art was made).
- Done when: Dan has submitted and the pitch drafts are in his hands.

### Added 2026-12-23 (Dan)
| N23 | Hold to find | 4 Launch | Done 2026-12-23 (also: palette order in every world, swipe the plaque) | Press and hold a jar, pot or piece: the rest of the picture dims and that colour glows in the sand (haptic on lighting, fades on release; tap and drag unchanged). Taught once in world 1 on a level with close shades on purpose ("Hold a jar to find its colour"). All modes, web lab + native. Screenshots to Dan before it ships | $10-20 |

| N24 | Rooms and choose what's next | 4 Launch | Done 2026-12-24 (also: easier layouts for 140 work-heavy levels; N24b 12-25: one choice per third, hints fade after 3 views, sign hint at 5 s) | Choice of three after every painting, Gallery of rooms, favourite room, guided start | — |
