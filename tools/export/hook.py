# Builds export_hook.html: the game with window.__X exposing what the exporters read.
# Runs in real Chromium (not the Node stub) because jar volumes (VOL) are measured on a real canvas;
# the Node stub fakes isPointInPath and gets different volumes, so different jar plans.
#   python3 tools/export/hook.py   (from the repo root) -> tools/export/build/export_hook.html
import os, re
root = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
s = open(os.path.join(root, 'lab', 'sandfall.html')).read()
inj = '''window.__X={startLevel,hideOverlay,levelMode,difficultyFor,mapLabDef,artFor,worldOf,indexIn,seedId,levelName,
 WORLDS,THEMES,TYPES,VOL,FILL,LEVEL_COUNT,SIZES,WORLD_EASE,isPoster,difficultyFor,START,LEVEL_SALT,BLOCK_SALT,GW,GH,GC,G,AW,STEP,SC,RATE,GRAV,JC,SPEED,ENTRY,LOOP,GAP,
 REACH_UP,SLIP,SAND_STEPS,TOUCH,EPS,beltWidth,openings,jarBox,jarSpans,spanOf,floorFor,flowFor,settings,levelFeatures,
 tick,place,snapshot,restore,undo,stepSand,labPictureFor,applyTheme,themeIdOf,WORLD_THEME,CV_THEMES,get CV(){return CV},
 get L(){return L}, get mode(){return mode}, get art(){return art}, get cols(){return cols}, get queues(){return queues},
 get pieces(){return pieces}, get belt(){return belt}, get pending(){return pending}, get N(){return N}, get QC(){return QC},
 get GR(){return GR}, get par3(){return par3}, get par2(){return par2}, get totalGrains(){return totalGrains},
 get rem(){return remainingGrains}, get finishing(){return finishing}, get sandHeld(){return sandHeld}, set sandHeld(v){sandHeld=v}};
'''
anchor = 'bootQuiet = false;\nopenMap(worldOf(saved), \'world\');'
assert s.count(anchor) == 1, 'anchor moved'
s = s.replace(anchor, inj + anchor, 1)
# no web fonts from the network in the export browser
s = re.sub(r'<link rel="stylesheet" href="https://fonts.googleapis.com[^"]*">', '', s)
s = s.replace('<link rel="preconnect" href="https://fonts.googleapis.com">', '')
os.makedirs(os.path.join(root, 'tools', 'export', 'build'), exist_ok=True)
open(os.path.join(root, 'tools', 'export', 'build', 'export_hook.html'), 'w').write(s)
print('export_hook.html', len(s))
