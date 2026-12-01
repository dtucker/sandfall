"""Q4: check redrawn pictures: richness (against the original 2,556 pictures' percentiles; must be >= 25),
colour count (4-7) and each colour's share (>= 1.5%, so no jar is a token jar).
    python3 art/redraw_check.py
"""
import gzip, json, os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'lab', 'quality'))
import artfeat
base = json.load(gzip.open(os.path.join(HERE, 'hi_all.orig.json.gz' if os.path.exists(os.path.join(HERE, 'hi_all.orig.json.gz')) else 'hi_all.json.gz')))
new = json.load(open(os.path.join(HERE, 'redrawn.json')))
cols = {'entropy': 1, 'edge_density': 1, 'bg_share': -1, 'palette': 1}
cache = os.path.join(HERE, 'redraw', 'out', 'ref.json')
if os.path.exists(cache): ref = {c: np.array(v) for c, v in json.load(open(cache)).items()}
else:
    F = [artfeat.feats(k) for k in base]
    ref = {c: np.sort([f[c] * s for f in F]) for c, s in cols.items()}
    json.dump({c: v.tolist() for c, v in ref.items()}, open(cache, 'w'))
def rich(a):
    artfeat.ART['_t'] = a; f = artfeat.feats('_t')
    return 100 * np.mean([np.searchsorted(ref[c], f[c] * s) / len(ref[c]) for c, s in cols.items()])
bad = 0
for k, a in sorted(new.items()):
    s = ''.join(a['rows']); n = len(s)
    share = sorted(((s.count(c) / n), c) for c in a['pal'])
    r = rich(a); before = rich(base[k])
    probs = []
    if r < 25: probs.append('richness')
    if not 4 <= len(a['pal']) <= 7: probs.append(f'{len(a["pal"])} colours')
    small = [f"{a['pal'][c]} {v:.1%}" for v, c in share if v < 0.015]
    if small: probs.append('small: ' + ', '.join(small))
    bad += bool(probs)
    print(f"{k:6} richness {before:3.0f} -> {r:3.0f}  colours {len(a['pal'])}  min {share[0][0]:.1%}  {'; '.join(probs) or 'ok'}")
print('problems', bad, 'of', len(new))
