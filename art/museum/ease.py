"""Ease score per level (Dan, 2026-12-18): pictures with big single-colour areas and clearly different colours
(bright blue, red, white, black) are easier and more fun than ones with many small patches or muted, similar colours.
- contiguity: share of the picture in same-colour patches of at least 1% of its area (8-connected)
- separation: for each colour, its distance to the nearest other colour (CIEDE2000, capped at 40), weighted by area
- distinct: colours left after merging near-twins (dE < 12), counting those covering >= 3%
chroma: area-weighted colourfulness (Lab C*): bright red and cobalt beat brown on cream (Dan, 2026-12-19)
colour = 0.45 rank(separation) + 0.3 rank(chroma) + 0.25 rank(distinct); ease = mean(rank(contiguity), colour); ranks are 0-100 over
all levels. python3 ease.py -> build/ease.csv, build/ease-worlds.csv, build/ease-easiest.png, build/ease-hardest.png"""
import json, gzip, os, csv, numpy as np, cv2
from skimage.color import rgb2lab, deltaE_ciede2000
from PIL import Image, ImageDraw
from build_art import ORDER, ROOT
LET = 'abcdefghij'
art = json.load(gzip.open(os.path.join(ROOT, '..', 'hi_all.json.gz'), 'rt'))
def parse(v):
    g = np.array([[LET.index(c) for c in r] for r in v['rows']], np.uint8)
    pal = np.array([[int(v['pal'][LET[i]][j:j + 2], 16) for j in (1, 3, 5)] for i in range(len(v['pal']))], np.uint8)
    return g, pal
def measure(g, pal):
    n = g.size; big = 0.01 * n
    used = [c for c in range(len(pal)) if (g == c).any()]
    area = {c: (g == c).sum() / n for c in used}
    inbig = 0
    for c in used:
        k, lab, st, _ = cv2.connectedComponentsWithStats((g == c).astype(np.uint8), connectivity=8)
        inbig += st[1:, cv2.CC_STAT_AREA][st[1:, cv2.CC_STAT_AREA] >= big].sum()
    lab = rgb2lab(pal[used][None].astype(float) / 255)[0]
    d = np.array([[deltaE_ciede2000(lab[i], lab[j]) for j in range(len(used))] for i in range(len(used))])
    np.fill_diagonal(d, np.inf)
    near = np.minimum(d.min(1), 40) if len(used) > 1 else np.array([0.0])
    sep = float(sum(area[c] * near[i] for i, c in enumerate(used)))
    # merge near-twins greedily by area, count groups covering >= 3%
    order = sorted(range(len(used)), key=lambda i: -area[used[i]]); groups = []
    for i in order:
        for gr in groups:
            if d[i, gr[0]] < 12: gr.append(i); break
        else: groups.append([i])
    distinct = sum(1 for gr in groups if sum(area[used[i]] for i in gr) >= 0.03)
    chroma = float(sum(area[c] * np.hypot(lab[i][1], lab[i][2]) for i, c in enumerate(used)))   # Lab C*, area-weighted
    return dict(contiguity=inbig / n, separation=sep, distinct=distinct, chroma=chroma)
def rank(x):
    x = np.asarray(x, float); r = x.argsort().argsort(); return 100 * r / (len(x) - 1)
if __name__ == '__main__':
    keys = sorted(art, key=lambda k: tuple(map(int, k.split('-'))))
    rows = []
    for k in keys:
        m = measure(*parse(art[k])); w, i = map(int, k.split('-')); m.update(key=k, world=w, index=i, n=(w - 1) * 71 + i - 1); rows.append(m)
    rc, rs, rd, rh = (rank([r[k] for r in rows]) for k in ('contiguity', 'separation', 'distinct', 'chroma'))
    for r, c, s, d, h in zip(rows, rc, rs, rd, rh):
        r['colour'] = 0.45 * s + 0.3 * h + 0.25 * d; r['ease'] = (c + r['colour']) / 2
    with open(os.path.join(ROOT, 'build', 'ease.csv'), 'w', newline='') as f:
        wr = csv.DictWriter(f, ['n', 'key', 'world', 'index', 'contiguity', 'separation', 'distinct', 'chroma', 'colour', 'ease']); wr.writeheader()
        for r in rows: wr.writerow({k: (round(v, 3) if isinstance(v, float) else v) for k, v in r.items()})
    print('levels', len(rows))
