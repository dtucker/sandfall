// Plays every main-mode level with each strategy and appends one JSON line per level to out/play.<shard>.jsonl.
// Resumable: levels already in the file are skipped.   node quality/run.js <shard> <shards> [from] [to]
const fs = require('fs'), path = require('path');
const { play } = require('./play');
const { T, Q } = require('./harness');
const [shard = 0, shards = 1, from = 0, to = 2556] = process.argv.slice(2).map(Number);
const out = path.join(__dirname, 'out'); fs.mkdirSync(out, { recursive: true });
const file = path.join(out, `play.${shard}.jsonl`);
const done = new Set(fs.existsSync(file) ? fs.readFileSync(file, 'utf8').split('\n').filter(Boolean).map(l => JSON.parse(l).n) : []);
const sum = r => {
  const d = r.decisions, m = a => a.length ? a.reduce((x, y) => x + y, 0) / a.length : 0;
  const { decisions, ...rest } = r;
  return { ...rest, dN: d.length, dOpt: +m(d.map(x => x.options)).toFixed(2), dUse: +m(d.map(x => x.useful)).toFixed(2),
    dRail: d.filter(x => x.useful <= 1).length, dGood: d.filter(x => x.useful >= 2 && x.useful <= 4).length,
    dWide: d.filter(x => x.useful >= 8).length, dAlt: d.filter(x => x.chosen > 0).length };
};
function features(n) {
  T.startLevel(n); T.hideOverlay();
  const jars = Q.mode === 'belt' ? Q.queues.flat() : Q.pieces.filter(p => p.jar).map(p => p.jar);
  const sand = {}; Q.colTotal.forEach((v, c) => { if (v) sand[c] = v; });
  return { mode: Q.mode, colours: Object.keys(sand).length, sandShare: Object.values(sand).map(v => +(v / Q.totalGrains).toFixed(4)),
    jars: jars.length, jarCols: jars.map(j => j.c), jarTypes: jars.map(j => j.type),
    queues: Q.mode === 'belt' ? Q.queues.map(q => q.map(j => j.c)) : null, slots: Q.N,
    pieces: Q.mode === 'belt' ? null : Q.pieces.map(p => [p.kind[0], Math.round(p.r), Math.round(p.c), p.cells.length, p.jar ? p.jar.c : -1]),
    GR: Q.GR, rocks: Q.cols().g.reduce((a, g) => a + (g && g.kd === 1 ? 1 : 0), 0),
    hidden: Q.cols().g.reduce((a, g) => a + (g && g.hid ? 1 : 0), 0), packed: Q.cols().g.reduce((a, g) => a + (g && g.pk ? 1 : 0), 0) };
}
for (let n = from; n < to; n++) {
  if (n % shards !== shard || done.has(n)) continue;
  const lm = T.levelMode(n), t0 = Date.now();
  const rec = { n, lm };
  try {
    if (lm === 'pour' || lm === 'tilt') { rec.bonus = true; }
    else {
      rec.f = features(n);
      const s = play(n, 'search');
      const cap = Math.max(60 * 120, s.totalTicks * 2);
      rec.search = sum(s);
      rec.greedy = sum(play(n, 'greedy', { maxTicks: cap }));
      rec.random = sum(play(n, 'random', { seed: 2, maxTicks: cap }));
    }
  } catch (e) { rec.error = String(e && e.stack || e).slice(0, 300); }
  rec.ms = Date.now() - t0;
  fs.appendFileSync(file, JSON.stringify(rec) + '\n');
}
console.log('shard', shard, 'finished');
