// Offline A/B check at a fixed time and lens. Reframe for a different stage.
import {chromium} from 'playwright-core';
import {strict as assert} from 'node:assert';
import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';
import {mkdirSync} from 'node:fs';
const browser=await chromium.launch({channel:'chrome',headless:true,args:process.platform==='darwin'?['--use-angle=metal','--enable-gpu']:[]});
const dir='build/reflections';
mkdirSync(dir,{recursive:true});
try{
 const p=await browser.newPage({viewport:{width:1080,height:720}});
 await p.context().setOffline(true);
 const errors=[];
 p.on('request',r=>{if(/^https?:/.test(r.url()))errors.push('network request')});
 p.on('console',m=>{if(m.type()==='error'||/feedback loop|GL_INVALID|INVALID_OPERATION/i.test(m.text()))errors.push(m.text())});
 p.on('pageerror',e=>errors.push(e.message));
 await p.goto(pathToFileURL(resolve('dist/Abyss-07.html')).href);
 await p.waitForSelector('#loading',{state:'hidden',timeout:45000});
 const press=k=>p.keyboard.press(k);
 const set=async(id,k,enabled)=>{if(await p.isChecked('#'+id)!==enabled)await press(k);assert.equal(await p.isChecked('#'+id),enabled)};
 const image=async name=>{
  await p.waitForTimeout(310);
  const data=await p.screenshot({path:dir+'/'+name+'.png'});
  await p.evaluate(async ([key,s])=>{
   const b=Uint8Array.from(atob(s),c=>c.charCodeAt(0));
   const pic=await createImageBitmap(new Blob([b],{type:'image/png'}));
   const canvas=new OffscreenCanvas(pic.width,pic.height);
   const ctx=canvas.getContext('2d');ctx.drawImage(pic,0,0);
   const pixels=ctx.getImageData(0,0,pic.width,pic.height).data;
   (window.fixtureFrames??={})[key]=pixels;pic.close();
  },[name,data.toString('base64')])
 };
 const change=async(a,b)=>{
  const v=await p.evaluate(([a,b])=>{
   const x=window.fixtureFrames[a],y=window.fixtureFrames[b];let count=0,mean=0;
   for(let i=x.length/2;i<x.length;i+=4){
    const d=(Math.abs(x[i]-y[i])+Math.abs(x[i+1]-y[i+1])+Math.abs(x[i+2]-y[i+2]))/3;
    if(d>8)count++;mean+=d
   }
   return {changed:count,mean:mean/(x.length/8)}
  },[a,b]);
  console.log(a,'vs',b,v);return v
 };
 await press('Space');
 await p.click('#options');await p.fill('#wetness','.92');await p.fill('#ripple','.68');await p.click('#resume');
 await press('h');await p.mouse.move(542,227);await p.mouse.down();await p.mouse.move(542,343);await p.mouse.up();
 await set('waterBody','t',false);await set('reflectOn','r',false);
 await image('floor-off');await press('r');await image('floor-on');
 await set('waterReflect','v',true);await press('t');await image('mixed');
 await press('v');await image('water-off');await press('v');await image('repeat');
 const a=await change('floor-off','floor-on'),b=await change('mixed','water-off'),noise=await change('mixed','repeat');
 for(const result of [a,b]){
   assert(result.changed>600,'The receiver is missing or too small in the test view');
   assert(result.mean>noise.mean+.08,'No measurable reflected image above the same-view control')
 }
 await press('h');await p.click('#options');await p.fill('#ripple','0');await p.click('#resume');await press('h');
 await image('still-water');
 assert((await change('mixed','still-water')).mean>noise.mean+.035,'Inspect the wave normals');
 await p.keyboard.down('d');await p.waitForTimeout(393);await p.keyboard.up('d');await image('side-view');
 await p.setViewportSize({width:390,height:844});await image('portrait');
 assert(!errors.length,errors.slice(0,2).join('\n'));console.log('Reflection checks passed')
}finally{await browser.close()}
