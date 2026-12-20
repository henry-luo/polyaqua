// Cache the per-vertex fallback outside the public tree. The live viewer
// evaluates each fragment at display resolution instead.
import {readFileSync,writeFileSync,mkdirSync,readdirSync} from 'node:fs';
import {resolve} from 'node:path';
import {chrome} from './chrome.mjs';

const [source,raw,...only]=process.argv.slice(2);
mkdirSync(raw+'/colors',{recursive:true});
const keys=readdirSync(raw).filter(f=>/^(aqua-(sea|life|shell)|kelp-fish|treegen-shell|serenity)--.*\.json$/.test(f) &&
  (!only.length || only.includes(f.slice(0,-5))));
await chrome(async (page,url)=>{
  await page.goto(url+'tools/bake.html');
  let done=0, failed=0;
  for (const file of keys) {
    const r=JSON.parse(readFileSync(raw+'/'+file));
    if (!r.materials[0].vertex || r.materials[0].uniforms.skinMap) continue;
    try {
      for(const [index,g] of r.geometry.entries()) {
        const m=r.materials[index]||r.materials[0];
        const n=g.positions.length/3;
        const streams={position:g.positions,normal:g.normals,...g.attributes};
        if(g.uvs) streams.uv=g.uvs;
        if(g.colors) streams.color=g.colors;
        const widths=Object.fromEntries(Object.entries(g.attributes||{}).map(([k,v])=>[k,v.length/n]));
        const packed={};
        for(const [key,a] of Object.entries(streams)) packed[key]=Buffer.from(new Float32Array(a).buffer).toString('base64');
        const textures={};
        for(const t of r.textures) {
          const data=readFileSync(resolve(source,'aquaria',t.src));
          textures[t.id]='data:image/'+t.src.split('.').at(-1)+';base64,'+data.toString('base64');
        }
        const rgba=await page.evaluate(async input=>{
          const {sample}=await import('/src/sample.js');
          for(const [k,v] of Object.entries(input.streams))
            input.streams[k]=new Float32Array(Uint8Array.from(atob(v),c=>c.charCodeAt(0)).buffer);
          const [bytes]=await sample(input);
          let s='';
          for(let i=0;i<bytes.length;i+=8192) s+=String.fromCharCode(...bytes.subarray(i,i+8192));
          return btoa(s);
        },{streams:packed,widths,shader:m,values:m.uniforms,textures});
        const out=Buffer.from(rgba,'base64');
        if(out.length!==4*n || !out.some((b,i)=>i%4===3 && b>20)) throw Error('Empty color buffer');
        writeFileSync(raw+'/colors/'+file+'.'+index,out);
      }
      if(++done%20===0) console.log('Baked',done);
    } catch(e) {
      console.error(file,e.message.slice(0,520));
      if (++failed===8) break;
    }
  }
  console.log({done,failed});
  if (failed) process.exitCode=1;
});
