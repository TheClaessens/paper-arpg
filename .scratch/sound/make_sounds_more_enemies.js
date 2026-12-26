#!/usr/bin/env node
// Run node out/make.js from the project directory or node make.js here.
// The only inputs are the original CC0 float WAVs in ../recordings.
// Times (including decay time constants) are in milliseconds. Gains on
// individual cuts refer to their loudest 8 ms before bus processing.
// WAV, sinc, EQ, modal body, stage, saturation and dither helpers adapted
// from the preceding paper-game session in earlier/make.js.
//
// Mix checks included spectrograms and 340–6800 Hz envelopes.
// The first fan filled the first 100 ms almost continuously. Shortening
// the passes opened dips of about 9 dB between the three main whips.
// The lid lost its upper modes early. Let the rim vibrate longer and
// leave more space for the bounce. Pull the rubble down before the wood.
// In the second mix, rapid scurry hits still masked the next squeak.
// Move the last fold forward and damp it by 65 ms. Even out the first
// part of the fuse so the level rises in every successive 100 ms window.
'use strict';
const fs = require('node:fs'), path = require('node:path');
const SR = 48000, tau = 2*Math.PI, samples = ms => Math.round(ms*48);
const buffer = n => new Float64Array(n), amp = dB => 10**(dB/20);
const clamp = x => Math.max(0,Math.min(1,x)), smooth = x => (x=clamp(x),x*x*(3-2*x));
const takes = new Map(), notes = [];
let bus, used;
function source(id) {
  used.add(id);
  if (!takes.has(id)) {
    const b = fs.readFileSync(path.join(__dirname,'..','recordings',id+'.wav'));
    let fmt = false;
    for(let i=12;i+8<=b.length;){
      const size=b.readUInt32LE(i+4), key=b.toString('ascii',i,i+4);
      if(key==='fmt ') fmt=b.readUInt16LE(i+8)===3 && b.readUInt16LE(i+10)===1 &&
        b.readUInt32LE(i+12)===SR && b.readUInt16LE(i+22)===32;
      if(fmt && key==='data'){
        const x=buffer(size/4);
        for(let k=0;k<x.length;k++) x[k]=b.readFloatLE(i+8+4*k);
        takes.set(id,x);
        break;
      }
      i+=8+size+(size&1);
    }
    if(!takes.has(id)) throw Error('Expected mono float take: '+id);
  }
  return takes.get(id);
}

// Fractional playback. Windowed sinc with a narrower bandwidth for sped up cuts.
const tables=new Map();
function sincTable(rate) {
  const cutoff=Math.floor(1000*.954/Math.max(1,rate))/1000;
  if(!tables.has(cutoff)){
    const table=buffer(256*40);
    for(let p=0;p<256;p++){
      let total=0;
      for(let j=0;j<40;j++){
        const d=j-19-p/256, a=d*Math.PI;
        const w=.42+.5*Math.cos(a/20)+.08*Math.cos(a/10);
        total+=table[p*40+j]=w*(d ? Math.sin(a*cutoff)/a : cutoff);
      }
      for(let j=0;j<40;j++) table[p*40+j]/=total;
    }
    tables.set(cutoff,table);
  }
  return tables.get(cutoff);
}
function ramp(v,t) {
  if(typeof v==='number') return v;
  for(let i=2;i<v.length;i+=2)
    if(t<=v[i]) return v[i-1]+(v[i+1]-v[i-1])*smooth((t-v[i-2])/(v[i]-v[i-2]));
  return v[v.length-1];
}
function read(id,offset,ms,rate) {
  const x=source(id), y=buffer(samples(ms));
  const table=sincTable(typeof rate==='number'?Math.abs(rate):Math.max(...rate.filter((_,i)=>i%2).map(Math.abs)));
  let pos=samples(offset);
  for(let i=0;i<y.length;i++){
    const k=Math.floor(pos), phase=Math.floor((pos-k)*256)*40;
    let v=0;
    for(let j=0;j<40;j++) v+=table[phase+j]*(x[k+j-19]||0);
    y[i]=v;
    pos+=ramp(rate,i/48);
  }
  return y;
}
function filter(x,kind,f,q=.7071,g=0){
  const w=tau*f/SR, c=Math.cos(w), alpha=Math.sin(w)/(2*q), A=amp(g/2);
  let u=(kind==='hp'?1+c:1-c)/2;
  let [b0,b1,b2,a0,a1,a2]=kind==='bell'?
    [1+alpha*A,-2*c,1-alpha*A,1+alpha/A,-2*c,1-alpha/A]:
    [u,kind==='hp'?-2*u:2*u,u,1+alpha,-2*c,1-alpha];
  b0/=a0;b1/=a0;b2/=a0;a1/=a0;a2/=a0;
  const y=buffer(x.length);
  for(let i=0,z1=0,z2=0;i<x.length;i++){
    y[i]=x[i]*b0+z1;
    z1=x[i]*b1+z2-a1*y[i];z2=x[i]*b2-a2*y[i];
  }
  return y;
}
function shape(x,hp,lp,eq=[]){
  if(hp) x=filter(x,'hp',hp);
  if(lp) x=filter(x,'lp',lp);
  for(const [f,d,q=1] of eq) x=filter(x,'bell',f,q,d);
  return x;
}
function peak(x){
  let p=0; for(let i=0;i<x.length;i++)p=Math.max(p,Math.abs(x[i]));
  return p;
}
function hottest(x,ms=8){
  const n=samples(ms);
  let sum=0,p=0;
  for(let i=0;i<x.length;i++){
    sum+=x[i]*x[i]; if(i>=n)sum-=x[i-n]*x[i-n];
    p=Math.max(p,sum);
  }
  return Math.sqrt(p/n);
}
function add(to,x,at,g=1){
  const k=samples(at), end=Math.min(to.length-k,x.length);
  for(let i=Math.max(0,-k);i<end;i++)to[k+i]+=g*x[i];
}
function edge(x,a,r){
  for(let i=0;i<x.length;i++)
    x[i]*=smooth(i/samples(a))*smooth((x.length-i-1)/samples(r));
  return x;
}
function mix(x,at,dB){
  const g=amp(dB)/hottest(x);
  if(!isFinite(g) || samples(at)+x.length>bus.length) throw Error('Check layer at '+at);
  add(bus,x,at,g);
  return x;
}
// cut(take, source start, timeline start, length, playback rate or curve,
//     loudest 8 ms (relative dB), high pass, low pass, attack, release, optional EQ)
function cut(id,start,at,len,speed,dB,hp,lp,a=1,r=15,eq=[]){
  const x=read(id,start,len,speed);
  edge(x,Math.min(a,2),Math.min(r,4));
  return mix(edge(shape(x,hp,lp,eq),a,r),at,dB);
}

// A contact drives several damped modes of a flexible object. Each mode
// responds to the actual pressure waveform in the take. rate(t) models
// the change in tension or cavity size during and after contact.
function body(exciter,at,len,dB,rate,modes,contact=26) {
  const y=buffer(samples(len));
  for(const [hz,decay,gain] of modes){
    let u=0,v=0;
    const ring=buffer(y.length), damp=Math.exp(-1/(48*decay));
    for(let i=0;i<y.length;i++){
      const t=i/48, w=tau*hz/SR*ramp(rate,t);
      const c=damp*Math.cos(w),s=damp*Math.sin(w);
      const drive=(exciter[i]||0)*smooth((contact-t)/(.42*contact));
      const next=c*u-s*v+drive;
      v=s*u+c*v; u=next;
      ring[i]=v;
    }
    add(y,ring,0,amp(gain)/hottest(ring));
  }
  return mix(edge(y,.25,Math.min(40,len*.3)),at,dB);
}
function begin(len){
  used=new Set();
  bus=buffer(samples(len));
}
// Early reflections from a small stage. Scatter the later returns, and
// let the cardboard absorb the top end more on each successive bounce.
function stage(x,level,stretch){
  const y=x.slice();
  let s=217;
  const random=()=>((s=Math.imul(s,1664525)+1013904223>>>0)/4294967296);
  let tail=shape(x,195,7200);
  for(const [delay,g] of [[5.83,.41],[9.54,-.48],[15.1,.37],[21.03,.22],[25.71,-.25]])
    add(y,tail,delay*stretch,g*amp(level));
  for(let j=0;j<3;j++){
    tail=filter(tail,'lp',5250-920*j);
    for(let i=0;i<29;i++){
      const t=27+(29*j+i+random())*1.17;
      add(y,tail,t*stretch,(random()-.5)*.51*Math.exp(-(t-27)/37)*amp(level));
    }
  }
  return y;
}
// A soft knee on the summing bus. Process at 4x with reconstruction
// and anti-alias filters so narrow snaps can keep their top end.
function roundOff(x,g){
  let z=buffer(4*x.length);
  for(let i=0;i<x.length;i++)z[4*i]=4*x[i]*g;
  const fir=buffer(161);
  for(let i=-80;i<=80;i++){
    const a=i*Math.PI;
    fir[80+i]=(i?Math.sin(a*.223)/a:.223)*(.42+.5*Math.cos(a/80)+.08*Math.cos(a/40));
  }
  const pad=buffer(z.length+160);
  for(let i=0;i<z.length;i+=4)for(let k=0;k<161;k++)pad[i+k]+=z[i]*fir[k];
  for(let i=0;i<z.length;i++){
    const v=pad[i+80], a=Math.abs(v);
    z[i]=a<.53?v:Math.sign(v)*(.53+.47*Math.tanh((a-.53)/.47));
  }
  const y=buffer(x.length);
  for(let i=0;i<y.length;i++)for(let k=0;k<161;k++)y[i]+=(z[4*i+k-80]||0)*fir[k];
  return y;
}
function write(name,x){
  const b=Buffer.alloc(44+2*x.length);
  b.write('RIFF',0); b.writeUInt32LE(b.length-8,4);b.write('WAVEfmt ',8);
  b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(1,22);
  b.writeUInt32LE(SR,24);b.writeUInt32LE(SR*2,28);b.writeUInt16LE(2,32);
  b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(x.length*2,40);
  // Deterministic triangular dither, fading to true zero at the edges.
  let s=85126;
  const rand=()=>((s=Math.imul(s,1664525)+1013904223>>>0)/4294967296);
  let sum=0;
  for(let i=0;i<x.length;i++){
    const v=Math.round(32768*x[i]+(rand()-rand())*smooth(i/60)*smooth((x.length-1-i)/490));
    b.writeInt16LE(v,44+2*i); sum+=v;
  }
  // Distribute any rounding residue over active samples, down to the last LSB.
  for(let i=0;sum && i<100*x.length;i++){
    const k=2*(i*7919%x.length)+44, v=b.readInt16LE(k);
    if(Math.abs(v)>32){b.writeInt16LE(v-Math.sign(sum),k); sum-=Math.sign(sum);}
  }
  if(sum) throw Error('DC correction failed');
  if(x.length<samples(60) || x.length>samples(1800) || peak(x)>amp(-1.5)
      || b.readInt16LE(44) || b.readInt16LE(b.length-2)
      || peak(x.subarray(0,samples(20)))<amp(-40)) throw Error('Delivery check failed: '+name);
  fs.writeFileSync(path.join(__dirname,name+'.wav'),b);
}
const limits={
  shield_block:[250,450], dig:[300,500], fuse:[1000,1000], bang:[300,600],
  bell:[600,900], scurry:[60,140], secret:[1200,1800], quills:[200,350]
};
function family(name,count,how,play){
  const ids=new Set(),lengths=[],levels=[],phoneLevels=[];
  const [min,max]=limits[name];
  for(let take=1;take<=count;take++){
    // The columns are individual performances. No random pitch on the master.
    const v=(...choices)=>choices[take-1];
    play(v,take);
    if(bus.length<samples(min)||bus.length>samples(max)) throw Error('Duration: '+name);
    lengths.push(bus.length);
    levels.push(kLevel(bus));
    phoneLevels.push(kLevel(shape(bus,340,6800)));
    for(const id of used)ids.add(id);
    write(name+'_'+take,bus);
  }
  const span=a=>Math.max(...a)-Math.min(...a);
  if(span(lengths)>.15*Math.min(...lengths)||span(levels)>1||span(phoneLevels)>1)
    throw Error('Check take matching: '+name);
  notes.push({name,takes:count,how,recordings:[...ids].sort((a,b)=>a-b),synthesised:true});
}
function finish(level,drive,room,size,hp,eq=[],release=24){
  let x=stage(shape(bus,hp,16600,eq),room,size);
  x=roundOff(x,drive/hottest(x,10));
  x=edge(filter(x,'hp',32),.43,release);
  const mean=x.reduce((s,v)=>s+v,0)/(x.length-1);
  for(let i=0;i<x.length;i++)x[i]-=mean*(1-Math.cos(tau*i/(x.length-1)));
  const g=Math.min(amp(level-kLevel(x)),amp(-2.1)/peak(x));
  bus=x.map(v=>g*v);
}
function ride(points){
  for(let i=0;i<bus.length;i++)bus[i]*=amp(ramp(points,i/48));
}
const tune=(curve,factor)=>curve.map((n,i)=>i%2?n*factor:n);

// Short one-shots. Match the energy of the complete event, including its
// decay, with the two 48 kHz BS.1770 K-weighting stages and no gating.
function kLevel(x){
  const biquad=(src,b,c,d,e,f)=>{
    let a=0,z=0;
    return src.map(s=>{
      const y=s*b+a;
      a=s*c+z-y*e; z=s*d-y*f;
      return y;
    });
  };
  const shelf=biquad(x,1.53512485958697,-2.69169618940638,1.19839281085285,-1.69065929318241,.73248077421585);
  const k=biquad(shelf,1,-2,1,-1.99004745483398,.99007225036621);
  return 10*Math.log10(k.reduce((s,v)=>s+v*v,0)/x.length)-.691;
}
function dice(seed){
  return (lo=0,hi=1)=>lo+(hi-lo)*((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296);
}

// Metal. Use the recorded contact plus a compact compression pulse.
// The pressure drives split mode pairs. Uneven support at the handle,
// a moving rim and a different strike point change the partial balance.
// Each row gives frequency, amplitude decay time, level, flex coupling
// and angular order. The brass shell moves as a whole. The sheet metal
// bends through centre and springs back with rapidly diminishing travel.
function shell(t,span,level,hit,scale,point,table,tin){
  const n=samples(span), out=buffer(n);
  const force=buffer(samples(tin?8:3.4)), contact=tin?.74:.31;
  const gain=(tin?.85:.36)/peak(hit.subarray(0,force.length));
  for(let i=0;i<force.length;i++){
    const u=i/48/contact;
    force[i]=(u<1?Math.sin(Math.PI*u)**1.5:0)+gain*hit[i]*smooth(1-i/force.length);
  }
  const motion=out.map((_,i)=>{
    const ms=i/48;
    return tin?.121*Math.exp(-ms/102)*Math.cos(.114*ms-.4)+.097*Math.exp(-ms/14)
              :.0042*Math.cos(.034*ms+point)*Math.exp(-ms/312);
  });
  for(const [hz,decay,g,coupling,order] of table){
    const phi=order*point+.87*coupling, strike=.54+.46*Math.abs(Math.cos(phi));
    const damp=Math.exp(-1/(48*decay)),freq=tau*hz*scale/SR;
    let u=0,v=0;
    const r=buffer(n);
    for(let i=0;i<n;i++){
      const w=freq*(1+motion[i]*coupling);
      const c=damp*Math.cos(w),s=damp*Math.sin(w),next=c*u-s*v+(force[i]||0);
      v=s*u+c*v;u=next;
      const travel=tin?1.7*motion[i]:.17*Math.sin(.033*i/48);
      r[i]=v*(.83+.17*Math.cos(phi+order*travel));
    }
    add(out,r,0,strike*amp(g)/hottest(r,5));
  }
  mix(edge(out,.16,Math.min(span*.26,90)),t,level);
}
const lid=[
 [224,39,-4,1.24,2],[346,59,-1,1.04,3],[421,45,-4,.71,2],
 [583,84,0,.91,4],[601,73,-3,.88,4],[757,51,-4,.63,5],
 [923,91,-1,.49,3],[946,77,-2,.53,3],[1171,56,-3,.48,5],
 [1460,84,-1,.34,4],[1488,69,-3,.36,4],[1739,42,-5,.43,6],
 [2065,64,-3,.24,7],[2121,47,-4,.19,7],[2610,58,-6,.21,5],
 [3166,44,-6,.14,8],[3272,39,-6,.1,8],[3941,34,-7,.13,9],
 [4850,31,-10,.09,8],[5423,18,-11,.06,8],[6579,17,-15,.08,9]
];
family('shield_block',3,'Two carrot snaps and a cardboard knock set a modelled tin lid wobbling with a paper flick on the rebound.',v=>{
  begin(377);
  const p=v(1,.971,1.032), kick=v(63,54,76),angle=v(.57,1.25,2.38);
  const snap=cut(174941,v(120.5,1607.3,2841.6),0,74,v(.78,.85,.735),-1.6,520,9600,.5,39);
  const grip=cut(465450,v(1607,9440,1154),0,123,1.39*p,v(-2,-2.5,-4),173,3800,.9,64);
  body(grip,0,131,-4,tune([0,1.45,17,.92,65,1.05],p),[[235,19,0],[395,14,-1],[729,12,-2],[1276,9,-3]],12);
  shell(2,366,2.4,snap,p,angle,lid,true);
  cut(389438,v(1778,2180,4115),kick-13,74,.86*p,-13,430,7000,3,44);
  const tip=cut(764585,v(4966,3421,674),kick,64,1.08*p,-10.5,530,8300,.7,39);
  shell(kick+1,275,v(-9.8,-8,-10.4),tip,p*.987,angle+1.6,lid,true);
  ride([0,0,9,0,24,1.6,48,.5,kick+6,1.7,99,1.6,191,3,325,-2]);
  finish(-21.8,.489,-13,.77,124,[[264,v(0,0,-1.4)],[3470,v(-.5,-1,-2.9),.77],[8400,-2.1]]);
});

const brass=[
 [366,106,-6,.8,2],[721,163,0,1,2],[727.2,143,-4,1,2],
 [1371,78,-10,1,3],[1478,112,-6,1,3],[2128,106,-4,1,4],
 [2141,97,-7,1,4],[2860,58,-14,1,5],[3719,73,-9,1,5],
 [3751,57,-12,1,5],[4911,48,-12,1,6],[5913,31,-14,1,6],
 [7482,23,-15,1,7],[9016,18,-19,1,8]
];
family('bell',2,'Cardboard taps drive a modelled brass bell and its bouncing clapper, with paper flicks and a swish at the handle.',v=>{
  begin(v(837,856));
  const p=v(1,.993);
  for(const [i,t,box,sheet,air,angle,g] of [
    [0,v(16,19),v(4101,697),v(546,776),v(4680,3840),v(.26,.64),-.7],
    [1,v(168,195),v(6880,3490),v(1860,3841),v(5450,7130),v(2.42,2.67),v(-1.55,-1.55)],
    [2,v(315,338),v(4699,4101),v(4973,1543),v(6215,8630),v(.47,.32),0]
  ]){
    const start=i?t-78:0;
    cut(463763,air,start,i?135:96,i?.87:1.04,g-13,316,3200,i?60:13,62);
    cut(389438,sheet-6,t-15,71,.87,g-12,400,7200,3,47);
    const handle=cut(465450,box,t-3,93,1.82*p,g-9,216,5100,1,50);
    body(handle,t-3,108,g-11,[0,1.13,18,.96,64,1],[[276,16,0],[581,13,-2],[983,9,-3]],14);
    shell(t,i<2?418:509,g,handle,p,angle,brass,false);
    const re=t+[24,18,30][i];
    shell(re,244,g-10.5,handle,p,angle+.18,brass,false);
  }
  ride([0,0,55,0,119,-1.7,165,.4,211,v(.4,-.4),275,-2.1,320,0,399,1,470,v(-.7,1.6),587,1,649,1.3,810,-6]);
  finish(-22.9,.314,-13,1.15,168,[[2120,-1.7,1.7],[3740,-1.8]]);
});

// Digging. The paws pull in short arcs with staggered scratches. A
// shoulder pushes the last load out and the loose crumbs scatter.
family('dig',3,'Three trowel scrapes through dirt and leaves end in a rabbit thump, a shovelful of earth and little clods bouncing off the ground.',(v,take)=>{
  begin(437);
  const p=v(1,1.065,.93),f=v(171,156,185),rand=dice(84+take);
  cut(696531,v(15360,7500,13002),0,318,1.08*p,-8,140,4230,8,121);
  for(const [t,pos,leaf,g,r] of [
    [0,v(15270,5271,4525),v(11255,15744,13455),-.5,1.21],
    [v(84,74,96),v(4523,17700,16531),v(9955,11246,21568),-1,1.33],
    [f-19,v(6141,14354,15253),v(15715,16900,9984),-1,1.15]
  ]){
    const stroke=cut(696531,pos,t,109,tune([0,.81,26,1.54,87,.67],p*r),g,207,5780,5,55);
    body(stroke,t,113,g-5,tune([0,1.45,47,.87,94,.76],p*r),
      [[262,12,0],[436,11,-1],[661,9,-2],[1035,6,-5]],56);
    cut(260130,leaf,t+1,79,.62*p*r,g-3,640,8200,3,44);
  }
  cut(386007,v(650,3880,652),f,111,.81*p,0,124,4580,1.3,52);
  cut(384362,v(13415,17831,21221),f+4,186,.58*p,v(-1,.35,-1),326,9200,2,91);
  cut(260130,v(920,9944,21513),f+17,160,.57*p,-6,840,10300,27,64);
  cut(696531,v(15532,11730,7677),f+47,166,1.05*p,-8,320,6800,21,91);
  const bits=[13457,15264,15754,16923,21586,11261];
  for(let i=0;i<13;i++){
    const t=f+38+Math.pow(i/12,1.34)*(378-f-38)+rand(-5,5);
    const rate=rand(.42,.97),g=-11-i*.8+rand(-3,2)+(i%3===2?3:0);
    const grain=cut(260130,bits[(i+take)%6],t,38,rate,g,460,8600,1.3,22);
    body(grain,t,49,g-.5,rate*1.24,[[613,7,0],[1114,5,-2],[1924,4,-3]],17);
  }
  ride([0,v(1.7,3,1.4),25,v(1,2,.5),63,-3,96,v(1.7,2.7,2.1),f-28,-2,f+7,v(-1,.8,1.2),f+47,-.6,292,v(-1,-1.5,-2.8),336,v(.3,1.8,-1.3),410,-1.6]);
  finish(-22.5,.367,-17,.64,102,[[322,v(0,0,-1.3)],[705,1.7],[4200,v(-1.3,-.4,-1.3)],[8720,-2.2]]);
});

// The sliding surface is the sustained burn. Tiny splits in vegetable
// fibres, fragments of leaf and short resonances give each spit a body.
// Shorten the gap between spitting clusters as the wick burns down.
family('fuse',1,'Sliding paper and rustling leaves hiss under a quickening spray of pepper and celery cracks with little puffs of air.',()=>{
  begin(1000);
  const rand=dice(9232);
  cut(464302,667,0,1000,[0,.44,600,.62,999,.83],-5,970,10800,3,1.2);
  cut(464302,1278,0,1000,[0,-.43,597,-.51,999,-.64],-8,1570,10500,4,1.1);
  cut(260130,843,0,358,.66,-9,1310,8900,4,120);
  cut(260130,9861,201,446,.54,-9,1410,9500,147,172);
  cut(260130,925,493,297,.63,-8,1150,9400,103,112);
  cut(260130,11298,664,336,-.59,-7,1190,10700,118,1.2);
  const split=[[385965,346],[862073,493.2],[385965,906],[385965,1083],[385965,991],[862073,348],[385965,529],[862073,1185]];
  function spark(t,g,main){
    let [id,off]=split[Math.floor(rand(0,split.length))];
    const p=rand(.7,1.38),ms=Math.min(999-t,main?31:rand(7,16));
    const s=cut(id,off+rand(-.9,.45),t,ms,p,g,1170,12400,.32,ms*.61);
    if(main){
      body(s,t,Math.min(1000-t,52),g-3.5,tune([0,1.3,8,.91,24,.66],p),
       [[903,5,0],[1621,4,-2],[3127,3,-4]],7);
      cut(464302,rand(728,1177),t,ms,p*.45,g-2,560,5500,2,ms-3);
    }
  }
  let t=1;
  while(t<991){
    spark(t,rand(-3,1),true);
    for(let i=0;i<rand(2,5);i++){
      const sub=t+rand(4,38);
      if(sub<992)spark(sub,rand(-13,-5),false);
    }
    t+=rand(48,103)*(1-.77*t/1000);
  }
  for(let j=0;j<68;j++)spark(rand(0,991),rand(-19,-11),false);
  spark(987,-1,true);
  ride([0,-10.2,84,-9.2,158,-6.5,258,-6.1,350,-4.4,454,-5.7,536,-4.6,660,-2.6,779,-2.1,916,-.6,994,1.5]);
  finish(-26.5,.289,-21,.37,498,[[1280,2.4],[3460,-2,.7],[7620,-1.9]],1.35);
});

// A few folds of the wrapper break under pressure. No cork or pitched
// reward sound here. Thin offcuts spin down, each with a soft second edge.
family('bang',3,'A carrot snap and a box slap burst through flapping paper with a pressure thump, a sliding swish and a patter of paper scraps.',(v,take)=>{
  begin(481);
  const p=v(1,.944,1.061),rand=dice(3391*take);
  const tear=cut(389438,v(2186.6,1781.2,4118.3),0,69,1.18*p,1.3,370,12500,.37,45);
  cut(542556,v(741.1,741.3,741),0,66,.73*p,.1,1250,11900,.64,37);
  const slap=cut(364932,v(24,2171,341),.31,108,1.47*p,-1.5,117,5400,.57,83);
  cut(389438,v(4113,1853,538),v(4,2,3),74,.67*p,-3,330,10400,1.8,53);
  body(tear,0,101,-.8,tune([0,1.61,12,.94,39,.63],p),
    [[426,12,0],[730,10,0],[1240,7,-2],[2460,6,-4]],9);
  body(slap,0,158,1.3,tune([0,1.84,16,1.04,65,.61],p),
    [[156,26,0],[276,21,-1],[518,12,-2],[926,8,-4]],10);
  cut(463763,v(3902,4743,6284),6,151,tune([0,1.48,52,.84,137,.52],p),-4,252,4720,17,102);
  cut(464302,v(1018,1146,955),6,139,tune([0,.75,72,.41,115,.32],p),-7,823,8400,9,121);
  cut(450043,v(10368,21886,840),79,143,.77*p,-15,711,9700,63,113);
  const fragments=[3666,5049,17327,11860,8861,19099,4907,3195,870];
  for(let i=0;i<16;i++){
    const t=99+Math.pow(i/15,1.24)*304+rand(-8,8),g=-11-10*i/15+rand(-3,2);
    const pos=fragments[(i*4+take)%fragments.length],rate=rand(.87,1.62)*p;
    const flap=cut(450043,pos,t,rand(28,55),rate,g,657,10820,1.1,23);
    body(flap,t,61,g-1.6,tune([0,.83,9,1.14,25,.89],rate),
      [[678,7,0],[1181,6,-1],[1871,5,-3],[3318,4,-5]],14);
    if(i%3===0)cut(389438,[1856,4116,1779,543][(i+take)%4],t+rand(10,23),37,rate*1.1,g-6,920,9200,2.2,24);
  }
  ride([0,2.7,8,2.5,16,.1,37,-1,77,-2.7,95,-4.5,139,v(2,.8,2.1),213,v(2,1.1,2.8),244,v(1,1.6,3),304,v(3.2,2,3.8),362,v(2.6,1.7,2.6),447,-1.5]);
  finish(-23.3,.555,-11,.93,76,[[432,1.6],[1660,1.2],[4880,-1],[9960,-1.4]]);
});

// A tiny pinched squeak buried in two quick folds. Move the pinch and
// the last crease independently so a pack of hares doesn't hit in unison.
family('scurry',4,'A sped-up cork pop squeaks against a sliding sheet as two paper flaps crumple together.',v=>{
  begin(v(114,119,110,116));
  const p=v(1,.93,1.083,.98),t=v(26,32,21,29),a=v(5,2,9,3);
  const fold=cut(389438,v(1778,2182,4116,5391),0,59,1.19*p,-.5,364,7910,1.3,36);
  body(fold,0,66,-2.5,tune([0,1.27,14,.91,47,.73],p),
    [[432,10,0],[723,9,-1],[1191,7,-4],[2132,5,-6]],15);
  cut(676000,v(145,148,141,144),a,58,tune([0,v(1.27,1.53,1.05,1.31),v(16,12,22,18),v(1.93,1.79,1.66,1.92),40,v(.95,1.2,1.32,.82),57,.8],p),-2.7,581,5400,4,37);
  const rub=cut(464302,v(1038,1177,884,974),a,52,.59*p,-7,653,7460,6,36);
  body(rub,a,64,-5,tune([0,.81,19,1.23,37,1.01,49,.72],p),
    [[1143,6,0],[2132,4,-3],[3465,3,-7]],43);
  const crush=cut(450043,v(10391,868,21928,8861),t,68,.93*p,-2,624,8600,2,44);
  body(crush,t,74,-3.3,tune([0,1.19,16,.91,47,.82],p),
    [[552,8,0],[933,7,-2],[1655,5,-3]],32);
  cut(389438,v(1856,4116,1540,541),t+v(14,11,19,15),43,1.32*p,-8,803,7400,1,29);
  ride([0,.9,12,.7,27,-.9,41,v(1,.4,.7,1.4),53,-1.4,64,v(-6,-7,-4,-7),82,-5]);
  finish(-28.7,.303,-21,.39,285,[[3200,-2.35,.8],[7100,-3]],13);
});

// Brambles. Offset the individual launch, air pass and puncture times.
// The pitched edge follows the bending of the thorn, then stops dead
// on contact. Interleave the finer needles with the larger thorns.
family('quills',3,'A root tug and a celery snap launch swishes edged with sliding paper before tiny carrot snaps prick cardboard.',v=>{
  begin(292);
  const p=v(1,1.046,.947), offset=v(0,1,2);
  const stem=cut(387083,v(103,95,101),0,92,1.5*p,-4,472,9100,2,49);
  body(stem,0,88,-3,tune([0,1.36,20,1,60,.76],p),
    [[348,15,0],[573,11,-1],[936,9,-3],[1586,6,-5]],22);
  cut(862073,v(345,490,1182),1,78,.87*p,-2.8,735,11300,.65,47);
  const jets=v([0,15,45,63,93],[0,13,51,67,90],[0,19,42,58,98]);
  const points=v([135,150,175,195,216],[134,143,169,192,209],[142,156,182,194,222]);
  const air=[3912,8009,5526,3061,6288,7212,4745], bark=[1607,120.4,2841.6];
  for(let j=0;j<5;j++){
    const t=jets[j],end=points[j],r=p*[.91,1.28,1.06,1.32,1.11][j],g=[.7,-8,0,-8,-.4][j];
    const apex=[25,17,23,16,22][j];
    const wind=cut(463763,air[j+offset]-apex*2.06*r,t,67,tune([0,1.16,apex-5,3.01,apex+9,1.41,57,.68],r),g,503,6980,apex,43);
    cut(464302,798+50*j+36*offset,t+4,59,tune([0,.48,apex,.93,55,.31],r),g-5,1240,10500,apex-4,39);
    body(wind,t,72,g-3.1,tune([0,.77,apex-3,1.53,apex+13,.83,62,.53],r),
      [[778,9,0],[1348,6,-2],[2438,4,-6]],45);
    if(!(j%2))cut(862073,[345,490,1182][(j/2+offset)%3],t+apex-5,37,1.08*r,g-4.8,1260,10800,.6,26);
    const thorn=cut(174941,bark[(j+offset)%3],end,44,1.11*r,g-1.4,935,11200,.42,26);
    cut(465450,[4100,3490,6880,698,4702][(j+offset)%5],end+1,60,1.95*r,g-6,429,4970,1,36);
    body(thorn,end,67,g-2.5,tune([0,1.28,10,.88,26,1,45,.92],r),
      [[616,9,0],[1108,7,-1],[1890,6,-2],[3230,4,-5]],8);
  }
  const m=jets[2],f=jets[4];
  ride([0,1.7,6,1.7,16,-.7,26,1,42,-6,m+11,-3,m+23,1.4,m+40,-5.7,f+8,-2.5,f+21,.5,f+35,-3,points[0],v(.1,.1,1.6),points[1],-3,points[2],0,points[3],-3.1,points[4],-.3,265,-5]);
  finish(-24,.343,-17,.64,241,[[805,1],[3200,v(-1.7,-3.6,-1.4),.91],[8410,-3.3]]);
});

// Rough stone. Keep the same facets when a block skips along the ground.
// The second and third bounces come sooner and hit smaller contact areas.
function tumble(start,scale,g,spade,bed,delay){
  let t=start;
  for(let j=0;j<(delay?3:1);j++){
    const s=scale*(1+.075*j),level=g-6.2*j;
    const chip=cut(384362,spade,t,103,.42*s,level-1.6,364,9870,.9,64);
    cut(210867,bed,t+2,96,.82*s,level-4.5,96*s,4320,2,69);
    body(chip,t,136,level+.7,tune([0,1.044,10,1,70,.98],s),
      [[269,19,-3],[443,16,0],[807,14,-1],[1319,11,-3],[1922,8,-3],[3280,5,-7]],15);
    t+=delay*(j?.53:1);
  }
}
// A wood tongue caught under the last piece of masonry. The free length
// shortens as it slips past the edge. Stiff bending modes, a softer
// resonant box under it and the rasp of each little release.
function tongue(t,box,edgePos,scale,db,hold){
  const spring=cut(364932,box,t,124,1.28*scale,db-6,205,4810,1,78);
  const lip=cut(450043,edgePos,t-14,73,1.14*scale,db-10,581,7830,6,39);
  body(lip,t-14,73,db-7,tune([0,.74,15,1.02,36,.94],scale),
    [[511,9,0],[1150,5,-2],[2960,4,-5]],17);
  body(spring,t,184,db-3,[0,1.08,13,.997,46,1],
    [[239,26,0],[439,21,-1],[763,14,-2],[1284,10,-4]],16);
  body(spring,t,224*hold,db,tune([0,1.09,14,.991,43,1.018,138,1.004],scale),
    [[418,41*hold,0],[851,24*hold,-6],[1388,19,-8],[2496,18*hold,-5],[4725,10,-10]],9);
}
family('secret',1,'Carrot cracks, dirt falls and spade strikes become tumbling stones under a dusty swish of leaves and paper before box taps pluck a wooden spring.',()=>{
  begin(1580);
  const rand=dice(451);
  const split=cut(764585,7370,0,127,.56,-1,124,9870,.62,67);
  body(split,1,199,-2,[0,1.4,26,1.01,127,.7],
    [[176,32,0],[329,25,-1],[568,22,-1],[1158,17,-4]],17);
  cut(260130,11214,2,236,.46,-5,410,7520,6,95);
  cut(210867,745,22,446,.63,-2,89,5480,70,181);
  const wall=cut(504626,412,81,510,.72,1,74,4850,13,212);
  body(wall,85,512,-1,[0,1.19,88,.95,288,.72],
    [[105,44,-1],[196,30,0],[329,28,-1],[488,16,-3],[972,11,-7]],293);
  cut(504626,582,322,318,.93,-3,134,5400,15,185);
  for(const [t,s,g,spade,bed,d] of [
    [23,1.23,-4,1653,776,0],[126,.73,0,9553,852,179],
    [202,1.07,-2,13424,1335,123],[244,1.67,-6,21230,1505,0],
    [341,.91,-1,17838,775,183],[399,1.3,-4,1653,920,94],
    [471,.67,-2,13425,1333,154],[558,1.63,-6,9552,1507,98],
    [691,1.08,-7,21227,780,116],[766,1.72,-10,17840,1336,84],
    [897,1.29,-14,1652,1521,102]
  ])tumble(t,s,g,spade,bed,d);
  for(let i=0;i<34;i++){
    let t=rand(155,998);
    cut(260130,[13455,11258,15754,15262,21586][i%5],t,75,rand(.39,.98),rand(-13,-7)-.011*t,690,9390,2,50);
  }
  cut(464302,776,417,659,[0,.49,347,.69,630,.32],-15,550,8620,205,396);
  cut(463763,3775,660,421,[0,.89,208,.54,409,.41],-9,224,4920,149,324);
  cut(260130,9862,691,465,.51,-16,742,8810,68,227);
  tongue(1017,1130,10380,.861,-4,.79);
  tongue(1094,4305,17322,1.127,-3,.92);
  tongue(1217,879,19080,1.524,-1,1.48);
  const slip=cut(450043,21903,1261,142,.88,-19,727,7970,26,92);
  body(slip,1263,203,-16,[0,.962,38,1.008,96,1],
    [[366,27,-1],[661,36,0],[1030,24,-3],[2247,13,-5]],52);
  cut(260130,13456,1348,83,.77,-25,863,8200,1.5,60);
  ride([0,.7,36,0,76,-4,110,1,160,1.5,188,-3,216,-.5,296,-4,347,.4,401,-1.8,495,-1,544,-4,587,-3,643,-1,675,-4,727,-1,815,-3,905,-2,978,-6,1014,1.4,1120,1.4,1224,1.8,1380,1.2]);
  finish(-22.8,.451,-10,1.48,66,[[621,1.65],[3140,-1.25],[6340,-1.3]]);
});
fs.writeFileSync(path.join(__dirname,'notes.json'),JSON.stringify(notes,null,2)+'\n');
