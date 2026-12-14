"""Rough supply survey: free-to-use works per movement at AIC + Cleveland, and the share that are colourful,
shapely pictures (a sample of up to 36 checked). est = pool x share (Met adds more on top)."""
import json, sys, os, cv2, numpy as np, concurrent.futures as cf
import sources as S, details as D
M = json.load(open('survey.json'))
names = sys.argv[1:] or list(M)
def check(r):
    try:
        f = S.fetch(r); im = cv2.imread(f)
        if im is None: return False
        im = cv2.cvtColor(im, cv2.COLOR_BGR2RGB); t = cv2.resize(im, (96, 96), interpolation=cv2.INTER_AREA)
        lab = cv2.cvtColor(t, cv2.COLOR_RGB2LAB).reshape(-1, 3).astype(np.float32)
        _, lbl, _ = cv2.kmeans(lab, 5, None, (3, 10, 1.0), 2, cv2.KMEANS_PP_CENTERS)
        big = np.bincount(lbl.ravel(), minlength=5).max() / lbl.size
        return D.colourful(t) > 22 and big < 0.62
    except Exception: return False
res = {}
if os.path.exists('survey-out.json'): res = json.load(open('survey-out.json'))
for name in names:
    (lo, hi), qs = M[name]; seen = set(); pool = []
    for q in qs:
        for fn in (S.aic, S.cma):
            try: recs = fn(q, limit=300)
            except Exception: recs = []
            for r in recs:
                y = r.get('year') if r.get('year') is not None else S.year_of(r.get('date'))
                k = (r['src'], r['id'])
                if k in seen or y is None or not (lo <= y <= hi): continue
                hay = ' '.join([r.get('artist') or '', r.get('title') or '', r.get('kind') or '']).lower()
                if not any(w.lower().strip('-') in hay for w in q.replace('-', ' ').split() if len(w) > 3): continue
                kind = (r.get('kind') or '').lower()
                if any(x in kind for x in ('photograph', 'book', 'drawing')): continue
                seen.add(k); pool.append(r)
    import random; random.seed(0); smp = random.sample(pool, min(36, len(pool)))
    with cf.ThreadPoolExecutor(6) as ex: ok = int(sum(ex.map(check, smp)))
    share = ok / len(smp) if smp else 0
    res[name] = dict(pool=len(pool), sample=len(smp), colour_ok=ok, est=round(len(pool) * share))
    print(f"{name:34} pool {len(pool):5}  colour {ok:2}/{len(smp):2}  est {res[name]['est']:5}", flush=True)
    json.dump(res, open('survey-out.json', 'w'), indent=1)
