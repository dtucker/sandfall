"""Q4: redrawn level pictures. Each art/redraw/<world>-<index>.svg (viewBox 0 0 192 192, flat fills only) is
rendered at 4x with rsvg-convert, each 4x4 block takes its most common palette colour, and the result replaces
that picture in art/hi_all.json.gz. The palette is exactly the SVG's fill colours.
    python3 art/redraw.py                 render all SVGs -> art/redraw/out/<key>.png previews + art/redrawn.json
    python3 art/redraw.py --apply         also write them into art/hi_all.json.gz (the originals stay in art/hi_all.orig.json.gz)
    python3 art/redraw.py --sheet KEYS..  before/after sheet -> art/redraw/out/sheet.png
Keys are 'world-index' as in hi_all.json.gz (world and index both 1-based there).
"""
import gzip, json, os, re, subprocess, sys, glob
import numpy as np
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__))
D = os.path.join(HERE, 'redraw'); O = os.path.join(D, 'out'); os.makedirs(O, exist_ok=True)
SRC = os.path.join(HERE, 'hi_all.json.gz')
CH = 'abcdefghijklmnopqrstuvwxyz'


def hexrgb(h):
    h = h.lstrip('#'); h = ''.join(c * 2 for c in h) if len(h) == 3 else h
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def orig_png_uri(key, drop_bg=True):
    """The original picture as a PNG data URI, its most common colour (the background) made transparent, so an SVG
    can keep the old subject and draw a new scene behind it: <image href="orig" width="192" height="192"/>."""
    import base64, io
    a = json.load(gzip.open(os.path.join(HERE, 'hi_all.orig.json.gz')))[key]
    flat = ''.join(a['rows'])
    border = a['rows'][0] + a['rows'][-1] + ''.join(r[0] + r[-1] for r in a['rows'])
    bg = max(a['pal'], key=border.count)   # the background is what fills the edges (not always the commonest colour)
    im = Image.new('RGBA', (len(a['rows'][0]), len(a['rows'])))
    im.putdata([(0, 0, 0, 0) if (drop_bg and c == bg) else hexrgb(a['pal'][c]) + (255,) for c in flat])
    b = io.BytesIO(); im.save(b, 'PNG')
    return 'data:image/png;base64,' + base64.b64encode(b.getvalue()).decode(), [hexrgb(h) for c, h in a['pal'].items() if c != bg]


def render(svg_path):
    txt = open(svg_path).read()
    cols = []
    if 'href="orig"' in txt:
        uri, ocols = orig_png_uri(os.path.basename(svg_path)[:-4])
        txt = txt.replace('href="orig"', 'href="%s"' % uri)
        cols += [c for c in ocols if c not in cols]
        import tempfile
        tf = tempfile.NamedTemporaryFile('w', suffix='.svg', delete=False); tf.write(txt); tf.close(); svg_path = tf.name
    for h in re.findall(r'(?:fill|stroke)="(#[0-9a-fA-F]{3,6})"', txt) + re.findall(r'(?:fill|stroke):\s*(#[0-9a-fA-F]{3,6})', txt):
        c = hexrgb(h)
        if c not in cols: cols.append(c)
    png = subprocess.run(['rsvg-convert', '-w', '768', '-h', '768', svg_path], capture_output=True, check=True).stdout
    im = np.array(Image.open(__import__('io').BytesIO(png)).convert('RGBA')).astype(float)
    rgb = im[..., :3] * (im[..., 3:] / 255) + 255 * (1 - im[..., 3:] / 255)   # transparent -> white (should not happen)
    pal = np.array(cols, float)
    idx = ((rgb[:, :, None, :] - pal[None, None]) ** 2).sum(-1).argmin(-1)          # nearest palette colour
    blocks = idx.reshape(192, 4, 192, 4).transpose(0, 2, 1, 3).reshape(192, 192, 16)
    out = np.apply_along_axis(lambda b: np.bincount(b, minlength=len(cols)).argmax(), 2, blocks)
    # tiny detail colours (eyes, sparkles) would become token jars: fold each into the big colour closest in
    # lightness (so a dark eye stays dark), and keep at most 7 colours
    lum = lambda c: 0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2]
    while True:
        cnt = np.bincount(out.flatten(), minlength=len(cols)); live = [i for i in range(len(cols)) if cnt[i]]
        small = sorted((cnt[i], i) for i in live if cnt[i] < 0.012 * out.size or len(live) > 7)
        if not small or len(live) <= 3: break
        _, i = small[0]
        big = [j for j in live if j != i and cnt[j] >= 0.012 * out.size]
        L = lum(cols[i])
        if L < 90: tgt = min(big, key=lambda j: lum(cols[j]))            # dark details stay the darkest there is
        elif L > 190: tgt = max(big, key=lambda j: lum(cols[j]))         # light ones the lightest
        else: tgt = min(big, key=lambda j: abs(lum(cols[j]) - L) + 0.3 * sum(abs(a - b) for a, b in zip(cols[j], cols[i])) / 3)
        out[out == i] = tgt
    used = sorted(set(out.flatten().tolist()))
    remap = {u: i for i, u in enumerate(used)}
    pal_out = {CH[remap[u]]: '#%02x%02x%02x' % cols[u] for u in used}
    rows = [''.join(CH[remap[v]] for v in r) for r in out.tolist()]
    return {'pal': pal_out, 'rows': rows}


def png_of(a, size=192):
    pal = {c: hexrgb(h) for c, h in a['pal'].items()}
    im = Image.new('RGB', (len(a['rows'][0]), len(a['rows']))); im.putdata([pal[c] for r in a['rows'] for c in r])
    return im.resize((size, size), Image.NEAREST)


if __name__ == '__main__':
    args = sys.argv[1:]
    if '--sheet' in args:
        keys = [k for k in args if re.match(r'\d+-\d+$', k)]
        old = json.load(gzip.open(SRC if not os.path.exists(os.path.join(HERE, 'hi_all.orig.json.gz')) else os.path.join(HERE, 'hi_all.orig.json.gz')))
        new = json.load(open(os.path.join(HERE, 'redrawn.json')))
        names = json.load(open(os.path.join(D, 'names.json'))) if os.path.exists(os.path.join(D, 'names.json')) else {}
        S, P, per = 150, 10, 4
        rows_n = (len(keys) + per - 1) // per
        sheet = Image.new('RGB', (P + per * (2 * S + 3 * P), P + rows_n * (S + 30 + P)), '#fbf8f2'); d = ImageDraw.Draw(sheet)
        for i, k in enumerate(keys):
            x, y = P + (i % per) * (2 * S + 3 * P), P + (i // per) * (S + 30 + P)
            sheet.paste(png_of(old[k], S), (x, y))
            if k in new: sheet.paste(png_of(new[k], S), (x + S + P // 2, y))
            d.text((x, y + S + 4), f"{names.get(k, k)}  (before / after)", fill='#1d1b22')
        sheet.save(os.path.join(O, 'sheet.png')); print('sheet', len(keys))
        sys.exit()
    # re-render only SVGs that changed since their preview was made
    cache = os.path.join(HERE, 'redrawn.json')
    old = json.load(open(cache)) if os.path.exists(cache) else {}
    new = {}
    for f in sorted(glob.glob(os.path.join(D, '*.svg'))):
        k = os.path.basename(f)[:-4]; prev = os.path.join(O, k + '.png')
        if k in old and os.path.exists(prev) and os.path.getmtime(prev) >= os.path.getmtime(f) and '--all' not in args:
            new[k] = old[k]; continue
        new[k] = render(f); png_of(new[k], 384).save(prev)
        print(k, 'colours', len(new[k]['pal']))
    json.dump(new, open(os.path.join(HERE, 'redrawn.json'), 'w'))
    if '--apply' in args:
        if not os.path.exists(os.path.join(HERE, 'hi_all.orig.json.gz')): os.replace(SRC, os.path.join(HERE, 'hi_all.orig.json.gz')); base = json.load(gzip.open(os.path.join(HERE, 'hi_all.orig.json.gz')))
        else: base = json.load(gzip.open(SRC))
        base.update(new)
        with gzip.open(SRC, 'wt') as fz: json.dump(base, fz, separators=(',', ':'))
        print('applied', len(new))
