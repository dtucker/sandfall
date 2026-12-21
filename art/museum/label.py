"""Museum wall-label facts for the plaque before each level: the medium and the artist's line (nationality, dates),
from each museum's open API. Writes build/label.json {"<world>-<index>": {"medium": ..., "bio": ...}}; cached.
Then `python3 label.py --put` copies them into native Resources/Reveal/credits.json.
    python3 label.py [--put]"""
import json, os, glob, re, sys, time, urllib.request
from concurrent.futures import ThreadPoolExecutor
ROOT = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(ROOT, 'build', 'label.json')
CRED = os.path.join(ROOT, '..', '..', 'native', 'Sandfall', 'Resources', 'Reveal', 'credits.json')
have = json.load(open(OUT)) if os.path.exists(OUT) else {}
clean = lambda s: re.sub(r'\s+', ' ', s).strip(' ;,') if s else ''

def get(url):
    for t in range(3):
        try:
            return json.load(urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': 'JarNouveau/1.0 (art credits)'}), timeout=30))
        except Exception:
            time.sleep(2 + 3 * t)
    return None

def label(p):
    s, i = p['src'], p['id']; m = b = ''
    if s == 'aic':
        d = get(f'https://api.artic.edu/api/v1/artworks/{i}?fields=medium_display,artist_display')
        if d:
            m = d['data'].get('medium_display') or ''; a = (d['data'].get('artist_display') or '').split('\n')
            g = re.search(r'\(([^()]*\d{4}[^()]*)\)\s*$', a[0])   # one line: "Paul Gauguin (French, 1848–1903)"
            b = a[1] if len(a) > 1 else (g.group(1) if g else '')
    elif s == 'met':
        d = get(f'https://collectionapi.metmuseum.org/public/collection/v1/objects/{i}')
        if d:
            m = d.get('medium') or ''; nat = d.get('artistNationality') or ''
            y0, y1 = d.get('artistBeginDate') or '', d.get('artistEndDate') or ''
            b = ', '.join(x for x in (nat, f'{y0}–{y1}' if y0 and y1 and y1 != '9999' else '') if x)
    elif s == 'cma':
        d = get(f'https://openaccess-api.clevelandart.org/api/artworks/{i}')
        if d:
            m = d['data'].get('technique') or ''; cr = d['data'].get('creators') or []
            if cr: g = re.search(r'\(([^)]*)\)', cr[0].get('description') or ''); b = g.group(1) if g else ''
    elif s == 'loc':
        d = get(f'https://www.loc.gov/item/{i}/?fo=json'); it = (d or {}).get('item', {})
        mm = it.get('medium') or []; m = '; '.join(mm) if isinstance(mm, list) else mm
    return {'medium': clean(m), 'bio': clean(b)}

def tidy_bio(b):
    # only a plain "Nationality, 1840–1926" line (museums also list publishers, printers, workshops here)
    b = re.sub(r'(\d)\s*-\s*(\d|c\.)', r'\1–\2', b or '')
    return b if re.fullmatch(r"[A-Z][A-Za-z' ,/()-]{2,40}, (born |active |c\. )?\d{3,4}(–(c\. )?\d{3,4})?", b) else ''

def tidy_medium(m, n=64):
    m = (m or '').split(';')[0].strip(' .,')
    if len(m) > n:
        cut = m[:n]; m = (cut[:cut.rfind(',')] if ',' in cut[20:] else cut[:cut.rfind(' ')]).strip(' ,') + '…'
    return m[:1].upper() + m[1:]

if '--put' in sys.argv:
    c = json.load(open(CRED)); n = 0
    for k, v in c.items():
        lab = have.get(k, {})
        for f, t in (('medium', tidy_medium), ('bio', tidy_bio)):
            x = t(lab.get(f))
            if x: v[f] = x; n += 1
            else: v.pop(f, None)
    json.dump(c, open(CRED, 'w'), ensure_ascii=False); print('put', n, 'facts into', len(c), 'credits'); sys.exit()
redo = '--redo-aic' in sys.argv
todo = [p for f in glob.glob(os.path.join(ROOT, 'picks', '*.json')) for p in json.load(open(f))
        if p.get('from') and (p['from'] not in have or (redo and p['src'] == 'aic' and not have[p['from']]['bio']))]
print(len(todo), 'to fetch', flush=True)
with ThreadPoolExecutor(8) as ex:
    for p, l in zip(todo, ex.map(label, todo)): have[p['from']] = l
json.dump(have, open(OUT, 'w'), indent=0, ensure_ascii=False)
print(sum(1 for v in have.values() if v['medium']), 'mediums,', sum(1 for v in have.values() if v['bio']), 'bios of', len(have))
