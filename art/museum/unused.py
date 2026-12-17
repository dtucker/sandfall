"""Drop pool works already in the game (same object, or for prints the same title and artist).
python3 unused.py POOL... -> pools/POOL-new.json"""
import json, sys, re, os
from build_art import ORDER
from dupes import PRINT_ARTISTS, norm
used, usedp = set(), set()
for k in ORDER:
    for p in json.load(open(f'picks/{k}.json')):
        used.add((p['src'], str(p['id']))); usedp.add((norm(p['title']), norm(p.get('artist'))))
for key in sys.argv[1:]:
    pool = json.load(open(f'pools/{key}.json')); out = []
    for r in pool:
        if (r['src'], str(r['id'])) in used: continue
        if norm(r.get('artist')) in PRINT_ARTISTS and (norm(r['title']), norm(r.get('artist'))) in usedp: continue
        out.append(r)
    json.dump(out, open(f'pools/{key}-new.json', 'w'), indent=0); print(key, len(pool), '->', len(out))
