"""Before/after sheet straight from the packed art (no re-render needed).
    python3 art/thumbs_ba.py OUT.png KEY...
"""
import gzip, json, os, sys
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__))
cur = json.load(gzip.open(os.path.join(HERE, 'hi_all.json.gz')))
orig = json.load(gzip.open(os.path.join(HERE, 'hi_all.orig.json.gz')))
def img(a):
    pal = {c: tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) for c, h in a['pal'].items()}
    im = Image.new('RGB', (len(a['rows'][0]), len(a['rows']))); im.putdata([pal[c] for r in a['rows'] for c in r]); return im
out, keys = sys.argv[1], sys.argv[2:]
S, P, C = 192, 10, 4
rows = (len(keys) + C - 1) // C
sheet = Image.new('RGB', (P + C * (2 * S + 3 * P), P + rows * (S + 22 + P)), '#fbf8f2'); d = ImageDraw.Draw(sheet)
for i, k in enumerate(keys):
    x, y = P + (i % C) * (2 * S + 3 * P), P + (i // C) * (S + 22 + P)
    sheet.paste(img(orig[k]), (x, y)); sheet.paste(img(cur[k]), (x + S + 4, y))
    d.text((x, y + S + 4), f'{k}  before | after', fill='#1d1b22')
sheet.save(out)
