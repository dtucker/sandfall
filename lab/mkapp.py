# Build the iPhone app's copy of the game: phone/index.html with every font served from the app
# bundle instead of Google Fonts, so the app works offline and contacts no one.
import re, shutil, glob, os
src = open('phone/index.html').read()
out = 'ios/Sandfall/Web'
for f in glob.glob(out + '/*'): os.remove(f)
s = re.sub(r'<link rel="preconnect" href="https://fonts\.googleapis\.com"[^>]*>\s*', '', src)
s = re.sub(r'<link rel="preconnect" href="https://fonts\.gstatic\.com"[^>]*>\s*', '', s)
s, n1 = re.subn(r'<link rel="stylesheet" href="https://fonts\.googleapis\.com/css2\?[^"]*">', '<link rel="stylesheet" href="font-base.css">', s)
a = "l.href = 'https://fonts.googleapis.com/css2?' + T.fonts + '&display=swap';"
n2 = s.count(a); s = s.replace(a, "l.href = 'font-' + id + '.css';")
left = re.findall(r'https?://(?!www\.w3\.org)[a-zA-Z0-9.-]+', s)
assert n1 == 1 and n2 == 1 and not left, (n1, n2, left)
open(out + '/index.html', 'w').write(s)
for f in glob.glob('fontwork/out/*'): shutil.copy(f, out)
print('app web folder:', len(os.listdir(out)), 'files,', round(sum(os.path.getsize(os.path.join(out, f)) for f in os.listdir(out)) / 1e6, 2), 'MB')
