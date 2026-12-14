"""Split a pool's passing auto picks into worlds by title rules, dedupe by picture hash, rank, sheet the top 70.
python3 split.py POOL world:regex[,world:regex...] (first match wins; 'rest' takes the remainder)"""
import json, sys, glob, re, cv2, numpy as np
from PIL import Image, ImageDraw, ImageFont
import sandify as Z
F = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 11)
P = sys.argv[1]; rules = [r.split(':', 1) for r in sys.argv[2].split(',')]
KW = dict(maxc=6, speck=16, smooth=5)
c = [x for f in sorted(glob.glob(f'pools/{P}-auto-*.json')) for x in json.load(open(f)) if x['ok']]
c.sort(key=lambda x: -x['q'])
def ahash(x):
    im = cv2.imread(x['img'], cv2.IMREAD_GRAYSCALE); a, b, s = x['crop']; t = cv2.resize(im[b:b+s, a:a+s], (12, 12), interpolation=cv2.INTER_AREA)
    return (t > t.mean()).flatten()
groups = {w: [] for w, _ in rules}; hashes = []; titles = set()
SKIP = re.compile(sys.argv[3], re.I) if len(sys.argv) > 3 else None
def tkey(t): return re.sub(r'[^a-z]', '', t.lower().split('(')[0].split(',')[0])[:16]
for x in c:
    if SKIP and SKIP.search(x['title']): continue
    h = ahash(x)
    if tkey(x['title']) in titles or any((h != g).sum() < 26 for g in hashes): continue
    hashes.append(h); titles.add(tkey(x['title']))
    for w, rx in rules:
        if rx == 'rest' or re.search(rx, x['title'], re.I): groups[w].append(x); break
for w, xs in groups.items():
    top = xs[:70]; print(w, len(xs), '->', len(top))
    T, cols = 128, 10
    im = Image.new('RGB', (cols * (T + 6), ((len(top) + cols - 1) // cols) * (T + 16)), (244, 239, 228)); d = ImageDraw.Draw(im)
    for k, x in enumerate(top):
        img = cv2.cvtColor(cv2.imread(x['img']), cv2.COLOR_BGR2RGB); idx, pal = Z.sandify_hi(img, tuple(x["crop"]))
        x["colours"] = len(pal); x["settings"] = {"converter": "sandify_hi"}
        px, py = (k % cols) * (T + 6), (k // cols) * (T + 16)
        im.paste(Image.fromarray(Z.render_sand(idx, pal, 1)).resize((T, T), Image.NEAREST), (px, py))
        d.text((px, py + T + 1), f"{k} {x['title'][:18]}", font=F, fill=(0, 0, 0))
    im.save(f'pools/{w}.png')
    json.dump(xs[:90], open(f'pools/{w}-ranked.json', 'w'), indent=0)
