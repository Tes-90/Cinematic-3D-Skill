#pragma once
#include "bay.hpp"
#include "lighting.h"

// Native and interactive outputs use the same setup(), labels() and scenery().
// These are the offline lighting pass and camera track for that shared set.
constexpr int fps=24;
constexpr Cut reel[]={{"Surface",72,.30f},{"Viewport",72,.38f}};
void scenery(Mesh& g,int){
 scenery(g);
 g.light({BAY_WINDOW_X-.36f,BAY_WINDOW_Y+.26f,BAY_WINDOW_Z-.14f},{3.2,20.4,33.1},.74,10);
 for(float side:{-1.f,1.f}){
  g.light({side*(BAY_SCONCE_X-.02f),BAY_SCONCE_Y-.07f,BAY_SCONCE_Z-.095f},{7.8,3.0,.81},.146,5.6);
  g.light({side*2.89f,2.92f,-.1f},{.18,1.58,2.14},.17,5.);
  g.light({side*1.19f,1.6f,-4.5f},{2.2,.76,.19},.13,4.);
 }
 for(int i=0;i<4;i++)
  g.light({0,BAY_ROW_Y-.182f,BAY_ROW_Z-i*BAY_ROW_GAP},{6.1,3.73,1.87},.38,7);
}
// Match the web actors' world centres and pulse. The live version uses
// blended layers. Offline, thin luminous geometry is visible in secondary rays.
struct Drifter {float x,y,z,r;};
static constexpr Drifter bloom[]={
#define DRIFTER(x,y,z,r) {x,y,z,r},
#include "drifters.inc"
#undef DRIFTER
};
static void marineLife(Mesh& g,float t){
 for(int i=0;i<int(sizeof(bloom)/sizeof(bloom[0]));i++){
  auto a=bloom[i];int start=int(g.v.size());
  float k=.5f+.5f*sinf(t*1.72f);
  int M=i?36:72,K=i?10:18;
  auto cap=[&](float u,float v){
   float ang=1.724f*v,r=sinf(ang)*(1+.015f*cosf(16*u)*v)*(1-.123f*k);
   float y=(.69f*cosf(ang)+powf(v,5)*(.064f*cosf(8*u)+.039f*cosf(16*u)))*(1+.23f*k);
   return V{r*cosf(u),y,-r*sinf(u)};
  };
  auto add=[&](V2 a,V2 b,V2 c){
   auto normal=[&](V2 q){
    float u=q.x,h=max(.001f,q.y);
    return unit(cross(cap(u,h+.003f)-cap(u,h-.003f),cap(u+.003f,h)-cap(u-.003f,h)));
   };
   g.tri(cap(a.x,a.y),cap(b.x,b.y),cap(c.x,c.y),normal(a),normal(b),normal(c),
      m.bell,{a.x,a.y,0,1},{b.x,b.y,0,1},{c.x,c.y,0,1});
  };
  for(int j=0;j<M;j++)for(int l=0;l<K;l++){
   float u=TAU*j/M,v=TAU*(j+1)/M,h=float(l)/K,e=float(l+1)/K;
   add(V2{u,h},V2{u,e},V2{v,e});
   if(l)add(V2{u,h},V2{v,e},V2{v,h});
  }
  Random rnd{uint32_t(179+i*13)};
  for(int j=0;j<26;j++){
   const bool fringe=j<8;const float u=fringe?j*TAU/8:(j-8)*TAU/18;
   float length=fringe?rnd(1.42f,2.11f):rnd(1.04f,2.90f);
   Profile cord;int N=i?13:22;
   for(int l=0;l<=N;l++){
    float h=float(l)/N;
    float ang=u+h*(fringe?2.7f:.25f)+.139f*sinf(14*h+u*3)*h;
    float radius=(fringe?.32f+.051f*cosf(h*10+u):.94f-.44f*h)*(1-.123f*k*(1-h));
    V c={radius*cosf(ang)+h*(.217f*sinf(h*8-t*1.42f+u*1.41f)-.42f*h),
         (fringe?.24f:-.064f)-length*h+.03f*sinf(u*2+h*10-t*1.82f),
         -radius*sinf(ang)-h*.172f*cosf(6*h-t+u)};
    float rad=(fringe?.061f*(1+.48f*cosf(h*58+u)):.009f)*(1-h*.918f);
    cord.push_back({c,rad,rad*(fringe?.54f:1.f)});
   }
   g.tube(cord,fringe?m.frill:j%3?m.cord:m.foam,fringe?6:4,O,false);
  }
  V loc={a.x+(.48f+(i?0.f:.42f))*sinf(t*.256f+3*i),a.y+.18f*sinf(.93f*t+i),a.z-.38f*cosf(t*.42f+i)};
  Axes axes=rz(-.22f+.17f*sinf(.51f*t+i*3)+(i%2)*.4f).rotate(Y,-.14f*t-i).rotate(X,-.12f*cosf(t*.41f+i));
  g.move(start,loc,axes,V{a.r,a.r,a.r});
 }
}

void animate(Mesh& g,const Shot& s,Lens& lens){
 const float t=s.delta,u=sm(0,1,s.u);
 marineLife(g,t);
 lens.sky={.061,.393,.639};lens.ambient={.089,.132,.167};
 lens.mist={.004,.038,.065};lens.density=.035;lens.shafts=.19;lens.bloom=.29;lens.gain=.88;
 if(s.no==0){
  lens.look({.12f-.31f*u,1.01f-.26f*u,-4.17f+1.22f*u},
            {-.02f,.24f+.47f*u,1.46f},78,0,.0028);
 }else{
  lens.look({-.19f+.51f*u,1.48f+.19f*u,-2.91f+2.7f*u},
            {0,1.93f+.22f*u,2.97f},80,0,.0042);
 }
 // Pendant can appear in the reflection even when it is outside the frame.
 V pivot={-2.23f,4.158f,.43f},line=rot(-Y,Z,.115f*sinf(2.31f*t));
 g.rod(pivot,pivot+1.41f*line,.005f,m.black,9);
 g.torus(pivot+1.48f*line,rot(Z,Y,.21f*sinf(t)),.094f,.014f,m.brass,48,10);
}
