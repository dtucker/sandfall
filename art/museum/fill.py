"""Detail crops to fill a world up to 71 (Dan: every world 71; crop the art to fit).
python3 fill.py WORLD [per_work] -> pools/WORLD-fill.json + pools/WORLD-fill.png (numbered candidates)
Takes picks/WORLD.json's works, finds square details in a bigger image of each (not repeating the main crop), and
converts them. Crops in the output are in the big image's pixels and marked hires: true."""
import json, sys, cv2, numpy as np
from PIL import Image, ImageDraw, ImageFont
import sources as S, sandify as Z, details as D
F = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 11)
W = sys.argv[1]; per = int(sys.argv[2]) if len(sys.argv) > 2 else 4
picks = json.load(open(f'picks/{W}.json')); out = []
import glob
URLS = {(r['src'], r['id']): r['url'] for f in glob.glob('pools/*.json') if not any(t in f for t in ('-auto-', '-ranked', '-top', '-cands', '-fill'))
        for r in json.load(open(f)) if isinstance(r, dict) and 'url' in r}
for p in picks:
    try: f = S.hires(dict(p, url=p.get('url') or URLS.get((p['src'], p['id']), '')))
    except Exception as e: print('skip', p['title'][:30], e); continue
    img = cv2.cvtColor(cv2.imread(f), cv2.COLOR_BGR2RGB); h, w = img.shape[:2]
    for (x, y, s, sc) in D.pick(img, per + 1, sizes=(0.62, 0.46, 0.34), min_px=360):
        if s >= 0.95 * min(h, w): continue
        idx, pal = Z.sandify_hi(img, (x, y, s))
        share = np.bincount(idx.ravel(), minlength=len(pal)) / idx.size
        if len(pal) < 3 or share.max() > 0.65: continue
        out.append(dict({k: p[k] for k in ['src', 'id', 'title', 'artist', 'date', 'credit', 'page']}, crop=[x, y, s], hires=True,
                        converter='sandify_hi', colours=len(pal), detail=True, sc=sc, _idx=idx, _pal=pal))
    print(len(out), p['title'][:40], flush=True)
T, cols = 128, 12
im = Image.new('RGB', (cols * (T + 6), ((len(out) + cols - 1) // cols) * (T + 16)), (244, 239, 228)); d = ImageDraw.Draw(im)
for k, x in enumerate(out):
    px, py = (k % cols) * (T + 6), (k // cols) * (T + 16)
    im.paste(Image.fromarray(Z.render_sand(x['_idx'], x['_pal'], 1)).resize((T, T), Image.NEAREST), (px, py))
    d.text((px, py + T + 1), f"{k} {x['title'][:18]}", font=F, fill=(0, 0, 0))
im.save(f'pools/{W}-fill.png')
json.dump([{k: v for k, v in x.items() if not k.startswith('_')} for x in out], open(f'pools/{W}-fill.json', 'w'), indent=0)
print(W, 'fill candidates', len(out))
