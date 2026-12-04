# Waiting on Dan

Everything Dan has put off or that only he can do. Claude lists every open item, briefly, at the end of every
session's closing message (Dan asked for this on 2026-12-02). Tick items off here when Dan confirms them.

| Item | Why it matters | What to do | Since |
| --- | --- | --- | --- |
| His paid Apple Team ID | Signing with his paid team in every build, so Game Center + iCloud can be on in Debug too (N10 follow-up, N18 prerequisite) | developer.apple.com/account, Membership details, Team ID (10 characters; not a secret) | 2026-12-03 |
| iCloud + Game Center on his iPhone | N10's device check: progress saves to iCloud, Game Center signs in | After the Team ID change: run from Xcode, finish a level, check Settings > Game Center | 2026-12-03 |
| Smoothness check on his iPhone | N7 can't be marked done without it | `native/README.md`, "Watch a board play itself": run `-board 389 -autoplay -overlay` (also `1`, `2`), report feel + overlay numbers | 2026-12-02 |
| Play ~10 levels on his iPhone | N8 can't be marked done without it: how touch, sounds and the sand rumble feel against the wrapper app | Same Xcode setup; Arguments `-board 0` (belt), `1` (slide), `2` (blocks), `8` (pour), `26` (tilt), or any level number, without `-autoplay` | 2026-12-02 |
| Support email for the App Store pages | Needed before any App Store submission; Settings' Send feedback row (N16b, built) appears once it's set | Tell Claude which address to use (replaces `YOUR-EMAIL-HERE` in `ios-wrapper/site/`; also where in-app Send feedback goes, N16b) | 2026-11-30 |
| Try the gallery and the zoom on his iPhone | N11's last check: the zoom from a picture into its level and back, and whether tapping straight into a level (no level card) feels right | Same Xcode run as the checks above, without `-board`: Continue, tap a picture, Gallery | 2026-12-03 |
| Review the 36-world sheets | N12's last check: every world's title, gallery and win in the native app | Look over the four "Sandfall worlds" images from the N12 message; name any world that looks off | 2026-12-03 |
| Share a keepsake video, then add the widget | N14's device checks: the video plays in Messages and saves to Photos; the Home Screen widget shows the latest picture | Finish any level, tap the share button on the win card, send it to yourself and tap Save Video. The widget needs the paid account (App Group), so add it after the Team ID change: long-press the Home Screen, +, Sandfall | 2026-12-03 |
| Try it on an iPad (optional) | N15's last check: the bigger board, landscape, ⌘ shortcuts (⌘Z ⌘P ⌘R ⌘G ⌘↩) and the pointer outline on jars | If he has an iPad: run from Xcode with the iPad selected, hold ⌘ to see the shortcuts | 2026-12-04 |
| Two quick N17 checks on his iPhone | QUALITY 1 and 2 can only be judged on a phone: launch under a second, and the game stopping for Control Center | After the next pull and Xcode run: launch from the Home Screen (does the title appear at once, no blank flash?); mid-level, pull down Control Center (the sand should stop) | 2026-12-04 |
| Look at the new app icon | N16: the Liquid Glass icon (jar of sunset sand on purple) on his Home Screen, in light, dark and tinted | Pull, run from Xcode, look at the Home Screen. To tweak: open native/Sandfall/AppIcon.icon in Icon Composer | 2026-12-04 |

Apple Developer Program (paid): paid on 2026-12-03, enrollment showing "Pending" (Apple says up to 48 h). The Team ID
and the iCloud + Game Center check wait for it to go active.

Done: rating ask style, (b) Apple's prompt directly (2026-12-03). First run of the native app on his iPhone (2026-12-03; free Personal Team 3P957J84L7, set in project.yml).
Dropped: playing the latest web build (Dan, 2026-12-03: focus on the native app).
