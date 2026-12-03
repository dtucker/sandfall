# The 36-world review sheets (N12): for each world, the web's title, gallery and level beside the native app's
# title, gallery and level-with-win-card, at iPhone 16 size.
#   python3 tools/compare/worlds.py <web dir> <native shots dir> <out dir>
# Web screenshots: wNN-{title,gallery,level}.png (Playwright on lab/sf_hook.html, see docs/LOG.md N12).
# Native: iPhone16-wNN-{title,gallery,win}.jpg from `native/ci/fetchshots.sh` of a ThemeSheetTests run.
# Writes sheet-1.jpg .. sheet-6.jpg, six worlds each.
import os, sys
from PIL import Image, ImageDraw

web, native, out = sys.argv[1:4]
# --app-only: the app's three screens per world, nine worlds a sheet (the sheet Dan reviews)
app_only = '--app-only' in sys.argv
os.makedirs(out, exist_ok=True)
H = 560
cols = [('web', 'title'), ('app', 'title'), ('web', 'gallery'), ('app', 'gallery'), ('web', 'level'), ('app', 'win')]

def load(src, w, kind):
    p = os.path.join(web, f'w{w:02d}-{kind}.png') if src == 'web' else os.path.join(native, f'iPhone16-w{w:02d}-{kind}.jpg')
    if not os.path.exists(p):
        im = Image.new('RGB', (258, H), '#f0f')
    else:
        im = Image.open(p).convert('RGB')
        im = im.resize((round(im.width * H / im.height), H))
    return im

per = 9 if app_only else 6
if app_only:
    cols = [('app', 'title'), ('app', 'gallery'), ('app', 'win')]
for s in range(36 // per):
    rows = []
    for w in range(s * per, s * per + per):
        ims = [load(src, w, kind) for src, kind in cols]
        row = Image.new('RGB', (sum(i.width for i in ims) + 8 * len(ims) + 50, H), 'white')
        d = ImageDraw.Draw(row)
        d.text((6, 8), f'{w + 1}', fill='black')
        x = 40
        for (src, _), i in zip(cols, ims):
            row.paste(i, (x, 0)); d.text((x + 4, H - 14), '' if app_only else src, fill='magenta'); x += i.width + 8
        rows.append(row)
    if app_only:   # three worlds side by side per line
        rows = [rows[i:i + 3] for i in range(0, len(rows), 3)]
        lines = []
        for grp in rows:
            ln = Image.new('RGB', (sum(r.width + 24 for r in grp), H), 'white'); x = 0
            for r in grp: ln.paste(r, (x, 0)); x += r.width + 24
            lines.append(ln)
        rows = lines
    sheet = Image.new('RGB', (max(r.width for r in rows), sum(r.height + 12 for r in rows)), 'white')
    y = 0
    for r in rows:
        sheet.paste(r, (0, y)); y += r.height + 12
    sheet.save(os.path.join(out, f'sheet-{s + 1}.jpg'), quality=78)
print('sheets in', out)
