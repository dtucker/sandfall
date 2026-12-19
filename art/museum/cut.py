"""One level per artwork (Dan, 2026-12-18). Every pick is tagged "from": its level key before this change ('w-i',
1-based) so its sand picture, reveal, credit and puzzle layout can move with it. Per world: the pick with the widest
crop stands for each artwork; a "Study/Sketch for X" goes when X is also in the world. python3 cut.py"""
import json, os, re, collections
from build_art import ORDER, ROOT
norm = lambda t: re.sub(r'[^a-z0-9]', '', (t or '').lower())
STUDY = re.compile(r'^(oil )?(study|sketch|final study|compositional study)( for| of)?\s*', re.I)
report = []
for w, k in enumerate(ORDER):
    f = os.path.join(ROOT, 'picks', k + '.json'); picks = json.load(open(f))
    for i, p in enumerate(picks): p.setdefault('from', f'{w + 1}-{i + 1}')
    best = {}
    for p in picks:
        key = (p['src'], str(p['id']))
        if key not in best or p['crop'][2] > best[key]['crop'][2]: best[key] = p
    keep = [p for p in picks if best[(p['src'], str(p['id']))] is p]
    titles = {norm(re.sub(r'[—–-].*$', '', p['title'])) for p in keep if not STUDY.match(p['title'])}
    out = []
    for p in keep:
        m = STUDY.match(p['title'])
        if m:
            rest = norm(re.sub(r'[—–-].*$', '', p['title'][m.end():].strip(' "\'“”')))
            if any(rest and (rest.startswith(t) or t.startswith(rest)) for t in titles if len(t) > 6): continue
        out.append(p)
    json.dump(out, open(f, 'w'), indent=1, ensure_ascii=False)
    report.append((k, len(picks), len(out)))
for k, a, b in report: print(f'{k:18} {a} -> {b}')
print('total', sum(r[1] for r in report), '->', sum(r[2] for r in report))
