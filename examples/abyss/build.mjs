import * as esbuild from 'esbuild';
import fs from 'node:fs';
import {gzipSync} from 'node:zlib';
// The same numeric header is compiled by the native film renderer.
const profile=fs.readFileSync('native/reflection.h','utf8');
const params=Object.fromEntries([...profile.matchAll(/^#define\s+CINE_(\w+)\s+([-\d.]+)\s*$/gm)].map(m=>[m[1],Number(m[2])]));
const required='FLOOR_Y WETNESS FLOOR_REFLECT POOL POOL_Y POOL_X POOL_Z POOL_WIDTH POOL_LENGTH WATER_REFLECT WAVE WATER_ROUGHNESS'.split(' ');
for(const name of required)if(!Number.isFinite(params[name]))throw Error('Invalid CINE_'+name);
if(params.POOL_Y<=params.FLOOR_Y||params.POOL_LENGTH<=0||params.POOL_WIDTH<=0)throw Error('Water requires a positive surface area and depth');
if(!['FLOOR_REFLECT','POOL','WATER_REFLECT'].every(n=>[0,1].includes(params[n])))throw Error('Reflection switches must be 0 or 1');
if(params.WETNESS<0||params.WETNESS>1||params.WAVE<0||params.WAVE>2||params.WATER_ROUGHNESS<0||params.WATER_ROUGHNESS>1)throw Error('Out-of-range surface parameters');
const lighting=fs.readFileSync('native/lighting.h','utf8');
const actors=fs.readFileSync('native/drifters.inc','utf8').split(/\r?\n/).map(s=>s.trim()).filter(s=>s&&!s.startsWith('//')).map(s=>{
 const match=s.match(/^DRIFTER\(([^)]+)\)$/);if(!match)throw Error('Bad actor line: '+s);
 const nums=match[1].split(',').map(Number);
 if(nums.length!==4||!nums.every(Number.isFinite)||nums[3]<=0)throw Error('Bad actor data: '+s);
 nums[2]*=-1;return nums;
});
const bundled=await esbuild.build({define:{__DRIFTERS__:JSON.stringify(actors),__CINEMA_REFLECTIONS__:JSON.stringify(params),__BAY_LIGHTS__:JSON.stringify(lighting)},entryPoints:['src/main.ts'],target:'es2022',platform:'browser',bundle:true,minify:true,write:false,format:'iife',loader:{'.glsl':'text','.png':'dataurl'},plugins:[{name:'bake',setup(b){b.onLoad({filter:/cabin\.bin$/},({path})=>({loader:'binary',contents:gzipSync(fs.readFileSync(path),{level:5})}))}}]});
const credits=['LICENSE','CREDITS.md','DEPENDENCIES.md'].map(f=>fs.readFileSync(f,'utf8')).join('\n');
const licenses=credits+'\n'+['three','fflate','@dimforge/rapier3d-compat'].map(s=>s+'\n'+fs.readFileSync('node_modules/'+s+'/LICENSE','utf8')).join('\n');
const html=fs.readFileSync('src/index.html','utf8').replace('<!--APP-->',()=>'<script type="text/plain" id="licenses">'+licenses+'</script><script>'+bundled.outputFiles[0].text.replace(/<\/script/ig,'<\\/script')+'</script>');
fs.mkdirSync('dist',{recursive:true});fs.writeFileSync('dist/Abyss-07.html',html);console.log('Built',Buffer.byteLength(html),'bytes');
