"""Rank a pool's auto picks, drop duplicates, sheet the top N (sand versions).  python3 ranksheet.py POOL N"""
import json, sys, glob, re, cv2
from PIL import Image, ImageDraw, ImageFont
import sandify as Z
F = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 11)
P, N = sys.argv[1], int(sys.argv[2])
c = [x for f in sorted(glob.glob(f'pools/{P}-auto-*.json')) for x in json.load(open(f)) if x['ok']]
def key(t): return re.sub(r'[^a-z]', '', t.lower().split('(')[0])[:28]
c.sort(key=lambda x: -x['q']); seen = set(); top = []
for x in c:
    if key(x['title']) in seen: continue
    seen.add(key(x['title'])); top.append(x)
top = top[:N]; json.dump(top, open(f'pools/{P}-top.json', 'w'), indent=0)
T, cols = 128, 12
im = Image.new('RGB', (cols * (T + 6), ((len(top) + cols - 1) // cols) * (T + 16)), (244, 239, 228)); d = ImageDraw.Draw(im)
for k, x in enumerate(top):
    img = cv2.cvtColor(cv2.imread(x['img']), cv2.COLOR_BGR2RGB); idx, pal = Z.sandify(img, tuple(x['crop']))
    px, py = (k % cols) * (T + 6), (k // cols) * (T + 16)
    im.paste(Image.fromarray(Z.render_sand(idx, pal, 1)).resize((T, T), Image.NEAREST), (px, py))
    d.text((px, py + T + 1), f"{k} {x['title'][:18]}", font=F, fill=(0, 0, 0))
im.save(f'pools/{P}-top.png'); print(len(c), 'ok,', len(top), 'shown', im.size)
