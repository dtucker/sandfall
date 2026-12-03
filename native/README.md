# Sandfall native app

## Run it on your iPhone (Dan)

1. `git pull` in your clone (or download the repo zip), then open `native/Sandfall.xcodeproj` in Xcode 26.
2. Xcode > Settings > Accounts: add your Apple Account if it isn't there. A free account is fine for now.
3. Click the **Sandfall** project in the sidebar, then for each of the targets **Sandfall** and **SandfallWidget**:
   Signing & Capabilities, Team = "Your Name (Personal Team)". If Xcode says the bundle id is taken, add `.dev` to the
   end of both bundle ids locally (`com.tucker.sandfall.dev`, `com.tucker.sandfall.dev.widget`).
4. Plug in your iPhone (or pick it from the device menu at the top), press Run (Cmd-R). The first time, the phone
   asks you to trust the developer: Settings > General > VPN & Device Management.

With the free Personal Team the app runs for 7 days, then needs another Run from Xcode. Game Center and iCloud are
switched off in Debug builds until you have the paid account (they're only in Release builds for now).

It shows a placeholder home screen for now; the game arrives session by session (see `docs/PLAN.md`).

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
hold left/right. There's no header, pause or win card yet (N9): to change level, change the argument.
The bundle id is `com.tucker.sandfall`, the same as the wrapper app, so if that is on your phone this replaces the
wrapper there. Its saves live in iCloud, so nothing is lost; to keep both, change the bundle id locally
and don't commit it.

## For Claude

- `project.yml` is the source of truth (XcodeGen). CI (`app.yml`) regenerates `Sandfall.xcodeproj` and commits it.
- `SandfallKit/` has no UI code and builds on Linux (`engine.yml`).
- `ci/sims.py` makes the four screenshot simulators; `ci/fetchshots.sh <run>` pulls screenshots from a run's log.
