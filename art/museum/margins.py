"""Looks pass: pictures that kept a paper margin or a frame line from the scan. In the 192x192 sand picture, count
the outer rows/columns on each side that are almost all one colour (margin), and long straight single-colour runs
just inside the edge (frame line). python3 margins.py -> build/margins.json + build/margins.png (worst first)"""
import json, gzip, os, numpy as np
from PIL import Image, ImageDraw
from build_art import ORDER, ROOT
art = json.load(gzip.open(os.path.join(ROOT, '..', 'hi_all.json.gz'), 'rt'))
LET = 'abcdefghij'
def grid(v): return np.array([[LET.index(ch) for ch in r] for r in v['rows']])
def side_margin(g):
    # g rows from the edge inwards; count leading rows whose top colour covers >= 97%
    n = 0
    for r in g:
        c = np.bincount(r, minlength=10).max() / len(r)
        if c < 0.97: break
        n += 1
    return n
def line(g, depth=24):
    # a straight run: a row within depth px of the edge that is >= 90% one colour, but differs from the row inside it
    best = 0
    for k in range(1, depth):
        r = g[k]; c = np.bincount(r, minlength=10); top = c.argmax()
        if c[top] / len(r) >= 0.9 and np.bincount(g[k + 2], minlength=10)[top] / len(r) < 0.6: best = max(best, k)
    return best
out = []
for key, v in art.items():
    g = grid(v); sides = [g, g[::-1], g.T, g.T[::-1]]
    m = [side_margin(s) for s in sides]; l = [line(s) for s in sides]
    score = sum(x for x in m if x >= 6) + 8 * sum(1 for x in l if x)
    if score: out.append(dict(key=key, margins=m, lines=l, score=score))
out.sort(key=lambda o: -o['score'])
json.dump(out, open(os.path.join(ROOT, 'build', 'margins.json'), 'w'))
print(len(out), 'flagged;', sum(1 for o in out if max(o['margins']) >= 12), 'with a margin of 12+ px')
T, cols = 96, 10; show = out[:80]
im = Image.new('RGB', (cols * (T + 4), ((len(show) + cols - 1) // cols) * (T + 14)), (244, 239, 228)); d = ImageDraw.Draw(im)
for k, o in enumerate(show):
    v = art[o['key']]; g = grid(v); pal = [tuple(int(v['pal'][LET[i]][j:j + 2], 16) for j in (1, 3, 5)) for i in range(len(v['pal']))]
    rgb = np.array(pal, np.uint8)[g]
    X, Y = (k % cols) * (T + 4), (k // cols) * (T + 14)
    im.paste(Image.fromarray(rgb).resize((T, T), Image.NEAREST), (X, Y)); d.text((X, Y + T), f"{o['key']} {o['score']}", fill=(0, 0, 0))
im.save(os.path.join(ROOT, 'build', 'margins.png'))
