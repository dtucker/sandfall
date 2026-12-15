"""M7 pilot: title-screen mock-ups for 3 new worlds, poster option A (drawn, like today's worlds) vs B (the real
artwork). Layout copied from the native title screen (iPhone 16, 393x852). Output: pilot.html -> pilot.png"""
import math

FONTS = '/home/claude/sandfall/native/Sandfall/Resources/Fonts'
FACES = [('Marcellus SC', 'marcellus-sc-latin-400-normal.ttf', 400), ('Lora', 'lora-latin-400-normal.ttf', 400),
         ('Lora', 'lora-latin-600-normal.ttf', 600), ('Cormorant Garamond', 'cormorant-garamond-latin-700-normal.ttf', 700),
         ('Karla', 'karla-latin-400-normal.ttf', 400), ('Karla', 'karla-latin-600-normal.ttf', 600),
         ('Old Standard TT', 'old-standard-tt-latin-700-normal.ttf', 700), ('Old Standard TT', 'old-standard-tt-latin-400-normal.ttf', 400),
         ('Work Sans', 'work-sans-latin-400-normal.ttf', 400), ('Work Sans', 'work-sans-latin-600-normal.ttf', 600)]

W, PH = 393, 425

def meander(y, h, fg, bg):
    s = f'<rect y="{y}" width="{W}" height="{h}" fill="{bg}"/>'
    u = h / 5
    for x in range(0, W + 40, int(4 * u)):
        s += (f'<path d="M{x} {y+h-u} v{-3*u} h{3*u} v{2*u} h{-u*1.6} v{-u*0.01}" fill="none" stroke="{fg}" '
              f'stroke-width="{u*0.7:.1f}" stroke-linecap="square"/>')
    return s

def greek_a():
    T, K, C = '#c96a35', '#1b1512', '#efe2cc'
    s = f'<rect width="{W}" height="{PH}" fill="{C}"/>'
    s += meander(0, 40, K, C) + meander(PH - 40, 40, K, C)
    # black-figure amphora
    cx, top = W / 2, 70
    s += (f'<path d="M{cx-34} {top} h68 v22 q0 14 26 30 q70 40 62 120 q-8 90 -70 120 l-6 18 h-92 l-6 -18 '
          f'q-62 -30 -70 -120 q-8 -80 62 -120 q26 -16 26 -30z" fill="{K}"/>')
    s += f'<path d="M{cx-40} {top+30} q-70 -10 -66 50" fill="none" stroke="{K}" stroke-width="12"/>'
    s += f'<path d="M{cx+40} {top+30} q70 -10 66 50" fill="none" stroke="{K}" stroke-width="12"/>'
    s += f'<rect x="{cx-112}" y="{top+92}" width="224" height="112" rx="10" fill="{T}"/>'
    for i in range(4):  # runners, simple black figures
        x = cx - 86 + i * 56
        s += (f'<circle cx="{x}" cy="{top+112}" r="8" fill="{K}"/><path d="M{x} {top+120} l-6 34 l-16 28 M{x-6} {top+154} l14 30 '
              f'M{x-2} {top+130} l-20 10 M{x-2} {top+130} l22 -8" stroke="{K}" stroke-width="7" stroke-linecap="round" fill="none"/>')
    return s

def persian_a():
    L, G, Q, C, R = '#1f2d5c', '#c8962e', '#2f8a7a', '#f1e8d6', '#c4472f'
    s = f'<rect width="{W}" height="{PH}" fill="{L}"/>'
    # pointed arch
    s += (f'<path d="M60 {PH} V170 Q60 90 196.5 40 Q333 90 333 170 V{PH}z" fill="{C}" stroke="{G}" stroke-width="10"/>')
    s += f'<path d="M84 {PH} V176 Q84 110 196.5 66 Q309 110 309 176 V{PH}z" fill="#e8d9b8"/>'
    s += f'<rect x="84" y="300" width="225" height="{PH-300}" fill="{Q}" opacity=".9"/>'
    # cypress and flowering tree
    s += f'<path d="M150 300 q-22 -70 0 -170 q22 100 0 170z" fill="#245a3c"/>'
    s += f'<rect x="236" y="230" width="8" height="72" fill="#6b4a2a"/>'
    for (x, y, r) in [(240, 200, 34), (214, 220, 22), (266, 222, 24)]:
        s += f'<circle cx="{x}" cy="{y}" r="{r}" fill="#5f8f4e"/>'
    for k in range(14):
        a = k * 2.4
        s += f'<circle cx="{240+math.cos(a)*30:.0f}" cy="{206+math.sin(a)*24:.0f}" r="4" fill="#f2c6c8"/>'
    for x in range(100, 300, 26):
        s += f'<circle cx="{x}" cy="{340+(x%3)*14}" r="5" fill="{R}"/><circle cx="{x+12}" cy="{372+(x%2)*12}" r="4" fill="{G}"/>'
    s += f'<circle cx="196.5" cy="112" r="16" fill="{G}"/>'
    return s

def quilt_a():
    Rd, Gn, Y, C, Pk = '#b8312f', '#2e6b3a', '#e0b43a', '#f4ecdc', '#e7a7a0'
    s = f'<rect width="{W}" height="{PH}" fill="{C}"/>'
    # sawtooth border
    for x in range(0, W, 24):
        s += f'<path d="M{x} 0 l12 18 l12 -18z M{x} {PH} l12 -18 l12 18z" fill="{Rd}"/>'
    cx, cy = W / 2, PH / 2
    cols = [Rd, Y, Gn, Pk, Rd, Y, Gn]
    for ring in range(6, 0, -1):  # eight-point star of diamonds
        r = ring * 26
        for k in range(8):
            a = k * math.pi / 4
            p = [(cx, cy), (cx + math.cos(a - .39) * r * .62, cy + math.sin(a - .39) * r * .62),
                 (cx + math.cos(a) * r, cy + math.sin(a) * r), (cx + math.cos(a + .39) * r * .62, cy + math.sin(a + .39) * r * .62)]
            s += '<path d="M' + ' L'.join(f'{x:.1f} {y:.1f}' for x, y in p) + f'z" fill="{cols[ring]}" stroke="{C}" stroke-width="2"/>'
    return s

WORLDS = [
    dict(id='greek-vases', name='Greek vase painting', where='Athens · 600–300 BCE', bg='#efe2cc', fg='#1b1512', muted='#6d5f52',
         accent='#b8552a', track='#e2d3ba', disp="'Marcellus SC'", dsize=78, dweight=400, body="'Lora'", italic=False, case='none',
         a=greek_a, credit='Panathenaic prize amphora, c. 530 BCE · The Met'),
    dict(id='persian', name='Persian painting', where='Iran · 1300–1700', bg='#f1e8d6', fg='#1f2d5c', muted='#5d6584',
         accent='#1f2d5c', track='#e3d7bf', disp="'Cormorant Garamond'", dsize=92, dweight=700, body="'Karla'", italic=True, case='none',
         a=persian_a, credit='Rustam Lassoing his Horse, c. 1500 · Art Institute of Chicago'),
    dict(id='quilts', name='American quilts', where='United States · 1800–1930', bg='#f4ecdc', fg='#2a2522', muted='#6f655c',
         accent='#b8312f', track='#e6dccb', disp="'Old Standard TT'", dsize=86, dweight=700, body="'Work Sans'", italic=False, case='none',
         a=quilt_a, credit='Star of Bethlehem Quilt, c. 1845 · The Met'),
]

def phone(w, opt):
    poster = (f'<svg width="{W}" height="{PH}" viewBox="0 0 {W} {PH}">{w["a"]()}</svg>' if opt == 'A' else
              f'<div style="width:{W}px;height:{PH}px;background:url({w["id"]}-art.jpg) center/cover"></div>'
              f'<div class="cred">{w["credit"]}</div>')
    jars = ''.join(f'<i style="background:{w["accent"] if k < 2 else "transparent"};opacity:{1 if k < 2 else .5}"></i>' for k in range(36))
    st = 'italic' if w['italic'] else 'normal'
    return f'''<div class="ph" style="background:{w['bg']};color:{w['fg']}">
  <div class="poster">{poster}</div>
  <div class="col">
    <div class="logo" style="font-family:{w['disp']};font-size:{w['dsize']}px;font-weight:{w['dweight']};font-style:{st}">Jar<br>Nouveau</div>
    <div class="rule" style="background:{w['fg']}"></div>
    <div class="tag" style="font-family:{w['body']}">DRAIN THE PICTURE.<br>FILL THE JARS.</div>
    <div class="wn" style="font-family:{w['body']};color:{w['muted']}">{w['name']} · {w['where']}</div>
    <div class="jars" style="--c:{w['muted']}">{jars}</div>
    <div class="btns"><b style="background:{w['accent']};color:{w['bg']};font-family:{w['body']}">CONTINUE</b><b style="background:{w['track']};color:{w['fg']};font-family:{w['body']}">WORLDS</b></div>
  </div>
  <div class="opt">{opt}</div></div>'''

faces = ''.join(f"@font-face{{font-family:'{f}';src:url(file://{FONTS}/{p});font-weight:{wt}}}" for f, p, wt in FACES)
html = f'''<!doctype html><html><head><meta charset="utf-8"><style>{faces}
body{{margin:0;background:#d9d6d0;font-family:'Karla';display:grid;grid-template-columns:repeat(6,{W}px);gap:28px;padding:56px 28px 28px;width:max-content}}
h3{{grid-column:span 2;margin:0 0 -16px;font:600 22px 'Karla';color:#333}}
.ph{{width:{W}px;height:852px;position:relative;overflow:hidden;border-radius:44px;box-shadow:0 8px 30px rgba(0,0,0,.25)}}
.poster{{height:{PH}px;position:relative}} .poster svg{{display:block}}
.cred{{position:absolute;left:10px;bottom:8px;font:400 10px 'Karla';color:#fff;background:rgba(0,0,0,.45);padding:3px 7px;border-radius:9px}}
.col{{padding:26px 29px 0}} .logo{{line-height:.92;letter-spacing:-.01em}}
.rule{{height:2px;margin:18px 0 16px}} .tag{{font-weight:600;font-size:11px;letter-spacing:.2em;line-height:1.5}}
.wn{{font-size:13px;margin:12px 0 14px}}
.jars{{display:flex;gap:2px}} .jars i{{flex:1;height:30px;border:1px solid var(--c);border-radius:3px 3px 5px 5px;opacity:.5}}
.btns{{display:flex;gap:12px;margin-top:22px}} .btns b{{height:58px;border-radius:29px;display:flex;align-items:center;justify-content:center;font-weight:600;letter-spacing:.2em;font-size:13px}}
.btns b:first-child{{flex:1.4}} .btns b:last-child{{flex:1}}
.opt{{position:absolute;top:12px;right:14px;font:700 15px 'Karla';background:#fff;color:#111;border-radius:14px;padding:3px 10px}}
</style></head><body>
{''.join(f'<h3>{w["name"]}</h3>' for w in WORLDS)}
{''.join(phone(w, o) for w in WORLDS for o in 'AB')}
</body></html>'''
open('pilot.html', 'w').write(html)
