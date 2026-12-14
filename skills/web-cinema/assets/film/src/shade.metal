// Water, lacquer, salt, oxidised fittings. World-space procedural maps.
inline float3 hash33(float3 p){
  p=fract(p*float3(.1031,.1030,.0973));p+=dot(p,p.yxz+33.33);return fract((p.xxy+p.yxx)*p.zyx);
}
inline float3 high(float3 value){return normalize(value+.000001);}
inline Skin surface(Hit a,Mat m,float t,texture2d<float> atlas,texture3d<float> field,bool cheap){
 int type=int(m.param.y+.5);
 float3 col=m.tint.rgb,n=a.n,p=a.p*m.param.w;
 float2 uv=a.uv.xy;
 float rough=m.tint.w,metal=m.param.x,glow=m.param.z,wet=0.,ao=a.uv.w;
 float3 gcol=col;
 float4 b=volume(field,p*2.37);
 float4 f=volume(field,p*11.85);
 float4 s=volume(field,p*67.1);
 float4 g=volume(field,p*336.);
 float3 streak=p*float3(37.6,1.82,37.6);
 float4 dr=volume(field,streak);
 float3 perturb=0.;
 float wear=b.x*.309+f.y*.24+s.y*.2+dr.z*.177+g.x*.149;
 float aging=smoothstep(.525,.82,wear);
 float grain=dot(g.xy,float2(.54,.46))-.5;
 if(type==IRON||type==ENAMEL||type==WALL||type==COPPER||type==POLISHED||type==HAZARD){
   if(type==HAZARD)col=mix(col,float3(.011,.016,.017),1.-smoothstep(.485,.493,fract((p.x+p.y*.77+p.z)*4.7)));
   float salt=smoothstep(.56,.755,wear+.052*dr.x-.035);
   if(type==POLISHED)salt*=.16;
   if(type==ENAMEL)salt*=.48;
   float k=type==POLISHED?.27:(type==ENAMEL?.68:1.);
   col*=1.+k*(.18*(b.x-.52)+.27*(f.x-.5)+.32*(dr.z-.5)+.41*grain);
   float3 oxide=type==COPPER?float3(.044,.146,.128):float3(.17,.052,.016);
   col=mix(col,oxide*mix(.18,1.34,s.y),salt*.91);
   rough+=k*(.094*(.5-s.y)+.124*grain+.081*(b.w-.5))+.215*salt;
   metal*=1.-.58*salt;
   float3 scuff=volume(field,p*float3(98.,978.,493.)).xyz;
   float hairline=smoothstep(.82,.96,scuff.b)*smoothstep(.48,.71,b.x);
   col+=hairline*.048;
   float wetSpot=smoothstep(.54,.706,b.z*.49+.29*f.y+.22*dr.w);
   if(type==WALL){
      float runoff=smoothstep(.47,.8,dr.x*.61+b.y*.39);
      col*=1.05-.49*runoff-.18*f.w;
      rough-=.19*wetSpot;
      perturb+=.047*(dr.xyz-.5);
   }
   perturb+=k*((g.xyz-.5)*.061+(s.zyx-.5)*.046+(f.xyz-.5)*.018+salt*(g.xyz-.5)*.17+hairline*.21);
 }else if(type==WET){
    float water=smoothstep(.368,.555,.62*b.z+.245*f.x+.12*dr.z+.12*s.z);
    water=saturate(water*CINE_WETNESS);
    float3 grooves=volume(field,p*float3(18.,33.,276.)).rgb;
    col*=.51+.45*s.y+.38*f.x+.34*grain;
    col=mix(col,float3(.031,.038,.038),water*.61);
    float3 nr=(f.zyx-.5)*.072+(s.xyz-.5)*.05+(grooves-.5)*.066;
    float3 flow=volume(field,p*float3(9.,6.,16.)).xyz-.5;
    perturb=mix(nr+(g.xyz-.5)*.26,flow*.055+(s.rgb-.5)*.016,water);
    rough=mix(.51,.086,water);wet=water;metal=mix(.06,.32,water);
 }else if(type==SEA&&abs(a.uv.z-71.)<.5){
    float2 u=p.xz;
    float2 slope=float2(.032,.013)*cos(dot(u,float2(6.7,2.7))-2.48*t)
                +float2(-.012,.041)*cos(dot(u,float2(-3.8,13.47))-3.23*t+.65)
                +float2(.033,-.026)*cos(dot(u,float2(26.4,-20.8))-4.81*t+1.2)
                +float2(.013,.01)*cos(dot(u,float2(52.,40.))+6.27*t);
    perturb=-CINE_WAVE*float3(slope.x,0.,slope.y);
    rough=CINE_WATER_ROUGHNESS;metal=0.;wet=1.;
 }else if(type==SEA){
    float3 w=float3(p.x*.76,p.y*.58,p.z*.62);
    float3 curl=volume(field,w*.7+float3(.0,-.12,.17)*t).rgb;
    float4 a1=volume(field,w*float3(3.8,3.6,1.5)+.68*curl+float3(-.2,.52,.76)*t);
    float4 b1=volume(field,w*float3(6.,4.8,12.)+a1.xyz*.57+float3(-1.1,.82,1.1)*t);
    float4 c1=volume(field,w*float3(26.6,21.,43.)+b1.xyz*.81+float3(-2.,.71,2.38)*t);
    float froth=smoothstep(.602,.75,.36*curl.r+.23*a1.x+.2*b1.y+.19*c1.z+.06*g.y);
    froth=max(froth,smoothstep(.26,.66,abs(n.x)+abs(n.z))*.6*smoothstep(.24,.61,b1.w));
    perturb=(curl-.5)*.24+(a1.rgb-.5)*.26+(b1.xyz-.5)*.194+(c1.rgb-.5)*.115;
    wet=1.-froth;col=mix(col,float3(.57,.725,.773)*(.54+g.z*.69),froth);
    rough=mix(.126,.44,froth);metal=.143;
    if(a.uv.z>73.){
       float3 u=float3(p.x+.37*t,0.,p.z-.765*t);
       float3 wf=u*float3(1.8,.56,3.41)+curl*1.63+a1.xyz*.631;
       float4 churn=volume(field,wf);
       float4 micro=volume(field,u*float3(21.,1.,31.)+a1.xyz*1.78+b1.xyz*.876+float3(.12,.44,1.71)*t);
       float bubbles=fb(field,u*7.+2.3*churn.xyz+1.4*micro.xyz);
       float organic=.49*bubbles+.226*churn.b+.164*micro.x+.171*s.y;
       float wakeline=uv.y*(.45+smoothstep(.237,.79,organic)*.59);
       float filament=1.-smoothstep(.013,.067,abs(organic-.614));
       float peak=uv.x*(.56+.62*organic);
       float froth2=smoothstep(.613,.927,peak*.88+wakeline*.83+organic*.68-.163);
       float lattice=min(1.,(.36*filament+.16*(micro.x+.48))*smoothstep(.424,.812,peak*.7+wakeline+.31*organic));
       float foam=saturate(froth2+lattice);
       float3 frothcol=float3(.741,.843,.88)*(.33+.482*bubbles+.31*g.w);
       col=mix(float3(.007,.035,.045)*(.62+.59*churn.x),frothcol,foam);
       wet=1.-foam;
       rough=mix(.099+.059*b1.x,.461,foam);
       metal=.062;
       perturb=(.083*(b1.xyz-.5)+.052*(micro.xyz-.5)+.046*(c1.xyz-.5)+.034*(churn.xyz-.5))*(.53+churn.x)+.248*(g.xyz-.5)*foam;
       glow=.031*foam;gcol=frothcol;
    }
 }else if(type==WOOD){
    float warp=volume(field,p*float3(5.,11.,3.)).x;
    float4 stripe=volume(field,p*float3(239.,261.,8.3)+2.4*warp);
    float band=sin(166.*p.x+7.*warp+stripe.x*2.);
    col*=.43+.54*stripe.z+.52*f.w+.21*band+.23*grain;
    col+=.063*smoothstep(.77,.91,grain+.54)*b.y;
    perturb=.085*(stripe.xyz-.5)+.047*(g.zyx-.5);
    rough+=.11*(stripe.x-.5)+.145*(f.y-.54);
 }else if(type==CONCRETE||type==ALABASTER){
    col*=.49+.27*b.x+.37*f.w+.44*s.x+.61*grain;
    col=mix(col,float3(.036,.033,.022),.53*aging);
    perturb=.31*(g.xyz-.5)+.18*(s.xyz-.5)+.091*(f.xyz-.5);
    rough+=grain*.21;
 }else if(type==LEATHER||type==CLOTH||type==RUBBER||type==STRAND){
    float3 u=p*float3(47.,68.,42.);
    float stripe=sin(u.y+u.x*.79+u.z*.73);
    float leather=type==LEATHER?1.:0.;
    float3 scales=volume(field,p*737.).xyz-.5;
    perturb=.063*(g.xyz-.5)+.019*(s.xyz-.5)+.069*scales;
    float seam=smoothstep(.83,.94,stripe);
    if(type==STRAND){col*=.65+.52*seam;perturb+=.21*sin(p.yzx*242.+stripe);}
    col*=.77+.28*f.x+.23*grain+.171*b.w;
    rough+=.087*grain+.08*(f.x-.5)-leather*.195*smoothstep(.59,.79,dr.y*.39+s.z*.61);
    if(type==CLOTH){perturb+=.11*scales;col*=.92+.11*s.z+.32*grain;}
 }else if(type==GLASS||type==PEARL||type==OPAL||type==FACET||type==BUBBLE||type==MICA){
    perturb=.011*(g.xyz-.5);
    if(type==PEARL||type==OPAL){
       float3 sheen=(.5+.5*cos(float3(.9,2.7,5.2)+f.x*6.77+n.x*3.+n.y*5.));
       if(type==PEARL) sheen=.24+.11*cos(float3(.51,2.6,4.85)+2.61*(s.r-.5)+n.x*1.813+n.y*2.163);
       col=col*(.6+sheen*1.39)+sheen*float3(.051,.097,.091);
       perturb+=.019*(s.rgb-.5)+.012*(f.rgb-.5);
    }
    if(type==BUBBLE)col*=.11;
    if(type==MICA)glow*=.52+.7*dr.w;
 }else if(type==DECAL||type==PAINTED||type==VFD){
    float ink=glyph(atlas,int(a.uv.z+.5),uv);
    if(type==VFD){
        float raster=.81+.18*smoothstep(.3,.56,fract(uv.y*63.+t*.93));
        glow*=ink*raster;col=col*ink+float3(.002,.006,.005);rough=.43;
    }else{
       ink*=1.-smoothstep(.626,.834,.225*f.y+.33*g.x+.39*s.w+.095*b.x)*.83;
       col=mix(type==PAINTED?float3(.002,.003,.002):type==DECAL&&col.x>.37?float3(.041,.054,.05):float3(.693,.61,.42),col,ink);
       col*=.65+.4*f.x+.34*grain+.29*s.z;perturb=.051*(s.rgb-.5);
    }
 }else if(type==ABYSS_BELL){
    // Parametric luminous bell in the shared observation-chamber scene.
    float u=uv.x,h=uv.y;
    float ribs=powr(.5+.5*cos(u*16.+sin(h*6.)*.51),12.);
    float lace=powr(.5+.5*cos(u*63.+sin(h*21.+u*3.)),10.);
    float edge=powr(.5+.5*cos(h*52.+sin(u*16.)*2.),8.);
    float core=powr(max(0.,cos(4.*u+sin(6.*h))),4.)*exp(-35.*sc(h-.58));
    gcol=mix(float3(.104,.43,1.17),float3(1.53,.15,.052),smoothstep(.34,.96,h));
    gcol*=.42+.88*ribs+.24*lace+.16*edge+.147*grain;
    gcol+=float3(1.8,.66,.23)*(core+smoothstep(.91,1.,h)*1.13);
    gcol+=float3(.13,.52,.63)*powr(1.-saturate(h),3.);
    glow=.98;
 }else if(type==MOSAIC){
    float pane=smoothstep(.13,.67,b.y);
    col=mix(float3(.43,.041,.012),float3(1.,.673,.296),pane);col=mix(col,float3(.13,.53,.578),smoothstep(.661,.761,b.z));
    col*=.53+.88*f.x+.53*grain;gcol=col;
    perturb=.19*(s.zyx-.5)+.04*(g.xyz-.5);
 }
 return {max(.0002,col),normalize(n+perturb),gcol*glow,clamp(rough,.059,.942),metal,max(.001,ao),wet,type};
}
inline float3 fresnel(float3 f0,float ndv){return f0+(1.-f0)*powr(saturate(1.-ndv),5.);}
inline float3 direct(float3 col,float gloss,float metal,float3 f0,float3 n,float3 v,float3 l,float area){
 float nl=max(0.,dot(n,l)),nv=max(.03,dot(n,v));
 float3 h=normalize(l+v);float nh=max(0.,dot(n,h));
 float a2=sc(sc(gloss))+area*area;
 float d=a2/(pi*sc(1.+nh*nh*(a2-1.))+.0000001);
 float k=.5*sqrt(a2),g=1./(4.*mix(nl,1.f,k)*mix(nv,1.f,k)+1.e-5);
 float3 spec=fresnel(f0,max(dot(l,h),0.f))*min(58.,d*g);
 return (col*((1.-.81*metal)*.44)+spec)*nl;
}
inline float3 skyColor(float3 rayDir,float3 at,constant Params& p,texture3d<float> field){
 float h=saturate(rayDir.y);
 float3 sky=p.sky.rgb;
 if(p.state.y==1.){
    float t=p.cam.eye.w;
    float3 sh=rayDir/(h+.17);
    float3 o=float3(sh.x*1.35+at.x*.025,1.,sh.z*1.21+at.z*.041+t*.082);
    float cloud=fb(field,o*.89+float3(t*.09,.0,.0));
    float3 cloud2=volume(field,o*2.4+cloud-.5).xyz;
    float c=cloud*.81+cloud2.y*.19;
    float cool=(1.-smoothstep(.16,.7,c))*1.11+.079;
    float clearing=exp(-sc((rayDir.x-.24)*2.81)-sc((rayDir.y-.189)*3.21));
    sky=sky*(.34+.66*cool+clearing*2.05*cool)*(.34+.71*smoothstep(-.19,.18,rayDir.y))*(1.-.67*h);
    sky+=.28*p.fog.rgb*powr(1.-h,6.);sky=mix(p.fog.rgb*.84,sky,smoothstep(-.03,.191,rayDir.y));
    sky+=p.state.w*float3(.41,.59,.78)*(.11+clearing*1.25)*(.41+cool*.71);
    return sky;
 }
 if(p.state.y==2.){
    float top=saturate(rayDir.y*.76+.24);
    sky*=.21+1.72*top*top;
    return sky;
 }
 return sky*(.39+.61*h);
}
inline float3 atmosphere(float3 color,float3 eye,float3 rd,float d,constant Params& p,texture3d<float> field,thread uint& rng){
 float dist=min(d,65.f);
 float3 result=mix(color,p.fog.rgb,1.-exp(-p.fog.w*dist));
 if(p.amb.w>0.){
    float3 sum=0.;
    for(int j=0;j<8;j++){
       float3 pos=eye+rd*(min(d,18.f)*.125*(j+rand1(rng)));
       float shade=fb(field,pos*.53+float3(.12,.014,.08)*p.cam.eye.w);
       sum+=p.sky.rgb*smoothstep(.32,.77,shade);
    }
    result+=sum*.125*p.amb.w*(1.-exp(-.22*dist));
 }
 return result;
}
kernel void trace(primitive_acceleration_structure world[[buffer(0)]],
 primitive_acceleration_structure actor[[buffer(1)]],device const Vertex *stat[[buffer(2)]],
 device const Vertex *dyn[[buffer(3)]],device const Mat *mats[[buffer(4)]],
 device const Light *lights[[buffer(5)]],constant Params& p[[buffer(6)]],
 texture2d<float,access::read_write> hdr[[texture(0)]],texture2d<float> atlas[[texture(1)]],
 texture3d<float> field[[texture(2)]],uint2 gid[[thread_position_in_grid]]){
 float2 size=p.info.xy;
 uint seed=hash32(gid.x+gid.y*uint(size.x)+uint(p.info.z)*2323017u+uint(p.extra.x)*903253u);
 float2 jitter=float2(rand1(seed),rand1(seed));
 float2 uv=((float2(gid)+jitter)-size*.5)*(float2(2.,-2.)/size.x);
 float r2=dot(uv,uv);uv*=1.-.024*min(r2,2.f);
 Camera cam=p.cam;
 float3 eye=cam.eye.xyz;float t=cam.eye.w;
 float3 rd=normalize(cam.ahead.xyz+cam.right.w*(cam.right.xyz*uv.x+cam.up.xyz*uv.y));
 float theta=rand1(seed)*2.*pi,bs=cam.up.w*sqrt(rand1(seed));
 float3 offset=(cam.right.xyz*cos(theta)*.78+cam.up.xyz*sin(theta))*bs;
 float3 focal=eye+rd*(cam.ahead.w/max(.21,dot(cam.ahead.xyz,rd)));
 eye+=offset;rd=normalize(focal-eye);
 Hit a=firstHit(ray(eye,rd,.006,176.),world,actor,stat,dyn);
 float3 result=0.,halo=0.;
 int count=int(p.info.w);
 if(a.t<200.){
   Skin s=surface(a,mats[a.index],t,atlas,field,false);
   float3 v=-rd,n=s.n,pos=a.p,origin=a.p+.00065*a.geo;
   float3 albedo=s.base;
   float nv=saturate(dot(n,v));
   bool pool=s.type==SEA&&abs(a.uv.z-71.)<.5;
   float3 F0=pool?float3(.02037):mix(float3(.038),s.base,s.metal);
   float ao=s.ao;
   float emission=max3(s.emit);
   if(a.t<32.&&emission<.29&&p.ctl.y>1.){
      float3 hemi=normalize(a.geo+sphere(seed));
      Hit occ=firstHit(ray(origin,hemi,.0005,.34),world,actor,stat,dyn);
      if(occ.t<.34)ao*=.29+.71*sqrt(occ.t/.34);
   }
   float3 I=p.amb.rgb*(.67+.49*n.y+.21*abs(n.x));
   float3 fr=fresnel(F0,nv);
   result=s.emit+I*albedo*ao*(1.-.33*s.metal);
   float3 R=reflect(rd,n);
   if(s.type==LEATHER||s.type==CLOTH){
      result+=p.amb.rgb*(s.type==CLOTH?.62:.34)*powr(1.-nv,2.84)*ao;
   }
   if(s.type==SEA&&a.uv.z>73.){
      float facing=saturate(.52-.37*n.y+.3*abs(n.x));
      result+=float3(.003,.046,.055)*smoothstep(.051,.562,pos.y)*facing;
   }
   if(s.type==BUBBLE)result=s.base*p.amb.rgb+float3(.29,.72,.86)*powr(1.-nv,2.4);
   if(pool){
      // Single-interface transmission. A submerged contact gets its own
      // path length, so high spots attenuate less than the floor.
      float3 through=refract(rd,n,1./1.333);
      float3 start=a.p-.00065*a.geo;
      Hit bed=firstHit(ray(start,through,.0003,32.),world,actor,stat,dyn);
      if(bed.t<32.){
         Skin bottom=surface(bed,mats[bed.index],t,atlas,field,true);
         float3 bedLight=bottom.emit+bottom.base*p.amb.rgb*bottom.ao;
         for(int j=0;j<count;j++){
            Light l=lights[j];float3 toward=l.p.xyz-bed.p;float ds=dot(toward,toward);
            if(ds>=sc(l.clr.w)||ds<.0001)continue;
            float3 L=toward*rsqrt(ds);
            float fall=sc(1.-ds/sc(l.clr.w))*max(dot(L,bottom.n),0.);
            if(l.aim.w>-.999)fall*=smoothstep(l.aim.w,min(1.,l.aim.w+.26),dot(-L,l.aim.xyz));
            bedLight+=bottom.base*l.clr.rgb*(fall*.36/(ds+.08+sc(l.p.w)));
         }
         float3 trans=exp(-float3(5.2,2.8,2.1)*bed.t);
         result=(1.-fr)*mix(result,bedLight,trans);
      }
   }
   float3 ambientSpec=skyColor(R,pos,p,field);
   bool useRay=(s.type!=WET||CINE_FLOOR_REFLECT!=0)&&(s.type!=SEA||CINE_WATER_REFLECT!=0);
   if(useRay&&(s.rough<.39||s.metal>.49||pool)&&a.t<56.&&emission<.64){
      float3 rayDir=normalize(R+sphere(seed)*sc(s.rough)*.89);
      float3 reflected=ambientSpec;
      if(dot(rayDir,a.geo)>.002){
          Hit b=firstHit(ray(origin,rayDir,.00082,52.),world,actor,stat,dyn);
          if(b.t<60.){
              Skin other=surface(b,mats[b.index],t,atlas,field,true);
              reflected=other.emit+other.base*(.34+.46*(other.n.y+.73))*p.amb.rgb;
              for(int i=0;i<count;i++){
                 Light lg=lights[i];float3 bj=lg.p.xyz-b.p;float dd=dot(bj,bj);
                 if(dd>=sc(lg.clr.w))continue;
                 float k=max(0.,dot(other.n,bj)*rsqrt(.0001+dd));
                 k*=sc(saturate(1.-dd/sc(lg.clr.w)))*.265/(dd+.069+sc(lg.p.w));
                 if(lg.aim.w>-.999)k*=smoothstep(lg.aim.w,min(1.,lg.aim.w+.26),dot(-normalize(bj),lg.aim.xyz));
                 reflected+=k*other.base*lg.clr.rgb;
              }
              reflected=mix(reflected,p.fog.rgb,.87*(1.-exp(-p.fog.w*b.t)));
          }
      }
      float strength=.82-.64*s.rough;
      if(s.type==SEA||s.type==WET)strength=.56+.38*s.wet;
      if(s.type==FACET){
        float discontinuity=sin(dot(n,float3(239.,117.,39.))+t*1.69);
        reflected+=mix(float3(.02,.052,.073),float3(1.6,2.5,3.),sc(sc(.5+.5*discontinuity)))+.13;
      }
      if(s.type==PEARL)reflected+=.11*float3(.356,.74,.88)*smoothstep(.43,1.,R.y);
      if(s.type==BUBBLE)strength*=.25;
      result+=fr*min(reflected,float3(9.))*strength*ao;
   }else if(useRay)result+=I*fr*.45*ao;
   float3 lit=0.;
   for(int i=0;i<count;i++){
      Light l=lights[i];
      float3 center=l.p.xyz,delta=center-pos;
      float range=dot(delta,delta);float fall=1.-range/sc(l.clr.w);
      if(fall<=0.||dot(delta,n)<-.008)continue;
      float inv=rsqrt(max(range,.00001)),r=abs(l.p.w);
      float3 L=delta*inv;
      float k=sc(fall)/(range+.009+sc(r));
      if(l.aim.w>-.999)k*=smoothstep(l.aim.w,min(1.,l.aim.w+.216),dot(-L,l.aim.xyz));
      if(k<.00005)continue;
      float3 brdf=direct(albedo,s.rough,s.metal,F0,n,v,L,r*inv);
      float3 path=center+sphere(seed)*r-origin;
      float farD=length(path);
      float shadow=1.;
      if(l.p.w>0&&farD>.004&&blocked(ray(origin,path/farD,.0008,farD-.0014),world,actor))shadow=.021;
    lit+=brdf*l.clr.rgb*(shadow*k);
   }
   result+=lit*(.71+.29*ao);
   if(p.sky.w>.001&&emission<.48){
     float3 water=float3((pos.xz+pos.y*.26)*1.01,t*.377);
     float m=fb(field,water);float peak=1.-smoothstep(.007,.061,abs(m-.47));
     result*=1.+p.sky.w*(.95*peak-.15)*(.72+.41*n.y);
   }
   if(p.ctl.w==1.)result=albedo;else if(p.ctl.w==2.)result=n*.5+.5;
 }else result=skyColor(rd,eye,p,field);
 if(p.ctl.w!=1.&&p.ctl.w!=2.){
   result=atmosphere(result,eye,rd,a.t,p,field,seed);
   for(int i=0;i<count;i++){
       Light l=lights[i];if(l.p.w<=0.)continue;
       float3 le=l.p.xyz-eye;
       float r=l.p.w;float h=dot(le,rd);
       if(h>.032&&h<min(a.t+r*1.5+.025,45.)){
          float d=length(le-h*rd);
          float rad=.055+r*1.86;
          float scatter=.0035*exp(-sc(d/rad)*.56)+.014*exp(-sc(d/(r+.037))*.6);
          float con=l.aim.w<-.999?1.:.093+.91*smoothstep(l.aim.w-.38,l.aim.w+.04,dot(-rd,l.aim.xyz));
          halo+=l.clr.rgb*(con*scatter*exp(-.064*h)/(1.+.48*r)*smoothstep(.02,.36,h));
       }
       if(l.aim.w>.27){
         float3 axis=l.aim.xyz;
         float align=dot(rd,axis);float a0=1.-align*align;
         float s0=clamp((dot(le,rd)-align*dot(le,axis))/max(.041,a0),.01,min(a.t,l.clr.w+max(h,.02)));
         float3 v=rd*s0-le;
         float f=dot(v,axis),w=r+.48*f*sqrt(1.-l.aim.w);
         if(f>0.&&f<l.clr.w){
           float width=length(v-axis*f)/max(.001,w);
           float den=volume(field,(eye+rd*s0)*1.64+t*.167).g;
           halo+=l.clr.rgb*.032*exp(-.53*sc(width))*(.59+den)*(.93+.76*sc(align))*(1.-f/l.clr.w)/(1.+.46*f);
         }
       }
   }
   result+=halo;
 }
 result=clamp(result,0.,36.);
 if(p.info.z>0.)result=mix(hdr.read(gid).rgb,result,1./(p.info.z+1.));
 hdr.write(float4(result,1.),gid);
}
