import * as T from 'three';
import frag from './sea.glsl';
declare const __DRIFTERS__:number[][];
const vert=`
 varying vec3 P,N;
 varying vec2 chart;
 varying float local;
 uniform float time;
 uniform int type;
 void main(){
  vec3 p=position;
  chart=uv;local=fract(uv.x*4.451);
  if(type==1){
    float k=.5+.5*sin(time*1.72+uv.x*.0);
    p.xz*=1.-.123*k;p.y*=1.+.23*k;
  }
  if(type==2||type==3){
    float t=uv.y;
    float k=.5+.5*sin(time*1.72);
    p.xz*=1.-.123*k*(1.-t);
    p.x+=t*(.217*sin(t*8.-time*1.42+uv.x*1.41)-.42*t);
    p.z+=t*.172*cos(t*6.1-time+uv.x);
    p.y+=.03*sin(uv.x*2.+t*10.-time*1.82);
  }
  mat4 obj=modelMatrix;
  #ifdef USE_INSTANCING
    obj*=instanceMatrix;
  #endif
  P=(obj*vec4(p,1.)).xyz;N=mat3(obj)*normal;
  gl_Position=projectionMatrix*viewMatrix*vec4(P,1.);
 }`;
export function ocean(scene,U){
 let seed=413,rand=()=>((seed=Math.imul(seed,1664525)+1013904223|0)>>>0)/4294967296;
 function material(type){
  let glass=type>=1&&type<=3;
  return new T.ShaderMaterial({uniforms:{...U,type:{value:type}},vertexShader:vert,fragmentShader:frag,side:T.DoubleSide,transparent:glass,depthWrite:!glass,forceSinglePass:true});
 }
 function insert(parent,geo,mat,x=0,y=0,z=0){
  let item=new T.Mesh(geo,mat);parent.add(item);item.position.set(x,y,z);return item;
 }
 insert(scene,new T.PlaneGeometry(84,52),material(0),0,4,-24);
 const rock=material(4),stone=new T.IcosahedronGeometry(1,9);
 const rockPos=stone.attributes.position;
 for(let i=0;i<rockPos.count;i++){
  const x=rockPos.getX(i),y=rockPos.getY(i),z=rockPos.getZ(i);
  let f=1.+.17*Math.sin(9*x+4*y)*Math.cos(12*z)+.13*Math.sin(z*35+12*x*y)*Math.cos(9*y);
  rockPos.setXYZ(i,x*f,y*(1.+(f-1.)*.32),z*f);
 }
 stone.computeVertexNormals();
 for(let i=0;i<46;i++){
  let a=insert(scene,stone,rock,(i%2?1:-1)*(3.62+rand()*5.6),-6,-7-rand()*11);
  a.scale.set(.55+rand()*1.7,4.+rand()*5.8,.64+rand()*2.3);
  a.rotation.z=rand()*.42-.21;a.rotation.y=rand()*4;
 }
 const fish=new T.InstancedMesh(new T.SphereGeometry(1,9,6),material(5),56);fish.frustumCulled=false;scene.add(fish);
 const body=new T.Object3D();
 function build(type){
   const pos=[],uv=[],idx=[];
   function surface(w,h,fn){
    const k=pos.length/3;
    for(let j=0;j<=h;j++)for(let i=0;i<=w;i++){
      const [p,u,v]=fn(i/w,j/h);
      pos.push(...p);uv.push(u,v);
      if(i<w&&j<h){const l=k+j*(w+1)+i;idx.push(l,l+w+1,l+1,l+1,l+w+1,l+w+2);}
    }
   }
   const pi=Math.PI, tau=pi*2;
   if(type==1)surface(144,40,(u,v)=>{
     let a=u*tau,k=v*1.724,r=Math.sin(k)*(1+.015*Math.cos(16*a)*v);
     let y=.69*Math.cos(k)+v**5*(.064*Math.cos(a*8)+.039*Math.cos(16*a));
     return [[r*Math.cos(a),y,r*Math.sin(a)],a,v];
   });
   if(type>=2){
     let frill=type==2;
     for(let k=0;k<(frill?8:34);k++){
      const a=k*tau/(frill?8:34),len=(frill?1.42:1.04)+rand()*(frill?.69:1.86);
      surface(frill?6:4,frill?60:28,(s,h)=>{
        let ang=a+h*(frill?2.7:.25)+.139*Math.sin(14*h+a*3)*h;
        let r=frill?.32+.051*Math.cos(h*10+a):.94-.44*h;
        let w=(frill?.115:.017)*(1.-h*.888),f=s*tau;
        let dx=frill?w*(1+.51*Math.cos(h*82.+a))*Math.sin(f):w*Math.cos(f);
        let dz=frill?w*.44*Math.cos(f):w*Math.sin(f);
        return [[(r+dz)*Math.cos(ang)-dx*Math.sin(ang),(frill?.24:-.064)-len*h,(r+dz)*Math.sin(ang)+dx*Math.cos(ang)],a,h];
      });
     }
   }
   const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(pos,3));g.setAttribute('uv',new T.Float32BufferAttribute(uv,2));g.setIndex(idx);g.computeVertexNormals();return g;
 }
 const parts=[2,3,1].map(id=>[build(id),material(id)]);
 let jelly=__DRIFTERS__.map(([x,y,z,s],i)=>{
  const group=new T.Group();scene.add(group); group.scale.setScalar(s);
  parts.forEach(([g,m],j)=>{let part=insert(group,g,m);part.renderOrder=(5-i)*3+j;});
  return t=>{
   group.position.set(x+(.48+(i?0:.42))*Math.sin(t*.256+3*i),y+.18*Math.sin(.93*t+i),z+.38*Math.cos(t*.42+i));
   group.rotation.set(.12*Math.cos(t*.41+i),.14*t+i,-.22+.17*Math.sin(.51*t+i*3)+(i%2)*.4);
  }
 });
 function dust(inside){
  let d=[],count=inside?480:2640;
  for(let i=0;i<count;i++)d.push((rand()-.5)*(inside?6:17),rand()*(inside?4.4:11)-(inside?0:3),inside?4.78-rand()*7:-3.4-rand()*11);
  let geo=new T.BufferGeometry();geo.setAttribute('position',new T.Float32BufferAttribute(d,3));
  let mat=new T.ShaderMaterial({uniforms:U,blending:T.AdditiveBlending,transparent:true,depthWrite:false,
  vertexShader:`uniform float time;varying float k;void main(){vec3 p=position;k=fract(p.x*948.24);p.x+=.087*sin(time*.68+p.y*3.21);p.y=mod(p.y+time*(.013+k*.076)+${inside?'0.':'3.'},${inside?'4.4':'11.'})-${inside?'0.':'3.'};vec4 v=modelViewMatrix*vec4(p,1.);gl_Position=projectionMatrix*v;gl_PointSize=clamp(${inside?'5.':'16.'}*(.4+k)/max(.1,-v.z),1.,6.);}`,
  fragmentShader:`varying float k;void main(){float d=length(gl_PointCoord-.5);gl_FragColor=vec4(${inside?'vec3(.46,.49,.46)':'vec3(.39,.91,1.35)'},(1.-smoothstep(.03,.48,d))*(.18+.78*k));}`});
  let obj=new T.Points(geo,mat);obj.renderOrder=30;scene.add(obj);
 }
 dust(false);dust(true);
 return t=>{
   jelly.forEach(fn=>fn(t));
   for(let i=0;i<fish.count;i++){
    let m=i*7.49,travel=(t*.72+15+i*.09+Math.sin(m)*1.94)%27-13.5;
    body.position.set(travel,3.36+Math.sin(m*.74)*.53+.35*Math.sin(t*.56+i*.13),-11+Math.cos(m)*1.6);
    body.rotation.set(0,.17*Math.sin(6*t+i),.14*Math.cos(i+t*.42));body.scale.set(.093+.066*Math.sin(m)**2,.034,.03);body.updateMatrix();fish.setMatrixAt(i,body.matrix);
   }fish.instanceMatrix.needsUpdate=true;
 }
}
