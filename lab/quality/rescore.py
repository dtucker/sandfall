"""Q5: re-score every level after the Q4 redraws.
    python3 quality/rescore.py   (from lab/, after score.js) -> quality/richness.json, quality/q5-report.txt
Looks = richness against the ORIGINAL 2,556 pictures' percentiles (the same fixed yardstick Q4 used), so the
cut of 25 means the same thing before and after. Fun = scores.csv from the new bot run.
"""
import csv, gzip, json, os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
ARTD = os.path.join(HERE, '..', '..', 'art')
sys.path.insert(0, HERE)
import artfeat
orig = json.load(gzip.open(os.path.join(ARTD, 'hi_all.orig.json.gz')))
cols = {'entropy': 1, 'edge_density': 1, 'bg_share': -1, 'palette': 1}
def feats_of(a):
    artfeat.ART['_t'] = a; return artfeat.feats('_t')
FO = {k: feats_of(a) for k, a in orig.items()}
ref = {c: np.sort([f[c] * s for f in FO.values()]) for c, s in cols.items()}
def rich(f): return 100 * np.mean([np.searchsorted(ref[c], f[c] * s) / len(ref[c]) for c, s in cols.items()])
rows = {int(r['n']): r for r in csv.DictReader(open(os.path.join(HERE, 'scores.csv')))}
cur = artfeat.ART
R = {n: rich(artfeat.feats(f"{r['world']}-{r['index']}")) for n, r in rows.items()}
json.dump({str(n): round(v, 1) for n, v in R.items()}, open(os.path.join(HERE, 'richness.json'), 'w'))
main = [n for n, r in rows.items() if r['mode'] in ('belt', 'slide', 'blocks')]
nonpour = [n for n, r in rows.items() if r['mode'] != 'pour']
out = []
p = lambda *a: out.append(' '.join(str(x) for x in a))
p('levels', len(rows))
p('looks: non-pour under 25:', sum(R[n] < 25 for n in nonpour), ' median', round(float(np.median([R[n] for n in nonpour])), 1),
  ' (originals median', round(float(np.median([rich(FO[f"{rows[n]['world']}-{rows[n]['index']}"]) for n in nonpour])), 1), ')')
fun = {n: int(rows[n]['fun']) for n in main}
p('fun: main-mode under 35:', sum(v < 35 for v in fun.values()), ' median', int(np.median(list(fun.values()))))
for flag in ('hard-fail', 'error', 'unplayed', 'same-colour-jars', 'near-repeat', 'name-repeat'):
    hit = [n for n, r in rows.items() if flag in r['flags']]
    p(f'flag {flag}:', len(hit), hit[:20])
p('bottom 15 fun:')
for n in sorted(main, key=lambda n: fun[n])[:15]:
    r = rows[n]; p(f"  {n:5} {r['mode']:6} fun {fun[n]:3} rich {R[n]:4.0f}  {r['name'][:28]:28} {r['flags']}")
p('bottom 10 looks (non-pour):')
for n in sorted(nonpour, key=lambda n: R[n])[:10]:
    r = rows[n]; p(f"  {n:5} {r['mode']:6} rich {R[n]:4.0f}  {r['name'][:28]}")
open(os.path.join(HERE, 'q5-report.txt'), 'w').write('\n'.join(out) + '\n')
print('\n'.join(out))
