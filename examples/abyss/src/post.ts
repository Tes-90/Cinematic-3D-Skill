import * as T from 'three';
const vert='varying vec2 st;void main(){st=uv;gl_Position=vec4(position.xy,0.,1.);}';
export function target(w=1,h=1,depth=false,half=true){
 let rt=new T.WebGLRenderTarget(w,h,{depthBuffer:depth,type:half?T.HalfFloatType:T.UnsignedByteType});
 if(depth)rt.depthTexture=new T.DepthTexture(w,h,T.UnsignedIntType);
 return rt;
}
export function post(r,main,u,wide){
 const quad=new T.Mesh(new T.PlaneGeometry(2,2)),cam=new T.Camera();quad.frustumCulled=false;
 const air=target(1,1,false,wide),levels=Array.from({length:5},()=>target(1,1,false,wide));
 function program(src,params){return new T.ShaderMaterial({vertexShader:vert,depthTest:false,depthWrite:false,uniforms:{...u,...params},fragmentShader:'varying vec2 st;\n'+src})}
 // Reproject using the visible surface, reject disocclusions, and clamp history to local bounds.
 const history=[target(1,1,false,wide),target(1,1,false,wide)];
 const prev=new T.Matrix4();
 let head=0,valid=false;
 const temporal=program(`
 uniform sampler2D current,previous,depth;
 uniform mat4 invVP,prevVP;
 uniform vec2 pixel;
 uniform float weight;
 void main(){
  vec3 c=texture2D(current,st).rgb;
  float d=texture2D(depth,st).r;
  vec4 p=invVP*vec4(st*2.-1.,d*2.-1.,1.);
  vec4 old=prevVP*p;
  vec3 q=.5+.5*old.xyz/max(.0001,old.w);
  vec4 h=texture2D(previous,clamp(q.xy,0.,1.));
  float w=weight;
  if(old.w<=0.||max(abs(q.x-.5),abs(q.y-.5))>=.5||abs(h.a-q.z)>.002)w=0.;
  vec3 lo=c,hi=c;
  for(int i=-1;i<=1;i++)for(int j=-1;j<=1;j++){
    vec3 v=texture2D(current,st+vec2(i,j)*pixel).rgb;
    lo=min(lo,v);hi=max(hi,v);
  }
  gl_FragColor=vec4(mix(c,clamp(h.rgb,lo,hi),w),d);
 }`,{current:{value:main.texture},previous:{value:null},depth:{value:main.depthTexture},invVP:{value:new T.Matrix4()},prevVP:{value:prev},pixel:{value:new T.Vector2()},weight:{value:0}});
 const haze=program(`
 uniform sampler2D depth;uniform mat4 invVP;uniform vec3 eye;
 uniform float time,lit,shafts;uniform int steps;
 float hash(vec2 p){return fract(52.982*fract(dot(p,vec2(.06711,.0058388))));}
 void main(){
  float d=texture2D(depth,st).r;
  vec4 p=invVP*vec4(st*2.-1.,2.*d-1.,1.);
  vec3 ray=p.xyz/p.w-eye;float farD=min(length(ray),10.);ray=normalize(ray);
  float l=farD/float(steps),s=0.,spark=0.;
  vec3 sun=normalize(vec3(-.44,.38,-1.));
  for(int i=0;i<44;i++){
   if(i>=steps)break;
   vec3 q=eye+ray*((float(i)+hash(gl_FragCoord.xy))*l);
   float z=q.z+2.52;
   if(z<=0.)break;
   vec2 w=q.xy+sun.xy*z/(-sun.z)-vec2(0.,2.16);
   float aperture=1.-smoothstep(1.56,1.788,length(w));
   float bands=.65+.3*sin(w.x*9.+w.y*2.+time*.38)+.17*sin(w.x*27.-time*.55+w.y*6.);
   s+=aperture*bands*exp(-z*.29)*l;
   vec3 lamp=vec3(abs(q.x)-2.55,q.y-2.44,z-.48);
   spark+=l/(.083+dot(lamp,lamp));
  }
  gl_FragColor=vec4(shafts*(vec3(.014,.145,.21)*s*(.27+pow(max(dot(ray,sun),0.),6.))+vec3(.007,.0028,.00053)*spark*lit),1.);
 }`,{depth:{value:main.depthTexture},invVP:{value:new T.Matrix4()},steps:{value:32}});
 const down=program(`
 uniform sampler2D last;uniform vec2 delta;uniform bool first;
 void main(){
 vec3 c=vec3(0.);
 for(int i=-1;i<=1;i++)for(int j=-1;j<=1;j++){
 c+=texture2D(last,st+vec2(i,j)*delta*1.39).rgb*float((i==0?2:1)*(j==0?2:1))*.0625;
 }
 if(first)c*=smoothstep(.44,1.37,max(c.r,max(c.g,c.b)));
 gl_FragColor=vec4(c,1.);}`,{last:{value:null},delta:{value:new T.Vector2()},first:{value:false}});
 const film=program(`
 uniform sampler2D src,a,b,c,d,e,air;
 uniform float ev,lens,glow;uniform vec2 pixel;
 float luma(vec3 c){return dot(c,vec3(.299,.587,.114));}
 vec3 fxaa(vec2 uv){
 vec3 cc=texture2D(src,uv).rgb;
 vec3 n=texture2D(src,uv-vec2(0.,pixel.y)).rgb,s=texture2D(src,uv+vec2(0.,pixel.y)).rgb;
 vec3 w=texture2D(src,uv-vec2(pixel.x,0.)).rgb,east=texture2D(src,uv+vec2(pixel.x,0.)).rgb;
 vec2 dir=vec2(luma(n)-luma(s),luma(east)-luma(w));
 float m=length(dir);
 vec2 off=.5*pixel*dir/(m+.0001);
 vec3 blend=.5*(texture2D(src,uv+off).rgb+texture2D(src,uv-off).rgb);
 vec3 meanC=.25*(n+s+w+east);
 vec3 sharp=clamp((cc-meanC)*.51,-cc*.18,cc*.27);
 return max(vec3(0.),mix(cc,blend,.35*smoothstep(.043,.26,m))+sharp);
 }
 void main(){
 vec2 q=st-.5;float r2=dot(q,q);
 vec2 uv=q*(1.-.091*r2*lens)+.5;
 vec2 f=q*r2*.0042*lens;
 vec3 color=fxaa(uv);
 color.r=mix(color.r,texture2D(src,uv-f).r,.56*lens);
 color.b=mix(color.b,texture2D(src,uv+f).b,.56*lens);
 color+=texture2D(air,uv).rgb;
 vec3 bloom=.24*texture2D(a,uv).rgb+.23*texture2D(b,uv).rgb+.21*texture2D(c,uv).rgb+.19*texture2D(d,uv).rgb+.16*texture2D(e,uv).rgb;
 color+=bloom*glow;
 color*=exp2(ev)*(1.-smoothstep(.06,.57,r2)*.63*lens);
 color=max(color-.003,0.);
 color=clamp((color*(2.51*color+.03))/(color*(2.43*color+.59)+.14),0.,1.);
 color=pow(color,vec3(.463));
 float grain=fract(52.982*fract(dot(gl_FragCoord.xy,vec2(.06711,.0058388))))-.5;
 color=mix(color,vec3(luma(color)),.085);
 color+=vec3(.002,.011,.021)*(1.-color)*.79+grain*.024*lens;
 gl_FragColor=vec4(color,1.);
 }`,{src:{value:main.texture},pixel:{value:new T.Vector2()},air:{value:air.texture},...Object.fromEntries(levels.map((t,i)=>['abcde'[i],{value:t.texture}]))});
 function draw(mat,out){quad.material=mat;r.setRenderTarget(out);r.render(quad,cam);}
 return {
  resize(w,h,scale,steps){valid=false;history.forEach(t=>t.setSize(w,h));temporal.uniforms.pixel.value.set(1/w,1/h);air.setSize(Math.round(w*scale),Math.round(h*scale));haze.uniforms.steps.value=steps;levels.forEach((t,i)=>t.setSize(Math.max(1,w>>(i+1)),Math.max(1,h>>(i+1))));film.uniforms.pixel.value.set(1/w,1/h)},
  render(camera,reset){
   haze.uniforms.invVP.value.multiplyMatrices(camera.matrixWorld,camera.projectionMatrixInverse);
   draw(haze,air);
   temporal.uniforms.previous.value=history[head].texture;
   temporal.uniforms.weight.value=valid&&!reset?.62:0;
   temporal.uniforms.invVP.value.copy(haze.uniforms.invVP.value);
   head=1-head;
   draw(temporal,history[head]);valid=true;
   prev.multiplyMatrices(camera.projectionMatrix,camera.matrixWorldInverse);
   film.uniforms.src.value=history[head].texture;
   let source=history[head];
   for(const level of levels){
    down.uniforms.delta.value.set(1/source.width,1/source.height);down.uniforms.last.value=source.texture;down.uniforms.first.value=source===history[head];
    draw(down,level);source=level;
   }
   draw(film,null);
  }
 }
}
