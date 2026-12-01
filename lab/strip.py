import sys
from PIL import Image
out, sc, *names = sys.argv[1:]; sc = int(sc)
ims = [Image.open(f'tour/{n}.png') for n in names]
ims = [i.resize((i.width // sc, i.height // sc)) for i in ims]
g = 12
o = Image.new('RGB', (sum(i.width for i in ims) + g * (len(ims) + 1), max(i.height for i in ims) + 2 * g), '#888')
x = g
for i in ims: o.paste(i, (x, g)); x += i.width + g
o.save(out)
