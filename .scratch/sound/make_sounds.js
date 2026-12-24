#!/usr/bin/env node
// Run with node out/make.js from the project directory (or node make.js here).
// All offsets, lengths and decay constants in this session are in milliseconds.
// No input other than the original 48 kHz mono float takes in ../recordings.
//
// Mix passes, checked with spectrograms, envelopes and 340–6800 Hz playback
// simulation. All timing variations below are hand set. Only the stage and
// dither use random numbers, both with fixed seeds.
// 1. The lowest headbutt lost 5.7 dB in the phone band. Swap the box hit
//    and lift the short upper modes. Move the second slide earlier in its
//    source and soften the brittle top of the landings.
// 2. At 100 ms spacing the tips still arrived in lockstep. Stagger the
//    stem and grit, leaving room before the next drop. Separate the four
//    stamp accents and fill the gap between underground strokes.
// 3. Match attacks and K-weighted levels again after changing the grains.
//    Keep the paper onset on down well below the first 30 ms of hit.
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
  if(x.length<samples(100) || x.length>samples(1600) || peak(x)>amp(-1.5)
      || b.readInt16LE(44) || b.readInt16LE(b.length-2)
      || peak(x.subarray(0,samples(20)))<amp(-40)) throw Error('Delivery check failed: '+name);
  fs.writeFileSync(path.join(__dirname,name+'.wav'),b);
}
function family(name,count,how,play){
  const ids=new Set();
  for(let take=1;take<=count;take++){
    // The columns are individual performances. No random pitch on the master.
    const v=(...choices)=>choices[take-1];
    play(v,take);
    for(const id of used)ids.add(id);
    write(name+'_'+take,bus);
  }
  notes.push({name,takes:count,how,recordings:[...ids].sort((a,b)=>a-b),synthesised:true});
}
function finish(maxDB,drive,room,size,hp,eq=[]){
  let x=stage(shape(bus,hp,16600,eq),room,size);
  x=roundOff(x,drive/hottest(x,10));
  x=edge(filter(x,'hp',32),.58,32);
  const mean=x.reduce((s,v)=>s+v,0)/(x.length-1);
  for(let i=0;i<x.length;i++)x[i]-=mean*(1-Math.cos(tau*i/(x.length-1)));
  const g=amp(maxDB)/peak(x);
  bus=x.map(v=>g*v);
}
function ride(points){
  for(let i=0;i<bus.length;i++)bus[i]*=amp(ramp(points,i/48));
}
const tune=(curve,factor)=>curve.map((n,i)=>i%2?n*factor:n);

// The first column of each of these seven scores is the original session.
// Air and paper run on separate clocks so a second flick can lead or lag.
family('throw',3,'A paper flick and a cardboard swing give a passing swish a springy start.',v=>{
  begin(212);
  const tab=cut(389438,v(1855,761,4962),0,59,v(1.1,1.19,1.04),-6,620,9500,v(1.4,2.1,3.98),29);
  cut(523230,v(63,49,72),0,163,tune([0,1.98,67,1.4,143,1.04],v(1,1.05,.94)),-2.7,218,10100,17,75);
  cut(463763,v(3824,4667,5457),v(1,4,6),145,tune([0,2.1,50,1.26,123,.72],v(1,1.06,.96)),0,325,4900,22,82);
  cut(450043,v(3659,5041,19079),v(14,22,9),68,v(1.18,1.08,1.24),-10,1880,10900,6,40);
  body(tab,1,107,-8,tune([0,1.4,39,1,97,.81],v(1,1.07,.94)),[[358,13,0],[602,10,-3],[1072,7,-6]],10);
  ride([0,-1.7,34,0,66,0,110,-1,145,-3]);
  finish(v(-8.15,-8.91,-8.01),v(.255,.255,.241),-17,.55,168,[[3300,-1.5,.9]]);
});

family('hit',3,'A carrot bite and two snaps crunch over a box knock and a rabbit thump, followed by a little squash crackle.',v=>{
  begin(219);
  cut(174941,v(121,1606.55,2841.3),0,92,v(.88,.94,.845),v(1.1,.35,.2),540,v(11900,10700,9800),.65,36);
  const pad=cut(465450,v(1606.5,1152,9437),1,148,v(1.24,1.32,1.16),-1.3,105,6200,1,55);
  cut(386007,v(650,3880,652),v(2,1,4),112,v(1.15,1.21,1.09),-3.4,215,8300,1,50);
  cut(106392,v(50,49,51),v(9,12,6),97,v(.89,.92,.835),-3.6,530,8700,1.5,47,[[812,-3.2,3]]);
  cut(764585,v(4966,3420,673),v(13,16,19),70,v(.79,.74,.85),-7.2,1100,9800,.85,38);
  cut(383110,v(21136,4456,22386),v(32,27,36),90,v(1.01,1.12,.93),-11,800,8600,1,48);
  body(pad,1,187,-2,tune([0,1.39,23,1,89,.9],v(1,1.05,.938)),[[201,29,0],[391,23,-1],[620,17,-2],[1164,12,-5]],13);
  ride([0,0,10,0,25,2,70,1.5,114,0]);
  finish(v(-2.5,-2.57,-2.37),.488,-14,.82,78,[[1250,1.7,.98],[3100,.7],[8400,v(-1.7,-3.3,-4.2)]]);
});

family('super_throw',3,'Flapping paper drives a foil shimmer over a box slap, a cardboard swing and two swishes.',v=>{
  begin(218);
  const wing=cut(389438,v(1841,1405,4110),0,130,v(.71,.67,.76),-3,370,10400,2,62);
  cut(465450,v(8979,9828,7209),0,150,v(.94,.89,1.01),-4,140,4500,1,80);
  cut(523230,v(78,66,90),0,154,tune([0,1.62,65,1.03,138,.68],v(1,.95,1.04)),0,112,11900,11,76);
  cut(463763,v(6231,8652,3852),v(1,0,4),148,tune([0,1.61,52,.83,130,.47],v(1,.958,1.08)),0,126,4600,11,69);
  cut(463763,v(2185,7110,2987),v(8,12,5),139,tune([0,.79,74,1.52,129,.71],v(1,1.06,.935)),-8,900,5500,24,76);
  body(wing,1,181,-2,tune([0,1.72,49,1.12,137,.67],v(1,.938,1.042)),[[179,22,0],[301,17,-1],[543,12,-4],[906,10,-8]],65);
  body(wing,6,193,-7,tune([0,.965,71,1.06,119,.98],v(1,.982,1.028)),[[1760,41,-2],[2781,51,0],[4680,31,-1],[5687,29,-5]],34);
  body(wing,v(52,59,46),153,-11,[0,1.08,48,1.13,107,.96],[[2160,24,-2],[3552,30,0],[5555,18,-1]],31);
  ride([0,0,45,0,85,-1,117,-3,150,-11]);
  finish(-6.15,.29,-13,.76,78,[[217,1.4],[2410,-.8]]);
});

// Flying chips strike edge first and then land flat, at decreasing intervals.
function chip(t,id,offset,rate,db,scale){
  const tap=cut(id,offset,t,73,rate,db,480,11200,1.1,32);
  body(tap,t+.6,109,db-.7,1,[[643*scale,16,0],[1432*scale,12,-.5],[2513*scale,9,-3]],12);
}
family('super_hit',3,'Carrot snaps, a bite, two cardboard impacts and a fall on dirt drive a deep thud and a foil ring as pepper, squash, carrot and celery fragments bounce away.',v=>{
  begin(804);
  const split=cut(764585,v(7370,4966.8,8637),0,162,v(.78,.735,.825),0,130,13500,.5,70);
  cut(542556,v(741,740.5,741.3),1,114,v(.73,.7,.765),-.6,1350,12300,.8,49);
  cut(174941,v(2840,120,1606),v(11,14,9),101,v(.57,.615,.54),-3,930,11500,1,53);
  const box=cut(364932,v(2170,2424,1933),0,219,v(.82,.77,.866),-3,78,4700,1,99);
  cut(504626,v(425,423,427),0,211,v(.86,.803,.93),-.8,175,6500,2,97);
  cut(251648,v(41,1034,3585),v(3,5,1),242,v(1.05,1,1.1),-6,47,1100,2,130);
  cut(383110,v(25377,21133,22385),v(11,8,15),140,v(.76,.71,.815),-3,430,8200,3,67);
  cut(385965,v(351,413,645),v(22,27,17),125,v(.78,.73,.825),-9,550,9000,9,63);
  const tuneBody=curve=>tune(curve,v(1,.952,1.045));
  body(box,0,419,-1.25,tuneBody([0,1.55,36,1.06,180,.92]),[[88,82,0],[169,55,-.5],[253,50,-2],[410,36,-4]],30);
  body(split,0,244,-.7,tuneBody([0,1.34,36,1,150,.89]),[[315,38,-2],[518,36,0],[797,25,-1],[1367,16,-2]],25);
  const pulp=cut(106392,v(51,48,52),v(3,4,7),126,v(.66,.62,.7),-2,510,8800,1,57);
  body(pulp,9,211,-4,tuneBody([0,1.27,45,1,135,.95]),[[387,33,-1],[628,23,0],[1012,17,-2],[1624,10,-4]],40);
  body(split,4,375,-9,v(1,.976,1.024),[[1760,87,-2],[2781,65,0],[4680,48,-1],[5687,47,-4]],33);
  cut(385965,v(920,841,936),v(126,134,119),336,v(1.04,.98,1.08),-14,1050,11100,25,135);
  cut(383110,v(4137,4322,11762),v(131,126,145),396,v(.73,.8,.68),-17,730,11100,47,173);
  cut(862073,v(334,475,352),v(216,207,222),180,v(1.07,1,1.16),-19,1680,12300,5,103);
  const times=v([139,165,215,243,269,312,368,389,422,463,515,540,607,649],
                [148,172,198,231,283,303,354,383,430,472,493,563,592,659],
                [132,159,223,246,261,321,376,401,415,456,525,552,602,631]);
  const pieces=[
    [764585,v(672,3420,4966),.76,-9,.82],[862073,v(342,489,1176),.65,-13,1.56],
    [383110,v(21135,4457,25381),1.14,-12,.69],[174941,v(1606,2840,120),1.26,-18,1.22],
    [764585,v(3422,8637,9722),.89,-15,.89],[862073,v(491,343,488),.71,-18,1.78],
    [383110,v(4458,11910,21135),.79,-16,.72],[174941,v(120,1605,2840),1.16,-20,.91],
    [764585,v(6423,672,3420),1.17,-23,.99],[383110,v(21137,24942,4457),1.34,-21,.75],
    [862073,v(491,1177,347),1.18,-23,1.62],[764585,v(3422,4966,672),1.07,-25,.78],
    [174941,v(1605,120,2840),.96,-27,.82],[383110,v(4458,21135,11909),.93,-31,.87]
  ];
  pieces.forEach(([id,pos,speed,db,scale],i)=>{
    const ratio=i%2?v(1,.925,1.12):v(1,1.08,.94);
    chip(times[i],id,pos,speed*ratio,db,scale*ratio);
  });
  cut(383110,v(4179,4443,11883),v(480,493,472),206,v(.69,.75,.66),-26,930,8600,20,127);
  ride([0,.85,8,.7,16,.4,41,2.1,57,1.35,81,2.4,116,-3.6,143,2.5,275,v(2.9,1.3,1.1),560,v(1.3,-.2,-.55),715,-2.3]);
  finish(v(-2.03,-2.12,-1.91),.664,-10,1.27,42,[[158,.85],[650,2.4,.8],[1480,1.4],[5250,-1.2]]);
});

family('dive',3,'Paper, a cardboard swing and a swish drop with a lip pop into a dirt thud before quickening trowel strokes through soil and leaves.',(v,take)=>{
  begin(562);
  cut(389438,v(1854,538,2185),0,80,v(1.06,1.14,1),v(-8,-8,-7.3),620,9100,v(1,.96,1.4),46);
  cut(523230,v(47,60,37),0,176,tune([0,2,84,1.35,162,.72],v(1,1.045,.95)),-5,165,9400,8,69);
  cut(463763,v(3862,4717,7130),0,177,tune([0,1.51,96,.65,152,.49],v(1,1.08,.94)),-5,190,3600,17,62);
  cut(202230,v(191,188,192),v(26,20,32),145,tune([0,.91,90,.27,137,.24],v(1,1.06,.96)),-4,110,4400,3,79);
  const contact=v(119,111,125);
  const dirt=cut(210867,v(1334,822,1504),contact,164,v(1.01,1.08,.953),0,75,6250,3,74);
  cut(384362,v(1649,13414,12287),contact-v(10,6,12),141,v(.78,.83,.73),-2.3,600,7900,2,63);
  body(dirt,contact,208,-3,tune([0,1.18,54,1,125,.86],v(1,1.07,.945)),[[157,31,0],[269,23,-2],[469,18,-4]],26);
  cut(696531,v(7450,15303,13029),167,367,v(.99,1.05,.94),-9,93,1900,34,60);
  cut(696531,v(7670,15452,13231),v(223,213,228),105,v(.93,.99,.87),-10,285,2700,28,47);
  // Carry grains across the gap between the second and third strokes.
  if(take===2) cut(696531,17702,302,99,.91,-14,369,3490,23,53);
  if(take===3) cut(696531,5243,311,99,.91,-14,369,3490,23,53);
  for(const [t,pos,leaf,r,d,lp] of [
    [v(191,180,193),v(4500,5913,15240),v(13438,16901,15729),v(.93,.97,.88),-5,4650],
    [v(274,268,279),v(5240,6109,16496),v(11227,21554,9960),v(.95,1.03,.916),-6,3350],
    [v(347,342,350),v(6130,4513,14297),v(16128,13421,15233),v(1.05,1.11,1.01),-6,3400],
    [v(411,405,410),v(14352,17679,5237),v(9946,11213,8412),v(1.19,1.22,1.15),-5,4380],
    [v(462,468,457),v(17680,16505,4511),v(16903,15737,13422),v(1.39,1.47,1.34),-5,6950]]){
    const paw=cut(696531,pos,t,83,r,d,126,lp*.63,13,43);
    body(paw,t,94,d-4.8,[0,r*1.14,36,r,82,r*.86],
      [[345,12,0],[547,14,-.5],[875,9,-3]],44);
    cut(260130,leaf,t+1,76,r*.69,d-4.8,630,lp,10,46);
  }
  ride([0,-1,91,-1,118,0,153,0,217,-2.75,259,-1.25,312,-4,472,-2,525,-4.5]);
  finish(v(-3.85,-4.46,-3.51),v(.405,.395,.394),-15,.71,62);
});

family('pop',3,'A cork pop rises over a hollow box knock, a paper flap and a reversed cardboard swing as loose soil and leaves patter down.',v=>{
  begin(493);
  const stop=cut(465450,v(1153,1607,9437.55),v(0,0,.83),149,v(.96,.905,1.02),-1,93,5300,1,51);
  cut(676000,v(136,134,137),0,208,tune([0,.79,62,1.1,166,1.11],v(1,.943,1.062)),-1,330,6800,4,100);
  cut(384362,v(13417,1650,20293),v(2,4,1),134,v(.86,.73,.92),-4,470,9400,1,62);
  cut(389438,v(4118,1780,5383),1,72,v(.84,.9,.79),-6,760,9700,1,42);
  cut(523230,v(237,213,256),1,153,v(-1.31,-1.22,-1.42),-5,180,10200,13,63);
  body(stop,v(0,0,.83),201,-2,tune([0,.83,42,1.29,87,1.33],v(1,.955,1.066)),[[197,28,0],[382,19,-1],[743,13,-4]],15);
  cut(260130,v(11200,15715,21540),v(35,44,31),151,v(.76,.72,.825),-9,620,11300,30,73);
  cut(696531,v(16490,14323,17668),v(101,94,113),185,v(1.38,1.46,1.31),-10,200,5100,27,73);
  for(const [t,pos,r,d] of [
    [v(114,121,103),v(15260,16920,13452),.84,-13],[v(136,152,130),v(13000,15265,16144),.94,-15],
    [v(187,179,174),v(16920,13455,11252),1,-15],[v(216,207,220),v(16150,9991,15265),.73,-17],
    [v(229,234,241),v(13460,21580,13002),1.1,-20],[v(271,263,259),v(15260,11261,22248),1.22,-20],
    [v(309,322,289),v(8410,16143,16917),.96,-21],[v(332,351,327),v(16920,13000,8413),1.17,-23],
    [v(381,373,398),v(13000,8411,15747),.81,-27]]){
    const clod=cut(260130,pos-9,t,66,r,d,440,8800,3,46);
    body(clod,t,83,d-2.4,1,[[533*r,8,0],[986*r,7,-1],[1677*r,5,-2]],27);
  }
  cut(384362,v(9551,21219,5261),v(114,120,110),229,v(.48,.52,.45),-15,550,8700,2,104);
  ride([0,0,15,0,57,-1,102,-2.2,165,-.5,300,0]);
  finish(v(-4.1,-4.85,-4.88),.37,-13,.85,79,[[3150,-1.1],[8460,-1.35]]);
});

family('sprout',3,'A trowel scrape, pulling roots and a carrot snap give way to a rising lip pop, a springy box tap and two paper flicks.',v=>{
  begin(307);
  cut(387083,v(87,38,95),0,136,v(1.19,1.11,1.23),-6,320,11300,1.7,41);
  cut(174941,v(1605,2840,120),1,71,v(1.18,1.08,1.27),-10.7,1250,11300,1,47);
  cut(696531,v(17701,4514,16523),0,91,v(1.45,1.37,1.53),-6,172,6000,5,46);
  const t=v(44,49,39), l=v(121,132,110);
  cut(202230,v(191,190,192),t-1,133,tune([0,.72,35,1.26,65,1.11,93,1.32],v(1,.94,1.06)),0,315,9300,2,53);
  const spring=cut(465450,v(3489,6878,4697),t,135,v(1.57,1.49,1.64),-3,167,7700,1,56);
  body(spring,t,220,-2,tune([0,.82,37,1.29,61,1.08,88,1.22,118,1.17],v(1,.932,1.055)),[[359,32,0],[711,21,-3],[1583,15,-5]],13);
  const leaf=cut(450043,v(3661,5043,17321),l,82,v(1.17,1.08,1.23),-10.3,1070,11200,3,43);
  body(leaf,l,142,-10.2,[0,.87,15,1.13,39,1,58,1.06],[[695,21,0],[1211,16,-2],[2300,12,-4]],16);
  cut(389438,v(2176,4959,1772),v(163,175,154),86,v(1.32,1.26,1.4),-14.5,1000,10300,5,41);
  finish(v(-4.9,-4.89,-4.04),.406,-13,.8,124);
});

// A wide arc with very little weight. The thumb bends the edge of the
// envelope before the flat passes the ear. The trailing corner flutters.
family('swing',3,'A sliding sheet and two paper flicks give a passing swish a fluttering edge.',v=>{
  begin(v(193,181,201));
  const p=v(1,1.083,.926), apex=v(62,55,72);
  const lip=cut(450043,v(6111,10376,854),0,58,p*1.22,-8,640,8900,4,34);
  body(lip,0,81,-11,tune([0,1.26,26,1,77,.76],p),[[504,12,0],[843,8,-2],[1503,6,-6]],29);
  cut(463763,v(7094,7898,2949),0,apex+92,tune([0,1.13,apex-10,1.79,apex+74,.76],p),-1,381,6700,apex-9,88);
  cut(464302,v(1018,1177,844),4,apex+90,tune([0,.66,apex,1.34,apex+70,.85],p),-3.5,702,10400,apex-4,83);
  const fold=cut(389438,v(748,3810,4939),apex-32,89,1.14*p,0,373,7850,21,54);
  body(fold,apex-31,109,-7,tune([0,1.46,32,1,80,.72],p),[[621,11,0],[1092,9,-2],[1870,7,-4]],56);
  cut(450043,v(5044,3660,11855),apex+v(27,21,19),57,p*1.23,-11,1380,9200,5,39);
  ride([0,0,apex,-.3,apex+36,-2,apex+81,-11]);
  finish(v(-12.3,-11.95,-12.1),.259,-19,.47,260,[[978,1.3],[2900,-1.85,.78],[8450,-3.2,.72]]);
});

// Head first, then a smaller, pinched recoil. Keep the two contacts
// close and heavily damped like a knock with a soft knuckle.
family('headbutt',3,'Two muted cardboard taps, a rabbit foot and a muffled carrot snap excite a hollow knock that springs back.',v=>{
  begin(v(163,154,173));
  const p=v(1,1.085,.926),t=v(33,26,38);
  const knuckle=cut(364932,v(3390,339,24),0,123,1.46*p,0,137,2810,1,61);
  cut(386007,v(652,3881,650),1,81,1.16*p,-7,188,2160,.9,45);
  cut(764585,v(3420,673,8637),v(3,5,2),52,.81*p,-10,770,4350,1,37);
  body(knuckle,0,142,-1,tune([0,1.24,17,.916,36,1.055,82,.97],p),
    [[261,21,0],[454,18,-1],[798,12,-2],[1238,8,-7]],16);
  const tip=cut(465450,v(3489,4698,6880),t,73,p*1.52,-12,246,3200,2,47);
  body(tip,t,101,-11,tune([0,.95,23,1.12,59,1.04],p),[[392,13,0],[725,9,-4],[1240,7,-7]],13);
  finish(v(-6.95,-7.7,-7.4),.409,-18,.54,161,[[679,2.1],[2320,-1.3]]);
});

// The tip pierces the crust. A little soil bounces out and the stem
// flexes once, at a different delay for each size. Clear before 100 ms.
family('land',3,'A carrot snap, a tiny box tap and a spade strike give way to a few grains of soil and a rustle of leaves.',v=>{
  begin(v(124,112,135));
  const p=v(.994,1.19,.836),t=v(29,17,48),tip=v(5,1,14);
  const seed=cut(384362,v(9554,21224,1645),0,76,1.31*p,v(-1,-1.4,-3.5),316,8700,.75,45);
  const stem=cut(465450,v(4099,696,3489),tip,74,1.81*p,-3,246,4100,1,48);
  cut(174941,v(120,2841,1607),v(0,9,11),44,.94*p,-7,1250,8520,.65,26);
  body(stem,tip,87,-2,tune([0,1.25,12,1,43,.96],p),[[400,11,0],[768,9,-1],[1389,6,-4]],11);
  cut(696531,v(17701,4530,16537),v(7,4,9),v(85,71,97),1.14*p,-6,362,6110,5,49);
  cut(260130,v(13456,15266,16920),t,48,1.34*p,v(-12,-16,-10),840,9100,1,32);
  body(seed,t,67,v(-13,-12,-15),p,[[739,8,0],[1304,6,-2],[2080,5,-4]],17);
  finish(v(-11.35,-11.7,-10.85),.328,-22,.46,198,[[825,1.6],[3550,-1.35],[8610,-3.9,.7]]);
});

// A box caves in. The broad face gives a low thump and the side panels
// buckle in a staggered series of creases instead of a vegetable crack.
function crease(at,paper,sheet,p,g,span=91){
  const flap=cut(389438,paper,at,span,.68*p,g,390,5850,3,span*.51);
  cut(450043,sheet,at+5,span*.83,.87*p,g-2,839,8500,3,span*.43);
  body(flap,at,span+22,g-3,tune([0,1.13,20,.89,49,.97,83,.75],p),
    [[377,13,0],[723,11,-1],[1043,8,-4],[1849,6,-6]],38);
}
family('hurt',3,'A box kick and two cardboard knocks give a low thud as layers of flapping paper crumple together.',v=>{
  begin(v(352,371,342));
  const p=v(.98,.91,1.045);
  const wall=cut(251648,v(1036,3587,2512),0,229,.93*p,0,71,4140,1.4,118);
  const corner=cut(487999,v(18,19,17),0,148,.84*p,-4,98,3620,2,75);
  cut(465450,v(9438,9829,1606),2,138,.72*p,-3,114,4700,1,74);
  body(wall,0,282,-2,tune([0,1.31,29,.97,104,.82,208,.78],p),
    [[141,44,0],[235,39,-1],[406,29,-1],[647,18,-3],[1128,14,-7]],41);
  body(corner,7,209,-5,tune([0,1.19,42,.95,131,.68],p),[[301,31,-1],[526,27,0],[821,17,-2]],65);
  crease(v(20,14,22),v(1776,4110,1485),v(3656,5046,17324),p,-3,93);
  crease(v(62,78,55),v(2180,4953,5379),v(19085,850,10355),p*.86,-4.5,134);
  crease(v(138,152,119),v(1492,1780,4118),v(5049,11855,3662),p*1.12,-8.5,95);
  cut(450043,v(21884,6122,8836),v(168,185,158),131,.68*p,-16,493,4810,16,85);
  ride([0,0,19,1,58,1.3,125,-1,243,-4]);
  finish(v(-3.65,-3.6,-3.4),.474,-12,.94,96,[[442,2.25,.77],[1530,1.55],[4700,-1.25]]);
});

// A soft preparation leaves the preceding hit exposed. Two stiff folds,
// then paper drags across the tabletop and slips through the opening.
family('down',3,'Flapping sheets, pulled root fibres and cardboard taps fold into a descending paper slide with a muffled swish underneath.',v=>{
  begin(v(677,622,721));
  const p=v(1,1.081,.936),a=v(63,57,79),b=v(181,162,200),c=v(306,264,330);
  cut(450043,v(4910,10357,21873),0,a+61,.78*p,-11,342,6750,11,59);
  cut(389438,v(4108,1774,4957),0,62,.93*p,-14,530,6900,6,37);
  cut(464302,v(650,896,1090),0,b+62,.86*p,-11,270,5000,44,87);
  function hinge(t,pos,rate,db){
    const hinge=cut(465450,pos,t,149,.82*rate,db,131,3300,2,69);
    body(hinge,t,190,db-.7,tune([0,1.24,29,.94,113,.75],rate),
      [[227,27,0],[421,21,-1],[673,16,-3],[1355,9,-6]],23);
  }
  crease(a-23,v(531,2167,4111),v(19074,10366,838),p,-2,131);
  hinge(a,v(3488,4697,4100),1.24*p,-4);
  cut(387083,v(38,53,24),a-8,207,.88*p,-6,558,8290,15,66);
  crease(b-28,v(4116,1779,1488),v(3658,5042,17324),p*.81,-1,121);
  hinge(b,v(6879,4100,7210),.94*p,-2);
  crease(b+v(32,23,47),v(2174,1491,1781),v(8840,21890,3190),p*.74,-7,114);
  const dist=v(338,321,358);
  const slide=cut(464302,v(1031,987,1003),c-65,dist,[0,1.02*p,95,1.45*p,dist-45,.43*p],-3.5,197,5040,93,158);
  body(slide,c-65,dist+14,-4.5,tune([0,1.14,105,1.03,dist-22,.42],p),
    [[339,18,0],[651,14,-2],[1131,9,-4]],dist*.94);
  cut(463763,v(3826,6204,8662),c,dist-36,[0,1.1*p,139,.57*p,287,.345*p],-4,127,3020,57,176);
  hinge(c+v(108,125,133),v(4697,3488,6879),p*.721,-11);
  ride([0,-4,32,-2,a,0,b,1,c,-.4,c+142,-3,c+290,-13]);
  finish(v(-7.35,-7.25,-7.3),.331,-14,1.04,117,[[693,1.2],[2890,-2.2],[8140,-1.7]]);
});

// A whole patch. The soil swells underneath as a travelling front of
// clods lifts, stems tug free and successive pairs of leaves open.
family('patch',2,'Shovelled soil and trowel strokes lift a bed of roots, leaves, snapping celery and paper fronds on rising cardboard resonances.',v=>{
  begin(v(704,751));
  const p=v(1,.931);
  cut(696531,v(15337,7487),0,363,[0,.68*p,193,1.05*p,325,1.42*p],-3,105,4580,9,119);
  const sod=cut(384362,v(23984,8121),4,271,[0,.61*p,95,.78*p,266,1.32*p],-1,87,6330,8,124);
  body(sod,4,347,-2,[0,.71*p,76,.88*p,254,1.59*p],[[169,35,0],[297,26,-1],[496,22,-3],[841,15,-5]],183);
  cut(260130,v(11129,15653),v(36,49),284,[0,.71,162,1.04,256,1.29],-4,478,8670,41,134);
  cut(387083,v(7,28),v(84,101),277,[0,.6,194,1.21,255,1.32],-5,431,9100,17,99);
  cut(696531,v(16411,17594),v(139,160),241,1.18*p,-6,286,7000,68,124);
  for(const [t,pos,box,r,g] of [
    [v(77,94),v(13000,15264),v(4700,4099),.77,-7],
    [v(146,169),v(15749,16916),v(7210,6878),.94,-4],
    [v(213,240),v(13452,22243),v(3489,694),1.2,-4.5],
    [v(264,304),v(16918,13000),v(4099,4698),1.44,-5],
    [v(305,348),v(15264,13452),v(6878,3489),1.63,-6]]){
    cut(260130,pos-6,t,100,p*r,g,427,9900,6,56);
    const root=cut(465450,box,t+1,111,p*r,g-3,167,4900,3,68);
    body(root,t+1,151,g+1,tune([0,.81,26,1.2,54,1.08,101,1.12],p*r),
      [[296,23,0],[554,16,-2],[969,12,-4]],21);
  }
  cut(862073,v(340,484),v(218,268),130,.93*p,-8,995,11500,4,71);
  for(const [t,pos,sheet,r,g] of [
    [v(263,313),v(11216,9955),v(4110,532),1.02,-4],
    [v(355,385),v(21532,11217),v(2175,1780),1.21,-6],
    [v(394,442),v(16137,13445),v(4960,1488),1.33,-8],
    [v(499,541),v(13439,15254),v(533,2181),1.14,-14]]){
    cut(260130,pos,t,133,r*p,g,736,11200,16,73);
    const tip=cut(389438,sheet,t+8,83,r*p,g-2,532,9240,6,43);
    body(tip,t+8,128,g-2,tune([0,.84,20,1.1,66,.96],r*p),[[688,16,0],[1167,14,-3],[2100,9,-6]],30);
  }
  cut(260130,v(9074,8351),v(396,438),238,.87*p,-14,600,9250,29,148);
  ride([0,-1,48,v(-1,-3),125,-1.6,155,-.6,217,.2,269,1.75,307,2.5,341,.1,382,3,423,1.9,538,.9]);
  finish(v(-4.8,-5.1),.4,-12,.95,82,[[625,1.2],[3920,-1.4]]);
});

// A small happy double bite. The first chip is very short, the second
// has a yielding centre. Keep the end of the crunch, drop the chewing.
function bite(t,p,g,snap,teeth,crumb,gap){
  const skin=cut(174941,snap,t,61,1.21*p,g-3,748,12700,.62,32);
  body(skin,t,98,g-5,tune([0,.93,21,1.22,66,1.08],p),[[471,16,0],[870,13,-1],[1410,9,-4],[2260,7,-6]],13);
  cut(106392,29,t+2,126,1.19*p,g,288,11200,1,59,[[958,-2.5,2]]);
  cut(718593,teeth,t+gap-24,111,1.16*p,g-4,469,11900,7,48);
  const pip=cut(202230,191,t+gap,121,tune([0,.87,34,1.28,70,1.38,106,1.24],p),g-5,378,6940,2,58);
  body(pip,t+gap,134,g-4,tune([0,.86,25,1.18,49,1.1,96,1.2],p),[[598,22,0],[1004,14,-1],[1677,11,-4]],28);
  cut(862073,crumb,t+gap+48,78,1.24*p,g-11,1020,12800,1.1,46);
}
family('pickup',3,'A carrot snap and bite, a second crispy bite and a celery fleck surround a short rising lip pop with a springy resonance.',v=>{
  begin(v(217,231,211));
  bite(0,v(1,.945,1.071),0,v(120,2840,1606),v(204,477,342),v(345,490,1176),v(53,66,46));
  finish(v(-7.65,-6.87,-7.47),.405,-15,.69,171,[[1490,1],[4340,-1.9],[8310,-1.7]]);
});

// A little wooden stamp. The pressure of each recorded card strike
// drives the flexing face and the shorter, irregular side modes.
function stamp(t,pos,p,g,hold=1){
  const face=cut(364932,pos,t,148,1.08*p,g-2,122,5630,1.3,78);
  body(face,t,218*hold,g,tune([0,1.09,16,.984,65,1.004,178,.994],p),
    [[327,41*hold,0],[558,32*hold,-2],[944,27*hold,-3],[1726,19*hold,-5],[3018,9*hold,-9]],26);
  return face;
}
// The foil on the stamp has pairs of slightly mismatched modes.
// Keeping the cut audible, and letting modes speak and die at different
// times, makes the glint follow contact. Use the same metal as super_throw.
function gild(face,t,g,p=1){
  body(face,t,515,g,tune([0,.951,32,1,132,1.008,331,.997],p),
    [[483,93,-1],[496,71,-4],[783,86,0],[791,103,-3],[1273,64,-4],[1538,49,-6]],33);
  body(face,t+1,472,g-3,p,
    [[1760,83,-1],[1776,69,-4],[2781,72,0],[2802,87,-3],[4680,51,-1],[5687,48,-5]],29);
}
// Smaller reflections of the light follow the flex of the leaving sheet.
function glint(t,pos,p,g){
  const tip=cut(450043,pos,t,89,p,g-1,885,10800,4,52);
  body(tip,t,242,g,tune([0,.972,26,1.023,91,1],p),
    [[1246,45,0],[1911,39,-2],[2796,51,-3],[3660,39,-4],[4753,32,-6]],39);
}
family('super_gain',1,'A carrot snap, two bites, a lip pop and a celery fleck lead into box taps and paper flicks with modelled wood and foil resonances.',()=>{
  begin(741);
  bite(0,.965,-1.3,1606,211,345,48);
  cut(389438,4044,36,167,[0,.78,102,1.22,151,1.36],-8,489,8460,78,79);
  const mark=stamp(114,879,1.11,0,1.37);
  gild(mark,118,-2.5);
  cut(465450,3489,126,133,1.53,-6,273,5940,1,75);
  glint(177,19082,1.04,-10);
  glint(226,5045,1.18,-13);
  glint(302,3660,1.27,-16);
  glint(415,17320,1.02,-20);
  glint(487,11854,1.25,-25);
  cut(450043,10341,238,269,[0,.87,195,.56],-21,627,9720,59,135);
  ride([0,0,65,-.4,109,-2,142,.6,232,2.6,332,3.8,441,3.2,556,-1]);
  finish(-3.65,.43,-10,1.42,113,[[652,1.2],[3120,-1.7]]);
});

// Four physical actions of a tiny post-office press. Unfold, feed,
// crease, stamp. The last strike opens into a spray of little cuttings.
family('level_up',1,'Paper flicks, a cardboard swing, box strikes, carrot snaps and celery build to a broad stamp with modelled wood and foil resonances.',()=>{
  begin(1176);
  const steps=[
    // time, box strike, scale, dB, page, carrot, sheet
    [0,1130,.89,-5,1778,121,3662],
    [151,4304,1.15,-3.5,2178,1606,5043],
    [264,4646,1.33,-2,4955,2840,19086],
    [486,2425,1.04,0,4111,120,10356]
  ];
  for(const [t,pos,p,g,page,snap,sheet] of steps){
    const last=t===486;
    const mark=stamp(t,pos,p,g,last?1.64:.91);
    cut(389438,page,t+1,last?179:110,.89*p,g-4,365,9240,3,last?95:58);
    cut(174941,snap,t+3,74,1.08*p,g-5,693,11800,.75,54);
    const leaf=cut(450043,sheet,t+23,97,p*1.07,g-7,820,10100,5,55);
    body(leaf,t+23,150,g-6,tune([0,.86,37,1.13,90,1.04],p),
      [[527,23,0],[1058,16,-2],[1491,18,-2],[2894,12,-7]],28);
    if(last)gild(mark,t+5,-1,1.07);
  }
  cut(523230,261,288,228,[0,-.7,167,-1.26,224,-1.13],-6,181,8800,109,47);
  cut(389438,3720,330,219,[0,.82,140,1.21,196,1.44],-6,581,10200,93,64);
  const base=cut(465450,1606,486,228,.87,-1,108,5230,1,133);
  body(base,486,371,-1,[0,1.32,54,1,194,.96],[[151,68,0],[283,58,-1],[460,42,-2],[864,24,-4]],28);
  cut(764585,7370,499,127,1.17,-4,675,11800,1,78);
  cut(862073,334,519,229,1.09,-7,1227,11900,4,117);
  glint(548,3657,1,-7);
  glint(631,5043,1.17,-9);
  glint(677,17321,1.33,-12);
  glint(776,19090,1.19,-17);
  glint(912,11853,1.08,-23);
  cut(450043,21848,628,414,[0,.88,167,1.21,381,.66],-16,710,8840,116,206);
  chip(725,862073,342,1.2,-17,1.04);
  chip(846,764585,3421,1.11,-19,1.3);
  chip(886,174941,1605,1.21,-24,.94);
  chip(984,862073,489,.94,-27,1.14);
  ride([0,2.6,73,2.3,148,1.7,216,1,264,1.3,306,1.25,369,-5,416,-3.7,479,-1,509,0,584,2,720,2.4,987,-.3]);
  finish(-2.2,.505,-9,1.58,82,[[564,1.2],[3100,-1.5],[7140,-1]]);
});
fs.writeFileSync(path.join(__dirname,'notes.json'),JSON.stringify(notes,null,2)+'\n');
