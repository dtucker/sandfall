# Sandfall: iPhone app

A small native iPhone app that runs the game. The game itself lives in `Sandfall/Web/` as a
single page (`index.html`) plus its fonts. The Swift code around it adds what a website can't do:

- **Real haptics**: taps as pots click into cells, a bump when a jar fills, a "done" pattern when a picture finishes.
- **Feel the sand pour**: a soft continuous rumble (Core Haptics) that rises and falls with how much sand is flowing.
- **Tilt levels**: about one side level in four is a tilt level. Lean the phone to roll a jar under its colour. The app reads the motion sensor directly, with no permission prompt.
- **Game Center**: achievements for pictures and worlds finished, and a "Pictures finished" leaderboard. There's an Achievements button in Settings.
- **Share a finished picture**: a share button on the "Done" card sends a clean image of the sand picture to Messages, Photos and so on.
- **Screen stays awake** while the game is open.
- **iCloud backup of progress**: a reinstall or a new phone keeps your worlds. The newest save wins.
- **Status bar that suits each world**: white text on dark worlds, dark text on light ones. No iOS 26 blur.
- **Works offline**: every font is bundled, and nothing is loaded from the internet.
- Portrait only, iPhone only, launch screen in the game's paper colour, sound that respects the silent switch.

## 1. Open it and run it on your phone

1. Unzip, then open `Sandfall.xcodeproj` in Xcode 16 or newer.
2. Click the **Sandfall** project in the sidebar, then the **Sandfall** target, then **Signing & Capabilities**:
   - **Team**: pick your Apple Developer team.
   - **Bundle Identifier**: `com.tucker.sandfall`. Change it if you like; it has to be unique on the App Store.
3. Still in Signing & Capabilities, click **+ Capability** and add:
   - **iCloud**, then tick **Key-value storage**;
   - **Game Center**.
   The entitlement file already lists both, so this just switches them on for your team.
4. Plug in your iPhone (or pick it from the device menu), then press **Run**.

Things to try on the phone:
- Pick up a pot and drag it. You should feel a light tick at each cell.
- Open a dark world (for example Big City). The clock and battery should turn white.
- Finish a level, quit the app, then reopen it. Your progress should still be there.
- Play a level and feel the soft rumble while sand pours into a jar.
- Open a tilt level (the phone-tilting badge on the map). Lean the phone left and right.
- Finish a level and tap the share button at the top right of the "Done" card.

While running from Xcode, Safari's **Develop** menu on your Mac can inspect the game page, which is
handy for debugging.

## 2. Set up the App Store listing

You need an [Apple Developer Program](https://developer.apple.com/programs/) membership ($99 a year).

1. **Reserve the name.** In [App Store Connect](https://appstoreconnect.apple.com), go to **Apps**, then **+**, then **New App**.
   Choose iOS, enter the name, pick the bundle ID from step 1, and type any SKU (for example `sandfall-1`).
2. **Privacy and support pages.**
   - Open `site/privacy/index.html` and `site/support/index.html` and replace `YOUR-EMAIL-HERE` with your support email.
   - Drag the whole `site` folder onto Netlify Drop. The game stays at `/`, and the pages are at `/privacy/` and `/support/`.
   - Put those two URLs in App Store Connect: **Privacy Policy URL** under App Privacy, and **Support URL** under the version.
3. **App Privacy**: choose **"Data Not Collected"**. That's true: no analytics, no ads, no accounts. The iCloud save is in the player's own iCloud account.
4. **Age rating**: answer "None" to everything, which gives 4+.
5. **Category**: Games, Puzzle. Secondary: Games, Casual.
6. **Screenshots**: upload the five PNGs from `AppStore-Screenshots` to the **6.9" iPhone** slot. App Store Connect scales them for smaller phones.
7. **Price**: your call (free, paid, or free with an unlock later).
8. **Game Center**: in your app's page, open **Services**, then **Game Center**, and add these. The IDs must match exactly.
   - Leaderboard, Classic, "Most recent or best score: Best", sort High to Low: `sandfall.pictures` ("Pictures finished")
   - Achievements (10 points each is fine):

     | ID | Title | Description |
     |---|---|---|
     | `sandfall.pictures.1` | First Pour | Finish your first picture. |
     | `sandfall.pictures.25` | Getting Sandy | Finish 25 pictures. |
     | `sandfall.pictures.100` | Hourglass | Finish 100 pictures. |
     | `sandfall.pictures.500` | Dune Maker | Finish 500 pictures. |
     | `sandfall.pictures.1000` | Desert Collector | Finish 1,000 pictures. |
     | `sandfall.pictures.all` | Every Grain | Finish every picture in the game. |
     | `sandfall.worlds.1` | World Traveller | Finish a whole world. |
     | `sandfall.worlds.5` | Gallery Tour | Finish 5 worlds. |
     | `sandfall.worlds.12` | Art History | Finish 12 worlds. |
     | `sandfall.worlds.all` | The Whole Museum | Finish all 36 worlds. |

   Each achievement also needs an image: use the matching 512×512 PNG in `GameCenter-Achievement-Images` (named by ID). Until these exist in App Store Connect, the game simply doesn't report anything.

## 3. Build, test, submit

1. In Xcode, choose **Any iOS Device (arm64)** as the destination, then **Product > Archive**.
2. In the Organizer window that opens: **Distribute App**, then **App Store Connect**, then **Upload**.
3. The build shows up under **TestFlight** after a few minutes. Install it with the TestFlight app and play a few worlds on a real phone.
4. When it looks right: in App Store Connect, add the build to version 1.0, fill in the text below, and click **Add for Review**.

Before each new upload, raise **Build** (`CURRENT_PROJECT_VERSION`) by one. Raise **Version** (`MARKETING_VERSION`) for each public release.

## Draft listing text

**Name** (30 max): Sandfall. If you pick a new name, change **Display Name** on the target's General tab too.

**Subtitle** (30 max): `Drain the art. Fill the jars.`

**Promotional text** (170 max):
> Every level is a picture made of sand. Drain it into matching jars across 36 worlds of famous art styles, from Bauhaus to Art Deco.

**Description:**
> Every level in Sandfall is a picture made of sand: a ladybug, a skyline, a swing set on a summer day.
> Line up jars and slide pots beneath it so each colour drains into a jar of its own. Fill every jar to finish the picture.
>
> • 36 worlds, each drawn in a famous art style: Bauhaus, Art Deco, Ukiyo-e, Pop Art, Memphis and more
> • Over 2,500 hand-built levels with belts, sliding pots, block trays, plus bonus pour and tilt levels
> • Fill a gallery wall for every world, then pick where to go next
> • A shelf of jars fills up as you play, showing how far you've come
> • Relaxing sand physics, gentle sound and satisfying haptics
> • Colour patterns for colour-blind players, plus reduced motion
> • No ads, no accounts, no tracking. Your progress syncs with iCloud.

**Keywords** (100 max, comma-separated, no spaces):
`sand,puzzle,art,jar,colour,color,sort,pour,relaxing,bauhaus,picture,drain,match,cozy,brain,calm`

## Updating the game later

Replace the contents of `Sandfall/Web/` with a new build (ask Claude to rebuild the app's web folder).
Xcode picks up the new files automatically, because the `Sandfall` folder is synced with the project.
