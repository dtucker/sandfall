"""Gather a world's candidate pool from the museums. python3 pool.py WORLD_KEY -> pools/WORLD_KEY.json"""
import json, os, sys
import sources as S
WORLDS = json.load(open(os.path.join(os.path.dirname(__file__), 'worlds.json')))

def gather(key):
    w = WORLDS[key]; seen = set(); out = []
    lo, hi = w['years']
    for src, q, kw in w['queries']:
        try: recs = getattr(S, src)(q, limit=w.get('per_query', 120), **kw)
        except Exception as e: print('fail', src, q, e); continue
        n = 0
        for r in recs:
            k = (r['src'], r['id'])
            if k in seen: continue
            y = r.get('year') or S.year_of(r.get('date'))
            if y is None or not (lo <= y <= hi): continue
            if w.get('artists') and not any(a.lower() in (r['artist'] or '').lower() for a in w['artists']): continue
            if w.get('must'):
                import re
                if not re.search(w['must'], ' '.join([r.get('title') or '', r.get('kind') or '', r.get('artist') or '']), re.I): continue
            kind = (r.get('kind') or '').lower()
            if any(x in kind for x in w.get('skip_kinds', [])): continue
            seen.add(k); out.append(r); n += 1
        print(f'{src:4} {q[:40]:40} {len(recs):4} -> {n}')
    os.makedirs('pools', exist_ok=True)
    json.dump(out, open(f'pools/{key}.json', 'w'), indent=0)
    print(key, len(out))

if __name__ == '__main__': gather(sys.argv[1])
