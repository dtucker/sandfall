# Histograms and contact sheets from out/scores.json (Q1).
#   python3 quality/report.py            (from lab/; first: node quality/score.js)
# Writes out/hist.png (fun and looks per mode) and out/sheet-<kind>-<k>.png contact sheets, 64 levels each:
#   looks: the bottom 5% by looks score, as pictures (needs out/pics.json: node quality/dumppics.js <levels>)
#   fun:   the bottom 5% by fun score, as starting boards (needs out/boards/<n>.png: node quality/boards.js <levels>)
# With --list it only prints the level numbers that the sheets need, so the two node steps can be fed.
import json, sys, os, base64, math
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'out')
rows = json.load(open(os.path.join(OUT, 'scores.json')))
font = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 13)
bold = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 15)
MODES = ['belt', 'slide', 'blocks', 'pour', 'tilt']

def bottom(key, share=0.05):
    rs = [r for r in rows if not (key == 'fun' and 'unplayed' in r['flags'])]
    rs.sort(key=lambda r: (r[key], r['n']))
    k = max(1, round(len(rs) * share))
    return rs[:k]

def weakest(r, part):
    d = r[part] or {}
    return ', '.join(k for k, v in sorted(d.items(), key=lambda kv: kv[1])[:2])

if '--list' in sys.argv:
    kind = sys.argv[sys.argv.index('--list') + 1]
    print(' '.join(str(r['n']) for r in bottom(kind)))
    sys.exit()

# ---- histograms ----
W, H = 1400, 760
im = Image.new('RGB', (W, H), '#faf7f0'); d = ImageDraw.Draw(im)
d.text((20, 12), 'Sandfall level scores by mode (bins of 5)', font=bold, fill='#222')
for row, key in enumerate(['fun', 'looks']):
    for col, m in enumerate(MODES):
        vals = [r[key] for r in rows if r['mode'] == m and 'unplayed' not in r['flags']]
        x0, y0, w, h = 20 + col * 275, 60 + row * 350, 255, 260
        d.text((x0, y0 - 22), f'{key} - {m} ({len(vals)})', font=bold, fill='#222')
        bins = [0] * 21
        for v in vals: bins[min(20, v // 5)] += 1
        mx = max(bins) or 1
        for i, c in enumerate(bins):
            bh = h * c / mx
            d.rectangle([x0 + i * 12, y0 + h - bh, x0 + i * 12 + 10, y0 + h], fill='#3b6ea5' if key == 'fun' else '#c2603c')
        d.line([x0, y0 + h, x0 + 252, y0 + h], fill='#888')
        for t in (0, 50, 100): d.text((x0 + t * 12 / 5 - 6, y0 + h + 4), str(t), font=font, fill='#555')
        if vals:
            s = sorted(vals); med = s[len(s) // 2]
            d.text((x0, y0 + h + 22), f'median {med}  p10 {s[len(s) // 10]}  min {s[0]}', font=font, fill='#444')
im.save(os.path.join(OUT, 'hist.png'))

# ---- contact sheets ----
pics = json.load(open(os.path.join(OUT, 'pics.json'))) if os.path.exists(os.path.join(OUT, 'pics.json')) else {}

def picture(n, size):
    p = pics[str(n)]
    g = base64.b64decode(p['g'])
    img = Image.new('RGB', (p['W'], p['H']))
    cols = [tuple(c) for c in p['cols']]
    img.putdata([cols[b if b < 128 else b - 256] for b in g])
    return img.resize((size, size), Image.NEAREST)

def board(n, w):
    f = os.path.join(OUT, 'boards', f'{n}.png')
    if not os.path.exists(f): return None
    b = Image.open(f).convert('RGB')
    return b.resize((w, round(b.height * w / b.width)), Image.LANCZOS)

def sheet(kind, items):
    cw, ch = (200, 250) if kind == 'looks' else (180, 430)
    per = 64 if kind == 'looks' else 24
    cols = 8
    for k in range(math.ceil(len(items) / per)):
        chunk = items[k * per:(k + 1) * per]
        rws = math.ceil(len(chunk) / cols)
        im = Image.new('RGB', (cols * cw, rws * ch + 40), '#faf7f0'); d = ImageDraw.Draw(im)
        d.text((10, 10), f'Bottom 5% by {kind}, sheet {k + 1} (score, level n = world-index, mode)', font=bold, fill='#222')
        for i, r in enumerate(chunk):
            x, y = (i % cols) * cw, 40 + (i // cols) * ch
            tile = picture(r['n'], cw - 20) if kind == 'looks' else board(r['n'], cw - 10)
            if tile: im.paste(tile, (x + 5, y))
            ty = y + (tile.height if tile else 0) + 3
            d.text((x + 5, ty), f"{r[kind]}  #{r['n']} = {r['w'] + 1}-{r['i'] + 1} {r['mode']}", font=bold, fill='#111')
            d.text((x + 5, ty + 18), r['name'][:24], font=font, fill='#333')
            note = ' '.join(f.split(':')[0] for f in r['flags'] if f != 'unplayed') or 'low: ' + weakest(r, 'l' if kind == 'looks' else 'f')
            d.text((x + 5, ty + 34), note[:28], font=font, fill='#a33')
        im.save(os.path.join(OUT, f'sheet-{kind}-{k + 1}.png'))
        print('sheet', kind, k + 1, len(chunk))

if pics: sheet('looks', bottom('looks'))
if os.path.isdir(os.path.join(OUT, 'boards')): sheet('fun', bottom('fun'))
print('hist', os.path.join(OUT, 'hist.png'))
