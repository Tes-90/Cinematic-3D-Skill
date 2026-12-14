#pragma once
#include "lens.hpp"

// EXAMPLE • An orrery in an observatory. Durations are integer frames.
constexpr int fps=24;
constexpr Cut reel[]={{"Escapement",42,.32f},{"Meridian",48,.46f},{"Transit",78,.44f}};
inline NSArray<NSString*>* labels(){return @[@"M E R I D I A N    /    0 7"];}

struct Palette {int gold,brass,slate,chrome,star,ice,sun,water,stone,ink,blue,globe;} m;
void setup(Mesh& g){
 m.gold=g.surface({.87,.48,.15},.22,.93,POLISHED);
 m.brass=g.surface({.45,.21,.07},.34,.86,COPPER);
 m.slate=g.surface({.018,.034,.048},.26,.68,ENAMEL);
 m.chrome=g.surface({.65,.72,.82},.16,.96);
 m.star=g.surface({1,.44,.095},.21,.48,LUMEN,3.6);
 m.ice=g.surface({.38,.64,1},.4,.36,LUMEN,1.7);
 m.sun=g.surface({1,.40,.069},.36,.1,LUMEN,5.6);
 m.water=g.surface({.027,.052,.064},.14,.45,WET);
 m.stone=g.surface({.037,.058,.079},.66,.24,CONCRETE);
 m.ink=g.surface({.73,.48,.21},.43,.42,VFD,1.1);
 m.blue=g.surface({.023,.174,.235},.18,.68);
 m.globe=g.surface({.22,.48,.64},.19,.55,OPAL);
}
const V center={0,1.62,0};
void scenery(Mesh& g,int shot){
 g.plane(CINE_FLOOR_Y*Y,40*X,-40*Z,m.water);
 for(int i=0;i<52;i++){
   float a=i*TAU/52;Axes A=ry(a);
   V p=A.c*6.4f;
   if(p.z<-1.9)continue;
   g.box(p+4*Y,{.24,8,.43},m.stone,.028,A);
   g.box(p+4*Y-.22f*A.c,{.04,8,.026},m.brass,0,A);
   if(i%3==0)g.box(p+3.9f*Y-.25f*A.c,{.019,6,.015},m.ice,0,A);
   for(int j=0;j<4;j++)g.box(p+Y*(.3f+.14f*j),{.35,.052,.49},m.gold,0,A);
 }
 for(float r:{3.9f,4.f,4.1f,5.8f,6.1f})g.torus(.08f*Y,Y,r,.016,m.brass,120);
 for(int j=0;j<6;j++){
   float r=1.22f-.08f*j;
   g.rod(Y*(.07f*j-.016f),Y*(.07f*j+.06f),r,m.slate,104);
   g.torus(Y*(.07f*j+.055f),Y,r,.014,j==3?m.star:m.gold,100);
 }
 g.box({0,.206,-1.158},{.60,.111,.052},m.gold,.012);
 g.plane({0,.206,-1.186},.57f*X,.09f*Y,m.ink,0);
 for(int k=0;k<128;k++){
   Axes A=ry(TAU*k/128);
   g.box(A.c*1.148f+Y*.098f,{.015,.087,.019},m.gold,0,A);
   g.box(A.c*3.85f+Y*.082f,{.026,.009,k%8?.11f:.26f},k%8?m.brass:m.gold,0,A);
 }
 for(int k=0;k<18;k++){
   float a=TAU*k/18;
   g.rod(center+Z*.048f+rot(Y,Z,a)*1.23f,center+Z*.048f+rot(Y,Z,a)*1.311f,.009,m.gold);
   g.oval(center+Z*.048f+rot(Y,Z,a)*1.311f,{.021,.021,.021},m.gold);
 }
 g.torus(center+Z*.048f,Z,1.311f,.008,m.brass,156);
 for(int k=0;k<6;k++){
   float a=TAU*k/6;
   g.rod(Y*.37+rot(X,Y,a)*.75f,Y*.43+rot(X,Y,a)*.75f,.04,m.gold);
 }
 // Dial and outer cradle.
 for(float r:{1.15f,1.18f,1.218f})g.torus(center,Z,r,.016,m.gold,160,10);
 for(int j=0;j<180;j++){
   Axes A=rz(TAU*j/180);bool major=j%15==0;
   g.box(center+A.b*1.184f,{major?.032f:.008f,major?.167f:.063f,.048},major?m.gold:m.brass,0,A);
   if(j%5==0)g.oval(center+A.b*1.234f-.023f*Z,{.013,.013,.013},major?m.star:m.chrome,{},10,7);
 }
 for(float d:{-1.f,1.f}){
    V elbow=center+d*X*1.44f;
    g.rod(elbow,elbow-1.4f*Y,.045,m.gold,24,.098);
    g.rod(elbow,center+d*X*1.123f,.058,m.brass,24);
    g.rod(elbow-.076f*Z,elbow+.076f*Z,.102,m.gold,24);
    g.rod(elbow-.081f*Z,elbow-.078f*Z,.078,m.slate,24);
    for(int i=0;i<4;i++)g.torus(elbow-(.12f+.35f*i)*Y,Y,.096,.011,m.gold);
    g.rod(elbow-1.37f*Y,elbow-1.69f*Y,.133,m.slate,40,.23);
 }
 Random rnd{39};
 for(int i=0;i<870;i++){
    V p={rnd(-8,8),rnd(.03,6),rnd(.8,7)};
    float r=rnd(.001,.009);
    g.oval(p,{r,r,r},i%4?m.ice:m.star,{},5,3);
 }
 g.light({-2,4,-2},{17,11,6},.62,9);
 g.light({2.6,3.4,.9},{8,21,42},.59,10);
 g.light({-.6,3.3,3.1},{5,13,24},.53,11);
}
void animate(Mesh& g,const Shot& s,Lens& lens){
 float t=s.delta,u=s.u;
 lens.sky={.031,.073,.145};lens.ambient={.096,.128,.19};
 lens.mist={.008,.029,.056};lens.density=.021;lens.shafts=.16;lens.bloom=.55;lens.gain=.88;
 if(s.no==0){
    lens.look({-1.24f+.53f*u,2.48f,-1.19f},{-.66f+.2f*u,2.43f,.01},44,-.23f+.18f*u,.013);
    lens.fade=sm(0,.3,t);
 }else if(s.no==1){
    lens.look({1.79f-.85f*u,1.19f+.48f*u,-1.58f-.79f*u},center+X*(.18f-.29f*u),50,.07,.011);
 }else{
    float a=.19f-.42f*u;
    lens.look({sinf(a)*7,2.79f-1.31f*u,-6.6f-1.5f*u},center-.18f*Y,57,0,.013);
    lens.fade=1-sm(.86f,1,u);
 }
 g.oval(center,{.244,.244,.244},m.sun,{},64,36);
 g.light(center,{2.94,1.13,.24},-.32,3.3);
 for(int k=0;k<3;k++){
   float r=.988f-k*.207f;
   Axes A=ry(t*(.34f+.151f*k)+2.37f*k).rotate(X,.34f+.47f*k);
   g.torus(center,A.c,r,.025,m.gold,108,10);
   g.torus(center,A.c,r-.039f,.008,m.chrome,96);
   for(int j=0;j<72;j++){
     Axes B=A.rotate(A.c,TAU*j/72);
     g.box(center+B.b*(r-.033f),{.012,.063,.018},j%9?m.brass:m.star,0,B);
   }
   Axes B=A.rotate(A.c,k*2.34f+t*(.85f+.36f*k));
   V orb=center+B.a*r;
   float sz=.089f-.006f*k;
   g.oval(orb,{sz,sz,sz},k==1?m.globe:m.blue,B,36,22);
   g.torus(orb,B.b,sz*1.02f,.007,m.gold,48);
   if(k==0)g.torus(orb,B.b,.127,.007,m.brass,48);
   g.oval(center-B.a*r,{.063,.063,.063},m.gold,{},20,14);
 }
}
