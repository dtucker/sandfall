#!/usr/bin/env python3
"""Side-by-side sheets of the native board (CI simulator screenshots) and the web board (tools/export/board.js --shots).

    python3 tools/compare/sheet.py <run id>     reads native/build/shots/<run id>/shots-log/*.jpg and native/build/web/*.png,
                                                writes native/build/compare/<run id>/<device>-<page>.png (6 levels a page)
Both sides are drawn at the same points-to-pixels scale, native left (whole screen), web right (board only).
"""
import json, os, sys
from PIL import Image, ImageDraw

root = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
run = sys.argv[1]
fx = json.load(open(os.path.join(root, 'native/SandfallKit/Tests/SandfallKitTests/Golden/layout.json')))
nat_dir = os.path.join(root, 'native/build/shots', run, 'shots-log')
web_dir = os.path.join(root, 'native/build/web')
out_dir = os.path.join(root, 'native/build/compare', run); os.makedirs(out_dir, exist_ok=True)
PT = 1.6  # pixels per point on the sheet
for dev, (w, h, top, bot) in fx['devices'].items():
    tiles = []
    for n in fx['samples']:
        nf = os.path.join(nat_dir, f'{dev}-board-{n}.jpg'); wf = os.path.join(web_dir, f'{dev}-{n}.png')
        if not os.path.exists(nf): print('missing', nf); continue
        a = Image.open(nf).convert('RGB'); a = a.resize((round(w * PT), round(h * PT)), Image.LANCZOS)
        b = Image.open(wf).convert('RGB') if os.path.exists(wf) else Image.new('RGB', (10, 10), 'magenta')
        lay = next(l['L'] for l in fx['layouts'] if l['device'] == dev and l['n'] == n)
        b = b.resize((round(lay['W'] * PT), round(lay['H'] * PT)), Image.LANCZOS)
        t = Image.new('RGB', (a.width + b.width + 30, max(a.height, b.height) + 28), 'white')
        t.paste(a, (0, 28)); t.paste(b, (a.width + 30, 28 + a.height - b.height))
        ImageDraw.Draw(t).text((4, 6), f'{dev} level {n}: native | web', fill='black')
        tiles.append(t)
    for p in range(0, len(tiles), 6):
        page = tiles[p:p + 6]
        cols = 3 if w < 600 else 2
        rows = (len(page) + cols - 1) // cols
        tw, th = max(t.width for t in page), max(t.height for t in page)
        sheet = Image.new('RGB', (tw * cols, th * rows), (230, 230, 230))
        for i, t in enumerate(page): sheet.paste(t, ((i % cols) * tw, (i // cols) * th))
        f = os.path.join(out_dir, f'{dev}-{p // 6 + 1}.png'); sheet.save(f); print(f)
