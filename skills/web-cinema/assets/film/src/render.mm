// offline film renderer for Apple Silicon
#import <Foundation/Foundation.h>
#import <Metal/Metal.h>
#import <MetalPerformanceShaders/MetalPerformanceShaders.h>
#include <chrono>
#include "scene.hpp"
#include "lens.hpp"
#include "reflection.h"
#include "shots.hpp"
#include "glyphs.hpp"
constexpr int nshot=sizeof(reel)/sizeof(reel[0]);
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
id<MTLComputePipelineState> pipeline(id<MTLDevice> dev,id<MTLLibrary> lib,NSString *fn){
 NSError *e=nil;auto pipeline=[dev newComputePipelineStateWithFunction:[lib newFunctionWithName:fn] error:&e];
 if(!pipeline){NSLog(@"%@ %@",fn,e);exit(4);}
 return pipeline;
}
static NSString *read(NSString *path){NSError* e=nil;NSString *s=[NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:&e];if(!s){NSLog(@"%@",e);exit(1);}return s;}
int main(int argc,char**argv){@autoreleasepool{
 if(argc==2 && string(argv[1])=="list"){
   printf("%d\n",fps);
   for(auto &c:reel) printf("%d %s\n",c.frames,c.name);
   return 0;
 }
 if(argc!=8 && argc!=9){fprintf(stderr,"render shot width height samples first count pass [source-dir] > frames.rgba\n");return 1;}
 int shotID=atoi(argv[1]),w=atoi(argv[2]),h=atoi(argv[3]),samples=atoi(argv[4]);
 int first=atoi(argv[5]),frames=atoi(argv[6]),style=atoi(argv[7]);
 if(shotID<0||shotID>=nshot||w<16||h<16||w>8192||h>8192||w%2||h%2||
    samples<1||samples>4096||first<0||frames<1||int64_t(first)+frames>reel[shotID].frames)return 1;
 int start=0;for(int i=0;i<shotID;i++)start+=reel[i].frames;
 float duration=float(reel[shotID].frames)/fps;
 float shutter=reel[shotID].shutter;
 id<MTLDevice> dev=MTLCreateSystemDefaultDevice();
 if(!dev.supportsRaytracing){fprintf(stderr,"A Metal ray tracing device is required.\n");return 2;}
 id<MTLCommandQueue> queue=[dev newCommandQueue];
 MTLCompileOptions *settings=[MTLCompileOptions new];
 NSError *e=nil;
 NSString *dir=argc==9 ? [NSString stringWithUTF8String:argv[8]] : @"src";
 auto part=[&](NSString *name){return read([dir stringByAppendingPathComponent:name]);};
 auto source=[@[part(@"reflection.h"),part(@"surface.h"),part(@"base.metal"),part(@"shade.metal"),part(@"film.metal")] componentsJoinedByString:@"\n"];
 id<MTLLibrary> lib=[dev newLibraryWithSource:source options:settings error:&e];
 if(!lib){NSLog(@"shader error %@",e);return 2;}
 auto trace=pipeline(dev,lib,@"trace");
 auto finish=pipeline(dev,lib,@"finish");
 auto highlights=pipeline(dev,lib,@"highlights");

 Mesh plant;
 setup(plant);
 if(plant.mats.empty()){fprintf(stderr,"No materials in setup().\n");return 2;}
 static_assert(CINE_WETNESS>=0 && CINE_WETNESS<=1 && CINE_WAVE>=0 && CINE_WAVE<=2,
               "Wetness must be 0..1 and wave strength 0..2");
 static_assert(CINE_WATER_ROUGHNESS>=0 && CINE_WATER_ROUGHNESS<=1,
               "Water roughness must be 0..1");
 scenery(plant,shotID);
 // The water is a distinct receiver, with its own ray hits and floor below.
 #if CINE_POOL
 static_assert(CINE_POOL_Y > CINE_FLOOR_Y && CINE_POOL_WIDTH>0 && CINE_POOL_LENGTH>0,
               "The pool needs a positive area and depth");
 int pool=plant.surface({.008,.039,.045},CINE_WATER_ROUGHNESS,0,SEA);
 plant.plane({CINE_POOL_X,CINE_POOL_Y,CINE_POOL_Z},CINE_POOL_WIDTH*X,-CINE_POOL_LENGTH*Z,pool,71);
 #endif
 if(plant.v.empty())plant.plane({0,-1000,0},X,Z,0);
 checkMesh(plant,plant.mats.size());
 auto matBuf=[dev newBufferWithBytes:plant.mats.data() length:plant.mats.size()*sizeof(Mat) options:MTLResourceStorageModeShared];
 fprintf(stderr,"Metal Cinema  %s  %s   %dx%d   %d frames   %zu static tris\n",dev.name.UTF8String,reel[shotID].name,w,h,frames,plant.v.size()/3);
 Accel world,actor;
 auto pre=[queue commandBuffer];world.build(dev,pre,plant);waitFor(pre);
 auto atlas=typography();
 auto mask=[dev newTextureWithDescriptor:[MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatR8Unorm width:AW height:AH mipmapped:NO]];
 [mask replaceRegion:MTLRegionMake2D(0,0,AW,AH) mipmapLevel:0 withBytes:atlas.data() bytesPerRow:AW];
 const int D=128;
 vector<uint8_t> noise(D*D*D*4);Random rnd{874038};for(auto& p:noise)p=rnd.idx(256);
 MTLTextureDescriptor *td=[MTLTextureDescriptor new];
 td.textureType=MTLTextureType3D;td.pixelFormat=MTLPixelFormatRGBA8Unorm;td.width=D;td.height=D;td.depth=D;td.usage=MTLTextureUsageShaderRead;
 auto vol=[dev newTextureWithDescriptor:td];
 [vol replaceRegion:MTLRegionMake3D(0,0,0,D,D,D) mipmapLevel:0 slice:0 withBytes:noise.data() bytesPerRow:D*4 bytesPerImage:D*D*4];
 auto rt=[&](int divisor){
    MTLTextureDescriptor *d=[MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatRGBA16Float width:w/divisor height:h/divisor mipmapped:NO];
    d.storageMode=MTLStorageModePrivate;d.usage=MTLTextureUsageShaderRead|MTLTextureUsageShaderWrite;
    return [dev newTextureWithDescriptor:d];
 };
 auto hdr=rt(1),seed=rt(2),soft=rt(2),wash=rt(2),veil=rt(2);
 auto g1=[[MPSImageGaussianBlur alloc]initWithDevice:dev sigma:max(.65f,w*.00165f)];
 auto g2=[[MPSImageGaussianBlur alloc]initWithDevice:dev sigma:max(.95f,w*.0054f)];
 auto g3=[[MPSImageGaussianBlur alloc]initWithDevice:dev sigma:max(2.f,w*.019f)];
 g1.edgeMode=g2.edgeMode=g3.edgeMode=MPSImageEdgeModeClamp;
 auto result=[dev newBufferWithLength:w*h*4 options:MTLResourceStorageModeShared];
 auto lights=[dev newBufferWithLength:1024*sizeof(Light) options:MTLResourceStorageModeShared];
 auto dispatch=[&](id<MTLComputeCommandEncoder> enc,int d){
   [enc dispatchThreads:MTLSizeMake(w/d,h/d,1) threadsPerThreadgroup:MTLSizeMake(8,8,1)];
   [enc endEncoding];
 };
 auto now=[](){return chrono::steady_clock::now();};auto tic=now();
 for(int f=0;f<frames;f++){@autoreleasepool{

    float time=(first+f+.5f)/fps;
    int ns=samples;
    int phases=shutter==0?1:min(ns,8);
    int lastGroup=-1; Mesh moving; Lens exposure;
    for(int s=0;s<ns;s++){@autoreleasepool{
      int group=s*phases/ns;
      float t=time+((group+.5f)/phases-.5f)*shutter/fps;
      Shot shot(shotID,t,duration,float(start)/fps);
      bool changed=lastGroup!=group;
      if(changed){
         lastGroup=group;moving.lights.clear();moving.v.clear();exposure=Lens{};
         animate(moving,shot,exposure);
         checkMesh(moving,plant.mats.size());
         if(f==0&&s==0)fprintf(stderr,"  %zu animated tris at first sample\n",moving.v.size()/3);
         if(!moving.mats.empty()){fprintf(stderr,"Define materials in setup(), not animate().\n");return 2;}
         if(len(exposure.eye-exposure.to)<.0001f){fprintf(stderr,"Camera and target coincide.\n");return 2;}
      }
      Lens lens=exposure;
      if(moving.v.empty())moving.plane({0,-1001,0},X,Z,0);
      auto cam=lens.camera(shot.delta);
      auto cmd=[queue commandBuffer];if(changed)actor.build(dev,cmd,moving);
      int count=0;
      for(auto *list:{&moving.lights,&plant.lights})for(const Light& l:*list){
          if(count>=1024){fprintf(stderr,"Maximum 1024 lights.\n");return 2;}
          ((Light*)lights.contents)[count++]=l;
      }
      Params p={cam,{float(w),float(h),float(s),float(count)},
      {time,float(ns),shot.u,float(style)},{lens.gain,lens.sea,0,lens.flash},
      q(lens.mist,lens.density),q(lens.ambient,lens.shafts),q(lens.sky,lens.caustic),{float(start+first+f),float(shotID),shot.delta,0}};
      auto enc=[cmd computeCommandEncoder];
      [enc setComputePipelineState:trace];
      [enc setAccelerationStructure:world.table atBufferIndex:0];
      [enc setAccelerationStructure:actor.table atBufferIndex:1];
      [enc setBuffer:world.vertices offset:0 atIndex:2];
      [enc setBuffer:actor.vertices offset:0 atIndex:3];
      [enc setBuffer:matBuf offset:0 atIndex:4];
      [enc setBuffer:lights offset:0 atIndex:5];
      [enc setBytes:&p length:sizeof(p) atIndex:6];
      [enc setTexture:hdr atIndex:0];[enc setTexture:mask atIndex:1];[enc setTexture:vol atIndex:2];
      dispatch(enc,1);
      waitFor(cmd);
    }}
    auto post=[queue commandBuffer];auto ce=[post computeCommandEncoder];
    [ce setComputePipelineState:highlights];[ce setTexture:hdr atIndex:0];[ce setTexture:seed atIndex:1];
    dispatch(ce,2);
    [g1 encodeToCommandBuffer:post sourceTexture:seed destinationTexture:soft];
    [g2 encodeToCommandBuffer:post sourceTexture:soft destinationTexture:wash];
    [g3 encodeToCommandBuffer:post sourceTexture:wash destinationTexture:veil];
    ce=[post computeCommandEncoder];
    [ce setComputePipelineState:finish];[ce setTexture:hdr atIndex:0];[ce setTexture:soft atIndex:1];
    [ce setTexture:wash atIndex:2];[ce setTexture:veil atIndex:3];[ce setTexture:vol atIndex:4];
    [ce setBuffer:result offset:0 atIndex:0];

    Q pass[3]={{time,time/duration,float(w),float(h)},{float(shotID),exposure.bloom,exposure.gain,float(style)},{0,0,float(start+first+f),exposure.fade}};
    [ce setBytes:pass length:sizeof(pass) atIndex:1];dispatch(ce,1);
    waitFor(post);
    if(fwrite(result.contents,1,w*h*4,stdout)!=w*h*4)return 6;
    if(f%12==0||f==frames-1)fprintf(stderr,"  frame %d   %d samples   %.2fs elapsed\n",first+f,ns,chrono::duration<double>(now()-tic).count());
 }}
 return 0;
}}
