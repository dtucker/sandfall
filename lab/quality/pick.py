"""Q2: pick the 30 levels Dan rates.

26 main-mode levels (belt 9, slide 9, blocks 8) laid out as a Latin hypercube: within each mode, the fun score's
range is cut into bands (equal-count, except narrow bottom-3% and top-3% end bands) and each band gets one level, and the looks bands are dealt out shuffled, so
both scores are covered end to end without the two being tied together. Plus 1 pour, 1 tilt and 2 levels Claude
flagged by eye. Shown in a shuffled order so the scores' trend isn't visible while rating.

    python3 quality/pick.py          -> quality/rate-levels.json
"""
import csv, json, random, os

HERE = os.path.dirname(os.path.abspath(__file__))
rows = list(csv.DictReader(open(os.path.join(HERE, 'scores.csv'))))
rnd = random.Random(20261201)
ok = [r for r in rows if int(r['index']) > 1]  # skip each world's first two levels (teaching levels)


def hypercube(mode, k):
    pool = sorted((r for r in ok if r['mode'] == mode and 'claude-eye' not in r['flags']), key=lambda r: int(r['fun']))
    looks_rank = {r['n']: i for i, r in enumerate(sorted(pool, key=lambda r: int(r['looks'])))}
    look_bands = list(range(k)); rnd.shuffle(look_bands)
    # the end bands are narrow (bottom and top 3%) so the extremes are really in the sample
    q = [0, .03] + [.03 + .94 * i / (k - 2) for i in range(1, k - 2)] + [.97, 1]
    cut = [round(x * len(pool)) for x in q]
    out = []
    for b in range(k):
        band = pool[cut[b]:cut[b + 1]]
        lb = look_bands[b]
        want = [r for r in band if cut[lb] <= looks_rank[r['n']] < cut[lb + 1]]
        out.append(rnd.choice(want or band))
    return out


pick = hypercube('belt', 9) + hypercube('slide', 9) + hypercube('blocks', 8)
pick += [rnd.choice([r for r in ok if r['mode'] == m]) for m in ('pour', 'tilt')]
eye = [r for r in ok if 'claude-eye' in r['flags'] and r['mode'] in ('belt', 'slide', 'blocks')]
pick += rnd.sample(eye, 2)
assert len({r['n'] for r in pick}) == 30
rnd.shuffle(pick)
out = [{'n': int(r['n']), 'world': int(r['world']), 'index': int(r['index']), 'mode': r['mode'], 'name': r['name'],
        'fun': int(r['fun']), 'looks': int(r['looks']), 'flags': r['flags']} for r in pick]
json.dump(out, open(os.path.join(HERE, 'rate-levels.json'), 'w'), indent=1)
for r in out:
    print(f"{r['n']:5} {r['mode']:6} fun {r['fun']:3} looks {r['looks']:3} {r['flags']:12} {r['name']}")
