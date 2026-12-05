# Sandfall native app

## Run it on your iPhone (Dan)

1. Get the code: `git clone https://github.com/dtucker/sandfall.git` the first time (later: `git pull` inside it),
   or download it from the repo page (Code > Download ZIP). Open `native/Sandfall.xcodeproj` in Xcode 26.
2. Xcode > Settings > Accounts: your Apple Account should show the paid team (Individual).
3. The Team is set to your paid team (3P957J84L7, in `project.yml`), so pulls don't reset it. Game Center, iCloud
   and the widget's shared folder are on in every build now. The first Run with them, Xcode registers them for the
   app in your developer account by itself (Signing & Capabilities may show "Registering..." for a moment).
4. Plug in your iPhone (or pick it from the device menu at the top), press Run (Cmd-R).

Without arguments it opens on the title screen: Continue goes to the gallery and your next picture.

### Watch a board play itself (N7 smoothness check)

Product > Scheme > Edit Scheme > Run > Arguments, add these three under "Arguments Passed On Launch":

    -board 389
    -autoplay
    -overlay

Run it on the phone. The board plays itself (the moves a bot found), and the strip at the top shows frames per
second, the slowest frame, frames that missed their slot, and how long the game and the drawing take per frame.
On an iPhone with ProMotion (Pro models) it should read about 120 fps; others 60. Other boards to try: `1` (slide),
`2` (blocks), `2555` (a late belt level). Remove the arguments to get the normal home screen back.

### Play a level (N8 feel check)

Same place, just `-board <level>` (no `-autoplay`): `0` belt, `1` slide, `2` blocks, `8` pour, `26` tilt, or any
level number 0-2555. Tap a line's front jar; drag jars and pots; on pour, hold to pour; on tilt, lean the phone or
hold left/right. The win card's Next level, or the gallery, takes you on from there.
The bundle id is `com.tucker.sandfall`, the same as the wrapper app, so if that is on your phone this replaces the
wrapper there. Its saves live in iCloud, so nothing is lost; to keep both, change the bundle id locally
and don't commit it.

## For Claude

- `project.yml` is the source of truth (XcodeGen). CI (`app.yml`) regenerates `Sandfall.xcodeproj` and commits it.
- `SandfallKit/` has no UI code and builds on Linux (`engine.yml`).
- `ci/sims.py` makes the four screenshot simulators; `ci/fetchshots.sh <run>` pulls screenshots from a run's log.

## The app icon

`Sandfall/Resources/Assets.xcassets/AppIcon.appiconset`: your pick from Dec 1 (J4), with its dark and tinted
versions, the same files as the wrapper app and the web version.

## TestFlight (N18, Dan)

TestFlight is Apple's beta app: you install the uploaded build from it, and can invite up to 100 people with your
App Store Connect account (internal testers) without Apple's review.

1. **Check iCloud and Game Center first.** Pull, Run on your phone. On the title, Game Center's "Welcome back"
   banner should slide in (sign in under Settings > Game Center if it doesn't). Finish a picture, delete the app,
   run it again: your progress should come back from iCloud within a minute.
2. **Make the app's page.** In [App Store Connect](https://appstoreconnect.apple.com): Apps, +, New App. iOS; name
   **Jar Nouveau** (if App Store Connect says it's taken, tell Claude; the name can still change before release); language English (U.S.); bundle ID
   `com.tucker.sandfall`; SKU `sandfall-1`; full access. Nothing else is needed for TestFlight.
3. **Upload.** In Xcode, set the run destination to **Any iOS Device (arm64)**, then Product > Archive. When the
   Organizer opens: Distribute App > App Store Connect > Upload, and accept the defaults. Encryption is already
   answered in the app (it uses none), so no compliance question.
4. **Install it.** After 10-30 minutes the build appears under the app's TestFlight tab. Internal Testing > +, make
   a group (say "Family"), add yourself (and anyone else with access to your account). Install the TestFlight app on
   your phone and tap Install.
5. **What to Test** (paste into the build's "What to Test" box):

   > First build of Jar Nouveau. Play through a few worlds: belt, slide, blocks, pour and tilt levels. Check
   > that progress carries over between your devices, the Game Center welcome appears, and the Home Screen
   > widget shows your latest picture. Feedback: take a screenshot and tap Share Beta Feedback, or just tell Dan.

Game Center leaderboard and achievements: optional until release. The IDs and titles are in
`ios-wrapper/README.md` ("Game Center"); until they exist in App Store Connect the game simply doesn't report them.
