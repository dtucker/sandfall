# App Store screenshots

Made by `native/SandfallUITests/AppStoreTests.swift` on CI (`app.yml`, devices "iPhone 16 Pro Max" and
"iPad Pro 13-inch (M4)") and committed here at full size. Real screens, clean 9:41 status bar, no captions.

| Folder | App Store Connect slot | Size |
| --- | --- | --- |
| `iPhone16ProMax/` | 6.9" iPhone (smaller iPhones scale from it) | 1320 x 2868 |
| `iPadPro13inchM4/` | 13" iPad | 2064 x 2752 |

Upload order: 1-title, 3-belt, 4-space, 6-win, 2-gallery, 5-slide. `7-worlds` is optional on iPhone and left out on
iPad (a narrow list on a big screen).

To remake them: run `app.yml` with only `SandfallUITests/AppStoreTests` and devices
`iPhone 16 Pro Max|iPad Pro 13-inch (M4)`.
