"""Q4: keep a picture's original subject (href="orig") and give it a themed setting.
    python3 art/frame.py THEME KEY...     THEME: snow, sea, japan, rain, space, candy, cave, farm, town, plain
A subject whose own ground runs along the bottom stays full size; others shrink a little so the setting shows.
(Sports Day, Haunted Hollow and Sky Islands have their own scripts: sportsframe.py, hauntframe.py, skyframe.py.)
"""
import json, gzip, os, sys, random
H = os.path.dirname(os.path.abspath(__file__))
A = json.load(gzip.open(os.path.join(H, 'hi_all.orig.json.gz')))
names = json.load(open(os.path.join(H, 'redraw', 'names.json')))
lum = lambda h: 0.3 * int(h[1:3], 16) + 0.59 * int(h[3:5], 16) + 0.11 * int(h[5:7], 16)

def dots(r, n, col, y0=4, y1=150, rr=(2, 3)):
    return ''.join(f'<circle cx="{r.randint(4, 188)}" cy="{r.randint(y0, y1)}" r="{r.choice(rr)}" fill="{col}"/>' for _ in range(n))
def hills(col, y, amp, r):
    pts = ' '.join(f'L{x} {y + r.randint(-amp, amp)}' for x in range(0, 200, 24))
    return f'<path d="M0 192 V{y} {pts} V192Z" fill="{col}"/>'

THEMES = {
    'snow': lambda r, bg, dark: hills('#dfe9f0', 150, 6, r) + hills('#f4f6f8', 166, 4, r)
        + ''.join(f'<path d="M{x} 166 L{x + 10} {130 - r.randint(0, 20)} L{x + 20} 166Z" fill="#1a3a30"/>' for x in (r.randint(0, 20), r.randint(160, 172)))
        + dots(r, 22, '#f4f6f8', 4, 140),
    'sea': lambda r, bg, dark: f'<rect width="192" height="40" fill="#5aa0e0"/>' + dots(r, 10, '#c8e4f8', 40, 150, (3, 4, 5))
        + hills('#e8d6a0', 168, 5, r)
        + ''.join(f'<path d="M{x} 172 C{x - 6} 150 {x + 8} 140 {x} {118 - r.randint(0, 20)} C{x + 14} 140 {x + 14} 156 {x + 8} 172Z" fill="{c}"/>'
                  for x, c in ((r.randint(4, 20), '#e8735a'), (r.randint(166, 178), '#3d8a5a'), (r.randint(150, 160), '#e8735a'))),
    'rain': lambda r, bg, dark: hills('#5a6a8a', 160, 6, r) + f'<rect y="176" width="192" height="16" fill="#3a4a6a"/>'
        + ''.join(f'<path d="M{x} {y} l-4 12" stroke="#c8d8f0" stroke-width="2"/>' for x, y in ((r.randint(0, 192), r.randint(0, 150)) for _ in range(26)))
        + ''.join(f'<ellipse cx="{x}" cy="182" rx="10" ry="3" fill="#8aa0c8"/>' for x in (30, 100, 160)),
    'space': lambda r, bg, dark: '<path d="M-10 60 C40 20 90 90 140 40 C170 10 200 30 210 20 V70 C180 80 160 60 140 90 C90 140 40 70 -10 110Z" fill="#3a2a6a"/>' + dots(r, 26, '#f2e6c8', 4, 188, (1.5, 2, 2.5))
        + f'<circle cx="{r.choice([24, 168])}" cy="{r.choice([28, 164])}" r="16" fill="#5fa0c8"/>'
        + f'<path d="M0 192 C40 170 80 176 120 168 C150 162 172 170 192 166 V192Z" fill="#5a5a78"/>',
    'candy': lambda r, bg, dark: ''.join(f'<rect x="{i * 24}" y="0" width="12" height="192" fill="#ffffff" opacity="1"/>' for i in range(0)) 
        + hills('#f2a9c8', 160, 8, r) + hills('#8ad0e0', 174, 4, r) + dots(r, 18, '#f2d43a', 4, 140, (3,))
        + ''.join(f'<circle cx="{x}" cy="{150 - r.randint(0, 20)}" r="10" fill="#e84a6a"/><rect x="{x - 2}" y="{158 - r.randint(0, 4)}" width="4" height="20" fill="#ffffff"/>' for x in (r.randint(10, 24), r.randint(168, 182))),
    'cave': lambda r, bg, dark: f'<path d="M0 0 H192 V30 C160 44 130 20 96 34 C60 48 30 24 0 38Z" fill="#4a4038"/>'
        + ''.join(f'<path d="M{x} {28 + r.randint(0, 6)} L{x + 6} {54 + r.randint(0, 16)} L{x + 12} {30}Z" fill="#4a4038"/>' for x in (20, 70, 120, 168))
        + ''.join(f'<path d="M{x} 176 L{x + 8} {136 - r.randint(0, 20)} L{x + 16} 176Z" fill="#8fd0e0"/>' for x in (r.randint(2, 18), r.randint(160, 174)))
        + hills('#4a4038', 172, 4, r),
    'farm': lambda r, bg, dark: '<rect width="192" height="192" fill="#a8d4ec"/><circle cx="160" cy="34" r="16" fill="#f2d43a"/>'
        + hills('#9ac070', 110, 8, r)
        + (f'<g transform="translate({r.choice([6, 140])} 66)"><rect y="18" width="46" height="34" fill="#b8332a"/><path d="M-4 20 L23 0 L50 20Z" fill="#f4efe2"/><rect x="16" y="32" width="14" height="20" fill="#f4efe2"/></g>')
        + hills('#7ab050', 150, 6, r) + hills('#5a9040', 172, 4, r)
        + ''.join(f'<rect x="{x}" y="150" width="6" height="28" fill="#f4efe2"/>' for x in range(4, 192, 28))
        + '<path d="M0 158 H192 M0 168 H192" stroke="#f4efe2" stroke-width="3"/>',
    'town': lambda r, bg, dark: ''.join(f'<rect x="{x}" y="{168 - h}" width="{w}" height="{h}" fill="{c}"/>' for x, w, h, c in
        ((0, 30, 50, '#6a7a9a'), (30, 24, 70, '#8a9ab8'), (140, 26, 64, '#6a7a9a'), (166, 26, 44, '#8a9ab8')))
        + f'<rect y="168" width="192" height="24" fill="#4a4a58"/><path d="M0 180 H192" stroke="#f2d43a" stroke-width="3" stroke-dasharray="12 10"/>',
    'japan': lambda r, bg, dark: f'<rect y="162" width="192" height="30" fill="#2a4a9a"/>'
        + ''.join(f'<path d="M{x} 192 a12 12 0 0 1 24 0" fill="none" stroke="#f4efe2" stroke-width="3"/><path d="M{x + 12} 176 a12 12 0 0 1 24 0" fill="none" stroke="#f4efe2" stroke-width="3"/>' for x in range(-12, 192, 24))
        + '<path d="M0 22 C30 26 50 12 80 18" stroke="#3a2a24" stroke-width="5" fill="none"/>'
        + ''.join(f'<circle cx="{x}" cy="{y}" r="6" fill="#f2a9b8"/>' for x, y in ((10, 16), (30, 26), (52, 14), (72, 22), (150, 30), (176, 50), (120, 12)))
        + f'<circle cx="{r.choice([160, 170])}" cy="{r.choice([22, 26])}" r="16" fill="#c8372a"/>',
    'map': lambda r, bg, dark: '<path d="M0 0 H60 C50 24 24 34 0 38Z M192 150 C164 154 146 172 142 192 H192Z M192 0 V40 C176 36 164 20 160 0Z" fill="#4a7fa8"/>'
        + '<path d="M0 160 C20 150 36 160 40 192 H0Z" fill="#6a9a4a"/>'
        + '<path d="M150 50 C160 80 140 110 160 140" stroke="#a07a4a" stroke-width="4" stroke-dasharray="7 6" fill="none"/>'
        + '<path d="M152 142 L166 156 M166 142 L152 156" stroke="#c0392b" stroke-width="6"/>'
        + '<rect x="2" y="2" width="188" height="188" fill="none" stroke="#6a4a2a" stroke-width="5" stroke-dasharray="10 4"/>',
    'poster': lambda r, bg, dark: '<rect width="192" height="192" fill="#8ad0c8"/><circle cx="150" cy="44" r="26" fill="#f4ecd8"/>'
        + '<path d="M0 120 L40 96 L70 112 L110 88 L150 108 L192 92 V192 H0Z" fill="#5aa8a0"/>'
        + '<rect y="164" width="192" height="8" fill="#e8a838"/><rect y="176" width="192" height="8" fill="#d8503a"/><rect y="186" width="192" height="6" fill="#26405a"/>'
        + '<rect x="0" y="0" width="192" height="6" fill="#26405a"/>',
    'canyon': lambda r, bg, dark: '<rect width="192" height="192" fill="#f2c88a"/><rect width="192" height="50" fill="#e8a868"/>'
        + '<path d="M0 120 V80 H30 V70 H60 V120Z M140 120 V64 H160 V56 H192 V120Z" fill="#c8603a"/>'
        + '<path d="M0 90 H60 M140 76 H192" stroke="#a84a2a" stroke-width="4"/>'
        + hills('#d8783a', 140, 6, r) + hills('#b8582a', 168, 4, r)
        + ''.join(f'<path d="M{x} 168 V{136} a6 6 0 0 1 12 0 V168Z M{x - 8} 150 V140 a4 4 0 0 1 8 0 V150Z" fill="#5a8a4a"/>' for x in (r.randint(6, 20), r.randint(170, 176))),
    'bauhaus': lambda r, bg, dark: '<path d="M0 0 H54 A54 54 0 0 1 0 54Z" fill="#d6392b"/><rect x="150" y="0" width="42" height="18" fill="#1f4f9e"/>'
        + '<circle cx="176" cy="176" r="30" fill="#f3b61f"/><rect x="0" y="170" width="70" height="22" fill="#151515"/><rect x="180" y="40" width="12" height="80" fill="#151515"/>',
    'border': lambda r, bg, dark: f'<rect width="192" height="192" fill="{dark}"/><rect x="12" y="12" width="168" height="168" fill="{bg}"/>'
        + ''.join(f'<circle cx="{c}" cy="6" r="3" fill="{bg}"/><circle cx="{c}" cy="186" r="3" fill="{bg}"/><circle cx="6" cy="{c}" r="3" fill="{bg}"/><circle cx="186" cy="{c}" r="3" fill="{bg}"/>' for c in range(12, 184, 16)),
    'plain': lambda r, bg, dark: hills(dark, 172, 4, r) + dots(r, 10, '#ffffff', 4, 60, (2,)),
}

if __name__ == '__main__':
    theme = sys.argv[1]
    for k in sys.argv[2:]:
        a = A[k]; rows = a['rows']; pal = a['pal']
        border = rows[0] + rows[-1] + ''.join(rw[0] + rw[-1] for rw in rows)
        bgc = max(pal, key=border.count); bg = pal[bgc]
        dark = min(pal.values(), key=lum)
        grounded = sum(c != bgc for c in rows[-1]) > 0.5 * len(rows[-1])
        r = random.Random(k)
        img = '<image href="orig" x="0" y="0" width="192" height="192"/>' if grounded else '<image href="orig" x="20" y="8" width="152" height="152"/>'
        svg = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 192 192">\n<!-- {names[k]}: original subject kept, {theme} setting (art/frame.py) -->\n'
               f'<rect width="192" height="192" fill="{bg}"/>' + THEMES[theme](r, bg, dark) + '\n' + img + '\n</svg>\n')
        open(os.path.join(H, 'redraw', k + '.svg'), 'w').write(svg)
    print('framed', len(sys.argv) - 2)
