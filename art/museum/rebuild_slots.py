"""Rebuild only the replaced pictures (build/replaced.json): sand picture into ../hi_all.json.gz, the artwork
crop into native Resources/Reveal/<w>-<i>.webp (384 px, q72) and its credit into Resources/Reveal/credits.json.
python3 rebuild_slots.py"""
import json, gzip, os, cv2
from build_art import one, ORDER, ROOT
REV = os.path.join(ROOT, '..', '..', 'native', 'Sandfall', 'Resources', 'Reveal')
import sys
if len(sys.argv) > 1:   # a list of keys ('w-i', 1-based), e.g. build/trimmed.json
    rep = [dict(world=ORDER[int(k.split('-')[0]) - 1], index=int(k.split('-')[1]) - 1) for k in json.load(open(sys.argv[1]))]
else: rep = json.load(open(os.path.join(ROOT, 'build', 'replaced.json')))['replaced']
hi = os.path.join(ROOT, '..', 'hi_all.json.gz'); art = json.load(gzip.open(hi, 'rt'))
cred = json.load(open(os.path.join(REV, 'credits.json')))
for r in rep:
    w = ORDER.index(r['world']); i = r['index']; p = json.load(open(os.path.join(ROOT, 'picks', r['world'] + '.json')))[i]
    key = f'{w + 1}-{i + 1}'
    art[key], c = one(w, i, p)
    jpg = cv2.imread(os.path.join(ROOT, 'build', 'reveal', f'{key}.jpg'))
    cv2.imwrite(os.path.join(REV, f'{key}.webp'), jpg, [cv2.IMWRITE_WEBP_QUALITY, 72])
    cred[key] = {k: c[k] for k in ('title', 'artist', 'date', 'src', 'detail')}
json.dump(art, gzip.open(hi, 'wt'))
json.dump(cred, open(os.path.join(REV, 'credits.json'), 'w'), ensure_ascii=False, separators=(',', ':') if ',"' in open(os.path.join(REV, 'credits.json')).read(200) else None)
print('rebuilt', len(rep))
