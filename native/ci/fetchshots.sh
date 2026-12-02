#!/bin/bash
# Pull an `app` CI run's screenshots out of its log into native/build/shots/<run id>/.
#   native/ci/fetchshots.sh <run id>
set -e
out="$(dirname "$0")/../build/shots/$1"; mkdir -p "$out"; cd "$out"
for j in $(gh api "repos/dtucker/sandfall/actions/runs/$1/jobs" --jq '.jobs[].id'); do
  gh api "repos/dtucker/sandfall/actions/jobs/$j/logs" > log.txt 2>/dev/null || continue
  python3 - <<'PY'
import re, base64, io, tarfile
L = [re.sub(r'^\S+Z ', '', l) for l in open('log.txt', encoding='utf8', errors='replace').read().splitlines()]
b = [i for i, l in enumerate(L) if l == '=====BEGIN-SHOTS=====']; e = [i for i, l in enumerate(L) if l == '=====END-SHOTS=====']
if b and e:
    data = ''.join(l.strip() for l in L[b[-1] + 1:e[-1]])
    tarfile.open(fileobj=io.BytesIO(base64.b64decode(data)), mode='r:gz').extractall('.', filter='data')
PY
done
ls -R . | grep -E "png|jpg" || echo "no screenshots"
