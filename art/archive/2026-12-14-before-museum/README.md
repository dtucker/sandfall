# Pictures before the museum-art change (2026-12-14)

Dan's fallback copy of every level picture as it was in the TestFlight builds, before the worlds moved to
public-domain museum art.

- `hi_all.json.gz`: the source pictures (192x192, palette + rows per level, keys `world-index`), the same file as
  `art/hi_all.json.gz` at commit 47710ec.
- `sheets/world-NN.png`: all 71 pictures of each world, for looking through.

To put the old pictures back completely (pictures, puzzles built from them, web game and native data), restore from
commit 47710ec:

    git checkout 47710ec -- art/hi_all.json.gz lab/sandfall.html native/Sandfall/Resources/Levels native/Sandfall/Resources/Pictures native/SandfallKit/Tests/SandfallKitTests/Golden

or copy just one world's pictures out of `hi_all.json.gz` into `art/hi_all.json.gz` and re-run the usual pipeline
(`lab/packart.py`, `lab/finish.sh`, `tools/export/levels.js`, golden fixtures).
