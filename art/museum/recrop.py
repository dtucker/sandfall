"""Hand re-crops of single pictures, in place: the level keeps its number, world order and everything else.
Rebuilds the sand picture (../hi_all.json.gz), the Reveal webp and the credit. Crops are [x, y, size] in the source
image's pixels (see trim.image). A pick can also be swapped for a candidate ("swap": [cands-file, index]).
    python3 recrop.py recrops.json [--preview]   -> build/recrop-before-after.png"""
import json, gzip, os, sys, cv2
from PIL import Image, ImageDraw
import sandify as Z
from build_art import ORDER, ROOT, one
from trim import image
NATIVE = os.path.join(ROOT, '..', '..', 'native', 'Sandfall', 'Resources', 'Reveal')
todo = json.load(open(sys.argv[1])); preview = '--preview' in sys.argv
art = json.load(gzip.open(os.path.join(ROOT, '..', 'hi_all.json.gz'), 'rt'))
creds = json.load(open(os.path.join(NATIVE, 'credits.json')))
rows = []
for key, fix in todo.items():
    w, i = map(int, key.split('-')); wk = ORDER[w - 1]
    pf = os.path.join(ROOT, 'picks', wk + '.json'); picks = json.load(open(pf)); p = picks[i - 1]
    assert p['from'] == key, (key, p.get('from'))
    if 'swap' in fix:
        c = json.load(open(os.path.join(ROOT, 'build', fix['swap'][0])))[fix['swap'][1]]
        p = {k: v for k, v in c.items() if k in ('src', 'id', 'title', 'artist', 'date', 'credit', 'page', 'img', 'url', 'hires')}
        p['from'] = key; p['added'] = True
    p['crop'] = fix['crop']; p['trimmed'] = True
    before = Image.open(os.path.join(NATIVE, key + '.webp')).convert('RGB').resize((160, 160))
    a, cred = one(w - 1, i - 1, p)
    after = Image.open(os.path.join(ROOT, 'build', 'reveal', key + '.jpg')).resize((160, 160))
    rows.append((key, before, after, Image.fromarray(Z.render_sand(*Z.sandify_hi(image(p), tuple(p['crop'])), 1)).resize((160, 160), Image.NEAREST)))
    if preview: continue
    picks[i - 1] = p; json.dump(picks, open(pf, 'w'), indent=1, ensure_ascii=False)
    art[key] = a
    old = creds.get(key, {})
    creds[key] = {k: v for k, v in {'title': cred['title'], 'artist': cred['artist'], 'date': cred['date'], 'src': cred['src'],
                                     'detail': True if cred['detail'] else None}.items() if v not in (None, '')} | \
                 ({} if not old else {k: old[k] for k in old if k not in ('title', 'artist', 'date', 'src', 'detail')})
    cv2.imwrite(os.path.join(NATIVE, key + '.webp'), cv2.imread(os.path.join(ROOT, 'build', 'reveal', key + '.jpg')), [cv2.IMWRITE_WEBP_QUALITY, 72])
if not preview:
    json.dump(art, gzip.open(os.path.join(ROOT, '..', 'hi_all.json.gz'), 'wt'))
    json.dump(creds, open(os.path.join(NATIVE, 'credits.json'), 'w'), ensure_ascii=False)
im = Image.new('RGB', (3 * 166, len(rows) * 180), 'white'); d = ImageDraw.Draw(im)
for k, (key, b, a, s) in enumerate(rows):
    for j, t in enumerate((b, a, s)): im.paste(t, (j * 166, k * 180))
    d.text((2, k * 180 + 162), f'{key}  before | after | sand', fill=(0, 0, 0))
im.save(os.path.join(ROOT, 'build', 'recrop-before-after.png'))
print(len(rows), 'preview' if preview else 'applied')
