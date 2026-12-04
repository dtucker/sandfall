#!/usr/bin/env python3
"""N16: Sandfall's Liquid Glass app icon, as Icon Composer layers.

Dan's design (Nov 2026): a big jar of sunset-coloured sand, pink layer on top, on a purple background.
Writes native/Sandfall/AppIcon.icon/ (icon.json + Assets/) and a flat preview for review:
  python3 tools/icon/make_icon.py
Layers, back to front: the purple background is the icon's fill; 1-sand.png (grainy sand bands, as the game draws
them, inside the jar); 2-jar.svg (the glass body, rendered as Liquid Glass); 3-lid.svg (the lid).
Needs Pillow and rsvg-convert (preview only).
"""
import json, math, os, random, subprocess, sys
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, 'native', 'Sandfall', 'AppIcon.icon')
PREVIEW = os.path.join(ROOT, 'native', 'build', 'icon')
S = 1024

# the jar (canvas points)
BX0, BX1, BY0, BY1, BR = 222, 802, 300, 892, 104          # glass body
LX0, LX1, LY0, LY1 = 270, 754, 206, 300                    # lid
INSET = 20                                                 # glass wall
GRAIN = 12                                                 # one sand grain, in icon pixels

# sunset sand, top to bottom (pink on top): (colour, surface height from the top of the sand as a share, wobble)
BANDS = [
    (0xEC6F8B, 0.00, 0.0),
    (0xF28A2E, 0.22, 1.0),
    (0xF6C431, 0.42, 1.4),
    (0xE24A2F, 0.62, 1.1),
    (0x8E2441, 0.80, 0.9),
]
SAND_TOP = 430                                             # the pink surface
PURPLE = ((0.56, 0.30, 0.74), (0.29, 0.13, 0.47))          # fill gradient, top to bottom


def shades(rgb):
    """GrainShades.shades: 84% and 94%, then 3% and 12% towards white."""
    r, g, b = rgb >> 16 & 255, rgb >> 8 & 255, rgb & 255
    out = []
    for f in (0.84, 0.94, 1.03, 1.12):
        if f <= 1:
            out.append(tuple(int(round(v * f)) for v in (r, g, b)))
        else:
            k = f - 1
            out.append(tuple(int(round(v + (255 - v) * k)) for v in (r, g, b)))
    return out


def rounded_mask(x0, y0, x1, y1, r):
    m = Image.new('L', (S, S), 0)
    ImageDraw.Draw(m).rounded_rectangle([x0, y0, x1, y1], r, fill=255)
    return m


def sand_layer():
    rnd = random.Random(7)
    img = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    px = img.load()
    inner = (BX0 + INSET, BY0 + INSET, BX1 - INSET, BY1 - INSET)
    h = inner[3] - SAND_TOP
    sh = [shades(c) for c, _, _ in BANDS]
    for gx in range(inner[0] // GRAIN, inner[2] // GRAIN + 1):
        for gy in range(SAND_TOP // GRAIN, inner[3] // GRAIN + 1):
            x, y = gx * GRAIN + GRAIN / 2, gy * GRAIN + GRAIN / 2
            # which band: each surface wobbles gently, like settled sand
            band = -1
            for k, (_, at, wob) in enumerate(BANDS):
                surf = SAND_TOP + at * h + wob * (14 * math.sin(x / 61 + k * 1.7) + 7 * math.sin(x / 23 + k))
                if k == 0:
                    surf = SAND_TOP + 8 * math.sin(x / 47) + 5 * math.sin(x / 19 + 2)
                if y >= surf:
                    band = k
            if band < 0:
                continue
            r = rnd.random()
            s = 0 if r < 0.15 else 1 if r < 0.6 else 2 if r < 0.9 else 3
            c = sh[band][s]
            for yy in range(gy * GRAIN, gy * GRAIN + GRAIN):
                for xx in range(gx * GRAIN, gx * GRAIN + GRAIN):
                    if 0 <= xx < S and 0 <= yy < S:
                        px[xx, yy] = c + (255,)
    # only inside the glass
    mask = rounded_mask(*inner, BR - INSET)
    out = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    out.paste(img, (0, 0), mask)
    return out


JAR_SVG = f'''<svg xmlns="http://www.w3.org/2000/svg" width="{S}" height="{S}" viewBox="0 0 {S} {S}">
  <rect x="{BX0}" y="{BY0}" width="{BX1 - BX0}" height="{BY1 - BY0}" rx="{BR}" ry="{BR}"
        fill="#ffffff" fill-opacity="0.07" stroke="#ffffff" stroke-opacity="0.92" stroke-width="{INSET}"/>
  <rect x="{BX0 + 58}" y="{BY0 + 70}" width="30" height="{int((BY1 - BY0) * 0.52)}" rx="15" fill="#ffffff" fill-opacity="0.5"/>
</svg>
'''

LID_SVG = f'''<svg xmlns="http://www.w3.org/2000/svg" width="{S}" height="{S}" viewBox="0 0 {S} {S}">
  <rect x="{LX0}" y="{LY0}" width="{LX1 - LX0}" height="{LY1 - LY0}" rx="26" ry="26" fill="#EC6F8B"/>
  <rect x="{LX0}" y="{LY1 - 26}" width="{LX1 - LX0}" height="26" fill="#C2476A"/>
</svg>
'''


def srgb(c):
    return 'srgb:' + ','.join(f'{v:.5f}' for v in c) + ',1.00000'


ICON_JSON = {
    "fill": {"linear-gradient": [srgb(PURPLE[0]), srgb(PURPLE[1])]},
    # front to back, as Icon Composer's sidebar lists them
    "groups": [
        {"name": "Lid", "layers": [{"name": "3-lid", "image-name": "3-lid.svg", "glass": True}],
         "shadow": {"kind": "neutral", "opacity": 0.5}, "translucency": {"enabled": False, "value": 0.5}},
        {"name": "Jar", "layers": [{"name": "2-jar", "image-name": "2-jar.svg", "glass": True}],
         "shadow": {"kind": "neutral", "opacity": 0.5}, "translucency": {"enabled": True, "value": 0.5}},
        {"name": "Sand", "layers": [{"name": "1-sand", "image-name": "1-sand.png", "glass": False}],
         "shadow": {"kind": "layer-color", "opacity": 0.5}, "translucency": {"enabled": False, "value": 0.5}},
    ],
    "supported-platforms": {"circles": ["watchOS"], "squares": "shared"},
}


def preview(sand):
    """Flat stand-in for what iOS draws (no real glass): gradient, sand, frosted jar, lid, the squircle mask."""
    os.makedirs(PREVIEW, exist_ok=True)
    bg = Image.new('RGBA', (S, S))
    d = ImageDraw.Draw(bg)
    for y in range(S):
        t = y / (S - 1)
        c = tuple(int(255 * (PURPLE[0][i] * (1 - t) + PURPLE[1][i] * t)) for i in range(3))
        d.line([(0, y), (S, y)], fill=c + (255,))
    # a soft drop shadow under the jar
    sh = Image.new('L', (S, S), 0)
    ImageDraw.Draw(sh).rounded_rectangle([BX0 + 10, BY0 + 30, BX1 + 10, BY1 + 30], BR, fill=110)
    bg.paste((20, 6, 40, 255), (0, 0), sh.filter(ImageFilter.GaussianBlur(28)))
    img = Image.alpha_composite(bg, sand)
    for name, svg in (('2-jar', JAR_SVG), ('3-lid', LID_SVG)):
        p = os.path.join(PREVIEW, name + '.png')
        subprocess.run(['rsvg-convert', '-w', str(S), '-h', str(S), '-o', p, os.path.join(OUT, 'Assets', name + '.svg')], check=True)
        img = Image.alpha_composite(img, Image.open(p).convert('RGBA'))
    mask = Image.new('L', (S, S), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, S - 1, S - 1], 225, fill=255)
    out = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    out.paste(img, (0, 0), mask)
    out.save(os.path.join(PREVIEW, 'icon-preview.png'))
    # the flat 1024 for anything that still wants a plain PNG (the App Store page uses the built icon)
    img.convert('RGB').save(os.path.join(PREVIEW, 'icon-flat-1024.png'))
    # at Home Screen size
    small = out.resize((180, 180), Image.LANCZOS)
    sheet = Image.new('RGBA', (180 * 3 + 80, 220), (240, 232, 218, 255))
    for k, sz in enumerate((180, 120, 60)):
        sheet.alpha_composite(out.resize((sz, sz), Image.LANCZOS), (20 + sum((180, 120, 60)[:k]) + 20 * k, 20))
    sheet.save(os.path.join(PREVIEW, 'icon-sizes.png'))


def main():
    os.makedirs(os.path.join(OUT, 'Assets'), exist_ok=True)
    sand = sand_layer()
    sand.save(os.path.join(OUT, 'Assets', '1-sand.png'))
    open(os.path.join(OUT, 'Assets', '2-jar.svg'), 'w').write(JAR_SVG)
    open(os.path.join(OUT, 'Assets', '3-lid.svg'), 'w').write(LID_SVG)
    json.dump(ICON_JSON, open(os.path.join(OUT, 'icon.json'), 'w'), indent=2)
    if '--no-preview' not in sys.argv:
        preview(sand)
    print('wrote', OUT)


if __name__ == '__main__':
    main()
