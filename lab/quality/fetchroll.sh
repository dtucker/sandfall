#!/bin/bash
# Pulls a finished `reroll` CI run's results out of its job logs into out/reroll.ci.jsonl.
#   quality/fetchroll.sh <run id>      (from lab/)
set -e
cd "$(dirname "$0")/out"
: > reroll.ci.jsonl
for j in $(gh api --paginate "repos/dtucker/sandfall/actions/runs/$1/jobs?per_page=100" --jq '.jobs[].id'); do
  gh api "repos/dtucker/sandfall/actions/jobs/$j/logs" > "log.$j.txt" 2>/dev/null || continue   # running jobs have no log yet
  python3 - "$j" <<'PY' >> reroll.ci.jsonl
import sys, re, base64, gzip
j = sys.argv[1]; lines = open(f'log.{j}.txt', encoding='utf8', errors='replace').read().splitlines()
strip = lambda l: re.sub(r'^\S+Z ', '', l)
b = [i for i, l in enumerate(lines) if strip(l) == '=====BEGIN-ROLL=====']
e = [i for i, l in enumerate(lines) if strip(l) == '=====END-ROLL=====']
if b and e:
    data = ''.join(strip(l).strip() for l in lines[b[-1] + 1:e[-1]])
    if data: sys.stdout.write(gzip.decompress(base64.b64decode(data)).decode())
PY
done
wc -l < reroll.ci.jsonl
