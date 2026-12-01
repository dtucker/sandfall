#!/bin/bash
# Pulls a finished `quality` CI run's results out of its job logs into out/play.ci<job>.jsonl.
#   quality/fetchci.sh <run id>      (from lab/)
set -e
cd "$(dirname "$0")/out"
rm -f play.*.jsonl
for j in $(gh api "repos/dtucker/sandfall/actions/runs/$1/jobs?per_page=50" --jq '.jobs[].id'); do
  gh api "repos/dtucker/sandfall/actions/jobs/$j/logs" > "log.$j.txt"
  python3 - "$j" <<'PY'
import sys, re, base64, gzip
j = sys.argv[1]; lines = open(f'log.{j}.txt', encoding='utf8', errors='replace').read().splitlines()
strip = lambda l: re.sub(r'^\S+Z ', '', l)
b = [i for i, l in enumerate(lines) if strip(l) == '=====BEGIN-PLAY=====']
e = [i for i, l in enumerate(lines) if strip(l) == '=====END-PLAY=====']
if not b or not e: print('job', j, 'no results'); sys.exit()
data = ''.join(strip(l).strip() for l in lines[b[-1] + 1:e[-1]])
open(f'play.ci{j}.jsonl', 'wb').write(gzip.decompress(base64.b64decode(data)))
PY
done
cat play.*.jsonl | wc -l
