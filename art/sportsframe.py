"""Q4, Sports Day: the world's pictograms are its style, so most of its weak pictures keep their original subject
and get a richer setting behind and around it (art/redraw.py's href="orig"). Writes art/redraw/19-*.svg.
    python3 art/sportsframe.py
"""
import json, gzip, os
H = os.path.dirname(os.path.abspath(__file__))
A = json.load(gzip.open(os.path.join(H, 'hi_all.orig.json.gz')))
names = json.load(open(os.path.join(H, 'redraw', 'names.json')))
def bg(k):
    a = A[k]; f = ''.join(a['rows']); return a['pal'][max(a['pal'], key=f.count)]
CROWD = ['#f08a24', '#f2d43a', '#ffffff', '#d8302a', '#2f9a57', '#5aa9dd']
def stadium(k, b):
    dots = ''.join(f'<circle cx="{6 + i * 12}" cy="{10 + (i % 2) * 10}" r="4" fill="{c}"/>' for i in range(16) for c in [CROWD[i % 6] if CROWD[i % 6] != b else '#ffffff'])
    return (f'<rect width="192" height="192" fill="{b}"/><rect width="192" height="32" fill="#1d3a73"/>{dots}'
            f'<rect y="32" width="192" height="6" fill="#ffffff"/><path d="M0 166 H192 V192 H0Z" fill="#c8503a"/>'
            f'<path d="M0 174 H192 M0 184 H192" stroke="#ffffff" stroke-width="2"/>')
def gym(k, b):
    # indoor: wall in the picture's colour with a banner of pennants, wooden floor with court lines
    flags = ''.join(f'<path d="M{i * 24} 8 h24 l-12 22Z" fill="{["#f08a24", "#ffffff", "#2f9a57", "#f2d43a", "#d8302a", "#5aa9dd"][i % 6] if ["#f08a24", "#ffffff", "#2f9a57", "#f2d43a", "#d8302a", "#5aa9dd"][i % 6] != b else "#1d3a73"}"/>' for i in range(8))
    return (f'<rect width="192" height="192" fill="{b}"/><path d="M0 8 H192" stroke="#1d3a73" stroke-width="3"/>{flags}'
            f'<path d="M0 160 H192 V192 H0Z" fill="#d8a060"/><path d="M0 170 H192 M40 160 V192 M120 160 V192" stroke="#b07a40" stroke-width="3"/>'
            f'<path d="M0 160 H192" stroke="#ffffff" stroke-width="4"/>')
def locker(k, b):
    # locker room: a row of lockers in the picture's colour with navy seams and white vents, a wooden bench
    seam = '#5aa9dd' if b == '#1d3a73' else '#1d3a73'
    seams = ''.join(f'<rect x="{i * 48}" y="0" width="4" height="160" fill="{seam}"/>' for i in range(5))
    vents = ''.join(f'<rect x="{12 + i * 48}" y="{10 + j * 8}" width="24" height="4" fill="#ffffff"/>' for i in range(4) for j in range(3))
    return (f'<rect width="192" height="192" fill="{b}"/>{seams}{vents}'
            f'<rect y="150" width="192" height="10" fill="{seam}"/>'
            '<path d="M0 160 H192 V192 H0Z" fill="#d8a060"/>'
            '<path d="M0 176 H192" stroke="#b07a40" stroke-width="3"/>')
PLAN = {
    'stadium': '19-30 19-32 19-35 19-36 19-39 19-41 19-42 19-44 19-59 19-60 19-64 19-65 19-69 19-71 19-63',
    'gym': '19-29 19-38 19-45 19-66 19-67 19-62 19-31',
    'locker': '19-37 19-47 19-50 19-51 19-52 19-53 19-54 19-56',
}
FR = {'stadium': (stadium, (22, 38, 148)), 'gym': (gym, (22, 26, 140)), 'locker': (locker, (26, 34, 140))}
for kind, keys in PLAN.items():
    fn, (x, y, s) = FR[kind]
    for k in keys.split():
        svg = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 192 192">\n<!-- {names[k]}, Sports Day: original pictogram kept, set in a {kind} frame (art/sportsframe.py) -->\n'
               + fn(k, bg(k)) + f'\n<image href="orig" x="{x}" y="{y}" width="{s}" height="{s}"/>\n</svg>\n')
        open(os.path.join(H, 'redraw', k + '.svg'), 'w').write(svg)
print('written', sum(len(v.split()) for v in PLAN.values()))
