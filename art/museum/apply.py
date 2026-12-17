"""Put the chosen replacements (choices.json) into the duplicate slots (build/dupes.json).
python3 apply.py -> picks/<world>.json patched, build/replaced.json, build/replacements.png"""
import json, cv2
from PIL import Image, ImageDraw
import sandify as Z
ch = json.load(open('choices.json')); dupes = json.load(open('build/dupes.json'))
byworld = {}
for d in dupes: byworld.setdefault(d['world'], []).append(d['index'])
taken, replaced, none = set(), [], []
for w, slots in byworld.items():
    cands = json.load(open(f'build/cands-{w}.json')); order = [cands[k] for k in ch.get(w, [])]
    picks = json.load(open(f'picks/{w}.json'))
    for i in sorted(slots):
        c = next((c for c in order if c.get('match', 0) < 25 and (c['src'], str(c['id'])) not in taken), None)
        if c is None: none.append(dict(world=w, index=i, old=picks[i]['title'])); continue
        taken.add((c['src'], str(c['id'])))
        old = picks[i]['title']
        picks[i] = dict(src=c['src'], id=str(c['id']), crop=c['crop'], title=c['title'], artist=c['artist'], date=c['date'],
                        credit=c['credit'], page=c['page'], converter='sandify_hi', colours=c['colours'], url=c['url'])
        replaced.append(dict(world=w, index=i, old=old, new=c['title'], img=c['img']))
    json.dump(picks, open(f'picks/{w}.json', 'w'), indent=1, ensure_ascii=False)
json.dump(dict(replaced=replaced, none=none), open('build/replaced.json', 'w'), indent=1, ensure_ascii=False)
print('replaced', len(replaced), 'none', len(none)); [print(' none', n) for n in none]
T, cols = 130, 5
im = Image.new('RGB', (cols * (2 * T + 10), ((len(replaced) + cols - 1) // cols) * (T + 14)), (244, 239, 228)); dr = ImageDraw.Draw(im)
for k, r in enumerate(replaced):
    p = json.load(open(f"picks/{r['world']}.json"))[r['index']]
    img = cv2.cvtColor(cv2.imread(r['img']), cv2.COLOR_BGR2RGB); x, y, s = p['crop']
    idx, pal = Z.sandify_hi(img, (x, y, s)); X, Y = (k % cols) * (2 * T + 10), (k // cols) * (T + 14)
    im.paste(Image.fromarray(cv2.resize(img[y:y + s, x:x + s], (T, T))), (X, Y))
    im.paste(Image.fromarray(Z.render_sand(idx, pal, 1)).resize((T, T), Image.NEAREST), (X + T + 1, Y))
    dr.text((X, Y + T), f"{r['world'][:14]} #{r['index']} {r['new'][:20]}", fill=(0, 0, 0))
im.save('build/replacements.png')
