require(process.argv[2]);
const lv = +(process.argv[3] || 0);
T.startLevel(lv); T.hideOverlay(); let ticks=0, placed=0;
const log=[];
for(;ticks<60000 && !T.finishing;ticks++){
  if(ticks%15===0){
    const ex=T.exposed();
    // send any front jar whose color is at the bottom; if none, send fronts anyway to cycle them
    let any=false;
    for(let q=0;q<T.queues.length;q++){ const j=T.queues[q][0]; if(j&&ex.has(j.c)&&T.belt.length+T.pending.length<T.N2) { T.place(q); placed++; any=true; } }
    if(!any && T.belt.length+T.pending.length<Math.min(3,T.N2)){ for(let q=0;q<T.queues.length;q++) if(T.queues[q].length && T.belt.length+T.pending.length<T.N2){ T.place(q); placed++; } }
  }
  T.tick(1/60);
  if(ticks%1800===0) log.push(Math.round(100*(1-T.rem/36864))+'%');
}
console.log('level', lv+1, 'finished', T.finishing, 'secs', (ticks/60).toFixed(0), 'sends', placed, 'par', T.parJars, 'progress per 30s', log.join(' '));
