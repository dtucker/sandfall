"""Writes build/sizes.json and build/world-ease.json (from assemble.py) into lab/sandfall.html's WORLD_SIZES block."""
import json, os, re
ROOT = os.path.dirname(os.path.abspath(__file__)); HTML = os.path.join(ROOT, '..', '..', 'lab', 'sandfall.html')
sizes = json.load(open(os.path.join(ROOT, 'build', 'sizes.json'))); ease = json.load(open(os.path.join(ROOT, 'build', 'world-ease.json')))
s = open(HTML).read()
s, n = re.subn(r"const WORLD_SIZES = \[.*?\];\nconst WORLD_EASE = \[.*?\];", f"const WORLD_SIZES = {json.dumps(sizes)};\nconst WORLD_EASE = {json.dumps(ease)};", s)
assert n == 1
open(HTML, 'w').write(s)
print(sum(sizes), 'levels in', len(sizes), 'worlds')
