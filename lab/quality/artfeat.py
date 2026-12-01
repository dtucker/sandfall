"""Q2: simple picture features from the source art, to see which ones track Dan's looks ratings.
    python3 quality/artfeat.py   (run from lab/) -> prints rank correlation of each feature with Dan's ratings
"""
import gzip, json, csv, os
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
ART = json.load(gzip.open(os.path.join(HERE, '..', '..', 'art', 'hi_all.json.gz')))


def hexrgb(h): return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float)


def feats(key):
    a = ART[key]; pal = a['pal']; g = np.array([list(r) for r in a['rows']])
    keys, counts = np.unique(g, return_counts=True); share = counts / counts.sum()
    bg = keys[counts.argmax()]
    f = {}
    f['palette'] = len(keys)
    f['colours_1pct'] = int((share >= 0.01).sum())
    f['entropy'] = float(-(share * np.log2(share)).sum())
    f['bg_share'] = float(share.max())
    edges = (g[1:, :] != g[:-1, :]).sum() + (g[:, 1:] != g[:, :-1]).sum()
    f['edge_density'] = edges / g.size
    rgb = {k: hexrgb(pal[k]) for k in keys}
    lum = {k: (rgb[k] @ [.299, .587, .114]) for k in keys}
    f['lum_range'] = max(lum.values()) - min(lum.values())
    sat = {k: (rgb[k].max() - rgb[k].min()) for k in keys}
    f['mean_sat'] = float(sum(sat[k] * s for k, s in zip(keys, share)))
    # hue variety among non-background colours (count distinct 30-degree hue bins with >=2% share)
    import colorsys
    bins = set()
    for k, s in zip(keys, share):
        if k == bg or s < 0.02: continue
        h, l, sv = colorsys.rgb_to_hls(*(rgb[k] / 255))
        bins.add('grey' if sv < 0.15 or l < 0.12 or l > 0.92 else int(h * 12))
    f['hue_bins'] = len(bins)
    # fine detail: share of pixels whose 3x3 neighbourhood has 3+ colours
    pad = np.pad(g, 1, mode='edge'); n = np.zeros(g.shape)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            n += (pad[1 + dy:1 + dy + g.shape[0], 1 + dx:1 + dx + g.shape[1]] != g)
    f['busy_px'] = float((n >= 4).mean())
    return f


if __name__ == '__main__':
    rows = {int(r['n']): r for r in csv.DictReader(open(os.path.join(HERE, 'scores.csv')))}
    rat = json.load(open(os.path.join(HERE, 'ratings.json')))
    def rk(a):
        a = np.asarray(a, float); o = a.argsort(); r = np.empty(len(a)); r[o] = np.arange(len(a))
        for v in np.unique(a): m = a == v; r[m] = r[m].mean()
        return r
    F = [feats(f"{rows[r['n']]['world']}-{rows[r['n']]['index']}") for r in rat]
    for kind in ('looks', 'fun'):
        y = [r[kind] for r in rat]
        out = sorted(((np.corrcoef(rk([f[k] for f in F]), rk(y))[0, 1], k) for k in F[0]), key=lambda t: -abs(t[0]))
        print(kind, '  '.join(f'{k} {v:+.2f}' for v, k in out))
    for r, f in sorted(zip(rat, F), key=lambda t: t[0]['looks']):
        print(r['n'], 'looks', r['looks'], {k: round(v, 3) for k, v in f.items()})
