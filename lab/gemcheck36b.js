require('./stub.js'); require('./t36b.js');
let none = [], bad = [], ok = 0;
for (let n = 0; n < 2556; n++) {
  try { T.startLevel(n); T.hideOverlay(); for (let k = 0; k < 10; k++) T.tick(1/60); } catch (e) { bad.push(n + ':' + e.message); continue; }
  const lab = ['dig','sort','pour'].includes(T.levelMode(n));
  const g = T.levelGem, c = T.allJars().filter(j => j.catcher);
  if (lab) continue;
  if (!g || c.length !== 1 || c[0].c !== g.c) none.push(n); else ok++;
}
console.log('ok', ok, 'missing', none.slice(0, 20), 'errors', bad.slice(0, 5));
