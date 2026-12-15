"""Writes build/names.json into the MUSEUM_NAMES block of lab/sandfall.html and lab/museum_themes.js."""
import json, os, re
ROOT = os.path.dirname(os.path.abspath(__file__)); LAB = os.path.join(ROOT, '..', '..', 'lab')
names = json.load(open(os.path.join(ROOT, 'build', 'names.json')))
block = '  const MUSEUM_NAMES = ' + json.dumps(names, ensure_ascii=False) + ';\n'
for fn in ['sandfall.html', 'museum_themes.js']:
    p = os.path.join(LAB, fn); s = open(p).read()
    a = s.index('  const MUSEUM_NAMES = '); b = s.index('  // /MUSEUM_NAMES', a)
    open(p, 'w').write(s[:a] + block + s[b:]); print(fn, 'names', sum(len(v) for v in names.values()))
