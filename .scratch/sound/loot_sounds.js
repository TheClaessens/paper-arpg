#!/usr/bin/env node
// node loot_sounds.js renders out/*.wav and checks the written samples.
// node loot_sounds.js --check compares those files with existing/ without rendering.
// Standalone copy of the cutting, contact, stage and PCM helpers in make_sounds.js.
// Source positions, offsets, durations and decay times are all in milliseconds.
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
  fs.writeFileSync(path.join(out,name+'.wav'),b);
}

const out=path.join(__dirname,'out');
const checking=process.argv.includes('--check');
if(!checking)fs.mkdirSync(out,{recursive:true});
const db=v=>20*Math.log10(v);
const rms=x=>Math.sqrt(x.reduce((s,v)=>s+v*v,0)/x.length);

// The same 48 kHz K weighting, 100 ms window and soft ceiling as level.js.
const KNEE=.7, ROOM=.14;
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
function finish(drive,room,size,hp,eq=[]){
  let x=stage(shape(bus,hp,16600,eq),room,size);
  x=roundOff(x,drive/hottest(x,10));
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
  console.log(name.padEnd(14),[ms,pk,power,k,head,tail].map(v=>v.toFixed(1).padStart(7)).join(''),
    String(clips).padStart(5));
  if(dir===out && (!(ms>=min && ms<=max && pk<=-1 && Number.isFinite(power) &&
     Math.abs(k-target)<.1 && head>=0 && head<10 && tail<85) || clips ||
     x[0] || x[x.length-1] || x.reduce((s,v)=>s+v,0)!==0))
    throw Error('Check the level, trim or boundaries of '+name);
  return power;
}
console.log('Sound               ms   peak    RMS  K/100   head   tail  clips');
console.log('Peak and RMS in dBFS, K in LUFS, head and tail below -60 dBFS in ms.');
const references=[];
if(checking){
  for(const name of ['land','pickup','super_gain','level_up'])
    references.push(check(path.join(__dirname,'existing'),name+'_1'));
  console.log('Reference RMS range (dBFS)',Math.min(...references).toFixed(1),'to',Math.max(...references).toFixed(1));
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
    const power=check(out,file,min,max,target);
    // Full-take RMS includes the decay. Keep a little latitude for differences in length.
    if(checking && (power<Math.min(...references)-1 || power>Math.max(...references)+1))
      throw Error('RMS outside the reference range by more than 1 dB in '+file);
  });
  if(!checking)console.log('  '+[...ids].sort().join(', '));
}

// The first corner slips free, the other curls up against a fingertip.
// A small box tap changes speed along with the flex of the card.
family('stamp',250,400,[-17.3,-17.65,-17.1],v=>{
  const p=v(1,.943,1.064), t=v(63,73,55);
  begin(v(254,272,252));
  const edgeTip=cut(450043,v(3664,17325,5047),0,72,1.16*p,-1.3,720,11100,1,44);
  cut(389438,v(1774,1851,538),v(8,5,12),81,1.07*p,-4,455,8740,4,50);
  body(edgeTip,0,81,-7,p,[[486,12,0],[843,10,-1],[1477,7,-4],[2180,6,-6]],14);
  cut(450043,v(4909,11849,6116),t-31,106,[0,.77*p,68,1.47*p],-9,760,8100,24,58);
  const tap=cut(465450,v(3489,4098,694),t,98,
    tune([0,1.18,26,1.61,64,1.76],p),0,302,6320,1.8,53);
  body(tap,t+.6,188,v(-2.6,-4.7,-3.6),tune([0,.81,26,1.092,55,1.16,117,1.128],p),
    [[567,34,0],[943,26,-1],[1571,19,-2],[2355,11,-6],[3632,8,-11]],22);
  cut(389438,v(761,1490,4953),t+v(7,11,4),65,1.28*p,-6,840,9740,2,50);
  cut(450043,v(11874,13680,17351),t+39,131,.91*p,-15,980,7920,18,82);
  ride([0,0,t-24,0,t,0,t+36,2,t+101,1]);
  finish(.35,-17,.67,213,[[1030,1.3],[3510,-2.7,.91],[7940,-2]]);
});

// The seam splits unevenly. Longer fibres pull first, then a short run of
// close paper ticks gives way to two loose flaps falling apart.
function tear(v,p){
  cut(450043,v(21892,10374),0,153,.89*p,v(-4.1,-3),501,10400,2,69);
  cut(387083,v(38,23),7,233,[0,.76*p,128,1.17*p,202,1.36*p],-4,491,10000,11,63);
  cut(464302,v(1018,933),5,206,[0,.59,152,1.46],-9,832,8900,60,55);
  const ticks=v([13,42,66,79,101,110,122,128,141,148,154],
                [19,58,77,105,124,132,147,155,161,171,178]);
  const paper=[13662,17324,5046,3664,19095,11858,20832,867,23103,3200,4913];
  ticks.forEach((t,i)=>{
    const len=31-i*1.3;
    cut(450043,paper[i],t,len,p*(.82+.053*i),-9+(i%3)*1.5,1180,11300,.77,len*.62);
  });
  const free=v(156,181);
  const flap=cut(389438,v(1489,2154),free,147,.81*p,-2,299,9200,2,83);
  body(flap,free,151,-6,tune([0,.84,36,1.14,102,.91],p),
    [[353,21,0],[657,16,-2],[1011,11,-3],[2075,9,-5]],59);
  cut(450043,v(8849,6109),free+24,152,1.17*p,-6,650,9250,5,92);
}

// Keep the two original knocks in front. The wood follows the pressure
// of the lighter box and the broad face of the other box supplies weight.
function parcelTap(t,tip,face,p,g,hold){
  const knock=cut(465450,tip,t,129,1.23*p,g,162,6860,1,71);
  cut(364932,face,t+4,161,1.42*p,g-2,122,4200,1.6,88);
  body(knock,t+1,254*hold,g-(p<1?2.3:4.1),tune([0,1.073,17,.986,49,1.009,135,1],p),
    [[338,54*hold,0],[579,41*hold,-2],[977,31*hold,-2],[1621,22*hold,-4],[2912,12,-9]],28);
  if(p<1)body(knock,t+6,194,g-4.3,p,[[337,44,0],[674,24,-6],[1155,13,-8]],13);
}
family('gear',700,1000,[-14.8,-15.05],v=>{
  const p=v(1.02,.96), a=v(249,277), b=v(405,453);
  begin(v(778,833));
  tear(v,p);
  parcelTap(a,v(1606,1152),v(3108,4304),p*.916,0,.92);
  cut(389438,v(1849,5350),a+9,129,.89*p,-6,398,9130,4,79);
  cut(450043,v(872,19099),b-82,125,[0,-.8,86,-1.31],-9,776,9350,63,31);
  parcelTap(b,v(9437,9829),v(3390,339),1.275*p,.3,1.41);
  cut(450043,v(17323,3660),b+7,93,1.09*p,-4,684,10800,1.4,64);
  cut(389438,v(1378,4008),b+9,184,.91*p,-8.5,500,9800,23,100);
  cut(450043,v(11852,13652),b+v(94,117),118,1.25*p,-13,769,10100,6,74);
  cut(450043,v(3182,7821),b+v(188,174),156,.86*p,-19,513,7910,12,96);
  ride([0,-1,a-46,-.6,a,0,a+48,1,b,0,b+55,3.8,b+192,3,b+345,0]);
  finish(.425,-12,1.14,102,[[589,1.65],[3150,-1.85],[7400,-1.2]]);
});

// Stick-slip at the hinge. Each release is the same small region of a
// recorded tap. As the lid moves faster the contacts start to overlap.
// Two stiff spots slow the lid down. Fibre noise runs across the gaps.
function hinge(v,t,len,p){
  const slide=cut(464302,v(877,921),t,len,[0,.48,135,.91,230,.58,len-86,1.14,len,.54],
    -12,260,4570,59,91);
  cut(387083,v(38,18),t+13,len-58,[0,.33,108,.62,174,.32,len-60,.63],
    -8,289,6000,18,89);
  const clicks=buffer(samples(len));
  const gap=[0,24,65,10,112,5.7,156,4.2,189,6.8,227,21,266,10,313,5.5,351,3.8,389,5.3,445,22];
  const pressure=[0,-7,34,-1,88,-3,138,0,180,-2,225,-9,277,-1,330,-3,370,-1,432,-7];
  const irregular=[1.11,.94,1.06,1.02,.97,1.08,.96,.91,1.14,.99,.96,1.02,.93];
  for(let ms=0,i=0;ms<len-12;i++){
    const u=ms*445/len, slip=irregular[i%irregular.length];
    const rate=p*ramp([0,.66,143,.95,233,.73,366,1.13,445,.86],u);
    const chip=read(465450,v(4100.4,3491.1)+(slip-1)*1.1,10,rate);
    edge(chip,.66,6);
    add(clicks,chip,ms,amp(ramp(pressure,u))/hottest(chip,2));
    ms+=ramp(gap,u)*slip/p;
  }
  const rub=mix(edge(shape(clicks,249,4580,[[1050,2.1]]),7,36),t,-6.8);
  const strain=tune([0,.83,len*.33,1.12,len*.49,.93,len*.81,1.18,len,.96],p);
  body(rub,t,len+58,-8,strain,
    [[285,14,-2],[481,12,0],[802,9,-1],[1340,7,-3],[2230,4,-7]],len*1.54);
  body(slide,t,len+41,-12,strain,[[507,9,0],[951,6,-3],[1502,5,-4]],len*1.55);
}

family('chest',800,1100,[-16.35,-16.5],v=>{
  const p=v(1,.917), start=v(79,98), span=v(408,459), stop=start+span;
  begin(v(936,1017));
  // Latch tongue, then the lighter click as it clears the rim.
  const catchPlate=cut(465450,v(8979,9829),0,146,1.04*p,0,112,7420,1.1,93);
  cut(364932,v(3390,23),1,160,1.15*p,-2,109,5320,1.4,85);
  cut(450043,v(17323,5045),2,59,1.09*p,-3.5,810,10700,1,39);
  body(catchPlate,0,193,-2,tune([0,1.24,21,1,85,.972],p),
    [[201,33,0],[357,26,-1],[674,20,-2],[1332,12,-5]],21);
  const release=v(44,55);
  const tab=cut(465450,v(4699,4098),release,75,1.55*p,-2,401,8060,.8,46);
  body(tab,release,110,-6,p,[[712,17,0],[1214,20,-2],[2219,15,-3],[3522,9,-6]],14);
  hinge(v,start,span,p);
  // Air escapes just before the lid reaches the stop.
  cut(463763,v(3820,4669),stop-98,259,[0,.73*p,122,1.11*p,233,.63*p],-3,172,4760,81,128);
  cut(389438,v(3984,1350),stop-54,258,.87*p,-3.6,370,10200,47,131);
  const rim=cut(364932,v(4646,3108),stop,204,.95*p,-3.2,84,3870,1.3,115);
  cut(465450,v(7210,6878),stop+6,163,.86*p,-6,103,4500,1,93);
  body(rim,stop,238,-5,tune([0,1.14,31,.99,107,.93],p),
    [[163,40,0],[302,33,-1],[531,23,-2],[983,15,-5]],32);
  const drift=v([13,58,87,139,184,236,264,341],[19,43,98,128,203,221,297,355]);
  const leaves=[19088,3662,11858,5044,13658,17324,7826,3200];
  const speeds=[.81,1.33,.99,1.38,.88,1.07,1.22,.93];
  drift.forEach((delay,i)=>{
    const at=stop+delay, scale=speeds[i]*p;
    const leaf=cut(450043,leaves[i],at,91,scale,-6-i*2.15,615,11000,2.1,58);
    body(leaf,at,101,-12-i*2,scale,[[733,14,0],[1283,11,-1],[2042,6,-4]],17);
  });
  ride([0,0,start,0,start+61,1.5,stop-83,2,stop,0,stop+85,1.8,stop+301,1]);
  finish(.425,-12,.96,78,[[540,1.5],[3100,-1.7],[7720,-1.6]]);
});

// Press the damp gum flat, leave a little air before the postmark.
// The wet detail lives on the pat. The handle hits a dry desk.
family('stick',300,450,[-15.9,-15.7,-16],v=>{
  const t=v(125,143,112), p=v(1,.941,1.063);
  begin(v(351,378,333));
  const paper=cut(450043,v(864,19094,21892),0,91,1.01*p,-6,483,8520,1.6,53);
  cut(385965,v(409,522,457),1,85,.9*p,-5,529,10300,2.5,47);
  cut(383110,v(25378,22388,21134),v(6,10,4),79,.78*p,-7,538,9020,1.1,44);
  cut(202230,192,1,94,tune([0,.69,22,.55,66,.66],p),-6,304,4720,2,53);
  body(paper,0,109,-7,tune([0,1.15,28,.86,84,.81],p),
    [[374,18,0],[631,16,-1],[1267,9,-4]],22);
  cut(464302,v(1048,1112,973),31,t-23,.91*p,-15,448,7090,24,41);
  // The rubber face compresses first, then the desk and handle take the load.
  const pad=cut(465450,v(9437,9829,8980),t,145,.93*p,.4,93,6050,1,82);
  const desk=cut(364932,v(23,339,3390),t+v(3,5,2),168,1.19*p,-.7,86,5470,1.2,94);
  cut(389438,v(1778,2180,4115),t+4,75,.86*p,-2.5,526,9750,1,44);
  cut(465450,v(1606,1152,694),t+v(10,8,13),94,1.31*p,-2,166,5500,1,61);
  body(pad,t,161,v(-4.4,-3.2,-3.3),tune([0,1.27,16,.91,41,1.04,79,.966],p),
    [[313,23,0],[583,18,-1],[966,13,-1],[1871,8,-4]],18);
  body(desk,t+4,214,v(-4.2,-2.6,-2.5),tune([0,1.09,21,1,89,.981],p),
    [[165,36,0],[279,31,-1],[448,26,-1],[815,20,-3],[1479,12,-6]],28);
  cut(450043,v(13661,17323,11856),t+v(39,51,43),92,.8*p,-15,755,8500,3,68);
  const dab=v(-4.1,-1.8,-2.6);
  ride([0,dab,55,dab,t-14,-3,t,-.5,t+15,0,t+35,2.5,t+110,0]);
  finish(.53,-15,.77,85,[[565,2.2],[1330,1.3],[3840,-1.1]]);
});

// An envelope passes edge-on, turns broadside and goes past. The two
// corners of the flap catch the air at different times on each pass.
function fly(t,len,sheet,wing,air,p,g){
  const turn=len*.48;
  const speed=tune([0,.81,turn*.84,1.26,len*.8,.79,len,.67],p);
  cut(463763,air,t,len,speed,g-2,212,4960,turn*.76,len*.54);
  const page=cut(389438,wing,t,len,speed,g,343,9260,len*.25,len*.49);
  body(page,t,len+44,g-4,tune([0,.91,turn,1.24,len,.68],p),
    [[281,27,0],[549,18,-1],[943,15,-3],[1594,11,-7]],len*1.35);
  cut(450043,sheet,t+turn*.47,103,1.09*p,g-.6,782,10100,5,55);
  cut(450043,sheet+59,t+turn*1.24,78,.82*p,g-5,648,9450,8,47);
}

// The raised edge of a little piece of foil flexes with the paper.
function fleck(t,pos,speed,g){
  const tip=cut(450043,pos,t,112,speed,g,717,11800,3.3,67);
  body(tip,t+2,283,g-3,tune([0,.963,23,1.02,108,1],.96+speed*.04),
    [[1298,59,-2],[1977,48,-1],[2779,54,0],[3681,38,-3],[4672,33,-4]],40);
}

// Scatter a small part of the impression back into the ring. Cascaded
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

function seal(t){
  // Shoulder of the handle, flat rubber face, then a little give in the desk.
  const pad=cut(465450,1606,t,245,.846,-1,93,5760,1.2,137);
  const face=cut(364932,2424,t+2,252,1.12,0,107,6830,1.2,143);
  cut(251648,3585,t+6,284,1.19,-5.1,54,1380,2,152);
  cut(465450,8979,t+12,146,1.19,-.7,212,8360,1.2,96);
  cut(364932,3390,t+17,153,1.47,-2.3,312,8640,1.3,100);
  const edgePrint=cut(450043,19094,t+1,158,1.08,-1.7,617,11900,1,77);
  cut(389438,1776,t+6,222,.76,-2,307,9350,2,126);
  cut(450043,3662,t+27,98,1.16,-5.7,937,10800,1.6,64);
  body(pad,t,497,-4,[0,1.31,46,1.01,172,.983],
    [[102,76,-2],[165,87,0],[269,56,-2],[449,46,-2],[797,35,-4]],31);
  body(face,t+3,638,-2.4,[0,1.083,24,.985,80,1.005,215,.998],
    [[324,105,0],[551,84,-1],[941,64,-2],[1642,43,-5],[3018,22,-9]],38);

  // The rigid rim rings first. The paired modes are slightly out of
  // true and the two halves relax at different rates as the paper lifts.
  body(edgePrint,t+3,849,-5,[0,.979,39,1.004,127,1,521,.998],
    [[1631,160,-1],[1643,147,-4],[2774,139,0],[2781,155,-3],
     [3921,96,-4],[4680,80,-3],[5687,61,-7]],36);
  body(face,t+7,1326,-3.5,[0,.972,36,1.002,179,.999,517,1,1157,.999],
    [[327,211,-3],[489,257,0],[494,193,-4],[816,234,-1],
     [821,267,-3],[1307,196,-3],[1954,156,-6]],44);
  const leaf=cut(389438,3982,t+39,318,.72,-7,376,8760,49,175);
  body(leaf,t+39,1230,-8,[0,.956,114,1.001,272,1,741,.999],
    [[491,191,-3],[979,215,0],[985,227,-3],[1309,217,-1],
     [1633,202,-3],[2297,146,-4],[3264,117,-6]],176);

  // Loose cuttings catch the light while the last envelope settles.
  cut(464302,1256,t+109,697,[0,-.52,173,-1.03,628,-.68],-14,687,8480,118,302);
  cut(450043,21798,t+257,603,[0,.72,290,1.07,510,.73],-16,453,9950,101,318);
  cut(389438,2642,t+453,829,[0,.69,277,1.06,760,.5],-25,510,6820,56,396);
  for(const [delay,pos,speed,g] of [
    [63,5044,1.1,-7],[119,17320,1.33,-10],[203,868,1.17,-12],
    [318,11853,1.41,-15],[387,13658,1.06,-17],[552,3201,.84,-20],
    [714,7830,1.16,-25],[906,20830,.97,-31],[1046,23101,.87,-37]
  ])fleck(t+delay,pos,speed,g);
}

family('reveal',2200,3000,[-12],()=>{
  const hit=1216;
  begin(2556);
  cut(450043,3664,0,94,.93,-7,625,10100,1.8,46);
  cut(389438,1850,6,128,.83,-9,370,8840,2,62);
  fly(0,331,10348,1296,3790,.81,-7.3);
  fly(268,291,19070,3907,4627,.93,-6.8);
  fly(502,254,21877,2070,6199,.99,-5.4);
  fly(697,206,846,4870,7100,1.15,-4.7);
  fly(841,167,17317,5306,5451,1.23,-4.3);
  fly(945,142,5039,1714,8640,1.38,-4);
  cut(464302,490,208,836,[0,.55,478,.89,819,1.56],-11,602,8170,206,93);
  cut(523230,75,431,327,[0,.63,133,1,308,.79],-9,124,6920,89,160);
  // Flaps pile up against the press. The broad swing underneath draws
  // inwards and the last paper edge stops just short of the impression.
  const rush=cut(523230,369,775,398,[0,-.61,220,-.92,385,-1.23],-3,105,7370,154,47);
  body(rush,775,419,-6,[0,.71,189,.86,364,1.31],
    [[179,28,0],[311,26,-1],[548,19,-3],[911,16,-6]],484);
  cut(389438,4164,827,336,[0,-.76,217,-1.31,311,-1.59],-3.4,381,10100,136,43);
  cut(463763,2182,992,188,[0,.63,134,1.17,183,1.42],-2,303,6190,91,39);
  fleck(716,11854,1.06,-14);
  fleck(931,13659,1.25,-11);
  fleck(1048,5042,1.34,-8.7);
  cut(450043,21963,1032,148,-1.2,-2.1,601,11000,68,31);
  seal(hit);
  ride([0,2,183,.8,257,-1.6,364,1.1,484,-2,622,.4,699,-1.5,822,-.5,
    939,-1.7,1021,-2,1128,.1,1178,-14,hit-4,-17,hit,0,hit+29,1.2,
    hit+133,3.7,hit+328,4.2,hit+684,2.8,hit+1072,2,hit+1340,.2]);
  bloom(hit);
  finish(.52,-10,1.52,71,[[473,1.7],[987,1.3],[3180,-1.5],[7420,-1]]);
});
