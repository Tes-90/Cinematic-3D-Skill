varying vec3 P,N;
varying vec2 lightUV;
varying vec3 sticker;
flat varying int id;
uniform sampler2D coolMap,warmMap,atlas,letters,mirror,shadowTex;
uniform mat4 mirrorVP,torchVP;
uniform vec4 basin;
uniform float groundY,wetness,waterBody,floorImage;
uniform vec4 albedos[32],props[32];
uniform float time,gi,lit,lamp,reflectOn,pass,ping,textureOn;
uniform vec3 eye,aim;
float hash(vec2 p){vec3 t=fract(p.xyx*.1031);t+=dot(t,t.yzx+33.33);return fract((t.x+t.y)*t.z);}
float noise(vec2 p){vec2 f=fract(p),i=floor(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);}
float sq(float a){return a*a;}
vec3 readPlate(vec2 p,vec2 offset){
 vec2 coord=abs(fract(p*.5)*2.-1.);
 return texture2D(atlas,offset+coord*.478+.011).rgb;
}
vec3 detail(vec3 p,vec3 n,vec2 offset){
 vec3 w=pow(abs(n),vec3(6.));w/=max(.001,w.x+w.y+w.z);
 vec3 r=vec3(0.);
 if(w.y>.002)r+=w.y*readPlate(p.xz,offset);
 if(w.x>.002)r+=w.x*readPlate(vec2(p.z,-p.y),offset);
 if(w.z>.002)r+=w.z*readPlate(vec2(p.x,-p.y),offset);
 return r;
}
vec3 fresnel(vec3 f,float cosv){return f+(1.-f)*pow(clamp(1.-cosv,0.,1.),5.);}
vec3 lightBRDF(vec3 base,float r,float m,vec3 v,vec3 n,vec3 pos,vec3 color,float radius){
 vec3 dl=pos-P;float d2=max(dot(dl,dl),.006);
 vec3 l=dl*inversesqrt(d2),h=normalize(v+l);
 float nl=max(dot(n,l),0.),nv=max(.045,dot(n,v)),nh=max(0.,dot(n,h)),vh=max(0.,dot(v,h));
 float a2=sq(r*r)+radius*radius/d2;
 float D=a2/(3.14159*sq(nh*nh*(a2-1.)+1.)+.000001);
 float k=sqrt(a2)*.5;
 vec3 spec=fresnel(mix(vec3(.041),base,m),vh)*min(65.,D/(4.*mix(nv,1.,k)*mix(nl,1.,k)+.0001));
 return (base*(1.-.88*m)*.54+spec)*color*nl/(d2+radius*radius+.082);
}
float torchShadow(){
 vec4 c=torchVP*vec4(P,1.);vec3 q=.5+.5*c.xyz/max(.001,c.w);
 if(max(abs(q.x-.5),abs(q.y-.5))>.495||c.w<0.)return 0.;
 float s=0.;
 for(int i=-1;i<=1;i++)for(int j=-1;j<=1;j++)s+=step(q.z-.0016,texture2D(shadowTex,q.xy+vec2(i,j)/768.).x);
 return s/9.;
}
void main(){
 vec3 v=normalize(cameraPosition-P),n=normalize(N);
 if(dot(n,v)<0.)n=-n;
 vec4 a=albedos[id],b=props[id];
 int kind=int(b.y+.5);
 vec3 base=a.rgb;
 float r=a.w,m=b.x;
 vec4 cold=texture2D(coolMap,lightUV),warm=texture2D(warmMap,lightUV);
 float ao=mix(.15,1.,cold.a),vis=warm.a;
 vec3 indirect=5.*(cold.rgb*cold.rgb+lit*warm.rgb*warm.rgb);
 vec3 p=P*vec3(1.,1.,-1.);
 vec3 glow=base*b.z;
 bool floorWet=kind==11&&abs(P.y-groundY)<.024&&abs(n.y)>.68;
 bool covered=floorWet&&waterBody>.5&&all(lessThanEqual(abs(P.xz-basin.xy),basin.zw));
 float wet=0.;
 if(kind==16||kind==14){
   int number=int(sticker.z+.5);
   vec2 coord=(vec2(float(number%2),float(number/2))+vec2(sticker.x,1.-sticker.y))/vec2(2.,5.);
   float text=texture2D(letters,coord).r;
   base=mix(vec3(.008,.018,.019),base,text);
   glow*=text;
 }else if(kind==10){
   if(glow.r>glow.b&&P.y>2.)glow*=lit;
   if(id==10&&P.y<2.)glow*=.83+.18*sin(time*2.+p.x*2.);
   if(P.z< -1.4&&P.z> -1.75&&P.x>1.6&&P.y>1.26&&P.y<1.43){
     float col=fract((P.x-1.85)*1.22);
     if(col<fract(time*.36))glow*=1.54;
   }
 }else if(kind==17){
   base*=mix(.037,1.,smoothstep(.48,.52,fract((p.x+.74*p.y+p.z)*4.7)));
 }else if(kind!=6&&textureOn>.01){
   bool bronze=kind==3;
   bool teal=kind==5||id==22;
   vec2 tile=bronze?vec2(.5,0.):(floorWet?vec2(0.,.5):(teal?vec2(0.):vec2(.5)));
   vec3 sampleColor=detail(p*(floorWet?.62:1.02),n,tile);
   vec3 low=detail(p*.433+4.316,n,tile);
   vec3 t=mix(sampleColor,low,.24);
   float h=dot(t,vec3(.27,.55,.18));
   vec3 ratio=t/(bronze?vec3(.64,.43,.23):(teal?vec3(.22,.39,.42):vec3(.32)));
   if(floorWet){
     wet=wetness*smoothstep(.35,.68,noise(p.xz*1.22)*.54+noise(p.xz*3.1)*.26+noise(p.xz*12.)*.14+.13);
     r=mix(.51,.086,wet);m=mix(.06,.32,wet);
   }else{
     r=clamp(r+(h-.36)*.26,.12,.7);
   }
   float wear=teal?smoothstep(.035,.32,t.r-t.g):0.;
   base=mix(base*clamp(mix(vec3(1.),ratio*ratio,kind==4?.19:.57),.25,2.),vec3(.24,.071,.019),wear);
   vec3 dx=dFdx(P),dy=dFdy(P),gx=cross(dy,n),gy=cross(n,dx);
   float det=dot(dx,gx);
   float height=h*.0028*(1.-.84*wet);
   vec3 grad=sign(det)*(dFdx(height)*gx+dFdy(height)*gy);
   n=normalize(n-grad/max(abs(det),.000006));
 }
 float nv=max(.001,dot(n,v));
 vec3 bounced=base*(1.-m*.56)*(gi*indirect*.66+vec3(.021,.03,.039)*ao);
 vec3 env=vec3(.16,.32,.39)*(.23+.39*max(0.,n.y));
 vec3 q=reflect(-v,n);
 float port=max(.01,-q.z);
 float window=1.-smoothstep(1.61,2.1,length(P.xy-vec2(BAY_WINDOW_X,BAY_WINDOW_Y)+q.xy*(P.z+BAY_WINDOW_Z+.02)/port));
 env+=vec3(.16,1.16,1.67)*window*max(0.,-q.z);
 vec3 c=bounced+glow*.83;
 float cav=mix(.25,1.,ao);
 c+=lightBRDF(base,r,m,v,n,vec3(BAY_WINDOW_X-.36,BAY_WINDOW_Y+.26,-BAY_WINDOW_Z+.14),vec3(1.1,7.9,10.9),.79)*mix(.085,1.,vis)*cav;
 c+=lightBRDF(base,r,m,v,n,vec3(0.,BAY_ROW_Y-.235,-BAY_ROW_Z+BAY_ROW_GAP+.23),vec3(5.3,2.79,1.42),.42)*lit*cav;
 c+=lightBRDF(base,r,m,v,n,vec3(-.85,BAY_ROW_Y-.475,-BAY_ROW_Z+BAY_ROW_GAP*3.-.21),vec3(4.2,3.49,2.93),.36)*lit*cav;
 for(int i=0;i<2;i++){
   float s=i==0?-1.:1.;
   c+=lightBRDF(base,r,m,v,n,vec3(s*(BAY_SCONCE_X-.02),BAY_SCONCE_Y-.07,-BAY_SCONCE_Z+.095),vec3(3.41,1.21,.29),.18)*lit*cav;
   c+=lightBRDF(base,r,m,v,n,vec3(s*2.89,2.92,.1),vec3(.08,.59,.83),.31)*cav;
   c+=lightBRDF(base,r,m,v,n,vec3(s*1.19,1.6,4.5),vec3(1.,.38,.091),.22)*cav;
 }
 if(lamp>.01){
   float spot=dot(normalize(P-eye),aim);
   float cone=smoothstep(.883,.983,spot);
   float pattern=1.+.086*cos(spot*362.)+.13*smoothstep(.989,1.,spot);
   if(cone>.0)c+=lightBRDF(base,r,m,v,n,eye,vec3(9.5,8.8,6.8),.12)*cone*pattern*torchShadow()*lamp;
 }
 if(floorWet&&!covered&&pass<.5&&reflectOn>.01&&floorImage>.5){
   vec4 uv=mirrorVP*vec4(P,1.);
   vec2 st=uv.xy/max(.0001,uv.w)*.5+.5;
   vec2 ripple=vec2(noise(p.xz*42.),noise(p.xz*33.+4.))-.5;
   st+=(n.xz*.21+ripple*.011)*(.36+.64*(1.-wet));
   vec3 image=textureLod(mirror,clamp(st,.002,.998),mix(3.,.59,wet)).rgb;
   float border=min(min(st.x,st.y),min(1.-st.x,1.-st.y));
   float valid=step(.001,uv.w)*smoothstep(.003,.034,border);
   env=mix(env,image,mix(.22,1.,wet)*valid);
 }
 c+=env*fresnel(mix(vec3(.04),base,m),nv)*cav*(1.-r*.72)*(floorWet?(covered?.048:.19+wet*1.52):1.);
 c+=vec3(.04,.57,.81)*exp(-9.*abs(length(P-eye)-ping*5.));
 float farFade=1.-exp(-length(P-cameraPosition)*.018);
 gl_FragColor=vec4(mix(c,vec3(.008,.044,.059),farFade),1.);
}
