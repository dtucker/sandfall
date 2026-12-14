# Builds the quality harness: t36b.js (from mk36.py) plus a richer `Q` object with internals
# the scoring tools need (restore, art, themes, bonus-level definitions, sandHeld).
#   python3 quality/mkq.py   (from lab/; needs t36b.js, i.e. run finish.sh or mk36.py first)
import os
here = os.path.dirname(os.path.abspath(__file__))
s = open(os.path.join(here, '..', 't36b.js')).read()
inj = '''globalThis.Q={restore,snapshot,artFor,worldOf,indexIn,THEMES,WORLDS,mapLabDef,labPictureFor,levelFeatures,
 seedId,SIZES,START,worldOf,LEVEL_SALT,BLOCK_SALT,GW,GH,GC,TYPES,BLOCK_SALT,beltWidth,jarBox,openings,get L(){return L},dragSlide,dragFree,endDrag,finishSnap,LAB_MODES,openLab,stepSand,newSimRand,get lab(){return lab},set tiltPtr(v){tiltPtr=v},get labOpen(){return labOpen},get drag(){return drag},set drag(v){drag=v},
 get sandHeld(){return sandHeld}, set sandHeld(v){sandHeld=v},
 get art(){return art}, get totalGrains(){return totalGrains}, get colTotal(){return colTotal},
 get remC(){return remC}, get pieces(){return pieces}, get queues(){return queues}, get belt(){return belt},
 get pending(){return pending}, get N(){return N}, get GR(){return GR}, get mode(){return mode}, get finishing(){return finishing},
 get rem(){return remainingGrains}, cols(){return cols}};
globalThis.T={'''
assert s.count('globalThis.T={') == 1
s = s.replace('globalThis.T={', inj, 1)
# speed: grain flashes are drawing-only; dropping their per-tick sweep changes no game state
flash = '  forGrains(cols, g => { if (g.flash > 0) g.flash -= dt; });\n'
assert s.count(flash) == 1
s = s.replace(flash, '')
open(os.path.join(here, 'tq.js'), 'w').write(s)
print('tq.js', len(s))
