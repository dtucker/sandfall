"""Sheets of each duplicate world's replacement candidates, for choosing by eye.
python3 candsheet.py WORLD [N] -> build/cands-WORLD.png (#k = position in build/cands-WORLD.json)"""
import json, sys, cv2, os
from PIL import Image, ImageDraw
import sandify as Z
from replace import POOLS
W = sys.argv[1]; N = int(sys.argv[2]) if len(sys.argv) > 2 else 20
cands = []
for pk in POOLS[W]:
    f = f'pools/{pk}-new-auto-0.json'
    if not os.path.exists(f): continue
    pool = json.load(open(f'pools/{pk}-new.json'))
    for c in json.load(open(f)):
        if c['ok']: c['url'] = pool[c['pool']]['url']; c['poolkey'] = pk; cands.append(c)
import re
if os.environ.get('MUST'): cands = [c for c in cands if re.search(os.environ['MUST'], c['title'] + ' ' + c['artist'], re.I)]
if os.environ.get('NOT'): cands = [c for c in cands if not re.search(os.environ['NOT'], c['title'] + ' ' + c['artist'], re.I)]
cands.sort(key=lambda c: -c['q'])
if os.environ.get('SORT') == 'ease':   # Dan, 2026-12-18: clear colours first
    import numpy as _np, csv as _csv
    from ease import measure
    allv = list(_csv.DictReader(open('build/ease.csv')))
    def pct(v, col):
        xs = sorted(float(r[col]) for r in allv); return 100 * _np.searchsorted(xs, v) / len(xs)
    cands = cands[:int(os.environ.get('DEPTH', '70'))]
    for c in cands:
        img = cv2.cvtColor(cv2.imread(c['img']), cv2.COLOR_BGR2RGB); idx, pal = Z.sandify_hi(img, tuple(c['crop']))
        m = measure(_np.asarray(idx, _np.uint8), _np.asarray(pal, _np.uint8))
        c['ease'] = round((pct(m['contiguity'], 'contiguity') + 0.45 * pct(m['separation'], 'separation') + 0.3 * pct(m['chroma'], 'chroma') + 0.25 * pct(m['distinct'], 'distinct')) / 2)
    cands.sort(key=lambda c: -c['ease'])
cands = cands[:N]
old = {(c['src'], str(c['id'])): c.get('match', 0) for c in json.load(open(f'build/cands-{W}.json'))} if os.path.exists(f'build/cands-{W}.json') else {}
for c in cands:
    if (c['src'], str(c['id'])) in old: c['match'] = old[(c['src'], str(c['id']))]
json.dump(cands, open(f'build/cands-{W}.json', 'w'), ensure_ascii=False)
T = 150; cols = 4
im = Image.new('RGB', (cols * (2 * T + 14), ((len(cands) + cols - 1) // cols) * (T + 30)), (244, 239, 228)); dr = ImageDraw.Draw(im)
for k, c in enumerate(cands):
    img = cv2.cvtColor(cv2.imread(c['img']), cv2.COLOR_BGR2RGB); x, y, s = c['crop']
    idx, pal = Z.sandify_hi(img, (x, y, s))
    X, Y = (k % cols) * (2 * T + 14), (k // cols) * (T + 30)
    im.paste(Image.fromarray(cv2.resize(img[y:y + s, x:x + s], (T, T))), (X, Y))
    im.paste(Image.fromarray(Z.render_sand(idx, pal, 1)).resize((T, T), Image.NEAREST), (X + T + 2, Y))
    dup = c.get('match', 0) >= 25
    dr.text((X, Y + T + 2), f"#{k} {'IN GAME ' if dup else ''}{('e%d ' % c['ease']) if 'ease' in c else ''}{c['title'][:40]}", fill=(200, 0, 0) if dup else (0, 0, 0)); dr.text((X, Y + T + 14), f"{c['artist'][:30]} {c['date'][:14]}", fill=(90, 90, 90))
im.save(f'build/cands-{W}.png'); print(W, len(cands))
