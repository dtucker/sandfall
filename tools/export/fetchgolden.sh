#!/bin/bash
# Pulls a finished `golden` CI run's results out of its job logs into tools/export/build/golden/golden.ci<job>.jsonl.
#   tools/export/fetchgolden.sh <run id>   (from the repo root), then: node tools/export/golden.js --merge
set -e
mkdir -p "$(dirname "$0")/build/golden" && cd "$(dirname "$0")/build/golden"
rm -f golden.*.jsonl
for j in $(gh api "repos/dtucker/sandfall/actions/runs/$1/jobs?per_page=50" --jq '.jobs[].id'); do
  gh api "repos/dtucker/sandfall/actions/jobs/$j/logs" > "log.$j.txt"
  python3 - "$j" <<'PY'
import sys, re, base64, gzip
j = sys.argv[1]; lines = open(f'log.{j}.txt', encoding='utf8', errors='replace').read().splitlines()
strip = lambda l: re.sub(r'^\S+Z ', '', l)
b = [i for i, l in enumerate(lines) if strip(l) == '=====BEGIN-GOLDEN=====']
e = [i for i, l in enumerate(lines) if strip(l) == '=====END-GOLDEN=====']
if not b or not e: print('job', j, 'no results'); sys.exit()
data = ''.join(strip(l).strip() for l in lines[b[-1] + 1:e[-1]])
open(f'golden.ci{j}.jsonl', 'wb').write(gzip.decompress(base64.b64decode(data)))
PY
  rm -f "log.$j.txt"
done
cat golden.*.jsonl | wc -l
