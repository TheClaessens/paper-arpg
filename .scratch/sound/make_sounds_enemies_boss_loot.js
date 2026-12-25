#!/usr/bin/env node
// Run with node out/make.js from the project directory (or node make.js here).
// All offsets, lengths and decay constants in this session are in milliseconds.
// No input other than the original 48 kHz mono float takes in ../recordings.
//
// As in the previous session, a recorded pressure waveform drives every
// resonant layer. Copy of the earlier resampler, filters, box crease,
// stamp, foil, room and output path with adjustable short releases.
// v(a,b,c) picks a performance. Scatter and fibre friction have a
// separate seed for each name and take. Time curves use [ms,value,...].
//
// Mix passes, inspected with 512/2048 point spectra, short envelopes,
// onset detection and a double 340–6800 Hz phone filter.
// 1. The swish masked the plane whistle. Feed the slot from a brighter
//    sliding sheet too. Separate the short ridge catches from the bend.
//    Lift the upper sole modes and leave a path through the slam for
//    individual envelopes. Carry a paper edge through the foil decay.
// 2. Soften the chest hinge and take the box cavity out of the smaller
//    gold panels. Match K-weighted and unweighted energy across takes
//    by adjusting impact drive and output trim separately.
// 3. Balance the nearest tile across rolls and the first 40 ms of the
//    jabs and slam. The boss wind-up fades for just 3.5 ms at 900 ms.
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
function body(exciter,at,len,dB,rate,modes,contact=26,release=40) {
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
  return mix(edge(y,.25,Math.min(release,len*.3)),at,dB);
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
  if(x.length<samples(100) || x.length>samples(3000) || peak(x)>amp(-1.5)
      || b.readInt16LE(44) || b.readInt16LE(b.length-2)
      || peak(x.subarray(0,samples(20)))<amp(-40)) throw Error('Delivery check failed: '+name);
  fs.writeFileSync(path.join(__dirname,name+'.wav'),b);
}
function family(name,count,how,play){
  const ids=new Set(), lengths=[], levels=[];
  for(let take=1;take<=count;take++){
    // The columns are individual performances. No random pitch on the master.
    const v=(...choices)=>choices[take-1];
    seed=Array.from(name).reduce((s,c)=>(Math.imul(s,131)+c.charCodeAt(0))>>>0,1031*take);
    play(v,take);
    for(const id of used)ids.add(id);
    lengths.push(bus.length);
    levels.push(10*Math.log10(bus.reduce((s,v)=>s+v*v,0)/bus.length));
    write(name+'_'+take,bus);
  }
  if(Math.max(...lengths)>1.15*Math.min(...lengths)
      || Math.max(...levels)-Math.min(...levels)>1
      || (name==='boss_wind_up' && lengths.some(n=>n!==43200)))
    throw Error('Check family: '+name);
  notes.push({name,takes:count,how,recordings:[...ids].sort((a,b)=>a-b),synthesised:true});
}
function finish(maxDB,drive,room,size,hp,eq=[],release=32){
  let x=stage(shape(bus,hp,16600,eq),room,size);
  x=roundOff(x,drive/hottest(x,10));
  x=edge(filter(x,'hp',32),.58,release);
  const mean=x.reduce((s,v)=>s+v,0)/(x.length-1);
  for(let i=0;i<x.length;i++)x[i]-=mean*(1-Math.cos(tau*i/(x.length-1)));
  const g=amp(maxDB)/peak(x);
  bus=x.map(v=>g*v);
}
function ride(points){
  for(let i=0;i<bus.length;i++)bus[i]*=amp(ramp(points,i/48));
}
const tune=(curve,factor)=>curve.map((n,i)=>i%2?n*factor:n);

// One buckling panel, with the loose sheet following the stiffer flap.
function crease(at,paper,sheet,p,g,span=91){
  const flap=cut(389438,paper,at,span,.68*p,g,390,5850,3,span*.51);
  cut(450043,sheet,at+5,span*.83,.87*p,g-2,839,8500,3,span*.43);
  body(flap,at,span+22,g-3,tune([0,1.13,20,.89,49,.97,83,.75],p),
    [[377,13,0],[723,11,-1],[1043,8,-4],[1849,6,-6]],38);
}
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

// Individual edges, indexed just ahead of contact. The two sides of a
// sheet give different attacks. Change the spacing with its stiffness.
const pages=[3662,5045,866,4910,11855,17323,19090,21890,8860,10398,13661,14285,20829,21045,5430,3200,23100,7830];
const wings=[1780,540,1490,2183,4115,1160,4966,232,1384,1046,3835,3141,5719,4010,5390,770,4473,1980];
const boxes=[1606,9437,1152,9828,8979,7209,4098,3489,6878,4699,695];
const knocks=[24,338,2170,2424,1933,880,1131,1704,3111,3390,4306,4647,4975];
let seed;
const dice=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296);
const between=(a,b)=>a+(b-a)*dice();
const choose=a=>a[Math.floor(dice()*a.length)];
function leaf(t,i,p,g,d=86){
  const n=i%18;
  const x=cut(450043,pages[n],t,d,p,g,440,10700,2,d*.56);
  cut(389438,wings[(n*5+1)%18],t+6/p,.76*d,.92*p,g-4,350,7700,3,d*.46);
  return x;
}
// An armful of mail. Scatter each little group independently of the
// long underlying sheets. The rings belong to just the nearest corners.
function mail(t,span,count,p,g,gEnd,depth=1){
  for(let j=0;j<count;j++){
    const u=(j+dice())/count, a=t+span*u, r=p*between(.76,1.39);
    const len=Math.min(between(49,108)*depth/r, bus.length/48-a-22);
    const db=g+(gEnd-g)*u+between(-6,1);
    const thin=dice()<.55;
    const flap=cut(thin?450043:389438,choose(thin?pages:wings)-between(0,10),a,len,r,db,440,9200,3,len*.56);
    if(j%5===1)body(flap,a,len+14,db-4,[0,.86*r,23,r*1.12,66,r*.86],
      [[445,12,0],[853,9,-2],[1672,7,-4]],27);
  }
}
// Stick-slip at a loaded hinge. Build a train of uneven friction pulses
// from paper recordings. Each catch loads the next one. Smaller and
// closer slips as the fold closes, with a second skin slipping out of sync.
function stress(t,len,p,g,curve,period,material,stop=false){
  const slide=read(464302,between(620,880),len,tune([0,.31,len*.69,.51,len,.74],p));
  const q=read(389438,material,len,tune([0,.35,len*.75,.63,len,.92],p));
  const x=buffer(slide.length), bites=buffer(x.length), tail=stop?4:Math.min(67,.21*len);
  for(const [w,z,s] of [[slide,1,1],[q,.64,1.43]]){
    const y=shape(w,174,5600);
    const scale=z/hottest(y);
    let next=0, force=1, ms=0,hold=0;
    for(let i=0;i<y.length;i++){
      const m=i/48;
      if(m>=next){
        ms=next;
        const wait=ramp(period,m)*s*between(.77,1.22);
        next+=wait; hold=wait*between(.4,.91);force=between(.52,1.13);
      }
      const a=(m-ms)/hold;
      x[i]+=y[i]*scale*(.036+force*smooth(a*8)*smooth(1-a));
      // Releasing each loaded edge excites a much stiffer ridge.
      const k=(m-ms)/Math.min(hold*.65,5.1);
      bites[i]+=scale*y[i]*force*smooth(k*11)*smooth(1-k);
    }
  }
  edge(x,3,tail);
  const c=tune(curve,p);
  mix(x,t,g-7);
  const lip=shape(edge(bites,2,tail),525,4900);
  // Compensate the patches of quieter paper so the last slips stay
  // distinct. A little torsional flex rides above the main crease.
  let pressure=0;
  for(let i=0;i<lip.length;i++){
    const u=i/lip.length;
    pressure=.9989*pressure+.0011*lip[i]*lip[i];
    lip[i]*=(.41+1.12*u)/Math.sqrt(.027+pressure);
  }
  body(lip,t,len,g+2.2,c,[[533,14,0],[816,8,-2],[1267,6,-5],[1970,3,-8]],len*1.72,tail);
  body(lip,t,len,g-3,tune(c,1.035),[[517,9,0],[968,6,-3],[1419,5,-4]],len*1.72,tail);
  mix(lip,t,g-5);
  body(x,t,len,g,c,[[241,10,0],[405,8,-.4],[671,6,-1],[1126,4,-3],[1659,3,-7]],len*1.72,tail);
  body(x,t,len,g-4.2,tune(c,1.016),[[337,6,-2],[586,7,0],[938,4,-2],[1947,3,-5]],len*1.72,tail);
}
function dent(t,n,r,db,len=165){
  const face=cut(465450,boxes[n%boxes.length],t,len*.86,r,db,110,5300,1,len*.42);
  body(face,t,len,db-.7,tune([0,1.27,19,1,67,.94,151,.9],r),
    [[222,26,0],[393,20,-1],[645,16,-2],[1094,11,-4]],16);
  return face;
}
// Hare combat. The little paired catch at the beginning of a draw
// is the tell even if another impact masks the rising part.
family('wind_up',3,'Sliding sheets and flapping paper drive a rising card creak with little catches of pulled root fibre and a final paper tick.',v=>{
  const l=v(332,351,317),p=v(1,.944,1.059),k=v(205,229,182);
  begin(l);
  crease(0,v(538,1489,4113),v(3660,5046,17320),p*1.12,-4,64);
  const curve=[0,.85,55,.99,k-41,1.28,k,1.24,l-54,1.83,l,1.81];
  stress(4,l-12,p,0,curve,[0,24,k,12,l,5.7],v(1337,3859,2019));
  cut(387083,v(28,37,43),18,l-53,.67*p,-7,537,6740,33,48);
  cut(464302,v(945,892,988),3,l-28,tune([0,.69,k,1.13,l,1.54],p),-11,530,7810,36,43);
  leaf(l-v(77,88,74),v(11,10,4),p*1.24,-4.5,64);
  ride([0,-.8,45,-2,k,1,l-60,3,l-24,1]);
  finish(v(-8.66,-9.41,-9.38),v(.337,.31,.31),-18,.61,159,[[647,1.2],[3120,-2.1]]);
});
family('big_step',3,'A rabbit thump and two box taps drive a heavy card sole as a loose paper cuff scuffs the ground.',v=>{
  const l=v(227,213,239),p=v(1,1.067,.947);
  begin(l);
  const toe=v(28,20,34);
  dent(0,v(1,0,3),p*.96,-.3,187);
  cut(386007,v(650,3880,652),1,129,.89*p,0,102,5200,1,53);
  cut(364932,v(3390,2170,338),toe,144,1.24*p,-5,119,3300,1,83);
  leaf(v(7,11,4),v(2,7,3),.78*p,-5,109);
  cut(450043,v(6115,8759,10344),toe+11,l-toe-23,.91*p,-9,626,7400,19,74);
  finish(v(-6.56,-6.8,-7.07),.414,-16,.69,82,[[510,2],[3740,-1.7]]);
});
family('roll',3,'Rippling sheets and a low passing swish wrap around repeated box taps that rattle like a paper tube over tile joints.',v=>{
  const l=v(773,815,742),p=v(1,.937,1.061),a=l*v(.454,.486,.431);
  begin(l);
  const arc=[0,1.09,a-80,1.22,a+79,.9,l,.76];
  const air=cut(463763,v(3804,6195,4640),0,l-10,tune([0,.29,a,.425,l,.26],p),-4.5,99,2700,103,238);
  body(air,0,l,-5,tune(arc,p),[[162,20,0],[249,19,-1],[409,13,-2],[630,8,-4]],l*1.45);
  cut(389438,v(1354,3792,438),0,l-15,tune(arc,p),-4,272,7950,14,145);
  cut(464302,966,0,l-10,tune([0,.5,a,.65,l,.32],p),-11,347,6500,102,201);
  const beats=v([0,81,151,213,268,320,369,419,478,546,620,696],
    [0,86,163,232,290,346,397,452,517,584,655,732],[0,71,134,193,245,295,341,393,450,512,584,664]);
  beats.forEach((t,i)=>{
    const r=p*ramp(arc,t),close=Math.exp(-(((t-a)/245)**2)),g=-8+close*9+(i%3===0?1:-1);
    const box=cut(465450,boxes[(v(0,4,8)+i*3)%11],t,75,.94*r,g,135,3080,1,52);
    body(box,t,Math.min(110,l-t-1),g-.5,tune([0,1.12,32,.93,61,.96],r),
      [[199,15,0],[366,18,-1],[574,12,-2],[990,7,-5]],15);
    const w=cut(389438,wings[(i*7+v(0,2,6))%18],t+v(12,9,16),49,r*1.11,g,389,7900,2,29);
    if(i%3===1)body(w,t+12,63,g-5,1,[[688,10,0],[1211,11,-1],[2650,7,-4]],15);
  });
  ride([0,-3,a-145,-1,a,1,a+116,0,l-56,-8]);
  ride(v(0,[0,0,390,0,401,-.7,431,-.8,461,0],[0,0,320,0,345,1.08,370,1.08,388,0]));
  finish(v(-7.1,-7.18,-7.44),v(.37,.377,.36),-14,.87,94,[[470,1.8],[3620,-2]]);
});
family('crash',3,'A box kick and a stiff box slap meet a dry carrot snap as flapping paper and pulled root fibres buckle together.',v=>{
  const l=v(421,398,436),p=v(.99,1.055,.938),a=v(47,37,54);
  begin(l);
  const wall=cut(251648,v(1038,3589,2514),0,241,1.16*p,-.5,72,5060,1,147);
  dent(1,v(4,3,0),p*1.17,0,211);
  cut(174941,v(120,2840,1606),v(1,4,2),91,.65*p,-3,660,9710,.7,46);
  body(wall,0,286,-1.6,tune([0,1.07,24,1,116,.97],p),[[164,52,0],[316,36,-1],[565,34,-1],[952,28,-2],[1870,17,-6]],29);
  cut(387083,v(30,18,42),a-17,275,.7*p,-6,453,7100,13,91);
  for(const [i,t] of [6,a,v(105,86,127),v(160,137,182),v(257,226,268)].entries()){
    const n=(v(1,7,14)+5*i)%18;
    crease(t,wings[n],pages[(n+3)%18],p*(1.12-.115*i),[-2,-1,-3,-5,-11][i],i===4?104:123);
  }
  cut(450043,v(21870,10356,19062),l-146,135,.79*p,-20,608,6300,20,86);
  finish(v(-3.5,-3.93,-3.15),v(.51,.447,.598),-11,.92,72,[[889,1.9],[3500,-1.1]]);
});
family('plane_throw',3,'A paper flick launches a swish and a sliding sheet through a whistling fold with little flaps along the trailing edge.',v=>{
  const l=v(282,269,297),p=v(1,1.052,.951),a=v(82,73,91);
  begin(l);
  const wing=leaf(0,v(0,1,5),1.33*p,0,68);
  body(wing,0,103,-2,tune([0,.83,19,1.2,61,.84],p),[[573,13,0],[954,12,-2],[1740,8,-4]],15);
  const air=cut(463763,v(3810,7081,6226),8,l-21,tune([0,1.53,a,1.09,l-38,.63],p),-2,497,7790,38,116);
  const rate=tune([0,.87,a-30,1.17,a+24,1.12,l-57,.74],p);
  body(air,10,l-12,-1.6,rate,[[1482,8.3,0],[1621,4.2,-7],[2839,3.1,-7],[3971,2,-11]],l*1.4);
  const slip=cut(464302,1048,23,l-49,rate,-13,1090,9310,43,109);
  // A thin slot between the halves of the folded nose. Excite with
  // the broadband slide as well as the darker, more distant air.
  const slot=shape(slip,1450,3620);
  body(slot,26,l-32,-3.3,rate,[[1546,10,0],[1651,6,-6],[2988,4,-6],[3541,2,-9]],l*1.47);
  for(let j=0;j<3;j++)cut(389438,wings[j*4+v(2,1,4)],a+12+j*v(32,27,36),52,1.54*p,-12-j*2,780,8410,3,37);
  finish(v(-8.92,-9.46,-9.18),.31,-17,.57,312,[[1350,-.8],[3400,-2]]);
});
family('plane_hit',3,'A pinched carrot tip and a small cardboard tap jab together before two paper corners fold shut.',v=>{
  const l=v(184,173,192),p=v(.986,1.081,.932),a=v(36,29,44);
  begin(l);
  const point=cut(174941,v(2841,1606,121),0,64,1.37*p,-1,844,11000,.58,39);
  body(point,0,106,0,tune([0,1.26,13,.89,52,.71],p),[[692,13,0],[1145,9,-2],[1979,8,-4]],11);
  dent(2,v(7,10,6),1.84*p,-2,107);
  crease(a-14,v(2185,4116,1491),v(5046,3661,19091),p*1.34,-1,72);
  leaf(a+v(39,31,42),v(5,8,7),.89*p,-6,82);
  finish(v(-5.22,-5.62,-5.64),v(.495,.37,.391),-16,.58,206,[[948,1],[4100,-2.2],[7900,-2]]);
});

// The undelivered letters. A flexing mass with two loose panels.
// Contact flattens the air pocket very quickly. Its upper modes stay
// audible over the same pressure wave on a small speaker.
function block(t,n,p,g,len){
  const x=cut(364932,knocks[n%13],t,len*.68,p*.88,g,73,4100,1.3,len*.34);
  const c=tune([0,1.38,29,1,80,.925,178,.875],p);
  body(x,t,len,g,c,[[114,57,0],[207,45,-.5],[363,31,-1],[553,22,-3],[1070,11,-7]],28);
  cut(465450,boxes[n%6],t+4,len*.66,.74*p,g-2,117,5430,1,len*.36);
  return x;
}
function pleat(t,n,p,g,len=220){
  const b=cut(465450,boxes[n%6],t,len*.86,.77*p,g-.5,134,5450,1,len*.53);
  body(b,t,len,g-1,tune([0,1.36,20,1,42,.94,129,.68],p),
    [[183,36,0],[324,28,-1],[490,26,-1],[860,15,-3],[1472,10,-6]],24);
  cut(764585,[7370,4966,8637,673,3421][n%5],t+1,len*.51,.64*p,g-2,690,9420,.8,len*.36);
  crease(t+5,wings[n%18],pages[(n+6)%18],.86*p,g,len*.64);
  leaf(t+len*.23,(n+4)%18,.76*p,g-6,len*.61);
}
// A wavering exhalation in the cavity between the two panels.
function sigh(t,pos,len,g,c){
  const a=cut(463763,pos,t,len,[0,.36,len*.5,.53,len,.23],g-2,103,2900,len*.25,len*.49);
  body(a,t,len,g,c,[[175,22,0],[264,19,-1],[358,15,-3],[529,12,-4],[813,9,-7]],len*1.6);
}
family('boss_wake',1,'Sliding and flapping sheets gather over a hollow swish and a card swing until box strikes and a carrot snap lock the last deep fold.',()=>{
  begin(1850);
  crease(0,2181,3661,.63,-10,178);
  cut(450043,8601,0,622,.72,-10,366,7150,46,141);
  cut(389438,1018,56,759,[0,.43,350,.76,735,.85],-7,229,6840,124,193);
  sigh(79,3770,686,-7,[0,.89,329,1.17,598,.91]);
  mail(25,468,22,.95,-19,-12);
  stress(238,735,.745,-7,[0,.74,312,1.13,429,1.01,673,1.24],[0,62,440,23,730,16],3820);
  for(const [t,i,r,g] of [[263,3,.67,-9],[481,8,.75,-7],[613,5,.82,-6],[761,1,.87,-5],[882,2,.99,-5]]){
    crease(t,wings[i],pages[i],r,g,151);
  }
  cut(464302,507,371,1031,[0,.33,680,.86,1025,1.44],-6,320,7540,142,112);
  cut(389438,3557,563,871,[0,.65,476,1.24,831,1.5],-4,267,9810,251,93);
  cut(450043,19221,684,758,[0,-.64,706,-1.37],-7,535,8370,147,138);
  mail(477,562,48,.84,-15,-9,1.4);
  mail(945,402,83,1.08,-15,-11);
  sigh(643,6106,783,-2,[0,.77,388,1.34,493,1.27,622,1.42,762,1.21]);
  stress(801,580,.96,-5,[0,.97,346,1.44,580,1.68],[0,32,231,20,541,8],1190);
  cut(523230,348,967,495,[0,-.38,410,-.96],-2,110,5900,182,89);
  // A tiny intake of silence makes the lock feel irreversible.
  pleat(1463,0,.775,1,298);
  block(1465,2,.9,1,364);
  cut(251648,42,1465,339,.83,-1,62,2800,1,172);
  mail(1498,190,17,.92,-9,-21);
  ride([0,-1,220,-1,645,1,747,-1,1186,2,1342,1,1433,-12,1462,.5,1506,2,1710,-2]);
  finish(-3.1,.52,-11,1.48,59,[[467,2.1],[1072,1],[3610,-1.9]]);
});
family('boss_wind_up',2,'A box flex, sliding sheets, pulled root fibres and a low swish feed a rising card creak that tightens right up to the slam.',v=>{
  begin(900);
  const p=v(.957,1.038),a=v(284,312),b=v(571,549);
  block(0,v(3,2),.99*p,-6,231);
  crease(1,v(1491,4120),v(3661,5047),.82*p,-5,119);
  const c=[0,.73,a-78,.92,a,1.06,a+40,.97,b-12,1.39,b+42,1.29,805,1.85,898,2.18];
  stress(3,897,.78*p,2,c,[0,44,a,29,b,16,811,9,898,6],v(1730,3550),true);
  stress(113,787,.53*p,-3,[0,.84,210,.99,504,1.45,785,2],[0,53,383,27,787,9],v(3967,1159),true);
  cut(464302,v(555,515),0,900,tune([0,.42,455,.77,871,1.18],p),-11,270,7700,92,4);
  for(const [t,n,r,g] of [[73,v(2,1),.68,-7],[a-38,v(4,5),.82,-4],[b-58,v(9,8),.97,-3],[v(689,718),v(7,3),1.25,-3]]){
    crease(t,wings[n],pages[n],p*r,g,141);
    cut(387083,v(38,51),t,145,.95*p*r,g-2,434,8220,13,51);
  }
  mail(24,777,28,.8,-15,-9);
  const wind=cut(463763,v(3648,6006),119,781,tune([0,.19,405,.34,773,.69],p),-3,132,3300,179,4);
  body(wind,119,781,-4.7,tune([0,.64,428,1.12,664,1.45,778,1.93],p),[[142,27,0],[213,22,-1],[355,17,-2],[490,13,-4]],1340,6);
  cut(389438,v(1218,3730),633,267,[0,.54,190,1.2,267,1.63],-5,336,7700,103,3);
  ride([0,-.6,112,-1,a,0,a+82,-1,b,1,b+84,0,825,3,897,5]);
  finish(v(-6.9,-6.04),v(.39,.414),-16,.84,87,[[460,1.6],[3420,-2]],3.5);
});
// Distinct flying groups. Flat faces catch the air, tip once or twice,
// touch a corner, then pat down flat. No pitch stepped delay copies.
function castLetter(t,d,n,p,g){
  cut(464302,between(879,1108),t,d*.85,[0,.54*p,d*.43,.89*p,d*.81,.38*p],g-6,603,8400,d*.28,d*.48);
  for(const [u,gain] of [[0,-3],[.23,0],[.52,-2],[.84,-5]]){
    const len=Math.min(d*.34,109), f=p*(1.12-.43*u);
    cut(389438,wings[(n+Math.round(u*14))%18],t+u*d,len,f,g+gain,327,7210,5,len*.61);
  }
  const flap=cut(450043,pages[n%18],t+d,94,.85*p,g-4,326,7440,2,52);
  body(flap,t+d,117,g-6,[0,.91*p,49,.7*p],[[415,14,0],[792,9,-2],[1262,7,-4]],28);
}
family('boss_slam',3,'A box kick, cardboard strikes and a heavy fall set a modelled stone floor ringing as a swing and a swish scatter flapping sheets.',v=>{
  const l=v(1108,1051,1157),p=v(1,1.054,.949),n=v(2,3,1);
  begin(l);
  const slab=block(0,n,.91*p,1,432);
  const earth=cut(504626,v(432,436,428),0,354,.735*p,1,92,6500,2,175);
  cut(251648,v(1036,3587,2513),2,412,.93*p,1,45,3800,1,236);
  cut(465450,v(9437,9829,1606),v(12,9,16),227,1.08*p,0,190,6090,1,126);
  cut(364932,v(24,3390,1933),v(36,29,40),288,1.16*p,-2,124,5050,1,160);
  body(slab,1,595,1,tune([0,1.44,41,1.04,163,.91,368,.87],p),[[72,118,0],[139,83,0],[224,61,-1],[377,48,-2],[629,38,-3]],44);
  const edgeHit=cut(389438,v(1779,4115,2182),0,99,1.04*p,1,450,10200,1,60);
  body(edgeHit,0,159,1.4,tune([0,1.18,26,.98,64,.85],p),[[518,23,0],[891,21,-1],[1507,16,-2],[2412,10,-4]],30);
  body(earth,2,414,1.3,tune([0,1.1,61,1,217,.96],p),[[284,64,-1],[474,47,0],[724,44,-2],[1345,31,-3],[2118,22,-6]],62);
  for(let i=0;i<5;i++){
    const t=[0,17,36,69,105][i]*p;
    const j=(v(1,4,0)+i*5)%18;
    crease(t,wings[j],pages[(j+1)%18],p*between(.68,1.02),[0,-1,0,-3,-5][i],154);
  }
  cut(523230,v(68,59,47),6,421,[0,.79,136,.52,365,.33],0,92,6700,28,232);
  cut(463763,v(3856,6207,4685),19,528,[0,.84,132,.48,443,.32],-1,94,4100,55,329);
  cut(389438,v(3758,1319,469),83,560,[0,.63,165,1.22,467,.81],-5,338,9400,72,329);
  mail(24,219,30,.85,-7,-11,1.14);
  mail(207,404,15,1,-11,-19);
  for(const [t,d,j,r,g] of [[139,212,1,1.14,-7],[211,315,7,.87,-9],[373,248,3,1.13,-11],[501,284,9,.94,-14],[652,273,0,1.12,-18]]){
    castLetter(t*l/1110,d*l/1110,j+n,p*r,g+3);
  }
  ride([0,1,14,v(1.48,.24,1.48),22,v(1.7,1.33,1.7),58,1.6,113,.9,167,-1.8,217,-3,340,-1,480,.3,787,1,l,-2]);
  finish(v(-2.01,-1.89,-1.94),v(.77,.937,.832),-10.2,1.53,43,[[160,1],[547,2.6,.79],[1410,1.8],[4180,-1.4]]);
});
family('boss_step',3,'A rabbit thump, heavy box strikes and a box kick bring a stack of flapping and sliding letters down in layers.',v=>{
  const l=v(349,331,366),p=v(.974,1.033,.929);
  begin(l);
  block(0,v(1,3,2),p,0,301);
  cut(386007,v(3880,650,3882),0,168,.76*p,-1,97,4900,1,89);
  cut(251648,v(43,5001,2510),4,233,1.08*p,-2,72,3000,1,135);
  crease(3,v(2183,541,1779),v(3660,5044,17323),.83*p,-2,138);
  const lag=v(48,38,61);
  dent(lag,v(5,1,3),.81*p,-5,170);
  cut(464302,v(1105,966,1198),lag-16,197,.55*p,-11,295,6600,39,92);
  mail(lag-12,124,14,.91,-5,-11);
  leaf(lag+v(132,116,146),v(2,4,7),.77*p,-13,125);
  const sole=cut(465450,v(7209,9438,8979),1,144,1.15*p,v(-.7,-2,-2),251,5290,1,71);
  body(sole,1,176,v(-.5,-2,-2),tune([0,1.22,29,.97,102,.92],p),[[428,29,0],[659,19,-1],[1043,14,-4]],21);
  finish(-4.7,.488,-13,.99,75,[[474,2.7],[1300,1.2],[3940,-2]]);
});

family('boss_unfold',2,'Three box slaps and dry carrot snaps close giant folds with a sliding sheet and a rush of flapping paper between them.',v=>{
  const l=v(856,911),p=v(1,.939);
  begin(l);
  const hits=[v(19,24),v(217,255),v(503,550)];
  for(let i=0;i<3;i++){
    const a=hits[i], r=p*[.94,1.18,.813][i], db=[-1,-1.7,.5][i], n=v([4,1,3],[2,5,0])[i];
    const start=i?hits[i-1]+105:0;
    cut(464302,1168,start,a-start+39,[0,.64,Math.max(1,a-start),1.52],db-8,342,8140,Math.max(3,(a-start)*.71),43);
    cut(389438,wings[n+8]+(a-start)*.79,start,a-start+36,-.79,db-6,227,6900,Math.max(3,(a-start)*.67),34);
    pleat(a,n,r,db,i===2?285:187);
    mail(a+14,115,8,r,db-7,db-15);
  }
  block(hits[2]+3,v(2,3),p*1.04,-3,294);
  leaf(l-173,v(0,7),.76*p,-13,121);
  ride([0,1,80,0,hits[1]-65,-4,hits[1],1,hits[2]-114,-5,hits[2],.4,hits[2]+62,1]);
  finish(-3.9,.46,-12,1.22,77,[[525,1.9],[3800,-1.4]]);
});
family('boss_dive',2,'A cardboard swing and two swishes sweep past with air resonating in the folds as a sliding sheet and loose wing edges flutter.',v=>{
  const l=v(893,947),p=v(1.027,.958),a=v(399,462);
  begin(l);
  crease(0,v(1491,1780),v(5046,3660),p*.72,-9,151);
  const c=tune([0,1.31,a-114,1.49,a-9,1.32,a+119,.77,l,.56],p);
  const w=cut(463763,v(3648,6008),0,l,[0,.49,a-.18*l,.76,a+10,.93,a+156,.41,l,.25],0,109,4900,134,279);
  body(w,1,l-4,-2,c,[[184,19,0],[267,13,-1],[415,14,-3],[697,9,-4],[963,6,-6]],l*1.52);
  cut(523230,v(37,53),a-252,611,[0,.29,225,.58,316,.42,607,.25],0,89,7600,184,287);
  cut(463763,v(4549,8475),a-246,643,[0,.77,206,1.23,383,.54,642,.33],-2,417,7560,136,317);
  const air=cut(464302,v(889,821),69,l-119,tune([0,.53,a-60,1.17,a+55,.45,l,.24],p),-9,442,7400,197,259);
  body(air,69,l-92,-7,c,[[815,6,0],[967,3,-4],[1598,4,-3],[1934,3,-7]],l*1.39);
  cut(389438,v(3694,1318),0,l-14,c,-6,247,8380,141,255);
  let t=v(49,62),i=0;
  while(t<l-115){
    const r=ramp(c,t),g=-5-12*Math.min(1,Math.abs((t-a)/312));
    const x=cut(389438,wings[(v(0,5)+i*7)%18],t,76,.9*r,g,219,7830,4,43);
    body(x,t,99,g-5,tune([0,1.05,31,.94,73,.8],r),[[297,11,0],[451,10,-1],[899,7,-4]],28);
    if(i%2===0)cut(450043,pages[i%18],t+13,73,.96*r,g-3,590,8990,4,42);
    i++;t+=between(43,57)/r;
  }
  ride([0,-2,a-227,-1,a-69,1,a+32,2,a+166,0,l-85,-6]);
  finish(v(-5.14,-5.74),.39,-12,1.25,69,[[420,1.8],[2310,-1.4],[5730,-2]]);
});
family('boss_bounce',3,'A muffled box impact, a rabbit foot and a box strike compress a hollow ball as crushed pepper and layers of paper crunch and spring back.',v=>{
  const l=v(402,426,385),p=v(1,.934,1.061),a=v(106,122,89);
  begin(l);
  const shell=cut(465450,v(1606,9437,9828),0,227,.76*p,0,85,3540,1,125);
  cut(487999,v(31,35,27),0,260,1.3*p,-2,56,1470,2,163);
  cut(386007,v(650,3880,652),2,136,.75*p,-2,118,2830,1,78);
  const c=tune([0,1.27,34,.844,83,.92,a+44,1.21,254,1.23],p);
  body(shell,0,319,1,c,[[133,52,0],[228,45,0],[386,37,-1],[617,26,-2],[960,16,-5]],41);
  cut(385965,v(331,547,841),3,186,.81*p,-5,554,7470,5,95);
  crease(2,v(2183,541,4116),v(3661,5044,17323),.83*p,-2,135);
  mail(17,91,11,.86,-6,-10);
  const rim=cut(389438,v(4957,1766,1474),a,157,[0,.54,118,1.13],-6,300,6920,13,91);
  body(rim,a,188,-5,tune([0,.76,77,1.09,154,1.24],p),[[221,19,0],[382,13,-1],[617,11,-3]],115);
  cut(450043,v(19142,21928,890),a+13,218,-.84*p,-9,451,7770,47,105);
  leaf(l-160,v(9,4,6),.84*p,-16,113);
  finish(v(-4.76,-4.24,-4.09),v(.48,.492,.518),-13,1.03,76,[[510,2.1],[1071,.8],[3670,-2.1]]);
});
// The last envelope is alone. Keep it close and dry enough to read
// after the big cloud, including the return of its bent corner.
family('boss_down',1,'Box taps and pulled fibres let paper folds go one by one before a cardboard swing and swishes lift a shower of sheets that falls to a single soft landing.',()=>{
  begin(2792);
  crease(0,2183,3662,.72,-3,147);
  sigh(0,3773,726,-4,[0,1.23,129,1.11,375,.82,691,.66]);
  for(const [t,i,p,g] of [[17,2,1.17,-2],[246,4,1.01,-2],[405,0,.91,-1],[523,1,.84,-1],[616,5,.76,0],[686,3,.68,-1]]){
    const len=173+44/p;
    cut(387083,31,t,len,p*.84,g-6,451,7400,8,105);
    const seam=cut(465450,boxes[i],t,len,.831*p,g-1,98,3320,2,126);
    body(seam,t,263,g-1,[0,p,48,.85*p,122,.69*p],[[248,39,0],[397,31,-1],[636,16,-3],[911,11,-4]],32);
    crease(t+7,wings[i],pages[i],p,g,148);
  }
  cut(523230,324,439,465,[0,-.34,296,-.92,463,-.57],-3,107,7600,224,153);
  cut(389438,3931,618,703,[0,.79,233,1.42,698,.64],-1,229,9200,136,432);
  cut(463763,6048,514,901,[0,.44,315,1.2,628,.37,900,.21],0,112,5500,217,482);
  sigh(692,4529,846,-3,[0,.67,229,1.13,442,1.26,836,.87]);
  mail(647,183,48,1,-9,-5);
  mail(823,386,59,1.07,-8,-14);
  mail(1154,664,40,.87,-12,-20);
  mail(1712,321,11,.83,-18,-26);
  for(const [t,d,i,r,g] of [[845,247,7,1.39,-5],[977,358,5,1.17,-6],[1143,340,8,.91,-8],[1318,301,3,1.1,-9],
    [1412,431,1,.92,-10],[1629,368,2,1.19,-14],[1845,287,6,.88,-15]]){
    castLetter(t,d,i,r,g);
  }
  cut(450043,10288,1483,607,.77,-17,351,7060,147,301);
  cut(464302,1216,2125,457,[0,-.65,186,-.93,439,-.31],-20,502,6730,100,150);
  for(const [t,i,g] of [[2142,6,-20],[2255,8,-17],[2351,10,-21],[2456,11,-23]])
    cut(389438,wings[i],t,107,.78,g,414,6470,18,68);
  const last=cut(450043,3658,2549,191,.798,-12,236,6780,6,121);
  body(last,2550,190,-15,[0,1.07,45,.84,106,.78],[[324,25,0],[598,18,-1],[1246,12,-4]],37);
  cut(389438,1489,2557,113,.91,-16,546,5800,5,61);
  cut(450043,11855,2625,121,.92,-22,380,6760,4,77);
  ride([0,-1,417,0,616,-1,819,1,1076,.8,1197,-2.5,1281,-1.5,1601,2,2046,1,2418,-2,2514,-7,2552,2,2695,-3]);
  finish(-3.9,.451,-11,1.33,77,[[577,1.6],[3160,-1.8],[6810,-1.3]]);
});

// Parcels. Off-centre first landing, a hop on a corner, a flat return
// and a tiny rattle of the string. The rare wrapping rings on the return.
function parcel(v,p,rare=false){
  const a=v(131,115,146),b=a+v(68,74,60);
  const c=v(3,8,1);
  for(const [j,t,r,g] of [[0,0,.98,0],[1,a,1.26,-4],[2,b,1.04,-8],[3,b+v(35,42,29),.91,-14]]){
    const scale=p*r,len=[121,92,86,74][j], k=(c+j*3)%11;
    const x=cut(465450,boxes[k],t,len,1.36*scale,g-1,199,5370,1,len*.61);
    body(x,t,len+23,g,tune([0,1.07,19,.93,54,1.02,83,1],scale),
      [[323,22,0],[565,15,-.5],[974,11,-3],[1708,8,-6]],15);
    leaf(t+v(3,7,1),(k+1)%18,1.07*scale,g-3,len*.78);
    if(j===0)cut(389438,v(4089,1456,2152),28,a-21,[0,1.04,65,.82],-13,432,7490,11,45);
    if(j===2&&!rare)cut(450043,v(6116,871,10367),t+16,107,.94*p,-16,581,7520,6,71);
  }
  return b;
}
family('drop',3,'Box taps and fluttering paper give a wrapped parcel a hollow hop, two small knocks and a rustling settle.',v=>{
  begin(v(357,338,376));
  parcel(v,v(1,1.054,.94));
  finish(v(-6.84,-7.15,-7.55),.404,-16,.69,155,[[672,1.3],[3400,-2.1]]);
});
family('drop_rare',2,'A paper parcel hops on box taps and settles with a larger card strike that sets modelled wood and foil ringing.',v=>{
  begin(v(807,782));
  const p=v(.973,1.031), b=parcel(v,p,true);
  const face=stamp(b,v(880,2425),1.08*p,0,1.68);
  gild(face,b+3,-1.8,p);
  body(face,b+6,528,-4.2,p,[[325,116,0],[334,98,-2],[649,87,-2],[978,81,-4],[1691,61,-8]],34);
  glint(b+v(53,45),v(3661,5044),1.08*p,-8);
  glint(b+v(127,136),v(19090,17323),1.19*p,-14);
  cut(450043,v(6108,21858),b+76,303,.69*p,-16,524,8170,48,147);
  glint(b+v(303,264),v(11855,8860),p*1.12,-20);
  cut(450043,v(10368,19102),b+273,239,.59*p,-25,462,8400,52,132);
  ride([0,0,b-32,0,b+14,v(1.3,1),b+92,3,b+267,3,b+459,0]);
  finish(v(-4.68,-4.14),v(.414,.456),-11,1.31,116,[[520,1.7],[3070,-2],[7080,-1]]);
});
// The wax seal breaks across its centre. Brittle skin first, then
// the two halves move apart. Small dry chips are much quieter.
function waxBreak(t,g){
  const core=cut(764585,7370,t,152,.79,g,159,7590,.76,94);
  body(core,t,205,g-.5,[0,1.21,17,.94,62,.89],[[289,32,0],[493,24,-1],[798,18,-2],[1540,12,-4]],26);
  cut(174941,1606,t+1,85,1.05,g-1,1040,11100,.67,51);
  cut(764585,3421,t+43,117,.61,g-5,383,7610,1,71);
  for(const [a,i,r,db] of [[61,346,1.26,-9],[89,492,.93,-12],[131,1183,1.52,-14],[196,346,.87,-18]]){
    const chip=cut(862073,i,t+a,59,r,g+db,1180,11300,1,41);
    body(chip,t+a,87,g+db-1,r,[[791,12,0],[1348,8,-2],[2503,6,-3]],13);
  }
}
// Greater area and thinner foil than the little stamp. Longitudinal
// ringing dies sooner than the face. The middle seam beats against
// its neighbour as the foil relaxes. Keep the impact in the foreground.
function giltPanel(t,n,size,g,span){
  // Lighten the cavity in the four smaller panels. The last strike
  // has a separate soundboard below it.
  const face=cut(364932,knocks[n],t,144,1.08*size,g-3,201,6200,1.2,81);
  body(face,t,285,g,tune([0,1.077,16,.984,65,1.004,178,.994],size),
    [[327,58,0],[558,47,-2],[944,37,-3],[1726,26,-5],[3018,16,-9]],26);
  const r=tune([0,1.039,21,.994,97,1.002,260,1,span,.997],size);
  body(face,t+1,span,g+.56,r,
    [[319,span*.201,0],[323,span*.18,-4],[637,span*.158,-1],[956,span*.095,-4],[1369,span*.074,-8],[2017,span*.062,-9]],26);
  body(face,t+8,span*.85,g-4,r,
    [[641,span*.147,-1],[967,span*.124,-2],[1276,span*.112,-2],[1760,span*.092,-4],[2776,span*.076,-6],[4695,span*.059,-10]],32);
  const page=leaf(t+16,(n+3)%18,1.02*size,g-7,154);
  body(page,t+17,span*.6,g-6,size,[[482,79,-1],[507,68,-3],[789,83,0],[1259,61,-4],[2778,49,-7]],71);
  return face;
}
family('drop_special',1,'Sliding paper and a reversed card swing lead into a wax crack made from carrot and celery, then five layered box strikes bloom into wood and foil amid fluttering sheets.',()=>{
  begin(2728);
  leaf(0,0,.88,-12,134);
  cut(464302,731,0,558,[0,.51,293,1.18,546,.39],-9,287,9300,146,153);
  cut(523230,355,20,529,[0,-.32,361,-.97,528,-.44],-9,122,7800,187,172);
  const draw=cut(389438,3790,61,443,[0,.69,303,1.03,417,.82],-11,395,7580,162,165);
  body(draw,61,477,-9,[0,.76,304,1.13,454,1.18],[[276,17,0],[503,14,-1],[885,10,-4]],452);
  waxBreak(615,-1.4);
  cut(450043,3679,669,227,-.87,-9,682,8120,9,142);
  cut(523230,310,706,475,[0,-.32,289,-.9,451,-.47],-7,117,8200,182,155);
  // Five facets of a single opening object. Smaller faces spring out
  // faster. After the catch, the whole base seats with a long bloom.
  giltPanel(839,1,.805,-3,635);
  giltPanel(1054,5,1.083,-2.2,605);
  giltPanel(1226,10,1.364,-1,685);
  giltPanel(1348,9,1.615,-2,573);
  cut(389438,3682,1319,517,[0,.61,292,1.25,487,1.43],-6,407,8990,153,152);
  cut(464302,981,1397,434,[0,.48,204,1.13,405,.73],-10,428,8170,98,193);
  const face=giltPanel(1642,3,1.028,.55,1056);
  block(1642,2,1.14,-2,354);
  gild(face,1649,-2.5,1.04);
  body(face,1643,1058,-1.8,[0,1.097,54,.997,238,1],[[163,169,0],[328,186,0],[491,194,-1],[654,165,-3],[993,144,-6]],43);
  mail(1652,417,20,1,-9,-18);
  for(const [a,n,r,db] of [[1712,0,1.11,-7],[1796,1,1.38,-9],[1957,6,1.19,-12],[2089,4,1.3,-17],[2291,5,1.13,-21]])
    glint(a,pages[n],r,db);
  cut(450043,21803,1929,536,[0,.74,317,.56,534,.4],-17,617,9100,107,286);
  const trim=cut(450043,8777,2148,448,.72,-23,561,8870,108,235);
  body(trim,2158,487,-22,1,[[655,66,0],[982,53,-3],[1646,42,-4],[2783,36,-6]],287);
  ride([0,2,379,3,574,-8,612,3,728,0,838,3.7,1037,3,1232,2.7,1423,2,1562,-4,1641,.25,1751,2.4,2062,3.9,2350,1.9,2694,-5]);
  finish(-2.51,.51,-9,1.72,74,[[567,1.4],[2980,-1.9],[7900,-1.5]]);
});
family('chest',2,'A box tap and carrot snap release a hinge that creaks with sliding paper before a hollow wooden knock and a burst of flapping sheets.',v=>{
  const l=v(774,821),p=v(1.038,.966),a=v(431,470);
  begin(l);
  dent(0,v(6,7),p*1.14,-2,151);
  cut(764585,v(4966,8637),0,99,1.11*p,-5,731,9930,1,68);
  const c=[0,.84,91,1.12,157,.98,281,1.36,a-47,1.65,a,1.41];
  stress(32,a-9,p,-4,c,[0,43,122,24,203,31,a-63,12],v(1335,412));
  const lid=cut(464302,v(756,874),23,a,[0,.42,282,.95,a,1.14],-9,293,6950,67,81);
  body(lid,24,a+15,-4,tune(c,.89*p),[[186,15,0],[299,14,-2],[521,10,-4]],a*1.4);
  stamp(a,v(2170,2425),p*.86,-1,1.1);
  cut(389438,v(4022,1342),a-75,316,[0,.69,126,1.34,270,.87],0,367,8610,57,139);
  mail(a-13,191,15,p,-6,-13);
  leaf(a+v(159,180),v(5,6),p*1.2,-8,123);
  leaf(l-121,v(0,4),p*.93,-15,96);
  const puff=cut(389438,v(2167,1471),a+39,183,[0,.64,103,1.35,169,1.18],-3,346,7030,13,94);
  body(puff,a+39,195,-4,[0,.76,89,1.35,165,1.22],[[336,16,0],[589,13,-1],[875,10,-3]],128);
  ride([0,.2,81,-.6,227,-2,a-60,-3,a-19,-5,a,1,a+91,2,l-101,0]);
  finish(v(-5.52,-5.86),.404,-13,1.11,111,[[504,1.1],[2910,-2]]);
});

// The satchel lining. The smoother slide is the outer leather and a
// low, granular trowel stroke supplies the nap inside. Damped modes
// shift under the thumb. No sustained squeal.
function satchel(t,len,i,p,g){
  const c=tune([0,.66,len*.36,1.14,len*.57,1.23,len,.57],p);
  const x=cut(464302,[961,859,1103][i],t,len,c,g-2,211,4410,len*.4,len*.48);
  body(x,t,len,g-1,c,[[377,7,0],[591,6,-1],[845,4,-3],[1363,3,-6]],len*1.41);
  cut(696531,[15267,17677,4498][i],t,len,c,g,192,3160,len*.34,len*.56);
  cut(450043,[6099,10348,7798][i],t,len,.87*p,g-4,442,7560,len*.19,len*.56);
}
family('take',3,'A sliding sheet and a trowel brushing soil mimic a leather swipe as loose paper and a swish meet a muffled box tap.',v=>{
  const l=v(236,251,224),p=v(1,.941,1.06),a=v(124,139,112);
  begin(l);
  leaf(0,v(0,5,7),1.2*p,-5,83);
  satchel(1,a+71,v(0,1,2),1.16*p,0);
  cut(463763,v(7087,3816,7912),0,a+65,[0,1.44*p,a*.6,1.58*p,a+32,.61*p],-3,371,5310,52,84);
  dent(a,v(8,10,7),1.24*p,-6,109);
  cut(389438,v(1778,4113,538),a-16,103,p*.87,-5,377,6260,4,71);
  ride([0,-1,27,-4,a*.59,1,a-9,-2,a+9,.2,l-40,-6]);
  finish(v(-10.65,-9.86,-10.37),v(.31,.36,.33),-17,.57,184,[[403,1],[3360,-2.1],[7810,-2.8]]);
});
// The brass tongue hits the frame, rebounds off the pin, then stops
// ringing as the strap is drawn tight.
function clasp(t,n,p,g){
  const tip=cut(764585,[4966,3421,8637][n],t,76,1.67*p,g-1,690,11700,.8,53);
  body(tip,t,160,g,p,[[835,22,0],[1425,18,-2],[2393,29,-1],[3526,23,-2],[5180,18,-6]],13);
  const pin=cut(174941,[121,1606,2841][n],t+[29,37,23][n],49,1.42*p,g-3,898,11200,.6,28);
  body(pin,t+[29,37,23][n],112,g-2,p,[[1277,14,0],[2342,20,-1],[3548,16,-3],[5104,12,-7]],13);
}
family('equip',3,'Carrot snaps rattle a modelled brass buckle before a trowel brush and sliding sheets pull like cloth and cardboard taps pat the strap flat.',v=>{
  const l=v(382,404,365),p=v(1,.957,1.067),a=v(225,247,202);
  begin(l);
  clasp(0,v(0,1,2),p,-1);
  dent(1,v(7,8,10),1.56*p,-5,114);
  satchel(42,a-21,v(2,0,1),p,-2);
  cut(389438,v(1560,3850,839),v(70,87,62),139,.81*p,-6,466,7200,44,75);
  const pat=dent(a,v(1,2,0),1.03*p,0,146);
  body(pat,a,151,-2,tune([0,1.15,32,.956,67,.905],p),[[246,22,0],[468,17,-1],[793,11,-4]],19);
  leaf(a+6,v(8,6,2),.89*p,-3,112);
  finish(v(-5.91,-6.24,-5.65),v(.406,.39,.425),-16,.71,138,[[740,1.5],[2740,-1.7],[5710,-2]]);
});
family('socket',2,'A soft box tap, compressed squash and sliding paper yield like warm wax until a box stamp and a tiny carrot snap click into place.',v=>{
  const l=v(489,521),p=v(1.039,.974),a=v(281,307);
  begin(l);
  dent(0,v(9,8),p*.93,-5,178);
  const press=cut(383110,v(4146,11862),0,a+17,tune([0,.71,71,.52,a,.39],p),-4,311,4280,17,68);
  body(press,3,a+26,-2,tune([0,1.14,136,.91,a,.73],p),
    [[264,13,0],[443,9,-1],[648,8,-2],[947,6,-4]],a*1.34);
  cut(464302,v(932,1055),8,a-8,[0,.64,103,.92,a,.37],-6,261,5350,89,61);
  cut(383110,v(21098,22354),a-131,157,.67*p,-6,462,6810,21,80);
  const seal=stamp(a,v(3390,338),.956*p,0,.91);
  body(seal,a,176,-1,tune([0,1.17,35,.95,127,.92],p),[[213,28,0],[398,24,-1],[761,12,-4]],23);
  const catchTip=cut(174941,v(1606,121),a+v(13,9),67,1.32*p,-3,879,10400,.7,37);
  body(catchTip,a+v(13,9),106,-3,p,[[696,16,0],[1174,14,-1],[1962,10,-4],[3210,7,-6]],11);
  cut(450043,v(5045,3663),a+32,117,p*.93,-12,610,6450,3,77);
  ride([0,0,118,1,a-54,2,a-19,-4,a,1,a+63,1]);
  finish(v(-5.02,-5.85),v(.452,.42),-14,.84,123,[[562,1.8],[3620,-2]]);
});
fs.writeFileSync(path.join(__dirname,'notes.json'),JSON.stringify(notes,null,2)+'\n');
