"""Six poster worlds (Dan, 2026-12-22: "make all the poster levels ... lean posters early"). Chosen by eye from
build/cands-<sheet>.png (indexes into build/cands-<sheet>.json); each square is re-cut inside the poster, away from
the scanner's colour bars and backdrop. python3 newposters.py -> picks/<world>.json"""
import json, cv2, numpy as np
import sandify as Z, details as D
CHOICE = json.load(open('newposters.json'))
used_ids = set()
import glob
for f in glob.glob('picks/*.json'):
    if any(f.endswith(f'/{w}.json') for w in CHOICE): continue
    for p in json.load(open(f)): used_ids.add((p.get('src'), str(p.get('id'))))

def poster_box(img):
    """The poster inside the scan: drop outer rows/cols that are dark backdrop or that hold the colour bars."""
    h, w = img.shape[:2]; g = cv2.cvtColor(img, cv2.COLOR_RGB2GRAY).astype(np.float32)
    hsv = cv2.cvtColor(img, cv2.COLOR_RGB2HSV)
    def bad_col(c): col = g[:, c]; return col.mean() < 45 or (np.abs(np.diff(col)) > 60).mean() > 0.04
    def bad_row(r): row = g[r]; return row.mean() < 45 or (np.abs(np.diff(row)) > 60).mean() > 0.04
    l, r, t, b = 0, w - 1, 0, h - 1
    lim = 0.2
    while l < w * lim and bad_col(l): l += 1
    while r > w * (1 - lim) and bad_col(r): r -= 1
    while t < h * lim and bad_row(t): t += 1
    while b > h * (1 - lim) and bad_row(b): b -= 1
    m = 0.035   # and a little more: the paper edge and any bar the test missed
    return int(l + w * m), int(t + h * m), int(r - w * m), int(b - h * m)

for world, items in CHOICE.items():
    picks, seen = [], set()
    for sheet, k in items:
        c = json.load(open(f'build/cands-{sheet}.json'))[k]
        key = (c['src'], str(c['id']))
        if key in seen or key in used_ids: print('dupe', world, sheet, k, c['title']); continue
        img = cv2.cvtColor(cv2.imread(c['img']), cv2.COLOR_BGR2RGB)
        x0, y0, x1, y1 = poster_box(img)
        sub = img[y0:y1, x0:x1]
        x, y, s, _ = D.pick(sub, 1, sizes=(1.0, 0.85, 0.7), min_px=min(300, min(sub.shape[:2])))[0]
        crop = [x + x0, y + y0, s]
        idx, pal = Z.sandify_hi(img, tuple(crop))
        picks.append(dict(src=c['src'], id=str(c['id']), crop=crop, title=c['title'], artist=c['artist'], date=c['date'],
                          credit=c['credit'], page=c['page'], converter='sandify_hi', colours=len(pal), url=None, img=c['img'],
                          added='2026-12-22'))
        seen.add(key)
    used_ids |= seen
    json.dump(picks, open(f'picks/{world}.json', 'w'), indent=1, ensure_ascii=False); print(world, len(picks))
