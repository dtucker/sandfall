"""Append chosen fill candidates to a world's picks. python3 addfill.py WORLD 1,9,15 -> picks/WORLD.json (+ sheet)"""
import json, sys, cv2
from PIL import Image
import sandify as Z, sources as S
W = sys.argv[1]; ids = [int(i) for i in sys.argv[2].split(',')]
picks = json.load(open(f'picks/{W}.json')); fill = json.load(open(f'pools/{W}-fill.json'))
picks += [{k: v for k, v in fill[i].items() if k != 'sc'} for i in ids]
picks = picks[:71]
T, cols = 128, 12; im = Image.new('RGB', (cols * (T + 6), ((len(picks) + cols - 1) // cols) * (T + 6)), (244, 239, 228))
for k, p in enumerate(picks):
    f = S.hires(p) if p.get('hires') else S.fetch(p) if p.get('url') else None
    if f is None: import glob; f = glob.glob(f"{S.CACHE}/{p['src']}/{p['id']}.jpg")[0]
    img = cv2.cvtColor(cv2.imread(f), cv2.COLOR_BGR2RGB); idx, pal = Z.sandify_hi(img, tuple(p['crop']))
    im.paste(Image.fromarray(Z.render_sand(idx, pal, 1)).resize((T, T), Image.NEAREST), ((k % cols) * (T + 6), (k // cols) * (T + 6)))
im.save(f'picks/{W}.png'); json.dump(picks, open(f'picks/{W}.json', 'w'), indent=1); print(W, len(picks))
