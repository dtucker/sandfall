# Museum art pipeline (M1)

Real public-domain artworks -> 192x192 sand pictures. Images are cached in `~/museum-cache/` (not in git).

| File | What |
| --- | --- |
| `sources.py` | Search the Art Institute of Chicago (`aic`), the Met (`met`, v1.1 search), Cleveland (`cma`); keep only works marked free to use; `fetch` / `hires` download |
| `worlds.json` | Per world: movement, years, artist filter, queries |
| `pool.py WORLD` | Gather candidates -> `pools/WORLD.json` |
| `sandify.py` | The converter: crop, mean-shift, colour boost + auto-levels, Lab k-means, keep colours CIEDE2000 >= 16 apart, despeckle. Settings used for Ukiyo-e: `maxc=6, speck=16, smooth=5` |
| `details.py` | Picks colourful, shapely square crops (or details) of a work |
| `autopick.py WORLD [shard n]` | Convert + score every work -> `pools/WORLD-auto-*.json` |
| `ranksheet.py WORLD N` | Dedupe, rank, sheet the top N -> `pools/WORLD-top.png` |
| `picks/WORLD.json` | The 71 chosen pictures: source, id, crop, credit, settings (rebuildable) |

`pools/` is scratch (regenerable); `picks/` is the record.
