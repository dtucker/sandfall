# N17 audit: every QUALITY.md item

Status per item: **Pass** (with the evidence), **Fix** (Claude, this session; ticked off below as it lands),
**Dan** (only a real device can judge; listed in WAITING-ON-DAN.md), **Later** (with the session it belongs to).
Session log evidence is cited by session id (LOG.md) and CI run.

## 1. Feel and speed

| Item | Status | Evidence / plan |
| --- | --- | --- |
| 120 fps ProMotion, 60 others; full drain drops no frames | Dan | N7: 120 Hz display link, CADisableMinimumFrameDurationOnPhone, game 1-2 ms + draw 1-2 ms a frame in the simulator. Needs the `-overlay` numbers from his phone. |
| Cold launch < 1 s, no blank flash | Dan + Fix | Launch colour = the title's page colour (N16). Fix: launch timing measured in a UI test (XCTApplicationLaunchMetric) for a simulator baseline; the real number is Dan's iPhone. |
| Pot follows the finger, settles with a spring | Pass (feel: Dan) | N4/N8: drag follows per touch event, snap glide = the web's snapAnim; land squash. Dan played it Dec 3 without complaint about drag. |
| Every touch answers within a frame, haptic where iOS would | Pass (feel: Dan) | N8: tap/drag feedback on touch; haptics Gentle/Strong. Open from N8: one dropped belt tap on the SE simulator; watch for it on Dan's phone. |
| Sand as good as web at rest, better in motion | Pass | N6 cell-for-cell shade hashes vs web on 21 levels x 4 sizes; N7 lit grains, sheen. |
| Sound and haptics never annoying in 20 minutes | Dan | Gentle default after his Dec 3 note; pour/tilt sounds added Dec 4. |

## 2. Behaves like iOS

| Item | Status | Evidence / plan |
| --- | --- | --- |
| No web view in the shipping app | Pass | `grep WebKit native/` finds nothing; the wrapper is a separate project. |
| Sheets swipe down; pushed screens swipe back from the edge | Fix | Sheets: system. Gallery/worlds/choose hide the nav bar, which turns off the edge swipe (N11 open item). Fix: keep the interactive pop gesture. |
| System components; 44 pt targets, pressed states, VoiceOver traits | Pass | Sheets, Form, toggles, Picker, ShareLink, Game Center are system; glass buttons `.large`; `PressStyle`; N13 VoiceOver labels. |
| Liquid Glass; solid with Reduce Transparency | Pass | Header, tools and win card use system `.glass` / `glassEffect`, which iOS makes opaque under Reduce Transparency. |
| Gallery-to-level zoom and back | Pass (feel: Dan) | N11 `navigationTransition(.zoom)`; Dan's jitter notes fixed Dec 3. |
| Status bar, Dynamic Island, home indicator | Pass | Reviewed in every session's screenshots at 4 sizes; level screens follow light/dark (N12). |
| Silent switch, other audio, Low Power | Pass (Dan's call) + Dan | Dan chose sound in Silent mode (Dec 3): `.playback` + mixWithOthers keeps Music playing. QUALITY text updated to his decision. Low Power: display link may drop to 60, the game steps at a fixed 60 Hz so play is unchanged; feel on device: Dan. |
| Pauses on a call, Control Center, app switch; resumes after termination | Fix | Today only the sound stops (`quiet()`); the sand keeps falling while Control Center is down. Fix: freeze the game whenever the scene isn't active. Termination: reopen the level that was open (from its start; a mid-level board isn't saved). Exact mid-level restore needs the dice state saved: Later (N19) if Dan cares. |

## 3. Accessibility: Pass (N13; ticked)

Open stretch: VoiceOver play for slide and blocks levels (Later, N19 or after release).

## 4. Looks right everywhere

| Item | Status | Evidence / plan |
| --- | --- | --- |
| Screenshots of every screen at SE, 16, Pro Max, iPad 11" and 13" (portrait + landscape) | Fix | Every screen reviewed at SE/16/Pro Max/iPad 13" (N9-N16). Missing: iPad 11" in CI, iPad 13" landscape level. Fix: add the 11" simulator and a landscape pass to `IPadTests`. |
| All 36 worlds on a sheet before each TestFlight build | Pass for now | N12 sheets (run 47075717407). Rerun in N18 before the build (ThemeSheetTests). |
| Pictures match the web cell for cell | Pass | N6 `BoardLayoutTests`: shade hash of every grain on 21 levels x 4 sizes. |
| No clipped text, placeholder text, misaligned edges | Fix | Known: phone gallery opens with the top row's labels under the header (N16); App Store win shot shows the "Move a pot" pill behind the card (N16); tilt badge symbol reads as a bar (N11). |
| Header pinned the same on every level; board at the bottom | Pass | N9 `LevelHeader` 62 pt fixed; board bottom-anchored (N6). |

## 5. Correct

| Item | Status | Evidence / plan |
| --- | --- | --- |
| All 2,556 levels replay to a win in Swift on every engine change | Pass | engine.yml: 2,178 main + 378 bonus (126 replayed) golden fixtures; runs on every push touching SandfallKit. |
| Deterministic | Pass | mulberry32 port checked against JS (N3); fixtures replay hash for hash. |
| No crash in an automated run of 300 levels | Fix | Engine replays cover the rules; not the app's drawing. Fix: `AllLevelsTests` builds every level's scene, layout and chrome drawing at phone and iPad sizes (all 2,556, headless), plus BoardMotionTests' three full plays. TestFlight crash reports: N19. |
| Wrapper-app players keep progress | Pass | N10 `SaveStoreTests` (wrapper save layout 2, iCloud-only copy, two-device merge). |

## 6. Respect

| Item | Status | Evidence / plan |
| --- | --- | --- |
| No ads/tracking/accounts/network except Apple's; Data Not Collected | Pass + Fix | `PrivacyInfo.xcprivacy`: no tracking, no collected data, UserDefaults CA92.1. No URLSession in the app. Fix: check the widget target has a manifest too, and that the debug-only autoplay data doesn't ship in Release. |
| One price; review prompt per N16b | Pass | N16b. |
| No timers, streaks or guilt | Pass | Tilt seconds counter removed (N9); no streaks anywhere. |
| Listing says how pictures were made | Later | N18/N20 App Store text (appstore/README.md). |

## 7. Details people write about

| Item | Status | Evidence / plan |
| --- | --- | --- |
| Home Screen widget | Pass (device: Dan) | N14; needs the paid account's App Group to show on his phone. Fix (small): pour/tilt wins update it too. |
| Share a picture as a video; save to Photos | Pass (device: Dan) | N14 `KeepsakeTests`. |
| App icon, dark + tinted | Pass (device: Dan) | Dan's J4 icon (Dec 1) in Assets.xcassets; `AppIconTests`. N16's rebuilt icon reverted. |
| iPad big board, keyboard, pointer | Pass | N15 (ticked). |
| 20-second screen recording | Later | N20 (pitch). Can be made from a CI simulator recording; Dan picks. |

## Fix list (in order) and progress

1. [x] Freeze the game whenever the app isn't active (main + bonus); reopen the open level after termination
   (`@SceneStorage`, `AppModel.reopen`; `LifecycleTests`).
2. [x] Release builds leave out debug-only data (`EXCLUDED_SOURCE_FILE_NAMES: autoplay.json`); widget privacy manifest.
3. [x] Pushed screens keep the edge swipe back (`Platform/EdgeSwipe.swift`; `LifecycleTests.testEdgeSwipeBack`).
4. [x] Gallery scrolls by whole rows (the row above yours under the header); the debug win card hides the "Move a
   pot" pill; tilt badge is SF Symbol `angle`.
5. [x] `AllLevelsTests`: every level built, run a quarter second and drawn, at phone and iPad sizes.
6. [-] Pour/tilt wins update the widget: dropped. A pour picture is whatever the player poured, so the widget keeps
   the last finished main picture (its counts catch up on the next main win).
7. [x] CI: a device whose simulator can't be found, launched or read gets one more try on a fresh simulator; the
   screenshot env vars are now exported (they never were; screenshots came only from the fallback). iPad 11" run
   on demand (`devices` input), not in the default four, to keep full runs under the time limit.
8. [x] Launch-time baseline (`LifecycleTests.testLaunchTime`).
