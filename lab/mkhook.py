import re
s = open('sandfall.html').read()
s = s.replace("openTitle();\nrequestAnimationFrame(frame);", "openTitle();\nwindow.__T={openLab,mapLabDef,levelMode,startLevel,openMap,closeMap,tick,hideOverlay,openTitle,openSheet,showOverlay,openPause,showWin,render,applyTheme};\nrequestAnimationFrame(frame);", 1)
s = re.sub(r'<link rel="stylesheet" href="https://fonts.googleapis.com[^"]*">', '<link rel="stylesheet" href="localfonts.css">', s)
s = s.replace('<link rel="preconnect" href="https://fonts.googleapis.com">', '')
open('sf_hook.html', 'w').write(s)
