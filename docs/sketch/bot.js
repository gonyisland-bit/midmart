// Virtual finger for the sketch (used from the console): bot(speed px/s, delay s, avoid, stopAt)
window.bot=function(speed,delay,avoid,stopAt){const k=window.sketch,D=.0125;let sec=0,errs=0,log=[],s=k.s,cur={x:180,y:600},on=false,wait=delay,ri=-1;
 while(s.st==='title'||s.st==='end'){k.step(1);k.press({x:180,y:470});k.up();s=k.s}
 for(let n=0;n<20000;n++){s=k.s;if(s.st==='end')break;if(s.ri!==ri){ri=s.ri;wait=delay+.35;if(on){k.up();on=false}log.push(+sec.toFixed(1))}
  if(s.st==='play'){wait-=D;if(on&&s.cut){k.up();on=false;errs++;wait=.35}
   if(wait<=0){const T=s.items.filter(i=>!i.bad&&!i.done&&i.t>.4);if(T.length){const d=i=>Math.hypot(i.x-cur.x,i.y-cur.y);T.sort((a,b)=>d(a)-d(b));const q=T[0];if(!on){cur={x:q.x,y:q.y+34};k.press(cur);on=true}
    let dx=q.x-cur.x,dy=q.y-cur.y,l=Math.hypot(dx,dy)||1;dx/=l;dy/=l;if(avoid)for(const b of s.items)if(b.bad||b.done){const r=b.bad?48:0,ex=cur.x-b.x,ey=cur.y-b.y,e=Math.hypot(ex,ey)||1;if(e<r){dx+=ex/e*1.6;dy+=ey/e*1.6}}
    const m=Math.hypot(dx,dy)||1,v=Math.min(speed*D,Math.max(l,4));cur={x:cur.x+dx/m*v,y:cur.y+dy/m*v};k.move(cur);if(stopAt&&stopAt(k.s)){k.step(.001);k.draw();return'stopped'}}}}
  else if(on){k.up();on=false}k.step(D);sec+=D}
 s=k.s;return JSON.stringify({sec:+sec.toFixed(1),score:s.score,angry:s.angry,perfect:s.perfect,errs,log})}
// Pokes every barcode separately instead of drawing one line
window.tapper=function(gap,delay){const k=window.sketch,D=.0125;let s=k.s,sec=0,ri=-1,w=0;while(s.st==='title'||s.st==='end'){k.step(1);k.press({x:180,y:470});k.up();s=k.s}
 for(let n=0;n<20000;n++){s=k.s;if(s.st==='end')break;if(s.ri!==ri){ri=s.ri;w=delay+.35}if(s.st==='play'){w-=D;if(w<=0){const q=s.items.find(i=>!i.bad&&!i.done&&i.t>.4);if(q){k.press(q);k.up();w=gap}}}k.step(D);sec+=D}
 s=k.s;return JSON.stringify({sec:+sec.toFixed(1),score:s.score,angry:s.angry,perfect:s.perfect})}
