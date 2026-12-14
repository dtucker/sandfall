"""Pick good square details of a work: windows that are colourful, have shapes, and aren't one flat colour."""
import cv2, numpy as np
def colourful(rgb):
    r, g, b = [rgb[..., i].astype(float) for i in range(3)]
    rg, yb = r - g, 0.5 * (r + g) - b
    return np.hypot(rg.std(), yb.std()) + 0.3 * np.hypot(rg.mean(), yb.mean())
def score(win):
    t = cv2.resize(win, (64, 64), interpolation=cv2.INTER_AREA)
    lab = cv2.cvtColor(t, cv2.COLOR_RGB2LAB).reshape(-1, 3).astype(np.float32)
    _, lbl, _ = cv2.kmeans(lab, 6, None, (3, 10, 1.0), 2, cv2.KMEANS_PP_CENTERS)
    sh = np.bincount(lbl.ravel(), minlength=6) / lbl.size
    ent = -(sh[sh > 0] * np.log2(sh[sh > 0])).sum()
    e = cv2.Canny(cv2.cvtColor(t, cv2.COLOR_RGB2GRAY), 60, 140).mean() / 255
    big = sh.max()
    return colourful(t) / 40 + ent / 2.6 + min(e * 6, 1) - max(0, big - 0.55) * 3
def pick(img, n=5, sizes=(1.0, 0.7, 0.5, 0.36), min_px=420):
    h, w = img.shape[:2]; m = min(h, w); cand = []
    for f in sizes:
        s = int(m * f)
        if s < min_px: continue
        st = max(1, s // 3)
        for y in range(0, h - s + 1, st):
            for x in range(0, w - s + 1, st):
                cand.append((score(img[y:y + s, x:x + s]) + 0.15 * f, x, y, s))
    cand.sort(reverse=True); out = []
    for sc, x, y, s in cand:
        def iou(o):
            ox, oy, os_ = o[1:]; ix = max(0, min(x + s, ox + os_) - max(x, ox)); iy = max(0, min(y + s, oy + os_) - max(y, oy))
            i = ix * iy; return i / (s * s + os_ * os_ - i)
        if all(iou(o) < 0.2 for o in out): out.append((sc, x, y, s))
        if len(out) >= n: break
    return [(x, y, s, round(sc, 2)) for sc, x, y, s in out]
