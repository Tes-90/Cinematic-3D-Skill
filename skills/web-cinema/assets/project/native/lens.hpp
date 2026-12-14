#pragma once
#include "scene.hpp"
struct Cut {const char *name; int frames; float shutter=.45f;};
struct Shot {
 int no; float t,u,lenS,delta;
 Shot(int id,float local,float duration,float start):no(id),t(local),u(local/duration),lenS(duration),delta(start+local){}
};
const V Aqua={.23,.72,1.0},Ash={.75,.9,1.},SeaGreen={.17,.77,.7},Honey={1.,.47,.15},Red={1.,.038,.012},Red2={1.,.107,.026},Lamp={1.,.68,.34},Foggy={.052,.114,.143};
inline Axes rx(float t){return Axes{}.rotate(X,t);}
inline Axes ry(float t){return Axes{}.rotate(Y,t);}
inline Axes rz(float t){return Axes{}.rotate(Z,t);}
struct Lens{
 V eye={0,1,-4},to={0,1,0};
 float hfov=58,roll=0,focal=0,radius=.021;
 float gain=1,density=.076,sea=0,shafts=0,bloom=1;
 V mist=Foggy,ambient={.067,.096,.112},sky={.088,.152,.18};
 float fade=1,flash=0,caustic=0;
 void look(V e,V f,float fov=58,float R=0,float rad=.021f,float depth=0){eye=e;to=f;hfov=fov;roll=R;radius=rad;focal=depth;}
 void shake(float t,float s){
    eye+=s*V{.27f*sinf(t*45.3)+.58f*sinf(t*17.2),.28f*sinf(t*73.6)+.58f*sinf(t*19.7+.3),.5f*sinf(t*27.1)};
    to+=s*V{.54f*sinf(t*31.1),.42f*cosf(t*35.8+.1)+.27f*sinf(t*62.),0};roll+=s*.53f*sinf(t*24.1);
 }
 void water(float deep=1){sea=2;ambient=V{.051,.154,.190}/deep;mist=V{.0145,.121,.154}/deep;density=.137f*deep;sky=mist*1.14f;shafts=.87;caustic=.84f/deep;}
 void outside(){sea=1;ambient={.098,.163,.198};mist={.111,.203,.237};density=.033;sky={.202,.318,.375};}
 Camera camera(float time)const{
   V d=unit(to-eye),r=rot(unit(cross(fabsf(d.y)>.9999f?Z:Y,d)),d,roll),v=unit(cross(d,r));
   return {q(eye,time),q(r,tanf(.5*hfov*PI/180)),q(v,radius),q(d,focal>0?focal:len(to-eye))};
 }
};
