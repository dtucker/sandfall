"""Q4, Haunted Hollow: its flat silhouettes on black are the world's style; they lacked a setting. Each weak picture
keeps its subject (href="orig") and gets a night scene behind it: purple sky, stars, a graveyard skyline with a
fence, a fog band. Colours reuse the world's own (black, bone, grey) plus one night purple.
    python3 art/hauntframe.py KEY...      (writes art/redraw/<key>.svg)
"""
import json, gzip, os, sys, random
H = os.path.dirname(os.path.abspath(__file__))
A = json.load(gzip.open(os.path.join(H, 'hi_all.orig.json.gz')))
names = json.load(open(os.path.join(H, 'redraw', 'names.json')))
lum = lambda h: 0.3 * int(h[1:3], 16) + 0.59 * int(h[3:5], 16) + 0.11 * int(h[5:7], 16)
for k in sys.argv[1:]:
    a = A[k]; f = ''.join(a['rows']); pal = a['pal']
    bgc = max(pal, key=f.count)
    darkest = min(pal.values(), key=lum); lightest = max(pal.values(), key=lum)
    if lum(pal[bgc]) > 150: darkest = '#151515'
    # a picture with its own ground along the bottom keeps full size, so the ground meets the frame's edge
    grounded = sum(c != bgc for c in a['rows'][-1]) > 0.5 * len(a['rows'][-1])
    r = random.Random(k)
    stars = ''.join(f'<circle cx="{r.randint(4, 188)}" cy="{r.randint(4, 70)}" r="{r.choice([1.5, 2, 2.5])}" fill="{lightest}"/>' for _ in range(14))
    stones = ''
    x = 2
    while x < 186:
        w = r.randint(12, 20); h = r.randint(14, 26)
        stones += f'<path d="M{x} 192 V{176 - h + w // 2} a{w / 2} {w / 2} 0 0 1 {w} 0 V192Z" fill="{darkest}"/>' if r.random() < 0.55 else ''
        x += w + r.randint(4, 14)
    fence = ''.join(f'<path d="M{i} 192 V158 l3 -6 l3 6 V192Z" fill="{darkest}"/>' for i in range(0, 192, 12))
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 192 192">\n<!-- {names[k]}, Haunted Hollow: original silhouette kept, set in a night graveyard (art/hauntframe.py) -->\n'
           f'<rect width="192" height="192" fill="#3a2a5a"/>{stars}\n'
           f'<path d="M0 150 C30 140 60 152 96 144 C130 136 160 150 192 142 V192 H0Z" fill="#2a1f40"/>\n'
           f'{fence}<rect y="166" width="192" height="4" fill="{darkest}"/>{stones}\n'
           f'<rect y="182" width="192" height="10" fill="{darkest}"/>\n'
           + (f'<image href="orig" x="20" y="10" width="152" height="152"/>\n</svg>\n' if not grounded else
              f'<image href="orig" x="0" y="0" width="192" height="192"/>\n</svg>\n'))
    open(os.path.join(H, 'redraw', k + '.svg'), 'w').write(svg)
print('written', len(sys.argv) - 1)
