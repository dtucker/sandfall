"""Search museums for public-domain artworks and download their images.
Every record: {src, id, title, artist, date, year, url (image), page, credit}. Only works the museum marks free to use
(Art Institute of Chicago: is_public_domain; the Met: isPublicDomain; Cleveland: share_license_status CC0).
Images are cached in ~/museum-cache/<src>/<id>.jpg (not in the repo)."""
import json, os, re, time, urllib.parse, urllib.request
CACHE = os.path.expanduser('~/museum-cache')
UA = {'User-Agent': 'JarNouveau-art-pipeline/1.0 (personal game project)'}

def get(url, tries=3):
    for k in range(tries):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=40) as r: return r.read()
        except Exception as e:
            if k == tries - 1: raise
            time.sleep(1 + 2 * k)

def jget(url): return json.loads(get(url))

def year_of(s):
    m = re.search(r'(\d{3,4})', s or ''); return int(m.group(1)) if m else None

def aic(q, limit=100, extra=None):
    out, page = [], 1
    while len(out) < limit:
        p = {'q': q, 'query[term][is_public_domain]': 'true', 'limit': 100, 'page': page,
             'fields': 'id,title,artist_title,date_display,date_start,image_id,credit_line,classification_title,style_title'}
        if extra: p.update(extra)
        d = jget('https://api.artic.edu/api/v1/artworks/search?' + urllib.parse.urlencode(p))
        for a in d['data']:
            if not a.get('image_id'): continue
            out.append(dict(src='aic', id=str(a['id']), title=a['title'], artist=a.get('artist_title') or '',
                            date=a.get('date_display') or '', year=a.get('date_start'), kind=a.get('classification_title'),
                            url=f"https://www.artic.edu/iiif/2/{a['image_id']}/full/843,/0/default.jpg",
                            page=f"https://www.artic.edu/artworks/{a['id']}",
                            credit=f"{a.get('artist_title') or 'Unknown'}. {a['title']}, {a.get('date_display')}. The Art Institute of Chicago."))
        if page >= d['pagination']['total_pages'] or page >= 10: break
        page += 1
    return out[:limit]

def met(q, limit=100, **flt):
    p = {'q': q, 'isPublicDomain': 'true', 'hasImages': 'true'}; p.update({k: v for k, v in flt.items()})
    # v1/search was retired 2026-10-01; v1.1 is paginated (offset, limit)
    p['limit'] = min(200, limit * 2)
    ids = jget('https://collectionapi.metmuseum.org/public/collection/v1.1/search?' + urllib.parse.urlencode(p)).get('objectIDs') or []
    out = []
    for i in ids[:limit * 2]:
        try: o = jget(f'https://collectionapi.metmuseum.org/public/collection/v1/objects/{i}')
        except Exception: continue
        if not o.get('isPublicDomain') or not o.get('primaryImageSmall'): continue
        out.append(dict(src='met', id=str(i), title=o['title'], artist=o.get('artistDisplayName') or o.get('culture') or '',
                        date=o.get('objectDate') or '', year=o.get('objectBeginDate'), kind=o.get('classification') or o.get('objectName'),
                        url=o['primaryImageSmall'], page=o.get('objectURL'),
                        credit=f"{o.get('artistDisplayName') or o.get('culture') or 'Unknown'}. {o['title']}, {o.get('objectDate')}. The Metropolitan Museum of Art."))
        if len(out) >= limit: break
        time.sleep(0.05)
    return out

def cma(q, limit=100, **flt):
    p = {'q': q, 'cc0': 1, 'has_image': 1, 'limit': min(limit, 1000)}; p.update(flt)
    d = jget('https://openaccess-api.clevelandart.org/api/artworks/?' + urllib.parse.urlencode(p))
    out = []
    for a in d['data']:
        im = (a.get('images') or {}).get('web')
        if not im: continue
        who = ', '.join(c['description'].split(' (')[0] for c in a.get('creators') or []) or a.get('culture', [''])[0] if a.get('culture') else ''
        out.append(dict(src='cma', id=str(a['id']), title=a['title'], artist=who, date=a.get('creation_date') or '',
                        year=a.get('creation_date_earliest'), kind=a.get('type'), url=im['url'], page=a.get('url'),
                        credit=f"{who or 'Unknown'}. {a['title']}, {a.get('creation_date')}. The Cleveland Museum of Art."))
    return out

def fetch(rec):
    d = os.path.join(CACHE, rec['src']); os.makedirs(d, exist_ok=True)
    f = os.path.join(d, rec['id'] + '.jpg')
    if not os.path.exists(f) or os.path.getsize(f) < 1000:
        open(f, 'wb').write(get(rec['url']))
    return f

def hires(rec):
    """A bigger image of the same work (for detail crops). Cached as <id>_hi.jpg."""
    d = os.path.join(CACHE, rec['src']); os.makedirs(d, exist_ok=True)
    f = os.path.join(d, rec['id'] + '_hi.jpg')
    if os.path.exists(f) and os.path.getsize(f) > 1000: return f
    if rec['src'] == 'aic': url = rec['url'].replace('/full/843,/', '/full/3000,/')
    elif rec['src'] == 'cma': url = rec['url'].replace('_web.jpg', '_print.jpg')
    elif rec['src'] == 'loc': url = rec.get('hi') or rec['url']
    elif rec['src'] == 'met': url = jget(f"https://collectionapi.metmuseum.org/public/collection/v1/objects/{rec['id']}").get('primaryImage') or rec['url']
    else: url = rec['url']
    data = get(url)
    import cv2, numpy as np
    im = cv2.imdecode(np.frombuffer(data, np.uint8), cv2.IMREAD_COLOR)
    h, w = im.shape[:2]
    if max(h, w) > 2600: im = cv2.resize(im, (int(w * 2600 / max(h, w)), int(h * 2600 / max(h, w))), interpolation=cv2.INTER_AREA)
    cv2.imwrite(f, im, [cv2.IMWRITE_JPEG_QUALITY, 92]); return f

def loc(q, limit=200, collection=None):
    """Library of Congress prints and photographs (posters). `collection` = a loc.gov collection slug, e.g.
    'works-progress-administration-posters' (US government work: public domain). Other posters: checked one by one
    for 'no known restrictions' before they're used (see picks)."""
    out, page = [], 1
    while len(out) < limit:
        if collection:
            d = jget(f'https://www.loc.gov/collections/{collection}/?' + urllib.parse.urlencode({'fo': 'json', 'c': 100, 'sp': page, **({'q': q} if q else {})}))
            rows = [(r.get('title') or '', r.get('date') or '', next((u for u in r.get('image_url') or [] if '_150px' in u), None), r.get('url')) for r in d.get('results', [])]
            more = d.get('pagination', {}).get('next')
        else:
            d = jget('https://www.loc.gov/pictures/search/?' + urllib.parse.urlencode({'q': q, 'fo': 'json', 'c': 100, 'sp': page}))
            rows = [(r.get('title') or '', r.get('created_published_date') or '', (r.get('image') or {}).get('full'), (r.get('links') or {}).get('item')) for r in d.get('results', [])]
            more = d.get('pages', {}).get('next') if isinstance(d.get('pages'), dict) else None
        for t, date, img, page_url in rows:
            if not img or '_150px' not in img: continue
            base = img.split('#')[0].replace('_150px.jpg', '')
            who = t.split(' / ')[-1] if ' / ' in t else ''
            out.append(dict(src='loc', id=base.rsplit('/', 1)[-1], title=t.split(' / ')[0], artist=who, date=date, year=year_of(date),
                            kind='poster', url=base + 'r.jpg', hi=base + 'v.jpg', page=page_url,
                            credit=f"{who or 'Unknown'}. {t.split(' / ')[0]}, {date}. Library of Congress."))
        if not rows or not more: break
        page += 1
    return out[:limit]
