"""Looks pass: re-crop pictures that kept a paper margin, scanner bar or empty backdrop strip (build/margins.json).
The flat strips found in the sand picture are mapped back to the source image and the square is re-cut inside
what's left, centred on it. python3 trim.py KEY... | --worst N [--apply] -> build/trim-before-after.png"""
import json, gzip, os, sys, cv2, numpy as np
from PIL import Image, ImageDraw
import sandify as Z, sources as S
from build_art import ORDER, ROOT
MIN = 6   # strips thinner than this (of 192) are left alone
def url_for(p):
    if p.get('url'): return p['url']
    if p['src'] == 'aic':
        a = S.jget(f"https://api.artic.edu/api/v1/artworks/{p['id']}?fields=image_id")['data']
        return f"https://www.artic.edu/iiif/2/{a['image_id']}/full/843,/0/default.jpg"
    if p['src'] == 'met':
        return S.jget(f"https://collectionapi.metmuseum.org/public/collection/v1/objects/{p['id']}")['primaryImageSmall']
    if p['src'] == 'cma':
        return S.jget(f"https://openaccess-api.clevelandart.org/api/artworks/{p['id']}")['data']['images']['web']['url']
    if p['src'] == 'loc':
        i = p['id']; return f"https://tile.loc.gov/storage-services/service/pnp/cph/{i[:3]}0000/{i[:4]}000/{i[:5]}00/{i}r.jpg"
    raise ValueError(p['src'])
def image(p):
    q = dict(p); q['url'] = url_for(p)
    f = S.hires(q) if p.get('hires') else S.fetch(q)
    return cv2.cvtColor(cv2.imread(f), cv2.COLOR_BGR2RGB)
def recrop(p, m):
    x, y, s = p['crop']; f = s / 192
    t, b, l, r = [v if v >= MIN else 0 for v in m]
    x0, y0, x1, y1 = x + l * f, y + t * f, x + s - r * f, y + s - b * f
    n = int(min(x1 - x0, y1 - y0))
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    return [int(round(cx - n / 2)), int(round(cy - n / 2)), n]
if __name__ == '__main__':
    flags = {o['key']: o for o in json.load(open(os.path.join(ROOT, 'build', 'margins.json')))}
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    keys = [o['key'] for o in sorted(flags.values(), key=lambda o: -o['score'])[:int(args[0])]] if '--worst' in sys.argv else args
    if '--all' in sys.argv: keys = [o['key'] for o in flags.values() if max(o['margins']) >= 10]
    if '--src' in sys.argv:
        want = sys.argv[sys.argv.index('--src') + 1]; args = [a for a in args if a != want]
        keys = [k for k in keys if json.load(open(os.path.join(ROOT, 'picks', ORDER[int(k.split('-')[0]) - 1] + '.json')))[int(k.split('-')[1]) - 1]['src'] == want]
    rows, done = [], []
    for key in keys:
        w, i = map(int, key.split('-')); wk = ORDER[w - 1]
        picks = json.load(open(os.path.join(ROOT, 'picks', wk + '.json'))); p = picks[i - 1]
        try: img = image(p)
        except Exception as e: print('skip', key, e); continue
        new = recrop(p, flags[key]['margins'])
        if new[2] < 120: print('too small', key, new); continue
        if '--apply' in sys.argv:
            done.append(key); p['crop'] = new; p['trimmed'] = True
            json.dump(picks, open(os.path.join(ROOT, 'picks', wk + '.json'), 'w'), indent=1, ensure_ascii=False)
            json.dump(done, open(os.path.join(ROOT, 'build', os.environ.get('OUT', 'trimmed.json')), 'w')); continue
        a = Z.sandify_hi(img, tuple(p['crop'])); b = Z.sandify_hi(img, tuple(new))
        rows.append((key, a, b, new))
    T, cols = 110, 6
    im = Image.new('RGB', (cols * (2 * T + 10), ((len(rows) + cols - 1) // cols) * (T + 14)), (244, 239, 228)); d = ImageDraw.Draw(im)
    for k, (key, a, b, new) in enumerate(rows):
        X, Y = (k % cols) * (2 * T + 10), (k // cols) * (T + 14)
        for j, (idx, pal) in enumerate((a, b)):
            im.paste(Image.fromarray(Z.render_sand(idx, pal, 1)).resize((T, T), Image.NEAREST), (X + j * (T + 2), Y))
        d.text((X, Y + T), f'{key} before | after', fill=(0, 0, 0))
    if rows: im.save(os.path.join(ROOT, 'build', 'trim-before-after.png'))
    print(len(rows), 'shown', len(done), 'applied')
