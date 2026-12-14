"""Detail crops of chosen works -> candidate sheet + candidates file.  python3 detailsheet.py POOL i,j,k... [per]"""
import json, sys, cv2, numpy as np
from PIL import Image, ImageDraw, ImageFont
import sources as S, sandify as Z, details as D
F = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 11)
pool = json.load(open(f'pools/{sys.argv[1]}.json')); ids = [int(i) for i in sys.argv[2].split(',')]
per = int(sys.argv[3]) if len(sys.argv) > 3 else 5
cands = []
for i in ids:
    r = pool[i]; f = S.hires(r); img = cv2.cvtColor(cv2.imread(f), cv2.COLOR_BGR2RGB)
    for (x, y, s, sc) in D.pick(img, per):
        idx, pal = Z.sandify(img, (x, y, s))
        share = [(idx == c).mean() for c in range(len(pal))]
        cands.append(dict(pool=i, src=r['src'], id=r['id'], crop=[x, y, s], img=f, colours=len(pal), maxshare=round(max(share), 2),
                          title=r['title'], artist=r['artist'], date=r['date'], credit=r['credit'], page=r['page'],
                          _idx=idx, _pal=pal))
    print(i, r['title'][:40], len(cands))
T, cols = 128, 10
im = Image.new('RGB', (cols * (T * 2 + 8), ((len(cands) + cols - 1) // cols) * (T + 28)), (244, 239, 228)); d = ImageDraw.Draw(im)
for k, c in enumerate(cands):
    x, y = (k % cols) * (T * 2 + 8), (k // cols) * (T + 28)
    img = cv2.cvtColor(cv2.imread(c['img']), cv2.COLOR_BGR2RGB); cx, cy, s = c['crop']
    im.paste(Image.fromarray(cv2.resize(img[cy:cy + s, cx:cx + s], (T, T), interpolation=cv2.INTER_AREA)), (x, y))
    im.paste(Image.fromarray(Z.render_sand(c['_idx'], c['_pal'], 1)).resize((T, T), Image.NEAREST), (x + T, y))
    bad = c['colours'] < 3 or c['maxshare'] > 0.65
    d.text((x, y + T + 2), f"#{k} w{c['pool']} {c['colours']}c max{int(c['maxshare']*100)}%{' X' if bad else ''}", font=F, fill=(180, 0, 0) if bad else (0, 0, 0))
    d.text((x, y + T + 14), c['title'][:38], font=F, fill=(90, 90, 90))
im.save(f'pools/{sys.argv[1]}-details.png')
json.dump([{k: v for k, v in c.items() if not k.startswith('_')} for c in cands], open(f'pools/{sys.argv[1]}-cands.json', 'w'), indent=0)
print(len(cands), im.size)
