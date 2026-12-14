"""Contact sheet of a pool, each work converted with a centre-square crop.  python3 sheet.py POOL [start] [count]"""
import json, sys, cv2, numpy as np
from PIL import Image, ImageDraw, ImageFont
import sources as S, sandify as Z
F = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 11)
def centre(path):
    h, w = cv2.imread(path).shape[:2]; s = min(h, w); return ((w - s) // 2, (h - s) // 2, s)
if __name__ == '__main__':
    pool = json.load(open(f'pools/{sys.argv[1]}.json'))
    a = int(sys.argv[2]) if len(sys.argv) > 2 else 0; n = int(sys.argv[3]) if len(sys.argv) > 3 else 80
    T, per = 128, 10; recs = pool[a:a + n]
    im = Image.new('RGB', (per * (T * 2 + 8), ((len(recs) + per - 1) // per) * (T + 28)), (244, 239, 228)); d = ImageDraw.Draw(im)
    for i, r in enumerate(recs):
        x, y = (i % per) * (T * 2 + 8), (i // per) * (T + 28)
        try:
            f = S.fetch(r); idx, pal = Z.sandify(f, centre(f))
            src = cv2.cvtColor(cv2.imread(f), cv2.COLOR_BGR2RGB); cx, cy, s = centre(f)
            im.paste(Image.fromarray(cv2.resize(src[cy:cy+s, cx:cx+s], (T, T), interpolation=cv2.INTER_AREA)), (x, y))
            im.paste(Image.fromarray(Z.render_sand(idx, pal, 1)).resize((T, T), Image.NEAREST), (x + T, y))
            lab = f"{a+i} {r['artist'].split()[-1][:10]} {r['date'][:9]} {len(pal)}c"
        except Exception as e: lab = f'{a+i} ERR {e}'[:40]
        d.text((x, y + T + 2), lab, font=F, fill=(0, 0, 0)); d.text((x, y + T + 14), r['title'][:38], font=F, fill=(90, 90, 90))
    im.save(f'pools/{sys.argv[1]}-{a}.png'); print(im.size)
