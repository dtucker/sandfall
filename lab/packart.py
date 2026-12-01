# Pack the full-resolution pictures (art3/hi_all.json) into sandfall.html: one deflated, base64 blob
# per world, unpacked the first time any of that world's pictures is asked for.
import json, zlib, base64, re, sys
SRC = sys.argv[1] if len(sys.argv) > 1 else 'art3/hi_all.json'
exec(open('putart.py').read().split('n = 0')[0].replace("art = json.load(open(src)); s = open('sandfall.html').read()", ''))
art = json.load(open(SRC)); s = open('sandfall.html').read()
worlds = {}
for k, v in art.items(): worlds.setdefault(k.split('-')[0], []).append(k + ':' + enc(v))
blobs = []
for w in sorted(worlds, key=int):
    c = zlib.compressobj(9, zlib.DEFLATED, -15); z = c.compress('\n'.join(worlds[w]).encode()) + c.flush()
    blobs.append(f"  '{w}': '{base64.b64encode(z).decode()}',")
inflate = open('inf/inflate.js').read().split("if (typeof module")[0].strip()
block = ('// Level pictures, one packed block per world (deflate + base64 of "key:palette|runs" lines).\n'
         '// A world is unpacked the first time one of its pictures is looked up.\nconst ART_Z = {\n' + '\n'.join(blobs) + '\n};\n'
         + inflate + '\n'
         "const LEVEL_ART = new Proxy({}, { get(t, k) {\n"
         "  if (typeof k !== 'string') return undefined;\n"
         "  const w = k.split('-')[0];\n"
         "  if (!(k in t) && ART_Z[w]) {\n"
         "    const bin = atob(ART_Z[w]), u = new Uint8Array(bin.length); for (let i = 0; i < bin.length; i++) u[i] = bin.charCodeAt(i);\n"
         "    new TextDecoder().decode(inflateRaw(u)).split('\\n').forEach(l => { const c = l.indexOf(':'); t[l.slice(0, c)] = l.slice(c + 1); });\n"
         "    delete ART_Z[w];\n"
         "  }\n"
         "  return t[k];\n"
         "} });\n")
if '// Level pictures, one packed block per world' in s:
    a = s.index('// Level pictures, one packed block per world'); b = s.index('} });\n', a) + 6
else:
    a = s.index('const LEVEL_ART = {'); b = s.index('\n};\n', a) + 4
s = s[:a] + block + s[b:]
open('sandfall.html', 'w').write(s); print('packed', len(art), 'pictures,', sum(len(x) for x in blobs), 'bytes')
