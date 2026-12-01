"""Small sheet of original pictures still to redraw for one world.  python3 art/thumbs.py WORLD -> art/redraw/out/thumbs.png"""
import json, gzip, os, sys, subprocess
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import redraw
H = os.path.dirname(os.path.abspath(__file__))
A = json.load(gzip.open(os.path.join(H, 'hi_all.orig.json.gz')))
keys = subprocess.run(['python3', os.path.join(H, 'todo.py'), sys.argv[1]], capture_output=True, text=True).stdout.split('\n')
keys = [l.split(' ', 2) for l in keys if l]
S, per = 96, 8
im = Image.new('RGB', (per * (S + 6), ((len(keys) + per - 1) // per) * (S + 14)), 'white'); d = ImageDraw.Draw(im)
for i, (k, m, n) in enumerate(keys):
    x, y = (i % per) * (S + 6), (i // per) * (S + 14)
    im.paste(redraw.png_of(A[k], S), (x, y)); d.text((x, y + S + 1), k + ' ' + n[:12], fill='black')
im.save(os.path.join(H, 'redraw', 'out', 'thumbs.png')); print(len(keys))
