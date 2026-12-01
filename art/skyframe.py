"""Q4, Sky Islands: small subjects on flat sky. Keep each subject (href="orig") and give it a layered sky:
deeper blue overhead, a warm band at the horizon, little floating islands far off and a cloud bank below.
Night pictures (navy sky) get stars and a pale band instead.   python3 art/skyframe.py KEY...
"""
import json, gzip, os, sys, random
H = os.path.dirname(os.path.abspath(__file__))
A = json.load(gzip.open(os.path.join(H, 'hi_all.orig.json.gz')))
names = json.load(open(os.path.join(H, 'redraw', 'names.json')))
lum = lambda h: 0.3 * int(h[1:3], 16) + 0.59 * int(h[3:5], 16) + 0.11 * int(h[5:7], 16)
for k in sys.argv[1:]:
    a = A[k]; f = ''.join(a['rows']); pal = a['pal']; bg = pal[max(pal, key=f.count)]
    r = random.Random(k); night = lum(bg) < 80
    if night:
        top, mid, low = '#1e2a48', bg, '#4a5a8a'
    else:
        top, mid, low = '#5a88c8', bg, '#f2c8a0'
    isl = ''
    for x, y, s in [(r.randint(6, 40), r.randint(40, 70), r.uniform(0.6, 1)), (r.randint(150, 180), r.randint(30, 60), r.uniform(0.5, 0.9))]:
        isl += (f'<g transform="translate({x} {y}) scale({s:.2f})"><path d="M-16 0 H16 L4 18 Z" fill="#8a8a92"/>'
                f'<ellipse cx="0" cy="0" rx="18" ry="6" fill="#4a7a40"/><circle cx="-4" cy="-8" r="7" fill="#4a7a40"/></g>')
    stars = ''.join(f'<circle cx="{r.randint(4, 188)}" cy="{r.randint(4, 120)}" r="2" fill="#f2e6c8"/>' for _ in range(16)) if night else ''
    clouds = ''.join(f'<circle cx="{x}" cy="{184 - (x * 7) % 14}" r="{16 + (x * 3) % 10}" fill="#f4f2ec"/>' for x in range(0, 200, 24))
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 192 192">\n<!-- {names[k]}, Sky Islands: original subject kept in a layered sky (art/skyframe.py) -->\n'
           f'<rect width="192" height="192" fill="{mid}"/><rect width="192" height="44" fill="{top}"/>'
           f'<rect y="44" width="192" height="10" fill="{top}" opacity="1"/>'
           f'<path d="M0 120 C60 112 130 126 192 116 V150 H0Z" fill="{low}"/>{stars}{isl}{clouds}\n'
           f'<image href="orig" x="0" y="0" width="192" height="192"/>\n</svg>\n')
    open(os.path.join(H, 'redraw', k + '.svg'), 'w').write(svg)
print('written', len(sys.argv) - 1)
