#!/usr/bin/env node
// Run node out/make.js. All takes are read relative to this script.
// This session renders the environmental loop only. No packages, no other scripts.
// Float WAV reader, sinc playback, biquads and envelope helpers from earlier/make.js.
'use strict';
const fs = require('node:fs'), path = require('node:path');
const SR = 48000, tau = 2*Math.PI, samples = ms => Math.round(ms*48);
const buffer = n => new Float64Array(n), amp = dB => 10**(dB/20);
const clamp = x => Math.max(0,Math.min(1,x)), smooth = x => (x=clamp(x),x*x*(3-2*x));
const takes=new Map(), used=new Set();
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
function edge(x,a,r){
  for(let i=0;i<x.length;i++)
    x[i]*=smooth(i/samples(a))*smooth((x.length-i-1)/samples(r));
  return x;
}

// The little gap in the hedge. All distances on the timeline are in ms.
// Separate streams so a change to the paper won't move the rest of the garden.
function dice(seed) {
  return (a=0,b=1)=>{
    seed=(Math.imul(seed,1664525)+1013904223)>>>0;
    return a+(b-a)*seed/4294967296;
  };
}
const duration=63500, N=samples(duration);
const stereo=()=>[buffer(N),buffer(N)], field=stereo(), near=stereo();
function wrap(i){return (i%N+N)%N}
function put(bus,x,t,pan,g) {
  const pos=(pan+1)*Math.PI/4, l=g*Math.cos(pos),r=g*Math.sin(pos);
  let k=wrap(samples(t));
  for(let i=0;i<x.length;i++){
    bus[0][k]+=x[i]*l;bus[1][k]+=x[i]*r;
    if(++k===N)k=0;
  }
}
function rms(x){
  let e=0;for(let i=0;i<x.length;i++)e+=x[i]*x[i];
  return Math.sqrt(e/x.length);
}
// Run a little of the preceding lap through each IIR before keeping audio.
function roundFilter(x,hp,lp,eq=[]){
  const n=samples(500),p=buffer(N+n);
  p.set(x.subarray(N-n));p.set(x,n);
  return shape(p,hp,lp,eq).subarray(n);
}

// Where the wind rises, time to reach the hedge, time to subside,
// pressure, then direction. The last eddy carries through the splice.
const fronts=[
  [  2100,1240,3010,.32, 1],
  [  8690,3400,4700,.74,-1],
  [ 11910,1070,2800,.38,-1],
  [ 19150,3500,5140,.53, 1],
  [ 21920,1450,3200,.46, 1],
  [ 29920,4620,5320,.75, 1],
  [ 31900, 860,3100,.29,-1],
  [ 37660,1790,3440,.44,-1],
  [ 44300,3110,4370,.72,-1],
  [ 46420, 880,2450,.24,-1],
  [ 53240,2010,4230,.62, 1],
  [ 62030,4450,3980,.68, 1]
];
function pressure(t,pan){
  let v=0;
  for(const [crest,a,b,p,dir] of fronts){
    let u=t-crest-930*pan*dir;
    u-=duration*Math.round(u/duration);
    v+=p*smooth(1-Math.abs(u)/(u>0?b:a));
  }
  return v;
}

// Long overlapping windows. Use the actual air between rabbit footfalls,
// the edge of a sliding sheet and quieter bits of the leaf and soil takes.
// No short audio loops. Stagger the windows, equalise their overlap power,
// and preserve the smaller fluctuations inside each one.
function hedge(seed,pan,level,follow,hop,draw,hp,lp,eq=[]){
  const rand=dice(seed), x=buffer(N), norm=buffer(N);
  const count=Math.round(duration/hop);
  for(let j=0;j<count;j++){
    const [id,offset,ms,rate]=draw(rand);
    const y=shape(read(id,offset,ms,rate),hp,lp,eq);
    // Keep an isolated crack in the dirt from jumping out of the distant
    // layer. Look ahead and behind so quiet textures continue past the peak.
    if(draw===undergrowth){
      const n=samples(38), p=buffer(y.length+1), e=rms(y)**2;
      for(let i=0;i<y.length;i++)p[i+1]=p[i]+y[i]*y[i];
      for(let i=0;i<y.length;i++){
        const a=Math.max(i-n,0),b=Math.min(i+n,y.length);
        const pow=(p[b]-p[a])/((b-a)*e);
        y[i]/=(.28+pow)**.32;
      }
    }
    const gain=1/rms(y);
    let k=wrap(samples((j+rand(-.18,.18))*duration/count-ms/2));
    for(let i=0;i<y.length;i++){
      const w=.5-.5*Math.cos(tau*i/(y.length-1));
      x[k]+=y[i]*gain*w; norm[k]+=w*w;
      if(++k===N) k=0;
    }
  }
  const drift=Array.from({length:51},()=>rand(-1.6,1.6));
  function depth(i){
    const t=i/48,j=t/duration*drift.length,lo=Math.floor(j),s=smooth(j-lo);
    const d=(1-s)*drift[lo%drift.length]+s*drift[(lo+1)%drift.length];
    return amp(level+d+follow*pressure(t,pan));
  }
  let g=depth(0);
  for(let i=0;i<N;i+=480){
    const end=depth(i+480);
    for(let k=i;k<i+480;k++){
      x[k]*=(g+(end-g)*(k-i)/480)/Math.sqrt(Math.max(.12,norm[k]));
    }
    g=end;
  }
  put(field,x,0,pan,1);
}
function openAir(r){
  const start=r()<.45?1100:4180;
  const rate=r(.92,1.52), len=r(1120,1640);
  return [386007,start+r(0,1770-len),len/rate,rate];
}
function fibre(r){
  const speed=r(.108,.256),len=r(430,820);
  return [464302,r(430,1320-len),len/speed,speed];
}
function undergrowth(r){
  const id=r()<.72?260130:696531;
  return [id,r(95,id===260130?23200:16100),r(1450,2760),r(.28,.65)];
}
hedge(7745, .02,-5.7,3.1,390,openAir,177,2250,[[457,2.5,.85]]);
hedge(2371,-.97,-8.0,5.6,377,openAir,242,3800);
hedge(3458, .97,-8.0,5.6,371,openAir,242,3800);
hedge(3915,-.94,-16,7.5,815,fibre,390,4200);
hedge(2675, .94,-16,7.5,844,fibre,390,4200);
hedge(1846,-.93,-18,8,636,undergrowth,590,6410);
hedge(1074, .94,-18,8,594,undergrowth,590,6410);

// Local details are balanced by short-window energy so a thin crackle
// and a slower scrape retain their different shapes at the same distance.
function place(x,t,pan,db,ms=25) {
  const g=amp(db)/hottest(x,ms);
  if(!isFinite(g))throw Error('Empty cut at '+t);
  put(near,x,t,pan,g);
}
function leaf(id,offset,t,ms,speed,pan,db,hp,lp,a,b,eq=[]) {
  const x=edge(shape(edge(read(id,offset,ms,speed),2,5),hp,lp,eq),a,b);
  place(x,t,pan,db);
  return x;
}

// Wind catches the inside of a partially open box. The body is a very
// broad moving resonance in the friction of a long paper slide. Let it
// swell under the leaves, out of step with the nearer loose sheet.
function hollow(t,len,pan,db,offset,span,centre){
  const x=shape(read(464302,offset,len,span/len),166,2050);
  let low=0,band=0;
  for(let i=0;i<x.length;i++){
    const u=i/x.length, f=centre*(.81+.35*smooth(u*2.7)-.27*smooth((u-.39)/.61));
    const k=2*Math.sin(Math.PI*f/SR);
    low+=k*band;
    band+=k*(x[i]-low-.49*band);
    x[i]=band+.32*x[i];
  }
  place(edge(x,len*.37,len*.59),t,pan,db,155);
}
hollow(5060,  5940,-.36,-4.5,642,673,520);
hollow(16740, 4420, .35,-6.5,527,783,690);
hollow(25950, 5810,-.56,-3.3,448,878,580);
hollow(42410, 4500, .27,-5.1,574,752,446);
hollow(59450, 5330, .48,-5.5,525,784,715);

// A moving front lifts the far hedge, then catches individual stiffer
// corners of paper. Use intact longer passages here, including the lulls.
const leaves=dice(0x54f0);
const stems=[2720,1065,3710,9730,4705,18300,15630,20150,22490,11590,8380,14110];
const sheets=[618,4260,7480,19740,16590,2760,15100,12200,20160,5860,21550,17600];
for(let j=0;j<fronts.length;j++){
  const [t,a,b,v,d]=fronts[j], r=leaves;
  const offset=20*Math.log10(v);
  const p=r(.26,.8)*d;
  leaf(260130,stems[j],t-r(970,1450),r(1650,2670),r(.56,.85),-p,-1.7+offset,
    360,6900,575,705,[[3400,-2]]);
  leaf(450043,sheets[j],t-r(0,470),r(930,1670),r(.45,.81),p,.9+offset,
    270,6710,286,430,[[2070,-2.7,.84]]);
  for(let i=0;i<Math.floor(4+v*9);i++){
    const s=r(-.9,1.35), pos=(s*.43+r(-.32,.32))*d, ms=r(139,456);
    const isSheet=r()<.32;
    leaf(isSheet?450043:260130,r(200,22900),t+1200*s,ms,r(.64,1.13),pos,
      r(-11,-3.5)+offset-2*s*s,r(540,1250),r(5800,9200),ms*r(.15,.43),ms*r(.32,.54));
  }
}

// A loose envelope at the path edge. A fibre lifts, paper gives, the
// corner settles with one or two quieter movements. No attack at the head.
function flap(t,p,g,speed,slip,page,tip,after){
  leaf(464302,slip,t-317,654,[0,.36,325,.71,654,.45],p,g-7,540,5450,261,283);
  leaf(389438,page,t,467,[0,.48*speed,204,.76*speed,425,.41*speed],p,g,
    235,6010,76,197,[[2600,-2]]);
  leaf(450043,tip,t+after,308,speed*.82,p*.89,g-4,478,7330,72,162);
}
flap(9300,-.68,1.3,.95,638,1416,4940,395);
flap(21990,.43,1,1.14,823,2568,17214,217);
flap(30982,.68,1.5,1.04,763,3980,3660,343);
flap(45227,-.59,-.8,.84,695,4912,11754,440);
flap(62494,.71,-.6,.97,591,708,8850,314);

// Loose ends in the lulls. A small curl of paper tumbles against a leaf
// and skids. A second one catches, then pulls free when the wind has gone.
leaf(260130,6021,3273,791,[0,.56,371,.92,790,.45],-.64,-4,645,7150,145,355);
leaf(450043,14093,3471,382,.8,-.52,-2.5,460,5420,90,183);
leaf(260130,18942,3832,332,.73,-.31,-8,930,6630,77,164);
leaf(450043,15249,14432,572,.71,.64,-4,475,6150,146,295);
leaf(260130, 5852,14719,319,.93,.68,-3.7,762,7120,54,211);
leaf(387083,   30,15312,315,.69,.58,-6,639,4980,55,116);

// A thread of dry leaf snagged on the slot. Slower, lighter contact
// as it comes to rest. Let the sound die well before the return gust.
leaf(260130, 3150,47314,1073,.79,-.67,-3,450,7890,301,412);
leaf(450043,20050,47871, 622,.75,-.42,-.8,317,5420,165,273);
leaf(260130,23703,48563, 292,.69,-.38,-7,773,7240,83,133);
leaf(450043, 2660,56040, 517,.74,.38,-3,430,6720,115,209);
leaf(260130, 5524,56258, 330,.84,.30,-5,730,7840,47,194);

// The letterbox leans on a folded tab. Its slots slip a little as the
// pressure changes. The tiny irregular releases excite a broad, highly
// damped cardboard response. Each release is a bit of real fibre or card.
function tab(seed,t,pan,level,length,rate,box) {
  const rand=dice(seed), excite=buffer(samples(length+178));
  const contact=edge(shape(read(387083,12,length,.219*510/length),245,4020),48,83);
  const hottestValue=hottest(contact);
  for(let i=0;i<contact.length;i++)excite[i]=contact[i]*.32/hottestValue;
  function slip(at,db,x){
    const g=amp(db)/hottest(x,6),n=samples(at);
    for(let i=0;i<x.length;i++)excite[n+i]+=x[i]*g;
  }
  let pos=0;
  while(pos<length){
    const u=pos/length,force=Math.sin(Math.PI*u)**.81;
    const frag=edge(shape(read(387083,rand(45,180),rand(11,36),rand(.47,1.04)),250,4400),1.6,9);
    slip(pos,rand(-10,1)+20*Math.log10(.06+force),frag);
    pos+=rand(5,13)/(.25+force);
  }
  const flex=edge(shape(read(465450,box,123,.69*rate),175,2130),12,92);
  slip(length-12,-3,flex);
  const y=buffer(excite.length);
  for(const [hz,decay,gain] of [[288,13,-2],[486,10,0],[777,7,-4],[1380,4,-7]]){
    const ring=buffer(y.length), damp=Math.exp(-1/(48*decay));
    let a=0,b=0;
    for(let i=0;i<y.length;i++){
      const u=i/48/length;
      const w=tau*hz*rate*(1+.14*smooth(2*u)-.22*smooth((u-.48)*2.1))/SR;
      const c=damp*Math.cos(w),s=damp*Math.sin(w),next=c*a-s*b+excite[i];
      b=s*a+c*b;a=next;
      ring[i]=b;
    }
    const g=amp(gain)/hottest(ring,12);
    for(let i=0;i<y.length;i++)y[i]+=g*ring[i];
  }
  const dry=.87/hottest(excite,12);
  for(let i=0;i<y.length;i++)y[i]+=dry*excite[i];
  place(edge(y,35,73),t,pan,level);
}
tab(938,11475,-.29,2.1,487,1.07,4688);
tab(532,37921,-.27,1.4,583,.97,4080);
tab(171,53197,-.31,2,368,.9,3471);

// Reflections from the low garden walls. Direct sound stays near its
// source. Returns alternate sides, lose treble and wrap to the next lap.
function walls(){
  const r=dice(2057);
  for(let c=0;c<2;c++){
    const dry=near[c];
    for(let i=0;i<N;i++)field[c][i]+=dry[i];
    let wet=roundFilter(dry,208,5490);
    for(let j=0;j<52;j++){
      if(j===8||j===25||j===38)wet=roundFilter(wet,165,3840-j*57);
      const time=9.4+3.89*j+r(-1.6,1.6)+c*2.7;
      const g=(r()<.5?1:-1)*.142*Math.exp(-time/73);
      const dest=field[(j+c)%2],k=samples(time);
      for(let i=0;i<N-k;i++)dest[i+k]+=g*wet[i];
      for(let i=N-k;i<N;i++)dest[i+k-N]+=g*wet[i];
    }
  }
}
walls();

// BS.1770 K weighting at 48 kHz. 400 ms windows, 75 percent overlap,
// absolute gate, then -10 LU relative to the absolute-gated mean.
const logPower=e=>10*Math.log10(e);
function integrated(ch,dbGain=0){
  const blocks=buffer(N/4800);
  for(const x of ch){
    let u=0,v=0,m=0,n=0;
    for(let i=0;i<N;i++){
      const a=1.53512485958697*x[i]+u;
      u=-2.69169618940638*x[i]+v+1.69065929318241*a;
      v=1.19839281085285*x[i]-.73248077421585*a;
      const b=a+m;
      m=-2*a+n+1.99004745483398*b;
      n=a-.99007225036621*b;
      blocks[Math.floor(i/4800)]+=b*b;
    }
  }
  const energy=[];
  for(let i=3;i<blocks.length;i++)
    energy.push((blocks[i-3]+blocks[i-2]+blocks[i-1]+blocks[i])*amp(dbGain)**2/19200);
  function gated(floor){
    const y=energy.filter(e=>logPower(e)-.691>=floor);
    return logPower(y.reduce((a,b)=>a+b,0)/y.length)-.691;
  }
  return gated(Math.max(-70,gated(-70)-10));
}
function master(){
  const tracks=field.map(x=>roundFilter(x,126,10100,[[3100,-1.7,.86]]));
  for(const x of tracks){
    const dc=x.reduce((s,v)=>s+v,0)/N;
    for(let i=0;i<N;i++)x[i]-=dc;
  }
  let trim=-34-integrated(tracks);
  trim+=-34-integrated(tracks,trim);
  for(const x of tracks){
    const g=amp(trim);for(let i=0;i<N;i++)x[i]*=g;
    if(!(peak(x)<amp(-3.01)))throw Error('Insufficient headroom');
  }
  return tracks;
}
function save(ch){
  const b=Buffer.alloc(44+4*N),r=dice(0x4017);
  b.write('RIFF',0);b.writeUInt32LE(b.length-8,4);b.write('WAVEfmt ',8);
  b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(2,22);
  b.writeUInt32LE(SR,24);b.writeUInt32LE(SR*4,28);b.writeUInt16LE(4,32);
  b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(4*N,40);
  for(let c=0;c<2;c++){
    const x=ch[c],k=44+c*2;
    let sum=0;
    for(let i=0;i<N;i++){
      const v=Math.round(32768*x[i]+r()-r());
      b.writeInt16LE(v,k+i*4);sum+=v;
    }
    // Spread rounding residue as isolated one-bit corrections over the lap.
    for(let i=0;sum&&i<N;i++){
      const j=k+4*(7919*i%N),d=Math.sign(sum);
      b.writeInt16LE(b.readInt16LE(j)-d,j);sum-=d;
    }
    if(sum)throw Error('DC correction failed');
  }
  // Measure the quantised master, including the first sample after wrap.
  const mono=buffer(N), join=[];
  for(let c=0;c<2;c++){
    const x=ch[c];
    let dc=0;
    for(let i=0;i<N;i++){
      const v=b.readInt16LE(44+4*i+2*c);
      dc+=v;x[i]=v/32768;mono[i]+=.5*x[i];
    }
    if(dc!==0)throw Error('Non-zero mean in PCM');
    const step=Math.abs(x[N-1]-x[0]);
    let below=0;
    for(let i=1;i<N;i++)if(Math.abs(x[i]-x[i-1])<step)below++;
    join.push((100*below/N).toFixed(1));
  }
  const phone=roundFilter(mono,340,6800);
  const loudness=integrated(ch), maxDB=logPower(Math.max(...ch.map(peak))**2);
  if(!(Math.abs(loudness+34)<.1 && maxDB<=-3))throw Error('Check WAV levels');
  fs.writeFileSync(path.join(__dirname,'air.wav'),b);
  console.log('air.wav',duration/1000,'s',loudness.toFixed(2),'LUFS',
    maxDB.toFixed(2),'dBFS peak, zero DC');
  console.log('Join step percentiles (L/R)',join.join(' / '),
    '· 340–6800 Hz vs mono',logPower((rms(phone)/rms(mono))**2).toFixed(2),'dB');
  console.log('CC0 takes:',[...used].sort().join(', '));
}
save(master());
