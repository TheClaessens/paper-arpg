#!/usr/bin/env node
// node gold_sounds.js           render and verify the seven masters
// node gold_sounds.js --check   measure existing/ and verify out/ without writing
// Self-contained like loot_sounds.js. The PCM, cutting, contact and room helpers
// come from those sessions. All positions, lengths and decay times are in ms.
'use strict';
const fs = require('node:fs'), path = require('node:path');
const SR = 48000, tau = 2*Math.PI, samples = ms => Math.round(ms*48);
const buffer = n => new Float64Array(n), amp = dB => 10**(dB/20);
const clamp = x => Math.max(0,Math.min(1,x)), smooth = x => (x=clamp(x),x*x*(3-2*x));
const takes = new Map();
let bus, used;
function source(id) {
  used.add(id);
  if (!takes.has(id)) {
    const b = fs.readFileSync(path.join(__dirname,'recordings',id+'.wav'));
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
function body(exciter,at,len,dB,rate,modes,contact=26,rise=.25) {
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
  return mix(edge(y,rise,Math.min(40,len*.3)),at,dB);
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
  fs.writeFileSync(path.join(out,name+'.wav'),b);
}

const out=path.join(__dirname,'out');
const checking=process.argv.includes('--check');
if(!checking)fs.mkdirSync(out,{recursive:true});
const db=v=>20*Math.log10(v);
const rms=x=>Math.sqrt(x.reduce((s,v)=>s+v*v,0)/x.length);

// level.js K weighting and 100 ms window, with a little extra peak room below reveal.
const KNEE=.66, ROOM=.116;
function biquad(x, b0, b1, b2, a1, a2) {
  let x1 = 0, x2 = 0, y1 = 0, y2 = 0;
  return x.map(v => { const y = b0 * v + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2; x2 = x1; x1 = v; y2 = y1; y1 = y; return y; });
}

function loudness(x) {
  const heard = biquad(biquad(x, 1.53512485958697, -2.69169618940638, 1.19839281085285, -1.69065929318241, 0.73248077421585),
    1, -2, 1, -1.99004745483398, 0.99007225036621);
  const span = SR / 10;
  let sum = 0, most = 0;
  heard.forEach((v, i) => { sum += v * v; if (i >= span) sum -= heard[i - span] ** 2; most = Math.max(most, sum); });
  return -0.691 + 10 * Math.log10(most / span);
}

const limit = v => Math.abs(v) < KNEE ? v : Math.sign(v) * (KNEE + ROOM * Math.tanh((Math.abs(v) - KNEE) / ROOM));

// Keep the saturation on the attacks separate from the final playback gain.
// Solve for gain against the original mix so peaks pass through the limiter once.
function finish(drive,room,size,hp,eq=[],top){
  let x=stage(shape(bus,hp,16600,eq),room,size);
  x=roundOff(x,drive/hottest(x,10));
  // Roll off the very top of the brass *after* rounding the attacks.
  if(top) x=filter(filter(x,'lp',top,.5412),'lp',top,1.3066);
  bus=edge(filter(x,'hp',32),.58,32);
}
function level(target){
  let x=bus;
  let gain=1;
  for(let i=0;i<5;i++){
    gain*=amp(target-loudness(x));
    x=bus.map(v=>limit(v*gain));
    if(Math.abs(loudness(x)-target)<.005)break;
  }
  const mean=x.reduce((s,v)=>s+v,0)/(x.length-1);
  for(let i=0;i<x.length;i++)x[i]-=mean*(1-Math.cos(tau*i/(x.length-1)));
  return x;
}
function ride(points){
  for(let i=0;i<bus.length;i++)bus[i]*=amp(ramp(points,i/48));
}
const tune=(curve,factor)=>curve.map((n,i)=>i%2?n*factor:n);

// Check between samples too, using the fractional playback filter at 4x.
function interPeak(x){
  const table=sincTable(1);
  let p=peak(x);
  for(let i=0;i<x.length;i++){
    for(let phase=64;phase<256;phase+=64){
      let v=0;
      for(let j=0;j<40;j++) v+=table[phase*40+j]*(x[i+j-19]||0);
      p=Math.max(p,Math.abs(v));
    }
  }
  return p;
}

// Audit the actual 16-bit masters, including the last sample after dither.
// Both the reference files and these renders have a 44-byte PCM header.
function check(dir,name,min,max,target){
  const b=fs.readFileSync(path.join(dir,name+'.wav'));
  if(b.toString('ascii',0,4)!=='RIFF' || b.readUInt32LE(4)!==b.length-8 ||
     b.toString('ascii',8,16)!=='WAVEfmt ' || b.readUInt32LE(16)!==16 ||
     b.readUInt16LE(20)!==1 || b.readUInt16LE(22)!==1 || b.readUInt32LE(24)!==SR ||
     b.readUInt32LE(28)!==2*SR || b.readUInt16LE(32)!==2 || b.readUInt16LE(34)!==16 ||
     b.toString('ascii',36,40)!=='data' || b.readUInt32LE(40)!==b.length-44 || b.length%2)
    throw Error('Bad PCM header in '+name);
  const x=buffer((b.length-44)/2);
  let clips=0;
  for(let i=0;i<x.length;i++){
    const v=b.readInt16LE(44+2*i);
    if(v===32767 || v===-32768)clips++;
    x[i]=v/32768;
  }
  const ms=x.length/48, pk=db(peak(x)), power=db(rms(x)), k=loudness(x);
  const audible=v=>Math.abs(v)>=.001;
  const head=x.findIndex(audible)/48, tail=(x.length-1-x.findLastIndex(audible))/48;
  const over=db(interPeak(x));
  console.log(name.padEnd(18),[ms,pk,over,power,k,head,tail].map(v=>v.toFixed(2).padStart(8)).join(''),
    String(clips).padStart(5));
  if(dir===out && (!(ms>=min && ms<=max && over<=-1 && Number.isFinite(power) &&
     Math.abs(k-target)<.1 && head>=0 && head<6 && tail<50) || clips ||
     x[0] || x[x.length-1] || x.reduce((s,v)=>s+v,0)!==0))
    throw Error('Check the level, trim or boundaries of '+name);
}
console.log('Sound                    ms    peak      4x     RMS   K/100    head    tail  clips');
console.log('Peaks and RMS in dBFS, K in LUFS, head and tail below -60 dBFS in ms.');
if(checking){
  for(const name of ['land','pickup','drop','drop_rare','reveal'])
    check(path.join(__dirname,'existing'),name+'_1');
  console.log('----- out -----');
}
function family(name,min,max,targets,play){
  const ids=new Set();
  targets.forEach((target,i)=>{
    const file=name+'_'+(i+1);
    if(!checking){
      play((...choices)=>choices[i]);
      for(const id of used)ids.add(id);
      write(file,level(target));
    }
    check(out,file,min,max,target);
  });
  if(!checking)console.log('  '+[...ids].sort().join(', '));
}

// Use just the two milliseconds around the strongest part of the tap to
// excite the brass. The whole recorded tap still plays under the ring.
function strike(x){
  const pk=peak(x.subarray(0,samples(8)));
  const i=x.findIndex(v=>Math.abs(v)===pk);
  return x.map((v,j)=>v*smooth(1-Math.abs(j-i)/44));
}

// Two rims meet. The first light box tap drives the free coin, then a different
// strike catches the coin underneath. Keep both dry attacks. The stamping on
// each disc splits its lowest pair of bending modes a little differently.
// t, tap, second tap, speed, relative level, pitch, free decay, rim split in Hz.
function clink(ground,t,tip,back,speed,g,p,hold,split){
  const h=hold*(ground ? .83 : 1.15), shade=ground?3:0;
  const tap=cut(465450,tip,t,41,speed,g-.8,ground?720:1120,ground?5090:8260,.55,29);
  const catchAt=t+1.6+split*.073;
  const plate=cut(364932,back,catchAt,53,1.03+.36*speed,g-5,ground?448:857,
    ground?3990:7190,.68,39);
  // The upper modes die first, especially when a rim touches the grass.
  const f=1681*p, b=2.25*f-1.5*split;
  body(strike(tap),t,Math.round(132*h),g+.2-shade*.29,1,
    [[f,42*h,-2],[f+split,34*h,-5],[b,37*h,-1.1-shade],
     [b+split*2.7,21*h,-3.8-shade],[3.57*f+split,30*h,-1.9-shade],
     [4.13*f,9*h,-7-shade]],11);
  const other=1.47*f-4.1*split;
  body(strike(plate),catchAt,Math.round(103*h),g-2.8-shade*.36,1,
    [[.366*other,8*h,-2.8],[other,34*h,0],[other+39,16*h,-5],
     [1.89*other,24*h,-1.1-shade],[2.68*other,9*h,-6-shade]],11);
}

// A short intake at the mouth of the pouch, two or three contacts, then a
// fold of paper under the last coin. Vary the gaps separately from the pitch.
family('gold',250,400,[-20.2,-20.6,-20.35,-20.8],v=>{
  const coins=v(
    [[12,4098,879,2.13,-2.7,.926,.88,24],[76,694,339,2.37,0,1.122,1.12,16],
     [131,3489,1933,1.96,-4.9,1.012,.93,31]],
    [[8,1152,1130,2.03,-1.6,.862,.98,19],[91,9437,3108,2.41,0,1.049,1.1,29]],
    [[16,9829,23,2.22,-2,1.046,.76,36],[58,4701,4304,1.92,-1.6,.954,.95,21],
     [146,4099,1933,2.35,-.9,1.174,1.03,26]],
    [[10,1606,2170,2.28,-1.2,1.086,.91,18],[82,6880,339,2.02,-.1,.983,1.11,33]]);
  const last=coins[coins.length-1][0], p=v(1,.93,1.08,.98);
  begin(v(288,267,314,258));
  cut(450043,v(4910,7822,6109,858),0,99,1.21*p,-5.8,516,7420,1.8,71);
  cut(464302,v(1018,1142,973,1059),0,last+47,tune([0,.53,last*.66,1.05,last+35,.61],p),
    -11.4,647,6780,19,64);
  for(const coin of coins)clink(false,...coin);
  const flap=cut(389438,v(761,1849,536,1776),last-10,114,.93*p,-4.4,294,5830,3.8,78);
  body(flap,last-9,119,-8,tune([0,1.09,27,.956,67,.91],p),
    [[435,16,0],[766,12,-2],[1272,9,-3]],32);
  cut(450043,v(11857,23104,3202,8842),last+36,116,1.17*p,-8.8,501,6340,7,82);
  finish(.345,-17.5,.57,266,[[926,1.25],[3570,-2.9,.84]],7660);
});

// The first coins press into leaves, the top ones strike each other more
// freely. Leave room to hear the last one tip flat against the paper.
family('gold_lands',350,550,[-21.1,-21.45],v=>{
  const coins=v(
    [[4,1152,339,1.96,-2,.873,1.02,21],[29,4099,23,2.19,-1.5,1.072,.91,32],
     [46,9829,1130,1.93,-3.5,.918,1.14,17],[83,694,879,2.31,0,1.16,1.38,23],
     [126,6880,4304,2.04,-5,.964,1.23,27],[151,4701,3108,2.17,-6,1.09,.98,16],
     [211,1606,1933,1.99,-9.6,.895,1.22,29],[277,3489,2170,2.26,-14,1.022,1.05,19]],
    [[3,8979,3108,2.16,-1.2,1.014,.96,27],[19,3489,339,1.91,-3.4,.886,1.03,20],
     [61,1606,879,2.26,0,1.131,1.32,14],[94,9437,4646,2.07,-2,.973,1.09,19],
     [116,4098,1130,1.89,-4.3,.851,.84,30],[167,4701,23,2.32,-3,1.064,1.33,26],
     [233,694,1933,1.97,-7.7,.94,1.14,23],[263,1152,339,2.21,-11,1.103,.93,31],
     [318,9829,4304,2.02,-15,.959,1.07,18]]);
  const last=coins[coins.length-1][0], p=v(1,.91);
  begin(last+124);
  cut(260130,v(8406,15261),0,126,1.27*p,-4,350,6360,1,77);
  cut(696531,v(4516,17691),2,197,1.21*p,-5,172,3490,5,111);
  const bed=cut(389438,v(1778,4113),1,123,.81*p,-5.3,247,5490,2,81);
  body(bed,2,137,-6.8,tune([0,1.1,33,.88,91,.83],p),
    [[317,19,0],[521,14,-1],[893,10,-3]],29);
  for(const coin of coins)clink(true,...coin);
  cut(450043,v(6111,21889),v(62,95),149,.94*p,-7,425,5860,11,91);
  cut(260130,v(13448,9946),v(112,127),174,1.08*p,-9,380,5270,9,92);
  cut(450043,v(13660,17321),last-69,95,1.13*p,-14.5,523,6170,4,67);
  cut(260130,v(16142,16914),last-11,132,.83*p,-16.3,357,4570,6,91);
  finish(.332,-18,.61,159,[[671,1.2],[3370,-1.8]],6750);
});

// The broad face hits first. Let a corner rebound with the lighter second
// knock of drop_rare. The 300 / 510 Hz wood sits over dirt and a flexing box.
function parcel(){
  const face=cut(364932,2170,0,211,.88,0,83,5760,1.1,129);
  cut(465450,9437,2,189,.84,-1,119,7530,1.4,109);
  const base=cut(251648,1036,4,236,.93,-4.9,58,1460,2,154);
  cut(504626,423,1,153,1.1,-3,93,4610,2,85);
  cut(450043,19094,1,120,.94,-3.4,534,10300,1.4,73);
  cut(389438,1774,8,149,.77,-3.9,360,8720,3,99);
  body(base,4,352,-3.6,[0,1.28,41,.99,108,.91,212,.89],
    [[102,57,0],[171,51,-1],[273,42,-3],[443,27,-5]],38);
  body(face,1,273,-.8,[0,1.088,21,1,91,.99],
    [[298,45,-1],[511,44,.8],[861,33,-2],[1497,21,-4],[2698,13,-8]],27);
  const tip=cut(465450,3489,98,133,1.22,-5,199,6750,1.1,82);
  cut(450043,5046,103,92,1.02,-7.2,788,10140,1.5,58);
  body(tip,98,198,-5.7,[0,.98,19,1.024,72,.998],
    [[381,38,0],[659,33,-1],[1118,23,-2],[1952,16,-6]],19);
}

// Cardboard pushes air up from beneath the parcel. The paper slide climbs
// through the flaps. Narrower scraps break free in quick succession.
function updraft(){
  const gust=cut(523230,381,95,398,[0,-.46,177,-.78,345,-1.47,398,-1.58],
    -5,131,6790,108,97);
  body(gust,95,452,-7.2,[0,.79,144,.91,281,1.38,398,1.83],
    [[224,24,0],[398,18,-1],[688,13,-3],[1178,9,-6]],552);
  cut(464302,875,118,487,[0,.39,204,.68,348,1.24,450,1.49],
    -9.5,573,8430,148,174);
  cut(389438,4257,105,374,[0,-.59,181,-.91,335,-1.64],-5.3,290,9230,105,81);
  cut(389438,1326,216,337,[0,.81,164,1.29,288,1.75],-6.3,519,10300,84,153);
  for(const [t,pos,speed,g] of [
    [141,8844,.77,-9.6],[224,23102,.88,-9],[293,11856,1.03,-7.5],
    [346,7820,1.21,-6.2],[385,13662,1.34,-5.8],[413,17323,1.49,-6.6],
    [431,3664,1.62,-8]
  ]){
    const scrap=cut(450043,pos,t,104/speed,speed,g,569,10900,2.1,66/speed);
    body(scrap,t,126,g-5,tune([0,.92,32,1.11,77,1.16],speed),
      [[496,19,-1],[829,16,0],[1471,11,-2],[2424,8,-5]],31);
  }
  cut(450043,21963,341,145,-1.15,-7,830,9740,64,43);
}

// Scatter a small part of the chord back into the ring. Cascaded
// all-pass delays soften the reflections without a separate sound source.
function bloom(at){
  let x=shape(bus.slice(samples(at)),242,5800);
  for(const [ms,k] of [[37.21,.66],[29.87,-.64],[19.63,.67],[13.17,.65],[7.81,-.62],[4.09,.61]]){
    const y=buffer(x.length), n=samples(ms);
    for(let i=0;i<y.length;i++)y[i]=-k*x[i]+(i<n?0:x[i-n]+k*y[i-n]);
    x=y;
  }
  add(bus,edge(x,31,151),at+21,amp(-12.5));
}

// The two sides of the box and a broad unfolding sheet drive one chord.
// Let the wood speak immediately, then open the longer paired modes over
// the attacks, from the low fifth to the third in the next octave.
function gild(t){
  const wood=cut(364932,3390,t,259,1.095,-2,121,6820,1.5,165);
  const rim=cut(465450,1606,t+13,193,1.28,-4.1,233,8030,1.7,126);
  const foil=cut(450043,17323,t+6,133,.99,-3.4,763,11200,1.5,87);
  cut(389438,1847,t+1,174,.85,-4.6,356,9860,6,93);
  body(wood,t,467,-2.5,[0,1.057,33,.986,93,1.005,164,.997],
    [[163,59,-3],[324,88,0],[553,76,-1],[943,58,-3],[1618,34,-5],[3018,16,-8]],34);
  body(foil,t+6,797,-6,[0,.981,43,1.004,144,.999,480,.997],
    [[1618,151,-1],[1629,137,-4],[2749,135,0],[2762,123,-3],
     [3887,95,-3],[4631,83,-4],[5597,63,-7]],37);
  body(wood,t+2,1342,-5.2,[0,.983,62,1.003,193,.999,552,1,1203,.999],
    [[324,241,1],[486,256,-1],[490,219,-5],[649,206,-3],[969,193,-4],
     [1298,165,-5],[1942,127,-8]],44,79);
  body(rim,t+13,1303,-6.4,[0,.974,68,1.002,173,1,615,.999,1090,1],
    [[482,202,-3],[809,231,-2.5],[814,224,-4],[974,207,-.5],[1301,189,-3],
     [1621,173,-4],[2264,122,-6]],33,121);
  const page=cut(389438,3964,t+45,317,.74,-8.7,366,8130,64,187);
  body(page,t+45,1252,-9.1,[0,.948,105,1.001,268,1,760,.998],
    [[487,203,-2],[646,223,-1],[810,203,-2.5],[971,211,-2],[1295,187,-3],
     [1619,144,-5],[2431,127,-7],[3240,104,-9]],189,137);

  // The edges of loose cuttings catch the light as the pillar fades.
  cut(464302,1287,t+86,635,[0,-.74,213,-1.06,566,-.54],-19,605,7350,156,353);
  cut(450043,10341,t+247,531,[0,.81,191,1.17,437,.61],-17.5,580,9070,78,289);
  cut(389438,2642,t+449,786,[0,.71,289,.95,714,.54],-24,430,6910,94,452);
  for(const [delay,pos,speed,g] of [
    [68,19093,1.06,-9],[134,5046,1.24,-11],[198,20831,1.32,-13],
    [297,11856,1.19,-13.5],[372,13661,1.38,-17],[515,3201,.93,-17.5],
    [649,3663,1.15,-22],[827,7824,1.01,-27],[1007,23104,.87,-34]
  ]){
    const at=t+delay;
    const fleck=cut(450043,pos,at,116,speed,g,679,10200,3,71);
    body(fleck,at+1,284,g-1.6,tune([0,.964,31,1.008,93,.999],.89+.12*speed),
      [[1339,59,-1],[2059,52,0],[2878,46,-2],[3613,42,-3],[4696,31,-5]],36);
  }
}

family('drop_legendary',1600,2200,[-12.9],()=>{
  const light=504;
  begin(1848);
  parcel();
  updraft();
  gild(light);
  ride([0,.5,39,3,81,1,122,.3,170,-1.6,241,-2.6,308,-1.6,341,-3,396,-1.3,437,-1.9,470,-11,
    light,-1.7,light+38,-1.1,light+131,1.6,light+308,1,light+687,1.1,light+1188,1.3]);
  bloom(light);
  finish(.488,-11.3,1.32,69,[[477,1.7],[977,1.2],[3260,-1.8],[7490,-2.5]]);
});
