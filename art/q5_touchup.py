"""Q5: one-off touch-ups for the 11 redraws that sat under the looks bar once duplicate colours were folded.
Adds a back layer (after the background rect) and/or a front layer (before </svg>) to each SVG. Idempotent: an SVG
that already carries the q5 marker is skipped.
    python3 art/q5_touchup.py && art/apply.sh
"""
import os, re
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'redraw')
CREAM, ORANGE, BLACK = '#ece6d8', '#e0782a', '#141414'
moon = lambda x, y, r=18: f'<circle cx="{x}" cy="{y}" r="{r}" fill="{CREAM}"/>'
def pumpkin(x, y, s=1.0):
    rx, ry = 15 * s, 12 * s
    return (f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{ORANGE}"/>'
            f'<rect x="{x - 2 * s}" y="{y - ry - 5 * s}" width="{4 * s}" height="{6 * s}" fill="#4a6a2a"/>'
            f'<path d="M{x - 8 * s} {y - 2 * s} l4 {-6 * s} l4 {6 * s}Z M{x + 0 * s} {y - 2 * s} l4 {-6 * s} l4 {6 * s}Z" fill="{BLACK}"/>'
            f'<path d="M{x - 8 * s} {y + 4 * s} H{x + 8 * s} l-3 {4 * s} H{x - 5 * s}Z" fill="{BLACK}"/>')
corners = pumpkin(24, 172) + pumpkin(168, 174)
MOUNT = '#9cb8d8'; SUN = '#f0b84a'
mountains = f'<path d="M0 150 L30 104 L58 132 L92 84 L128 130 L156 100 L192 140 V160 H0Z" fill="{MOUNT}"/>'
def tree(x, y):   # pine seen from above
    return f'<circle cx="{x}" cy="{y}" r="16" fill="#2f6b4a"/><circle cx="{x}" cy="{y}" r="7" fill="#1a3a30"/>'
T = {
    '13-62': (moon(158, 40), corners),
    '13-64': (moon(40, 42), corners),
    '13-20': (moon(152, 40), corners),
    '13-43': (moon(40, 40), ''),
    '13-54': (moon(152, 44), ''),
    '13-41': ('', corners),
    '9-67': ('', f'<circle cx="30" cy="30" r="26" fill="{SUN}"/>'),
    '9-68': ('', f'<circle cx="160" cy="32" r="26" fill="{SUN}"/>'),
    '9-42': ('', tree(170, 28) + tree(22, 170) + tree(178, 120)),
    '32-4': ('<rect x="12" y="16" width="52" height="52" fill="#8a5a32"/><rect x="16" y="20" width="44" height="44" fill="#9cc8e8"/>'
             '<rect x="36" y="20" width="4" height="44" fill="#8a5a32"/><rect x="16" y="40" width="44" height="4" fill="#8a5a32"/>',
             '<path d="M160 150 L156 124 H186 L182 150Z" fill="#c8643a"/>'
             '<path d="M171 124 C160 104 150 100 152 90 C164 96 170 108 171 124Z M171 124 C172 100 180 92 188 92 C186 106 178 116 171 124Z" fill="#5a9a5a"/>'),
    '33-55': ('<rect x="6" y="30" width="36" height="52" fill="#d4a83a"/><rect x="11" y="35" width="26" height="42" fill="#b8403a"/>'
              '', ''),
}
for k, (back, front) in T.items():
    p = os.path.join(D, k + '.svg'); s = open(p).read()
    if '<!-- q5 -->' in s: continue
    if k in ('9-67', '9-68'):   # the snow frame's three near-identical whites -> one, so the sun fits in 7 colours
        s = s.replace('#f4f6f8', '#f4f4ef').replace('#dfe9f0', '#f4f4ef')
    if back: s = re.sub(r'(<rect [^>]*width="192" height="1(?:92|50)"[^>]*/>)', lambda m: m.group(1) + '<!-- q5 -->' + back, s, count=1)
    if front: s = s.replace('</svg>', '<!-- q5 -->' + front + '\n</svg>')
    if '<!-- q5 -->' not in s: print('no anchor', k); continue
    open(p, 'w').write(s); print('touched', k)
