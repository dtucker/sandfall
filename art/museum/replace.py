"""Fill the duplicate slots (build/dupes.json) with unused works from the same movement (Dan, 2026-12-16).
Candidates: pools/<pool>-new-auto-0.json (unused.py, then autopick.py). Best score first, only autopick's 'ok'
ones, no two prints of one image. A slot with no candidate is listed under 'none' (remove that level, or a new
detail). python3 replace.py -> picks/<world>.json patched, build/replaced.json, build/replacements.png"""
import json, os, cv2, re
from PIL import Image, ImageDraw
import sandify as Z, sources as S
from dupes import PRINT_ARTISTS, norm
POOLS = {'wpa-outdoors': ['wpa-outdoors'], 'wpa-music': ['wpa-music'], 'wpa-health': ['wpa-health'], 'circus': ['circus'], 'magic': ['magic'], 'pointillism': ['pointillism'], 'nabis': ['nabis'], 'belle-epoque': ['belle-epoque'], 'belle-epoque2': ['belle-epoque2'],
         'posters2': ['belle-epoque', 'art-nouveau'], 'arts-crafts': ['arts-crafts'], 'expressionist': ['expressionist'],
         'folk-art': ['folk-art', 'fraktur'], 'impressionism-2': ['impressionism'], 'hudson-river': ['hudson-river'], 'samplers': ['samplers'], 'blue-white': ['blue-white'], 'persian': ['persian'], 'islamic-tile': ['islamic-tile'], 'quilts-2': ['quilts', 'navajo'], 'nat-history': ['nat-plants', 'nat-animals'],
         'ukiyoe-nature': ['ukiyoe-nature'], 'chinese-tex': ['chinese-tex'], 'indian-tex': ['indian-tex'],
         'ottoman-tex': ['ottoman-tex'], 'carpets': ['carpets2'], 'greek-vases': ['greek-vases'], 'coptic': ['coptic'],
         'andean-tex': ['andean-tex'], 'andean-pot': ['andean-pot'],
         'ukiyoe-landscapes': ['ukiyoe-landscape'], 'stained-glass': ['stained-glass'], 'tapestry': ['tapestry']}
if __name__ == '__main__':
    MIN_Q = float(os.environ.get('MIN_Q', '0'))
    dupes = json.load(open('build/dupes.json'))
    taken = set(); takenp = set(); replaced = []; none = []
    byworld = {}
    for d in dupes: byworld.setdefault(d['world'], []).append(d['index'])
    for w, slots in byworld.items():
        cands = []
        for pk in POOLS[w]:
            f = f'pools/{pk}-new-auto-0.json'
            if not os.path.exists(f): continue
            pool = json.load(open(f'pools/{pk}-new.json'))
            for c in json.load(open(f)):
                if c['ok'] and c['q'] >= MIN_Q: c['url'] = pool[c['pool']]['url']; cands.append(c)
        cands.sort(key=lambda c: -c['q'])
        picks = json.load(open(f'picks/{w}.json'))
        for i in sorted(slots):
            c = next((c for c in cands if (c['src'], str(c['id'])) not in taken
                      and not (norm(c['artist']) in PRINT_ARTISTS and (norm(c['title']), norm(c['artist'])) in takenp)), None)
            if c is None: none.append(dict(world=w, index=i, old=picks[i]['title'])); continue
            taken.add((c['src'], str(c['id']))); takenp.add((norm(c['title']), norm(c['artist'])))
            old = picks[i]['title']
            picks[i] = dict(src=c['src'], id=str(c['id']), crop=c['crop'], title=c['title'], artist=c['artist'], date=c['date'],
                            credit=c['credit'], page=c['page'], converter='sandify_hi', colours=c['colours'], url=c['url'])
            replaced.append(dict(world=w, index=i, old=old, new=c['title'], q=c['q'], img=c['img']))
        json.dump(picks, open(f'picks/{w}.json', 'w'), indent=1, ensure_ascii=False)
    json.dump(dict(replaced=replaced, none=none), open('build/replaced.json', 'w'), indent=1, ensure_ascii=False)
    print('replaced', len(replaced), 'no candidate', len(none))
    for n in none: print('  none', n)
    # review sheet: original crop | sand picture, 4 pairs per row
    T = 160; cols = 4
    im = Image.new('RGB', (cols * (2 * T + 20), ((len(replaced) + cols - 1) // cols) * (T + 26)), (244, 239, 228)); dr = ImageDraw.Draw(im)
    for k, r in enumerate(replaced):
        p = json.load(open(f"picks/{r['world']}.json"))[r['index']]
        img = cv2.cvtColor(cv2.imread(r['img']), cv2.COLOR_BGR2RGB); x, y, s = p['crop']
        idx, pal = Z.sandify_hi(img, (x, y, s))
        X, Y = (k % cols) * (2 * T + 20), (k // cols) * (T + 26)
        im.paste(Image.fromarray(cv2.resize(img[y:y + s, x:x + s], (T, T))), (X, Y))
        im.paste(Image.fromarray(Z.render_sand(idx, pal, 1)).resize((T, T), Image.NEAREST), (X + T + 2, Y))
        dr.text((X, Y + T + 2), f"{r['world'][:12]} #{r['index']} q{r['q']}", fill=(0, 0, 0))
    im.save('build/replacements.png')
