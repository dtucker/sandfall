"""Q4: what's left to redraw (fix list minus drawn SVGs, minus pour levels).   python3 art/todo.py [world]"""
import csv, os, sys, collections
H = os.path.dirname(os.path.abspath(__file__))
done = {f[:-4] for f in os.listdir(os.path.join(H, 'redraw')) if f.endswith('.svg')}
rows = [r for r in csv.DictReader(open(os.path.join(H, '..', 'lab', 'quality', 'fixlist.csv')))
        if r['fix'] in ('redraw', 'replace') and r['mode'] != 'pour' and f"{r['world']}-{r['index']}" not in done]
if len(sys.argv) > 1:
    for r in rows:
        if r['world'] == sys.argv[1]: print(f"{r['world']}-{r['index']}", r['mode'], r['name'])
else:
    print(len(rows), 'left', collections.Counter(r['world'] for r in rows).most_common())
