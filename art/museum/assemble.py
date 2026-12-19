"""Builds the game's pictures from the picks (Dan, 2026-12-18: one level per artwork, top-ups, ease order).
For every world (in lab/museum_themes.js order) and every pick:
  - a pick with "from" (its level key before) keeps its sand picture, artwork crop (Reveal webp) and credit;
  - a new museum pick is built from its source image (build_art.one);
  - a new-made original (src "orig") is built from its drawing (art/originals/out/<id>.png).
Then each world's levels are put in a gentle easy-to-harder ramp by the ease score (the easiest few first, then
rising with some mixing), and written out at their new keys:
  ../hi_all.json.gz, native Resources/Reveal/<w>-<i>.webp + credits.json, picks/<world>.json ("from" = new key),
  build/sizes.json. python3 assemble.py [--dry]"""
import json, gzip, os, sys, shutil, random, numpy as np, cv2
from build_art import ORDER, ROOT, one
import ease as E

REV = os.path.join(ROOT, '..', '..', 'native', 'Sandfall', 'Resources', 'Reveal')
HI = os.path.join(ROOT, '..', 'hi_all.json.gz')
ORIG = os.path.join(ROOT, '..', 'originals', 'out')
DRY = '--dry' in sys.argv

old_art = json.load(gzip.open(HI, 'rt'))
old_cred = json.load(open(os.path.join(REV, 'credits.json')))
allv = [r for r in __import__('csv').DictReader(open(os.path.join(ROOT, 'build', 'ease.csv')))]
cols = {k: np.array(sorted(float(r[k]) for r in allv)) for k in ('contiguity', 'separation', 'distinct', 'chroma')}
def pct(v, k): return 100 * np.searchsorted(cols[k], v) / len(cols[k])
def ease_of(art):
    m = E.measure(*E.parse(art))
    colour = 0.45 * pct(m['separation'], 'separation') + 0.3 * pct(m['chroma'], 'chroma') + 0.25 * pct(m['distinct'], 'distinct')
    return (pct(m['contiguity'], 'contiguity') + colour) / 2

def ramp(items, seed):
    """Gentle easy-to-harder order: the 3 easiest open the world, then by ease with a little mixing."""
    items = sorted(items, key=lambda t: -t['ease'])
    head, rest = items[:3], items[3:]
    rnd = random.Random(seed); n = max(1, len(rest))
    keyed = [(k / n + rnd.uniform(-0.18, 0.18), t) for k, t in enumerate(rest)]
    return head + [t for _, t in sorted(keyed, key=lambda x: x[0])]

new_art, new_cred, sizes, report = {}, {}, [], []
tmp = os.path.join(ROOT, 'build', 'reveal-new'); shutil.rmtree(tmp, ignore_errors=True); os.makedirs(tmp)
for w, key in enumerate(ORDER):
    picks = json.load(open(os.path.join(ROOT, 'picks', key + '.json')))
    items = []
    for p in picks:
        if p.get('from'):
            art, jpg, cred = old_art[p['from']], cv2.imread(os.path.join(REV, p['from'] + '.webp')), old_cred[p['from']]
        else:   # new museum work, or a new-made original (src "orig", img = its drawing)
            art, c = one(w, len(items), p)   # writes build/reveal/<w+1>-<i+1>.jpg
            jpg = cv2.imread(os.path.join(ROOT, 'build', 'reveal', f'{w + 1}-{len(items) + 1}.jpg'))
            cred = {k: c[k] for k in ('title', 'artist', 'date', 'src', 'detail')}
        items.append(dict(p=p, art=art, jpg=jpg, cred=cred, ease=ease_of(art)))
    items = ramp(items, w)
    for i, t in enumerate(items):
        k = f'{w + 1}-{i + 1}'
        new_art[k] = t['art']; new_cred[k] = t['cred']
        cv2.imwrite(os.path.join(tmp, k + '.webp'), t['jpg'], [cv2.IMWRITE_WEBP_QUALITY, 72])
        t['p']['from'] = k; t['p'].pop('img', None)
    sizes.append(len(items))
    report.append((key, len(items), round(float(np.median([t['ease'] for t in items])))))
    if not DRY:
        json.dump([t['p'] for t in items], open(os.path.join(ROOT, 'picks', key + '.json'), 'w'), indent=1, ensure_ascii=False)
for r in report: print(*r)
print('total', sum(sizes))
json.dump(sizes, open(os.path.join(ROOT, 'build', 'sizes.json'), 'w'))
json.dump([r[2] for r in report], open(os.path.join(ROOT, 'build', 'world-ease.json'), 'w'))   # median picture ease per world
if not DRY:
    json.dump(new_art, gzip.open(HI, 'wt'))
    for f in os.listdir(REV):
        if f.endswith('.webp'): os.remove(os.path.join(REV, f))
    for f in os.listdir(tmp): shutil.move(os.path.join(tmp, f), os.path.join(REV, f))
    json.dump(new_cred, open(os.path.join(REV, 'credits.json'), 'w'), ensure_ascii=False, separators=(',', ':'))
    print('written')
