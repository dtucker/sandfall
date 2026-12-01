import json, re, sys
src = sys.argv[1] if len(sys.argv) > 1 else 'art3/levels_cp.json'
art = json.load(open(src)); s = open('sandfall.html').read()
def enc(a):
    pal = ''.join(k + v[1:].lower() for k, v in a['pal'].items())
    flat = ''.join(a['rows']); out = []; p = 0
    while p < len(flat):
        q = p
        while q < len(flat) and flat[q] == flat[p]: q += 1
        out.append((str(q - p) if q - p > 1 else '') + flat[p]); p = q
    return pal + '|' + ''.join(out)
n = 0
for k, a in art.items():
    pat = re.compile(r"^  '" + re.escape(k) + r"': '[^']*',$", re.M)
    s, c = pat.subn(f"  '{k}': '{enc(a)}',", s); assert c == 1, k; n += c
open('sandfall.html', 'w').write(s); print('replaced', n)
