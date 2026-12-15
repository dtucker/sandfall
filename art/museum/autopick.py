"""Convert every work in a pool (best square of each), score it, keep the passable ones.
python3 autopick.py POOL [shard nshards] -> pools/POOL-auto-<shard>.json"""
import json, sys, cv2, numpy as np
import sources as S, sandify as Z, details as D
pool = json.load(open(f'pools/{sys.argv[1]}.json'))
sh, ns = (int(sys.argv[2]), int(sys.argv[3])) if len(sys.argv) > 3 else (0, 1)
skip = ('spread', 'volume', 'page from', 'album', 'book', 'calligraphy', 'poem')
out = []
# cheap first pass (colour, shapes, not one flat colour) on every work; only the best TOP get the full conversion
TOP = int(__import__('os').environ.get('TOP', '170'))
def cheap(r):
    try:
        im = cv2.imread(S.fetch(r)); im = cv2.cvtColor(im, cv2.COLOR_BGR2RGB); return D.score(im)
    except Exception: return -9
cand = [(k, r) for k, r in enumerate(pool) if not any(s in r['title'].lower() for s in skip)]
if len(cand) > TOP:
    import concurrent.futures as cf
    with cf.ThreadPoolExecutor(6) as ex: sc = list(ex.map(lambda kr: cheap(kr[1]), cand))
    cand = [kr for _, kr in sorted(zip(sc, cand), key=lambda t: -t[0])[:TOP]]
keep = {k for k, _ in cand}
for k, r in enumerate(pool):
    if k % ns != sh or k not in keep: continue
    try:
        f = S.fetch(r); img = cv2.cvtColor(cv2.imread(f), cv2.COLOR_BGR2RGB)
        x, y, s, sc = D.pick(img, 1, sizes=(1.0, 0.85, 0.7), min_px=300)[0]
        idx, pal = Z.sandify_hi(img, (x, y, s))
    except Exception as e: print('skip', k, e); continue
    share = np.bincount(idx.ravel(), minlength=len(pal)) / idx.size
    g = idx; edges = ((g[1:] != g[:-1]).sum() + (g[:, 1:] != g[:, :-1]).sum()) / g.size
    ok = len(pal) >= 3 and share.max() <= 0.65 and share.min() >= 0.015
    q = sc + 0.25 * len(pal) - 4 * max(0, edges - 0.22) - 2 * max(0, share.max() - 0.5)
    out.append(dict(pool=k, src=r['src'], id=r['id'], crop=[x, y, s], colours=len(pal), maxshare=round(float(share.max()), 2),
                    edges=round(float(edges), 3), q=round(float(q), 2), ok=bool(ok), title=r['title'], artist=r['artist'],
                    date=r['date'], credit=r['credit'], page=r['page'], img=f))
json.dump(out, open(f'pools/{sys.argv[1]}-auto-{sh}.json', 'w'))
print('done', len(out))
