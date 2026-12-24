"""N24 (Dan, 2026-12-24: "seems unbeatable. Make it a little easier ... see if anything else takes that much work"):
re-rolls for the hardest levels, chosen for less work rather than more fun.
    python3 quality/pickease.py LEVELS.json [--write]   (from lab/, after fetchroll.sh into out/reroll.jsonl)
A salt counts only if all three bots finish (search, greedy, random: no dead ends). It's kept when today's layout
leaves the greedy bot stuck, or when it takes at least a fifth fewer moves, as long as it's not much less fun
(score within 10 of today's)."""
import json, re, sys, os
from collections import defaultdict
HERE = os.path.dirname(os.path.abspath(__file__))
want = set(json.load(open(sys.argv[1])))
recs = defaultdict(list)
for l in open(os.path.join(HERE, 'out', 'reroll.jsonl')):
    r = json.loads(l)
    if 'error' not in r and r['n'] in want: recs[r['n']].append(r)
pick, rows = {}, []
for n, rs in sorted(recs.items()):
    base = next((r for r in rs if r['salt'] == 0), None)
    if not base: continue
    ok = [r for r in rs if r['salt'] and r['won'] and r['gWon'] and r['rWon']]
    base_ok = base['won'] and base['gWon'] and base['rWon']
    calm = [r for r in ok if r['score'] >= base['score'] - 10] or ([] if base_ok else ok)
    best = min(calm, key=lambda r: (r['moves'], -r['score']), default=None)
    keep = best is not None and (not base_ok or best['moves'] <= 0.8 * base['moves'])
    rows.append((n, base['mode'], base['moves'], base_ok, best and best['moves'], keep))
    print(f"{n:5} {base['mode']:6} today {base['moves']:4} moves {'ok ' if base_ok else 'BAD'}  best "
          f"{best['salt'] if best else '-':>2} {best['moves'] if best else '-':>4} moves  {'KEEP' if keep else 'stay'}")
    if keep: pick[n] = (base['mode'], best['salt'])
print(len(pick), 'kept of', len(rows), '; still not finished by every bot:', [n for n, _, _, ok, b, k in rows if not ok and not k])
if '--write' in sys.argv and pick:
    p = os.path.join(HERE, '..', 'sandfall.html'); s = open(p).read()
    for name, modes in (('LEVEL_SALT', ('belt', 'slide')), ('BLOCK_SALT', ('blocks',))):
        m = re.search(r"const %s = \{(.*?)\};" % name, s)
        d = {int(k): int(v) for k, v in re.findall(r"(\d+):(\d+)", m.group(1))}
        d.update({n: salt for n, (mode, salt) in pick.items() if mode in modes})
        s = s.replace(m.group(0), 'const %s = {' % name + ','.join(f'{k}:{v}' for k, v in sorted(d.items())) + '};')
    open(p, 'w').write(s)
    print('written', len(pick))
