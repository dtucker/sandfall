#!/bin/bash
# Q4: render every art/redraw/*.svg, check them, write them into hi_all.json.gz, pack into the game, check all levels.
set -e
cd "$(dirname "$0")"
python3 redraw.py --apply | tail -1
python3 redraw_check.py | tail -1
cd ../lab && mkdir -p art3 && gunzip -c ../art/hi_all.json.gz > art3/hi_all.json && python3 packart.py
./finish.sh 2>&1 | grep -E "modes|errors|phone"
python3 quality/mkq.py >/dev/null && node quality/startpot.js | head -1
