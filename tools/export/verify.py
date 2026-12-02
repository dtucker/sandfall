# Independent check of the exported data (no game code): decodes every picture pack, rebuilds each level's
# starting sand from its picture and floor, and compares the FNV hash with the exporter's startHash.
# Also checks every jar colour exists in the picture and each colour's jar capacities add up to its grains.
#   python3 tools/export/verify.py   (from the repo root)
import json, os, struct, sys
R = os.path.join(os.path.dirname(__file__), '..', '..', 'native', 'Sandfall', 'Resources')
E = json.load(open(os.path.join(R, 'Levels', 'engine.json')))
GW, GH = E['GW'], E['GH']

def pictures(path):
    b = open(path, 'rb').read()
    assert b[:4] == b'SFPX'
    ver, count = struct.unpack_from('<HH', b, 4); assert ver == 1
    o, out = 8, {}
    for _ in range(count):
        n, kind, size, nc = struct.unpack_from('<IBHB', b, o); o += 8
        pal = [b[o + 3 * i:o + 3 * i + 3].hex() for i in range(nc)]; o += 3 * nc
        runs, = struct.unpack_from('<I', b, o); o += 4
        px = bytearray()
        for _ in range(runs):
            ln, ix = struct.unpack_from('<HB', b, o); o += 3
            assert ix < nc
            px += bytes([ix]) * ln
        assert len(px) == size * size, (n, len(px))
        out[(n, kind)] = (size, pal, px)
    assert o == len(b)
    return out

def start_hash(size, px, depth):
    h = 2166136261
    counts = {}
    for y in range(GH):
        ay = y * size // GH
        for x in range(GW):
            if y >= GH - depth[x]: v = 0xFE
            else:
                v = px[ay * size + x * size // GW]; counts[v] = counts.get(v, 0) + 1
            h = ((h ^ v) * 16777619) & 0xFFFFFFFF
    return '%08x' % h, counts

bad, n = [], 0
for w in range(len(E['worlds'])):
    nn = '%02d' % (w + 1)
    L = json.load(open(os.path.join(R, 'Levels', f'world-{nn}.json')))
    P = pictures(os.path.join(R, 'Pictures', f'world-{nn}.sfpx'))
    for lv in L['levels']:
        n += 1
        size, pal, px = P[(lv['n'], 0)]
        depth = E['floor']['tray' if lv['mode'] in ('slide', 'blocks') else 'belt']
        h, counts = start_hash(size, px, depth)
        if h != lv['startHash']: bad.append((lv['n'], 'hash', h, lv['startHash'])); continue
        if sum(counts.values()) != lv['grains']: bad.append((lv['n'], 'grains'))
        jars = [j for q in lv.get('belt', {}).get('lines', []) for j in q] + [p['jar'] for p in lv.get('tray', {}).get('pieces', []) if 'jar' in p]
        caps = {}
        for j in jars: caps[j['c']] = caps.get(j['c'], 0) + j['cap']
        if jars and caps != counts: bad.append((lv['n'], 'caps', caps, counts))
        if lv['mode'] in ('pour', 'tilt') and (lv['n'], 1) not in P: bad.append((lv['n'], 'no bonus picture'))
print('levels', n, 'bad', bad[:5], len(bad))
sys.exit(1 if bad else 0)
