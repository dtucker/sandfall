"""Palette variety (Dan, 2026-12-22: "lots of these levels are yellow red orange black and brown ... order the levels
so they minimize the same colour palette for multiple levels in a row"). For the named worlds only (others keep their
level numbers, so saved stars stay on their pictures):
  - drops the most all-warm pictures (yellow/orange/red/brown/black only) past a share of the world (--drop F),
  - keeps the 3 easiest first, then walks the ease ramp choosing, from the next few, the picture least like the last
    two (weighted colour histogram),
and renumbers everything in place: ../hi_all.json.gz, Reveal webp + credits, picks 'from', build/label.json.
    python3 vary.py WORLD... [--drop 0.15] [--dry]"""
import json, gzip, os, sys, colorsys, numpy as np
from build_art import ORDER, ROOT
REV = os.path.join(ROOT, '..', '..', 'native', 'Sandfall', 'Resources', 'Reveal')
HI = os.path.join(ROOT, '..', 'hi_all.json.gz')
args = [a for k, a in enumerate(sys.argv[1:]) if not a.startswith('--') and sys.argv[k] != '--drop']
DRY = '--dry' in sys.argv
DROP = float(sys.argv[sys.argv.index('--drop') + 1]) if '--drop' in sys.argv else 0.0
art = json.load(gzip.open(HI, 'rt')); cred = json.load(open(os.path.join(REV, 'credits.json')))
lab = json.load(open(os.path.join(ROOT, 'build', 'label.json')))

def sig(a):
    """Colour histogram, weighted by grains: 12 hues (x2: pale/strong) + 3 neutrals (dark, mid, light)."""
    cnt = {}
    for r in a['rows']:
        for ch in r: cnt[ch] = cnt.get(ch, 0) + 1
    h = np.zeros(27); warm = 0; tot = sum(cnt.values())
    for ch, n in cnt.items():
        x = a['pal'][ch]; r, g, b = (int(x[i:i + 2], 16) / 255 for i in (1, 3, 5))
        hh, l, s = colorsys.rgb_to_hls(r, g, b)
        if s < 0.18 or l < 0.12 or l > 0.93:
            h[24 + min(2, int(l * 3))] += n; w = l < 0.3
        else:
            h[int(hh * 12) % 12 * 2 + (1 if s > 0.5 else 0)] += n; w = hh < 0.17 or hh > 0.95
        warm += n if w else 0
    return h / tot, warm / tot

for wk in args:
    w = ORDER.index(wk) + 1
    picks = json.load(open(os.path.join(ROOT, 'picks', wk + '.json')))
    keys = [f'{w}-{i + 1}' for i in range(len(picks))]
    S = [sig(art[k]) for k in keys]
    idx = list(range(len(keys)))
    if DROP:
        warmest = sorted((i for i in idx if S[i][1] > 0.9), key=lambda i: -S[i][1])[:int(len(keys) * DROP)]
        print(wk, 'drop', [picks[i]['title'][:30] for i in warmest]); idx = [i for i in idx if i not in warmest]
    sim = lambda a, b: float(np.minimum(S[a][0], S[b][0]).sum())   # histogram overlap, 0-1
    order = idx[:3]; rest = idx[3:]
    while rest:
        win = rest[:int(os.environ.get("WIN", 5))]
        best = min(win, key=lambda i: (sim(i, order[-1]) + 0.5 * (sim(i, order[-2]) if len(order) > 1 else 0), rest.index(i)))
        order.append(best); rest.remove(best)
    before = np.mean([sim(idx[j], idx[j + 1]) for j in range(len(idx) - 1)])
    after = np.mean([sim(order[j], order[j + 1]) for j in range(len(order) - 1)])
    print(wk, len(keys), '->', len(order), 'neighbour overlap', round(before, 2), '->', round(after, 2))
    if DRY: continue
    old = {k: (art.pop(k), cred.pop(k, None), lab.pop(k, None)) for k in keys}
    webp = {k: open(os.path.join(REV, k + '.webp'), 'rb').read() for k in keys}
    for k in keys: os.remove(os.path.join(REV, k + '.webp'))
    newp = []
    for j, i in enumerate(order):
        k, nk = keys[i], f'{w}-{j + 1}'
        a, c, l = old[k]; art[nk] = a
        if c is not None: cred[nk] = c
        if l is not None: lab[nk] = l
        open(os.path.join(REV, nk + '.webp'), 'wb').write(webp[k])
        p = picks[i]; p['from'] = nk; newp.append(p)
    json.dump(newp, open(os.path.join(ROOT, 'picks', wk + '.json'), 'w'), indent=1, ensure_ascii=False)
if not DRY:
    json.dump(art, gzip.open(HI, 'wt'))
    json.dump(cred, open(os.path.join(REV, 'credits.json'), 'w'), ensure_ascii=False, separators=(',', ':'))
    json.dump(lab, open(os.path.join(ROOT, 'build', 'label.json'), 'w'), indent=0, ensure_ascii=False)
    print('written')
