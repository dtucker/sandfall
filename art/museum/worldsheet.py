"""Eye review: one sheet per world with all its sand pictures as the game draws them (from ../hi_all.json.gz).
python3 worldsheet.py [W...] -> build/sheet-WW.png (labels: level number in the world)"""
import json, gzip, os, sys, numpy as np
from PIL import Image, ImageDraw
from build_art import ORDER, ROOT
art = json.load(gzip.open(os.path.join(ROOT, '..', 'hi_all.json.gz'), 'rt')); LET = 'abcdefghij'
def pic(v):
    g = np.array([[LET.index(c) for c in r] for r in v['rows']])
    pal = np.array([[int(v['pal'][LET[i]][j:j + 2], 16) for j in (1, 3, 5)] for i in range(len(v['pal']))], np.uint8)
    return Image.fromarray(pal[g])
for w in ([int(a) for a in sys.argv[1:]] or range(1, len(ORDER) + 1)):
    keys = sorted((k for k in art if int(k.split('-')[0]) == w), key=lambda k: int(k.split('-')[1]))
    T, cols = 120, 9
    im = Image.new('RGB', (cols * (T + 4), ((len(keys) + cols - 1) // cols) * (T + 13)), (244, 239, 228)); d = ImageDraw.Draw(im)
    for k, key in enumerate(keys):
        X, Y = (k % cols) * (T + 4), (k // cols) * (T + 13)
        im.paste(pic(art[key]).resize((T, T), Image.NEAREST), (X, Y)); d.text((X + 2, Y + T), key.split('-')[1], fill=(0, 0, 0))
    im.save(os.path.join(ROOT, 'build', f'sheet-{w:02d}.png'))
print('ok', ORDER[:3])
