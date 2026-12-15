"""Fill a world to 71 automatically: best detail of each work (by detail score), best works first, then second
details. python3 autofill.py WORLD -> calls addfill with the chosen candidate numbers"""
import json, sys, subprocess
W = sys.argv[1]; picks = json.load(open(f'picks/{W}.json')); fill = json.load(open(f'pools/{W}-fill.json'))
need = 71 - len(picks)
byw = {}
for i, c in enumerate(fill): byw.setdefault((c['src'], c['id']), []).append((c['sc'], i))
rounds = [sorted(v, reverse=True) for v in byw.values()]
chosen = []
for r in range(4):
    layer = sorted([v[r] for v in rounds if len(v) > r], reverse=True)
    for sc, i in layer:
        if len(chosen) < need: chosen.append(i)
print(W, 'need', need, 'chose', len(chosen))
subprocess.run(['python3', 'addfill.py', W, ','.join(map(str, chosen))])
