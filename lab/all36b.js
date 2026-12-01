require('./stub.js'); require('./t36b.js');
let bad = [], t0 = Date.now(), modes = {}, blocksNew = [];
const r0 = T.routeOf(0), r1 = T.routeOf(1);
console.log('route lens', r0.parents.length, r0.side.length, r1.side.length, 'LEVEL_COUNT', T.LEVEL_COUNT, 'worlds', T.WORLDS.length);
for (let n = 0; n < T.LEVEL_COUNT; n++) {
  const m = T.levelMode(n); modes[m] = (modes[m] || 0) + 1;
  const w = Math.floor(n / 71), i = n % 71;
  if (m === 'blocks' && !(w < 12 && i < 30)) blocksNew.push(n);
  try { T.startLevel(n); T.hideOverlay(); for (let k = 0; k < 20; k++) T.tick(1 / 60); if (T.WORLDS[w].levels.length !== 71) bad.push('names ' + w); } catch (e) { bad.push(n + ':' + e.message); }
}
console.log('modes', modes, 'bad', bad.slice(0, 10), bad.length, 'secs', (Date.now() - t0) / 1000);
require('fs').writeFileSync('blocks_new.txt', blocksNew.join(' '));
console.log('new blocks levels', blocksNew.length);
