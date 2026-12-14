#include <metal_stdlib>
#include <metal_raytracing>
using namespace metal;
using namespace raytracing;

struct Vertex{float4 p,n,uv;};
struct Mat{float4 tint,param;};
struct Light{float4 p,clr,aim;};
struct Camera{float4 eye,right,up,ahead;};
struct Params{Camera cam;float4 info,ctl,state,fog,amb,sky,extra;};
struct Hit{float3 p,n,geo;float4 uv;float t;uint index;};
struct Skin{float3 base,n,emit;float rough,metal,ao,wet;int type;};
constexpr sampler tile(coord::normalized, address::repeat, filter::linear);
constexpr sampler linearClamp(coord::normalized, address::clamp_to_edge, filter::linear);
constant float pi=3.14159265359f;
inline float sc(float x){return x*x;}
inline float max3(float3 x){return max(max(x.x,x.y),x.z);}
inline float mean3(float3 x){return dot(x,float3(.25,.55,.20));}
inline float pulse(float a,float b,float c,float d,float x){return smoothstep(a,b,x)*(1.-smoothstep(c,d,x));}
inline float modulo(float a,float b){return b*fract(a/b);}
inline float slat(float a,float b,float r){return 1.-smoothstep(r,r+.003,abs(modulo(a+.5*b,b)-.5*b));}
inline uint hash32(uint a){a^=a>>16;a*=0x7feb352du;a^=a>>15;a*=0x846ca68bu;return a^(a>>16);}
inline float rand1(thread uint& seed){return float(hash32(seed++))/4294967296.;}
inline float3 sphere(thread uint& seed){
 float z=2.*rand1(seed)-1.,theta=2.*pi*rand1(seed);
 return float3(float2(cos(theta),sin(theta))*sqrt(max(0.f,1.-z*z)),z);
}
inline float4 volume(texture3d<float> field,float3 p){return field.sample(tile,p*(1./128.));}
inline float randSpot(float2 p){return fract(52.982f*fract(dot(p,float2(.06711056,.00583715))));}
inline Hit firstHit(ray r,primitive_acceleration_structure world,primitive_acceleration_structure actors,
                    device const Vertex* stat,device const Vertex* dyn){
 intersector<triangle_data> ix;
 ix.assume_geometry_type(geometry_type::triangle);
 ix.force_opacity(forced_opacity::opaque);
 auto a=ix.intersect(r,world);
 bool got=a.type==intersection_type::triangle;
 if(got)r.max_distance=a.distance;
 auto b=ix.intersect(r,actors);
 bool live=b.type==intersection_type::triangle;
 Hit hit;
 if(!got&&!live){hit.t=1000.;return hit;}
 auto tri=live?b:a;
 float2 f=tri.triangle_barycentric_coord;
 float e=1.-f.x-f.y;
 device const Vertex* v=(live?dyn:stat)+3*tri.primitive_id;
 hit.t=tri.distance;
 hit.index=uint(v[0].p.w+.1);
 hit.p=r.origin+r.direction*tri.distance;
 hit.n=normalize(e*v[0].n.xyz+f.x*v[1].n.xyz+f.y*v[2].n.xyz);
 hit.uv=e*v[0].uv+f.x*v[1].uv+f.y*v[2].uv;
 hit.geo=normalize(cross(v[1].p.xyz-v[0].p.xyz,v[2].p.xyz-v[0].p.xyz));
 if(dot(hit.geo,r.direction)>0.)hit.geo=-hit.geo;
 if(dot(hit.n,hit.geo)<0.)hit.n=-hit.n;
 if(dot(hit.n,r.direction)>.001)hit.n=hit.geo;
 return hit;
}
inline bool blocked(ray r,primitive_acceleration_structure world,primitive_acceleration_structure actors){
 intersector<triangle_data> ix;
 ix.assume_geometry_type(geometry_type::triangle);
 ix.force_opacity(forced_opacity::opaque);
 ix.accept_any_intersection(true);
 if(ix.intersect(r,world).type==intersection_type::triangle)return true;
 return ix.intersect(r,actors).type==intersection_type::triangle;
}
inline float glyph(texture2d<float> atlas,int id,float2 uv){
 float2 st=float2(id%4,id/4)+float2(uv.x,1.-uv.y);
 return atlas.sample(linearClamp,st/float2(4,16)).r;
}

inline float fb(texture3d<float> f,float3 w){
  return volume(f,w).x*.56+volume(f,w*2.34).y*.26+volume(f,w*5.12).z*.125+volume(f,w*12.3).w*.055;
}
