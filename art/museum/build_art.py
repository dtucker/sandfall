"""M8: build the game's pictures from the museum picks.
python3 build_art.py SHARD NSHARDS  -> build/art-SHARD.json (sand pictures, keys 'world-index' 1-based)
                                        + build/reveal/<w>-<i>.jpg (the real artwork's crop, 384 px, for the reveal)
                                        + build/credits-SHARD.json
python3 build_art.py merge          -> ../hi_all.json.gz + build/credits.json
World order comes from MUSEUM in ../../lab/museum_themes.js."""
import json, sys, os, re, gzip, glob, cv2
import sandify as Z, sources as S

ROOT = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(ROOT, '..', '..', 'lab', 'museum_themes.js')).read()
ORDER = re.findall(r"^\s+\['([a-z0-9-]+)', '[a-z0-9*]+', ", src, re.M)
assert len(ORDER) == 36, ORDER
OUT = os.path.join(ROOT, 'build'); os.makedirs(os.path.join(OUT, 'reveal'), exist_ok=True)
LET = 'abcdefghij'

def image_for(p):
    if p.get('img') and os.path.exists(p['img']): return p['img']   # a new-made original's drawing, or a cached top-up
    hi = f"{S.CACHE}/{p['src']}/{p['id']}_hi.jpg"; lo = f"{S.CACHE}/{p['src']}/{p['id']}.jpg"
    f = hi if p.get('hires') else lo
    if not os.path.exists(f):
        f = S.hires(p) if p.get('hires') else S.fetch(p)
    return f

def one(w, i, p):
    img = cv2.cvtColor(cv2.imread(image_for(p)), cv2.COLOR_BGR2RGB)
    x, y, s = p['crop']
    idx, pal = Z.sandify_hi(img, (x, y, s))
    rows = [''.join(LET[v] for v in r) for r in idx]
    hexes = {LET[k]: '#%02x%02x%02x' % tuple(int(c) for c in col) for k, col in enumerate(pal)}
    crop = cv2.resize(img[y:y + s, x:x + s], (384, 384), interpolation=cv2.INTER_AREA)
    cv2.imwrite(os.path.join(OUT, 'reveal', f'{w + 1}-{i + 1}.jpg'), cv2.cvtColor(crop, cv2.COLOR_RGB2BGR), [cv2.IMWRITE_JPEG_QUALITY, 82])
    cred = {k: p.get(k, '') for k in ('title', 'artist', 'date', 'credit', 'page', 'src', 'id')}
    cred['detail'] = bool(p.get('detail'))
    return {'pal': hexes, 'rows': rows}, cred

if __name__ != '__main__': pass
elif sys.argv[1] == 'merge':
    art, creds = {}, {}
    for f in sorted(glob.glob(os.path.join(OUT, 'art-*.json'))): art.update(json.load(open(f)))
    for f in sorted(glob.glob(os.path.join(OUT, 'credits-*.json'))): creds.update(json.load(open(f)))
    assert len(art) == 36 * 71, len(art)
    json.dump(art, gzip.open(os.path.join(ROOT, '..', 'hi_all.json.gz'), 'wt'))
    json.dump(creds, open(os.path.join(OUT, 'credits.json'), 'w'), indent=0, ensure_ascii=False)
    print('merged', len(art)); sys.exit()

if __name__ == '__main__':
    sh, ns = int(sys.argv[1]), int(sys.argv[2])
    art, creds = {}, {}
    done = os.path.join(OUT, f'art-{sh}.json')
    if os.path.exists(done): art = json.load(open(done)); creds = json.load(open(os.path.join(OUT, f'credits-{sh}.json')))
    k = 0
    for w, key in enumerate(ORDER):
        picks = json.load(open(os.path.join(ROOT, 'picks', key + '.json')))
        assert len(picks) == 71, (key, len(picks))
        for i, p in enumerate(picks):
            k += 1
            if k % ns != sh or f'{w + 1}-{i + 1}' in art: continue
            art[f'{w + 1}-{i + 1}'], creds[f'{w + 1}-{i + 1}'] = one(w, i, p)
            if len(art) % 40 == 0:
                json.dump(art, open(done, 'w')); json.dump(creds, open(os.path.join(OUT, f'credits-{sh}.json'), 'w'))
                print(sh, len(art), flush=True)
    json.dump(art, open(done, 'w')); json.dump(creds, open(os.path.join(OUT, f'credits-{sh}.json'), 'w'))
    print('done', sh, len(art))
