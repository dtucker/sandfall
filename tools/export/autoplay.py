"""Debug autoplay scripts (native/Sandfall/Resources/Debug/autoplay.json) from the fixtures: the golden bot's moves for
the board samples (tools/export/board.js SAMPLES) and the bonus script for the first two tilt levels.
    python3 tools/export/autoplay.py    (after golden.js --merge and bonus.js)"""
import json, os, re, glob
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
G = os.path.join(ROOT, 'native', 'SandfallKit', 'Tests', 'SandfallKitTests', 'Golden')
OUT = os.path.join(ROOT, 'native', 'Sandfall', 'Resources', 'Debug', 'autoplay.json')
samples = json.loads(re.search(r"const SAMPLES = (\[.*?\]);", open(os.path.join(ROOT, 'tools', 'export', 'board.js')).read()).group(1))
fix = {}
for f in glob.glob(os.path.join(G, 'world-*.json')):
    for l in json.load(open(f))['levels']: fix[l['n']] = l
levels = {str(n): {'seed': fix[n]['seed'], 'end': fix[n]['end'], 'won': fix[n]['won'], 'actions': fix[n]['actions']}
          for n in samples if n in fix}
bon = json.load(open(os.path.join(G, 'bonus.json')))['levels'][:2]
bonus = {str(b['n']): {'seed': b['seed'], 'end': b['end'], 'actions': b['actions']} for b in bon}
note = json.load(open(OUT))['note']
json.dump({'note': note, 'levels': levels, 'bonus': bonus}, open(OUT, 'w'), separators=(',', ':'))
print('levels', list(levels), 'bonus', list(bonus))
