#!/bin/bash
# Check every level and rebuild the phone page. Run after any change to sandfall.html.
#   1. merges any verified block-level salts from fb_*.txt into BLOCK_SALT
#   2. builds the Node test harness (t36b.js) from sandfall.html
#   3. all36b: every level of every world builds and is solvable  -> prints "modes {...} bad []"
#   4. gemcheck36b: block-level salts are all valid                  -> prints "salts 600 ok"-style line
#   5. writes phone/index.html (phone_header.html + the game)
set -e
cd "$(dirname "$0")"
mkdir -p phone
python3 - <<'PY'
import json, re, glob
r=[json.loads(l) for f in sorted(glob.glob('fb_*.txt')) for l in open(f)]
bad=[x for x in r if not x.get('ok')]
assert not bad, bad[:3]
if r:
    s=open('sandfall.html').read()
    m=re.search(r"const BLOCK_SALT = \{(.*?)\};", s)
    d={int(k):int(v) for k,v in re.findall(r"(\d+):(\d+)", m.group(1))}
    for x in r:
        if x['salt']: d[x['lv']]=x['salt']
        else: d.pop(x['lv'],None)
    s=s.replace(m.group(0),'const BLOCK_SALT = {'+','.join(f'{k}:{v}' for k,v in sorted(d.items()))+'};')
    open('sandfall.html','w').write(s)
print('salts merged:', len(r))
PY
python3 mk36.py sandfall.html t36b.js >/dev/null && sed -i "s/^openMap(worldOf(saved), 'world');$//; s/^openTitle();$//" t36b.js
node all36b.js 2>&1 | grep -i "modes" | cut -c1-160
node gemcheck36b.js 2>&1 | tail -1 | cut -c1-160
python3 -c "
h=open('phone_header.html').read(); s=open('sandfall.html').read(); open('phone/index.html','w').write(h+s); print('phone', len(h+s))"
