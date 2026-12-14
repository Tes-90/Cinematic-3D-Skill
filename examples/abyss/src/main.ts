import {Vector3} from 'three';
import {optics} from './reflections';
import {walker} from './walk';
import {initScene} from './scene';
const $=(id:string):any=>document.getElementById(id);
const canvas=$('view'),dialog=$('settings'),hud=$('hud');
const keys=new Set<string>(), touches=new Map();
const defaults=()=>({pos:new Vector3(.09,1.56+optics.FLOOR_Y,optics.POOL?3.87:3.48),time:0,yaw:-.013,pitch:optics.POOL?-.097:.013,roll:0,lit:1,gi:1,lamp:0,reflectOn:optics.FLOOR_REFLECT,waterBody:optics.POOL,waterReflect:optics.WATER_REFLECT,wetness:optics.WETNESS,ripple:optics.WAVE,lens:1,glow:.34,ev:-.7,shafts:1,textureOn:1,freeze:0,ping:100});
const s=defaults();
let noticeTimer=0,ctx,master,sound=false;
function note(t){
 $('notice').textContent=t;$('notice').style.opacity=1;clearTimeout(noticeTimer);
 noticeTimer=window.setTimeout(()=>$('notice').style.opacity=0,1600);
}
function audio(){
 if(!ctx){
  ctx=new AudioContext();master=ctx.createGain();master.gain.value=0;master.connect(ctx.destination);
  for(const hz of [49,49.25,73.5,98.46,132.16]){
   let o=ctx.createOscillator(),g=ctx.createGain();o.frequency.value=hz;g.gain.value=.016;o.connect(g);g.connect(master);o.start();
  }
  let src=ctx.createBufferSource(),buf=ctx.createBuffer(1,ctx.sampleRate*5,ctx.sampleRate),d=buf.getChannelData(0);
  for(let i=0;i<d.length;i++)d[i]=Math.random()-.5;
  src.buffer=buf;src.loop=true;const f=ctx.createBiquadFilter();f.frequency.value=248;
  src.connect(f);f.connect(master);src.start();
 }
 ctx.resume();sound=!sound;master.gain.setTargetAtTime(sound?.55:0,ctx.currentTime,.12);$('audio').classList.toggle('on',sound);
 $('audio').setAttribute('aria-pressed',sound);note(sound?'Sound on':'Sound off');
}
function ping(){
 s.ping=0;s.freeze=0;$('freeze').checked=false;note('Sonar pulse');
 if(sound)for(let i=0;i<4;i++){
  const o=ctx.createOscillator(),g=ctx.createGain(),t=ctx.currentTime+i*.36;
  o.frequency.value=845-i*4;g.gain.setValueAtTime(.0001,t);g.gain.exponentialRampToValueAtTime(.105/(1+i*2),t+.02);
  g.gain.exponentialRampToValueAtTime(.0001,t+1.2);o.connect(g);g.connect(master);o.start(t);o.stop(t+1.3);
 }
}
function error(e){
 $('loading').hidden=false;$('message').textContent='Could not start. Enable hardware acceleration in a WebGL 2 browser and reload.\n'+(e.message||e);
 console.error(e);
}
canvas.addEventListener('webglcontextlost',()=>error(Error('WebGL context lost. Please reload.')));
async function start(){
 const [gfx,move]=await Promise.all([initScene(canvas),walker()]);
 const quality=$('quality'),toggles={KeyE:'lit',KeyF:'lamp',KeyG:'gi',KeyR:'reflectOn',KeyT:'waterBody',KeyV:'waterReflect',Space:'freeze'};
 const flags=['lit','lamp','gi','reflectOn','waterBody','waterReflect','lens','shafts','textureOn','freeze'];
 function resize(){$('resolution').textContent=gfx.resize(quality.selectedIndex)}
 window.addEventListener('resize',resize);quality.onchange=resize;resize();
 function sync(){
  flags.forEach(k=>$(k).checked=!!s[k]);s.glow=.34*s.lens;
  for(const name of ['wetness','ripple']){
   $(name).value=s[name];$(name+'Value').value=Math.round(s[name]*100)+'%';
  }
  $('ev').value=s.ev;$('evText').textContent=s.ev.toFixed(1)+' EV';
 }
 flags.forEach(k=>$(k).onchange=()=>{s[k]=+$(k).checked;sync()});
 for(const name of ['wetness','ripple'])$(name).oninput=()=>{s[name]=Number($(name).value);sync()};
 $('ev').oninput=()=>{s.ev=+$('ev').value;sync()};
 function reset(){crouch=walk=0;Object.assign(s,defaults());keys.clear();touches.clear();sync();quality.selectedIndex=1;resize();note('Back at the observation deck')}
 function show(){keys.clear();touches.clear();hud.hidden=false;dialog.showModal()}
 $('options').onclick=show;$('reset').onclick=reset;$('close').onclick=$('resume').onclick=()=>dialog.close();
 $('full').onclick=async()=>{try{if(document.fullscreenElement)await document.exitFullscreen();else await document.documentElement.requestFullscreen()}catch{note('Full screen unavailable')}};
 $('audio').onclick=audio;
 $('save').onclick=()=>{
  gfx.draw(s);const a=document.createElement('a');a.href=canvas.toDataURL('image/png');a.download='Abyss-07-'+Date.now()+'.png';a.click();
 };
 function act(k){
  if(k in toggles){
   const key=toggles[k];s[key]=1-s[key];sync();
   const status=key==='waterReflect'&&!s.waterBody?' · T shows the water':key==='reflectOn'&&s.wetness===0?' · Increase floor wetness in Settings':'';
   note($(key).parentElement.firstChild.textContent.trim()+' '+(s[key]?'on':'off')+status);
  }
  if(k==='KeyX')reset();
  if(k==='KeyQ')ping();
  if(k==='KeyH')hud.hidden=!hud.hidden;
  if(k==='Escape')show();
  if(/^Digit[123]$/.test(k)){quality.selectedIndex=+k.slice(-1)-1;resize();note(quality.value)}
 }
 document.querySelectorAll('[data-key]').forEach((b:any)=>b.onclick=()=>act(b.dataset.key));
 window.addEventListener('keydown',e=>{
  if(dialog.open||e.ctrlKey||e.metaKey||e.altKey)return;
  if(e.code==='Escape'||e.code==='Space'||e.code.startsWith('Arrow'))e.preventDefault();
  keys.add(e.code);if(!e.repeat)act(e.code);
 });
 window.addEventListener('keyup',e=>keys.delete(e.code));
 window.addEventListener('blur',()=>{keys.clear();touches.clear()});
 canvas.onpointerdown=e=>{
  canvas.setPointerCapture(e.pointerId);
  touches.set(e.pointerId,{x:e.clientX,y:e.clientY,walk:e.pointerType==='touch'&&e.clientX<innerWidth*.45,dx:0,dy:0});
 };
 canvas.onpointermove=e=>{
  const a=touches.get(e.pointerId);if(!a)return;
  if(a.walk){a.dx=(e.clientX-a.x)/56;a.dy=(a.y-e.clientY)/56;return}
  s.yaw+=(e.clientX-a.x)*.0043;s.pitch-=(e.clientY-a.y)*.0043;
  a.x=e.clientX;a.y=e.clientY;
 };
 canvas.onpointerup=canvas.onpointercancel=canvas.onlostpointercapture=e=>touches.delete(e.pointerId);
 canvas.onwheel=e=>{e.preventDefault();s.yaw+=.0025*e.deltaX;s.pitch-=.0025*e.deltaY};
 let last=performance.now(),meter=last,frames=0,walk=0,crouch=0;
 const hit=k=>+keys.has(k);
 sync();
 function frame(now){
  const dt=Math.min(.075,Math.max(0,(now-last)*.001));last=now;
  let x=hit('KeyD')-hit('KeyA'),z=hit('KeyW')-hit('KeyS');
  for(let a of touches.values())if(a.walk){x+=a.dx;z+=a.dy}
  const speed=hit('ShiftLeft')||hit('ShiftRight')?3.56:1.91;
  const step=speed*dt/Math.max(1,Math.hypot(x,z));
  s.yaw+=(hit('ArrowRight')-hit('ArrowLeft'))*dt*1.65;
  s.pitch=Math.max(-1.39,Math.min(1.39,s.pitch+(hit('ArrowUp')-hit('ArrowDown'))*dt*1.4));
  const sn=Math.sin(s.yaw),cs=Math.cos(s.yaw);
  if(x||z){move(s.pos,{x:(sn*z+cs*x)*step,y:0,z:(sn*x-cs*z)*step});walk+=dt*speed*4.45}
  crouch+=(hit('KeyC')*.59-crouch)*(1-Math.exp(-dt*11));
  s.pos.y=optics.FLOOR_Y+1.56-crouch+(x||z?.019*Math.sin(walk):0);
  s.roll=s.lens*(x||z?.005*Math.cos(walk*.5):0);
  if(!s.freeze)s.time+=dt;
  if(!s.freeze)s.ping+=dt;
  try{gfx.draw(s)}catch(e){error(e);return}
  $('loading').hidden=true;
  frames++;if(now-meter>560){$('fps').textContent=Math.round(frames*1000/(now-meter))+' FPS  ·  '+(s.freeze?'HOLD':gfx.wide?'WEBGL 2':'LDR');meter=now;frames=0}
  requestAnimationFrame(frame);
 }
 requestAnimationFrame(frame);
}
start().catch(error);
