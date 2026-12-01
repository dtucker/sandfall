// Unified level bots for the quality scores (Q1). One interface for every main mode:
//
//   play(n, strategy, { seed }) -> { won, moves, decisions:[{t, options, useful, chosen}], idleTicks, totalTicks,
//                                    undos, stuckAt, waste, shuffle, steps }
//   strategies: 'search'  best play: ranked options, a short look-ahead, and backtracking when a line stalls
//               'greedy'  the move that drains the most right now; never looks back
//               'random'  seeded random choice among the moves that drain something (a player who sees where the
//                         colours are but doesn't plan)
//
// Belt: a move sends the front jar of one line. Any order can finish a belt level (unlucky jars come back round),
// so here the strategies differ in how many sends and how much time they need.
// Slide and blocks: a move takes one pot to a spot on the top edge, by a route of one-cell moves into free cells
// (a subset of what a real drag can do, so a win here is a real win). Then the sand drains until it goes quiet.
//
// Bonus levels (pour, tilt) aren't played here; score.js gives them their own simpler score.
const H = require('./harness');
const { T, Q } = H;
const TICK = 1 / 60;
const DECIDE_EVERY = 15;      // a player acts at most every quarter second
const QUIET = 50;             // a tray drink is over after this many ticks with nothing drained
let MAX_TICKS = 60 * 1500;     // 25 minutes of game time (play() can lower it)

function rng(seed) { let s = seed >>> 0; return () => { s = (s + 0x6D2B79F5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }

// Grains of colour c at the very bottom of each column (what a jar could start drinking now).
function bottomCounts() {
  const cnt = {};
  for (let x = 0; x < Q.GW; x++) { const b = T.bottom(x); if (b && b.kd === 0) cnt[b.c] = (cnt[b.c] || 0) + 1; }
  return cnt;
}

// ---------------- belt ----------------
function playBelt(n, strategy, seed) {
  const R = rng(seed * 7 + 1);
  const out = { won: false, moves: 0, decisions: [], idleTicks: 0, totalTicks: 0, undos: 0, stuckAt: null, waste: 0, shuffle: 0, steps: 0 };
  const jarCount = Q.queues.reduce((a, q) => a + q.length, 0);
  const sent = new Map(); // how often each jar has been sent (a jar that keeps coming back is worth less)
  let t = 0;
  for (; t < MAX_TICKS && !Q.finishing; t++) {
    const room = Q.belt.length + Q.pending.length < Q.N;
    let acted = false;
    if (t % DECIDE_EVERY === 0) {
      const bc = bottomCounts(), ex = T.exposed();
      const fronts = Q.queues.map((q, i) => q.length ? i : -1).filter(i => i >= 0);
      const useful = fronts.filter(i => { const c = Q.queues[i][0].c; return c < 0 ? ex.size > 0 : ex.has(c); });
      const onBelt = Q.belt.length + Q.pending.length;
      if (room && fronts.length) {
        let pick = -1;
        if (useful.length) {
          if (strategy === 'random') pick = useful[(R() * useful.length) | 0];
          else {
            const val = i => { const q = Q.queues[i], c = q[0].c, now = (c < 0 ? 40 : (bc[c] || 0)) / (1 + 2 * (sent.get(q[0]) || 0));
              if (strategy === 'greedy') return now;
              // search: also value what sending this jar uncovers in its line, and avoid doubling a colour already riding
              const nx = q[1], next = nx ? (nx.c < 0 ? 20 : (bc[nx.c] || 0)) : 0;
              const riding = Q.belt.concat(Q.pending).filter(j => j.c === c).length;
              return now * (1 - 0.3 * Math.min(2, riding)) + 0.5 * next; };
            pick = useful.reduce((b, i) => val(i) > val(b) ? i : b, useful[0]);
          }
        } else if (onBelt < Math.min(2, Q.N)) {
          // nothing matches the bottom: cycle a jar so a line moves. Search digs the line with a useful colour
          // nearest its front; greedy takes turns between lines; random sends anything.
          if (strategy === 'random') pick = fronts[(R() * fronts.length) | 0];
          else if (strategy === 'greedy') pick = fronts[out.moves % fronts.length];
          else { const depth = i => { const k = Q.queues[i].findIndex(j => j.c < 0 || ex.has(j.c)); return k < 0 ? 99 : k; };
            pick = fronts.reduce((b, i) => depth(i) < depth(b) ? i : b, fronts[0]); }
        }
        if (pick >= 0) {
          const colours = new Set(useful.map(i => Q.queues[i][0].c));
          out.decisions.push({ t, options: fronts.length, useful: colours.size, chosen: pick });
          const jar = Q.queues[pick][0]; sent.set(jar, (sent.get(jar) || 0) + 1);
          T.place(pick); out.moves++; acted = true;
        }
      }
      if (!acted && !(room && useful.length)) out.idleTicks += DECIDE_EVERY;
    }
    T.tick(TICK);
  }
  out.totalTicks = t; out.won = !!Q.finishing;
  out.waste = Math.max(0, out.moves - jarCount); out.steps = out.moves;
  if (!out.won) out.stuckAt = Math.round(100 * (1 - Q.rem / Q.totalGrains)) + '%';
  return out;
}

// ---------------- trays (slide, blocks) ----------------
const live = () => Q.pieces.filter(p => p.jar);
const widthOf = p => Math.max(...p.cells.map(x => x[1])) + 1;
// Every (pot, top-edge column) that would drink its own colour right now, with how much it would reach.
function trayOptions() {
  const opts = [];
  Q.pieces.forEach((p, i) => {
    if (!p.jar) return;
    for (let c = 0; c + widthOf(p) <= Q.GC; c++) {
      const sr = p.r, sc = p.c; p.r = 0; p.c = c; const n = T.reachCount(p, p.jar.c); p.r = sr; p.c = sc;
      if (n > 0) opts.push({ i, c, n, col: p.jar.c, here: Math.abs(p.r) < 0.02 && Math.abs(p.c - c) < 0.02 });
    }
  });
  return opts;
}
// Best-first search over one-cell moves of any piece (pots and blocks), bringing piece ti to row 0, column tc.
// Returns the list of moves [piece, dr, dc], or null.
function route(ti, tc, limit = 40000) {
  const ps = Q.pieces, GR = Q.GR, GC = Q.GC, n = ps.length;
  const start = ps.map(p => [Math.round(p.r), Math.round(p.c)]);
  const key = pos => { let k = ''; for (const [r, c] of pos) k += String.fromCharCode(48 + r * 8 + c); return k; };
  const occOf = (pos, skip) => { const o = new Int16Array(GR * GC).fill(-1); pos.forEach(([r, c], i) => { if (i !== skip) ps[i].cells.forEach(([a, b]) => { o[(r + a) * GC + c + b] = i; }); }); return o; };
  const h = pos => {
    const [r, c] = pos[ti], o = occOf(pos, ti); let block = 0;
    ps[ti].cells.forEach(([a, b]) => {
      for (let y = 0; y <= r + a; y++) if (o[y * GC + c + b] >= 0) block++;
      for (let x = Math.min(c, tc) + b; x <= Math.max(c, tc) + b; x++) if (o[a * GC + x] >= 0) block++;
    });
    return r + Math.abs(c - tc) + block * 1.5;
  };
  const heap = [];
  const push = (f, v) => { heap.push([f, v]); let i = heap.length - 1; while (i) { const p = (i - 1) >> 1; if (heap[p][0] <= heap[i][0]) break; [heap[p], heap[i]] = [heap[i], heap[p]]; i = p; } };
  const pop = () => { const top = heap[0], last = heap.pop(); if (heap.length) { heap[0] = last; let i = 0; for (;;) { const l = 2 * i + 1, r = l + 1; let m = i; if (l < heap.length && heap[l][0] < heap[m][0]) m = l; if (r < heap.length && heap[r][0] < heap[m][0]) m = r; if (m === i) break; [heap[m], heap[i]] = [heap[i], heap[m]]; i = m; } } return top[1]; };
  const seen = new Map([[key(start), null]]);
  push(h(start), { pos: start, g: 0 });
  while (heap.length) {
    const { pos, g } = pop();
    if (pos[ti][0] === 0 && pos[ti][1] === tc) {
      const path = []; let k = key(pos);
      while (seen.get(k)) { const [prev, mv] = seen.get(k); path.unshift(mv); k = key(prev); }
      return path;
    }
    const o = occOf(pos, -1);
    for (let i = 0; i < n; i++) for (const [dr, dc] of [[-1, 0], [1, 0], [0, -1], [0, 1]]) {
      const [r, c] = pos[i];
      const ok = ps[i].cells.every(([a, b]) => { const rr = r + a + dr, cc = c + b + dc; if (rr < 0 || rr >= GR || cc < 0 || cc >= GC) return false; const v = o[rr * GC + cc]; return v < 0 || v === i; });
      if (!ok) continue;
      const np = pos.slice(); np[i] = [r + dr, c + dc];
      const k = key(np); if (seen.has(k)) continue;
      seen.set(k, [pos, [i, dr, dc]]);
      push((g + 1) * 0.4 + h(np) * 2, { pos: np, g: g + 1 });
      if (seen.size > limit) return null;
    }
  }
  return null;
}
function applyRoute(path) {
  const ps = Q.pieces;
  path.forEach(([k, dr, dc]) => { ps[k].r += dr; ps[k].c += dc; });
  ps.forEach(p => { p.r = Math.round(p.r); p.c = Math.round(p.c); p.pr = p.r; p.pc = p.c; });
  Q.sandHeld = false;
}
// Let the sand drain until nothing has drained for QUIET ticks. Returns [ticks, idleTicks]: idle means no
// other useful move was on offer while the player watched.
function drain(out) {
  let quiet = 0, t = 0, idle = 0;
  while (quiet < QUIET && !Q.finishing && out.totalTicks + t < MAX_TICKS) {
    const r0 = Q.rem; T.tick(TICK); t++;
    quiet = Q.rem < r0 ? 0 : quiet + 1;
    if (t % 60 === 0 && !trayOptions().some(o => !o.here)) idle += 60;
  }
  if (Q.finishing) for (let k = 0; k < 120; k++) T.tick(TICK);
  out.totalTicks += t; out.idleTicks += idle;
}

function playTray(n, strategy, seed) {
  const R = rng(seed * 7 + 3);
  const out = { won: false, moves: 0, decisions: [], idleTicks: 0, totalTicks: 0, undos: 0, stuckAt: null, waste: 0, shuffle: 0, steps: 0 };
  const stack = []; // search: [snapshot, remaining ranked options, out-copy]
  let stalls = 0, backtracks = 0;
  const rank = opts => {
    if (strategy === 'random') { const o = opts.slice(); for (let i = o.length - 1; i > 0; i--) { const j = (R() * (i + 1)) | 0; [o[i], o[j]] = [o[j], o[i]]; } return o; }
    // greedy and search: most sand first; search breaks near-ties by how little else would have to move
    const key = o => strategy === 'search' ? o.n - 3 * Math.abs(Q.pieces[o.i].r) - Math.abs(Q.pieces[o.i].c - o.c) : o.n;
    return opts.slice().sort((a, b) => key(b) - key(a));
  };
  while (!Q.finishing && out.totalTicks < MAX_TICKS) {
    const all = trayOptions(), opts = all.filter(o => !o.here);
    let ranked = rank(opts), done = false;
    const tryList = list => {
      for (let k = 0; k < list.length; k++) {
        const o = list[k], path = route(o.i, o.c);
        if (!path || !path.length) continue;
        if (strategy === 'search') stack.push({ snap: T.snapshot(), rest: list.slice(k + 1), out: JSON.stringify(out), rs: null });
        out.decisions.push({ t: out.totalTicks, options: opts.length, useful: (() => { const mx = Math.max(...opts.map(x => x.n)); return new Set(opts.filter(x => x.n >= 0.25 * mx).map(x => x.col)).size; })(), chosen: k });
        out.moves++; out.steps += path.length; out.shuffle += path.filter(m => m[0] !== o.i).length;
        applyRoute(path);
        return true;
      }
      return false;
    };
    done = tryList(ranked);
    if (!done && all.length) { drain(out); if (trayOptions().filter(o => !o.here).length || Q.finishing) continue; }
    if (done) {
      const r0 = Q.rem; drain(out);
      if (Q.rem < r0) { stalls = 0; continue; }
      if (++stalls < 4) continue;
    }
    // stuck: the search player backs up and tries the next idea; the others give up
    if (strategy !== 'search' || !stack.length || backtracks >= 25) break;
    let resumed = false;
    while (stack.length && !resumed) {
      const fr = stack.pop();
      if (!fr.rest.length) continue;
      Object.assign(out, JSON.parse(fr.out)); out.undos++; backtracks++;
      Q.restore(fr.snap); Q.sandHeld = false; stalls = 0;
      resumed = tryList(fr.rest);
      if (resumed) drain(out);
    }
    if (!resumed) break;
  }
  // Still sand left that no snapped spot reaches? A player can also hold a pot between two spots on the top edge
  // (jars drink while being dragged). Try that, and count it: a level that needs it is a fix candidate.
  // Park: the last few grains of a colour fly into a pot of that colour waiting on the top edge (sweepScraps),
  // wherever it sits. So put one pot of every colour still in the picture on the top edge.
  out.park = 0;
  for (let pass = 0; pass < 2 && !Q.finishing && out.totalTicks < MAX_TICKS; pass++) {
    const left = new Set(); Q.remC.forEach((v, c) => { if (v > 0) left.add(c); });
    let moved = false;
    for (const c of left) {
      if (Q.pieces.some(p => p.jar && p.jar.c === c && Math.abs(p.r) < 0.02)) continue;
      const i = Q.pieces.findIndex(p => p.jar && p.jar.c === c); if (i < 0) continue;
      for (let col = 0; col + widthOf(Q.pieces[i]) <= Q.GC; col++) { const path = route(i, col); if (path && path.length) { applyRoute(path); out.moves++; out.park++; out.steps += path.length; moved = true; break; } }
    }
    if (!moved) break;
    drain(out);
  }
  out.hold = 0;
  if (!Q.finishing && out.totalTicks < MAX_TICKS) out.stuckSnapped = Math.round(100 * (1 - Q.rem / Q.totalGrains)) + '%';
  while (!Q.finishing && out.totalTicks < MAX_TICKS && out.hold < 12) {
    let best = null;
    Q.pieces.forEach(p => { if (!p.jar) return; for (let c = 0; c + widthOf(p) <= Q.GC + 1e-9; c += 0.25) {
      const sr = p.r, sc = p.c; p.r = 0; p.c = c; const n = T.reachCount(p, p.jar.c); p.r = sr; p.c = sc;
      if (n > 0 && (!best || n > best.n)) best = { p, c, n }; } });
    if (!best) break;
    Q.pieces.forEach(p => { if (p !== best.p && Math.abs(p.r) < 0.02) p.r = 0.5; });  // out of the way (modelled, not routed)
    best.p.r = 0; best.p.c = best.c; Q.sandHeld = false; out.hold++;
    const r0 = Q.rem; drain(out); if (Q.rem >= r0) break;
  }
  out.won = !!Q.finishing;
  if (!out.won) out.stuckAt = Math.round(100 * (1 - Q.rem / Q.totalGrains)) + '%';
  return out;
}

function play(n, strategy = 'search', { seed = 1, maxTicks = 60 * 1500 } = {}) {
  MAX_TICKS = maxTicks;
  H.seed(seed * 1000003 + n);
  T.startLevel(n); T.hideOverlay();
  const mode = Q.mode;
  if (mode === 'belt') return { mode, ...playBelt(n, strategy, seed) };
  return { mode, ...playTray(n, strategy, seed) };
}
module.exports = { play, trayOptions, route };

if (require.main === module) {
  const [strat = 'search', ...lvs] = process.argv.slice(2);
  for (const n of lvs.map(Number)) {
    const t0 = Date.now(), r = play(n, strat);
    const { decisions, ...rest } = r;
    console.log(n, T.levelMode(n), JSON.stringify(rest), 'dec', decisions.length, 'ms', Date.now() - t0);
  }
}
