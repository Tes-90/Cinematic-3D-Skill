import * as T from 'three';
import {gunzipSync} from 'fflate';
import binary from './cabin.bin';
import imageURL from './atlas.png';
import surface from './surface.glsl';
import {ocean} from './sea';
import {post,target} from './post';
import {optics,installReflections} from './reflections';
declare const __BAY_LIGHTS__:string;

function labels(){
 const names=['07','ABYSS   /   07','DEEP SEA LAB','DEPTH   3 840 M','SONAR','O₂   98.4 %','AIRLOCK','B - 02','PELAGIC','CAUTION  •  PRESSURE'];
 const canvas=document.createElement('canvas');canvas.width=1024;canvas.height=640;
 const c=canvas.getContext('2d')!;c.fillStyle='black';c.fillRect(0,0,1024,640);c.fillStyle='white';c.font='bold 92px Arial, sans-serif';
 names.forEach((text,i)=>{
   let size=c.measureText(text);
   c.save();c.translate(512*(i%2)+16,128*Math.floor(i/2)+110);c.scale(480/size.width,91/(size.actualBoundingBoxAscent||75));c.fillText(text,0,0);c.restore();
 });
 const t=new T.CanvasTexture(canvas);t.flipY=false;t.anisotropy=4;return t;
}
function load(){
 const raw=gunzipSync(binary),data=raw.buffer;
 const [n,k,w,h,samples]=new Uint32Array(data,0,5);let p=20;
 if(n%3||w*h===0||k>32||raw.length!==20+k*32+n*32+8*(w*h+9216))throw Error('Incompatible geometry or light map');
 const palette=new Float32Array(data,p,8*k);p+=32*k;
 const albedos=[],props=[];
 for(let i=0;i<32;i++){
   albedos.push(new T.Vector4().fromArray(palette,i%k*8));
   props.push(new T.Vector4().fromArray(palette,i%k*8+4));
 }
 const verts=new Float32Array(data,p,n*4);p+=n*16;
 const normals=new Int16Array(data,p,n*3);p+=n*6;
 const uv=new Uint16Array(data,p,n*5);p+=n*10;
 const flat=new Float32Array(3*n),mat=new Float32Array(n),light=new Float32Array(2*n),sticker=new Float32Array(3*n),floor=[],rest=[];
 for(let i=0;i<n;i++){
  flat[3*i]=verts[i*4];flat[3*i+1]=verts[i*4+1];flat[3*i+2]=-verts[i*4+2];
  normals[3*i+2]*=-1;
  mat[i]=verts[i*4+3];
  light[i*2]=uv[5*i]/65535;light[i*2+1]=uv[5*i+1]/65535;
  sticker[3*i]=uv[i*5+2]/65535;sticker[3*i+1]=uv[i*5+3]/65535;sticker[3*i+2]=uv[i*5+4];
  if(i%3===0)(props[mat[i]].y===11&&[0,1,2].every(j=>verts[(i+j)*4+1]<=optics.FLOOR_Y+.019)?floor:rest).push(i,i+1,i+2);
 }
 const attrs={position:new T.BufferAttribute(flat,3),normal:new T.BufferAttribute(normals,3,true),lm:new T.BufferAttribute(light,2),tag:new T.BufferAttribute(sticker,3),slot:new T.BufferAttribute(mat,1)};
 function geom(ids){
  const g=new T.BufferGeometry();for(let k in attrs)g.setAttribute(k,attrs[k]);g.setIndex(ids);return g;
 }
 function tex(w,h,offset,linear){
  const strip=new Uint8Array(w*h*4);
  for(let j=0;j<strip.length;j+=4){const pos=p+offset+j*2;strip.set(raw.subarray(pos,pos+4),j)}
  const t=new T.DataTexture(strip,w,h,T.RGBAFormat);if(linear)t.magFilter=t.minFilter=T.LinearFilter;t.needsUpdate=true;return t;
 }
 return {floor:geom(floor),other:geom(rest),albedos,props,coolMap:tex(w,h,0,true),warmMap:tex(w,h,4,true),probeC:tex(72,128,w*h*8,false),probeW:tex(72,128,w*h*8+4,false)};
}
const vs=`attribute vec2 lm;attribute float slot;attribute vec3 tag;
 varying vec3 P,N;varying vec2 lightUV;varying vec3 sticker;flat varying int id;
 void main(){P=position;N=normal;id=int(slot+.5);lightUV=lm;sticker=tag;gl_Position=projectionMatrix*viewMatrix*vec4(position,1.);}`;
export async function initScene(canvas){
 const r=new T.WebGLRenderer({canvas,powerPreference:'high-performance',antialias:false,alpha:false});
 const wide=!!r.extensions.get('EXT_color_buffer_float');
 let failure='';
 r.debug.onShaderError=(gl,prog,vs,fs)=>{failure=gl.getShaderInfoLog(vs)+gl.getShaderInfoLog(fs);console.error(failure)};
 const scene=new T.Scene(),cam=new T.PerspectiveCamera(61,1,.04,56);
 const flash=new T.PerspectiveCamera(65,1,.038,12),occluders=new T.Scene();
 const main=target(1,1,true,wide),shadow=target(768,768,true,false);
 const atlas=await new T.TextureLoader().loadAsync(imageURL);atlas.flipY=false;atlas.anisotropy=Math.min(6,r.capabilities.getMaxAnisotropy());
 const {floor,other,...rest}=load();
 const U:any=Object.fromEntries(Object.entries({...rest,atlas,letters:labels(),cool:0,time:0,lit:1,gi:1,reflectOn:1,pass:0,ev:0,shafts:1,lamp:0,glow:.49,lens:1,textureOn:1,ping:100,eye:cam.position,aim:new T.Vector3(),mirrorVP:new T.Matrix4(),mirror:null,torchVP:new T.Matrix4(),shadowTex:shadow.depthTexture}).map(([k,value])=>[k,{value}]));
 const pipeline=post(r,main,U,wide);
 const material=new T.ShaderMaterial({vertexShader:vs,fragmentShader:__BAY_LIGHTS__+'\n'+surface,uniforms:U,side:T.DoubleSide});
 const deck=new T.Mesh(floor,material);scene.add(new T.Mesh(other,material),deck);
 const depth=new T.MeshBasicMaterial({side:T.DoubleSide,colorWrite:false});occluders.add(new T.Mesh(other,depth));
 const reflections=installReflections(r,scene,deck,U,wide);
 const animate=ocean(scene,U);
 // A swinging instrument carried by the baked, six-sided irradiance field.
 const hook=new T.Group();hook.position.set(-2.23,4.158,-.43);scene.add(hook);
 const chain=new T.Mesh(new T.CylinderGeometry(.005,.005,1.41,6),new T.MeshBasicMaterial({color:0x241712}));chain.position.y=-.705;hook.add(chain);
 const probeMat=new T.ShaderMaterial({uniforms:U,vertexShader:`varying vec3 N,P;void main(){N=mat3(modelMatrix)*normal;P=(modelMatrix*vec4(position,1.)).xyz;gl_Position=projectionMatrix*viewMatrix*vec4(P,1.);}`,fragmentShader:`
 varying vec3 P,N;uniform sampler2D probeC,probeW;uniform float gi,lit;
 vec3 fetchP(vec3 p,int f){ivec3 i=ivec3(p);ivec2 q=ivec2(i.x*6+f,i.y+i.z*8);vec3 a=texelFetch(probeC,q,0).rgb,b=texelFetch(probeW,q,0).rgb;return 5.*(a*a+lit*b*b);}
 void main(){
  vec3 n=normalize(N),g=clamp((P*vec3(1,1,-1)-vec3(-2.75,.25,-4.5))/vec3(.5,.5,.45),vec3(0.),vec3(10.999,6.999,14.999));
  vec3 total=vec3(0.);
  for(int i=0;i<8;i++){
    vec3 b=vec3(i&1,(i>>1)&1,(i>>2)&1),f=mix(1.-fract(g),fract(g),b),q=floor(g)+b;
    total+=f.x*f.y*f.z*(n.x*n.x*fetchP(q,n.x>0.?1:0)+n.y*n.y*fetchP(q,n.y>0.?3:2)+n.z*n.z*fetchP(q,n.z<0.?5:4));
  }
  gl_FragColor=vec4(vec3(1.,.51,.16)*(.09+gi*total*1.8+lit*pow(max(n.y,0.),4.)),1.);
 }`});
 const bob=new T.Mesh(new T.TorusGeometry(.094,.014,12,48),probeMat);bob.position.y=-1.48;hook.add(bob);
 function resize(level){
  let [cap,a,b,steps]=[[.87,.31,.31,14],[1.64,.48,.43,26],[3.3,.69,.56,40]][level];
  let scale=Math.min(devicePixelRatio,Math.sqrt(cap*1e6/(innerWidth*innerHeight)));
  let w=Math.max(8,Math.round(innerWidth*scale)),h=Math.max(8,Math.round(innerHeight*scale));
  r.setSize(w,h,false);cam.aspect=w/h;
  cam.fov=T.MathUtils.radToDeg(2*Math.atan(Math.tan(.797)/Math.min(1.79,cam.aspect)));
  cam.updateProjectionMatrix();
  main.setSize(w,h);reflections.resize(Math.round(w*a),Math.round(h*a));pipeline.resize(w,h,b,steps);
  return w+' × '+h;
 }
 const still=[0,0],jitter=[[.0,-.17],[-.25,.17],[.25,-.39],[-.375,-.056],[.125,.28],[-.125,-.28],[.375,.056],[-.44,.39]];
 let serial=0,settings='';

 function draw(state){
  cam.position.copy(state.pos);cam.rotation.set(state.pitch,-state.yaw,state.roll,'YXZ');cam.updateMatrixWorld();
  const next=[state.gi,state.lit,state.lamp,state.reflectOn,state.textureOn,state.waterBody,state.waterReflect,state.wetness,state.ripple,state.freeze].join();
  const offset=state.freeze?still:jitter[serial++%8];
  cam.projectionMatrix.elements[8]=2*offset[0]/main.width;
  cam.projectionMatrix.elements[9]=2*offset[1]/main.height;
  cam.projectionMatrixInverse.copy(cam.projectionMatrix).invert();
  cam.getWorldDirection(U.aim.value);
  for(let key of ['time','gi','lit','lamp','reflectOn','ev','glow','lens','shafts','textureOn','ping'])U[key].value=state[key];
  animate(state.time);hook.rotation.z=.115*Math.sin(2.31*state.time);hook.rotation.y=.21*Math.sin(state.time);
  if(state.lamp){
    flash.position.copy(cam.position);flash.quaternion.copy(cam.quaternion);flash.updateMatrixWorld();
    U.torchVP.value.multiplyMatrices(flash.projectionMatrix,flash.matrixWorldInverse);
    r.setRenderTarget(shadow);r.render(occluders,flash);
  }
  reflections.update(cam,state);
  r.setRenderTarget(main);r.render(scene,cam);pipeline.render(cam,next!==settings);settings=next;
  if(failure)throw Error(failure);
 }
 return {draw,resize,wide};
}
