"""Finds the same artwork in two places, whatever the title or museum: ORB features on the 384 px artwork crops
(native Resources/Reveal/<w>-<i>.webp), matched with a ratio test and a homography check.
python3 sameimage.py game            -> build/sameimage-game.json  (pairs of different objects showing one image)
python3 sameimage.py cand FILE...    -> for each candidate crop image, the game pictures it matches"""
import cv2, json, sys, os, glob, numpy as np
from build_art import ORDER
ROOT = os.path.dirname(os.path.abspath(__file__))
REV = os.path.join(ROOT, '..', '..', 'native', 'Sandfall', 'Resources', 'Reveal')
orb = cv2.ORB_create(500)
def feats(img):
    g = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY) if img.ndim == 3 else img
    g = cv2.resize(g, (384, 384))
    return orb.detectAndCompute(g, None)
def match(a, b):
    (ka, da), (kb, db) = a, b
    if da is None or db is None or len(da) < 10 or len(db) < 10: return 0
    m = cv2.BFMatcher(cv2.NORM_HAMMING).knnMatch(da, db, k=2)
    good = [x[0] for x in m if len(x) == 2 and x[0].distance < 0.75 * x[1].distance]
    if len(good) < 12: return len(good) // 3
    src = np.float32([ka[g.queryIdx].pt for g in good]); dst = np.float32([kb[g.trainIdx].pt for g in good])
    H, mask = cv2.findHomography(src, dst, cv2.RANSAC, 6.0)
    return int(mask.sum()) if mask is not None else 0
def game():
    keys, objs = [], []
    for w, k in enumerate(ORDER):
        for i, p in enumerate(json.load(open(os.path.join(ROOT, 'picks', k + '.json')))):
            keys.append((k, i, w, p.get('from', f'{w + 1}-{i + 1}'))); objs.append((p['src'], str(p['id'])))
    cache = os.path.join(ROOT, 'build', 'orb.npz')
    F = []
    for k, i, w, frm in keys:
        im = cv2.imread(os.path.join(REV, f'{frm}.webp'))
        F.append(feats(im))
    return keys, objs, F
if __name__ == '__main__':
    keys, objs, F = game()
    if sys.argv[1] == 'game':
        # pairs of different objects by the same named artist (two prints, two versions, a study): the cases where
        # one image turns up as two museum objects. Anonymous textiles and pots are one-off objects.
        import re, collections
        artist = []
        for w, k in enumerate(ORDER):
            for p in json.load(open(os.path.join(ROOT, 'picks', k + '.json'))):
                a = re.sub(r'[^a-z]', '', (p.get('artist') or '').lower())
                artist.append(a if len(a) > 5 and not re.search(r'unknown|american|china|india|egypt|japan|turkey|iran|peru|greek|attic|nasca|wari|inca|moche|navajo|french|english|german|italian|islamic|persia|mexic|coptic', a) else '')
        by = collections.defaultdict(list)
        for j, a in enumerate(artist):
            if a: by[a].append(j)
        pairs = [(a, b) for js in by.values() for x, a in enumerate(js) for b in js[x + 1:] if objs[a] != objs[b]]
        print(len(pairs), 'pairs to check'); out = []
        for a, b in pairs:
            s = match(F[a], F[b])
            if s >= 25: out.append(dict(a=keys[a][:2], b=keys[b][:2], inliers=s))
        json.dump(out, open(os.path.join(ROOT, 'build', 'sameimage-game.json'), 'w'), indent=0)
        print(len(out), 'pairs')
    if sys.argv[1] == 'cand':
        # each candidate (build/cands-WORLD.json entries) against every game picture
        for W in sys.argv[2:]:
            cands = json.load(open(os.path.join(ROOT, 'build', f'cands-{W}.json')))
            for c in cands:
                im = cv2.imread(c['img']); x, y, s = c['crop']; f = feats(im[y:y + s, x:x + s])
                best = max(((match(f, F[j]), j) for j in range(len(F))), default=(0, 0))
                c['match'] = best[0]; c['matchKey'] = keys[best[1]][:2]
            json.dump(cands, open(os.path.join(ROOT, 'build', f'cands-{W}.json'), 'w'), ensure_ascii=False)
            print(W, [(k, c['match']) for k, c in enumerate(cands) if c['match'] >= 25])
