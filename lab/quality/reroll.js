// Q3: re-roll weak puzzles. For each level, try salts 0..K (belt/slide: LEVEL_SALT, blocks: BLOCK_SALT), play each
// with the same bots as the scores (search, greedy, random), and score the fun parts that don't depend on the rest
// of the world (choices, thinking, aha, pace, busywork, colour: weights as score.js). Salt 0 is today's puzzle.
//   node quality/reroll.js <K> <n> [n ...]   (from lab/, after finish.sh + quality/mkq.py)  -> out/reroll.jsonl
//   env SALT_FROM=s starts at salt s (CI: .github/workflows/reroll.yml runs one salt per job)
// A new salt is kept only if search still wins and its fun beats today's by 8+ points (quality/pickroll.py).
const fs = require('fs'), path = require('path');
const { play } = require('./play');
const { T, Q } = require('./harness');
const [K, ...levels] = process.argv.slice(2).map(Number);
const file = path.join(__dirname, 'out', 'reroll.jsonl');
// resumable: (level, salt) pairs already in the file are skipped
const have = new Set(fs.existsSync(file) ? fs.readFileSync(file, 'utf8').split('\n').filter(Boolean).map(l => { const r = JSON.parse(l); return r.n + ':' + r.salt; }) : []);
const clamp = v => Math.max(0, Math.min(1, v)), lin = (v, bad, good) => clamp((v - bad) / (good - bad));
const band = (v, bad0, good0, good1, bad1) => v < good0 ? lin(v, bad0, good0) : v > good1 ? lin(v, bad1, good1) : 1;
const W = { choices: 20, thinking: 20, aha: 10, pace: 15, busywork: 10, colour: 5 };
const m = a => a.length ? a.reduce((x, y) => x + y, 0) / a.length : 0;
const sum = r => ({ ...r, dN: r.decisions.length, dUse: m(r.decisions.map(x => x.useful)), dRail: r.decisions.filter(x => x.useful <= 1).length });

function fun(mode, S, G, R) {
  const f = {};
  const rail = S.dN ? S.dRail / S.dN : 1;
  f.choices = 0.6 * band(S.dUse, 1, 2, 4, 8) + 0.4 * (1 - rail);
  const rGap = R.won ? R.totalTicks / Math.max(1, S.totalTicks) - 1 : 1.5;
  const gGap = G.won ? G.moves / Math.max(1, S.moves) - 1 : 1;
  f.thinking = 0.7 * lin(rGap, 0, 0.6) + 0.3 * (G.won ? lin(gGap, -0.05, 0.15) : 0.6);
  f.aha = !G.won && S.won ? 1 : gGap >= 0.25 ? 0.8 : gGap >= 0.1 ? 0.5 : S.undos ? 0.4 : 0;
  f.pace = mode === 'belt' ? lin(S.idleTicks / Math.max(1, S.totalTicks), 0.95, 0.6) : lin(S.totalTicks / 60 / Math.max(1, S.moves), 25, 5);
  const busy = mode === 'belt' ? S.waste / Math.max(1, S.moves) : S.shuffle / Math.max(1, S.steps);
  f.busywork = lin(busy, 0.5, 0.2);
  const sand = Q.colTotal.filter(v => v), share = Math.min(...sand) / Q.totalGrains;
  f.colour = 0.6 * (sand.length >= 4 && sand.length <= 6 ? 1 : sand.length === 3 ? 0.3 : 0.8) + 0.4 * lin(share, 0.005, 0.02);
  const tot = Object.keys(W).reduce((s, k) => s + W[k] * f[k], 0) / Object.values(W).reduce((a, b) => a + b, 0);
  return { score: Math.round(100 * tot), parts: Object.fromEntries(Object.entries(f).map(([k, v]) => [k, +v.toFixed(2)])) };
}

for (const n of levels) {
  const mode = T.levelMode(n), table = mode === 'blocks' ? Q.BLOCK_SALT : Q.LEVEL_SALT, was = table[n];
  for (let salt = +(process.env.SALT_FROM || 0); salt <= K; salt++) {
    if (have.has(n + ':' + salt)) continue;
    if (salt) table[n] = salt; else delete table[n];
    const t0 = Date.now(), rec = { n, mode, salt };
    try {
      const s = play(n, 'search', { maxTicks: 60 * 600 }), cap = Math.min(60 * 600, Math.max(60 * 120, s.totalTicks * 2));
      const S = sum(s), G = sum(play(n, 'greedy', { maxTicks: cap })), R = sum(play(n, 'random', { seed: 2, maxTicks: cap }));
      T.startLevel(n);
      Object.assign(rec, { won: S.won, moves: S.moves, gWon: G.won, rWon: R.won, colours: Q.colTotal.filter(v => v).length, ...fun(mode, S, G, R) });
    } catch (e) { rec.error = String(e).slice(0, 200); }
    rec.ms = Date.now() - t0;
    fs.appendFileSync(file, JSON.stringify(rec) + '\n');
  }
  if (was === undefined) delete table[n]; else table[n] = was;
  console.log('done', n);
}
