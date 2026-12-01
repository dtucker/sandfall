require('./stub.js');
function greedy(n, maxTicks){
  T.startLevel(n); T.hideOverlay();
  let r=7;const rnd=()=>(r=(r*16807)%2147483647)/2147483647; let ticks=0;
  for(;ticks<maxTicks && !T.overlayOn;ticks++){
    if(ticks%15===0){
      const ps=T.pieces, jars=ps.filter(p=>p.jar);
      const p=jars[(rnd()*jars.length)|0];
      if(p){
        // columns where this jar's color sits at the bottom
        const want=[]; for(let x=0;x<160;x++){ const b=T.bottom(x); if(b&&b.kd===0&&(b.c===p.jar.c||p.jar.c<0)) want.push(x); }
        const drinking = p.r<0.05 && want.some(x=>{ return false; });
        if(want.length && rnd()<0.8){ const x=want[(rnd()*want.length)|0]; const tc=x/ (160/6) - 0.5; T.SD(p, 0, -p.r-1); T.SD(p, tc-p.c, 0); T.SD(p,0,-3); }
        else { const q=ps[(rnd()*ps.length)|0]; T.SD(q, rnd()*4-2, rnd()<0.5?3:-3); }
      }
    }
    if(ticks%200===0){ for(let x=0;x<160;x++){ const b=T.bottom(x); if(b&&b.kd===1&&T.rocks[b.rid]) T.smashRock(b.rid); } }
    T.tick(1/60);
  }
  return [T.mode, T.rem, T.finishing, (ticks/60).toFixed(0)];
}
module.exports=greedy;
if (require.main===module) for (const n of process.argv.slice(2).map(Number)) console.log(n, ...greedy(n, 120000));
