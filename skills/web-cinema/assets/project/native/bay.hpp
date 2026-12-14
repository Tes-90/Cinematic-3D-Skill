#pragma once
#include "lens.hpp"
#include "reflection.h"
inline NSArray<NSString*>* labels(){return @[@"07",@"ABYSS   /   07",@"DEEP SEA LAB",@"DEPTH   3 840 M",@"SONAR",@"O₂    98.4 %",@"AIRLOCK",@"B - 02",@"PELAGIC",@"CAUTION   •   PRESSURE"];}

struct Palette{int black,hull,paint,metal,brass,chrome,wet,rust,rubber,stripe,ice,fire,red,ink,sea,screen,glow,foam,bell,frill,cord,rock,teal;}m;
void setup(Mesh& g){
 m.black=g.surface({.018,.026,.033},.49,.36,ENAMEL);
 m.hull=g.surface({.108,.183,.187},.45,.53,WALL);
 m.paint=g.surface({.51,.49,.37},.37,.46,ENAMEL);
 m.metal=g.surface({.18,.22,.235},.33,.8,IRON);
 m.brass=g.surface({.57,.28,.083},.235,.78,COPPER);
 m.chrome=g.surface({.46,.54,.58},.175,.84,POLISHED);
 m.wet=g.surface({.068,.086,.09},.16,.43,WET);
 m.rust=g.surface({.65,.083,.018},.33,.59,ENAMEL);
 m.rubber=g.surface({.008,.01,.013},.6,.06,RUBBER);
 m.stripe=g.surface({.9,.49,.047},.41,.34,HAZARD);
 m.ice=g.surface({.16,.88,1},.3,.07,LUMEN,3.5);
 m.fire=g.surface({1,.384,.089},.3,.14,LUMEN,4.6);
 m.red=g.surface({1,.056,.012},.4,.1,LUMEN,2.7);
 m.ink=g.surface({.9,.8,.49},.51,.33,DECAL);
 m.sea=g.surface({.03,.3,.45},.86,0,ABYSS_VOLUME);
 m.screen=g.surface({.14,.94,.82},.39,0,VFD,1.47);
 m.glow=g.surface({.027,.36,.34},.55,.12,LUMEN,.97);
 m.foam=g.surface({.31,.84,1},.56,0,LUMEN,1.16);
 m.bell=g.surface({.37,.78,1},.53,0,ABYSS_BELL);
 m.frill=g.surface({.71,.24,.25},.59,0,LUMEN,1.68);
 m.cord=g.surface({.98,.46,.16},.63,0,LUMEN,1.76);
 m.rock=g.surface({.012,.05,.069},.82,.05,CONCRETE);
 m.teal=g.surface({.019,.142,.154},.36,.68,ENAMEL);
}
const V port={0,2.16,2.52};
V dial(float a){return X*sinf(a)+Y*cosf(a);}
void arc(Mesh&g,V p,float r,float a,float b,float tube,int mat,int n=16){
 Path pts;for(int j=0;j<=n;j++)pts.push_back(p+r*dial(mix(a,b,float(j)/n)));g.cable(pts,tube,mat,6);
}
void gauge(Mesh&g,V p,float r,float v){
 g.rod(p,p-.052f*Z,r,m.brass,36);
 p-=.054f*Z;g.rod(p,p-.008f*Z,r*.9f,m.black,32);p-=.011f*Z;
 arc(g,p,.73*r,-2.31,1.42,.008,m.foam,24);arc(g,p,.73*r,1.48,2.31,.008,m.red);
 for(int i=0;i<17;i++){V d=dial(-2.31+i*.28875);g.rod(p+.55f*r*d,p+.75f*r*d,.004,m.paint,5);}
 g.rod(p-.012f*Z,p-.012f*Z+.81f*r*dial(v),.009,m.fire,7);
 g.rod(p,p-.024f*Z,.12*r,m.chrome);
}
void crate(Mesh&g,V p,int mat){
 g.box(p,{1.03,.68,.88},mat,.055);
 for(float d:{-1.f,1.f}){
  g.box(p+Y*.29f*d,{1.06,.06,.92},m.metal,.011);
  g.box(p+X*.36f*d,{.095,.716,.951},m.black,.014);
  g.box(p+X*.36f*d+.48f*Z,{.076,.127,.024},m.brass);
 }
 g.plane(p+.444f*Z,-.42f*X,.128f*Y,m.ink,7);
}
void scenery(Mesh&g){
 Random rng{22};
 int floorBegin=int(g.v.size());
 g.plane({0,-.045,-1.2},7*X,8*Z,m.black);
 for(int k=0;k<9;k++){
   float z=-4.57f+k*.84f;
   for(int j=-2;j<=2;j++){
     float x=j*1.36f;
     g.box({x,-.028,z},{1.35,.056,.831},m.wet,.007);
     for(float d:{-1.f,1.f})g.rod({x+.626f*d,-.003,z+.36f},{x+.626f*d,.003,z+.36f},.019,m.metal,6);
   }
   for(float d:{-1.f,1.f}){
    g.box({d*1.26f,.003,z},{.032,.005,.82},m.brass);
    g.box({d*1.47f,.002,z},{.18,.01,.826},m.black);
    for(int j=0;j<12;j++)g.box({d*1.47f,.011,z-.38f+j*.069f},{.19,.02,.019},m.metal);
    if(k%2==0)g.box({d*1.19f,.008,z},{.024,.01,.31},m.glow);
   }
 }
 if(CINE_FLOOR_Y!=0.)g.move(floorBegin,CINE_FLOOR_Y*Y);
 g.plane({0,4.51,-1.2},7*X,8*Z,m.black);
 g.plane({0,2.25,-4.94},-7*X,4.54f*Y,m.hull);
 for(float d:{-1.f,1.f}){
   g.plane({d*3.4f,2.25,-1.21},7.53f*Z,4.53f*Y,m.hull);
   for(int j=0;j<5;j++){
     float z=2.13-j*1.57;
     g.box({3.22f*d,2.2,z},{.33,4.48,.17},m.black,.023);
     g.box({3.057f*d,2.2,z},{.025,4.48,.089},m.metal);
     g.box({d*2.88f,3.93,z},{.27,1.43,.17},m.metal,.023,rz(-d*.77));
     g.box({d*1.36f,4.39,z},{2.71,.19,.19},m.metal,.022);
     g.box({d*3.045f,1.54,z},{.045,.24,.164},m.stripe);
     g.box({d*3.24f,1.75,z-.78f},{.25,2.55,1.294},j%2?m.hull:m.teal,.041);
     g.box({d*3.08f,2.14,z-.78f},{.06,1.05,1.013},m.black,.026);
     for(int i=0;i<11;i++)g.box({d*3.03f,1.71f+.085f*i,z-.78f},{.061,.034,.93},m.metal);
     if(j%2==0)g.box({d*2.96f,2.94,z-.77f},{.09,.06,1.19},m.ice,.017);
     g.bezier({d*2.27f,4.3,z},{d*2.24f,3.47,z-.61f},{d*2.18f,3.8,z-1.11f},{d*2.23f,4.34,z-1.57f},.029,m.rubber);
   }
   for(int j=0;j<4;j++){
     float x=d*(2.11f-.243f*j);
     g.rod({x,4.188,-4.9},{x,4.188,2.4},.105,j%2?m.metal:m.brass,18);
     for(int k=0;k<6;k++)g.rod({x,4.188,-4.73f+k*1.31f},{x,4.188,-4.64f+k*1.31f},.122,m.black,16);
   }
   for(float y:{.24f,.47f,3.22f,3.51f}){
    g.rod({2.96f*d,y,-4.89},{2.96f*d,y,2.38},.104,y<.45?m.rust:m.brass,20);
    for(int j=0;j<8;j++)g.rod({2.96f*d,y,-4.6f+j},{2.96f*d,y,-4.53f+j},.133,m.metal,14);
   }
   for(int j=0;j<2;j++){
     float x=d*(2.84f+j*.29f);
     g.rod({x,0,2.26},{x,4.46,2.26},.116,j?m.rust:m.metal,20);
     for(int k=0;k<6;k++)g.rod({x,.25f+k*.73f,2.26},{x,.32f+k*.73f,2.26},.14,m.brass,14);
   }
   V c={d*2.26f,.55,1.812};
   g.box(c,{1.16,1.1,.88},m.teal,.065);
   g.box(c+Y*.59f,{1.24,.14,.984},m.metal,.031);
   g.box(c+Y*.878f+Z*.16f,{1.12,.666,.494},m.black,.053);
   V panel=c+Y*.89f-Z*.092f;
   g.box(panel,{1.024,.581,.026},m.metal,.012);
   g.box(panel-.024f*Z,{.96,.533,.027},m.black,.01);
   if(d<0){
    gauge(g,panel-.226f*X-.046f*Z,.194,-.76);
    gauge(g,panel+.226f*X-.046f*Z,.194,.94);
    g.plane(c+.23f*Y-.445f*Z,.65f*X,.082f*Y,m.ink,3);
   }else{
    V q=panel-.043f*Z;
    g.plane(q+.15f*Y,.75f*X,.094f*Y,m.screen,5);
    for(int i=0;i<39;i++){float h=.025+.157*abs(sin(i*.19))*rng(.31,1.);g.box(q+X*(i*.021f-.39f)+Y*(h*.5f-.175f),{.013,h,.009},i<34?m.glow:m.fire);}
    g.plane(c+.23f*Y-.445f*Z,.65f*X,.082f*Y,m.ink,8);
   }
   for(int k=0;k<9;k++){
     V b=c+X*(k*.117f-.47f)+Y*.67f-Z*.298f;
     g.box(b,{.074,.045,.106},k%3?m.rubber:m.rust,.009);
     g.box(b+.029f*Y,{.047,.015,.036},k%4?m.glow:m.fire);
     g.box(c+Y*(.08f-.042f*k)-Z*.451f,{.7,.021,.02},m.black);
   }
   g.box({d*2.58f,2.49,2.28},{.26,1.02,.2},m.black,.042);
   g.rod({d*2.58f,2.081,2.15},{d*2.58f,2.895,2.15},.052,m.fire,14);
   for(int i=0;i<6;i++)g.box({d*2.58f,2.105f+i*.155f,2.09},{.238,.017,.025},m.metal);
 }
 for(int k=0;k<4;k++){
   float z=1.11-1.58*k;
   g.box({0,4.294,z},{1.67,.205,.39},m.black,.047);
   for(int i=0;i<3;i++)g.box({0,4.18f,z+(i-1)*.09f},{1.36,.034,.061},m.fire);
 }
 for(int j=0;j<128;j++){
   V a=dial(TAU*j/128),b=dial(TAU*(j+1)/128);
   g.quad(port+1.77f*a,port+1.77f*b,port+4.29f*b,port+4.29f*a,m.hull);
   g.quad(port+1.77f*a,port+1.77f*b,port+1.77f*b+.4f*Z,port+1.77f*a+.4f*Z,m.metal);
   if(j%4==0){
     V p=port+1.98f*a;
     g.rod(p-.216f*Z,p-.31f*Z,.056,m.chrome,6);
     g.rod(p-.31f*Z,p-.314f*Z,.027,m.black,6);
   }
   g.rod(port+1.78f*a-.174f*Z,port+(j%4?1.814f:1.848f)*a-.174f*Z,.007,j%4?m.chrome:m.foam,5);
 }
 g.torus(port-.064f*Z,Z,1.964,.187,m.black,128,14);
 g.torus(port-.168f*Z,Z,1.96,.105,m.brass,144,16);
 g.torus(port-.13f*Z,Z,1.786,.049,m.chrome,144);
 g.torus(port+.26f*Z,Z,1.77,.027,m.ice,144);
 g.torus(port-.098f*Z,Z,2.129,.048,m.metal,144);
 for(int j=0;j<8;j++)arc(g,port-.247f*Z,1.866f,j*PI/4+.091f,(j+1)*PI/4-.091f,.012,j%4==0?m.fire:m.glow,20);
 g.plane({-2.312,3.165,2.51},.446f*X,.36f*Y,m.ink,0);
 g.plane({2.306,3.218,2.51},.54f*X,.125f*Y,m.screen,2);
 g.plane({2.306,3.088,2.51},.52f*X,.056f*Y,m.ink,1);
 g.box({0,.098,2.038},{2.56,.185,.34},m.black,.021);
 g.box({0,.102,1.858},{2.4,.085,.027},m.stripe);
 // Rear bulkhead and cargo.
 g.box({0,1.49,-4.84},{2.33,3.01,.18},m.black,.088);
 for(float d:{-1.f,1.f}){
  g.box({d*.508f,1.42,-4.73},{.997,2.81,.135},m.metal,.061);
  g.box({d*.508f,1.42,-4.65},{.768,2.39,.056},m.teal,.026);
  g.box({d*1.18f,1.56,-4.68},{.062,2.91,.079},m.fire);
  g.box({d*.508f,.58,-4.602},{.783,.14,.044},m.stripe);
 }
 g.plane({0,3.33,-4.93},-1.39f*X,.28f*Y,m.screen,6);
 V valve={0,1.46,-4.55};
 g.torus(valve,Z,.316,.037,m.rust,48);
 for(int i=0;i<6;i++)g.rod(valve,valve+.309f*dial(i*TAU/6),.02,m.rust);
 g.rod(valve-.19f*Z,valve+.09f*Z,.075,m.brass,14);
 crate(g,V{-2.273,.36,-3.52},m.rust);crate(g,V{-2.273,1.082,-3.52},m.teal);
 crate(g,V{2.412,.36,-3.96},m.paint);
 // Service catwalk, conduits and scattered hardware
 for(float side:{-1.f,1.f}){
  for(int j=0;j<36;j++){
   float z=-4.8f+j*.195f;
   for(float y:{.24f,3.23f})g.rod({2.85f*side,y,z},{2.812f*side,y,z},.017,m.chrome,6);
  }
  for(float y:{.66f,.77f,.88f}){
   g.rod({2.995f*side,y,-4.81},{2.995f*side,y,1.15},.032,y>.8?m.rust:m.chrome);
  }
  for(int j=0;j<5;j++){
   float z=1.6-j*1.4;
   g.box({side*2.89f,.794,z},{.18,.486,.053},m.metal,.012);
   for(int k=0;k<4;k++){
    float gap=.36f+.148f*k;
    g.bezier({side*(1.02f+.07f*k),4.4,z},{side*2.88f,4.38-gap,z-.14f},{side*2.03f,4.43-gap,z-.97f},{side*2.92f,4.38,z-1.42f},.021,k?m.rubber:m.rust,20);
   }
  }
  for(int j=0;j<3;j++) {
   V c={side*(2.48f+j*.094f),1.66,1.88};
   g.bezier(c,c+Y*1.07f,c+Z*.15f+X*side*.18f,c+X*.42f*side+Y*1.46f,.02,j?m.rubber:m.brass);
  }
  if(side<0)for(int k=0;k<12;k++){
   V p=port+1.979f*dial(k*TAU/12+.13f);
   g.rod(p-.274f*Z,p-.287f*Z,.027,m.chrome,7);
  }
  for(int j=0;j<6;j++){
   V p={side*2.26f+(j%3-1)*.455f,1.44f+(j<3?-.23f:.23f),1.665f};
   g.rod(p,p-.012f*Z,.015,m.chrome,6);
  }
  for(int j=0;j<3;j++){
   V a={side*(2.3f+j*.034f),.096,1.29};
   g.bezier(a,a-.14f*Y-1.9f*Z,a-.094f*Y+.69f*side*X,a+side*.62f*X-.063f*Y-1.704f*Z,.022,j==0?m.rust:m.rubber,17);
  }
 }
 // A discarded coil and inspection kit
 for(int i=0;i<5;i++)g.torus({-2.27f,.037f+.036f*i,-.57f},Y,.356f-i*.012f,.021,m.rubber,36,6);
 g.bezier({-2.27,.04,-.21},{-1.41,.014,-.21},{-1.57,.014,-1.52},{-.74,.029,-1.64},.021,m.rubber,26);
 g.rod({-.79,.028,-1.64},{-.68,.028,-1.64},.031,m.brass);
 V mug={1.855,1.21,1.57};
 g.rod(mug,mug+.157f*Y,.064,m.paint,28,.071);
 g.torus(mug+.156f*Y,Y,.07,.005,m.chrome);
 g.rod(mug+.157f*Y,mug+.158f*Y,.066,m.black,28);
 g.torus(mug+.082f*Y+.076f*X,Z,.043,.009,m.paint);
 for(int i=0;i<54;i++){
  float z=rng(-4.5f,1.2f),x=(i%2?-1:1)*rng(1.57,2.78);
  g.box({x,.014,z},{rng(.014,.088),.014,rng(.028,.078)},i%4?m.metal:m.rust,0,ry(rng(0,6)));
 }
}
