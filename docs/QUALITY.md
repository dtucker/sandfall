# The polish bar

The goal: an iPhone game that John Gruber or Marco Arment would hold up as an example of a well-made native app.
The games they praise (Threes, Good Sudoku, The Iconfactory's Ollie's Arcade) aren't new ideas; they win on feel,
detail and respect for the player. Every item below is checkable. A session isn't done until its items pass.

Background research: Dan's Claude Doc "Sandfall: going truly native" (link in `PLAN.md`).

Item-by-item status, evidence and the reason for every open box: `AUDIT-N17.md`.

## 1. Feel and speed

- [ ] The board draws at the screen's full rate: 120 fps on ProMotion iPhones, 60 on others. A full drain on an
      iPhone 13-class phone drops no frames (debug frame-time overlay, Dan checks on device).
- [ ] Cold launch to a usable title screen in under 1 second on an iPhone 13. No white or blank flash, ever.
- [ ] A pot follows the finger with no visible lag and settles with a spring, never a linear slide.
- [ ] Every touch that changes something answers within one frame: visually, and with a haptic where iOS would give one.
- [ ] The sand looks at least as good as the web version at rest (same pictures, same crisp grains) and better in
      motion (lit grains, smooth falling, no flicker).
- [ ] Sound and haptics follow the sand flow and never get annoying in a 20-minute session (Dan's judgement).

## 2. Behaves like iOS

- [x] No web view anywhere in the shipping app. (N17: no WebKit in native/.)
- [x] Sheets swipe down to dismiss; pushed screens swipe back from the left edge; nothing traps the user. (N17)
- [ ] System components where they exist (sheets, menus, toggles, share sheet, Game Center). Custom controls behave
      like system ones: 44 pt touch targets, pressed states, VoiceOver traits.
- [x] iOS 26 design: Liquid Glass on buttons and bars floating over the art. With Reduce Transparency on, glass
      becomes solid. (System `.glass`, which iOS makes opaque.)
- [ ] Gallery to level is a zoom: the picture grows out of its frame, and shrinks back into it when you finish.
- [ ] Status bar and home indicator correct on every screen; nothing under the Dynamic Island; board above the
      home indicator.
- [ ] Plays in Silent mode at the phone's volume with the in-game Sound switch to turn it off (Dan, 2026-12-03),
      mixes with other audio (doesn't stop Music), and Low Power Mode (still smooth, may drop to 60).
- [ ] Pauses cleanly on a call, Control Center or app switch, and resumes exactly where it was, even after iOS
      terminates the app in the background.

## 3. Accessibility

- [x] Larger Text (Dynamic Type) up to the largest accessibility size: all text outside the board scales, nothing
      clips or overlaps. (N13: screens scroll; pinned headers grow to a cap: gallery xxxLarge, level HUD xLarge.)
- [x] Bold Text, Increase Contrast honoured. (N13: themed faces one weight heavier; muted text near full contrast.)
- [x] Reduce Motion: zooms become crossfades; pulses stop; the sand still falls (it's the game). (N13: no zoom, no
      pulse, still hint box, no shake; also an in-game switch.)
- [x] Differentiate Without Color turns on the colour patterns automatically (the in-game toggle stays too).
- [x] VoiceOver: every screen and every gallery frame is navigable and labelled ("Picture 12, Snail, finished").
      Jars and pots on the board have labels ("Red jar, half full"). Stretch goal: a level is playable with
      VoiceOver actions. (N13: jars and pots labelled; belt levels playable by double-tapping a line's front jar;
      slide and blocks levels not yet playable by VoiceOver alone.)

## 4. Looks right everywhere

- [ ] Screenshots reviewed for every screen at iPhone SE (375x667), iPhone 16 (393x852), Pro Max (440x956),
      iPad 11" and iPad 13" (portrait and landscape).
- [x] All 36 worlds reviewed on a screenshot sheet (title, gallery, one level, win) before each TestFlight build.
      (Last: 2026-12-17, app CI 50147986164, museum build 1.0 (3).)
- [x] Pictures match the web version cell for cell (automated image diff on sample levels). (N6 BoardLayoutTests.)
- [ ] No clipped text, no placeholder text, no misaligned edges (things that should line up do, to the point).
- [x] Header pinned to the top in the same place on every level; the board anchored to the bottom.

## 5. Correct

- [x] All 2,556 levels replay their recorded solutions to a win in the Swift engine, on every engine change (CI).
- [x] The engine is deterministic: same moves, same result, on every device.
- [ ] No crash in an automated run of 300 levels (UI test), and none in TestFlight crash reports at release.
- [x] Web-version players (wrapper app) keep their progress when the native app replaces it. (N10)

## 6. Respect

- [ ] No ads, no tracking, no accounts, no network calls except Apple's (Game Center, iCloud). Privacy manifest:
      Data Not Collected.
- [ ] One price, everything included. No nagging for reviews: only iOS's own prompt, on a win card once 8 pictures
      are finished, at most once per version (Dan, 2026-12-03; N16b).
- [x] No timers, streaks or guilt. The game stays calm.
- [x] Erase Progress in Settings (the privacy page promises it): here and in iCloud, settings kept (N19, 2026-12-17).
- [ ] The listing says honestly where the pictures come from: public-domain artworks from museums (each credited in
      the game), turned into sand pictures in code. No image generator. (Was "drawn in code" before M1-M8.)

## 7. The details people write about

- [ ] Home Screen widget (latest finished picture / world progress).
- [ ] Share a finished picture as a short video of it draining into its jars; save to Photos.
- [ ] Dan's icon (J4, Dec 1) with dark and tinted versions. An Icon Composer glass version only if Dan asks for one
      and approves how it looks (N16 rebuilt it from an outdated note and was reverted, 2026-12-04).
- [x] iPad: big board, wide gallery, keyboard shortcuts (undo Cmd-Z, restart Cmd-R, pause Cmd-P, next Cmd-Return, gallery Cmd-G), pointer hover. (N15; on-device feel pending.)
- [ ] A 20-second screen recording of the first minute that makes someone want to play.
