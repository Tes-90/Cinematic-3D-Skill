#pragma once
// +Y up, +Z forward
#import <simd/simd.h>
#include <vector>
#include <array>
#include <cmath>
#include <algorithm>
#include <cstdint>
#include <string>
#include <utility>
#include <cstdio>
#include <cstdlib>
using namespace std;
using V=simd_float3;
using Q=simd_float4;
using V2=simd_float2;
constexpr float PI=3.141592654f,TAU=6.28318530718f;
constexpr V X={1,0,0},Y={0,1,0},Z={0,0,1},O={0,0,0};
inline float cl(float a,float l=0,float h=1){return max(l,min(h,a));}
inline float sm(float l,float h,float x){auto a=cl((x-l)/(h-l));return a*a*(3-2*a);}
inline float s5(float l,float h,float x){auto a=cl((x-l)/(h-l));return a*a*a*(a*(6*a-15)+10);}
inline float bell(float u){return expf(-u*u);}
inline float pulse(float x,float a,float b,float c,float d){return sm(a,b,x)*(1-sm(c,d,x));}
inline float sq(float x){return x*x;}
inline float mix(float a,float b,float f){return a+(b-a)*f;}
inline V mix(V a,V b,float f){return a+(b-a)*f;}
inline V unit(V v){return v*simd_rsqrt(max(1.e-13f,simd_dot(v,v)));}
inline V cross(V a,V b){return simd_cross(a,b);}
inline float len(V v){return simd_length(v);}
inline V ortho(V d){return unit(cross(abs(d.y)<.92f?Y:Z,d));}
inline V rot(V v,V n,float a){return v*cosf(a)+cross(n,v)*sinf(a)+n*simd_dot(v,n)*(1-cosf(a));}
inline Q q(V v,float f=0){return simd_make_float4(v,f);}
inline float fract(float a){return a-floorf(a);}
inline uint32_t hash32(uint32_t a){a^=a>>16;a*=0x7feb352du;a^=a>>15;a*=0x846ca68bu;return a^(a>>16);}
struct Random{uint32_t n;float operator()(float lo=0,float hi=1){return mix(lo,hi,float(hash32(n++)>>8)*0x1p-24f);}int idx(int count){return min(count-1,(int)(operator()()*count));}};
struct Axes{
 V a=X,b=Y,c=Z;
 V operator()(V v)const{return a*v.x+b*v.y+c*v.z;}
 Axes rotate(V axis,float angle)const{return {rot(a,axis,angle),rot(b,axis,angle),rot(c,axis,angle)};}
};
struct Vertex{Q p,n,uv;};
struct Mat{Q tint,param;};
struct Light{Q p,clr,aim;};
struct Camera{Q eye,right,up,ahead;};
struct Params{Camera cam;Q info,ctl,state,fog,amb,sky,extra;};
struct Digit{V p;float w,h;};
using Path=vector<V>;
using Profile=vector<Digit>;
#include "surface.h"

struct Mesh{
 vector<Vertex> v;
 vector<Light> lights;
 vector<Mat> mats;
 int surface(V base,float rough=.6,float metal=0,int kind=PLAIN,float glow=0,float detail=1){
   mats.push_back({q(base,rough),{metal,float(kind),glow,detail}});return (int)mats.size()-1;
 }
 void light(V p,V rgb,float radius=.12,float reach=7,V aim=O,float cone=-1){
   lights.push_back({q(p,radius),q(rgb,reach),q(unit(aim),cone)});
 }
 void tri(V a,V b,V c,V na,V nb,V nc,int m,Q u={0,0,0,1},Q w={1,0,0,1},Q t={1,1,0,1}){
   v.push_back({q(a,m),q(na),u});v.push_back({q(b,m),q(nb),w});v.push_back({q(c,m),q(nc),t});
 }
 void quad(V a,V b,V c,V d,int m,int tag=0,float ao=1){
   V n=unit(cross(b-a,d-a));
   Q A={0,0,float(tag),ao},B={1,0,float(tag),ao},C={1,1,float(tag),ao},D={0,1,float(tag),ao};
   tri(a,b,c,n,n,n,m,A,B,C);tri(a,c,d,n,n,n,m,A,C,D);
 }
 void plane(V p,V dx,V dy,int m,int tag=0,float ao=1){
   dx*=.5f;dy*=.5f;
   quad(p-dx-dy,p+dx-dy,p+dx+dy,p-dx+dy,m,tag,ao);
 }
 void move(int first,V origin,Axes a={},V s=V{1,1,1}){
   for(size_t i=first;i<v.size();++i){
     auto &u=v[i];u.p=q(origin+a(u.p.xyz*s),u.p.w);u.n=q(unit(a(u.n.xyz/s)));
   }
 }
 void box(V p,V size,int m,float bevel=0,Axes a={}){
   const V h=size*.5f;
   const V axis[]={a.a,a.b,a.c};
   if(bevel<=.0001){
    for(int d=0;d<3;d++)for(float s:{-1.f,1.f})
     plane(p+axis[d]*(s*h[d]),axis[(d+1)%3]*(s*size[(d+1)%3]),axis[(d+2)%3]*size[(d+2)%3],m);
    return;
   }
   bevel=min(bevel,.97f*simd_reduce_min(h));
   V core=h-bevel;
   for(int d=0;d<3;d++)for(float s:{-1.f,1.f}){
     int j=(d+1)%3,k=(d+2)%3;V b[4][4],n[4][4];
     for(int x=0;x<4;x++)for(int y=0;y<4;y++){
       V pt=O;pt[d]=s*h[d];pt[j]=x<2?-h[j]+bevel*x:h[j]-bevel*(3-x);
       pt[k]=y<2?-h[k]+bevel*y:h[k]-bevel*(3-y);
       V co=simd_clamp(pt,-core,core); n[x][y]=unit(a(pt-co));b[x][y]=p+a(co)+bevel*n[x][y];
     }
     for(int x=0;x<3;x++)for(int y=0;y<3;y++){
       tri(b[x][y],b[x+1][y],b[x+1][y+1],n[x][y],n[x+1][y],n[x+1][y+1],m);
       tri(b[x][y],b[x+1][y+1],b[x][y+1],n[x][y],n[x+1][y+1],n[x][y+1],m);
     }
   }
 }
 void rod(V a,V b,float r,int m,int N=10,float end=-1,bool caps=true){
   if(end<0)end=r;
   const V w=unit(b-a),u=ortho(w),h=cross(w,u);
   float taper=(r-end)/max(.001f,len(b-a));
   V prev=u;
   for(int i=1;i<=N;i++){
      float t=TAU*i/N; V now=cosf(t)*u+sinf(t)*h;
      V aa=a+prev*r,bb=a+now*r,cc=b+now*end,dd=b+prev*end;
      V na=unit(prev+w*taper),nb=unit(now+w*taper);
      tri(aa,bb,cc,na,nb,nb,m);tri(aa,cc,dd,na,nb,na,m);
      if(caps){tri(a,bb,aa,-w,-w,-w,m);tri(b,dd,cc,w,w,w,m);}
      prev=now;
   }
 }
 void tube(const Profile &p,int m,int N=9,V axis=O,bool cap=true,float fold=0){
   if(p.size()<2)return;
   V last[128],nl[128];int K=(int)p.size();
   if(N<3||N>126)abort();
   V U=axis;
   for(int j=0;j<K;j++){
     V center=p[j].p;
     int ia=max(0,j-1),ib=min(K-1,j+1);
     V w=unit(p[ib].p-p[ia].p);
     if(len(U)<.01f||abs(simd_dot(U,w))>.998f)U=ortho(w);
     U=unit(U-w*simd_dot(U,w));
     V B=cross(w,U),cur[128],nc[128];
     float k1=(p[ia].w-p[ib].w)/max(.0001f,len(p[ib].p-p[ia].p));
     float k2=(p[ia].h-p[ib].h)/max(.0001f,len(p[ib].p-p[ia].p));
     for(int i=0;i<N;i++){
       float a=TAU*i/N,c=cosf(a),s=sinf(a);
       float damp=1+fold*(.66f*cosf(a*5+j*.35f)+.34f*sinf(a*9-j*.2f));
       cur[i]=center+damp*(U*(c*p[j].w)+B*(s*p[j].h));
       nc[i]=unit(U*c*p[j].h+B*s*p[j].w+w*((c*c*k1+s*s*k2)*.5f*(p[j].w+p[j].h)));
     }
     for(int i=0;i<N;i++){
        int k=(i+1)%N;
        if(j){tri(last[i],last[k],cur[k],nl[i],nl[k],nc[k],m);tri(last[i],cur[k],cur[i],nl[i],nc[k],nc[i],m);}
        if(cap&&j==0)tri(center,cur[k],cur[i],-w,-w,-w,m);
        if(cap&&j==K-1)tri(center,cur[i],cur[k],w,w,w,m);
     }
     copy(cur,cur+N,last);copy(nc,nc+N,nl);
   }
 }
 void cable(const Path& p,float r,int m,int N=7,float r2=-1,bool cap=true){
   Profile profile;
   for(int i=0;i<(int)p.size();i++){float rr=r2<0?r:mix(r,r2,(float)i/(p.size()-1));profile.push_back({p[i],rr,rr});}
   tube(profile,m,N,O,cap);
 }
 void bezier(V a,V b,V c,V d,float r,int m,int K=14,int N=7,float r2=-1){
   Path path;
   for(int j=0;j<=K;j++){float u=float(j)/K,t=1-u;path.push_back(t*t*t*a+3*t*t*u*b+3*t*u*u*c+u*u*u*d);}
   cable(path,r,m,N,r2);
 }
 void torus(V p,V axis,float radius,float r,int m,int K=36,int N=8){
   V u=ortho(axis),b=cross(axis,u);Path path;
   for(int i=0;i<=K;i++){float t=TAU*i/K;path.push_back(p+radius*(u*cosf(t)+b*sinf(t)));}
   cable(path,r,m,N,-1,false);
 }
 void oval(V p,V r,int m,Axes a={},int N=16,int K=11){
   if(N<3||N>128||K<2)abort();
   V pos[128],nm[128];
   for(int j=0;j<=K;j++){
     float t=PI*(float(j)/K-.5f);
     V pp[128],nn[128];
     for(int i=0;i<N;i++){
        float w=TAU*i/N;
        V b={cosf(w)*cosf(t),sinf(t),sinf(w)*cosf(t)};
        pp[i]=p+a(b*r);nn[i]=unit(a(b/r));
     }
     if(j)for(int i=0;i<N;i++){
        int k=(i+1)%N;
        if(j>1)tri(pos[i],pos[k],pp[k],nm[i],nm[k],nn[k],m);
        if(j<K)tri(pos[i],pp[k],pp[i],nm[i],nn[k],nn[i],m);
     }
     copy(pp,pp+N,pos); copy(nn,nn+N,nm);
   }
 }
};
