"""Q3: choose re-rolls from out/reroll.jsonl and write them into sandfall.html (LEVEL_SALT / BLOCK_SALT).
    python3 quality/pickroll.py [--write]   (from lab/)
A salt is kept only if search wins, greedy and random also finish (no dead ends), and its fun beats today's
(salt 0) by 8+ points. Slide re-rolls also prefer fewer moves (Dan found a 358-move slide level a chore).
"""
import json, re, sys, os
from collections import defaultdict
HERE = os.path.dirname(os.path.abspath(__file__))
recs = defaultdict(list)
for l in open(os.path.join(HERE, 'out', 'reroll.jsonl')):
    r = json.loads(l)
    if 'error' not in r: recs[r['n']].append(r)
pick = {}
for n, rs in sorted(recs.items()):
    base = next((r for r in rs if r['salt'] == 0), None)
    if not base: continue
    def val(r): return r['score'] - (0.02 * max(0, r['moves'] - 150) if r['mode'] == 'slide' else 0)
    ok = [r for r in rs if r['salt'] and r['won'] and r['gWon'] and r['rWon']]
    best = max(ok, key=val, default=None)
    keep = best is not None and (not base['won'] or val(best) >= val(base) + 8)   # M8: a puzzle search can't win always takes a winnable re-roll
    print(f"{n:5} {base['mode']:6} today {base['score']:3} ({base['moves']} moves)  best salt {best['salt'] if best else '-':>2} "
          f"{best['score'] if best else '-':>3} ({best['moves'] if best else '-'} moves)  {'KEEP' if keep else 'stay'}")
    if keep: pick[n] = (base['mode'], best['salt'])
if '--write' in sys.argv and pick:
    p = os.path.join(HERE, '..', 'sandfall.html'); s = open(p).read()
    for name, modes in (('LEVEL_SALT', ('belt', 'slide')), ('BLOCK_SALT', ('blocks',))):
        m = re.search(r"const %s = \{(.*?)\};" % name, s)
        d = {int(k): int(v) for k, v in re.findall(r"(\d+):(\d+)", m.group(1))}
        d.update({n: salt for n, (mode, salt) in pick.items() if mode in modes})
        s = s.replace(m.group(0), 'const %s = {' % name + ','.join(f'{k}:{v}' for k, v in sorted(d.items())) + '};')
    open(p, 'w').write(s)
    print('written', pick)
