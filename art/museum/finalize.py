"""Record a world's final picks from its ranked list: keep (k1,k2,..) or drop (-k1,-k2,..) sheet indices.
python3 finalize.py RANKED_NAME WORLD_NAME 'keep:1,2,3' | 'drop:3,7'  -> picks/WORLD.json + picks/WORLD.png"""
import json, sys, cv2
from PIL import Image
import sandify as Z
xs = json.load(open(f'pools/{sys.argv[1]}-ranked.json'))[:70]
mode, ids = sys.argv[3].split(':'); ids = [int(i) for i in ids.split(',') if i]
sel = [x for k, x in enumerate(xs) if (k in ids) == (mode == 'keep')]
T, cols = 150, 10; im = Image.new('RGB', (cols * (T + 6), ((len(sel) + cols - 1) // cols) * (T + 6)), (244, 239, 228)); out = []
for k, x in enumerate(sel):
    img = cv2.cvtColor(cv2.imread(x['img']), cv2.COLOR_BGR2RGB); idx, pal = Z.sandify_hi(img, tuple(x['crop']))
    im.paste(Image.fromarray(Z.render_sand(idx, pal, 1)).resize((T, T), Image.NEAREST), ((k % cols) * (T + 6), (k // cols) * (T + 6)))
    out.append({kk: x[kk] for kk in ['src', 'id', 'crop', 'title', 'artist', 'date', 'credit', 'page']} | ({'url': x['url']} if x.get('url') else {}) | {'converter': 'sandify_hi', 'colours': len(pal)})
im.save(f'picks/{sys.argv[2]}.png'); json.dump(out, open(f'picks/{sys.argv[2]}.json', 'w'), indent=1); print(sys.argv[2], len(out))
