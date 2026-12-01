// Raw looks metrics for every level's starting picture (Q1). Writes out/looks.jsonl, one line per level.
//   node quality/looks.js
// Metrics (see docs/LEVEL-QUALITY.md; score.js turns them into the 0-100 looks score):
//   specks     cells in 1-3 cell islands of a colour, per 1,000 cells
//   subject    share of the frame not in the background colour (the colour that owns most of the border)
//   shape      outline of the largest subject piece: perimeter / sqrt(area) (a disc is 3.5; ragged blobs go far higher)
//   minShare / maxShare   smallest and largest colour share
//   lowPairs   share of colour-boundary length between touching colours closer than CIEDE2000 12
//   minDE      smallest CIEDE2000 between two touching colours
//   jaggies    share of cells a 3x3 majority filter would change (ragged edges and stair noise), specks excluded
//   paletteOff mean CIEDE2000 from each colour to the nearest colour used by the other pictures in its world
//   jarMinDE   smallest CIEDE2000 between two jar colours on the board (hard to tell apart in the tray)
//   hash       64-bit perceptual hash (8x8 block luminance, as hex)
//   thumb      12x12 mean-Lab thumbnail; score.js finds near-repeat pictures from it
const fs = require('fs'), path = require('path');
const H = require('./harness'), { Q, T } = H;

const hexRgb = h => { const v = parseInt(h.slice(1), 16); return [(v >> 16) & 255, (v >> 8) & 255, v & 255]; };
function lab([r, g, b]) {
  const f = v => { v /= 255; return v > 0.04045 ? ((v + 0.055) / 1.055) ** 2.4 : v / 12.92; };
  const R = f(r), G = f(g), B = f(b);
  let x = (R * 0.4124 + G * 0.3576 + B * 0.1805) / 0.95047, y = R * 0.2126 + G * 0.7152 + B * 0.0722, z = (R * 0.0193 + G * 0.1192 + B * 0.9505) / 1.08883;
  const k = v => v > 0.008856 ? Math.cbrt(v) : 7.787 * v + 16 / 116;
  x = k(x); y = k(y); z = k(z);
  return [116 * y - 16, 500 * (x - y), 200 * (y - z)];
}
// CIEDE2000 colour difference
function de2000([L1, a1, b1], [L2, a2, b2]) {
  const rad = Math.PI / 180, C1 = Math.hypot(a1, b1), C2 = Math.hypot(a2, b2), Cm = (C1 + C2) / 2;
  const G = 0.5 * (1 - Math.sqrt(Cm ** 7 / (Cm ** 7 + 25 ** 7)));
  const a1p = a1 * (1 + G), a2p = a2 * (1 + G), C1p = Math.hypot(a1p, b1), C2p = Math.hypot(a2p, b2);
  const h = (b, a) => { if (!a && !b) return 0; const v = Math.atan2(b, a) / rad; return v < 0 ? v + 360 : v; };
  const h1 = h(b1, a1p), h2 = h(b2, a2p);
  const dL = L2 - L1, dC = C2p - C1p;
  let dh = 0; if (C1p * C2p) { dh = h2 - h1; if (dh > 180) dh -= 360; else if (dh < -180) dh += 360; }
  const dH = 2 * Math.sqrt(C1p * C2p) * Math.sin(dh * rad / 2);
  const Lm = (L1 + L2) / 2, Cpm = (C1p + C2p) / 2;
  let hm = h1 + h2; if (C1p * C2p) { if (Math.abs(h1 - h2) > 180) hm += h1 + h2 < 360 ? 360 : -360; hm /= 2; }
  const Tt = 1 - 0.17 * Math.cos((hm - 30) * rad) + 0.24 * Math.cos(2 * hm * rad) + 0.32 * Math.cos((3 * hm + 6) * rad) - 0.2 * Math.cos((4 * hm - 63) * rad);
  const dTh = 30 * Math.exp(-(((hm - 275) / 25) ** 2)), Rc = 2 * Math.sqrt(Cpm ** 7 / (Cpm ** 7 + 25 ** 7));
  const SL = 1 + 0.015 * (Lm - 50) ** 2 / Math.sqrt(20 + (Lm - 50) ** 2), SC = 1 + 0.045 * Cpm, SH = 1 + 0.015 * Cpm * Tt;
  const RT = -Math.sin(2 * dTh * rad) * Rc;
  return Math.sqrt((dL / SL) ** 2 + (dC / SC) ** 2 + (dH / SH) ** 2 + RT * (dC / SC) * (dH / SH));
}

// The picture a level starts with: main levels and tilt use the level art; pour uses its generated scene.
function pictureOf(n) {
  const a = T.levelMode(n) === 'pour' ? Q.labPictureFor(Q.mapLabDef(n)) : Q.artFor(n);
  const W = a.rows[0].length, Hh = a.rows.length, g = new Int8Array(W * Hh);
  for (let y = 0; y < Hh; y++) for (let x = 0; x < W; x++) g[y * W + x] = a.idx[a.rows[y][x]];
  return { W, H: Hh, g, cols: a.keys.map(k => hexRgb(a.pal[k])), name: a.name };
}

function metrics(p) {
  const { W, H: Hh, g, cols } = p, N = W * Hh, K = cols.length;
  const labs = cols.map(lab);
  // colour shares
  const cnt = new Array(K).fill(0); for (let i = 0; i < N; i++) cnt[g[i]]++;
  const present = cnt.map((v, k) => v ? k : -1).filter(k => k >= 0), shares = present.map(k => cnt[k] / N);
  // connected pieces (4-way) per colour
  const comp = new Int32Array(N).fill(-1), sizes = [], ccol = []; const stack = [];
  for (let i = 0; i < N; i++) {
    if (comp[i] >= 0) continue;
    const id = sizes.length; let s = 0; comp[i] = id; stack.push(i);
    while (stack.length) { const j = stack.pop(); s++; const x = j % W, y = (j / W) | 0;
      for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const xx = x + dx, yy = y + dy; if (xx < 0 || yy < 0 || xx >= W || yy >= Hh) continue; const k = yy * W + xx; if (comp[k] < 0 && g[k] === g[i]) { comp[k] = id; stack.push(k); } } }
    sizes.push(s); ccol.push(g[i]);
  }
  let speckCells = 0; for (let i = 0; i < N; i++) if (sizes[comp[i]] <= 3) speckCells++;
  // background: the colour owning most of the border
  const border = new Array(K).fill(0);
  for (let x = 0; x < W; x++) { border[g[x]]++; border[g[(Hh - 1) * W + x]]++; }
  for (let y = 0; y < Hh; y++) { border[g[y * W]]++; border[g[y * W + W - 1]]++; }
  const bg = border.indexOf(Math.max(...border));
  const subject = 1 - cnt[bg] / N;
  // largest subject piece: everything not background, 4-connected
  const sub = new Int32Array(N).fill(-1); let best = 0, bestId = -1, sid = 0;
  for (let i = 0; i < N; i++) {
    if (g[i] === bg || sub[i] >= 0) continue;
    let s = 0; sub[i] = sid; stack.push(i);
    while (stack.length) { const j = stack.pop(); s++; const x = j % W, y = (j / W) | 0;
      for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const xx = x + dx, yy = y + dy; if (xx < 0 || yy < 0 || xx >= W || yy >= Hh) continue; const k = yy * W + xx; if (sub[k] < 0 && g[k] !== bg) { sub[k] = sid; stack.push(k); } } }
    if (s > best) { best = s; bestId = sid; } sid++;
  }
  let perim = 0;
  for (let i = 0; i < N; i++) if (sub[i] === bestId) { const x = i % W, y = (i / W) | 0;
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const xx = x + dx, yy = y + dy; if (xx < 0 || yy < 0 || xx >= W || yy >= Hh || sub[yy * W + xx] !== bestId) perim++; } }
  // perimeter in cells is longer than a true outline by about 4/pi for curves; keep it raw, it's only compared
  const shape = best ? perim / Math.sqrt(best) : 99, mainPiece = best / N;
  // touching colour pairs, by boundary length
  const pair = {}; let edges = 0;
  for (let y = 0; y < Hh; y++) for (let x = 0; x < W; x++) { const a = g[y * W + x];
    if (x + 1 < W) { const b = g[y * W + x + 1]; if (a !== b) { const k = a < b ? a + ',' + b : b + ',' + a; pair[k] = (pair[k] || 0) + 1; edges++; } }
    if (y + 1 < Hh) { const b = g[(y + 1) * W + x]; if (a !== b) { const k = a < b ? a + ',' + b : b + ',' + a; pair[k] = (pair[k] || 0) + 1; edges++; } } }
  let low = 0, minDE = 100;
  for (const [k, v] of Object.entries(pair)) { const [a, b] = k.split(',').map(Number); const d = de2000(labs[a], labs[b]); if (v > 20) minDE = Math.min(minDE, d); if (d < 12) low += v; }
  // jaggies: cells a 3x3 majority filter would change, not counting specks
  let jag = 0;
  for (let y = 1; y < Hh - 1; y++) for (let x = 1; x < W - 1; x++) {
    const i = y * W + x; if (sizes[comp[i]] <= 3) continue;
    const c = new Map(); for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) { const v = g[i + dy * W + dx]; c.set(v, (c.get(v) || 0) + 1); }
    let mv = g[i], mc = 0; for (const [v, n] of c) if (n > mc) { mc = n; mv = v; }
    if (mv !== g[i] && mc >= 5) jag++;
  }
  // perceptual hash: 8x8 block luminance against the median
  const lum = new Float64Array(64);
  for (let y = 0; y < Hh; y++) for (let x = 0; x < W; x++) { const [L] = labs[g[y * W + x]]; lum[((y * 8 / Hh) | 0) * 8 + ((x * 8 / W) | 0)] += L; }
  // 12x12 colour thumbnail (mean Lab per block) for near-repeat checks
  const th = new Float64Array(12 * 12 * 3), tc = new Float64Array(144);
  for (let y = 0; y < Hh; y++) for (let x = 0; x < W; x++) { const b = ((y * 12 / Hh) | 0) * 12 + ((x * 12 / W) | 0), c = labs[g[y * W + x]]; th[b * 3] += c[0]; th[b * 3 + 1] += c[1]; th[b * 3 + 2] += c[2]; tc[b]++; }
  const thumb = Array.from(th, (v, i) => Math.round(v / tc[(i / 3) | 0]));
  const med = Array.from(lum).sort((a, b) => a - b)[32]; let hash = 0n;
  for (let i = 0; i < 64; i++) if (lum[i] > med) hash |= 1n << BigInt(i);
  return { W, colours: present.length, specks: +(1000 * speckCells / N).toFixed(2), subject: +subject.toFixed(3), mainPiece: +mainPiece.toFixed(3),
    shape: +shape.toFixed(2), minShare: +Math.min(...shares).toFixed(4), maxShare: +Math.max(...shares).toFixed(4),
    lowPairs: +(edges ? low / edges : 0).toFixed(3), minDE: +minDE.toFixed(1), jaggies: +(1000 * jag / N).toFixed(2),
    hash: hash.toString(16).padStart(16, '0'), thumb, labs: present.map(k => labs[k].map(v => +v.toFixed(1))) };
}

function jarMinDE(n) {
  if (T.levelMode(n) === 'pour' || T.levelMode(n) === 'tilt') return null;
  T.startLevel(n); T.hideOverlay();
  const jars = Q.mode === 'belt' ? Q.queues.flat() : Q.pieces.filter(p => p.jar).map(p => p.jar);
  const cs = [...new Set(jars.map(j => j.c).filter(c => c >= 0))].map(c => lab(hexRgb(Q.art.base[c])));
  let m = 100; for (let i = 0; i < cs.length; i++) for (let j = i + 1; j < cs.length; j++) m = Math.min(m, de2000(cs[i], cs[j]));
  return +m.toFixed(1);
}

if (require.main === module) {
  const out = path.join(__dirname, 'out'); fs.mkdirSync(out, { recursive: true });
  const rows = [];
  for (let n = 0; n < T.LEVEL_COUNT; n++) {
    const p = pictureOf(n), m = metrics(p);
    rows.push({ n, lm: T.levelMode(n), name: p.name, ...m, jarMinDE: jarMinDE(n) });
  }
  // palette fit: distance from each colour to the nearest colour in the other pictures of the same world
  for (const r of rows) {
    const w = Math.floor(r.n / Q.PER_WORLD), others = rows.filter(o => Math.floor(o.n / Q.PER_WORLD) === w && o.n !== r.n && o.lm !== 'pour').flatMap(o => o.labs);
    const d = r.labs.map(c => Math.min(...others.map(o => de2000(c, o))));
    r.paletteOff = +(d.reduce((a, b) => a + b, 0) / d.length).toFixed(2);
  }
  fs.writeFileSync(path.join(out, 'looks.jsonl'), rows.map(r => { const { labs, ...rest } = r; return JSON.stringify(rest); }).join('\n') + '\n');
  console.log('looks', rows.length);
}
module.exports = { pictureOf, metrics, de2000, lab, hexRgb };
