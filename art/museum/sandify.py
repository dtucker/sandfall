"""Public-domain artwork -> 192x192 sand picture with a few flat, clearly different colours.
crop -> flatten (mean shift) -> k-means in Lab -> despeckle (mode filter + small-region merge) -> fold colours that
are too close (CIEDE2000 < 16) or too small (< 1.5%)."""
import sys, json, cv2, numpy as np
from skimage.color import deltaE_ciede2000
N = 192

def lab(c):  # c: (...,3) uint8 RGB
    return cv2.cvtColor(np.uint8(c).reshape(-1, 1, 3), cv2.COLOR_RGB2LAB).reshape(-1, 3).astype(float) * [100 / 255, 1, 1] - [0, 128, 128]

def de(a, b): return float(deltaE_ciede2000(lab([a])[0], lab([b])[0]))

def mode3(idx, k, r=3):
    oh = np.stack([(idx == i).astype(np.float32) for i in range(k)])
    oh = np.stack([cv2.boxFilter(o, -1, (r, r), normalize=False) for o in oh])
    return oh.argmax(0)

def boost(rgb, chroma=1.5, contrast=1.15):
    l = cv2.cvtColor(rgb, cv2.COLOR_RGB2LAB).astype(np.float32)
    lo, hi = np.percentile(l[..., 0], [2, 98])          # stretch pale prints and dark paintings to full range
    if hi - lo > 10: l[..., 0] = (l[..., 0] - lo) * (235 / (hi - lo)) + 10
    l[..., 0] = np.clip((l[..., 0] - 128) * contrast + 128, 0, 255)
    l[..., 1:] = np.clip((l[..., 1:] - 128) * chroma + 128, 0, 255)
    return cv2.cvtColor(l.astype(np.uint8), cv2.COLOR_LAB2RGB)

def sandify(path, crop, k=14, chroma=1.5, maxc=7, speck=6, smooth=3):
    img = path if isinstance(path, np.ndarray) else cv2.cvtColor(cv2.imread(path), cv2.COLOR_BGR2RGB)
    x, y, s = crop
    img = img[y:y + s, x:x + s]
    big = cv2.resize(img, (N * 3, N * 3), interpolation=cv2.INTER_AREA)
    big = cv2.pyrMeanShiftFiltering(cv2.cvtColor(big, cv2.COLOR_RGB2BGR), 12, 28)
    big = cv2.cvtColor(big, cv2.COLOR_BGR2RGB)
    sm = boost(cv2.resize(big, (N, N), interpolation=cv2.INTER_AREA), chroma)
    L = lab(sm).astype(np.float32)
    _, lbl, cen = cv2.kmeans(L, k, None, (cv2.TERM_CRITERIA_EPS + cv2.TERM_CRITERIA_MAX_ITER, 50, 0.2), 8, cv2.KMEANS_PP_CENTERS)
    pal_all = [tuple(int(v) for v in np.median(sm.reshape(-1, 3)[lbl.ravel() == i], 0)) for i in range(k)]
    share = [(lbl == i).mean() for i in range(k)]
    # pick colours biggest first, keeping only ones clearly different (CIEDE2000 >= 16) from every colour kept
    pal = []
    for i in sorted(range(k), key=lambda i: -share[i]):
        if share[i] >= 0.012 and all(de(pal_all[i], q) >= 16 for q in pal) and len(pal) < maxc: pal.append(pal_all[i])
    def assign():
        P = lab(pal); d = ((L[:, None, :] - P[None].astype(np.float32)) ** 2).sum(-1)
        return d.argmin(1).reshape(N, N)
    idx = assign()
    for _ in range(2): idx = mode3(idx, len(pal), smooth)
    while True:  # a colour left with too little sand is dropped
        sh = [(idx == i).mean() for i in range(len(pal))]
        i = int(np.argmin(sh))
        if sh[i] >= 0.015: break
        pal.pop(i); idx = mode3(assign(), len(pal))
    # small specks (< 6 cells) join the colour around them
    for i in range(len(pal)):
        n, cc, st, _ = cv2.connectedComponentsWithStats((idx == i).astype(np.uint8), connectivity=4)
        for c in range(1, n):
            if st[c, cv2.CC_STAT_AREA] < speck:
                m = cc == c
                ring = cv2.dilate(m.astype(np.uint8), np.ones((3, 3), np.uint8)).astype(bool) & ~m
                vals = idx[ring]; vals = vals[vals != i]
                if len(vals): idx[m] = np.bincount(vals).argmax()
    live = sorted(set(idx.ravel().tolist()), key=lambda i: -(idx == i).sum())
    remap = {o: n for n, o in enumerate(live)}
    return np.vectorize(remap.get)(idx), [pal[i] for i in live]

def render_sand(idx, pal, scale=3):
    rgb = np.array(pal, np.float32)[idx]
    h = (np.arange(N * N, dtype=np.uint32) * 2654435761 >> 13) % 1000 / 1000.0
    jit = (0.92 + 0.13 * h.reshape(N, N))[..., None]
    out = np.clip(rgb * jit, 0, 255).astype(np.uint8)
    return cv2.resize(out, (N * scale, N * scale), interpolation=cv2.INTER_NEAREST)


def sandify_hi(path, crop, k=14, chroma=1.5, maxc=6, speck=16, smooth=5, up=3):
    """Like sandify, but picks colours and cleans shapes at 3x size, then takes each cell's most common colour
    (as art/redraw.py does for SVGs): outlines and small shapes survive better than when quantizing at 192."""
    img = path if isinstance(path, np.ndarray) else cv2.cvtColor(cv2.imread(path), cv2.COLOR_BGR2RGB)
    x, y, s = crop
    big = cv2.resize(img[y:y + s, x:x + s], (N * up, N * up), interpolation=cv2.INTER_AREA)
    big = cv2.cvtColor(cv2.pyrMeanShiftFiltering(cv2.cvtColor(big, cv2.COLOR_RGB2BGR), 10, 24), cv2.COLOR_BGR2RGB)
    big = boost(big, chroma)
    L = lab(big).astype(np.float32)
    sub = L[::7]
    _, lbl, cen = cv2.kmeans(sub, k, None, (cv2.TERM_CRITERIA_EPS + cv2.TERM_CRITERIA_MAX_ITER, 40, 0.2), 4, cv2.KMEANS_PP_CENTERS)
    flat = big.reshape(-1, 3)
    pal_all = [tuple(int(v) for v in np.median(flat[::7][lbl.ravel() == i], 0)) for i in range(k)]
    share = [(lbl == i).mean() for i in range(k)]
    pal = []
    for i in sorted(range(k), key=lambda i: -share[i]):
        if share[i] >= 0.012 and all(de(pal_all[i], q) >= 16 for q in pal) and len(pal) < maxc: pal.append(pal_all[i])
    def assign(P):
        PL = lab(P).astype(np.float32); out = np.zeros(len(L), np.int32); best = np.full(len(L), 1e9, np.float32)
        for j, c in enumerate(PL):
            d = ((L - c) ** 2).sum(1); m = d < best; best[m] = d[m]; out[m] = j
        return out.reshape(N * up, N * up)
    while True:
        idx = assign(pal)
        for _ in range(2): idx = mode3(idx, len(pal), smooth)
        # down to 192: each cell's most common colour among its up x up block
        oh = np.stack([(idx == i).reshape(N, up, N, up).sum((1, 3)) for i in range(len(pal))])
        cell = oh.argmax(0)
        sh = np.bincount(cell.ravel(), minlength=len(pal)) / cell.size
        if sh.min() >= 0.015 or len(pal) <= 3: break
        pal.pop(int(sh.argmin()))
    idx = cell
    for i in range(len(pal)):
        n, cc, st, _ = cv2.connectedComponentsWithStats((idx == i).astype(np.uint8), connectivity=4)
        for c in range(1, n):
            if st[c, cv2.CC_STAT_AREA] < speck:
                m = cc == c
                ring = cv2.dilate(m.astype(np.uint8), np.ones((3, 3), np.uint8)).astype(bool) & ~m
                vals = idx[ring]; vals = vals[vals != i]
                if len(vals): idx[m] = np.bincount(vals).argmax()
    live = sorted(set(idx.ravel().tolist()), key=lambda i: -(idx == i).sum())
    remap = np.zeros(len(pal), int)
    for n_, o in enumerate(live): remap[o] = n_
    return remap[idx], [pal[i] for i in live]
