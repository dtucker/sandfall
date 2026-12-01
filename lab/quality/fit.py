"""Q2: fit the fun and looks weights to Dan's ratings.

    1. Pull Dan's ratings from the rating artifact (db tools: db_list on collection `ratings`) into
       quality/ratings.json as a list of {n, fun, looks, note}.
    2. python3 quality/fit.py            -> agreement now, fitted weights, agreement after, and a leave-one-out check

Fit: non-negative least squares of Dan's 1-5 rating on the 0-1 metric columns of scores.csv (f_* for fun, l_* for
looks), scaled to sum to 100 like the weights in score.js. With 30 ratings the fit is coarse, so it is blended
half-and-half with the current weights (shrinkage) and checked leave-one-out; keep the old weights for any score
where the blend doesn't beat them on held-out levels.
"""
import csv, json, os, sys
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
rows = {int(r['n']): r for r in csv.DictReader(open(os.path.join(HERE, 'scores.csv')))}
rat = [r for r in json.load(open(os.path.join(HERE, 'ratings.json'))) if r.get('fun') or r.get('looks')]

FUN_W = {'choices': 20, 'thinking': 20, 'aha': 10, 'pace': 15, 'busywork': 10, 'length': 10, 'variety': 10, 'colour': 5}
LOOKS_W = {'specks': 20, 'readability': 20, 'balance': 15, 'contrast': 15, 'jaggies': 10, 'world': 10, 'board': 5, 'repeat': 5}


def rank(a):
    a = np.asarray(a, float); o = a.argsort(); r = np.empty(len(a)); r[o] = np.arange(len(a))
    for v in np.unique(a):  # average ties
        m = a == v; r[m] = r[m].mean()
    return r


def spearman(a, b):
    if len(a) < 3: return float('nan')
    return float(np.corrcoef(rank(a), rank(b))[0, 1])


def nnls(X, y, iters=5000, lr=0.05):
    w = np.full(X.shape[1], 1.0 / X.shape[1])
    for _ in range(iters):
        g = X.T @ (X @ w - y) / len(y); w = np.maximum(0, w - lr * g)
    return w


def fit(kind, prefix, W):
    lv = [r for r in rat if r.get(kind) and int(r['n']) in rows and rows[int(r['n'])]['mode'] not in ('pour', 'tilt')]
    keys = list(W)
    X = np.array([[float(rows[int(r['n'])][prefix + k]) for k in keys] for r in lv])
    y = np.array([float(r[kind]) for r in lv])
    old = np.array([W[k] for k in keys], float); old /= old.sum()
    now = spearman(X @ old, y)

    def blend(Xt, yt):
        w = nnls(Xt - Xt.mean(0), yt - yt.mean())
        w = w / w.sum() if w.sum() > 0 else old
        return 0.5 * w + 0.5 * old
    new = blend(X, y)
    after = spearman(X @ new, y)
    # leave-one-out: does the blend rank held-out levels better than the old weights?
    loo = np.array([X[i] @ blend(np.delete(X, i, 0), np.delete(y, i)) for i in range(len(y))])
    held = spearman(loo, y)
    print(f'\n{kind}: {len(y)} rated main-mode levels')
    print(f'  agreement (Spearman) with current weights {now:+.2f}; fitted {after:+.2f}; fitted, held out {held:+.2f}')
    print('  weights  ' + '  '.join(f'{k} {W[k]}->{round(100 * v)}' for k, v in zip(keys, new)))
    # where Dan and the score disagree most: worth a look by eye
    sc = X @ old; d = rank(sc) - rank(y)
    for i in np.argsort(-abs(d))[:5]:
        r = lv[i]; print(f"  disagree: {r['n']:5} {rows[int(r['n'])]['mode']:6} Dan {r[kind]} score {round(100 * sc[i])}  {r.get('note') or ''}")
    return dict(zip(keys, (round(100 * v) for v in new))), now, held


fw = fit('fun', 'f_', FUN_W)
lw = fit('looks', 'l_', LOOKS_W)
json.dump({'fun': fw[0], 'looks': lw[0], 'agreement': {'fun': [fw[1], fw[2]], 'looks': [lw[1], lw[2]]}},
          open(os.path.join(HERE, 'out', 'fit.json'), 'w'), indent=1)
bonus = [r for r in rat if rows.get(int(r['n']), {}).get('mode') in ('pour', 'tilt')]
for r in bonus: print(f"bonus {r['n']} {rows[int(r['n'])]['mode']}: Dan fun {r.get('fun')} looks {r.get('looks')}, score fun {rows[int(r['n'])]['fun']} looks {rows[int(r['n'])]['looks']}")
