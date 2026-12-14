import R from '@dimforge/rapier3d-compat';
export async function walker(){
 await R.init();
 const world=new R.World({x:0,y:0,z:0});
 function box(x,z,w,l){world.createCollider(R.ColliderDesc.cuboid(w/2,2.4,l/2).setTranslation(x,2,z));}
 box(0,4.98,7,.95);box(0,-2.41,7,.96);
 for(let sign of [-1,1]){
  box(3.3*sign,0,.91,11);box(2.3*sign,-1.77,1.36,1.21);
 }
 box(-2.29,3.63,1.1,1.14);box(2.37,4,1.09,1);
 const body=world.createRigidBody(R.RigidBodyDesc.kinematicPositionBased().setTranslation(0,1,3.3));
 const collider=world.createCollider(R.ColliderDesc.capsule(.51,.22),body);
 const controller=world.createCharacterController(.017);world.step();
 return (pos,velocity)=>{
   body.setTranslation({x:pos.x,y:1,z:pos.z},true);
   world.propagateModifiedBodyPositionsToColliders();
   controller.computeColliderMovement(collider,velocity);
   const m=controller.computedMovement();
   pos.x+=m.x;pos.z+=m.z;
 };
}
