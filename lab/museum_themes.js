// ===== MUSEUM WORLDS (M7, Dec 2026) =====
// 36 worlds of public-domain museum art. 14 wear a look Dan already approved (their posters are kept, Dan
// 2026-12-15); 22 new movements get a new look below: drawn posters (option A), colours from the world's art,
// a bundled font. MUSEUM (bottom) sets each world's order, fun name, look, movement and years.
{
  const rgb = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16));
  const P = (pts, fill, extra = '') => `<path d="M${pts.map(([x, y]) => `${f1(x)} ${f1(y)}`).join('L')}z" fill="${fill}"${extra}/>`;
  const circ = (x, y, R, fill, extra = '') => `<circle cx="${f1(x)}" cy="${f1(y)}" r="${f1(Math.max(0.5, R))}" fill="${fill}"${extra}/>`;
  const rect = (x, y, w, h, fill, extra = '') => `<rect x="${f1(x)}" y="${f1(y)}" width="${f1(w)}" height="${f1(h)}" fill="${fill}"${extra}/>`;
  const diamond = (x, y, w, h, fill) => P([[x, y - h / 2], [x + w / 2, y], [x, y + h / 2], [x - w / 2, y]], fill);
  const star8 = (cx, cy, R, cols, gap) => { let o = ''; const n = cols.length;
    for (let ring = n; ring > 0; ring--) { const r = R * ring / n;
      for (let k = 0; k < 8; k++) { const a = k * Math.PI / 4;
        o += P([[cx, cy], [cx + Math.cos(a - .39) * r * .62, cy + Math.sin(a - .39) * r * .62], [cx + Math.cos(a) * r, cy + Math.sin(a) * r],
          [cx + Math.cos(a + .39) * r * .62, cy + Math.sin(a + .39) * r * .62]], cols[ring - 1], gap ? ` stroke="${gap}" stroke-width="${f1(R / 90 + 0.5)}"` : ''); } }
    return o; };
  const flower = (x, y, R, petal, mid, n = 6, rot = 0) => { let o = '';
    for (let k = 0; k < n; k++) { const a = rot + k * 2 * Math.PI / n; o += `<ellipse cx="${f1(x + Math.cos(a) * R * .55)}" cy="${f1(y + Math.sin(a) * R * .55)}" rx="${f1(R * .45)}" ry="${f1(R * .28)}" transform="rotate(${f1(a * 180 / Math.PI)} ${f1(x + Math.cos(a) * R * .55)} ${f1(y + Math.sin(a) * R * .55)})" fill="${petal}"/>`; }
    return o + circ(x, y, R * .3, mid); };
  const leaf = (x, y, len, ang, fill) => { const a = ang * Math.PI / 180, ex = x + Math.cos(a) * len, ey = y + Math.sin(a) * len, nx = -Math.sin(a) * len * .28, ny = Math.cos(a) * len * .28, mx = (x + ex) / 2, my = (y + ey) / 2;
    return `<path d="M${f1(x)} ${f1(y)}Q${f1(mx + nx)} ${f1(my + ny)} ${f1(ex)} ${f1(ey)}Q${f1(mx - nx)} ${f1(my - ny)} ${f1(x)} ${f1(y)}z" fill="${fill}"/>`; };
  const arch = (x, y, w, h, fill, extra = '') => `<path d="M${f1(x - w / 2)} ${f1(y + h)}V${f1(y + w * .45)}Q${f1(x - w / 2)} ${f1(y + w * .08)} ${f1(x)} ${f1(y)}Q${f1(x + w / 2)} ${f1(y + w * .08)} ${f1(x + w / 2)} ${f1(y + w * .45)}V${f1(y + h)}z" fill="${fill}"${extra}/>`;
  const cypress = (x, y, h, fill) => `<path d="M${f1(x)} ${f1(y - h)}Q${f1(x + h * .2)} ${f1(y - h * .45)} ${f1(x + h * .06)} ${f1(y)}H${f1(x - h * .06)}Q${f1(x - h * .2)} ${f1(y - h * .45)} ${f1(x)} ${f1(y - h)}z" fill="${fill}"/>`;
  const band = (W, y, h, fill) => rect(0, y, W, h, fill);
  const saw = (W, y, h, fill, down) => { let o = ''; for (let x = 0; x < W + h * 1.4; x += h * 1.4) o += P(down ? [[x, y], [x + h * .7, y + h], [x + h * 1.4, y]] : [[x, y + h], [x + h * .7, y], [x + h * 1.4, y + h]], fill); return o; };
  const meander = (W, y, h, fg) => { const u = h / 5; let d = '';
    for (let x = -u; x < W + 4 * u; x += 4 * u) d += `M${f1(x)} ${f1(y + 4.2 * u)}V${f1(y + 0.8 * u)}H${f1(x + 3 * u)}V${f1(y + 3.2 * u)}H${f1(x + 1.4 * u)}V${f1(y + 2 * u)}M${f1(x + 3 * u)} ${f1(y + 4.2 * u)}H${f1(x + 4 * u)}`;
    return `<path d="${d}" fill="none" stroke="${fg}" stroke-width="${f1(u * .7)}" stroke-linecap="square"/><path d="M0 ${f1(y + 0.3 * u)}H${W}M0 ${f1(y + 4.7 * u)}H${W}" stroke="${fg}" stroke-width="${f1(u * .5)}"/>`; };
  const stepFret = (x, y, s, fill) => P([[x, y], [x + 3 * s, y], [x + 3 * s, y + s], [x + 2 * s, y + s], [x + 2 * s, y + 2 * s], [x + s, y + 2 * s], [x + s, y + 3 * s], [x, y + 3 * s]], fill);
  const llama = (x, y, s, fill) => rect(x, y, s * 3, s * 1.4, fill) + rect(x + s * 2.4, y - s * 2, s * .7, s * 2.2, fill) + rect(x + s * 2.4, y - s * 2.3, s * 1.1, s * .55, fill)
    + rect(x + s * 2.45, y - s * 2.75, s * .22, s * .5, fill) + rect(x + s * .1, y + s * 1.3, s * .35, s * 1.1, fill) + rect(x + s * 2.4, y + s * 1.3, s * .35, s * 1.1, fill);
  const xstitch = (x, y, s, fill) => `<path d="M${f1(x)} ${f1(y)}l${f1(s)} ${f1(s)}M${f1(x + s)} ${f1(y)}l${f1(-s)} ${f1(s)}" stroke="${fill}" stroke-width="${f1(s * .32)}" stroke-linecap="round"/>`;
  const pix = (rows, x0, y0, s, pal) => { let o = ''; rows.forEach((row, j) => [...row].forEach((ch, i) => { if (pal[ch]) o += xstitch(x0 + i * s, y0 + j * s, s * .86, pal[ch]); })); return o; };
  const scroll = (x, y, R, stroke, w) => `<path d="M${f1(x - R)} ${f1(y)}a${f1(R * .5)} ${f1(R * .5)} 0 1 1 ${f1(R * .5)} ${f1(R * .5)}a${f1(R * .25)} ${f1(R * .25)} 0 1 1 ${f1(-R * .2)} ${f1(-R * .3)}M${f1(x)} ${f1(y)}a${f1(R * .5)} ${f1(R * .5)} 0 1 0 ${f1(R * .5)} ${f1(R * .5)}a${f1(R * .25)} ${f1(R * .25)} 0 1 0 ${f1(-R * .2)} ${f1(-R * .3)}" fill="none" stroke="${stroke}" stroke-width="${f1(w)}" stroke-linecap="round"/>`;

  // one look: palette + fonts + poster; tokens follow the house pattern of the approved looks
  const museumTheme = (id, o) => {
    const C = o.C, motifs = o.motifs(C);
    addTheme(id, Object.assign({
      world: -1, movement: o.movement, years: o.years, bg: o.bg, surface: o.surface || o.bg, fg: o.fg, muted: o.muted,
      accent: o.accent, a2: o.a2, a3: o.a3, onAccent: o.onAccent || '#ffffff',
      display: o.display, body: o.body, fonts: o.fonts, hWeight: o.hWeight || 700, hTrack: o.hTrack || '0', lTrack: '.18em',
      radius: o.radius || '12px', btnRadius: o.btnRadius || '999px', discR: '50%', sideR: o.radius || '12px', ring: o.fg, ringW: '3px',
      numBg: o.numBg || o.fg, numFg: o.numFg || o.bg, numR: o.numR || '999px', star: o.accent, road: o.road || o.fg, roadW: o.roadW || 3,
      done: o.accent, status: o.status || o.fg,
      cv: { frame: o.fg, well: o.well || '#7f7b74', wellLine: o.wellLine || '#76726b', wall: rgb(o.fg), empty: rgb(o.surface || o.bg), text: o.fg },
      css: `& .maptitle .mv{color:${o.accent}}& .logo{font-size:${o.logo || 'clamp(64px,21vw,160px)'}}` + (o.italic ? `& .maptitle h2,& .hud h1,& .logo,& .card h2,& .sheetcard h3{font-style:italic}` : '') + (o.css || ''),
      scene: (w, W, H, av) => motifScene(w, W, H, av, { bg: o.bg, motifs, step: 140 }),
      poster: (W, H) => motifPoster(W, H, { bg: o.posterBg || o.bg, hero: (W, H, u, r) => o.poster(W, H, u, r, C) }),
      emblem: () => motifEmblem({ bg: o.bg, motifs: motifs.slice(0, 2) }),
    }, o.extra || {}));
  };

  // ---- Post-Impressionism: van Gogh's swirling skies, Gauguin's flat colour. Night blue, chrome yellow, cypress green.
  museumTheme('postimp', { movement: 'Post-Impressionism', years: '1886–1905',
    C: { night: '#1d2f6b', blue: '#3c62b0', sun: '#f2c230', wheat: '#e3a92b', green: '#1f4d36', cream: '#f3ead3' },
    bg: '#f3ead3', fg: '#1d2f6b', muted: '#5a6283', accent: '#e3a92b', a2: '#3c62b0', a3: '#1f4d36', onAccent: '#1d2f6b',
    display: "'Playfair Display','Georgia',serif", body: "'Source Sans 3',system-ui,sans-serif", fonts: 'family=Playfair+Display:ital,wght@0,800;1,700&family=Source+Sans+3:wght@400;600', hWeight: 800,
    motifs: C => [(x, y, R) => scroll(x, y, R * .8, C.blue, R * .12) + circ(x + R * .5, y - R * .4, R * .18, C.sun), (x, y, R) => cypress(x, y + R, R * 1.8, C.green), (x, y, R, r) => { let o = ''; for (let k = 0; k < 7; k++) o += `<path d="M${f1(x - R + k * R * .3)} ${f1(y + R * .5)}q${f1(R * .1)} ${f1(-R * .5)} 0 ${f1(-R)}" stroke="${C.wheat}" stroke-width="${f1(R * .1)}" fill="none" stroke-linecap="round"/>`; return o; }],
    poster: (W, H, u, r, C) => { let o = band(W, 0, H, C.night);
      for (let k = 0; k < 9; k++) { const x = r() * W, y = r() * H * .5; o += scroll(x, y, (10 + r() * 10) * u, k % 3 ? C.blue : '#7fa0d8', 2.2 * u); }
      for (let k = 0; k < 8; k++) o += circ(r() * W, r() * H * .45, (2.5 + r() * 3) * u, C.sun) + circ(0, 0, 0, 'none');
      o += circ(W * .78, H * .16, 11 * u, C.sun) + circ(W * .81, H * .14, 9 * u, C.night);
      o += `<path d="M0 ${f1(H * .62)}Q${f1(W * .3)} ${f1(H * .55)} ${f1(W * .6)} ${f1(H * .62)}T${W} ${f1(H * .6)}V${H}H0z" fill="${C.wheat}"/>`;
      for (let k = 0; k < 60; k++) { const x = r() * W, y = H * .64 + r() * H * .36; o += `<path d="M${f1(x)} ${f1(y)}q${f1(2 * u)} ${f1(-4 * u)} ${f1(1 * u)} ${f1(-8 * u)}" stroke="${k % 2 ? C.sun : '#b9811f'}" stroke-width="${f1(1.3 * u)}" fill="none" stroke-linecap="round"/>`; }
      return o + cypress(W * .2, H * .95, H * .75, C.green) + cypress(W * .26, H * .95, H * .5, '#173b29'); } });

  // ---- The Nabis: Vuillard and Bonnard's patterned rooms. Plum, ochre, sage, soft and flat.
  museumTheme('nabis', { movement: 'The Nabis', years: '1888–1900',
    C: { plum: '#5b3a52', ochre: '#c98f3a', sage: '#8fa27a', rose: '#d99a8a', cream: '#efe4cf', brown: '#4a3529' },
    bg: '#efe4cf', fg: '#4a3529', muted: '#7d6b5e', accent: '#5b3a52', a2: '#c98f3a', a3: '#8fa27a',
    display: "'Cormorant Garamond','Garamond',serif", body: "'Mulish',system-ui,sans-serif", fonts: 'family=Cormorant+Garamond:wght@600;700&family=Mulish:wght@400;600;800', hWeight: 700,
    motifs: C => [(x, y, R) => flower(x, y, R * .6, C.rose, C.ochre, 5), (x, y, R) => rect(x - R * .4, y - R * .3, R * .8, R * 1.1, C.plum) + circ(x, y - R * .5, R * .35, C.ochre)],
    poster: (W, H, u, r, C) => { let o = band(W, 0, H, '#d9c6a3');
      for (let y = 4 * u; y < H * .7; y += 9 * u) for (let x = (y / u % 18 ? 0 : 4.5 * u); x < W; x += 9 * u) o += flower(x, y, 2.6 * u, C.rose, C.sage, 5);
      o += rect(W * .58, H * .1, W * .3, H * .42, '#b9c8c9') + rect(W * .58, H * .1, W * .3, H * .42, 'none', ` stroke="${C.brown}" stroke-width="${f1(1.6 * u)}"`) + rect(W * .725, H * .1, 1.2 * u, H * .42, C.brown);
      o += band(W, H * .68, H * .32, C.plum) + rect(W * .1, H * .6, W * .55, 5 * u, C.brown) + rect(W * .16, H * .6, 2.4 * u, H * .4, C.brown) + rect(W * .58, H * .6, 2.4 * u, H * .4, C.brown);
      o += P([[W * .3, H * .6], [W * .34, H * .38], [W * .42, H * .38], [W * .46, H * .6]], C.ochre) + rect(W * .37, H * .3, 1.2 * u, H * .08, C.brown);
      o += circ(W * .22, H * .55, 5 * u, C.rose) + circ(W * .5, H * .56, 3.5 * u, C.sage); return o; } });

  // ---- Hudson River School: golden light over American wilderness. Amber sky, blue ridges, umber.
  museumTheme('hudson', { movement: 'Hudson River School', years: '1825–1875',
    C: { sky: '#f0c987', glow: '#f6e2b3', ridge1: '#7c8fa3', ridge2: '#4f6275', ridge3: '#2f3a33', umber: '#5a4330', lake: '#a9b8b9' },
    bg: '#f3ead8', fg: '#33302a', muted: '#6f675b', accent: '#a65a2a', a2: '#4f6275', a3: '#c99a3a',
    display: "'DM Serif Display','Georgia',serif", body: "'Source Sans 3',system-ui,sans-serif", fonts: 'family=DM+Serif+Display&family=Source+Sans+3:wght@400;600', hWeight: 400,
    motifs: C => [(x, y, R) => P([[x - R, y + R * .5], [x - R * .2, y - R * .6], [x + R * .3, y], [x + R * .6, y - R * .3], [x + R, y + R * .5]], C.ridge2), (x, y, R) => rect(x - R * .05, y - R * .2, R * .1, R * .8, C.umber) + circ(x, y - R * .4, R * .45, C.ridge3)],
    poster: (W, H, u, r, C) => { let o = `<defs><linearGradient id="hrs" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${C.sky}"/><stop offset=".55" stop-color="${C.glow}"/></linearGradient></defs>` + band(W, 0, H, 'url(#hrs)');
      o += circ(W * .62, H * .42, 9 * u, '#fff6dd');
      const ridge = (y, amp, fill, seed) => { let d = `M0 ${H}V${f1(y)}`; for (let x = 0; x <= W + 20; x += W / 10) d += `L${f1(x)} ${f1(y - Math.abs(Math.sin(x / W * 7 + seed)) * amp)}`; return `<path d="${d}V${H}z" fill="${fill}"/>`; };
      o += ridge(H * .5, 14 * u, C.ridge1, 1) + ridge(H * .6, 10 * u, C.ridge2, 3) + band(W, H * .66, H * .12, C.lake) + rect(W * .55, H * .66, W * .14, H * .12, '#e9ddb9', ' opacity=".55"');
      o += `<path d="M0 ${H}V${f1(H * .74)}Q${f1(W * .3)} ${f1(H * .7)} ${f1(W * .5)} ${f1(H * .8)}T${W} ${f1(H * .78)}V${H}z" fill="${C.ridge3}"/>`;
      o += `<path d="M${f1(W * .12)} ${f1(H * .95)}C${f1(W * .1)} ${f1(H * .6)} ${f1(W * .2)} ${f1(H * .4)} ${f1(W * .16)} ${f1(H * .22)}" stroke="${C.umber}" stroke-width="${f1(2.6 * u)}" fill="none"/>`;
      for (let k = 0; k < 8; k++) o += circ(W * (.08 + r() * .2), H * (.2 + r() * .25), (5 + r() * 5) * u, k % 2 ? '#4d5a3a' : '#6b6a3e');
      return o; } });

  // ---- American quilts: pieced stars and sawtooth borders. Turkey red, green, gold on muslin.
  museumTheme('quilt', { movement: 'American quilts', years: '1800–1930',
    C: { red: '#b8312f', green: '#2e6b3a', gold: '#e0b43a', pink: '#e7a7a0', cream: '#f4ecdc', ink: '#2a2522' },
    bg: '#f4ecdc', fg: '#2a2522', muted: '#6f655c', accent: '#b8312f', a2: '#2e6b3a', a3: '#e0b43a',
    display: "'Old Standard TT','Georgia',serif", body: "'Work Sans',system-ui,sans-serif", fonts: 'family=Old+Standard+TT:wght@400;700&family=Work+Sans:wght@400;600', hWeight: 700, radius: '6px',
    motifs: C => [(x, y, R) => star8(x, y, R * .8, [C.gold, C.red, C.green], C.cream), (x, y, R) => diamond(x, y, R, R * 1.2, C.red) + diamond(x, y, R * .5, R * .6, C.gold)],
    poster: (W, H, u, r, C) => saw(W, 0, 5 * u, C.red, true) + saw(W, H - 5 * u, 5 * u, C.red) + star8(W / 2, H / 2, Math.min(W, H) * .38, [C.red, C.gold, C.green, C.pink, C.red, C.gold], C.cream)
      + [[.1, .18], [.9, .18], [.1, .82], [.9, .82]].map(([a, b]) => star8(W * a, H * b, 7 * u, [C.gold, C.green], C.cream)).join('') });

  // ---- Quilts and Navajo weaving: chief blankets, eye-dazzlers. Black, cream, red, indigo.
  museumTheme('blanket', { movement: 'Quilts and Navajo weaving', years: '1850–1920',
    C: { red: '#b52a22', black: '#1f1b19', cream: '#efe5d1', indigo: '#2c3a63', gold: '#d9a23a' },
    bg: '#efe5d1', fg: '#1f1b19', muted: '#6c6258', accent: '#b52a22', a2: '#2c3a63', a3: '#d9a23a',
    display: "'Oswald','Arial Narrow',sans-serif", body: "'Barlow',system-ui,sans-serif", fonts: 'family=Oswald:wght@500;700&family=Barlow:wght@400;600;700', hWeight: 700, radius: '0px', btnRadius: '4px', extra: { hCase: 'uppercase', hTrack: '.04em' },
    motifs: C => [(x, y, R) => diamond(x, y, R * 1.6, R * 1.2, C.red) + diamond(x, y, R * .9, R * .6, C.black) + diamond(x, y, R * .4, R * .3, C.cream), (x, y, R) => rect(x - R, y - R * .4, R * 2, R * .25, C.black) + rect(x - R, y, R * 2, R * .25, C.indigo)],
    poster: (W, H, u, r, C) => { let o = '';
      const rows = [[C.black, 9], [C.cream, 5], [C.indigo, 4], [C.cream, 5], [C.black, 9], [C.cream, 5], [C.indigo, 4], [C.cream, 5], [C.black, 9]];
      const tot = rows.reduce((s, [, h]) => s + h, 0); let y = 0; rows.forEach(([c, h]) => { o += band(W, y, H * h / tot + 1, c); y += H * h / tot; });
      o += diamond(W / 2, H / 2, W * .5, H * .62, C.red) + diamond(W / 2, H / 2, W * .3, H * .38, C.black) + diamond(W / 2, H / 2, W * .14, H * .18, C.gold);
      [[0, 0], [W, 0], [0, H], [W, H], [0, H / 2], [W, H / 2]].forEach(([x, yy]) => { o += diamond(x, yy, W * .3, H * .36, C.red) + diamond(x, yy, W * .14, H * .18, C.black); });
      return o; } });

  // ---- Needlework samplers: cross-stitch on linen. Faded red, green, blue, black on oatmeal linen.
  museumTheme('sampler', { movement: 'Needlework samplers', years: '1700–1850',
    C: { linen: '#e8dcc0', red: '#a33a32', green: '#4e6b3d', blue: '#3f5a7a', black: '#2b2622', gold: '#c49a45' },
    bg: '#efe6d0', surface: '#f5eedd', fg: '#2b2622', muted: '#6f6558', accent: '#a33a32', a2: '#4e6b3d', a3: '#3f5a7a',
    display: "'Cinzel Decorative','Trajan Pro',serif", body: "'EB Garamond','Garamond',serif", fonts: 'family=Cinzel+Decorative:wght@700&family=EB+Garamond:wght@400;600;700', hWeight: 700, logo: 'clamp(50px,15vw,120px)', radius: '4px',
    motifs: C => [(x, y, R) => pix(['.r.r.', 'rrrrr', '.rrr.', '..r..'], x - R * .6, y - R * .4, R * .25, { r: C.red }), (x, y, R) => pix(['..g..', '.ggg.', 'ggggg', '..b..', '..b..'], x - R * .6, y - R * .6, R * .25, { g: C.green, b: C.black })],
    poster: (W, H, u, r, C) => { let o = band(W, 0, H, C.linen); const s = Math.max(3, 3.2 * u);
      for (let y = 0; y < H; y += s * 1.2) o += `<path d="M0 ${f1(y)}H${W}" stroke="#dccfaf" stroke-width="${f1(s * .2)}"/>`;
      const berry = ['.g.g.', 'rrrrr', 'rr.rr', '.rrr.', '..r..'];
      for (let x = s; x < W - 5 * s; x += 7 * s) { o += pix(berry, x, s, s, { r: C.red, g: C.green }) + pix(berry, x, H - 6 * s, s, { r: C.red, g: C.green }); }
      const house = ['....rr....', '...rrrr...', '..rrrrrr..', '.rrrrrrrr.', 'bbbbbbbbbb', 'b.bb..bb.b', 'b.bb..bb.b', 'bbbbkkbbbb', 'bbbbkkbbbb'];
      const tree = ['..g..', '.ggg.', 'ggggg', '.ggg.', 'ggggg', '..k..', '..k..'];
      const bird = ['.bb..', 'bbbbb', '.bbbb', '..k.k'];
      const cx = W / 2 - 5 * s * 1.4, cy = H * .38;
      o += pix(house, cx, cy, s * 1.4, { r: C.red, b: C.blue, k: C.black });
      o += pix(tree, W * .16, cy + 2 * s, s * 1.4, { g: C.green, k: C.black }) + pix(tree, W * .84 - 7 * s, cy + 2 * s, s * 1.4, { g: C.green, k: C.black });
      o += pix(bird, W * .3, H * .2, s * 1.2, { b: C.blue, k: C.black }) + pix(bird, W * .62, H * .2, s * 1.2, { b: C.red, k: C.black });
      for (let x = s * 2; x < W - s; x += s) o += xstitch(x, H * .78, s * .8, C.gold);
      return o; } });

  // ---- Natural history: botanical plates. Leaf green, rose, ochre on paper, fine black line.
  museumTheme('botanical', { movement: 'Botanical and bird plates', years: '1750–1900',
    C: { paper: '#f6f0e1', green: '#4f7046', dark: '#2f4a2f', rose: '#c2546b', pink: '#e8a3ae', ochre: '#d59a2f', ink: '#2c2a24' },
    bg: '#f6f0e1', fg: '#2c2a24', muted: '#6c6a5c', accent: '#c2546b', a2: '#4f7046', a3: '#d59a2f',
    display: "'Playfair Display','Georgia',serif", body: "'Source Sans 3',system-ui,sans-serif", fonts: 'family=Playfair+Display:ital,wght@0,800;1,700&family=Source+Sans+3:wght@400;600', hWeight: 700, italic: true,
    motifs: C => [(x, y, R) => leaf(x - R * .6, y + R * .4, R * 1.2, -40, C.green) + flower(x + R * .2, y - R * .3, R * .55, C.rose, C.ochre, 5), (x, y, R) => `<path d="M${f1(x)} ${f1(y)}c${f1(-R)} ${f1(-R * .8)} ${f1(-R)} ${f1(R * .6)} 0 0c${f1(R)} ${f1(-R * .8)} ${f1(R)} ${f1(R * .6)} 0 0" fill="${C.ochre}" stroke="${C.ink}" stroke-width="1"/>`],
    poster: (W, H, u, r, C) => { let o = rect(3 * u, 3 * u, W - 6 * u, H - 6 * u, 'none', ` stroke="${C.ink}" stroke-width="${f1(.6 * u)}"`);
      const sx = W * .5, top = H * .2; o += `<path d="M${f1(sx)} ${f1(H * .95)}C${f1(sx - 8 * u)} ${f1(H * .7)} ${f1(sx + 6 * u)} ${f1(H * .45)} ${f1(sx)} ${f1(top)}" stroke="${C.dark}" stroke-width="${f1(1.4 * u)}" fill="none"/>`;
      [[.8, -150, 26], [.66, -20, 24], [.52, -160, 20], [.4, -30, 17]].forEach(([t, a, L]) => { o += leaf(sx, H * t, L * u, a, C.green); });
      for (let k = 0; k < 12; k++) { const a = k * Math.PI / 6; o += `<ellipse cx="${f1(sx + Math.cos(a) * 9 * u)}" cy="${f1(top + Math.sin(a) * 9 * u)}" rx="${f1(8 * u)}" ry="${f1(4.2 * u)}" transform="rotate(${f1(a * 180 / Math.PI)} ${f1(sx + Math.cos(a) * 9 * u)} ${f1(top + Math.sin(a) * 9 * u)})" fill="${k % 2 ? C.rose : C.pink}"/>`; }
      o += circ(sx, top, 4 * u, C.ochre) + circ(sx, top, 2 * u, '#8a5a1a');
      { const bx = W * .76, by = H * .46, s = 7 * u; o += `<ellipse cx="${f1(bx - s * .8)}" cy="${f1(by - s * .5)}" rx="${f1(s)}" ry="${f1(s * .75)}" fill="${C.ochre}" stroke="${C.ink}" stroke-width="${f1(.3 * u)}"/><ellipse cx="${f1(bx + s * .8)}" cy="${f1(by - s * .5)}" rx="${f1(s)}" ry="${f1(s * .75)}" fill="${C.ochre}" stroke="${C.ink}" stroke-width="${f1(.3 * u)}"/><ellipse cx="${f1(bx - s * .55)}" cy="${f1(by + s * .55)}" rx="${f1(s * .6)}" ry="${f1(s * .45)}" fill="${C.rose}" stroke="${C.ink}" stroke-width="${f1(.3 * u)}"/><ellipse cx="${f1(bx + s * .55)}" cy="${f1(by + s * .55)}" rx="${f1(s * .6)}" ry="${f1(s * .45)}" fill="${C.rose}" stroke="${C.ink}" stroke-width="${f1(.3 * u)}"/><rect x="${f1(bx - s * .12)}" y="${f1(by - s * 1.1)}" width="${f1(s * .24)}" height="${f1(s * 2)}" rx="${f1(s * .12)}" fill="${C.ink}"/>`; }
      return o; } });

  // ---- Chinese court textiles: dragon robes. Imperial yellow, wave stripes, cloud scrolls, red and blue.
  museumTheme('dragonrobe', { movement: 'Chinese court textiles', years: '1644–1911',
    C: { yellow: '#e8b52e', gold: '#c48a1e', red: '#b3282d', blue: '#23407a', teal: '#2f8a86', cream: '#f6ead0', ink: '#2a1d14' },
    bg: '#f6ead0', fg: '#2a1d14', muted: '#76604a', accent: '#b3282d', a2: '#23407a', a3: '#e8b52e',
    display: "'Zen Old Mincho','Hiragino Mincho ProN',serif", body: "'Zen Kaku Gothic New',system-ui,sans-serif", fonts: 'family=Zen+Old+Mincho:wght@700;900&family=Zen+Kaku+Gothic+New:wght@400;500;700', hWeight: 900,
    motifs: C => [(x, y, R) => scroll(x, y, R * .8, C.blue, R * .14) + scroll(x + R * .5, y - R * .4, R * .5, C.red, R * .1), (x, y, R) => circ(x, y, R * .6, C.yellow) + scroll(x - R * .1, y, R * .5, C.red, R * .1)],
    poster: (W, H, u, r, C) => { let o = band(W, 0, H, C.yellow);
      const cloud = (x, y, s, c) => [[0, 0, 1], [-1.1, .3, .7], [1.1, .3, .7], [-.5, -.6, .6], [.6, -.6, .6]].map(([dx, dy, rr]) => circ(x + dx * s, y + dy * s, rr * s, c)).join('') + circ(x, y + .15 * s, .45 * s, C.yellow) + circ(x, y + .15 * s, .22 * s, c);
      [[.14, .12, C.blue], [.86, .1, C.teal], [.2, .5, C.red], [.82, .48, C.blue], [.5, .08, C.teal]].forEach(([a, b, c]) => { o += cloud(W * a, H * b, 6 * u, c); });
      const cols = [C.blue, C.cream, C.red, C.cream, C.teal, C.cream, C.blue, C.cream, C.red];
      for (let x = -H; x < W + H; x += 2.6 * u) o += `<path d="M${f1(x)} ${H}L${f1(x + H * .22)} ${f1(H * .78)}" stroke="${cols[Math.abs(Math.round(x / (2.6 * u))) % cols.length]}" stroke-width="${f1(2.6 * u)}"/>`;
      o += `<path d="M0 ${f1(H * .8)}Q${f1(W * .1)} ${f1(H * .7)} ${f1(W * .2)} ${f1(H * .8)}T${f1(W * .4)} ${f1(H * .8)}T${f1(W * .6)} ${f1(H * .8)}T${f1(W * .8)} ${f1(H * .8)}T${W} ${f1(H * .8)}V${f1(H * .78)}H0z" fill="${C.blue}"/>`;
      o += P([[W * .42, H * .8], [W * .47, H * .58], [W * .53, H * .58], [W * .58, H * .8]], C.teal) + rect(W * .46, H * .55, W * .08, H * .04, C.gold);
      o += circ(W * .5, H * .32, 16 * u, C.gold) + circ(W * .5, H * .32, 13 * u, C.yellow, ` stroke="${C.red}" stroke-width="${f1(1 * u)}"`) + scroll(W * .5 - 6 * u, H * .32, 10 * u, C.red, 2.2 * u) + circ(W * .5, H * .3, 2.4 * u, C.red);
      return o; } });

  // ---- Blue-and-white ceramics: cobalt on white porcelain.
  museumTheme('bluewhite', { movement: 'Blue-and-white porcelain', years: '1350–1800',
    C: { white: '#f7f6f1', cobalt: '#1f3f8a', mid: '#4d6fb5', pale: '#b9c7e6', ink: '#16295a' },
    bg: '#f7f6f1', surface: '#ffffff', fg: '#16295a', muted: '#56658c', accent: '#1f3f8a', a2: '#4d6fb5', a3: '#b9c7e6',
    display: "'Bodoni Moda','Didot',serif", body: "'Libre Franklin',system-ui,sans-serif", fonts: 'family=Bodoni+Moda:ital,wght@0,700;1,500&family=Libre+Franklin:wght@400;600;700', hWeight: 700,
    motifs: C => [(x, y, R) => circ(x, y, R * .8, C.white, ` stroke="${C.cobalt}" stroke-width="${f1(R * .12)}"`) + flower(x, y, R * .45, C.mid, C.cobalt, 6), (x, y, R) => scroll(x, y, R * .7, C.cobalt, R * .1)],
    poster: (W, H, u, r, C) => { let o = band(W, 0, H, '#e4e9f2'); const cx = W / 2, cy = H / 2, R = Math.min(W, H) * .44;
      o += circ(cx, cy + 1.5 * u, R, '#c9d2e3') + circ(cx, cy, R, C.white) + circ(cx, cy, R * .97, 'none', ` stroke="${C.cobalt}" stroke-width="${f1(1.2 * u)}"`);
      for (let k = 0; k < 16; k++) { const a = k * Math.PI / 8; o += `<path d="M${f1(cx + Math.cos(a) * R * .8)} ${f1(cy + Math.sin(a) * R * .8)}L${f1(cx + Math.cos(a + .2) * R * .93)} ${f1(cy + Math.sin(a + .2) * R * .93)}L${f1(cx + Math.cos(a - .2) * R * .93)} ${f1(cy + Math.sin(a - .2) * R * .93)}z" fill="${k % 2 ? C.cobalt : C.mid}"/>`; }
      o += circ(cx, cy, R * .78, 'none', ` stroke="${C.cobalt}" stroke-width="${f1(.8 * u)}"`) + `<clipPath id="bwp"><circle cx="${f1(cx)}" cy="${f1(cy)}" r="${f1(R * .76)}"/></clipPath><g clip-path="url(#bwp)">`;
      o += `<path d="M${f1(cx - R)} ${f1(cy + R * .35)}Q${f1(cx)} ${f1(cy + R * .2)} ${f1(cx + R)} ${f1(cy + R * .4)}V${f1(cy + R)}H${f1(cx - R)}z" fill="${C.pale}"/>`;
      o += `<path d="M${f1(cx - R * .5)} ${f1(cy + R * .32)}q${f1(R * .25)} ${f1(-R * .18)} ${f1(R * .5)} 0" stroke="${C.cobalt}" stroke-width="${f1(1.2 * u)}" fill="none"/>`;
      o += rect(cx + R * .15, cy - R * .1, R * .32, R * .3, C.cobalt) + P([[cx + R * .08, cy - R * .1], [cx + R * .31, cy - R * .3], [cx + R * .54, cy - R * .1]], C.ink);
      o += `<path d="M${f1(cx - R * .35)} ${f1(cy + R * .3)}C${f1(cx - R * .38)} ${f1(cy)} ${f1(cx - R * .3)} ${f1(cy - R * .3)} ${f1(cx - R * .38)} ${f1(cy - R * .5)}" stroke="${C.ink}" stroke-width="${f1(1.6 * u)}" fill="none"/>`;
      for (let k = 0; k < 9; k++) o += `<path d="M${f1(cx - R * .38)} ${f1(cy - R * (.45 - k * .05))}q${f1(-R * .25)} ${f1(R * .1)} ${f1(-R * .3)} ${f1(R * .3)}" stroke="${C.mid}" stroke-width="${f1(.7 * u)}" fill="none"/>`;
      o += `<path d="M${f1(cx - R * .1)} ${f1(cy - R * .5)}q${f1(R * .06)} ${f1(-R * .06)} ${f1(R * .12)} 0q${f1(R * .06)} ${f1(-R * .06)} ${f1(R * .12)} 0" stroke="${C.cobalt}" stroke-width="${f1(.8 * u)}" fill="none"/>`;
      return o + '</g>'; } });

  // ---- Persian painting: lapis, gold, turquoise; the garden behind a pointed arch.
  museumTheme('persian', { movement: 'Persian painting', years: '1300–1700',
    C: { lapis: '#1f2d5c', gold: '#c8962e', turq: '#2f8a7a', cream: '#f1e8d6', sand: '#e8d9b8', red: '#c4472f', pink: '#f2c6c8', green: '#245a3c' },
    bg: '#f1e8d6', fg: '#1f2d5c', muted: '#5d6584', accent: '#1f2d5c', a2: '#c8962e', a3: '#2f8a7a', onAccent: '#f1e8d6',
    display: "'Cormorant Garamond','Garamond',serif", body: "'Karla',system-ui,sans-serif", fonts: 'family=Cormorant+Garamond:wght@600;700&family=Karla:wght@400;600;800', hWeight: 700,
    motifs: C => [(x, y, R) => cypress(x, y + R, R * 1.8, C.green), (x, y, R) => arch(x, y - R, R * 1.4, R * 2, C.sand, ` stroke="${C.gold}" stroke-width="${f1(R * .1)}"`)],
    poster: (W, H, u, r, C) => { let o = band(W, 0, H, C.lapis); const w = Math.min(W * .7, H * .62), x = W / 2;
      o += arch(x, H * .08, w, H, C.cream, ` stroke="${C.gold}" stroke-width="${f1(2.4 * u)}"`) + arch(x, H * .14, w * .84, H, C.sand);
      o += rect(x - w * .42, H * .7, w * .84, H * .3, C.turq);
      o += cypress(x - w * .2, H * .7, H * .42, C.green);
      o += rect(x + w * .18, H * .52, 1.8 * u, H * .18, '#6b4a2a');
      [[.18, .44, 8], [.1, .48, 5.5], [.27, .49, 6]].forEach(([dx, dy, R]) => { o += circ(x + w * dx, H * dy, R * u, '#5f8f4e'); });
      for (let k = 0; k < 14; k++) { const a = k * 2.4; o += circ(x + w * .18 + Math.cos(a) * 7 * u, H * .46 + Math.sin(a) * 5 * u, .9 * u, C.pink); }
      for (let k = 0; k < 9; k++) o += circ(x - w * .36 + k * w * .09, H * (.8 + (k % 3) * .04), 1.2 * u, k % 2 ? C.red : C.gold);
      return o + circ(x, H * .26, 3.6 * u, C.gold); } });

  // ---- Mughal painting: album pages with gold-flecked margins, domed pavilions, jewel greens.
  museumTheme('mughal', { movement: 'Mughal painting', years: '1560–1720',
    C: { margin: '#efe3c4', gold: '#c39a3c', green: '#4a7a3f', dark: '#26402b', white: '#f8f4ea', red: '#b0402f', blue: '#2f4f7d', pink: '#e7b3a4' },
    bg: '#f3ead2', fg: '#26402b', muted: '#6b6f57', accent: '#b0402f', a2: '#2f4f7d', a3: '#c39a3c',
    display: "'EB Garamond','Garamond',serif", body: "'Mulish',system-ui,sans-serif", fonts: 'family=EB+Garamond:wght@400;600;700&family=Mulish:wght@400;600;800', hWeight: 700,
    motifs: C => [(x, y, R) => leaf(x, y + R * .5, R, -90, C.gold) + flower(x, y - R * .5, R * .35, C.gold, C.margin, 5), (x, y, R) => circ(x, y, R * .5, C.white) + rect(x - R * .5, y, R, R * .6, C.white)],
    poster: (W, H, u, r, C) => { let o = band(W, 0, H, C.margin);
      for (let k = 0; k < 26; k++) { const x = r() * W, y = r() * H; if (x > W * .14 && x < W * .86 && y > H * .1 && y < H * .9) continue; o += leaf(x, y, 5 * u, r() * 360, C.gold); }
      const L = W * .16, T = H * .12, R2 = W * .84, B = H * .88;
      o += rect(L - 1.2 * u, T - 1.2 * u, R2 - L + 2.4 * u, B - T + 2.4 * u, C.blue) + rect(L, T, R2 - L, B - T, C.green);
      o += rect(L, T, R2 - L, (B - T) * .3, '#d9c9a0');
      const cx = W / 2, by = H * .7; o += rect(cx - W * .14, by - H * .2, W * .28, H * .2, C.white) + circ(cx, by - H * .22, W * .09, C.white) + rect(cx - 1 * u, by - H * .37, 2 * u, H * .06, C.gold);
      [-1, 1].forEach(s => { o += rect(cx + s * W * .14 - 2 * u, by - H * .28, 4 * u, H * .28, C.white) + circ(cx + s * W * .14, by - H * .29, 3 * u, C.white); });
      o += arch(cx, by - H * .15, W * .08, H * .15, C.red);
      o += cypress(L + (R2 - L) * .12, B, H * .3, C.dark) + cypress(R2 - (R2 - L) * .12, B, H * .3, C.dark);
      for (let k = 0; k < 10; k++) o += circ(L + (k + .5) * (R2 - L) / 10, B - 4 * u, 1.4 * u, k % 2 ? C.pink : C.gold);
      return o; } });

  // ---- Rajput and Pahari painting: hot red grounds, flat white palaces, night-blue skies.
  museumTheme('rajput', { movement: 'Rajput and Pahari painting', years: '1600–1850',
    C: { red: '#c4321f', yellow: '#efc13a', white: '#f6efe0', blue: '#1d2c5e', green: '#3f7a3a', orange: '#e47d2b', dark: '#2a1a14' },
    bg: '#f6efe0', fg: '#2a1a14', muted: '#76604f', accent: '#c4321f', a2: '#1d2c5e', a3: '#efc13a',
    display: "'Shrikhand','Cooper Black',serif", body: "'Nunito',system-ui,sans-serif", fonts: 'family=Shrikhand&family=Nunito:wght@400;600;800', hWeight: 400, logo: 'clamp(58px,19vw,150px)',
    motifs: C => [(x, y, R) => circ(x, y - R * .2, R * .6, C.green) + rect(x - R * .08, y + R * .2, R * .16, R * .7, C.dark), (x, y, R) => rect(x - R * .6, y - R * .2, R * 1.2, R * .9, C.white) + arch(x, y, R * .4, R * .7, C.red)],
    poster: (W, H, u, r, C) => { let o = band(W, 0, H, C.red) + rect(2.5 * u, 2.5 * u, W - 5 * u, H - 5 * u, 'none', ` stroke="${C.yellow}" stroke-width="${f1(2 * u)}"`);
      o += rect(6 * u, 6 * u, W - 12 * u, H * .28, C.blue); for (let k = 0; k < 18; k++) o += circ(8 * u + r() * (W - 16 * u), 8 * u + r() * H * .24, .7 * u, C.white);
      o += circ(W * .8, H * .14, 5 * u, C.yellow);
      const bx = W * .22, bw = W * .56, by = H * .36; o += rect(bx, by, bw, H * .4, C.white);
      for (let k = 0; k < 3; k++) o += arch(bx + bw * (k + .5) / 3, by + H * .12, bw * .18, H * .26, k === 1 ? C.orange : C.blue);
      o += rect(bx - 2 * u, by - 2 * u, bw + 4 * u, 3 * u, C.yellow) + circ(bx + bw * .5, by - 6 * u, 6 * u, C.white);
      [[.1, .7], [.88, .66]].forEach(([a, b]) => { o += rect(W * a - 1 * u, H * b, 2 * u, H * .18, C.dark) + circ(W * a, H * b - 2 * u, 7 * u, C.green); });
      return o + band(W, H * .82, H * .18 - 6 * u, C.green); } });

  // ---- Indian chintz: the painted tree of life on cotton. Madder red, indigo, saffron.
  museumTheme('chintz', { movement: 'Indian chintz and textiles', years: '1600–1850',
    C: { cream: '#f4ead4', red: '#b23a2e', indigo: '#2b3f73', green: '#4b7148', saffron: '#d99a2b', brown: '#5a3a28', pink: '#e3a28f' },
    bg: '#f4ead4', fg: '#3a2a22', muted: '#77655a', accent: '#b23a2e', a2: '#2b3f73', a3: '#d99a2b',
    display: "'Fraunces','Georgia',serif", body: "'Work Sans',system-ui,sans-serif", fonts: 'family=Fraunces:ital,wght@1,600;1,800&family=Work+Sans:wght@400;600', hWeight: 800, italic: true,
    motifs: C => [(x, y, R) => flower(x, y, R * .6, C.red, C.saffron, 7), (x, y, R) => leaf(x, y, R, -60, C.green) + leaf(x, y, R * .8, -130, C.indigo)],
    poster: (W, H, u, r, C) => { let o = '';
      for (let x = 0; x < W; x += 8 * u) o += flower(x, 4 * u, 2.6 * u, C.red, C.saffron, 5) + flower(x + 4 * u, H - 4 * u, 2.6 * u, C.indigo, C.saffron, 5);
      const bx = W / 2; o += `<path d="M${f1(bx - W * .3)} ${f1(H * .92)}Q${f1(bx)} ${f1(H * .78)} ${f1(bx + W * .3)} ${f1(H * .92)}z" fill="${C.green}"/>`;
      o += `<path d="M${f1(bx)} ${f1(H * .88)}C${f1(bx - 5 * u)} ${f1(H * .6)} ${f1(bx + 6 * u)} ${f1(H * .4)} ${f1(bx)} ${f1(H * .15)}" stroke="${C.brown}" stroke-width="${f1(3 * u)}" fill="none"/>`;
      const br = [[.65, -1, .32, .5], [.55, 1, .3, .38], [.45, -1, .26, .3], [.35, 1, .24, .2], [.25, -1, .18, .12]];
      br.forEach(([t, s, len, ey], i) => { const sy = H * t, ex = bx + s * W * len, ey2 = H * ey;
        o += `<path d="M${f1(bx)} ${f1(sy)}Q${f1(bx + s * W * len * .6)} ${f1(sy - H * .02)} ${f1(ex)} ${f1(ey2)}" stroke="${C.brown}" stroke-width="${f1(1.6 * u)}" fill="none"/>`;
        o += leaf(bx + s * W * len * .45, sy - H * .03, 6 * u, s > 0 ? -60 : -120, C.green) + flower(ex, ey2, (6 - i * .6) * u, i % 2 ? C.indigo : C.red, C.saffron, 7, i); });
      return o + flower(bx, H * .13, 7 * u, C.red, C.saffron, 8) + flower(bx, H * .13, 3.4 * u, C.pink, C.indigo, 6); } });

  // ---- Islamic tile: cobalt, turquoise and white star-and-cross tiles.
  museumTheme('tile', { movement: 'Islamic tile and ceramics', years: '1200–1700',
    C: { cobalt: '#1d3d8f', turq: '#2aa0a8', white: '#f5f3ec', green: '#3f8a4f', red: '#c0392b', ink: '#14254f' },
    bg: '#f5f3ec', surface: '#ffffff', fg: '#14254f', muted: '#566188', accent: '#2aa0a8', a2: '#1d3d8f', a3: '#c0392b', onAccent: '#ffffff',
    display: "'Cormorant Garamond','Garamond',serif", body: "'Manrope',system-ui,sans-serif", fonts: 'family=Cormorant+Garamond:wght@600;700&family=Manrope:wght@400;600;800', hWeight: 700, radius: '4px',
    motifs: C => [(x, y, R) => star8(x, y, R * .7, [C.cobalt, C.turq], C.white), (x, y, R) => diamond(x, y, R * 1.1, R * 1.1, C.turq) + flower(x, y, R * .3, C.white, C.cobalt, 4)],
    poster: (W, H, u, r, C) => { let o = band(W, 0, H, C.cobalt); const t = Math.min(W, H) / 3.2;
      for (let y = -t / 2; y < H + t; y += t) for (let x = -t / 2; x < W + t; x += t) {
        const s8 = []; for (let k = 0; k < 16; k++) { const a = k * Math.PI / 8 + Math.PI / 16, rr = k % 2 ? t * .2 : t * .36; s8.push([x + Math.cos(a) * rr, y + Math.sin(a) * rr]); }
        o += P(s8, C.white) + P(s8.map(([px, py]) => [x + (px - x) * .8, y + (py - y) * .8]), C.turq) + flower(x, y, t * .12, C.white, C.red, 8);
        o += diamond(x + t / 2, y + t / 2, t * .3, t * .3, C.turq) + circ(x + t / 2, y + t / 2, t * .06, C.white); }
      return o; } });

  // ---- Ottoman textiles: crimson velvet, gold ogival lattice, tulips and carnations.
  museumTheme('ottoman', { movement: 'Ottoman textiles', years: '1450–1700',
    C: { crimson: '#9e1f2a', gold: '#d9a441', cream: '#f4e8d0', green: '#3d6b45', blue: '#25426e', pink: '#e7a7a0' },
    bg: '#f4e8d0', fg: '#3a1a1a', muted: '#78605a', accent: '#9e1f2a', a2: '#d9a441', a3: '#3d6b45', posterBg: '#9e1f2a',
    display: "'Abril Fatface','Didot',serif", body: "'Jost',system-ui,sans-serif", fonts: 'family=Abril+Fatface&family=Jost:wght@400;500;700', hWeight: 400,
    motifs: C => [(x, y, R) => `<path d="M${f1(x)} ${f1(y + R * .6)}C${f1(x - R * .7)} ${f1(y)} ${f1(x - R * .4)} ${f1(y - R * .7)} ${f1(x)} ${f1(y - R * .2)}C${f1(x + R * .4)} ${f1(y - R * .7)} ${f1(x + R * .7)} ${f1(y)} ${f1(x)} ${f1(y + R * .6)}z" fill="${C.crimson}"/>`, (x, y, R) => flower(x, y, R * .5, C.gold, C.crimson, 8)],
    poster: (W, H, u, r, C) => { let o = ''; const cw = W / 2.2, ch = H / 1.6;
      for (let row = -1; row < 3; row++) for (let col = -1; col < 4; col++) { const x = col * cw + (row % 2 ? cw / 2 : 0), y = row * ch;
        o += `<path d="M${f1(x)} ${f1(y)}C${f1(x + cw * .45)} ${f1(y + ch * .2)} ${f1(x + cw * .45)} ${f1(y + ch * .8)} ${f1(x)} ${f1(y + ch)}C${f1(x - cw * .45)} ${f1(y + ch * .8)} ${f1(x - cw * .45)} ${f1(y + ch * .2)} ${f1(x)} ${f1(y)}z" fill="${C.cream}" stroke="${C.gold}" stroke-width="${f1(2.6 * u)}"/>`;
        const cy = y + ch / 2;
        o += `<path d="M${f1(x)} ${f1(cy + ch * .3)}V${f1(cy - ch * .05)}" stroke="${C.green}" stroke-width="${f1(1.2 * u)}"/>` + leaf(x, cy + ch * .2, 8 * u, -140, C.green) + leaf(x, cy + ch * .2, 8 * u, -40, C.green);
        o += `<path d="M${f1(x)} ${f1(cy)}C${f1(x - 7 * u)} ${f1(cy - 2 * u)} ${f1(x - 6 * u)} ${f1(cy - 12 * u)} ${f1(x - 3 * u)} ${f1(cy - 13 * u)}L${f1(x)} ${f1(cy - 8 * u)}L${f1(x + 3 * u)} ${f1(cy - 13 * u)}C${f1(x + 6 * u)} ${f1(cy - 12 * u)} ${f1(x + 7 * u)} ${f1(cy - 2 * u)} ${f1(x)} ${f1(cy)}z" fill="${C.crimson}"/>`;
        o += flower(x - cw * .2, cy - ch * .25, 3 * u, C.pink, C.blue, 7) + flower(x + cw * .2, cy + ch * .25, 3 * u, C.pink, C.blue, 7); }
      return o; } });

  // ---- Carpets: madder-red fields, indigo borders, a central medallion.
  museumTheme('carpet', { movement: 'Carpets of Persia and the Caucasus', years: '1500–1900',
    C: { red: '#9c2b23', indigo: '#22325c', ivory: '#efe2c6', gold: '#d6a23e', green: '#3f6b4a', brown: '#4a2c20' },
    bg: '#efe2c6', fg: '#2a1c18', muted: '#74605a', accent: '#9c2b23', a2: '#22325c', a3: '#d6a23e',
    display: "'Big Shoulders Display','Impact',sans-serif", body: "'Barlow',system-ui,sans-serif", fonts: 'family=Big+Shoulders+Display:wght@800;900&family=Barlow:wght@400;600;700', hWeight: 900, radius: '2px', btnRadius: '4px', extra: { hCase: 'uppercase', hTrack: '.02em' },
    motifs: C => [(x, y, R) => diamond(x, y, R * 1.4, R * 1.4, C.indigo) + diamond(x, y, R * .9, R * .9, C.red) + diamond(x, y, R * .35, R * .35, C.gold), (x, y, R) => star8(x, y, R * .6, [C.ivory, C.red], null)],
    poster: (W, H, u, r, C) => { let o = band(W, 0, H, C.indigo); const m = 6 * u;
      for (let x = 0; x < W; x += 6 * u) o += rect(x, 0, 1.2 * u, 3 * u, C.ivory) + rect(x + 2 * u, H - 3 * u, 1.2 * u, 3 * u, C.ivory);
      o += rect(m, m, W - 2 * m, H - 2 * m, C.ivory) + rect(m + 2 * u, m + 2 * u, W - 2 * m - 4 * u, H - 2 * m - 4 * u, C.indigo);
      for (let x = m + 5 * u; x < W - m - 3 * u; x += 8 * u) o += diamond(x, m + 5 * u, 5 * u, 3.6 * u, C.gold) + diamond(x, H - m - 5 * u, 5 * u, 3.6 * u, C.gold);
      const L = m + 9 * u, T = m + 9 * u; o += rect(L, T, W - 2 * L, H - 2 * T, C.red);
      for (let k = 0; k < 26; k++) { const x = L + 4 * u + r() * (W - 2 * L - 8 * u), y = T + 4 * u + r() * (H - 2 * T - 8 * u); if (Math.abs(x - W / 2) < W * .22 && Math.abs(y - H / 2) < H * .22) continue; o += star8(x, y, 2.6 * u, [C.ivory, C.gold], null); }
      o += diamond(W / 2, H / 2, W * .46, H * .5, C.indigo) + diamond(W / 2, H / 2, W * .36, H * .4, C.ivory) + diamond(W / 2, H / 2, W * .26, H * .3, C.red) + star8(W / 2, H / 2, 7 * u, [C.gold, C.ivory, C.green], null);
      [[L, T], [W - L, T], [L, H - T], [W - L, H - T]].forEach(([x, y]) => { o += P([[x, y], [x + (x < W / 2 ? 1 : -1) * W * .16, y], [x, y + (y < H / 2 ? 1 : -1) * H * .14]], C.indigo); });
      return o; } });

  // ---- Greek vase painting: black figures on terracotta, meander bands.
  museumTheme('greek', { movement: 'Greek vase painting', years: '600–300 BCE',
    C: { terra: '#c96a35', black: '#1b1512', cream: '#efe2cc', dark: '#7a3b1d' },
    bg: '#efe2cc', fg: '#1b1512', muted: '#6d5f52', accent: '#b8552a', a2: '#1b1512', a3: '#d9a06a',
    display: "'Marcellus SC','Trajan Pro',serif", body: "'Lora','Georgia',serif", fonts: 'family=Marcellus+SC&family=Lora:wght@400;600;700', hWeight: 400, radius: '6px',
    motifs: C => [(x, y, R) => `<path d="M${f1(x - R * .25)} ${f1(y - R)}h${f1(R * .5)}v${f1(R * .3)}q${f1(R * .55)} ${f1(R * .3)} ${f1(R * .45)} ${f1(R * .9)}q${f1(-R * .1)} ${f1(R * .6)} ${f1(-R * .5)} ${f1(R * .8)}h${f1(-R * .4)}q${f1(-R * .4)} ${f1(-R * .2)} ${f1(-R * .5)} ${f1(-R * .8)}q${f1(-R * .1)} ${f1(-R * .6)} ${f1(R * .45)} ${f1(-R * .9)}z" fill="${C.black}"/>`, (x, y, R) => circ(x, y, R * .6, C.terra) + circ(x, y, R * .25, C.black)],
    poster: (W, H, u, r, C) => { const mh = Math.min(10 * u, H * .09); let o = meander(W, 1.2 * u, mh, C.black) + meander(W, H - mh - 1.2 * u, mh, C.black);
      const cx = W / 2, top = H * .16, vh = H * .7, vw = Math.min(W * .62, vh * .8);
      o += `<path d="M${f1(cx - vw * .16)} ${f1(top)}h${f1(vw * .32)}v${f1(vh * .08)}q0 ${f1(vh * .05)} ${f1(vw * .12)} ${f1(vh * .1)}q${f1(vw * .34)} ${f1(vh * .14)} ${f1(vw * .3)} ${f1(vh * .4)}q${f1(-vw * .04)} ${f1(vh * .28)} ${f1(-vw * .32)} ${f1(vh * .38)}l${f1(-vw * .03)} ${f1(vh * .04)}h${f1(-vw * .42)}l${f1(-vw * .03)} ${f1(-vh * .04)}q${f1(-vw * .28)} ${f1(-vh * .1)} ${f1(-vw * .32)} ${f1(-vh * .38)}q${f1(-vw * .04)} ${f1(-vh * .26)} ${f1(vw * .3)} ${f1(-vh * .4)}q${f1(vw * .12)} ${f1(-vh * .05)} ${f1(vw * .12)} ${f1(-vh * .1)}z" fill="${C.black}"/>`;
      [-1, 1].forEach(s => { o += `<path d="M${f1(cx + s * vw * .18)} ${f1(top + vh * .1)}q${f1(s * vw * .34)} ${f1(-vh * .04)} ${f1(s * vw * .3)} ${f1(vh * .2)}" fill="none" stroke="${C.black}" stroke-width="${f1(vw * .045)}"/>`; });
      const py = top + vh * .34, ph = vh * .3, pw = vw * .92; o += rect(cx - pw / 2, py, pw, ph, C.terra, ` rx="${f1(u * 2)}"`);
      for (let i = 0; i < 4; i++) { const x = cx - pw * .36 + i * pw * .24, s = ph / 70, lean = 4 * s;
        o += circ(x + lean, py + ph * .18, 6 * s, C.black) + `<path d="M${f1(x + lean)} ${f1(py + ph * .26)}l${f1(-lean)} ${f1(ph * .32)}l${f1(-10 * s)} ${f1(ph * .3)}M${f1(x)} ${f1(py + ph * .58)}l${f1(12 * s)} ${f1(ph * .3)}M${f1(x + lean * .8)} ${f1(py + ph * .36)}l${f1(-14 * s)} ${f1(8 * s)}M${f1(x + lean * .8)} ${f1(py + ph * .36)}l${f1(14 * s)} ${f1(-6 * s)}" stroke="${C.black}" stroke-width="${f1(5 * s)}" stroke-linecap="round" fill="none"/>`; }
      return o; } });

  // ---- Coptic textiles: purple wool woven into linen; roundels, birds, interlace.
  museumTheme('coptic', { movement: 'Coptic textiles', years: '300–800',
    C: { linen: '#e9dcc0', purple: '#4b2a4f', red: '#a63b2a', green: '#5d7a45', ochre: '#c99a45', dark: '#2f2228' },
    bg: '#efe5cf', fg: '#2f2228', muted: '#6f5f60', accent: '#4b2a4f', a2: '#a63b2a', a3: '#c99a45',
    display: "'Uncial Antiqua','Papyrus',serif", body: "'Karla',system-ui,sans-serif", fonts: 'family=Uncial+Antiqua&family=Karla:wght@400;600;800', hWeight: 400, logo: 'clamp(54px,17vw,130px)',
    motifs: C => [(x, y, R) => circ(x, y, R * .7, C.purple) + circ(x, y, R * .45, C.linen) + circ(x, y, R * .2, C.red), (x, y, R) => leaf(x, y, R, -90, C.green) + leaf(x, y, R * .7, -30, C.green)],
    poster: (W, H, u, r, C) => { let o = band(W, 0, H, C.linen);
      for (let y = 0; y < H; y += 2 * u) o += `<path d="M0 ${f1(y)}H${W}" stroke="#ddceae" stroke-width="${f1(.6 * u)}"/>`;
      o += band(W, H * .06, 5 * u, C.purple) + band(W, H * .94 - 5 * u, 5 * u, C.purple);
      for (let x = 3 * u; x < W; x += 8 * u) o += circ(x, H * .06 + 2.5 * u, 1.3 * u, C.linen) + circ(x, H * .94 - 2.5 * u, 1.3 * u, C.linen);
      const cx = W / 2, cy = H / 2, R = Math.min(W, H) * .32;
      o += circ(cx, cy, R, C.purple) + circ(cx, cy, R * .82, C.linen);
      for (let k = 0; k < 16; k++) { const a = k * Math.PI / 8; o += circ(cx + Math.cos(a) * R * .91, cy + Math.sin(a) * R * .91, R * .05, C.ochre); }
      const s = R / 40; o += `<path d="M${f1(cx - 18 * s)} ${f1(cy + 8 * s)}q${f1(4 * s)} ${f1(-22 * s)} ${f1(22 * s)} ${f1(-20 * s)}q${f1(10 * s)} ${f1(1 * s)} ${f1(10 * s)} ${f1(8 * s)}l${f1(8 * s)} ${f1(2 * s)}l${f1(-8 * s)} ${f1(4 * s)}q${f1(-6 * s)} ${f1(16 * s)} ${f1(-26 * s)} ${f1(14 * s)}l${f1(-12 * s)} ${f1(8 * s)}z" fill="${C.purple}"/>`;
      o += circ(cx + 9 * s, cy - 8 * s, 1.6 * s, C.linen) + leaf(cx - 6 * s, cy - 2 * s, 14 * s, 160, C.red) + `<path d="M${f1(cx - 4 * s)} ${f1(cy + 20 * s)}v${f1(10 * s)}M${f1(cx + 4 * s)} ${f1(cy + 20 * s)}v${f1(10 * s)}" stroke="${C.purple}" stroke-width="${f1(2.4 * s)}"/>`;
      [[.12, .3], [.88, .3], [.12, .72], [.88, .72]].forEach(([a, b]) => { o += leaf(W * a, H * b + 6 * u, 10 * u, -90, C.green) + leaf(W * a, H * b + 2 * u, 7 * u, -140, C.green) + leaf(W * a, H * b + 2 * u, 7 * u, -40, C.green); });
      return o; } });

  // ---- Gothic stained glass: jewel colours between black lead lines.
  museumTheme('glass', { movement: 'Gothic stained glass', years: '1150–1500',
    C: { ruby: '#b3202c', sapphire: '#1f4fa6', gold: '#e7b739', emerald: '#2f8a4e', violet: '#6a3c8c', lead: '#1b1a1e', stone: '#d9d2c4' },
    bg: '#ece6da', fg: '#1b1a1e', muted: '#5d5a62', accent: '#b3202c', a2: '#1f4fa6', a3: '#e7b739',
    display: "'UnifrakturMaguntia','Old English Text MT',serif", body: "'EB Garamond','Garamond',serif", fonts: 'family=UnifrakturMaguntia&family=EB+Garamond:wght@400;600;700', hWeight: 400, logo: 'clamp(62px,20vw,150px)',
    motifs: C => [(x, y, R) => circ(x, y, R * .7, C.sapphire, ` stroke="${C.lead}" stroke-width="${f1(R * .1)}"`) + flower(x, y, R * .45, C.ruby, C.gold, 6), (x, y, R) => arch(x, y - R, R * .9, R * 1.9, C.ruby, ` stroke="${C.lead}" stroke-width="${f1(R * .1)}"`)],
    poster: (W, H, u, r, C) => { let o = band(W, 0, H, C.lead); const cols = [C.ruby, C.sapphire, C.gold, C.emerald, C.violet, C.sapphire];
      const cx = W / 2, cy = H * .42, R = Math.min(W * .46, H * .4);
      for (let k = 0; k < 12; k++) { const a0 = k * Math.PI / 6, a1 = a0 + Math.PI / 6;
        o += `<path d="M${f1(cx + Math.cos(a0) * R * .42)} ${f1(cy + Math.sin(a0) * R * .42)}L${f1(cx + Math.cos(a0) * R)} ${f1(cy + Math.sin(a0) * R)}A${f1(R)} ${f1(R)} 0 0 1 ${f1(cx + Math.cos(a1) * R)} ${f1(cy + Math.sin(a1) * R)}L${f1(cx + Math.cos(a1) * R * .42)} ${f1(cy + Math.sin(a1) * R * .42)}A${f1(R * .42)} ${f1(R * .42)} 0 0 0 ${f1(cx + Math.cos(a0) * R * .42)} ${f1(cy + Math.sin(a0) * R * .42)}z" fill="${cols[k % 6]}" stroke="${C.lead}" stroke-width="${f1(1.6 * u)}"/>`;
        o += circ(cx + Math.cos(a0 + Math.PI / 12) * R * .72, cy + Math.sin(a0 + Math.PI / 12) * R * .72, R * .12, k % 2 ? C.gold : '#f3e3b0', ` stroke="${C.lead}" stroke-width="${f1(1 * u)}"`); }
      o += circ(cx, cy, R * .42, C.ruby, ` stroke="${C.lead}" stroke-width="${f1(1.6 * u)}"`) + flower(cx, cy, R * .3, C.gold, C.sapphire, 6);
      const lw = W * .18; [-1, 1].forEach(s => { const lx = cx + s * W * .28; o += arch(lx, cy + R * .95, lw, H, C.sapphire, ` stroke="${C.lead}" stroke-width="${f1(1.6 * u)}"`);
        for (let y = cy + R * 1.2; y < H; y += 8 * u) o += `<path d="M${f1(lx - lw / 2)} ${f1(y)}H${f1(lx + lw / 2)}" stroke="${C.lead}" stroke-width="${f1(1.2 * u)}"/>` + rect(lx - lw * .3, y + 2 * u, lw * .6, 4 * u, [C.ruby, C.gold, C.emerald][Math.round(y) % 3]); });
      return o; } });

  // ---- Medieval tapestry: millefleurs on deep green, a fruiting tree, red ground.
  museumTheme('tapestry', { movement: 'Medieval tapestry', years: '1350–1550',
    C: { green: '#24432f', leaf: '#4f7a4a', red: '#a83a2c', cream: '#eadbb8', blue: '#3b5f8a', gold: '#d4a748', pink: '#e2a49a' },
    bg: '#efe4cc', fg: '#24301f', muted: '#64685a', accent: '#a83a2c', a2: '#3b5f8a', a3: '#d4a748', posterBg: '#24432f',
    display: "'IM Fell English','Georgia',serif", body: "'Lora','Georgia',serif", fonts: 'family=IM+Fell+English&family=Lora:wght@400;600', hWeight: 400,
    motifs: C => [(x, y, R) => flower(x, y, R * .4, C.pink, C.gold, 5) + leaf(x, y + R * .4, R * .6, 120, C.leaf), (x, y, R) => circ(x, y, R * .7, C.leaf) + circ(x - R * .2, y - R * .1, R * .14, C.red) + circ(x + R * .25, y + R * .15, R * .14, C.red)],
    poster: (W, H, u, r, C) => { let o = '';
      for (let k = 0; k < 140; k++) { const x = r() * W, y = r() * H, R = (1.6 + r() * 1.8) * u; o += leaf(x, y, R * 1.6, r() * 360, C.leaf) + flower(x + R, y, R * .7, [C.pink, C.cream, C.gold, C.blue][k % 4], C.red, 5); }
      const cx = W / 2; o += rect(cx - 2.4 * u, H * .35, 4.8 * u, H * .6, '#5a3a24');
      o += circ(cx, H * .3, Math.min(W * .26, H * .24), C.leaf) + circ(cx - W * .12, H * .36, W * .14, C.leaf) + circ(cx + W * .12, H * .36, W * .14, C.leaf);
      for (let k = 0; k < 14; k++) o += circ(cx + (r() - .5) * W * .42, H * (.18 + r() * .28), 2.4 * u, C.red);
      o += `<path d="M${f1(W * .12)} ${f1(H * .74)}h${f1(W * .76)}l${f1(-4 * u)} ${f1(5 * u)}l${f1(4 * u)} ${f1(5 * u)}h${f1(-W * .76)}l${f1(4 * u)} ${f1(-5 * u)}z" fill="${C.red}"/>`;
      return o + rect(W * .2, H * .74 + 4.2 * u, W * .6, 1.6 * u, C.gold); } });

  // ---- Andean textiles: step frets, llamas, bands of red, gold, indigo and brown.
  museumTheme('andeantex', { movement: 'Andean textiles', years: '200 BCE–1600',
    C: { red: '#b33a26', gold: '#e2aa3c', indigo: '#283a62', brown: '#5a3424', cream: '#efe2c6', teal: '#2f7d74' },
    bg: '#efe2c6', fg: '#2e1d16', muted: '#73604f', accent: '#b33a26', a2: '#283a62', a3: '#e2aa3c',
    display: "'Bungee','Arial Black',sans-serif", body: "'Rubik',system-ui,sans-serif", fonts: 'family=Bungee&family=Rubik:wght@400;600;800', hWeight: 400, radius: '0px', btnRadius: '0px', numR: '0px', logo: 'clamp(50px,16vw,120px)',
    motifs: C => [(x, y, R) => stepFret(x - R * .6, y - R * .6, R * .4, C.red) + stepFret(x - R * .1, y - R * .1, R * .3, C.indigo), (x, y, R) => llama(x - R * .6, y, R * .35, C.brown)],
    poster: (W, H, u, r, C) => { let o = ''; const bands = [C.red, C.gold, C.indigo, C.cream, C.red, C.brown]; const bh = H / bands.length;
      bands.forEach((c, i) => { const y = i * bh; o += band(W, y, bh + 1, c);
        const s = bh / 5, fg = [C.gold, C.red, C.gold, C.brown, C.gold, C.cream][i];
        if (i % 3 === 0) for (let x = 0; x < W; x += s * 4) o += stepFret(x, y + s, s, fg);
        else if (i % 3 === 1) for (let x = s; x < W; x += s * 5) o += llama(x, y + s * 2.3, s * .62, fg);
        else for (let x = s; x < W; x += s * 4) o += diamond(x + s, y + bh / 2, s * 2.4, s * 2.4, fg) + diamond(x + s, y + bh / 2, s, s, c); });
      return o; } });

  // ---- Andean painted pottery: black, white and red slip on terracotta.
  museumTheme('andeanpot', { movement: 'Andean painted pottery', years: '100 BCE–1500',
    C: { terra: '#c7713f', cream: '#f0e0c4', black: '#231a16', red: '#9b2f22', white: '#f6efe3', ochre: '#d9a050' },
    bg: '#f0e4cc', fg: '#231a16', muted: '#72604f', accent: '#9b2f22', a2: '#c7713f', a3: '#d9a050',
    display: "'Righteous','Futura',sans-serif", body: "'Nunito',system-ui,sans-serif", fonts: 'family=Righteous&family=Nunito:wght@400;600;800', hWeight: 400,
    motifs: C => [(x, y, R) => `<ellipse cx="${f1(x)}" cy="${f1(y)}" rx="${f1(R * .75)}" ry="${f1(R * .6)}" fill="${C.terra}"/>` + band(0, 0, 0, 'none') + rect(x - R * .75, y - R * .1, R * 1.5, R * .2, C.black), (x, y, R) => stepFret(x - R * .5, y - R * .5, R * .34, C.black)],
    poster: (W, H, u, r, C) => { let o = band(W, 0, H, C.cream) + band(W, H * .86, H * .14, C.terra);
      const pot = (cx, cy, rw, rh, seed) => { let p = `<ellipse cx="${f1(cx)}" cy="${f1(cy)}" rx="${f1(rw)}" ry="${f1(rh)}" fill="${C.terra}"/>`;
        p += `<clipPath id="ap${seed}"><ellipse cx="${f1(cx)}" cy="${f1(cy)}" rx="${f1(rw)}" ry="${f1(rh)}"/></clipPath><g clip-path="url(#ap${seed})">`;
        p += rect(cx - rw, cy - rh * .5, rw * 2, rh * .22, C.black) + rect(cx - rw, cy - rh * .28, rw * 2, rh * .1, C.white) + rect(cx - rw, cy + rh * .3, rw * 2, rh * .12, C.black);
        for (let x = cx - rw; x < cx + rw; x += rw * .5) p += stepFret(x, cy - rh * .12, rw * .12, C.red) + circ(x + rw * .35, cy + rh * .05, rw * .07, C.white) + circ(x + rw * .35, cy + rh * .05, rw * .03, C.black);
        p += '</g>' + rect(cx - rw * .3, cy - rh * 1.08, rw * .6, rh * .16, C.terra) + rect(cx - rw * .36, cy - rh * 1.14, rw * .72, rh * .08, C.black);
        return p; };
      o += pot(W * .5, H * .5, Math.min(W * .3, H * .3), Math.min(W * .26, H * .3), 1);
      o += pot(W * .15, H * .72, W * .12, H * .12, 2) + pot(W * .86, H * .7, W * .12, H * .13, 3);
      for (let x = 0; x < W; x += 6 * u) o += stepFret(x, H * .89, 1.6 * u, C.black);
      return o; } });

  // Second worlds of a movement get their own poster (Dan 2026-12-15: every world its own poster), in the look's palette.
  const SECOND_POSTER = {
    impression2: (W, H) => { const C = { lilac: '#a99ccc', sky: '#8fb7d9', yellow: '#f0dc94', sage: '#8fb07a', rose: '#d98c8c', cream: '#e6e0d4', violet: '#4b4e7a' };
      const r = mulberry32(29), u = Math.min(W, H) / 100; let o = rect(0, 0, W, H, '#cfdbe8');
      const dab = (x, y, L, c, wd) => { const a = (r() - .5) * .9; return `<path d="M${f1(x)} ${f1(y)}l${f1(Math.cos(a) * L)} ${f1(Math.sin(a) * L)}" stroke="${c}" stroke-width="${f1(wd)}" stroke-linecap="round"/>`; };
      for (let i = 0; i < 260; i++) o += dab(r() * W, r() * H * .5, (3 + r() * 4) * u, [C.sky, C.cream, C.lilac, '#dfe8f0'][i % 4], 1.6 * u);
      o += `<path d="M0 ${f1(H * .5)}Q${f1(W * .3)} ${f1(H * .42)} ${f1(W * .55)} ${f1(H * .48)}T${W} ${f1(H * .46)}V${H}H0z" fill="${C.sage}"/>`;
      for (let i = 0; i < 260; i++) o += dab(r() * W, H * (.5 + r() * .5), (3 + r() * 4) * u, [C.sage, '#a9c48f', C.yellow, '#7a9b6a'][i % 4], 1.6 * u);
      const vx = W * .55, vy = H * .5; o += P([[vx - 1 * u, vy], [vx + 1 * u, vy], [W * .95, H], [W * .15, H]], C.yellow);
      for (let i = 0; i < 70; i++) { const t = r(), y = vy + (H - vy) * t, half = (W * .4) * t + u; o += dab(vx + (r() - .5) * half * 1.6, y, (2 + 4 * t) * u, [C.cream, C.yellow, C.rose][i % 3], (.8 + 1.4 * t) * u); }
      for (let k = 0; k < 7; k++) { const t = Math.pow(k / 6, 1.6), y = vy + (H - vy) * t, h = (8 + 50 * t) * u, w = (2 + 9 * t) * u;
        [vx - (W * .45) * t - 2 * u, vx + (W * .42) * t + 2 * u].forEach((x, j) => { o += `<ellipse cx="${f1(x)}" cy="${f1(y - h / 2)}" rx="${f1(w)}" ry="${f1(h / 2)}" fill="${j ? C.violet : '#5f7a63'}"/>`;
          for (let i = 0; i < 6; i++) o += dab(x + (r() - .5) * w, y - h * r(), (1.5 + 2 * t) * u, [C.sage, C.lilac][i % 2], (.5 + 1.2 * t) * u); }); }
      return svgWrap('tposter', W, H, o, 'xMidYMid slice'); },
    wpa2: (W, H) => { const C = { cream: '#f4e4c1', terra: '#c8553d', orange: '#e88d3a', teal: '#2a5d67', plum: '#6b4e71', sand: '#e9c46a', brown: '#3b2a26' };
      const u = Math.min(W, H) / 100; let o = '';
      [[C.plum, 0, .16], [C.terra, .16, .3], [C.orange, .3, .42], [C.sand, .42, .6]].forEach(([c, a, b]) => { o += rect(0, H * a, W, H * (b - a) + 1, c); });
      o += circ(W * .72, H * .4, 16 * u, C.cream); [.36, .42, .48].forEach(k => { o += rect(W * .72 - 16 * u, H * k, 32 * u, 1.4 * u, C.sand); });
      const gy = H * .62; o += rect(0, gy, W, H - gy, C.teal);
      o += rect(W * .08, gy - 30 * u, 1.6 * u, 30 * u, C.brown) + rect(W * .14, gy - 30 * u, 1.6 * u, 30 * u, C.brown) + rect(W * .05, gy - 42 * u, W * .12, 13 * u, C.brown) + P([[W * .05, gy - 42 * u], [W * .11, gy - 48 * u], [W * .17, gy - 42 * u]], C.brown);
      const house = (x, w, h, wall, roof) => rect(x, gy - h, w, h, wall) + P([[x - w * .08, gy - h], [x + w / 2, gy - h - w * .45], [x + w * 1.08, gy - h]], roof)
        + rect(x + w * .2, gy - h * .7, w * .2, h * .25, C.sand) + rect(x + w * .6, gy - h * .7, w * .2, h * .25, C.sand) + rect(x + w * .4, gy - h * .4, w * .2, h * .4, C.brown);
      o += house(W * .22, W * .18, 16 * u, C.cream, C.terra) + house(W * .44, W * .2, 20 * u, C.orange, C.brown) + house(W * .69, W * .16, 14 * u, C.cream, C.plum);
      [W * .9, W * .4].forEach(x => { o += rect(x - .8 * u, gy - 14 * u, 1.6 * u, 14 * u, C.brown) + circ(x, gy - 16 * u, 6 * u, '#1f4650'); });
      o += P([[W * .46, H], [W * .5, gy], [W * .54, gy], [W * .7, H]], C.sand); for (let y = gy + 6 * u; y < H; y += 9 * u) o += rect(W * .52 + (y - gy) * .1, y, 1.2 * u, 4 * u, C.cream);
      return svgWrap('tposter', W, H, o, 'xMidYMid slice'); },
  };
  // ---- The world list: order, fun name, look, movement and years. Pointillism opens the game; Bauhaus is the
  // menus' look only. Looks with a * id are copies of an approved look for a second world.
  const MUSEUM = [
    ['pointillism', 'pointillism', 'Sunday in the Park', 'Pointillism', '1884–1910'],
    ['impressionism', 'impression', 'Light on the Water', 'Impressionism', '1867–1886'],
    ['impressionism-2', 'impression*', 'Country Roads', 'Impressionism', '1870–1900'],
    ['post-imp', 'postimp', 'Starry Fields', 'Post-Impressionism', '1886–1905'],
    ['nabis', 'nabis', 'Quiet Rooms', 'The Nabis', '1888–1900'],
    ['belle-epoque', 'belle', 'Paris by Night', 'Belle Époque posters', '1880–1914'],
    ['posters2', 'nouveau', 'Swirls and Lilies', 'Art Nouveau posters', '1890–1910'],
    ['arts-crafts', 'morris', 'Garden Wallpaper', 'Arts and Crafts', '1860–1910'],
    ['expressionist', 'woodcut', 'Bold Colours', 'Expressionism', '1905–1925'],
    ['wpa-arts', 'wpa', 'Tonight at the Theatre', 'WPA posters', '1935–1943'],
    ['wpa-life', 'wpa*', 'Posters for Everyone', 'WPA posters', '1935–1943'],
    ['hudson-river', 'hudson', 'Into the Wilderness', 'Hudson River School', '1825–1875'],
    ['folk-art', 'folk', 'Country Fair', 'American folk art', '1750–1900'],
    ['quilts', 'quilt', 'Patchwork', 'American quilts', '1800–1930'],
    ['quilts-2', 'blanket', 'Blankets and Stars', 'Quilts and Navajo weaving', '1850–1920'],
    ['samplers', 'sampler', 'Cross-Stitch', 'Needlework samplers', '1700–1850'],
    ['nat-history', 'botanical', "The Botanist's Book", 'Botanical and bird plates', '1750–1900'],
    ['ukiyoe-landscapes', 'ukiyoe', 'The Floating World', 'Ukiyo-e', '1760–1860'],
    ['ukiyoe-nature', 'rinpa', 'Birds and Blossoms', 'Ukiyo-e birds and flowers', '1760–1860'],
    ['chinese-tex', 'dragonrobe', 'Dragon Robes', 'Chinese court textiles', '1644–1911'],
    ['blue-white', 'bluewhite', 'Willow Pattern', 'Blue-and-white porcelain', '1350–1800'],
    ['persian', 'persian', 'Kings and Gardens', 'Persian painting', '1300–1700'],
    ['mughal', 'mughal', "The Emperor's Album", 'Mughal painting', '1560–1720'],
    ['rajput', 'rajput', 'Painted Palaces', 'Rajput and Pahari painting', '1600–1850'],
    ['indian-tex', 'chintz', 'Tree of Life', 'Indian chintz and textiles', '1600–1850'],
    ['islamic-tile', 'tile', 'Blue Tiles', 'Islamic tile and ceramics', '1200–1700'],
    ['ottoman-tex', 'ottoman', 'Tulips and Carnations', 'Ottoman textiles', '1450–1700'],
    ['carpets', 'carpet', 'Flying Carpets', 'Carpets of Persia and the Caucasus', '1500–1900'],
    ['egypt', 'egypt', 'Tomb Painters', 'Egyptian tomb painting', '1550–1100 BCE'],
    ['greek-vases', 'greek', 'Olympic Games', 'Greek vase painting', '600–300 BCE'],
    ['coptic', 'coptic', 'Woven Birds', 'Coptic textiles', '300–800'],
    ['manuscripts', 'manuscript', 'Golden Letters', 'Illuminated manuscripts', '1100–1500'],
    ['stained-glass', 'glass', 'Cathedral Light', 'Gothic stained glass', '1150–1500'],
    ['tapestry', 'tapestry', 'A Thousand Flowers', 'Medieval tapestry', '1350–1550'],
    ['andean-tex', 'andeantex', 'Woven Mountains', 'Andean textiles', '200 BCE–1600'],
    ['andean-pot', 'andeanpot', 'Painted Pots', 'Andean painted pottery', '100 BCE–1500'],
  ];
  Object.keys(WORLD_THEME).forEach(k => { delete WORLD_THEME[k]; });
  MUSEUM.forEach(([key, look, name, movement, years], w) => {
    let id = look;
    if (look.endsWith('*')) { const src = look.slice(0, -1); id = src + '2'; addTheme(id, Object.assign({}, THEMES[src], { world: w }, SECOND_POSTER[id] ? { poster: SECOND_POSTER[id] } : {})); }
    THEMES[id].movement = movement; THEMES[id].years = years; WORLD_THEME[w] = id;
    if (WORLDS[w]) { WORLDS[w].name = name; WORLDS[w].museum = key; }
  });
  if (typeof window !== 'undefined') window.MUSEUM_WORLDS = MUSEUM;
}
