#!/usr/bin/env node
// From the project root run node out/make.js. No runtime dependencies.
// Timings in ms. Source loader, sinc, EQ, layer mixer, modal bank, stage,
// soft knee and PCM writer adapted from the earlier session.
// The only inputs are ../recordings/<id>.wav. Source usage is logged per
// family. Positions and pitch curves are scored per take. The hinge,
// tearing fibres, reflections and dither use fixed local seeds.
//
// Mix notes from the spectrograms and 340–6800 Hz envelope checks
// 1. The press and stamp lost up to 4.7 dB through the phone filters.
//    Thin the low box sound, move the card modes up and add the handle.
//    Pull back the sliding sound before the slot locks.
// 2. At 4.5 steps per second one foot stood out around 1.2 kHz.
//    Change that contact. Choose a lower second knock for both refusals.
//    Separate the letters from the hinge and let the rim catch the rebound.
// 3. Recheck the timing, family levels, repeat cadence and phone band
//    on the actual 16-bit files after the last changes.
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
  if(x.length<samples(38) || x.length>samples(1600) || peak(x)>amp(-1.5)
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
function ride(points){
  for(let i=0;i<bus.length;i++)bus[i]*=amp(ramp(points,i/48));
}
const tune=(curve,factor)=>curve.map((n,i)=>i%2?n*factor:n);

// Match K-weighted energy over the cue. Long integration windows with a
// gate can drop the entire sound of a key press, so include its whole tail.
function loud(x) {
  function biquad(x,a,b,c,d,e) {
    const y=buffer(x.length);
    for(let i=0,u=0,v=0;i<x.length;i++){
      y[i]=a*x[i]+u;
      u=b*x[i]-d*y[i]+v; v=c*x[i]-e*y[i];
    }
    return y;
  }
  const k=biquad(biquad(x,1.535124859587,-2.691696189406,1.198392810853,-1.690659293182,.732480774216),
    1,-2,1,-1.990047454834,.990072250366);
  return 10*Math.log10(k.reduce((s,v)=>s+v*v,0)/x.length)-.691;
}
function finish(level,drive,hp,eq=[],room=-28,size=.32) {
  let x=shape(bus,hp,15900,eq);
  if(room) x=stage(x,room,size);
  x=roundOff(x,drive/hottest(x,10));
  x=edge(filter(x,'hp',37),.68,Math.min(31,x.length/48*.19));
  const mean=x.reduce((s,v)=>s+v,0)/(x.length-1);
  const k=tau/(x.length-1);
  for(let i=0;i<x.length;i++) x[i]-=mean*(1-Math.cos(k*i));
  const g=Math.min(amp(level-loud(x)),amp(-2.2)/peak(x));
  bus=x.map(v=>g*v);
}
function seed(s) {
  return ()=>((s=Math.imul(s,1664525)+1013904223>>>0)/4294967296);
}
// Cut the microscopic fractures out of a longer, much wetter sound.
// Some are grainy and some release almost instantaneously.
const splits=[2918,3397,3536,3874,4196,4342,4460,4788,6984,8168,11912,13811,21139,22166,22395,24945,25216];
function fleck(t,i,p,db,len=19,hp=1530,lp=8580) {
  return cut(383110,splits[i%splits.length]-1.46*p,t,len,p,db,hp,lp,.64,len*.67);
}

// Thumb, nail and fibre. Keep these three matching the lightest contact
// on the outside of the holder, with just the slightest graze of skin.
family('ui_focus',3,'A soft tap on a box flexes a modelled card under a faint brush of sliding and rustling paper.',v=>{
  begin(v(69,66,71));
  const p=v(1,1.053,.947);
  const pad=cut(465450,v(3488,693,6878),0,56,1.99*p,0,369,4200,1.5,35);
  body(pad,.42,58,-4,tune([0,1.13,13,.997,34,.97],p),
    [[581,7,0],[1030,5.8,-1],[1776,4.2,-4],[2960,2.9,-8]],10);
  cut(450043,v(3665,5049,17327),v(.7,1.4,.4),34,.88*p,-7,1190,6620,1,25);
  cut(464302,v(910,780,1160),v(3,1,5),48,.74*p,-14,662,6300,9,36);
  finish(-32.8,v(.343,.246,.21),296,[[3410,-2],[8100,-3]],0);
});

// A convex sticker touches at the centre, then seals out towards the rim.
family('ui_press',3,'A hand tap on a box bends the card while a paper flap, a rustle and tiny squash crackles seal the sticker.',v=>{
  begin(v(128,133,123));
  const p=v(1,.941,1.05), end=v(35,42,30);
  const pad=cut(364932,v(877,1128,4302),0,98,1.56*p,-2,239,4780,1.1,62);
  body(pad,.5,105,-2,tune([0,1.24,15,1,38,.96,68,1.02],p),
    [[373,13,-1],[624,12,0],[995,8,-1],[1819,6,-5]],16);
  cut(389438,v(1778,2183,4115),1,78,.78*p,-5,402,7600,2,47);
  for(const [t,i,g] of [[6,6,-10],[end*.48,2,-13],[end*.73,9,-16],[end+10,1,-18]])
    fleck(t,v(i,i+2,i+4),p*.86,g,24);
  const lip=cut(450043,v(5048,3665,19092),end,67,.81*p,-8,583,7100,1,49);
  body(lip,end,79,-10,tune([0,1.17,21,.94,51,.88],p),[[449,10,0],[798,7,-1],[1479,5,-2]],17);
  finish(-28.5,.341,205,[[253,v(-3,-.6,-.9)],[685,2],[3220,-2],[7550,-2.3]]);
});

// The edge lifts first. The shortening line of glue parts faster and
// faster until the last corner lets go and the loose label curls back.
family('ui_back',2,'Tiny tears from a squash give sliding and rustling paper a sticky pull before the last corner flicks free.',v=>{
  begin(v(186,179));
  const p=v(.973,1.036), free=v(111,102);
  cut(450043,v(5048,3663),0,56,.79*p,-5,410,6770,1,41);
  cut(464302,v(1084,911),0,free+21,tune([0,.36,51,.72,free,1.25],p),-13,426,6200,18,24);
  const curl=cut(450043,v(10302,19007),4,free+46,tune([0,.69,free,1.28],p),-7,344,7530,19,44);
  body(curl,4,free+53,-6,tune([0,.63,38,.82,free,1.36,free+24,1.04],p),
    [[466,7,0],[820,5,-2],[1441,4,-3],[2233,3,-7]],free+27);
  const times=v([3,24,39,57,65,75,82,91,96,101,105],[3,19,36,49,61,73,78,82,89,95,98]);
  times.forEach((t,i)=>{
    const g=[-9,-10,-11,-7,-13,-9,-5,-9,-10,-4,-9][i];
    const tack=fleck(t,v(i+3,15-i),(.54+.055*i)*p,g,19,999,7790);
    body(tack,t,28,g-6,p*(.69+.06*i),[[882,3.8,0],[1631,3,-1],[2588,2.5,-4]],8);
  });
  const snap=cut(389438,v(1854,4116),free,66,1.24*p,0,465,8030,1,49);
  body(snap,free,73,-3,tune([0,1.21,17,.81,33,.98],p),[[546,9,0],[1012,7,-2],[1977,5,-4]],11);
  ride([0,1,14,-3,25,.2,48,-1,free-11,.4,free+8,1,free+41,-2]);
  finish(-29,.284,278,[[824,1.9],[3440,-2.6],[7510,v(-4,-2)]]);
});

// The same sheet in both directions. The free edge makes the brightest
// sound. At the spine the paper is doubled and flexes more slowly.
function leaf(t,pos,scale,g,len=108,attack=5) {
  const x=cut(389438,pos,t,len,scale,g,239,9430,attack,len*.43);
  body(x,t,len+11,g-5,tune([0,1.17,len*.24,.91,len*.68,1.04],scale),
    [[358,10,0],[648,8,-.4],[1155,6,-1],[1937,4,-4]],len*.91);
}
family('ui_open',2,'Two flapping sheets spring open along a bending crease over the sound of paper sliding and rustling.',v=>{
  begin(v(344,328));
  const p=v(.97,1.037), t=v(130,113);
  cut(450043,v(11855,8860),0,105,p,-4,509,8650,1,64);
  leaf(1,v(1776,2181),.76*p,-2,111);
  cut(464302,v(884,1007),9,t+106,tune([0,.43,t+14,1.24,t+100,.94],p),-11,489,6800,69,101);
  cut(450043,v(21792,17166),36,236,1.1*p,-4,460,9900,78,93);
  leaf(t-49,v(4910,3780),1.08*p,0,156,40);
  leaf(t+v(51,62),v(535,4110),1.22*p,-4,111);
  cut(450043,v(3660,5043),t+v(84,91),88,1.2*p,-12,680,9100,4,63);
  ride([0,v(0,-1.7),39,-.8,66,-4.4,t,1,t+31,-2,t+61,1.4,t+98,1.8]);
  finish(-28.8,.26,214,[[548,1.9],[3300,-2.5,.81],[7700,v(-3,-4.5)]]);
});
family('ui_close',2,'A sliding sheet and two flaps fold against a muted cardboard tap that resonates through the spine.',v=>{
  begin(v(282,295));
  const p=v(1.04,.976), t=v(156,169);
  cut(450043,v(19088,5042),0,117,1.18*p,-4,583,8650,3,78);
  cut(464302,v(1218,946),1,t+21,tune([0,1.15,75,.9,t,.44],p),v(-10,-8),384,6510,31,42);
  leaf(v(19,31),v(3781,1729),1.02*p,-3,122,26);
  leaf(t-26,v(4100,1476),.74*p,0,108,19);
  const shut=cut(465450,v(6877,4098),t,98,1.06*p,-1,172,5100,1,70);
  body(shut,t,114,-4,tune([0,1.11,21,.96,58,.92],p),[[267,14,0],[480,13,-1],[936,9,-3]],13);
  ride([0,.2,63,0,t-45,-3.6,t+1,v(1,-.8),t+29,v(1.5,-1),t+85,-8]);
  finish(-28.5,v(.31,.358),159,[[278,v(0,-1.7)],[610,1.3],[3400,-2.3],[8150,v(-3.9,-2)]]);
});

family('ui_refuse',2,'Two pairs of muted box taps make the hollow sides vibrate, with the second knock a little lower.',v=>{
  begin(v(244,256));
  const p=v(1.035,.965), t=v(97,108);
  function knock(at,pos,corner,s,g){
    const x=cut(364932,pos,at,116,1.28*s,g-1,215,2530,1.3,70);
    cut(465450,corner,at+1.6,63,1.28*s,g-8,409,3080,1,41);
    body(x,at,143,g,tune([0,1.12,15,1,57,.953],s),
      [[256,20,-1],[438,18,0],[743,13,-1],[1320,7,-4]],17);
  }
  knock(0,v(3389,4975),v(6878,4100),1.139*p,v(-2,-.7));
  knock(t,v(1932,4646),v(3488,694),.931*p,0);
  finish(-29.5,.354,188,[[272,-1.1],[661,1.9],[2100,-2.4]],-24,.4);
});

// A rubber face on a short wooden handle. A broad, soft foot of
// pressure, a wrinkle of ink, then a short elastic lift and paper tack.
function imprint(t,p,g,pos,box,paper,up) {
  const x=cut(364932,pos,t,174,1.05*p,g-2,146,5340,1,103);
  const handle=cut(465450,box,t+2,126,1.19*p,g-2,154,4280,1,77);
  cut(389438,paper,t+3,98,.78*p,g-3,605,8700,2,71);
  body(handle,t+3,153,g-4,p,[[482,21,0],[816,17,-1],[1320,13,-2],[2040,8,-5]],19);
  body(x,t,217,g,tune([0,1.28,21,.951,51,.99,107,1.01],p),
    [[196,25,-2],[358,27,0],[607,19,-1],[967,14,-2],[1620,8,-5]],22);
  cut(202230,191,t+up,106,tune([0,.57,33,.92,92,.98],p),g-8,320,4630,2,67);
  const tip=cut(450043,up>96?3663:5047,t+up+3,97,1.08*p,g-7,574,9220,2,60);
  body(tip,t+up+3,192,g-5,tune([0,.84,30,1.096,53,1.04,89,1.07],p),
    [[424,32,0],[718,30,-1],[1217,24,-3],[2110,18,-4],[3070,12,-8]],21);
  return x;
}
family('point_spent',2,'Box strikes and a paper flap drive a rubber stamp with a rising lip pop and a bright paper lift.',v=>{
  begin(v(328,341));
  imprint(0,v(1.03,.973),0,v(2170,2424),v(1152,1606),v(2184,4116),v(93,106));
  cut(450043,v(21878,17151),v(41,54),142,1.22,-14,664,8670,41,83);
  ride([0,0,30,0,75,1,135,v(1.2,2),191,2.5]);
  finish(-25,v(.425,.49),124,[[267,v(0,-1.3)],[573,2.6],[1320,1],[3550,-1.5]],-21,.57);
});

family('slot_set',2,'Paper slides into a cardboard groove and a carrot snap locks it against a springy box tap.',v=>{
  begin(v(239,253));
  const p=v(1.042,.964), t=v(123,138);
  cut(450043,v(17323,11856),0,58,1.21*p,-10,790,7500,2,39);
  const rail=cut(464302,v(1048,840),0,t+8,tune([0,.42,t*.71,1.23,t,.86],p),v(-9,-7),327,7240,32,17);
  body(rail,0,t+39,-8,tune([0,.86,t*.72,1.31,t,1.16],p),[[520,6,0],[938,5,-1],[1567,4,-4]],t*1.35);
  cut(450043,v(21788,17042),2,t,1.38*p,-8,572,7760,40,28);
  cut(465450,v(3489,4100),t-v(19,24),57,1.92*p,-9,478,4610,1,34);
  const stop=cut(465450,v(7210,8980),t,93,1.57*p,0,199,6140,1,66);
  body(stop,t,113,-2,tune([0,1.1,14,.98,39,1.02],p),
    [[313,15,0],[586,13,-1],[1090,9,-.6],[2260,8,-2],[3794,5,-7]],11);
  cut(174941,v(120.9,1606.5),t+1.3,54,1.16*p,-3,900,9730,.72,36);
  cut(450043,v(3666,5050),t+v(14,11),52,1.56*p,-12,1260,8010,1,38);
  ride([0,-.5,29,-1.8,t-31,-.5,t-12,-2.2,t,1.3,t+11,1.3,t+24,0]);
  finish(-28.3,.403,180,[[871,1.5],[3210,-2],[7040,v(-3.4,-2)]]);
});

// The misaligned edges of the same embossed foil as the earlier rewards.
// A high glancing light lives on the edge while the backing flexes below.
function foil(x,t,p,g,d) {
  body(x,t,d,g,tune([0,.963,36,1.008,94,1.026,206,1.016],p),
    [[483,d*.145,-2],[496,d*.129,-5],[783,d*.169,0],[791,d*.182,-3],[1273,d*.136,-3],[1538,d*.114,-5]],35);
  body(x,t,d*.91,g-2.8,p,[[1760,d*.12,-2],[1776,d*.115,-5],[2781,d*.13,0],
    [2802,d*.158,-3],[4680,d*.089,-2],[5687,d*.062,-5]],29);
}
function glint(t,pos,p,g){
  const x=cut(450043,pos,t,82,p,g,799,11100,3,56);
  body(x,t,190,g-1,tune([0,.95,27,1.023,91,1],p),
    [[925,29,-1],[1246,33,0],[1911,25,-2],[2796,39,-3],[3660,29,-4],[4753,21,-6]],33);
}

family('set_out',1,'A box stamp and lip pop lead into paper and squash pulling taut, carrot snaps, a cardboard swish and a satchel thud with rising foil shimmer.',()=>{
  begin(1224);
  imprint(0,.94,-1,3390,9437,1491,88);
  // Pull the bow through the knot and let the two tails whip past.
  const bow=cut(464302,782,156,261,[0,.36,73,.61,184,1.34,249,1.58],-7,305,7440,69,75);
  body(bow,156,290,-7,[0,.65,160,1.08,220,1.4,270,1.01],
    [[399,8,0],[822,6,-1],[1258,4,-3],[2210,3,-4]],270);
  cut(450043,17090,163,246,1.13,-6,538,7870,65,56);
  for(const [a,i,r] of [[221,1,.59],[257,4,.72],[288,9,.79],[307,6,.86],[320,10,.88],[336,5,.96]])
    fleck(a,i,r,-9,24,790,7400);
  cut(174941,120,349,69,1.23,-4,634,10000,1,44);
  leaf(352,4958,1.13,-4,116);
  leaf(402,2171,1.39,-9,91);
  // Weight goes over the shoulder. The strap tightens before the bag
  // hits. The buckle and contents travel further than the flap.
  cut(523230,29,381,344,[0,.51,186,1.04,318,.64],-4,120,8400,109,91);
  cut(463763,3784,401,327,[0,.62,119,1.32,295,.57],-3,146,4490,116,122);
  cut(450043,21807,449,312,.77,-9,355,7190,45,177);
  const strap=cut(464302,1216,479,198,[0,-.55,139,-1.23,187,-.86],-7,420,6690,84,54);
  body(strap,479,223,-6,[0,.69,155,1.24,207,1.13],[[388,13,0],[664,10,-1],[1303,8,-3]],198);
  cut(764585,3420,609,121,.68,-6,428,5800,1.6,81);
  cut(251648,41,651,240,1.17,-2,91,2290,3,139);
  const bag=cut(465450,1606,652,203,.88,-1,123,5590,2,112);
  body(bag,652,292,0,[0,1.26,41,.93,114,.978],
    [[167,44,0],[311,37,-1],[520,33,-2],[883,19,-4]],29);
  leaf(667,1773,.71,-3,148);
  const clasp=cut(364932,878,703,147,1.87,-3,280,7060,1,91);
  cut(174941,1606,710,72,1.09,-7,870,10900,1,48);
  foil(clasp,703,1.086,-3,498);
  const lift=cut(389438,3767,710,232,[0,.74,132,1.43,208,1.14],-10,458,9150,66,119);
  body(lift,710,324,-7.3,[0,.82,80,.97,165,1.31,213,1.34,276,1.32],
    [[455,34,0],[781,29,-1],[1283,23,-3],[2006,17,-6]],226);
  glint(765,19087,1.03,-9);
  glint(822,5044,1.15,-11);
  glint(857,3660,1.31,-14);
  glint(975,17323,1.22,-21);
  ride([0,1,137,1,232,-2,312,0,363,2.1,433,-4,524,-1,566,.1,606,-2,665,0,709,2,776,2,924,4,1170,0]);
  finish(-22.8,.433,84,[[499,1.6],[1280,1.2],[3420,-2],[8120,-1.8]],-12,1.17);
});

// Keep the sole flat. There is no separate toe or pitched rebound here.
// Vary which side of the slot grazes the flagstone and how much it drags.
family('step',6,'Each box tap sets cardboard and stone vibrating briefly while sliding paper and loose soil make the scuff.',v=>{
  begin(v(88,91,86,92,89,87));
  const p=v(.98,1.052,.924,1.01,.966,1.072);
  const foot=cut(465450,v(3488,693,4097,6877,9437,7209),0,68,
    p*v(1.39,1.43,1.27,1.31,1.31,1.29),0,223,3620,2,45);
  body(foot,.65,76,-4,p,[[329,10,0],[582,8,-.4],[892,6,-2],[1488,4,-5]],14);
  // Upper modes of a hard floor are damped by the broad cardboard pad.
  body(foot,.13,45,v(-8.5,-10,-10,-10,-11,-10),v(1,1.02,.985,.99,1.015,1.01),
    [[818,6,-2],[1432,4.7,0],[2351,3.8,-1],[3519,3,-4],[4611,2,-7]],10);
  cut(696531,v(17702,4523,15273,5260,16537,14357),v(0,4,1,3,1,2),v(74,79,73,78,76,71),
    1.24*p,v(-7,-8,-7.5,-6.5,-8.5,-6.9),410,5550,5,53);
  cut(464302,v(840,1022,743,1147,958,1260),v(3,0,6,0,7,5),v(54,63,51,65,56,59),
    v(.72,.58,.67,.61,.67,.64),v(-12,-13,-13,-14,-13,-14),789,6100,9,38);
  ride([0,0,9,v(-1,0,0,0,0,.7),17,v(.1,0,0,-1.3,0,-.8),37,v(1,0,.5,-.4,0,-1)]);
  finish(-32.4,v(.413,.26,.25,.26,.28,.25),214,[[792,1.6],[3010,-2.2],[7410,-3]],-23,.43);
});

// Flap and latch. Drive a stationary cast shell and a separate, smaller
// plate. Hard contacts have a shorter pressure pulse and excite more modes.
// The stop changes the boundary conditions of the flap and damps it.
function iron(at,len,contacts,db,stop,scale) {
  const x=buffer(samples(len)), rim=buffer(x.length);
  for(const [j,[t,width,force]] of contacts.entries()) {
    const n=samples(width);
    for(let i=0;i<n;i++) {
      const strike=force*Math.sin(Math.PI*i/n)**1.5/n;
      x[samples(t)+i]+=strike;
      // Rebound shifts the point of contact toward the free edge.
      rim[samples(t)+i]+=strike*[.41,-.92,1.14,-1.31][j];
    }
  }
  // [Hz, time to decay by 1/e, coupling at contact in dB]
  body(x,at,len,db,1,[
    [228,66,-2],[401,83,0],[412,55,-5],[693,54,-3],[1016,51,-3],
    [1543,44,-6],[2138,26,-9],[3320,18,-11]
  ],len*.85);
  body(x,at,len,db+(stop?-2.5:1),scale,[
    [496,stop?37:70,-1],[769,stop?46:94,0],[784,stop?30:64,-5],
    [1326,stop?28:55,-1],[1947,41,-4],[2842,32,-3],[3018,26,-6],
    [4419,25,-5],[5842,15,-8],[7271,9,-13]
  ],len*.85);
  // The rolled lip rattles against a loose pin on each bounce.
  body(rim,at,146,db-(stop?6:8),scale,
    [[1511,16,-1],[2357,13,0],[3144,11,-1],[4021,8,-2],[5039,8,-4],[7026,5,-6]],91);
  mix(edge(shape(x,670,8600),.18,7),at,db-7);
}
// Torque builds unevenly as the knuckle sticks and slips along the pin.
// A spring under changing load chatters against it. The friction impulses
// get closer together mid-swing and die as the stop takes the weight.
function hinge(at,len,p,g,s) {
  const rand=seed(s), friction=buffer(samples(len));
  for(let t=1;t<len-4;){
    const speed=ramp([0,.18,len*.36,1,len*.71,.72,len,.11],t);
    const n=samples(.24+.44*rand());
    const slip=(.3+rand())*smooth(t/24)*smooth((len-t)/38);
    for(let i=0;i<n;i++)friction[samples(t)+i]+=slip*Math.sin(tau*i/n);
    t+=(.56+rand()*1.97)/speed;
  }
  const pull=tune([0,.865,len*.28,1.08,len*.56,1.026,len*.81,1.18,len,.97],p);
  body(friction,at,len+39,g,pull,[[519,6,0],[955,5,-.4],[1578,8,-1],[2562,4,-5],[4173,3,-8]],len*1.23);
  body(friction,at,len+109,g-4,[0,.964,len*.72,1.014,len,1.007],
    [[469,24,-1],[728,26,0],[1108,22,-2],[1194,18,-4],[2905,12,-7]],len*1.27);
  mix(edge(shape(friction,400,3670),5,16),at,g-5);
}
family('postbox',2,'A modelled iron flap rattles on a sticky spring hinge with muted box impacts at the stops and loose paper sliding and fluttering inside.',v=>{
  begin(v(628,646));
  const p=v(1,1.012), t=v(228,248);
  iron(0,351,[[2,.26,1],[v(9,12),.21,-.51],[v(15,18),.18,.27]],-4,false,p);
  cut(465450,v(3489,4100),0,69,1.49,-8,283,6820,1,44);
  hinge(32,t-21,p,-8,v(711,217));
  cut(464302,v(819,992),v(81,96),142,tune([0,.43,82,.94,129,.62],p),-17,374,6780,65,71);
  cut(450043,v(21843,17211),v(92,105),148,.97*p,-12,413,7630,39,86);
  leaf(t-49,v(2143,3800),.84*p,-10,98,27);
  // Positive main stop, negative rebound, loose catch returns to rest.
  iron(t,369,[[1,.68,1],[v(24,22),.39,-.44],[v(39,35),.32,.23],[v(47,44),.27,-.11]],0,true,p);
  cut(465450,v(9438,9829),t,123,.93*p,-5,128,4480,1,75);
  const latch=v(74,81);
  iron(t+latch,286,[[1,.25,.82],[v(13,17),.22,-.56],[v(22,28),.19,.25],[v(27,34),.18,-.12]],-8,false,p);
  leaf(t+20,v(4951,1764),.84*p,-7,107);
  cut(450043,v(19032,10345),t+89,233,.89*p,-7,430,8460,51,117);
  cut(450043,v(5045,3662),t+v(204,189),132,.94*p,-12,491,8110,3,82);
  cut(464302,v(1307,1089),t+98,234,[0,-1.1,83,-.76,221,-.35],-14,393,6050,42,144);
  ride([0,1,44,-1,81,-2,148,-.5,t-14,-4,t+6,1,t+59,-2,t+latch,1,t+106,0,t+172,-1,t+207,1]);
  finish(-24.6,.324,124,[[570,1],[2760,-1.6],[4760,-1.2]],-15,.8);
});

// A tear is a succession of local failures. Let some strands go in
// bunches and leave others briefly carrying the whole load. The sheet
// sounds underneath the breaks. Woven ribbon resists longer at the selvage.
function tear(t,span,p,g,s,woven) {
  const rand=seed(s);
  const x=cut(385965,woven?(p<1?428:351):399,t,span+8,tune([0,.66,span*.36,.94,span*.67,.83,span,1.39],p),
    g-4,794,8560,17,28);
  cut(464302,woven?824:998,t,span+2,tune([0,.51,span*.46,.91,span*.78,.69,span,1.2],p),g-9,367,6810,48,31);
  cut(450043,woven?(p<1?21772:17117):19044,t,span+11,.92*p,g-6,525,8940,28,47);
  body(x,t,span+57,g-4,tune([0,.72,span*.39,1.1,span*.67,.91,span*.96,1.28,span+43,.72],p),
    [[346,7,0],[617,6,-.4],[994,5,-2],[1604,4,-3],[2671,3,-6]],span*1.35);
  for(let d=0;d<span-4;) {
    const load=ramp([0,.57,span*.31,.91,span*.49,.78,span*.61,.44,span*.78,.94,span,1.31],d);
    const db=g-8+rand()*7+9*(load-.86), r=(.48+rand()*.45)*p*load**.34;
    const thread=fleck(t+d,Math.floor(rand()*splits.length),r,db,20+rand()*13,660,9500);
    body(thread,t+d,37,db-(woven?2:5),r,
      [[758,4,0],[1482,4,-.3],[2228,3,-2],[3920,2,-4]],11);
    d+=(2+rand()**1.5*(woven?11:17))/load;
  }
}
function twang(x,t,p,g,d){
  // Rapid loss of tension after the string breaks. Stiffness spreads
  // the upper partials, with a much faster decay than the lower ones.
  body(x,t,d,g,tune([0,1.31,13,1.1,38,.96,84,.81,d,.71],p),
    [[432,d*.174,0],[871,d*.138,-.8],[1339,d*.11,-3],[1846,d*.085,-4],[2480,d*.064,-7]],13);
}
family('parcel',1,'Carrot and celery snaps twang like string as paper, pepper and squash rip apart to reveal a card with a box tap and ringing foil.',()=>{
  begin(1220);
  // Pinch and snap the string, let the knot land on the wrapper.
  cut(450043,3663,0,124,.81,-7,417,8950,1.8,66);
  cut(464302,798,0,107,[0,.4,92,1.01],-9,632,8360,16,24);
  const cord=cut(764585,4965,74,114,1.23,0,453,10200,.9,67);
  cut(862073,490,77,83,1.05,-5,974,12100,1,46);
  twang(cord,74,1.32,-1,195);
  leaf(123,2182,.82,-7,91);
  cut(465450,3489,148,88,1.45,-11,247,5510,1,59);
  // An uneven tear along the top seam splits into two loose leaves.
  leaf(198,4108,.8,-5,129);
  tear(215,303,1.17,-2,15635,false);
  cut(389438,3794,368,211,.84,-4,310,8830,49,82);
  leaf(478,1771,.8,-1,164);
  cut(450043,21820,471,246,.94,-5,643,9790,72,109);
  leaf(566,4947,1.16,-3,134,18);
  // The card slides out, taps the rim and catches the light.
  cut(464302,932,541,212,[0,.59,152,1.39,202,1.19],-9,379,7860,82,56);
  cut(389438,2107,617,170,1.11,-5,491,10000,66,79);
  const rim=cut(465450,6879,704,157,1.31,-.5,160,6750,1.1,93);
  body(rim,704,232,0,[0,.88,34,1.18,68,1.1,147,1.15],[[321,36,0],[569,28,0],[988,24,-2],[1601,16,-3]],19);
  foil(rim,706,1.14,-.6,494);
  cut(862073,344,719,113,1.18,-5,800,9740,1,73);
  glint(735,3662,1.015,-6);
  glint(799,19086,1.19,-9);
  glint(846,17320,1.34,-12);
  glint(941,5044,1.32,-18);
  const corner=cut(450043,11860,1013,92,.94,-23,464,9070,1,69);
  body(corner,1013,140,-23,[0,.96,31,1.11,92,1.04],[[685,21,0],[1211,18,-2],[2240,10,-4]],18);
  cut(450043,10399,858,248,.79,-17,601,8300,42,138);
  ride([0,1,58,0,80,2.5,112,1,195,0,263,1,373,-3.3,438,0,520,-1.7,601,-1,683,-4,705,1.7,835,3.8,998,5,1110,.3]);
  finish(-23,.48,125,[[604,2.2],[3220,-2],[7630,-3]],-13,1);
});

family('ribbon_tear',2,'Paper, pepper, squash and pulled plant fibres stretch over a vibrating ribbon until two carrot snaps release the ends.',v=>{
  begin(v(571,597));
  const p=v(1.014,.945), t=v(369,396);
  leaf(0,v(2183,4115),.69*p,-5,96,2);
  cut(387083,v(38,13),0,239,.86*p,-6,453,7660,9,83);
  tear(17,t-17,p,-1,v(5513,7514),true);
  leaf(t-94,v(3762,4896),.85*p,-5,154,53);
  const end=cut(764585,v(7369,4965),t,135,.91*p,0,208,11200,.91,91);
  cut(174941,v(1606,2840),t+v(7,5),83,1.1*p,-4,1035,11170,1,54);
  twang(end,t,.89*p,-3,174);
  body(end,t,169,0,tune([0,1.43,17,1,73,.81],p),[[231,23,0],[392,19,-1],[736,15,-2],[1485,11,-4]],15);
  leaf(t+13,v(1852,1490),1.27*p,-5,112);
  cut(450043,v(17323,3659),t+v(60,47),116,1.13*p,-14,772,9100,4,67);
  ride([0,1,46,-2,t*.32,.8,t*.56,-1,t*.63,-5,t*.79,1,t-18,-1,t,3,t+28,2,t+133,0]);
  finish(-23.6,.416,127,[[661,1.7],[3430,-2.1],[7510,-2.6,.75]],-16,.73);
});

// A root springs up through soil, winds round the ankle under increasing
// tension, then drags it back down with the weight of the rabbit.
family('roots',3,'Pulled plant fibres, soil and snapping celery drive a woody creak before a rabbit thump and a box strike land together.',v=>{
  begin(v(331,349,315));
  const p=v(1,.943,1.067), t=v(167,182,154);
  cut(696531,v(17702,16535,15271),0,139,1.21*p,-4,193,6710,4,81);
  cut(862073,v(342,489,1181),1,59,.79*p,-7,771,8970,1,41);
  const wood=cut(387083,v(1,33,42),0,t+67,tune([0,.57,t*.51,.97,t*.89,1.14,t+45,.69],p),
    -2,174,8950,1.1,53);
  // Each slip releases a few strands. The intervals shrink as the root
  // winds tighter. The actual plant crackle drives the bending modes.
  const fibres=buffer(samples(t));
  const rand=seed(v(3511,7339,1358));
  for(let d=9;d<t-12;d+=(4.5+rand()*3.5)*(1-.63*d/t)){
    const k=samples(d);
    for(let j=0;j<93;j++)fibres[k+j]=wood[k+j]*Math.sin(Math.PI*j/93)**2;
  }
  body(fibres,0,t+53,-6.5,tune([0,.72,t*.45,1.03,t*.55,.95,t*.94,1.35,t+20,1.1],p),
    [[364,10,0],[592,11,-1],[1038,9,-2],[1843,5,-4]],t*1.35);
  body(wood,0,t+76,-3,tune([0,.74,t*.37,1.11,t*.54,1,t*.85,1.46,t+35,1.07],p),
    [[253,13,0],[432,11,0],[755,9,-2],[1419,8,-3],[2051,6,-6]],t+73);
  // Shorter, thinner roots grip a little at a time.
  const teeth=v([18,48,68,86,99,124,138,145],[22,54,78,91,117,131,150,159],[12,39,62,70,102,115,127,132]);
  teeth.forEach((a,i)=>{
    const x=cut(387083,[103,44,159,204,104,158,43,105][i],a,32,(.64+.096*i)*p,-10+i*.85,680,7360,1.2,21);
    body(x,a,51,-11+i*.84,(.74+.088*i)*p,[[548,7,0],[959,6,-1],[1683,4,-4]],14);
  });
  const pull=cut(465450,v(4097,6877,7210),t,126,1.01*p,-1,126,4870,2,81);
  cut(386007,v(650,3880,649),t+v(3,5,7),91,1.13*p,-3,180,4700,2,57);
  body(pull,t,158,0,tune([0,1.43,23,.94,59,.89,95,.96],p),[[205,23,0],[371,20,-1],[638,13,-1],[1195,9,-4]],21);
  cut(862073,v(490,1181,343),t+v(2,7,4),85,.83*p,-5,798,10100,1,61);
  cut(696531,v(5260,4527,14351),t+16,127,.79*p,-8,348,6410,14,79);
  ride([0,v(0,1,1),44,0,t-52,v(0,0,-1),t-24,v(-1,-1,-2.8),t+2,v(-1,.7,1.6),t+49,1]);
  finish(-24.6,v(.47,.38,.35),113,[[589,1.6],[1410,1],[3610,-1.8],[7960,-2.4]],-16,.62);
});

family('grow',3,'Trowelled soil and a pulled root squeak into a tiny lip pop with a springy centre and a fleck of leaf.',v=>{
  begin(v(202,213,194));
  const p=v(1,.941,1.069), t=v(57,66,52);
  const dirt=cut(696531,v(17700,4523,16533),0,t+45,tune([0,.94,t,1.84],p),-6,323,6940,3,42);
  cut(387083,v(99,38,151),0,t+35,1.31*p,-8,662,8850,2,44);
  body(dirt,0,t+43,-7,tune([0,.62,t*.75,1.34,t+13,1.47],p),
    [[553,7,0],[958,6,-1],[1462,5,-4],[2360,4,-7]],t+20);
  const pip=cut(202230,191,t,105,tune([0,.99,26,1.44,62,1.29],p),0,379,7860,1.2,71);
  body(pip,t,133,-2,tune([0,.84,21,1.25,43,1.06,76,1.13],p),
    [[498,17,0],[861,12,-2],[1598,9,-4],[2343,6,-7]],16);
  cut(260130,v(15260,16915,13452),t+v(27,21,32),77,1.32*p,-12,816,9150,2,52);
  finish(-30.4,.358,228,[[893,1.25],[3180,-2.1],[7600,-2.6]],-21,.49);
});

family('sting',3,'Slivers of snapping celery and torn squash set tiny thorns vibrating over a crackle of dry leaves.',v=>{
  begin(v(158,164,151));
  const p=v(.994,.934,1.053);
  cut(260130,v(13452,15263,16917),0,127,1.21*p,-6,835,9600,2,85);
  const thorn=cut(862073,v(344,491,1183),1,62,1.23*p,-2,1180,11100,.8,45);
  body(thorn,1,48,-5,p,[[683,6,-1],[1242,5,0],[1960,5,-.4],[3570,4,-3]],13);
  const times=v([0,8,19,24,38,51,55,72,83,109],[0,6,16,29,34,45,62,67,92,113],[0,11,17,20,33,40,52,68,75,99]);
  times.forEach((t,i)=>{
    const r=p*[1.21,.86,1.46,1.14,.91,1.37,.78,1.04,1.26,.94][i];
    const g=[-2,-7,-4,-1,-5,-3,-9,-8,-11,-16][i];
    const tip=fleck(t,v(i+3,15-i,i+8),r,g,25,970,10910);
    body(tip,t,41,g-3,r,[[889,4,0],[1607,3.8,0],[2681,3,-1],[4487,2.4,-5]],9);
  });
  finish(-31,.335,467,[[1260,2.7],[3960,-2.3],[8730,v(-4.9,-3.2,-4)]],-24,.42);
});
fs.writeFileSync(path.join(__dirname,'notes.json'),JSON.stringify(notes,null,2)+'\n');
