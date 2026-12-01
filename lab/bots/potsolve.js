require(process.argv[2]);
const GC = 6;
// A player that has to work within the tray: pots move one space at a time into free spaces,
// so a pot boxed in by others really is stuck until something moves.
function solve(lv) {
  T.startLevel(lv); T.hideOverlay();
  if (T.mode !== 'blocks') return null;
  const GR = T.GR;
  let drags = 0, steps = 0, t = 0;
  const live = () => T.pieces.filter(p => p.jar);
  const occ = ps => { const o = new Int16Array(GR * GC).fill(-1); ps.forEach((p, i) => p.cells.forEach(([a, b]) => { o[(p.r + a) * GC + p.c + b] = i; })); return o; };
  // best-first search over one-space moves of any pot, aiming pot ti at any of the columns in
  // goals (on the top edge). The guide: how far the pot is from a goal plus how many cells of
  // other pots sit in the way.
  function route(ps, ti, goals) {
    const n = ps.length, start = ps.map(p => [p.r, p.c]);
    const key = pos => { let k = ''; for (const [r, c] of pos) k += String.fromCharCode(48 + r * 8 + c); return k; };
    const h = pos => {
      const [r, c] = pos[ti]; let best = 1e9;
      const o = new Int16Array(GR * GC).fill(-1);
      pos.forEach(([rr, cc], i) => { if (i !== ti) ps[i].cells.forEach(([a, b]) => { o[(rr + a) * GC + cc + b] = i; }); });
      for (const tc of goals) {
        let block = 0;
        // cells the pot would cover sliding up from where it is, then across along the top
        ps[ti].cells.forEach(([a, b]) => {
          for (let y = 0; y <= r + a; y++) if (o[y * GC + c + b] >= 0) block++;
          for (let x = Math.min(c, tc) + b; x <= Math.max(c, tc) + b; x++) if (o[a * GC + x] >= 0) block++;
        });
        best = Math.min(best, r + Math.abs(c - tc) + block * 1.5);
      }
      return best;
    };
    const heap = [], push = (f, v) => { heap.push([f, v]); let i = heap.length - 1; while (i) { const p = (i - 1) >> 1; if (heap[p][0] <= heap[i][0]) break; [heap[p], heap[i]] = [heap[i], heap[p]]; i = p; } };
    const pop = () => { const top = heap[0], last = heap.pop(); if (heap.length) { heap[0] = last; let i = 0; for (;;) { const l = 2 * i + 1, r = l + 1; let m = i; if (l < heap.length && heap[l][0] < heap[m][0]) m = l; if (r < heap.length && heap[r][0] < heap[m][0]) m = r; if (m === i) break; [heap[m], heap[i]] = [heap[i], heap[m]]; i = m; } } return top[1]; };
    const seen = new Map([[key(start), null]]);
    push(h(start), { pos: start, g: 0 });
    while (heap.length) {
      const { pos, g } = pop();
      if (pos[ti][0] === 0 && goals.includes(pos[ti][1])) {
        const path = []; let k = key(pos);
        while (seen.get(k)) { const [prev, mv] = seen.get(k); path.unshift(mv); k = key(prev); }
        return path;
      }
      const o = new Int16Array(GR * GC).fill(-1);
      pos.forEach(([r, c], i) => ps[i].cells.forEach(([a, b]) => { o[(r + a) * GC + c + b] = i; }));
      for (let i = 0; i < n; i++) for (const [dr, dc] of [[-1, 0], [1, 0], [0, -1], [0, 1]]) {
        const [r, c] = pos[i];
        const ok = ps[i].cells.every(([a, b]) => { const rr = r + a + dr, cc = c + b + dc; if (rr < 0 || rr >= GR || cc < 0 || cc >= GC) return false; const v = o[rr * GC + cc]; return v < 0 || v === i; });
        if (!ok) continue;
        const np = pos.slice(); np[i] = [r + dr, c + dc];
        const k = key(np); if (seen.has(k)) continue;
        seen.set(k, [pos, [i, dr, dc]]);
        push((g + 1) * 0.4 + h(np) * 2, { pos: np, g: g + 1 });
        if (seen.size > 120000) return undefined;
      }
    }
    return undefined;
  }
  let lastPiece = -1, stuck = 0;
  while (!T.finishing && t < 60 * 1200) {
    const ps = live();
    // each pot and the columns where it would drink something right now
    const opts = [];
    ps.forEach((p, i) => {
      const w = Math.max(...p.cells.map(x => x[1])) + 1, cols = []; let bestN = 0;
      for (let c = 0; c + w <= GC; c++) { const sc = p.c; p.c = c; const n = T.reachCount(p, p.jar.c); p.c = sc; if (n > 0) { cols.push([n, c]); bestN = Math.max(bestN, n); } }
      if (cols.length) opts.push([bestN, i, cols.sort((a, b) => b[0] - a[0]).map(x => x[1])]);
    });
    opts.sort((a, b) => b[0] - a[0]);
    let moved = false;
    for (const [, i, goals] of opts) {
      if (ps[i].r === 0 && goals.includes(ps[i].c)) { moved = true; break; }
      const path = route(ps, i, goals.slice(0, 3));
      if (!path) continue;
      path.forEach(([k, dr, dc]) => { ps[k].r += dr; ps[k].c += dc; if (k !== lastPiece) { drags++; lastPiece = k; } steps++; });
      ps.forEach(p => { p.pr = p.r; p.pc = p.c; });
      moved = true; break;
    }
    if (!moved) { const rem = {}, where = {}; T.grains().forEach(g => { if (g.kd === 0) { rem[g.c] = (rem[g.c] || 0) + 1; where[g.c] = where[g.c] || []; if (where[g.c].length < 4) where[g.c].push(g.x + ',' + g.y + (g.pk ? 'pk' : '')); } });
      return { lv, ok: false, why: opts.length ? 'no pot could get where it needs to go' : 'no pot can reach its color', left: Math.round(100 * T.rem / 36864) + '%', rem, where, pots: live().map(p => p.jar.c + ':' + p.jar.got + '/' + p.jar.cap), bots: [0, 40, 96, 150, 191].map(x => T.bots()[x]), col161: (() => { const L = T.left(); const out = []; for (const e of L) { const [xy] = e.split(/[kc]/); const [x, y] = xy.split(',').map(Number); if (x === 161 && y > 110) out.push(e); } return out.slice(0, 30); })(), bot161: T.bots()[161], dbg: (() => { const p = live()[0]; const out = []; const w = Math.max(...p.cells.map(x => x[1])) + 1; for (let c = 0; c + w <= GC; c++) { const sc = p.c; p.c = c; out.push(c + ':' + T.colCount(p, p.jar.c) + ':' + JSON.stringify(T.spans(p))); p.c = sc; } return { cells: p.cells, out, bot0: T.bots().slice(0, 6), col0: T.left().filter(e => e.startsWith('0,')).slice(-6) }; })() }; }
    // let it drink until it stops finding sand
    const before = T.rem; let quiet = 0;
    while (quiet < 50 && !T.finishing) { const r0 = T.rem; T.tick(1 / 60); t++; quiet = T.rem < r0 ? 0 : quiet + 1; }
    if (T.rem >= before) { if (++stuck > 30) { const ps2 = live(); const top = ps2.filter(p => p.r === 0).map(p => ({ c: p.jar.c, at: p.c, cells: JSON.stringify(p.cells), got: p.jar.got + '/' + p.jar.cap, reach: T.reachCount(p, p.jar.c), spans: JSON.stringify(T.spans(p)) }));
      const bottoms = []; for (let x = 0; x < 192; x += 16) { const b = T.bottom(x); bottoms.push(x + ':' + (b ? b.kd + '/' + b.c + (b.pk ? 'pk' : '') : '-')); }
      return { lv, ok: false, why: 'drinking stalled', left: Math.round(100 * T.rem / 36864) + '%', top, bottoms, opts: opts.slice(0, 4) }; } } else stuck = 0;
  }
  for (let k = 0; k < 400 && !T.overlayOn; k++) T.tick(1 / 60);
  return { lv, ok: T.finishing, drags, par3: T.parMoves, secs: Math.round(t / 60) };
}
const r = solve(+process.argv[3]); if (r) console.log(JSON.stringify(r));
