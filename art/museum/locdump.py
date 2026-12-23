"""Dump a whole loc.gov collection (title, date, subjects, image) to build/loc-<slug>.json. python3 locdump.py SLUG [q]"""
import json, sys, time, subprocess, urllib.parse, os
slug = sys.argv[1]; q = sys.argv[2] if len(sys.argv) > 2 else ''
out, page = [], 1
while True:
    url = f'https://www.loc.gov/collections/{slug}/?' + urllib.parse.urlencode({'fo': 'json', 'c': int(os.environ.get('LOC_C', 100)), 'sp': page, **({'q': q} if q else {})})
    for k in range(5):
        raw = subprocess.run(['curl', '-s', '--max-time', '90', '--retry', '3', url], capture_output=True).stdout
        try: d = json.loads(raw); break
        except ValueError: time.sleep(3 + 3 * k)
    else: raise SystemExit(f'page {page} kept failing')
    rs = d.get('results', [])
    for r in rs:
        out.append({k: r.get(k) for k in ('title', 'date', 'subject', 'image_url', 'url', 'contributor', 'rights', 'description', 'partof')})
    print(page, len(rs), flush=True)
    if not rs or not d.get('pagination', {}).get('next'): break
    page += 1
os.makedirs(os.path.join(os.path.dirname(__file__), 'build'), exist_ok=True)
json.dump(out, open(os.path.join(os.path.dirname(__file__), 'build', f'loc-{slug}{"-" + q if q else ""}.json'), 'w'))
print('total', len(out))
