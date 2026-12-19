"""Top-ups (Dan, 2026-12-18): append chosen candidates (indexes into build/cands-WORLD.json, picked by eye from
build/cands-WORLD.png: bold, colourful, unused) to picks/WORLD.json. Choices live in topups.json.
python3 topup.py WORLD... (only the worlds named; each world once)"""
import json, sys
T = json.load(open('topups.json'))
for w in sys.argv[1:]:
    cands = json.load(open(f'build/cands-{w}.json')); picks = json.load(open(f'picks/{w}.json'))
    have = {(p['src'], str(p['id'])) for p in picks}; added = 0
    for k in T[w]:
        c = cands[k]
        if c.get('match', 0) >= 25 or (c['src'], str(c['id'])) in have: print('skip', w, k, c['title']); continue
        picks.append(dict(src=c['src'], id=str(c['id']), crop=c['crop'], title=c['title'], artist=c['artist'], date=c['date'],
                          credit=c['credit'], page=c['page'], converter='sandify_hi', colours=c['colours'], url=c['url'], img=c['img'], added='2026-12-18'))
        have.add((c['src'], str(c['id']))); added += 1
    json.dump(picks, open(f'picks/{w}.json', 'w'), indent=1, ensure_ascii=False); print(w, '+', added, '->', len(picks))
