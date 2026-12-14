#include <metal_stdlib>
#include <metal_raytracing>
using namespace metal;
using namespace raytracing;
struct Vertex{float4 p,n,uv;};
struct Mat{float4 tint,params;};
struct Sample{float4 p,n;};
struct Data{uchar4 cold,warm;};
uint hash(uint a){a^=a>>16;a*=0x7feb352du;a^=a>>15;a*=0x846ca68bu;return a^(a>>16);}
float rnd(thread uint& s){return float(hash(s++)>>8)*0x1p-24f;}
float3 hemi(float3 n,thread uint& s){
 float a=6.283185*rnd(s),z=2.*rnd(s)-1.;
 return normalize(n+float3(float2(cos(a),sin(a))*sqrt(1.-z*z),z)+.000001);
}
float3 emitter(int id,thread uint& s){
 float2 u=float2(rnd(s),rnd(s))-.5;
 if(id==0){float r=1.67*sqrt(u.x+.5);return float3(BAY_WINDOW_X+r*cos(6.283*u.y),BAY_WINDOW_Y+r*sin(6.283*u.y),BAY_WINDOW_Z);}
 if(id<=2)return float3((id==1?-BAY_SCONCE_X:BAY_SCONCE_X)+u.x*.1,BAY_SCONCE_Y+.8*u.y,BAY_SCONCE_Z);
 return float3(1.24*u.x,BAY_ROW_Y,BAY_ROW_Z-float(id-3)*BAY_ROW_GAP+.18*u.y);
}
float3 direct(primitive_acceleration_structure scene,float3 p,float3 n,int id,thread uint&s){
 float3 delta=emitter(id,s)-p;
 float d=max(.001,length(delta));float3 l=delta/d;
 float dotNL=max(0.,dot(n,l));if(dotNL==0.||d<.015)return 0.;
 intersector<triangle_data> ix;ix.assume_geometry_type(geometry_type::triangle);ix.accept_any_intersection(true);
 if(ix.intersect(ray(p,l,.0004,d-.005),scene).type!=intersection_type::none)return 0.;
 float3 color=id==0?float3(.93,6.3,10.8):(id<=2?float3(2.9,1.22,.39):float3(2.16,1.03,.46));
 return color*(dotNL/(d*d+(id==0?1.5:.19)));
}
uchar3 encode(float3 a){return uchar3(saturate(sqrt(max(float3(0.),a)/5.))*255.+.5);}
kernel void bake(primitive_acceleration_structure scene[[buffer(0)]],device Vertex *v[[buffer(1)]],device Mat *materials[[buffer(2)]],device Sample* inputs[[buffer(3)]],device Data *out[[buffer(4)]],constant uint &off[[buffer(5)]],constant uint &count[[buffer(6)]],uint gid[[thread_position_in_grid]]){
 uint idx=gid+off,seed=hash(idx);Sample at=inputs[idx];
 float3 normal=at.n.xyz;
 if(length(normal)<.9){out[idx]={uchar4(0),uchar4(0)};return;}
 float3 origin=at.p.xyz+.002*normal;
 float3 cold=0.,warm=0.;float ao=0.,window=0.;
 intersector<triangle_data> ix;ix.assume_geometry_type(geometry_type::triangle);
 for(uint i=0;i<count;i++){
  float3 p=origin,n=normal,beta=1.;
  float3 dir=emitter(0,seed)-p;float dst=length(dir);
  if(ix.intersect(ray(p,normalize(dir),.001,max(.002,dst-.005)),scene).type==intersection_type::none)window+=1.;
  for(int depth=0;depth<2;depth++){
    float3 d=hemi(n,seed);auto hit=ix.intersect(ray(p,d,.0005,13.),scene);
    if(depth==0)ao+=(hit.type==intersection_type::none)?1.:smoothstep(.0,.54,hit.distance);
    if(hit.type==intersection_type::none)break;
    device Vertex* tri=v+3*hit.primitive_id;
    n=normalize(cross(tri[1].p.xyz-tri[0].p.xyz,tri[2].p.xyz-tri[0].p.xyz));
    if(dot(n,d)>0.)n=-n;p+=d*hit.distance+n*.002;
    Mat m=materials[int(tri[0].p.w)];
    float3 albedo=clamp(m.tint.rgb*(1.-.46*m.params.x)*1.34,.036,.85);
    float3 glow=m.tint.rgb*m.params.z;
    if(int(m.params.y)==16)glow*=.23;
    bool warmSource=glow.r>glow.b;
    cold+=beta*((warmSource?float3(0.):glow)+albedo*direct(scene,p,n,0,seed));
    warm+=beta*((warmSource?glow:float3(0.))+albedo*6.*direct(scene,p,n,1+int(rnd(seed)*6.),seed));
    beta*=albedo;
  }
 }
 float inv=1./float(count);
 out[idx]={uchar4(encode(cold*inv),uchar(255.*ao*inv+.5)),uchar4(encode(warm*inv),uchar(255.*window*inv+.5))};
}
