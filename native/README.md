# Sandfall native app

## Run it on your iPhone (Dan)

1. `git pull` in your clone (or download the repo zip), then open `native/Sandfall.xcodeproj` in Xcode 26.
2. Click the **Sandfall** project in the sidebar, then for each of the targets **Sandfall** and **SandfallWidget**:
   Signing & Capabilities, Team = your Apple Developer team. (Only needed once; Xcode remembers it on your Mac.)
3. Plug in your iPhone (or pick it from the device menu at the top), press Run (Cmd-R).

It shows a placeholder home screen for now; the game arrives session by session (see `docs/PLAN.md`).
The bundle id is `com.tucker.sandfall`, the same as the wrapper app, so if that is on your phone this replaces the
wrapper there. Its saves live in iCloud, so nothing is lost; to keep both, change the bundle id locally
and don't commit it.

## For Claude

- `project.yml` is the source of truth (XcodeGen). CI (`app.yml`) regenerates `Sandfall.xcodeproj` and commits it.
- `SandfallKit/` has no UI code and builds on Linux (`engine.yml`).
- `ci/sims.py` makes the four screenshot simulators; `ci/fetchshots.sh <run>` pulls screenshots from a run's log.
