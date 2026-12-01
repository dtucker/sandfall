"""Q2: build the fix lists from the calibrated scores.
    python3 quality/fixlist.py [looks_cut=20]   (from lab/) -> quality/fixlist.csv, quality/out/threshold-sheet.png

Looks: `richness` (art/feature percentiles: colour entropy, edge density, palette size, background share; equal
weights, no fitting) agrees with Dan's looks ratings at Spearman +0.68; the Q1 looks score agreed at -0.10, so
Q1's looks metrics are kept only as hard flags. A level goes on the looks list if richness < cut, Dan rated looks
<= 2, or Claude flagged it by eye.
Fun: Dan rated almost everything 4-5, including levels the bots call trivial; the Q1 fun score agrees only +0.35.
So the fun list is the extreme bottom (fun < 35) plus Dan's low-fun levels; Q3 adds the 'no usable pot visible at
the start' audit Dan asked for.
"""
import csv, json, os, sys, gzip
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import artfeat
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
cut = float(sys.argv[1]) if len(sys.argv) > 1 else 25  # Dan chose 25 (2026-12-01)
rows = {int(r['n']): r for r in csv.DictReader(open(os.path.join(HERE, 'scores.csv')))}
rat = {r['n']: r for r in json.load(open(os.path.join(HERE, 'ratings.json')))}
F = {n: artfeat.feats(f"{r['world']}-{r['index']}") for n, r in rows.items()}
cols = {'entropy': 1, 'edge_density': 1, 'bg_share': -1, 'palette': 1}
ref = {c: np.sort([F[n][c] * s for n in F]) for c, s in cols.items()}
rich = {n: 100 * np.mean([np.searchsorted(ref[c], F[n][c] * s) / len(F) for c, s in cols.items()]) for n in F}
out = []
for n, r in sorted(rows.items()):
    why = []
    if rich[n] < cut: why.append(f'looks:richness {rich[n]:.0f}')
    if n in rat and rat[n]['looks'] <= 2: why.append('looks:Dan ' + str(rat[n]['looks']))
    if 'claude-eye' in r['flags']: why.append('looks:claude-eye')
    if r['mode'] in ('belt', 'slide', 'blocks') and int(r['fun']) < 35: why.append(f"fun:score {r['fun']}")
    if n in rat and rat[n]['fun'] <= 2: why.append('fun:Dan ' + str(rat[n]['fun']))
    if why:
        fix = 'replace' if any(w.startswith('looks') for w in why) and any(w.startswith('fun') for w in why) else \
              'redraw' if why[0].startswith('looks') else 'reroll'
        out.append({'n': n, 'world': r['world'], 'index': r['index'], 'mode': r['mode'], 'name': r['name'],
                    'fix': fix, 'why': '; '.join(why), 'note': rat.get(n, {}).get('note', '')})
with open(os.path.join(HERE, 'fixlist.csv'), 'w', newline='') as f:
    w = csv.DictWriter(f, fieldnames=list(out[0])); w.writeheader(); w.writerows(out)
json.dump({str(n): round(v, 1) for n, v in rich.items()}, open(os.path.join(HERE, 'richness.json'), 'w'))
from collections import Counter
print('cut', cut, Counter(o['fix'] for o in out), 'total', len(out))

# a sheet of pictures around the cut, so Dan can see where the line falls
from PIL import Image, ImageDraw
ART = artfeat.ART
bands = [(5, 12), (12, 18), (18, 22), (22, 28), (28, 35), (45, 60)]
rnd = np.random.default_rng(7)
S, P = 120, 8
sheet = Image.new('RGB', (P + 6 * (S + P), P + len(bands) * (S + 26 + P) + 4), '#fbf8f2')
d = ImageDraw.Draw(sheet)
for bi, (lo, hi) in enumerate(bands):
    pool = [n for n in rows if lo <= rich[n] < hi and rows[n]['mode'] != 'pour']
    for k, n in enumerate(rnd.choice(pool, 6, replace=False)):
        a = ART[f"{rows[n]['world']}-{rows[n]['index']}"]
        pal = {c: tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) for c, h in a['pal'].items()}
        im = Image.new('RGB', (len(a['rows'][0]), len(a['rows'])))
        im.putdata([pal[c] for row in a['rows'] for c in row])
        x, y = P + k * (S + P), P + bi * (S + 26 + P)
        sheet.paste(im.resize((S, S), Image.NEAREST), (x, y))
        d.text((x, y + S + 3), f"{rows[n]['name'][:18]}", fill='#1d1b22')
        d.text((x, y + S + 14), f"richness {rich[n]:.0f}", fill='#6b6672')
sheet.save(os.path.join(HERE, 'out', 'threshold-sheet.png'))
