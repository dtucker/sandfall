"""No artwork twice (Dan, 2026-12-16). Lists every pick that repeats an image already used elsewhere:
- the same museum object in a second world (all its uses there),
- another museum's print of the same image (same title and artist; only for prints, see SAME_IMAGE),
- two uses of one object in a world whose crops mostly coincide (intersection over union > 0.5: the same view twice).
Detail crops of one work inside its world stay: Dan's Dec 14 fill rule.
python3 dupes.py -> build/dupes.json [{world, index, why}] (the uses to replace)."""
import json, re, collections, os
from build_art import ORDER
ROOT = os.path.dirname(os.path.abspath(__file__))
norm = lambda t: re.sub(r'[^a-z0-9]', '', (t or '').lower())
# prints and posters: different museums hold impressions of one image. Generic titles (certificates, samplers,
# quilts) are different objects and are not matched by title.
PRINT_ARTISTS = {'henridetoulouselautrec', 'thophilealexandrepierresteinlen'}

if __name__ == '__main__':
    rows = []
    for k in ORDER:
        for i, p in enumerate(json.load(open(os.path.join(ROOT, 'picks', k + '.json')))):
            img = ('t', norm(p['title']), norm(p.get('artist'))) if norm(p.get('artist')) in PRINT_ARTISTS else ('o', p['src'], p['id'])
            rows.append(dict(world=k, index=i, src=p['src'], id=p['id'], crop=p['crop'], img=img, title=p['title']))

    out = []
    groups = collections.defaultdict(list)
    for r in rows: groups[r['img']].append(r)
    order = {k: j for j, k in enumerate(ORDER)}
    for img, uses in groups.items():
        worlds = collections.Counter(u['world'] for u in uses)
        if len(worlds) > 1:
            home = max(worlds, key=lambda w: (worlds[w], -order[w]))   # the world that uses it most keeps it
            for u in uses:
                if u['world'] != home: out.append(dict(world=u['world'], index=u['index'], why=f"also in {home}", title=u['title']))
            uses = [u for u in uses if u['world'] == home]
        objs = collections.Counter((u['src'], u['id']) for u in uses)
        if len(objs) > 1:   # two museums' prints of one image in one world: keep the one used most
            keep = max(objs, key=lambda o: objs[o])
            for u in uses:
                if (u['src'], u['id']) != keep: out.append(dict(world=u['world'], index=u['index'], why='another print of the same image', title=u['title']))
            uses = [u for u in uses if (u['src'], u['id']) == keep]
        # same object, crops that mostly overlap = the same view twice
        for a in range(len(uses)):
            for b in range(a + 1, len(uses)):
                x1, y1, s1 = uses[a]['crop']; x2, y2, s2 = uses[b]['crop']
                ix = max(0, min(x1 + s1, x2 + s2) - max(x1, x2)); iy = max(0, min(y1 + s1, y2 + s2) - max(y1, y2))
                if ix * iy / (s1 * s1 + s2 * s2 - ix * iy) > 0.5 and not any(o['world'] == uses[b]['world'] and o['index'] == uses[b]['index'] for o in out):
                    out.append(dict(world=uses[b]['world'], index=uses[b]['index'], why=f"same view as {uses[a]['world']} #{uses[a]['index']}", title=uses[b]['title']))
    # the same image as two museum objects, found by feature matching (sameimage.py game): the second one goes
    f = os.path.join(ROOT, 'build', 'sameimage-game.json')
    if os.path.exists(f):
        have = {(o['world'], o['index']) for o in out}
        for p in json.load(open(f)):
            a, b = tuple(p['a']), tuple(p['b'])
            if a in have or b in have: continue
            out.append(dict(world=b[0], index=b[1], why=f'same image as {a[0]} #{a[1]}', title=json.load(open(os.path.join(ROOT, 'picks', b[0] + '.json')))[b[1]]['title']))
            have.add(b)
    out.sort(key=lambda o: (order[o['world']], o['index']))
    os.makedirs(os.path.join(ROOT, 'build'), exist_ok=True)
    json.dump(out, open(os.path.join(ROOT, 'build', 'dupes.json'), 'w'), indent=1)
    print(len(out), 'duplicates'); c = collections.Counter(o['world'] for o in out); print(dict(c))
    print(collections.Counter(o['why'].split(' ')[0] for o in out))
