#import <Foundation/Foundation.h>
#import <Metal/Metal.h>
#include "bay.hpp"
#include <fstream>
#include <numeric>
struct Accel {
 id<MTLBuffer> vertices=nil,scratch=nil;
 id<MTLAccelerationStructure> table=nil;
 size_t size=0;
 void build(id<MTLDevice> dev, id<MTLCommandBuffer> cmd,const Mesh& mesh){
    size_t bytes=mesh.v.size()*sizeof(Vertex);
    if(!vertices||vertices.length<bytes)vertices=[dev newBufferWithLength:(bytes+131072) options:MTLResourceStorageModeShared];
    memcpy(vertices.contents,mesh.v.data(),bytes);
    MTLAccelerationStructureTriangleGeometryDescriptor *tri=[MTLAccelerationStructureTriangleGeometryDescriptor descriptor];
    tri.vertexBuffer=vertices;
    tri.vertexStride=sizeof(Vertex);
    tri.vertexFormat=MTLAttributeFormatFloat3;
    tri.triangleCount=mesh.v.size()/3;
    tri.opaque=YES;
    auto *desc=[MTLPrimitiveAccelerationStructureDescriptor descriptor];
    desc.geometryDescriptors=@[tri];
    auto sizes=[dev accelerationStructureSizesWithDescriptor:desc];
    if(!table||size<sizes.accelerationStructureSize){
       size=sizes.accelerationStructureSize+131072;
       table=[dev newAccelerationStructureWithSize:size];
    }
    if(!scratch||scratch.length<sizes.buildScratchBufferSize)
      scratch=[dev newBufferWithLength:sizes.buildScratchBufferSize+131072 options:MTLResourceStorageModePrivate];
    id<MTLAccelerationStructureCommandEncoder> enc=[cmd accelerationStructureCommandEncoder];
    [enc buildAccelerationStructure:table descriptor:desc scratchBuffer:scratch scratchBufferOffset:0];
    [enc endEncoding];
 }
};
static void checkMesh(const Mesh& mesh,size_t count){
 if(mesh.v.size()%3){fprintf(stderr,"Triangle stream must be a multiple of three.\n");exit(2);}
 for(const auto& v:mesh.v)if(!(v.p.w>=0 && v.p.w<count)){
   fprintf(stderr,"Invalid material index %.0f (%zu materials).\n",v.p.w,count);exit(2);
 }
}
static void waitFor(id<MTLCommandBuffer> cmd){
 [cmd commit];[cmd waitUntilCompleted];
 if(cmd.error){NSLog(@"GPU error %@",cmd.error);exit(3);}
}
// Pack one chart per triangle. Rotate to the longest edge to bound texel waste.
struct Chart {int first,w,h,x,y;float u;};
struct Sample {Q p,n;};
int main(int argc,char**argv){@autoreleasepool{
 int samples=argc>1?atoi(argv[1]):64;
 if(samples<1||samples>1024)return 1;
 Mesh scene;setup(scene);scenery(scene);checkMesh(scene,scene.mats.size());
 auto dev=MTLCreateSystemDefaultDevice();
 if(!dev||!dev.supportsRaytracing){fprintf(stderr,"Metal ray tracing is required to rebake.\n");return 1;}
 vector<Chart> charts;int W=2048,H=0,x=0,y=0;
 for(int i=0;i<scene.v.size();i+=3){
   Vertex *v=&scene.v[i];float d=0;int j=0;
   for(int k=0;k<3;k++){
     float l=len(v[k].p.xyz-v[(k+1)%3].p.xyz);
     if(l>d){d=l;j=k;}
   }
   rotate(v,v+j,v+3);
   V a=v[0].p.xyz,b=v[1].p.xyz-a,c=v[2].p.xyz-a;
   float h=len(cross(b,c))/max(.00001f,d),u=cl(simd_dot(c,b)/max(.000001f,d*d));
   int w=min(768,int(ceil(d*26))),height=min(768,int(ceil(h*26)));
   if(h*d<.002f)w=height=0;
   if(h<.035f&&d>.14)w=ceil(d*11),height=0;
   charts.push_back({i,w+1,height+1,0,0,u});
 }
 sort(charts.begin(),charts.end(),[](auto&a,auto&b){return a.h>b.h;});
 for(auto&c:charts){
   if(c.w>W)return 2;
   if(x+c.w>W){x=0;y=H;}
   c.x=x;c.y=y;x+=c.w;H=max(H,y+c.h);
 }
 if(H>8192)return 2;
 vector<Sample> pts(W*H);
 vector<Q> uv(scene.v.size());
 for(auto &c:charts){
   Vertex *v=&scene.v[c.first];
   V a=v[0].p.xyz,b=v[1].p.xyz-a,k=v[2].p.xyz-a;
   V n0=unit(cross(b,k));
   for(int i=0;i<3;i++){
    float xp=i==2?c.u:float(i),yp=i==2;
    uv[c.first+i]={(c.x+.5f+xp*(c.w-1))/W,(c.y+.5f+yp*(c.h-1))/H,0,0};
   }
   for(int j=0;j<c.h;j++)for(int i=0;i<c.w;i++){
    float t=c.h==1?1.f/3:float(j)/(c.h-1);
    float s=c.w==1?1.f/3:cl(float(i)/(c.w-1)-c.u*t,0,1-t);
    s=.999*s+.000333;t=.999*t+.000333;
    V p=a+b*s+k*t;
    V n=unit(v[0].n.xyz*(1-s-t)+s*v[1].n.xyz+t*v[2].n.xyz);
    // Planes are double-sided. Face their samples toward the cabin.
    if(len(v[0].n.xyz-v[1].n.xyz)<.001&&len(v[1].n.xyz-v[2].n.xyz)<.001){
      if((p.z>2.50&&n.z>.9)||(p.z< -4.91&&n.z<-.9)||(abs(p.x)>3.39&&p.x*n.x>0)||(p.y>4.49&&n.y>0)||int(v[0].p.w)==m.ink||int(v[0].p.w)==m.screen)n=-n;
    }
    pts[(c.y+j)*W+c.x+i]={q(p,v[0].p.w),q(n)};
   }
 }
 const int atlas=W*H;
 for(int z=0;z<16;z++)for(int j=0;j<8;j++)for(int i=0;i<12;i++)for(int face=0;face<6;face++){
   V p={-2.75f+i*.5f,.25f+.5f*j,-4.5f+.45f*z},n=O;n[face/2]=face%2?1:-1;
   pts.push_back({q(p,-1),q(n)});
 }
 auto queue=[dev newCommandQueue];auto cmd=[queue commandBuffer];Accel world;
 world.build(dev,cmd,scene);waitFor(cmd);
 NSError *err=nil;
 auto code=[NSString stringWithContentsOfFile:@"native/bake.metal" encoding:NSUTF8StringEncoding error:&err];
 auto rig=[NSString stringWithContentsOfFile:@"native/lighting.h" encoding:NSUTF8StringEncoding error:&err];
 if(!code||!rig){NSLog(@"%@",err);return 3;}
 code=[@[rig,code] componentsJoinedByString:@"\n"];
 auto lib=[dev newLibraryWithSource:code options:nil error:&err];
 if(!lib){NSLog(@"%@",err);return 3;}
 auto ps=[dev newComputePipelineStateWithFunction:[lib newFunctionWithName:@"bake"] error:&err];
 if(!ps){NSLog(@"%@",err);return 3;}
 auto input=[dev newBufferWithBytes:pts.data() length:pts.size()*sizeof(Sample) options:MTLResourceStorageModeShared];
 auto mat=[dev newBufferWithBytes:scene.mats.data() length:scene.mats.size()*sizeof(Mat) options:MTLResourceStorageModeShared];
 auto output=[dev newBufferWithLength:pts.size()*8 options:MTLResourceStorageModeShared];
 fprintf(stderr,"%zu triangles, %dx%d charts, %d samples, 1536 six-way probes\n",scene.v.size()/3,W,H,samples);
 for(unsigned off=0;off<pts.size();off+=65536){
   auto buf=[queue commandBuffer];auto e=[buf computeCommandEncoder];
   [e setComputePipelineState:ps];[e setAccelerationStructure:world.table atBufferIndex:0];
   [e setBuffer:world.vertices offset:0 atIndex:1];[e setBuffer:mat offset:0 atIndex:2];
   [e setBuffer:input offset:0 atIndex:3];[e setBuffer:output offset:0 atIndex:4];
   [e setBytes:&off length:4 atIndex:5];[e setBytes:&samples length:4 atIndex:6];
   [e dispatchThreads:MTLSizeMake(min(size_t(65536),pts.size()-off),1,1) threadsPerThreadgroup:MTLSizeMake(64,1,1)];
   [e endEncoding];waitFor(buf);
 }
 ofstream file("src/cabin.bin",ios::binary);
 auto emit=[&](const void* p,size_t n){file.write((const char*)p,n);};
 uint32_t info[]={uint32_t(scene.v.size()),uint32_t(scene.mats.size()),uint32_t(W),uint32_t(H),uint32_t(samples)};
 emit(info,sizeof info);emit(scene.mats.data(),scene.mats.size()*sizeof(Mat));
 for(int d=0;d<3;d++)for(int i=0;i<scene.v.size();i++){
   auto v=scene.v[i];Q a=d==0?v.p:d==1?v.n:v.uv;
   if(d==0)emit(&a,16);
   else if(d==1){for(int j=0;j<3;j++){int16_t l=round(cl(a[j],-1,1)*32767);emit(&l,2);}}
   else {uint16_t coords[]={uint16_t(uv[i].x*65535+.5f),uint16_t(uv[i].y*65535+.5f),uint16_t(a.x*65535+.5f),uint16_t(a.y*65535+.5f),uint16_t(a.z)};emit(coords,sizeof coords);}
 }
 emit(output.contents,pts.size()*8);file.close();return file.fail()?4:0;
}}
