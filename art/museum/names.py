"""M8: short level names from the picks' artwork titles, unique within each world.
python3 names.py -> build/names.json {world key: [71 names]} and prints a sample."""
import json, os, re
from build_art import ORDER, ROOT, OUT

MAX = 30

def clean(t):
    t = re.sub(r'<[^>]+>', '', t or 'Untitled').strip()
    q = re.search(r'["“]([^"”]{3,})["”]', t)                      # '"The Fox and the Drum", Folio from ...' -> quoted part
    if q: t = q.group(1)
    t = re.split(r',\s*(?:Folio|folio|from |page|Page|leaf|Leaf|Plate|plate|No\.|no\.)', t)[0]
    t = re.sub(r'\s*\((?:recto|verso|[^)]{25,})\)', '', t)           # drop long parentheticals
    t = re.sub(r'^(Terracotta|Black-Figure|Red-Figure)\s+', '', t)
    t = re.sub(r'\s+', ' ', t).strip(' ,.;:')
    t = t[:1].upper() + t[1:]
    if len(t) > MAX: t = t[:MAX].rsplit(' ', 1)[0].rstrip(' ,;:-(') + '…'
    return t

def who(p):
    a = (p.get('artist') or '').split(',')[0].split(' (')[0].strip()
    if not a or re.search(r'unknown|anonymous|painter|group|class|workshop|attributed|style|school|islamic|greek|roman|egypt|american|french|english|indian|chinese|japanese|persian|ottoman|coptic|peru|\\d', a, re.I): return ''
    w = a.split()[-1]
    return w if w[:1].isupper() and len(w) > 2 else ''

def roman(k):
    out = ''
    for v, r in ((10, 'X'), (9, 'IX'), (5, 'V'), (4, 'IV'), (1, 'I')):
        while k >= v: out += r; k -= v
    return out

def year(p):
    d = p.get('date') or ''
    if re.search(r'B\.?C|BCE|A\.?H', d): return ''
    m = re.search(r'\b(1[0-9]{3})\b', d)
    return m.group(1) if m else ''

names = {}
for key in ORDER:
    picks = json.load(open(os.path.join(ROOT, 'picks', key + '.json')))
    base = [clean(p['title']) for p in picks]
    out, seen = [], {}
    for p, b in zip(picks, base):
        n = b
        if base.count(b) > 1:   # same title more than once in the world: add the maker, else the year
            if who(p) and len(b) + len(who(p)) + 3 <= MAX + 4: n = f'{b} · {who(p)}'
            elif year(p) and '…' not in b and len(b) + 6 <= MAX + 4: n = f'{b}, {year(p)}'
        seen[n] = seen.get(n, 0) + 1
        if seen[n] > 1: n = f'{n} {roman(seen[n])}'
        out.append(n)
    names[key] = out
json.dump(names, open(os.path.join(OUT, 'names.json'), 'w'), indent=0, ensure_ascii=False)
for key in ['persian', 'samplers', 'greek-vases', 'wpa-life']: print(key, names[key][:8])
print('longest', max((len(n), n) for v in names.values() for n in v))
