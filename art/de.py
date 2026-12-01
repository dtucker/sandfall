"""CIEDE2000 colour difference for hex colours (same maths as lab/quality/looks.js)."""
import math


def lab(rgb):
    def f(v):
        v /= 255; return ((v + 0.055) / 1.055) ** 2.4 if v > 0.04045 else v / 12.92
    R, G, B = (f(float(v)) for v in rgb)
    x = (R * 0.4124 + G * 0.3576 + B * 0.1805) / 0.95047; y = R * 0.2126 + G * 0.7152 + B * 0.0722
    z = (R * 0.0193 + G * 0.1192 + B * 0.9505) / 1.08883
    k = lambda v: v ** (1 / 3) if v > 0.008856 else 7.787 * v + 16 / 116
    x, y, z = k(x), k(y), k(z)
    return 116 * y - 16, 500 * (x - y), 200 * (y - z)


def de2000(c1, c2):
    (L1, a1, b1), (L2, a2, b2) = lab(c1), lab(c2)
    rad = math.pi / 180; C1 = math.hypot(a1, b1); C2 = math.hypot(a2, b2); Cm = (C1 + C2) / 2
    G = 0.5 * (1 - math.sqrt(Cm ** 7 / (Cm ** 7 + 25 ** 7)))
    a1p, a2p = a1 * (1 + G), a2 * (1 + G); C1p, C2p = math.hypot(a1p, b1), math.hypot(a2p, b2)
    h1 = math.atan2(b1, a1p) / rad % 360 if C1p else 0; h2 = math.atan2(b2, a2p) / rad % 360 if C2p else 0
    dL, dC = L2 - L1, C2p - C1p
    dh = 0 if not C1p * C2p else (h2 - h1 if abs(h2 - h1) <= 180 else h2 - h1 - 360 if h2 > h1 else h2 - h1 + 360)
    dH = 2 * math.sqrt(C1p * C2p) * math.sin(dh / 2 * rad)
    Lm, Cmp = (L1 + L2) / 2, (C1p + C2p) / 2
    hm = h1 + h2 if not C1p * C2p else ((h1 + h2) / 2 if abs(h1 - h2) <= 180 else (h1 + h2 + 360) / 2 if h1 + h2 < 360 else (h1 + h2 - 360) / 2)
    T = 1 - 0.17 * math.cos((hm - 30) * rad) + 0.24 * math.cos(2 * hm * rad) + 0.32 * math.cos((3 * hm + 6) * rad) - 0.2 * math.cos((4 * hm - 63) * rad)
    SL = 1 + 0.015 * (Lm - 50) ** 2 / math.sqrt(20 + (Lm - 50) ** 2); SC = 1 + 0.045 * Cmp; SH = 1 + 0.015 * Cmp * T
    RT = -2 * math.sqrt(Cmp ** 7 / (Cmp ** 7 + 25 ** 7)) * math.sin(60 * math.exp(-(((hm - 275) / 25) ** 2)) * rad)
    return math.sqrt((dL / SL) ** 2 + (dC / SC) ** 2 + (dH / SH) ** 2 + RT * (dC / SC) * (dH / SH))


def hexrgb(h): h = h.lstrip('#'); return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
