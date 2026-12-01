const el=()=>new Proxy(function(){},{get:(t,k)=>k==='getContext'?()=>new Proxy({},{get:(o,kk)=>kk==='isPointInPath'?()=>true:kk==='createImageData'?(w,h)=>({data:new Uint8ClampedArray(w*h*4)}):()=>({addColorStop(){}})}):k==='clientWidth'?400:k==='getBoundingClientRect'?()=>({top:120,left:0}):k==='style'?{}:k==='addEventListener'?()=>{}:k==='append'?()=>{}:el(),set:()=>true,apply:()=>el()});
globalThis.document={getElementById:()=>el(),documentElement:{},createElement:()=>el(),addEventListener(){},querySelectorAll:()=>[]};
globalThis.window={innerHeight:900,addEventListener(){},devicePixelRatio:2};
const mem={};globalThis.localStorage={getItem:k=>k in mem?mem[k]:null,setItem(k,v){mem[k]=String(v)}};
globalThis.getComputedStyle=()=>({getPropertyValue:()=>'#000'});
globalThis.performance={now:()=>0};globalThis.requestAnimationFrame=()=>{};
require('./t.js');
Object.assign(T.VOL,{vial:.45,flask:.62,jug:1.75,bottle:1.95});
