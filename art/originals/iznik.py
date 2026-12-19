"""Jar Nouveau originals: new tile and dish designs in the Islamic tile world's style (Iznik / Ottoman / Persian
glazed ceramics: cobalt, turquoise, white, bole red, green; tulips, carnations, saz leaves, rosettes, star tiles,
split-palmette arabesques). Drawn in code, not copied from any piece. python3 iznik.py OUTDIR -> 768 px PNGs."""
import cairocffi as cairo, math, random, sys, os

S = 768
COBALT, DEEP, TURQ, WHITE, RED, GREEN, NAVY, YELLOW = (
    '#1c3f9e', '#12286b', '#2aa7b8', '#f6f1e4', '#c23a2b', '#3f8f4e', '#0f1a3d', '#e8b928')

def rgb(h):
    return tuple(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))

def jitter(pts, amt, rnd):
    return [(x + rnd.uniform(-amt, amt), y + rnd.uniform(-amt, amt)) for x, y in pts]

def blob(ctx, pts):
    """Closed smooth shape through pts (Catmull-Rom to Bezier)."""
    n = len(pts)
    ctx.move_to(*pts[0])
    for i in range(n):
        p0, p1, p2, p3 = pts[i - 1], pts[i], pts[(i + 1) % n], pts[(i + 2) % n]
        c1 = (p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6)
        c2 = (p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6)
        ctx.curve_to(*c1, *c2, *p2)
    ctx.close_path()

def fill_stroke(ctx, fill, line=NAVY, w=5):
    ctx.set_source_rgb(*rgb(fill)); ctx.fill_preserve()
    ctx.set_source_rgb(*rgb(line)); ctx.set_line_width(w); ctx.stroke()

def petal(ctx, cx, cy, ang, length, width, fill, rnd, line=NAVY, w=4):
    pts = []
    for t in range(16):
        a = t / 16 * 2 * math.pi
        r = 0.5 * (1 - math.cos(a))           # teardrop
        x, y = length * r, width * math.sin(a) * (0.35 + 0.65 * r)
        pts.append((x, y))
    ca, sa = math.cos(ang), math.sin(ang)
    pts = [(cx + x * ca - y * sa, cy + x * sa + y * ca) for x, y in pts]
    blob(ctx, jitter(pts, 1.5, rnd)); fill_stroke(ctx, fill, line, w)

def tulip(ctx, x, y, h, ang, rnd, body=RED, tip=COBALT):
    ctx.save(); ctx.translate(x, y); ctx.rotate(ang)
    # stem
    ctx.move_to(0, 0); ctx.curve_to(4, -h * .3, -4, -h * .55, 0, -h * .62)
    ctx.set_source_rgb(*rgb(GREEN)); ctx.set_line_width(9); ctx.stroke()
    for side in (-1, 1):   # leaves
        petal(ctx, 0, -h * .18, -math.pi / 2 + side * .75, h * .42, h * .07, GREEN, rnd)
    top = -h * .62
    for k, c in ((-1, body), (1, body), (0, tip)):   # three petals
        petal(ctx, 0, top + 6, -math.pi / 2 + k * .32, h * .38, h * .085, c, rnd)
    ctx.restore()

def carnation(ctx, x, y, r, rnd):
    for k in range(7):
        a = math.pi + k * math.pi / 6
        petal(ctx, x, y, a, r, r * .28, RED if k % 2 else WHITE, rnd)
    ctx.arc(x, y, r * .28, 0, 2 * math.pi); fill_stroke(ctx, COBALT)

def rosette(ctx, x, y, r, n, cols, rnd):
    for k in range(n):
        petal(ctx, x, y, k * 2 * math.pi / n, r, r * .34, cols[k % len(cols)], rnd)
    ctx.arc(x, y, r * .26, 0, 2 * math.pi); fill_stroke(ctx, RED)
    ctx.arc(x, y, r * .11, 0, 2 * math.pi); fill_stroke(ctx, WHITE, NAVY, 3)

def ground(ctx, c):
    ctx.rectangle(0, 0, S, S); ctx.set_source_rgb(*rgb(c)); ctx.fill()

def saz(ctx, x, y, length, ang, curl, rnd, fill=TURQ):
    """Long serrated saz leaf on a curving centreline (curl = total turn in radians)."""
    n = 40; cl = []; px, py, a = x, y, ang
    for i in range(n + 1):
        cl.append((px, py, a)); px += math.cos(a) * length / n; py += math.sin(a) * length / n; a += curl / n
    left, right = [], []
    for i, (px, py, a) in enumerate(cl):
        t = i / n; wdt = length * .1 * math.sin(math.pi * t ** .8) ** .9
        serr = 1 + (.22 if (i % 3 == 0 and .12 < t < .92) else 0)
        nx, ny = -math.sin(a), math.cos(a)
        left.append((px + nx * wdt * serr, py + ny * wdt * serr)); right.append((px - nx * wdt * .8, py - ny * wdt * .8))
    pts = left + right[::-1]
    ctx.move_to(*pts[0])
    for q in jitter(pts, .8, rnd)[1:]: ctx.line_to(*q)
    ctx.close_path(); fill_stroke(ctx, fill)
    ctx.move_to(cl[1][0], cl[1][1])
    for px, py, a in cl[2:-3]: ctx.line_to(px, py)
    ctx.set_source_rgb(*rgb(NAVY)); ctx.set_line_width(3); ctx.stroke()
    # a second colour along the inner half, as on the tiles
    inner = [(px + (-math.sin(a)) * length * .035 * math.sin(math.pi * i / n), py + math.cos(a) * length * .035 * math.sin(math.pi * i / n)) for i, (px, py, a) in enumerate(cl)]
    ctx.move_to(*inner[0])
    for q in inner[1:]: ctx.line_to(*q)
    for px, py, a in cl[::-1]: ctx.line_to(px, py)
    ctx.close_path(); ctx.set_source_rgb(*rgb(GREEN if fill != GREEN else TURQ)); ctx.fill()

def lotus(ctx, x, y, r, ang, rnd):
    """Big Iznik lotus palmette: fan of petals over a cup."""
    ctx.save(); ctx.translate(x, y); ctx.rotate(ang)
    for k in range(-3, 4):
        petal(ctx, 0, 0, -math.pi / 2 + k * .3, r, r * .2, (RED, WHITE, COBALT, TURQ)[abs(k) % 4], rnd)
    ctx.move_to(-r * .45, 0); ctx.curve_to(-r * .4, r * .45, r * .4, r * .45, r * .45, 0); ctx.close_path(); fill_stroke(ctx, COBALT)
    ctx.arc(0, -r * .05, r * .16, 0, 2 * math.pi); fill_stroke(ctx, YELLOW)
    ctx.restore()

def star8(ctx, cx, cy, r, fill, rnd, inner=.62):
    pts = []
    for k in range(16):
        a = k * math.pi / 8 + math.pi / 16
        rr = r if k % 2 == 0 else r * inner
        pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    ctx.move_to(*pts[0])
    for p in jitter(pts, 1.2, rnd)[1:]: ctx.line_to(*p)
    ctx.close_path(); fill_stroke(ctx, fill)

# ---- the six designs ----

def d1_star_tiles(ctx, rnd):
    """Eight-point stars and crosses, the classic star-and-cross tiling."""
    ground(ctx, TURQ)
    step = S / 3
    for i in range(-1, 4):
        for j in range(-1, 4):
            cx, cy = i * step + step / 2, j * step + step / 2
            star8(ctx, cx, cy, step * .58, COBALT if (i + j) % 2 else WHITE, rnd)
            rosette(ctx, cx, cy, step * .24, 8, [WHITE, TURQ] if (i + j) % 2 else [COBALT, RED], rnd)

def d2_tulip_panel(ctx, rnd):
    """Iznik vase panel: tulips, carnations and hyacinth sprays in a narrow-necked vase, white ground, cobalt border."""
    ground(ctx, WHITE)
    ctx.rectangle(0, 0, S, S); ctx.set_source_rgb(*rgb(COBALT)); ctx.set_line_width(56); ctx.stroke()
    for k in range(16):
        rosette(ctx, 28 + k * (S - 56) / 15, 28, 14, 6, [WHITE, TURQ], rnd); rosette(ctx, 28 + k * (S - 56) / 15, S - 28, 14, 6, [WHITE, TURQ], rnd)
    # vase: round body, narrow neck, flared lip
    cx = S / 2
    ctx.move_to(cx - 40, S * .62); ctx.line_to(cx - 70, S * .58); ctx.line_to(cx + 70, S * .58); ctx.line_to(cx + 40, S * .62)
    ctx.curve_to(cx + 170, S * .66, cx + 170, S * .9, cx + 60, S * .93); ctx.line_to(cx - 60, S * .93)
    ctx.curve_to(cx - 170, S * .9, cx - 170, S * .66, cx - 40, S * .62); ctx.close_path(); fill_stroke(ctx, COBALT, NAVY, 5)
    rosette(ctx, cx, S * .78, 52, 8, [WHITE, TURQ], rnd)
    for a, h, c in ((0, .5, RED), (-.35, .42, COBALT), (.35, .42, COBALT), (-.7, .3, RED), (.7, .3, RED)):
        tulip(ctx, cx, S * .58, S * h, a, rnd, c, TURQ if c == RED else RED)
    saz(ctx, cx - 10, S * .56, S * .3, -2.4, -.9, rnd, GREEN); saz(ctx, cx + 10, S * .56, S * .3, -.75, .9, rnd, GREEN)
    for x, y in ((.22, .22), (.78, .22)):
        carnation(ctx, S * x, S * y, S * .075, rnd)
    for x, y in ((.2, .45), (.8, .45)):
        for k in range(5): rosette(ctx, S * x, S * y - k * 18, 11, 6, [COBALT, TURQ], rnd)

def d3_saz_cobalt(ctx, rnd):
    """Sweeping saz leaves around a lotus palmette, on deep cobalt."""
    ground(ctx, DEEP)
    saz(ctx, -S * .05, S * .95, S * 1.15, -.95, 1.3, rnd, TURQ)
    saz(ctx, S * 1.05, S * .05, S * 1.1, 2.2, 1.3, rnd, WHITE)
    saz(ctx, S * .02, S * .1, S * .7, .15, .9, rnd, GREEN)
    saz(ctx, S * .98, S * .9, S * .7, 3.3, .9, rnd, TURQ)
    lotus(ctx, S * .5, S * .52, S * .2, -.4, rnd)
    for x, y in ((.8, .66), (.2, .4), (.66, .2), (.35, .82)):
        carnation(ctx, S * x, S * y, S * .065, rnd)

def d4_dish(ctx, rnd):
    """A dish seen from above: wave-and-rock rim, a lotus at the centre, tulip and carnation sprays."""
    ground(ctx, '#c9c3b6')
    cx = cy = S / 2
    ctx.arc(cx, cy, S * .49, 0, 2 * math.pi); fill_stroke(ctx, WHITE, NAVY, 5)
    ctx.arc(cx, cy, S * .49, 0, 2 * math.pi); ctx.arc_negative(cx, cy, S * .4, 2 * math.pi, 0); ctx.set_source_rgb(*rgb(COBALT)); ctx.fill()
    for k in range(28):   # white waves curling on the cobalt rim
        a = k * 2 * math.pi / 28; r0 = S * .445
        ctx.arc(cx + r0 * math.cos(a), cy + r0 * math.sin(a), S * .025, a, a + math.pi); ctx.set_source_rgb(*rgb(WHITE)); ctx.set_line_width(7); ctx.stroke()
    ctx.arc(cx, cy, S * .4, 0, 2 * math.pi); ctx.set_source_rgb(*rgb(NAVY)); ctx.set_line_width(5); ctx.stroke()
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        tulip(ctx, cx + S * .08 * math.cos(a), cy + S * .08 * math.sin(a), S * .3, a + math.pi / 2, rnd, RED if k % 2 else COBALT, TURQ)
        carnation(ctx, cx + S * .3 * math.cos(a + math.pi / 4), cy + S * .3 * math.sin(a + math.pi / 4), S * .06, rnd)
    lotus(ctx, cx, cy + S * .03, S * .12, 0, rnd)

def d5_hex(ctx, rnd):
    """Hexagon tiles with six-petal flowers, green and turquoise."""
    ground(ctx, NAVY)
    r = S / 5.2
    for row in range(-1, 6):
        for col in range(-1, 5):
            cx = col * r * 1.5 * 1.15 + (r * .87 if row % 2 else 0)
            cx = col * r * math.sqrt(3) + (r * math.sqrt(3) / 2 if row % 2 else 0)
            cy = row * r * 1.5
            pts = [(cx + r * .96 * math.cos(math.pi / 6 + k * math.pi / 3), cy + r * .96 * math.sin(math.pi / 6 + k * math.pi / 3)) for k in range(6)]
            ctx.move_to(*pts[0])
            for p in jitter(pts, 1.5, rnd)[1:]: ctx.line_to(*p)
            ctx.close_path(); fill_stroke(ctx, (TURQ, GREEN, WHITE)[(row + col) % 3], NAVY, 6)
            rosette(ctx, cx, cy, r * .55, 6, [(WHITE, COBALT, RED)[(row + col) % 3], COBALT], rnd)

def cloud_band(ctx, x, y, w, rnd):
    """Chinese-style cloud band (chi): a ribbon of linked curls."""
    ctx.set_line_width(14); ctx.set_source_rgb(*rgb(WHITE))
    for k in range(4):
        ctx.arc(x + k * w / 4, y + (k % 2) * 10, w / 9, math.pi * (k % 2), math.pi * (k % 2) + math.pi * 1.3)
        ctx.stroke()

def medallion(ctx, x, y, r, rnd):
    """Lobed cartouche (cloud-collar medallion): yellow, outlined, with a rosette."""
    pts = []
    for t in range(48):
        a = t / 48 * 2 * math.pi
        rr = r * (1 + .16 * math.cos(8 * a)) * (1 + .12 * math.cos(2 * a))
        pts.append((x + rr * math.cos(a), y + rr * math.sin(a) * .8))
    blob(ctx, jitter(pts, 1, rnd)); fill_stroke(ctx, YELLOW, NAVY, 6)
    rosette(ctx, x, y, r * .55, 8, [RED, WHITE], rnd)

def d6_rumi(ctx, rnd):
    """Lobed golden medallions and white cloud bands on cobalt, with turquoise saz curls."""
    ground(ctx, COBALT)
    medallion(ctx, S * .5, S * .5, S * .2, rnd)
    for x, y in ((0, 0), (1, 0), (0, 1), (1, 1)):
        medallion(ctx, S * x, S * y, S * .2, rnd)
    saz(ctx, S * .08, S * .55, S * .38, -1.2, 1.6, rnd, TURQ); saz(ctx, S * .92, S * .45, S * .38, 1.95, 1.6, rnd, TURQ)
    for x, y in ((.15, .32), (.6, .15), (.42, .85), (.75, .72)):
        cloud_band(ctx, S * x, S * y, S * .22, rnd)

DESIGNS = [('Star and Cross Tiles', d1_star_tiles), ('Tulips from a Vase', d2_tulip_panel),
           ('Saz Leaves on Cobalt', d3_saz_cobalt), ('Dish with Tulip Wheel', d4_dish),
           ('Hexagon Flower Tiles', d5_hex), ('Golden Palmettes', d6_rumi)]

if __name__ == '__main__':
    out = sys.argv[1]; os.makedirs(out, exist_ok=True)
    for k, (title, fn) in enumerate(DESIGNS):
        surf = cairo.ImageSurface(cairo.FORMAT_RGB24, S, S); ctx = cairo.Context(surf)
        ctx.set_line_join(cairo.LINE_JOIN_ROUND); ctx.set_line_cap(cairo.LINE_CAP_ROUND)
        fn(ctx, random.Random(k + 7))
        surf.write_to_png(os.path.join(out, f'tile-{k + 1}.png')); print(title)
