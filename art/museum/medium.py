"""Fetches each in-game artwork's medium (for the museum plaque before a level) from its museum's open API.
Writes build/medium.json {"<world>-<index>": "Oil on canvas", ...}; cached, so re-runs only fetch what's missing.
    python3 medium.py"""
import json, os, glob, re, time, urllib.request
from concurrent.futures import ThreadPoolExecutor
ROOT = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(ROOT, 'build', 'medium.json')
have = json.load(open(OUT)) if os.path.exists(OUT) else {}

def get(url):
    for t in range(3):
        try:
            req = urllib.request.Request(url, headers={'User-Agent': 'JarNouveau/1.0 (art credits)'})
            return json.load(urllib.request.urlopen(req, timeout=30))
        except Exception:
            time.sleep(2 + 3 * t)
    return None

def medium(p):
    s, i = p['src'], p['id']
    if s == 'aic':
        d = get(f'https://api.artic.edu/api/v1/artworks/{i}?fields=medium_display'); return d and d['data'].get('medium_display')
    if s == 'met':
        d = get(f'https://collectionapi.metmuseum.org/public/collection/v1/objects/{i}'); return d and d.get('medium')
    if s == 'cma':
        d = get(f'https://openaccess-api.clevelandart.org/api/artworks/{i}'); return d and d['data'].get('technique')
    if s == 'loc':
        d = get(f'https://www.loc.gov/item/{i}/?fo=json')
        m = d and (d.get('item', {}).get('medium') or d.get('item', {}).get('format'))
        return ('; '.join(m) if isinstance(m, list) else m)
    return None

todo = []
for f in glob.glob(os.path.join(ROOT, 'picks', '*.json')):
    for p in json.load(open(f)):
        if p.get('from') and p['from'] not in have: todo.append(p)
print(len(todo), 'to fetch')
with ThreadPoolExecutor(8) as ex:
    for p, m in zip(todo, ex.map(medium, todo)):
        have[p['from']] = (re.sub(r'\s+', ' ', m).strip() if m else '')
json.dump(have, open(OUT, 'w'), indent=0, ensure_ascii=False)
print(sum(1 for v in have.values() if v), 'of', len(have), 'have a medium')
