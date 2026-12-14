import * as T from 'three';
import waterGL from './water.glsl';

declare const __CINEMA_REFLECTIONS__: Record<string,number>;
export const optics = __CINEMA_REFLECTIONS__;

// Reusable horizontal planar capture. A separate target per visible, distinct
// height prevents water from sliding across the floor reflection. No readback.
class PlaneCapture {
 private view = new T.PerspectiveCamera();
 private target?: T.WebGLRenderTarget;
 private clip = new T.Plane();
 private side = new T.Vector4();
 private far = new T.Vector4();
 private direction = new T.Vector3();
 readonly vp = new T.Matrix4();
 constructor(private height:number, private hdr:boolean){}
 draw(renderer:T.WebGLRenderer,scene:T.Scene,camera:T.PerspectiveCamera,w:number,h:number){
  const view=this.view, surface=this.height;
  if(camera.position.y<=surface+.002)return null;
  view.copy(camera,false);
  view.position.y=2*surface-camera.position.y;
  this.direction.set(0,0,-1).applyQuaternion(camera.quaternion);
  this.direction.y*=-1;
  view.up.set(0,1,0).applyQuaternion(camera.quaternion);view.up.y*=-1;
  view.lookAt(this.direction.add(view.position));view.updateMatrixWorld();
  // Keep the world above the receiver. Use the actual off-axis projection
  // (including temporal jitter), not a fixed FOV approximation.
  this.clip.normal.set(0,1,0);this.clip.constant=-surface-.00065;
  this.clip.applyMatrix4(view.matrixWorldInverse);
  const n=this.clip.normal, c=this.side.set(n.x,n.y,n.z,this.clip.constant);
  const far=this.far.set(n.x<0?-1:1,n.y<0?-1:1,1,1).applyMatrix4(camera.projectionMatrixInverse);
  const d=c.dot(far);
  if(d<=1e-5)return null;
  c.multiplyScalar(2/d);
  const m=view.projectionMatrix.elements;
  m[2]=c.x-m[3];m[6]=c.y-m[7];m[10]=c.z-m[11];m[14]=c.w-m[15];
  view.projectionMatrixInverse.copy(view.projectionMatrix).invert();
  this.vp.multiplyMatrices(view.projectionMatrix,view.matrixWorldInverse);
  if(!this.target){
   this.target=new T.WebGLRenderTarget(w,h,{type:this.hdr?T.HalfFloatType:T.UnsignedByteType,
    depthBuffer:true,generateMipmaps:true,minFilter:T.LinearMipmapLinearFilter});
  }
  this.target.setSize(w,h);
  renderer.setRenderTarget(this.target);renderer.render(scene,view);
  return this.target.texture
 }
 dispose(){this.target?.dispose();this.target=undefined}
}

export function installReflections(r:T.WebGLRenderer,scene:T.Scene,deck:T.Mesh,U:any,hdr:boolean){
 const o=optics;
 const floor=new PlaneCapture(o.FLOOR_Y,hdr),pool=new PlaneCapture(o.POOL_Y,hdr);
 const waterMap={value:null as T.Texture|null};
 const bounds=new T.Vector4(o.POOL_X,-o.POOL_Z,o.POOL_WIDTH*.5,o.POOL_LENGTH*.5);
 U.basin={value:bounds};U.groundY={value:o.FLOOR_Y};
 U.wetness={value:o.WETNESS};U.waterBody={value:0};U.floorImage={value:0};
 U.mirrorVP.value=floor.vp;
 const ripple={value:o.WAVE},available={value:0};
 const water=new T.Mesh(new T.PlaneGeometry(o.POOL_WIDTH,o.POOL_LENGTH),
  new T.ShaderMaterial({
   transparent:true,premultipliedAlpha:true,depthWrite:true,
   uniforms:{reflectionMap:waterMap,waterVP:{value:pool.vp},available,ripple,
    rough:{value:o.WATER_ROUGHNESS},waterDepth:{value:o.POOL_Y-o.FLOOR_Y},
    time:U.time,lit:U.lit,eye:U.eye,aim:U.aim,lamp:U.lamp},
   vertexShader:'varying vec3 P; void main(){P=(modelMatrix*vec4(position,1.)).xyz;gl_Position=projectionMatrix*viewMatrix*vec4(P,1.);}',
   fragmentShader:waterGL
  }));
 water.rotation.x=-Math.PI/2;water.position.set(bounds.x,o.POOL_Y,bounds.y);
 water.name='Shallow water';water.renderOrder=26;water.visible=false;
 scene.add(water);
 const frustum=new T.Frustum(),vp=new T.Matrix4();
 const box=new T.Box3().setFromObject(water),floorBox=new T.Box3().setFromObject(deck);
 let w=8,h=8;
 function update(cam:T.PerspectiveCamera,state:any){
  frustum.setFromProjectionMatrix(vp.multiplyMatrices(cam.projectionMatrix,cam.matrixWorldInverse));
  const visible=!!state.waterBody&&cam.position.y>o.POOL_Y+.002&&frustum.intersectsBox(box);
  const ground=!!state.reflectOn&&state.wetness>0&&cam.position.y>o.FLOOR_Y+.002&&frustum.intersectsBox(floorBox);
  const reflectPool=visible&&!!state.waterReflect;
  U.waterBody.value=+visible;U.wetness.value=state.wetness;ripple.value=state.ripple;
  // Break all sampler links before binding either render target.
  water.visible=false;waterMap.value=null;U.mirror.value=null;
  available.value=0;U.floorImage.value=0;
  if(ground||reflectPool){
   const previous=r.getRenderTarget(),wasVisible=deck.visible;
   let a:T.Texture|null=null,b:T.Texture|null=null;
   try{
    U.pass.value=1;deck.visible=false;
    if(ground)a=floor.draw(r,scene,cam,w,h);
    if(reflectPool)b=pool.draw(r,scene,cam,w,h);
   }finally{
    r.setRenderTarget(previous);deck.visible=wasVisible;U.pass.value=0;
   }
   U.mirror.value=a;U.floorImage.value=+!!a;
   waterMap.value=b;available.value=+!!b;
  }
  water.visible=visible;
 }
 return {update,resize(width:number,height:number){w=Math.max(8,width);h=Math.max(8,height)},
   dispose(){floor.dispose();pool.dispose();scene.remove(water);water.geometry.dispose();water.material.dispose()}};
}
