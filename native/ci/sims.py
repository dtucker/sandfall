"""CI helper: print 'name<TAB>udid' for each screenshot device, creating a simulator on the newest iOS 26 runtime if
none exists. Device types are matched by name, so renamed models fail loudly instead of silently picking another.
    python3 native/ci/sims.py "iPhone SE (3rd generation)" "iPhone 16" ...
"""
import json, subprocess, sys
j = lambda *a: json.loads(subprocess.run(['xcrun', 'simctl', 'list', '-j', *a], capture_output=True, check=True).stdout)
rts = [r for r in j('runtimes')['runtimes'] if r['isAvailable'] and r['identifier'].split('.')[-1].startswith('iOS-26')]
if not rts: sys.exit('no iOS 26 simulator runtime: ' + ', '.join(r['name'] for r in j('runtimes')['runtimes']))
rt = sorted(rts, key=lambda r: [int(x) for x in r['version'].split('.')])[-1]
types = {t['name']: t['identifier'] for t in j('devicetypes')['devicetypes']}
devices = j('devices')['devices'].get(rt['identifier'], [])
for name in sys.argv[1:]:
    have = [d for d in devices if d['name'] == name and d['isAvailable']]
    if have: udid = have[0]['udid']
    elif name in types:
        udid = subprocess.run(['xcrun', 'simctl', 'create', name, types[name], rt['identifier']], capture_output=True, text=True, check=True).stdout.strip()
    else:
        sys.exit(f'no device type "{name}". Known: ' + ', '.join(n for n in types if n.startswith(('iPhone', 'iPad'))))
    print(f'{name}\t{udid}')
print(f'runtime {rt["name"]}', file=sys.stderr)
